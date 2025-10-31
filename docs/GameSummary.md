# Brains - What if the Zombies Were Smarter Than You?

## Core Concept

Brains is a multiplayer first-person shooter where the zombies don't just follow scripted behaviors—they **learn** through reinforcement learning. Every death teaches them. Every encounter makes them smarter. The question isn't whether you can survive tonight's horde. It's whether you can outsmart enemies that adapt faster than you can.

## Design Philosophy: Everything Serves the AI

Unlike traditional games where AI is an afterthought, Brains is built from the ground up around machine learning:

- **Procedural Structures**: The level isn't hand-crafted for visual appeal; it's generated to create training scenarios forcing zombies to learn climbing, jumping, and interior navigation
- **Danger Time Mechanic**: Isn't just a difficulty spike—it's a training accelerator that generates high-frequency reward signals
- **Block Building System**: Doesn't exist to be Fortnite; it teaches zombies that obstacles can be destroyed
- **Training Dummies**: Aren't decorative—they provide curriculum learning so zombies discover attack behavior before encountering armed players
- **Scoring System**: Tracks player behavior not for leaderboards, but to create data on what effective anti-zombie tactics look like

Every gameplay system is a training dataset. Every match is a learning opportunity.

## Gameplay Loop

### Solo/Multiplayer Modes

**Solo Mode**: Face 20 learning zombies alone while they train in real-time

**Multiplayer Host/Join**: Team up with friends (or compete) while zombies learn from all players simultaneously

### Session Structure (45-Minute Default)

1. **Initial Spawn**: Players start with 60 rifle rounds, 25 building blocks, 3 lives
2. **Early Game (0-4 min)**: Zombies are learning basic navigation; players explore structures and gather positioning
3. **First Danger Time (4-5 min)**: Zombie spawn rate doubles; intense combat generates rich training data
4. **Normal Time Return (5-9 min)**: Breather period; zombies retain lessons learned during chaos
5. **Cycle Repeats**: 4 minutes normal, 1 minute danger, indefinitely
6. **Session End**: Time expires OR all players lose all lives → Final score screen

### Core Mechanics

**Movement**: Standard FPS controls (WASD + mouse look) with sprint and jumping

**Combat**:
- Rifle (primary): Hitscan weapon with ammo management
- Melee attacks: Last resort when ammo depleted
- Block building: Place cardboard/wood/stone barriers to create defensive positions

**Survival**:
- 100 HP default (configurable in settings)
- 3 lives per session (lose one on death, respawn if lives remain)
- Fall off map edge → instant respawn with life penalty

**Scoring** (See player_score_tracker.gd):
- Kills: 100 points each (150 during Danger Time)
- Damage dealt: 0.5 points per damage
- Blocks placed/destroyed: 15/8 points
- Distance traveled & area exploration bonuses
- Survival time bonus (incentivizes staying alive)

## The Danger Time System

Inspired by 7 Days to Die's Blood Moon mechanic, Danger Time is the core training catalyst.

### What Happens During Danger Time?

**Visual/Audio Cues**:
- 10-second warning: Siren sound, countdown timer flashes yellow
- Start: Screen border pulses red, ominous drone music, emergency lighting
- HUD clearly displays "DANGER TIME" with remaining duration

**Mechanical Changes**:
- Zombie spawner DOUBLES spawn rate (40 zombies active instead of 20)
- Existing zombies gain slight speed boost (difficulty scaling)
- Kill rewards increase 1.5x (150 points vs. 100 normal)

**Duration**:
- Normal time: 4 minutes (240s default, configurable)
- Danger time: 1 minute (60s default)
- Repeats indefinitely until session ends

### Why Danger Time Accelerates Learning

Reinforcement learning requires **reward signal frequency**. The more often zombies receive feedback ("that action was good/bad"), the faster they learn.

**During Normal Time**:
- Zombies may wander 30 seconds before encountering a player
- Sparse rewards: maybe 1-2 attacks per minute per zombie
- Learning is slow but stable

**During Danger Time**:
- Double the zombies = double the player encounters
- Players are constantly fighting = constant attack opportunities
- Zombies receive 5-10x more reward signals per minute
- Agents learn attack timing, pack coordination, and evasion rapidly

**Post-Danger Time**:
- Zombie count returns to normal
- BUT: Agents retain learned behaviors
- Now they navigate better, attack more confidently, coordinate in smaller groups
- Next Danger Time builds on previous learning

This creates an **exponential improvement curve**: Early Danger Times teach basic aggression, later ones refine tactics. By the 5th or 6th cycle (20+ minutes into a session), zombies are significantly more dangerous than when they spawned.

### Gameplay Implications

Players must **use Danger Time strategically**:

- **Fortify beforehand**: Build defensive positions during normal time
- **High ground advantage**: Climb structures before the horde arrives
- **Ammo conservation**: Danger Time burns through ammo—make shots count
- **Team coordination**: Solo players struggle; groups survive by covering angles
- **Risk/Reward**: Hunting during Danger Time yields 1.5x points but high death risk

The mechanic transforms zombie learning from "eventually they'll get smarter" to "every 5 minutes they take a leap forward."

## Why Reinforcement Learning Matters

Traditional zombie AI uses simple state machines:
```
IF see player THEN chase player
IF near player THEN attack
IF stuck THEN random walk
```

**Brains' RL zombies discover emergent behaviors**:
- **Flanking**: When one zombie chases, others circle to cut off escape routes (rewarded by `reward_pack_coordination`)
- **Vertical pursuit**: Learning that jumping reaches players on platforms (rewarded by reducing distance-to-player)
- **Block destruction**: Discovering that attacking obstacles creates new paths (rewarded by `reward_block_destroyed`)
- **Timing attacks**: Learning to strike when players reload or build (rewarded by successful attack hits)
- **Evasion**: Dodging player fire by lateral movement (rewarded by `reward_evasion` when taking low damage in close quarters)

**This makes gameplay unpredictable**. Veterans can't memorize patterns because zombies adapt. Each session trains slightly differently based on player tactics.

## Target Audience

**Primary**: Small friend groups (2-4 players) who enjoy co-op survival FPS games

**Secondary**: Machine learning enthusiasts curious about real-time RL in games

**Tertiary**: Solo players who want a challenging AI opponent that improves over time

This is explicitly a **prototype, not a commercial product**. Built for:
- Demonstrating RL viability in action games
- Experimenting with AI training techniques
- Having fun with friends while contributing to zombie education

No production polish, no balance for esports, no microtransactions. Just pure "can we make zombies that actually get smarter?"

## Comparison to Similar Games

| Feature | Brains | Left 4 Dead 2 | 7 Days to Die | Killing Floor 2 |
|---------|--------|---------------|---------------|----------------|
| AI Learning | RL-based, improves over time | Scripted director system | Fixed difficulty scaling | Scripted behavior trees |
| Horde Mechanic | Danger Time (5-min cycles) | Crescendo events | Blood Moon (every 7 days) | Waves with breaks |
| Building | Cardboard/wood/stone blocks | None | Extensive building system | Welding doors only |
| Map | Procedural structures | Hand-crafted levels | Voxel world | Hand-crafted levels |
| Training Focus | Zombies learn from players | Players learn zombie patterns | Players learn survival | Players learn mechanics |

**Brains inverts the learning dynamic**: Normally, players get better while AI stays static. Here, BOTH improve, creating an arms race between human tactics and zombie adaptation.

## Accessibility & Settings

Recognizing this is a prototype among friends, settings are exposed for experimentation:

- **Zombie count**: 5-50 (default 20)
- **Player health**: 50-200 HP (default 100)
- **Weapon damage**: 10-50 per shot (default 25)
- **Danger Time duration**: 30s-5min (default 60s)
- **Game session length**: 15-90 minutes (default 45)
- **RL rewards**: ALL reward values exposed for tuning

This allows players to:
- **Easy mode**: 5 zombies, 200 HP, 50 damage → learn mechanics
- **Hard mode**: 50 zombies, 50 HP, 10 damage → survival horror
- **Training mode**: Adjust reward weights to teach specific zombie behaviors

Settings screen isn't polished UI—it's a direct parameter editor for tinkerers.

## Development Status

**Current State** (as of October 2025):
- ✅ Core FPS mechanics functional
- ✅ RL training loop working (Godot ↔ Python sync)
- ✅ Procedural level generation
- ✅ Danger Time system implemented
- ✅ Solo mode stable
- ⚠️ Multiplayer partially working (client-side spawning bug recently fixed)
- ⚠️ Block upgrade system designed but not fully implemented
- ❌ ONNX inference (trained models deployable without Python) not yet integrated

**Known Limitations**:
- Multiplayer needs more testing and polish
- GDRL sync occasionally desynchronizes (requires Godot restart)
- Zombies can rarely spawn inside dynamic structures
- No save/load system for trained models (resets on quit)
- UI is functional, not beautiful

This is a living experiment, not a finished game.

## Future Vision

If development continues, priorities would be:

1. **Stable multiplayer**: Solve remaining authority/replication issues
2. **Persistent zombie training**: Save/load trained models so zombies remember across sessions
3. **Curriculum stages**: Automatically adjust difficulty as zombies improve
4. **More zombie types**: Runners, tanks, spitters—each with different RL policies
5. **Player teaching tools**: Let players manually demonstrate tactics to zombies (imitation learning)

But fundamentally, the question is already answered: **Yes, zombies can learn. And yes, it's terrifying.**
