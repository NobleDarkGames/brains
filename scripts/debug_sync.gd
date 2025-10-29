extends "res://addons/godot_rl_agents/sync.gd"
## Debug wrapper for Sync node to add logging

var initial_reset_done := false  # Track if we've completed the initial handshake reset

# Reward tracking for continuous training (no episode boundaries)
var reward_sample_interval := 10.0  # Sample rewards every 10 seconds
var time_since_sample := 0.0
var sample_count := 0
var accumulated_rewards: Array[float] = []
var debug_frame_count := 0
var debug_printed_first_call := false

func _ready():
	print("=== DEBUG: Sync._ready() START ===")
	print("Waiting one frame to ensure all nodes are ready...")
	await get_tree().process_frame
	print("Frame processed, about to pause tree")
	get_tree().set_pause(true)
	print("Tree paused, calling _initialize()")
	_initialize()
	print("_initialize() returned, waiting 1 second")
	await get_tree().create_timer(1.0).timeout
	print("Timer finished, unpausing tree")
	get_tree().set_pause(false)
	print("=== DEBUG: Sync._ready() COMPLETE ===")

func _initialize():
	print("=== DEBUG: _initialize() START ===")
	print("Calling _get_agents()")
	_get_agents()
	print("Back from _get_agents()")

	# Call the rest of parent's _initialize
	args = _get_args()
	Engine.physics_ticks_per_second = _get_speedup() * 60
	Engine.time_scale = _get_speedup() * 1.0
	prints("physics ticks", Engine.physics_ticks_per_second, Engine.time_scale, _get_speedup(), speed_up)

	_set_heuristic("human", all_agents)

	_initialize_training_agents()
	_initialize_inference_agents()
	_initialize_demo_recording()

	_set_seed()
	_set_action_repeat()
	initialized = true
	print("=== DEBUG: _initialize() COMPLETE ===")

func _get_agents():
	print("=== DEBUG: _get_agents() START ===")
	print("Searching for AGENT group...")
	var agents_in_group = get_tree().get_nodes_in_group("AGENT")
	print("Found ", agents_in_group.size(), " nodes in AGENT group")

	if agents_in_group.size() == 0:
		print("ERROR: No agents found in AGENT group!")
		return

	for agent in agents_in_group:
		print("  - ", agent.get_path(), " control_mode: ", agent.control_mode)

	# Call parent's _get_agents
	all_agents = get_tree().get_nodes_in_group("AGENT")
	for agent in all_agents:
		_set_agent_mode(agent)

		if agent.control_mode == agent.ControlModes.TRAINING:
			agents_training.append(agent)
			print("    -> Added to agents_training")
		elif agent.control_mode == agent.ControlModes.ONNX_INFERENCE:
			agents_inference.append(agent)
			print("    -> Added to agents_inference")
		elif agent.control_mode == agent.ControlModes.HUMAN:
			agents_heuristic.append(agent)
			print("    -> Added to agents_heuristic")

	var training_agent_count = agents_training.size()
	agents_training_policy_names.resize(training_agent_count)
	for i in range(0, training_agent_count):
		agents_training_policy_names[i] = agents_training[i].policy_name

	print("=== GDRL Sync Agent Summary ===")
	print("Total agents: ", all_agents.size())
	print("Training agents: ", agents_training.size())
	print("Inference agents: ", agents_inference.size())
	print("Heuristic agents: ", agents_heuristic.size())
	if agents_training.size() > 0:
		print("Training agent policy names:")
		for i in range(agents_training.size()):
			print("  ", i, ": ", agents_training_policy_names[i])
	else:
		print("WARNING: No training agents found!")
	print("===============================")


## Override _reset_agents to only reset on first call (handshake)
## After that, agents reset individually when they die
func _reset_agents(agents = all_agents):
	if not initial_reset_done:
		print("[SYNC] Performing initial reset for GDRL handshake")
		super._reset_agents(agents)
		initial_reset_done = true
	else:
		print("[SYNC] Ignoring episode reset - agents reset individually on death")
		# Don't call super - skip the reset but let training continue


## Override _training_process to sample rewards periodically
func _training_process():
	super._training_process()

	# Debug: Print first call only once
	if not debug_printed_first_call:
		print("[SYNC DEBUG] First call to _training_process. connected=", connected, " agents_training=", agents_training.size())
		debug_printed_first_call = true

	# Track time and sample rewards periodically
	if connected and agents_training.size() > 0:
		# Use physics delta time since _training_process is called in _physics_process
		var delta = 1.0 / Engine.physics_ticks_per_second
		time_since_sample += delta
		debug_frame_count += 1

		# Show progress every 120 frames (2 seconds at 60fps)
		if debug_frame_count % 120 == 0:
			print("[SYNC DEBUG] Training active. Time since last sample: %.1fs / %.1fs" % [time_since_sample, reward_sample_interval])

		if time_since_sample >= reward_sample_interval:
			print("[SYNC DEBUG] Sampling rewards now! time=%.1fs" % time_since_sample)
			_sample_rewards()
			time_since_sample = 0.0
			debug_frame_count = 0
	else:
		# Debug why we're not accumulating time
		if debug_frame_count % 120 == 0:
			#print("[SYNC DEBUG] NOT accumulating time. connected=", connected, " agents=", agents_training.size())
			pass


## Sample current rewards and survival time from all agents
func _sample_rewards() -> void:
	if agents_training.size() == 0:
		print("[SYNC ERROR] No training agents to sample!")
		return

	var total_reward := 0.0
	var total_survival := 0.0
	var agent_count := 0
	var valid_rewards := 0
	var valid_survivals := 0

	for agent in agents_training:
		if not is_instance_valid(agent):
			continue

		# Access episode_reward from ZombieAIController (accumulated over agent's lifetime)
		# GDRL zeros agent.reward after each step, so we need the accumulated value
		var agent_reward: float = agent.episode_reward if "episode_reward" in agent else 0.0

		# Calculate current survival time (time since last spawn)
		var current_time := Time.get_ticks_msec() / 1000.0
		var spawn_time: float = agent.spawn_time if "spawn_time" in agent else current_time
		var survival_time := current_time - spawn_time

		var agent_name: String = agent.get_parent().name if agent.get_parent() else "Unknown"

		if agent_reward != 0.0:  # Only log non-zero rewards to reduce spam
			print("[SYNC DEBUG] Agent ", agent_name, " reward=%.2f survival=%.1fs" % [agent_reward, survival_time])

		total_reward += agent_reward
		total_survival += survival_time
		agent_count += 1

		if agent_reward != 0.0:
			valid_rewards += 1
		if survival_time > 0.1:  # Count agents that have been alive for more than 0.1s
			valid_survivals += 1

	if agent_count > 0:
		var mean_reward := total_reward / agent_count
		var mean_survival := total_survival / agent_count
		sample_count += 1

		print("[SYNC] Sample #%d: reward=%.3f (%d active) survival=%.1fs" % [sample_count, mean_reward, valid_rewards, mean_survival])

		# Emit to reward tracker with both metrics
		var reward_tracker = get_node_or_null("/root/MultiplayerFPSGame/RewardTracker")
		if reward_tracker:
			if reward_tracker.has_signal("metrics_sampled"):
				# New signal with both reward and survival time
				reward_tracker.emit_signal("metrics_sampled", mean_reward, mean_survival, sample_count)
				print("[SYNC] ✓ Metrics emitted to RewardTracker")
			elif reward_tracker.has_signal("episode_completed"):
				# Fallback to old signal (reward only)
				reward_tracker.emit_signal("episode_completed", mean_reward, sample_count)
				print("[SYNC] ✓ Reward emitted to RewardTracker (old signal)")
			else:
				print("[SYNC ERROR] RewardTracker missing signals!")
		else:
			print("[SYNC ERROR] RewardTracker not found at /root/MultiplayerFPSGame/RewardTracker")
	else:
		print("[SYNC ERROR] No valid agents found for sampling!")
