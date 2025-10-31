extends Node
## Debug Mode Manager
## Global singleton that manages debug mode state
## When active, player has infinite health, ammo, and blocks

signal debug_mode_enabled
signal debug_mode_disabled

var debug_mode_active: bool = false


## Toggle debug mode on/off
func toggle_debug_mode() -> void:
	debug_mode_active = not debug_mode_active

	if debug_mode_active:
		print("[DebugMode] Debug mode ENABLED - Infinite health, ammo, and blocks")
		debug_mode_enabled.emit()
	else:
		print("[DebugMode] Debug mode DISABLED")
		debug_mode_disabled.emit()


## Enable debug mode
func enable_debug_mode() -> void:
	if not debug_mode_active:
		toggle_debug_mode()


## Disable debug mode
func disable_debug_mode() -> void:
	if debug_mode_active:
		toggle_debug_mode()


## Check if debug mode is active
func is_debug_mode_active() -> bool:
	return debug_mode_active
