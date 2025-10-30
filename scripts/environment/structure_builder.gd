extends Node
## Builds large FPS-style structures at level startup
## Creates warehouses, arenas, fortifications, and compound buildings

@export var enabled := true

# Structure templates
enum StructureType {
	WAREHOUSE,      # Large open space with pillar cover
	COURTYARD,      # Central open area with elevated edges
	CORRIDOR,       # Long passages with side rooms
	ARENA,          # Multi-tier fighting area
	FORTIFICATION,  # Defensive walls with firing positions
	COMPOUND,       # Multiple connected buildings
	OVERLOOK        # Elevated platform overlooking area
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

	# Build large FPS structures
	_build_all_structures()


func _build_all_structures() -> void:
	"""Create a variety of large structures optimized for FPS gameplay"""

	# Build structures across the map with good spacing
	_build_warehouse(Vector3i(-70, 0, -70))
	_build_fortification(Vector3i(70, 0, -70))
	_build_arena(Vector3i(0, 0, 0))
	_build_compound(Vector3i(-70, 0, 70))
	_build_overlook(Vector3i(70, 0, 70))
	_build_corridor_system(Vector3i(0, 0, -60))


## Build a large warehouse with pillar cover
func _build_warehouse(center: Vector3i) -> void:
	"""Large open building with strategic pillar placement for cover"""
	var width = 30
	var depth = 25
	var height = 5
	var pillar_spacing = 8

	# Perimeter walls with openings
	for x in range(-width/2, width/2 + 1):
		for h in range(height):
			# North wall (with large opening)
			if abs(x) > 6 or h > 2:
				var pos = center + Vector3i(x, h, -depth/2)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

			# South wall (with large opening)
			if abs(x) > 6 or h > 2:
				var pos = center + Vector3i(x, h, depth/2)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

	for z in range(-depth/2, depth/2 + 1):
		for h in range(height):
			# East wall (with side door)
			if abs(z) > 4 or h > 2:
				var pos = center + Vector3i(width/2, h, z)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

			# West wall (with side door)
			if abs(z) > 4 or h > 2:
				var pos = center + Vector3i(-width/2, h, z)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

	# Interior pillars for cover
	for x in range(-width/2 + pillar_spacing, width/2, pillar_spacing):
		for z in range(-depth/2 + pillar_spacing, depth/2, pillar_spacing):
			for h in range(height - 1):
				var pos = center + Vector3i(x, h, z)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

	# Elevated catwalks around perimeter
	var catwalk_height = height - 2
	for x in range(-width/2 + 2, width/2 - 1):
		if abs(x) % 4 < 2:  # Gaps for movement
			var pos_n = center + Vector3i(x, catwalk_height, -depth/2 + 3)
			var pos_s = center + Vector3i(x, catwalk_height, depth/2 - 3)
			gridmap.set_cell_item(pos_n, 0)
			gridmap.set_cell_item(pos_s, 0)
			_register_block(pos_n)
			_register_block(pos_s)


## Build a fortification with defensive positions
func _build_fortification(center: Vector3i) -> void:
	"""Defensive structure with walls, ramparts, and elevated firing positions"""
	var outer_size = 28
	var inner_size = 18
	var wall_height = 4
	var rampart_height = 6

	# Outer perimeter walls
	for i in range(-outer_size/2, outer_size/2 + 1):
		for h in range(wall_height):
			# North wall with battlements
			if abs(i) > 3 or h < wall_height - 1:  # Gap for entrance
				var pos = center + Vector3i(i, h, -outer_size/2)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

			# South wall
			var pos_s = center + Vector3i(i, h, outer_size/2)
			gridmap.set_cell_item(pos_s, 0)
			_register_block(pos_s)

			# East wall
			var pos_e = center + Vector3i(outer_size/2, h, i)
			gridmap.set_cell_item(pos_e, 0)
			_register_block(pos_e)

			# West wall
			var pos_w = center + Vector3i(-outer_size/2, h, i)
			gridmap.set_cell_item(pos_w, 0)
			_register_block(pos_w)

	# Corner towers
	for corner in [Vector3i(-outer_size/2, 0, -outer_size/2),
				   Vector3i(outer_size/2, 0, -outer_size/2),
				   Vector3i(-outer_size/2, 0, outer_size/2),
				   Vector3i(outer_size/2, 0, outer_size/2)]:
		for h in range(rampart_height):
			# Tower pillars
			for offset in [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1)]:
				var pos = center + corner + offset + Vector3i(0, h, 0)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

		# Tower platform
		for x in range(4):
			for z in range(4):
				var pos = center + corner + Vector3i(x, rampart_height, z)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

	# Inner courtyard structure - elevated platforms for defense
	for side in [-inner_size/2, inner_size/2]:
		for i in range(-8, 9):
			if abs(i) < 4:  # Central gap
				continue
			for h in range(2):
				var pos_x = center + Vector3i(i, h + 1, side - 4 if side > 0 else side + 4)
				var pos_z = center + Vector3i(side - 4 if side > 0 else side + 4, h + 1, i)
				gridmap.set_cell_item(pos_x, 0)
				gridmap.set_cell_item(pos_z, 0)
				_register_block(pos_x)
				_register_block(pos_z)


## Build a multi-tier arena
func _build_arena(center: Vector3i) -> void:
	"""Central combat arena with multiple tiers and ramps"""
	var size = 35
	var tiers = 3

	# Outer ring - elevated spectator/sniper positions
	for angle in range(0, 360, 45):
		var rad = deg_to_rad(angle)
		var x = int(cos(rad) * (size / 2 - 5))
		var z = int(sin(rad) * (size / 2 - 5))

		# Build small platform at each cardinal/ordinal direction
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				if abs(dx) + abs(dz) < 5:
					for h in range(3):
						var pos = center + Vector3i(x + dx, h + 2, z + dz)
						gridmap.set_cell_item(pos, 0)
						_register_block(pos)

	# Inner ring structures with cover
	var ring_radius = 18
	for angle in range(0, 360, 90):
		var rad = deg_to_rad(angle)
		var x = int(cos(rad) * ring_radius)
		var z = int(sin(rad) * ring_radius)

		# L-shaped cover
		for i in range(6):
			for h in range(2):
				var pos1 = center + Vector3i(x + (i if angle == 0 or angle == 180 else 0), h, z)
				var pos2 = center + Vector3i(x, h, z + (i if angle == 90 or angle == 270 else 0))
				gridmap.set_cell_item(pos1, 0)
				gridmap.set_cell_item(pos2, 0)
				_register_block(pos1)
				_register_block(pos2)

	# Central raised platform
	for x in range(-6, 7):
		for z in range(-6, 7):
			if abs(x) + abs(z) < 10:
				for tier in range(tiers):
					if abs(x) + abs(z) < 10 - tier * 3:
						var pos = center + Vector3i(x, tier + 1, z)
						gridmap.set_cell_item(pos, 0)
						_register_block(pos)


## Build a compound with multiple buildings
func _build_compound(center: Vector3i) -> void:
	"""Multiple connected buildings forming a compound"""

	# Main building
	_build_simple_building(center + Vector3i(-10, 0, -10), 12, 12, 4)

	# Side buildings
	_build_simple_building(center + Vector3i(10, 0, -10), 8, 8, 3)
	_build_simple_building(center + Vector3i(-10, 0, 10), 8, 8, 3)

	# Connecting walls with openings
	for i in range(-5, 6):
		if abs(i) > 2:  # Leave gaps
			for h in range(2):
				var pos1 = center + Vector3i(i, h, 0)
				var pos2 = center + Vector3i(0, h, i)
				gridmap.set_cell_item(pos1, 0)
				gridmap.set_cell_item(pos2, 0)
				_register_block(pos1)
				_register_block(pos2)


## Build an overlook structure
func _build_overlook(center: Vector3i) -> void:
	"""Elevated platform with ramps providing height advantage"""
	var platform_size = 16
	var platform_height = 7

	# Support pillars
	for x in [-platform_size/2, 0, platform_size/2]:
		for z in [-platform_size/2, 0, platform_size/2]:
			if x == 0 and z == 0:
				continue  # Leave center open
			for h in range(platform_height):
				var pos = center + Vector3i(x, h, z)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

	# Platform floor
	for x in range(-platform_size/2, platform_size/2 + 1):
		for z in range(-platform_size/2, platform_size/2 + 1):
			var pos = center + Vector3i(x, platform_height, z)
			gridmap.set_cell_item(pos, 0)
			_register_block(pos)

	# Protective railings with gaps for shooting
	for x in range(-platform_size/2, platform_size/2 + 1):
		if abs(x) % 3 != 0:  # Gaps for shooting
			var pos_n = center + Vector3i(x, platform_height + 1, -platform_size/2)
			var pos_s = center + Vector3i(x, platform_height + 1, platform_size/2)
			gridmap.set_cell_item(pos_n, 0)
			gridmap.set_cell_item(pos_s, 0)
			_register_block(pos_n)
			_register_block(pos_s)

	for z in range(-platform_size/2, platform_size/2 + 1):
		if abs(z) % 3 != 0:
			var pos_e = center + Vector3i(platform_size/2, platform_height + 1, z)
			var pos_w = center + Vector3i(-platform_size/2, platform_height + 1, z)
			gridmap.set_cell_item(pos_e, 0)
			gridmap.set_cell_item(pos_w, 0)
			_register_block(pos_e)
			_register_block(pos_w)

	# Ramps on multiple sides
	_build_ramp_to_platform(center + Vector3i(platform_size/2 + 2, 0, 0),
							Vector3i(-1, 0, 0), platform_height)
	_build_ramp_to_platform(center + Vector3i(-platform_size/2 - 2, 0, 0),
							Vector3i(1, 0, 0), platform_height)


## Build a corridor system with intersections
func _build_corridor_system(center: Vector3i) -> void:
	"""Network of corridors with side rooms creating tactical chokepoints"""
	var corridor_length = 25
	var corridor_width = 5
	var wall_height = 3

	# Main north-south corridor
	for z in range(-corridor_length, corridor_length + 1):
		for h in range(wall_height):
			var pos_e = center + Vector3i(corridor_width/2, h, z)
			var pos_w = center + Vector3i(-corridor_width/2, h, z)
			gridmap.set_cell_item(pos_e, 0)
			gridmap.set_cell_item(pos_w, 0)
			_register_block(pos_e)
			_register_block(pos_w)

	# East-west cross corridor
	for x in range(-corridor_length, corridor_length + 1):
		for h in range(wall_height):
			var pos_n = center + Vector3i(x, h, -corridor_width/2)
			var pos_s = center + Vector3i(x, h, corridor_width/2)
			gridmap.set_cell_item(pos_n, 0)
			gridmap.set_cell_item(pos_s, 0)
			_register_block(pos_n)
			_register_block(pos_s)

	# Side rooms off main corridors
	_build_side_room(center + Vector3i(15, 0, -15), 8, 8, wall_height)
	_build_side_room(center + Vector3i(-15, 0, -15), 8, 8, wall_height)
	_build_side_room(center + Vector3i(15, 0, 15), 8, 8, wall_height)
	_build_side_room(center + Vector3i(-15, 0, 15), 8, 8, wall_height)


## Helper: Build a simple rectangular building
func _build_simple_building(center: Vector3i, width: int, depth: int, height: int) -> void:
	"""Basic rectangular building with entrance"""
	for x in range(-width/2, width/2 + 1):
		for h in range(height):
			# North wall (with entrance)
			if abs(x) > 2 or h > 1:
				var pos = center + Vector3i(x, h, -depth/2)
				gridmap.set_cell_item(pos, 0)
				_register_block(pos)

			# South wall
			var pos_s = center + Vector3i(x, h, depth/2)
			gridmap.set_cell_item(pos_s, 0)
			_register_block(pos_s)

	for z in range(-depth/2, depth/2 + 1):
		for h in range(height):
			# East wall
			var pos_e = center + Vector3i(width/2, h, z)
			gridmap.set_cell_item(pos_e, 0)
			_register_block(pos_e)

			# West wall
			var pos_w = center + Vector3i(-width/2, h, z)
			gridmap.set_cell_item(pos_w, 0)
			_register_block(pos_w)


## Helper: Build a side room off a corridor
func _build_side_room(center: Vector3i, width: int, depth: int, height: int) -> void:
	"""Small room connected to corridor with single entrance"""
	for x in range(-width/2, width/2 + 1):
		for h in range(height):
			var pos_n = center + Vector3i(x, h, -depth/2)
			var pos_s = center + Vector3i(x, h, depth/2)
			if not (abs(x) < 2 and h < 2):  # Entrance gap
				gridmap.set_cell_item(pos_n, 0)
				_register_block(pos_n)
			gridmap.set_cell_item(pos_s, 0)
			_register_block(pos_s)

	for z in range(-depth/2, depth/2 + 1):
		for h in range(height):
			var pos_e = center + Vector3i(width/2, h, z)
			var pos_w = center + Vector3i(-width/2, h, z)
			gridmap.set_cell_item(pos_e, 0)
			gridmap.set_cell_item(pos_w, 0)
			_register_block(pos_e)
			_register_block(pos_w)


## Helper: Build a ramp leading to a platform
func _build_ramp_to_platform(start: Vector3i, direction: Vector3i, target_height: int) -> void:
	"""Build a ramp from ground to platform height"""
	for i in range(target_height * 2):
		var height = i / 2
		for w in range(-2, 3):  # Ramp width
			var lateral = Vector3i(-direction.z, 0, direction.x) * w
			var pos = start + direction * i + lateral + Vector3i(0, height, 0)
			gridmap.set_cell_item(pos, 0)
			_register_block(pos)


## Register block with health manager
func _register_block(grid_pos: Vector3i) -> void:
	var block_health_manager = get_tree().get_first_node_in_group("block_health")
	if block_health_manager:
		block_health_manager.call_deferred("register_block", grid_pos, 0)
