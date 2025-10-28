# UI System Implementation & Debugging

## Fullscreen Settings (project.godot:23-29,83-88)

### Display Settings
- **Mode**: Fullscreen exclusive (mode=3)
- **Resolution**: 1920x1080
- **VSync**: Disabled (vsync_mode=0) for maximum FPS performance
- **Resizable**: Enabled for windowed mode fallback

### Rendering Settings (FPS Optimized)
- **Renderer**: Forward+ (already configured)
- **MSAA**: 2x (good balance of quality/performance)
- **FXAA**: Enabled (screen_space_aa=1) for edge smoothing
- **Texture Filter**: Trilinear (default_texture_filter=3)

## UI Systems Implemented

### 1. Player Health Bars
**Location**: scenes/characters/fps_player.tscn, scripts/characters/fps_player.gd

**Features**:
- Screen-space HUD element (bottom-left corner)
- Color-coded health bar (red → orange → yellow)
- Real-time updates via `health_changed` signal
- Shows current/max health numerically

**Implementation**:
- CanvasLayer-based UI in player HUD
- Custom ColorRect for fill bar with dynamic width
- Signal-driven updates in `_update_health_bar()` function

### 2. Enemy Health Bars
**Location**: scenes/characters/zombie.tscn, scripts/characters/zombie.gd

**Features**:
- World-space billboarded sprites above zombie heads
- SubViewport + ProgressBar for clean rendering
- Color transitions: green → orange → red
- Updates on damage and reset

**Implementation**:
- Sprite3D with billboard mode at 2.8m height
- 200x20px SubViewport with ProgressBar
- StyleBoxFlat for rounded corners and colors
- Connected to `health_changed` signal

### 3. Reward Tracking System
**Location**: scripts/ui/reward_tracker.gd, scripts/ui/reward_graph.gd

**Features**:
- Aggregates rewards from all AI agents per episode
- Real-time line graph visualization (top-right, 400x250px)
- Auto-scaling Y-axis based on reward range
- Displays up to 100 data points with grid lines
- Shows episode count and data point count

**Implementation**:
- **RewardTracker**: Manages episode aggregation
  - Auto-registers all zombie AI controllers
  - Waits for episode completion from all agents
  - Calculates mean reward per episode
  - Emits `episode_completed` signal

- **RewardGraph**: Custom Control node for visualization
  - Hand-drawn line graph using `_draw()` method
  - PackedVector2Array for efficient point storage
  - Dynamic color-coded graph line
  - Grid overlay for readability

## GDRL Integration Analysis

### Episode Flow in GDRL
1. **Training Loop** (sync.gd:189-215):
   - Agents perform actions
   - Rewards calculated via `get_reward()`
   - Done flags checked via `get_done_from_agents()`
   - When done=true, sync system triggers reset

2. **Reset Mechanism** (sync.gd:521-524):
   ```gdscript
   func _reset_agents(agents = all_agents):
       for agent in agents:
           agent.needs_reset = true
   ```

3. **AIController Response** (zombie_ai_controller.gd:75-78):
   ```gdscript
   if needs_reset:
       reset()
   ```

4. **Episode Signal** (zombie_ai_controller.gd:533-536):
   ```gdscript
   if episode_number > 0:  # Skip episode 0 (GDRL handshake)
       episode_ended.emit(episode_reward, episode_number)
   episode_number += 1
   ```

### Issue Found & Fixed: Timing & Initial Reset

**Root Cause Identified**:
The initial episode (episode 0) is triggered by GDRL's handshake process BEFORE RewardTracker has a chance to register and connect to signals.

**Timeline observed**:
1. GDRL handshake → triggers initial `_reset_agents()` → all agents emit episode 0 ended
2. 2 seconds later → RewardTracker registers → connects to signals
3. Episode 0 data is lost!

**Solution Applied**:
1. **Skip Episode 0 Signal** (zombie_ai_controller.gd:533): Episode 0 is just the GDRL handshake initialization, not a real training episode. We now skip emitting the signal for episode_number == 0.

2. **Faster Registration** (reward_tracker.gd:30): Reduced wait time from 2.0s to 0.5s since zombies spawn immediately during scene _ready().

3. **Debug Logging**: Extensive logging at each step to diagnose future issues:
   - AI controller episode end
   - RewardTracker agent registration
   - RewardTracker episode aggregation
   - RewardGraph data reception

### Debug Logging Added

**AI Controller** (zombie_ai_controller.gd:535-537):
```gdscript
print("[AI Controller] ", zombie_name, " episode ", episode_number, " ended. Reward: ", episode_reward)
```

**RewardTracker** (reward_tracker.gd:58,67,73,93):
```gdscript
print("[RewardTracker] Connected to agent: ", agent.get_parent().name, " episode_ended signal")
print("[RewardTracker] Agent episode ended: reward=", episode_reward, " episode=", episode_number)
print("[RewardTracker] Episodes completed: ", agent_episode_ends.size(), "/", total_agents)
print("[RewardTracker] Episode ", current_episode, " completed. Mean reward: ", mean_reward)
```

**RewardGraph** (reward_graph.gd:55):
```gdscript
print("[RewardGraph] Adding data point: Episode ", episode, " Reward: ", reward)
```

## Testing the System

### To verify the reward tracking works:

1. **Start GDRL training server**:
   ```bash
   gdrl
   ```

2. **Launch game with training mode**:
   ```bash
   godot --path /home/user/dev/brains
   ```

3. **Expected console output**:
   ```
   [RewardTracker] Connected to agent: Zombie episode_ended signal
   [RewardTracker] Connected to agent: @CharacterBody3D@2 episode_ended signal
   ...
   [RewardTracker] Registered 10 agents
   [RewardTracker] Connected to RewardGraph

   (Episode 0 is skipped - it's just GDRL handshake)

   [AI Controller] Zombie episode 1 ended. Reward: 42.5
   [RewardTracker] Agent episode ended: reward=42.5 episode=1
   [RewardTracker] Episodes completed: 1/10
   ...
   [RewardTracker] Episodes completed: 10/10
   [RewardTracker] Episode 1 completed. Mean reward: 38.7
   [RewardGraph] Adding data point: Episode 1 Reward: 38.7
   ```

4. **Visual confirmation**:
   - Player health bar in bottom-left corner
   - Zombie health bars floating above heads (billboarded)
   - Reward graph in top-right corner showing line progression
   - Graph should start populating after first real episode (episode 1)

## Expected Behavior

- **Episode Duration**: Controlled by `reset_after` (default: 999999999 = continuous)
- **Episode End Triggers**:
  - Zombie falls off map (Y < -10.0)
  - `done` flag set to true
  - `needs_reset` triggered by sync system

- **Reward Updates**: Every physics frame via `get_reward()`
- **Episode Reward**: Accumulated sum of all frame rewards
- **Graph Updates**: Once per episode completion (all agents)

## Files Modified

1. **project.godot** - Fullscreen & rendering settings
2. **scripts/ai/zombie_ai_controller.gd** - Episode tracking & signals
3. **scripts/characters/zombie.gd** - Health bar integration
4. **scripts/characters/fps_player.gd** - Player health bar
5. **scenes/characters/zombie.tscn** - World-space health bar UI
6. **scenes/characters/fps_player.tscn** - Player HUD health bar
7. **scenes/game/multiplayer_fps_game.tscn** - UI system integration
8. **scripts/ui/reward_tracker.gd** - NEW: Episode aggregation
9. **scripts/ui/reward_graph.gd** - NEW: Graph visualization

## Next Steps

If the graph still doesn't show data after these changes:
1. Check console for debug messages showing signal flow
2. Verify zombies are being spawned (check `[RewardTracker] Registered X agents`)
3. Confirm episodes are ending (check `[AI Controller] ... episode Y ended`)
4. Verify tracker is receiving signals (check `[RewardTracker] Agent episode ended`)
5. Check if graph is receiving data (check `[RewardGraph] Adding data point`)

The debug logging will pinpoint exactly where the data flow breaks.
