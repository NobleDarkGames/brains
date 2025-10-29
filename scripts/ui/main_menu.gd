extends Control
## Main menu for the zombie FPS game
## Provides access to single-player, multiplayer, and spectator modes

func _ready():
	# Always process even if tree is paused by Sync node
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Make sure mouse is visible in menu
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_play_solo_button_pressed():
	# Start single-player mode with local player
	# Set a global flag to indicate solo mode
	GlobalGameState.is_solo_mode = true
	get_tree().change_scene_to_file("res://scenes/game/multiplayer_fps_game.tscn")


func _on_host_game_button_pressed():
	# Start as multiplayer host
	GlobalGameState.is_solo_mode = false
	GlobalGameState.is_host = true
	get_tree().change_scene_to_file("res://scenes/game/multiplayer_fps_game.tscn")


func _on_join_game_button_pressed():
	# Join as client (for now, just localhost - could add UI for server address later)
	GlobalGameState.is_solo_mode = false
	GlobalGameState.is_host = false
	GlobalGameState.server_address = "127.0.0.1"
	get_tree().change_scene_to_file("res://scenes/game/multiplayer_fps_game.tscn")


func _on_settings_button_pressed():
	# Open settings menu
	get_tree().change_scene_to_file("res://scenes/ui/settings_menu.tscn")


func _on_quit_button_pressed():
	get_tree().quit()
