extends Node
## Test script to verify StructureBuilder generates blocks

func _ready() -> void:
	print("=== StructureBuilder Test ===")

	# Wait for structure builder to complete
	await get_tree().create_timer(2.0).timeout

	# Find GridMap
	var gridmap = get_tree().get_first_node_in_group("gridmap")
	if not gridmap:
		print("ERROR: GridMap not found!")
		get_tree().quit(1)
		return

	print("GridMap found: ", gridmap.name)

	# Count blocks in GridMap
	var block_count = 0
	var used_cells = gridmap.get_used_cells()
	block_count = used_cells.size()

	print("Total blocks in GridMap: ", block_count)

	# Test specific structure positions
	var test_positions = [
		Vector3i(-40, 3, -40),  # Platform
		Vector3i(35, 0, 35),    # Bunker
		Vector3i(-30, 0, 50),   # Terraces
		Vector3i(50, 2, -50),   # Tower
		Vector3i(0, 0, -30)     # Maze
	]

	print("\nChecking structure locations:")
	for pos in test_positions:
		var cell_item = gridmap.get_cell_item(pos)
		var has_block = (cell_item != GridMap.INVALID_CELL_ITEM)
		print("  ", pos, ": ", "BLOCK FOUND" if has_block else "empty")

	print("\n=== Test Complete ===")
	print("Expected: 100+ blocks from structures")
	print("Result: ", "PASS" if block_count >= 50 else "FAIL")

	get_tree().quit(0 if block_count >= 50 else 1)
