extends Node
## Danger Time Manager - Handles horde mechanic cycles
## Inspired by 7 Days to Die Blood Moon system
##
## Audio assets needed (place in audio/sfx/danger_time/):
## - start.ogg - Siren/alarm when danger time begins
## - end.ogg - All-clear sound when danger time ends
## - warning.ogg - (Optional) 10-second warning sound
##
## Free sound sources (personal non-commercial use):
## - Freesound.org (filter CC0)
## - OpenGameArt.org
## - Pixabay audio section
## Search: "air raid siren", "emergency alarm", "warning siren"

signal danger_time_started
signal danger_time_ended
signal danger_time_warning  # Emitted 10 seconds before start
signal timer_updated(time_remaining: float, is_danger_time: bool)

# Current state
var is_danger_time := false
var time_until_next_event := 0.0
var warning_triggered := false

# Audio players
var audio_start: AudioStreamPlayer
var audio_end: AudioStreamPlayer
var audio_warning: AudioStreamPlayer


func _ready():
	# Start with normal time (first 4 minutes is warmup)
	is_danger_time = false
	time_until_next_event = GlobalGameState.normal_time_duration
	warning_triggered = false

	# Create audio players
	audio_start = AudioStreamPlayer.new()
	audio_start.name = "DangerTimeStartSound"
	audio_start.bus = "Master"
	add_child(audio_start)

	audio_end = AudioStreamPlayer.new()
	audio_end.name = "DangerTimeEndSound"
	audio_end.bus = "Master"
	add_child(audio_end)

	audio_warning = AudioStreamPlayer.new()
	audio_warning.name = "DangerTimeWarningSound"
	audio_warning.bus = "Master"
	add_child(audio_warning)

	# Try to load audio files (fail gracefully if not present)
	_load_audio_assets()


func _process(delta: float):
	if not GlobalGameState.danger_time_enabled:
		return

	# Update timer
	time_until_next_event -= delta

	# Emit timer update for HUD
	timer_updated.emit(time_until_next_event, is_danger_time)

	# Check for warning trigger (10 seconds before danger time)
	if not is_danger_time and not warning_triggered:
		if time_until_next_event <= GlobalGameState.danger_time_warning_seconds:
			warning_triggered = true
			danger_time_warning.emit()
			if audio_warning.stream:
				audio_warning.play()

	# Check for state transition
	if time_until_next_event <= 0:
		_toggle_danger_time()


func _toggle_danger_time():
	is_danger_time = not is_danger_time
	warning_triggered = false

	if is_danger_time:
		# Start danger time
		time_until_next_event = GlobalGameState.danger_time_duration
		danger_time_started.emit()
		if audio_start.stream:
			audio_start.play()
		print("[DangerTime] ", GlobalGameState.EVENT_NAME, " STARTED! Duration: ", GlobalGameState.danger_time_duration, "s")
	else:
		# End danger time, return to normal
		time_until_next_event = GlobalGameState.normal_time_duration
		danger_time_ended.emit()
		if audio_end.stream:
			audio_end.play()
		print("[DangerTime] ", GlobalGameState.EVENT_NAME, " ended. Next event in: ", GlobalGameState.normal_time_duration, "s")


func _load_audio_assets():
	# Load start sound
	var start_path = "res://audio/sfx/danger_time/start.ogg"
	if ResourceLoader.exists(start_path):
		audio_start.stream = load(start_path)
	else:
		push_warning("DangerTime start sound not found at: ", start_path)

	# Load end sound
	var end_path = "res://audio/sfx/danger_time/end.ogg"
	if ResourceLoader.exists(end_path):
		audio_end.stream = load(end_path)
	else:
		push_warning("DangerTime end sound not found at: ", end_path)

	# Load warning sound (optional)
	var warning_path = "res://audio/sfx/danger_time/warning.ogg"
	if ResourceLoader.exists(warning_path):
		audio_warning.stream = load(warning_path)
	# Warning sound is optional, no warning message if missing


## Get current danger time state
func get_is_danger_time() -> bool:
	return is_danger_time and GlobalGameState.danger_time_enabled


## Get time remaining in current phase
func get_time_remaining() -> float:
	return time_until_next_event


## Force start danger time (for testing/debugging)
func force_start_danger_time():
	if not is_danger_time:
		time_until_next_event = 0.0  # Will trigger on next frame


## Force end danger time (for testing/debugging)
func force_end_danger_time():
	if is_danger_time:
		time_until_next_event = 0.0  # Will trigger on next frame


## Reset timer (e.g., when returning to main menu)
func reset_timer():
	is_danger_time = false
	time_until_next_event = GlobalGameState.normal_time_duration
	warning_triggered = false
