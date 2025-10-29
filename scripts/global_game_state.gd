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
var zombie_training_phase := 3  # 1=locomotion, 2=navigation, 3=pursuit, 4=combat, 5=pack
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

# Debug settings
var debug_visuals := false  # Show collision shapes and other debug visuals


func reset():
	"""Reset all state to defaults"""
	is_solo_mode = false
	is_host = false
	server_address = "127.0.0.1"
	server_port = 7777
	num_zombies = 20
	zombie_training_phase = 3
	player_health = 100.0
	weapon_damage = 25.0
	fire_rate = 0.15
	danger_time_enabled = true
	normal_time_duration = 240.0
	danger_time_duration = 60.0
	danger_time_warning_seconds = 10.0
	block_size = 1.5
