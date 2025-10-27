extends CharacterBody3D
## Dummy player for training zombie agents
## Can be stationary or move in patterns for different training phases

class_name PlayerDummy

@export var movement_pattern := "stationary"  # stationary, circle, random, flee
@export var movement_speed := 3.0
@export var movement_radius := 10.0
@export var max_health := 100.0

var health := max_health
var time := 0.0
var spawn_position := Vector3.ZERO


func _ready():
	add_to_group("players")
	spawn_position = global_position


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


func take_damage(amount: float):
	health -= amount
	health = max(0, health)

	if health <= 0:
		die()


func die():
	# Respawn after short delay for continuous training
	await get_tree().create_timer(2.0).timeout
	reset()


func reset():
	global_position = spawn_position
	health = max_health
	velocity = Vector3.ZERO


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
