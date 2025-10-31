extends Node
## Builds large FPS-style structures at level startup
## Creates warehouses, arenas, fortifications, and compound buildings
## Uses intersection detection to avoid manually-placed terrain and other structures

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
var physics_query: PhysicsShapeQueryParameters3D = null
var box_shape: BoxShape3D = null


func _ready() -> void:
	if not enabled:
		return

	# Find GridMap
	gridmap = get_tree().get_first_node_in_group("gridmap")
	if not gridmap:
		push_error("StructureBuilder: Could not find GridMap!")
		return

	# Setup intersection detection
	box_shape = BoxShape3D.new()
	box_shape.size = Vector3(1.4, 1.4, 1.4)  # Slightly smaller than GridMap cell (1.5)
	physics_query = PhysicsShapeQueryParameters3D.new()
	physics_query.shape = box_shape
	physics_query.collide_with_areas = false
	physics_query.collide_with_bodies = true
	physics_query.collision_mask = 1  # Check collision layer 1 (default layer)

	# Wait for gridmap to initialize and any manually-placed terrain to be ready
	# Also wait for physics to be ready for collision queries
	await get_tree().physics_frame
	await get_tree().physics_frame

	# Build large FPS structures
	_build_all_structures()

	print("[StructureBuilder] Structures built with intersection detection")


func _build_all_structures() -> void:
	"""Create a variety of large structures optimized for FPS gameplay"""
	"""Following FPS design principles: 3 floor planes, 3m height increments, multiple paths"""

	# Major structures spaced across map
	_build_mega_arena(Vector3i(0, 0, 0))  # Central focal point with 3 levels
	_build_multi_tier_fortress(Vector3i(-80, 0, -80))  # NW: defensive structure
	_build_bridge_complex(Vector3i(80, 0, -80))  # NE: elevated bridge network
	_build_vertical_tower(Vector3i(-80, 0, 80))  # SW: tall vantage point
	_build_sprawling_compound(Vector3i(80, 0, 80))  # SE: horizontal complexity

	# Ring of medium towers around perimeter with bridges
	var tower_positions = [
		Vector3i(-60, 0, 0),   # West
		Vector3i(60, 0, 0),    # East
		Vector3i(0, 0, -60),   # North
		Vector3i(0, 0, 60),    # South
		Vector3i(-45, 0, -45), # NW intermediate
		Vector3i(45, 0, -45),  # NE intermediate
		Vector3i(-45, 0, 45),  # SW intermediate
		Vector3i(45, 0, 45),   # SE intermediate
	]

	for pos in tower_positions:
		_build_medium_tower(pos)

	# Interconnecting bridges between towers at various heights
	_build_bridge_between(Vector3i(-60, 0, 0), Vector3i(-45, 0, -45), 2)  # West to NW
	_build_bridge_between(Vector3i(-60, 0, 0), Vector3i(-45, 0, 45), 2)   # West to SW
	_build_bridge_between(Vector3i(60, 0, 0), Vector3i(45, 0, -45), 2)    # East to NE
	_build_bridge_between(Vector3i(60, 0, 0), Vector3i(45, 0, 45), 2)     # East to SE
	_build_bridge_between(Vector3i(0, 0, -60), Vector3i(-45, 0, -45), 4)  # North to NW (higher)
	_build_bridge_between(Vector3i(0, 0, -60), Vector3i(45, 0, -45), 4)   # North to NE (higher)
	_build_bridge_between(Vector3i(0, 0, 60), Vector3i(-45, 0, 45), 4)    # South to SW (higher)
	_build_bridge_between(Vector3i(0, 0, 60), Vector3i(45, 0, 45), 4)     # South to SE (higher)

	# Defensive wall networks creating navigation challenges
	_build_wall_network(Vector3i(-30, 0, -30), 40, 20)  # NW quadrant walls
	_build_wall_network(Vector3i(30, 0, -30), 35, 25)   # NE quadrant walls
	_build_wall_network(Vector3i(-30, 0, 30), 38, 22)   # SW quadrant walls
	_build_wall_network(Vector3i(30, 0, 30), 42, 18)    # SE quadrant walls

	# Maze sections for zombie pathfinding training
	_build_maze_section(Vector3i(-110, 0, 0), 25, 25)   # West maze
	_build_maze_section(Vector3i(110, 0, 0), 25, 25)    # East maze
	_build_maze_section(Vector3i(0, 0, -110), 25, 25)   # North maze
	_build_maze_section(Vector3i(0, 0, 110), 25, 25)    # South maze

	# Tall observation towers at strategic corner positions
	_build_tall_observation_tower(Vector3i(-100, 0, -100))  # NW corner
	_build_tall_observation_tower(Vector3i(100, 0, -100))   # NE corner
	_build_tall_observation_tower(Vector3i(-100, 0, 100))   # SW corner
	_build_tall_observation_tower(Vector3i(100, 0, 100))    # SE corner

	# Tapered climbing towers scattered in empty spaces for agent climbing training
	_build_tapered_climbing_tower(Vector3i(-90, 0, -50), 0)   # Variation 0
	_build_tapered_climbing_tower(Vector3i(90, 0, -50), 1)    # Variation 1
	_build_tapered_climbing_tower(Vector3i(-90, 0, 50), 2)    # Variation 2
	_build_tapered_climbing_tower(Vector3i(90, 0, 50), 0)     # Variation 0
	_build_tapered_climbing_tower(Vector3i(-50, 0, -90), 1)   # Variation 1
	_build_tapered_climbing_tower(Vector3i(50, 0, -90), 2)    # Variation 2
	_build_tapered_climbing_tower(Vector3i(-50, 0, 90), 0)    # Variation 0
	_build_tapered_climbing_tower(Vector3i(50, 0, 90), 1)     # Variation 1
	_build_tapered_climbing_tower(Vector3i(-70, 0, -30), 2)   # Variation 2
	_build_tapered_climbing_tower(Vector3i(70, 0, -30), 0)    # Variation 0
	_build_tapered_climbing_tower(Vector3i(-70, 0, 30), 1)    # Variation 1
	_build_tapered_climbing_tower(Vector3i(70, 0, 30), 2)     # Variation 2
	_build_tapered_climbing_tower(Vector3i(-30, 0, -70), 0)   # Variation 0
	_build_tapered_climbing_tower(Vector3i(30, 0, -70), 1)    # Variation 1
	_build_tapered_climbing_tower(Vector3i(-30, 0, 70), 2)    # Variation 2
	_build_tapered_climbing_tower(Vector3i(30, 0, 70), 0)     # Variation 0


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
				_place_block_safe(pos)

			# South wall (with large opening)
			if abs(x) > 6 or h > 2:
				var pos = center + Vector3i(x, h, depth/2)
				_place_block_safe(pos)

	for z in range(-depth/2, depth/2 + 1):
		for h in range(height):
			# East wall (with side door)
			if abs(z) > 4 or h > 2:
				var pos = center + Vector3i(width/2, h, z)
				_place_block_safe(pos)

			# West wall (with side door)
			if abs(z) > 4 or h > 2:
				var pos = center + Vector3i(-width/2, h, z)
				_place_block_safe(pos)

	# Interior pillars for cover
	for x in range(-width/2 + pillar_spacing, width/2, pillar_spacing):
		for z in range(-depth/2 + pillar_spacing, depth/2, pillar_spacing):
			for h in range(height - 1):
				var pos = center + Vector3i(x, h, z)
				_place_block_safe(pos)

	# Elevated catwalks around perimeter
	var catwalk_height = height - 2
	for x in range(-width/2 + 2, width/2 - 1):
		if abs(x) % 4 < 2:  # Gaps for movement
			var pos_n = center + Vector3i(x, catwalk_height, -depth/2 + 3)
			var pos_s = center + Vector3i(x, catwalk_height, depth/2 - 3)
			_place_block_safe(pos_n)
			_place_block_safe(pos_s)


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
				_place_block_safe(pos)

			# South wall
			var pos_s = center + Vector3i(i, h, outer_size/2)
			_place_block_safe(pos_s)

			# East wall
			var pos_e = center + Vector3i(outer_size/2, h, i)
			_place_block_safe(pos_e)

			# West wall
			var pos_w = center + Vector3i(-outer_size/2, h, i)
			_place_block_safe(pos_w)

	# Corner towers
	for corner in [Vector3i(-outer_size/2, 0, -outer_size/2),
				   Vector3i(outer_size/2, 0, -outer_size/2),
				   Vector3i(-outer_size/2, 0, outer_size/2),
				   Vector3i(outer_size/2, 0, outer_size/2)]:
		for h in range(rampart_height):
			# Tower pillars
			for offset in [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1)]:
				var pos = center + corner + offset + Vector3i(0, h, 0)
				_place_block_safe(pos)

		# Tower platform
		for x in range(4):
			for z in range(4):
				var pos = center + corner + Vector3i(x, rampart_height, z)
				_place_block_safe(pos)

	# Inner courtyard structure - elevated platforms for defense
	for side in [-inner_size/2, inner_size/2]:
		for i in range(-8, 9):
			if abs(i) < 4:  # Central gap
				continue
			for h in range(2):
				var pos_x = center + Vector3i(i, h + 1, side - 4 if side > 0 else side + 4)
				var pos_z = center + Vector3i(side - 4 if side > 0 else side + 4, h + 1, i)
				_place_block_safe(pos_x)
				_place_block_safe(pos_z)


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
						_place_block_safe(pos)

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
				_place_block_safe(pos1)
				_place_block_safe(pos2)

	# Central raised platform
	for x in range(-6, 7):
		for z in range(-6, 7):
			if abs(x) + abs(z) < 10:
				for tier in range(tiers):
					if abs(x) + abs(z) < 10 - tier * 3:
						var pos = center + Vector3i(x, tier + 1, z)
						_place_block_safe(pos)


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
				_place_block_safe(pos1)
				_place_block_safe(pos2)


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
				_place_block_safe(pos)

	# Platform floor
	for x in range(-platform_size/2, platform_size/2 + 1):
		for z in range(-platform_size/2, platform_size/2 + 1):
			var pos = center + Vector3i(x, platform_height, z)
			_place_block_safe(pos)

	# Protective railings with gaps for shooting
	for x in range(-platform_size/2, platform_size/2 + 1):
		if abs(x) % 3 != 0:  # Gaps for shooting
			var pos_n = center + Vector3i(x, platform_height + 1, -platform_size/2)
			var pos_s = center + Vector3i(x, platform_height + 1, platform_size/2)
			_place_block_safe(pos_n)
			_place_block_safe(pos_s)

	for z in range(-platform_size/2, platform_size/2 + 1):
		if abs(z) % 3 != 0:
			var pos_e = center + Vector3i(platform_size/2, platform_height + 1, z)
			var pos_w = center + Vector3i(-platform_size/2, platform_height + 1, z)
			_place_block_safe(pos_e)
			_place_block_safe(pos_w)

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
			_place_block_safe(pos_e)
			_place_block_safe(pos_w)

	# East-west cross corridor
	for x in range(-corridor_length, corridor_length + 1):
		for h in range(wall_height):
			var pos_n = center + Vector3i(x, h, -corridor_width/2)
			var pos_s = center + Vector3i(x, h, corridor_width/2)
			_place_block_safe(pos_n)
			_place_block_safe(pos_s)

	# Side rooms off main corridors
	_build_side_room(center + Vector3i(15, 0, -15), 8, 8, wall_height)
	_build_side_room(center + Vector3i(-15, 0, -15), 8, 8, wall_height)
	_build_side_room(center + Vector3i(15, 0, 15), 8, 8, wall_height)
	_build_side_room(center + Vector3i(-15, 0, 15), 8, 8, wall_height)


## Build a massive 3-tier central arena
func _build_mega_arena(center: Vector3i) -> void:
	"""Central focal point with 3 distinct floor planes following FPS design principles"""
	var size = 40

	# Ground level - outer ring with cover
	for angle in range(0, 360, 30):
		var rad = deg_to_rad(angle)
		var x = int(cos(rad) * (size / 2 - 2))
		var z = int(sin(rad) * (size / 2 - 2))
		# L-shaped cover points
		for i in range(4):
			for h in range(2):
				var pos = center + Vector3i(x + (i if angle % 90 == 0 else 0), h, z + (i if angle % 90 != 0 else 0))
				_place_block_safe(pos)

	# Mid-level platforms (3m up = 2 blocks)
	for angle in range(45, 360, 90):
		var rad = deg_to_rad(angle)
		var x = int(cos(rad) * 20)
		var z = int(sin(rad) * 20)
		# Large platform
		for dx in range(-5, 6):
			for dz in range(-5, 6):
				_place_block_safe(center + Vector3i(x + dx, 2, z + dz))
		# Railings
		for i in range(-5, 6):
			if abs(i) % 2 == 0:  # Gaps for shooting
				_place_block_safe(center + Vector3i(x + i, 3, z - 5))
				_place_block_safe(center + Vector3i(x + i, 3, z + 5))
				_place_block_safe(center + Vector3i(x - 5, 3, z + i))
				_place_block_safe(center + Vector3i(x + 5, 3, z + i))

	# High-level central tower (6m up = 4 blocks)
	for x in range(-4, 5):
		for z in range(-4, 5):
			if abs(x) + abs(z) < 6:
				_place_block_safe(center + Vector3i(x, 4, z))

	# Ramps to mid-level from ground (3 access points minimum)
	_build_wide_ramp(center + Vector3i(15, 0, 15), Vector3i(-1, 0, -1), 2, 3)
	_build_wide_ramp(center + Vector3i(-15, 0, 15), Vector3i(1, 0, -1), 2, 3)
	_build_wide_ramp(center + Vector3i(15, 0, -15), Vector3i(-1, 0, 1), 2, 3)

	# Stairs from mid to high
	_build_stairs(center + Vector3i(-2, 2, -2), Vector3i(1, 0, 1), 2)


## Build a multi-tier fortress with defensive positions
func _build_multi_tier_fortress(center: Vector3i) -> void:
	"""Defensive structure with 3 floor planes and vantage points"""
	var base_size = 35

	# Ground floor - thick walls with 3 entrances
	for i in range(-base_size/2, base_size/2 + 1):
		for h in range(3):
			# North wall
			if abs(i) > 5 or h > 1:  # Wide entrance
				_place_block_safe(center + Vector3i(i, h, -base_size/2))
			# South wall
			if abs(i) > 8 or h > 1:  # Another entrance
				_place_block_safe(center + Vector3i(i, h, base_size/2))
			# East wall
			_place_block_safe(center + Vector3i(base_size/2, h, i))
			# West wall (third entrance)
			if abs(i) > 5 or h > 1:
				_place_block_safe(center + Vector3i(-base_size/2, h, i))

	# Mid-level rampart (3m = 2 blocks up)
	for side in [-base_size/2 + 2, base_size/2 - 2]:
		for i in range(-base_size/2 + 2, base_size/2 - 1):
			# Create walkable rampart
			_place_block_safe(center + Vector3i(i, 3, side))
			_place_block_safe(center + Vector3i(side, 3, i))
			# Crenellations (gaps for firing)
			if abs(i) % 4 < 2:
				_place_block_safe(center + Vector3i(i, 4, side))
				_place_block_safe(center + Vector3i(side, 4, i))

	# Corner towers (6m = 4 blocks up)
	for corner in [Vector3i(-base_size/2, 0, -base_size/2),
				   Vector3i(base_size/2, 0, -base_size/2),
				   Vector3i(-base_size/2, 0, base_size/2),
				   Vector3i(base_size/2, 0, base_size/2)]:
		# Tower base
		for x in range(4):
			for z in range(4):
				for h in range(5):
					_place_block_safe(center + corner + Vector3i(x, h, z))
		# Tower platform
		for x in range(-1, 6):
			for z in range(-1, 6):
				_place_block_safe(center + corner + Vector3i(x, 5, z))

	# Interior cover - ground level
	for x in range(-8, 9, 8):
		for z in range(-8, 9, 8):
			if x != 0 or z != 0:
				for dx in range(-2, 3):
					for dz in range(-2, 3):
						if abs(dx) + abs(dz) < 4:
							_place_block_safe(center + Vector3i(x + dx, 0, z + dz))

	# Ramps to ramparts (4 access points)
	_build_wide_ramp(center + Vector3i(-10, 0, 0), Vector3i(0, 0, 1), 3, 3)
	_build_wide_ramp(center + Vector3i(10, 0, 0), Vector3i(0, 0, -1), 3, 3)
	_build_wide_ramp(center + Vector3i(0, 0, -10), Vector3i(1, 0, 0), 3, 3)
	_build_wide_ramp(center + Vector3i(0, 0, 10), Vector3i(-1, 0, 0), 3, 3)


## Build an elevated bridge network
func _build_bridge_complex(center: Vector3i) -> void:
	"""Network of elevated bridges connecting platforms at 3m height"""

	# Four anchor platforms
	var platforms = [
		Vector3i(-20, 0, -20),
		Vector3i(20, 0, -20),
		Vector3i(-20, 0, 20),
		Vector3i(20, 0, 20)
	]

	for platform_pos in platforms:
		var pos = center + platform_pos
		# Platform base (3m = 2 blocks up)
		for x in range(-6, 7):
			for z in range(-6, 7):
				_place_block_safe(pos + Vector3i(x, 2, z))

		# Railings with firing gaps
		for i in range(-6, 7):
			if abs(i) % 3 != 0:
				_place_block_safe(pos + Vector3i(i, 3, -6))
				_place_block_safe(pos + Vector3i(i, 3, 6))
				_place_block_safe(pos + Vector3i(-6, 3, i))
				_place_block_safe(pos + Vector3i(6, 3, i))

		# Support pillars
		for x in [-4, 0, 4]:
			for z in [-4, 0, 4]:
				if x != 0 or z != 0:
					for h in range(2):
						_place_block_safe(pos + Vector3i(x, h, z))

	# Bridges connecting platforms (4-wide for good flow)
	# North-South bridges
	for x in range(-2, 3):
		for z in range(-14, 15):
			_place_block_safe(center + Vector3i(-20 + x, 2, z))  # West bridge
			_place_block_safe(center + Vector3i(20 + x, 2, z))  # East bridge

	# East-West bridges
	for z in range(-2, 3):
		for x in range(-14, 15):
			_place_block_safe(center + Vector3i(x, 2, -20 + z))  # North bridge
			_place_block_safe(center + Vector3i(x, 2, 20 + z))  # South bridge

	# Center elevated platform
	for x in range(-5, 6):
		for z in range(-5, 6):
			_place_block_safe(center + Vector3i(x, 4, z))

	# Ramps up to platforms (multiple access points)
	_build_wide_ramp(center + Vector3i(-30, 0, -20), Vector3i(1, 0, 0), 3, 2)
	_build_wide_ramp(center + Vector3i(30, 0, -20), Vector3i(-1, 0, 0), 3, 2)
	_build_wide_ramp(center + Vector3i(-30, 0, 20), Vector3i(1, 0, 0), 3, 2)
	_build_wide_ramp(center + Vector3i(30, 0, 20), Vector3i(-1, 0, 0), 3, 2)


## Build a vertical tower for sniping/vantage
func _build_vertical_tower(center: Vector3i) -> void:
	"""Tall structure with 3 distinct viewing levels"""
	var tower_size = 10

	# Base structure (solid)
	for x in range(-tower_size, tower_size + 1):
		for z in range(-tower_size, tower_size + 1):
			for h in range(2):
				_place_block_safe(center + Vector3i(x, h, z))

	# Central shaft walls
	for h in range(2, 12):
		for i in range(-tower_size, tower_size + 1):
			# Hollow interior
			if h < 10 or abs(i) > 2:
				_place_block_safe(center + Vector3i(i, h, -tower_size))
				_place_block_safe(center + Vector3i(i, h, tower_size))
				_place_block_safe(center + Vector3i(-tower_size, h, i))
				_place_block_safe(center + Vector3i(tower_size, h, i))

	# Level 1 platform (3m = h:2)
	for x in range(-tower_size + 2, tower_size - 1):
		for z in range(-tower_size + 2, tower_size - 1):
			_place_block_safe(center + Vector3i(x, 4, z))

	# Level 2 platform (6m = h:4)
	for x in range(-tower_size + 4, tower_size - 3):
		for z in range(-tower_size + 4, tower_size - 3):
			_place_block_safe(center + Vector3i(x, 7, z))

	# Level 3 platform (9m = h:6)
	for x in range(-6, 7):
		for z in range(-6, 7):
			_place_block_safe(center + Vector3i(x, 10, z))

	# Stairs spiraling up
	_build_spiral_stairs(center, 10)

	# Firing slits at each level
	for h in [4, 7, 10]:
		for angle in range(0, 360, 45):
			var rad = deg_to_rad(angle)
			var x = int(cos(rad) * tower_size)
			var z = int(sin(rad) * tower_size)
			# Create 2-wide firing slit
			_place_block_safe(center + Vector3i(x, h + 1, z))


## Build a sprawling horizontal compound
func _build_sprawling_compound(center: Vector3i) -> void:
	"""Large complex with multiple interconnected rooms and courtyards"""

	# Main hall (large)
	_build_hall(center + Vector3i(-20, 0, 0), 25, 15, 4)

	# Side buildings
	_build_hall(center + Vector3i(15, 0, -15), 12, 12, 3)
	_build_hall(center + Vector3i(15, 0, 15), 12, 12, 3)

	# Elevated walkway connecting buildings (3m up)
	for x in range(-10, 20):
		for z in range(-2, 3):
			_place_block_safe(center + Vector3i(x, 2, z))

	# Cover in central courtyard
	for x in range(-5, 6, 5):
		for z in range(-5, 6, 5):
			if x != 0 or z != 0:
				for dx in range(-2, 3):
					for dz in range(-2, 3):
						if abs(dx) + abs(dz) < 3:
							_place_block_safe(center + Vector3i(x + dx, 0, z + dz))

	# Watchtower (small elevated position)
	for x in range(-2, 3):
		for z in range(-2, 3):
			for h in range(5):
				_place_block_safe(center + Vector3i(x, h, z))
	for x in range(-3, 4):
		for z in range(-3, 4):
			_place_block_safe(center + Vector3i(x, 5, z))

	# Ramps to elevated walkway
	_build_wide_ramp(center + Vector3i(-15, 0, 0), Vector3i(1, 0, 0), 3, 2)
	_build_wide_ramp(center + Vector3i(25, 0, 0), Vector3i(-1, 0, 0), 3, 2)


## Build a raised walkway/bridge
func _build_raised_walkway(start: Vector3i, direction: Vector3i, length: int) -> void:
	"""Elevated walkway for connections between structures"""
	var height = 2  # 3m up

	# Walkway platform (5-wide for good flow)
	for i in range(length):
		for w in range(-2, 3):
			var lateral = Vector3i(-direction.z, 0, direction.x) * w
			_place_block_safe(start + direction * i + lateral + Vector3i(0, height, 0))

		# Support pillars every 6 blocks
		if i % 6 == 0:
			for h in range(height):
				_place_block_safe(start + direction * i + Vector3i(0, h, 0))


## Build a medium tower (3-4 levels)
func _build_medium_tower(center: Vector3i) -> void:
	"""Medium height tower with multiple platforms for sniping and traversal"""
	var base_size = 6

	# Solid base
	for x in range(-base_size, base_size + 1):
		for z in range(-base_size, base_size + 1):
			_place_block_safe(center + Vector3i(x, 0, z))

	# Hollow tower shaft
	for h in range(1, 8):
		for i in range(-base_size, base_size + 1):
			# Walls only, hollow interior
			_place_block_safe(center + Vector3i(i, h, -base_size))
			_place_block_safe(center + Vector3i(i, h, base_size))
			_place_block_safe(center + Vector3i(-base_size, h, i))
			_place_block_safe(center + Vector3i(base_size, h, i))

	# Platform at 3m (h:2)
	for x in range(-base_size + 1, base_size):
		for z in range(-base_size + 1, base_size):
			_place_block_safe(center + Vector3i(x, 2, z))

	# Platform at 6m (h:4)
	for x in range(-4, 5):
		for z in range(-4, 5):
			_place_block_safe(center + Vector3i(x, 4, z))

	# Top platform at 9m (h:6)
	for x in range(-3, 4):
		for z in range(-3, 4):
			_place_block_safe(center + Vector3i(x, 6, z))

	# Railings on platforms with firing gaps
	for h in [3, 5, 7]:
		for i in range(-base_size + 1, base_size):
			if abs(i) % 3 != 0:  # Gaps every 3 blocks
				_place_block_safe(center + Vector3i(i, h, -base_size + 1))
				_place_block_safe(center + Vector3i(i, h, base_size - 1))
				_place_block_safe(center + Vector3i(-base_size + 1, h, i))
				_place_block_safe(center + Vector3i(base_size - 1, h, i))

	# Internal stairs
	_build_stairs(center + Vector3i(2, 0, 2), Vector3i(0, 0, -1), 3)
	_build_stairs(center + Vector3i(2, 2, -2), Vector3i(-1, 0, 0), 2)
	_build_stairs(center + Vector3i(-2, 4, -2), Vector3i(0, 0, 1), 2)


## Build a bridge connecting two points
func _build_bridge_between(start: Vector3i, end: Vector3i, height: int) -> void:
	"""Build a bridge from start to end position at specified height"""
	var direction = end - start
	var distance = int(sqrt(direction.x * direction.x + direction.z * direction.z))

	if distance < 5:
		return  # Too short to bridge

	# Normalize direction
	var step_x = float(direction.x) / distance
	var step_z = float(direction.z) / distance

	# Build bridge (3-wide)
	for i in range(distance):
		var current_x = int(start.x + step_x * i)
		var current_z = int(start.z + step_z * i)

		# Bridge floor
		for w in range(-1, 2):
			var offset_x = int(-step_z * w)
			var offset_z = int(step_x * w)
			_place_block_safe(Vector3i(current_x + offset_x, height, current_z + offset_z))

		# Railings every other block
		if i % 2 == 0:
			var offset_x = int(-step_z * 2)
			var offset_z = int(step_x * 2)
			_place_block_safe(Vector3i(current_x + offset_x, height + 1, current_z + offset_z))
			_place_block_safe(Vector3i(current_x - offset_x, height + 1, current_z - offset_z))

		# Support pillars every 8 blocks
		if i % 8 == 0:
			for h in range(height):
				_place_block_safe(Vector3i(current_x, h, current_z))


## Build a wall network for navigation challenges
func _build_wall_network(center: Vector3i, size: int, segments: int) -> void:
	"""Create interconnected walls forcing navigation around obstacles"""

	# Random but deterministic wall placement
	var rng_seed = abs(center.x * 1000 + center.z)
	var pseudo_rand = rng_seed

	for i in range(segments):
		pseudo_rand = (pseudo_rand * 1103515245 + 12345) % 2147483648
		var wall_type = pseudo_rand % 3

		var offset_x = ((pseudo_rand % (size - 10)) - (size - 10) / 2)
		pseudo_rand = (pseudo_rand * 1103515245 + 12345) % 2147483648
		var offset_z = ((pseudo_rand % (size - 10)) - (size - 10) / 2)

		var pos = center + Vector3i(offset_x, 0, offset_z)

		if wall_type == 0:
			# Horizontal wall segment
			for x in range(-6, 7):
				if abs(x) > 2:  # Leave gap in middle
					for h in range(3):
						_place_block_safe(pos + Vector3i(x, h, 0))
		elif wall_type == 1:
			# Vertical wall segment
			for z in range(-6, 7):
				if abs(z) > 2:  # Leave gap in middle
					for h in range(3):
						_place_block_safe(pos + Vector3i(0, h, z))
		else:
			# L-shaped corner
			for offset in range(-4, 5):
				for h in range(2):
					_place_block_safe(pos + Vector3i(offset, h, 0))
					_place_block_safe(pos + Vector3i(0, h, offset))


## Build a maze section for pathfinding training
func _build_maze_section(center: Vector3i, width: int, depth: int) -> void:
	"""Create a maze with corridors, dead ends, and multiple paths"""
	var wall_height = 3

	# Outer boundary
	for i in range(-width/2, width/2 + 1):
		for h in range(wall_height):
			_place_block_safe(center + Vector3i(i, h, -depth/2))
			_place_block_safe(center + Vector3i(i, h, depth/2))

	for i in range(-depth/2, depth/2 + 1):
		for h in range(wall_height):
			_place_block_safe(center + Vector3i(-width/2, h, i))
			_place_block_safe(center + Vector3i(width/2, h, i))

	# Internal maze walls (deterministic pattern)
	var pseudo_rand = abs(center.x * 1000 + center.z)

	# Create grid of possible walls
	for maze_x in range(-width/2 + 4, width/2 - 3, 6):
		for maze_z in range(-depth/2 + 4, depth/2 - 3, 6):
			pseudo_rand = (pseudo_rand * 1103515245 + 12345) % 2147483648
			var wall_dir = pseudo_rand % 4

			# Build wall segment in random direction
			for wall_segment in range(5):
				for h in range(wall_height):
					if wall_dir == 0:  # North
						_place_block_safe(center + Vector3i(maze_x, h, maze_z - wall_segment))
					elif wall_dir == 1:  # East
						_place_block_safe(center + Vector3i(maze_x + wall_segment, h, maze_z))
					elif wall_dir == 2:  # South
						_place_block_safe(center + Vector3i(maze_x, h, maze_z + wall_segment))
					else:  # West
						_place_block_safe(center + Vector3i(maze_x - wall_segment, h, maze_z))

	# Create some openings for multiple paths
	for entrance_count in range(3):
		pseudo_rand = (pseudo_rand * 1103515245 + 12345) % 2147483648
		var opening_x = ((pseudo_rand % (width - 6)) - (width - 6) / 2)
		pseudo_rand = (pseudo_rand * 1103515245 + 12345) % 2147483648
		var opening_z = ((pseudo_rand % (depth - 6)) - (depth - 6) / 2)

		# Clear small area for path
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				for h in range(wall_height):
					var clear_pos = center + Vector3i(opening_x + dx, h, opening_z + dz)
					# Don't clear outer walls
					if abs(opening_x + dx) < width/2 - 1 and abs(opening_z + dz) < depth/2 - 1:
						pass  # Would need to remove block - skip for now


## Build a tall observation tower
func _build_tall_observation_tower(center: Vector3i) -> void:
	"""Very tall tower for long-range observation"""
	var base_size = 8
	var tower_height = 15

	# Wide solid base
	for x in range(-base_size, base_size + 1):
		for z in range(-base_size, base_size + 1):
			for h in range(3):
				_place_block_safe(center + Vector3i(x, h, z))

	# Narrowing tower shaft
	for h in range(3, tower_height):
		var current_size = max(3, base_size - (h / 3))
		for i in range(-current_size, current_size + 1):
			# Hollow walls
			_place_block_safe(center + Vector3i(i, h, -current_size))
			_place_block_safe(center + Vector3i(i, h, current_size))
			_place_block_safe(center + Vector3i(-current_size, h, i))
			_place_block_safe(center + Vector3i(current_size, h, i))

	# Platforms at intervals
	for platform_h in [5, 8, 11, 14]:
		var platform_size = max(4, base_size - (platform_h / 3))
		for x in range(-platform_size, platform_size + 1):
			for z in range(-platform_size, platform_size + 1):
				_place_block_safe(center + Vector3i(x, platform_h, z))

		# Railings
		for i in range(-platform_size, platform_size + 1):
			if abs(i) % 3 != 0:
				_place_block_safe(center + Vector3i(i, platform_h + 1, -platform_size))
				_place_block_safe(center + Vector3i(i, platform_h + 1, platform_size))
				_place_block_safe(center + Vector3i(-platform_size, platform_h + 1, i))
				_place_block_safe(center + Vector3i(platform_size, platform_h + 1, i))

	# Spiral staircase
	_build_spiral_stairs(center, tower_height)

	# Top observation deck
	for x in range(-5, 6):
		for z in range(-5, 6):
			_place_block_safe(center + Vector3i(x, tower_height, z))


## Helper: Build a hall/room structure
func _build_hall(center: Vector3i, width: int, depth: int, height: int) -> void:
	"""Large rectangular hall with 3 entrances"""
	for x in range(-width/2, width/2 + 1):
		for h in range(height):
			# North wall (entrance)
			if abs(x) > 3 or h > 1:
				_place_block_safe(center + Vector3i(x, h, -depth/2))
			# South wall
			_place_block_safe(center + Vector3i(x, h, depth/2))

	for z in range(-depth/2, depth/2 + 1):
		for h in range(height):
			# East wall (entrance)
			if abs(z) > 3 or h > 1:
				_place_block_safe(center + Vector3i(width/2, h, z))
			# West wall (entrance)
			if abs(z) > 3 or h > 1:
				_place_block_safe(center + Vector3i(-width/2, h, z))


## Helper: Build wide ramps for smooth vertical flow
func _build_wide_ramp(start: Vector3i, direction: Vector3i, width: int, target_height: int) -> void:
	"""Wide ramp following FPS design principles"""
	var length = target_height * 3  # Gentle slope
	for i in range(length):
		var current_height = i / 3
		for w in range(-width, width + 1):
			var lateral = Vector3i(-direction.z, 0, direction.x) * w
			_place_block_safe(start + direction * i + lateral + Vector3i(0, current_height, 0))


## Helper: Build stairs between levels
func _build_stairs(start: Vector3i, direction: Vector3i, height: int) -> void:
	"""Staircase for vertical movement"""
	for i in range(height * 2):
		var h = i / 2
		for w in range(-1, 2):  # 3-wide stairs
			var lateral = Vector3i(-direction.z, 0, direction.x) * w
			_place_block_safe(start + direction * i + lateral + Vector3i(0, h, 0))


## Helper: Build spiral stairs around tower
func _build_spiral_stairs(center: Vector3i, height: int) -> void:
	"""Spiral staircase for tower ascent"""
	var radius = 7
	for h in range(height):
		var angle = h * 30  # 30 degrees per step
		var rad = deg_to_rad(angle)
		var x = int(cos(rad) * radius)
		var z = int(sin(rad) * radius)
		# 2-wide stairs
		_place_block_safe(center + Vector3i(x, h, z))
		_place_block_safe(center + Vector3i(x + 1, h, z))


## Helper: Build a simple rectangular building
func _build_simple_building(center: Vector3i, width: int, depth: int, height: int) -> void:
	"""Basic rectangular building with entrance"""
	for x in range(-width/2, width/2 + 1):
		for h in range(height):
			# North wall (with entrance)
			if abs(x) > 2 or h > 1:
				var pos = center + Vector3i(x, h, -depth/2)
				_place_block_safe(pos)

			# South wall
			var pos_s = center + Vector3i(x, h, depth/2)
			_place_block_safe(pos_s)

	for z in range(-depth/2, depth/2 + 1):
		for h in range(height):
			# East wall
			var pos_e = center + Vector3i(width/2, h, z)
			_place_block_safe(pos_e)

			# West wall
			var pos_w = center + Vector3i(-width/2, h, z)
			_place_block_safe(pos_w)


## Helper: Build a side room off a corridor
func _build_side_room(center: Vector3i, width: int, depth: int, height: int) -> void:
	"""Small room connected to corridor with single entrance"""
	for x in range(-width/2, width/2 + 1):
		for h in range(height):
			var pos_n = center + Vector3i(x, h, -depth/2)
			var pos_s = center + Vector3i(x, h, depth/2)
			if not (abs(x) < 2 and h < 2):  # Entrance gap
				_place_block_safe(pos_n)
			_place_block_safe(pos_s)

	for z in range(-depth/2, depth/2 + 1):
		for h in range(height):
			var pos_e = center + Vector3i(width/2, h, z)
			var pos_w = center + Vector3i(-width/2, h, z)
			_place_block_safe(pos_e)
			_place_block_safe(pos_w)


## Helper: Build a ramp leading to a platform
func _build_ramp_to_platform(start: Vector3i, direction: Vector3i, target_height: int) -> void:
	"""Build a ramp from ground to platform height"""
	for i in range(target_height * 2):
		var height = i / 2
		for w in range(-2, 3):  # Ramp width
			var lateral = Vector3i(-direction.z, 0, direction.x) * w
			var pos = start + direction * i + lateral + Vector3i(0, height, 0)
			_place_block_safe(pos)


## Check if a world position is occupied by collision bodies
func _is_position_occupied(world_pos: Vector3) -> bool:
	"""Check if placing a block here would intersect with existing collision bodies"""
	var space_state := get_tree().root.get_world_3d().direct_space_state
	if not space_state:
		return false  # Can't check, assume clear

	# Position the query shape at the world position
	physics_query.transform = Transform3D(Basis(), world_pos)

	# Check for intersections
	var result := space_state.intersect_shape(physics_query, 1)  # Only need to know if ANY collision exists
	return not result.is_empty()


## Place a block only if the space is clear
func _place_block_safe(grid_pos: Vector3i) -> bool:
	"""Place a block only if the GridMap cell is empty and no collision bodies are in the way"""
	# Check if GridMap cell already occupied
	if gridmap.get_cell_item(grid_pos) != GridMap.INVALID_CELL_ITEM:
		return false  # Cell already has a block

	# Convert grid position to world position
	var world_pos := gridmap.map_to_local(grid_pos)

	# Check for collision bodies (elevation platforms, etc.)
	if _is_position_occupied(world_pos):
		return false  # Space occupied by collision body

	# Space is clear - place the block
	gridmap.set_cell_item(grid_pos, 0)
	_register_block(grid_pos)
	return true


## Build a tapered climbing tower with variations
func _build_tapered_climbing_tower(center: Vector3i, variation: int) -> void:
	"""Tapered tower (wider at base, narrower at top) designed for agent climbing training"""
	var tower_height: int
	var base_size: int
	var taper_rate: float
	var has_platforms: bool
	var has_steps: bool

	# Three variations with different characteristics
	match variation:
		0:  # Tall and gradual taper
			tower_height = 18
			base_size = 12
			taper_rate = 0.5
			has_platforms = true
			has_steps = false
		1:  # Medium height with steeper taper and steps
			tower_height = 14
			base_size = 10
			taper_rate = 0.65
			has_platforms = false
			has_steps = true
		2:  # Shorter with very wide base and stepped sides
			tower_height = 12
			base_size = 14
			taper_rate = 0.8
			has_platforms = true
			has_steps = true
		_:
			tower_height = 15
			base_size = 11
			taper_rate = 0.6
			has_platforms = false
			has_steps = false

	# Build tapered pyramid from ground up
	for h in range(tower_height):
		# Calculate size at this height (linear taper)
		var current_size: int = max(2, int(base_size - (float(h) * taper_rate)))

		# Build the outer shell at this level
		for x in range(-current_size, current_size + 1):
			for z in range(-current_size, current_size + 1):
				# Determine if this position should have a block
				var is_edge: bool = (abs(x) == current_size or abs(z) == current_size)
				var is_corner: bool = (abs(x) == current_size and abs(z) == current_size)

				# Solid base for first 2 levels
				if h < 2:
					_place_block_safe(center + Vector3i(x, h, z))
				# Stepped exterior on sides (helps climbing)
				elif has_steps and is_edge and not is_corner:
					# Create step pattern every 2 blocks height
					if h % 2 == 0 or abs(x) % 2 == h % 2 or abs(z) % 2 == h % 2:
						_place_block_safe(center + Vector3i(x, h, z))
				# Just corners and edges (hollow interior)
				elif is_edge:
					_place_block_safe(center + Vector3i(x, h, z))

		# Add platforms at intervals for variation 0 and 2
		if has_platforms and h > 3 and h % 4 == 0 and current_size > 3:
			var platform_size: int = current_size - 2
			for x in range(-platform_size, platform_size + 1):
				for z in range(-platform_size, platform_size + 1):
					_place_block_safe(center + Vector3i(x, h, z))

			# Railings on platform with gaps
			for i in range(-platform_size, platform_size + 1):
				if abs(i) % 3 != 0:  # Gaps for movement
					_place_block_safe(center + Vector3i(i, h + 1, -platform_size))
					_place_block_safe(center + Vector3i(i, h + 1, platform_size))
					_place_block_safe(center + Vector3i(-platform_size, h + 1, i))
					_place_block_safe(center + Vector3i(platform_size, h + 1, i))

	# Top platform cap
	var top_size: int = max(2, int(base_size - (float(tower_height) * taper_rate)))
	for x in range(-top_size, top_size + 1):
		for z in range(-top_size, top_size + 1):
			_place_block_safe(center + Vector3i(x, tower_height, z))

	# Add external stairs/ramps for variation 1 and 2
	if has_steps:
		# Winding external staircase
		for h in range(0, tower_height - 2):
			var current_size: int = max(3, int(base_size - (float(h) * taper_rate)))
			var angle: int = h * 25  # Spiral around tower
			var rad: float = deg_to_rad(angle)
			var stair_x: int = int(cos(rad) * (current_size + 1))
			var stair_z: int = int(sin(rad) * (current_size + 1))

			# Place stair blocks protruding from tower
			_place_block_safe(center + Vector3i(stair_x, h, stair_z))
			# Make stairs 2-wide for easier climbing
			if abs(stair_x) > abs(stair_z):
				_place_block_safe(center + Vector3i(stair_x, h, stair_z + 1 if stair_z >= 0 else stair_z - 1))
			else:
				_place_block_safe(center + Vector3i(stair_x + 1 if stair_x >= 0 else stair_x - 1, h, stair_z))


## Register block with health manager
func _register_block(grid_pos: Vector3i) -> void:
	var block_health_manager = get_tree().get_first_node_in_group("block_health")
	if block_health_manager:
		block_health_manager.call_deferred("register_block", grid_pos, 0)
