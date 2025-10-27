extends CharacterBody3D
## First-person shooter player controller for multiplayer
## Designed to work as training target for RL zombies

class_name FPSPlayer

signal health_changed(new_health: float)
signal died
signal respawned

# Movement
@export var move_speed := 5.0
@export var sprint_speed := 8.0
@export var jump_velocity := 4.5
@export var mouse_sensitivity := 0.002

# Combat
@export var max_health := 100.0
@export var respawn_delay := 3.0

# Physics
@export var gravity := 9.8

# State
var health := max_health
var is_dead := false
var can_move := true

# Camera
@onready var camera: Camera3D = $Head/Camera3D
@onready var head: Node3D = $Head
@onready var weapon: Node3D = $Head/Camera3D/Weapon

# Weapon bob
var bob_time := 0.0
var bob_frequency := 2.0
var bob_amplitude := 0.05
var weapon_base_position := Vector3.ZERO

# Spawn point
var spawn_position := Vector3.ZERO
var spawn_rotation := Vector3.ZERO

# Multiplayer
var player_id := 1


func _ready():
	add_to_group("players")

	# Store spawn point
	spawn_position = global_position
	spawn_rotation = rotation

	# Store weapon base position
	if weapon:
		weapon_base_position = weapon.position

	# Capture mouse for FPS controls
	if is_multiplayer_authority():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _enter_tree():
	# Set multiplayer authority (only for multiplayer mode with numeric names)
	# In single-player mode, default authority is used
	if multiplayer.has_multiplayer_peer():
		var peer_id = str(name).to_int()
		if peer_id > 0:
			set_multiplayer_authority(peer_id)


func _physics_process(delta):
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
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction = (head.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Sprint
	var current_speed = sprint_speed if Input.is_action_pressed("sprint") else move_speed

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	move_and_slide()

	# Weapon bobbing
	_update_weapon_bob(delta)

	# Shooting
	if Input.is_action_pressed("shoot"):
		shoot()


func _unhandled_input(event):
	if not is_multiplayer_authority():
		return

	if is_dead:
		return

	# Mouse look
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, -PI/2, PI/2)

	# Toggle mouse capture
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func shoot():
	# Basic raycast shooting
	var space_state = get_world_3d().direct_space_state
	var camera_pos = camera.global_position
	var camera_forward = -camera.global_transform.basis.z

	var query = PhysicsRayQueryParameters3D.create(
		camera_pos,
		camera_pos + camera_forward * 100.0
	)
	query.exclude = [self]

	var result = space_state.intersect_ray(query)
	if result:
		var hit_object = result.collider

		# Damage zombies via RPC
		if hit_object.is_in_group("zombies") and hit_object.has_method("take_damage_rpc"):
			var my_id = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
			hit_object.rpc("take_damage_rpc", 25.0, my_id)
			# Visual feedback could go here


func take_damage(amount: float):
	if is_dead:
		return

	health -= amount
	health = max(0, health)
	health_changed.emit(health)

	if health <= 0 and not is_dead:
		die()


## Take damage (networked RPC)
@rpc("any_peer", "call_local", "reliable")
func take_damage_rpc(amount: float, from_peer: int):
	# Authority validates and applies damage
	if is_multiplayer_authority():
		take_damage(amount)


func die():
	if is_dead:
		return

	is_dead = true
	can_move = false
	died.emit()

	print("Player ", name, " died!")

	# Respawn after delay
	await get_tree().create_timer(respawn_delay).timeout
	respawn()


func respawn():
	health = max_health
	is_dead = false
	can_move = true

	global_position = spawn_position
	rotation = spawn_rotation
	velocity = Vector3.ZERO

	health_changed.emit(health)
	respawned.emit()

	print("Player ", name, " respawned!")


func get_health() -> float:
	return health


func is_player_dead() -> bool:
	return is_dead


func set_spawn_point(pos: Vector3, rot: Vector3 = Vector3.ZERO):
	spawn_position = pos
	spawn_rotation = rot


func _update_weapon_bob(delta: float):
	if not weapon or not is_multiplayer_authority():
		return

	# Only bob when moving on ground
	var velocity_2d = Vector2(velocity.x, velocity.z)
	if velocity_2d.length() > 0.5 and is_on_floor():
		bob_time += delta * velocity_2d.length() / move_speed

		# Calculate bob offset
		var bob_offset = Vector3(
			cos(bob_time * bob_frequency) * bob_amplitude * 0.5,
			sin(bob_time * bob_frequency * 2.0) * bob_amplitude,
			0.0
		)

		weapon.position = weapon_base_position + bob_offset
	else:
		# Smoothly return to base position
		weapon.position = weapon.position.lerp(weapon_base_position, delta * 10.0)
		bob_time = 0.0
