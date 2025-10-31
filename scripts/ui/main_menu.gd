extends Control
## Main menu for the zombie FPS game
## Provides access to single-player, multiplayer, and spectator modes

func _ready():
	# Always process even if tree is paused by Sync node
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Make sure mouse is visible in menu
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Start menu music on the Music bus
	AudioManager.play_music("music_menu")


func _on_play_solo_button_pressed():
	AudioManager.play_button_click()
	# Start single-player mode with local player
	# Set a global flag to indicate solo mode
	GlobalGameState.is_solo_mode = true
	GlobalGameState.loading_target_scene = "res://scenes/game/multiplayer_fps_game.tscn"
	get_tree().change_scene_to_file("res://scenes/ui/loading_screen.tscn")


func _on_host_game_button_pressed():
	AudioManager.play_button_click()
	# Start as multiplayer host
	GlobalGameState.is_solo_mode = false
	GlobalGameState.is_host = true
	GlobalGameState.loading_target_scene = "res://scenes/game/multiplayer_fps_game.tscn"
	get_tree().change_scene_to_file("res://scenes/ui/loading_screen.tscn")


func _on_join_game_button_pressed():
	AudioManager.play_button_click()
	# Show IP entry dialog
	var dialog_scene: PackedScene = load("res://scenes/ui/join_game_dialog.tscn")
	if dialog_scene:
		var dialog: Control = dialog_scene.instantiate()
		add_child(dialog)
		dialog.join_requested.connect(_on_join_dialog_confirmed)
		dialog.cancelled.connect(_on_join_dialog_cancelled)
	else:
		# Fallback to localhost if scene doesn't exist yet
		_join_server("127.0.0.1", GlobalGameState.server_port)


func _on_join_dialog_confirmed(ip_address: String, port: int) -> void:
	_join_server(ip_address, port)


func _on_join_dialog_cancelled() -> void:
	# Just close the dialog (it will remove itself)
	pass


func _join_server(ip_address: String, port: int) -> void:
	# Join as client with specified address and port
	GlobalGameState.is_solo_mode = false
	GlobalGameState.is_host = false
	GlobalGameState.server_address = ip_address
	GlobalGameState.server_port = port
	GlobalGameState.loading_target_scene = "res://scenes/game/multiplayer_fps_game.tscn"
	get_tree().change_scene_to_file("res://scenes/ui/loading_screen.tscn")


func _on_settings_button_pressed():
	AudioManager.play_button_click()
	# Open settings menu
	get_tree().change_scene_to_file("res://scenes/ui/settings_menu.tscn")


func _on_quit_button_pressed():
	AudioManager.play_button_click()
	get_tree().quit()
