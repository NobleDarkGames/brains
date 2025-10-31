extends Node
## Global game state singleton
## Stores settings that persist between scene changes

# Signals
signal game_fully_initialized  # Emitted when game scene is fully loaded and ready

# Event naming (easy to change)
const EVENT_NAME := "Danger Time"  # TODO: Replace with final name

# Multiplayer settings
var is_solo_mode := true  # Default to solo mode for testing
var is_host := false
var server_address := "127.0.0.1"
var server_port := 7777

# Loading screen target (set by menu before loading screen)
var loading_target_scene := ""

# Game settings (configurable by player)
var num_zombies := 20
var num_training_dummies := 4  # Stationary wounded targets that teach zombies to attack
var player_health := 100.0
var weapon_damage := 25.0
var fire_rate := 0.15

# Danger Time settings (horde mechanic inspired by 7 Days to Die)
var danger_time_enabled := true
var normal_time_duration := 240.0  # 4 minutes of normal gameplay
var danger_time_duration := 60.0   # 1 minute of danger time
var danger_time_warning_seconds := 10.0  # Warning before danger time starts

# Block building settings
var block_size := 1.5  # Size of building blocks (1.5m allows players/zombies to fit through gaps)

# Game Session settings
var game_max_time_minutes := 45.0  # Maximum session duration in minutes
var game_lives := 3  # Number of lives per player

# Player Scoring Formula settings
var score_kill_points := 100.0  # Points per zombie kill
var score_danger_kill_multiplier := 1.5  # Multiplier for kills during Danger Time
var score_damage_dealt_multiplier := 0.5  # Points per damage dealt
var score_blocks_placed_points := 15.0  # Points per block placed
var score_blocks_destroyed_points := 8.0  # Points per block destroyed
var score_distance_traveled_multiplier := 2.0  # Points per meter traveled
var score_unique_areas_points := 25.0  # Points per unique 10x10m area visited
var score_engagement_multiplier := 0.3  # Points per damage taken (engagement)
var score_engagement_cap := 200.0  # Maximum points from damage taken
var score_survival_bonus_cap := 50.0  # Cap on survival time bonus (sqrt of seconds)

# Agent Reward System settings
var agent_reward_template := "Balanced"  # Current template name
var reward_move_toward_player := 0.5
var reward_attack_hit := 20.0
var reward_maintain_balance := 0.1
var reward_close_proximity := 0.3
var reward_evasion := 2.0
var reward_pack_coordination := 2.0
var reward_block_destroyed := 1.0
var penalty_fall := -5.0
var penalty_stuck := -0.2
var penalty_airborne := -0.15
var penalty_juke := -0.1
var penalty_energy_cost := 0.2
var penalty_melee_damage := 0.3
var penalty_ranged_damage := 1.5
var melee_range_threshold := 3.5

# Training settings (for GDRL integration)
var training_port := 11008  # Port for GDRL server connection
var training_speedup := 1  # Training speed multiplier (1 = realtime)
var training_max_episode_steps := 100000  # Maximum steps per episode
var training_visualization := false  # Show GDRL visualization

# Debug settings
var debug_visuals := false  # Show collision shapes and other debug visuals


func reset():
	"""Reset all state to defaults"""
	is_solo_mode = false
	is_host = false
	server_address = "127.0.0.1"
	server_port = 7777
	num_zombies = 20
	player_health = 100.0
	weapon_damage = 25.0
	fire_rate = 0.15
	danger_time_enabled = true
	normal_time_duration = 240.0
	danger_time_duration = 60.0
	danger_time_warning_seconds = 10.0
	block_size = 1.5
	game_max_time_minutes = 45.0
	game_lives = 3
	score_kill_points = 100.0
	score_danger_kill_multiplier = 1.5
	score_damage_dealt_multiplier = 0.5
	score_blocks_placed_points = 15.0
	score_blocks_destroyed_points = 8.0
	score_distance_traveled_multiplier = 2.0
	score_unique_areas_points = 25.0
	score_engagement_multiplier = 0.3
	score_engagement_cap = 200.0
	score_survival_bonus_cap = 50.0
	agent_reward_template = "Balanced"
	reward_move_toward_player = 0.5
	reward_attack_hit = 20.0
	reward_maintain_balance = 0.1
	reward_close_proximity = 0.3
	reward_evasion = 2.0
	reward_pack_coordination = 2.0
	reward_block_destroyed = 1.0
	penalty_fall = -5.0
	penalty_stuck = -0.2
	penalty_airborne = -0.15
	penalty_juke = -0.1
	penalty_energy_cost = 0.2
	penalty_melee_damage = 0.3
	penalty_ranged_damage = 1.5
	melee_range_threshold = 3.5
	training_port = 11008
	training_speedup = 1
	training_max_episode_steps = 100000
	training_visualization = false


func _ready():
	"""Auto-load user settings on game start"""
	load_user_settings()


## Export training configuration to JSON file for train.py script
func export_training_config(file_path: String = "training_config.json") -> bool:
	"""Export current training settings to JSON file for Python launcher"""
	var config = {
		"training": {
			"port": training_port,
			"speedup": training_speedup,
			"max_episode_steps": training_max_episode_steps,
			"visualization": training_visualization
		},
		"game": {
			"mode": "editor",  # Default to editor mode
			"scene": "res://scenes/game/multiplayer_fps_game.tscn",
			"executable": "godot"
		},
		"session": {
			"monitor_sessions": true,  # Monitor game session start/end
			"restart_gdrl_on_end": true  # Restart GDRL on session end (clean training runs)
		}
	}

	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(config, "\t"))
		file.close()
		print("[GlobalGameState] Training config exported to: ", file_path)
		return true
	else:
		push_error("[GlobalGameState] Failed to export training config to: " + file_path)
		return false


## Save user settings to persistent config file
func save_user_settings() -> bool:
	"""Save all configurable settings to user://game_settings.cfg"""
	var config := ConfigFile.new()

	# Game Session
	config.set_value("game_session", "lives", game_lives)
	config.set_value("game_session", "max_time_minutes", game_max_time_minutes)

	# Gameplay
	config.set_value("gameplay", "num_zombies", num_zombies)
	config.set_value("gameplay", "player_health", player_health)
	config.set_value("gameplay", "weapon_damage", weapon_damage)
	config.set_value("gameplay", "fire_rate", fire_rate)

	# Danger Time
	config.set_value("danger_time", "enabled", danger_time_enabled)
	config.set_value("danger_time", "normal_duration", normal_time_duration)
	config.set_value("danger_time", "danger_duration", danger_time_duration)

	# Scoring - Combat
	config.set_value("scoring_combat", "kill_points", score_kill_points)
	config.set_value("scoring_combat", "danger_kill_multiplier", score_danger_kill_multiplier)
	config.set_value("scoring_combat", "damage_dealt_multiplier", score_damage_dealt_multiplier)

	# Scoring - Builder
	config.set_value("scoring_builder", "blocks_placed_points", score_blocks_placed_points)
	config.set_value("scoring_builder", "blocks_destroyed_points", score_blocks_destroyed_points)

	# Scoring - Explorer
	config.set_value("scoring_explorer", "distance_multiplier", score_distance_traveled_multiplier)
	config.set_value("scoring_explorer", "unique_areas_points", score_unique_areas_points)

	# Scoring - Engagement & Survival
	config.set_value("scoring_engagement", "engagement_multiplier", score_engagement_multiplier)
	config.set_value("scoring_engagement", "engagement_cap", score_engagement_cap)
	config.set_value("scoring_engagement", "survival_cap", score_survival_bonus_cap)

	# Agent Rewards
	config.set_value("agent_rewards", "template", agent_reward_template)
	config.set_value("agent_rewards", "move_toward_player", reward_move_toward_player)
	config.set_value("agent_rewards", "attack_hit", reward_attack_hit)
	config.set_value("agent_rewards", "maintain_balance", reward_maintain_balance)
	config.set_value("agent_rewards", "close_proximity", reward_close_proximity)
	config.set_value("agent_rewards", "evasion", reward_evasion)
	config.set_value("agent_rewards", "pack_coordination", reward_pack_coordination)
	config.set_value("agent_rewards", "block_destroyed", reward_block_destroyed)
	config.set_value("agent_rewards", "fall", penalty_fall)
	config.set_value("agent_rewards", "stuck", penalty_stuck)
	config.set_value("agent_rewards", "airborne", penalty_airborne)
	config.set_value("agent_rewards", "juke", penalty_juke)
	config.set_value("agent_rewards", "energy_cost", penalty_energy_cost)
	config.set_value("agent_rewards", "melee_damage", penalty_melee_damage)
	config.set_value("agent_rewards", "ranged_damage", penalty_ranged_damage)
	config.set_value("agent_rewards", "melee_range_threshold", melee_range_threshold)

	# Training Config
	config.set_value("training", "port", training_port)
	config.set_value("training", "speedup", training_speedup)
	config.set_value("training", "max_episode_steps", training_max_episode_steps)
	config.set_value("training", "visualization", training_visualization)

	var err := config.save("user://game_settings.cfg")
	if err == OK:
		print("[GlobalGameState] User settings saved to user://game_settings.cfg")
		return true
	else:
		push_error("[GlobalGameState] Failed to save user settings. Error code: " + str(err))
		return false


## Load user settings from persistent config file
func load_user_settings() -> bool:
	"""Load all configurable settings from user://game_settings.cfg if it exists"""
	var config := ConfigFile.new()
	var err := config.load("user://game_settings.cfg")

	if err != OK:
		# File doesn't exist or couldn't be loaded - use defaults
		if err == ERR_FILE_NOT_FOUND:
			print("[GlobalGameState] No saved settings found. Using defaults.")
		else:
			push_warning("[GlobalGameState] Failed to load user settings. Error code: " + str(err))
		return false

	# Game Session
	if config.has_section_key("game_session", "lives"):
		game_lives = config.get_value("game_session", "lives")
	if config.has_section_key("game_session", "max_time_minutes"):
		game_max_time_minutes = config.get_value("game_session", "max_time_minutes")

	# Gameplay
	if config.has_section_key("gameplay", "num_zombies"):
		num_zombies = config.get_value("gameplay", "num_zombies")
	if config.has_section_key("gameplay", "player_health"):
		player_health = config.get_value("gameplay", "player_health")
	if config.has_section_key("gameplay", "weapon_damage"):
		weapon_damage = config.get_value("gameplay", "weapon_damage")
	if config.has_section_key("gameplay", "fire_rate"):
		fire_rate = config.get_value("gameplay", "fire_rate")

	# Danger Time
	if config.has_section_key("danger_time", "enabled"):
		danger_time_enabled = config.get_value("danger_time", "enabled")
	if config.has_section_key("danger_time", "normal_duration"):
		normal_time_duration = config.get_value("danger_time", "normal_duration")
	if config.has_section_key("danger_time", "danger_duration"):
		danger_time_duration = config.get_value("danger_time", "danger_duration")

	# Scoring - Combat
	if config.has_section_key("scoring_combat", "kill_points"):
		score_kill_points = config.get_value("scoring_combat", "kill_points")
	if config.has_section_key("scoring_combat", "danger_kill_multiplier"):
		score_danger_kill_multiplier = config.get_value("scoring_combat", "danger_kill_multiplier")
	if config.has_section_key("scoring_combat", "damage_dealt_multiplier"):
		score_damage_dealt_multiplier = config.get_value("scoring_combat", "damage_dealt_multiplier")

	# Scoring - Builder
	if config.has_section_key("scoring_builder", "blocks_placed_points"):
		score_blocks_placed_points = config.get_value("scoring_builder", "blocks_placed_points")
	if config.has_section_key("scoring_builder", "blocks_destroyed_points"):
		score_blocks_destroyed_points = config.get_value("scoring_builder", "blocks_destroyed_points")

	# Scoring - Explorer
	if config.has_section_key("scoring_explorer", "distance_multiplier"):
		score_distance_traveled_multiplier = config.get_value("scoring_explorer", "distance_multiplier")
	if config.has_section_key("scoring_explorer", "unique_areas_points"):
		score_unique_areas_points = config.get_value("scoring_explorer", "unique_areas_points")

	# Scoring - Engagement & Survival
	if config.has_section_key("scoring_engagement", "engagement_multiplier"):
		score_engagement_multiplier = config.get_value("scoring_engagement", "engagement_multiplier")
	if config.has_section_key("scoring_engagement", "engagement_cap"):
		score_engagement_cap = config.get_value("scoring_engagement", "engagement_cap")
	if config.has_section_key("scoring_engagement", "survival_cap"):
		score_survival_bonus_cap = config.get_value("scoring_engagement", "survival_cap")

	# Agent Rewards
	if config.has_section_key("agent_rewards", "template"):
		agent_reward_template = config.get_value("agent_rewards", "template")
	if config.has_section_key("agent_rewards", "move_toward_player"):
		reward_move_toward_player = config.get_value("agent_rewards", "move_toward_player")
	if config.has_section_key("agent_rewards", "attack_hit"):
		reward_attack_hit = config.get_value("agent_rewards", "attack_hit")
	if config.has_section_key("agent_rewards", "maintain_balance"):
		reward_maintain_balance = config.get_value("agent_rewards", "maintain_balance")
	if config.has_section_key("agent_rewards", "close_proximity"):
		reward_close_proximity = config.get_value("agent_rewards", "close_proximity")
	if config.has_section_key("agent_rewards", "evasion"):
		reward_evasion = config.get_value("agent_rewards", "evasion")
	if config.has_section_key("agent_rewards", "pack_coordination"):
		reward_pack_coordination = config.get_value("agent_rewards", "pack_coordination")
	if config.has_section_key("agent_rewards", "block_destroyed"):
		reward_block_destroyed = config.get_value("agent_rewards", "block_destroyed")
	if config.has_section_key("agent_rewards", "fall"):
		penalty_fall = config.get_value("agent_rewards", "fall")
	if config.has_section_key("agent_rewards", "stuck"):
		penalty_stuck = config.get_value("agent_rewards", "stuck")
	if config.has_section_key("agent_rewards", "airborne"):
		penalty_airborne = config.get_value("agent_rewards", "airborne")
	if config.has_section_key("agent_rewards", "juke"):
		penalty_juke = config.get_value("agent_rewards", "juke")
	if config.has_section_key("agent_rewards", "energy_cost"):
		penalty_energy_cost = config.get_value("agent_rewards", "energy_cost")
	if config.has_section_key("agent_rewards", "melee_damage"):
		penalty_melee_damage = config.get_value("agent_rewards", "melee_damage")
	if config.has_section_key("agent_rewards", "ranged_damage"):
		penalty_ranged_damage = config.get_value("agent_rewards", "ranged_damage")
	if config.has_section_key("agent_rewards", "melee_range_threshold"):
		melee_range_threshold = config.get_value("agent_rewards", "melee_range_threshold")

	# Training Config
	if config.has_section_key("training", "port"):
		training_port = config.get_value("training", "port")
	if config.has_section_key("training", "speedup"):
		training_speedup = config.get_value("training", "speedup")
	if config.has_section_key("training", "max_episode_steps"):
		training_max_episode_steps = config.get_value("training", "max_episode_steps")
	if config.has_section_key("training", "visualization"):
		training_visualization = config.get_value("training", "visualization")

	print("[GlobalGameState] User settings loaded from user://game_settings.cfg")
	return true
