extends Control
## Kill Feed System
## Displays recent kills with fade-out, multikill detection, and killstreak tracking

# Individual kill entry
class KillEntry:
	var label: Label
	var timestamp: float
	var lifetime: float = 0.0
	var max_lifetime: float = 4.0
	var is_danger_time: bool = false
	var is_multikill: bool = false

	func _init(lbl: Label, time: float, danger: bool = false, multikill: bool = false):
		label = lbl
		timestamp = time
		is_danger_time = danger
		is_multikill = multikill


# Configuration
const MAX_ENTRIES := 5
const ENTRY_SPACING := 25.0
const MULTIKILL_WINDOW := 2.5  # Seconds between kills to count as multikill
const KILLSTREAK_THRESHOLD := 3  # Kills needed for streak announcement

# Active entries
var active_entries: Array[KillEntry] = []
var entry_container: VBoxContainer

# Kill tracking for streaks and multikills
var kill_count: int = 0
var current_streak: int = 0
var last_kill_time: float = 0.0
var consecutive_kills: int = 0  # Kills within multikill window

# Player reference
var player: Node = null


func _ready() -> void:
	# Create container for kill entries (no background)
	entry_container = VBoxContainer.new()
	entry_container.name = "EntryContainer"
	entry_container.add_theme_constant_override("separation", int(ENTRY_SPACING))
	entry_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	entry_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(entry_container)

	# Position at top-right corner, below RewardGraph
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -470   # 450px wide (increased for larger text)
	offset_right = -20   # 20px from right edge
	offset_top = 280     # Below RewardGraph (which ends at y=270)
	offset_bottom = 520  # 240px height for ~8 entries
	grow_horizontal = GROW_DIRECTION_BEGIN

	# Allow mouse to pass through
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Find player and connect to zombie deaths
	await get_tree().process_frame  # Wait for scene to be ready
	_find_player()
	_connect_to_zombies()

	# Listen for new zombies
	get_tree().node_added.connect(_on_node_added)


func _process(delta: float) -> void:
	# Update and fade out entries
	for i in range(active_entries.size() - 1, -1, -1):
		var entry = active_entries[i]
		entry.lifetime += delta

		# Calculate fade
		var fade_start: float = entry.max_lifetime * 0.6  # Start fading at 60% of lifetime
		if entry.lifetime >= fade_start:
			var fade_progress: float = (entry.lifetime - fade_start) / (entry.max_lifetime - fade_start)
			entry.label.modulate.a = 1.0 - fade_progress

		# Remove when fully faded
		if entry.lifetime >= entry.max_lifetime:
			if is_instance_valid(entry.label):
				entry.label.queue_free()
			active_entries.remove_at(i)


func _find_player() -> void:
	player = get_tree().get_first_node_in_group("players")
	if not player:
		push_warning("KillFeed: Could not find player")


func _connect_to_zombies() -> void:
	# Connect to existing zombies
	var zombies: Array = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if zombie.has_signal("died"):
			if not zombie.died.is_connected(_on_zombie_died):
				zombie.died.connect(_on_zombie_died)


func _on_node_added(node: Node) -> void:
	# Connect to new zombies as they spawn
	if node.is_in_group("zombies") and node.has_signal("died"):
		if not node.died.is_connected(_on_zombie_died):
			node.died.connect(_on_zombie_died)


func _on_zombie_died(killer: Node) -> void:
	# Only track kills by the player
	if not player or killer != player:
		return

	var current_time: float = Time.get_ticks_msec() / 1000.0

	# Check if danger time
	var is_danger_time: bool = _is_danger_time()

	# Multikill detection
	var time_since_last: float = current_time - last_kill_time
	var is_multikill: bool = false

	if time_since_last <= MULTIKILL_WINDOW:
		consecutive_kills += 1
		is_multikill = true
	else:
		consecutive_kills = 1

	last_kill_time = current_time

	# Update streak
	current_streak += 1
	kill_count += 1

	# Add kill entry
	_add_kill_entry(is_danger_time, is_multikill, consecutive_kills, current_streak)


func _add_kill_entry(is_danger_time: bool, is_multikill: bool, multikill_count: int, streak: int) -> void:
	# Remove oldest entry if at max
	if active_entries.size() >= MAX_ENTRIES:
		var oldest = active_entries[0]
		if is_instance_valid(oldest.label):
			oldest.label.queue_free()
		active_entries.remove_at(0)

	# Create label for this kill
	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = false
	label.custom_minimum_size = Vector2(430, 0)  # Match container width minus padding

	# Build kill text
	var kill_text: String = ""

	# Multikill prefix
	if is_multikill and multikill_count >= 2:
		match multikill_count:
			2: kill_text = "DOUBLE KILL! "
			3: kill_text = "TRIPLE KILL! "
			4: kill_text = "MEGA KILL! "
			_: kill_text = "ULTRA KILL! "

	# Main kill message
	kill_text += "+1 Kill"

	# Danger time suffix
	if is_danger_time:
		kill_text += " [%s]" % GlobalGameState.EVENT_NAME

	# Killstreak announcement
	if streak > 0 and streak % KILLSTREAK_THRESHOLD == 0:
		kill_text += " (%d STREAK!)" % streak

	label.text = kill_text

	# Add outline for better visibility without background
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", 4)

	# Styling based on kill type
	if is_multikill and multikill_count >= 2:
		# Multikill - bright accent color
		label.add_theme_color_override("font_color", UITheme.ACCENT)
		label.add_theme_font_size_override("font_size", 24)
	elif is_danger_time:
		# Danger time - danger color
		label.add_theme_color_override("font_color", UITheme.DANGER)
		label.add_theme_font_size_override("font_size", 20)
	else:
		# Normal kill - primary color
		label.add_theme_color_override("font_color", UITheme.PRIMARY)
		label.add_theme_font_size_override("font_size", 20)

	# Add to container
	entry_container.add_child(label)

	# Create entry and track it
	var entry: KillEntry = KillEntry.new(label, last_kill_time, is_danger_time, is_multikill)
	active_entries.append(entry)

	# Entrance animation (scale pop)
	label.scale = Vector2(0.8, 0.8)
	var tween: Tween = create_tween()
	tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _is_danger_time() -> bool:
	return DangerTimeManager.get_is_danger_time()


## Reset streaks (call when player dies)
func reset_streak() -> void:
	current_streak = 0
	consecutive_kills = 0
