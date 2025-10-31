extends Object
## Static utility class for procedurally generating StructureTemplate instances
## Converts hardcoded structure logic into parameterized template generators

class_name StructureGenerator

# Preload StructureTemplate
const StructureTemplate = preload("res://scripts/environment/structure_template.gd")


## Generate a vertical tower with multiple levels
## params: {
##   "base_size": int (default 10),
##   "height": int (default 12),
##   "num_levels": int (default 3),
##   "has_stairs": bool (default true)
## }
static func generate_vertical_tower(params: Dictionary = {}) -> StructureTemplate:
	var template := StructureTemplate.new()
	template.template_name = "Vertical Tower"

	# Parse parameters with defaults
	var base_size: int = params.get("base_size", 10)
	var height: int = params.get("height", 12)
	var num_levels: int = params.get("num_levels", 3)
	var has_stairs: bool = params.get("has_stairs", true)

	template.size = Vector3i(base_size * 2, height, base_size * 2)
	template.tags = ["tower", "multi_level", "sniper", "vertical"]
	template.min_spacing = 25.0
	template.spawn_weight = 1.2

	# Solid base (first 2 levels)
	for x in range(-base_size, base_size + 1):
		for z in range(-base_size, base_size + 1):
			for h in range(2):
				template.add_block(Vector3i(x, h, z), 0)

	# Hollow tower shaft with walls
	for h in range(2, height):
		for i in range(-base_size, base_size + 1):
			template.add_block(Vector3i(i, h, -base_size), 0)
			template.add_block(Vector3i(i, h, base_size), 0)
			template.add_block(Vector3i(-base_size, h, i), 0)
			template.add_block(Vector3i(base_size, h, i), 0)

	# Platforms at regular intervals (3m = 2 blocks)
	var level_spacing: int = height / num_levels
	for level in range(1, num_levels + 1):
		var level_height: int = level * level_spacing
		if level_height >= height:
			level_height = height - 2

		var platform_size: int = base_size - (level * 2)
		if platform_size < 3:
			platform_size = 3

		# Platform floor
		for x in range(-platform_size, platform_size + 1):
			for z in range(-platform_size, platform_size + 1):
				template.add_block(Vector3i(x, level_height, z), 0)

		# Railings with firing gaps
		for i in range(-platform_size, platform_size + 1):
			if abs(i) % 3 != 0:  # Gaps every 3 blocks
				template.add_block(Vector3i(i, level_height + 1, -platform_size), 0)
				template.add_block(Vector3i(i, level_height + 1, platform_size), 0)
				template.add_block(Vector3i(-platform_size, level_height + 1, i), 0)
				template.add_block(Vector3i(platform_size, level_height + 1, i), 0)

		# Add connection points at each level
		template.add_connection_point(Vector3i(base_size, level_height, 0), Vector3i.RIGHT, level_height, 3)
		template.add_connection_point(Vector3i(-base_size, level_height, 0), Vector3i.LEFT, level_height, 3)
		template.add_connection_point(Vector3i(0, level_height, base_size), Vector3i.BACK, level_height, 3)
		template.add_connection_point(Vector3i(0, level_height, -base_size), Vector3i.FORWARD, level_height, 3)

	# Add internal stairs if requested
	if has_stairs:
		_add_spiral_stairs_to_template(template, Vector3i.ZERO, height, base_size - 2)

	return template


## Generate a bridge/walkway section
## params: {
##   "length": int (default 20),
##   "width": int (default 3),
##   "height": int (default 2),
##   "has_railings": bool (default true)
## }
static func generate_bridge_section(params: Dictionary = {}) -> StructureTemplate:
	var template := StructureTemplate.new()
	template.template_name = "Bridge Section"

	var length: int = params.get("length", 20)
	var width: int = params.get("width", 3)
	var height: int = params.get("height", 2)
	var has_railings: bool = params.get("has_railings", true)

	template.size = Vector3i(length, height + 2, width)
	template.tags = ["bridge", "connection", "elevated"]
	template.min_spacing = 10.0
	template.spawn_weight = 0.8

	# Bridge floor
	for x in range(length):
		for z in range(-width/2, width/2 + 1):
			template.add_block(Vector3i(x, height, z), 0)

	# Railings
	if has_railings:
		for x in range(length):
			if x % 2 == 0:  # Gaps for shooting
				template.add_block(Vector3i(x, height + 1, -width/2 - 1), 0)
				template.add_block(Vector3i(x, height + 1, width/2 + 1), 0)

	# Support pillars every 8 blocks
	for x in range(0, length, 8):
		for h in range(height):
			template.add_block(Vector3i(x, h, 0), 0)

	# Connection points at ends
	template.add_connection_point(Vector3i(0, height, 0), Vector3i.LEFT, height, width)
	template.add_connection_point(Vector3i(length - 1, height, 0), Vector3i.RIGHT, height, width)

	return template


## Generate an interior building with rooms and cover
## params: {
##   "width": int (default 25),
##   "depth": int (default 20),
##   "height": int (default 4),
##   "has_rooms": bool (default true)
## }
static func generate_interior_building(params: Dictionary = {}) -> StructureTemplate:
	var template := StructureTemplate.new()
	template.template_name = "Interior Building"

	var width: int = params.get("width", 25)
	var depth: int = params.get("depth", 20)
	var height: int = params.get("height", 4)
	var has_rooms: bool = params.get("has_rooms", true)

	template.size = Vector3i(width, height, depth)
	template.tags = ["building", "interior", "cover", "close_combat"]
	template.min_spacing = 30.0
	template.spawn_weight = 1.0

	# Perimeter walls with entrances
	for x in range(-width/2, width/2 + 1):
		for h in range(height):
			# North wall (with large entrance)
			if abs(x) > 6 or h > 2:
				template.add_block(Vector3i(x, h, -depth/2), 0)
			# South wall (with entrance)
			if abs(x) > 6 or h > 2:
				template.add_block(Vector3i(x, h, depth/2), 0)

	for z in range(-depth/2, depth/2 + 1):
		for h in range(height):
			# East wall (with side door)
			if abs(z) > 4 or h > 2:
				template.add_block(Vector3i(width/2, h, z), 0)
			# West wall (with side door)
			if abs(z) > 4 or h > 2:
				template.add_block(Vector3i(-width/2, h, z), 0)

	# Define interior space for cover generation
	template.add_interior_space(
		Vector3i(-width/2 + 2, 0, -depth/2 + 2),
		Vector3i(width/2 - 2, height - 1, depth/2 - 2),
		0.3,  # 30% cover density
		8     # Pillar spacing
	)

	# Add connection points at mid-height
	var mid_height: int = height / 2
	template.add_connection_point(Vector3i(width/2, mid_height, 0), Vector3i.RIGHT, mid_height, 4)
	template.add_connection_point(Vector3i(-width/2, mid_height, 0), Vector3i.LEFT, mid_height, 4)

	return template


## Generate a fortress/bunker with defensive positions
## params: {
##   "size": int (default 35),
##   "wall_height": int (default 4),
##   "has_towers": bool (default true)
## }
static func generate_fortress(params: Dictionary = {}) -> StructureTemplate:
	var template := StructureTemplate.new()
	template.template_name = "Fortress"

	var size: int = params.get("size", 35)
	var wall_height: int = params.get("wall_height", 4)
	var has_towers: bool = params.get("has_towers", true)

	template.size = Vector3i(size, wall_height + 3, size)
	template.tags = ["fortress", "defensive", "multi_level", "tactical"]
	template.min_spacing = 40.0
	template.spawn_weight = 0.9

	# Outer perimeter walls
	for i in range(-size/2, size/2 + 1):
		for h in range(wall_height):
			# North wall with entrance
			if abs(i) > 5 or h > 1:
				template.add_block(Vector3i(i, h, -size/2), 0)
			# South wall
			template.add_block(Vector3i(i, h, size/2), 0)
			# East wall
			template.add_block(Vector3i(size/2, h, i), 0)
			# West wall with entrance
			if abs(i) > 5 or h > 1:
				template.add_block(Vector3i(-size/2, h, i), 0)

	# Rampart walkway (elevated platform)
	var rampart_height: int = wall_height - 1
	for side in [-size/2 + 2, size/2 - 2]:
		for i in range(-size/2 + 2, size/2 - 1):
			template.add_block(Vector3i(i, rampart_height, side), 0)
			template.add_block(Vector3i(side, rampart_height, i), 0)
			# Crenellations (gaps for firing)
			if abs(i) % 4 < 2:
				template.add_block(Vector3i(i, rampart_height + 1, side), 0)
				template.add_block(Vector3i(side, rampart_height + 1, i), 0)

	# Corner towers if requested
	if has_towers:
		var tower_height: int = wall_height + 2
		for corner in [Vector3i(-size/2, 0, -size/2), Vector3i(size/2, 0, -size/2),
					   Vector3i(-size/2, 0, size/2), Vector3i(size/2, 0, size/2)]:
			# Tower base
			for x in range(4):
				for z in range(4):
					for h in range(tower_height):
						template.add_block(corner + Vector3i(x, h, z), 0)
			# Tower platform
			for x in range(-1, 6):
				for z in range(-1, 6):
					template.add_block(corner + Vector3i(x, tower_height, z), 0)

	# Interior cover positions
	template.add_interior_space(
		Vector3i(-10, 0, -10),
		Vector3i(10, 1, 10),
		0.2,  # 20% cover density
		10    # Pillar spacing
	)

	# Connection points at rampart level
	template.add_connection_point(Vector3i(size/2, rampart_height, 0), Vector3i.RIGHT, rampart_height, 3)
	template.add_connection_point(Vector3i(-size/2, rampart_height, 0), Vector3i.LEFT, rampart_height, 3)

	return template


## Generate a tapered climbing tower
## params: {
##   "base_size": int (default 12),
##   "height": int (default 18),
##   "taper_rate": float (default 0.5),
##   "has_steps": bool (default true)
## }
static func generate_climbing_tower(params: Dictionary = {}) -> StructureTemplate:
	var template := StructureTemplate.new()
	template.template_name = "Climbing Tower"

	var base_size: int = params.get("base_size", 12)
	var height: int = params.get("height", 18)
	var taper_rate: float = params.get("taper_rate", 0.5)
	var has_steps: bool = params.get("has_steps", true)

	template.size = Vector3i(base_size * 2, height, base_size * 2)
	template.tags = ["tower", "climbing", "training", "vertical"]
	template.min_spacing = 20.0
	template.spawn_weight = 0.7

	# Build tapered pyramid
	for h in range(height):
		var current_size: int = maxi(2, int(base_size - (float(h) * taper_rate)))

		# Outer shell
		for x in range(-current_size, current_size + 1):
			for z in range(-current_size, current_size + 1):
				var is_edge: bool = (abs(x) == current_size or abs(z) == current_size)

				# Solid base
				if h < 2:
					template.add_block(Vector3i(x, h, z), 0)
				# Hollow with steps
				elif has_steps and is_edge:
					if h % 2 == 0 or abs(x) % 2 == h % 2 or abs(z) % 2 == h % 2:
						template.add_block(Vector3i(x, h, z), 0)
				elif is_edge:
					template.add_block(Vector3i(x, h, z), 0)

		# Platforms every 4 levels
		if h > 3 and h % 4 == 0 and current_size > 3:
			var platform_size: int = current_size - 2
			for x in range(-platform_size, platform_size + 1):
				for z in range(-platform_size, platform_size + 1):
					template.add_block(Vector3i(x, h, z), 0)

			# Add connection points at platforms
			if platform_size > 4:
				template.add_connection_point(Vector3i(platform_size, h, 0), Vector3i.RIGHT, h, 2)
				template.add_connection_point(Vector3i(-platform_size, h, 0), Vector3i.LEFT, h, 2)

	# Top platform cap
	var top_size: int = maxi(2, int(base_size - (float(height) * taper_rate)))
	for x in range(-top_size, top_size + 1):
		for z in range(-top_size, top_size + 1):
			template.add_block(Vector3i(x, height, z), 0)

	return template


## Add cover elements (pillars, barriers) to interior spaces
static func add_cover_to_interior(template: StructureTemplate, space_dict: Dictionary) -> void:
	var min_pos: Vector3i = space_dict["min"]
	var max_pos: Vector3i = space_dict["max"]
	var cover_density: float = space_dict.get("cover_density", 0.3)
	var pillar_spacing: int = space_dict.get("pillar_spacing", 8)

	# Add pillars at regular intervals
	for x in range(min_pos.x, max_pos.x + 1, pillar_spacing):
		for z in range(min_pos.z, max_pos.z + 1, pillar_spacing):
			# Skip if too close to edge
			if abs(x) < 3 and abs(z) < 3:
				continue

			# Pillar height
			for h in range(min_pos.y, max_pos.y):
				template.add_block(Vector3i(x, h, z), 0)


## Helper: Add spiral stairs to template
static func _add_spiral_stairs_to_template(template: StructureTemplate, center: Vector3i, height: int, radius: int) -> void:
	for h in range(height):
		var angle: int = h * 30  # 30 degrees per step
		var rad: float = deg_to_rad(angle)
		var x: int = int(cos(rad) * radius)
		var z: int = int(sin(rad) * radius)

		# 2-wide stairs
		template.add_block(center + Vector3i(x, h, z), 0)
		template.add_block(center + Vector3i(x + 1, h, z), 0)
