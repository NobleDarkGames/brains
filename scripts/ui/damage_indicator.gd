extends Control
## Damage Indicator System
## Shows directional damage indicators and screen flash when player takes damage

# Individual damage indicator
class DamageMarker:
	var panel: Panel
	var direction: Vector2
	var lifetime: float = 0.0
	var max_lifetime: float = 1.0

	func _init(p: Panel, dir: Vector2):
		panel = p
		direction = dir

# Active damage markers
var active_markers: Array[DamageMarker] = []

# Screen flash overlay
var flash_overlay: ColorRect

# Constants
const MARKER_DISTANCE := 150.0  # Distance from center to marker
const MARKER_SIZE := Vector2(8, 40)
const FADE_TIME := 1.0


func _ready():
	# Allow mouse input to pass through this Control node
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Create flash overlay for screen damage effect
	flash_overlay = ColorRect.new()
	flash_overlay.name = "FlashOverlay"
	flash_overlay.color = Color(1.0, 0.0, 0.0, 0.0)  # Transparent red initially
	flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(flash_overlay)


func _process(delta: float):
	# Update active damage markers
	for i in range(active_markers.size() - 1, -1, -1):
		var marker = active_markers[i]
		marker.lifetime += delta

		# Calculate fade based on lifetime
		var fade_progress = marker.lifetime / marker.max_lifetime
		var alpha = 1.0 - fade_progress

		if marker.panel and is_instance_valid(marker.panel):
			marker.panel.modulate.a = alpha

			# Remove when fully faded
			if fade_progress >= 1.0:
				marker.panel.queue_free()
				active_markers.remove_at(i)


## Show damage indicator from a specific world position
func show_damage_from_position(damage_source: Vector3, player: Node3D):
	if not player or not player.has_node("Head/Camera3D"):
		return

	var camera = player.get_node("Head/Camera3D") as Camera3D
	if not camera:
		return

	# Calculate direction from player to damage source
	var to_source = damage_source - player.global_position
	to_source.y = 0  # Ignore vertical component
	to_source = to_source.normalized()

	# Get camera forward direction (also ignore Y)
	var cam_forward = -camera.global_transform.basis.z
	cam_forward.y = 0
	cam_forward = cam_forward.normalized()

	# Get camera right direction
	var cam_right = camera.global_transform.basis.x
	cam_right.y = 0
	cam_right = cam_right.normalized()

	# Calculate 2D direction relative to camera
	var dot_forward = to_source.dot(cam_forward)
	var dot_right = to_source.dot(cam_right)

	var screen_direction = Vector2(dot_right, -dot_forward)

	_create_damage_marker(screen_direction)
	_flash_screen()


## Show damage indicator from a direction vector (for non-localized damage)
func show_damage_from_direction(direction_2d: Vector2):
	_create_damage_marker(direction_2d.normalized())
	_flash_screen()


## Create a damage marker panel
func _create_damage_marker(direction: Vector2):
	# Create marker panel
	var marker_panel = Panel.new()
	marker_panel.custom_minimum_size = MARKER_SIZE
	marker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Create style for the marker
	var style = StyleBoxFlat.new()
	style.bg_color = UITheme.DANGER
	style.border_width_left = 0
	style.border_width_right = 0
	style.border_width_top = 0
	style.border_width_bottom = 0
	marker_panel.add_theme_stylebox_override("panel", style)

	# Position marker on screen edge based on direction
	var screen_center = size / 2.0
	var marker_pos = screen_center + (direction * MARKER_DISTANCE)

	# Calculate rotation to point inward
	var angle = direction.angle()
	marker_panel.rotation = angle + PI / 2  # Rotate 90 degrees so it points inward

	# Set position (accounting for rotation pivot)
	marker_panel.position = marker_pos - (MARKER_SIZE / 2.0)

	add_child(marker_panel)

	# Track this marker
	var marker = DamageMarker.new(marker_panel, direction)
	active_markers.append(marker)


## Flash the screen red briefly
func _flash_screen():
	if not flash_overlay:
		return

	# Set initial flash intensity
	flash_overlay.color.a = 0.3

	# Fade out
	var tween = create_tween()
	tween.tween_property(flash_overlay, "color:a", 0.0, 0.5)
