extends Control
## Debug Mode HUD Controller
## Shows yellow screen border when debug mode is active

# Screen overlay elements
var overlay_layer: CanvasLayer = null
var border_top: ColorRect
var border_bottom: ColorRect
var border_left: ColorRect
var border_right: ColorRect

# Border settings
const BORDER_THICKNESS := 8.0  # Pixel thickness of borders
const DEBUG_COLOR := Color(1.0, 0.9, 0.0, 0.8)  # Yellow/gold color


func _ready() -> void:
	# Create screen overlays before connecting signals
	_create_screen_borders()

	# Connect to DebugModeManager signals
	DebugModeManager.debug_mode_enabled.connect(_on_debug_mode_enabled)
	DebugModeManager.debug_mode_disabled.connect(_on_debug_mode_disabled)

	# Set initial state
	_hide_borders()


## Create yellow border overlays
func _create_screen_borders() -> void:
	# Create a dedicated CanvasLayer for Debug Mode overlays
	# This sits above the HUD layer to ensure visibility
	overlay_layer = CanvasLayer.new()
	overlay_layer.name = "DebugModeOverlayLayer"
	overlay_layer.layer = 101  # Higher than DangerTime (100) to be on top

	# Add to the scene root (not HUD) so it's independent
	get_tree().root.add_child(overlay_layer)

	# Create a full-screen Control container within the overlay layer
	var overlay_container := Control.new()
	overlay_container.name = "DebugModeOverlayContainer"
	overlay_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_layer.add_child(overlay_container)

	# Create yellow borders (top, bottom, left, right)
	border_top = _create_border("DebugModeBorderTop", Control.PRESET_TOP_WIDE, 0, BORDER_THICKNESS, overlay_container)
	border_bottom = _create_border("DebugModeBorderBottom", Control.PRESET_BOTTOM_WIDE, -BORDER_THICKNESS, 0, overlay_container)
	border_left = _create_border("DebugModeBorderLeft", Control.PRESET_LEFT_WIDE, 0, BORDER_THICKNESS, overlay_container)
	border_right = _create_border("DebugModeBorderRight", Control.PRESET_RIGHT_WIDE, -BORDER_THICKNESS, 0, overlay_container)


## Helper to create a border ColorRect
func _create_border(border_name: String, preset: int, offset_adjust: float, thickness: float, parent: Node) -> ColorRect:
	var border := ColorRect.new()
	border.name = border_name
	border.set_anchors_preset(preset)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.color = DEBUG_COLOR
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


## Show debug mode borders
func _on_debug_mode_enabled() -> void:
	_show_borders()


## Hide debug mode borders
func _on_debug_mode_disabled() -> void:
	_hide_borders()


## Show borders with fade-in animation
func _show_borders() -> void:
	if not border_top or not border_bottom or not border_left or not border_right:
		push_error("DebugModeHUD: One or more borders are null!")
		return

	# Fade in borders
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(border_top, "modulate:a", 1.0, 0.3)
	tween.tween_property(border_bottom, "modulate:a", 1.0, 0.3)
	tween.tween_property(border_left, "modulate:a", 1.0, 0.3)
	tween.tween_property(border_right, "modulate:a", 1.0, 0.3)


## Hide borders with fade-out animation
func _hide_borders() -> void:
	if not border_top or not border_bottom or not border_left or not border_right:
		return

	# Fade out borders
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(border_top, "modulate:a", 0.0, 0.3)
	tween.tween_property(border_bottom, "modulate:a", 0.0, 0.3)
	tween.tween_property(border_left, "modulate:a", 0.0, 0.3)
	tween.tween_property(border_right, "modulate:a", 0.0, 0.3)


## Clean up overlay layer when HUD is removed
func _exit_tree() -> void:
	if overlay_layer and is_instance_valid(overlay_layer):
		overlay_layer.queue_free()
