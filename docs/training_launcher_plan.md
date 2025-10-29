# Training Launcher Script - Implementation Plan

## Goal
Create a Python script that synchronizes Godot editor with GDRL server for seamless training workflow.

## Current Pain Points
1. Manual process: Start GDRL → Wait → Start Godot → Hope they connect
2. If either crashes, must manually restart both
3. No automatic reconnection on connection loss
4. No coordinated logging/monitoring
5. Hard to reproduce exact training conditions

## Proposed Solution
A Python launcher script (`train.py` or `launcher.py`) that:

### Core Features
1. **Start GDRL Server**
   - Launch with specified parameters (timesteps, speedup, etc.)
   - Wait for server to be ready (check port 11008)
   - Capture and log GDRL output

2. **Launch Godot**
   - Start Godot editor or exported game
   - Pass scene path as argument
   - Capture and log Godot output

3. **Monitor Processes**
   - Watch both processes for crashes
   - Detect connection loss
   - Auto-restart with configurable policy

4. **Graceful Shutdown**
   - Ctrl+C handler to cleanly stop both
   - Save checkpoints before exit
   - Clean up resources

### Nice-to-Have Features
- **Configuration File**: Save training parameters (timesteps, speedup, scene, etc.)
- **Multiple Profiles**: Different configs for quick test vs long training
- **Connection Health**: Ping/verify GDRL-Godot connection periodically
- **Automatic Logging**: Timestamp all output, save to files
- **Resume Training**: Detect existing checkpoints and resume
- **Visualization**: Optional real-time training metrics display

## Technical Approach

### 1. Process Management
```python
import subprocess
import time
import signal

class ProcessManager:
    def __init__(self):
        self.gdrl_process = None
        self.godot_process = None

    def start_gdrl(self, args):
        # Launch GDRL with subprocess
        # Monitor output for "ready" signal

    def start_godot(self, scene_path):
        # Launch Godot editor or game
        # Pass scene path

    def monitor(self):
        # Check if processes are alive
        # Restart on crash if configured
```

### 2. Connection Verification
```python
import socket

def check_gdrl_ready(port=11008, timeout=30):
    # Try to connect to port 11008
    # Return True when server is accepting connections
```

### 3. Signal Handling
```python
def signal_handler(sig, frame):
    print("Shutting down gracefully...")
    # Send SIGTERM to GDRL
    # Send SIGTERM to Godot
    # Wait for clean exit
    sys.exit(0)

signal.signal(signal.SIGINT, signal_handler)
```

### 4. Configuration
```yaml
# training_config.yaml
training:
  total_timesteps: 5000000
  speedup: 8
  n_parallel: 4

game:
  scene: "res://scenes/game/multiplayer_fps_game.tscn"
  headless: false

monitoring:
  auto_restart_on_crash: true
  connection_check_interval: 10
  log_directory: "training_logs"
```

## Implementation Steps

### Phase 1: Basic Launcher
1. Start GDRL server
2. Wait for port to be open
3. Start Godot
4. Monitor both processes
5. Ctrl+C to stop both

### Phase 2: Robustness
1. Add crash detection
2. Auto-restart policy
3. Connection health checks
4. Proper logging

### Phase 3: Configuration
1. YAML config file
2. Multiple profiles
3. Command-line argument parsing
4. Resume from checkpoint

### Phase 4: Polish
1. Real-time status display
2. Training metrics dashboard
3. Better error messages
4. Documentation

## Usage Examples

### Simple Usage
```bash
python train.py
```

### With Parameters
```bash
python train.py --timesteps 10000000 --speedup 8 --scene game.tscn
```

### Using Config Profile
```bash
python train.py --profile long_training
```

### Resume Training
```bash
python train.py --resume
```

## Dependencies
- Python 3.8+
- `pyyaml` (for config files)
- `psutil` (for process monitoring)
- Standard library: subprocess, socket, signal, argparse

## Notes for Tomorrow
- Decide on script name and location
- Choose configuration format (YAML, JSON, TOML, or command-line only)
- Determine restart policies (always, never, on_connection_loss)
- Consider if we want a simple script or a more robust tool with classes

---

**Goal:** Make training workflow as simple as `python train.py` and let the script handle all the coordination!
