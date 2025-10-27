extends "res://addons/godot_rl_agents/sync.gd"
## Debug wrapper for Sync node to add logging

var initial_reset_done := false  # Track if we've completed the initial handshake reset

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
