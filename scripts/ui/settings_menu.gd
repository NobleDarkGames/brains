extends Control
## Settings menu for configuring game parameters
## Allows players to adjust game session, zombies, player stats, and scoring formula

# Game Rules Tab - Session Settings
@onready var lives_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/LivesContainer/LivesSpinBox"
@onready var max_time_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/MaxTimeContainer/MaxTimeSpinBox"

# Game Rules Tab - Zombie Settings
@onready var num_zombies_spinbox: SpinBox = $"Panel/VBoxContainer/TabContainer/Game Rules/VBoxContainer/NumZombiesContainer/NumZombiesSpinBox"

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
			"reward_block_destroyed": 0.3,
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
			"reward_block_destroyed": 3.0,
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
			"reward_block_destroyed": 0.1,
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
			"reward_block_destroyed": 0.5,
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
			"reward_block_destroyed": 0.3,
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


func _ready():
	# Always process even if tree is paused by Sync node
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Ensure mouse is visible for menu interaction
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Connect template selection signal
	template_option_button.item_selected.connect(_on_template_selected)

	# Connect export config button
	if export_config_button:
		export_config_button.pressed.connect(_on_export_config_pressed)

	# Load current settings from GlobalGameState
	_load_settings()


func _load_settings():
	"""Load settings from GlobalGameState into UI controls"""
	# Game Session
	lives_spinbox.value = GlobalGameState.game_lives
	max_time_spinbox.value = GlobalGameState.game_max_time_minutes

	# Zombies
	num_zombies_spinbox.value = GlobalGameState.num_zombies

	# Player Stats
	player_health_spinbox.value = GlobalGameState.player_health
	weapon_damage_spinbox.value = GlobalGameState.weapon_damage
	fire_rate_spinbox.value = GlobalGameState.fire_rate

	# Danger Time
	danger_time_enabled_checkbox.button_pressed = GlobalGameState.danger_time_enabled
	normal_time_spinbox.value = GlobalGameState.normal_time_duration
	danger_time_spinbox.value = GlobalGameState.danger_time_duration

	# Scoring Formula - Combat
	kill_points_spinbox.value = GlobalGameState.score_kill_points
	danger_kill_multiplier_spinbox.value = GlobalGameState.score_danger_kill_multiplier
	damage_dealt_multiplier_spinbox.value = GlobalGameState.score_damage_dealt_multiplier

	# Scoring Formula - Builder
	blocks_placed_spinbox.value = GlobalGameState.score_blocks_placed_points
	blocks_destroyed_spinbox.value = GlobalGameState.score_blocks_destroyed_points

	# Scoring Formula - Explorer
	distance_multiplier_spinbox.value = GlobalGameState.score_distance_traveled_multiplier
	unique_areas_spinbox.value = GlobalGameState.score_unique_areas_points

	# Scoring Formula - Engagement & Survival
	engagement_multiplier_spinbox.value = GlobalGameState.score_engagement_multiplier
	engagement_cap_spinbox.value = GlobalGameState.score_engagement_cap
	survival_cap_spinbox.value = GlobalGameState.score_survival_bonus_cap

	# Agent Rewards
	_load_agent_rewards()
	_update_template_selection()

	# Training Config
	_load_training_config()


func _save_settings():
	"""Save settings from UI controls to GlobalGameState"""
	# Game Session
	GlobalGameState.game_lives = int(lives_spinbox.value)
	GlobalGameState.game_max_time_minutes = max_time_spinbox.value

	# Zombies
	GlobalGameState.num_zombies = int(num_zombies_spinbox.value)

	# Player Stats
	GlobalGameState.player_health = player_health_spinbox.value
	GlobalGameState.weapon_damage = weapon_damage_spinbox.value
	GlobalGameState.fire_rate = fire_rate_spinbox.value

	# Danger Time
	GlobalGameState.danger_time_enabled = danger_time_enabled_checkbox.button_pressed
	GlobalGameState.normal_time_duration = normal_time_spinbox.value
	GlobalGameState.danger_time_duration = danger_time_spinbox.value

	# Scoring Formula - Combat
	GlobalGameState.score_kill_points = kill_points_spinbox.value
	GlobalGameState.score_danger_kill_multiplier = danger_kill_multiplier_spinbox.value
	GlobalGameState.score_damage_dealt_multiplier = damage_dealt_multiplier_spinbox.value

	# Scoring Formula - Builder
	GlobalGameState.score_blocks_placed_points = blocks_placed_spinbox.value
	GlobalGameState.score_blocks_destroyed_points = blocks_destroyed_spinbox.value

	# Scoring Formula - Explorer
	GlobalGameState.score_distance_traveled_multiplier = distance_multiplier_spinbox.value
	GlobalGameState.score_unique_areas_points = unique_areas_spinbox.value

	# Scoring Formula - Engagement & Survival
	GlobalGameState.score_engagement_multiplier = engagement_multiplier_spinbox.value
	GlobalGameState.score_engagement_cap = engagement_cap_spinbox.value
	GlobalGameState.score_survival_bonus_cap = survival_cap_spinbox.value

	# Agent Rewards
	_save_agent_rewards()

	# Training Config
	_save_training_config()


func _on_apply_button_pressed():
	_save_settings()
	# Return to main menu
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_back_button_pressed():
	# Return to main menu without saving
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_reset_defaults_button_pressed():
	# Reset to default values
	GlobalGameState.reset()
	_load_settings()


## Agent Rewards Helper Functions

func _load_agent_rewards():
	"""Load agent reward settings from GlobalGameState into UI controls"""
	attack_hit_spinbox.value = GlobalGameState.reward_attack_hit
	move_toward_player_spinbox.value = GlobalGameState.reward_move_toward_player
	close_proximity_spinbox.value = GlobalGameState.reward_close_proximity
	evasion_spinbox.value = GlobalGameState.reward_evasion
	pack_coordination_spinbox.value = GlobalGameState.reward_pack_coordination
	block_destroyed_spinbox.value = GlobalGameState.reward_block_destroyed
	maintain_balance_spinbox.value = GlobalGameState.reward_maintain_balance

	# Penalties (stored as positive values in UI, negative in GlobalGameState)
	melee_damage_spinbox.value = GlobalGameState.penalty_melee_damage
	ranged_damage_spinbox.value = GlobalGameState.penalty_ranged_damage
	fall_spinbox.value = abs(GlobalGameState.penalty_fall)
	stuck_spinbox.value = abs(GlobalGameState.penalty_stuck)
	airborne_spinbox.value = abs(GlobalGameState.penalty_airborne)
	juke_spinbox.value = abs(GlobalGameState.penalty_juke)
	energy_cost_spinbox.value = GlobalGameState.penalty_energy_cost

	# Combat tuning
	melee_range_spinbox.value = GlobalGameState.melee_range_threshold


func _save_agent_rewards():
	"""Save agent reward settings from UI controls to GlobalGameState"""
	# Determine template name based on current values
	var current_template = _detect_current_template()
	GlobalGameState.agent_reward_template = current_template

	GlobalGameState.reward_attack_hit = attack_hit_spinbox.value
	GlobalGameState.reward_move_toward_player = move_toward_player_spinbox.value
	GlobalGameState.reward_close_proximity = close_proximity_spinbox.value
	GlobalGameState.reward_evasion = evasion_spinbox.value
	GlobalGameState.reward_pack_coordination = pack_coordination_spinbox.value
	GlobalGameState.reward_block_destroyed = block_destroyed_spinbox.value
	GlobalGameState.reward_maintain_balance = maintain_balance_spinbox.value

	# Penalties (stored as negative values in GlobalGameState)
	GlobalGameState.penalty_melee_damage = melee_damage_spinbox.value
	GlobalGameState.penalty_ranged_damage = ranged_damage_spinbox.value
	GlobalGameState.penalty_fall = -fall_spinbox.value
	GlobalGameState.penalty_stuck = -stuck_spinbox.value
	GlobalGameState.penalty_airborne = -airborne_spinbox.value
	GlobalGameState.penalty_juke = -juke_spinbox.value
	GlobalGameState.penalty_energy_cost = energy_cost_spinbox.value

	# Combat tuning
	GlobalGameState.melee_range_threshold = melee_range_spinbox.value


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
	attack_hit_spinbox.value = values["reward_attack_hit"]
	move_toward_player_spinbox.value = values["reward_move_toward_player"]
	close_proximity_spinbox.value = values["reward_close_proximity"]
	evasion_spinbox.value = values["reward_evasion"]
	pack_coordination_spinbox.value = values["reward_pack_coordination"]
	block_destroyed_spinbox.value = values["reward_block_destroyed"]
	maintain_balance_spinbox.value = values["reward_maintain_balance"]

	# Penalties (stored as positive in template, displayed as positive in UI)
	melee_damage_spinbox.value = values["penalty_melee_damage"]
	ranged_damage_spinbox.value = values["penalty_ranged_damage"]
	fall_spinbox.value = values["penalty_fall"]
	stuck_spinbox.value = values["penalty_stuck"]
	airborne_spinbox.value = values["penalty_airborne"]
	juke_spinbox.value = values["penalty_juke"]
	energy_cost_spinbox.value = values["penalty_energy_cost"]

	# Combat tuning
	melee_range_spinbox.value = values["melee_range_threshold"]

	# Update description
	template_desc_label.text = template["description"]


func _update_template_selection():
	"""Update the template dropdown to match current GlobalGameState template"""
	var current_template = GlobalGameState.agent_reward_template

	# Find matching template in dropdown
	for i in range(template_option_button.item_count):
		if template_option_button.get_item_text(i) == current_template:
			template_option_button.selected = i
			break

	# Update description label
	if REWARD_TEMPLATES.has(current_template):
		template_desc_label.text = REWARD_TEMPLATES[current_template]["description"]
	else:
		template_desc_label.text = "Custom: Values have been manually adjusted"


func _detect_current_template() -> String:
	"""Detect which template matches current UI values, or return 'Custom'"""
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
