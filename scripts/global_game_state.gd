extends Node
## Global game state singleton
## Stores settings that persist between scene changes

# Event naming (easy to change)
const EVENT_NAME := "Danger Time"  # TODO: Replace with final name

# Multiplayer settings
var is_solo_mode := true  # Default to solo mode for testing
var is_host := false
var server_address := "127.0.0.1"
var server_port := 7777

# Game settings (configurable by player)
var num_zombies := 20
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
