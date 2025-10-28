extends CharacterBody3D
## Zombie character controlled by RL agent
## Handles physics, health, attacks, and visual representation

class_name Zombie

signal attack_hit
signal fell_down
signal died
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


func _ready():
	add_to_group("zombies")
	spawn_position = global_position
	spawn_rotation = rotation

	# Setup attack area
	if attack_area:
		attack_area.body_entered.connect(_on_attack_area_body_entered)

	# Connect health signal and initialize health bar
	health_changed.connect(_on_health_changed)
	_update_health_bar()


func _physics_process(delta):
	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Move and slide
	move_and_slide()

	# Check if fallen
	_check_fallen()


## Perform attack
func attack():
	is_attacking_flag = true

	# Check for players in attack range
	if attack_area:
		var bodies = attack_area.get_overlapping_bodies()
		for body in bodies:
			if body.is_in_group("players"):
				_hit_player(body)
				attack_hit.emit()
				break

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
		player.rpc("take_damage_rpc", damage, my_id)
	elif player.has_method("take_damage"):
		# Fallback for single-player
		player.take_damage(damage)


## Take damage (local)
func take_damage(amount: float, attacker: Node = null):
	health -= amount
	health = max(0, health)

	print("[Zombie] ", name, " took ", amount, " damage. Health: ", health)

	# Emit signals for AI controller and health bar
	damage_taken.emit(amount, attacker)
	health_changed.emit(health)

	if health <= 0:
		print("[Zombie] ", name, " health <= 0, calling die()")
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
	print("[Zombie] ", name, " died! Emitting signal. continuous_training=", continuous_training)
	died.emit()

	if continuous_training:
		# Don't destroy - let AI controller handle respawn via reset()
		# The zombie will be reset when the episode ends
		print("[Zombie] ", name, " waiting for AI controller to reset")
	else:
		# Destroy zombie (for non-training gameplay)
		print("[Zombie] ", name, " queue_free()")
		queue_free()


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
	print("[Zombie] ", name, " reset() called. Respawning at ", spawn_position)
	global_position = spawn_position
	rotation = spawn_rotation
	velocity = Vector3.ZERO
	health = max_health
	is_attacking_flag = false
	upright = true
	health_changed.emit(health)
	print("[Zombie] ", name, " respawned with ", health, " health")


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


## Handle health change signal
func _on_health_changed(new_health: float) -> void:
	_update_health_bar()


## Called when something enters attack area
func _on_attack_area_body_entered(body):
	# This is for collision detection, actual attack logic in attack()
	pass
