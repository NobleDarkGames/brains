# Brains

> A (toy, unpublishable) multiplayer* FPS where zombies learn to hunt you using reinforcement learning

[![Godot Engine](https://img.shields.io/badge/Godot-4.5+-blue.svg)](https://godotengine.org/)
[![Python](https://img.shields.io/badge/Python-3.8+-green.svg)](https://www.python.org/)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

(Multiplayer not fully functional yet)

## VERY BLATANT AI DISCLAIMER
The entire purpose of starting this project was to try out agentic coding. This particular project used generative AI extensively, as that was literally the purpose. It just turned out so fun, we decided to publish. 

## What Makes This Different?

Traditional zombie games have predictable AI. Brains flips that on its head: **the zombies learn from you in real-time**. Every death teaches them. Every tactic you use trains them to counter it. A few minutes into a game session, and you'll begin to see what that means.

- **Real-time reinforcement learning** powered by Godot RL Agents
- **Emergent behavior**: Zombies discover flanking, pack coordination, and vertical pursuit through training
- **Danger Time cycles**: Inspired by 7 Days to Die, we have a repeating time cycle with extra zombie aggression that just happens to accelerate learning
- **Dynamic environment**: Procedurally generated structures (block placement and upgrade system) with player-buildable defenses
- **Solo or co-op**: Face the learning horde alone or with friends (when multiplayer works)

## How It Works

Brains uses a **Godot + Python architecture** where:

1. **Godot** runs the FPS game (physics, rendering, player controls)
2. **Python GDRL server** runs machine learning algorithms (neural networks, training)
3. **TCP socket** connects them in real-time (~60 observations/actions per second per zombie)

Zombies aren't programmed to chase you—they're **rewarded for getting closer**. They aren't told to attack—they **discover attacks earn high rewards**. The behavior emerges from ~14 tunable reward signals.

```
Player shoots zombie from distance -> Zombie receives penalty for ranged damage
Zombie learns: "Getting shot from far away is bad"
Next time: Zombie uses cover, zigzags, rushes to close distance
```

## Screenshots & Gameplay

*(Coming soon - add screenshots of gameplay, procedural structures, Danger Time, and zombie behavior)*

## Installation

### Prerequisites

- **Godot 4.5+** ([Download](https://godotengine.org/download/))
- **Python 3.8+** with pip
- **Git** for cloning

### Quick Start

1. **Clone the repository**
   ```bash
   git clone https://github.com/NobleDarkGames/brains.git
   cd brains
   ```

2. **Set up Python environment**
   ```bash
   python3 -m venv .venv
   source .venv/bin/activate  # On Windows: .venv\Scripts\activate
   pip install -r requirements.txt
   ```

3. **Start the training server**
   ```bash
   python train.py
   ```
   Leave this running in a terminal. You should see:
   ```
   [✓] GDRL Server started on port 11008
   [✓] Waiting for Godot to connect...
   ```

4. **Open in Godot**
   - Launch Godot Engine
   - Click "Import" and select the `project.godot` file
   - Press F5 to run the game

5. **Play!**
   - Choose **Play Solo** for single-player
   - Choose **Host Game** for multiplayer server (in progress)
   - Choose **Join Game** to connect to a hosted game (in progress)

## Controls

| Action | Key/Button |
|--------|-----------|
| Move | WASD |
| Look | Mouse |
| Sprint | Shift |
| Jump | Space |
| Shoot | Left Click with Weapon equipped|
| Place Block | Left Click with Block Placer equipped|
| Upgrade Block | Hold Left Click with Block Placer equipped |
| Pause Menu | Escape |
| Toggle Debug | ~ (tilde) |

## Game Modes

### Solo Mode
Face 20 (or more!) dynamically learning zombies alone. Watch them improve from wandering aimlessly to coordinated hunters over a 45-minute session. If you can survive that long.

### Multiplayer (Non Funcitonal)
**Note**: Core multiplayer code exists, but currently not funtional enough to use due to training logic being tied to the player server-side

## The Danger Time System

Every 4 minutes of normal gameplay, **Danger Time** activates for 60 seconds:
- ALL zombies become aware of ALL players (added to "aggro list")
- This drastically increases the interaction the agents have with players, drastically increasing their learning
- Intense combat = 5-10x more training data

This accelerates zombie learning dramatically. By the 5th Danger Time, expect coordinated pack attacks and intelligent flanking. If you make it that long.

## Configuration

Settings are exposed in-game under **Settings Menu**:
- Zombie count (5-50, default 20)
- Player health (50-200 HP, default 100)
- Weapon damage (10-50 per shot, default 25)
- Danger Time duration (30s-5min, default 60s)
- **All 14 RL reward values** for tuning zombie behavior
- Includes "brain templates" for prebuilt reward packs that emphasize certain types of behavior

Or edit directly in `scripts/global_game_state.gd`.

## Documentation

Comprehensive technical documentation in `/docs`:

- **[GameSummary.md](docs/GameSummary.md)** - Game design, mechanics, Danger Time
- **[TechnicalSummary.md](docs/TechnicalSummary.md)** - RL architecture, Godot-Python sync, training pipeline
- **[RewardsSystem.md](docs/RewardsSystem.md)** - Complete breakdown of all reward components with tuning guide
- **[LevelDesign.md](docs/LevelDesign.md)** - Procedural structures, block system, training dummies
- **[KnownBugs.md](docs/KnownBugs.md)** - Known issues, limitations, workarounds

## Project Structure

```
brains/
├── scenes/           # Godot scene files (.tscn)
│   ├── game/        # Main game scene
│   ├── characters/  # Player and zombie prefabs
│   └── ui/          # Menus and HUD
├── scripts/         # GDScript game logic
│   ├── ai/          # Zombie AI controller (RL observations/actions)
│   ├── characters/  # Player/zombie behavior
│   ├── multiplayer/ # Network game manager
│   └── managers/    # Danger Time, sessions, audio
├── addons/          # Godot RL Agents plugin
├── docs/            # Technical documentation
├── train.py         # Python training server launcher
└── sb3_train.py     # Stable-Baselines3 training script
```

## Training Your Own Agents

Want to experiment with custom zombie behavior?

1. **Adjust rewards** in `scripts/ai/zombie_ai_controller.gd`:
   ```gdscript
   @export var reward_attack_hit := 20.0      # Increase for more aggression
   @export var penalty_ranged_damage := 1.5   # Decrease for fearless zombies
   ```

2. **Restart training** to apply changes
3. **Monitor learning** via Python console output showing episode rewards
4. **Iterate** based on observed behavior

See [RewardsSystem.md](docs/RewardsSystem.md) for reward tuning strategies.

## Known Limitations

- Multiplayer needs extensive work before it's working at all
- No model persistence (zombies reset each session by design, but we may add some save/load behavior)
- GDRL sync can desync if one process crashes
- Procedurally generated structures may sometimes trap zombies or dummies

See [KnownBugs.md](docs/KnownBugs.md) for full details, but there are lots of bugs big and small that need attention

## Tech Stack

| Component | Technology |
|-----------|-----------|
| Game Engine | Godot 4.5+ (GDScript) |
| RL Framework | Godot RL Agents (TCP socket) |
| ML Library | Stable-Baselines3 (PPO) |
| Neural Network | PyTorch |
| Language | GDScript + Python 3.8+ |

## Contributing

This is a prototype/research project among friends, but suggestions and bug reports welcome! Open an issue or PR.

## License

MIT License - see [LICENSE](LICENSE) for details.

## Credits

- Built with [Godot Engine](https://godotengine.org/)
- RL integration via [Godot RL Agents](https://github.com/edbeeching/godot_rl_agents)
- Danger Time concept inspired by [7 Days to Die](https://7daystodie.com/)

## FAQ

**Q: Why do zombies just jump around stupidly at first?**

A: They're learning from scratch! Each zombie is a newborn with *absolutely no idea* how *anything* works.  Give them 5-10 minutes of training data (with a Danger Time or two) and you'll see dramatic improvement.

**Q: Can I save trained zombie models?**

A: Not yet. The core mechanic is zombies learning fresh each session. Model persistence may be added as optional "hard mode" or something down the line.

**Q: Why Python + Godot instead of pure Godot?**

A: Modern RL requires neural networks and gradient descent, which Python libraries (PyTorch, TensorFlow) handle efficiently. Godot handles the game simulation.

**Q: How much does this differ from scripted AI?**

A: Completely. Scripted AI follows rules: "IF see player THEN chase." RL AI discovers strategies: "IF taking ranged damage THEN use cover AND close distance quickly." The behavior emerges from giving the agent rewards and pentalties for certain actions, it's not pre-programmed.

---

**Ready to test your survival skills against learning zombies? Clone and play!**
