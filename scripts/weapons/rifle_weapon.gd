extends Weapon
## Rifle weapon with proven working raycast code
## This is a direct extraction of the working shoot() code from fps_player.gd
## DO NOT modify the raycast logic unless absolutely necessary

class_name RifleWeapon

signal crosshair_flash_requested
signal impact_marker_requested(impact_position: Vector3, is_zombie_hit: bool)
signal hit_effect_requested(zombie: Node3D)
signal zombie_damaged(damage: float)  # For score tracking

# Player reference for damage application
var player_reference: Node = null


func _ready() -> void:
	super._ready()
	# Default weapon data if not set
	if not weapon_data:
		push_warning("RifleWeapon has no weapon_data - using defaults")


## Override the base weapon shoot method with EXACT working code
func try_shoot(camera: Camera3D) -> bool:
	if _shot_cooldown > 0:
		return false

	# Check if player has ammo
	var inventory = _get_inventory()
	if not inventory or not inventory.has_ammo(1):
		return false  # No ammo

	# Perform the shoot with exact working raycast code
	_shoot_rifle(camera)

	# Consume ammo
	if inventory:
		inventory.try_spend_ammo(1)

	# Update cooldown and recoil
	if weapon_data:
		_shot_cooldown = weapon_data.fire_rate
		_recoil_time = weapon_data.recoil_duration
	else:
		_shot_cooldown = 0.15  # Default fire rate
		_recoil_time = 0.1

	shot_fired.emit()
	return true


## EXACT COPY of working shoot() code from fps_player.gd lines 180-216
## This is the proven working raycast that hits zombies reliably
func _shoot_rifle(camera: Camera3D) -> void:
	# Trigger recoil animation
	_recoil_time = 0.1

	# Request crosshair flash
	crosshair_flash_requested.emit()

	# Basic raycast shooting - EXACT WORKING CODE
	var space_state := get_world_3d().direct_space_state
	var camera_pos := camera.global_position
	var camera_forward := -camera.global_transform.basis.z

	# Get weapon range
	var weapon_range := 300.0
	if weapon_data:
		weapon_range = weapon_data.max_range

	var query := PhysicsRayQueryParameters3D.create(
		camera_pos,
		camera_pos + camera_forward * weapon_range
	)

	# Get player from hierarchy
	var player := _get_player()
	if player:
		query.exclude = [player]

	# CRITICAL: Explicitly set to detect all layers - this is what made it work!
	query.collision_mask = 0xFFFFFFFF

	var result := space_state.intersect_ray(query)

	if result:
		var hit_object: Node3D = result.collider
		var hit_pos: Vector3 = result.position

		# Request impact marker at hit location
		impact_marker_requested.emit(hit_pos, hit_object.is_in_group("zombies"))

		# Damage zombies via RPC - EXACT WORKING CODE
		if hit_object.is_in_group("zombies") and hit_object.has_method("take_damage_rpc"):
			var my_id := multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1

			# Get damage value
			var damage := 25.0  # Default
			if weapon_data:
				damage = weapon_data.damage

			hit_object.rpc("take_damage_rpc", damage, my_id)

			# Emit damage tracking signal
			zombie_damaged.emit(damage)

			# Request visual feedback
			hit_effect_requested.emit(hit_object)


## Get player reference from hierarchy
func _get_player() -> Node:
	if player_reference and is_instance_valid(player_reference):
		return player_reference

	# Walk up hierarchy to find player
	var parent := get_parent()
	while parent:
		if parent.is_in_group("players"):
			player_reference = parent
			return player_reference
		parent = parent.get_parent()

	return null


## Set player reference (for optimization)
func set_player_reference(player: Node) -> void:
	player_reference = player


## Get inventory reference from player
func _get_inventory() -> Node:
	var player := _get_player()
	if not player:
		return null

	var inventory = player.get_node_or_null("PlayerInventory")
	return inventory
