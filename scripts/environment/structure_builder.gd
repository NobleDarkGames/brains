extends Node
## Builds complex terrain structures at level startup
## Creates platforms, ramps, bunkers, and multi-tier structures

@export var enabled := true
@export var structure_count := 5  # Number of major structures to build

# Structure templates
enum StructureType {
	PLATFORM,      # Raised platform with ramps
	BUNKER,        # Partial walls with multiple levels
	TOWER,         # Tall structure with floors
	MAZE,          # Connected walls forming rooms
	TERRACES       # Stepped platforms at different heights
}

var gridmap: GridMap


func _ready() -> void:
	if not enabled:
		return

	# Find GridMap
	gridmap = get_tree().get_first_node_in_group("gridmap")
	if not gridmap:
		push_error("StructureBuilder: Could not find GridMap!")
		return

	# Wait for block placer to initialize gridmap
	await get_tree().create_timer(0.5).timeout

	# Build structures
	_build_all_structures()


func _build_all_structures() -> void:
	# Create a variety of structures across the map
	_build_raised_platform(Vector3i(-40, 0, -40))
	_build_bunker(Vector3i(35, 0, 35))
	_build_terraces(Vector3i(-30, 0, 50))
	_build_tower(Vector3i(50, 0, -50))
	_build_maze(Vector3i(0, 0, -30))


## Build a raised platform with ramps
func _build_raised_platform(center: Vector3i) -> void:
	var platform_size = 8
	var platform_height = 3

	# Build platform floor at height
	for x in range(-platform_size/2, platform_size/2):
		for z in range(-platform_size/2, platform_size/2):
			var pos = center + Vector3i(x, platform_height, z)
			gridmap.set_cell_item(pos, 0)
			_register_block(pos)

	# Build support pillars
	for x in [-platform_size/2, platform_size/2 - 1]:
		for z in [-platform_size/2, platform_size/2 - 1]:
			for y in range(platform_height):
				var pos = center + Vector3i(x, y, z)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

	# Build ramp on one side
	for i in range(platform_height + 1):
		for z in range(-2, 3):
			var pos = center + Vector3i(platform_size/2 + i, i, z)
			gridmap.set_cell_item(pos, 0)
			_register_block(pos)


## Build a bunker with partial walls and levels
func _build_bunker(center: Vector3i) -> void:
	var size = 10
	var wall_height = 2

	# Outer walls (incomplete - gaps for entry)
	for i in range(-size/2, size/2):
		# North wall
		if abs(i) > 2:  # Leave gap in center
			for h in range(wall_height):
				var pos = center + Vector3i(i, h, -size/2)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

		# South wall
		if abs(i) > 2:
			for h in range(wall_height):
				var pos = center + Vector3i(i, h, size/2)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

	# East and west walls (full)
	for i in range(-size/2, size/2):
		for h in range(wall_height):
			var pos_east = center + Vector3i(size/2, h, i)
			var pos_west = center + Vector3i(-size/2, h, i)
			gridmap.set_cell_item(pos_east, 0)
			gridmap.set_cell_item(pos_west, 0)
			_register_block(pos_east)
			_register_block(pos_west)

	# Interior elevated platform
	for x in range(-2, 3):
		for z in range(-2, 3):
			var pos = center + Vector3i(x, wall_height, z)
			gridmap.set_cell_item(pos, 0)
			_register_block(pos)


## Build stepped terraces
func _build_terraces(center: Vector3i) -> void:
	var terrace_count = 4
	var terrace_width = 6

	for level in range(terrace_count):
		var height = level
		var width = terrace_width - level

		for x in range(-width, width + 1):
			for z in range(-width, width + 1):
				var pos = center + Vector3i(x, height, z)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)


## Build a tower structure
func _build_tower(center: Vector3i) -> void:
	var tower_size = 4
	var tower_height = 6

	# Build corner pillars
	for h in range(tower_height):
		for corner in [Vector3i(-tower_size/2, h, -tower_size/2),
					   Vector3i(tower_size/2, h, -tower_size/2),
					   Vector3i(-tower_size/2, h, tower_size/2),
					   Vector3i(tower_size/2, h, tower_size/2)]:
			var pos = center + corner
			gridmap.set_cell_item(pos, 0)
			_register_block(pos)

	# Add floors every 2 levels
	for h in [2, 4]:
		for x in range(-tower_size/2, tower_size/2 + 1):
			for z in range(-tower_size/2, tower_size/2 + 1):
				var pos = center + Vector3i(x, h, z)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

	# Add walls on top floor
	for x in range(-tower_size/2, tower_size/2 + 1):
		for z in [-tower_size/2, tower_size/2]:
			var pos = center + Vector3i(x, tower_height, z)
			gridmap.set_cell_item(pos, 0)
			_register_block(pos)


## Build a simple maze structure
func _build_maze(center: Vector3i) -> void:
	var wall_height = 2

	# Create a simple + shaped maze
	# Horizontal corridor
	for x in range(-15, 16):
		for h in range(wall_height):
			var pos_north = center + Vector3i(x, h, -3)
			var pos_south = center + Vector3i(x, h, 3)
			if abs(x) % 8 < 6:  # Create gaps
				gridmap.set_cell_item(pos_north, 0)
				gridmap.set_cell_item(pos_south, 0)
				_register_block(pos_north)
				_register_block(pos_south)

	# Vertical corridor
	for z in range(-15, 16):
		for h in range(wall_height):
			var pos_east = center + Vector3i(3, h, z)
			var pos_west = center + Vector3i(-3, h, z)
			if abs(z) % 8 < 6:
				gridmap.set_cell_item(pos_east, 0)
				gridmap.set_cell_item(pos_west, 0)
				_register_block(pos_east)
				_register_block(pos_west)


## Register block with health manager
func _register_block(grid_pos: Vector3i) -> void:
	var block_health_manager = get_tree().get_first_node_in_group("block_health")
	if block_health_manager:
		block_health_manager.call_deferred("register_block", grid_pos, 0)
