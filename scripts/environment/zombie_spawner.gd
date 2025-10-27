extends Node3D
## Spawns multiple zombie agents for multi-agent RL training
## All zombies share the same policy but act independently

class_name ZombieSpawner

@export var zombie_scene: PackedScene
@export var num_zombies := 5
@export var spawn_radius := 15.0
@export var spawn_height := 0.5
@export var training_phase := 1  # Phase for all spawned zombies
@export var continuous_training := true  # Enable respawning
@export var spawn_on_ready := true

## Center point for spawning
@export var spawn_center := Vector3.ZERO

var spawned_zombies := []


func _ready():
	print("=== ZombieSpawner._ready() called ===")
	if spawn_on_ready:
		spawn_all_zombies()


## Spawn all zombies at random positions
func spawn_all_zombies():
	print("Spawning ", num_zombies, " zombies for training...")

	for i in range(num_zombies):
		spawn_zombie(i)

	print("Spawned ", spawned_zombies.size(), " zombies successfully")


## Spawn a single zombie
func spawn_zombie(index: int = -1) -> Node3D:
	# Only server/host spawns zombies (MultiplayerSpawner replicates to clients)
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return null

	if zombie_scene == null:
		push_error("ZombieSpawner: zombie_scene not set!")
		return null

	# Calculate spawn position
	var spawn_pos = _get_spawn_position(index)

	# Instance zombie
	var zombie = zombie_scene.instantiate()
	zombie.global_position = spawn_pos

	# Server owns all zombies
	zombie.set_multiplayer_authority(1)

	# Configure zombie
	if zombie.has_method("set_continuous_training"):
		zombie.continuous_training = continuous_training

	# Configure AI controller
	var ai_controller = zombie.get_node_or_null("AIController")
	if ai_controller:
		ai_controller.training_phase = training_phase

		# Set unique policy name if needed (default "shared_policy" means all share)
		# ai_controller.policy_name = "shared_policy"  # Already default
	else:
		push_warning("Zombie ", index, " has no AIController node")

	# Add to scene (this triggers _ready() which adds to AGENT group)
	add_child(zombie)
	spawned_zombies.append(zombie)

	# Debug output AFTER adding to tree so _ready() has been called
	if ai_controller:
		print("Zombie ", index, " spawned - AIController control_mode: ", ai_controller.control_mode, ", in AGENT group: ", ai_controller.is_in_group("AGENT"))

	# Connect to death signal for respawning
	if zombie.has_signal("died"):
		zombie.died.connect(_on_zombie_died.bind(zombie, index))

	return zombie


## Calculate spawn position for a zombie
func _get_spawn_position(index: int) -> Vector3:
	if index < 0:
		index = spawned_zombies.size()

	# Arrange in a circle pattern
	var angle = (index / float(num_zombies)) * TAU
	var offset = Vector3(
		cos(angle) * spawn_radius,
		0,
		sin(angle) * spawn_radius
	)

	# Add some randomness to avoid perfect circle
	offset.x += randf_range(-2.0, 2.0)
	offset.z += randf_range(-2.0, 2.0)

	return spawn_center + offset + Vector3.UP * spawn_height


## Called when a zombie dies
func _on_zombie_died(zombie: Node3D, original_index: int):
	# Zombie respawning is handled by the AI controller's reset()
	# This is just for tracking
	pass


## Get all active zombies
func get_active_zombies() -> Array:
	var active := []
	for zombie in spawned_zombies:
		if is_instance_valid(zombie) and not zombie.is_queued_for_deletion():
			active.append(zombie)
	return active


## Get count of active zombies
func get_zombie_count() -> int:
	return get_active_zombies().size()


## Remove all zombies
func clear_zombies():
	for zombie in spawned_zombies:
		if is_instance_valid(zombie):
			zombie.queue_free()
	spawned_zombies.clear()


## Spawn additional zombies
func spawn_additional(count: int):
	var start_index = spawned_zombies.size()
	for i in range(count):
		spawn_zombie(start_index + i)
