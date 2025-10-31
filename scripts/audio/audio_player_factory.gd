extends Node
## Factory class for creating and configuring AudioStreamPlayer3D nodes
## Eliminates duplicate audio setup code across the codebase

class_name AudioPlayerFactory


## Create a configured AudioStreamPlayer3D with the specified properties
## Returns the player even if audio file doesn't exist (with warning)
static func create_3d_player(
	player_name: String,
	audio_path: String,
	bus: String = "SFX",
	max_distance: float = 20.0,
	attenuation_model: int = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.name = player_name
	player.bus = bus
	player.max_distance = max_distance
	player.attenuation_model = attenuation_model

	# Load audio stream if file exists
	if ResourceLoader.exists(audio_path):
		player.stream = load(audio_path)
	else:
		push_warning("[AudioPlayerFactory] Audio file not found: %s" % audio_path)

	return player


## Convenience method: Create player and add it to parent node in one call
static func create_and_add_3d_player(
	parent: Node,
	player_name: String,
	audio_path: String,
	bus: String = "SFX",
	max_distance: float = 20.0,
	attenuation_model: int = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = create_3d_player(
		player_name,
		audio_path,
		bus,
		max_distance,
		attenuation_model
	)
	parent.add_child(player)
	return player
