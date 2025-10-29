extends Weapon
## Melee weapon with swing animation and collision detection
## Handles close-range attacks with physical collision

class_name MeleeWeapon

signal swing_started
signal hit_detected(target: Node3D)
signal zombie_damaged(damage: float)  # For score tracking

# Melee-specific settings
var _swing_time: float = 0.0
var _is_swinging: bool = false
var _hit_targets: Array = []  # Track what we've hit this swing to avoid multi-hits

# Animation parameters
var swing_duration: float = 0.3  # Total swing time
var swing_arc: float = 90.0  # Degrees to swing
var swing_start_offset: Vector3 = Vector3(0.3, -0.25, -0.5)  # Normal position
var swing_end_offset: Vector3 = Vector3(-0.2, -0.1, -0.4)  # End of swing position

# Collision detection
@onready var hit_area: Area3D = $HitArea
@onready var hit_collision: CollisionShape3D = $HitArea/CollisionShape3D


func _ready() -> void:
	super._ready()

	if weapon_data:
		swing_duration = weapon_data.fire_rate
		_base_position = weapon_data.weapon_position
		swing_start_offset = weapon_data.weapon_position

	# Setup hit area if it exists
	if hit_area:
		hit_area.body_entered.connect(_on_hit_area_body_entered)
		# Disable collision by default - only active during swing
		if hit_collision:
			hit_collision.disabled = true


func _physics_process(delta: float) -> void:
	super._physics_process(delta)

	# Update swing animation
	if _is_swinging:
		_swing_time += delta

		if _swing_time >= swing_duration:
			# Swing complete
			_is_swinging = false
			_swing_time = 0.0
			_hit_targets.clear()
			if hit_collision:
				hit_collision.disabled = true
		else:
			# Animate swing
			_update_swing_animation(delta)


## Override base weapon shoot to perform melee swing
func try_shoot(camera: Camera3D) -> bool:
	if _shot_cooldown > 0 or _is_swinging:
		return false

	# Start swing
	_perform_swing()

	# Update cooldown and recoil
	if weapon_data:
		_shot_cooldown = weapon_data.fire_rate
		_recoil_time = weapon_data.recoil_duration
	else:
		_shot_cooldown = 0.1
		_recoil_time = 0.1

	shot_fired.emit()
	swing_started.emit()
	return true


## Perform melee swing
func _perform_swing() -> void:
	_is_swinging = true
	_swing_time = 0.0
	_hit_targets.clear()

	# Enable collision detection during swing
	if hit_collision:
		hit_collision.disabled = false


## Update swing animation based on time
func _update_swing_animation(delta: float) -> void:
	var progress = _swing_time / swing_duration

	# Ease-in-out curve for more natural swing
	var t = ease_in_out(progress)

	# Interpolate position
	position = swing_start_offset.lerp(swing_end_offset, t)

	# Add slight rotation for visual feedback
	rotation_degrees.y = lerp(0.0, -swing_arc, t)


## Ease-in-out curve
func ease_in_out(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


## Called when hit area detects a body
func _on_hit_area_body_entered(body: Node3D) -> void:
	# Only process during active swing
	if not _is_swinging:
		return

	# Avoid hitting the same target multiple times in one swing
	if _hit_targets.has(body):
		return

	# Check if it's a zombie
	if body.is_in_group("zombies") and body.has_method("take_damage_rpc"):
		_hit_targets.append(body)

		# Get damage value
		var damage := 10.0  # Default
		if weapon_data:
			damage = weapon_data.damage

		# Apply damage via RPC
		var my_id := multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
		body.rpc("take_damage_rpc", damage, my_id)

		# Emit damage tracking signal
		zombie_damaged.emit(damage)

		# Emit hit signal for effects
		hit_detected.emit(body)

		print("[MeleeWeapon] Hit ", body.name, " for ", damage, " damage")


## Equip weapon
func equip() -> void:
	super.equip()
	_is_swinging = false
	_swing_time = 0.0
	_hit_targets.clear()
	rotation_degrees = Vector3.ZERO


## Unequip weapon
func unequip() -> void:
	super.unequip()
	_is_swinging = false
	_swing_time = 0.0
	_hit_targets.clear()
	if hit_collision:
		hit_collision.disabled = true
	rotation_degrees = Vector3.ZERO
