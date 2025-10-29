class_name GameSessionManager extends Node
## Manages game session state, player lives, and end conditions
## Tracks session timer and coordinates scoring across all players

# Preload dependencies
const PlayerScoreTrackerScript = preload("res://scripts/scoring/player_score_tracker.gd")

# Signals
signal session_ended(results: Array)  # Array of score dictionaries
signal player_life_lost(player_id: int, lives_remaining: int)
signal timer_updated(time_remaining: float)
signal session_started()

# Session state
var session_active: bool = false
var session_start_time: float = 0.0
var session_max_time: float = 0.0  # In seconds
var session_elapsed_time: float = 0.0

# Player tracking
var player_lives: Dictionary = {}  # player_id → int
var player_trackers: Dictionary = {}  # player_id → PlayerScoreTracker
var player_nodes: Dictionary = {}  # player_id → Node (FPSPlayer reference)


func _ready():
	"""Initialize the session manager"""
	pass


func _process(delta: float) -> void:
	"""Update session timer and check end conditions"""
	if not session_active:
		return

	session_elapsed_time += delta

	# Emit timer update (every frame is fine, UI will throttle if needed)
	var time_remaining := session_max_time - session_elapsed_time
	timer_updated.emit(time_remaining)

	# Check for session timeout
	if session_elapsed_time >= session_max_time:
		end_session("time_expired")


func start_session() -> void:
	"""Start a new game session with settings from GlobalGameState"""
	if session_active:
		push_warning("GameSessionManager: Attempted to start session while one is already active")
		return

	# Load session parameters from GlobalGameState
	session_max_time = GlobalGameState.game_max_time_minutes * 60.0  # Convert to seconds
	session_start_time = Time.get_ticks_msec() / 1000.0
	session_elapsed_time = 0.0
	session_active = true

	# Clear player tracking
	player_lives.clear()
	player_trackers.clear()
	player_nodes.clear()

	print("[GameSessionManager] Session started: %.1f minute limit, %d lives per player" % [
		GlobalGameState.game_max_time_minutes,
		GlobalGameState.game_lives
	])

	session_started.emit()


func register_player(player: Node, player_id: int, player_name: String = "") -> void:
	"""
	Register a player with the session manager.
	Creates a PlayerScoreTracker for them and initializes their lives.
	"""
	if not session_active:
		push_warning("GameSessionManager: Cannot register player - no active session")
		return

	if player_id in player_trackers:
		push_warning("GameSessionManager: Player %d already registered" % player_id)
		return

	# Initialize lives
	player_lives[player_id] = GlobalGameState.game_lives

	# Create and configure score tracker
	var tracker: Node = PlayerScoreTrackerScript.new()
	tracker.player_id = player_id
	tracker.player_name = player_name if player_name != "" else "Player %d" % player_id
	tracker.name = "ScoreTracker"  # Must match player's @onready lookup

	# Initialize tracker's position to player's current position
	if "global_position" in player:
		tracker.last_position = player.global_position

	# Add tracker as child of player so player can find it with get_node("ScoreTracker")
	player.add_child(tracker)

	# Manually update player's score_tracker reference (since @onready already ran)
	if "score_tracker" in player:
		player.score_tracker = tracker
		print("[GameSessionManager] Successfully set player.score_tracker reference for player %d" % player_id)
	else:
		push_warning("[GameSessionManager] Player %d does not have 'score_tracker' property!" % player_id)

	player_trackers[player_id] = tracker
	player_nodes[player_id] = player

	print("[GameSessionManager] Registered player %d (%s) with %d lives and score tracker" % [
		player_id,
		tracker.player_name,
		player_lives[player_id]
	])


func unregister_player(player_id: int) -> void:
	"""Remove a player from the session (e.g., on disconnect)"""
	if player_id in player_trackers:
		var tracker: Node = player_trackers[player_id]
		tracker.queue_free()
		player_trackers.erase(player_id)

	player_lives.erase(player_id)
	player_nodes.erase(player_id)

	print("[GameSessionManager] Unregistered player %d" % player_id)


func on_player_death(player_id: int) -> void:
	"""
	Called when a player dies. Decrements lives and checks for elimination.
	Returns true if player has lives remaining.
	"""
	if player_id not in player_lives:
		push_warning("GameSessionManager: Death event for unregistered player %d" % player_id)
		return

	# Decrement lives
	player_lives[player_id] -= 1
	var lives_remaining: int = player_lives[player_id]

	print("[GameSessionManager] Player %d died. Lives remaining: %d" % [player_id, lives_remaining])

	# Update score tracker
	if player_id in player_trackers:
		var tracker: Node = player_trackers[player_id]
		tracker.on_death()

	# Emit signal
	player_life_lost.emit(player_id, lives_remaining)

	# Check if all players are eliminated
	var any_alive := false
	for pid in player_lives:
		if player_lives[pid] > 0:
			any_alive = true
			break

	if not any_alive:
		# All players eliminated
		end_session("all_players_eliminated")


func on_player_respawn(player_id: int) -> void:
	"""Called when a player respawns"""
	if player_id in player_trackers:
		var tracker: Node = player_trackers[player_id]
		tracker.on_respawn()


func get_player_tracker(player_id: int) -> Node:
	"""Get the score tracker for a specific player"""
	if player_id in player_trackers:
		return player_trackers[player_id]
	return null


func get_time_remaining() -> float:
	"""Get remaining session time in seconds"""
	if not session_active:
		return 0.0
	return max(0.0, session_max_time - session_elapsed_time)


func get_time_elapsed() -> float:
	"""Get elapsed session time in seconds"""
	return session_elapsed_time


func end_session(reason: String) -> void:
	"""
	End the current session and collect all player scores.
	Reason can be: 'time_expired', 'all_players_eliminated', 'manual'
	"""
	if not session_active:
		return

	session_active = false

	print("[GameSessionManager] Session ended: %s" % reason)
	print("[GameSessionManager] Session duration: %.1f minutes" % (session_elapsed_time / 60.0))

	# Collect all player scores
	var results: Array = []
	for player_id in player_trackers:
		var tracker: Node = player_trackers[player_id]
		var score_data: Dictionary = tracker.calculate_score()

		# Add player info to results
		var result := {
			"player_id": player_id,
			"player_name": tracker.player_name,
			"score": score_data.total,
			"score_breakdown": score_data,
			"lives_remaining": player_lives.get(player_id, 0)
		}
		results.append(result)

	# Sort by score (descending)
	results.sort_custom(func(a, b): return a.score > b.score)

	# Print results
	print("[GameSessionManager] Final Scores:")
	for i in range(results.size()):
		var result: Dictionary = results[i]
		print("  %d. %s: %.0f pts (%d lives remaining)" % [
			i + 1,
			result.player_name,
			result.score,
			result.lives_remaining
		])

	# Emit session ended signal
	session_ended.emit(results)


func manual_end_session() -> void:
	"""Manually end the session (e.g., from pause menu)"""
	end_session("manual")


func is_session_active() -> bool:
	"""Check if a session is currently active"""
	return session_active


func format_time(seconds: float) -> String:
	"""Format time as MM:SS"""
	var mins := int(seconds / 60.0)
	var secs := int(seconds) % 60
	return "%02d:%02d" % [mins, secs]
