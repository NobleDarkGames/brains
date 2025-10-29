extends Node
## Handles training session lifecycle for GDRL integration
## Communicates game session start/end to external training systems

signal training_session_start_requested()
signal training_session_end_requested()
signal training_checkpoint_requested()

@export var auto_checkpoint_on_session_end := true
@export var checkpoint_file_path := "user://training_checkpoint.json"


func _ready():
	# Connect to GameSessionManager signals
	var session_manager = get_node_or_null("/root/GameSessionManager")
	if session_manager:
		session_manager.session_started.connect(_on_game_session_started)
		session_manager.session_ended.connect(_on_game_session_ended)
		print("[TrainingSessionHandler] Connected to GameSessionManager")
	else:
		push_warning("[TrainingSessionHandler] GameSessionManager not found - training session signals will not work")


func _on_game_session_started():
	"""Called when a game session starts"""
	print("[TrainingSessionHandler] Game session started - notifying training system")

	# Write session start marker file
	_write_session_marker("session_start")

	# Emit signal (for future websocket/IPC integration)
	training_session_start_requested.emit()


func _on_game_session_ended(results: Array):
	"""Called when a game session ends"""
	print("[TrainingSessionHandler] Game session ended - notifying training system")
	print("[TrainingSessionHandler] Session results: %d players" % results.size())

	# Auto-checkpoint if enabled
	if auto_checkpoint_on_session_end:
		_request_checkpoint()

	# Write session end marker file
	_write_session_marker("session_end", results)

	# Emit signal
	training_session_end_requested.emit()


func _request_checkpoint():
	"""Request GDRL to save a checkpoint"""
	print("[TrainingSessionHandler] Requesting training checkpoint")

	_write_session_marker("checkpoint_request")

	training_checkpoint_requested.emit()


func _write_session_marker(event_type: String, data: Variant = null):
	"""
	Write a marker file that external training systems can monitor
	Format: JSON file with timestamp and event type
	"""
	var marker_data = {
		"event": event_type,
		"timestamp": Time.get_unix_time_from_system(),
		"time_readable": Time.get_datetime_string_from_system(),
		"data": data
	}

	var marker_path = "user://training_marker.json"
	var file = FileAccess.open(marker_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(marker_data, "\t"))
		file.close()
		print("[TrainingSessionHandler] Wrote marker file: %s (%s)" % [marker_path, event_type])
	else:
		push_error("[TrainingSessionHandler] Failed to write marker file: " + marker_path)


## Manual controls for testing/debugging

func manual_checkpoint():
	"""Manually trigger a checkpoint save"""
	_request_checkpoint()


func get_marker_file_path() -> String:
	"""Get the full path to the marker file"""
	return ProjectSettings.globalize_path("user://training_marker.json")
