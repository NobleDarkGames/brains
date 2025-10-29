extends Node3D
## Test to verify zombie attack area debug visualization matches actual collision detection

var test_passed := false
var test_complete := false
var zombie: CharacterBody3D
var player: CharacterBody3D


func _ready():
	print("\n=== ZOMBIE ATTACK AREA TEST ===\n")

	# Enable debug visuals
	GlobalGameState.debug_visuals = true

	# Get references
	zombie = $Zombie
	player = $Player

	# Wait for physics to settle
	await get_tree().physics_frame
	await get_tree().physics_frame

	_run_tests()


func _run_tests():
	print("[Test] Starting attack area collision tests...")

	# Get zombie's attack area
	var attack_area: Area3D = zombie.get_node_or_null("AttackArea")
	if not attack_area:
		print("[FAIL] No AttackArea found on zombie!")
		_finish_test(false)
		return

	# Get collision shape
	var collision_shape: CollisionShape3D = attack_area.get_node_or_null("CollisionShape3D")
	if not collision_shape or not collision_shape.shape:
		print("[FAIL] No collision shape found on AttackArea!")
		_finish_test(false)
		return

	# Get expected radius from collision shape
	var shape = collision_shape.shape
	var expected_radius := 0.0

	if shape is SphereShape3D:
		expected_radius = shape.radius
		print("[Info] Attack area is SphereShape3D with radius: ", expected_radius)
	else:
		print("[FAIL] Unexpected shape type: ", shape.get_class())
		_finish_test(false)
		return

	# Get attack area global position
	var attack_area_global_pos = attack_area.global_position
	print("[Info] AttackArea global position: ", attack_area_global_pos)
	print("[Info] Zombie global position: ", zombie.global_position)

	# Check if debug mesh was created
	await get_tree().physics_frame
	var debug_mesh = zombie.debug_attack_mesh
	if not debug_mesh:
		print("[FAIL] Debug mesh not created!")
		_finish_test(false)
		return

	print("[Info] Debug mesh created: ", debug_mesh)
	print("[Info] Debug mesh visible: ", debug_mesh.visible)

	# Verify debug mesh matches collision shape
	if debug_mesh.mesh is SphereMesh:
		var debug_radius = debug_mesh.mesh.radius
		print("[Info] Debug mesh radius: ", debug_radius)

		if abs(debug_radius - expected_radius) > 0.01:
			print("[FAIL] Debug mesh radius (", debug_radius, ") doesn't match collision shape radius (", expected_radius, ")!")
			_finish_test(false)
			return
		else:
			print("[PASS] Debug mesh radius matches collision shape!")
	else:
		print("[FAIL] Debug mesh is not SphereMesh!")
		_finish_test(false)
		return

	# Test collision detection at various distances
	print("\n[Test] Testing collision detection at various distances...")

	var test_distances = [
		{"distance": 0.5, "should_detect": true, "name": "Very close (0.5m)"},
		{"distance": 1.0, "should_detect": true, "name": "Within radius (1.0m)"},
		{"distance": 1.5, "should_detect": true, "name": "Near radius edge (1.5m)"},
		{"distance": 1.8, "should_detect": true, "name": "At radius edge (1.8m)"},
		{"distance": 2.3, "should_detect": false, "name": "Outside radius (2.3m)"},
		{"distance": 3.0, "should_detect": false, "name": "Far outside (3.0m)"},
	]

	var all_tests_passed := true

	for test in test_distances:
		# Position player at test distance from attack area center
		player.global_position = attack_area_global_pos + Vector3(test.distance, 0, 0)

		# Wait for physics to update
		await get_tree().physics_frame
		await get_tree().physics_frame

		# Check if player is detected by attack area
		var overlapping_bodies = attack_area.get_overlapping_bodies()
		var player_detected = overlapping_bodies.has(player)

		var actual_distance = player.global_position.distance_to(attack_area_global_pos)

		print("  Test: ", test.name)
		print("    Expected detection: ", test.should_detect)
		print("    Actual detection: ", player_detected)
		print("    Actual distance: %.2f" % actual_distance)

		if player_detected == test.should_detect:
			print("    [PASS]")
		else:
			print("    [FAIL] Detection mismatch!")
			all_tests_passed = false

	# Final result
	print("\n=== TEST RESULTS ===")
	if all_tests_passed:
		print("✓ ALL TESTS PASSED")
		print("  - Debug mesh radius matches collision shape")
		print("  - Collision detection works as expected")
		print("  - Debug visualization accurately represents attack area")
	else:
		print("✗ SOME TESTS FAILED")

	_finish_test(all_tests_passed)


func _finish_test(passed: bool):
	test_passed = passed
	test_complete = true

	# Exit after a short delay
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()


func _process(_delta):
	# Safety timeout
	if get_tree().get_frame() > 300:  # ~5 seconds at 60fps
		print("\n[TIMEOUT] Test took too long, exiting...")
		get_tree().quit()
