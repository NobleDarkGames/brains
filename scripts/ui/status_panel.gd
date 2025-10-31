extends Control
## Status Panel - Displays lives, score, kills, and Danger Time status
## Positioned at top-left corner for quick glance information

@onready var lives_label: Label = $VBoxContainer/LivesLabel
@onready var score_label: Label = $VBoxContainer/ScoreLabel
@onready var kills_label: Label = $VBoxContainer/KillsLabel
@onready var danger_time_label: Label = $VBoxContainer/DangerTimeLabel

var player: Node = null
var score_tracker: Node = null
var session_manager: Node = null
var player_id: int = 0

# Danger Time state
var is_danger_time: bool = false
var danger_time_remaining: float = 0.0
var pulse_time: float = 0.0


func _ready() -> void:
	# Add subtle background panel
	var bg: ColorRect = ColorRect.new()
	bg.name = "Background"
	bg.color = Color(0.0, 0.0, 0.0, 0.5)  # Semi-transparent black
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)  # Put background behind everything

	# Position at top-left corner
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = 20
	offset_top = 20
	offset_right = 220  # 200px wide
	offset_bottom = 140  # ~120px height
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Find player and components
	await get_tree().process_frame
	_find_player()
	_connect_to_managers()

	# Initialize display
	_update_display()


func _process(delta: float) -> void:
	# Update danger time countdown
	if is_danger_time:
		danger_time_remaining = DangerTimeManager.get_time_remaining()
		pulse_time = PulseAnimation.update_pulse_time(pulse_time, delta, 3.0)
		_update_danger_time_display()

	# Update other stats periodically (every frame is fine, they change rarely)
	_update_display()


func _find_player() -> void:
	# Navigate up from HUD -> Player
	# StatusPanel is child of HUD, HUD is child of Player
	var hud: Node = get_parent()
	if hud:
		player = hud.get_parent()
		if not player:
			push_warning("StatusPanel: HUD has no parent")

	# Fallback to group search
	if not player:
		player = get_tree().get_first_node_in_group("players")

	if not player:
		push_warning("StatusPanel: Could not find player")
		return

	# Use the player's score_tracker property (set by GameSessionManager)
	# This is the correct tracker that records kills, not the empty one from the scene
	if "score_tracker" in player:
		score_tracker = player.score_tracker
	else:
		# Fallback to node search (shouldn't happen in normal gameplay)
		score_tracker = player.get_node_or_null("ScoreTracker")

	# Get player ID if available
	if "player_id" in player:
		player_id = player.player_id


func _connect_to_managers() -> void:
	# Connect to DangerTimeManager
	DangerTimeManager.danger_time_started.connect(_on_danger_time_started)
	DangerTimeManager.danger_time_ended.connect(_on_danger_time_ended)

	# Find GameSessionManager
	var session_managers: Array = get_tree().get_nodes_in_group("session_manager")
	if session_managers.size() > 0:
		session_manager = session_managers[0]
		session_manager.player_life_lost.connect(_on_player_life_lost)


func _update_display() -> void:
	# Retry finding score tracker if not found yet
	if not score_tracker and player and "score_tracker" in player:
		score_tracker = player.score_tracker

	# Update lives
	var lives: int = _get_lives()
	if lives > 0:
		lives_label.text = "Lives: %d" % lives
		lives_label.add_theme_color_override("font_color", UITheme.PRIMARY)
	else:
		lives_label.text = "Lives: 0"
		lives_label.add_theme_color_override("font_color", UITheme.DANGER)

	# Update score and kills from score tracker
	var score: float = 0.0
	var kills: int = 0

	if score_tracker and score_tracker.has_method("calculate_score"):
		var score_data: Dictionary = score_tracker.calculate_score()

		# Get score from total
		if "total" in score_data:
			score = score_data.total

		# Get kills from metrics
		if "metrics" in score_data:
			var metrics: Dictionary = score_data.metrics
			if "kills" in metrics:
				kills = metrics.kills

	# Display score
	score_label.text = "Score: %.0f" % score
	score_label.add_theme_color_override("font_color", UITheme.ACCENT)

	# Display kills
	kills_label.text = "Kills: %d" % kills
	kills_label.add_theme_color_override("font_color", UITheme.BUILDING)


func _update_danger_time_display() -> void:
	if not is_danger_time:
		danger_time_label.visible = false
		return

	danger_time_label.visible = true

	# Format time as MM:SS
	var minutes: int = int(danger_time_remaining / 60.0)
	var seconds: int = int(danger_time_remaining) % 60
	var time_str: String = "%02d:%02d" % [minutes, seconds]

	danger_time_label.text = "%s: %s" % [GlobalGameState.EVENT_NAME, time_str]

	# Pulse the danger time text
	var pulse_value: float = PulseAnimation.get_pulse_value(pulse_time)
	var scale_factor: float = 1.0 + (pulse_value * 0.1)  # 1.0 to 1.1
	danger_time_label.scale = Vector2(scale_factor, scale_factor)

	# Color based on urgency
	if danger_time_remaining < 10.0:
		danger_time_label.add_theme_color_override("font_color", UITheme.DANGER)
	else:
		danger_time_label.add_theme_color_override("font_color", UITheme.HEALTH_MID)


func _get_lives() -> int:
	if session_manager and "player_lives" in session_manager:
		if player_id in session_manager.player_lives:
			return session_manager.player_lives[player_id]
	return 0




func _on_danger_time_started() -> void:
	is_danger_time = true
	danger_time_remaining = DangerTimeManager.get_time_remaining()
	pulse_time = 0.0


func _on_danger_time_ended() -> void:
	is_danger_time = false
	danger_time_label.visible = false
	danger_time_label.scale = Vector2(1.0, 1.0)


func _on_player_life_lost(pid: int, lives_remaining: int) -> void:
	# Only update if this is our player
	if pid == player_id:
		# Flash the lives label red
		var tween: Tween = create_tween()
		tween.tween_property(lives_label, "modulate", Color(UITheme.DANGER), 0.1)
		tween.tween_property(lives_label, "modulate", Color.WHITE, 0.3)
