extends Control
## Settings menu for configuring game parameters
## Allows players to adjust game session, zombies, player stats, and scoring formula

# Audio Controls (to be added in scene editor)
# When adding audio sliders in the editor, connect their value_changed signals to these handlers:
# - Master volume slider -> _on_master_volume_changed(value)
# - Music volume slider -> _on_music_volume_changed(value)
# - SFX volume slider -> _on_sfx_volume_changed(value)
# - UI volume slider -> _on_ui_volume_changed(value)

# Game Rules Tab - Session Settings
@onready var lives_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/LivesContainer/LivesSpinBox"
@onready var max_time_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/MaxTimeContainer/MaxTimeSpinBox"

# Game Rules Tab - Zombie Settings
@onready var num_zombies_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/NumZombiesContainer/NumZombiesSpinBox"
@onready var num_training_dummies_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/NumTrainingDummiesContainer/NumTrainingDummiesSpinBox"

# Game Rules Tab - Player Settings
@onready var player_health_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/PlayerHealthContainer/PlayerHealthSpinBox"
@onready var weapon_damage_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/WeaponDamageContainer/WeaponDamageSpinBox"
@onready var fire_rate_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/FireRateContainer/FireRateSpinBox"

# Game Rules Tab - Danger Time Settings
@onready var danger_time_enabled_checkbox: CheckBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/DangerTimeEnabledContainer/DangerTimeEnabledCheckBox"
@onready var normal_time_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/NormalTimeContainer/NormalTimeSpinBox"
@onready var danger_time_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/DangerTimeContainer/DangerTimeSpinBox"

# Scoring Formula Tab - Combat
@onready var kill_points_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Scoring Formula/VBoxContainer/KillPointsContainer/KillPointsSpinBox"
@onready var danger_kill_multiplier_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Scoring Formula/VBoxContainer/DangerKillMultiplierContainer/DangerKillMultiplierSpinBox"
@onready var damage_dealt_multiplier_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Scoring Formula/VBoxContainer/DamageDealtMultiplierContainer/DamageDealtMultiplierSpinBox"

# Scoring Formula Tab - Builder
@onready var blocks_placed_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Scoring Formula/VBoxContainer/BlocksPlacedContainer/BlocksPlacedSpinBox"
@onready var blocks_destroyed_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Scoring Formula/VBoxContainer/BlocksDestroyedContainer/BlocksDestroyedSpinBox"

# Scoring Formula Tab - Explorer
@onready var distance_multiplier_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Scoring Formula/VBoxContainer/DistanceMultiplierContainer/DistanceMultiplierSpinBox"
@onready var unique_areas_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Scoring Formula/VBoxContainer/UniqueAreasContainer/UniqueAreasSpinBox"

# Scoring Formula Tab - Engagement & Survival
@onready var engagement_multiplier_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Scoring Formula/VBoxContainer/EngagementMultiplierContainer/EngagementMultiplierSpinBox"
@onready var engagement_cap_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Scoring Formula/VBoxContainer/EngagementCapContainer/EngagementCapSpinBox"
@onready var survival_cap_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Scoring Formula/VBoxContainer/SurvivalCapContainer/SurvivalCapSpinBox"

# Agent Rewards Tab
@onready var template_option_button: OptionButton = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/TemplateContainer/TemplateOptionButton"
@onready var template_desc_label: Label = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/TemplateDescLabel"
@onready var attack_hit_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/AttackHitContainer/AttackHitSpinBox"
@onready var move_toward_player_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/MoveTowardPlayerContainer/MoveTowardPlayerSpinBox"
@onready var close_proximity_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/CloseProximityContainer/CloseProximitySpinBox"
@onready var evasion_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/EvasionContainer/EvasionSpinBox"
@onready var pack_coordination_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/PackCoordinationContainer/PackCoordinationSpinBox"
@onready var block_destroyed_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/BlockDestroyedContainer/BlockDestroyedSpinBox"
@onready var maintain_balance_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/MaintainBalanceContainer/MaintainBalanceSpinBox"
@onready var melee_damage_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/MeleeDamageContainer/MeleeDamageSpinBox"
@onready var ranged_damage_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/RangedDamageContainer/RangedDamageSpinBox"
@onready var fall_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/FallContainer/FallSpinBox"
@onready var stuck_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/StuckContainer/StuckSpinBox"
@onready var airborne_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/AirborneContainer/AirborneSpinBox"
@onready var juke_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/JukeContainer/JukeSpinBox"
@onready var energy_cost_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/EnergyCostContainer/EnergyCostSpinBox"
@onready var melee_range_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Agent Rewards/VBoxContainer/MeleeRangeContainer/MeleeRangeSpinBox"

# Training Config Tab (for GDRL integration)
@onready var training_port_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Training Config/VBoxContainer/PortContainer/PortSpinBox"
@onready var training_speedup_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Training Config/VBoxContainer/SpeedupContainer/SpeedupSpinBox"
@onready var training_max_steps_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Training Config/VBoxContainer/MaxStepsContainer/MaxStepsSpinBox"
@onready var training_viz_checkbox: CheckBox = $"Panel/VBoxContainer/TabContainer/Training Config/VBoxContainer/VizContainer/VizCheckBox"
@onready var export_config_button: Button = $"Panel/VBoxContainer/TabContainer/Training Config/VBoxContainer/ExportButton"

# UI Elements (buttons and labels - to be added to scene)
@onready var save_as_default_button: Button = $"Panel/VBoxContainer/ButtonContainer/SaveAsDefaultButton"
@onready var confirmation_label: Label = $"Panel/VBoxContainer/ConfirmationLabel"

# Reward template definitions
const REWARD_TEMPLATES = {
	"Balanced": {
		"description": "Balanced: Well-rounded zombie behavior with mixed tactics",
		"values": {
			"reward_move_toward_player": 0.5,
			"reward_attack_hit": 20.0,
			"reward_maintain_balance": 0.1,
			"reward_close_proximity": 0.3,
			"reward_evasion": 2.0,
			"reward_pack_coordination": 2.0,
			"reward_block_destroyed": 0.15,
			"penalty_fall": 5.0,
			"penalty_stuck": 0.2,
			"penalty_airborne": 0.15,
			"penalty_juke": 0.1,
			"penalty_energy_cost": 0.2,
			"penalty_melee_damage": 0.3,
			"penalty_ranged_damage": 1.5,
			"melee_range_threshold": 3.5
		}
	},
	"Wallbreaker": {
		"description": "Wallbreaker: Focuses on destroying blocks, siege-style behavior",
		"values": {
			"reward_move_toward_player": 0.5,
			"reward_attack_hit": 15.0,
			"reward_maintain_balance": 0.1,
			"reward_close_proximity": 0.3,
			"reward_evasion": 2.0,
			"reward_pack_coordination": 2.0,
			"reward_block_destroyed": 2.0,
			"penalty_fall": 5.0,
			"penalty_stuck": 0.05,
			"penalty_airborne": 0.15,
			"penalty_juke": 0.1,
			"penalty_energy_cost": 0.2,
			"penalty_melee_damage": 0.3,
			"penalty_ranged_damage": 1.5,
			"melee_range_threshold": 3.5
		}
	},
	"Hunter": {
		"description": "Hunter: Relentless pursuit with high mobility and exploration",
		"values": {
			"reward_move_toward_player": 1.5,
			"reward_attack_hit": 18.0,
			"reward_maintain_balance": 0.1,
			"reward_close_proximity": 1.0,
			"reward_evasion": 2.0,
			"reward_pack_coordination": 2.0,
			"reward_block_destroyed": 0.05,
			"penalty_fall": 5.0,
			"penalty_stuck": 0.5,
			"penalty_airborne": 0.15,
			"penalty_juke": 0.1,
			"penalty_energy_cost": 0.05,
			"penalty_melee_damage": 0.3,
			"penalty_ranged_damage": 1.5,
			"melee_range_threshold": 3.5
		}
	},
	"Berserker": {
		"description": "Berserker: Maximum aggression, charges through damage fearlessly",
		"values": {
			"reward_move_toward_player": 0.5,
			"reward_attack_hit": 30.0,
			"reward_maintain_balance": 0.1,
			"reward_close_proximity": 0.3,
			"reward_evasion": 0.5,
			"reward_pack_coordination": 2.0,
			"reward_block_destroyed": 0.25,
			"penalty_fall": 5.0,
			"penalty_stuck": 0.5,
			"penalty_airborne": 0.15,
			"penalty_juke": 0.1,
			"penalty_energy_cost": 0.1,
			"penalty_melee_damage": 0.1,
			"penalty_ranged_damage": 0.5,
			"melee_range_threshold": 3.5
		}
	},
	"Tactical": {
		"description": "Tactical: Smart evasion, uses cover, avoids ranged fire",
		"values": {
			"reward_move_toward_player": 0.5,
			"reward_attack_hit": 20.0,
			"reward_maintain_balance": 0.1,
			"reward_close_proximity": 0.5,
			"reward_evasion": 5.0,
			"reward_pack_coordination": 2.0,
			"reward_block_destroyed": 0.15,
			"penalty_fall": 5.0,
			"penalty_stuck": 0.2,
			"penalty_airborne": 0.15,
			"penalty_juke": 0.1,
			"penalty_energy_cost": 0.2,
			"penalty_melee_damage": 0.2,
			"penalty_ranged_damage": 3.0,
			"melee_range_threshold": 3.5
		}
	},
	"Pack Hunter": {
		"description": "Pack Hunter: Coordinated group attacks, surrounds players",
		"values": {
			"reward_move_toward_player": 0.8,
			"reward_attack_hit": 18.0,
			"reward_maintain_balance": 0.1,
			"reward_close_proximity": 0.8,
			"reward_evasion": 2.0,
			"reward_pack_coordination": 5.0,
			"reward_block_destroyed": 0.4,
			"penalty_fall": 5.0,
			"penalty_stuck": 0.2,
			"penalty_airborne": 0.15,
			"penalty_juke": 0.1,
			"penalty_energy_cost": 0.15,
			"penalty_melee_damage": 0.3,
			"penalty_ranged_damage": 1.5,
			"melee_range_threshold": 3.5
		}
	}
}


func _apply_section_header_styling():
	"""Apply UITheme colors to section header labels"""
	# Define section header label names
	var section_headers := [
		"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/SessionLabel",
		"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/ZombiesLabel",
		"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/PlayerLabel",
		"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/DangerTimeLabel",
	]

	# Apply ACCENT color to each section header
	for header_path in section_headers:
		var label := get_node_or_null(header_path) as Label
		if label:
			label.add_theme_color_override("font_color", UITheme.ACCENT)
			# Make font slightly larger and bold
			label.add_theme_font_size_override("font_size", 18)


func _setup_tooltips():
	"""Setup tooltips for all settings controls"""
	# === GAME RULES TAB ===
	# Session Settings
	if lives_spinbox: lives_spinbox.tooltip_text = "Number of lives each player has before game over. More lives = easier game."
	if max_time_spinbox: max_time_spinbox.tooltip_text = "Maximum game duration in minutes. Game ends when timer expires or all players die."

	# Zombie Settings
	if num_zombies_spinbox: num_zombies_spinbox.tooltip_text = "Number of zombies spawned in the game. More zombies = higher difficulty."
	if num_training_dummies_spinbox: num_training_dummies_spinbox.tooltip_text = "Map wounded: Stationary training targets that teach zombies to attack early. Helps zombies learn aggressive behavior faster."

	# Player Settings
	if player_health_spinbox: player_health_spinbox.tooltip_text = "Maximum health for each player. Higher health = players survive longer."
	if weapon_damage_spinbox: weapon_damage_spinbox.tooltip_text = "Base damage multiplier for all weapons. Higher = faster zombie kills."
	if fire_rate_spinbox: fire_rate_spinbox.tooltip_text = "Shots per second for weapons. Higher = more bullets but less precise shooting."

	# Danger Time Settings
	if danger_time_enabled_checkbox: danger_time_enabled_checkbox.tooltip_text = "Enable Danger Time mode: alternates between normal and intense zombie behavior."
	if normal_time_spinbox: normal_time_spinbox.tooltip_text = "Duration of normal difficulty phases in seconds. Zombies behave normally."
	if danger_time_spinbox: danger_time_spinbox.tooltip_text = "Duration of Danger Time phases in seconds. Zombies become more aggressive and faster."

	# === SCORING FORMULA TAB ===
	# Combat
	if kill_points_spinbox: kill_points_spinbox.tooltip_text = "Base points awarded for each zombie kill."
	if danger_kill_multiplier_spinbox: danger_kill_multiplier_spinbox.tooltip_text = "Multiplier applied to kills during Danger Time. Higher = rewards risky play."
	if damage_dealt_multiplier_spinbox: damage_dealt_multiplier_spinbox.tooltip_text = "Points per damage dealt to zombies. Rewards consistent damage output."

	# Builder
	if blocks_placed_spinbox: blocks_placed_spinbox.tooltip_text = "Points awarded for each block placed. Rewards defensive building."
	if blocks_destroyed_spinbox: blocks_destroyed_spinbox.tooltip_text = "Points deducted for each block destroyed by zombies. Penalty for poor defense."

	# Explorer
	if distance_multiplier_spinbox: distance_multiplier_spinbox.tooltip_text = "Points per meter traveled. Rewards active movement and exploration."
	if unique_areas_spinbox: unique_areas_spinbox.tooltip_text = "Points for visiting new grid zones. Rewards map exploration."

	# Engagement & Survival
	if engagement_multiplier_spinbox: engagement_multiplier_spinbox.tooltip_text = "Multiplier for time spent near zombies. Rewards aggressive playstyle."
	if engagement_cap_spinbox: engagement_cap_spinbox.tooltip_text = "Maximum engagement score contribution. Caps engagement points to prevent farming."
	if survival_cap_spinbox: survival_cap_spinbox.tooltip_text = "Maximum survival time score contribution. Prevents infinite camping bonus."

	# === AGENT REWARDS TAB ===
	if template_option_button: template_option_button.tooltip_text = "Preset reward configurations for different zombie behaviors. Custom = manual tuning."
	if attack_hit_spinbox: attack_hit_spinbox.tooltip_text = "Reward when zombie successfully hits player. Higher = more aggressive zombies."
	if move_toward_player_spinbox: move_toward_player_spinbox.tooltip_text = "Reward per step moving toward players. Higher = more pursuit behavior."
	if close_proximity_spinbox: close_proximity_spinbox.tooltip_text = "Reward for staying close to players. Encourages zombies to stay engaged."
	if evasion_spinbox: evasion_spinbox.tooltip_text = "Reward for dodging when player aims at zombie. Higher = smarter evasion."
	if pack_coordination_spinbox: pack_coordination_spinbox.tooltip_text = "Reward for multiple zombies attacking same target. Encourages pack tactics."
	if block_destroyed_spinbox: block_destroyed_spinbox.tooltip_text = "Reward for destroying blocks. Higher = more destructive zombies."
	if maintain_balance_spinbox: maintain_balance_spinbox.tooltip_text = "Reward for staying upright. Prevents excessive falling/flailing."
	if melee_damage_spinbox: melee_damage_spinbox.tooltip_text = "Penalty when taking melee damage. Higher = zombies avoid close combat more."
	if ranged_damage_spinbox: ranged_damage_spinbox.tooltip_text = "Penalty when taking ranged damage. Higher = zombies seek cover and evade shots."
	if fall_spinbox: fall_spinbox.tooltip_text = "Penalty for falling down. Encourages stable movement."
	if stuck_spinbox: stuck_spinbox.tooltip_text = "Penalty for not moving. Prevents zombies from getting stuck or camping."
	if airborne_spinbox: airborne_spinbox.tooltip_text = "Penalty for being in the air. Discourages excessive jumping."
	if juke_spinbox: juke_spinbox.tooltip_text = "Penalty for using juke/dodge action. Prevents spam dodging."
	if energy_cost_spinbox: energy_cost_spinbox.tooltip_text = "Penalty proportional to movement speed. Encourages efficient movement."
	if melee_range_spinbox: melee_range_spinbox.tooltip_text = "Distance threshold for melee vs ranged damage classification. Affects damage penalties."

	# === TRAINING CONFIG TAB ===
	if training_port_spinbox: training_port_spinbox.tooltip_text = "Port number for GDRL training server connection. Must match Python training script."
	if training_speedup_spinbox: training_speedup_spinbox.tooltip_text = "Engine time scale during training. Higher = faster training but less stable."
	if training_max_steps_spinbox: training_max_steps_spinbox.tooltip_text = "Maximum steps per episode before reset. Prevents infinite episodes."
	if training_viz_checkbox: training_viz_checkbox.tooltip_text = "Enable visual rendering during training. Disable for faster headless training."
	if export_config_button: export_config_button.tooltip_text = "Export current settings to agent_config.json for GDRL training."


func _ready():
	# Always process even if tree is paused by Sync node
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Ensure mouse is visible for menu interaction
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Apply UITheme styling to section headers
	_apply_section_header_styling()

	# Setup tooltips for all controls
	_setup_tooltips()

	# Connect template selection signal
	if template_option_button:
		template_option_button.item_selected.connect(_on_template_selected)

	# Connect export config button
	if export_config_button:
		export_config_button.pressed.connect(_on_export_config_pressed)

	# Connect save as default button
	if save_as_default_button:
		save_as_default_button.pressed.connect(_on_save_as_default_pressed)

	# Hide confirmation label initially
	if confirmation_label:
		confirmation_label.visible = false

	# Load current settings from GlobalGameState
	_load_settings()


func _load_settings():
	"""Load settings from GlobalGameState into UI controls"""
	# Game Session
	if lives_spinbox: lives_spinbox.value = GlobalGameState.game_lives
	if max_time_spinbox: max_time_spinbox.value = GlobalGameState.game_max_time_minutes

	# Zombies
	if num_zombies_spinbox: num_zombies_spinbox.value = GlobalGameState.num_zombies
	if num_training_dummies_spinbox: num_training_dummies_spinbox.value = GlobalGameState.num_training_dummies

	# Player Stats
	if player_health_spinbox: player_health_spinbox.value = GlobalGameState.player_health
	if weapon_damage_spinbox: weapon_damage_spinbox.value = GlobalGameState.weapon_damage
	if fire_rate_spinbox: fire_rate_spinbox.value = GlobalGameState.fire_rate

	# Danger Time
	if danger_time_enabled_checkbox: danger_time_enabled_checkbox.button_pressed = GlobalGameState.danger_time_enabled
	if normal_time_spinbox: normal_time_spinbox.value = GlobalGameState.normal_time_duration
	if danger_time_spinbox: danger_time_spinbox.value = GlobalGameState.danger_time_duration

	# Scoring Formula - Combat
	if kill_points_spinbox: kill_points_spinbox.value = GlobalGameState.score_kill_points
	if danger_kill_multiplier_spinbox: danger_kill_multiplier_spinbox.value = GlobalGameState.score_danger_kill_multiplier
	if damage_dealt_multiplier_spinbox: damage_dealt_multiplier_spinbox.value = GlobalGameState.score_damage_dealt_multiplier

	# Scoring Formula - Builder
	if blocks_placed_spinbox: blocks_placed_spinbox.value = GlobalGameState.score_blocks_placed_points
	if blocks_destroyed_spinbox: blocks_destroyed_spinbox.value = GlobalGameState.score_blocks_destroyed_points

	# Scoring Formula - Explorer
	if distance_multiplier_spinbox: distance_multiplier_spinbox.value = GlobalGameState.score_distance_traveled_multiplier
	if unique_areas_spinbox: unique_areas_spinbox.value = GlobalGameState.score_unique_areas_points

	# Scoring Formula - Engagement & Survival
	if engagement_multiplier_spinbox: engagement_multiplier_spinbox.value = GlobalGameState.score_engagement_multiplier
	if engagement_cap_spinbox: engagement_cap_spinbox.value = GlobalGameState.score_engagement_cap
	if survival_cap_spinbox: survival_cap_spinbox.value = GlobalGameState.score_survival_bonus_cap

	# Agent Rewards
	_load_agent_rewards()
	_update_template_selection()

	# Training Config
	_load_training_config()


func _save_settings():
	"""Save settings from UI controls to GlobalGameState"""
	# Game Session
	if lives_spinbox: GlobalGameState.game_lives = int(lives_spinbox.value)
	if max_time_spinbox: GlobalGameState.game_max_time_minutes = max_time_spinbox.value

	# Zombies
	if num_zombies_spinbox: GlobalGameState.num_zombies = int(num_zombies_spinbox.value)
	if num_training_dummies_spinbox: GlobalGameState.num_training_dummies = int(num_training_dummies_spinbox.value)

	# Player Stats
	if player_health_spinbox: GlobalGameState.player_health = player_health_spinbox.value
	if weapon_damage_spinbox: GlobalGameState.weapon_damage = weapon_damage_spinbox.value
	if fire_rate_spinbox: GlobalGameState.fire_rate = fire_rate_spinbox.value

	# Danger Time
	if danger_time_enabled_checkbox: GlobalGameState.danger_time_enabled = danger_time_enabled_checkbox.button_pressed
	if normal_time_spinbox: GlobalGameState.normal_time_duration = normal_time_spinbox.value
	if danger_time_spinbox: GlobalGameState.danger_time_duration = danger_time_spinbox.value

	# Scoring Formula - Combat
	if kill_points_spinbox: GlobalGameState.score_kill_points = kill_points_spinbox.value
	if danger_kill_multiplier_spinbox: GlobalGameState.score_danger_kill_multiplier = danger_kill_multiplier_spinbox.value
	if damage_dealt_multiplier_spinbox: GlobalGameState.score_damage_dealt_multiplier = damage_dealt_multiplier_spinbox.value

	# Scoring Formula - Builder
	if blocks_placed_spinbox: GlobalGameState.score_blocks_placed_points = blocks_placed_spinbox.value
	if blocks_destroyed_spinbox: GlobalGameState.score_blocks_destroyed_points = blocks_destroyed_spinbox.value

	# Scoring Formula - Explorer
	if distance_multiplier_spinbox: GlobalGameState.score_distance_traveled_multiplier = distance_multiplier_spinbox.value
	if unique_areas_spinbox: GlobalGameState.score_unique_areas_points = unique_areas_spinbox.value

	# Scoring Formula - Engagement & Survival
	if engagement_multiplier_spinbox: GlobalGameState.score_engagement_multiplier = engagement_multiplier_spinbox.value
	if engagement_cap_spinbox: GlobalGameState.score_engagement_cap = engagement_cap_spinbox.value
	if survival_cap_spinbox: GlobalGameState.score_survival_bonus_cap = survival_cap_spinbox.value

	# Agent Rewards
	_save_agent_rewards()

	# Training Config
	_save_training_config()


func _on_apply_button_pressed():
	AudioManager.play_button_click()
	_save_settings()
	# Return to main menu
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_back_button_pressed():
	AudioManager.play_button_click()
	# Return to main menu without saving
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_reset_defaults_button_pressed():
	AudioManager.play_button_click()
	# Reset to default values
	GlobalGameState.reset()
	_load_settings()


func _on_save_as_default_pressed():
	"""Save current settings to GlobalGameState and to persistent config file"""
	AudioManager.play_button_click()
	# First save to GlobalGameState (in-memory)
	_save_settings()

	# Then save to disk
	var success := GlobalGameState.save_user_settings()

	if success:
		# Show confirmation message
		_show_confirmation("Settings saved as default!")
	else:
		# Show error message
		_show_confirmation("Failed to save settings!", true)


## Agent Rewards Helper Functions

func _load_agent_rewards():
	"""Load agent reward settings from GlobalGameState into UI controls"""
	if attack_hit_spinbox: attack_hit_spinbox.value = GlobalGameState.reward_attack_hit
	if move_toward_player_spinbox: move_toward_player_spinbox.value = GlobalGameState.reward_move_toward_player
	if close_proximity_spinbox: close_proximity_spinbox.value = GlobalGameState.reward_close_proximity
	if evasion_spinbox: evasion_spinbox.value = GlobalGameState.reward_evasion
	if pack_coordination_spinbox: pack_coordination_spinbox.value = GlobalGameState.reward_pack_coordination
	if block_destroyed_spinbox: block_destroyed_spinbox.value = GlobalGameState.reward_block_destroyed
	if maintain_balance_spinbox: maintain_balance_spinbox.value = GlobalGameState.reward_maintain_balance

	# Penalties (stored as positive values in UI, negative in GlobalGameState)
	if melee_damage_spinbox: melee_damage_spinbox.value = GlobalGameState.penalty_melee_damage
	if ranged_damage_spinbox: ranged_damage_spinbox.value = GlobalGameState.penalty_ranged_damage
	if fall_spinbox: fall_spinbox.value = abs(GlobalGameState.penalty_fall)
	if stuck_spinbox: stuck_spinbox.value = abs(GlobalGameState.penalty_stuck)
	if airborne_spinbox: airborne_spinbox.value = abs(GlobalGameState.penalty_airborne)
	if juke_spinbox: juke_spinbox.value = abs(GlobalGameState.penalty_juke)
	if energy_cost_spinbox: energy_cost_spinbox.value = GlobalGameState.penalty_energy_cost

	# Combat tuning
	if melee_range_spinbox: melee_range_spinbox.value = GlobalGameState.melee_range_threshold


func _save_agent_rewards():
	"""Save agent reward settings from UI controls to GlobalGameState"""
	# Determine template name based on current values
	var current_template = _detect_current_template()
	GlobalGameState.agent_reward_template = current_template

	if attack_hit_spinbox: GlobalGameState.reward_attack_hit = attack_hit_spinbox.value
	if move_toward_player_spinbox: GlobalGameState.reward_move_toward_player = move_toward_player_spinbox.value
	if close_proximity_spinbox: GlobalGameState.reward_close_proximity = close_proximity_spinbox.value
	if evasion_spinbox: GlobalGameState.reward_evasion = evasion_spinbox.value
	if pack_coordination_spinbox: GlobalGameState.reward_pack_coordination = pack_coordination_spinbox.value
	if block_destroyed_spinbox: GlobalGameState.reward_block_destroyed = block_destroyed_spinbox.value
	if maintain_balance_spinbox: GlobalGameState.reward_maintain_balance = maintain_balance_spinbox.value

	# Penalties (stored as negative values in GlobalGameState)
	if melee_damage_spinbox: GlobalGameState.penalty_melee_damage = melee_damage_spinbox.value
	if ranged_damage_spinbox: GlobalGameState.penalty_ranged_damage = ranged_damage_spinbox.value
	if fall_spinbox: GlobalGameState.penalty_fall = -fall_spinbox.value
	if stuck_spinbox: GlobalGameState.penalty_stuck = -stuck_spinbox.value
	if airborne_spinbox: GlobalGameState.penalty_airborne = -airborne_spinbox.value
	if juke_spinbox: GlobalGameState.penalty_juke = -juke_spinbox.value
	if energy_cost_spinbox: GlobalGameState.penalty_energy_cost = energy_cost_spinbox.value

	# Combat tuning
	if melee_range_spinbox: GlobalGameState.melee_range_threshold = melee_range_spinbox.value


## Training Config Helper Functions

func _load_training_config():
	"""Load training configuration from GlobalGameState into UI controls"""
	if training_port_spinbox:
		training_port_spinbox.value = GlobalGameState.training_port
	if training_speedup_spinbox:
		training_speedup_spinbox.value = GlobalGameState.training_speedup
	if training_max_steps_spinbox:
		training_max_steps_spinbox.value = GlobalGameState.training_max_episode_steps
	if training_viz_checkbox:
		training_viz_checkbox.button_pressed = GlobalGameState.training_visualization


func _save_training_config():
	"""Save training configuration from UI controls to GlobalGameState"""
	if training_port_spinbox:
		GlobalGameState.training_port = int(training_port_spinbox.value)
	if training_speedup_spinbox:
		GlobalGameState.training_speedup = int(training_speedup_spinbox.value)
	if training_max_steps_spinbox:
		GlobalGameState.training_max_episode_steps = int(training_max_steps_spinbox.value)
	if training_viz_checkbox:
		GlobalGameState.training_visualization = training_viz_checkbox.button_pressed


func _on_export_config_pressed():
	"""Export training configuration to JSON file for train.py"""
	# Save current UI values to GlobalGameState first
	_save_training_config()

	# Export to JSON file
	var success = GlobalGameState.export_training_config()

	if success:
		print("[SettingsMenu] Training config exported successfully!")
		# Could add a popup message here to inform the user
	else:
		push_error("[SettingsMenu] Failed to export training config")


func _on_template_selected(index: int):
	"""Called when user selects a template from the dropdown"""
	if not template_option_button:
		return
	var template_name = template_option_button.get_item_text(index)
	_apply_template(template_name)


func _apply_template(template_name: String):
	"""Apply a reward template to all UI controls"""
	if not REWARD_TEMPLATES.has(template_name):
		push_warning("Unknown template: " + template_name)
		return

	var template = REWARD_TEMPLATES[template_name]
	var values = template["values"]

	# Apply values to spinboxes
	if attack_hit_spinbox: attack_hit_spinbox.value = values["reward_attack_hit"]
	if move_toward_player_spinbox: move_toward_player_spinbox.value = values["reward_move_toward_player"]
	if close_proximity_spinbox: close_proximity_spinbox.value = values["reward_close_proximity"]
	if evasion_spinbox: evasion_spinbox.value = values["reward_evasion"]
	if pack_coordination_spinbox: pack_coordination_spinbox.value = values["reward_pack_coordination"]
	if block_destroyed_spinbox: block_destroyed_spinbox.value = values["reward_block_destroyed"]
	if maintain_balance_spinbox: maintain_balance_spinbox.value = values["reward_maintain_balance"]

	# Penalties (stored as positive in template, displayed as positive in UI)
	if melee_damage_spinbox: melee_damage_spinbox.value = values["penalty_melee_damage"]
	if ranged_damage_spinbox: ranged_damage_spinbox.value = values["penalty_ranged_damage"]
	if fall_spinbox: fall_spinbox.value = values["penalty_fall"]
	if stuck_spinbox: stuck_spinbox.value = values["penalty_stuck"]
	if airborne_spinbox: airborne_spinbox.value = values["penalty_airborne"]
	if juke_spinbox: juke_spinbox.value = values["penalty_juke"]
	if energy_cost_spinbox: energy_cost_spinbox.value = values["penalty_energy_cost"]

	# Combat tuning
	if melee_range_spinbox: melee_range_spinbox.value = values["melee_range_threshold"]

	# Update description
	if template_desc_label: template_desc_label.text = template["description"]


func _update_template_selection():
	"""Update the template dropdown to match current GlobalGameState template"""
	if not template_option_button:
		return

	var current_template = GlobalGameState.agent_reward_template

	# Find matching template in dropdown
	for i in range(template_option_button.item_count):
		if template_option_button.get_item_text(i) == current_template:
			template_option_button.selected = i
			break

	# Update description label
	if template_desc_label:
		if REWARD_TEMPLATES.has(current_template):
			template_desc_label.text = REWARD_TEMPLATES[current_template]["description"]
		else:
			template_desc_label.text = "Custom: Values have been manually adjusted"


func _detect_current_template() -> String:
	"""Detect which template matches current UI values, or return 'Custom'"""
	# If any spinbox is null, can't detect template
	if not attack_hit_spinbox or not move_toward_player_spinbox or not close_proximity_spinbox:
		return "Custom"
	if not evasion_spinbox or not pack_coordination_spinbox or not block_destroyed_spinbox:
		return "Custom"
	if not maintain_balance_spinbox or not melee_damage_spinbox or not ranged_damage_spinbox:
		return "Custom"
	if not fall_spinbox or not stuck_spinbox or not airborne_spinbox:
		return "Custom"
	if not juke_spinbox or not energy_cost_spinbox or not melee_range_spinbox:
		return "Custom"

	for template_name in REWARD_TEMPLATES:
		var template = REWARD_TEMPLATES[template_name]
		var values = template["values"]

		# Check if all values match this template
		var matches = true
		matches = matches and is_equal_approx(attack_hit_spinbox.value, values["reward_attack_hit"])
		matches = matches and is_equal_approx(move_toward_player_spinbox.value, values["reward_move_toward_player"])
		matches = matches and is_equal_approx(close_proximity_spinbox.value, values["reward_close_proximity"])
		matches = matches and is_equal_approx(evasion_spinbox.value, values["reward_evasion"])
		matches = matches and is_equal_approx(pack_coordination_spinbox.value, values["reward_pack_coordination"])
		matches = matches and is_equal_approx(block_destroyed_spinbox.value, values["reward_block_destroyed"])
		matches = matches and is_equal_approx(maintain_balance_spinbox.value, values["reward_maintain_balance"])
		matches = matches and is_equal_approx(melee_damage_spinbox.value, values["penalty_melee_damage"])
		matches = matches and is_equal_approx(ranged_damage_spinbox.value, values["penalty_ranged_damage"])
		matches = matches and is_equal_approx(fall_spinbox.value, values["penalty_fall"])
		matches = matches and is_equal_approx(stuck_spinbox.value, values["penalty_stuck"])
		matches = matches and is_equal_approx(airborne_spinbox.value, values["penalty_airborne"])
		matches = matches and is_equal_approx(juke_spinbox.value, values["penalty_juke"])
		matches = matches and is_equal_approx(energy_cost_spinbox.value, values["penalty_energy_cost"])
		matches = matches and is_equal_approx(melee_range_spinbox.value, values["melee_range_threshold"])

		if matches:
			return template_name

	return "Custom"


## UI Helper Functions

func _show_confirmation(message: String, is_error: bool = false):
	"""Show a brief confirmation message to the user"""
	if not confirmation_label:
		return

	confirmation_label.text = message

	# Set color based on success/error
	if is_error:
		confirmation_label.modulate = Color.RED
	else:
		confirmation_label.modulate = Color.GREEN

	# Show the label
	confirmation_label.visible = true

	# Hide after 2 seconds
	await get_tree().create_timer(2.0).timeout
	if confirmation_label:
		confirmation_label.visible = false


## Audio Volume Control Handlers
## Connect these to HSlider value_changed signals in the scene editor

func _on_master_volume_changed(value: float) -> void:
	"""Called when master volume slider changes (0.0 to 1.0)"""
	AudioManager.set_bus_volume("Master", value)


func _on_music_volume_changed(value: float) -> void:
	"""Called when music volume slider changes (0.0 to 1.0)"""
	AudioManager.set_bus_volume("Music", value)


func _on_sfx_volume_changed(value: float) -> void:
	"""Called when SFX volume slider changes (0.0 to 1.0)"""
	AudioManager.set_bus_volume("SFX", value)


func _on_ui_volume_changed(value: float) -> void:
	"""Called when UI volume slider changes (0.0 to 1.0)"""
	AudioManager.set_bus_volume("UI", value)


func _on_master_value_changed(value: float) -> void:
	pass # Replace with function body.
