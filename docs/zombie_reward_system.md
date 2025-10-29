# Zombie AI Reward System

## Overview

Our zombie AI agents learn through reinforcement learning - they try different actions and get rewarded or penalized based on the results. Over time, they learn which behaviors lead to the best rewards.

This document explains how we've designed the reward system to create zombies that are **aggressive in melee combat** while also learning to **dodge and evade** player attacks.

## Design Goal

We want zombies that:
- Rush toward players and engage in close combat
- Trade blows when necessary (not scared to take damage)
- Learn to dodge, juke, and avoid attacks when possible
- Avoid getting shot from range
- Stay mobile and active rather than passive

## Core Reward Values

### Positive Rewards (What We Encourage)

| Action | Reward | Why? |
|--------|--------|------|
| **Hit a player** | +20.0 | The biggest reward - aggressive attacks are the primary goal |
| **Stay close to player** | +0.3 per step | Encourages zombies to get in melee range and stay there |
| **Dodge when aimed at** | +2.0 | Rewards skillful evasion - dodging while staying in close combat |
| **Move toward player** | +0.5 per meter | Rewards pursuing players across the map |
| **Stay balanced** | +0.1 per step | Small reward for not falling over |

### Negative Penalties (What We Discourage)

| Action | Penalty | Why? |
|--------|---------|------|
| **Take melee damage** | -0.3 per damage | Small penalty - trading blows is acceptable |
| **Take ranged damage** | -1.5 per damage | Large penalty - teaches cover usage and mobility |
| **Fall down** | -5.0 | Significant penalty for losing control |
| **Stay still** | -0.2 per step | Encourages constant movement |
| **Jump/airborne** | -0.15 per step | Discourages spam jumping (but allows tactical jumps) |

## How It Works: Three Example Scenarios

### Scenario 1: Aggressive Melee Trade
**Situation:** Zombie rushes player with a stick, both trade hits

**What happens:**
- Zombie hits player: **+20.0** reward
- Zombie takes 25 melee damage: **-7.5** penalty (25 × 0.3)
- Net result: **+12.5 reward** ✓

**What the zombie learns:** "Trading hits in melee is very profitable! I should rush in and attack."

---

### Scenario 2: Getting Shot From Range
**Situation:** Zombie gets shot by player's rifle from 15 meters away

**What happens:**
- Zombie takes 25 ranged damage: **-37.5** penalty (25 × 1.5)
- Net result: **-37.5 penalty** ✗

**What the zombie learns:** "Getting shot from far away is terrible! I need to close the distance, use cover, or stay mobile."

---

### Scenario 3: Skillful Dodging
**Situation:** Zombie is in melee range, player swings stick, zombie jukes sideways and avoids hit

**What happens:**
- Player was aiming at zombie but missed: **+2.0** evasion reward
- Zombie stayed in close range: **+0.3** proximity reward
- Net result: **+2.3 reward** ✓

**What the zombie learns:** "I can avoid damage by moving at the right time! Dodging while staying aggressive is good."

## Training Progression

As zombies train over many episodes, we expect to see these behaviors develop:

### Early Training (First Few Hours)
- Zombies learn basic movement
- Start rushing toward players aggressively
- Accept taking damage because hitting players is so rewarding
- Learn that melee combat is profitable

### Mid Training (Days 1-3)
- Zombies notice that some attacks can be dodged
- Start experimenting with lateral movement (juking)
- Learn to approach from different angles
- Begin avoiding open areas where they get shot

### Late Training (Week+)
- Zombies maintain aggressive pursuit
- Incorporate dodging and juking into their combat style
- Use terrain for cover against ranged weapons
- Coordinate with other zombies (pack tactics)
- Balance between attacking and evasive movement

## Why These Specific Numbers?

### Attack Reward: 20.0 (Very High)
This is intentionally the largest single reward. We want zombies to prioritize dealing damage above everything else. Even if they take damage in the process, landing a hit should feel "worth it."

### Melee Damage Penalty: 0.3 (Very Low)
Taking 25 damage in melee only costs -7.5, which is less than half the reward for hitting back (+20.0). This ensures zombies don't become afraid of melee combat.

### Ranged Damage Penalty: 1.5 (High)
Taking 25 damage from range costs -37.5, which is more than the attack reward. This teaches zombies that standing still and getting shot is bad - they need to close the distance or use cover.

### Evasion Reward: 2.0 (Moderate)
Successfully dodging doesn't pay as much as landing a hit, but it's still significant. This creates a balance: attacking is better than pure evasion, but skillful dodging is rewarded.

## Special Mechanics

### Damage Source Detection
The AI automatically determines if damage came from:
- **Melee range** (within 3.5 meters) → small penalty
- **Ranged** (beyond 3.5 meters) → large penalty
- **Unknown source** (falling, environment) → treated as ranged

This happens automatically - zombies don't need to "think" about it, they just learn from the different penalty values.

### Evasion Detection
Every step, the AI checks:
1. Was a player aiming at me last frame?
2. Did I avoid taking damage this frame?
3. Am I still in close range (not running away)?

If yes to all three → evasion reward! This teaches zombies to dodge at the right moment while maintaining aggression.

## Balancing Philosophy

The key insight is: **Make aggression more rewarding than safety**, but give zombies the tools to be **skillfully aggressive** rather than recklessly suicidal.

A zombie that rushes in and trades blows earns positive rewards. A zombie that rushes in AND dodges attacks earns even better rewards. A zombie that stays far away and avoids all damage earns very little reward.

This creates the exciting, threatening zombie behavior we want while still allowing them to learn defensive techniques.

## Future Adjustments

These values are tunable via the inspector in Godot. If we notice zombies becoming too passive or too reckless, we can adjust:

- Increase `reward_attack_hit` → more aggressive
- Increase `penalty_melee_damage` → more cautious in melee
- Increase `reward_evasion` → more dodging behavior
- Adjust `melee_range_threshold` → changes what counts as "melee"

The beauty of reinforcement learning is that we can iterate on these values and watch the behavior evolve!
