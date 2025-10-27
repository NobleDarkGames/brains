extends Node
## Simple game launcher for testing
## In a full game, this would be a proper menu UI

@export var game_scene: PackedScene
@export var auto_start := false
@export var auto_mode := "server"  # "server", "client", or "training"

var game_manager: GameManager


func _ready():
	if auto_start:
		match auto_mode:
			"server":
				start_server()
			"client":
				connect_to_server()
			"training":
				# Training mode doesn't need multiplayer
				pass


func start_server(port: int = 7777):
	print("=== Starting as SERVER ===")

	# Load game scene
	if game_scene:
		var game = game_scene.instantiate()
		add_child(game)

		game_manager = game.get_node("GameManager")
		if game_manager:
			game_manager.start_server(port)
		else:
			push_error("GameManager not found in game scene")
	else:
		push_error("game_scene not set")


func connect_to_server(address: String = "127.0.0.1", port: int = 7777):
	print("=== Connecting as CLIENT to ", address, ":", port, " ===")

	# Load game scene
	if game_scene:
		var game = game_scene.instantiate()
		add_child(game)

		game_manager = game.get_node("GameManager")
		if game_manager:
			game_manager.connect_to_server(address, port)
		else:
			push_error("GameManager not found in game scene")
	else:
		push_error("game_scene not set")


## Keyboard shortcuts for testing
func _unhandled_input(event):
	if event.is_action_pressed("ui_home"):  # Home key = host
		print("\nStarting server...")
		start_server()

	elif event.is_action_pressed("ui_end"):  # End key = join
		print("\nConnecting to localhost...")
		connect_to_server()
