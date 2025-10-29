# Session Boundary Handling in GDRL Training

## Overview

The training system now properly handles game session boundaries, ensuring GDRL is aware when game sessions start and end. This provides clear checkpoint boundaries and optional GDRL restart behavior.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Godot Game                                │
│                                                              │
│  GameSessionManager                                          │
│  ├─ session_started signal                                  │
│  └─ session_ended signal                                    │
│          │                                                   │
│          ▼                                                   │
│  TrainingSessionHandler                                      │
│  └─ Writes training_marker.json                             │
└──────────────────────┬───────────────────────────────────────┘
                       │ Marker file
                       │ (user://training_marker.json)
                       ▼
┌─────────────────────────────────────────────────────────────┐
│                  train.py Python Script                      │
│                                                              │
│  ├─ Monitors marker file                                    │
│  ├─ Detects session_start, session_end                      │
│  ├─ Optionally restarts GDRL                                │
│  └─ Logs session boundaries                                 │
└─────────────────────────────────────────────────────────────┘
```

## Components

### 1. TrainingSessionHandler (Godot)

**Location:** `scripts/environment/training_session_handler.gd`

**Purpose:** Bridges game session events to the training launcher

**Features:**
- Connects to `GameSessionManager` signals
- Writes marker files that `train.py` can monitor
- Auto-checkpoint on session end (configurable)

**Setup:**
Add to your game scene as an autoload or direct child node:
```gdscript
# Add as child of game root
var handler = preload("res://scripts/environment/training_session_handler.gd").new()
add_child(handler)
```

Or set as autoload in Project Settings.

### 2. Session Monitoring (Python)

**Location:** `train.py`

**Features:**
- Monitors `training_marker.json` for session events
- Logs session start/end in console
- Optionally restarts GDRL between sessions
- Configurable via `training_config.json`

## Configuration

### Default Behavior (No Restart)

```json
{
    "training": {
        "port": 11008,
        "speedup": 1,
        "max_episode_steps": 100000,
        "visualization": false
    },
    "game": {
        "mode": "editor",
        "scene": "res://scenes/game/multiplayer_fps_game.tscn",
        "executable": "godot"
    },
    "session": {
        "monitor_sessions": true,
        "restart_gdrl_on_end": false
    }
}
```

**Behavior:**
- ✅ Detects and logs session boundaries
- ✅ GDRL runs continuously across sessions
- ✅ Zombies keep learning without interruption
- ✅ Checkpoints saved automatically (by GDRL)

### With GDRL Restart

```json
{
    "session": {
        "monitor_sessions": true,
        "restart_gdrl_on_end": true
    }
}
```

**Behavior:**
- ✅ Restarts GDRL server when session ends
- ✅ Forces clean episode boundaries
- ✅ New training "run" for each game session
- ⚠️  Training continuity interrupted between sessions

## Use Cases

### Scenario 1: Continuous Learning (Default)

**Goal:** Zombies learn continuously across multiple game sessions

**Config:**
```json
{
    "session": {
        "monitor_sessions": true,
        "restart_gdrl_on_end": false
    }
}
```

**Workflow:**
1. Start training: `python train.py`
2. Play game session 1 (45 minutes) → Session ends
3. Start game session 2 → GDRL still running
4. Zombies continue learning from session 1 experience
5. Repeat...

**Best for:**
- Long-term training campaigns
- Maximizing training efficiency
- Accumulating experience across sessions

### Scenario 2: Isolated Training Runs

**Goal:** Each game session is a separate training run

**Config:**
```json
{
    "session": {
        "monitor_sessions": true,
        "restart_gdrl_on_end": true
    }
}
```

**Workflow:**
1. Start training: `python train.py`
2. Play game session 1 → Session ends
3. GDRL restarts (fresh policy or loads checkpoint)
4. Play game session 2 → Separate training run
5. Repeat...

**Best for:**
- Comparing training runs
- Testing reward changes
- Reproducible experiments

### Scenario 3: Manual Control

**Goal:** Developer controls when GDRL restarts

**Config:**
```json
{
    "session": {
        "monitor_sessions": true,
        "restart_gdrl_on_end": false
    }
}
```

**Workflow:**
1. Start training: `python train.py`
2. Play multiple game sessions
3. When desired, press Ctrl+C
4. Review training metrics
5. Restart: `python train.py` (loads checkpoint)

**Best for:**
- Development and debugging
- Incremental training improvements
- Checkpoint management

## Session Events

### Events Tracked

1. **session_start**
   - Fired when GameSessionManager.start_session() is called
   - Indicates game session beginning
   - Used for logging

2. **session_end**
   - Fired when game session completes (time limit or all players eliminated)
   - Includes final player scores
   - Triggers optional GDRL restart

3. **checkpoint_request**
   - Fired when auto-checkpoint is enabled
   - GDRL should save policy checkpoint
   - Used for logging/awareness

### Marker File Format

**Location:** `~/.local/share/godot/app_userdata/brains/training_marker.json`

**Format:**
```json
{
    "event": "session_end",
    "timestamp": 1698765432.123,
    "time_readable": "2024-10-31 14:30:32",
    "data": [
        {
            "player_id": 1,
            "player_name": "Player 1",
            "score": 15230,
            "lives_remaining": 1
        }
    ]
}
```

## Console Output Examples

### Session Start
```
✓ Game session started
```

### Session End (No Restart)
```
⚠ Game session ended
ℹ Session completed with 2 players
```

### Session End (With Restart)
```
⚠ Game session ended
ℹ Session completed with 2 players
⚠ Restarting GDRL server for new session...
ℹ Stopping GDRL server...
✓ GDRL server stopped
ℹ Starting GDRL Server...
✓ GDRL server restarted successfully
```

## Integration Steps

### 1. Add TrainingSessionHandler to Scene

**Option A: Autoload (Recommended)**
1. Project → Project Settings → Autoload
2. Add `res://scripts/environment/training_session_handler.gd`
3. Name it "TrainingSessionHandler"
4. Enable

**Option B: Manual Add**
1. Open your game scene
2. Add as child of root node:
```gdscript
# In game_manager.gd or similar
func _ready():
    var handler = preload("res://scripts/environment/training_session_handler.gd").new()
    add_child(handler)
```

### 2. Verify GameSessionManager Exists

The system requires `GameSessionManager` to be accessible at `/root/GameSessionManager` or as an autoload. It should already be set up if you're using the game session system.

### 3. Configure and Export

1. Open game Settings menu
2. Navigate to "Training Config" tab
3. Configure GDRL parameters
4. Click "Export Training Config"
5. Verify `training_config.json` created

### 4. Run Training

```bash
python train.py
```

Watch console for session boundary messages!

## Troubleshooting

### "GameSessionManager not found"

**Problem:** TrainingSessionHandler can't find GameSessionManager

**Solution:**
- Ensure GameSessionManager is set up as autoload
- Or accessible at `/root/GameSessionManager`
- Check scene tree structure

### "Marker file not found"

**Problem:** Python script can't find training_marker.json

**Cause:** File written to Godot's `user://` directory

**Solution:**
The script checks these locations:
1. `~/.local/share/godot/app_userdata/brains/training_marker.json`
2. `./training_marker.json` (current directory fallback)

Verify your project name matches "brains" or update the path in `train.py`.

### "Session end not detected"

**Problem:** Session ends but no restart happens

**Check:**
1. Is `monitor_sessions: true` in config?
2. Is `restart_gdrl_on_end: true` if you want restart?
3. Is TrainingSessionHandler added to scene?
4. Are GameSessionManager signals firing? (check console logs)

### "GDRL fails to restart"

**Problem:** GDRL restart fails after session end

**Solutions:**
- Check GDRL is installed and accessible
- Verify port 11008 is available
- Check console for specific error messages
- Try manual restart: stop train.py and restart

## Advanced: Checkpoint Management

GDRL typically handles checkpoints automatically. The session boundary system enhances this by providing clear save points.

### Automatic Checkpoints

GDRL saves checkpoints based on its own configuration (usually every N episodes or time interval). Session boundaries are additional markers.

### Manual Checkpoints

You can trigger checkpoints from Godot:

```gdscript
# In your game code
var handler = get_node("/root/TrainingSessionHandler")
if handler:
    handler.manual_checkpoint()
```

This writes a checkpoint_request marker that train.py logs.

## Performance Considerations

### Marker File Monitoring

- Checked every 2 seconds (low overhead)
- JSON parsing only when file changes
- Minimal impact on training performance

### GDRL Restart Time

- Typically 3-5 seconds
- Game continues running (zombies frozen during restart)
- Connection re-established automatically

## Future Enhancements

Potential improvements:
1. **WebSocket communication** instead of file-based markers
2. **Policy comparison** between sessions
3. **Automatic hyperparameter tuning** based on session results
4. **Training analytics dashboard** showing session-by-session progress
5. **Distributed training** across multiple game instances

## Summary

The session boundary system provides:

✅ **Awareness:** Training launcher knows when game sessions start/end
✅ **Flexibility:** Choose continuous or isolated training
✅ **Checkpoints:** Clear save points aligned with game sessions
✅ **Logging:** Visibility into training session lifecycle
✅ **Control:** Configure restart behavior per use case

This makes long-term training campaigns more manageable and reproducible! 🧟‍♂️🧠
