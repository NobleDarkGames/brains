extends Node
## Manages multiple weapons for a player
## Handles weapon switching, shooting, and weapon state

class_name WeaponManager

signal weapon_switched(new_weapon: Weapon)
signal weapon_shot(weapon: Weapon)

@export var camera: Camera3D
@export var weapon_parent: Node3D

var weapons: Array[Weapon] = []
var current_weapon_index: int = 0
var current_weapon: Weapon = null


func _ready() -> void:
	# Find all weapon children
	_discover_weapons()

	# Equip first weapon
	if weapons.size() > 0:
		equip_weapon(0)


## Discover all weapons that are children of weapon_parent
func _discover_weapons() -> void:
	weapons.clear()

	if not weapon_parent:
		return

	for child in weapon_parent.get_children():
		if child is Weapon:
			weapons.append(child)
			child.unequip()


## Equip a weapon by index
func equip_weapon(index: int) -> void:
	if index < 0 or index >= weapons.size():
		return

	# Unequip current weapon
	if current_weapon:
		current_weapon.unequip()

	# Equip new weapon
	current_weapon_index = index
	current_weapon = weapons[index]
	current_weapon.equip()

	weapon_switched.emit(current_weapon)


## Switch to next weapon
func next_weapon() -> void:
	if weapons.size() <= 1:
		return

	var next_index := (current_weapon_index + 1) % weapons.size()
	equip_weapon(next_index)


## Switch to previous weapon
func previous_weapon() -> void:
	if weapons.size() <= 1:
		return

	var prev_index := (current_weapon_index - 1 + weapons.size()) % weapons.size()
	equip_weapon(prev_index)


## Try to shoot current weapon
func try_shoot() -> bool:
	if not current_weapon or not camera:
		return false

	if await current_weapon.try_shoot(camera):
		weapon_shot.emit(current_weapon)
		return true

	return false


## Update weapon animations based on player movement
func update_weapon_movement(velocity: Vector3, is_on_floor: bool, delta: float) -> void:
	if current_weapon:
		current_weapon.update_movement_bob(velocity, is_on_floor, delta)


## Get current weapon's damage
func get_current_damage() -> float:
	if current_weapon:
		return current_weapon.get_damage()
	return 0.0


## Check if current weapon can shoot
func can_shoot() -> bool:
	if current_weapon:
		return current_weapon.can_shoot()
	return false


## Get current weapon reference
func get_current_weapon() -> Weapon:
	return current_weapon
