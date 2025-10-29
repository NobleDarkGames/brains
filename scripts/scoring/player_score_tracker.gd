class_name PlayerScoreTracker extends Node
## Tracks player scoring metrics and calculates composite scores
## Monitors kills, exploration, building, damage, and survival time


# Player identity
var player_name: String = ""
var player_id: int = 0

# Combat metrics
var kills: int = 0
var danger_time_kills: int = 0
var damage_dealt: float = 0.0
var damage_taken: float = 0.0

# Building metrics
var blocks_placed: int = 0
var blocks_destroyed: int = 0

# Exploration metrics
var distance_traveled: float = 0.0
var unique_grid_cells: Dictionary = {}  # Vector2i → bool (10x10m grid)
var last_position: Vector3 = Vector3.ZERO

# Survival metrics
var time_alive: float = 0.0
var deaths: int = 0

# Tracking state
var is_tracking: bool = true


func _ready():
	"""Initialize the score tracker"""
	pass


func _physics_process(delta: float) -> void:
	"""Update time-based metrics"""
	if is_tracking:
		time_alive += delta


func reset():
	"""Reset all metrics to zero (for new game or respawn)"""
	kills = 0
	danger_time_kills = 0
	damage_dealt = 0.0
	damage_taken = 0.0
	blocks_placed = 0
	blocks_destroyed = 0
	distance_traveled = 0.0
	unique_grid_cells.clear()
	last_position = Vector3.ZERO
	time_alive = 0.0
	# Note: deaths persist across respawns within a session


func on_kill(was_danger_time: bool) -> void:
	"""Called when player kills a zombie"""
	kills += 1
	if was_danger_time:
		danger_time_kills += 1


func on_damage_dealt(amount: float) -> void:
	"""Called when player deals damage to zombies"""
	damage_dealt += amount


func on_damage_taken(amount: float) -> void:
	"""Called when player takes damage"""
	damage_taken += amount


func on_block_placed() -> void:
	"""Called when player places a block"""
	blocks_placed += 1


func on_block_destroyed() -> void:
	"""Called when player destroys a block"""
	blocks_destroyed += 1


func on_death() -> void:
	"""Called when player dies"""
	deaths += 1
	is_tracking = false  # Stop tracking until respawn


func on_respawn() -> void:
	"""Called when player respawns (does NOT reset metrics)"""
	is_tracking = true
	# Don't reset time_alive - it accumulates across respawns


func update_position(pos: Vector3) -> void:
	"""Update distance traveled and unique areas visited"""
	if not is_tracking:
		return

	# Calculate distance traveled
	if last_position != Vector3.ZERO:
		var delta_distance := last_position.distance_to(pos)
		# Only count reasonable movement (ignore teleports/respawns > 50m)
		if delta_distance < 50.0:
			distance_traveled += delta_distance

	last_position = pos

	# Track unique 10x10m grid cells
	var grid_x := int(floor(pos.x / 10.0))
	var grid_z := int(floor(pos.z / 10.0))
	var grid_cell := Vector2i(grid_x, grid_z)

	if not unique_grid_cells.has(grid_cell):
		unique_grid_cells[grid_cell] = true


func calculate_score() -> Dictionary:
	"""
	Calculate the total score and breakdown.

	Returns a dictionary with:
	- total: Final composite score
	- combat: Combat subscore
	- builder: Building subscore
	- explorer: Exploration subscore
	- engagement: Engagement subscore (damage taken)
	- survival_mult: Survival time multiplier
	- metrics: Raw metrics dictionary
	"""
	# Get configuration values from GlobalGameState
	var kill_pts := GlobalGameState.score_kill_points
	var danger_mult := GlobalGameState.score_danger_kill_multiplier
	var damage_dealt_mult := GlobalGameState.score_damage_dealt_multiplier
	var blocks_placed_pts := GlobalGameState.score_blocks_placed_points
	var blocks_destroyed_pts := GlobalGameState.score_blocks_destroyed_points
	var distance_mult := GlobalGameState.score_distance_traveled_multiplier
	var unique_area_pts := GlobalGameState.score_unique_areas_points
	var engage_mult := GlobalGameState.score_engagement_multiplier
	var engage_cap := GlobalGameState.score_engagement_cap
	var survival_cap := GlobalGameState.score_survival_bonus_cap

	# Calculate component scores
	var normal_kills: int = kills - danger_time_kills
	var combat_score: float = (normal_kills * kill_pts) + \
	                          (danger_time_kills * kill_pts * danger_mult) + \
	                          (damage_dealt * damage_dealt_mult)

	var builder_score: float = (blocks_placed * blocks_placed_pts) + \
	                           (blocks_destroyed * blocks_destroyed_pts)

	var explorer_score: float = (distance_traveled * distance_mult) + \
	                            (unique_grid_cells.size() * unique_area_pts)

	var engagement_score: float = min(damage_taken * engage_mult, engage_cap)

	# Survival bonus: sqrt(time_alive) capped
	var survival_bonus: float = min(sqrt(time_alive), survival_cap)
	var survival_multiplier: float = 1.0 + (survival_bonus / 100.0)

	# Total score with survival multiplier
	var base_score: float = combat_score + builder_score + explorer_score + engagement_score
	var total_score: float = base_score * survival_multiplier

	return {
		"total": total_score,
		"combat": combat_score,
		"builder": builder_score,
		"explorer": explorer_score,
		"engagement": engagement_score,
		"survival_mult": survival_multiplier,
		"survival_bonus": survival_bonus,
		"metrics": {
			"kills": kills,
			"danger_kills": danger_time_kills,
			"damage_dealt": damage_dealt,
			"damage_taken": damage_taken,
			"blocks_placed": blocks_placed,
			"blocks_destroyed": blocks_destroyed,
			"distance_traveled": distance_traveled,
			"unique_areas": unique_grid_cells.size(),
			"time_alive": time_alive,
			"deaths": deaths
		}
	}


func get_score_breakdown_text() -> String:
	"""
	Get a formatted text representation of the score breakdown.
	Useful for UI display.
	"""
	var score_data := calculate_score()

	var text := "=== SCORE BREAKDOWN ===\n\n"

	# Metrics
	text += "METRICS:\n"
	text += "  Kills: %d (%d during Danger Time)\n" % [score_data.metrics.kills, score_data.metrics.danger_kills]
	text += "  Damage Dealt: %.1f\n" % score_data.metrics.damage_dealt
	text += "  Damage Taken: %.1f\n" % score_data.metrics.damage_taken
	text += "  Blocks Placed: %d\n" % score_data.metrics.blocks_placed
	text += "  Blocks Destroyed: %d\n" % score_data.metrics.blocks_destroyed
	text += "  Distance Traveled: %.1fm\n" % score_data.metrics.distance_traveled
	text += "  Unique Areas: %d\n" % score_data.metrics.unique_areas
	text += "  Time Alive: %s\n" % _format_time(score_data.metrics.time_alive)
	text += "  Deaths: %d\n" % score_data.metrics.deaths

	text += "\nSCORE:\n"
	text += "  Combat: %.0f pts\n" % score_data.combat
	text += "  Builder: %.0f pts\n" % score_data.builder
	text += "  Explorer: %.0f pts\n" % score_data.explorer
	text += "  Engagement: %.0f pts\n" % score_data.engagement
	text += "  Survival Bonus: ×%.2f\n" % score_data.survival_mult

	text += "\nTOTAL SCORE: %.0f pts\n" % score_data.total

	return text


func _format_time(seconds: float) -> String:
	"""Format time in MM:SS format"""
	var mins := int(seconds / 60.0)
	var secs := int(seconds) % 60
	return "%02d:%02d" % [mins, secs]
