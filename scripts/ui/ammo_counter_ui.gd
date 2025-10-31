extends Control
## UI element that displays the player's current ammo count

@onready var ammo_text: Label = $AmmoText

var inventory: PlayerInventory = null
var is_low: bool = false
var pulse_time: float = 0.0


func _ready() -> void:
	# Find the player's inventory
	var player = get_tree().get_first_node_in_group("players")
	if player:
		inventory = player.get_node_or_null("PlayerInventory")
		if inventory:
			inventory.ammo_changed.connect(_on_ammo_changed)
			inventory.ammo_pickup.connect(_on_ammo_pickup)
			# Initialize display with current count
			_on_ammo_changed(inventory.get_ammo_count())
		else:
			push_error("AmmoCounterUI: Could not find PlayerInventory")
	else:
		push_error("AmmoCounterUI: Could not find player")


func _process(delta: float) -> void:
	# Pulse when ammo is low
	if is_low:
		var result: Dictionary = PulseAnimation.pulse(pulse_time, delta, 2.5)
		pulse_time = result.time
		var scale_factor: float = 1.0 + (result.value * 0.1)  # 1.0 to 1.1 scale
		ammo_text.scale = Vector2(scale_factor, scale_factor)
	else:
		ammo_text.scale = Vector2(1.0, 1.0)
		pulse_time = 0.0


func _on_ammo_changed(new_count: int) -> void:
	ammo_text.text = "Ammo: %d" % new_count

	# Calculate percentage to determine color
	var ammo_percent: float = _get_ammo_percent(new_count)
	is_low = ammo_percent <= 0.3

	# Update color based on ammo level
	var target_color: Color = UITheme.get_ammo_color(ammo_percent)
	if ammo_percent <= 0.3:
		# Low ammo warning color
		ammo_text.add_theme_color_override("font_color", UITheme.AMMO_LOW)
	else:
		# Normal color
		ammo_text.add_theme_color_override("font_color", UITheme.AMMO_NORMAL)


func _on_ammo_pickup(amount: int) -> void:
	# Flash green to indicate pickup
	var original_color = ammo_text.get_theme_color("font_color")

	var tween = create_tween()
	tween.tween_property(ammo_text, "modulate", Color(UITheme.ACCENT), 0.2)
	tween.tween_property(ammo_text, "modulate", Color.WHITE, 0.3)


func _get_ammo_percent(current: int) -> float:
	if not inventory:
		return 1.0

	var max_value = inventory.max_ammo
	# If unlimited (0), use starting value as reference
	if max_value <= 0:
		max_value = 60  # Default starting ammo

	return float(current) / float(max_value)
