extends CharacterBody3D
## First-person shooter player controller for multiplayer
## Designed to work as training target for RL zombies
##
## Uses hybrid weapon system: shooting logic in player with optional
## weapon resource support for future extensibility

class_name FPSPlayer

signal health_changed(new_health: float)
signal died
signal respawned

# Movement parameters
@export var move_speed: float = 5.0
@export var sprint_speed: float = 8.0
@export var jump_velocity: float = 7.5
@export var mouse_sensitivity: float = 0.002

# Combat parameters - Can be overridden by weapon resource
@export var max_health: float = 100.0
@export var respawn_delay: float = 3.0
@export var fire_rate: float = 0.15
@export var damage_per_shot: float = 25.0
@export var weapon_range: float = 300.0  # Maximum shooting distance

# Physics parameters
@export var gravity: float = 9.8

# Optional weapon resource (for future extensibility)
@export var current_weapon_resource: Resource = null

# Feature flag: when true, uses new weapon system; when false, uses legacy shoot() code
@export var use_weapon_system: bool = true

# State variables
var health: float = max_health
var is_dead: bool = false
var can_move: bool = true
var shot_cooldown: float = 0.0
var spawn_position: Vector3 = Vector3.ZERO
var spawn_rotation: Vector3 = Vector3.ZERO
var player_id: int = 1

# Weapon visuals
var bob_time: float = 0.0
var bob_frequency: float = 2.0
var bob_amplitude: float = 0.05
var weapon_base_position: Vector3 = Vector3.ZERO
var recoil_time: float = 0.0

# Camera shake
var camera_shake_amount: float = 0.0
var camera_shake_decay: float = 5.0  # How fast shake fades
var camera_base_rotation: Vector3 = Vector3.ZERO

# Node references
@onready var camera: Camera3D = $Head/Camera3D
@onready var head: Node3D = $Head
@onready var weapon: Node3D = $Head/Camera3D/Weapon
@onready var weapon_script: Weapon = null  # Will be set if weapon has Weapon script
@onready var weapon_manager: WeaponManager = get_node_or_null("WeaponManager")  # Optional for multi-weapon support
@onready var crosshair: Control = $HUD/Crosshair
@onready var block_placer: Node = get_node_or_null("BlockPlacer")
@onready var health_fill: ColorRect = $HUD/HealthBar/HealthFill
@onready var health_text: Label = $HUD/HealthBar/HealthText
@onready var pause_menu: Control = get_node_or_null("HUD/PauseMenu")
@onready var pause_score_display: Label = get_node_or_null("HUD/PauseMenu/Panel/VBoxContainer/ScoreScrollContainer/ScoreDisplay")
@onready var score_tracker: Node = get_node_or_null("ScoreTracker")
@onready var damage_indicator: Control = get_node_or_null("HUD/DamageIndicator")
@onready var kill_feed: Control = get_node_or_null("HUD/KillFeed")

# Audio players (3D spatial sound)
var audio_footsteps: AudioStreamPlayer3D
var audio_jump: AudioStreamPlayer3D
var audio_land: AudioStreamPlayer3D
var audio_damage: AudioStreamPlayer3D
var audio_death: AudioStreamPlayer3D
var audio_weapon_shot: AudioStreamPlayer3D

# Footstep timing
var footstep_timer: float = 0.0
const FOOTSTEP_INTERVAL: float = 0.5  # Time between footsteps when walking
var was_on_floor_last_frame: bool = false  # Track landing


func _ready() -> void:
	add_to_group("players")

	# Connect to all existing zombies
	_connect_to_zombies()

	# Listen for new zombies spawning
	get_tree().node_added.connect(_on_node_added)

	# Connect to DangerTimeManager for camera shake effect
	DangerTimeManager.danger_time_started.connect(_on_danger_time_started)

	# Apply settings from GlobalGameState
	max_health = GlobalGameState.player_health
	health = max_health
	damage_per_shot = GlobalGameState.weapon_damage
	fire_rate = GlobalGameState.fire_rate

	# Store spawn point
	spawn_position = global_position
	spawn_rotation = rotation

	# Store weapon base position
	if weapon:
		weapon_base_position = weapon.position

	# Check if weapon has a script (new weapon system - single weapon mode)
	if weapon and weapon.get_script():
		if weapon is Weapon:
			weapon_script = weapon
			# Set player reference for weapon
			if weapon_script.has_method("set_player_reference"):
				weapon_script.set_player_reference(self)
			# Connect weapon signals
			_connect_weapon_signals()

	# Initialize WeaponManager if available (multi-weapon mode)
	if weapon_manager:
		weapon_manager.camera = camera
		# Weapons should be children of Camera3D (or Head/Camera3D)
		weapon_manager.weapon_parent = camera
		# Connect WeaponManager signals
		weapon_manager.weapon_switched.connect(_on_weapon_switched)
		weapon_manager.weapon_shot.connect(_on_weapon_shot)
		# Rediscover weapons now that weapon_parent is set
		weapon_manager.call_deferred("_discover_weapons")
		# Equip first weapon after discovery
		weapon_manager.call_deferred("equip_weapon", 0)

	# Load stats from weapon resource if available
	_load_weapon_stats()

	# Connect block placer signals for scoring
	var block_placer_tool = camera.get_node_or_null("BlockPlacerTool")
	if block_placer_tool:
		if block_placer_tool.has_signal("block_placed"):
			block_placer_tool.block_placed.connect(_on_block_placed)
		if block_placer_tool.has_signal("block_destroyed"):
			block_placer_tool.block_destroyed.connect(_on_block_destroyed)

	# Setup audio players
	_setup_audio_players()

	# Capture mouse for FPS controls
	if is_multiplayer_authority():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Connect health signal and initialize health bar
	health_changed.connect(_on_health_changed)
	_update_health_bar()

	# Connect pause menu buttons
	if pause_menu:
		var toggle_debug_button = pause_menu.get_node_or_null("Panel/VBoxContainer/ButtonsContainer/ToggleDebugButton")
		var quit_button = pause_menu.get_node_or_null("Panel/VBoxContainer/ButtonsContainer/QuitButton")
		if toggle_debug_button:
			toggle_debug_button.pressed.connect(_on_toggle_debug_pressed)
		if quit_button:
			quit_button.pressed.connect(_on_quit_pressed)


func _enter_tree() -> void:
	# Set multiplayer authority (only for multiplayer mode with numeric names)
	# In single-player mode, default authority is used
	if multiplayer.has_multiplayer_peer():
		var peer_id := str(name).to_int()
		if peer_id > 0:
			set_multiplayer_authority(peer_id)


func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return

	# Handle escape key for pause menu (must be before pause check so it can toggle)
	if Input.is_action_just_pressed("ui_cancel"):  # Escape key
		_toggle_pause_menu()

	# Handle tilde key for debug mode toggle
	if Input.is_action_just_pressed("toggle_debug_mode"):
		DebugModeManager.toggle_debug_mode()

	# Camera shake (update even when paused so danger time effects are visible)
	_update_camera_shake(delta)

	# Block all gameplay input when pause menu is open
	if pause_menu and pause_menu.visible:
		return

	if is_dead or not can_move:
		return

	# Detect landing (for landing sound)
	var just_landed := is_on_floor() and not was_on_floor_last_frame and velocity.y <= 0
	if just_landed and audio_land and audio_land.stream:
		audio_land.play()

	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Handle jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		var effective_jump_velocity: float = jump_velocity
		# Debug mode: double jump force
		if DebugModeManager.debug_mode_active:
			effective_jump_velocity *= 2.0
		velocity.y = effective_jump_velocity
		# Play jump sound
		if audio_jump and audio_jump.stream:
			audio_jump.play()

	# Update landing state tracker
	was_on_floor_last_frame = is_on_floor()

	# Handle movement
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (head.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Sprint
	var current_speed := sprint_speed if Input.is_action_pressed("sprint") else move_speed
	# Debug mode: double sprint speed
	if DebugModeManager.debug_mode_active and Input.is_action_pressed("sprint"):
		current_speed *= 2.0

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	move_and_slide()

	# Play footstep sounds while moving on ground
	if is_on_floor() and direction:
		footstep_timer -= delta
		if footstep_timer <= 0:
			footstep_timer = FOOTSTEP_INTERVAL
			if audio_footsteps and audio_footsteps.stream:
				audio_footsteps.play()

	# Update score tracker with current position
	if score_tracker:
		score_tracker.update_position(global_position)

	# Check if player fell off map
	if global_position.y < -10.0:
		_respawn()
		return

	# Weapon bobbing
	_update_weapon_bob(delta)

	# Update shot cooldown
	if shot_cooldown > 0:
		shot_cooldown -= delta

	# Shooting (semi-auto with fire rate limit)
	if Input.is_action_pressed("shoot") and shot_cooldown <= 0:
		shoot()
		shot_cooldown = fire_rate

	# Weapon switching (only if WeaponManager is available)
	if weapon_manager and use_weapon_system:
		# Number keys for direct weapon selection
		if Input.is_action_just_pressed("weapon_1"):
			weapon_manager.equip_weapon(0)
		elif Input.is_action_just_pressed("weapon_2"):
			weapon_manager.equip_weapon(1)
		elif Input.is_action_just_pressed("weapon_3"):
			weapon_manager.equip_weapon(2)
		elif Input.is_action_just_pressed("weapon_4"):
			weapon_manager.equip_weapon(3)
		# Mouse wheel for cycling weapons
		elif Input.is_action_just_pressed("weapon_next"):
			weapon_manager.next_weapon()
		elif Input.is_action_just_pressed("weapon_previous"):
			weapon_manager.previous_weapon()

	# Block placement (disabled when using weapon system - only Block Placer weapon can place/destroy)
	# Legacy block placement is disabled to prevent conflicts with weapon system
	if block_placer and not use_weapon_system:
		block_placer.handle_placement_input()


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return

	# Block mouse look when pause menu is open
	if pause_menu and pause_menu.visible:
		return

	if is_dead:
		return

	# Mouse look
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, -PI / 2, PI / 2)


## Connect signals from weapon script (new weapon system)
func _connect_weapon_signals() -> void:
	if not weapon_script:
		return

	# Connect RifleWeapon specific signals
	if weapon_script.has_signal("crosshair_flash_requested"):
		weapon_script.crosshair_flash_requested.connect(_flash_crosshair)

	if weapon_script.has_signal("impact_marker_requested"):
		weapon_script.impact_marker_requested.connect(_show_impact_marker)

	if weapon_script.has_signal("hit_effect_requested"):
		weapon_script.hit_effect_requested.connect(_show_hit_effect)

	if weapon_script.has_signal("zombie_damaged"):
		weapon_script.zombie_damaged.connect(_on_zombie_damaged)


## Handle weapon switched signal from WeaponManager
func _on_weapon_switched(new_weapon: Weapon) -> void:
	# Connect signals for new weapon (check if not already connected)
	if new_weapon.has_signal("crosshair_flash_requested"):
		if not new_weapon.crosshair_flash_requested.is_connected(_flash_crosshair):
			new_weapon.crosshair_flash_requested.connect(_flash_crosshair)
	if new_weapon.has_signal("impact_marker_requested"):
		if not new_weapon.impact_marker_requested.is_connected(_show_impact_marker):
			new_weapon.impact_marker_requested.connect(_show_impact_marker)
	if new_weapon.has_signal("hit_effect_requested"):
		if not new_weapon.hit_effect_requested.is_connected(_show_hit_effect):
			new_weapon.hit_effect_requested.connect(_show_hit_effect)
	if new_weapon.has_signal("zombie_damaged"):
		if not new_weapon.zombie_damaged.is_connected(_on_zombie_damaged):
			new_weapon.zombie_damaged.connect(_on_zombie_damaged)
	if new_weapon.has_method("set_player_reference"):
		new_weapon.set_player_reference(self)


## Handle weapon shot signal from WeaponManager
func _on_weapon_shot(_weapon: Weapon) -> void:
	# Weapon handled shooting via signals
	pass


## Handle zombie damaged signal from weapon
func _on_zombie_damaged(damage: float) -> void:
	if score_tracker:
		score_tracker.on_damage_dealt(damage)
	else:
		push_warning("[FPSPlayer] No score_tracker found! Cannot track damage.")


func _on_block_placed(_position: Vector3i) -> void:
	"""Called when player places a block"""
	if score_tracker:
		score_tracker.on_block_placed()


func _on_block_destroyed() -> void:
	"""Called when player destroys a block"""
	if score_tracker:
		score_tracker.on_block_destroyed()


## Load weapon stats from weapon resource if available
func _load_weapon_stats() -> void:
	if current_weapon_resource and current_weapon_resource is WeaponResource:
		fire_rate = current_weapon_resource.fire_rate
		damage_per_shot = current_weapon_resource.damage
		bob_frequency = current_weapon_resource.bob_frequency
		bob_amplitude = current_weapon_resource.bob_amplitude


## Primary shooting function
## When use_weapon_system=true: delegates to weapon script or WeaponManager
## When use_weapon_system=false: uses legacy proven working code
func shoot() -> void:
	# NEW WEAPON SYSTEM PATH
	if use_weapon_system:
		# Try WeaponManager first (multi-weapon support)
		if weapon_manager:
			if await weapon_manager.try_shoot():
				# WeaponManager handled everything via signals
				return
			else:
				# Weapon on cooldown, do nothing
				return
		# Fall back to single weapon script
		elif weapon_script:
			if weapon_script.try_shoot(camera):
				# Weapon handled everything via signals
				return
			else:
				# Weapon on cooldown, do nothing
				return

	# LEGACY PATH - exact copy from working version
	# This is the proven code that reliably hits zombies
	# DO NOT modify unless absolutely necessary

	# Trigger recoil animation
	recoil_time = 0.1

	# Play weapon shot sound
	if audio_weapon_shot and audio_weapon_shot.stream:
		audio_weapon_shot.play()

	# Flash crosshair on shoot
	_flash_crosshair()

	# Basic raycast shooting
	var space_state := get_world_3d().direct_space_state
	var camera_pos := camera.global_position
	var camera_forward := -camera.global_transform.basis.z

	var query := PhysicsRayQueryParameters3D.create(
		camera_pos,
		camera_pos + camera_forward * weapon_range
	)
	query.exclude = [self]
	# Explicitly set to detect all layers
	query.collision_mask = 0xFFFFFFFF

	var result := space_state.intersect_ray(query)

	if result:
		var hit_object: Node3D = result.collider
		var hit_pos: Vector3 = result.position

		# Show impact marker at hit location
		_show_impact_marker(hit_pos, hit_object.is_in_group("zombies"))

		# Damage zombies via RPC
		if hit_object.is_in_group("zombies") and hit_object.has_method("take_damage_rpc"):
			var my_id := multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
			hit_object.rpc("take_damage_rpc", damage_per_shot, my_id)

			# Track damage dealt for scoring
			if score_tracker:
				score_tracker.on_damage_dealt(damage_per_shot)
			else:
				push_warning("[FPSPlayer] No score_tracker found! Cannot track damage.")

			# Visual feedback: brief color flash on hit
			_show_hit_effect(hit_object)

			# Crosshair hit feedback (red flash)
			_flash_crosshair(UITheme.CROSSHAIR_HIT, 0.15)


## Apply damage to this player
func take_damage(amount: float, attacker_position: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return

	# Skip damage in debug mode
	if DebugModeManager.is_debug_mode_active():
		return

	health -= amount
	health = max(0, health)
	health_changed.emit(health)

	# Play damage sound
	if audio_damage and audio_damage.stream:
		audio_damage.play()

	# Pulse health bar on damage
	_pulse_health_bar()

	# Show damage indicator if position provided
	if attacker_position != Vector3.ZERO and damage_indicator and damage_indicator.has_method("show_damage_from_position"):
		damage_indicator.show_damage_from_position(attacker_position, self)

	# Track damage taken for scoring
	if score_tracker:
		score_tracker.on_damage_taken(amount)

	if health <= 0 and not is_dead:
		die()


## Take damage via RPC (networked)
@rpc("any_peer", "call_local", "reliable")
func take_damage_rpc(amount: float, from_peer: int, attacker_position: Vector3 = Vector3.ZERO) -> void:
	# Authority validates and applies damage
	if is_multiplayer_authority():
		take_damage(amount, attacker_position)


## Handle player death
func die() -> void:
	if is_dead:
		return

	is_dead = true
	can_move = false
	died.emit()

	# Play death sound
	if audio_death and audio_death.stream:
		audio_death.play()

	# Track death for scoring
	if score_tracker:
		score_tracker.on_death()

	# Reset kill streak
	if kill_feed and kill_feed.has_method("reset_streak"):
		kill_feed.reset_streak()

	# Notify game session manager if it exists
	var session_manager = get_tree().get_first_node_in_group("session_manager")
	var lives_remaining := 0
	if session_manager and session_manager.has_method("on_player_death"):
		session_manager.on_player_death(player_id)
		# Check if we have lives remaining
		if session_manager.player_lives.has(player_id):
			lives_remaining = session_manager.player_lives[player_id]

	# If out of lives, end the session (shows end game score screen)
	if lives_remaining <= 0:
		if session_manager and session_manager.has_method("manual_end_session"):
			session_manager.manual_end_session()
	else:
		# Still have lives, respawn after delay
		await get_tree().create_timer(respawn_delay).timeout
		respawn()


## Respawn the player
func respawn() -> void:
	health = max_health
	is_dead = false
	can_move = true

	# Track respawn for scoring
	if score_tracker:
		score_tracker.on_respawn()

	# Reset inventory to starting values
	var inventory = get_node_or_null("PlayerInventory")
	if inventory:
		inventory.block_count = 25
		inventory.ammo_count = 60
		inventory.blocks_changed.emit(inventory.block_count)
		inventory.ammo_changed.emit(inventory.ammo_count)

	global_position = spawn_position
	rotation = spawn_rotation
	velocity = Vector3.ZERO

	health_changed.emit(health)
	respawned.emit()


## Immediate respawn (for falling off map)
func _respawn() -> void:
	respawn()


## Get current health value
func get_health() -> float:
	return health


## Check if player is dead
func is_player_dead() -> bool:
	return is_dead


## Set spawn point for respawning
func set_spawn_point(pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	spawn_position = pos
	spawn_rotation = rot


## Show hit effect on zombie (red flash)
func _show_hit_effect(zombie: Node3D) -> void:
	var mesh_instance := zombie.get_node_or_null("MeshInstance3D")
	if not mesh_instance or not mesh_instance is MeshInstance3D:
		return

	# Get the material
	var material: Material = mesh_instance.get_surface_override_material(0)
	if not material:
		material = mesh_instance.mesh.surface_get_material(0)

	if not material:
		return

	# Clone material to avoid affecting all zombies
	var temp_material: Material = material.duplicate()
	mesh_instance.set_surface_override_material(0, temp_material)

	# Flash red
	if temp_material is StandardMaterial3D:
		temp_material.albedo_color = Color(1, 0, 0, 1)

	# Reset after short delay
	await get_tree().create_timer(0.1).timeout
	if is_instance_valid(mesh_instance):
		mesh_instance.set_surface_override_material(0, null)


## Update weapon bob animation
func _update_weapon_bob(delta: float) -> void:
	if not weapon or not is_multiplayer_authority():
		return

	var target_position := weapon_base_position

	# Apply recoil effect (kicks weapon back)
	if recoil_time > 0:
		recoil_time -= delta
		var recoil_strength: float = recoil_time / 0.1
		target_position += Vector3(0, -0.05 * recoil_strength, 0.1 * recoil_strength)

	# Only bob when moving on ground (and not recoiling)
	var velocity_2d := Vector2(velocity.x, velocity.z)
	if velocity_2d.length() > 0.5 and is_on_floor() and recoil_time <= 0:
		bob_time += delta * velocity_2d.length() / move_speed

		# Calculate bob offset
		var bob_offset := Vector3(
			cos(bob_time * bob_frequency) * bob_amplitude * 0.5,
			sin(bob_time * bob_frequency * 2.0) * bob_amplitude,
			0.0
		)

		target_position += bob_offset
	elif recoil_time <= 0:
		bob_time = 0.0

	# Smoothly move to target position
	weapon.position = weapon.position.lerp(target_position, delta * 15.0)


## Update camera shake effect
func _update_camera_shake(delta: float) -> void:
	if not camera or not is_multiplayer_authority():
		return

	# Decay shake over time
	if camera_shake_amount > 0:
		camera_shake_amount -= delta * camera_shake_decay
		camera_shake_amount = max(camera_shake_amount, 0.0)

		# Apply random offset based on shake amount
		var shake_offset := Vector3(
			randf_range(-camera_shake_amount, camera_shake_amount),
			randf_range(-camera_shake_amount, camera_shake_amount),
			0.0
		)

		# Apply shake to camera rotation
		camera.rotation_degrees = camera_base_rotation + shake_offset
	else:
		# Reset to base rotation when shake is done
		camera.rotation_degrees = camera_base_rotation


## Trigger camera shake with specified intensity
func shake_camera(intensity: float = 1.0) -> void:
	camera_shake_amount = intensity


## Flash crosshair with specified color and duration
func _flash_crosshair(flash_color: Color = UITheme.CROSSHAIR_DEFAULT, duration: float = 0.05) -> void:
	if not crosshair:
		return

	for child in crosshair.get_children():
		if child is ColorRect:
			# Smoothly transition to flash color
			var tween := create_tween()
			tween.tween_property(child, "color", flash_color, duration * 0.3)
			tween.tween_property(child, "color", UITheme.CROSSHAIR_DEFAULT, duration * 0.7)


## Update health bar UI
func _update_health_bar() -> void:
	if not health_fill or not health_text:
		return

	# Calculate health percentage
	var health_percent := health / max_health

	# Update fill bar width with smooth animation
	var bar_width := 244.0  # 250 - 6 (3px margin on each side)
	var target_width := bar_width * health_percent

	var tween := create_tween()
	tween.tween_property(health_fill, "size:x", target_width, 0.2)

	# Update text
	health_text.text = "%d / %d" % [int(health), int(max_health)]

	# Use theme constants for dynamic color gradient (green -> yellow -> red)
	var target_color := UITheme.get_health_color(health_percent)
	var color_tween := create_tween()
	color_tween.tween_property(health_fill, "color", target_color, 0.3)


## Pulse health bar animation when taking damage
func _pulse_health_bar() -> void:
	if not health_fill:
		return

	# Quick scale pulse to draw attention
	var pulse_tween := create_tween()
	pulse_tween.tween_property(health_fill, "scale", Vector2(1.05, 1.05), 0.1)
	pulse_tween.tween_property(health_fill, "scale", Vector2(1.0, 1.0), 0.15)


## Handle health change signal
func _on_health_changed(new_health: float) -> void:
	_update_health_bar()


## Show visual impact marker at hit location
func _show_impact_marker(impact_position: Vector3, is_zombie_hit: bool) -> void:
	var marker := MeshInstance3D.new()
	get_tree().root.add_child(marker)
	marker.global_position = impact_position

	# Create sphere mesh
	var sphere := SphereMesh.new()
	sphere.radius = 0.1
	sphere.height = 0.2
	marker.mesh = sphere

	# Create material - red for zombie hits, yellow for environment hits
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1, 0, 0, 1) if is_zombie_hit else Color(1, 1, 0, 1)
	material.emission_enabled = true
	material.emission = material.albedo_color
	material.emission_energy_multiplier = 2.0
	marker.mesh.surface_set_material(0, material)

	# Make marker face camera
	marker.look_at(camera.global_position, Vector3.UP)

	# Remove after short duration
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(marker):
		marker.queue_free()


## Toggle pause menu
func _update_pause_score_display() -> void:
	"""Update the score display in the pause menu"""
	if not pause_score_display or not score_tracker:
		return

	# Get score breakdown text from tracker
	var score_text: String = score_tracker.get_score_breakdown_text()
	pause_score_display.text = score_text


func _toggle_pause_menu() -> void:
	if not pause_menu:
		return

	var is_visible = pause_menu.visible

	if is_visible:
		# Resume game
		pause_menu.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		# Pause game
		pause_menu.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		# Update score display
		_update_pause_score_display()


## Called from pause menu - toggle debug visuals
func _on_toggle_debug_pressed() -> void:
	GlobalGameState.debug_visuals = not GlobalGameState.debug_visuals


## Called from pause menu - quit game
func _on_quit_pressed() -> void:
	# End the session first (will show end game screen with final scores)
	var session_manager = get_tree().get_first_node_in_group("session_manager")
	if session_manager and session_manager.has_method("manual_end_session"):
		# Unpause first so UI can be interacted with
		get_tree().paused = false
		pause_menu.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

		session_manager.manual_end_session()
	else:
		# Fallback: go directly to main menu
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _connect_to_zombies() -> void:
	"""Connect to all existing zombies' died signals"""
	var zombies = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if zombie.has_signal("died") and not zombie.died.is_connected(_on_zombie_died):
			zombie.died.connect(_on_zombie_died)


func _on_node_added(node: Node) -> void:
	"""Called when a new node is added to the tree"""
	if node.is_in_group("zombies") and node.has_signal("died"):
		if not node.died.is_connected(_on_zombie_died):
			node.died.connect(_on_zombie_died)


func _on_danger_time_started() -> void:
	"""Called when Danger Time event starts - trigger camera shake"""
	shake_camera(2.0)  # Strong shake intensity for dramatic effect


func _on_zombie_died(killer: Node) -> void:
	"""Called when a zombie dies - track kill if this player was the killer"""
	if killer == self:
		# Crosshair kill feedback (yellow flash, longer duration)
		_flash_crosshair(UITheme.CROSSHAIR_KILL, 0.3)

		if score_tracker:
			# Check if it's danger time
			var danger_time_manager = get_tree().get_first_node_in_group("danger_time_manager")
			var was_danger_time := false
			if danger_time_manager and danger_time_manager.has_method("is_danger_time"):
				was_danger_time = danger_time_manager.is_danger_time()

			score_tracker.on_kill(was_danger_time)


## Setup audio players for player sounds
func _setup_audio_players() -> void:
	"""Create and configure AudioStreamPlayer3D nodes for player sounds"""
	# Audio file paths
	const AUDIO_PATHS := {
		"footstep": "res://audio/sfx/player/footstep_01.ogg",
		"jump": "res://audio/sfx/player/jump.ogg",
		"land": "res://audio/sfx/player/land.ogg",
		"damage": "res://audio/sfx/player/damage_grunt_01.ogg",
		"death": "res://audio/sfx/player/death.ogg",
		"weapon_shot": "res://audio/sfx/weapons/rifle_shot.ogg",
	}

	# Create footsteps player
	audio_footsteps = AudioStreamPlayer3D.new()
	audio_footsteps.name = "AudioFootsteps"
	audio_footsteps.bus = "SFX"
	audio_footsteps.max_distance = 20.0  # Audible within 20 meters
	audio_footsteps.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(audio_footsteps)
	_load_audio_stream(audio_footsteps, AUDIO_PATHS["footstep"])

	# Create jump player
	audio_jump = AudioStreamPlayer3D.new()
	audio_jump.name = "AudioJump"
	audio_jump.bus = "SFX"
	audio_jump.max_distance = 15.0
	audio_jump.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(audio_jump)
	_load_audio_stream(audio_jump, AUDIO_PATHS["jump"])

	# Create land player
	audio_land = AudioStreamPlayer3D.new()
	audio_land.name = "AudioLand"
	audio_land.bus = "SFX"
	audio_land.max_distance = 15.0
	audio_land.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(audio_land)
	_load_audio_stream(audio_land, AUDIO_PATHS["land"])

	# Create damage player
	audio_damage = AudioStreamPlayer3D.new()
	audio_damage.name = "AudioDamage"
	audio_damage.bus = "SFX"
	audio_damage.max_distance = 25.0
	audio_damage.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(audio_damage)
	_load_audio_stream(audio_damage, AUDIO_PATHS["damage"])

	# Create death player
	audio_death = AudioStreamPlayer3D.new()
	audio_death.name = "AudioDeath"
	audio_death.bus = "SFX"
	audio_death.max_distance = 30.0
	audio_death.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(audio_death)
	_load_audio_stream(audio_death, AUDIO_PATHS["death"])

	# Create weapon shot player
	audio_weapon_shot = AudioStreamPlayer3D.new()
	audio_weapon_shot.name = "AudioWeaponShot"
	audio_weapon_shot.bus = "SFX"
	audio_weapon_shot.max_distance = 100.0  # Gunshots travel far
	audio_weapon_shot.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(audio_weapon_shot)
	_load_audio_stream(audio_weapon_shot, AUDIO_PATHS["weapon_shot"])


## Load audio stream into player (with graceful failure)
func _load_audio_stream(player: AudioStreamPlayer3D, path: String) -> void:
	if ResourceLoader.exists(path):
		player.stream = load(path)
	else:
		push_warning("[FPSPlayer] Audio file not found: %s" % path)
