extends Node3D
## Base class for all weapons
## Handles weapon behavior, animations, and shooting mechanics

class_name Weapon

signal shot_fired
signal target_hit(target: Node3D, hit_position: Vector3)

@export var weapon_data: WeaponResource

var _shot_cooldown: float = 0.0
var _recoil_time: float = 0.0
var _bob_time: float = 0.0
var _base_position: Vector3 = Vector3.ZERO
var _is_equipped: bool = false


func _ready() -> void:
	if weapon_data and weapon_data is WeaponResource:
		position = weapon_data.weapon_position
		_base_position = weapon_data.weapon_position


func _physics_process(delta: float) -> void:
	if not _is_equipped:
		return

	# Update cooldowns
	if _shot_cooldown > 0:
		_shot_cooldown -= delta

	# Update weapon animations
	_update_weapon_bob(delta)


## Attempt to fire the weapon
func try_shoot(camera: Camera3D) -> bool:
	if _shot_cooldown > 0:
		return false

	if weapon_data and weapon_data.is_hitscan:
		_shoot_hitscan(camera)
		_shot_cooldown = weapon_data.fire_rate
		_recoil_time = weapon_data.recoil_duration
		shot_fired.emit()
		return true

	return false


## Perform hitscan shooting
func _shoot_hitscan(camera: Camera3D) -> void:
	var space_state := get_world_3d().direct_space_state
	var camera_pos := camera.global_position
	var camera_forward := -camera.global_transform.basis.z

	var query := PhysicsRayQueryParameters3D.create(
		camera_pos,
		camera_pos + camera_forward * weapon_data.max_range
	)
	query.exclude = [get_parent()]  # Exclude player
	query.collision_mask = weapon_data.collision_mask

	var result := space_state.intersect_ray(query)

	if result:
		target_hit.emit(result.collider, result.position)


## Update weapon bob animation
func _update_weapon_bob(delta: float) -> void:
	if not weapon_data:
		return

	var target_position := _base_position

	# Apply recoil
	if _recoil_time > 0:
		_recoil_time -= delta
		var recoil_factor: float = _recoil_time / weapon_data.recoil_duration
		target_position += Vector3(0, -0.05 * recoil_factor, weapon_data.recoil_strength * recoil_factor)

	# Apply bob (handled by equipped state, updated externally)
	position = position.lerp(target_position, delta * 15.0)


## Update weapon bobbing based on player movement
func update_movement_bob(velocity: Vector3, is_on_floor: bool, delta: float) -> void:
	if not weapon_data or _recoil_time > 0:
		return

	var velocity_2d := Vector2(velocity.x, velocity.z)

	if velocity_2d.length() > 0.5 and is_on_floor:
		_bob_time += delta * velocity_2d.length() / 5.0  # Assuming base move speed of 5

		var bob_offset := Vector3(
			cos(_bob_time * weapon_data.bob_frequency) * weapon_data.bob_amplitude * 0.5,
			sin(_bob_time * weapon_data.bob_frequency * 2.0) * weapon_data.bob_amplitude,
			0.0
		)

		position = _base_position + bob_offset
	elif _recoil_time <= 0:
		_bob_time = 0.0


## Equip this weapon
func equip() -> void:
	_is_equipped = true
	visible = true


## Unequip this weapon
func unequip() -> void:
	_is_equipped = false
	visible = false


## Get weapon damage value
func get_damage() -> float:
	if weapon_data:
		return weapon_data.damage
	return 0.0


## Check if weapon can shoot
func can_shoot() -> bool:
	return _shot_cooldown <= 0 and _is_equipped
