extends Control
## Settings menu for configuring game parameters
## Allows players to adjust zombie count, difficulty, and player stats

@onready var num_zombies_spinbox: SpinBox = $Panel/VBoxContainer/NumZombiesContainer/NumZombiesSpinBox
@onready var training_phase_spinbox: SpinBox = $Panel/VBoxContainer/TrainingPhaseContainer/TrainingPhaseSpinBox
@onready var player_health_spinbox: SpinBox = $Panel/VBoxContainer/PlayerHealthContainer/PlayerHealthSpinBox
@onready var weapon_damage_spinbox: SpinBox = $Panel/VBoxContainer/WeaponDamageContainer/WeaponDamageSpinBox
@onready var fire_rate_spinbox: SpinBox = $Panel/VBoxContainer/FireRateContainer/FireRateSpinBox
@onready var danger_time_enabled_checkbox: CheckBox = $Panel/VBoxContainer/DangerTimeEnabledContainer/DangerTimeEnabledCheckBox
@onready var normal_time_spinbox: SpinBox = $Panel/VBoxContainer/NormalTimeContainer/NormalTimeSpinBox
@onready var danger_time_spinbox: SpinBox = $Panel/VBoxContainer/DangerTimeContainer/DangerTimeSpinBox


func _ready():
	# Load current settings from GlobalGameState
	_load_settings()


func _load_settings():
	"""Load settings from GlobalGameState into UI controls"""
	num_zombies_spinbox.value = GlobalGameState.num_zombies
	training_phase_spinbox.value = GlobalGameState.zombie_training_phase
	player_health_spinbox.value = GlobalGameState.player_health
	weapon_damage_spinbox.value = GlobalGameState.weapon_damage
	fire_rate_spinbox.value = GlobalGameState.fire_rate
	danger_time_enabled_checkbox.button_pressed = GlobalGameState.danger_time_enabled
	normal_time_spinbox.value = GlobalGameState.normal_time_duration
	danger_time_spinbox.value = GlobalGameState.danger_time_duration


func _save_settings():
	"""Save settings from UI controls to GlobalGameState"""
	GlobalGameState.num_zombies = int(num_zombies_spinbox.value)
	GlobalGameState.zombie_training_phase = int(training_phase_spinbox.value)
	GlobalGameState.player_health = player_health_spinbox.value
	GlobalGameState.weapon_damage = weapon_damage_spinbox.value
	GlobalGameState.fire_rate = fire_rate_spinbox.value
	GlobalGameState.danger_time_enabled = danger_time_enabled_checkbox.button_pressed
	GlobalGameState.normal_time_duration = normal_time_spinbox.value
	GlobalGameState.danger_time_duration = danger_time_spinbox.value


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
