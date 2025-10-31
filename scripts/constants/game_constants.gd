extends Node
## Game-wide constants for physics, combat, and gameplay
## Centralizes magic numbers to improve maintainability

class_name GameConstants


## Physics Constants
const FALL_OFF_MAP_Y: float = -10.0  # Y position below which entities are considered fallen off map
const UPRIGHT_THRESHOLD: float = 0.3  # Minimum dot product with up vector to be considered upright


## Combat Constants
const RECOIL_DURATION: float = 0.1  # Duration of weapon recoil animation in seconds


## UI Constants
const HEALTH_BAR_WIDTH: float = 244.0  # Full width of health bar fill in pixels


## Audio Constants
# Standard audio distances for consistency
const AUDIO_DISTANCE_CLOSE: float = 15.0   # Short range sounds (jumps, lands)
const AUDIO_DISTANCE_NORMAL: float = 20.0   # Normal range sounds (footsteps, attacks)
const AUDIO_DISTANCE_MEDIUM: float = 25.0   # Medium range sounds (damage)
const AUDIO_DISTANCE_FAR: float = 30.0      # Far range sounds (deaths)
const AUDIO_DISTANCE_VERY_FAR: float = 40.0  # Atmospheric sounds (zombie groans)
const AUDIO_DISTANCE_GUNSHOT: float = 100.0  # Gunshots travel very far
