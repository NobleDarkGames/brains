extends Label
## Session Timer HUD
## Displays the remaining time in the game session
## Grows larger and pulses when 60 seconds or less remain

const NORMAL_FONT_SIZE := 36
const URGENT_FONT_SIZE := 48
const URGENT_THRESHOLD := 60.0  # Seconds
const PULSE_SPEED := 3.0
const PULSE_MIN_SCALE := 0.95
const PULSE_MAX_SCALE := 1.1

var is_urgent := false
var pulse_time := 0.0
var session_manager: Node = null


func _ready() -> void:
	# Wait for scene tree to be ready
	await get_tree().process_frame

	# Find and connect to GameSessionManager
	_find_session_manager()

	# Initial state - show if session active
	if session_manager and session_manager.has_method("is_session_active"):
		visible = session_manager.is_session_active()
	else:
		visible = false


func _find_session_manager() -> void:
	# Get the GameSessionManager from the session_manager group
	var managers: Array = get_tree().get_nodes_in_group("session_manager")
	if managers.size() > 0:
		session_manager = managers[0]

		# Connect to signals
		if session_manager.has_signal("timer_updated"):
			session_manager.timer_updated.connect(_on_timer_updated)

		if session_manager.has_signal("session_started"):
			session_manager.session_started.connect(_on_session_started)

		if session_manager.has_signal("session_ended"):
			session_manager.session_ended.connect(_on_session_ended)
	else:
		push_warning("SessionTimerHUD: Could not find GameSessionManager in scene")


func _process(delta: float) -> void:
	if is_urgent:
		# Create pulsing scale animation
		var result: Dictionary = PulseAnimation.pulse(pulse_time, delta, PULSE_SPEED)
		pulse_time = result.time
		var target_scale: float = PULSE_MIN_SCALE + (result.value * (PULSE_MAX_SCALE - PULSE_MIN_SCALE))
		scale = Vector2(target_scale, target_scale)


func _on_timer_updated(time_remaining: float) -> void:
	if not session_manager:
		return

	# Format time using GameSessionManager helper
	var time_str := ""
	if session_manager.has_method("format_time"):
		time_str = session_manager.format_time(time_remaining)
	else:
		# Fallback formatting
		var minutes: int = int(time_remaining) / 60
		var seconds: int = int(time_remaining) % 60
		time_str = "%d:%02d" % [minutes, seconds]

	text = "Time: %s" % time_str

	# Check if we've entered urgent mode
	if time_remaining <= URGENT_THRESHOLD and not is_urgent:
		_enter_urgent_mode()
	elif time_remaining > URGENT_THRESHOLD and is_urgent:
		_exit_urgent_mode()


func _on_session_started() -> void:
	visible = true
	is_urgent = false
	pulse_time = 0.0
	scale = Vector2.ONE
	_reset_to_normal_style()


func _on_session_ended() -> void:
	visible = false
	is_urgent = false


func _enter_urgent_mode() -> void:
	is_urgent = true
	pulse_time = 0.0

	# Grow the font size
	add_theme_font_size_override("font_size", URGENT_FONT_SIZE)

	# Change to urgent color (orange/red gradient)
	add_theme_color_override("font_color", Color(1.0, 0.4, 0.1, 1.0))

	# Animate the transition with a bounce effect
	var tween: Tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "scale", Vector2(1.2, 1.2), 0.3)


func _exit_urgent_mode() -> void:
	is_urgent = false
	scale = Vector2.ONE
	_reset_to_normal_style()


func _reset_to_normal_style() -> void:
	add_theme_font_size_override("font_size", NORMAL_FONT_SIZE)
	add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
