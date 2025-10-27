# Multi-Agent Training Guide

This guide explains how to train multiple zombie agents simultaneously with a **shared brain** (policy).

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│              Godot Game (Real-time Training)                │
│                                                             │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐   │
│  │ Zombie 1 │  │ Zombie 2 │  │ Zombie 3 │  │ Zombie N │   │
│  │          │  │          │  │          │  │          │   │
│  │ AICtrl 1 │  │ AICtrl 2 │  │ AICtrl 3 │  │ AICtrl N │   │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘  └────┬─────┘   │
│       │             │             │             │          │
│       └─────────────┴─────────────┴─────────────┘          │
│                     │                                       │
│       All in "AGENT" group, discovered by Sync node        │
│                     │                                       │
│              ┌──────▼──────┐                               │
│              │  Sync Node  │                               │
│              └──────┬──────┘                               │
└─────────────────────┼───────────────────────────────────────┘
                      │
                ┌─────▼──────┐
                │    gdrl    │
                │  Service   │
                │            │
                │  Shared    │  ← All agents contribute experiences
                │  Policy    │  ← Policy updates sent to all agents
                └────────────┘
```

## Key Concepts

### 1. Shared Policy
- **One brain, many bodies**: All zombies use the same neural network policy
- **Collective learning**: Experiences from all agents improve the shared brain
- **Faster training**: More experiences per time unit = faster convergence
- **Consistent behavior**: All zombies exhibit similar learned behaviors

### 2. Independent Execution
- Each zombie has its **own AIController3D**
- Each observes its **own local state** (position, nearby players, etc.)
- Each performs its **own actions** independently
- Episodes can end at different times for different zombies

### 3. Automatic Agent Discovery
Zombies are automatically discovered via the **"AGENT" group**:
```gdscript
# In AIController3D._ready()
add_to_group("AGENT")

# In Sync._ready()
all_agents = get_tree().get_nodes_in_group("AGENT")
```

No manual registration needed!

## Using the Zombie Spawner

### Basic Setup

```gdscript
# In your scene, add a ZombieSpawner node
var spawner = ZombieSpawner.new()
spawner.zombie_scene = preload("res://scenes/characters/zombie.tscn")
spawner.num_zombies = 10
spawner.spawn_radius = 20.0
spawner.training_phase = 1
add_child(spawner)
```

### Configuration Options

```gdscript
@export var zombie_scene: PackedScene    # Zombie scene to spawn
@export var num_zombies := 5             # Number of zombies to spawn
@export var spawn_radius := 15.0         # Radius of spawn circle
@export var spawn_height := 0.5          # Height above ground
@export var training_phase := 1          # Training phase (1-5)
@export var continuous_training := true  # Enable respawning
@export var spawn_on_ready := true       # Spawn immediately
@export var spawn_center := Vector3.ZERO # Center of spawn area
```

### Scene Setup (Editor)

1. Add a **Node3D** to your scene
2. Attach the **zombie_spawner.gd** script
3. Set **zombie_scene** to `res://scenes/characters/zombie.tscn`
4. Configure **num_zombies** (recommended: 5-20 for training)
5. Set **training_phase** based on curriculum
6. Ensure **Sync** node is present in the scene

### Programmatic Spawning

```gdscript
# Spawn all configured zombies
spawner.spawn_all_zombies()

# Spawn additional zombies during gameplay
spawner.spawn_additional(5)

# Get active zombies
var zombies = spawner.get_active_zombies()
print("Active zombies: ", zombies.size())

# Clear all zombies
spawner.clear_zombies()
```

## Training Scenes

### Single Agent Training
**File**: `scenes/environment/training_environment.tscn`
- 1 zombie, 1 player
- Good for: Initial testing, debugging observations/actions

### Multi-Agent Training
**File**: `scenes/environment/multi_agent_training.tscn`
- 8 zombies (via spawner), 2 players
- Good for: Main training, faster learning
- **Recommended for actual training**

### Legacy Multiplayer
**File**: `scenes/environment/multiplayer_training.tscn`
- 4 manually placed zombies, 2 players
- Good for: Testing specific spawn positions

## How It Works

### 1. Zombies Spawn
```gdscript
# ZombieSpawner creates N zombie instances
for i in range(num_zombies):
    var zombie = zombie_scene.instantiate()
    zombie.global_position = calculate_spawn_pos(i)
    add_child(zombie)
```

### 2. AIControllers Register
```gdscript
# Each zombie's AIController adds itself to "AGENT" group
func _ready():
    add_to_group("AGENT")  # Auto-discovered by Sync
```

### 3. Sync Node Discovers Agents
```gdscript
# Sync finds all agents and manages training
func _ready():
    all_agents = get_tree().get_nodes_in_group("AGENT")
    print("Found ", all_agents.size(), " agents for training")
```

### 4. Training Loop
Each physics frame:
1. **Sync** collects observations from all agents
2. **Sync** sends observations → **gdrl**
3. **gdrl** computes actions using shared policy
4. **gdrl** sends actions → **Sync**
5. **Sync** distributes actions to agents
6. Agents execute actions
7. **Sync** collects rewards from all agents
8. **gdrl** updates shared policy with all experiences

## Performance Considerations

### Optimal Agent Count

**For Training**:
- **5-10 agents**: Good balance for 60 FPS
- **10-20 agents**: Max recommended for training
- More agents = more experiences but lower FPS

**For Gameplay**:
- Depends on game design
- Use trained models (ONNX inference) for production
- Can support 50+ zombies with optimized rendering

### Speed vs. Quality

```gdscript
# In Sync node configuration
action_repeat = 8   # Actions every 8 frames (~7.5 Hz)
speed_up = 1.0      # Realtime (increase for faster training)
```

**Lower action_repeat** (4-6):
- More responsive zombies
- Higher computational cost
- Better for fast-paced gameplay

**Higher action_repeat** (8-16):
- Less responsive but sufficient
- More efficient training
- Faster learning (more episodes per time)

### Episode Management

Episodes end when:
- **Timeout**: 60 seconds (configurable via `episode_max_duration`)
- **Death**: Zombie health reaches 0
- **Fall**: Zombie falls off map

With 10 zombies:
- ~10 episodes complete every 60 seconds
- ~600 episodes per 60 minutes
- Rapid policy improvement!

## Training Tips

### 1. Start Small, Scale Up
```gdscript
# Phase 1: 5 zombies, basic locomotion
spawner.num_zombies = 5
spawner.training_phase = 1

# Once stable, increase
spawner.num_zombies = 10
spawner.training_phase = 2
```

### 2. Monitor Agent Count
```gdscript
# In your game loop
func _process(delta):
    var active = spawner.get_zombie_count()
    print("Active agents: ", active)
```

### 3. Stagger Episode Resets
Zombies reset independently, which is **good**:
- Continuous stream of experiences
- No synchronized "dead zones" in training
- More diverse experiences

### 4. Use Different Player Behaviors
```gdscript
# Mix stationary, moving, and fleeing players
player1.movement_pattern = "stationary"
player2.movement_pattern = "circle"
player3.movement_pattern = "flee"
```

More diverse player behaviors → more robust zombie AI

## Debugging

### Check Agent Registration
```gdscript
# Print all registered agents
func _ready():
    await get_tree().process_frame  # Wait for all nodes ready
    var agents = get_tree().get_nodes_in_group("AGENT")
    print("Registered agents: ", agents.size())
    for agent in agents:
        print("  - ", agent.get_path())
```

### Monitor Training Progress
```gdscript
# In ZombieAIController
func _physics_process(delta):
    if n_steps % 1000 == 0:  # Every 1000 steps
        print("Zombie ", name, " - Steps: ", n_steps, " Reward: ", reward)
```

### Verify Shared Policy
All agents should use `policy_name = "shared_policy"` (default):
```gdscript
# In AIController3D
@export var policy_name: String = "shared_policy"
```

## Common Issues

### "Only 1 agent found" but spawned 10
**Issue**: Sync node ran before spawner
**Fix**: Spawner's `spawn_on_ready = true` runs in _ready(), which is fine. Check if zombies actually spawned:
```gdscript
await get_tree().create_timer(0.5).timeout
print(get_tree().get_nodes_in_group("AGENT").size())
```

### Zombies not moving
**Issue**: Actions not reaching agents
**Fix**: Check action space matches between agent and gdrl

### Training seems slow
**Issue**: Too many agents or low FPS
**Fix**:
- Reduce `num_zombies`
- Increase `action_repeat`
- Increase `speed_up` in Sync node

## Next Steps

1. **Test single agent** - Verify basic training works
2. **Scale to 5 agents** - Confirm multi-agent discovery
3. **Scale to 10+ agents** - Maximize training efficiency
4. **Monitor rewards** - Ensure policy is improving
5. **Advance curriculum** - Progress through phases 1-5

---

**The horde is learning. They grow stronger together.** 🧟‍♂️🧠💀
