extends Control
## Loading screen with threaded resource loading and rotating tips
## Shows progress bar and randomized tips while loading scene and syncing with GDRL

# UI References
@onready var progress_bar: ProgressBar = $CenterContainer/VBoxContainer/ProgressBar
@onready var progress_label: Label = $CenterContainer/VBoxContainer/ProgressLabel
@onready var tip_label: Label = $CenterContainer/VBoxContainer/TipLabel
@onready var status_label: Label = $CenterContainer/VBoxContainer/StatusLabel
@onready var loading_label: Label = $CenterContainer/VBoxContainer/LoadingLabel
@onready var center_container: CenterContainer = $CenterContainer

# Loading state
var target_scene_path: String = ""
var loading_status: ResourceLoader.ThreadLoadStatus
var progress: Array = []
var min_display_time: float = 5.0  # Minimum time to show loading screen (allows GDRL handshake and game init)
var elapsed_time: float = 0.0

# Tip rotation
var shuffled_tips: Array[String] = []
var current_tip_index: int = 0
var tip_rotation_time: float = 3.5  # Change tip every 3.5 seconds
var time_since_tip_change: float = 0.0

# Animation state
var pulse_time: float = 0.0


func _ready():
	# Always process even if tree is paused
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Make sure mouse is visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Get target scene from GlobalGameState
	target_scene_path = GlobalGameState.loading_target_scene

	if target_scene_path.is_empty():
		push_error("[LoadingScreen] No target scene set in GlobalGameState!")
		_return_to_menu()
		return

	# Initialize tips
	_initialize_tips()

	# Show first tip immediately
	if shuffled_tips.size() > 0:
		tip_label.text = "Tip: " + shuffled_tips[0]

	# Start entrance animation
	_animate_entrance_safe()

	# Start loading using call_deferred to avoid issues with _ready()
	call_deferred("_start_enhanced_loading")


func _process(delta: float):
	elapsed_time += delta
	time_since_tip_change += delta
	pulse_time = PulseAnimation.update_pulse_time(pulse_time, delta, 2.5)

	# Flashy pulsing animation on main loading label
	_update_pulse_animation()

	# Update loading progress
	if target_scene_path and not target_scene_path.is_empty():
		loading_status = ResourceLoader.load_threaded_get_status(target_scene_path, progress)

		match loading_status:
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				# Update progress bar
				if progress.size() > 0:
					progress_bar.value = progress[0]
					var percent := int(progress[0] * 100)
					progress_label.text = "Loading: %d%%" % percent
					status_label.text = "Preparing game world..."

					# Add glow effect to progress bar as it fills
					_update_progress_bar_glow(progress[0])

			ResourceLoader.THREAD_LOAD_LOADED:
				# Loading complete
				progress_bar.value = 1.0
				progress_label.text = "Loading: 100%"
				status_label.text = "Initializing game systems..."
				_update_progress_bar_glow(1.0)

				# Wait for minimum display time to allow GDRL handshake and game init
				if elapsed_time >= min_display_time:
					# Use call_deferred to finish loading on next frame
					call_deferred("_finish_loading_deferred")
					# Clear target_scene_path so we don't try to finish again
					target_scene_path = ""

			ResourceLoader.THREAD_LOAD_FAILED:
				push_error("[LoadingScreen] Failed to load scene: " + target_scene_path)
				target_scene_path = ""  # Prevent repeated errors
				_return_to_menu()

			ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				push_error("[LoadingScreen] Invalid resource: " + target_scene_path)
				target_scene_path = ""  # Prevent repeated errors
				_return_to_menu()

	# Rotate tips
	if time_since_tip_change >= tip_rotation_time:
		_show_next_tip()
		time_since_tip_change = 0.0


func _start_enhanced_loading():
	"""Start enhanced loading with progress tracking"""
	# Request threaded loading
	var err := ResourceLoader.load_threaded_request(target_scene_path)

	if err != OK:
		push_error("[LoadingScreen] Failed to start loading: " + target_scene_path)
		_return_to_menu()
		return

	# Loading started successfully - _process will handle the rest


func _initialize_tips():
	"""Initialize and shuffle the tips array"""
	shuffled_tips = LoadingTips.TIPS.duplicate()
	shuffled_tips.shuffle()
	current_tip_index = 0


func _show_next_tip():
	"""Display the next tip in rotation"""
	if shuffled_tips.size() == 0:
		return

	# Get current tip
	var tip := shuffled_tips[current_tip_index]
	tip_label.text = "Tip: " + tip

	# Advance to next tip (wrap around)
	current_tip_index = (current_tip_index + 1) % shuffled_tips.size()

	# Optional: Add subtle fade animation for tip change
	_animate_tip_change()


func _animate_tip_change():
	"""Subtle fade animation when changing tips"""
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_SINE)

	# Quick fade to 70% then back to 100%
	tween.tween_property(tip_label, "modulate:a", 0.7, 0.15)
	tween.tween_property(tip_label, "modulate:a", 1.0, 0.15)


func _finish_loading_deferred() -> void:
	"""Deferred finish loading to avoid issues during _process"""
	# Get the loaded scene
	var loaded_scene := ResourceLoader.load_threaded_get(GlobalGameState.loading_target_scene)

	if not loaded_scene:
		push_error("[LoadingScreen] Failed to retrieve loaded scene!")
		_return_to_menu()
		return

	# Clear the target scene from GlobalGameState
	GlobalGameState.loading_target_scene = ""

	# Start fade out animation then transition
	_start_fade_out_transition(loaded_scene)


func _start_fade_out_transition(loaded_scene: PackedScene) -> void:
	"""Start fade out animation and transition when complete"""
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_SINE)

	# Slower fade out (1.5s) to mask game initialization that happens after scene load
	tween.tween_property(self, "modulate:a", 0.0, 1.5)
	tween.tween_property(center_container, "scale", Vector2(1.1, 1.1), 1.5)

	# When tween finishes, change scene
	tween.finished.connect(func(): get_tree().change_scene_to_packed(loaded_scene))


func _animate_entrance_safe() -> void:
	"""Flashy entrance animation - safe version that starts visible"""
	# Start with slightly smaller scale (but stay visible!)
	center_container.scale = Vector2(0.95, 0.95)

	# Zoom in with bounce
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)

	tween.tween_property(center_container, "scale", Vector2(1.0, 1.0), 0.5)


func _update_pulse_animation() -> void:
	"""Continuous pulsing animation on the main loading label"""
	# Smooth sine wave pulse for scale (using raw sine for -1 to 1 range)
	var pulse_scale := 1.0 + sin(pulse_time) * 0.08
	loading_label.scale = Vector2(pulse_scale, pulse_scale)

	# Pulsing glow effect using modulate
	var pulse_brightness := 1.0 + sin(pulse_time) * 0.15
	loading_label.modulate = Color(pulse_brightness, pulse_brightness, pulse_brightness, 1.0)


func _update_progress_bar_glow(progress_value: float) -> void:
	"""Add glowing effect to progress bar as it fills"""
	# Create pulsing glow that intensifies as progress increases
	var glow_intensity := 0.8 + sin(pulse_time * 4.0) * 0.2
	var brightness := 1.0 + (progress_value * 0.3 * glow_intensity)

	# Apply glow to progress bar
	progress_bar.modulate = Color(brightness, brightness, brightness, 1.0)

	# Add color tint based on progress
	if progress_value < 0.33:
		# Early loading - cyan tint
		progress_bar.modulate = Color(brightness * 0.7, brightness * 0.9, brightness * 1.2, 1.0)
	elif progress_value < 0.66:
		# Mid loading - blue-white
		progress_bar.modulate = Color(brightness * 0.85, brightness * 0.95, brightness * 1.15, 1.0)
	else:
		# Nearly complete - bright white with slight green
		progress_bar.modulate = Color(brightness * 1.1, brightness * 1.15, brightness * 1.0, 1.0)


func _return_to_menu():
	"""Return to main menu on error"""
	GlobalGameState.loading_target_scene = ""
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
