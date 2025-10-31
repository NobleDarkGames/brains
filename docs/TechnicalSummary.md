# Technical Summary: Reinforcement Learning Architecture

## Overview

Brains uses the **Godot RL Agents** library to enable real-time reinforcement learning within a multiplayer FPS game. The technical architecture separates the RL training process (Python) from the game runtime (Godot), communicating via TCP socket connection. This design allows zombies to learn and improve their behavior while players interact with them.

## Architecture Components

### 1. Godot Game Engine (Game State)

The Godot engine runs the actual game simulation, including:
- Physics simulation at 60 FPS (or accelerated during training)
- Player input handling and FPS controls
- Zombie agent observation collection
- Action execution for zombie movement/attacks
- Reward calculation based on agent behavior

**Key Script**: `addons/godot_rl_agents/sync.gd`
- Manages connection to Python GDRL server
- Collects observations from all `AIController3D` nodes
- Sends observation vectors to Python
- Receives action commands from Python
- Distributes actions back to zombie controllers

### 2. Python GDRL Server (Training Brain)

A separate Python process runs machine learning algorithms:
- Receives observations from Godot zombies
- Runs neural network inference to select actions
- Updates policy networks using reinforcement learning
- Sends chosen actions back to Godot

**Key Script**: `train.py`
- Launches GDRL server process on port 11008
- Manages server lifecycle and reconnection
- Monitors game session boundaries via marker files
- Automatically restarts training between game sessions

### 3. Communication Protocol

**TCP Socket Connection** (Port 11008 default):

```
Godot → Python: Observation vectors + reward signals
Python → Godot: Action commands for each agent
```

**Data Flow Per Physics Step**:
1. Zombie `_physics_process()` collects observations (raycasts, player positions, etc.)
2. `sync.gd` aggregates all zombie observations into batch
3. TCP send: Observation batch → Python
4. Python neural network selects actions
5. TCP receive: Action batch ← Python
6. `sync.gd` distributes actions to zombies
7. Zombies execute actions (move, jump, attack)
8. Repeat next frame

### 4. Zombie AI Controller (`zombie_ai_controller.gd`)

Each zombie has an `AIController3D` node that:

**Observation Collection** (~50+ dimensional vector):
- 360° raycast distances (8 directions × multiple heights)
- Upward raycast for ceiling/platform detection
- Nearest player position (relative coordinates)
- Nearest player velocity
- Multiple player tracking (up to 4 players)
- Self velocity and rotation
- Attack cooldown state
- Map bounds awareness (normalized position within playable area)

**Action Execution** (continuous action space):
- Movement direction (X, Z normalized -1 to 1)
- Rotation target (continuous angle)
- Jump force (0 to 1, scaled to lunge_force)
- Juke/dodge force (lateral evasion)
- Attack trigger (binary on/off)

**Reward Calculation**:
- Distance-to-player delta (rewarding closing distance)
- Attack hits (high reward for successful damage)
- Block destruction (small reward for environmental interaction)
- Penalties for falling, stuck behavior, wasted jumps
- See RewardsSystem.md for full breakdown

### 5. Training Process Lifecycle

**Startup Sequence**:
1. Player launches `train.py` in terminal
2. Python script starts GDRL server listening on port 11008
3. Player launches Godot editor and runs game scene
4. Godot `sync.gd` attempts connection to localhost:11008
5. Handshake establishes protocol version and agent count
6. Training begins: observations flow, actions return

**Runtime Behavior**:
- Godot can run at normal speed (1x) or accelerated (up to 20x) for faster training
- Physics simulation uses `Engine.time_scale` and `Engine.physics_ticks_per_second` multipliers
- Zombies respawn on death to continue training episodes
- Cumulative episode rewards track learning progress

**Session Boundaries**:
- When player quits to main menu, `game_session_ended` marker file is written
- `train.py` detects marker file and restarts GDRL process
- This ensures clean training runs without stale state

**Fault Tolerance**:
- `sync.gd` includes reconnection logic (2-second retry interval)
- If Python crashes, Godot continues in heuristic/random mode
- If Godot closes, Python server waits for reconnection
- Designed for development iteration: restart either side freely

### 6. Sync Node (`sync.gd`) Technical Details

**Initialization**:
```gdscript
func _ready():
    get_tree().set_pause(true)  # Pause game during setup
    _initialize()               # Configure agents and connection
    await get_tree().create_timer(1.0).timeout
    get_tree().set_pause(false) # Resume when ready
```

**Agent Registration**:
- Scans scene tree for all `AIController3D` nodes
- Categorizes agents: training vs. inference vs. heuristic
- Builds action/observation space definitions
- Sends space definitions to Python during handshake

**Frame Synchronization**:
- Waits for observations from all agents
- Batches them into single TCP message
- Blocks until Python responds with actions
- Ensures deterministic lockstep execution

**Speed Control**:
```gdscript
Engine.physics_ticks_per_second = speed_up * 60
Engine.time_scale = speed_up * 1.0
```
- `speed_up = 1.0`: Real-time gameplay
- `speed_up = 10.0`: 10x faster training (600 ticks/sec)
- Higher speeds reduce visual rendering for CPU efficiency

## Key Technical Challenges & Solutions

### Challenge 1: Observation Space Complexity

**Problem**: Zombies need to perceive 3D environment, multiple players, and internal state.

**Solution**: Hierarchical raycast system with multi-height sampling:
- Forward-facing rays (indices 0, 1, 7) sample at 3 heights (0.5m, 1.5m, 2.5m) for detailed obstacle info
- Peripheral rays (indices 2-6) use single height (1.0m) to reduce observation dimensionality
- Upward ray detects overhangs and platforms above
- Player positions normalized relative to zombie and map bounds

### Challenge 2: Action Space Balance

**Problem**: Discrete actions limit fluid movement; continuous actions are harder to learn.

**Solution**: Hybrid continuous action space:
- Movement uses normalized direction vectors (smooth motion)
- Rotation is continuous angle target (natural turning)
- Jump/attack use continuous 0-1 scalars (variable intensity)
- Neural network outputs pass through tanh activation for bounded range

### Challenge 3: Training Stability

**Problem**: Game sessions end/restart, breaking training continuity.

**Solution**: Session monitoring with automatic GDRL restart:
- `train.py` watches for `game_session_ended` marker file
- On detection, terminates old GDRL process and spawns new one
- New process starts fresh (no checkpoint loading implemented yet)
- Godot reconnects seamlessly via retry logic
- **Note**: Training resets each restart - persistence not yet implemented

### Challenge 4: Multiplayer Authority

**Problem**: In multiplayer, which peer calculates rewards and observations?

**Solution**: Server-authoritative AI:
- Zombies always set `set_multiplayer_authority(1)` (server is peer ID 1)
- Only server-side AI controllers send observations to Python
- Actions execute on server, replicated to clients via Godot's built-in sync
- Prevents multiple conflicting training signals from clients

## Development Workflow

**For Developers Extending This Game**:

1. **Modifying Observations**: Edit `zombie_ai_controller.gd` → `get_obs()` function
   - Add new sensors (e.g., detect ammo pickups)
   - Update `_obs_space_training` to match new vector size
   - Python side automatically adapts via handshake

2. **Modifying Actions**: Edit `zombie_ai_controller.gd` → `set_action()` function
   - Parse action vector elements
   - Apply to zombie physics/state
   - Update `_action_space_training` dictionary

3. **Modifying Rewards**: Edit `zombie_ai_controller.gd` → `get_reward()` function
   - Calculate new reward components
   - Tune reward weights in exported variables
   - Test in-game: watch `RewardTracker` UI for debugging

4. **Training Tuning**:
   - Edit `GlobalGameState.gd` to adjust `training_speedup` (acceleration)
   - Edit `training_port` if running multiple instances
   - Use `sb3_train.py` for Stable-Baselines3 algorithms (PPO, SAC, etc.)

5. **Monitoring Training**:
   - Python console shows episode rewards and training stats
   - Godot debug overlay (`F3`) shows live reward accumulation
   - TensorBoard logs (if configured in Python) visualize learning curves

## Dependencies

**Godot Side**:
- Godot 4.3+ (GDScript 2.0 syntax)
- Godot RL Agents addon (included in `addons/`)

**Python Side**:
- Python 3.8+
- `godot-rl` package (install via pip)
- Machine learning framework (Stable-Baselines3 recommended)
- NumPy, PyTorch/TensorFlow (depending on algorithm)

## Configuration Files

**training_config.json** (generated by Godot):
```json
{
  "training": {
    "port": 11008,
    "speedup": 1,
    "max_episode_steps": 100000
  },
  "game": {
    "mode": "editor",
    "scene": "res://scenes/game/multiplayer_fps_game.tscn"
  },
  "session": {
    "monitor_sessions": true,
    "restart_gdrl_on_end": true
  }
}
```

**GlobalGameState.gd** (persistent settings):
- Stores all training parameters as Godot autoload singleton
- `save_user_settings()` writes to `user://game_settings.cfg`
- Survives scene changes and restarts

## Performance Considerations

**Training Speed**:
- 20 zombies × 60 FPS × 10x speedup = 12,000 agent steps/second
- Each step requires TCP round-trip (~1-2ms on localhost)
- Neural network inference is batched for efficiency
- Bottleneck is typically Godot physics, not network or ML

**Memory Usage**:
- Each zombie stores ~1KB observation history
- Godot scene tree holds all physics state (~100MB typical)
- Python ML model size varies (10MB for small networks, 100MB+ for large)

**Network Tolerance**:
- Local connection (localhost) has minimal latency
- Remote training possible but not recommended (latency hurts reactivity)
- Designed for development: training on same machine as gameplay

## Future Technical Enhancements

- **MultiplayerSpawner integration**: Proper replication for networked zombies
- **ONNX inference mode**: Export trained model, run without Python (faster, deployable)
- **Curriculum learning automation**: Automatically adjust difficulty as agents improve
- **Distributed training**: Multiple Godot instances → single Python coordinator
