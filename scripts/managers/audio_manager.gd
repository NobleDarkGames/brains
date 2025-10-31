extends Node
## Global Audio Manager - Handles UI sounds and background music
## Autoload singleton accessible via AudioManager.method_name()

## Audio paths for easy reference and missing file warnings
const SOUND_PATHS := {
	"ui_click": "res://audio/sfx/ui/button_click.ogg",
	"ui_hover": "res://audio/sfx/ui/button_hover.ogg",
	"ui_notification": "res://audio/sfx/ui/notification.ogg",
	"music_menu": "res://audio/music/Denys Kyshchuk-Halloween-FreeMusicArchive.ogg",
	"music_ambient": "res://audio/music/gameplay_ambient.ogg",
	"music_danger": "res://audio/music/danger_time_intense.ogg",
}

## Audio buses
const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_UI := "UI"

## Audio players
var ui_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var music_player_secondary: AudioStreamPlayer  # For crossfading

## Loaded audio streams (cache)
var loaded_streams: Dictionary = {}

## Current music state
var current_music: String = ""
var is_crossfading: bool = false


func _ready() -> void:
	# Create audio bus structure if it doesn't exist
	_setup_audio_buses()

	# Create UI audio player
	ui_player = AudioStreamPlayer.new()
	ui_player.name = "UIPlayer"
	ui_player.bus = BUS_UI
	add_child(ui_player)

	# Create music players
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.bus = BUS_MUSIC
	add_child(music_player)

	music_player_secondary = AudioStreamPlayer.new()
	music_player_secondary.name = "MusicPlayerSecondary"
	music_player_secondary.bus = BUS_MUSIC
	add_child(music_player_secondary)

	# Preload audio files (fail gracefully)
	_preload_audio_files()

	# Set default music volume to 80%
	set_bus_volume(BUS_MUSIC, 0.8)


func _setup_audio_buses() -> void:
	"""Ensure audio bus structure exists"""
	var master_idx: int = AudioServer.get_bus_index(BUS_MASTER)

	# Create Music bus if doesn't exist
	if AudioServer.get_bus_index(BUS_MUSIC) == -1:
		AudioServer.add_bus()
		var music_idx: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(music_idx, BUS_MUSIC)
		AudioServer.set_bus_send(music_idx, BUS_MASTER)

	# Create SFX bus if doesn't exist
	if AudioServer.get_bus_index(BUS_SFX) == -1:
		AudioServer.add_bus()
		var sfx_idx: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(sfx_idx, BUS_SFX)
		AudioServer.set_bus_send(sfx_idx, BUS_MASTER)

	# Create UI bus if doesn't exist
	if AudioServer.get_bus_index(BUS_UI) == -1:
		AudioServer.add_bus()
		var ui_idx: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(ui_idx, BUS_UI)
		AudioServer.set_bus_send(ui_idx, BUS_MASTER)


func _preload_audio_files() -> void:
	"""Preload all audio files, warn if missing"""
	for sound_name in SOUND_PATHS:
		var path: String = SOUND_PATHS[sound_name]
		if ResourceLoader.exists(path):
			loaded_streams[sound_name] = load(path)
		else:
			push_warning("AudioManager: Sound file not found: %s at %s" % [sound_name, path])


## Play UI sound effect (button click, hover, etc.)
func play_ui_sound(sound_name: String) -> void:
	if sound_name not in loaded_streams:
		return

	ui_player.stream = loaded_streams[sound_name]
	ui_player.play()


## Play button click sound
func play_button_click() -> void:
	play_ui_sound("ui_click")


## Play button hover sound
func play_button_hover() -> void:
	play_ui_sound("ui_hover")


## Play notification sound
func play_notification() -> void:
	play_ui_sound("ui_notification")


## Play background music (with optional crossfade)
func play_music(music_name: String, crossfade_duration: float = 1.0) -> void:
	# Check if already playing this music
	if current_music == music_name and music_player.playing:
		return

	# Check if music exists
	if music_name not in loaded_streams:
		push_warning("AudioManager: Music not found: %s" % music_name)
		return

	var new_stream: AudioStream = loaded_streams[music_name]

	# If no music playing, just start
	if not music_player.playing:
		music_player.stream = new_stream
		music_player.play()
		current_music = music_name
		return

	# Crossfade to new music
	if crossfade_duration > 0:
		_crossfade_to(new_stream, music_name, crossfade_duration)
	else:
		# Instant switch
		music_player.stream = new_stream
		music_player.play()
		current_music = music_name


## Crossfade between two music tracks
func _crossfade_to(new_stream: AudioStream, music_name: String, duration: float) -> void:
	if is_crossfading:
		return  # Already crossfading

	is_crossfading = true

	# Setup secondary player with new music
	music_player_secondary.stream = new_stream
	music_player_secondary.volume_db = -80  # Start silent
	music_player_secondary.play()

	# Fade out primary, fade in secondary
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(music_player, "volume_db", -80, duration)
	tween.tween_property(music_player_secondary, "volume_db", 0, duration)

	# When done, swap players
	tween.tween_callback(_complete_crossfade.bind(music_name))


func _complete_crossfade(music_name: String) -> void:
	"""Swap music players after crossfade"""
	# Stop old music
	music_player.stop()
	music_player.volume_db = 0

	# Swap players
	var temp: AudioStreamPlayer = music_player
	music_player = music_player_secondary
	music_player_secondary = temp

	current_music = music_name
	is_crossfading = false


## Stop music (with optional fade out)
func stop_music(fade_duration: float = 1.0) -> void:
	if not music_player.playing:
		return

	if fade_duration > 0:
		var tween: Tween = create_tween()
		tween.tween_property(music_player, "volume_db", -80, fade_duration)
		tween.tween_callback(func():
			music_player.stop()
			music_player.volume_db = 0
			current_music = ""
		)
	else:
		music_player.stop()
		current_music = ""


## Set volume for a specific bus (0.0 to 1.0)
func set_bus_volume(bus_name: String, volume: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx == -1:
		push_warning("AudioManager: Bus not found: %s" % bus_name)
		return

	# Convert linear volume (0.0-1.0) to decibels
	var volume_db: float = linear_to_db(volume) if volume > 0 else -80
	AudioServer.set_bus_volume_db(bus_idx, volume_db)


## Get volume for a specific bus (0.0 to 1.0)
func get_bus_volume(bus_name: String) -> float:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx == -1:
		return 0.0

	var volume_db: float = AudioServer.get_bus_volume_db(bus_idx)
	return db_to_linear(volume_db) if volume_db > -79 else 0.0


## Mute/unmute a bus
func set_bus_mute(bus_name: String, muted: bool) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx == -1:
		return

	AudioServer.set_bus_mute(bus_idx, muted)
