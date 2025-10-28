extends Node3D
## Headless test script to diagnose zombie hit detection issues
## Run this to test raycast shooting at various distances

var zombie_scene = preload("res://scenes/characters/zombie.tscn")
var test_distances := [2.0, 5.0, 10.0, 15.0, 20.0, 30.0, 50.0]
var current_distance_index := 0
var current_zombie: CharacterBody3D = null
var test_phase := 0  # 0 = waiting, 1-5 = running tests
var test_results := []
var physics_ready := false

func _ready():
	print("\n=== STARTING HEADLESS SHOOTING TEST ===\n")
	print("Will test at distances: ", test_distances)

func _physics_process(_delta):
	if not physics_ready:
		physics_ready = true
		print("Physics is ready, starting tests")
		_start_next_distance_test()
		return

	if current_zombie == null:
		return

	# Perform test based on phase
	# Capsule center is at zombie.position + (0, 2, 0)
	# Capsule extends from zombie.y + 0.5 to zombie.y + 3.5
	var capsule_center = current_zombie.global_position + Vector3(0, 2, 0)

	match test_phase:
		1:
			# Aim at capsule center (should definitely hit)
			_run_test("capsule center", capsule_center)
		2:
			# Aim at upper portion (y = zombie.y + 2.5)
			_run_test("upper portion", current_zombie.global_position + Vector3(0, 2.5, 0))
		3:
			# Aim at middle height, left edge (should hit if radius is correct)
			_run_test("middle left edge", current_zombie.global_position + Vector3(-0.45, 2.0, 0))
		4:
			# Aim at middle height, right edge
			_run_test("middle right edge", current_zombie.global_position + Vector3(0.45, 2.0, 0))
		5:
			# Aim at bottom hemisphere (y = zombie.y + 0.7, which is 0.2 above bottom)
			_run_test("bottom hemisphere", current_zombie.global_position + Vector3(0, 0.7, 0))
		6:
			# Aim at point that SHOULD miss (below capsule bottom)
			_run_test("below capsule (should miss)", current_zombie.global_position + Vector3(0, 0.3, 0))
			# After last test, summarize and move to next distance
			_summarize_current_distance()
			_cleanup_zombie()
			current_distance_index += 1
			if current_distance_index < test_distances.size():
				_start_next_distance_test()
			else:
				print("\n=== SHOOTING TEST COMPLETE ===")
				get_tree().quit()
			return

	test_phase += 1

func _start_next_distance_test():
	if current_distance_index >= test_distances.size():
		return

	var distance = test_distances[current_distance_index]
	print("\n--- Testing at distance: ", distance, "m ---")

	# Spawn zombie at specified distance ON THE GROUND (y=0 is ground level)
	current_zombie = zombie_scene.instantiate()
	add_child(current_zombie)
	current_zombie.global_position = Vector3(0, 0, -distance)

	print("Spawned zombie at: ", current_zombie.global_position)
	print("Zombie collision offset: (0, 1, 0)")
	print("Expected capsule center: ", current_zombie.global_position + Vector3(0, 2, 0))
	print("Expected capsule range: y=", current_zombie.global_position.y + 0.5, " to y=", current_zombie.global_position.y + 3.5)

	test_results.clear()
	test_phase = 1  # Start with first test

func _run_test(test_name: String, target_pos: Vector3):
	print("Test: Aiming at zombie ", test_name)

	var shooter_pos = Vector3(0, 1.6, 0)  # Player head height
	var hit = _simulate_shot(shooter_pos, target_pos)
	test_results.append(hit)

func _simulate_shot(from_pos: Vector3, to_pos: Vector3) -> bool:
	var space_state = get_world_3d().direct_space_state
	if not space_state:
		print("  ✗ ERROR: No physics space state!")
		return false

	# Calculate direction to target
	var direction = (to_pos - from_pos).normalized()
	var ray_end = from_pos + direction * 100.0  # Long raycast

	var query = PhysicsRayQueryParameters3D.create(from_pos, ray_end)
	query.collision_mask = 0xFFFFFFFF  # Detect all layers

	var result = space_state.intersect_ray(query)

	if result:
		var hit_object = result.collider
		var hit_distance = result.position.distance_to(from_pos)
		var expected_distance = to_pos.distance_to(from_pos)

		print("  HIT: ", hit_object.name, " (", hit_object.get_class(), ")")
		print("    Distance: ", "%.2f" % hit_distance, "m (expected: ", "%.2f" % expected_distance, "m)")
		print("    Hit pos: ", result.position)
		print("    Target pos: ", to_pos)
		print("    Offset: ", result.position.distance_to(to_pos), "m")

		if hit_object is CollisionObject3D:
			print("    Collision layer: ", hit_object.collision_layer, " mask: ", hit_object.collision_mask)

		# Check if we hit a zombie
		if hit_object.is_in_group("zombies"):
			print("  ✓ SUCCESS: Hit zombie!")
			return true
		else:
			print("  ✗ FAIL: Hit ", hit_object.name, " instead of zombie")
			return false
	else:
		print("  ✗ FAIL: Raycast hit nothing")
		print("    From: ", from_pos)
		print("    Direction: ", direction)
		print("    To: ", to_pos)
		return false

func _summarize_current_distance():
	var distance = test_distances[current_distance_index]
	var hit_count = 0
	for result in test_results:
		if result:
			hit_count += 1

	print("\n>>> SUMMARY for ", distance, "m: ", hit_count, "/", test_results.size(), " hits <<<")
	if hit_count < test_results.size():
		print(">>> WARNING: Missed some shots at ", distance, "m! <<<")

func _cleanup_zombie():
	if current_zombie:
		current_zombie.queue_free()
		current_zombie = null
	test_phase = 0
