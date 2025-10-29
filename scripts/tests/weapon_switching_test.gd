extends Node3D
## Headless test for weapon switching functionality
## Tests that WeaponManager can switch between multiple weapons

var test_results := []
var test_index := 0
var test_complete := false

@onready var player: FPSPlayer = $Player
@onready var zombie: Zombie = $Zombie
@onready var camera: Camera3D = $Player/Head/Camera3D
@onready var weapon_manager: WeaponManager = $Player/WeaponManager

# Test configuration
const TESTS := [
	{"name": "Switch to Weapon 1", "weapon_index": 0, "expected_damage": 25.0},
	{"name": "Switch to Weapon 2", "weapon_index": 1, "expected_damage": 30.0},
	{"name": "Switch to Weapon 3", "weapon_index": 2, "expected_damage": 35.0}
]


func _ready() -> void:
	print("=== WEAPON SWITCHING TEST ===")
	print("Testing weapon manager with multiple weapons")
	print("")

	# Verify WeaponManager exists
	if not weapon_manager:
		print("ERROR: WeaponManager not found!")
		get_tree().quit()
		return

	# Enable weapon system
	player.use_weapon_system = true

	# Position zombie in front of player
	zombie.global_position = Vector3(0, 0, -5)
	player.global_position = Vector3(0, 0, 0)

	# Make camera look at zombie
	camera.look_at(zombie.global_position, Vector3.UP)

	# Connect zombie damage signal
	zombie.damage_taken.connect(_on_zombie_damage_taken)

	# Wait for physics to be ready, then start tests
	await get_tree().physics_frame
	await get_tree().physics_frame

	# Check weapons were discovered
	print("Weapons discovered: %d" % weapon_manager.weapons.size())
	if weapon_manager.weapons.size() < 3:
		print("ERROR: Not enough weapons found! Need at least 3 for testing.")
		get_tree().quit()
		return

	# Start first test
	_run_next_test()


func _run_next_test() -> void:
	if test_index >= TESTS.size():
		_print_results()
		test_complete = true
		# Exit after brief delay
		await get_tree().create_timer(0.5).timeout
		get_tree().quit()
		return

	var test: Dictionary = TESTS[test_index]
	print("--- Test %d: %s ---" % [test_index + 1, test.name])

	# Reset zombie health
	zombie.health = zombie.max_health

	# Switch weapon
	weapon_manager.equip_weapon(test.weapon_index)
	var current_weapon := weapon_manager.get_current_weapon()

	if not current_weapon:
		print("  ERROR: Failed to equip weapon %d" % test.weapon_index)
		test_results.append({
			"test": test.name,
			"result": "FAIL",
			"reason": "Failed to equip weapon"
		})
		test_index += 1
		_run_next_test()
		return

	print("  Equipped weapon: %s" % (current_weapon.weapon_data.weapon_name if current_weapon.weapon_data else "Unknown"))
	print("  Expected damage: %.1f" % test.expected_damage)

	# Wait a frame then shoot
	await get_tree().physics_frame
	_perform_shot_test(test)


func _perform_shot_test(test: Dictionary) -> void:
	var initial_health := zombie.health

	# Shoot
	player.shoot()

	# Wait for damage to process
	await get_tree().create_timer(0.2).timeout

	var final_health := zombie.health
	var damage_dealt := initial_health - final_health

	print("  Damage dealt: %.1f" % damage_dealt)

	# Check if damage matches expected
	var success := absf(damage_dealt - test.expected_damage) < 0.1
	var result_text := "PASS" if success else "FAIL"

	print("  Result: %s" % result_text)
	print("")

	test_results.append({
		"test": test.name,
		"result": result_text,
		"damage": damage_dealt,
		"expected": test.expected_damage
	})

	# Move to next test
	test_index += 1
	_run_next_test()


func _on_zombie_damage_taken(_amount: float, _attacker: Node) -> void:
	pass


func _print_results() -> void:
	print("=== TEST RESULTS ===")
	print("")

	var all_passed := true
	for result in test_results:
		print("%s: %s" % [result.test, result.result])
		if result.has("damage"):
			print("  Damage: %.1f (expected %.1f)" % [result.damage, result.expected])
		if result.has("reason"):
			print("  Reason: %s" % result.reason)
		print("")

		if result.result != "PASS":
			all_passed = false

	print("=== SUMMARY ===")
	if all_passed:
		print("✓ ALL TESTS PASSED - Weapon switching works correctly")
	else:
		print("✗ SOME TESTS FAILED - Check results above")
	print("")
