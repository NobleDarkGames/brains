extends Node
## Builds large FPS-style structures at level startup using data-driven templates
## Uses zone-based placement to fill the map with interconnected buildings

# Preload required classes
const StructureTemplate = preload("res://scripts/environment/structure_template.gd")
const StructureGenerator = preload("res://scripts/environment/structure_generator.gd")

@export var enabled := true

## Map configuration (300x300 centered at origin)
@export var map_min := Vector3(-150, 0, -150)
@export var map_max := Vector3(150, 0, 150)

## Zone configuration for placement
@export var zone_size := 50  # Each zone is 50x50 grid units
@export var structures_per_zone_min := 1
@export var structures_per_zone_max := 3

## Bridge generation
@export var max_bridge_distance := 60.0  # Maximum distance to connect structures
@export var min_bridge_distance := 20.0  # Minimum distance before connecting

var gridmap: GridMap
var physics_query: PhysicsShapeQueryParameters3D = null
var box_shape: BoxShape3D = null

# Template library
var templates: Array[StructureTemplate] = []

# Placed structures tracking
var placed_structures: Array[Dictionary] = []  # {position, template, connections}

# Spatial grid for fast overlap detection
var spatial_grid: Dictionary = {}  # grid_key → array of structure indices


func _ready() -> void:
	print("[StructureBuilder] _ready() called, enabled=", enabled)

	if not enabled:
		print("[StructureBuilder] Disabled, exiting")
		return

	# Find GridMap
	gridmap = get_tree().get_first_node_in_group("gridmap")
	if not gridmap:
		push_error("StructureBuilder: Could not find GridMap!")
		return

	print("[StructureBuilder] Found GridMap: ", gridmap.name)

	# Setup intersection detection
	box_shape = BoxShape3D.new()
	box_shape.size = Vector3(1.4, 1.4, 1.4)
	physics_query = PhysicsShapeQueryParameters3D.new()
	physics_query.shape = box_shape
	physics_query.collide_with_areas = false
	physics_query.collide_with_bodies = true
	physics_query.collision_mask = 1

	# CRITICAL: Wait for gridmap and physics to be ready (preserves spawn order)
	# Note: Using call_deferred to ensure structures build after scene is fully loaded
	print("[StructureBuilder] Deferring structure build...")
	call_deferred("_deferred_build")


## Deferred build called after scene is ready
func _deferred_build() -> void:
	print("[StructureBuilder] Deferred build starting...")

	# Initialize template library
	print("[StructureBuilder] Generating template library...")
	_generate_template_library()

	# Build structures using zone-based placement
	print("[StructureBuilder] Building structures...")
	_build_all_structures()

	print("[StructureBuilder] Structures built - ", placed_structures.size(), " structures placed")


## Generate the template library procedurally
func _generate_template_library() -> void:
	templates.clear()

	# Vertical towers (varied heights)
	templates.append(StructureGenerator.generate_vertical_tower({
		"base_size": 10, "height": 12, "num_levels": 3, "has_stairs": true
	}))
	templates.append(StructureGenerator.generate_vertical_tower({
		"base_size": 8, "height": 9, "num_levels": 2, "has_stairs": true
	}))
	templates.append(StructureGenerator.generate_vertical_tower({
		"base_size": 12, "height": 15, "num_levels": 4, "has_stairs": true
	}))

	# Climbing towers (varied taper rates)
	templates.append(StructureGenerator.generate_climbing_tower({
		"base_size": 12, "height": 18, "taper_rate": 0.5, "has_steps": true
	}))
	templates.append(StructureGenerator.generate_climbing_tower({
		"base_size": 10, "height": 14, "taper_rate": 0.65, "has_steps": true
	}))
	templates.append(StructureGenerator.generate_climbing_tower({
		"base_size": 14, "height": 12, "taper_rate": 0.8, "has_steps": true
	}))

	# Interior buildings
	templates.append(StructureGenerator.generate_interior_building({
		"width": 25, "depth": 20, "height": 4, "has_rooms": true
	}))
	templates.append(StructureGenerator.generate_interior_building({
		"width": 30, "depth": 25, "height": 5, "has_rooms": true
	}))

	# Fortresses
	templates.append(StructureGenerator.generate_fortress({
		"size": 35, "wall_height": 4, "has_towers": true
	}))
	templates.append(StructureGenerator.generate_fortress({
		"size": 28, "wall_height": 3, "has_towers": true
	}))

	print("[StructureBuilder] Template library generated - ", templates.size(), " templates")


## Build all structures using zone-based placement
func _build_all_structures() -> void:
	placed_structures.clear()
	spatial_grid.clear()

	# Phase 1: Zone-based placement
	var map_width: int = int(map_max.x - map_min.x)
	var map_depth: int = int(map_max.z - map_min.z)
	var zones_x: int = ceili(float(map_width) / zone_size)
	var zones_z: int = ceili(float(map_depth) / zone_size)

	print("[StructureBuilder] Dividing map into ", zones_x, "x", zones_z, " zones")

	# Place structures in each zone
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345  # Deterministic

	for zone_x in range(zones_x):
		for zone_z in range(zones_z):
			_populate_zone(zone_x, zone_z, rng)

	print("[StructureBuilder] Phase 1 complete - ", placed_structures.size(), " structures placed")

	# Phase 2: Generate cover in interior spaces
	_generate_interior_cover()

	# Phase 3: Connect nearby structures with bridges
	_connect_structures()

	print("[StructureBuilder] Phase 3 complete - structures connected")


## Populate a single zone with structures
func _populate_zone(zone_x: int, zone_z: int, rng: RandomNumberGenerator) -> void:
	var zone_min_x: int = int(map_min.x) + zone_x * zone_size
	var zone_min_z: int = int(map_min.z) + zone_z * zone_size

	# Random number of structures per zone
	var num_structures: int = rng.randi_range(structures_per_zone_min, structures_per_zone_max)

	for i in range(num_structures):
		# Select random template weighted by spawn_weight
		var template := _select_random_template(rng)
		if not template:
			continue

		# Try to find valid position in zone
		var max_attempts := 20
		for attempt in range(max_attempts):
			# Random position within zone
			var offset_x: int = rng.randi_range(0, zone_size - 20)
			var offset_z: int = rng.randi_range(0, zone_size - 20)
			var pos := Vector3i(zone_min_x + offset_x, 0, zone_min_z + offset_z)

			# Check if position is valid
			if _can_place_structure_at(pos, template):
				_place_structure(pos, template)
				break


## Select a random template weighted by spawn_weight
func _select_random_template(rng: RandomNumberGenerator) -> StructureTemplate:
	if templates.is_empty():
		return null

	# Calculate total weight
	var total_weight := 0.0
	for template in templates:
		total_weight += template.spawn_weight

	# Random selection
	var rand_value := rng.randf() * total_weight
	var cumulative := 0.0

	for template in templates:
		cumulative += template.spawn_weight
		if rand_value <= cumulative:
			return template

	return templates[0]  # Fallback


## Check if structure can be placed at position
func _can_place_structure_at(pos: Vector3i, template: StructureTemplate) -> bool:
	# Check minimum spacing from other structures
	for placed in placed_structures:
		var distance := float(pos.distance_to(placed["position"]))
		if distance < template.min_spacing:
			return false

	# Check bounds (keep structures within map)
	var bounds := template.get_bounds()
	var min_world: Vector3i = pos + bounds["min"]
	var max_world: Vector3i = pos + bounds["max"]

	if min_world.x < map_min.x or max_world.x > map_max.x:
		return false
	if min_world.z < map_min.z or max_world.z > map_max.z:
		return false

	return true


## Place a structure at the given position
func _place_structure(pos: Vector3i, template: StructureTemplate) -> void:
	# Place all blocks
	for block_dict in template.block_data:
		var block_pos: Vector3i = pos + block_dict["pos"]
		var block_type: int = block_dict["type"]
		_place_block_safe(block_pos, block_type)

	# Track placed structure
	var structure_info := {
		"position": pos,
		"template": template,
		"connections": []  # Will be filled during connection phase
	}
	placed_structures.append(structure_info)

	# Add to spatial grid for fast lookup
	var grid_key := _get_spatial_grid_key(pos)
	if not grid_key in spatial_grid:
		spatial_grid[grid_key] = []
	spatial_grid[grid_key].append(placed_structures.size() - 1)


## Generate cover elements in interior spaces
func _generate_interior_cover() -> void:
	for structure in placed_structures:
		var template: StructureTemplate = structure["template"]
		var pos: Vector3i = structure["position"]

		for space in template.interior_spaces:
			var min_pos: Vector3i = pos + space["min"]
			var max_pos: Vector3i = pos + space["max"]
			var pillar_spacing: int = space.get("pillar_spacing", 8)

			# Add pillars
			for x in range(min_pos.x, max_pos.x + 1, pillar_spacing):
				for z in range(min_pos.z, max_pos.z + 1, pillar_spacing):
					# Skip center area
					if abs(x - pos.x) < 3 and abs(z - pos.z) < 3:
						continue

					for h in range(min_pos.y, max_pos.y):
						_place_block_safe(Vector3i(x, h, z), 0)


## Connect nearby structures with bridges
func _connect_structures() -> void:
	# For each structure, find nearby structures and connect if possible
	for i in range(placed_structures.size()):
		var structure_a := placed_structures[i]
		var pos_a: Vector3i = structure_a["position"]
		var template_a: StructureTemplate = structure_a["template"]

		# Find nearby structures
		for j in range(i + 1, placed_structures.size()):
			var structure_b := placed_structures[j]
			var pos_b: Vector3i = structure_b["position"]
			var template_b: StructureTemplate = structure_b["template"]

			var distance := float(pos_a.distance_to(pos_b))

			# Check if within bridge range
			if distance < min_bridge_distance or distance > max_bridge_distance:
				continue

			# Try to find matching connection points
			_try_connect_structures(structure_a, structure_b, i, j)


## Try to connect two structures via bridges
func _try_connect_structures(struct_a: Dictionary, struct_b: Dictionary, idx_a: int, idx_b: int) -> void:
	var pos_a: Vector3i = struct_a["position"]
	var pos_b: Vector3i = struct_b["position"]
	var template_a: StructureTemplate = struct_a["template"]
	var template_b: StructureTemplate = struct_b["template"]

	# Find connection points at similar heights
	for conn_a in template_a.connection_points:
		for conn_b in template_b.connection_points:
			var height_a: int = conn_a["height"]
			var height_b: int = conn_b["height"]

			# Heights must be within 3m (2 blocks)
			if abs(height_a - height_b) > 2:
				continue

			# Use average height
			var bridge_height: int = (height_a + height_b) / 2

			# Build the bridge
			_build_bridge_between(
				pos_a + conn_a["pos"],
				pos_b + conn_b["pos"],
				bridge_height
			)

			# Track connection
			struct_a["connections"].append(idx_b)
			struct_b["connections"].append(idx_a)

			# Only create one bridge between structures
			return


## Build a bridge connecting two points
func _build_bridge_between(start: Vector3i, end: Vector3i, height: int) -> void:
	var direction := end - start
	var distance := int(sqrt(direction.x * direction.x + direction.z * direction.z))

	if distance < 5:
		return  # Too short

	# Normalize direction
	var step_x := float(direction.x) / distance
	var step_z := float(direction.z) / distance

	# Build bridge (3-wide)
	for i in range(distance):
		var current_x := int(start.x + step_x * i)
		var current_z := int(start.z + step_z * i)

		# Bridge floor
		for w in range(-1, 2):
			var offset_x := int(-step_z * w)
			var offset_z := int(step_x * w)
			_place_block_safe(Vector3i(current_x + offset_x, height, current_z + offset_z), 0)

		# Railings every other block
		if i % 2 == 0:
			var offset_x := int(-step_z * 2)
			var offset_z := int(step_x * 2)
			_place_block_safe(Vector3i(current_x + offset_x, height + 1, current_z + offset_z), 0)
			_place_block_safe(Vector3i(current_x - offset_x, height + 1, current_z - offset_z), 0)

		# Support pillars every 8 blocks
		if i % 8 == 0:
			for h in range(height):
				_place_block_safe(Vector3i(current_x, h, current_z), 0)


## Get spatial grid key for position (for fast neighbor lookup)
func _get_spatial_grid_key(pos: Vector3i) -> Vector2i:
	var grid_cell_size := 50
	return Vector2i(pos.x / grid_cell_size, pos.z / grid_cell_size)


## Check if a world position is occupied by collision bodies
func _is_position_occupied(world_pos: Vector3) -> bool:
	var space_state := get_tree().root.get_world_3d().direct_space_state
	if not space_state:
		return false

	physics_query.transform = Transform3D(Basis(), world_pos)
	var result := space_state.intersect_shape(physics_query, 1)
	return not result.is_empty()


## Place a block only if the space is clear
func _place_block_safe(grid_pos: Vector3i, block_type: int = 0) -> bool:
	# Check if GridMap cell already occupied
	if gridmap.get_cell_item(grid_pos) != GridMap.INVALID_CELL_ITEM:
		return false

	# Convert grid position to world position
	var world_pos := gridmap.map_to_local(grid_pos)

	# Check for collision bodies
	if _is_position_occupied(world_pos):
		return false

	# Space is clear - place the block
	gridmap.set_cell_item(grid_pos, block_type)
	_register_block(grid_pos, block_type)
	return true


## Register block with health manager
func _register_block(grid_pos: Vector3i, block_type: int) -> void:
	var block_health_manager = get_tree().get_first_node_in_group("block_health")
	if block_health_manager:
		block_health_manager.call_deferred("register_block", grid_pos, block_type)
