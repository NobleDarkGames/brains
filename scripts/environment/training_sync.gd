extends Node
## Manages the Sync node for real-time RL training
## Connects multiple zombie agents to shared gdrl service on port 11008

@export var port := 11008
@export var timeout := 60  # Connection timeout
@export var action_repeat := 8  # How many physics frames between RL actions
@export var speed_up := 1  # Time scale for training (1 = realtime)

var sync_node = null


func _ready():
	# Find the Sync node (added by Godot RL Agents plugin)
	sync_node = get_node_or_null("../Sync")

	if sync_node == null:
		push_error("Sync node not found! Make sure Godot RL Agents plugin is installed.")
		return

	# Configure sync node for real-time training
	if sync_node.has_method("set_port"):
		sync_node.set_port(port)

	if sync_node.has_method("set_timeout"):
		sync_node.set_timeout(timeout)

	if sync_node.has_method("set_action_repeat"):
		sync_node.set_action_repeat(action_repeat)

	if sync_node.has_method("set_speed_up"):
		sync_node.set_speed_up(speed_up)

	print("Training sync configured:")
	print("  Port: ", port)
	print("  Action repeat: ", action_repeat)
	print("  Speed up: ", speed_up)
	print("  Waiting for gdrl connection...")


func _process(_delta):
	# Monitor connection status
	if sync_node and sync_node.has_method("is_connected"):
		if sync_node.is_connected():
			# Connected to gdrl service
			pass


## Get number of active agents
func get_agent_count() -> int:
	var agents = get_tree().get_nodes_in_group("ai_agents")
	return agents.size()


## Get sync status
func is_connected() -> bool:
	if sync_node and sync_node.has_method("is_connected"):
		return sync_node.is_connected()
	return false
