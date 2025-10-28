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
@export var jump_velocity: float = 4.5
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


func _ready() -> void:
	add_to_group("players")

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

	# Capture mouse for FPS controls
	if is_multiplayer_authority():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Connect health signal and initialize health bar
	health_changed.connect(_on_health_changed)
	_update_health_bar()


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

	if is_dead or not can_move:
		return

	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Handle jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# Handle movement
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (head.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Sprint
	var current_speed := sprint_speed if Input.is_action_pressed("sprint") else move_speed

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	move_and_slide()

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

	# Block placement
	if block_placer:
		block_placer.handle_placement_input()


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return

	if is_dead:
		return

	# Mouse look
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, -PI / 2, PI / 2)

	# Toggle mouse capture
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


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
	if new_weapon.has_method("set_player_reference"):
		new_weapon.set_player_reference(self)


## Handle weapon shot signal from WeaponManager
func _on_weapon_shot(_weapon: Weapon) -> void:
	# Weapon handled shooting via signals
	pass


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
			if weapon_manager.try_shoot():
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

			# Visual feedback: brief color flash on hit
			_show_hit_effect(hit_object)


## Apply damage to this player
func take_damage(amount: float) -> void:
	if is_dead:
		return

	health -= amount
	health = max(0, health)
	health_changed.emit(health)

	if health <= 0 and not is_dead:
		die()


## Take damage via RPC (networked)
@rpc("any_peer", "call_local", "reliable")
func take_damage_rpc(amount: float, from_peer: int) -> void:
	# Authority validates and applies damage
	if is_multiplayer_authority():
		take_damage(amount)


## Handle player death
func die() -> void:
	if is_dead:
		return

	is_dead = true
	can_move = false
	died.emit()

	# Respawn after delay
	await get_tree().create_timer(respawn_delay).timeout
	respawn()


## Respawn the player
func respawn() -> void:
	health = max_health
	is_dead = false
	can_move = true

	global_position = spawn_position
	rotation = spawn_rotation
	velocity = Vector3.ZERO

	health_changed.emit(health)
	respawned.emit()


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


## Flash crosshair white when shooting
func _flash_crosshair() -> void:
	if not crosshair:
		return

	for child in crosshair.get_children():
		if child is ColorRect:
			child.color = Color(1, 1, 1, 1)
			await get_tree().create_timer(0.05).timeout
			if is_instance_valid(child):
				child.color = Color(1, 1, 1, 0.8)


## Update health bar UI
func _update_health_bar() -> void:
	if not health_fill or not health_text:
		return

	# Calculate health percentage
	var health_percent := health / max_health

	# Update fill bar width
	var bar_width := 244.0  # 250 - 6 (3px margin on each side)
	health_fill.offset_right = -3.0 + (bar_width * (1.0 - health_percent))

	# Update text
	health_text.text = "%d / %d" % [int(health), int(max_health)]

	# Change color based on health percentage
	if health_percent > 0.6:
		health_fill.color = Color(0.8, 0.2, 0.2, 1)  # Red
	elif health_percent > 0.3:
		health_fill.color = Color(0.9, 0.6, 0.2, 1)  # Orange
	else:
		health_fill.color = Color(0.9, 0.9, 0.2, 1)  # Yellow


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
