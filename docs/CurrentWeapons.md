# Current Weapons System

## Overview

Brains features a modular weapon system with four distinct tools that players can equip and switch between during gameplay. Each weapon serves a different tactical purpose in surviving against the learning zombie horde.

## The Weapons

### 1. Stick (Melee Weapon)

**Type**: Close-range melee
**Class**: `MeleeWeapon` (extends `Weapon`)
**Script**: `scripts/weapons/melee_weapon.gd`

**How It Works**:
The stick is your fallback melee weapon for close-quarters combat when you're out of ammo or cornered.

**Mechanics**:
- **Swing Animation**: 0.3-second swing arc from right to left (90-degree rotation)
- **Hit Detection**: Uses an `Area3D` collision zone that activates only during the swing
- **Damage Application**: On contact with zombie, applies damage via RPC call (default 10 damage)
- **Multi-Hit Prevention**: Tracks hit targets per swing to prevent hitting the same zombie multiple times
- **Cooldown**: Fire rate determined by weapon resource data

**Attack Sequence**:
1. Player clicks attack button
2. Weapon enters swing state (`_is_swinging = true`)
3. Hit collision area enables for duration of swing
4. Visual animation plays (position lerps from start to end offset with rotation)
5. Any zombie entering hit area during swing takes damage once
6. Swing completes, collision disables, targets list clears

**Tactical Use**:
- Last resort when out of rifle ammo
- Requires getting dangerously close to zombies
- Lower damage than rifle but no ammo cost
- Risk vs. reward: Higher danger but conserves ammunition

---

### 2. Rifle (Primary Weapon)

**Type**: Hitscan ranged weapon
**Class**: `RifleWeapon` (extends `Weapon`)
**Script**: `scripts/weapons/rifle_weapon.gd`

**How It Works**:
The rifle is your primary zombie-killing tool, using instant raycast detection to hit targets at range.

**Mechanics**:
- **Raycast Detection**: Instant line-of-sight check from camera position
- **Range**: 300 meters (configurable in weapon data)
- **Damage**: 25 damage per shot (default, configurable)
- **Ammo System**: Consumes 1 ammo per shot from player inventory
- **Collision Mask**: `0xFFFFFFFF` (detects all layers - critical for reliable zombie hits)
- **Fire Rate**: 0.15 seconds default cooldown between shots

**Attack Sequence**:
1. Player clicks attack → checks ammo in inventory
2. Raycast fires from camera position forward
3. Excludes player from collision check
4. If hit result exists:
   - Spawns impact marker at hit position
   - If target is in "zombies" group, calls `take_damage_rpc()` on zombie
   - Emits signals for visual feedback (crosshair flash, hit effects)
5. Consumes 1 ammo from inventory
6. Triggers weapon recoil animation

**Code Philosophy**:
This weapon's code includes a critical comment: *"EXACT COPY of working shoot() code from fps_player.gd"*. The raycast logic was extracted from proven working player code and should not be modified unless absolutely necessary. The `0xFFFFFFFF` collision mask was the key to making zombie detection reliable.

**Tactical Use**:
- Primary combat weapon for most situations
- Effective at range (300m)
- Requires ammo management
- Higher damage than melee
- Safe distance from zombies compared to melee

---

### 3. Rifle (Test Version)

**Type**: Hitscan ranged weapon (variant)
**Class**: `RifleWeapon` (same as above)
**Resource**: `rifle_resource.tres` (separate config)

**How It Works**:
This is a second rifle configuration using the same `RifleWeapon` class but with different weapon resource parameters. Currently it's not remarkably different from the primary rifle, but exists as a testbed for weapon variants.

**Purpose**:
- **Testing Ground**: Allows experimenting with different fire rates, damage values, and ranges without modifying the primary rifle
- **Future Expansion**: Can be customized into distinct variants such as:
  - Sniper rifle (higher damage, slower fire rate, longer range)
  - SMG (lower damage, faster fire rate, shorter range)
  - Burst rifle (fires 3-round bursts)
  - Scoped rifle (different zoom behavior)

**Current State**:
Mechanically identical to the primary rifle. Differentiation comes entirely from the weapon resource configuration file. Change damage, fire rate, range, recoil, or other parameters in `rifle_resource.tres` to experiment with variants.

**Tactical Use**:
Same as primary rifle currently. Intended for future weapon variety.

---

### 4. Block Placer (Builder Tool)

**Type**: Construction tool / defensive weapon
**Class**: `BlockPlacerWeapon` (extends `Weapon`)
**Script**: `scripts/weapons/block_placer_weapon.gd`

**How It Works**:
The block placer is a multi-function tool that allows players to build defensive structures, destroy blocks, and upgrade placed blocks from cardboard → wood → stone.

**Mechanics**:

#### **Block Placement (Quick Click)**:
- Player aims at empty space or existing block face
- Quick click (< 0.1 seconds held) places a cardboard block
- If clicking on existing block, places adjacent to that block's face
- Consumes 1 block from inventory
- Extends tool forward briefly (0.2s animation) on successful placement

#### **Block Destruction (Right Click)**:
- Player aims at placed block
- Right-click to destroy block
- Returns block to inventory (if not destroyed by zombies)
- Same extension animation plays

#### **Block Upgrade (Hold Click)**:
The sophisticated upgrade system activates when holding the attack button longer than 0.1 seconds:

**Upgrade Process**:
1. **Hold Detection**: Button held > 0.1s threshold
2. **Target Lock**: Identifies block at crosshair or valid empty space
3. **Progress Bar Spawn**: 3D progress bar appears above target location
4. **Progress Accumulation**: Bar fills over 0.5 seconds
5. **Upgrade Execution**:
   - If empty space: Places cardboard block, immediately continues to upgrade cycle
   - If existing block: Upgrades to next tier (Cardboard → Wood → Stone)
6. **Chain Upgrades**: If button still held and block not at max tier, immediately starts next upgrade cycle
7. **Completion**: Release button or reach stone tier to finish

**Upgrade Mechanics Details**:
- **Empty Space Mode**: Holding on empty space places cardboard THEN upgrades it to wood automatically
- **Cost**: Each upgrade tier consumes 1 block from inventory
- **Cancellation**: Moving crosshair away from target or releasing button cancels upgrade
- **Progress Bar**: Visual 3D billboard showing upgrade progress (0-100%)
- **Max Tier**: Stone (type 2) cannot be upgraded further

**Block Tiers**:
| Tier | Name | HP | Upgrade Cost |
|------|------|-----|--------------|
| 0 | Cardboard | 1 | - |
| 1 | Wood | 3 | 1 block |
| 2 | Stone | 5 | 1 block |

**Input Detection**:
The block placer uses a sophisticated button state machine:
- Tracks `button_held_time` every physics frame
- Click threshold: 0.1 seconds
- If released before threshold: Place block
- If held past threshold: Start upgrade cycle
- This allows single tool to handle both quick placement and held upgrades

**Code Architecture**:
The weapon overrides `try_shoot()` to return `false`, disabling the default weapon system. Instead, it handles all input logic in `_physics_process()` to distinguish clicks from holds before taking action.

**Tactical Use**:
- **Quick Barriers**: Rapid cardboard walls during retreats (quick click spam)
- **Fortifications**: Hold to place and immediately upgrade to wood/stone
- **Defensive Positions**: Build elevated platforms, walls, chokepoints
- **Dynamic Cover**: Create cover mid-combat (though risky - you're vulnerable while building)
- **Block Management**: Destroy and reclaim blocks from old positions

**UI Feedback**:
- Crosshair changes when aiming at valid placement location
- Progress bar appears during upgrades
- Extension animation provides tactile feedback
- Audio cues (placement/destruction sounds)

---

## Weapon Switching System

**Weapon Manager**: `scripts/weapons/weapon_manager.gd`

Players can carry all four weapons simultaneously and switch between them using number keys:
- **1**: Stick (melee)
- **2**: Rifle (primary)
- **3**: Rifle Test (variant)
- **4**: Block Placer (builder)

**Switching Mechanics**:
- Instant equip/unequip (no animation delay currently)
- Previous weapon hidden, new weapon shown
- Each weapon maintains its own state (ammo, cooldowns, animations)
- Switching doesn't reset weapon cooldowns (prevents animation canceling exploits)

---

## Weapon Base Class

**Class**: `Weapon` (base for all weapons)
**Script**: `scripts/weapons/weapon.gd`

All weapons inherit from the `Weapon` base class which provides:
- **Weapon bob**: Procedural head-bob animation while moving
- **Recoil system**: Visual kickback on firing
- **Cooldown management**: Fire rate limiting
- **Equip/unequip states**: Show/hide logic
- **Position/rotation management**: Weapon positioning in camera view

This modular inheritance allows easy creation of new weapon types by extending `Weapon` and overriding key methods like `try_shoot()`.

---

## Weapon Resource System

**Class**: `WeaponResource` (Resource)
**Script**: `scripts/weapons/weapon_resource.gd`

Weapons use Godot's Resource system for data-driven configuration. Each weapon has a `.tres` file defining:
- `weapon_name`: Display name
- `damage`: Damage per hit/shot
- `fire_rate`: Cooldown between attacks
- `max_range`: Effective range (for raycasts)
- `recoil_duration`: Visual kickback time
- `weapon_position`: Default position in camera view
- `weapon_rotation`: Default rotation angles

This separation of code (behavior) and data (stats) allows:
- Easy weapon balancing without code changes
- Quick creation of weapon variants
- Designer-friendly tuning via Godot editor
- Save/load of weapon configurations

---

## Future Expansion Possibilities

The current weapon system is designed for extensibility:

### Potential New Weapons:
- **Shotgun**: Multi-raycast spread pattern, high close-range damage
- **Pistol**: Lower damage, higher fire rate, infinite ammo (or large pool)
- **Grenade**: Projectile-based area damage
- **Flamethrower**: Continuous damage cone
- **Crossbow**: Silent ranged weapon with lower fire rate

### Potential Enhancements:
- **Ammo Types**: Different ammo for different weapons
- **Weapon Attachments**: Scopes, silencers, extended mags
- **Weapon Durability**: Melee weapons degrade over time
- **Upgrade System**: Improve weapon stats (not just blocks)
- **Alternate Fire Modes**: Burst, full-auto, etc.
- **Reload Mechanics**: Currently ammo is instant-use; could add reload delays

The modular design makes these additions straightforward - create new class extending `Weapon`, define behavior in script, create resource file with stats, add to weapon manager's weapon list.

---

## Implementation Notes for Developers

### Adding a New Weapon:

1. **Create Weapon Script**: Extend `Weapon` class, override `try_shoot()`
2. **Create Weapon Resource**: New `.tres` file with `WeaponResource` type
3. **Create 3D Scene**: Model, animations, collision (if needed)
4. **Register in WeaponManager**: Add to weapons array
5. **Add Input Mapping**: Configure number key for switching (optional)
6. **Test**: Verify shooting, switching, cooldowns, equip/unequip

### Key Methods to Override:
- `try_shoot(camera: Camera3D) -> bool`: Core attack logic
- `equip()`: When weapon becomes active
- `unequip()`: When weapon is switched away
- `_physics_process(delta)`: Per-frame weapon updates

### Signals to Emit:
- `shot_fired`: Weapon fired (for audio, effects, tracking)
- Custom signals for weapon-specific events (hit_detected, block_placed, etc.)

The weapon system is one of the most polished parts of Brains, with the rifle's raycast code specifically noted as production-quality that should be preserved.
