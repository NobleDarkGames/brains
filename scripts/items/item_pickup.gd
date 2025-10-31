extends Area3D
## Collectible item that players can pick up
## Handles visual effects, rotation, and auto-collection

class_name ItemPickup

const PICKUP_RADIUS = 2.0
const FLOAT_SPEED = 1.0
const FLOAT_HEIGHT = 0.3
const ROTATION_SPEED = 2.0

## Type of item ("blocks", "ammo", "weapon", etc.)
var item_type: String = "blocks"

## Amount of items (e.g., 3 blocks)
var amount: int = 1

## Additional data (e.g., weapon name for weapon drops)
var item_data = null

var time_alive: float = 0.0
var initial_y: float = 0.0


func _ready() -> void:
	initial_y = global_position.y

	# Set up collision detection
	body_entered.connect(_on_body_entered)

	# Add to items group for easy detection
	add_to_group("items")


func setup(type: String, amt: int, data = null) -> void:
	"""Configure the pickup with item details"""
	item_type = type
	amount = amt
	item_data = data


func _process(delta: float) -> void:
	time_alive += delta

	# Floating animation
	var float_offset = sin(time_alive * FLOAT_SPEED * PI) * FLOAT_HEIGHT
	global_position.y = initial_y + float_offset

	# Rotation animation
	rotate_y(ROTATION_SPEED * delta)


func _on_body_entered(body: Node3D) -> void:
	"""Called when something enters the pickup area"""
	if not body.is_in_group("players"):
		return

	# Find player's inventory
	var inventory = body.get_node_or_null("PlayerInventory")
	if not inventory:
		push_warning("ItemPickup: Player has no inventory!")
		return

	# Play pickup sound via AudioManager
	if AudioManager:
		# Create a one-shot audio player at the pickup location
		var audio_player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		audio_player.bus = "SFX"
		audio_player.max_distance = 15.0
		get_tree().root.add_child(audio_player)
		audio_player.global_position = global_position

		# Load and play pickup sound
		var pickup_sound_path: String = "res://audio/sfx/items/pickup.ogg"
		if ResourceLoader.exists(pickup_sound_path):
			audio_player.stream = load(pickup_sound_path)
			audio_player.play()
			# Clean up audio player after sound finishes
			audio_player.finished.connect(audio_player.queue_free)
		else:
			audio_player.queue_free()

	# Add items to inventory based on type
	match item_type:
		"blocks":
			inventory.add_blocks(amount)
		"ammo":
			inventory.add_ammo(amount)
		_:
			push_warning("ItemPickup: Unknown item type: %s" % item_type)

	# Clean up the pickup
	queue_free()
