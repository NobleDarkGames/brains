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
var preview_mesh: MeshInstance3D = null
var preview_material_valid: StandardMaterial3D = null
var preview_material_invalid: StandardMaterial3D = null

# Inventory reference
var inventory: PlayerInventory = null

# Block health manager reference
var block_health_manager: BlockHealthManager = null

# Player reference for checking equipped weapon
var player: Node = null

# Audio players (3D spatial sound)
var audio_place: AudioStreamPlayer3D
var audio_destroy: AudioStreamPlayer3D


func _ready() -> void:
	_setup_audio_players()
	# Auto-detect player reference from parent
	player = get_parent()

	# Auto-detect camera from parent player
	if not camera:
		if player:
			camera = player.get_node_or_null("Head/Camera3D")

	# Auto-detect PlayerInventory from parent
	if not inventory:
		if player:
			inventory = player.get_node_or_null("PlayerInventory")
			if not inventory:
				push_error("BlockPlacer: PlayerInventory not found on parent!")

	# Auto-detect GridMap from scene root
	if not gridmap:
		var root = get_tree().root
		gridmap = _find_gridmap_in_tree(root)

	# Auto-detect BlockHealthManager from scene
	if not block_health_manager:
		# BlockHealthManager is in the "block_health" group
		block_health_manager = get_tree().get_first_node_in_group("block_health")
		if not block_health_manager:
			push_warning("BlockPlacer: BlockHealthManager not found in 'block_health' group!")
		else:
			print("[BlockPlacer] Found BlockHealthManager: ", block_health_manager)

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

	# Create preview mesh after gridmap is ready
	call_deferred("_create_preview_mesh")


## Setup audio players for block sounds
func _setup_audio_players() -> void:
	const AUDIO_PATHS := {
		"place": "res://audio/sfx/building/block_place.ogg",
		"destroy": "res://audio/sfx/building/block_destroy.ogg",
	}

	# Create place sound player
	audio_place = AudioStreamPlayer3D.new()
	audio_place.name = "AudioPlace"
	audio_place.bus = "SFX"
	audio_place.max_distance = 20.0
	audio_place.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(audio_place)

	if ResourceLoader.exists(AUDIO_PATHS["place"]):
		audio_place.stream = load(AUDIO_PATHS["place"])
	else:
		push_warning("BlockPlacer: Missing audio file: %s" % AUDIO_PATHS["place"])

	# Create destroy sound player
	audio_destroy = AudioStreamPlayer3D.new()
	audio_destroy.name = "AudioDestroy"
	audio_destroy.bus = "SFX"
	audio_destroy.max_distance = 20.0
	audio_destroy.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(audio_destroy)

	if ResourceLoader.exists(AUDIO_PATHS["destroy"]):
		audio_destroy.stream = load(AUDIO_PATHS["destroy"])
	else:
		push_warning("BlockPlacer: Missing audio file: %s" % AUDIO_PATHS["destroy"])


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
	var block_scale := GlobalGameState.block_size
	var visual_scale = block_scale * 0.98  # 2% smaller to create visible borders

	# Create collision shape (shared by all block types)
	# MeshLibrary shapes need to be size (1.0, 1.0, 1.0) and scaled via transform
	var collision_shape := BoxShape3D.new()
	collision_shape.size = Vector3(1.0, 1.0, 1.0)  # Unit size
	collision_shape.margin = 0.04

	# Create transform that scales to desired block size
	var shape_transform := Transform3D.IDENTITY.scaled(Vector3(block_scale, block_scale, block_scale))

	# Define block types with their materials
	var block_types = [
		{"id": 0, "name": "Cardboard", "color": Color(0.45, 0.38, 0.28), "roughness": 0.95, "metallic": 0.0},
		{"id": 1, "name": "Wood", "color": Color(0.35, 0.25, 0.15), "roughness": 0.85, "metallic": 0.0},
		{"id": 2, "name": "Stone", "color": Color(0.3, 0.3, 0.35), "roughness": 0.75, "metallic": 0.1}
	]

	# Create mesh library items for each block type
	for block_def in block_types:
		# Create box mesh
		var box_mesh := BoxMesh.new()
		box_mesh.size = Vector3(visual_scale, visual_scale, visual_scale)

		# Create material
		var material := StandardMaterial3D.new()
		material.albedo_color = block_def["color"]
		material.metallic = block_def["metallic"]
		material.metallic_specular = 0.0
		material.roughness = block_def["roughness"]

		# Subtle rim lighting for edge definition
		material.rim_enabled = true
		material.rim = 0.3
		material.rim_tint = 0.5

		# Ambient occlusion for depth in corners
		material.ao_enabled = true
		material.ao_light_affect = 0.5

		box_mesh.material = material

		# Add item to MeshLibrary
		meshlib.create_item(block_def["id"])
		meshlib.set_item_mesh(block_def["id"], box_mesh)

		# Clear any auto-generated shapes
		meshlib.set_item_shapes(block_def["id"], [])

		# Set custom collision shape with scaled transform
		var shapes := []
		shapes.append(collision_shape)
		shapes.append(shape_transform)
		meshlib.set_item_shapes(block_def["id"], shapes)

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

	# Play placement sound
	if audio_place and audio_place.stream:
		var world_pos: Vector3 = gridmap.map_to_local(grid_pos)
		audio_place.global_position = world_pos
		audio_place.play()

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

	# Play destruction sound
	if audio_destroy and audio_destroy.stream:
		var world_pos: Vector3 = gridmap.map_to_local(grid_pos)
		audio_destroy.global_position = world_pos
		audio_destroy.play()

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
	if not space_state:
		return {"hit": false}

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


## Create preview mesh for block placement
func _create_preview_mesh() -> void:
	if not gridmap:
		return

	# Create preview mesh instance
	preview_mesh = MeshInstance3D.new()
	preview_mesh.name = "BlockPreview"

	# Create box mesh matching block size
	var box = BoxMesh.new()
	var block_scale = GlobalGameState.block_size
	box.size = Vector3(block_scale, block_scale, block_scale)
	preview_mesh.mesh = box

	# Create valid placement material (green, semi-transparent)
	preview_material_valid = StandardMaterial3D.new()
	preview_material_valid.albedo_color = Color(0.2, 0.8, 0.2, 0.5)  # Green with 50% transparency
	preview_material_valid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preview_material_valid.cull_mode = BaseMaterial3D.CULL_DISABLED  # Show from all angles
	preview_material_valid.emission_enabled = true
	preview_material_valid.emission = Color(0.3, 1.0, 0.3, 1.0)
	preview_material_valid.emission_energy_multiplier = 0.3

	# Create invalid placement material (red, semi-transparent)
	preview_material_invalid = StandardMaterial3D.new()
	preview_material_invalid.albedo_color = Color(0.8, 0.2, 0.2, 0.5)  # Red with 50% transparency
	preview_material_invalid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preview_material_invalid.cull_mode = BaseMaterial3D.CULL_DISABLED
	preview_material_invalid.emission_enabled = true
	preview_material_invalid.emission = Color(1.0, 0.3, 0.3, 1.0)
	preview_material_invalid.emission_energy_multiplier = 0.3

	# Start with valid material
	preview_mesh.material_override = preview_material_valid

	# Disable collision for preview (it's just visual)
	preview_mesh.layers = 2  # Use layer 2 for preview (not on default layer 1)

	# Add to scene
	get_tree().root.add_child(preview_mesh)

	# Start hidden
	preview_mesh.visible = false


## Update preview position and visibility every frame
func _process(_delta: float) -> void:
	if not preview_mesh or not preview_enabled:
		return

	# Check if block placer weapon is equipped
	var is_block_placer_equipped := _is_block_placer_weapon_equipped()

	# Only show preview when block placer is equipped
	if not is_block_placer_equipped:
		preview_mesh.visible = false
		return

	# Get target position for preview
	var target := get_target_position()

	if target.hit:
		# Update preview position
		preview_mesh.global_position = target.position
		preview_mesh.visible = true

		# Check if placement is valid
		var is_valid := false

		# Check if cell is not occupied
		if can_place_block(target.position):
			# Check if player has blocks in inventory
			if inventory and inventory.has_blocks(1):
				is_valid = true

		# Update material based on validity
		if is_valid:
			preview_mesh.material_override = preview_material_valid
		else:
			preview_mesh.material_override = preview_material_invalid
	else:
		# No valid target, hide preview
		preview_mesh.visible = false


## Check if BlockPlacerWeapon is currently equipped
func _is_block_placer_weapon_equipped() -> bool:
	if not player:
		return false

	# Check if player has WeaponManager
	var weapon_manager = player.get_node_or_null("WeaponManager")
	if weapon_manager and weapon_manager.has_method("get_current_weapon"):
		var current_weapon = weapon_manager.get_current_weapon()
		if current_weapon:
			# Check if it's a BlockPlacerWeapon by class name
			return current_weapon.get_class() == "BlockPlacerWeapon" or current_weapon.name.contains("BlockPlacer")

	# Fallback: check if there's a single weapon that's a block placer
	if camera:
		var block_placer_tool = camera.get_node_or_null("BlockPlacerTool")
		if block_placer_tool and block_placer_tool.visible:
			return true

	return false


## Get block at crosshair position
## Returns Dictionary with: {exists: bool, grid_pos: Vector3i, block_type: int}
func get_block_at_crosshair() -> Dictionary:
	if not gridmap or not camera or not block_health_manager:
		print("[BlockPlacer] get_block_at_crosshair: Missing components (gridmap: %s, camera: %s, health_mgr: %s)" % [gridmap != null, camera != null, block_health_manager != null])
		return {"exists": false, "grid_pos": Vector3i.ZERO, "block_type": -1}

	var target := get_target_position()
	if not target.hit or target.hit_object != gridmap:
		# This is normal - not aiming at gridmap
		return {"exists": false, "grid_pos": Vector3i.ZERO, "block_type": -1}

	# Get the grid position of the block we hit
	var cell_size := GlobalGameState.block_size
	var hit_cell_center: Vector3 = target.hit_position - (target.normal * (cell_size * 0.1))
	var grid_pos: Vector3i = gridmap.local_to_map(gridmap.to_local(hit_cell_center))

	# Check if block exists
	var existing_item := gridmap.get_cell_item(grid_pos)
	if existing_item == GridMap.INVALID_CELL_ITEM:
		print("[BlockPlacer] get_block_at_crosshair: No block at grid pos %s" % grid_pos)
		return {"exists": false, "grid_pos": Vector3i.ZERO, "block_type": -1}

	# Get block type from health manager
	var block_type: int = block_health_manager.get_block_type(grid_pos)
	print("[BlockPlacer] get_block_at_crosshair: Found block type %d at %s" % [block_type, grid_pos])

	return {"exists": true, "grid_pos": grid_pos, "block_type": block_type}


## Upgrade block at crosshair
## Returns Dictionary with: {success: bool, new_type: int, cost: int, message: String}
func upgrade_block_at_crosshair() -> Dictionary:
	if not gridmap or not camera or not block_health_manager:
		return {"success": false, "new_type": -1, "cost": 0, "message": "Missing components"}

	# Get block at crosshair
	var block_info = get_block_at_crosshair()
	if not block_info.exists:
		return {"success": false, "new_type": -1, "cost": 0, "message": "No block at crosshair"}

	var grid_pos: Vector3i = block_info.grid_pos
	var current_type: int = block_info.block_type

	# Check if block can be upgraded
	if not block_health_manager.can_upgrade_block(grid_pos):
		return {"success": false, "new_type": -1, "cost": 0, "message": "Block cannot be upgraded (max tier)"}

	# Determine upgrade path and cost
	var new_type: int = current_type + 1
	var upgrade_cost: int = 0

	match current_type:
		0:  # Cardboard -> Wood
			upgrade_cost = 3
		1:  # Wood -> Stone
			upgrade_cost = 5
		_:
			return {"success": false, "new_type": -1, "cost": 0, "message": "Invalid block type"}

	# Check inventory
	if inventory and not inventory.has_blocks(upgrade_cost):
		return {"success": false, "new_type": new_type, "cost": upgrade_cost, "message": "Not enough blocks"}

	# Spend blocks from inventory
	if inventory and not inventory.try_spend_blocks(upgrade_cost):
		return {"success": false, "new_type": new_type, "cost": upgrade_cost, "message": "Failed to spend blocks"}

	# Update GridMap with new block type
	gridmap.set_cell_item(grid_pos, new_type)

	# Update block health manager
	if not block_health_manager.upgrade_block(grid_pos, new_type):
		# Rollback inventory if upgrade failed
		if inventory:
			inventory.add_blocks(upgrade_cost)
		return {"success": false, "new_type": new_type, "cost": upgrade_cost, "message": "Health manager upgrade failed"}

	# Play placement sound for upgrade
	if audio_place and audio_place.stream:
		var world_pos: Vector3 = gridmap.map_to_local(grid_pos)
		audio_place.global_position = world_pos
		audio_place.play()

	return {"success": true, "new_type": new_type, "cost": upgrade_cost, "message": "Upgraded successfully"}


## Check if block at crosshair can be upgraded
func can_upgrade_block_at_crosshair() -> bool:
	if not block_health_manager:
		print("[BlockPlacer] can_upgrade_block_at_crosshair: No health manager")
		return false

	var block_info = get_block_at_crosshair()
	if not block_info.exists:
		print("[BlockPlacer] can_upgrade_block_at_crosshair: No block at crosshair")
		return false

	var can_upgrade = block_health_manager.can_upgrade_block(block_info.grid_pos)
	print("[BlockPlacer] can_upgrade_block_at_crosshair: Block type %d, can upgrade: %s" % [block_info.block_type, can_upgrade])
	return can_upgrade


## Get upgrade cost for block at crosshair
## Returns 0 if block cannot be upgraded
func get_upgrade_cost_at_crosshair() -> int:
	var block_info = get_block_at_crosshair()
	if not block_info.exists:
		print("[BlockPlacer] get_upgrade_cost_at_crosshair: No block exists")
		return 0

	var current_type: int = block_info.block_type
	print("[BlockPlacer] get_upgrade_cost_at_crosshair: Current block type %d" % current_type)

	match current_type:
		0:  # Cardboard -> Wood
			print("[BlockPlacer] get_upgrade_cost_at_crosshair: Cardboard->Wood cost: 3")
			return 3
		1:  # Wood -> Stone
			print("[BlockPlacer] get_upgrade_cost_at_crosshair: Wood->Stone cost: 5")
			return 5
		_:
			print("[BlockPlacer] get_upgrade_cost_at_crosshair: Invalid type or max tier")
			return 0
