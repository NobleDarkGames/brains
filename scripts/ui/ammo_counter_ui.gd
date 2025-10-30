extends Control
## UI element that displays the player's current ammo count

@onready var ammo_text: Label = $AmmoText

var inventory: PlayerInventory = null


func _ready() -> void:
	# Find the player's inventory
	var player = get_tree().get_first_node_in_group("players")
	if player:
		inventory = player.get_node_or_null("PlayerInventory")
		if inventory:
			inventory.ammo_changed.connect(_on_ammo_changed)
			# Initialize display with current count
			_on_ammo_changed(inventory.get_ammo_count())
		else:
			push_error("AmmoCounterUI: Could not find PlayerInventory")
	else:
		push_error("AmmoCounterUI: Could not find player")


func _on_ammo_changed(new_count: int) -> void:
	ammo_text.text = "Ammo: %d" % new_count

	# Flash the text briefly to draw attention
	var tween = create_tween()
	tween.tween_property(ammo_text, "modulate:a", 0.5, 0.1)
	tween.tween_property(ammo_text, "modulate:a", 1.0, 0.1)
