extends Weapon
## Block Placer tool weapon that places blocks at crosshair position
## Works like a wrench/builder tool for constructing defenses

class_name BlockPlacerWeapon

signal block_placed(position: Vector3i)
signal block_destroyed
signal placement_failed

# Component references
var block_placer: BlockPlacer = null
var player: Node3D = null

# Animation
var _extend_time: float = 0.0
var _is_extending: bool = false
var extend_duration: float = 0.2
var extend_offset: Vector3 = Vector3(0, 0, -0.3)  # Tool extends forward


func _ready() -> void:
	super._ready()

	# Find player reference (parent of parent, since weapon is under Camera3D)
	if get_parent() and get_parent().get_parent():
		player = get_parent().get_parent()

		# Find BlockPlacer component
		if player:
			block_placer = player.get_node_or_null("BlockPlacer")

	if not block_placer:
		push_warning("[BlockPlacerWeapon] BlockPlacer component not found on player!")


func _physics_process(delta: float) -> void:
	super._physics_process(delta)

	# Update extension animation
	if _is_extending:
		_extend_time += delta

		if _extend_time >= extend_duration:
			_is_extending = false
			_extend_time = 0.0
		else:
			_update_extend_animation()

	# Handle right-click for block destruction (only when equipped and player has authority)
	if _is_equipped and player and player.is_multiplayer_authority():
		# Check if pause menu is open (block input if paused)
		var pause_menu = player.get_node_or_null("HUD/PauseMenu")
		if pause_menu and pause_menu.visible:
			return

		# Check for place_block input
		if Input.is_action_just_pressed("place_block"):
			if _shot_cooldown > 0:
				print("[BlockPlacerWeapon] Right-click detected but on cooldown: ", _shot_cooldown)
			elif _is_extending:
				print("[BlockPlacerWeapon] Right-click detected but weapon is extending")
			else:
				print("[BlockPlacerWeapon] Right-click detected, attempting to destroy block")
				_try_destroy_block()


## Try to destroy a block (right-click action)
func _try_destroy_block() -> void:
	print("[BlockPlacerWeapon] _try_destroy_block() called")

	if not block_placer:
		print("[BlockPlacerWeapon] ERROR: block_placer is null!")
		return

	print("[BlockPlacerWeapon] Calling block_placer.destroy_block_at_crosshair()")
	# Try to destroy block at crosshair
	if block_placer.destroy_block_at_crosshair():
		# Success! Block destroyed
		print("[BlockPlacerWeapon] Block destroyed successfully!")
		_shot_cooldown = weapon_data.fire_rate if weapon_data else 0.3
		_recoil_time = weapon_data.recoil_duration if weapon_data else 0.1

		# Start extend animation
		_is_extending = true
		_extend_time = 0.0

		shot_fired.emit()
		block_destroyed.emit()
	else:
		# Failed to destroy (no block at target)
		print("[BlockPlacerWeapon] Failed to destroy block")
		placement_failed.emit()


## Override shoot to place blocks instead
func try_shoot(camera: Camera3D) -> bool:
	if _shot_cooldown > 0 or _is_extending:
		return false

	if not block_placer:
		return false

	# Try to place block at crosshair
	if await block_placer.place_block_at_crosshair():
		# Success! Block placed
		_shot_cooldown = weapon_data.fire_rate if weapon_data else 0.3
		_recoil_time = weapon_data.recoil_duration if weapon_data else 0.1

		# Start extend animation
		_is_extending = true
		_extend_time = 0.0

		shot_fired.emit()
		# block_placed.emit() - would need grid position from BlockPlacer
		return true
	else:
		# Failed to place (no valid target or cell occupied)
		placement_failed.emit()
		return false


## Update tool extension animation
func _update_extend_animation() -> void:
	var progress = _extend_time / extend_duration

	# Quick extend, slower retract (ease-out)
	var t = 1.0 - pow(1.0 - progress, 3.0)

	# Extend forward then retract
	var extend_amount = sin(t * PI)  # 0 -> 1 -> 0
	position.z = _base_position.z + extend_offset.z * extend_amount


## Override weapon bob to maintain position during extension
func _update_weapon_bob(delta: float) -> void:
	if _is_extending:
		return  # Don't bob while extending

	super._update_weapon_bob(delta)


## Set player reference (called by player when weapon is equipped)
func set_player_reference(new_player: Node3D) -> void:
	player = new_player

	if player:
		block_placer = player.get_node_or_null("BlockPlacer")


## Equip weapon
func equip() -> void:
	super.equip()
	_is_extending = false
	_extend_time = 0.0
	print("[BlockPlacerWeapon] Weapon equipped! _is_equipped=", _is_equipped)


## Unequip weapon
func unequip() -> void:
	super.unequip()
	_is_extending = false
	_extend_time = 0.0
