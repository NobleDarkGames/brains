extends Control
## Real-time reward tracking graph for RL training
## Displays mean rewards per episode over time

class_name RewardGraph

@export var max_data_points := 100  # Maximum number of points to display
@export var graph_color := Color(0.2, 0.8, 0.3, 1)
@export var grid_color := Color(0.3, 0.3, 0.3, 0.4)
@export var background_color := Color(0.05, 0.05, 0.08, 0.9)
@export var text_color := Color(0.9, 0.9, 0.9, 1)
@export var line_width := 2.0

# Data tracking
var reward_data: Array[float] = []
var episode_count := 0
var min_reward := 0.0
var max_reward := 0.0

# Graph settings
var margin := Vector2(50, 30)  # Left/bottom margin for labels
var graph_rect := Rect2()


func _ready() -> void:
	# Initialize with some padding
	min_reward = -1.0
	max_reward = 1.0

	# Redraw when resized
	resized.connect(queue_redraw)


func _draw() -> void:
	# Calculate graph area
	var size := get_size()
	graph_rect = Rect2(margin.x, 10, size.x - margin.x - 10, size.y - margin.y - 10)

	# Draw background
	draw_rect(Rect2(Vector2.ZERO, size), background_color)

	# Draw grid
	_draw_grid()

	# Draw data
	if reward_data.size() > 1:
		_draw_data()

	# Draw labels
	_draw_labels()


## Add new reward data point
func add_reward(reward: float, episode: int) -> void:
	print("[RewardGraph] Adding data point: Sample ", episode, " Reward: ", reward)
	reward_data.append(reward)
	episode_count = episode

	# Limit data points
	if reward_data.size() > max_data_points:
		reward_data.pop_front()

	# Update min/max for auto-scaling
	if reward_data.size() > 0:
		min_reward = reward_data.min()
		max_reward = reward_data.max()

		# Add some padding
		var range_padding := (max_reward - min_reward) * 0.1
		min_reward -= range_padding
		max_reward += range_padding

		# Ensure minimum range
		if abs(max_reward - min_reward) < 0.1:
			min_reward -= 0.5
			max_reward += 0.5

	queue_redraw()


## Clear all data
func clear_data() -> void:
	reward_data.clear()
	episode_count = 0
	min_reward = -1.0
	max_reward = 1.0
	queue_redraw()


## Draw grid lines
func _draw_grid() -> void:
	# Vertical lines
	for i in range(5):
		var x := graph_rect.position.x + (graph_rect.size.x * i / 4.0)
		draw_line(
			Vector2(x, graph_rect.position.y),
			Vector2(x, graph_rect.end.y),
			grid_color,
			1.0
		)

	# Horizontal lines
	for i in range(5):
		var y := graph_rect.position.y + (graph_rect.size.y * i / 4.0)
		draw_line(
			Vector2(graph_rect.position.x, y),
			Vector2(graph_rect.end.x, y),
			grid_color,
			1.0
		)


## Draw reward data as line graph
func _draw_data() -> void:
	if reward_data.size() < 2:
		return

	var points: PackedVector2Array = []

	for i in range(reward_data.size()):
		var x := graph_rect.position.x + (graph_rect.size.x * i / float(max_data_points - 1))

		# Normalize reward to graph height
		var normalized := (reward_data[i] - min_reward) / (max_reward - min_reward)
		var y := graph_rect.end.y - (graph_rect.size.y * normalized)

		points.append(Vector2(x, y))

	# Draw lines connecting points
	for i in range(points.size() - 1):
		draw_line(points[i], points[i + 1], graph_color, line_width)

	# Draw points
	for point in points:
		draw_circle(point, line_width + 1.0, graph_color)


## Draw axis labels
func _draw_labels() -> void:
	# Title
	var title := "Mean Agent Reward (10s samples)"
	var title_pos := Vector2(graph_rect.position.x, 20)
	draw_string(ThemeDB.fallback_font, title_pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, text_color)

	# Y-axis labels (rewards)
	for i in range(5):
		var reward_value := min_reward + (max_reward - min_reward) * (i / 4.0)
		var label := "%.2f" % reward_value
		var y := graph_rect.end.y - (graph_rect.size.y * i / 4.0)
		draw_string(ThemeDB.fallback_font, Vector2(5, y + 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, text_color)

	# X-axis label (sample count)
	var episode_label := "Samples: %d" % episode_count
	var label_pos := Vector2(graph_rect.position.x, graph_rect.end.y + 20)
	draw_string(ThemeDB.fallback_font, label_pos, episode_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, text_color)

	# Data point count
	var count_label := "Points: %d" % reward_data.size()
	var count_pos := Vector2(graph_rect.end.x - 80, graph_rect.end.y + 20)
	draw_string(ThemeDB.fallback_font, count_pos, count_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, text_color)


## Get current mean reward
func get_mean_reward() -> float:
	if reward_data.size() == 0:
		return 0.0

	var sum := 0.0
	for reward in reward_data:
		sum += reward

	return sum / reward_data.size()


## Get current episode count
func get_episode_count() -> int:
	return episode_count
