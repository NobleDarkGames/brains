extends CharacterBody3D
## Dummy player for training zombie agents
## Can be stationary or move in patterns for different training phases

class_name PlayerDummy

@export var movement_pattern := "stationary"  # stationary, circle, random, flee
@export var movement_speed := 3.0
@export var movement_radius := 10.0
@export var max_health := 100.0
@export var is_training_dummy := false  # If true, acts as training target (non-respawning)

var health := max_health
var time := 0.0
var spawn_position := Vector3.ZERO
var is_dead_flag := false


func _ready():
	# Training dummies join training_targets group, regular dummies join players
	if is_training_dummy:
		add_to_group("training_targets")
	else:
		add_to_group("players")

	spawn_position = global_position

	# Visual modification for training dummies (laying down)
	if is_training_dummy:
		_setup_training_dummy_visuals()


func _physics_process(delta):
	time += delta

	match movement_pattern:
		"stationary":
			velocity = Vector3.ZERO

		"circle":
			# Move in circle around spawn point
			var angle = time * 0.5
			var offset = Vector3(
				cos(angle) * movement_radius,
				0,
				sin(angle) * movement_radius
			)
			var target = spawn_position + offset
			velocity = (target - global_position).normalized() * movement_speed

		"random":
			# Random walk
			if randf() < 0.02:  # Change direction occasionally
				velocity = Vector3(
					randf_range(-1, 1),
					0,
					randf_range(-1, 1)
				).normalized() * movement_speed

		"flee":
			# Flee from nearest zombie
			var nearest_zombie = _get_nearest_zombie()
			if nearest_zombie:
				var flee_dir = (global_position - nearest_zombie.global_position).normalized()
				velocity = flee_dir * movement_speed
			else:
				velocity = Vector3.ZERO

	move_and_slide()


func take_damage(amount: float, attacker_position: Vector3 = Vector3.ZERO):
	if is_dead_flag:
		return

	health -= amount
	health = max(0, health)

	if health <= 0:
		die()


## Take damage (networked RPC - for compatibility with zombie attacks)
@rpc("any_peer", "call_local", "reliable")
func take_damage_rpc(amount: float, from_peer: int, attacker_position: Vector3 = Vector3.ZERO):
	take_damage(amount, attacker_position)


func die():
	is_dead_flag = true

	if is_training_dummy:
		# Training dummies don't respawn - they're one-time training aids
		queue_free()
	else:
		# Regular dummies respawn for continuous training
		await get_tree().create_timer(2.0).timeout
		reset()


func reset():
	global_position = spawn_position
	health = max_health
	velocity = Vector3.ZERO
	is_dead_flag = false


## Get health (for zombie AI observations)
func get_health() -> float:
	return health


## Check if dead (for compatibility with player systems)
func is_dead() -> bool:
	return is_dead_flag


## Setup visual appearance for training dummies
func _setup_training_dummy_visuals() -> void:
	# Rotate to lay horizontally (wounded/dead player appearance)
	rotation_degrees.x = 90.0

	# Find and tint mesh blue
	var mesh_instance: MeshInstance3D = null
	for child in get_children():
		if child is MeshInstance3D:
			mesh_instance = child
			break

	if mesh_instance:
		var material: StandardMaterial3D = mesh_instance.get_active_material(0)
		if material:
			# Duplicate material so we don't affect other instances
			var training_material: StandardMaterial3D = material.duplicate()
			training_material.albedo_color = Color(0.3, 0.5, 1.0, 1.0)  # Blue tint
			training_material.emission_enabled = true
			training_material.emission = Color(0.2, 0.4, 0.8, 1.0)  # Subtle blue glow
			training_material.emission_energy_multiplier = 0.3
			mesh_instance.set_surface_override_material(0, training_material)


func _get_nearest_zombie():
	var zombies = get_tree().get_nodes_in_group("zombies")
	if zombies.size() == 0:
		return null

	var nearest = zombies[0]
	var nearest_dist = global_position.distance_to(nearest.global_position)

	for zombie in zombies:
		var dist = global_position.distance_to(zombie.global_position)
		if dist < nearest_dist:
			nearest = zombie
			nearest_dist = dist

	return nearest
