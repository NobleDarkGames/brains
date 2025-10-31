extends Control
## Danger Time HUD Controller
## Updates timer and warning displays for Danger Time events
## Includes screen vignette and pulsing border effects

@onready var timer_label: Label = $VBoxContainer/TimerLabel
@onready var warning_label: Label = $VBoxContainer/WarningLabel

var warning_flash_time := 0.0
var is_flashing := false
var pulse_time := 0.0

# Screen overlay elements
var overlay_layer: CanvasLayer = null
var vignette_overlay: ColorRect
var border_top: ColorRect
var border_bottom: ColorRect
var border_left: ColorRect
var border_right: ColorRect

# Vignette settings
const VIGNETTE_INTENSITY := 0.25  # How dark the edges get (0-1)
const BORDER_THICKNESS := 8.0  # Pixel thickness of pulsing borders
const PULSE_SPEED := 2.0  # Speed of border pulse
const BORDER_PULSE_MIN := 0.25  # Minimum border opacity
const BORDER_PULSE_MAX := 0.5  # Maximum border opacity


func _ready():
	# Create screen overlays before connecting signals
	_create_screen_overlays()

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
		var flash_result: Dictionary = PulseAnimation.pulse(warning_flash_time, delta, 3.0)
		warning_flash_time = flash_result.time
		warning_label.modulate.a = 0.6 + (flash_result.value * 0.4)  # 0.6 to 1.0

		# Pulse the borders
		var pulse_result: Dictionary = PulseAnimation.pulse(pulse_time, delta, PULSE_SPEED)
		pulse_time = pulse_result.time
		var border_alpha: float = BORDER_PULSE_MIN + (pulse_result.value * (BORDER_PULSE_MAX - BORDER_PULSE_MIN))
		_set_border_alpha(border_alpha)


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
	pulse_time = 0.0

	# Show vignette and pulsing borders
	_show_danger_effects()


func _on_danger_time_ended():
	if not warning_label:
		return

	warning_label.visible = false
	is_flashing = false

	# Hide vignette and borders
	_hide_danger_effects()


func _on_danger_time_warning():
	if not warning_label:
		return

	# Brief flash as warning with scale animation
	warning_label.visible = true
	warning_label.text = "WARNING!"
	warning_label.modulate.a = 1.0

	# Animate warning appearance
	warning_label.scale = Vector2(0.5, 0.5)
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(warning_label, "scale", Vector2(1.2, 1.2), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(warning_label, "modulate:a", 1.0, 0.3)
	await tween.finished

	# Pulse borders briefly as warning
	_flash_borders_warning()

	# Hide after 2 seconds
	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(warning_label) and not DangerTimeManager.get_is_danger_time():
		warning_label.visible = false
		warning_label.scale = Vector2(1.0, 1.0)


## Create vignette and border overlays
func _create_screen_overlays() -> void:
	# Create a dedicated CanvasLayer for Danger Time overlays
	# This sits above the HUD layer to ensure visibility
	overlay_layer = CanvasLayer.new()
	overlay_layer.name = "DangerTimeOverlayLayer"
	overlay_layer.layer = 100  # High layer number to render on top of everything

	# Add to the scene root (not HUD) so it's independent
	get_tree().root.add_child(overlay_layer)

	# Create a full-screen Control container within the overlay layer
	var overlay_container := Control.new()
	overlay_container.name = "DangerTimeOverlayContainer"
	overlay_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_layer.add_child(overlay_container)

	# Create vignette overlay using full-screen black ColorRect
	vignette_overlay = ColorRect.new()
	vignette_overlay.name = "DangerTimeVignette"
	vignette_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette_overlay.color = Color(0, 0, 0, 0)  # Start invisible
	overlay_container.add_child(vignette_overlay)

	# Create pulsing red borders (top, bottom, left, right)
	border_top = _create_border("DangerTimeBorderTop", Control.PRESET_TOP_WIDE, 0, BORDER_THICKNESS, overlay_container)
	border_bottom = _create_border("DangerTimeBorderBottom", Control.PRESET_BOTTOM_WIDE, -BORDER_THICKNESS, 0, overlay_container)
	border_left = _create_border("DangerTimeBorderLeft", Control.PRESET_LEFT_WIDE, 0, BORDER_THICKNESS, overlay_container)
	border_right = _create_border("DangerTimeBorderRight", Control.PRESET_RIGHT_WIDE, -BORDER_THICKNESS, 0, overlay_container)


## Helper to create a border ColorRect
func _create_border(border_name: String, preset: int, offset_adjust: float, thickness: float, parent: Node) -> ColorRect:
	var border := ColorRect.new()
	border.name = border_name
	border.set_anchors_preset(preset)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.color = UITheme.DANGER
	border.modulate.a = 0.0  # Start invisible

	# Adjust offsets based on preset
	match preset:
		Control.PRESET_TOP_WIDE:
			border.offset_bottom = thickness
		Control.PRESET_BOTTOM_WIDE:
			border.offset_top = offset_adjust
		Control.PRESET_LEFT_WIDE:
			border.offset_right = thickness
		Control.PRESET_RIGHT_WIDE:
			border.offset_left = offset_adjust

	parent.add_child(border)
	return border


## Show danger time effects with animation
func _show_danger_effects() -> void:
	if not vignette_overlay:
		push_error("DangerTimeHUD: vignette_overlay is null!")
		return

	if not border_top or not border_bottom or not border_left or not border_right:
		push_error("DangerTimeHUD: One or more borders are null!")
		return

	# Fade in vignette
	vignette_overlay.color = Color(0, 0, 0, VIGNETTE_INTENSITY)

	# Fade in borders - start at max opacity, pulse will modulate
	_set_border_alpha(BORDER_PULSE_MAX)


## Hide danger time effects with animation
func _hide_danger_effects() -> void:
	# Fade out vignette
	var vignette_tween: Tween = create_tween()
	vignette_tween.tween_property(vignette_overlay, "color:a", 0.0, 0.8)

	# Fade out borders
	_set_border_alpha(0.0)


## Set alpha for all borders
func _set_border_alpha(alpha: float) -> void:
	if border_top:
		border_top.modulate.a = alpha
	if border_bottom:
		border_bottom.modulate.a = alpha
	if border_left:
		border_left.modulate.a = alpha
	if border_right:
		border_right.modulate.a = alpha


## Flash borders briefly as warning (yellow color)
func _flash_borders_warning() -> void:
	# Temporarily change to warning color
	var warning_color := Color(1.0, 0.8, 0.0)  # Orange/yellow warning
	if border_top:
		border_top.color = warning_color
		border_bottom.color = warning_color
		border_left.color = warning_color
		border_right.color = warning_color

	# Quick flash
	var tween: Tween = create_tween()
	tween.tween_method(_set_border_alpha, 0.0, 0.8, 0.2)
	tween.tween_method(_set_border_alpha, 0.8, 0.0, 0.3)

	# Restore danger color after flash
	await tween.finished
	if border_top:
		border_top.color = UITheme.DANGER
		border_bottom.color = UITheme.DANGER
		border_left.color = UITheme.DANGER
		border_right.color = UITheme.DANGER


## Clean up overlay layer when HUD is removed
func _exit_tree() -> void:
	if overlay_layer and is_instance_valid(overlay_layer):
		overlay_layer.queue_free()
