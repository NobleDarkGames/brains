extends Control
## Loading screen shown while connecting to GDRL training server
## Placeholder for future GDRL handshake verification


func _ready():
	# Always process even if tree is paused
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Make sure mouse is visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Start loading after a brief moment (allows scene to render)
	await get_tree().create_timer(0.5).timeout
	_finish_loading()


func _finish_loading() -> void:
	"""Complete loading and transition to target scene"""
	var target_scene := GlobalGameState.loading_target_scene

	if target_scene.is_empty():
		push_error("[LoadingScreen] No target scene set in GlobalGameState!")
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
		return

	# TODO: Add GDRL handshake verification here in future task
	# For now, just transition directly after brief delay
	get_tree().change_scene_to_file(target_scene)

	# Clear the target scene
	GlobalGameState.loading_target_scene = ""
