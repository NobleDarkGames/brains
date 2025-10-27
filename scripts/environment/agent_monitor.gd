extends Node
## Monitors active RL agents and displays statistics
## Useful for debugging multi-agent training

@export var enable_logging := true
@export var log_interval := 5.0  # Seconds between logs

var time_since_log := 0.0


func _ready():
	if enable_logging:
		print("=== Agent Monitor Started ===")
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
	var agents = get_tree().get_nodes_in_group("AGENT")
	var zombies = get_tree().get_nodes_in_group("zombies")
	var players = get_tree().get_nodes_in_group("players")

	print("\n=== Agent Status ===")
	print("Total agents: ", agents.size())
	print("Zombies: ", zombies.size())
	print("Players: ", players.size())

	# Detailed agent info
	for i in range(min(3, agents.size())):  # Show first 3 agents
		var agent = agents[i]
		var parent = agent.get_parent()
		var pos = parent.global_position if parent is Node3D else Vector3.ZERO
		print("  Agent ", i, ": ", agent.name, " at ", pos)

	if agents.size() > 3:
		print("  ... and ", agents.size() - 3, " more agents")


## Get current agent count
func get_agent_count() -> int:
	return get_tree().get_nodes_in_group("AGENT").size()


## Get current zombie count
func get_zombie_count() -> int:
	return get_tree().get_nodes_in_group("zombies").size()
