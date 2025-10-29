# GDRL Training Workflow

## Simple 3-Step Workflow

### Step 1: Start GDRL Manager
```bash
# In terminal (from project root)
python train.py

# Note: Script will auto-find .venv/bin/gdrl
# No need to activate venv!
```

### Step 2: Open Godot Editor
Keep the editor open and running.

### Step 3: Play Game Scene
Press F6 (or click Play Scene) in Godot Editor to start training!

## What Happens

```
┌─────────────────────────────────────────┐
│  Terminal: train.py                     │
│  ✓ GDRL server started                  │
│  ✓ Waiting for Godot connection...      │
└─────────────────────────────────────────┘
                  ▲
                  │ Port 11008 (GDRL listens)
                  │
┌─────────────────────────────────────────┐
│  Godot Editor                           │
│  • You press F6 to play scene           │
│  • Sync node connects to GDRL           │
│  • GameSessionManager starts session    │
│  • Zombies begin training!              │
└─────────────────────────────────────────┘
                  │
                  │ Marker file (on session end)
                  ▼
┌─────────────────────────────────────────┐
│  Terminal: train.py                     │
│  ✓ Game session started                 │
│  ✓ Zombies training!                    │
│  ...                                     │
│  ⚠ Game session ended                   │
│  ⚠ Restarting GDRL for new session...   │
│  ✓ GDRL ready for next game!            │
└─────────────────────────────────────────┘
```

## Session Restart Behavior

**By default:** GDRL restarts when game session ends

- ✅ Clean training boundaries per game session
- ✅ Fresh start for each playthrough
- ✅ Easy to compare different sessions

**To disable restart:**
```bash
python train.py --no-restart
```
- Continuous learning across multiple sessions
- Zombies keep improving between games

## Quick Commands

```bash
# Basic usage
python train.py

# Fast training (8x speed)
python train.py --speedup 8

# Don't restart GDRL between sessions
python train.py --no-restart

# Use custom config
python train.py --config my_config.json

# Help
python train.py --help
```

## Configuration

Edit `training_config.json` (or export from Settings menu):

```json
{
    "training": {
        "port": 11008,
        "speedup": 1,
        "max_episode_steps": 100000,
        "visualization": false
    },
    "session": {
        "monitor_sessions": true,
        "restart_gdrl_on_end": true
    }
}
```

## Console Output

### When you start train.py:
```
============================================================
Starting GDRL Server
============================================================

ℹ Command: gdrl --env=gdrl --speedup=1 --max_episode_steps=100000
ℹ Port: 11008
ℹ Speed up: 1x
✓ GDRL process started
✓ Port 11008 is ready!
✓ GDRL server is ready!

============================================================
GDRL Server Running
============================================================

ℹ Keep your Godot Editor running
ℹ Start your game scene to begin training
ℹ Monitoring game session boundaries
⚠ GDRL will restart on session end
ℹ Press Ctrl+C to stop GDRL server
```

### When you play the game scene:
```
✓ Game session started - zombies training!
```

### When game session ends:
```
⚠ Game session ended
ℹ Session completed with 1 players
✓ Winner: Player 1 with 15230 points
⚠ Restarting GDRL server for new session...
ℹ Stopping GDRL server...
✓ GDRL server stopped

============================================================
Starting GDRL Server
============================================================

✓ GDRL server restarted - ready for next session
```

### When you press Ctrl+C:
```
⚠ Received shutdown signal...

============================================================
Shutting Down
============================================================

ℹ Stopping GDRL server...
✓ GDRL server stopped
ℹ You can now close Godot Editor if desired
✓ Shutdown complete
```

## Troubleshooting

### "gdrl command not found"
```bash
# Activate venv
source .venv/bin/activate

# Verify
which gdrl
```

### "Port 11008 timeout"
```bash
# Check if port is in use
lsof -i :11008

# Kill existing process
kill -9 <PID>

# Try again
python train.py
```

### "No session detected"
Make sure:
1. TrainingSessionHandler is added as autoload
2. GameSessionManager exists in your scene
3. You're playing the actual game scene (not a test scene)

### "Zombies not training"
Check:
1. GDRL server is running (train.py terminal)
2. Godot Editor has Sync node in scene
3. Zombies have AIController3D nodes
4. Console shows "session started" message

## Tips

### For Development
```bash
# Realtime, easy observation
python train.py --speedup 1
```

### For Fast Training
```bash
# 8x speed
python train.py --speedup 8
```

### For Long Sessions
```bash
# No restart, continuous learning
python train.py --speedup 4 --no-restart
```

### For Experiments
```bash
# Restart between sessions for clean comparisons
python train.py  # (default behavior)
```

## Workflow Summary

1. **Terminal 1:** Run `python train.py` (leave it running)
2. **Godot Editor:** Keep open, play scene whenever ready
3. **Play game:** Press F6, zombies train automatically
4. **Game ends:** GDRL restarts (or continues if --no-restart)
5. **Play again:** Press F6 again, repeat!
6. **Stop training:** Ctrl+C in terminal

That's it! Much simpler than the old loop script. 🚀

## See Also

- `TRAINING_LAUNCHER_GUIDE.md` - Detailed documentation
- `docs/SESSION_BOUNDARY_HANDLING.md` - Technical architecture
- `REALTIME_TRAINING_SETUP.md` - Initial GDRL setup guide
