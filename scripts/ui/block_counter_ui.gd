extends Control
## UI element that displays the player's current block count

@onready var block_text: Label = $BlockText

var inventory: PlayerInventory = null


func _ready() -> void:
	# Find the player's inventory
	var player = get_tree().get_first_node_in_group("players")
	if player:
		inventory = player.get_node_or_null("PlayerInventory")
		if inventory:
			inventory.blocks_changed.connect(_on_blocks_changed)
			# Initialize display with current count
			_on_blocks_changed(inventory.get_block_count())
		else:
			push_error("BlockCounterUI: Could not find PlayerInventory")
	else:
		push_error("BlockCounterUI: Could not find player")


func _on_blocks_changed(new_count: int) -> void:
	block_text.text = "Blocks: %d" % new_count

	# Flash the text briefly to draw attention
	var tween = create_tween()
	tween.tween_property(block_text, "modulate:a", 0.5, 0.1)
	tween.tween_property(block_text, "modulate:a", 1.0, 0.1)
