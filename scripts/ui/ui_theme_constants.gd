extends Node
## UI Theme Constants for Brains
## Centralized color palette and styling values for consistent UI design

class_name UITheme

# === COLOR PALETTE ===

# Backgrounds
const BG_PANEL := Color(0.039, 0.047, 0.071, 0.85)  # rgba(10, 12, 18, 0.85) - dark panels
const BG_DARK := Color(0.1, 0.1, 0.15, 1.0)         # Solid dark background

# Primary colors
const PRIMARY := Color(0.0, 0.831, 1.0, 1.0)        # #00d4ff - electric blue
const ACCENT := Color(0.0, 1.0, 0.533, 1.0)         # #00ff88 - neon green

# Status colors
const HEALTH_HIGH := Color(0.0, 1.0, 0.533, 1.0)    # Green
const HEALTH_MID := Color(1.0, 0.733, 0.0, 1.0)     # Yellow
const HEALTH_LOW := Color(1.0, 0.2, 0.2, 1.0)       # Red

const AMMO_NORMAL := Color(1.0, 0.733, 0.0, 1.0)    # #ffbb00 - yellow/orange
const AMMO_LOW := Color(1.0, 0.3, 0.0, 1.0)         # Orange-red warning

const BUILDING := Color(0.0, 1.0, 0.533, 1.0)       # #00ff88 - neon green
const DANGER := Color(1.0, 0.2, 0.2, 1.0)           # #ff3333 - red

# Text colors
const TEXT_PRIMARY := Color(0.91, 0.91, 0.91, 1.0)  # #e8e8e8 - off-white
const TEXT_SECONDARY := Color(0.7, 0.7, 0.7, 1.0)   # Dimmed text
const TEXT_DISABLED := Color(0.4, 0.4, 0.4, 1.0)    # Disabled text

# Crosshair colors
const CROSSHAIR_DEFAULT := Color(1.0, 1.0, 1.0, 0.8)    # White, slight transparency
const CROSSHAIR_HIT := Color(1.0, 0.2, 0.2, 1.0)        # Red on hit
const CROSSHAIR_KILL := Color(1.0, 0.733, 0.0, 1.0)     # Yellow on kill

# === UTILITY FUNCTIONS ===

## Get health color based on health percentage (0.0 to 1.0)
static func get_health_color(health_percent: float) -> Color:
	if health_percent > 0.6:
		# Lerp from green to yellow
		var t = (health_percent - 0.6) / 0.4  # 0.6 to 1.0 mapped to 0.0 to 1.0
		return HEALTH_MID.lerp(HEALTH_HIGH, t)
	elif health_percent > 0.3:
		# Lerp from red to yellow
		var t = (health_percent - 0.3) / 0.3  # 0.3 to 0.6 mapped to 0.0 to 1.0
		return HEALTH_LOW.lerp(HEALTH_MID, t)
	else:
		# Pure red for critical health
		return HEALTH_LOW

## Get ammo color based on ammo percentage (0.0 to 1.0)
static func get_ammo_color(ammo_percent: float) -> Color:
	if ammo_percent > 0.3:
		return AMMO_NORMAL
	else:
		# Flash between normal and warning
		return AMMO_LOW

## Create a subtle glow effect for low health
static func get_health_glow_intensity(health_percent: float) -> float:
	if health_percent < 0.3:
		return 0.5
	else:
		return 0.0
