# Training Launcher Guide

## Overview

The `train.py` script automates the process of launching and managing GDRL server + Godot game for AI training sessions. It eliminates manual restarts and synchronization issues.

## Setup

### Prerequisites

1. **Python 3.8+** with godot-rl installed in your venv:
   ```bash
   source .venv/bin/activate
   pip install godot-rl
   ```

2. **Godot RL Agents Plugin** installed in your project (see REALTIME_TRAINING_SETUP.md)

3. **Training Config exported** from the game's Settings menu

## Quick Start

### Method 1: Use Settings Menu (Recommended)

1. **Launch the game** in Godot Editor
2. **Open Settings menu** (ESC key)
3. **Navigate to "Training Config" tab**
4. **Configure your training parameters:**
   - **Port**: GDRL server port (default: 11008)
   - **Speed up**: Training speed multiplier (1 = realtime, 8 = 8x faster)
   - **Max Episode Steps**: Maximum steps per training episode
   - **Visualization**: Enable GDRL visualization (slower but useful for debugging)

5. **Click "Export Training Config"** button
   - This creates `training_config.json` in your project root

6. **Run the training launcher:**
   ```bash
   python train.py
   ```

### Method 2: Manual Configuration

Create `training_config.json` manually:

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
    }
}
```

Then run:
```bash
python train.py
```

## Usage

### Basic Usage

```bash
# Use exported config or default settings
python train.py
```

### Command-Line Overrides

```bash
# Launch in editor mode
python train.py --editor

# Launch exported game
python train.py --exported

# Launch headless (no graphics)
python train.py --headless

# Override speedup
python train.py --speedup 8

# Override scene
python train.py --scene res://scenes/tests/training_environment.tscn

# Use custom config file
python train.py --config my_training.json
```

### Combined Options

```bash
# Fast training with exported game
python train.py --exported --speedup 8

# Debug training with visualization
python train.py --editor --speedup 1
```

## Workflow

1. **Launcher starts GDRL server**
   - Waits for port 11008 to be ready
   - Shows server output

2. **Launcher starts Godot**
   - Connects to GDRL server automatically
   - Zombies begin training

3. **Training runs**
   - Monitor console output for episodes/rewards
   - Press **Ctrl+C** to stop

4. **Graceful shutdown**
   - Stops both processes cleanly
   - Saves checkpoints

## Crash Handling

If GDRL or Godot crashes, you'll be prompted:

```
What would you like to do?
  1 - Restart both processes
  2 - Stop everything and exit
```

Choose:
- **1** to automatically restart and resume training
- **2** to stop and investigate the issue

## Configuration Reference

### Training Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `port` | int | 11008 | GDRL server port |
| `speedup` | int | 1 | Training speed multiplier (1-32) |
| `max_episode_steps` | int | 100000 | Max steps before episode timeout |
| `visualization` | bool | false | Enable GDRL visualization window |

### Game Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `mode` | string | "editor" | Launch mode: "editor", "exported", "headless" |
| `scene` | string | "res://scenes/game/multiplayer_fps_game.tscn" | Scene to load |
| `executable` | string | "godot" | Godot executable path |

## Training Tips

### For Development (Slow, Observable)
```json
{
    "training": {
        "speedup": 1,
        "visualization": true
    },
    "game": {
        "mode": "editor"
    }
}
```

### For Fast Training (Production)
```json
{
    "training": {
        "speedup": 8,
        "visualization": false
    },
    "game": {
        "mode": "headless"
    }
}
```

### For Testing Rewards
```json
{
    "training": {
        "speedup": 4,
        "max_episode_steps": 10000
    },
    "game": {
        "mode": "editor"
    }
}
```

## Troubleshooting

### "gdrl command not found"
```bash
# Activate your venv
source .venv/bin/activate

# Verify installation
which gdrl
```

### "Port 11008 timeout"
- Check if another GDRL instance is running: `lsof -i :11008`
- Kill existing process: `kill -9 <PID>`
- Try again

### "Godot executable not found"
Edit `training_config.json`:
```json
{
    "game": {
        "executable": "/path/to/godot"
    }
}
```

### Zombies not training
1. Check console for connection messages
2. Verify Sync node exists in scene
3. Confirm zombie AIController3D nodes are set up
4. Check GDRL server is receiving observations

## Integration with Settings Menu

### Adding Training Config Tab to UI

**Note:** The script code is ready, but you need to add UI elements in Godot Editor:

1. **Open** `scenes/ui/settings_menu.tscn`
2. **Add a new tab** named "Training Config" to the TabContainer
3. **Add these controls** to the new tab:

   ```
   VBoxContainer
   ├── PortContainer (HBoxContainer)
   │   ├── Label ("GDRL Port:")
   │   └── PortSpinBox (SpinBox, min=1024, max=65535, value=11008)
   ├── SpeedupContainer (HBoxContainer)
   │   ├── Label ("Speed Multiplier:")
   │   └── SpeedupSpinBox (SpinBox, min=1, max=32, value=1)
   ├── MaxStepsContainer (HBoxContainer)
   │   ├── Label ("Max Episode Steps:")
   │   └── MaxStepsSpinBox (SpinBox, min=1000, max=1000000, value=100000)
   ├── VizContainer (HBoxContainer)
   │   ├── Label ("Visualization:")
   │   └── VizCheckBox (CheckBox)
   └── ExportButton (Button, text="Export Training Config")
   ```

4. **Save the scene**

The script will now be able to:
- Load training settings when opening Settings menu
- Save training settings when clicking Apply
- Export config file when clicking Export button

## Examples

### Scenario 1: Quick Training Session

```bash
# 1. Configure in game
# 2. Export config from Settings menu
# 3. Run training
python train.py --speedup 4

# 4. Stop with Ctrl+C when satisfied
```

### Scenario 2: Overnight Training

```bash
# 1. Set up headless config
# 2. Run with high speedup
python train.py --headless --speedup 16

# 3. Let it run overnight
# 4. Check results in the morning
```

### Scenario 3: Debug Rewards

```bash
# 1. Adjust rewards in Settings menu
# 2. Export config
# 3. Run with visualization
python train.py --editor --speedup 1

# 4. Observe zombie behavior
# 5. Adjust rewards and repeat
```

## Comparison: Old vs New Workflow

### Old Workflow
```bash
# Terminal 1
while true; do
  gdrl --env=gdrl --viz --speedup=1 --max_episode_steps=100000
done

# Terminal 2
# Manually launch Godot
# Hope they connect
# If either crashes, restart both manually
```

### New Workflow
```bash
# 1. Configure in game UI
# 2. One command
python train.py

# Done! Automatic synchronization and crash handling
```

## Next Steps

1. **Add UI elements** to settings_menu.tscn (see "Adding Training Config Tab" above)
2. **Test the launcher** with different configurations
3. **Share training configs** with your team (version control the JSON files)
4. **Automate long training runs** with cron/systemd if needed

## Session Boundary Handling

The training system now properly handles game session start/end events!

### How It Works

1. **TrainingSessionHandler** (Godot) monitors GameSessionManager signals
2. **Writes marker files** when sessions start/end
3. **train.py monitors** marker files and reacts accordingly

### Configuration

Add to `training_config.json`:
```json
{
    "session": {
        "monitor_sessions": true,
        "restart_gdrl_on_end": false
    }
}
```

**Options:**
- `monitor_sessions: true` → Log session boundaries (default)
- `restart_gdrl_on_end: true` → Restart GDRL when game session ends

### Use Cases

**Continuous Learning (Default):**
```json
{"session": {"restart_gdrl_on_end": false}}
```
- Zombies learn across multiple game sessions
- GDRL runs continuously
- Best for long-term training

**Isolated Training Runs:**
```json
{"session": {"restart_gdrl_on_end": true}}
```
- Each game session = separate training run
- Clean boundaries between sessions
- Best for experiments and comparisons

### Console Output

When sessions start/end, you'll see:
```
✓ Game session started
⚠ Game session ended
ℹ Session completed with 2 players
```

With restart enabled:
```
⚠ Restarting GDRL server for new session...
✓ GDRL server restarted successfully
```

### Setup

Add TrainingSessionHandler to your game:

**As autoload (recommended):**
1. Project → Project Settings → Autoload
2. Add `res://scripts/environment/training_session_handler.gd`
3. Name: "TrainingSessionHandler"

**See:** `docs/SESSION_BOUNDARY_HANDLING.md` for full documentation

## Support

If you encounter issues:
1. Check console output for error messages
2. Verify all prerequisites are installed
3. Try with default config first
4. Check REALTIME_TRAINING_SETUP.md for GDRL setup
5. See SESSION_BOUNDARY_HANDLING.md for session management

Happy training! 🧟‍♂️🧠
