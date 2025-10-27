We are building a multiplayer first person shooter game in Godot.  The key feature of this game is that the enemies, representing zombies, use Godot RL Agents to learn with reinforcement learning using a GDRL server running in the background.

This is a prototype for use among a small number of friends, so we do not need to worry about production level security or performance, but we want to follow Godot best practices using Godot version 4.0 and up.

Do not waste processing time generating markdown documentation.  Summarize information and instructions into the normal response text.

## Current State (Oct 27, 2025)

**Working Features:**
- Main menu with solo/host/join options
- First-person player controller with WASD + mouse controls
- 20 RL-trained zombie agents that connect to GDRL server
- Multiplayer synchronization (MultiplayerSynchronizer on players and zombies)
- Network spawning (MultiplayerSpawner for zombies)
- RPC-based combat system (players shoot zombies, zombies attack players)
- Real-time training during multiplayer gameplay (brief lag acceptable)

**Architecture:**
- Server/host owns and trains all zombies
- Each player owns themselves (peer-authoritative)
- Combat via RPC with authority validation
- Minimal sync (20-30 Hz, no prediction/lag compensation)
- Training pauses game briefly during updates (acceptable for friends)

**Key Files:**
- scenes/game/multiplayer_fps_game.tscn - Main game scene
- scripts/characters/fps_player.gd - Player controller
- scripts/characters/zombie.gd - Zombie character
- scripts/ai/zombie_ai_controller.gd - RL agent (extends AIController3D)
- scripts/debug_sync.gd - Fixed GDRL sync (uses await process_frame)

**Known Issues/Limitations:**
- Training causes 0.5-2 sec lag spikes every 10-30 seconds (acceptable)
- No client prediction or lag compensation (friends-only prototype)
- Join server hardcoded to localhost (can be changed in main_menu.gd)  


