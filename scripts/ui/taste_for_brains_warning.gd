extends CanvasLayer
## Dramatic warning displayed when zombies first taste success
## Shows once per session when any zombie successfully hits a player

# UI Elements
var background: ColorRect
var title_label: Label
var subtitle_label: Label
var container: Control
var audio_player: AudioStreamPlayer

# Animation properties
const FADE_IN_TIME := 0.3
const HOLD_TIME := 2.5
const FADE_OUT_TIME := 0.7
const TOTAL_DURATION := FADE_IN_TIME + HOLD_TIME + FADE_OUT_TIME


func _ready():
	# Set layer to render on top of everything except pause menu
	layer = 150

	# Build the warning UI
	_build_ui()

	# Start hidden
	visible = false


func _build_ui():
	"""Construct the warning UI elements programmatically"""
	# Main container for centering
	container = Control.new()
	container.name = "Container"
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)

	# Semi-transparent black background
	background = ColorRect.new()
	background.name = "Background"
	background.color = Color(0, 0, 0, 0.2)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(background)

	# Center VBoxContainer for text
	var vbox := VBoxContainer.new()
	vbox.name = "TextContainer"
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.position = Vector2(-300, -100)  # Rough center offset
	vbox.custom_minimum_size = Vector2(600, 200)
	vbox.add_theme_constant_override("separation", 20)
	container.add_child(vbox)

	# Title label: "TASTE FOR BRAINS"
	title_label = Label.new()
	title_label.name = "TitleLabel"
	title_label.text = "TASTE FOR BRAINS"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override("font_color", UITheme.DANGER)
	title_label.add_theme_font_size_override("font_size", 48)
	# Add shadow for better visibility
	title_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	title_label.add_theme_constant_override("shadow_offset_x", 3)
	title_label.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(title_label)

	# Subtitle label
	subtitle_label = Label.new()
	subtitle_label.name = "SubtitleLabel"
	subtitle_label.text = "The zombies are about to get more aggressive"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_color_override("font_color", Color.WHITE)
	subtitle_label.add_theme_font_size_override("font_size", 20)
	# Add shadow
	subtitle_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	subtitle_label.add_theme_constant_override("shadow_offset_x", 2)
	subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	vbox.add_child(subtitle_label)

	# Audio player for sound effect
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "AudioPlayer"
	audio_player.bus = "SFX"  # Assumes SFX audio bus exists
	add_child(audio_player)

	# Try to load sound effect (will fail gracefully if not present)
	_load_audio()


func _load_audio():
	"""Load the taste for brains sound effect"""
	var sound_path := "res://audio/sfx/taste_for_brains.ogg"
	if ResourceLoader.exists(sound_path):
		var audio_stream := load(sound_path)
		audio_player.stream = audio_stream
	else:
		push_warning("[TasteForBrainsWarning] Sound file not found: " + sound_path)


func show_warning():
	"""Display the warning with dramatic animations"""
	if visible:
		# Already showing, don't show again
		return

	# Make visible
	visible = true

	# Play sound effect
	if audio_player and audio_player.stream:
		audio_player.play()

	# Start animations
	_animate_entrance()

	# Auto-hide after total duration
	await get_tree().create_timer(TOTAL_DURATION).timeout
	_animate_exit()


func _animate_entrance():
	"""Dramatic entrance animation with scale pop and fade"""
	# Start with scaled down and transparent
	container.modulate = Color(1, 1, 1, 0)
	container.scale = Vector2(0.5, 0.5)
	container.pivot_offset = get_viewport().get_visible_rect().size / 2.0

	# Create entrance tween
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)

	# Fade in
	tween.tween_property(container, "modulate:a", 1.0, FADE_IN_TIME)

	# Scale pop: grow to 1.1, then settle to 1.0
	tween.tween_property(container, "scale", Vector2(1.1, 1.1), FADE_IN_TIME * 0.6)
	tween.chain().tween_property(container, "scale", Vector2(1.0, 1.0), FADE_IN_TIME * 0.4)

	# Add slight screen shake effect (pulse the title)
	tween.tween_property(title_label, "position:y", title_label.position.y - 10, FADE_IN_TIME * 0.5)
	tween.chain().tween_property(title_label, "position:y", title_label.position.y, FADE_IN_TIME * 0.5)


func _animate_exit():
	"""Fade out animation"""
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN)

	# Fade out
	tween.tween_property(container, "modulate:a", 0.0, FADE_OUT_TIME)

	# Slight scale down
	tween.tween_property(container, "scale", Vector2(0.95, 0.95), FADE_OUT_TIME)

	# Wait for animation to complete, then hide
	await tween.finished
	visible = false

	# Reset properties for next time (if ever needed)
	container.modulate = Color.WHITE
	container.scale = Vector2.ONE
