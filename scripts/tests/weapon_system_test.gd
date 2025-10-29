extends Node3D
## Headless test for comparing old vs new weapon systems
## Tests that both systems can hit zombies with raycasts

var test_results := []
var test_index := 0
var test_complete := false

@onready var player: FPSPlayer = $Player
@onready var zombie: Zombie = $Zombie
@onready var camera: Camera3D = $Player/Head/Camera3D

# Test configuration
const TESTS := [
	{"name": "Legacy System", "use_weapon_system": false},
	{"name": "New Weapon System", "use_weapon_system": true}
]


func _ready() -> void:
	print("=== WEAPON SYSTEM COMPARISON TEST ===")
	print("Testing raycast hit detection with both old and new systems")
	print("")

	# Position zombie in front of player
	zombie.global_position = Vector3(0, 0, -5)
	player.global_position = Vector3(0, 0, 0)

	# Make camera look at zombie
	var direction = (zombie.global_position - camera.global_position).normalized()
	camera.look_at(zombie.global_position, Vector3.UP)

	# Connect zombie damage signal to track hits
	zombie.damage_taken.connect(_on_zombie_damage_taken)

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

	# Configure player weapon system
	player.use_weapon_system = test.use_weapon_system

	# If testing new system, attach RifleWeapon script programmatically
	if test.use_weapon_system:
		var weapon_node = player.weapon
		if weapon_node:
			# Load and attach RifleWeapon script
			var rifle_script = load("res://scripts/weapons/rifle_weapon.gd")
			if rifle_script:
				weapon_node.set_script(rifle_script)
				print("  Attached RifleWeapon script to weapon")

				# Update player's weapon_script reference
				player.weapon_script = weapon_node

				# Set player reference in weapon
				if weapon_node.has_method("set_player_reference"):
					weapon_node.set_player_reference(player)

				# Reconnect weapon signals after script change
				if player.has_method("_connect_weapon_signals"):
					player._connect_weapon_signals()
			else:
				print("ERROR: Could not load RifleWeapon script")
				test_results.append({
					"test": test.name,
					"result": "SKIPPED",
					"reason": "Could not load RifleWeapon script"
				})
				test_index += 1
				_run_next_test()
				return
		else:
			print("ERROR: Weapon node not found")
			test_results.append({
				"test": test.name,
				"result": "SKIPPED",
				"reason": "Weapon node not found"
			})
			test_index += 1
			_run_next_test()
			return

	# Wait for physics to be ready
	await get_tree().physics_frame
	await get_tree().physics_frame
	_perform_shot_test(test)


func _perform_shot_test(test: Dictionary) -> void:
	var initial_health := zombie.health
	print("  Initial zombie health: %.1f" % initial_health)
	print("  Player use_weapon_system: %s" % player.use_weapon_system)

	# Track damage
	var damage_received := 0.0
	var damage_callback = func(amount: float, _attacker: Node):
		damage_received = amount

	# Temporarily connect to track this specific shot
	zombie.damage_taken.connect(damage_callback)

	# Perform shoot
	player.shoot()

	# Wait for RPC and damage to process
	await get_tree().create_timer(0.2).timeout

	zombie.damage_taken.disconnect(damage_callback)

	var final_health := zombie.health
	var health_lost := initial_health - final_health

	print("  Final zombie health: %.1f" % final_health)
	print("  Damage dealt: %.1f" % health_lost)

	# Evaluate result
	var success := health_lost > 0
	var result_text := "PASS" if success else "FAIL"

	print("  Result: %s" % result_text)
	print("")

	test_results.append({
		"test": test.name,
		"result": result_text,
		"damage": health_lost,
		"initial_health": initial_health,
		"final_health": final_health
	})

	# Move to next test
	test_index += 1
	_run_next_test()


func _on_zombie_damage_taken(amount: float, _attacker: Node) -> void:
	# This is for general tracking
	pass


func _print_results() -> void:
	print("=== TEST RESULTS ===")
	print("")

	var all_passed := true
	for result in test_results:
		print("%s: %s" % [result.test, result.result])
		if result.has("damage"):
			print("  Damage: %.1f" % result.damage)
		if result.has("reason"):
			print("  Reason: %s" % result.reason)
		print("")

		if result.result != "PASS":
			all_passed = false

	print("=== SUMMARY ===")
	if all_passed:
		print("✓ ALL TESTS PASSED - Both weapon systems work correctly")
	else:
		print("✗ SOME TESTS FAILED - Check results above")
	print("")


func _process(_delta: float) -> void:
	# Exit if tests complete
	if test_complete:
		return
