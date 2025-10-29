extends PanelContainer
## Reusable player score card component for end-game screen
## Displays player rank, name, score, and key stats

@onready var rank_label: Label = $MarginContainer/HBoxContainer/RankLabel
@onready var player_name_label: Label = $MarginContainer/HBoxContainer/VBoxContainer/PlayerNameLabel
@onready var score_label: Label = $MarginContainer/HBoxContainer/VBoxContainer/ScoreLabel
@onready var stats_label: Label = $MarginContainer/HBoxContainer/VBoxContainer/StatsLabel


func set_player_data(rank: int, player_name: String, score_data: Dictionary) -> void:
	"""Set all player data for this card"""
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
