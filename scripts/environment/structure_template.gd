extends Resource
## Data-driven structure template for procedural building generation
## Stores block data, connection points, and metadata for reusable structures

class_name StructureTemplate

## Display name for this structure template
@export var template_name: String = "Unnamed Structure"

## Footprint size (width, height, depth in grid units)
@export var size: Vector3i = Vector3i(10, 10, 10)

## Block data: Array of dictionaries with keys:
## - "pos": Vector3i (relative to structure origin)
## - "type": int (block type: 0=Cardboard, 1=Wood, 2=Stone)
@export var block_data: Array[Dictionary] = []

## Connection points for bridges/walkways
## Each dictionary contains:
## - "pos": Vector3i (relative position)
## - "direction": Vector3i (outward direction: Vector3i.LEFT, RIGHT, FORWARD, BACK)
## - "height": int (height level: 0=ground, 2=mid, 4=high)
## - "width": int (connection width in blocks, default 3)
@export var connection_points: Array[Dictionary] = []

## Interior space definitions for adding cover/pillars
## Each dictionary contains:
## - "min": Vector3i (min corner of interior region)
## - "max": Vector3i (max corner of interior region)
## - "cover_density": float (0.0-1.0, how much cover to add)
## - "pillar_spacing": int (spacing between pillars)
@export var interior_spaces: Array[Dictionary] = []

## Selection probability (higher = more likely to spawn)
@export var spawn_weight: float = 1.0

## Minimum distance from other structures
@export var min_spacing: float = 20.0

## Tags for categorization and selection
## Examples: "tower", "bunker", "bridge", "multi_level", "sniper", "close_combat"
@export var tags: Array[String] = []

## Anchor point for placement (relative to structure, default is bottom center)
@export var anchor_offset: Vector3i = Vector3i.ZERO


## Add a block to this template
func add_block(relative_pos: Vector3i, block_type: int = 0) -> void:
	block_data.append({
		"pos": relative_pos,
		"type": block_type
	})


## Add a connection point for bridges
func add_connection_point(relative_pos: Vector3i, direction: Vector3i, height: int, width: int = 3) -> void:
	connection_points.append({
		"pos": relative_pos,
		"direction": direction,
		"height": height,
		"width": width
	})


## Add an interior space definition
func add_interior_space(min_pos: Vector3i, max_pos: Vector3i, cover_density: float = 0.3, pillar_spacing: int = 8) -> void:
	interior_spaces.append({
		"min": min_pos,
		"max": max_pos,
		"cover_density": cover_density,
		"pillar_spacing": pillar_spacing
	})


## Get all blocks at a specific height level
func get_blocks_at_height(height: int) -> Array[Dictionary]:
	var blocks: Array[Dictionary] = []
	for block in block_data:
		if block["pos"].y == height:
			blocks.append(block)
	return blocks


## Get connection points at a specific height
func get_connections_at_height(height: int) -> Array[Dictionary]:
	var connections: Array[Dictionary] = []
	for conn in connection_points:
		if conn["height"] == height:
			connections.append(conn)
	return connections


## Check if template has a specific tag
func has_tag(tag: String) -> bool:
	return tag in tags


## Get total block count
func get_block_count() -> int:
	return block_data.size()


## Get bounding box (min and max positions)
func get_bounds() -> Dictionary:
	if block_data.is_empty():
		return {"min": Vector3i.ZERO, "max": Vector3i.ZERO}

	var min_pos: Vector3i = block_data[0]["pos"]
	var max_pos: Vector3i = block_data[0]["pos"]

	for block in block_data:
		var pos: Vector3i = block["pos"]
		min_pos.x = mini(min_pos.x, pos.x)
		min_pos.y = mini(min_pos.y, pos.y)
		min_pos.z = mini(min_pos.z, pos.z)
		max_pos.x = maxi(max_pos.x, pos.x)
		max_pos.y = maxi(max_pos.y, pos.y)
		max_pos.z = maxi(max_pos.z, pos.z)

	return {"min": min_pos, "max": max_pos}


## Create a deep copy of this template
func duplicate_template():
	var copy = get_script().new()
	copy.template_name = template_name
	copy.size = size
	copy.spawn_weight = spawn_weight
	copy.min_spacing = min_spacing
	copy.anchor_offset = anchor_offset

	# Deep copy arrays
	for block in block_data:
		copy.block_data.append(block.duplicate())
	for conn in connection_points:
		copy.connection_points.append(conn.duplicate())
	for space in interior_spaces:
		copy.interior_spaces.append(space.duplicate())
	copy.tags = tags.duplicate()

	return copy
