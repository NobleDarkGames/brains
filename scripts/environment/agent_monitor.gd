extends Node
## Monitors active RL agents and displays statistics
## Useful for debugging multi-agent training

@export var enable_logging := true
@export var log_interval := 5.0  # Seconds between logs

var time_since_log := 0.0


func _ready():
	if enable_logging:
		await get_tree().create_timer(1.0).timeout  # Wait for all agents to initialize
		_log_agent_status()


func _process(delta):
	if not enable_logging:
		return

	time_since_log += delta
	if time_since_log >= log_interval:
		_log_agent_status()
		time_since_log = 0.0


func _log_agent_status():
	# Disabled to reduce console clutter
	pass


## Get current agent count
func get_agent_count() -> int:
	return get_tree().get_nodes_in_group("AGENT").size()


## Get current zombie count
func get_zombie_count() -> int:
	return get_tree().get_nodes_in_group("zombies").size()
