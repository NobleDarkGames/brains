extends Node
## Manages health/durability of placed blocks in the GridMap
## Tracks HP per grid cell and handles destruction

class_name BlockHealthManager

signal block_destroyed(grid_position: Vector3i, destroyer: Node)
signal block_damaged(grid_position: Vector3i, remaining_hp: int)

## Reference to the GridMap
var gridmap: GridMap

## HP tracking: grid_position → current HP
var block_health: Dictionary = {}

## Block type tracking: grid_position → block type
var block_types: Dictionary = {}

## Block type stats (HP per type)
const BLOCK_STATS = {
	0: {"name": "Cardboard", "max_hp": 1, "color": Color(0.45, 0.38, 0.28)},
	1: {"name": "Wood", "max_hp": 3, "color": Color(0.35, 0.25, 0.15)},
	2: {"name": "Stone", "max_hp": 5, "color": Color(0.3, 0.3, 0.35)}
}


func _ready() -> void:
	# Auto-detect GridMap from scene
	var root = get_tree().root
	gridmap = _find_gridmap_in_tree(root)

	if not gridmap:
		push_error("BlockHealthManager: Could not find GridMap!")


## Find GridMap node in scene tree
func _find_gridmap_in_tree(node: Node) -> GridMap:
	if node is GridMap:
		return node
	for child in node.get_children():
		var result = _find_gridmap_in_tree(child)
		if result:
			return result
	return null


## Register a newly placed block with full HP
func register_block(grid_pos: Vector3i, block_type: int = 0) -> void:
	if not BLOCK_STATS.has(block_type):
		push_warning("BlockHealthManager: Unknown block type %d" % block_type)
		return

	var max_hp = BLOCK_STATS[block_type]["max_hp"]
	block_health[grid_pos] = max_hp
	block_types[grid_pos] = block_type


## Unregister a block (for player-destroyed blocks that bypass HP system)
func unregister_block(grid_pos: Vector3i) -> void:
	if block_health.has(grid_pos):
		block_health.erase(grid_pos)
	if block_types.has(grid_pos):
		block_types.erase(grid_pos)


## Damage a block at grid position
## Returns true if block was destroyed
func damage_block(grid_pos: Vector3i, damage: int, attacker: Node = null) -> bool:
	if not block_health.has(grid_pos):
		# Block doesn't exist or has no HP tracking
		return false

	# Apply damage
	block_health[grid_pos] -= damage
	var remaining_hp = block_health[grid_pos]

	if remaining_hp <= 0:
		# Block destroyed
		destroy_block(grid_pos, attacker)
		return true
	else:
		# Block damaged but still standing
		block_damaged.emit(grid_pos, remaining_hp)
		return false


## Destroy a block and clean up
func destroy_block(grid_pos: Vector3i, destroyer: Node = null) -> void:
	if not gridmap:
		return

	# Remove from GridMap
	gridmap.set_cell_item(grid_pos, GridMap.INVALID_CELL_ITEM)

	# Remove from health tracking
	block_health.erase(grid_pos)

	# Emit signal for rewards/effects
	block_destroyed.emit(grid_pos, destroyer)

	# Spawn destruction effect at world position
	var world_pos = gridmap.map_to_local(grid_pos)
	spawn_destruction_effect(world_pos)


## Spawn visual effect when block is destroyed
func spawn_destruction_effect(world_position: Vector3) -> void:
	# Enhanced particle burst - more visible destruction effect
	var particles = GPUParticles3D.new()
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = 50  # Increased from 20
	particles.lifetime = 1.5  # Increased from 1.0

	var process_material = ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process_material.emission_sphere_radius = 0.6  # Increased from 0.3
	process_material.direction = Vector3(0, 1, 0)
	process_material.spread = 80.0  # Increased from 60.0
	process_material.initial_velocity_min = 3.0  # Increased from 1.5
	process_material.initial_velocity_max = 6.0  # Increased from 3.0
	process_material.gravity = Vector3(0, -9.8, 0)
	process_material.color = Color(0.45, 0.38, 0.28, 1)  # Cardboard brown
	process_material.scale_min = 0.08  # Increased from 0.05
	process_material.scale_max = 0.15  # Increased from 0.1
	particles.process_material = process_material

	var mesh = SphereMesh.new()
	mesh.radius = 0.08  # Increased from 0.05
	particles.draw_pass_1 = mesh

	particles.global_position = world_position
	get_tree().root.add_child(particles)

	# Auto-cleanup after particles finish
	await get_tree().create_timer(2.5).timeout
	particles.queue_free()


## Get HP of block at position
func get_block_hp(grid_pos: Vector3i) -> int:
	return block_health.get(grid_pos, 0)


## Get max HP for block type
func get_block_max_hp(block_type: int) -> int:
	if BLOCK_STATS.has(block_type):
		return BLOCK_STATS[block_type]["max_hp"]
	return 0


## Check if a block exists at position
func has_block(grid_pos: Vector3i) -> bool:
	return block_health.has(grid_pos)


## Get the type of block at position (returns -1 if no block)
func get_block_type(grid_pos: Vector3i) -> int:
	return block_types.get(grid_pos, -1)


## Upgrade a block to a new type (resets HP to max for new type)
## Returns true if upgrade was successful
func upgrade_block(grid_pos: Vector3i, new_type: int) -> bool:
	if not has_block(grid_pos):
		push_warning("BlockHealthManager: Cannot upgrade - no block at position")
		return false

	if not BLOCK_STATS.has(new_type):
		push_warning("BlockHealthManager: Unknown block type %d" % new_type)
		return false

	# Update type and reset HP to max for new type
	block_types[grid_pos] = new_type
	var max_hp = BLOCK_STATS[new_type]["max_hp"]
	block_health[grid_pos] = max_hp

	return true


## Check if a block can be upgraded (stone is max tier)
func can_upgrade_block(grid_pos: Vector3i) -> bool:
	var current_type = get_block_type(grid_pos)
	if current_type == -1:
		return false
	# Stone (type 2) is max tier and cannot be upgraded
	return current_type < 2
