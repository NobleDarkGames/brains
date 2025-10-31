extends CharacterBody3D
## Zombie character controlled by RL agent
## Handles physics, health, attacks, and visual representation

class_name Zombie

signal attack_hit
signal fell_down
signal died(killer: Node)
signal damage_taken(amount: float, attacker: Node)
signal health_changed(new_health: float)

# Stats
@export var max_health := 100.0
@export var damage := 20.0
@export var attack_radius := 2.0

# Physics
@export var gravity := 9.8
@export var fall_threshold := 0.3  # Dot product threshold to detect falling

# Training mode
@export var continuous_training := true  # If true, respawn on death instead of destroying

# Visual
@export var mesh_color := Color.GREEN

# State
var health := max_health
var is_attacking_flag := false
var upright := true
var spawn_position := Vector3.ZERO
var spawn_rotation := Vector3.ZERO

# Components
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var attack_area: Area3D = $AttackArea
@onready var ai_controller: ZombieAIController = $AIController
@onready var health_bar: ProgressBar = $HealthBarPivot/Sprite3D/SubViewport/ProgressBar

# Debug visuals
var debug_attack_mesh: MeshInstance3D = null

# Audio players (3D spatial sound)
var audio_attack: AudioStreamPlayer3D
var audio_damage: AudioStreamPlayer3D
var audio_death: AudioStreamPlayer3D
var audio_idle_groan: AudioStreamPlayer3D

# Idle groan timing
var groan_timer: float = 0.0


func _ready():
	add_to_group("zombies")
	spawn_position = global_position
	spawn_rotation = rotation

	# Setup attack area
	if attack_area:
		attack_area.body_entered.connect(_on_attack_area_body_entered)

	# Setup audio players
	_setup_audio_players()

	# Connect health signal and initialize health bar
	health_changed.connect(_on_health_changed)

	# Duplicate the health bar's StyleBox so each zombie has its own instance
	# This prevents all health bars from flashing when any zombie takes damage
	if health_bar:
		var fill_style = health_bar.get_theme_stylebox("fill")
		if fill_style:
			var unique_fill = fill_style.duplicate()
			health_bar.add_theme_stylebox_override("fill", unique_fill)

	_update_health_bar()


func _physics_process(delta):
	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Move and slide
	move_and_slide()

	# Check if fallen
	_check_fallen()

	# Update visual intensity based on difficulty scaling
	_update_difficulty_visual()

	# Update debug visuals
	_update_debug_visuals()

	# Idle groan sounds
	if not is_dead():
		groan_timer -= delta
		if groan_timer <= 0:
			groan_timer = randf_range(5.0, 15.0)  # Random interval between groans
			if audio_idle_groan and audio_idle_groan.stream:
				audio_idle_groan.play()


## Perform attack
func attack():
	is_attacking_flag = true

	# Play attack sound
	if audio_attack and audio_attack.stream:
		audio_attack.play()

	var hit_something = false

	# Check for players and training targets in attack range
	if attack_area:
		var bodies = attack_area.get_overlapping_bodies()
		for body in bodies:
			if body.is_in_group("players") or body.is_in_group("training_targets"):
				_hit_player(body)
				attack_hit.emit()
				hit_something = true
				break

	# Check for blocks in attack range (if no player/target hit)
	if not hit_something:
		_try_hit_blocks()

	# Reset attack flag after a short delay
	await get_tree().create_timer(0.2).timeout
	is_attacking_flag = false


## Check if zombie has fallen over
func _check_fallen():
	var up_dot = global_transform.basis.y.dot(Vector3.UP)

	if up_dot < fall_threshold and upright:
		upright = false
		fell_down.emit()
	elif up_dot >= fall_threshold:
		upright = true


## Handle damage to player
func _hit_player(player):
	if player.has_method("take_damage_rpc"):
		var my_id = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
		# Pass zombie position for damage indicator
		player.rpc("take_damage_rpc", damage, my_id, global_position)
	elif player.has_method("take_damage"):
		# Fallback for single-player
		player.take_damage(damage, global_position)

	# Trigger "Taste for Brains" warning on first successful hit
	var session_manager := get_tree().get_first_node_in_group("session_manager")
	if session_manager and session_manager.has_method("on_first_zombie_hit"):
		session_manager.on_first_zombie_hit()


## Try to hit blocks in attack range
## Uses multi-height raycasts to detect blocks at foot, chest, and head level
func _try_hit_blocks():
	# Find BlockHealthManager
	var block_manager = get_tree().get_first_node_in_group("block_health")
	if not block_manager:
		# Try to find it by searching game root
		var game_root = get_tree().root.get_child(0)
		block_manager = game_root.get_node_or_null("BlockHealthManager")

	if not block_manager:
		return  # No block manager found

	# Find GridMap
	var gridmap = get_tree().get_first_node_in_group("gridmap")
	if not gridmap:
		for node in get_tree().root.get_children():
			var gm = node.find_child("GridMap")
			if gm:
				gridmap = gm
				break

	if not gridmap:
		return  # No gridmap found

	# Multi-height raycast to find blocks at different heights
	# This ensures zombies can hit blocks at foot (0.5m), chest (1.5m), and head (2.5m) level
	var space_state = get_world_3d().direct_space_state
	var forward = -global_transform.basis.z
	var heights = [0.5, 1.5, 2.5]  # Foot, chest, head

	var closest_hit = null
	var closest_distance = INF
	var closest_grid_pos = null

	# Check all heights and find the closest block
	for height in heights:
		var start = global_position + Vector3(0, height, 0)
		var end = start + forward * attack_radius

		var query = PhysicsRayQueryParameters3D.create(start, end)
		var result = space_state.intersect_ray(query)

		if result and result.collider == gridmap:
			var distance = global_position.distance_to(result.position)
			if distance < closest_distance:
				closest_distance = distance
				closest_hit = result
				closest_grid_pos = gridmap.local_to_map(gridmap.to_local(result.position))

	# If we found a block, damage the closest one
	if closest_hit and closest_grid_pos:
		# Check if there's actually a block there
		if gridmap.get_cell_item(closest_grid_pos) != GridMap.INVALID_CELL_ITEM:
			# Damage the block
			var destroyed = block_manager.damage_block(closest_grid_pos, int(damage), self)
			if destroyed:
				attack_hit.emit()  # Treat block destruction like player hit


## Take damage (local)
var last_attacker: Node = null  # Track who last damaged this zombie

func take_damage(amount: float, attacker: Node = null):
	health -= amount
	health = max(0, health)

	# Track the attacker
	if attacker:
		last_attacker = attacker

	# Play damage sound
	if audio_damage and audio_damage.stream:
		audio_damage.play()

	# Emit signals for AI controller and health bar
	damage_taken.emit(amount, attacker)
	health_changed.emit(health)

	if health <= 0:
		die()


## Take damage (networked RPC)
@rpc("any_peer", "call_local", "reliable")
func take_damage_rpc(amount: float, from_peer: int):
	# Server/authority validates and applies damage
	if multiplayer.is_server() or not multiplayer.has_multiplayer_peer():
		# Find the attacker player node from peer ID
		var attacker: Node = null
		var all_players = get_tree().get_nodes_in_group("players")
		for player in all_players:
			if player.has_method("get_multiplayer_authority"):
				if player.get_multiplayer_authority() == from_peer:
					attacker = player
					break
			# Fallback for single-player (peer ID = 1)
			elif from_peer == 1 and all_players.size() > 0:
				attacker = all_players[0]
				break

		take_damage(amount, attacker)


## Die
func die():
	# Play death sound
	if audio_death and audio_death.stream:
		audio_death.play()

	# Spawn block drops
	spawn_block_drops()

	# Find the last attacker (player who killed this zombie)
	var killer: Node = null
	var all_players = get_tree().get_nodes_in_group("players")
	if last_attacker and all_players.has(last_attacker):
		killer = last_attacker

	died.emit(killer)

	if continuous_training:
		# Don't destroy - let AI controller handle respawn via reset()
		# The zombie will be reset when the episode ends
		pass
	else:
		# Destroy zombie (for non-training gameplay)
		queue_free()


## Spawn block drops and death effect when zombie dies
func spawn_block_drops() -> void:
	var death_position = global_position

	# Spawn death visual effect
	var DeathEffectScript = preload("res://scripts/effects/zombie_death_effect.gd")
	var death_effect = Node3D.new()
	death_effect.script = DeathEffectScript
	death_effect.global_position = death_position + Vector3(0, 1.0, 0)  # Chest height
	get_tree().root.call_deferred("add_child", death_effect)

	# Guaranteed block drop: 2-4 blocks per zombie
	var block_amount = randi_range(2, 4)

	# Create the item pickup node
	var ItemPickupScript = preload("res://scripts/items/item_pickup.gd")
	var pickup = Area3D.new()
	pickup.script = ItemPickupScript

	# Configure the pickup
	pickup.call_deferred("setup", "blocks", block_amount)

	# Add collision shape for pickup detection (2m radius)
	var collision_shape = CollisionShape3D.new()
	var sphere_shape = SphereShape3D.new()
	sphere_shape.radius = 2.0
	collision_shape.shape = sphere_shape
	pickup.add_child(collision_shape)

	# Add visual mesh (small block)
	var mesh_instance = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(0.4, 0.4, 0.4)

	# Create cardboard material to match placed blocks
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.45, 0.38, 0.28, 1)  # Darker tan/brown cardboard
	material.metallic = 0.0
	material.roughness = 0.95
	material.rim_enabled = true
	material.rim = 0.3
	material.rim_tint = 0.5
	box_mesh.material = material

	mesh_instance.mesh = box_mesh
	pickup.add_child(mesh_instance)

	# Raycast downward to find the ground
	var space_state = get_world_3d().direct_space_state
	var ray_start = death_position + Vector3(0, 1.0, 0)  # Start slightly above death position
	var ray_end = death_position + Vector3(0, -50.0, 0)  # Cast down up to 50m

	var query = PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.exclude = [self]  # Don't hit the dying zombie
	query.collision_mask = 0xFFFFFFFF  # Hit all layers

	var result = space_state.intersect_ray(query)

	var drop_position: Vector3
	if result:
		# Floor found - place item hovering slightly above it
		drop_position = result.position + Vector3(0, 0.3, 0)
	else:
		# No floor found (rare) - use original position
		drop_position = death_position + Vector3(0, 0.5, 0)

	pickup.global_position = drop_position

	# Add to scene
	get_tree().root.call_deferred("add_child", pickup)

	# 70% chance to also drop ammo
	if randf() < 0.7:
		var ammo_amount = randi_range(5, 10)

		# Create ammo pickup
		var ammo_pickup = Area3D.new()
		ammo_pickup.script = ItemPickupScript

		# Configure as ammo
		ammo_pickup.call_deferred("setup", "ammo", ammo_amount)

		# Add collision shape (same as blocks)
		var ammo_collision = CollisionShape3D.new()
		var ammo_sphere = SphereShape3D.new()
		ammo_sphere.radius = 2.0
		ammo_collision.shape = ammo_sphere
		ammo_pickup.add_child(ammo_collision)

		# Add visual mesh - cylinder for bullet/ammo
		var ammo_mesh_instance = MeshInstance3D.new()
		var cylinder_mesh = CylinderMesh.new()
		cylinder_mesh.top_radius = 0.15
		cylinder_mesh.bottom_radius = 0.15
		cylinder_mesh.height = 0.4

		# Create brass/gold material for ammo
		var ammo_material = StandardMaterial3D.new()
		ammo_material.albedo_color = Color(0.85, 0.65, 0.13, 1)  # Gold/brass color
		ammo_material.metallic = 0.7
		ammo_material.roughness = 0.3
		cylinder_mesh.material = ammo_material

		ammo_mesh_instance.mesh = cylinder_mesh
		ammo_pickup.add_child(ammo_mesh_instance)

		# Spawn slightly offset from block drop so they don't overlap
		var ammo_drop_position = drop_position + Vector3(0.5, 0, 0.5)
		ammo_pickup.global_position = ammo_drop_position

		# Add to scene
		get_tree().root.call_deferred("add_child", ammo_pickup)


## Get health
func get_health() -> float:
	return health


## Check if attacking
func is_attacking() -> bool:
	return is_attacking_flag


## Check if dead
func is_dead() -> bool:
	return health <= 0


## Set new spawn position (used for dynamic respawning)
func set_spawn_position(new_spawn_pos: Vector3):
	spawn_position = new_spawn_pos


## Reset zombie to spawn
func reset():
	global_position = spawn_position
	rotation = spawn_rotation
	velocity = Vector3.ZERO
	health = max_health
	is_attacking_flag = false
	upright = true
	health_changed.emit(health)


## Reset with random spawn position (for training variety)
func reset_random(spawn_area_radius: float = 10.0):
	# Random position within radius of original spawn
	var random_offset = Vector3(
		randf_range(-spawn_area_radius, spawn_area_radius),
		0,
		randf_range(-spawn_area_radius, spawn_area_radius)
	)

	global_position = spawn_position + random_offset
	rotation = Vector3(0, randf() * TAU, 0)  # Random Y rotation
	velocity = Vector3.ZERO
	health = max_health
	is_attacking_flag = false
	upright = true
	health_changed.emit(health)


## Update visual appearance based on difficulty scaling (speed multiplier)
func _update_difficulty_visual() -> void:
	if not ai_controller or not mesh_instance:
		return

	# Get current speed multiplier from AI controller
	var speed_mult = ai_controller.get_speed_multiplier()

	# Get mesh material
	var material = mesh_instance.get_active_material(0)
	if material and material is StandardMaterial3D:
		# Increase emission intensity as zombie gets faster (0.15 to 1.5)
		# This makes veteran zombies glow brighter - visual threat indicator
		var base_emission = 0.15
		var max_emission = 1.5
		var emission_intensity = lerp(base_emission, max_emission, (speed_mult - 1.0) / (ai_controller.max_speed_multiplier - 1.0))
		material.emission_energy_multiplier = emission_intensity


## Update health bar UI
func _update_health_bar() -> void:
	if not health_bar:
		return

	# Update progress bar value (0-100)
	health_bar.value = (health / max_health) * 100.0

	# Change color based on health percentage
	var health_percent := health / max_health
	var fill_style: StyleBoxFlat = health_bar.get_theme_stylebox("fill")

	if fill_style:
		if health_percent > 0.6:
			fill_style.bg_color = Color(0.3, 0.8, 0.3, 1)  # Green
		elif health_percent > 0.3:
			fill_style.bg_color = Color(0.9, 0.7, 0.2, 1)  # Orange
		else:
			fill_style.bg_color = Color(0.9, 0.2, 0.2, 1)  # Red


## Update debug visuals (show attack area when debug mode enabled)
func _update_debug_visuals() -> void:
	if not attack_area:
		return

	# Toggle debug visualization based on global state
	if GlobalGameState.debug_visuals:
		# Create debug mesh if it doesn't exist
		if not debug_attack_mesh:
			_create_debug_attack_mesh()
		# Show debug mesh
		if debug_attack_mesh:
			debug_attack_mesh.visible = true
	else:
		# Hide debug mesh
		if debug_attack_mesh:
			debug_attack_mesh.visible = false


## Create debug visualization mesh for attack area
func _create_debug_attack_mesh() -> void:
	if not attack_area:
		return

	# Get the collision shape from attack area
	var collision_shape = attack_area.get_node_or_null("CollisionShape3D")
	if not collision_shape or not collision_shape.shape:
		return

	# Create mesh instance
	debug_attack_mesh = MeshInstance3D.new()
	attack_area.add_child(debug_attack_mesh)

	# Create mesh based on collision shape type
	var shape = collision_shape.shape

	if shape is SphereShape3D:
		# Create sphere mesh matching the collision shape
		var sphere_mesh = SphereMesh.new()
		sphere_mesh.radius = shape.radius
		sphere_mesh.height = shape.radius * 2.0
		debug_attack_mesh.mesh = sphere_mesh
	elif shape is BoxShape3D:
		# Create box mesh matching the collision shape
		var box_mesh = BoxMesh.new()
		box_mesh.size = shape.size
		debug_attack_mesh.mesh = box_mesh
	elif shape is CapsuleShape3D:
		# Create capsule mesh matching the collision shape
		var capsule_mesh = CapsuleMesh.new()
		capsule_mesh.radius = shape.radius
		capsule_mesh.height = shape.height
		debug_attack_mesh.mesh = capsule_mesh

	# Create semi-transparent material
	var material = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.0, 0.0, 0.3)  # Semi-transparent red
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # No lighting
	material.no_depth_test = true  # Always visible through objects

	# Apply material to mesh
	debug_attack_mesh.set_surface_override_material(0, material)

	# Match the collision shape's transform
	debug_attack_mesh.transform = collision_shape.transform


## Handle health change signal
func _on_health_changed(new_health: float) -> void:
	_update_health_bar()


## Called when something enters attack area
func _on_attack_area_body_entered(body):
	# This is for collision detection, actual attack logic in attack()
	pass


## Setup audio players for zombie sounds
func _setup_audio_players() -> void:
	"""Create and configure AudioStreamPlayer3D nodes for zombie sounds"""
	# Audio file paths
	const AUDIO_PATHS := {
		"attack": "res://audio/sfx/zombie/attack_bite.ogg",
		"damage": "res://audio/sfx/zombie/hit_flesh.ogg",
		"death": "res://audio/sfx/zombie/death_01.ogg",
		"idle_groan": "res://audio/sfx/zombie/idle_groan_01.ogg",
	}

	# Create attack player
	audio_attack = AudioStreamPlayer3D.new()
	audio_attack.name = "AudioAttack"
	audio_attack.bus = "SFX"
	audio_attack.max_distance = 25.0
	audio_attack.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(audio_attack)
	_load_audio_stream(audio_attack, AUDIO_PATHS["attack"])

	# Create damage player
	audio_damage = AudioStreamPlayer3D.new()
	audio_damage.name = "AudioDamage"
	audio_damage.bus = "SFX"
	audio_damage.max_distance = 20.0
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

	# Create idle groan player
	audio_idle_groan = AudioStreamPlayer3D.new()
	audio_idle_groan.name = "AudioIdleGroan"
	audio_idle_groan.bus = "SFX"
	audio_idle_groan.max_distance = 40.0  # Groans travel far for atmosphere
	audio_idle_groan.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(audio_idle_groan)
	_load_audio_stream(audio_idle_groan, AUDIO_PATHS["idle_groan"])

	# Initialize groan timer
	groan_timer = randf_range(5.0, 15.0)


## Load audio stream into player (with graceful failure)
func _load_audio_stream(player: AudioStreamPlayer3D, path: String) -> void:
	if ResourceLoader.exists(path):
		player.stream = load(path)
	else:
		push_warning("[Zombie] Audio file not found: %s" % path)
