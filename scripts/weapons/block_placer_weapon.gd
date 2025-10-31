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

# Upgrade system
var upgrade_target: Vector3i = Vector3i(-9999, -9999, -9999)  # Grid position being upgraded
var upgrade_progress: float = 0.0  # 0.0 to 1.0
var upgrade_tick_duration: float = 0.5  # Time to complete one upgrade
var progress_bar_instance: Node3D = null  # Reference to spawned progress bar
var is_upgrading: bool = false
var button_held_time: float = 0.0  # Track how long shoot button has been held
const CLICK_THRESHOLD: float = 0.1  # If button held less than this, treat as click
var upgrade_mode_empty_space: bool = false  # True if upgrading from empty space (place then upgrade)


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
	# Update button held time FIRST, before super call
	# This ensures try_shoot() sees the current state when called by weapon system
	if _is_equipped and player and player.is_multiplayer_authority():
		var pause_menu = player.get_node_or_null("HUD/PauseMenu")
		if not pause_menu or not pause_menu.visible:
			if Input.is_action_pressed("shoot"):
				button_held_time += delta
				if button_held_time > CLICK_THRESHOLD and int(button_held_time * 10) % 5 == 0:
					# Print every 0.5s when holding
					print("[BlockPlacerWeapon] Button held for: %.3f seconds" % button_held_time)
			elif button_held_time > 0.0:
				# Button was released
				print("[BlockPlacerWeapon] Button released after %.3f seconds" % button_held_time)

				# If it was a quick click (not a hold), place a block
				if button_held_time <= CLICK_THRESHOLD and not is_upgrading:
					if _shot_cooldown <= 0 and not _is_extending:
						_place_block_now()

				button_held_time = 0.0
				if is_upgrading:
					_cancel_upgrade()

	# Now call super, which may trigger try_shoot() via weapon system
	super._physics_process(delta)

	# Update extension animation
	if _is_extending:
		_extend_time += delta

		if _extend_time >= extend_duration:
			_is_extending = false
			_extend_time = 0.0
		else:
			_update_extend_animation()

	# Handle input only when equipped and player has authority
	if _is_equipped and player and player.is_multiplayer_authority():
		# Check if pause menu is open (block input if paused)
		var pause_menu = player.get_node_or_null("HUD/PauseMenu")
		if pause_menu and pause_menu.visible:
			return

		# Handle right-click for block destruction
		if Input.is_action_just_pressed("place_block"):
			if _shot_cooldown > 0:
				print("[BlockPlacerWeapon] Right-click detected but on cooldown: ", _shot_cooldown)
			elif _is_extending:
				print("[BlockPlacerWeapon] Right-click detected but weapon is extending")
			else:
				print("[BlockPlacerWeapon] Right-click detected, attempting to destroy block")
				_try_destroy_block()

		# Handle upgrade logic for held button
		_handle_upgrade_input(delta)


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
## Returns false to disable default weapon system behavior
## We handle placement ourselves on button release to distinguish clicks from holds
func try_shoot(camera: Camera3D) -> bool:
	# Always return false - we handle placement on button release
	# This prevents placing blocks before we know if it's a click or hold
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
	_cancel_upgrade()


## Handle upgrade logic for held button
func _handle_upgrade_input(delta: float) -> void:
	if not block_placer:
		return

	# Only process upgrades if button is held past threshold
	if Input.is_action_pressed("shoot") and button_held_time > CLICK_THRESHOLD:
		# Get target information (block or empty space)
		var block_info = block_placer.get_block_at_crosshair()
		var target_info = block_placer.get_target_position()

		print("[BlockPlacerWeapon] Button held for %.3f, threshold passed. Block exists: %s" % [button_held_time, block_info.exists])

		if block_info.exists:
			print("[BlockPlacerWeapon] Aiming at block type %d at %s" % [block_info.block_type, block_info.grid_pos])
			# Aiming at existing block - try to upgrade
			_update_upgrade(delta, block_info, target_info)
		elif target_info.hit:
			print("[BlockPlacerWeapon] Aiming at empty space, will place-then-upgrade")
			# Aiming at valid empty space - start place-then-upgrade cycle
			_update_upgrade(delta, block_info, target_info)
		else:
			# Not aiming at anything valid - cancel any upgrade in progress
			if is_upgrading:
				print("[BlockPlacerWeapon] No valid target, canceling upgrade")
				_cancel_upgrade()


## Start or update upgrade progress
func _update_upgrade(delta: float, block_info: Dictionary, target_info: Dictionary) -> void:
	if not block_placer:
		return

	# Determine target grid position (existing block or empty space)
	var grid_pos: Vector3i
	if block_info.exists:
		grid_pos = block_info.grid_pos
	elif target_info.hit and target_info.has("grid_position"):
		grid_pos = target_info.grid_position
	else:
		print("[BlockPlacerWeapon] No valid target position")
		_cancel_upgrade()
		return

	# Check if starting new upgrade
	if not is_upgrading or upgrade_target != grid_pos:
		print("[BlockPlacerWeapon] Starting new upgrade at %s (exists: %s)" % [grid_pos, block_info.exists])
		_start_upgrade(grid_pos, block_info, target_info)
		return

	# Continue existing upgrade
	if upgrade_target == grid_pos:
		# Accumulate progress
		upgrade_progress += delta / upgrade_tick_duration

		print("[BlockPlacerWeapon] Upgrade progress: %.2f / 1.0 (empty_space_mode: %s)" % [upgrade_progress, upgrade_mode_empty_space])

		# Update progress bar
		if progress_bar_instance and progress_bar_instance.has_method("set_progress"):
			progress_bar_instance.set_progress(upgrade_progress)
		else:
			print("[BlockPlacerWeapon] WARNING: Progress bar instance is null or missing set_progress method")

		# Check if upgrade complete
		if upgrade_progress >= 1.0:
			print("[BlockPlacerWeapon] Upgrade tick complete!")
			_complete_upgrade_tick()
	else:
		# Crosshair moved to different position
		print("[BlockPlacerWeapon] Crosshair moved to different position, canceling")
		_cancel_upgrade()


## Start upgrade process
func _start_upgrade(grid_pos: Vector3i, block_info: Dictionary, target_info: Dictionary) -> void:
	if not block_placer:
		print("[BlockPlacerWeapon] ERROR: block_placer is null")
		return

	# Cancel any existing upgrade
	_cancel_upgrade()

	var inventory = player.get_node_or_null("PlayerInventory") if player else null
	if not inventory:
		print("[BlockPlacerWeapon] ERROR: Inventory not found")
		return

	# Check if starting from empty space or existing block
	if block_info.exists:
		# Upgrading existing block - check if it can be upgraded
		var can_upgrade = block_placer.can_upgrade_block_at_crosshair()
		print("[BlockPlacerWeapon] Can upgrade existing block: %s" % can_upgrade)
		if not can_upgrade:
			print("[BlockPlacerWeapon] Block cannot be upgraded (may be max tier)")
			return

		# Check if player has enough blocks for upgrade
		var upgrade_cost = block_placer.get_upgrade_cost_at_crosshair()
		print("[BlockPlacerWeapon] Upgrade cost: %d" % upgrade_cost)
		if upgrade_cost == 0:
			print("[BlockPlacerWeapon] Upgrade cost is 0, cannot upgrade")
			return

		var has_blocks = inventory.has_blocks(upgrade_cost)
		print("[BlockPlacerWeapon] Player has %d blocks, needs %d: %s" % [inventory.block_count, upgrade_cost, has_blocks])
		if not has_blocks:
			print("[BlockPlacerWeapon] Not enough blocks in inventory")
			return

		upgrade_mode_empty_space = false
	else:
		# Starting from empty space - need 1 block to place
		print("[BlockPlacerWeapon] Starting from empty space")
		if not inventory.has_blocks(1):
			print("[BlockPlacerWeapon] Not enough blocks to place initial block")
			return

		upgrade_mode_empty_space = true

	# Start upgrade
	print("[BlockPlacerWeapon] Starting upgrade! Target: %s, empty_space_mode: %s" % [grid_pos, upgrade_mode_empty_space])
	is_upgrading = true
	upgrade_target = grid_pos
	upgrade_progress = 0.0

	# Spawn progress bar
	if block_info.exists:
		_spawn_progress_bar(block_info)
	else:
		# For empty space, create a temporary block_info with target position
		var temp_info = {"exists": false, "grid_pos": grid_pos}
		_spawn_progress_bar_at_position(target_info.position)


## Spawn progress bar above block
func _spawn_progress_bar(block_info: Dictionary) -> void:
	if not block_placer or not block_placer.gridmap:
		print("[BlockPlacerWeapon] ERROR: block_placer or gridmap is null")
		return

	# Get world position of block
	var world_pos = block_placer.gridmap.map_to_local(block_info.grid_pos)
	_spawn_progress_bar_at_position(world_pos)


## Spawn progress bar at world position
func _spawn_progress_bar_at_position(world_pos: Vector3) -> void:
	print("[BlockPlacerWeapon] Loading progress bar script...")
	# Load progress bar script
	var ProgressBarScript = load("res://scripts/ui/block_upgrade_progress_bar.gd")
	if not ProgressBarScript:
		push_error("[BlockPlacerWeapon] Failed to load block_upgrade_progress_bar.gd")
		return

	print("[BlockPlacerWeapon] Progress bar script loaded successfully")
	print("[BlockPlacerWeapon] World position: %s" % world_pos)

	# Create progress bar instance
	progress_bar_instance = ProgressBarScript.new()
	print("[BlockPlacerWeapon] Progress bar instance created: %s" % progress_bar_instance)

	progress_bar_instance.position_above_block(world_pos)
	print("[BlockPlacerWeapon] Progress bar positioned")

	# Add to scene
	get_tree().root.add_child(progress_bar_instance)
	print("[BlockPlacerWeapon] Progress bar added to scene!")


## Complete one upgrade tick (place block or upgrade existing)
func _complete_upgrade_tick() -> void:
	if not is_upgrading or not block_placer:
		_cancel_upgrade()
		return

	if upgrade_mode_empty_space:
		# First tick on empty space - place a cardboard block
		print("[BlockPlacerWeapon] Placing initial block at %s" % upgrade_target)

		# Place the block using grid position
		var world_pos = block_placer.gridmap.map_to_local(upgrade_target) if block_placer.gridmap else Vector3.ZERO
		if block_placer.place_block(world_pos, 0, upgrade_target):
			print("[BlockPlacerWeapon] Block placed! Continuing to upgrade cycle...")

			# Block placed successfully - switch to upgrade mode
			upgrade_mode_empty_space = false
			upgrade_progress = 0.0  # Reset progress for next upgrade

			# Trigger animation
			_shot_cooldown = weapon_data.fire_rate if weapon_data else 0.3
			_recoil_time = weapon_data.recoil_duration if weapon_data else 0.1
			_is_extending = true
			_extend_time = 0.0
			shot_fired.emit()

			# Keep upgrading if player is still holding button
			# (upgrade will continue in next frame)
		else:
			print("[BlockPlacerWeapon] Failed to place block")
			_cancel_upgrade()
	else:
		# Upgrade existing block
		var result = block_placer.upgrade_block_at_crosshair()

		if result.success:
			print("[BlockPlacerWeapon] Upgrade successful! Type: %d, Cost: %d" % [result.new_type, result.cost])

			# Trigger recoil animation
			_shot_cooldown = weapon_data.fire_rate if weapon_data else 0.3
			_recoil_time = weapon_data.recoil_duration if weapon_data else 0.1
			_is_extending = true
			_extend_time = 0.0
			shot_fired.emit()

			# Check if we can continue upgrading (if not max tier and player still holding)
			if result.new_type < 2 and Input.is_action_pressed("shoot"):
				# Reset progress for next upgrade tier
				print("[BlockPlacerWeapon] Continuing to next upgrade tier...")
				upgrade_progress = 0.0
				# Keep is_upgrading = true to continue
			else:
				# Max tier reached or button released - finish
				print("[BlockPlacerWeapon] Upgrade cycle complete")
				_cancel_upgrade()
		else:
			print("[BlockPlacerWeapon] Upgrade failed: %s" % result.message)
			_cancel_upgrade()


## Cancel upgrade and clean up
func _cancel_upgrade() -> void:
	if is_upgrading:
		print("[BlockPlacerWeapon] Canceling upgrade")

	is_upgrading = false
	upgrade_target = Vector3i(-9999, -9999, -9999)
	upgrade_progress = 0.0
	upgrade_mode_empty_space = false

	# Destroy progress bar
	if is_instance_valid(progress_bar_instance):
		print("[BlockPlacerWeapon] Destroying progress bar")
		progress_bar_instance.queue_free()
		progress_bar_instance = null


## Place a block immediately (called on quick click)
func _place_block_now() -> void:
	if not block_placer:
		return

	print("[BlockPlacerWeapon] Quick click detected - placing block")

	# Try to place block at crosshair
	# Note: BlockPlacer handles placing adjacent blocks when clicking on existing blocks
	if await block_placer.place_block_at_crosshair():
		# Success! Block placed
		_shot_cooldown = weapon_data.fire_rate if weapon_data else 0.3
		_recoil_time = weapon_data.recoil_duration if weapon_data else 0.1

		# Start extend animation
		_is_extending = true
		_extend_time = 0.0

		shot_fired.emit()
		print("[BlockPlacerWeapon] Block placed successfully")
	else:
		# Failed to place (no valid target or cell occupied)
		placement_failed.emit()
		print("[BlockPlacerWeapon] Failed to place block")
