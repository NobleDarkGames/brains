# Contributing to Brains

Thanks for your interest in contributing to Brains! This is a prototype/research project primarily developed among friends, but we welcome bug reports, suggestions, and contributions from the community.

## Project Status

**Important**: This is a prototype for experimentation with reinforcement learning in games, not a production-ready project. Expect rough edges, incomplete features, and ongoing architectural changes.

## Development Setup

### Prerequisites
- **Godot 4.5+** ([Download](https://godotengine.org/download/))
- **Python 3.8+** with pip
- **Git**
- Optional: CUDA-compatible GPU for faster RL training

### Installation

1. **Fork and clone the repository**
   ```bash
   git clone https://github.com/YourUsername/brains.git
   cd brains
   ```

2. **Set up Python virtual environment**
   ```bash
   python3 -m venv .venv
   source .venv/bin/activate  # On Windows: .venv\Scripts\activate
   pip install -r requirements.txt
   ```

3. **Open project in Godot**
   - Launch Godot 4.5+
   - Import the `project.godot` file
   - Let Godot reimport assets (may take a few minutes)

4. **Test the setup**
   - Run `python train.py` in one terminal
   - Press F5 in Godot to run the game
   - Verify GDRL server connects successfully

## Code Standards

### GDScript Guidelines

This project uses **Godot 4.5** syntax - be mindful of version-specific features:

- **Use static typing** where possible:
  ```gdscript
  var health: int = 100
  var speed: float = 5.0
  ```

- **Dictionary key checking**: Use `if 'key' in dict`, NOT `if dict.has('key')`

- **Avoid Python syntax**: No walrus operator (`:=` for assignment), use GDScript conventions

- **Signals and autoloads**: Follow existing patterns for singletons (see `GlobalGameState`, `AudioManager`, etc.)

### Python Guidelines

- Follow PEP 8 style
- Use type hints for function parameters
- Keep RL training scripts modular and documented

### Testing Philosophy

**We do not commit untested code. Ever.**

Before submitting:
1. Test changes in solo mode
2. Verify GDRL server connects and trains properly
3. Check for console errors/warnings
4. If touching multiplayer code, note that it's currently non-functional

## How to Contribute

### Reporting Bugs

Open an issue with:
- **Clear title** describing the bug
- **Steps to reproduce**
- **Expected vs actual behavior**
- **Console output** (Godot output panel and Python terminal)
- **System info** (OS, Godot version, Python version)

Known bugs are tracked in `/docs/KnownBugs.md` - check there first.

### Suggesting Features

Feature requests are welcome! Open an issue with:
- **Use case**: Why this feature would be valuable
- **Proposed implementation** (if you have ideas)
- **Reinforcement learning implications** (if applicable)

Note: As a research project, features that enable interesting RL experiments are prioritized.

### Submitting Code

1. **Create a feature branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```

2. **Make focused commits**
   - One logical change per commit
   - Write clear commit messages describing *why*, not just *what*
   - Follow existing commit message style (see `git log`)

3. **Test thoroughly**
   - Solo mode functionality
   - GDRL server connection
   - No new console errors/warnings

4. **Push and create a Pull Request**
   ```bash
   git push origin feature/your-feature-name
   ```
   - Describe what your PR does and why
   - Reference related issues if applicable
   - Note any areas needing review

### Areas That Need Help

- **Multiplayer fixes**: Currently non-functional, needs server-side AI refactoring
- **ONNX inference**: Infrastructure exists but not implemented
- **Performance optimization**: Procedural generation, physics bottlenecks
- **RL reward tuning**: Experimenting with zombie behavior templates
- **Testing infrastructure**: Unit tests for critical systems

## Project Structure Reference

```
brains/
├── scenes/           # Godot .tscn files (game, characters, UI)
├── scripts/          # GDScript game logic
│   ├── ai/          # Zombie AI controller (RL observations/actions/rewards)
│   ├── characters/  # Player and zombie behavior
│   ├── managers/    # Autoloaded singletons
│   └── multiplayer/ # Network game manager
├── addons/          # Godot RL Agents plugin
├── docs/            # Technical documentation (start here!)
├── train.py         # Python GDRL server launcher
└── sb3_train.py     # Stable-Baselines3 training wrapper
```

Key files to understand:
- `/scripts/ai/zombie_ai_controller.gd` - Core RL logic
- `/docs/RewardsSystem.md` - Complete reward function breakdown
- `/docs/TechnicalSummary.md` - Architecture overview
- `/scripts/global_game_state.gd` - Persistent settings

## Development Tips

### Testing Without Multiplayer

Use **Solo Mode** for testing - multiplayer is currently broken.

### Testing RL Changes

1. Modify reward values in `zombie_ai_controller.gd`
2. Restart `train.py`
3. Run game and observe behavior changes over 10-15 minutes
4. Monitor Python console for episode reward trends

### Using the Test Scene

`claude_test.tscn` is available for isolated testing without GDRL communication overhead.

### Debug Mode

Press `~` (tilde) in-game to toggle debug overlays showing:
- Zombie observations
- Reward values
- Physics states
- Training metrics

## Questions?

Open an issue or discussion! This is a learning project - questions about RL, Godot architecture, or design decisions are welcome.

## License

By contributing, you agree that your contributions will be licensed under the MIT License.

---

**Contact**: josh@nobledarkgames.com
**Project**: https://github.com/NobleDarkGames/brains
