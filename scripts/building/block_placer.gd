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


func _ready() -> void:
	# Auto-detect camera from parent player
	if not camera:
		var parent = get_parent()
		if parent:
			camera = parent.get_node_or_null("Head/Camera3D")

	# Auto-detect GridMap from scene root
	if not gridmap:
		var root = get_tree().root
		gridmap = _find_gridmap_in_tree(root)

	if not gridmap:
		push_error("BlockPlacer: GridMap not assigned!")
	else:
		if not gridmap.mesh_library:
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

	# Create a simple gray cube mesh
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(1, 1, 1)

	# Create material with better PBR properties
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.55, 0.57, 0.6, 1)
	material.metallic = 0.2
	material.roughness = 0.75
	material.rim_enabled = true
	material.rim = 0.4
	material.rim_tint = 0.3
	material.ao_enabled = true
	material.ao_light_affect = 0.6
	box_mesh.material = material

	# Create collision shape
	var collision_shape := BoxShape3D.new()
	collision_shape.size = Vector3(1, 1, 1)

	# Add item to MeshLibrary (item ID 0)
	meshlib.create_item(0)
	meshlib.set_item_mesh(0, box_mesh)

	# Set collision shapes
	var shapes := []
	var shape_dict := {}
	shape_dict["shape"] = collision_shape
	shape_dict["transform"] = Transform3D.IDENTITY
	shapes.append(shape_dict)
	meshlib.set_item_shapes(0, shapes)

	# Assign to GridMap
	gridmap.mesh_library = meshlib


## Place a block at the target position
func place_block(world_position: Vector3, block_type: int = -1) -> bool:
	if not gridmap:
		return false

	if block_type == -1:
		block_type = default_block_type

	# Convert world position to grid coordinates
	var grid_pos: Vector3i = gridmap.local_to_map(gridmap.to_local(world_position))

	# Check if cell is already occupied
	var existing_item := gridmap.get_cell_item(grid_pos)
	if existing_item != GridMap.INVALID_CELL_ITEM:
		return false  # Cell already has a block

	# Place the block
	gridmap.set_cell_item(grid_pos, block_type)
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

		# Offset slightly in direction of normal to place block on top of hit surface
		var placement_pos := hit_pos + hit_normal * 0.5

		return {
			"hit": true,
			"position": placement_pos,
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


## Handle block placement input (call from player controller)
func handle_placement_input() -> void:
	if not gridmap or not camera:
		return

	# Right click to place block
	if Input.is_action_just_pressed("place_block"):
		var target := get_target_position()
		if target.hit:
			place_block(target.position)
