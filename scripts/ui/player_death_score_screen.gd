extends CanvasLayer
## Death score screen shown when player runs out of lives
## Displays final score and allows transition to spectate mode

signal spectate_requested

@onready var final_score_label: Label = $Panel/VBoxContainer/FinalScoreLabel
@onready var score_display: Label = $Panel/VBoxContainer/ScrollContainer/ScoreDisplay
@onready var scroll_container: ScrollContainer = $Panel/VBoxContainer/ScrollContainer


func _ready():
	# Always process even if tree is paused by Sync node
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Ensure this CanvasLayer renders on top of everything
	layer = 1000

	# Ensure all UI elements can receive input when paused
	_set_all_children_process_mode(self, Node.PROCESS_MODE_ALWAYS)

	hide()


func show_death_screen(score_data: Dictionary) -> void:
	"""Display the death screen with score data"""
	# Update final score
	var total_score: float = score_data.get("total", 0.0)
	final_score_label.text = "Final Score: %s pts" % _format_number(total_score)

	# Update detailed breakdown
	var breakdown_text := _format_score_breakdown(score_data)
	score_display.text = breakdown_text

	# Reset scroll position
	scroll_container.scroll_vertical = 0

	# Show the screen
	show()

	# Release mouse for UI interaction
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_view_details_pressed() -> void:
	"""Scroll to top to view all details (in case user scrolled)"""
	scroll_container.scroll_vertical = 0


func _on_spectate_pressed() -> void:
	"""Remove screen and emit signal to start spectating"""
	hide()
	spectate_requested.emit()
	# Remove from tree after signal emission to avoid interfering with mouse capture
	queue_free()


func _format_score_breakdown(score_data: Dictionary) -> String:
	"""Format the full score breakdown for display"""
	var text := ""

	# Get metrics
	var metrics: Dictionary = score_data.get("metrics", {})

	text += "=== PERFORMANCE METRICS ===\n\n"
	text += "COMBAT:\n"
	text += "  Kills: %d (%d during Danger Time)\n" % [
		metrics.get("kills", 0),
		metrics.get("danger_kills", 0)
	]
	text += "  Damage Dealt: %.1f\n" % metrics.get("damage_dealt", 0.0)
	text += "  Damage Taken: %.1f\n\n" % metrics.get("damage_taken", 0.0)

	text += "BUILDING:\n"
	text += "  Blocks Placed: %d\n" % metrics.get("blocks_placed", 0)
	text += "  Blocks Destroyed: %d\n\n" % metrics.get("blocks_destroyed", 0)

	text += "EXPLORATION:\n"
	text += "  Distance Traveled: %.1fm\n" % metrics.get("distance_traveled", 0.0)
	text += "  Unique Areas Visited: %d\n\n" % metrics.get("unique_areas", 0)

	text += "SURVIVAL:\n"
	text += "  Time Alive: %s\n" % _format_time(metrics.get("time_alive", 0.0))
	text += "  Deaths: %d\n\n" % metrics.get("deaths", 0)

	text += "=== SCORE BREAKDOWN ===\n\n"
	text += "Combat Score: %s pts\n" % _format_number(score_data.get("combat", 0.0))
	text += "Builder Score: %s pts\n" % _format_number(score_data.get("builder", 0.0))
	text += "Explorer Score: %s pts\n" % _format_number(score_data.get("explorer", 0.0))
	text += "Engagement Score: %s pts\n\n" % _format_number(score_data.get("engagement", 0.0))

	text += "Survival Bonus: ×%.2f\n\n" % score_data.get("survival_mult", 1.0)

	text += "TOTAL SCORE: %s pts" % _format_number(score_data.get("total", 0.0))

	return text


func _format_time(seconds: float) -> String:
	"""Format time in MM:SS format"""
	var mins: int = int(seconds / 60.0)
	var secs: int = int(seconds) % 60
	return "%02d:%02d" % [mins, secs]


func _format_number(value: float) -> String:
	"""Format number with comma separators"""
	var num_str := str(int(value))
	var result := ""
	var count := 0

	for i in range(num_str.length() - 1, -1, -1):
		if count == 3:
			result = "," + result
			count = 0
		result = num_str[i] + result
		count += 1

	return result


func _set_all_children_process_mode(node: Node, mode: ProcessMode) -> void:
	"""Recursively set process mode for all children to allow input when paused"""
	for child in node.get_children():
		child.process_mode = mode
		_set_all_children_process_mode(child, mode)
