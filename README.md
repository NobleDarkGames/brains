# Brains - Real-Time Learning Zombie FPS

A multiplayer first-person shooter where **zombie enemies learn in real-time** during gameplay using reinforcement learning. Zombies train while players are in the world, continuously improving their hunting and attacking strategies.

## 🧠 Core Concept

Unlike traditional offline RL training, this project implements **real-time, continuous learning**:

- Zombies learn **during active gameplay** (not as a separate training phase)
- All zombies share a **single brain** (policy) but act independently
- Experiences from all zombies contribute to **collective learning**
- Policy updates happen in real-time as players fight
- Zombies genuinely **get smarter** over time

## 🏗️ Architecture

```
┌─────────────────────────────────────────┐
│         Godot Game (Real-time)          │
│                                         │
│  Zombie 1 ──┐                          │
│  Zombie 2 ──┼─→ Shared Observations    │
│  Zombie 3 ──┤   Individual Actions     │
│  Zombie N ──┘                          │
│              │                          │
│         Sync Node (Port 11008)         │
└──────────────┼──────────────────────────┘
               │
         ┌─────▼──────┐
         │   gdrl     │  ← Your RL service
         │  Service   │
         │            │
         │  Shared    │  - Aggregates all experiences
         │  Policy    │  - Updates single brain
         │  (Brain)   │  - Distributes to all zombies
         └────────────┘
```

### Key Design Points

1. **Shared Brain**: One policy trained by all zombies, used by all zombies
2. **Independent Execution**: Each zombie observes and acts independently
3. **Continuous Episodes**: Short episodes (30-60s) prevent game freezes
4. **Respawn on Death**: Zombies respawn immediately to continue learning
5. **No Offline Training**: Training IS gameplay

## 📁 Project Structure

```
rl-zombie-fps/
├── scenes/
│   ├── characters/
│   │   ├── zombie.tscn                    # RL-controlled zombie
│   │   └── player_dummy.tscn              # Training target
│   └── environment/
│       ├── training_environment.tscn      # Single zombie + player
│       └── multiplayer_training.tscn      # Multiple zombies (shared brain demo)
├── scripts/
│   ├── ai/
│   │   └── zombie_ai_controller.gd        # RL controller (observations/actions/rewards)
│   ├── characters/
│   │   ├── zombie.gd                      # Zombie physics, health, combat
│   │   └── player_dummy.gd                # Dummy player for training
│   └── environment/
│       └── training_sync.gd               # Sync node manager
├── SETUP.md                               # Installation guide
├── REALTIME_TRAINING_SETUP.md             # Detailed real-time training guide
└── README.md                              # This file
```

## 🚀 Quick Start

### 1. Install Godot RL Agents Plugin

**Via AssetLib** (recommended):
1. Open Godot Editor → **AssetLib** tab
2. Search "Godot RL Agents" → Install
3. **Project → Project Settings → Plugins** → Enable

**Or manually**:
```bash
cd addons
git clone https://github.com/edbeeching/godot_rl_agents_plugin.git godot_rl_agents
```

### 2. Set Up Sync Node

1. Open `scenes/environment/training_environment.tscn`
2. Select the **Sync** node
3. If it's not the proper RL Agents Sync node:
   - Delete it
   - Add Child Node → Search "Sync" (from plugin)
   - Configure:
     - **Port**: `11008`
     - **Action Repeat**: `8`
     - **Speed Up**: `1`

### 3. Start Your gdrl Service

```bash
# Your gdrl service on port 11008
./gdrl_service --port 11008
```

Your service should:
- Accept connections from multiple agents (all zombies)
- Maintain a shared policy
- Aggregate experiences from all zombies
- Broadcast policy updates

### 4. Run the Game

Click **Play** in Godot Editor or run exported executable.

Zombies will:
- Connect to your gdrl service automatically
- Start collecting experiences immediately
- Learn from interactions with players
- Share knowledge with all other zombies

## 🎮 Zombie AI

### Observations (`zombie_ai_controller.gd:get_obs()`)

Each zombie observes:
- **Self state** (13 values): position, velocity, rotation, health, attack cooldown, balance
- **Players** (7 × 4 = 28 values): relative positions, distances, directions of nearest 4 players
- **Obstacles** (8 values): raycast distances for collision avoidance
- **Pack** (6 values, Phase 5 only): nearest zombie for coordination

**Total**: 49 values (Phase 1-4) or 55 values (Phase 5)

### Actions (`zombie_ai_controller.gd:set_action()`)

Zombies control:
- **Movement X/Z**: Continuous directional movement
- **Rotation**: Continuous turning
- **Jump**: Binary (threshold at 0.5)
- **Attack**: Binary (threshold at 0.5)

### Rewards (`zombie_ai_controller.gd:get_reward()`)

- `+0.5` per meter closer to players
- `+10.0` for successful attack
- `+0.1` per step maintaining balance
- `+2.0` for pack coordination (Phase 5)
- `-5.0` for falling down
- `-0.2` for getting stuck

### Episodes

Episodes end when:
- **Timeout**: `episode_max_duration` seconds (default 60s)
- **Death**: Zombie health reaches 0
- **Fall**: Zombie falls off map

On episode end:
- Experiences sent to gdrl service
- Zombie immediately respawns
- New episode begins
- Continuous learning!

## 📊 Training Phases

Use `training_phase` export variable to focus learning:

```gdscript
@export var training_phase := 1  # Set in zombie scene
```

- **Phase 1**: Basic Locomotion (walk without falling)
- **Phase 2**: Navigation (move to targets)
- **Phase 3**: Player Pursuit (chase moving players)
- **Phase 4**: Combat (attack when in range)
- **Phase 5**: Pack Tactics (coordinate with other zombies)

Start at Phase 1, increase as zombies improve.

## 🎯 Configuration

### Episode Duration

In `zombie_ai_controller.gd`:
```gdscript
@export var episode_max_duration := 60.0  # Seconds
```

**Shorter** (20-30s):
- More frequent updates
- Better for early learning
- Less game freeze risk

**Longer** (60-120s):
- More experience per episode
- Better for testing
- Use once policy is stable

### Action Frequency

In Sync node:
```gdscript
action_repeat = 8  # RL action every 8 physics frames (~7.5 Hz at 60 FPS)
```

### Reward Weights

In `zombie_ai_controller.gd`:
```gdscript
@export var reward_move_toward_player := 0.5
@export var reward_attack_hit := 10.0
@export var reward_maintain_balance := 0.1
@export var penalty_fall := -5.0
@export var reward_pack_coordination := 2.0
```

Adjust to emphasize desired behaviors!

## 🌐 Multiplayer Integration

### Server-Side Training

```gdscript
# On server
func spawn_zombie(position: Vector3):
    var zombie = preload("res://scenes/characters/zombie.tscn").instantiate()
    zombie.global_position = position
    zombie.continuous_training = true  # Enable respawning
    add_child(zombie)

    # Zombie automatically connects to gdrl service via Sync node
    # Starts learning immediately from player interactions
```

### Shared Learning Across Servers

Connect multiple game servers to the same gdrl service:
- Zombies from Server A, B, C all contribute experiences
- Single shared brain learns from all servers
- Updates distributed to all zombies everywhere
- **Hive mind** that learns from global player population!

### Progressive Difficulty

```gdscript
# Spawn different phases as difficulty tiers
func spawn_zombie_tier(tier: int):
    var zombie = preload("res://scenes/characters/zombie.tscn").instantiate()

    match tier:
        1: zombie.ai_controller.training_phase = 2  # Bronze: Navigation
        2: zombie.ai_controller.training_phase = 3  # Silver: Pursuit
        3: zombie.ai_controller.training_phase = 4  # Gold: Combat
        4: zombie.ai_controller.training_phase = 5  # Platinum: Pack tactics

    add_child(zombie)
```

## 📈 Expected Learning Curve

**First 1000 episodes** (~30 minutes):
- Zombies stumble, fall frequently
- Random movement
- Learning basic balance

**1000-5000 episodes** (~2-3 hours):
- Steady walking
- Beginning to track players
- Occasional successful attacks

**5000-20000 episodes** (~6-12 hours):
- Consistent player pursuit
- Regular successful attacks
- Beginning pack coordination

**20000+ episodes** (12+ hours):
- Advanced tactics
- Exploit player weaknesses
- Emergent pack behaviors
- **Actually scary zombies!**

## 🔧 Troubleshooting

### Zombies not moving
- ✅ Check gdrl service is running on port 11008
- ✅ Verify Sync node is configured correctly
- ✅ Check Godot console for connection messages
- ✅ Ensure firewall isn't blocking port

### Game freezing
- ⚙️ Reduce `episode_max_duration` to 30 seconds
- ⚙️ Increase `action_repeat` to 12-16
- ⚙️ Limit number of simultaneous zombies (start with 5-10)

### Zombies learning exploits
- 🎛️ Review reward function for unintended incentives
- 🎛️ Add penalties for unrealistic behaviors
- 🎛️ Increase exploration in gdrl service

### Policy not improving
- 📊 Check rewards aren't too sparse (add dense intermediate rewards)
- 📊 Normalize observations/rewards in gdrl
- 📊 Increase batch size or learning rate
- 📊 Verify experiences are being collected

## 📖 Documentation

- **[SETUP.md](SETUP.md)**: Detailed installation and configuration
- **[REALTIME_TRAINING_SETUP.md](REALTIME_TRAINING_SETUP.md)**: Complete real-time training guide with architecture details

## 🎓 Key Insights

### Why Real-Time Training?

**Traditional approach**: Train offline → Export model → Deploy
- Fixed behavior after deployment
- Can't adapt to player strategies
- Requires retraining and redeployment

**Real-time approach**: Train during gameplay
- ✨ Continuous adaptation to players
- ✨ Emergent behaviors from real interactions
- ✨ Players experience evolving difficulty
- ✨ No separate training infrastructure needed

### Shared Brain vs. Individual Learning

**Shared Brain** (our approach):
- All zombies contribute to one policy
- Collective intelligence
- Faster learning (more experiences)
- Consistent behavior patterns

**Individual Learning** (alternative):
- Each zombie has own policy
- More diverse behaviors
- Slower learning per zombie
- More memory/compute required

We chose **shared brain** for faster learning and coordinated pack tactics!

## 🚧 Future Enhancements

- [ ] Curriculum auto-progression (automatically advance phases)
- [ ] Dynamic episode duration based on performance
- [ ] Visual indicators of zombie "intelligence level"
- [ ] Save/load brain snapshots
- [ ] Multi-objective rewards (stealth vs. aggression)
- [ ] Hierarchical policies (strategy + execution)
- [ ] Meta-learning across game sessions

## 📝 License

MIT License - Use freely in your projects!

## 🙏 Credits

- Built with [Godot Engine](https://godotengine.org/)
- RL integration via [Godot RL Agents](https://github.com/edbeeching/godot_rl_agents)
- Inspired by research on real-time opponent modeling and curriculum learning

---

**The zombies are learning. Your players will never be safe.** 🧟‍♂️🧠💀
