# Player Scoring System - Implementation Plan

## Overview
Comprehensive player scoring system with configurable formula values, lives system, session timer, and end-game score screen.

---

## Phase 1: Data Structure & Configuration

### GlobalGameState Updates (`scripts/global_game_state.gd`)

Add 3 new configuration sections:

#### 1. Game Mechanics Settings
```gdscript
var game_max_time_minutes: float = 45.0
var game_lives: int = 3
# (existing: num_zombies, player_health, weapon_damage, fire_rate)
```

#### 2. RL Training Settings
```gdscript
# (existing zombie AI reward values - keep as-is)
```

#### 3. Player Scoring Formula
```gdscript
var score_kill_points: float = 100.0
var score_danger_kill_multiplier: float = 1.5
var score_damage_dealt_multiplier: float = 0.5
var score_blocks_placed_points: float = 15.0
var score_blocks_destroyed_points: float = 8.0
var score_distance_traveled_multiplier: float = 2.0
var score_unique_areas_points: float = 25.0
var score_engagement_multiplier: float = 0.3  # damage taken
var score_engagement_cap: float = 200.0
var score_survival_bonus_cap: float = 50.0
```

**Update `reset()` method** to include defaults for all new values.

---

## Phase 2: Settings Menu Enhancement

### Create Multi-Tab/Page Structure (`scenes/ui/settings_menu.tscn`)

**Replace single VBoxContainer with TabContainer or page navigation system**

#### Tab 1: "Game Rules"
- Lives: SpinBox (1-10, default 3)
- Max Time: SpinBox (15-180 minutes, default 45)
- Number of Zombies: SpinBox (1-100, default 20)
- Training Phase: SpinBox (1-5, default 3)
- Player Health: SpinBox (10-500, default 100)
- Weapon Damage: SpinBox (1-200, default 25)
- Fire Rate: SpinBox (0.05-2.0s, default 0.15)
- Danger Time Enable: CheckBox
- Normal Time Duration: SpinBox (60-600s, default 240)
- Danger Time Duration: SpinBox (10-300s, default 60)

#### Tab 2: "RL Training"
- (Existing zombie AI reward parameters)
- Reward for player hit
- Reward for player kill
- Reward for block destroyed
- Penalties for falling, etc.

#### Tab 3: "Scoring Formula"
- Kill Points: SpinBox (0-500, default 100)
- Danger Kill Multiplier: SpinBox (1.0-3.0, step 0.1, default 1.5)
- Damage Dealt Multiplier: SpinBox (0-2.0, step 0.1, default 0.5)
- Blocks Placed Points: SpinBox (0-100, default 15)
- Blocks Destroyed Points: SpinBox (0-100, default 8)
- Distance Multiplier: SpinBox (0-10, step 0.5, default 2)
- Unique Areas Points: SpinBox (0-100, default 25)
- Engagement Multiplier: SpinBox (0-1.0, step 0.1, default 0.3)
- Engagement Cap: SpinBox (0-1000, default 200)
- Survival Bonus Cap: SpinBox (0-200, default 50)

**UI Pattern:** Maintain existing HBoxContainer pattern (Label + Control) for consistency

### Update Settings Menu Script (`scripts/ui/settings_menu.gd`)
- Load all new values from GlobalGameState on `_ready()`
- Save all values on "Apply & Save"
- Include new values in "Reset to Defaults"

---

## Phase 3: Player Score Tracking System

### Create PlayerScoreTracker (`scripts/scoring/player_score_tracker.gd`)

```gdscript
class_name PlayerScoreTracker extends Node

# Identity
var player_name: String = ""
var player_id: int = 0

# Metrics
var kills: int = 0
var danger_time_kills: int = 0
var damage_dealt: float = 0.0
var damage_taken: float = 0.0
var blocks_placed: int = 0
var blocks_destroyed: int = 0
var distance_traveled: float = 0.0
var unique_grid_cells: Dictionary = {}  # Vector2i → bool
var time_alive: float = 0.0
var deaths: int = 0

# Tracking
var last_position: Vector3 = Vector3.ZERO
var is_tracking: bool = true
```

**Key Methods:**
- `_physics_process(delta)` - track distance and time
- `on_kill(was_danger_time: bool)` - increment kills
- `on_damage_dealt(amount: float)` - track damage output
- `on_damage_taken(amount: float)` - track engagement
- `on_block_placed()` / `on_block_destroyed()` - track building
- `update_position(pos: Vector3)` - track movement and grid cells
- `calculate_score() -> Dictionary` - compute score with full breakdown
- `reset()` - clear metrics for new game

**Grid Cell Tracking:**
- Divide map into 10×10m cells
- Key: `Vector2i(floor(pos.x / 10), floor(pos.z / 10))`
- Track unique cells visited in dictionary

**Score Calculation:**
```gdscript
func calculate_score() -> Dictionary:
    var combat = (kills * kill_points) + (danger_kills * kill_points * danger_mult) + (damage_dealt * damage_mult)
    var builder = (blocks_placed * placed_pts) + (blocks_destroyed * destroyed_pts)
    var explorer = (distance_traveled * dist_mult) + (unique_cells.size() * area_pts)
    var engagement = min(damage_taken * engage_mult, engage_cap)
    var survival_mult = 1.0 + (min(sqrt(time_alive), survival_cap) / 100.0)

    var total = (combat + builder + explorer + engagement) * survival_mult

    return {
        "total": total,
        "combat": combat,
        "builder": builder,
        "explorer": explorer,
        "engagement": engagement,
        "survival_mult": survival_mult,
        "metrics": { ... }
    }
```

### Integrate into FPSPlayer (`scripts/characters/fps_player.gd`)

**Add ScoreTracker node:**
- Add to fps_player.tscn as child node
- Get reference: `@onready var score_tracker: PlayerScoreTracker = $ScoreTracker`

**Hook up events:**
- `take_damage()` → `score_tracker.on_damage_taken(amount)`
- `shoot()` → if zombie hit → `score_tracker.on_damage_dealt(damage)`
- `die()` → increment deaths, notify session manager
- `_physics_process()` → `score_tracker.update_position(global_position)`

**Connect weapon signals:**
- BlockPlacerWeapon.block_placed → `score_tracker.on_block_placed()`
- BlockPlacerWeapon.block_destroyed → `score_tracker.on_block_destroyed()`

**Connect zombie kills:**
- Zombie emits death signal with killer reference
- Player receives → `score_tracker.on_kill(DangerTimeManager.is_danger_time)`

---

## Phase 4: Game Session Management

### Create GameSessionManager (`scripts/managers/game_session_manager.gd`)

```gdscript
class_name GameSessionManager extends Node

signal session_ended(results: Array[Dictionary])
signal player_life_lost(player_id: int, lives_remaining: int)
signal timer_updated(time_remaining: float)

var session_active: bool = false
var session_start_time: float = 0.0
var session_max_time: float = 0.0  # seconds
var player_lives: Dictionary = {}  # player_id → int
var player_trackers: Dictionary = {}  # player_id → PlayerScoreTracker
```

**Key Methods:**
- `start_session()` - Load config from GlobalGameState, init players
- `_process(delta)` - Update timer, check end conditions
- `register_player(player: Node)` - Add player to session tracking
- `on_player_death(player_id: int)` - Decrement lives, trigger events
- `end_session(reason: String)` - Collect all scores, emit results
- `get_time_remaining() -> float` - For UI

**End Conditions:**
1. Session timer expires (45 min default) → show score screen for all
2. Player dies with 0 lives → show individual score, enter spectate
3. Manual quit from pause menu

### Add to Game Scene (`scenes/game/multiplayer_fps_game.tscn`)
```
[node name="GameSessionManager" type="Node" parent="."]
script = ExtResource("XX_session_manager")
```

**Integration:**
- GameManager spawns players → register with SessionManager
- Player dies → SessionManager.on_player_death()
- Connect to DangerTimeManager for kill context

---

## Phase 5: UI Implementation

### 5.1 Pause Menu Enhancement

**Add Score Section to Pause Menu:**

Show current score calculation:
- **Metrics Display:**
  - Kills: X (Y during Danger Time)
  - Damage Dealt: X
  - Blocks Placed: X / Destroyed: Y
  - Distance Traveled: Xm
  - Unique Areas: X
  - Damage Taken: X
  - Time Alive: MM:SS
  - Deaths: X
  - Lives Remaining: X

- **Score Breakdown:**
  - Combat Score: X pts
  - Builder Score: X pts
  - Explorer Score: X pts
  - Engagement Score: X pts
  - Survival Bonus: ×X.XX
  - **Current Total: X,XXX pts**

- **Session Info:**
  - Time Remaining: MM:SS / MM:SS
  - Lives: X / X

### 5.2 Death Screen (No Lives Remaining)

**Personal Score Screen (`scenes/ui/player_death_score_screen.tscn`):**

```
CanvasLayer
└── ColorRect (background dim)
    └── Panel (centered)
        └── VBoxContainer
            ├── Label "You Died!" (title)
            ├── Label "Final Score: X,XXX pts" (large)
            ├── HSeparator
            ├── GridContainer (metrics, 2 columns)
            ├── HSeparator
            ├── VBoxContainer (score breakdown)
            ├── HSeparator
            └── HBoxContainer (buttons)
                ├── Button "View Score Details"
                └── Button "Start Spectating"
```

**Behavior:**
- Shows immediately on death with 0 lives
- Player must close to enter spectate mode
- Can still open pause menu from spectate

### 5.3 Session End Score Screen

**End Game Screen (`scenes/ui/end_game_score_screen.tscn`):**

```
CanvasLayer
└── ColorRect
    └── Panel
        └── VBoxContainer
            ├── Label "Session Complete!" (title)
            ├── Label "Time: XX:XX / 45:00" (session duration)
            ├── HSeparator
            ├── ScrollContainer (if multiple players)
            │   └── VBoxContainer
            │       ├── PlayerScoreCard (player 1)
            │       ├── PlayerScoreCard (player 2)
            │       └── ...
            └── HBoxContainer
                ├── Button "Return to Menu"
                └── Button "Play Again"
```

**PlayerScoreCard Component:**
- Reusable panel showing one player's results
- Includes: name, total score, metrics, breakdown
- Color-coded accent for top scorer / specialists

### 5.4 Spectate Mode

**Create SpectateCamera (`scripts/camera/spectate_camera.gd`):**

```gdscript
class_name SpectateCamera extends Camera3D

@export var move_speed: float = 10.0
@export var sprint_multiplier: float = 3.0
@export var mouse_sensitivity: float = 0.002

func _physics_process(delta):
    # WASD movement (no collision)
    # Mouse look
    # Shift for sprint
    # Can still open pause menu (Escape)
```

**Instantiate on death:**
- Remove player control
- Create SpectateCamera at death location
- Allow free movement through scene
- Can return to menu via pause menu

---

## Phase 6: Integration Flow

### Game Start
1. Main Menu → Settings → Play
2. Load multiplayer_fps_game.tscn
3. GameSessionManager.start_session()
4. Players spawn → register with SessionManager
5. Timer begins counting down

### During Gameplay
- **Pause Menu (Escape):**
  - Shows current score breakdown
  - Shows lives remaining / time remaining
  - Option to quit to menu

- **Player Death (with lives):**
  - Show "Life Lost! X Lives Remaining"
  - 3 second countdown
  - Respawn at spawn point

- **Player Death (no lives):**
  1. Show personal death score screen
  2. Click "Start Spectating" → enter free camera mode
  3. Can still open pause menu to return to menu

### Session End
- **Timer Expires:**
  1. Show end game score screen (all players ranked)
  2. "Return to Menu" or "Play Again"

- **Manual Quit:**
  - From pause menu → return to main menu
  - Cleans up session state

---

## File Structure

### New Files:
```
scripts/scoring/
  └── player_score_tracker.gd

scripts/managers/
  └── game_session_manager.gd

scripts/camera/
  └── spectate_camera.gd

scenes/ui/
  ├── player_death_score_screen.tscn
  ├── end_game_score_screen.tscn
  └── player_score_card.tscn (reusable component)

scripts/ui/
  ├── player_death_score_screen.gd
  ├── end_game_score_screen.gd
  └── player_score_card.gd
```

### Modified Files:
```
scripts/global_game_state.gd
  - Add game mechanics, scoring formula config

scenes/ui/settings_menu.tscn
  - Convert to TabContainer with 3 tabs

scripts/ui/settings_menu.gd
  - Load/save new settings from all tabs

scenes/characters/fps_player.tscn
  - Add PlayerScoreTracker child node

scripts/characters/fps_player.gd
  - Hook up score tracking events
  - Update pause menu to show score
  - Handle death with 0 lives → score screen
  - Change quit button to return to menu (not app quit)

scripts/characters/zombie.gd
  - Emit death signal with killer reference

scripts/weapons/block_placer_weapon.gd
  - Emit signals for block place/destroy events

scenes/game/multiplayer_fps_game.tscn
  - Add GameSessionManager node

scripts/multiplayer/game_manager.gd
  - Register spawned players with SessionManager
```

---

## Implementation Order

### Phase A: Configuration & Settings (Non-Breaking)
1. Add config variables to GlobalGameState
2. Create TabContainer in settings menu
3. Add all new settings controls
4. Update settings_menu.gd to load/save
5. Test settings persistence

### Phase B: Score Tracking (Backend)
1. Create PlayerScoreTracker class
2. Create GameSessionManager class
3. Add to game scene (disabled initially)
4. Test in isolation

### Phase C: Integration (Breaking Changes)
1. Add ScoreTracker to FPSPlayer
2. Hook up all tracking events
3. Connect zombie kill signals
4. Connect weapon block signals
5. Enable GameSessionManager
6. Test metrics collection

### Phase D: UI & Polish
1. Create score display UI scenes
2. Update pause menu with score section
3. Create death score screen
4. Create session end screen
5. Implement spectate camera
6. Test full game flow

### Phase E: Final Testing
1. Solo gameplay end-to-end
2. Multiplayer with multiple players
3. Edge cases (immediate death, timer edge cases)
4. Settings changes affect scoring correctly
5. Return to menu flow works cleanly

---

## Design Decisions Summary

Based on user clarifications:

✅ **Settings:** Multi-tab structure (Game Rules / RL Training / Scoring Formula)
✅ **Live Score:** Only visible in pause menu, not during active gameplay
✅ **Death Behavior:** Show individual score screen → spectate mode
✅ **Spectate:** Free-floating camera, no collision, WASD + mouse
✅ **Pause Access:** Any player can view score anytime via pause menu
✅ **High Scores:** No persistence during prototype phase
✅ **Difficulty:** No adjustment to scoring based on zombie difficulty

---

## Scoring Formula Reference

```
Combat_Score = (Kills × 100) + (Danger_Kills × 150) + (Damage_Dealt × 0.5)
Builder_Score = (Blocks_Placed × 15) + (Blocks_Destroyed × 8)
Explorer_Score = (Distance_Traveled × 2) + (Unique_Areas × 25)
Engagement_Score = min(Damage_Taken × 0.3, 200)
Survival_Bonus = min(sqrt(Time_Alive_Seconds), 50)

Total_Score = (Combat + Builder + Explorer + Engagement) × (1.0 + Survival_Bonus / 100)
```

All values configurable in Settings → Scoring Formula tab.
