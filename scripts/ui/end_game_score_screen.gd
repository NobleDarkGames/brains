extends CanvasLayer
## End game score screen showing all players' final rankings
## Displayed when session timer expires or manual quit

# Preload the player score card scene
const PlayerScoreCard = preload("res://scenes/ui/player_score_card.tscn")

@onready var duration_label: Label = $Panel/VBoxContainer/DurationLabel
@onready var cards_container: VBoxContainer = $Panel/VBoxContainer/ScrollContainer/PlayerCardsContainer
@onready var scroll_container: ScrollContainer = $Panel/VBoxContainer/ScrollContainer


func _ready():
	# CRITICAL: Always process even if tree is paused by Sync node
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Ensure this CanvasLayer renders on top of everything
	layer = 1000

	# Ensure all UI elements can receive input when paused
	_set_all_children_process_mode(self, Node.PROCESS_MODE_ALWAYS)

	hide()


func show_end_screen(session_duration: float, max_duration: float, results: Array) -> void:
	"""
	Display the end game screen with all player results
	results is an Array of Dictionaries with keys: player_id, player_name, score, score_breakdown
	"""
	# Update duration
	duration_label.text = "Session Duration: %s / %s" % [
		_format_time(session_duration),
		_format_time(max_duration)
	]

	# Clear existing cards
	for child in cards_container.get_children():
		child.queue_free()

	# Create a card for each player (results should already be sorted by score)
	for i in range(results.size()):
		var result: Dictionary = results[i]
		var card := PlayerScoreCard.instantiate()

		# CRITICAL: Set process mode for dynamically created card
		card.process_mode = Node.PROCESS_MODE_ALWAYS
		_set_all_children_process_mode(card, Node.PROCESS_MODE_ALWAYS)

		cards_container.add_child(card)

		# Set card data (rank is 1-indexed)
		card.set_player_data(
			i + 1,
			result.get("player_name", "Unknown Player"),
			result.get("score_breakdown", {})
		)

	# Reset scroll position
	scroll_container.scroll_vertical = 0

	# Show the screen
	show()

	# Release mouse for UI interaction
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_return_to_menu_pressed() -> void:
	"""Return to main menu"""
	# Ensure tree is unpaused before scene change
	get_tree().paused = false

	# Scene change will handle cleanup, but queue_free to be explicit
	queue_free()

	# Use deferred call to ensure cleanup completes
	get_tree().call_deferred("change_scene_to_file", "res://scenes/ui/main_menu.tscn")


func _on_play_again_pressed() -> void:
	"""Reload the current game scene to play again"""
	# Ensure tree is unpaused before scene reload
	get_tree().paused = false

	# Remove this UI before reload to ensure clean state
	queue_free()

	# Use deferred call to ensure cleanup completes
	get_tree().call_deferred("reload_current_scene")


func _format_time(seconds: float) -> String:
	"""Format time in MM:SS format"""
	var mins: int = int(seconds / 60.0)
	var secs: int = int(seconds) % 60
	return "%02d:%02d" % [mins, secs]


func _set_all_children_process_mode(node: Node, mode: ProcessMode) -> void:
	"""Recursively set process mode for all children to allow input when paused"""
	for child in node.get_children():
		child.process_mode = mode
		_set_all_children_process_mode(child, mode)
