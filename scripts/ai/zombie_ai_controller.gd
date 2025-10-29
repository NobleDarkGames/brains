extends AIController3D
## Zombie AI Controller for RL-driven hunting and attacking
## Optimized for multiplayer FPS gameplay with curriculum learning

class_name ZombieAIController

signal episode_ended(episode_reward: float, episode_number: int)

# Training phase (affects observations and rewards)
@export var training_phase := 1  # 1=locomotion, 2=navigation, 3=pursuit, 4=combat, 5=pack

# Observation settings
@export var observation_radius := 50.0  # How far zombie can "see" players
@export var raycast_distance := 10.0   # Obstacle detection range
@export var num_raycasts := 8          # Number of horizontal raycasts for obstacle detection
@export var forward_raycast_heights := [0.5, 1.5, 2.5]  # Heights for forward-facing rays (detailed)
@export var peripheral_raycast_height := 1.0  # Single height for side/rear rays (simple)
@export var forward_ray_indices := [0, 1, 7]  # Which ray indices get multi-height (front 3 directions)
@export var max_players_observed := 4  # Max number of players to track
@export var upward_raycast_enabled := true  # Enable upward ceiling/platform detection
@export var upward_raycast_height := 2.0    # Height to cast upward ray from (head level)
@export var upward_raycast_distance := 8.0  # How far up to check for obstacles

# Map bounds for spatial awareness (should match level size)
@export var map_min_x := -150.0  # Minimum X coordinate of playable area
@export var map_max_x := 150.0   # Maximum X coordinate of playable area
@export var map_min_z := -150.0  # Minimum Z coordinate of playable area
@export var map_max_z := 150.0   # Maximum Z coordinate of playable area

# Action settings
@export var max_speed := 6.5           # Base maximum movement speed (can catch walking players, but not sprinting)
@export var acceleration := 12.0       # How fast zombie accelerates/decelerates
@export var rotation_speed := 2.5     # Turning speed (reduced for smoother rotation)
@export var rotation_smoothing := 8.0  # Higher = smoother rotation transitions
@export var attack_range := 2.0        # Distance to attack
@export var attack_cooldown_time := 1.0  # Seconds between attacks
@export var lunge_force := 15.0        # Maximum force of lunge/jump attack
@export var min_jump_force := 3.0      # Minimum jump force (for small hops)
@export var juke_force := 8.0          # Lateral dodge/juke force
@export var juke_cooldown_time := 0.5  # Seconds between jukes

# Difficulty scaling (zombies get faster the longer they survive)
@export var enable_difficulty_scaling := true  # Enable speed scaling over time
@export var max_speed_multiplier := 5.0        # Maximum speed multiplier after full survival time
@export var time_to_max_speed := 600.0         # Time in seconds to reach max speed (10 minutes)

# Reward tuning
@export var reward_move_toward_player := 0.5    # Reward per meter closer to player
@export var reward_attack_hit := 20.0           # Reward for successful attack (HIGH - encourages aggression)
@export var reward_maintain_balance := 0.1      # Reward for staying upright per step
@export var reward_close_proximity := 0.3       # Reward for being close to player without attacking (encourages positioning)
@export var reward_evasion := 2.0               # Reward for dodging while in close range
@export var penalty_fall := -5.0                # Penalty for falling
@export var penalty_stuck := -0.2               # Penalty for not moving
@export var penalty_airborne := -0.15           # Penalty for being in air (discourages spam jumping)
@export var penalty_energy_cost := 0.2          # Energy cost per step at max speed (encourages slow wandering, fast chase only when worthwhile)
@export var penalty_melee_damage := 0.3         # Penalty per damage from melee (LOW - trading blows is profitable)
@export var penalty_ranged_damage := 1.5        # Penalty per damage from ranged (HIGH - avoid getting shot)
@export var melee_range_threshold := 3.5        # Distance threshold to classify damage as melee vs ranged
@export var reward_pack_coordination := 2.0     # Bonus for coordinated attacks
@export var reward_block_destroyed := 1.0       # Small reward for destroying blocks (trains attack behavior)

# Episode management (for real-time training)
@export var respawn_on_death := true      # Respawn zombie after death to continue training

# Internal state
var zombie_body: CharacterBody3D
var attack_cooldown := 0.0
var juke_cooldown := 0.0
var last_position := Vector3.ZERO
var fell_down := false
var hit_player_this_step := false
var destroyed_block_this_step := false  # Track if zombie destroyed a block
var damage_taken_this_step := 0.0  # Track damage for reward calculation
var melee_damage_this_step := 0.0   # Damage from melee attacks
var ranged_damage_this_step := 0.0  # Damage from ranged attacks
var was_aimed_at_last_step := false  # Was player aiming at us last step?
var took_damage_this_step := false   # Did we take damage this step?
var target_rotation_velocity := 0.0  # For smooth rotation

# Face node reference (for bite attack position)
var zombie_face: Node3D = null
var face_offset := Vector3.ZERO  # Cached local offset from body to face

# Episode tracking
var episode_number := 0
var episode_reward := 0.0
var spawn_time := 0.0  # Time when agent spawned (for survival time calculation)
var last_survival_time := 0.0  # Duration of last life (in seconds)

# Cached references
var players := []
var other_zombies := []
var aggroed_players := []  # Players who have attacked this zombie (tracked regardless of distance)


func _ready():
	super._ready()
	zombie_body = get_parent() as CharacterBody3D
	last_position = zombie_body.global_position

	# Disable automatic resets - zombies only reset when they die or fall off map
	reset_after = 999999999  # Effectively infinite

	# Initialize spawn time
	spawn_time = Time.get_ticks_msec() / 1000.0

	# Load reward configuration from GlobalGameState
	_load_rewards_from_global_state()

	# Find and cache zombie face node position
	zombie_face = zombie_body.get_node_or_null("ZombieFace")
	if zombie_face:
		face_offset = zombie_face.position  # Cache the local offset
	else:
		push_warning("ZombieFace node not found - using body center for distance calculations")
		face_offset = Vector3.ZERO

	# Connect to zombie's attack system
	if zombie_body.has_signal("attack_hit"):
		zombie_body.attack_hit.connect(_on_attack_hit)
	if zombie_body.has_signal("fell_down"):
		zombie_body.fell_down.connect(_on_fell_down)
	if zombie_body.has_signal("damage_taken"):
		zombie_body.damage_taken.connect(_on_damage_taken)

	# Connect to block destruction for reward
	var block_health_manager = get_tree().get_first_node_in_group("block_health")
	if block_health_manager and block_health_manager.has_signal("block_destroyed"):
		block_health_manager.block_destroyed.connect(_on_block_destroyed)

	# Connect to Danger Time events
	DangerTimeManager.danger_time_ended.connect(_on_danger_time_ended)


func _physics_process(delta):
	# Check if zombie fell off map BEFORE calling super (which checks _check_if_done)
	if zombie_body.global_position.y < -10.0:
		print("[AI Controller] ", zombie_body.name, " fell off map! Respawning...")
		_handle_death_and_respawn()
		return  # Skip rest of processing this frame

	super._physics_process(delta)

	# Check if zombie died and needs manual respawn (continuous training mode)
	if zombie_body.has_method("is_dead") and zombie_body.is_dead():
		_handle_death_and_respawn()
		return  # Skip rest of processing this frame

	# Check if we need to reset (GDRL-triggered, only for initial handshake)
	if needs_reset:
		reset()
		return  # Skip rest of processing this frame after reset

	# Update cooldowns
	if attack_cooldown > 0:
		attack_cooldown -= delta
	if juke_cooldown > 0:
		juke_cooldown -= delta

	# Update cached references
	_update_player_references()
	_update_zombie_references()


## Returns observation space size
func get_obs_space() -> Dictionary:
	var obs_size := 0

	# Self state (14 values)
	obs_size += 14  # pos(3) + vel(3) + rotation(4) + health(1) + attack_cd(1) + balance(1) + speed_mult(1)

	# Player observations (12 values per player) - expanded for smarter behavior
	obs_size += max_players_observed * 12  # rel_pos(3) + distance(1) + direction(3) + is_aiming(1) + vel(3) + health(1)

	# Raycast observations (detailed forward, simple peripheral)
	var forward_rays = forward_ray_indices.size() * forward_raycast_heights.size()
	var peripheral_rays = (num_raycasts - forward_ray_indices.size()) * 1  # Single height
	obs_size += forward_rays + peripheral_rays

	# Upward raycast (ceiling/platform detection)
	if upward_raycast_enabled:
		obs_size += 1  # Single upward ray distance

	# Pack coordination (if phase 5)
	if training_phase >= 5:
		obs_size += 6  # Nearest zombie: rel_pos(3) + distance(1) + is_attacking(1) + health(1)

	return {
		"obs": {
			"size": [obs_size],  # Must be an array, not an int
			"space": "box"
		}
	}


## Collects observations for the RL agent
func get_obs() -> Dictionary:
	var obs := []

	# === SELF STATE (14 values) ===
	var pos = zombie_body.global_position
	var vel = zombie_body.velocity
	var rot = zombie_body.quaternion

	# Normalize XZ position to -1 to 1 range based on map bounds (for spatial learning)
	var norm_x = (pos.x - map_min_x) / (map_max_x - map_min_x) * 2.0 - 1.0
	var norm_z = (pos.z - map_min_z) / (map_max_z - map_min_z) * 2.0 - 1.0

	# Get current speed for velocity normalization
	var current_max_speed = _get_current_max_speed()

	obs.append_array([
		norm_x,  # Normalized X position (-1 to 1 across map)
		pos.y / 100.0,  # Y position (height) - simple normalization
		norm_z,  # Normalized Z position (-1 to 1 across map)
		vel.x / current_max_speed,  # Normalize velocity by current max speed
		vel.y / current_max_speed,
		vel.z / current_max_speed,
		rot.x, rot.y, rot.z, rot.w,  # Rotation quaternion
		_get_health_normalized(),
		attack_cooldown / attack_cooldown_time,  # Normalized cooldown
		_get_balance_factor(),  # 1.0 = upright, 0.0 = fallen
		get_speed_multiplier() / max_speed_multiplier  # Normalized speed multiplier (0.0 to 1.0)
	])

	# === PLAYER OBSERVATIONS (12 values per player) ===
	for i in range(max_players_observed):
		if i < players.size():
			var player = players[i]
			var rel_pos = player.global_position - pos
			var distance = rel_pos.length()
			var direction = rel_pos.normalized()

			# Check if player is aiming at this zombie
			var is_aiming_at_me = _is_player_aiming_at_zombie(player)

			# Get player velocity
			var player_vel = Vector3.ZERO
			if player.has_method("get") and player.get("velocity") != null:
				player_vel = player.velocity

			# Get player health (normalized)
			var player_health = 1.0
			if player.has_method("get_health"):
				player_health = clamp(player.get_health() / 100.0, 0.0, 1.0)

			obs.append_array([
				rel_pos.x / observation_radius,
				rel_pos.y / observation_radius,
				rel_pos.z / observation_radius,
				clamp(distance / observation_radius, 0.0, 1.0),
				direction.x,
				direction.y,
				direction.z,
				is_aiming_at_me,  # 1.0 if player weapon aimed at zombie, 0.0 otherwise
				player_vel.x / max_speed,  # Normalized velocity
				player_vel.y / max_speed,
				player_vel.z / max_speed,
				player_health  # Normalized health
			])
		else:
			# No player in this slot - use zeros
			obs.append_array([0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0])

	# === OBSTACLE RAYCASTS (num_raycasts values) ===
	obs.append_array(_get_raycast_observations())

	# === PACK COORDINATION (6 values, phase 5 only) ===
	if training_phase >= 5:
		obs.append_array(_get_nearest_zombie_obs())

	return {"obs": obs}


## Defines the action space for the RL agent
func get_action_space() -> Dictionary:
	return {
		"movement_x": {
			"size": 1,
			"action_type": "continuous"
		},
		"movement_z": {
			"size": 1,
			"action_type": "continuous"
		},
		"rotation": {
			"size": 1,
			"action_type": "continuous"
		},
		"jump": {
			"size": 1,
			"action_type": "continuous"  # 0-1, threshold at 0.5
		},
		"attack": {
			"size": 1,
			"action_type": "continuous"  # 0-1, threshold at 0.5
		},
		"juke": {
			"size": 1,
			"action_type": "continuous"  # -1 to 1, negative=left, positive=right
		}
	}


## Applies the RL agent's actions to the zombie
func set_action(action) -> void:
	if zombie_body == null:
		return

	var delta = get_physics_process_delta_time()

	# Extract actions (actions come as arrays with size 1)
	var move_x = clamp(action["movement_x"][0], -1.0, 1.0)
	var move_z = clamp(action["movement_z"][0], -1.0, 1.0)
	var rotation = clamp(action["rotation"][0], -1.0, 1.0)
	var jump_action = clamp(action["jump"][0], 0.0, 1.0)  # Now continuous 0-1
	var attack_action = action["attack"][0]
	var juke_action = clamp(action["juke"][0], -1.0, 1.0)  # -1=left, +1=right

	# === MOVEMENT (SMOOTHED) ===
	# Calculate effective max speed with difficulty scaling
	var effective_max_speed = _get_current_max_speed()

	# Calculate target velocity
	var move_dir = Vector3(move_x, 0, move_z)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()
	var target_velocity = move_dir * effective_max_speed

	# Smoothly accelerate towards target velocity
	var current_horizontal_velocity = Vector3(zombie_body.velocity.x, 0, zombie_body.velocity.z)
	var new_velocity = current_horizontal_velocity.lerp(target_velocity, acceleration * delta)

	zombie_body.velocity.x = new_velocity.x
	zombie_body.velocity.z = new_velocity.z

	# === ROTATION (SMOOTHED) ===
	# Smoothly update target rotation velocity
	var desired_rotation = rotation * rotation_speed
	target_rotation_velocity = lerp(target_rotation_velocity, desired_rotation, rotation_smoothing * delta)
	zombie_body.rotate_y(target_rotation_velocity * delta)

	# === JUMP/LUNGE (CONTINUOUS) ===
	# Map jump_action from 0.0-1.0 to min_jump_force-lunge_force
	# Only jump if action is above small threshold and on floor
	if jump_action > 0.15 and zombie_body.is_on_floor():
		var jump_force = lerp(min_jump_force, lunge_force, jump_action)
		zombie_body.velocity.y = jump_force

	# === ATTACK ===
	if attack_action > 0.5 and attack_cooldown <= 0.0:
		_perform_attack()
		attack_cooldown = attack_cooldown_time

	# === JUKE (LATERAL DODGE) ===
	# Quick sideways impulse perpendicular to facing direction
	# Useful for dodging when player is aiming
	if abs(juke_action) > 0.3 and juke_cooldown <= 0.0 and zombie_body.is_on_floor():
		# Get zombie's right vector (perpendicular to forward)
		var right_vector = zombie_body.global_transform.basis.x

		# Apply lateral impulse (negative = left, positive = right)
		var juke_direction = right_vector * sign(juke_action)
		var juke_velocity = juke_direction * juke_force * abs(juke_action)

		# Add juke to current velocity
		zombie_body.velocity.x += juke_velocity.x
		zombie_body.velocity.z += juke_velocity.z

		juke_cooldown = juke_cooldown_time


## Calculates rewards for the RL agent
func get_reward() -> float:
	var reward := 0.0

	# === PHASE 1: BASIC LOCOMOTION ===
	if training_phase >= 1:
		# Reward for maintaining balance
		var balance = _get_balance_factor()
		reward += reward_maintain_balance * balance

		# Penalty for falling
		if fell_down:
			reward += penalty_fall
			fell_down = false  # Reset flag

		# Penalty for being stuck
		var moved_distance = zombie_body.global_position.distance_to(last_position)
		if moved_distance < 0.01:  # Stuck
			reward += penalty_stuck

		# Penalty for being airborne (discourages spam jumping)
		# Attack reward (+10.0) is much larger, so beneficial jumps still net positive
		if not zombie_body.is_on_floor():
			reward += penalty_airborne

		# Energy cost penalty (proportional to movement speed)
		# Encourages slow wandering when idle, fast movement only when reward justifies it
		var horizontal_velocity := Vector2(zombie_body.velocity.x, zombie_body.velocity.z)
		var speed_ratio := horizontal_velocity.length() / max_speed  # 0.0 to 1.0
		var energy_penalty := -speed_ratio * penalty_energy_cost
		reward += energy_penalty

	# === PHASE 2: NAVIGATION ===
	if training_phase >= 2:
		# Reward for avoiding obstacles (implicit in raycasts)
		pass

	# === PHASE 3: PLAYER PURSUIT ===
	if training_phase >= 3:
		# Reward for moving toward nearest player (ignores player movement)
		if players.size() > 0:
			# Calculate zombie's displacement since last step
			var zombie_displacement = zombie_body.global_position - last_position

			# Calculate direction to player from face position (encourages face-forward approach)
			var nearest_player = players[0]
			var face_position = _get_face_global_position()
			var direction_to_player = (nearest_player.global_position - face_position).normalized()

			# Project zombie's movement onto the direction toward player
			# Positive = moved toward player, negative = moved away, zero = perpendicular/stationary
			var effective_movement = zombie_displacement.dot(direction_to_player)

			# Reward based on zombie's actual movement toward player
			reward += effective_movement * reward_move_toward_player

	# === PHASE 4: COMBAT ===
	if training_phase >= 4:
		# Reward for successful attacks
		if hit_player_this_step:
			reward += reward_attack_hit
			hit_player_this_step = false

	# === BLOCK DESTRUCTION REWARD ===
	# Small reward for destroying blocks (trains attack behavior, provides static practice targets)
	if destroyed_block_this_step:
		reward += reward_block_destroyed
		destroyed_block_this_step = false

	# === PHASE 5: PACK TACTICS ===
	if training_phase >= 5:
		# Reward for coordinated attacks (multiple zombies near same player)
		if _check_pack_coordination():
			reward += reward_pack_coordination

	# === CLOSE PROXIMITY REWARD ===
	# Reward for staying close to players (encourages engagement even without attacking)
	if training_phase >= 3 and players.size() > 0:
		var nearest_player = players[0]
		var face_position = _get_face_global_position()
		var distance = face_position.distance_to(nearest_player.global_position)
		if distance <= attack_range * 2.0:  # Within 2x attack range
			reward += reward_close_proximity

	# === EVASION REWARD ===
	# Reward for dodging: was aimed at last step but didn't take damage
	# Teaches zombies to juke and dodge when player is attacking
	if was_aimed_at_last_step and not took_damage_this_step:
		# Check if still in close range (confirms we were in danger)
		if players.size() > 0:
			var nearest_player = players[0]
			var distance = zombie_body.global_position.distance_to(nearest_player.global_position)
			if distance <= melee_range_threshold * 2.0:
				reward += reward_evasion

	# === DIFFERENTIATED DAMAGE PENALTIES ===
	# Melee damage: small penalty (trading blows is profitable if you hit them)
	# Ranged damage: larger penalty (teaches cover usage and evasion)
	if melee_damage_this_step > 0:
		reward += -melee_damage_this_step * penalty_melee_damage
		melee_damage_this_step = 0.0  # Reset for next step

	if ranged_damage_this_step > 0:
		reward += -ranged_damage_this_step * penalty_ranged_damage
		ranged_damage_this_step = 0.0  # Reset for next step

	# === TRACK AIMED STATE FOR NEXT STEP ===
	# Store if player is currently aiming at us for evasion reward next frame
	was_aimed_at_last_step = false
	if players.size() > 0:
		var nearest_player = players[0]
		was_aimed_at_last_step = _is_player_aiming_at_zombie(nearest_player) > 0.5

	# Reset tracking variables
	damage_taken_this_step = 0.0
	took_damage_this_step = false

	# Update position tracking for next step
	last_position = zombie_body.global_position

	# Track episode reward
	episode_reward += reward

	return reward


## Gets normalized health (0.0 to 1.0)
func _get_health_normalized() -> float:
	if zombie_body.has_method("get_health"):
		return clamp(zombie_body.get_health() / 100.0, 0.0, 1.0)
	return 1.0


## Gets current effective max speed with difficulty scaling
## Zombies get faster the longer they survive (scales from 1.0x to max_speed_multiplier over time)
func _get_current_max_speed() -> float:
	if not enable_difficulty_scaling:
		return max_speed

	# Calculate survival time
	var current_time = Time.get_ticks_msec() / 1000.0
	var survival_time = current_time - spawn_time

	# Calculate speed multiplier (1.0 to max_speed_multiplier over time_to_max_speed seconds)
	var progress = clamp(survival_time / time_to_max_speed, 0.0, 1.0)
	var speed_multiplier = lerp(1.0, max_speed_multiplier, progress)

	return max_speed * speed_multiplier


## Gets current speed multiplier (1.0 to max_speed_multiplier)
## Useful for visual feedback and debugging
func get_speed_multiplier() -> float:
	if not enable_difficulty_scaling:
		return 1.0

	var current_time = Time.get_ticks_msec() / 1000.0
	var survival_time = current_time - spawn_time
	var progress = clamp(survival_time / time_to_max_speed, 0.0, 1.0)
	return lerp(1.0, max_speed_multiplier, progress)


## Gets balance factor (1.0 = upright, 0.0 = fallen)
func _get_balance_factor() -> float:
	var up_vector = zombie_body.global_transform.basis.y
	var dot = up_vector.dot(Vector3.UP)
	return clamp(dot, 0.0, 1.0)


## Gets the global position of the zombie's face (bite attack point)
## Used for distance calculations in rewards to encourage face-forward orientation
func _get_face_global_position() -> Vector3:
	# If we have a face node, use its actual global position for accuracy
	if zombie_face and is_instance_valid(zombie_face):
		return zombie_face.global_position
	# Fallback: calculate from cached offset
	return zombie_body.global_position + zombie_body.global_transform.basis * face_offset


## Performs raycast observations for obstacle detection
## Uses detailed multi-height detection forward, simple single-height for periphery
func _get_raycast_observations() -> Array:
	var results := []
	var space_state = zombie_body.get_world_3d().direct_space_state

	for i in range(num_raycasts):
		var angle = (i / float(num_raycasts)) * TAU
		var direction = Vector3(cos(angle), 0, sin(angle))
		direction = zombie_body.global_transform.basis * direction

		# Determine if this is a forward-facing ray that needs detailed height detection
		var is_forward_ray = forward_ray_indices.has(i)

		if is_forward_ray:
			# Forward rays: Cast at multiple heights for detailed obstacle detection
			for height in forward_raycast_heights:
				var start_pos = zombie_body.global_position + Vector3(0, height, 0)
				var query = PhysicsRayQueryParameters3D.create(
					start_pos,
					start_pos + direction * raycast_distance
				)
				query.exclude = [zombie_body]

				var result = space_state.intersect_ray(query)
				if result:
					var distance = zombie_body.global_position.distance_to(result.position)
					results.append(distance / raycast_distance)
				else:
					results.append(1.0)  # No obstacle
		else:
			# Peripheral rays: Single ray at standard height
			var start_pos = zombie_body.global_position + Vector3(0, peripheral_raycast_height, 0)
			var query = PhysicsRayQueryParameters3D.create(
				start_pos,
				start_pos + direction * raycast_distance
			)
			query.exclude = [zombie_body]

			var result = space_state.intersect_ray(query)
			if result:
				var distance = zombie_body.global_position.distance_to(result.position)
				results.append(distance / raycast_distance)
			else:
				results.append(1.0)  # No obstacle

	# Upward raycast for ceiling/platform detection
	if upward_raycast_enabled:
		var start_pos = zombie_body.global_position + Vector3(0, upward_raycast_height, 0)
		var up_direction = Vector3.UP
		var query = PhysicsRayQueryParameters3D.create(
			start_pos,
			start_pos + up_direction * upward_raycast_distance
		)
		query.exclude = [zombie_body]

		var result = space_state.intersect_ray(query)
		if result:
			var distance = start_pos.distance_to(result.position)
			results.append(distance / upward_raycast_distance)  # Normalized 0-1
		else:
			results.append(1.0)  # No ceiling/obstacle above

	return results


## Gets observations of nearest zombie for pack coordination
func _get_nearest_zombie_obs() -> Array:
	if other_zombies.size() == 0:
		return [0.0, 0.0, 0.0, 1.0, 0.0, 1.0]  # No other zombies

	var nearest = other_zombies[0]
	var rel_pos = nearest.global_position - zombie_body.global_position
	var distance = rel_pos.length()

	return [
		rel_pos.x / observation_radius,
		rel_pos.y / observation_radius,
		rel_pos.z / observation_radius,
		clamp(distance / observation_radius, 0.0, 1.0),
		1.0 if nearest.is_attacking() else 0.0,
		nearest.get_health() / 100.0 if nearest.has_method("get_health") else 1.0
	]


## Updates cached player references
func _update_player_references():
	players.clear()
	var all_players = get_tree().get_nodes_in_group("players")

	# Clean up aggro list (remove dead/invalid players)
	aggroed_players = aggroed_players.filter(func(p):
		return is_instance_valid(p) and p.is_in_group("players") and (not p.has_method("is_dead") or not p.is_dead())
	)

	# DANGER TIME: During danger time, zombies are aware of ALL players regardless of distance
	if DangerTimeManager.get_is_danger_time():
		# Sort by distance (closest first)
		all_players.sort_custom(func(a, b):
			return zombie_body.global_position.distance_to(a.global_position) < \
				   zombie_body.global_position.distance_to(b.global_position)
		)

		# Add all players up to max_players_observed
		for player in all_players:
			if players.size() >= max_players_observed:
				break
			if not players.has(player):
				players.append(player)
		return  # Skip normal logic during danger time

	# NORMAL TIME: Standard observation logic
	# First priority: Add aggroed players (regardless of distance)
	for aggroed_player in aggroed_players:
		if players.size() < max_players_observed:
			players.append(aggroed_player)

	# Second priority: Add nearby players within observation radius
	# Sort by distance
	all_players.sort_custom(func(a, b):
		return zombie_body.global_position.distance_to(a.global_position) < \
			   zombie_body.global_position.distance_to(b.global_position)
	)

	# Add nearby players (skip if already in players list from aggro)
	for player in all_players:
		if players.size() >= max_players_observed:
			break
		if player.global_position.distance_to(zombie_body.global_position) <= observation_radius:
			if not players.has(player):
				players.append(player)


## Updates cached zombie references
func _update_zombie_references():
	if training_phase < 5:
		return

	other_zombies.clear()
	var all_zombies = get_tree().get_nodes_in_group("zombies")

	for z in all_zombies:
		if z != zombie_body and z.global_position.distance_to(zombie_body.global_position) <= observation_radius:
			other_zombies.append(z)

	# Sort by distance
	other_zombies.sort_custom(func(a, b):
		return zombie_body.global_position.distance_to(a.global_position) < \
			   zombie_body.global_position.distance_to(b.global_position)
	)


## Checks if zombie is coordinating with pack
func _check_pack_coordination() -> bool:
	if players.size() == 0 or other_zombies.size() == 0:
		return false

	var nearest_player = players[0]
	var face_position = _get_face_global_position()
	var my_distance = face_position.distance_to(nearest_player.global_position)

	# Check if another zombie is also close to the same player
	for other in other_zombies:
		var other_distance = other.global_position.distance_to(nearest_player.global_position)
		if other_distance < attack_range * 2.0 and my_distance < attack_range * 2.0:
			return true

	return false


## Checks if player is aiming their weapon at this zombie
## Returns 1.0 if aiming, 0.0 if not
func _is_player_aiming_at_zombie(player: Node3D) -> float:
	# Get player's camera/head node to determine aim direction
	var player_head = player.get_node_or_null("Head")
	if not player_head:
		return 0.0

	var player_camera = player_head.get_node_or_null("Camera3D")
	if not player_camera:
		return 0.0

	# Get direction from player camera to zombie
	var to_zombie = (zombie_body.global_position - player_camera.global_position).normalized()

	# Get player's forward direction (where camera is looking)
	var player_forward = -player_camera.global_transform.basis.z

	# Calculate dot product (1.0 = directly looking at, -1.0 = looking away)
	var dot = player_forward.dot(to_zombie)

	# Consider "aiming" if within ~30 degree cone (cos(30°) ≈ 0.866)
	# Return smooth value for better learning (0.0 to 1.0)
	if dot > 0.866:
		return 1.0
	elif dot > 0.5:  # Peripheral vision (30-60 degrees)
		return (dot - 0.5) / 0.366  # Smooth gradient
	else:
		return 0.0


## Performs attack
func _perform_attack():
	if zombie_body.has_method("attack"):
		zombie_body.attack()


## Called when zombie successfully hits a player
func _on_attack_hit():
	hit_player_this_step = true


## Called when a block is destroyed (by any zombie)
func _on_block_destroyed(grid_position: Vector3i, destroyer: Node):
	# Only reward this zombie if it was the destroyer
	if destroyer == zombie_body:
		destroyed_block_this_step = true


## Called when zombie falls down
func _on_fell_down():
	fell_down = true


## Called when zombie takes damage
func _on_damage_taken(amount: float, attacker: Node):
	damage_taken_this_step += amount
	took_damage_this_step = true

	# Determine if damage is from melee or ranged based on distance to attacker
	if attacker and is_instance_valid(attacker):
		var distance_to_attacker = zombie_body.global_position.distance_to(attacker.global_position)

		if distance_to_attacker <= melee_range_threshold:
			melee_damage_this_step += amount
		else:
			ranged_damage_this_step += amount

		# Add attacker to aggro list if not already present
		if attacker.is_in_group("players"):
			if not aggroed_players.has(attacker):
				aggroed_players.append(attacker)
				print("[ZombieAI] ", zombie_body.name, " aggroed on ", attacker.name)
	else:
		# Unknown damage source (falling, environmental, etc.) - treat as general damage
		ranged_damage_this_step += amount


## Called when Danger Time ends - clear all player awareness
func _on_danger_time_ended():
	# Clear aggro list so zombies forget all players
	aggroed_players.clear()
	# Note: players list will be cleared on next _update_player_references() call


## Handle death and respawn in continuous training (Godot-side only, no GDRL reset)
func _handle_death_and_respawn() -> void:
	var zombie_name = zombie_body.name if zombie_body else "Unknown"

	# Calculate survival time
	var current_time = Time.get_ticks_msec() / 1000.0
	last_survival_time = current_time - spawn_time

	print("[AI Controller] ", zombie_name, " died! Survived %.1fs, reward: %.2f" % [last_survival_time, episode_reward])

	# Reset internal AI state (but don't call super.reset() - no GDRL involvement)
	episode_number += 1
	episode_reward = 0.0
	attack_cooldown = 0.0
	juke_cooldown = 0.0
	fell_down = false
	hit_player_this_step = false
	damage_taken_this_step = 0.0
	melee_damage_this_step = 0.0
	ranged_damage_this_step = 0.0
	was_aimed_at_last_step = false
	took_damage_this_step = false
	aggroed_players.clear()  # Clear aggro on respawn

	# Get new random spawn position from spawner
	var spawner = zombie_body.get_parent()
	if spawner and spawner.has_method("get_random_spawn_position"):
		var new_spawn_pos = spawner.get_random_spawn_position()
		if zombie_body.has_method("set_spawn_position"):
			zombie_body.set_spawn_position(new_spawn_pos)
			print("[AI Controller] ", zombie_name, " assigned new spawn position: ", new_spawn_pos)

	# Respawn zombie body
	if zombie_body.has_method("reset"):
		zombie_body.reset()

	# Update position tracking
	last_position = zombie_body.global_position

	# Record new spawn time
	spawn_time = Time.get_ticks_msec() / 1000.0

	print("[AI Controller] ", zombie_name, " respawned successfully")


## Check if episode should end (only for GDRL-triggered resets)
func _check_if_done() -> bool:
	# Falling off map is now handled in _physics_process via _handle_death_and_respawn()
	# Death is handled separately in _physics_process, not through GDRL reset
	# No time-based reset - continuous training during gameplay
	# This only returns true for the initial GDRL handshake
	return false


## Reset episode (overrides AIController3D.reset())
func reset():
	var zombie_name = zombie_body.name if zombie_body else "Unknown"
	print("[AI Controller] ", zombie_name, " reset() called!")

	# Calculate survival time before reset (skip episode 0 - it's just GDRL handshake)
	if episode_number > 0:
		var current_time = Time.get_ticks_msec() / 1000.0
		last_survival_time = current_time - spawn_time

		print("[AI Controller] ", zombie_name, " survived %.1fs, reward: %.2f" % [last_survival_time, episode_reward])
		episode_ended.emit(episode_reward, episode_number)

	episode_number += 1

	super.reset()  # Call base class reset

	# Reset internal state
	attack_cooldown = 0.0
	juke_cooldown = 0.0
	fell_down = false
	hit_player_this_step = false
	destroyed_block_this_step = false
	damage_taken_this_step = 0.0
	melee_damage_this_step = 0.0
	ranged_damage_this_step = 0.0
	was_aimed_at_last_step = false
	took_damage_this_step = false
	episode_reward = 0.0  # Reset episode reward
	aggroed_players.clear()  # Clear aggro on reset

	# Get new random spawn position from spawner
	var spawner = zombie_body.get_parent()
	if spawner and spawner.has_method("get_random_spawn_position"):
		var new_spawn_pos = spawner.get_random_spawn_position()
		if zombie_body.has_method("set_spawn_position"):
			zombie_body.set_spawn_position(new_spawn_pos)
			print("[AI Controller] ", zombie_name, " assigned new spawn position: ", new_spawn_pos)

	# Reset zombie position and state (respawn)
	if zombie_body and zombie_body.has_method("reset"):
		zombie_body.reset()

	# Update position after reset
	if zombie_body:
		last_position = zombie_body.global_position

	# Record new spawn time
	spawn_time = Time.get_ticks_msec() / 1000.0


## Load reward configuration from GlobalGameState
func _load_rewards_from_global_state():
	"""Load reward parameters from GlobalGameState to override @export defaults"""
	if GlobalGameState:
		reward_move_toward_player = GlobalGameState.reward_move_toward_player
		reward_attack_hit = GlobalGameState.reward_attack_hit
		reward_maintain_balance = GlobalGameState.reward_maintain_balance
		reward_close_proximity = GlobalGameState.reward_close_proximity
		reward_evasion = GlobalGameState.reward_evasion
		reward_pack_coordination = GlobalGameState.reward_pack_coordination
		reward_block_destroyed = GlobalGameState.reward_block_destroyed
		penalty_fall = GlobalGameState.penalty_fall
		penalty_stuck = GlobalGameState.penalty_stuck
		penalty_airborne = GlobalGameState.penalty_airborne
		penalty_energy_cost = GlobalGameState.penalty_energy_cost
		penalty_melee_damage = GlobalGameState.penalty_melee_damage
		penalty_ranged_damage = GlobalGameState.penalty_ranged_damage
		melee_range_threshold = GlobalGameState.melee_range_threshold

		print("[ZombieAI] ", zombie_body.name if zombie_body else "Unknown", " loaded reward template: ", GlobalGameState.agent_reward_template)
