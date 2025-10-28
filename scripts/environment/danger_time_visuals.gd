extends Node
## Danger Time Visual Effects
## Manages sky/light color changes during danger time events

@export var directional_light_path := NodePath("../DirectionalLight3D")
@export var normal_light_color := Color(1.0, 0.95, 0.9, 1.0)  # Warm daylight
@export var danger_light_color := Color(1.0, 0.2, 0.1, 1.0)  # Red/blood moon
@export var transition_duration := 2.0  # Seconds to transition between colors

var directional_light: DirectionalLight3D
var is_transitioning := false
var transition_time := 0.0
var start_color: Color
var target_color: Color


func _ready():
	# Find the directional light
	directional_light = get_node_or_null(directional_light_path)
	if not directional_light:
		push_error("DangerTimeVisuals: DirectionalLight3D not found at path: ", directional_light_path)
		return

	# Set initial normal color
	directional_light.light_color = normal_light_color

	# Connect to DangerTimeManager signals
	DangerTimeManager.danger_time_started.connect(_on_danger_time_started)
	DangerTimeManager.danger_time_ended.connect(_on_danger_time_ended)
	DangerTimeManager.danger_time_warning.connect(_on_danger_time_warning)


func _process(delta: float):
	if not is_transitioning or not directional_light:
		return

	# Update transition
	transition_time += delta
	var progress = clamp(transition_time / transition_duration, 0.0, 1.0)

	# Lerp the color
	directional_light.light_color = start_color.lerp(target_color, progress)

	# End transition when complete
	if progress >= 1.0:
		is_transitioning = false


func _on_danger_time_started():
	print("[DangerTimeVisuals] Sky turning red - ", GlobalGameState.EVENT_NAME, " started!")
	_start_transition(danger_light_color)


func _on_danger_time_ended():
	print("[DangerTimeVisuals] Sky returning to normal - ", GlobalGameState.EVENT_NAME, " ended")
	_start_transition(normal_light_color)


func _on_danger_time_warning():
	print("[DangerTimeVisuals] ", GlobalGameState.EVENT_NAME, " warning - 10 seconds!")
	# Could add a quick flash or pulsing effect here


func _start_transition(new_color: Color):
	if not directional_light:
		return

	start_color = directional_light.light_color
	target_color = new_color
	transition_time = 0.0
	is_transitioning = true
