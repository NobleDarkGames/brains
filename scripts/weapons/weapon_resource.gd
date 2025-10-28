extends Resource
## Defines weapon properties and stats
## Used to create data-driven weapons that can be easily customized

class_name WeaponResource

## Display name of the weapon
@export var weapon_name: String = "Rifle"

## Unique identifier for the weapon
@export var weapon_id: int = 0

## Damage dealt per shot
@export var damage: float = 25.0

## Time between shots in seconds
@export var fire_rate: float = 0.15

## Maximum range for raycasts
@export var max_range: float = 100.0

## Recoil animation duration
@export var recoil_duration: float = 0.1

## Recoil strength (how far weapon moves back)
@export var recoil_strength: float = 0.1

## Weapon bob frequency when moving
@export var bob_frequency: float = 2.0

## Weapon bob amplitude when moving
@export var bob_amplitude: float = 0.05

## Position offset for weapon model
@export var weapon_position: Vector3 = Vector3(0.3, -0.25, -0.5)

## Whether this weapon uses hitscan (raycast) or projectiles
@export var is_hitscan: bool = true

## Collision mask for raycasts (what can be hit)
@export var collision_mask: int = 0xFFFFFFFF
