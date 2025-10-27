# Real-Time RL Training Setup

This guide explains how to set up **real-time reinforcement learning training** where zombies learn during gameplay while players are in the world.

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Godot Game (Port 11008)                  │
│                                                             │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐                 │
│  │ Zombie 1 │  │ Zombie 2 │  │ Zombie N │                 │
│  │          │  │          │  │          │                 │
│  │ AI Ctrl  │  │ AI Ctrl  │  │ AI Ctrl  │                 │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘                 │
│       │             │             │                        │
│       └─────────────┴─────────────┘                        │
│                     │                                       │
│              ┌──────▼──────┐                               │
│              │  Sync Node  │  (Godot RL Agents)           │
│              └──────┬──────┘                               │
└─────────────────────┼───────────────────────────────────────┘
                      │ TCP/gRPC
                      │
                ┌─────▼──────┐
                │    gdrl    │  (Your service on port 11008)
                │  Service   │
                │            │
                │  Shared    │  - Collects experiences from all zombies
                │  Policy    │  - Updates shared brain
                │  (Brain)   │  - Distributes policy to all agents
                └────────────┘
```

## Key Concepts

### 1. Shared Brain Architecture
- **All zombies share one policy** (the "brain")
- Each zombie acts independently based on its own observations
- All experiences are pooled together for learning
- Policy updates benefit all zombies simultaneously

### 2. Continuous Episode Cycle
```
Zombie spawns → Observes → Acts → Gets reward → Episode ends (death/timeout)
       ↑                                              ↓
       └──────────── Respawns immediately ───────────┘
```

### 3. Frequent Episodes
- Episodes are kept short (30-60 seconds or on death)
- Prevents long rollouts that could freeze the game
- Enables frequent policy updates
- Configured via `episode_max_duration` in `ZombieAIController`

## Setup Instructions

### Step 1: Install Godot RL Agents Plugin

#### Option A: Via AssetLib (Recommended)
1. Open your project in Godot Editor
2. Click **AssetLib** tab at the top
3. Search for "Godot RL Agents"
4. Click **Download** → **Install**
5. Go to **Project → Project Settings → Plugins**
6. Enable "Godot RL Agents" plugin

#### Option B: Manual Installation
```bash
cd addons
git clone https://github.com/edbeeching/godot_rl_agents_plugin.git godot_rl_agents
```
Then enable in Project Settings → Plugins.

### Step 2: Add Sync Node to Scene

1. Open your game scene (e.g., `training_environment.tscn`)
2. Add a **Sync** node as a child of the root:
   - Right-click root node → Add Child Node
   - Search for "Sync" (from Godot RL Agents plugin)
   - Add it to the scene

3. Configure Sync Node properties:
   - **Port**: `11008` (must match your gdrl service)
   - **Action Repeat**: `8` (RL decides action every 8 physics frames)
   - **Speed Up**: `1` (realtime) or higher for faster training
   - **Timeout**: `60` seconds

### Step 3: Configure Zombie Agents

Each zombie needs an **AIController3D** node:

1. Open `scenes/characters/zombie.tscn`
2. Verify it has an `AIController` node (should already exist)
3. The controller script is `scripts/ai/zombie_ai_controller.gd`

The controller is already configured with:
- `get_obs()` - Observations
- `set_action()` - Actions
- `get_reward()` - Rewards
- `get_done()` - Episode termination
- `set_reset()` - Episode reset

### Step 4: Set Up Your gdrl Service

Your gdrl service should:

1. **Listen on port 11008** (or configured port)
2. **Accept connections from multiple agents** (all zombies)
3. **Aggregate experiences** from all agents
4. **Maintain a shared policy** that all agents use
5. **Send policy updates** back to agents

Example pseudo-code for gdrl service:
```python
# Your gdrl service
service = GDRLService(port=11008)

# Shared policy (brain) for all zombies
policy = SharedPolicy()

while True:
    # Collect experiences from all connected agents
    experiences = service.collect_experiences()

    # Update shared policy
    policy.update(experiences)

    # Distribute updated policy to all agents
    service.broadcast_policy(policy)
```

### Step 5: Run the Game

1. **Start your gdrl service** first:
   ```bash
   # Your gdrl service command
   ./gdrl_service --port 11008
   ```

2. **Run the Godot game**:
   - Click **Play** in Godot Editor
   - Or export and run executable

3. The Sync node will automatically connect to gdrl service

4. Zombies will start training in real-time!

## Training Configuration

### Episode Duration
Edit in `scripts/ai/zombie_ai_controller.gd`:
```gdscript
@export var episode_max_duration := 60.0  # Seconds per episode
```

**Shorter episodes** (20-30s):
- More frequent policy updates
- Less risk of game freezes
- Good for early training phases

**Longer episodes** (60-120s):
- More experience per episode
- Better for testing learned behaviors
- Use once policy is stable

### Action Frequency
Configured in Sync node:
```gdscript
action_repeat = 8  # RL action every 8 physics frames (at 60 FPS = 7.5 Hz)
```

**Lower values** (4-6):
- More responsive zombies
- Higher computational cost
- Better for fast-paced combat

**Higher values** (8-12):
- More efficient training
- Slightly laggy responses
- Good for locomotion learning

### Reward Tuning
Edit in `zombie_ai_controller.gd`:
```gdscript
@export var reward_move_toward_player := 0.5
@export var reward_attack_hit := 10.0
@export var reward_maintain_balance := 0.1
@export var penalty_fall := -5.0
@export var reward_pack_coordination := 2.0
```

Adjust these based on what behaviors you want to prioritize.

## Multiplayer Integration

### Single-Player Training Mode
Use `training_environment.tscn` with dummy players for initial training.

### Multiplayer Game Mode
1. Spawn zombies on the server
2. Each zombie has its own AIController3D
3. All controllers connect to the same gdrl service
4. Zombies learn from interactions with real players
5. Server replicates zombie actions to clients

Example multiplayer spawn:
```gdscript
# On server
func spawn_zombie(position: Vector3):
    var zombie = preload("res://scenes/characters/zombie.tscn").instantiate()
    zombie.global_position = position
    add_child(zombie)

    # Zombie automatically connects to gdrl service via Sync node
    # Will start training immediately
```

### Shared Learning Across Servers
If you have multiple game servers, you can:
1. Connect all servers to the same gdrl service
2. Zombies across all servers contribute to shared brain
3. Creates a "hive mind" that learns from all player interactions

## Monitoring Training

### In-Game Indicators
Add UI to show:
- Episode number
- Current reward
- Policy version
- Number of active training agents

### gdrl Service Logs
Your gdrl service should log:
- Episode rewards (should increase over time)
- Policy loss (should decrease)
- Number of connected agents
- Experiences per second

### Expected Behavior

**First 1000 episodes**:
- Zombies stumble, fall, move randomly
- Low rewards, learning basic locomotion

**1000-5000 episodes**:
- Zombies walk steadily
- Begin moving toward players
- Occasional successful attacks

**5000-20000 episodes**:
- Zombies consistently pursue players
- Regular successful attacks
- Begin coordinating in packs

**20000+ episodes**:
- Advanced tactics emerge
- Zombies exploit player weaknesses
- Emergent pack behaviors

## Troubleshooting

### Zombies not moving
- Check Sync node is connected (look for console message)
- Verify gdrl service is running on correct port
- Check firewall isn't blocking port 11008

### Game freezing during training
- Reduce `episode_max_duration` (try 30 seconds)
- Increase `action_repeat` (try 12-16)
- Reduce number of simultaneous zombies

### Zombies learning bad behaviors
- Review reward function for unintended incentives
- Add penalty terms for "cheating" behaviors
- Increase exploration in gdrl service

### Policy not improving
- Check reward signal isn't too sparse
- Increase training batch size in gdrl
- Verify experiences are being collected correctly
- Try normalizing observations/rewards

## Advanced Features

### Curriculum Phases
Use `training_phase` export variable:
```gdscript
@export var training_phase := 1  # 1-5
```

- **Phase 1**: Basic locomotion
- **Phase 2**: Navigation
- **Phase 3**: Player pursuit
- **Phase 4**: Combat
- **Phase 5**: Pack tactics

Start at Phase 1, then manually increase as zombies improve.

### Dynamic Difficulty
Adjust episode length based on performance:
```gdscript
func _on_episode_end():
    if average_reward > threshold:
        episode_max_duration += 10  # Make it harder
```

### Save/Load Trained Brain
Your gdrl service should support:
- Periodic policy checkpoints
- Loading pre-trained policies
- Exporting policies for offline use

## Performance Tips

1. **Limit observation complexity**:
   - Reduce `observation_radius` for distant objects
   - Reduce `num_raycasts` if not needed
   - Reduce `max_players_observed`

2. **Batch policy updates**:
   - Update policy every N episodes, not every episode
   - Reduces communication overhead

3. **Use headless mode for dedicated servers**:
   ```bash
   godot --headless --server game.pck
   ```

4. **Limit maximum zombie count**:
   ```gdscript
   const MAX_TRAINING_ZOMBIES = 20
   ```

## Example Timeline

**Minutes 0-5**: Spawn 5 zombies, they learn to walk
**Minutes 5-15**: Spawn 5 more zombies (10 total), learn pursuit
**Minutes 15-30**: Spawn 10 more zombies (20 total), learn combat
**Minutes 30+**: Full game with 20-30 smart zombies

Players experience zombies getting progressively smarter!

## Next Steps

1. Start your gdrl service
2. Run the training environment
3. Watch zombies learn in real-time
4. Tune rewards based on observed behavior
5. Integrate into multiplayer game
6. Let players face evolving zombie intelligence!

---

**The zombies are learning. Are your players ready?** 🧟‍♂️🧠
