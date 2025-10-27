# RL Zombie FPS - Setup Guide

## Overview
This project uses **Godot RL Agents** to train zombie enemies via reinforcement learning to hunt and attack players in a multiplayer FPS environment.

## Prerequisites

### 1. Godot Engine
- Download and install **Godot 4.3** (standard version, not .NET)
- Download from: https://godotengine.org/download/

### 2. Python Environment
Create a Python virtual environment and install dependencies:

```bash
# Create virtual environment
python -m venv venv

# Activate (Linux/Mac)
source venv/bin/activate

# Activate (Windows)
venv\Scripts\activate

# Install godot-rl and dependencies
pip install godot-rl
pip install stable-baselines3[extra]
pip install torch
```

### 3. Godot RL Agents Plugin

#### Option A: Asset Library (Recommended)
1. Open Godot Editor
2. Go to `AssetLib` tab at top
3. Search for "Godot RL Agents"
4. Download and install the plugin
5. Enable it in `Project -> Project Settings -> Plugins`

#### Option B: Manual Installation
```bash
cd addons
git clone https://github.com/edbeeching/godot_rl_agents_plugin.git godot_rl_agents
```

Then enable in `Project -> Project Settings -> Plugins`

## Project Structure

```
rl-zombie-fps/
├── addons/
│   └── godot_rl_agents/          # RL plugin
├── scenes/
│   ├── characters/
│   │   ├── zombie.tscn            # Zombie character scene
│   │   └── player.tscn            # Player character
│   └── environment/
│       └── training_environment.tscn  # Training arena
├── scripts/
│   ├── ai/
│   │   └── zombie_ai_controller.gd    # Main RL controller
│   ├── characters/
│   │   ├── zombie.gd                  # Zombie character logic
│   │   └── player_dummy.gd            # Training dummy player
│   └── environment/
│       └── sync_manager.gd            # Handles Python<->Godot sync
├── python_training/
│   ├── train_zombie.py            # Training script (SB3)
│   └── test_model.py              # Test trained models
└── trained_models/                # Exported ONNX models
```

## Training Workflow

### Phase 1: Basic Locomotion Training

1. **Start Godot with Training Scene**
   - Open `scenes/environment/training_environment.tscn` in Godot
   - Ensure the sync node is configured
   - Click "Run" to start the scene (it will wait for Python)

2. **Run Training Script**
   ```bash
   source venv/bin/activate  # If not already activated
   cd python_training
   python train_zombie.py --phase 1 --env-path ../
   ```

3. **Monitor Training**
   - Training will run in Godot editor
   - Watch zombie learning to walk in real-time
   - TensorBoard logs: `tensorboard --logdir logs/`

4. **Export Model**
   - After training completes, model saved to `trained_models/zombie_phase1.zip`
   - Export to ONNX: `python export_to_onnx.py --model trained_models/zombie_phase1.zip`

### Phase 2+: Advanced Training

Follow the curriculum:
- Phase 1: Basic locomotion (walk forward, maintain balance)
- Phase 2: Navigation (move to targets, avoid obstacles)
- Phase 3: Player pursuit (chase moving target)
- Phase 4: Combat (attack when in range)
- Phase 5: Pack tactics (coordinate with other zombies)

## Configuration

### Zombie AI Parameters
Edit `scripts/ai/zombie_ai_controller.gd`:
- `max_speed`: Maximum movement speed
- `attack_range`: Distance to trigger attacks
- `observation_radius`: How far zombie can "see"
- `action_frequency`: Hz for RL decisions (default 10)

### Training Hyperparameters
Edit `python_training/train_zombie.py`:
- `total_timesteps`: Training duration
- `learning_rate`: PPO learning rate
- `n_steps`: Steps per policy update
- `batch_size`: Training batch size

## Multiplayer Integration

### Server-Side Inference
1. Export trained model to ONNX format
2. Load model in multiplayer server scene
3. Zombies run inference server-side for consistency
4. Replicate zombie actions to clients

### Testing Locally
```bash
# Terminal 1: Start server
godot --headless --server

# Terminal 2: Start client
godot --connect localhost
```

## Troubleshooting

### Godot doesn't connect to Python
- Ensure sync node port matches Python script (default 11008)
- Check firewall isn't blocking localhost connections
- Verify Godot RL Agents plugin is enabled

### Training is slow
- Reduce physics timestep in training environment
- Use headless mode: `godot --headless training_environment.tscn`
- Export environment and run as executable for 8x+ speedup

### Zombies learn to "cheat"
- Review reward function for unintended incentives
- Add penalty terms for unrealistic behaviors
- Use reference motion imitation rewards
- Increase exploration noise during training

## Next Steps

1. Run Phase 1 training to verify setup
2. Tune reward function based on initial results
3. Progress through curriculum phases
4. Integrate trained models into multiplayer game
5. Implement continuous learning system

## Resources

- Godot RL Agents Docs: https://github.com/edbeeching/godot_rl_agents
- Tutorial: https://huggingface.co/learn/deep-rl-course/en/unitbonus3/godotrl
- Stable Baselines3 Docs: https://stable-baselines3.readthedocs.io/
