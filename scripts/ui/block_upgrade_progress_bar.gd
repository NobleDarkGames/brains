extends Node3D
## World-space progress bar for block upgrades
## Similar to zombie health bars - billboard sprite with progress bar in SubViewport

class_name BlockUpgradeProgressBar

# Components (will be created at runtime if not in scene)
var sprite_3d: Sprite3D = null
var sub_viewport: SubViewport = null
var progress_bar: ProgressBar = null

# Configuration
var bar_height_offset: float = 1.0  # Height above block
var bar_width: int = 100
var bar_height: int = 12


func _ready() -> void:
	_setup_components()


## Setup all components (create programmatically)
func _setup_components() -> void:
	# Create Sprite3D
	sprite_3d = Sprite3D.new()
	sprite_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite_3d.no_depth_test = true  # Always visible through objects
	sprite_3d.render_priority = 10  # Render on top
	sprite_3d.pixel_size = 0.001  # Scale factor for viewport texture
	add_child(sprite_3d)

	# Create SubViewport
	sub_viewport = SubViewport.new()
	sub_viewport.size = Vector2i(bar_width, bar_height)
	sub_viewport.transparent_bg = true
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sprite_3d.add_child(sub_viewport)

	# Create ProgressBar inside viewport
	progress_bar = ProgressBar.new()
	progress_bar.size = Vector2(bar_width, bar_height)
	progress_bar.show_percentage = false
	progress_bar.min_value = 0.0
	progress_bar.max_value = 1.0
	progress_bar.value = 0.0
	sub_viewport.add_child(progress_bar)

	# Style the progress bar
	_style_progress_bar()

	# Set sprite texture to viewport texture
	sprite_3d.texture = sub_viewport.get_texture()


## Apply styling to progress bar using UITheme colors
func _style_progress_bar() -> void:
	if not progress_bar:
		return

	# Create custom StyleBox for background
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.1, 0.1, 0.1, 0.8)  # Dark semi-transparent
	bg_style.border_width_left = 1
	bg_style.border_width_right = 1
	bg_style.border_width_top = 1
	bg_style.border_width_bottom = 1
	bg_style.border_color = Color(0.3, 0.3, 0.3, 1.0)

	# Create custom StyleBox for fill
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = UITheme.BUILDING  # Neon green
	fill_style.border_width_left = 0
	fill_style.border_width_right = 0
	fill_style.border_width_top = 0
	fill_style.border_width_bottom = 0

	# Apply styles
	progress_bar.add_theme_stylebox_override("background", bg_style)
	progress_bar.add_theme_stylebox_override("fill", fill_style)


## Set progress value (0.0 to 1.0)
func set_progress(value: float) -> void:
	if progress_bar:
		progress_bar.value = clamp(value, 0.0, 1.0)


## Position above a block
func position_above_block(block_world_pos: Vector3) -> void:
	global_position = block_world_pos + Vector3(0, bar_height_offset, 0)


## Create and return a new instance of BlockUpgradeProgressBar
static func create_at_position(block_pos: Vector3) -> BlockUpgradeProgressBar:
	var instance = BlockUpgradeProgressBar.new()
	instance.position_above_block(block_pos)
	return instance
