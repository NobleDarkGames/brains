extends Node
## Tracks and aggregates rewards from multiple RL agents
## Calculates mean reward per episode for visualization

class_name RewardTracker

signal episode_completed(mean_reward: float, episode_number: int)
signal metrics_sampled(mean_reward: float, mean_survival: float, sample_number: int)

# Episode tracking
var current_episode := 0
var episode_rewards: Array[float] = []  # Rewards for current episode
var agent_episode_ends := {}  # Track which agents have ended their episode

# Agent tracking
var registered_agents: Array[ZombieAIController] = []
var total_agents := 0


func _ready() -> void:
	# Connect to reward graph
	call_deferred("_connect_to_graph")

	# Auto-register all zombie AI controllers
	call_deferred("_register_agents")


## Register all zombie AI controllers in the scene
func _register_agents() -> void:
	# Wait briefly for zombies to spawn (they spawn immediately in _ready)
	await get_tree().create_timer(0.5).timeout

	var zombies := get_tree().get_nodes_in_group("zombies")

	for zombie in zombies:
		if zombie.has_node("AIController"):
			var ai_controller = zombie.get_node("AIController")
			register_agent(ai_controller)

	print("[RewardTracker] Registered ", registered_agents.size(), " agents")

	if registered_agents.size() == 0:
		print("[RewardTracker] WARNING: No agents found! Will retry in 0.5 seconds...")
		await get_tree().create_timer(0.5).timeout
		_register_agents()


## Register a single agent for tracking
func register_agent(agent) -> void:
	if agent in registered_agents:
		return

	registered_agents.append(agent)
	total_agents = registered_agents.size()

	# Connect to agent's episode end signal
	if agent.has_signal("episode_ended"):
		agent.episode_ended.connect(_on_agent_episode_ended.bind(agent))
		print("[RewardTracker] Connected to agent: ", agent.get_parent().name, " episode_ended signal")
	else:
		print("[RewardTracker] WARNING: Agent ", agent.get_parent().name, " does not have episode_ended signal!")

	print("[RewardTracker] Registered agent: ", agent.get_parent().name)


## Handle agent episode end (NOTE: Not used in continuous training mode)
## Continuous training uses time-based sampling from debug_sync.gd instead
func _on_agent_episode_ended(episode_reward: float, episode_number: int, agent) -> void:
	# This is only called during initial GDRL handshake (episode 0)
	# Continuous training bypasses episode boundaries
	pass


## Complete episode and emit mean reward (NOTE: Called directly by debug_sync for time-based samples)
func _complete_episode(episode_number: int) -> void:
	if episode_rewards.size() == 0:
		return

	# Calculate mean reward
	var mean_reward := 0.0
	for reward in episode_rewards:
		mean_reward += reward
	mean_reward /= episode_rewards.size()

	# Emit signal with aggregated data
	current_episode = episode_number
	episode_completed.emit(mean_reward, current_episode)

	# Reset for next sample
	episode_rewards.clear()
	agent_episode_ends.clear()


## Get current episode number
func get_current_episode() -> int:
	return current_episode


## Get number of registered agents
func get_agent_count() -> int:
	return total_agents


## Connect to reward graph for visualization
func _connect_to_graph() -> void:
	# Find reward graph in scene
	var graph = get_node_or_null("/root/MultiplayerFPSGame/TrainingUI/RewardGraph")

	if graph:
		# Connect new dual-metric signal if available
		if graph.has_method("add_metrics"):
			metrics_sampled.connect(graph.add_metrics)
			print("[RewardTracker] Connected metrics_sampled to RewardGraph.add_metrics()")
		# Fallback to old single-metric signal
		elif graph.has_method("add_reward"):
			episode_completed.connect(graph.add_reward)
			print("[RewardTracker] Connected episode_completed to RewardGraph.add_reward()")
		else:
			print("[RewardTracker] Warning: RewardGraph has no compatible methods")
	else:
		print("[RewardTracker] Warning: RewardGraph not found")
