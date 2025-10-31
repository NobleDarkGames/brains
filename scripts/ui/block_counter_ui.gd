extends Control
## UI element that displays the player's current block count

@onready var block_text: Label = $BlockText

var inventory: PlayerInventory = null
var is_low: bool = false
var pulse_time: float = 0.0


func _ready() -> void:
	# Find the player's inventory
	var player = get_tree().get_first_node_in_group("players")
	if player:
		inventory = player.get_node_or_null("PlayerInventory")
		if inventory:
			inventory.blocks_changed.connect(_on_blocks_changed)
			inventory.block_pickup.connect(_on_block_pickup)
			# Initialize display with current count
			_on_blocks_changed(inventory.get_block_count())
		else:
			push_error("BlockCounterUI: Could not find PlayerInventory")
	else:
		push_error("BlockCounterUI: Could not find player")


func _process(delta: float) -> void:
	# Pulse when blocks are low
	if is_low:
		var result: Dictionary = PulseAnimation.pulse(pulse_time, delta, 2.5)
		pulse_time = result.time
		var scale_factor: float = 1.0 + (result.value * 0.1)  # 1.0 to 1.1 scale
		block_text.scale = Vector2(scale_factor, scale_factor)
	else:
		block_text.scale = Vector2(1.0, 1.0)
		pulse_time = 0.0


func _on_blocks_changed(new_count: int) -> void:
	block_text.text = "Blocks: %d" % new_count

	# Calculate percentage to determine color
	var block_percent: float = _get_block_percent(new_count)
	is_low = block_percent <= 0.3

	# Update color based on block level
	if block_percent <= 0.3:
		# Low blocks warning color (red)
		block_text.add_theme_color_override("font_color", UITheme.DANGER)
	else:
		# Normal color (building green)
		block_text.add_theme_color_override("font_color", UITheme.BUILDING)


func _on_block_pickup(amount: int) -> void:
	# Flash brighter green to indicate pickup
	var tween = create_tween()
	tween.tween_property(block_text, "modulate", Color(UITheme.ACCENT), 0.2)
	tween.tween_property(block_text, "modulate", Color.WHITE, 0.3)


func _get_block_percent(current: int) -> float:
	if not inventory:
		return 1.0

	var max_value = inventory.max_blocks
	# If unlimited (0), use starting value as reference
	if max_value <= 0:
		max_value = 25  # Default starting blocks

	return float(current) / float(max_value)
