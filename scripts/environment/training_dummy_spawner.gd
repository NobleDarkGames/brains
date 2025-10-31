extends Node3D
## Spawns training dummies near zombie spawn points for curriculum learning
## Provides stationary targets to teach zombies bite mechanics

class_name TrainingDummySpawner

@export var training_dummy_scene: PackedScene
@export var num_dummies := 4  # Number of training dummies to spawn
@export var spawn_radius_min := 5.0  # Minimum distance from zombie spawn point
@export var spawn_radius_max := 15.0  # Maximum distance from zombie spawn point
@export var zombie_spawner: ZombieSpawner  # Reference to zombie spawner for spawn points
@export var spawn_on_ready := true

var spawned_dummies := []


func _ready():
	# Only server spawns training dummies (multiplayer compatible)
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return

	# Apply settings from GlobalGameState
	num_dummies = GlobalGameState.num_training_dummies

	if spawn_on_ready:
		call_deferred("_initialize_spawning")


## Initialize spawning after structures are built
func _initialize_spawning():
	# Wait for physics to be ready
	await get_tree().physics_frame
	await get_tree().physics_frame

	# Wait an additional frame to ensure structures are built
	# StructureBuilder waits 2 physics frames then builds
	await get_tree().physics_frame

	# Now spawn dummies in validated open areas
	spawn_all_dummies()


## Spawn all training dummies
func spawn_all_dummies():
	if training_dummy_scene == null:
		push_error("TrainingDummySpawner: training_dummy_scene not set!")
		return

	if zombie_spawner == null:
		push_error("TrainingDummySpawner: zombie_spawner reference not set!")
		return

	# Wait for zombie spawner to generate spawn points
	if zombie_spawner.valid_spawn_points.is_empty():
		push_warning("TrainingDummySpawner: Zombie spawner has no valid spawn points yet, retrying...")
		await get_tree().create_timer(0.5).timeout
		spawn_all_dummies()
		return

	for i in range(num_dummies):
		spawn_dummy(i)


## Spawn a single training dummy
func spawn_dummy(index: int) -> Node3D:
	# Only server spawns
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return null

	if training_dummy_scene == null:
		push_error("TrainingDummySpawner: training_dummy_scene not set!")
		return null

	# Get spawn position near a random zombie spawn point
	var spawn_pos: Vector3 = _get_dummy_spawn_position()

	# Instance training dummy
	var dummy: Node3D = training_dummy_scene.instantiate()

	# Server owns all dummies
	dummy.set_multiplayer_authority(1)

	# Add to scene
	add_child(dummy, true)

	# Set position and track
	dummy.global_position = spawn_pos
	spawned_dummies.append(dummy)

	return dummy


## Get spawn position near a zombie spawn point
func _get_dummy_spawn_position() -> Vector3:
	if zombie_spawner == null or zombie_spawner.valid_spawn_points.is_empty():
		push_warning("TrainingDummySpawner: No zombie spawn points available, using fallback")
		return Vector3(0, 0.5, 0)

	# Try multiple times to find a valid position
	var max_attempts: int = 20
	for attempt in range(max_attempts):
		# Pick a random zombie spawn point
		var zombie_spawn: Vector3 = zombie_spawner.valid_spawn_points[randi() % zombie_spawner.valid_spawn_points.size()]

		# Generate random offset within ring around zombie spawn
		var angle: float = randf() * TAU
		var distance: float = randf_range(spawn_radius_min, spawn_radius_max)
		var offset: Vector3 = Vector3(
			cos(angle) * distance,
			0,
			sin(angle) * distance
		)

		var spawn_pos: Vector3 = zombie_spawn + offset

		# Validate spawn position (ensure on ground and not in structures)
		var validation_result: Dictionary = _validate_spawn_position(spawn_pos)
		if validation_result.valid:
			return validation_result.position

	# All attempts failed - use zombie spawn point directly (should be safe)
	var fallback_spawn: Vector3 = zombie_spawner.valid_spawn_points[randi() % zombie_spawner.valid_spawn_points.size()]
	push_warning("TrainingDummySpawner: Could not find valid offset position after ", max_attempts, " attempts, using zombie spawn directly")
	return fallback_spawn


## Validate spawn position and snap to ground
func _validate_spawn_position(pos: Vector3) -> Dictionary:
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if not space_state:
		return {"valid": true, "position": pos}

	# Cast ray downward to find ground
	var ray_start: Vector3 = pos + Vector3.UP * 10.0
	var ray_end: Vector3 = pos - Vector3.UP * 20.0

	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.collide_with_areas = false
	query.collide_with_bodies = true

	var result: Dictionary = space_state.intersect_ray(query)

	if result.is_empty():
		return {"valid": false, "position": pos}

	# Use ground hit point
	var ground_point: Vector3 = result.position
	var corrected_pos: Vector3 = Vector3(pos.x, ground_point.y + 0.5, pos.z)

	# Check for ceiling clearance (dummies need ~2 blocks of space)
	var ceiling_check_start: Vector3 = corrected_pos
	var ceiling_check_end: Vector3 = corrected_pos + Vector3.UP * 3.0
	var ceiling_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ceiling_check_start, ceiling_check_end)
	ceiling_query.collide_with_areas = false
	ceiling_query.collide_with_bodies = true

	var ceiling_result: Dictionary = space_state.intersect_ray(ceiling_query)
	if not ceiling_result.is_empty():
		# Not enough vertical clearance
		return {"valid": false, "position": pos}

	# Check GridMap for nearby blocks that could cause intersection
	var gridmap: GridMap = get_tree().get_first_node_in_group("gridmap")
	if gridmap and gridmap is GridMap:
		# Check the spawn position and surrounding cells
		var check_positions: Array = [
			corrected_pos,  # Center
			corrected_pos + Vector3(0, 1, 0),  # Mid height
			corrected_pos + Vector3(0, 2, 0),  # Head height
		]

		for check_pos in check_positions:
			var grid_pos: Vector3i = gridmap.local_to_map(gridmap.to_local(check_pos))
			var cell_item: int = gridmap.get_cell_item(grid_pos)
			if cell_item != GridMap.INVALID_CELL_ITEM:
				# Block in the way
				return {"valid": false, "position": pos}

	return {"valid": true, "position": corrected_pos}


## Get all active dummies
func get_active_dummies() -> Array:
	var active: Array = []
	for dummy in spawned_dummies:
		if is_instance_valid(dummy) and not dummy.is_queued_for_deletion():
			active.append(dummy)
	return active


## Get count of active dummies
func get_dummy_count() -> int:
	return get_active_dummies().size()


## Clear all dummies
func clear_dummies():
	for dummy in spawned_dummies:
		if is_instance_valid(dummy):
			dummy.queue_free()
	spawned_dummies.clear()
