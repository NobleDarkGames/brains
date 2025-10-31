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

# Session manager reference
var session_manager: GameSessionManager = null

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
	print("======================================")
	print("=== GAMEMANAGER READY CALLED ===")
	print("=== is_solo_mode: ", GlobalGameState.is_solo_mode)
	print("=== is_host: ", GlobalGameState.is_host)
	print("======================================")

	# Stop menu music when entering game
	AudioManager.stop_music()

	# Add to group for easy detection
	add_to_group("game_manager")

	# Get session manager reference
	session_manager = get_tree().get_first_node_in_group("session_manager") as GameSessionManager
	if session_manager:
		print("[GameManager] Found session manager, connecting signals...")
		session_manager.session_ended.connect(_on_session_ended)
		session_manager.player_life_lost.connect(_on_player_life_lost)
	else:
		push_warning("[GameManager] No session manager found in scene!")

	# Connect multiplayer signals
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)

	# Wait for StructureBuilder to finish building blocks AND physics to be ready
	# StructureBuilder waits 0.5s, so 1.0s ensures blocks are built
	await get_tree().create_timer(1.0).timeout
	# Also wait for physics frame to ensure space_state is accessible
	await get_tree().physics_frame

	# Handle different game modes
	if GlobalGameState.is_solo_mode:
		# Single-player mode - spawn local player without multiplayer
		print("[GameManager] Solo mode - spawning player with peer_id 1")
		spawn_player(1)  # Use peer_id 1 for solo player
	elif GlobalGameState.is_host:
		# Start as multiplayer host
		print("[GameManager] Host mode - starting server")
		start_server(GlobalGameState.server_port)
	elif not GlobalGameState.is_solo_mode:
		# Join as client
		print("[GameManager] Client mode - connecting to server")
		connect_to_server(GlobalGameState.server_address, GlobalGameState.server_port)
	else:
		print("[GameManager] No game mode matched!")

	# Start the game session after setup
	if session_manager:
		# Use call_deferred to ensure all players are spawned first
		call_deferred("_start_session")


## Start as server (host)
func start_server(port: int = default_port):
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(port, max_players)

	if error != OK:
		push_error("Failed to create server: ", error)
		return false

	multiplayer.multiplayer_peer = peer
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

	return true


## Spawn a player for the given peer_id
func spawn_player(peer_id: int):
	print("[GameManager] spawn_player() called for peer_id: ", peer_id)

	if peer_id in players:
		push_warning("Player ", peer_id, " already exists")
		return

	if player_scene == null:
		push_error("player_scene not set in GameManager")
		return

	print("[GameManager] Instantiating player scene...")
	var player = player_scene.instantiate()
	player.name = str(peer_id)  # Name must match peer_id for multiplayer authority
	player.player_id = peer_id

	# Get spawn position
	var spawn_pos = get_spawn_position()
	print("[GameManager] Spawning player at: ", spawn_pos)

	# Add to scene FIRST before setting global_position
	print("[GameManager] Adding player to scene tree...")
	add_child(player)

	# Now set position and spawn point (requires node to be in tree)
	player.global_position = spawn_pos
	player.set_spawn_point(spawn_pos)
	players[peer_id] = player
	print("[GameManager] Player spawned successfully! Total players: ", players.size())

	# Register player with session manager if it's ready
	if session_manager and session_manager.is_session_active():
		var player_name = "Player %d" % peer_id
		session_manager.register_player(player, peer_id, player_name)

		# Connect player respawn signal
		if player.has_signal("respawned"):
			player.respawned.connect(func(): session_manager.on_player_respawn(peer_id))


## Get next spawn position with validation
func get_spawn_position() -> Vector3:
	if spawn_points.is_empty():
		return Vector3.ZERO

	# Try each spawn point in sequence
	var attempts = 0
	var max_attempts = spawn_points.size() * 2  # Try each point twice

	while attempts < max_attempts:
		var base_pos = spawn_points[next_spawn_index % spawn_points.size()]
		next_spawn_index += 1
		attempts += 1

		# Try to find a safe position near this spawn point
		var safe_pos = find_safe_spawn_position(base_pos)
		if safe_pos != Vector3.ZERO:
			return safe_pos

	# Fallback: return first spawn point without validation
	push_warning("[GameManager] Could not find safe spawn position after ", max_attempts, " attempts")
	return spawn_points[0]


## Find a safe spawn position near the given preferred position
## Checks for: ground, no ceiling, no GridMap blocks, 10m from zombies
func find_safe_spawn_position(preferred_pos: Vector3, max_search_radius: float = 20.0) -> Vector3:
	# Try the preferred position first
	var result = _validate_spawn_position(preferred_pos)
	if result.valid:
		return result.position

	# Spiral search outward from preferred position
	var search_points = [
		Vector3(0, 0, 0),  # Center (already tried above, but keep for clarity)
		# Ring 1 (5m radius)
		Vector3(5, 0, 0), Vector3(-5, 0, 0), Vector3(0, 0, 5), Vector3(0, 0, -5),
		Vector3(3.5, 0, 3.5), Vector3(-3.5, 0, 3.5), Vector3(3.5, 0, -3.5), Vector3(-3.5, 0, -3.5),
		# Ring 2 (10m radius)
		Vector3(10, 0, 0), Vector3(-10, 0, 0), Vector3(0, 0, 10), Vector3(0, 0, -10),
		Vector3(7, 0, 7), Vector3(-7, 0, 7), Vector3(7, 0, -7), Vector3(-7, 0, -7),
		# Ring 3 (15m radius)
		Vector3(15, 0, 0), Vector3(-15, 0, 0), Vector3(0, 0, 15), Vector3(0, 0, -15),
		Vector3(10.5, 0, 10.5), Vector3(-10.5, 0, 10.5), Vector3(10.5, 0, -10.5), Vector3(-10.5, 0, -10.5),
	]

	for offset in search_points:
		if offset.length() > max_search_radius:
			continue

		var test_pos = preferred_pos + offset
		result = _validate_spawn_position(test_pos)
		if result.valid:
			return result.position

	# No safe position found
	return Vector3.ZERO


## Validate a spawn position and return corrected ground-snapped position
## Returns: {"valid": bool, "position": Vector3}
func _validate_spawn_position(pos: Vector3) -> Dictionary:
	var space_state = get_tree().root.get_world_3d().direct_space_state
	if not space_state:
		return {"valid": true, "position": pos}  # Can't validate, assume safe

	# 1. Check ground exists (raycast down)
	var raycast_height = 10.0
	var max_ground_distance = 20.0
	var ray_start = pos + Vector3.UP * raycast_height
	var ray_end = pos - Vector3.UP * max_ground_distance

	var ground_query = PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	ground_query.collide_with_areas = false
	ground_query.collide_with_bodies = true

	var ground_result = space_state.intersect_ray(ground_query)
	if ground_result.is_empty():
		return {"valid": false, "position": pos}  # No ground found

	# Use actual ground height
	var ground_height = ground_result.position.y
	var corrected_pos = Vector3(pos.x, ground_height + 1.0, pos.z)  # 1m above ground

	# 2. Check no ceiling above (raycast up from corrected position)
	var ceiling_check_start = corrected_pos
	var ceiling_check_end = corrected_pos + Vector3.UP * 3.0  # Check 3m above

	var ceiling_query = PhysicsRayQueryParameters3D.create(ceiling_check_start, ceiling_check_end)
	ceiling_query.collide_with_areas = false
	ceiling_query.collide_with_bodies = true

	var ceiling_result = space_state.intersect_ray(ceiling_query)
	if not ceiling_result.is_empty():
		return {"valid": false, "position": pos}  # Ceiling/obstruction above

	# 3. Check GridMap cells are not occupied at spawn position
	var gridmap = get_tree().get_first_node_in_group("gridmap")
	if gridmap and gridmap is GridMap:
		# Check a 2x3x2 volume for player (width, height, depth)
		var check_positions = [
			corrected_pos,  # Center
			corrected_pos + Vector3(0, 1, 0),  # Head level
			corrected_pos + Vector3(0, 2, 0),  # Above head
		]

		for check_pos in check_positions:
			var grid_pos = gridmap.local_to_map(gridmap.to_local(check_pos))
			var cell_item = gridmap.get_cell_item(grid_pos)
			if cell_item != GridMap.INVALID_CELL_ITEM:
				return {"valid": false, "position": pos}  # Block in the way

	# 4. Check minimum distance from all zombies (10m)
	var min_zombie_distance = 10.0
	var zombies = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if is_instance_valid(zombie) and zombie is Node3D:
			var distance = corrected_pos.distance_to(zombie.global_position)
			if distance < min_zombie_distance:
				return {"valid": false, "position": pos}  # Too close to zombie

	return {"valid": true, "position": corrected_pos}  # All checks passed!


## Remove player
func remove_player(peer_id: int):
	if peer_id not in players:
		return

	var player = players[peer_id]
	player.queue_free()
	players.erase(peer_id)


## Called when a peer connects
func _on_peer_connected(peer_id: int):
	player_connected.emit(peer_id)

	# Server spawns player for new peer
	if multiplayer.is_server():
		spawn_player(peer_id)


## Called when a peer disconnects
func _on_peer_disconnected(peer_id: int):
	player_disconnected.emit(peer_id)

	# Remove player
	remove_player(peer_id)


## Called when client successfully connects to server
func _on_connected_to_server():
	client_connected.emit()

	# NOTE: Do NOT spawn player here!
	# The server will spawn our player via _on_peer_connected() when it detects our connection.
	# Spawning here would create duplicate players (one from server, one from client).
	print("[GameManager] Client connected to server. Waiting for server to spawn our player...")


## Called when client fails to connect
func _on_connection_failed():
	push_error("Failed to connect to server")


## Get all active players
func get_players() -> Array:
	return players.values()


## Get player count
func get_player_count() -> int:
	return players.size()


## Start the game session (called deferred from _ready)
func _start_session() -> void:
	if not session_manager:
		return

	print("[GameManager] Starting game session...")
	session_manager.start_session()

	# Register all already-spawned players
	for peer_id in players:
		var player = players[peer_id]
		var player_name = "Player %d" % peer_id
		session_manager.register_player(player, peer_id, player_name)

		# Connect player respawn signal
		if player.has_signal("respawned"):
			player.respawned.connect(func(): session_manager.on_player_respawn(peer_id))

	# Signal that game is fully initialized and ready to play
	print("[GameManager] Game fully initialized, emitting signal")
	GlobalGameState.game_fully_initialized.emit()


## Called when session ends (timer expires, all players dead, or manual quit)
func _on_session_ended(results: Array) -> void:
	print("[GameManager] Session ended, showing end game screen...")

	# CRITICAL: Unpause tree so UI can be interacted with
	# Sync node might have paused during GDRL restart - override it
	get_tree().paused = false

	# Instantiate and show end game score screen
	var end_screen_scene = preload("res://scenes/ui/end_game_score_screen.tscn")
	var end_screen = end_screen_scene.instantiate()

	# Add to root so it persists above all other UI
	get_tree().root.add_child(end_screen)

	# Show the screen with results
	var session_duration = session_manager.get_time_elapsed()
	var max_duration = GlobalGameState.game_max_time_minutes * 60.0
	end_screen.show_end_screen(session_duration, max_duration, results)


## Called when a player loses a life
func _on_player_life_lost(player_id: int, lives_remaining: int) -> void:
	print("[GameManager] Player %d lost a life. Lives remaining: %d" % [player_id, lives_remaining])
