extends Node
## Manages multiplayer game session and player spawning
## Handles server/client setup for networked FPS gameplay

class_name GameManager

signal player_connected(peer_id: int)
signal player_disconnected(peer_id: int)
signal server_started
signal client_connected

@export var player_scene: PackedScene
@export var default_port := 7777
@export var max_players := 16

# Spawn points for players (spread throughout the larger 300x300 map)
@export var spawn_points: Array[Vector3] = [
	Vector3(0, 0.5, 0),        # Center
	Vector3(-70, 0.5, -70),    # Southwest corner area
	Vector3(70, 0.5, -70),     # Southeast corner area
	Vector3(-70, 0.5, 70),     # Northwest corner area
	Vector3(70, 0.5, 70),      # Northeast corner area
	Vector3(-50, 0.5, 0),      # West side
	Vector3(50, 0.5, 0),       # East side
	Vector3(0, 0.5, -50),      # South side
	Vector3(0, 0.5, 50),       # North side
]

var players := {}
var next_spawn_index := 0


func _ready():
	# Connect multiplayer signals
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)

	# Handle different game modes
	if GlobalGameState.is_solo_mode:
		# Single-player mode - spawn local player without multiplayer
		print("Starting solo mode")
		spawn_player(1)  # Use peer_id 1 for solo player
	elif GlobalGameState.is_host:
		# Start as multiplayer host
		print("Starting as host")
		start_server(GlobalGameState.server_port)
	elif not GlobalGameState.is_solo_mode:
		# Join as client
		print("Joining server at ", GlobalGameState.server_address)
		connect_to_server(GlobalGameState.server_address, GlobalGameState.server_port)


## Start as server (host)
func start_server(port: int = default_port):
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(port, max_players)

	if error != OK:
		push_error("Failed to create server: ", error)
		return false

	multiplayer.multiplayer_peer = peer
	print("Server started on port ", port)
	server_started.emit()

	# Spawn player for host
	spawn_player(1)  # Server is always peer_id 1

	return true


## Connect as client
func connect_to_server(address: String = "127.0.0.1", port: int = default_port):
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(address, port)

	if error != OK:
		push_error("Failed to connect to server: ", error)
		return false

	multiplayer.multiplayer_peer = peer
	print("Connecting to ", address, ":", port)

	return true


## Spawn a player for the given peer_id
func spawn_player(peer_id: int):
	if players.has(peer_id):
		push_warning("Player ", peer_id, " already exists")
		return

	if player_scene == null:
		push_error("player_scene not set in GameManager")
		return

	var player = player_scene.instantiate()
	player.name = str(peer_id)  # Name must match peer_id for multiplayer authority
	player.player_id = peer_id

	# Set spawn position
	var spawn_pos = get_spawn_position()
	player.global_position = spawn_pos
	player.set_spawn_point(spawn_pos)

	# Add to scene
	add_child(player)
	players[peer_id] = player

	print("Spawned player ", peer_id, " at ", spawn_pos)


## Get next spawn position
func get_spawn_position() -> Vector3:
	if spawn_points.is_empty():
		return Vector3.ZERO

	var pos = spawn_points[next_spawn_index % spawn_points.size()]
	next_spawn_index += 1
	return pos


## Remove player
func remove_player(peer_id: int):
	if not players.has(peer_id):
		return

	var player = players[peer_id]
	player.queue_free()
	players.erase(peer_id)

	print("Removed player ", peer_id)


## Called when a peer connects
func _on_peer_connected(peer_id: int):
	print("Peer connected: ", peer_id)
	player_connected.emit(peer_id)

	# Server spawns player for new peer
	if multiplayer.is_server():
		spawn_player(peer_id)


## Called when a peer disconnects
func _on_peer_disconnected(peer_id: int):
	print("Peer disconnected: ", peer_id)
	player_disconnected.emit(peer_id)

	# Remove player
	remove_player(peer_id)


## Called when client successfully connects to server
func _on_connected_to_server():
	print("Connected to server!")
	client_connected.emit()

	# Spawn player for ourselves
	var my_peer_id = multiplayer.get_unique_id()
	spawn_player(my_peer_id)


## Called when client fails to connect
func _on_connection_failed():
	push_error("Failed to connect to server")


## Get all active players
func get_players() -> Array:
	return players.values()


## Get player count
func get_player_count() -> int:
	return players.size()
