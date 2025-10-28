extends Control
## Danger Time HUD Controller
## Updates timer and warning displays for Danger Time events

@onready var timer_label: Label = $VBoxContainer/TimerLabel
@onready var warning_label: Label = $VBoxContainer/WarningLabel

var warning_flash_time := 0.0
var is_flashing := false


func _ready():
	# Connect to DangerTimeManager signals
	DangerTimeManager.timer_updated.connect(_on_timer_updated)
	DangerTimeManager.danger_time_started.connect(_on_danger_time_started)
	DangerTimeManager.danger_time_ended.connect(_on_danger_time_ended)
	DangerTimeManager.danger_time_warning.connect(_on_danger_time_warning)

	# Initial update
	_on_timer_updated(GlobalGameState.normal_time_duration, false)


func _process(delta: float):
	# Flash warning label when danger time is active
	if is_flashing:
		warning_flash_time += delta * 3.0  # Flash speed
		var alpha = (sin(warning_flash_time) + 1.0) / 2.0  # 0.0 to 1.0
		warning_label.modulate.a = 0.6 + (alpha * 0.4)  # 0.6 to 1.0


func _on_timer_updated(time_remaining: float, is_danger_time: bool):
	if not timer_label:
		return

	# Format time as MM:SS
	var minutes = int(time_remaining) / 60
	var seconds = int(time_remaining) % 60
	var time_str = "%d:%02d" % [minutes, seconds]

	if is_danger_time:
		timer_label.text = "%s: %s" % [GlobalGameState.EVENT_NAME, time_str]
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.1, 1.0))  # Red
	else:
		timer_label.text = "Next Event: %s" % time_str
		timer_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))  # White


func _on_danger_time_started():
	if not warning_label:
		return

	warning_label.visible = true
	warning_label.text = "%s!" % GlobalGameState.EVENT_NAME.to_upper()
	is_flashing = true
	warning_flash_time = 0.0


func _on_danger_time_ended():
	if not warning_label:
		return

	warning_label.visible = false
	is_flashing = false


func _on_danger_time_warning():
	if not warning_label:
		return

	# Brief flash as warning
	warning_label.visible = true
	warning_label.text = "WARNING!"
	warning_label.modulate.a = 1.0

	# Hide after 2 seconds
	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(warning_label) and not DangerTimeManager.get_is_danger_time():
		warning_label.visible = false
