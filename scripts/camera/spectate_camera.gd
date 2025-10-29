extends Camera3D
## Free-floating spectate camera for eliminated players
## Allows free movement through the scene with no collision

class_name SpectateCamera

@export var move_speed: float = 10.0
@export var sprint_multiplier: float = 3.0
@export var mouse_sensitivity: float = 0.002

var rotation_x: float = 0.0
var rotation_y: float = 0.0
var is_active: bool = false


func _ready():
	# Make this the active camera
	current = true
	is_active = true

	# Capture mouse
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not is_active:
		return

	# Handle escape key for pause menu
	if Input.is_action_just_pressed("ui_cancel"):
		_toggle_mouse()
		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	# Get movement input
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_direction := Vector3(input_dir.x, 0, input_dir.y)

	# Transform to camera orientation
	move_direction = transform.basis * move_direction

	# Handle vertical movement (Q/E or Space/Ctrl)
	var vertical_input: float = 0.0
	if Input.is_action_pressed("jump"):  # Space
		vertical_input += 1.0
	if Input.is_action_pressed("crouch") or Input.is_key_pressed(KEY_CTRL):  # Ctrl
		vertical_input -= 1.0

	move_direction.y = vertical_input

	# Apply sprint
	var current_speed := move_speed
	if Input.is_action_pressed("sprint"):
		current_speed *= sprint_multiplier

	# Move camera
	global_position += move_direction.normalized() * current_speed * delta


func _unhandled_input(event: InputEvent) -> void:
	if not is_active:
		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	# Handle mouse movement for camera rotation
	if event is InputEventMouseMotion:
		var mouse_event := event as InputEventMouseMotion

		rotation_y -= mouse_event.relative.x * mouse_sensitivity
		rotation_x -= mouse_event.relative.y * mouse_sensitivity

		# Clamp vertical rotation
		rotation_x = clamp(rotation_x, -PI / 2.0, PI / 2.0)

		# Apply rotation
		rotation.y = rotation_y
		rotation.x = rotation_x


func _toggle_mouse() -> void:
	"""Toggle mouse mode for pause menu access"""
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func activate() -> void:
	"""Activate the spectate camera"""
	is_active = true
	current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func deactivate() -> void:
	"""Deactivate the spectate camera"""
	is_active = false
	current = false
	# Release mouse when deactivating (e.g., returning to menu)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
