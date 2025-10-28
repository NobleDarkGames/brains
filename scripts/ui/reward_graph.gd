extends Control
## Real-time reward tracking graph for RL training
## Displays mean rewards per episode over time

class_name RewardGraph

@export var max_data_points := 100  # Maximum number of points to display
@export var reward_color := Color(0.2, 0.8, 0.3, 1)  # Green for rewards
@export var survival_color := Color(0.3, 0.6, 0.9, 1)  # Blue for survival time
@export var grid_color := Color(0.3, 0.3, 0.3, 0.4)
@export var background_color := Color(0.05, 0.05, 0.08, 0.9)
@export var text_color := Color(0.9, 0.9, 0.9, 1)
@export var line_width := 2.0

# Data tracking
var reward_data: Array[float] = []
var survival_data: Array[float] = []
var episode_count := 0
var min_reward := 0.0
var max_reward := 0.0
var min_survival := 0.0
var max_survival := 10.0  # Start with 10 second range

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


## Add new metrics data point (reward + survival time)
func add_metrics(reward: float, survival: float, sample: int) -> void:
	print("[RewardGraph] Adding metrics: Sample ", sample, " Reward: %.2f Survival: %.1fs" % [reward, survival])
	reward_data.append(reward)
	survival_data.append(survival)
	episode_count = sample

	# Limit data points
	if reward_data.size() > max_data_points:
		reward_data.pop_front()
	if survival_data.size() > max_data_points:
		survival_data.pop_front()

	# Update reward min/max for auto-scaling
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

	# Update survival min/max for auto-scaling
	if survival_data.size() > 0:
		min_survival = survival_data.min()
		max_survival = survival_data.max()

		# Add some padding
		var survival_padding := (max_survival - min_survival) * 0.1
		min_survival -= survival_padding
		max_survival += survival_padding

		# Ensure minimum range
		if abs(max_survival - min_survival) < 1.0:
			min_survival = max(0.0, min_survival - 2.0)
			max_survival += 2.0

	queue_redraw()


## Clear all data
func clear_data() -> void:
	reward_data.clear()
	survival_data.clear()
	episode_count = 0
	min_reward = -1.0
	max_reward = 1.0
	min_survival = 0.0
	max_survival = 10.0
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


## Draw reward and survival data as dual-line graph
func _draw_data() -> void:
	# Draw reward line (left Y-axis, green)
	if reward_data.size() >= 2:
		var reward_points: PackedVector2Array = []

		for i in range(reward_data.size()):
			var x := graph_rect.position.x + (graph_rect.size.x * i / float(max_data_points - 1))

			# Normalize reward to graph height using reward scale
			var normalized := (reward_data[i] - min_reward) / (max_reward - min_reward)
			var y := graph_rect.end.y - (graph_rect.size.y * normalized)

			reward_points.append(Vector2(x, y))

		# Draw lines connecting points
		for i in range(reward_points.size() - 1):
			draw_line(reward_points[i], reward_points[i + 1], reward_color, line_width)

		# Draw points
		for point in reward_points:
			draw_circle(point, line_width + 1.0, reward_color)

	# Draw survival time line (right Y-axis, blue)
	if survival_data.size() >= 2:
		var survival_points: PackedVector2Array = []

		for i in range(survival_data.size()):
			var x := graph_rect.position.x + (graph_rect.size.x * i / float(max_data_points - 1))

			# Normalize survival time to graph height using survival scale
			var normalized := (survival_data[i] - min_survival) / (max_survival - min_survival)
			var y := graph_rect.end.y - (graph_rect.size.y * normalized)

			survival_points.append(Vector2(x, y))

		# Draw lines connecting points
		for i in range(survival_points.size() - 1):
			draw_line(survival_points[i], survival_points[i + 1], survival_color, line_width)

		# Draw points
		for point in survival_points:
			draw_circle(point, line_width + 1.0, survival_color)


## Draw axis labels
func _draw_labels() -> void:
	# Title
	var title := "Training Metrics (10s samples)"
	var title_pos := Vector2(graph_rect.position.x, 20)
	draw_string(ThemeDB.fallback_font, title_pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, text_color)

	# Legend showing colors
	var legend_x := graph_rect.end.x - 200
	var legend_y := 20
	# Reward legend (green)
	draw_circle(Vector2(legend_x, legend_y), 4, reward_color)
	draw_string(ThemeDB.fallback_font, Vector2(legend_x + 10, legend_y + 5), "Reward", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, text_color)
	# Survival legend (blue)
	draw_circle(Vector2(legend_x + 80, legend_y), 4, survival_color)
	draw_string(ThemeDB.fallback_font, Vector2(legend_x + 90, legend_y + 5), "Survival (s)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, text_color)

	# Left Y-axis labels (rewards in green)
	for i in range(5):
		var reward_value := min_reward + (max_reward - min_reward) * (i / 4.0)
		var label := "%.1f" % reward_value
		var y := graph_rect.end.y - (graph_rect.size.y * i / 4.0)
		draw_string(ThemeDB.fallback_font, Vector2(5, y + 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, reward_color)

	# Right Y-axis labels (survival time in blue)
	if survival_data.size() > 0:
		for i in range(5):
			var survival_value := min_survival + (max_survival - min_survival) * (i / 4.0)
			var label := "%.1fs" % survival_value
			var y := graph_rect.end.y - (graph_rect.size.y * i / 4.0)
			var size := get_size()
			draw_string(ThemeDB.fallback_font, Vector2(size.x - 45, y + 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, survival_color)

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
