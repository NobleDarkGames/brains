# Level Design & Structure System

## Overview

The level design in Brains is procedurally generated at startup to create a challenging FPS environment that forces both players and zombie agents to learn vertical movement, interior combat, and obstacle navigation. The system is specifically designed to maximize training opportunities for the RL agents while providing interesting tactical gameplay.

## Structure Builder System

### Purpose & Design Philosophy

The `StructureBuilder` creates a complex 3D environment at runtime using a data-driven template system. Rather than hand-placing buildings in the editor, the game generates structures procedurally to ensure:

1. **Consistent RL Training**: Deterministic generation (fixed random seed: 12345) ensures zombies train in the same environment across sessions
2. **Vertical Challenge**: Multi-level towers and climbing structures force agents to learn jumping and vertical navigation
3. **Interior Spaces**: Rooms and corridors teach zombies to navigate confined spaces and corner players
4. **Connectivity**: Bridges between structures create high-stakes traversal opportunities where players are vulnerable

### Map Layout

The playable area is a 300x300 meter space centered at origin (-150 to 150 on both X and Z axes). The builder divides this into 50x50 meter zones, placing 1-3 structures per zone with minimum spacing to prevent overlap.

### Structure Types

The template library includes procedurally generated archetypes:

#### Vertical Towers (3 variants)
- 8-12 blocks base size
- 2-4 interior levels with stairs
- Heights ranging from 9-15 meters
- Teaches zombies to climb stairs and navigate multi-floor buildings

#### Climbing Towers (3 variants)
- 10-14 blocks base, tapering upward
- External steps spiraling up sides
- 12-18 meters tall
- Forces agents to learn precise jumping between external platforms

#### Interior Buildings (2 variants)
- 20-30 blocks wide, 4-5 meters tall
- Internal room division with doors/gaps
- Large floor space for combat training
- Pillars provide cover and navigation challenges

#### Fortresses (2 variants)
- 28-35 blocks with perimeter walls
- Corner towers for vantage points
- Central courtyard spaces
- Teaches defensive positioning and wall climbing

### Three-Phase Construction

**Phase 1: Zone Placement**
- Random template selection weighted by spawn_weight
- Up to 20 placement attempts per structure to find valid location
- Collision detection prevents overlap with existing structures

**Phase 2: Interior Cover**
- Adds pillars inside large open spaces
- 8-block spacing with center area kept clear
- Provides cover without blocking movement entirely

**Phase 3: Bridge Connection**
- Connects structures 20-60 meters apart
- 3-block wide bridges with railings
- Support pillars every 8 blocks
- Creates high-risk traversal routes between buildings

### Impact on Reinforcement Learning

The structure system directly influences agent training:

**Obstacle Detection**: Zombies use 360° raycasting to detect walls, floors, and ceilings. Complex structures with overhangs and varied heights force agents to learn 3D spatial reasoning beyond simple pathfinding.

**Vertical Movement**: Multi-level structures require agents to discover that jumping (vertical velocity) can reach higher platforms. The reward for "getting closer to player" incentivizes learning stair climbing and platform jumping.

**Navigation Curriculum**: As zombies train across many episodes:
1. Early episodes: Learn to avoid walls and navigate flat terrain
2. Mid episodes: Discover stairs and simple vertical movement
3. Late episodes: Master complex routes through buildings and across bridges

**Pack Coordination**: When multiple zombies pursue a player through buildings, the `reward_pack_coordination` bonus encourages flanking maneuvers and blocking escape routes.

## Block Building & Upgrade System

### Player Block Placement

Players can place defensive blocks from their inventory to create cover, barriers, or modify the environment. Blocks are placed on a 1.5-meter grid aligned with the GridMap system.

### Block Types & Health System

The `BlockHealthManager` tracks three block tiers:

| Type | Name | HP | Purpose |
|------|------|-----|---------|
| 0 | Cardboard | 1 | Quick barriers, minimal defense |
| 1 | Wood | 3 | Moderate protection, requires multiple zombie hits |
| 2 | Stone | 5 | Maximum durability, defensive positions |

### Long-Press Upgrade Mechanic

Players can upgrade placed blocks by holding the upgrade button (not yet fully implemented in current build):

1. **Target Block**: Aim at a placed block of type 0 or 1
2. **Hold Button**: Press and hold the upgrade key
3. **Progress Bar**: UI fills over ~2 seconds showing upgrade progress
4. **Upgrade**: Block type increments, HP resets to max for new type
5. **Max Tier**: Stone blocks cannot be upgraded further

This system encourages tactical building:
- Quick cardboard walls during retreats
- Upgrade to wood when you have breathing room
- Stone fortifications for long-term defensive positions

### RL Impact: Block Destruction

Zombies receive `reward_block_destroyed` (+1.0) when destroying blocks, which teaches attack behavior:

**Early Training**: Zombies learn that melee attacks can destroy obstacles blocking their path to players.

**Tactical Learning**: Agents discover that attacking blocks may be faster than navigating around large structures.

**Resource Pressure**: Players must balance ammo for zombies vs. blocks for building, creating strategic depth.

## Training Dummies

### Purpose

Training dummies are specialized non-respawning targets that provide a curriculum learning approach for zombie agents. They appear as blue-glowing prone humanoids, simulating wounded players.

### Dummy Behavior

Dummies are implemented in `player_dummy.gd` with configurable patterns:

- **Stationary**: No movement (default for training dummies)
- **Circle**: Moves in predictable circular pattern
- **Random**: Random walk for unpredictable movement practice
- **Flee**: Runs away from nearest zombie (advanced training)

### Training Progression

The `TrainingDummySpawner` places 4 dummies strategically across the map:

1. **Follow Training**: Stationary dummies teach zombies to navigate toward targets using the `reward_move_toward_player` signal
2. **Attack Training**: Close-range dummies help agents discover melee attacks earn the high `reward_attack_hit` bonus
3. **Bite Training**: Face-tracking system uses `zombie_face` node position for attack calculations, teaching proper orientation during attacks

### Why Dummies Matter

Before dummies, zombies would spawn, wander randomly, and die without ever attacking. The training dummies provide:

- **Guaranteed targets** early in episodes before real players are encountered
- **Low-stakes practice** for attack behavior without fear of being shot
- **Incremental difficulty** by adjusting dummy movement patterns over training phases

The blue visual tint and prone orientation signal to both agents (via observation space) and human players that these are learning aids, not threats.

## Collision & Physics Integration

All placed blocks register with both the GridMap collision system and the BlockHealthManager, ensuring:

- Zombie raycasts detect blocks as obstacles
- Player bullets interact with block HP
- Zombie melee attacks can damage/destroy blocks
- Physics queries prevent spawning inside structures

This tight integration between visual structure, physics collision, and RL observation space ensures agents can learn to navigate the environment effectively while players experience consistent tactical cover mechanics.
