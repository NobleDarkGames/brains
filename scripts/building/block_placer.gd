extends Node
## Block placement system for building mechanics
## Allows players to place blocks in a GridMap on right-click

class_name BlockPlacer

signal block_placed(position: Vector3i, block_type: int)
signal block_removed(position: Vector3i)

@export var gridmap: GridMap
@export var camera: Camera3D
@export var placement_range: float = 10.0  # Maximum distance to place blocks
@export var default_block_type: int = 0    # Default block from MeshLibrary

# Block preview
var preview_enabled: bool = true
var last_preview_pos: Vector3i = Vector3i(-9999, -9999, -9999)

# Inventory reference
var inventory: PlayerInventory = null

# Block health manager reference
var block_health_manager: BlockHealthManager = null


func _ready() -> void:
	# Auto-detect camera from parent player
	if not camera:
		var parent = get_parent()
		if parent:
			camera = parent.get_node_or_null("Head/Camera3D")

	# Auto-detect PlayerInventory from parent
	if not inventory:
		var parent = get_parent()
		if parent:
			inventory = parent.get_node_or_null("PlayerInventory")
			if not inventory:
				push_error("BlockPlacer: PlayerInventory not found on parent!")

	# Auto-detect GridMap from scene root
	if not gridmap:
		var root = get_tree().root
		gridmap = _find_gridmap_in_tree(root)

	# Auto-detect BlockHealthManager from scene
	if not block_health_manager:
		var game_root = get_tree().get_first_node_in_group("game_root")
		if not game_root:
			game_root = get_tree().root.get_child(0)  # Fallback to first child
		block_health_manager = game_root.get_node_or_null("BlockHealthManager")
		if not block_health_manager:
			push_warning("BlockPlacer: BlockHealthManager not found!")

	if not gridmap:
		push_error("BlockPlacer: GridMap not assigned!")
	else:
		if not gridmap.mesh_library:
			_create_default_mesh_library()
		else:
			# Recreate MeshLibrary to ensure correct collision size
			_create_default_mesh_library()

	if not camera:
		push_error("BlockPlacer: Camera not assigned!")


## Find GridMap node in scene tree
func _find_gridmap_in_tree(node: Node) -> GridMap:
	if node is GridMap:
		return node
	for child in node.get_children():
		var result = _find_gridmap_in_tree(child)
		if result:
			return result
	return null


## Create a default MeshLibrary at runtime if none exists
func _create_default_mesh_library() -> void:
	if not gridmap:
		return

	var meshlib := MeshLibrary.new()

	# Create cardboard/plywood block mesh
	# Make visual mesh slightly smaller than collision to show gaps between blocks
	var box_mesh := BoxMesh.new()
	var block_scale := GlobalGameState.block_size
	var visual_scale = block_scale * 0.98  # 2% smaller to create visible borders
	box_mesh.size = Vector3(visual_scale, visual_scale, visual_scale)

	# Create cardboard/plywood material
	var material := StandardMaterial3D.new()

	# Darker tan/brown color for cardboard appearance
	material.albedo_color = Color(0.45, 0.38, 0.28, 1)

	# No metallic - cardboard is not reflective
	material.metallic = 0.0
	material.metallic_specular = 0.0

	# Very rough/matte surface
	material.roughness = 0.95

	# Subtle rim lighting for edge definition
	material.rim_enabled = true
	material.rim = 0.3
	material.rim_tint = 0.5

	# Ambient occlusion for depth in corners
	material.ao_enabled = true
	material.ao_light_affect = 0.5

	box_mesh.material = material

	# Create collision shape
	# MeshLibrary shapes need to be size (1.0, 1.0, 1.0) and scaled via transform
	var collision_shape := BoxShape3D.new()
	collision_shape.size = Vector3(1.0, 1.0, 1.0)  # Unit size
	collision_shape.margin = 0.04

	# Create transform that scales to desired block size
	var shape_transform := Transform3D.IDENTITY.scaled(Vector3(block_scale, block_scale, block_scale))

	# Add item to MeshLibrary (item ID 0)
	meshlib.create_item(0)

	# Set the mesh
	meshlib.set_item_mesh(0, box_mesh)

	# Clear any auto-generated shapes
	meshlib.set_item_shapes(0, [])

	# Set our custom collision shape with scaled transform
	# Format: [Shape3D, Transform3D, Shape3D, Transform3D, ...]
	var shapes := []
	shapes.append(collision_shape)
	shapes.append(shape_transform)
	meshlib.set_item_shapes(0, shapes)

	# Assign to GridMap
	gridmap.mesh_library = meshlib


## Place a block at the target position (or grid position)
func place_block(world_position: Vector3, block_type: int = -1, grid_position: Variant = null) -> bool:
	if not gridmap:
		return false

	if block_type == -1:
		block_type = default_block_type

	# Use grid position directly if provided, otherwise convert
	var grid_pos: Vector3i
	if grid_position != null and grid_position is Vector3i:
		grid_pos = grid_position
	else:
		grid_pos = gridmap.local_to_map(gridmap.to_local(world_position))

	# Check if cell is already occupied
	var existing_item := gridmap.get_cell_item(grid_pos)
	if existing_item != GridMap.INVALID_CELL_ITEM:
		return false  # Cell already has a block

	# Check if player has blocks in inventory
	if inventory and not inventory.try_spend_blocks(1):
		return false  # Not enough blocks

	# Place the block
	gridmap.set_cell_item(grid_pos, block_type)

	# Register block with health manager
	if block_health_manager:
		block_health_manager.register_block(grid_pos, block_type)

	block_placed.emit(grid_pos, block_type)
	return true


## Remove a block at the target position
func remove_block(world_position: Vector3) -> bool:
	if not gridmap:
		return false

	# Convert world position to grid coordinates
	var grid_pos: Vector3i = gridmap.local_to_map(gridmap.to_local(world_position))

	# Check if cell has a block
	var existing_item := gridmap.get_cell_item(grid_pos)
	if existing_item == GridMap.INVALID_CELL_ITEM:
		return false  # No block to remove

	# Remove the block
	gridmap.set_cell_item(grid_pos, GridMap.INVALID_CELL_ITEM)
	block_removed.emit(grid_pos)
	return true


## Destroy a block at crosshair with 50% chance of returning it to inventory
## Returns true if a block was successfully destroyed
func destroy_block_at_crosshair() -> bool:
	print("[BlockPlacer] destroy_block_at_crosshair() called")

	if not gridmap:
		print("[BlockPlacer] ERROR: gridmap is null!")
		return false

	if not camera:
		print("[BlockPlacer] ERROR: camera is null!")
		return false

	var target := get_target_position()
	if not target.hit:
		print("[BlockPlacer] No target hit by raycast")
		return false

	print("[BlockPlacer] Raycast hit: ", target.hit_object.name if target.hit_object else "null")

	# Check if we hit the gridmap
	if target.hit_object != gridmap:
		print("[BlockPlacer] Did not hit gridmap, hit: ", target.hit_object.name)
		return false

	print("[BlockPlacer] Hit gridmap at position: ", target.hit_position)

	# Get the grid position of the block we hit
	# Use the hit position minus a small offset in the normal direction
	# to get the cell we actually hit (not the adjacent one)
	var cell_size := GlobalGameState.block_size
	var hit_cell_center: Vector3 = target.hit_position - (target.normal * (cell_size * 0.1))
	var grid_pos: Vector3i = gridmap.local_to_map(gridmap.to_local(hit_cell_center))

	print("[BlockPlacer] Grid position: ", grid_pos)

	# Check if there's actually a block there
	var existing_item := gridmap.get_cell_item(grid_pos)
	print("[BlockPlacer] Cell item at grid pos: ", existing_item)

	if existing_item == GridMap.INVALID_CELL_ITEM:
		print("[BlockPlacer] No block at grid position")
		return false  # No block to destroy

	print("[BlockPlacer] Block found! Destroying...")

	# Remove the block from gridmap
	gridmap.set_cell_item(grid_pos, GridMap.INVALID_CELL_ITEM)

	# Spawn destruction effect
	if block_health_manager:
		var world_pos = gridmap.map_to_local(grid_pos)
		block_health_manager.spawn_destruction_effect(world_pos)

	# Unregister from health manager
	if block_health_manager:
		block_health_manager.call_deferred("unregister_block", grid_pos)

	# 50% chance to return block to inventory
	var got_refund = randf() < 0.5
	if got_refund:
		if inventory:
			inventory.add_blocks(1)
			print("[BlockPlacer] Block returned to inventory")
		else:
			print("[BlockPlacer] Refund rolled but inventory is null")
	else:
		print("[BlockPlacer] No refund this time")

	block_removed.emit(grid_pos)
	print("[BlockPlacer] Block destroyed successfully!")
	return true


## Get the world position where the player is looking (raycast from camera)
func get_target_position() -> Dictionary:
	if not camera:
		return {"hit": false}

	# Get viewport and mouse position
	var viewport := camera.get_viewport()
	var mouse_pos := viewport.get_mouse_position()

	# Raycast from camera through mouse position
	var from := camera.project_ray_origin(mouse_pos)
	var to := from + camera.project_ray_normal(mouse_pos) * placement_range

	var space_state := camera.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 0xFFFFFFFF

	var result := space_state.intersect_ray(query)

	if result:
		# Hit something - place block adjacent to hit surface
		var hit_pos: Vector3 = result.position
		var hit_normal: Vector3 = result.normal

		# Voxel placement technique: offset hit position by half the cell size
		# in the normal direction to get the CENTER of the target cell
		var cell_size := GlobalGameState.block_size
		var target_center := hit_pos + (hit_normal * (cell_size * 0.5))

		# Convert target position to grid coordinates
		var grid_pos: Vector3i = gridmap.local_to_map(gridmap.to_local(target_center))

		# Convert back to world position (returns actual cell center)
		var placement_pos := gridmap.map_to_local(grid_pos)

		return {
			"hit": true,
			"position": placement_pos,
			"grid_position": grid_pos,
			"hit_object": result.collider,
			"hit_position": hit_pos,
			"normal": hit_normal
		}

	return {"hit": false}


## Check if a block can be placed at the given position
func can_place_block(world_position: Vector3) -> bool:
	if not gridmap:
		return false

	var grid_pos: Vector3i = gridmap.local_to_map(gridmap.to_local(world_position))
	var existing_item := gridmap.get_cell_item(grid_pos)
	return existing_item == GridMap.INVALID_CELL_ITEM


## Place block at crosshair position (for weapon system)
## Returns true if block was successfully placed
func place_block_at_crosshair() -> bool:
	if not gridmap or not camera:
		return false

	var target := get_target_position()
	if target.hit:
		# Pass grid position directly to avoid double conversion
		return place_block(target.position, -1, target.get("grid_position"))

	return false


## Handle block placement input (call from player controller)
func handle_placement_input() -> void:
	if not gridmap or not camera:
		return

	# Right click to place block
	if Input.is_action_just_pressed("place_block"):
		var target := get_target_position()
		if target.hit:
			# Pass grid position directly to avoid double conversion
			place_block(target.position, -1, target.get("grid_position"))
