# Multiplayer FPS Guide

## Overview

This game combines **networked multiplayer FPS gameplay** with **real-time RL zombie training**. Human players fight against zombies that are actively learning and improving through reinforcement learning.

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    Game Server                          │
│                                                         │
│  ┌──────────────┐      ┌──────────────┐               │
│  │ FPS Player 1 │      │ FPS Player 2 │  (Networked)  │
│  │  (Human)     │      │  (Human)     │               │
│  └──────────────┘      └──────────────┘               │
│         │                      │                        │
│         └──────────┬───────────┘                        │
│                    │                                    │
│            Hunted by zombies ↓                         │
│                    │                                    │
│  ┌─────────┐  ┌───┴────┐  ┌─────────┐                │
│  │Zombie 1 │  │Zombie 2│  │Zombie N │ (RL Agents)    │
│  │(AI)     │  │(AI)    │  │(AI)     │                │
│  └────┬────┘  └────┬───┘  └────┬────┘                │
│       └────────────┴───────────┘                       │
│                    │                                    │
│              Sync Node (Port 11008)                    │
└────────────────────┼────────────────────────────────────┘
                     │
               ┌─────▼──────┐
               │   gdrl     │
               │  Service   │
               │            │
               │  Zombies   │  ← Learn from real player behavior
               │   Learn    │  ← Adapt to player strategies
               └────────────┘
```

## Key Features

### For Players
- **First-person perspective** - Full FPS camera controls
- **WASD movement** - Standard FPS controls
- **Mouse aim** - Look around with mouse
- **Left-click to shoot** - Shoot zombies
- **Health system** - Take damage from zombies
- **Auto-respawn** - Respawn after death
- **Networked multiplayer** - Play with friends

### For Zombies
- **Real-time RL training** - Learn during gameplay
- **Adaptive behavior** - Respond to player tactics
- **Shared brain** - All zombies learn together
- **Progressive difficulty** - Get smarter over time
- **Phase-based curriculum** - Different skill levels

## Controls

| Action | Key/Input |
|--------|-----------|
| Move Forward | W |
| Move Back | S |
| Move Left | A |
| Move Right | D |
| Jump | Space |
| Sprint | Shift |
| Shoot | Left Mouse |
| Free Cursor | Escape |

## Running the Game

### Option 1: Automatic (Testing)

Set the main scene to include `GameLauncher` with `auto_start = true`

### Option 2: Server + Client

#### Terminal 1 - Start Server
```bash
# Start Godot with the FPS game scene
godot --path . scenes/game/multiplayer_fps_game.tscn

# Then press Home key to start as server
# Or run with auto_start server mode
```

#### Terminal 2 - Start Client
```bash
# Start another Godot instance
godot --path . scenes/game/multiplayer_fps_game.tscn

# Then press End key to connect as client
# Or run with auto_start client mode
```

#### Terminal 3 - Start RL Training Service
```bash
# Start your gdrl service
cd /home/user/brains
source .venv/bin/activate
gdrl --env-path . --speedup 1
```

### Option 3: Training Only (No Multiplayer)

Use the existing training scenes:
- `scenes/environment/multi_agent_training.tscn` - Multiple RL zombies vs AI dummies

## How It Works

### 1. Player Spawning

```gdscript
# GameManager spawns players when they connect
func _on_peer_connected(peer_id: int):
    spawn_player(peer_id)  # Create FPS player for this peer
```

### 2. Zombie Spawning

```gdscript
# ZombieSpawner creates RL-driven zombies
spawner.num_zombies = 10  # Spawn 10 zombies
spawner.training_phase = 3  # Phase 3: Player pursuit
```

### 3. Real-Time Training

The game runs simultaneously:
- **Players**: Move, shoot, dodge zombies
- **Zombies**: Observe players → Get actions from RL → Execute → Get rewards → Learn
- **gdrl Service**: Collects experiences → Updates policy → Sends new actions

### 4. Multiplayer Sync

- **Player positions/actions**: Synced via Godot's built-in multiplayer (ENet)
- **Zombie AI**: Runs on server, RL training happens server-side
- **Clients**: See zombie positions (synced from server)

## Game Modes

### Training Mode
**Scene**: `scenes/environment/multi_agent_training.tscn`
- Multiple RL zombies
- AI dummy players
- Focus on zombie training
- No multiplayer needed

### Multiplayer FPS Mode
**Scene**: `scenes/game/multiplayer_fps_game.tscn`
- Real human players (networked)
- RL zombies training in real-time
- Zombies learn from human behavior
- Full FPS gameplay

### Hybrid Mode (Recommended!)
- Host multiplayer server
- Start gdrl training service
- **Zombies train while humans play**
- Most authentic training data!

## Configuration

### Player Settings
In `scripts/characters/fps_player.gd`:
```gdscript
@export var move_speed := 5.0
@export var sprint_speed := 8.0
@export var jump_velocity := 4.5
@export var mouse_sensitivity := 0.002
@export var max_health := 100.0
@export var respawn_delay := 3.0
```

### Zombie Settings
In `scripts/environment/zombie_spawner.gd`:
```gdscript
@export var num_zombies := 10
@export var spawn_radius := 25.0
@export var training_phase := 3  # 1-5
@export var continuous_training := true
```

### Network Settings
In `scripts/multiplayer/game_manager.gd`:
```gdscript
@export var default_port := 7777
@export var max_players := 16
```

## Spawn Points

Edit spawn points in GameManager:
```gdscript
@export var spawn_points: Array[Vector3] = [
    Vector3(-10, 0.5, 10),
    Vector3(10, 0.5, 10),
    Vector3(-10, 0.5, -10),
    Vector3(10, 0.5, -10),
]
```

## Zombie Training Phases

Set `training_phase` in ZombieSpawner:

**Phase 1: Locomotion**
- Goal: Walk without falling
- Behavior: Random movement, learning balance

**Phase 2: Navigation**
- Goal: Move to targets
- Behavior: Basic pathfinding

**Phase 3: Player Pursuit** (Recommended for FPS)
- Goal: Chase players
- Behavior: Active pursuit, closing distance
- **Best for multiplayer FPS gameplay**

**Phase 4: Combat**
- Goal: Attack when in range
- Behavior: Aggressive attacks, damage players

**Phase 5: Pack Tactics**
- Goal: Coordinate with other zombies
- Behavior: Surround players, team attacks

## Network Architecture

### Server (Host)
- Runs game physics
- Spawns players as they connect
- Spawns RL zombies
- Runs RL training (connects to gdrl)
- Syncs state to clients

### Client
- Sends input to server
- Receives state updates from server
- Renders game locally
- Controls own player only

### RL Training
- **Server-side only** - Zombies train on server
- **Shared policy** - All zombies use same brain
- **Real player data** - Learn from actual human behavior
- **Continuous learning** - Improve during live gameplay

## Performance Tips

### Optimize for Multiplayer

1. **Limit zombie count**: 10-20 zombies for smooth gameplay
2. **Reduce action_repeat**: Lower = more responsive (but more CPU)
3. **Limit observation radius**: Zombies don't need to see entire map
4. **Server hardware**: Run server on dedicated machine for best performance

### Optimize for Training

1. **Increase action_repeat**: Higher = faster training (but less responsive)
2. **Increase speed_up**: 2x-4x for accelerated training
3. **More zombies**: More agents = more experiences per second
4. **Headless server**: Run without graphics for maximum performance

## Testing Checklist

### Single Player + RL
- [ ] Load `multiplayer_fps_game.tscn`
- [ ] Start as server (Home key)
- [ ] Start gdrl service
- [ ] Verify zombies spawn and train
- [ ] Test FPS controls work
- [ ] Verify shooting damages zombies

### Multiplayer + RL
- [ ] Terminal 1: Start server
- [ ] Terminal 2: Start client
- [ ] Terminal 3: Start gdrl
- [ ] Both players can move
- [ ] Both players see zombies
- [ ] Zombies chase both players
- [ ] Shooting works from both clients

### Network Sync
- [ ] Player movements sync between clients
- [ ] Zombie positions sync to clients
- [ ] Shooting effects visible to both
- [ ] Player deaths/respawns sync

## Troubleshooting

### Players can't connect
- Check firewall allows port 7777
- Verify server is running first
- Use correct IP address (127.0.0.1 for localhost)

### Zombies not spawning
- Check `ZombieSpawner` has `zombie_scene` set
- Verify `spawn_on_ready = true`
- Check console for spawn messages

### Zombies not training
- Verify gdrl service is running on port 11008
- Check `Sync` node is present in scene
- Look for "trying to connect to server" in console

### FPS controls not working
- Check Input actions are configured in project.godot
- Verify player has `is_multiplayer_authority()`
- Ensure mouse is captured (click in window)

### Shooting doesn't work
- Verify raycast is hitting zombies
- Check zombie has `take_damage()` method
- Look for hit confirmation in console

## Future Enhancements

- [ ] Weapon variety (pistol, shotgun, rifle)
- [ ] Ammo system
- [ ] Player UI (health bar, ammo counter, minimap)
- [ ] Zombie visual feedback (hit effects, death animations)
- [ ] Score/kill tracking
- [ ] Wave-based gameplay
- [ ] Power-ups and items
- [ ] Voice chat
- [ ] Dedicated server mode

## Technical Notes

### Why Server-Side RL Training?
- **Consistency**: All clients see same zombie behavior
- **Security**: Clients can't cheat AI behavior
- **Centralized learning**: One shared brain, not per-client
- **Performance**: GPU training on server, not all clients

### Network Bandwidth
- Player updates: ~20-30 Hz (Godot default)
- Zombie updates: ~20-30 Hz (physics sync)
- RL training: Server-side only (no network cost)

Total: ~5-10 KB/s per player (typical FPS bandwidth)

### Scalability
- **Small games**: 2-4 players, 10-20 zombies (consumer PC)
- **Medium games**: 4-8 players, 20-40 zombies (gaming PC)
- **Large games**: 8-16 players, 40-80 zombies (dedicated server)

---

**Humans vs. Learning AI. May the best species survive.** 🧟‍♂️🎮💀
