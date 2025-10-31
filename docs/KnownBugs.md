# Known Bugs & Issues

## Critical Issues

### 1. GDRL Sync Desynchronization

**Severity**: High
**Impact**: Training halts, requires manual restart
**Status**: Known issue

**Description**:
The Godot-Python GDRL sync can lose synchronization if one side crashes or exits without properly writing marker files. When this occurs:
- The surviving process waits indefinitely for communication
- No automatic recovery mechanism exists
- Both processes must be manually restarted to resync

**Reproduction**:
- Force-quit Godot without allowing session cleanup
- Kill `train.py` process abruptly (Ctrl+C during critical operation)
- System crash or power loss during active training

**Workaround**:
Restart both Godot and `train.py` manually when sync is lost.

**Fault Tolerance (Implemented)**:
- `sync.gd` includes reconnection logic (2-second retry interval)
- Python server waits for reconnection
- Both sides attempt to handle temporary disconnects
- However, if marker files aren't written properly, manual restart required

---

### 2. Multiplayer Not Working

**Severity**: High (for multiplayer mode)
**Impact**: Multiplayer mode non-functional
**Status**: Needs extensive fixes

**Description**:
Multiplayer mode is currently not working despite partial fixes. One player spawning bug was recently addressed (commit 25aaf7a), but many issues remain:
- Players may still overlap or duplicate
- Client-server synchronization unreliable
- Game state inconsistent between host and clients
- Sessions don't properly track multiple players

**Missing Infrastructure**:
- No `MultiplayerSpawner` node (manual spawning instead of Godot 4 best practice)
- No `MultiplayerSynchronizer` for player position/rotation replication
- Zombie AI authority not tested in multiplayer context
- Session manager not designed for multiple concurrent players
- Extensive logic still duplicated client-side that should be server-only

**Status**: Multiplayer requires major architectural work before it's usable. Solo mode only recommended for now.

---

## High Priority Issues

### 3. Zombies Spawning Inside Dynamic Structures

**Severity**: Medium
**Impact**: Zombies stuck, unable to participate in gameplay
**Status**: Partially mitigated, not fully solved

**Description**:
Zombie spawner occasionally places zombies inside player-built blocks or procedurally generated structures:
- Zombie spawns inside solid GridMap cell
- Physics collision prevents movement
- Zombie receives `penalty_stuck` continuously
- May eventually despawn from falling through floor or timeout

**Reproduction**:
- Build a large structure (10x10x3 blocks)
- Wait for zombie spawn cycle
- 5-10% chance zombie spawns inside structure volume

**Current Mitigation** (in `zombie_spawner.gd`):
- Spawn position validation checks for existing GridMap cells
- Physics raycast detects solid ground before placement
- Multiple spawn attempts (3-5) before giving up
- Minimum distance from structures enforced (5m)

**Why It Still Happens**:
- Validation runs at spawn time, but blocks placed AFTER validation passes
- Player can build blocks ON TOP of spawning zombie (race condition)
- StructureBuilder places blocks during `_deferred_build()` which may overlap late-spawning zombies

**Potential Solutions**:
1. Add 0.5-second buffer after StructureBuilder finishes before zombie spawning
2. Implement zombie "unstuck" teleport if stationary for >5 seconds
3. Use Area3D collision detection instead of single-point raycasts
4. Spawn zombies only in validated "safe zones" calculated at level start

---

## Medium Priority Issues

### 4. No Model Persistence (By Design)

**Severity**: None
**Impact**: Training resets between sessions
**Status**: Intended behavior (for now)

**Description**:
Trained neural network models are not saved to disk. When `train.py` exits or crashes:
- All learned zombie behavior is lost
- Next session starts from random untrained policy
- No continuity between training runs

**This is intentional**: The core gameplay mechanic is that zombies start fresh and learn during each game session. Players face enemies that adapt in real-time rather than pre-trained opponents.

**Future Consideration**:
Model persistence may be added as an optional "hard mode" feature where zombies remember previous sessions, but the default experience is designed around fresh agents learning from scratch each game.

**Current Workaround** (for testing):
Keep `train.py` running continuously across multiple game sessions if you want to observe long-term learning across sessions. The GDRL server retains the model in memory.

---

### 5. Block Types Only Available Via Upgrade

**Severity**: None (working as designed)
**Impact**: Cannot place wood/stone directly
**Status**: Feature complete

**Description**:
The block building system works as follows:
- Players can only place cardboard blocks (type 0) initially
- Wood and stone blocks are created by upgrading cardboard blocks via long-press
- Long-press upgrade mechanic is fully functional (raycasts, progress bar, all working)
- Blocks upgrade: Cardboard (1 HP) → Wood (3 HP) → Stone (5 HP)

**This is intentional design**: Forcing upgrades creates tactical gameplay:
- Quick cardboard walls during combat
- Upgrade to wood/stone when you have time to fortify
- Resource management (ammo for blocks vs. time for upgrading)

Not a bug - the upgrade system is complete and working correctly.

---

### 6. Fall-Off-Map Detection Edge Cases

**Severity**: Low
**Impact**: Rare player/zombie respawn issues
**Status**: Mostly works, occasional glitches

**Description**:
`GameConstants.FALL_OFF_MAP_Y` threshold (default -10) triggers respawn when entities fall off map edge. However:
- Zombies sometimes fall through procedural structures (gap in floor)
- Players can get wedged between blocks and fall slowly without triggering threshold
- Respawn position may still be over void if spawn point invalid

**Current Implementation**:
```gdscript
if global_position.y < GameConstants.FALL_OFF_MAP_Y:
    _respawn()
```

**Issues**:
- No recovery if respawn point is also invalid
- Slow fall (sliding down wall) may never trigger threshold
- Zombies receive massive `penalty_fall` but don't respawn (death loop)

**Potential Fix**:
- Add time-based fallback: if Y < 0 for >3 seconds, force respawn
- Validate respawn points have solid ground below
- Use physics collision layers to detect "out of bounds" zones

---

## Low Priority / Known Limitations

### 7. Training Dummies Don't Respawn

**Severity**: None (intended behavior)
**Impact**: Training dummies are finite resource
**Status**: Working as designed

Training dummies (`is_training_dummy = true`) are one-time use and `queue_free()` on death. This is intentional for curriculum learning:
- Early zombies practice on dummies (easy targets)
- Once dummies consumed, zombies must engage real players
- Prevents exploit farming (zombies attacking dummies indefinitely)

Not a bug, but may confuse developers expecting respawn like regular dummies.

---

### 8. UI Not Optimized for Ultrawide/4K

**Severity**: None (prototype UI)
**Impact**: UI scaling issues on extreme resolutions
**Status**: Not prioritized

UI layouts assume 1920x1080 base resolution:
- Text may be tiny on 4K displays
- Elements may overflow on ultrawide (21:9)
- No dynamic scaling implemented

Workaround: Adjust `Window > Stretch > Mode` in project settings or resize window.

---

### 9. Audio Desynchronization During Training Speedup

**Severity**: None (cosmetic)
**Impact**: Sound effects play at wrong pitch when training accelerated
**Status**: Won't fix

When `training_speedup = 10.0`:
- `Engine.time_scale = 10.0` affects AudioStreamPlayer pitch
- Gunshots, footsteps, zombie sounds play 10x faster and higher pitched
- Creates comical chipmunk effect

Not actually a bug, just consequence of time scaling. Music is on separate bus and unaffected.

---

## Code Quality Issues

### 10. Inconsistent Error Handling

**Severity**: Low
**Impact**: Cryptic error messages
**Status**: Technical debt

Many functions use:
```gdscript
if not node:
    push_warning("Node not found")
    return
```

Instead of:
```gdscript
assert(node != null, "Critical node missing - check scene structure")
```

Makes debugging harder when things fail silently. Not a runtime bug, but maintenance issue.

---

### 11. Magic Numbers Throughout Codebase

**Severity**: Low
**Impact**: Hard to tune values
**Status**: Ongoing refactoring

Some hardcoded values should be constants:
- `zombie_spawner.gd`: spawn radius = 80.0 (should be configurable)
- `structure_builder.gd`: zone_size = 50 (should be in GameConstants)
- Various UI positions hardcoded instead of anchoring

Gradually being moved to `GlobalGameState` or `GameConstants` as needed.

---

## Reporting New Bugs

When reporting issues:

1. **Describe exact steps to reproduce**
2. **Include Godot console output** (F3 debug overlay)
3. **Note Python console output** if GDRL-related
4. **Specify game mode** (solo, host, client)
5. **List any non-default settings** changed
6. **Check if issue occurs in clean project** (delete user://game_settings.cfg)

Most bugs are related to:
- GDRL sync timing
- Multiplayer authority confusion
- Physics collision edge cases
- Race conditions during scene loading

Test in solo mode first to isolate multiplayer-specific issues.

---

## Future Improvements

Not bugs, but areas needing attention:

- **Automated testing**: No unit tests or integration tests exist
- **Performance profiling**: No optimization for 50+ zombie scenarios
- **Network code hardening**: Multiplayer needs packet loss handling
- **Save system**: No progress persistence beyond training models
- **Settings validation**: Can set invalid values (e.g., -10 zombies)

This is a prototype. Production use would require significant hardening.
