# Agent Rewards System

## Overview

The reward system is the heart of zombie behavior training. Every action a zombie takes results in reward signals (positive or negative) that shape future decision-making. Well-tuned rewards create intelligent, aggressive hunters. Poorly tuned rewards create wandering zombies that ignore players.

All reward values are exposed as @export variables in `zombie_ai_controller.gd`, allowing runtime tuning through Godot's inspector or via GlobalGameState settings.

## Reward Philosophy

The design follows these principles:

1. **High rewards for desired behaviors**: Attack hits must reward significantly more than wandering
2. **Balanced penalties**: Discourage bad behavior without making learning impossible
3. **Distance-based shaping**: Small frequent rewards guide zombies toward players
4. **Face-forward orientation**: Rewards calculated from `zombie_face` node position to encourage proper attack angles
5. **Differential damage response**: Punish ranged damage harder than melee to teach risk assessment

## Core Reward Components

### Positive Rewards (Encourage Behavior)

#### 1. Move Toward Player (`reward_move_toward_player = 0.5`)

**Calculated**: Every physics frame
**Formula**: `(last_distance - current_distance) * reward_move_toward_player`

**Purpose**: Reward shaping that guides zombies toward nearest player. If zombie gets 1 meter closer, it earns +0.5 reward. If it moves away, it earns negative reward.

**Why it matters**: Without this, zombies wander randomly because there's no feedback until they happen to reach attack range. This creates a "gradient" zombies can follow.

**Tuning examples**:
- `0.1`: Weak guidance, zombies explore more before committing to chase
- `1.0`: Strong guidance, zombies beeline directly to players (may ignore obstacles)
- `0.0`: No shaping, zombies only learn from attack rewards (very slow learning)

**Face-based calculation**: Uses `zombie_face.global_position` as reference point instead of body center, teaching zombies that their "mouth" needs to close distance, not just their torso. This encourages proper forward-facing orientation.

---

#### 2. Attack Hit (`reward_attack_hit = 20.0`)

**Calculated**: When melee attack successfully damages player
**Formula**: Flat `+20.0` reward per hit

**Purpose**: Primary behavior goal. This is the highest single reward, making successful attacks the most valuable action.

**Why it matters**: Creates strong reinforcement for the entire action sequence leading to a hit: navigating to player, timing the attack, maintaining close range.

**Tuning examples**:
- `10.0`: Weaker signal, zombies may prioritize safety over aggression
- `50.0`: Extremely strong signal, zombies become recklessly aggressive
- `5.0`: Insufficient motivation, may never discover attacks are valuable

---

#### 3. Maintain Balance (`reward_maintain_balance = 0.1`)

**Calculated**: Every physics frame when zombie is on ground
**Formula**: `+0.1` per frame upright

**Purpose**: Baseline reward for not falling over. Teaches zombies that staying on their feet is good.

**Why it matters**: Without this, falling has no immediate consequence beyond lost mobility. This small constant reward makes falling a relative penalty (loss of steady +0.1/frame).

**Current Implementation Note**: Zombies are currently effectively locked upright by their physics configuration (CharacterBody3D doesn't tip over). This reward is left in place for future implementations where zombies might have ragdoll physics or more complex balance mechanics.

**Tuning examples**:
- `0.5`: Strong stability bias, zombies avoid risky jumps
- `0.05`: Weak bias, zombies willing to risk falls for other rewards
- `0.0`: No stability preference, may lead to excessive jumping

---

#### 4. Close Proximity (`reward_close_proximity = 0.3`)

**Calculated**: Every frame when within attack range (2m) but not attacking
**Formula**: `+0.3` if distance <= attack_range and not currently attacking

**Purpose**: Rewards positioning near player even without attacking. Teaches "stay close" behavior separate from "attack now" behavior.

**Why it matters**: Helps zombies learn that getting close is valuable before they discover attacks. Also encourages pack behavior (multiple zombies crowding player).

**Tuning examples**:
- `1.0`: Zombies swarm but may forget to attack
- `0.1`: Minimal benefit to proximity, zombies only approach when ready to attack
- `0.5`: Balanced encouragement for both positioning and attacking

---

#### 5. Evasion (`reward_evasion = 2.0`)

**Calculated**: When zombie jukes/dodges while within melee range
**Formula**: `+2.0` when juke action executed near player

**Purpose**: Rewards lateral evasion movements, teaching zombies to strafe and dodge while in close combat.

**Why it matters**: Prevents zombies from being stationary targets. Encourages dynamic, unpredictable movement during attacks.

**Tuning examples**:
- `5.0`: Highly evasive zombies, harder to hit but may attack less
- `0.5`: Minimal evasion, zombies stand and trade blows
- `3.0`: Moderate evasion, zombies juke between attacks

---

#### 6. Pack Coordination (`reward_pack_coordination = 2.0`)

**Calculated**: When multiple zombies attack same player within short time window
**Formula**: `+2.0` bonus per zombie if 2+ zombies hit same player within 3 seconds

**Purpose**: Rewards coordinated attacks, teaching zombies to swarm single targets rather than spreading out.

**Why it matters**: Creates emergent pack hunting behavior. Players facing 3 coordinated zombies are in more danger than 3 scattered ones.

**Tuning examples**:
- `5.0`: Strong pack behavior, zombies prioritize targets others are attacking
- `0.0`: No coordination incentive, zombies attack independently
- `1.0`: Weak coordination, slight preference for group attacks

---

#### 7. Block Destroyed (`reward_block_destroyed = 1.0`)

**Calculated**: When zombie's attack destroys a player-placed block
**Formula**: Flat `+1.0` reward per block destroyed

**Purpose**: Teaches zombies that attacking obstacles blocking their path is valuable.

**Why it matters**: Without this, zombies may path around walls forever instead of breaking through. Small reward prevents exploit farming (destroying all blocks for rewards), but encourages tactical destruction.

**Tuning examples**:
- `5.0`: Zombies prioritize block destruction, may ignore players to break structures
- `0.1`: Minimal destruction incentive, zombies rarely attack blocks
- `2.0`: Balanced, zombies break blocks when blocking path to player

---

### Negative Rewards (Discourage Behavior)

#### 8. Fall Penalty (`penalty_fall = -5.0`)

**Calculated**: When zombie falls off ledge or structure
**Formula**: `-5.0` when falling damage taken or off-map fall

**Purpose**: Punishes reckless jumping and poor navigation.

**Why it matters**: Prevents suicide jumping off buildings. Teaches spatial awareness.

**Tuning examples**:
- `-10.0`: Extremely cautious zombies, avoid all ledges
- `-1.0`: Minimal fear of falling, zombies jump recklessly
- `-3.0`: Moderate caution, zombies jump strategically

---

#### 9. Stuck Penalty (`penalty_stuck = -0.2`)

**Calculated**: Every frame when zombie hasn't moved >0.1m in past second
**Formula**: `-0.2` per stuck frame

**Purpose**: Punishes standing still or being trapped against walls.

**Why it matters**: Prevents zombies from getting wedged in corners and giving up. Encourages continuous movement.

**Tuning examples**:
- `-0.5`: Highly impatient zombies, constantly moving
- `-0.05`: Tolerates being stuck, may wait patiently
- `-0.1`: Moderate urgency to unstick

---

#### 10. Airborne Penalty (`penalty_airborne = -0.15`)

**Calculated**: Every frame when zombie is not on ground
**Formula**: `-0.15` per frame airborne

**Purpose**: Discourages spam jumping. Makes jumps costly so they're only used when beneficial.

**Why it matters**: Without this, zombies discover they can spam jump constantly (action has no inherent cost). This makes jumping a tactical choice.

**Tuning examples**:
- `-0.5`: Zombies almost never jump (too expensive)
- `-0.05`: Zombies jump frequently (cheap action)
- `-0.2`: Jumps are costly but worthwhile for reaching platforms

---

#### 11. Juke Penalty (`penalty_juke = -0.1`)

**Calculated**: Every time juke/dodge action is executed
**Formula**: `-0.1` per juke action

**Purpose**: Adds small cost to juking to prevent spam dodging.

**Why it matters**: Balances with `reward_evasion`. Juking near players is net positive (+2.0 - 0.1 = +1.9), but juking randomly is net negative (-0.1).

**Tuning examples**:
- `-0.5`: Juking rarely used (too expensive)
- `-0.01`: Juking constantly (nearly free)
- `-0.2`: Moderate cost, juking only when tactical

---

#### 12. Energy Cost (`penalty_energy_cost = 0.2`)

**Calculated**: Every frame, scaled by movement speed
**Formula**: `-(velocity.length() / max_speed) * penalty_energy_cost`

**Purpose**: Makes moving at full speed cost reward over time. Encourages slow patrol when not chasing, fast sprint when pursuing.

**Why it matters**: Without this, zombies always move at max speed (no downside). Energy cost makes "wander slowly, sprint when needed" the optimal strategy.

**Tuning examples**:
- `0.5`: High energy cost, zombies move slowly unless critical
- `0.0`: No energy cost, zombies always sprint (unrealistic)
- `0.3`: Moderate cost, encourages selective speed use

---

#### 13. Melee Damage Penalty (`penalty_melee_damage = 0.3`)

**Calculated**: When zombie takes damage from player within melee range (<3.5m)
**Formula**: `-damage_amount * 0.3`

**Purpose**: Small penalty for taking melee hits. Teaches trading blows at close range is acceptable if zombie is also attacking.

**Why it matters**: If melee damage penalty is too high, zombies never engage in close combat. Low penalty means "trade hits" is valid strategy.

**Tuning examples**:
- `1.0`: Zombies avoid melee range (too costly)
- `0.1`: Zombies ignore melee damage (fearless)
- `0.5`: Moderate fear of melee, balanced risk/reward

---

#### 14. Ranged Damage Penalty (`penalty_ranged_damage = 1.5`)

**Calculated**: When zombie takes damage from player beyond melee range (>3.5m)
**Formula**: `-damage_amount * 1.5`

**Purpose**: HIGH penalty for taking ranged damage. Teaches zombies to avoid open ground, use cover, and close distance quickly.

**Why it matters**: Getting shot from distance is bad (zombie can't fight back). This penalty is 5x higher than melee penalty, teaching risk differentiation.

**Tuning examples**:
- `3.0`: Zombies extremely cautious, hide constantly
- `0.5`: Zombies charge through gunfire (low fear)
- `2.0`: High caution, zombies use cover and sprint to close gaps

---

## Melee Range Threshold (`melee_range_threshold = 3.5`)

Not a reward, but critical for damage classification:

**Purpose**: Distance threshold to differentiate melee vs. ranged damage. If player hits zombie from <3.5m, it's melee (low penalty). If >3.5m, it's ranged (high penalty).

**Why it matters**: Teaches zombies that being shot from far away is worse than trading blows up close.

**Tuning examples**:
- `5.0`: Larger melee zone, zombies approach to 5m before fearing ranged damage
- `2.0`: Small melee zone, zombies must get very close to reduce damage penalty
- `4.0`: Moderate zone, matches typical FPS engagement ranges

---

## Face-Based Position Tracking

**Critical Implementation Detail**:

Rewards use `zombie_face.global_position` as the reference point for distance calculations instead of the zombie body's center. The face node is positioned at the front of the zombie mesh where its "mouth" is.

**Why this matters**:

1. **Orientation Training**: Zombies learn to face players directly because only forward-facing reduces distance from face to player
2. **Attack Angle**: Bite attacks originate from face position, so training face positioning improves attack success
3. **Natural Behavior**: Zombies develop head-turning and body-orienting behaviors that look natural

**Without face-based tracking**, zombies would learn to sidle up sideways or backwards to players (body center closer, but face far away). Face tracking ensures they attack like predators, not crabs.

---

## Reward Tuning Strategy

### Diagnostic Process

1. **Watch behavior**: Run game and observe what zombies do
2. **Check reward tracker UI**: See which rewards dominate
3. **Identify problem**: E.g., "zombies wander aimlessly"
4. **Adjust hypothesis**: "Need stronger distance-to-player reward"
5. **Test new values**: Increase `reward_move_toward_player` from 0.5 to 1.0
6. **Observe changes**: Zombies now chase more aggressively
7. **Iterate**: Too aggressive? Reduce slightly. Perfect? Save settings.

### Common Tuning Scenarios

**Zombies won't attack**:
- Increase `reward_attack_hit` (20 → 30)
- Increase `reward_close_proximity` (0.3 → 0.5)
- Reduce `penalty_melee_damage` (0.3 → 0.1)

**Zombies too reckless**:
- Increase `penalty_fall` (-5 → -10)
- Increase `penalty_ranged_damage` (1.5 → 2.5)
- Increase `reward_maintain_balance` (0.1 → 0.3)

**Zombies ignore structures**:
- Increase `reward_block_destroyed` (1.0 → 3.0)
- Reduce `penalty_stuck` (-0.2 → -0.5) to force movement

**Zombies too cautious**:
- Reduce `penalty_ranged_damage` (1.5 → 0.8)
- Increase `reward_move_toward_player` (0.5 → 1.0)
- Reduce `penalty_energy_cost` (0.2 → 0.1)

### Reward Templates

**Aggressive Hunter** (close-combat specialist):
```
reward_attack_hit = 30.0
reward_move_toward_player = 1.0
penalty_melee_damage = 0.1
penalty_ranged_damage = 0.8
```

**Cautious Stalker** (cover-using tactician):
```
reward_attack_hit = 20.0
reward_move_toward_player = 0.3
penalty_ranged_damage = 3.0
reward_evasion = 4.0
```

**Pack Hunter** (coordinated swarm):
```
reward_pack_coordination = 5.0
reward_close_proximity = 1.0
reward_attack_hit = 15.0
```

**Demolition Zombie** (block breaker):
```
reward_block_destroyed = 5.0
reward_move_toward_player = 0.3
reward_attack_hit = 15.0
```

---

## Advanced: Reward Scaling

Some rewards scale with game state:

**Danger Time Multiplier** (not in zombie code, but relevant):
- Player kill rewards during Danger Time are 1.5x
- Zombies don't directly know about Danger Time, but increased player activity during it provides 2-3x more attack opportunities
- This indirectly accelerates learning without modifying zombie rewards

**Difficulty Scaling** (speed increase over survival time):
- As zombies survive longer, `max_speed` increases up to 3x
- This doesn't change rewards directly but makes successful attacks more valuable (harder to achieve)
- Encourages evolved zombies to refine tactics as they become faster

---

## Integration with Training

The reward system integrates with the GDRL training loop:

1. Zombie performs action (move, jump, attack)
2. `zombie_ai_controller.gd` calculates total reward for that step
3. Reward sent to Python ML model via `sync.gd`
4. Model updates policy: actions leading to high reward become more likely
5. Next episode, zombie tries similar actions (with exploration noise)
6. Over thousands of episodes, optimal strategy emerges

**Key insight**: You're not programming zombie behavior. You're programming what zombies value. The behavior emerges from value optimization.

---

## Future Enhancements

Potential reward improvements:

- **Curiosity bonus**: Reward exploring unseen areas (encourages map coverage)
- **Survival time bonus**: Reward living longer (encourages self-preservation)
- **Target diversity**: Bonus for attacking different players (prevents tunnel vision)
- **Flanking detection**: Reward attacking player from behind (teaches advanced tactics)
- **Height advantage**: Reward attacking from above (teaches vertical tactics)

The reward system is infinitely tunable. The current values are starting points, not final answers.
