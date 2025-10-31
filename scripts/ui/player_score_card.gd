extends PanelContainer
## Reusable player score card component for end-game screen
## Displays player rank, name, score, and key stats

@onready var rank_label: Label = $MarginContainer/MainVBox/HeaderHBox/RankLabel
@onready var player_name_label: Label = $MarginContainer/MainVBox/HeaderHBox/InfoVBox/PlayerNameLabel
@onready var score_label: Label = $MarginContainer/MainVBox/HeaderHBox/InfoVBox/ScoreLabel
@onready var stats_label: Label = $MarginContainer/MainVBox/HeaderHBox/InfoVBox/StatsLabel
@onready var details_button: Button = $MarginContainer/MainVBox/DetailsButton
@onready var details_panel: PanelContainer = $MarginContainer/MainVBox/DetailsPanel
@onready var breakdown_label: Label = $MarginContainer/MainVBox/DetailsPanel/BreakdownMargin/BreakdownLabel

var is_expanded := false
var stored_score_data: Dictionary = {}


func _ready() -> void:
	# Hide details panel by default
	details_panel.visible = false
	details_button.text = "▶ View Details"
	details_button.pressed.connect(_on_details_button_pressed)


func set_player_data(rank: int, player_name: String, score_data: Dictionary) -> void:
	"""Set all player data for this card"""
	# Store score data for details panel
	stored_score_data = score_data

	# Set rank
	rank_label.text = "%d." % rank

	# Set name
	player_name_label.text = player_name

	# Set score
	var total_score: float = score_data.get("total", 0.0)
	score_label.text = "Score: %s pts" % _format_number(total_score)

	# Set stats summary
	var metrics: Dictionary = score_data.get("metrics", {})
	var kills: int = metrics.get("kills", 0)
	var distance: float = metrics.get("distance_traveled", 0.0)
	var time_alive: float = metrics.get("time_alive", 0.0)

	stats_label.text = "Kills: %d | Distance: %.0fm | Time: %s" % [
		kills,
		distance,
		_format_time(time_alive)
	]

	# Color-code rank
	if rank == 1:
		rank_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))  # Gold
	elif rank == 2:
		rank_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))  # Silver
	elif rank == 3:
		rank_label.add_theme_color_override("font_color", Color(0.8, 0.5, 0.2))  # Bronze


func _on_details_button_pressed() -> void:
	"""Toggle the details panel visibility"""
	is_expanded = not is_expanded
	details_panel.visible = is_expanded

	# Update button text
	if is_expanded:
		details_button.text = "▼ Hide Details"
		# Populate breakdown on first expand
		breakdown_label.text = _format_score_breakdown(stored_score_data)
	else:
		details_button.text = "▶ View Details"


func _format_score_breakdown(score_data: Dictionary) -> String:
	"""Format the detailed score breakdown"""
	var text := ""
	var metrics: Dictionary = score_data.get("metrics", {})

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

	text += "SCORE BREAKDOWN:\n"
	text += "  Combat: %s pts\n" % _format_number(score_data.get("combat", 0.0))
	text += "  Builder: %s pts\n" % _format_number(score_data.get("builder", 0.0))
	text += "  Explorer: %s pts\n" % _format_number(score_data.get("explorer", 0.0))
	text += "  Engagement: %s pts\n" % _format_number(score_data.get("engagement", 0.0))
	text += "  Survival Multiplier: ×%.2f\n" % score_data.get("survival_mult", 1.0)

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
