extends Node3D
## Spawns multiple zombie agents for multi-agent RL training
## All zombies share the same policy but act independently

class_name ZombieSpawner

@export var zombie_scene: PackedScene
@export var num_zombies := 5
@export var spawn_height := 0.5
@export var training_phase := 1  # Phase for all spawned zombies
@export var continuous_training := true  # Enable respawning
@export var spawn_on_ready := true

## Level boundaries (map is 300x300 centered at origin)
@export var level_min := Vector3(-150, 0, -150)
@export var level_max := Vector3(150, 0, 150)

## Player spawn exclusion
@export var min_distance_from_player_spawn := 10.0  # Minimum distance from nearest player spawn
@export var auto_detect_player_spawns := true  # Auto-detect from GameManager

## Spawn point pool
@export var num_spawn_points := 40  # Number of valid spawn points to pre-generate (should be 2x num_zombies for good distribution)

## Collision validation
@export var validate_spawn_positions := true  # Use raycasts to ensure valid ground
@export var raycast_height := 10.0  # Height to cast rays from
@export var max_ground_distance := 20.0  # Maximum distance to ground

var spawned_zombies := []
var valid_spawn_points := []  # Pool of pre-generated valid spawn positions
var player_spawn_points := []  # Cached player spawn locations
var last_spawn_indices := []  # Track recently used spawn indices to reduce immediate reuse
var max_tracked_spawns := 5  # Remember last N spawn indices


func _ready():
	# Apply settings from GlobalGameState
	num_zombies = GlobalGameState.num_zombies

	# Detect player spawn points if auto-detect enabled
	if auto_detect_player_spawns:
		_detect_player_spawn_points()

	# Defer physics-dependent operations until after scene is ready
	call_deferred("_initialize_spawning")


func _initialize_spawning():
	"""Initialize spawning after physics is ready (called deferred from _ready)"""
	# Optionally validate player spawn points (requires physics to be ready)
	if validate_spawn_positions and not player_spawn_points.is_empty():
		validate_player_spawn_points()

	# Generate valid spawn points pool
	_generate_spawn_points()

	if spawn_on_ready:
		spawn_all_zombies()


## Spawn all zombies at random positions
func spawn_all_zombies():
	for i in range(num_zombies):
		spawn_zombie(i)


## Spawn a single zombie
func spawn_zombie(index: int = -1) -> Node3D:
	# Only server/host spawns zombies (MultiplayerSpawner replicates to clients)
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return null

	if zombie_scene == null:
		push_error("ZombieSpawner: zombie_scene not set!")
		return null

	# Calculate spawn position
	var spawn_pos = _get_spawn_position(index)

	# Instance zombie
	var zombie = zombie_scene.instantiate()

	# Server owns all zombies
	zombie.set_multiplayer_authority(1)

	# Configure zombie
	if zombie.has_method("set_continuous_training"):
		zombie.continuous_training = continuous_training

	# Configure AI controller
	var ai_controller = zombie.get_node_or_null("AIController")

	# Add to scene FIRST (use force_readable_name=true for multiplayer)
	# This triggers _ready() which adds to AGENT group
	add_child(zombie, true)

	# Now set position (requires node to be in tree)
	zombie.global_position = spawn_pos
	spawned_zombies.append(zombie)

	# Connect to death signal for respawning
	if zombie.has_signal("died"):
		zombie.died.connect(_on_zombie_died.bind(zombie, index))

	return zombie


## Detect player spawn points from GameManager
func _detect_player_spawn_points():
	player_spawn_points.clear()

	# Find GameManager in the scene tree
	var game_manager = get_tree().get_first_node_in_group("game_manager")
	if not game_manager:
		# Try finding by class name
		for node in get_tree().get_nodes_in_group("game_manager"):
			if node is GameManager:
				game_manager = node
				break

	# If still not found, search by type
	if not game_manager:
		var root = get_tree().root
		game_manager = _find_node_by_type(root, "GameManager")

	if game_manager and "spawn_points" in game_manager:
		player_spawn_points = game_manager.spawn_points.duplicate()
	else:
		push_warning("ZombieSpawner: Could not find GameManager or spawn_points. Using fallback center spawn.")
		player_spawn_points = [Vector3(0, 0.5, 0)]


## Helper to find node by class name
func _find_node_by_type(node: Node, type_name: String) -> Node:
	if node.get_class() == type_name or (node.get_script() and node.get_script().get_global_name() == type_name):
		return node
	for child in node.get_children():
		var result = _find_node_by_type(child, type_name)
		if result:
			return result
	return null


## Validate spawn position and return corrected ground position
## Returns Dictionary with {"valid": bool, "position": Vector3}
func _get_valid_spawn_position(pos: Vector3) -> Dictionary:
	if not validate_spawn_positions:
		return {"valid": true, "position": pos}

	var space_state = get_world_3d().direct_space_state
	if not space_state:
		return {"valid": true, "position": pos}  # Can't validate, assume valid

	# Cast ray downward from above the spawn point
	var ray_start = pos + Vector3.UP * raycast_height
	var ray_end = pos - Vector3.UP * max_ground_distance

	var query = PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.collide_with_areas = false
	query.collide_with_bodies = true

	var result = space_state.intersect_ray(query)

	if result.is_empty():
		# No ground found
		return {"valid": false, "position": pos}

	# Use the actual ground hit point
	var ground_point = result.position

	# Create corrected position at ground level + spawn_height offset
	var corrected_pos = Vector3(pos.x, ground_point.y + spawn_height, pos.z)

	# Additional check: cast a small ray upward to ensure we're not inside a ceiling
	var ceiling_check_start = corrected_pos
	var ceiling_check_end = corrected_pos + Vector3.UP * 3.0  # Check 3 units above
	var ceiling_query = PhysicsRayQueryParameters3D.create(ceiling_check_start, ceiling_check_end)
	ceiling_query.collide_with_areas = false
	ceiling_query.collide_with_bodies = true

	var ceiling_result = space_state.intersect_ray(ceiling_query)
	if not ceiling_result.is_empty():
		# There's something above us (ceiling/overhang)
		return {"valid": false, "position": pos}

	# Check GridMap cells are not occupied at spawn position
	var gridmap = get_tree().get_first_node_in_group("gridmap")
	if gridmap and gridmap is GridMap:
		# Check a 2x3x2 volume for zombie (width, height, depth)
		var check_positions = [
			corrected_pos,  # Center
			corrected_pos + Vector3(0, 1, 0),  # Mid level
			corrected_pos + Vector3(0, 2, 0),  # Head level
		]

		for check_pos in check_positions:
			var grid_pos = gridmap.local_to_map(gridmap.to_local(check_pos))
			var cell_item = gridmap.get_cell_item(grid_pos)
			if cell_item != GridMap.INVALID_CELL_ITEM:
				return {"valid": false, "position": pos}  # Block in the way

	return {"valid": true, "position": corrected_pos}


## Generate pool of valid spawn points
func _generate_spawn_points():
	valid_spawn_points.clear()

	# Ensure we have player spawn points
	if player_spawn_points.is_empty():
		push_warning("ZombieSpawner: No player spawn points detected, using default center spawn")
		player_spawn_points = [Vector3(0, 0.5, 0)]

	# Generate spawn points that are within level bounds and far from ALL player spawns
	var attempts := 0
	var max_attempts := num_spawn_points * 100  # Safety limit
	var rejected_too_close := 0
	var rejected_invalid_ground := 0

	while valid_spawn_points.size() < num_spawn_points and attempts < max_attempts:
		attempts += 1

		# Generate random position within level bounds
		var random_pos = Vector3(
			randf_range(level_min.x, level_max.x),
			spawn_height,
			randf_range(level_min.z, level_max.z)
		)

		# Check distance from NEAREST player spawn point
		var min_distance_to_any_player := INF
		for player_spawn in player_spawn_points:
			var distance_to_player = random_pos.distance_to(player_spawn)
			min_distance_to_any_player = min(min_distance_to_any_player, distance_to_player)

		# Only reject if too close to the nearest player spawn
		if min_distance_to_any_player < min_distance_from_player_spawn:
			rejected_too_close += 1
			continue

		# Validate spawn position and get corrected ground-snapped position
		var validation_result = _get_valid_spawn_position(random_pos)
		if not validation_result.valid:
			rejected_invalid_ground += 1
			continue

		# Position is valid - add the corrected position (snapped to ground)
		valid_spawn_points.append(validation_result.position)

	if valid_spawn_points.is_empty():
		push_error("ZombieSpawner: Could not generate any valid spawn points! Check level bounds and min_distance settings.")
		# Fallback to a single point far from all player spawns
		var fallback_pos = Vector3(level_max.x - 10, spawn_height, level_max.z - 10)
		valid_spawn_points.append(fallback_pos)
		push_warning("ZombieSpawner: Using fallback position: ", fallback_pos)


## Regenerate spawn points (call if map changes at runtime)
func regenerate_spawn_points():
	if auto_detect_player_spawns:
		_detect_player_spawn_points()
	_generate_spawn_points()


## Validate player spawn points (optional - can be called to check if player spawns are safe)
func validate_player_spawn_points() -> Array:
	var invalid_spawns := []

	for i in range(player_spawn_points.size()):
		var spawn_pos = player_spawn_points[i]
		var validation_result = _get_valid_spawn_position(spawn_pos)
		if not validation_result.valid:
			invalid_spawns.append({"index": i, "position": spawn_pos})
			push_warning("ZombieSpawner: Player spawn point ", i, " at ", spawn_pos, " is not on valid ground!")

	if not invalid_spawns.is_empty():
		push_warning("ZombieSpawner: Found ", invalid_spawns.size(), " invalid player spawn points")

	return invalid_spawns


## Get a random spawn position (public method for respawning)
func get_random_spawn_position() -> Vector3:
	if valid_spawn_points.is_empty():
		push_warning("ZombieSpawner: No valid spawn points available, using fallback")
		return Vector3(level_max.x - 10, spawn_height, level_max.z - 10)

	var random_index: int
	var attempts := 0
	var max_attempts := 20

	# Try to find a spawn point that wasn't recently used
	while attempts < max_attempts:
		random_index = randi() % valid_spawn_points.size()

		# If we have enough spawn points, try to avoid recently used ones
		if valid_spawn_points.size() > max_tracked_spawns and last_spawn_indices.has(random_index):
			attempts += 1
			continue
		else:
			break

	# Track this spawn index
	last_spawn_indices.append(random_index)
	if last_spawn_indices.size() > max_tracked_spawns:
		last_spawn_indices.pop_front()

	var base_spawn = valid_spawn_points[random_index]

	# Add small random offset to prevent exact overlaps when multiple zombies use same point
	var offset = Vector3(
		randf_range(-2.0, 2.0),  # Small X offset
		0,                       # Keep Y at ground level
		randf_range(-2.0, 2.0)   # Small Z offset
	)

	return base_spawn + offset


## Calculate spawn position for a zombie
func _get_spawn_position(index: int) -> Vector3:
	return get_random_spawn_position()


## Called when a zombie dies
func _on_zombie_died(zombie: Node3D, original_index: int):
	# Zombie respawning is handled by the AI controller's reset()
	# This is just for tracking
	pass


## Get all active zombies
func get_active_zombies() -> Array:
	var active := []
	for zombie in spawned_zombies:
		if is_instance_valid(zombie) and not zombie.is_queued_for_deletion():
			active.append(zombie)
	return active


## Get count of active zombies
func get_zombie_count() -> int:
	return get_active_zombies().size()


## Remove all zombies
func clear_zombies():
	for zombie in spawned_zombies:
		if is_instance_valid(zombie):
			zombie.queue_free()
	spawned_zombies.clear()


## Spawn additional zombies
func spawn_additional(count: int):
	var start_index = spawned_zombies.size()
	for i in range(count):
		spawn_zombie(start_index + i)
