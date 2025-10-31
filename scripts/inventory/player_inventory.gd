extends Node
## Player inventory system for managing blocks and items
## Tracks consumable resources like building blocks

class_name PlayerInventory

signal blocks_changed(new_count: int)
signal block_pickup(amount: int)
signal ammo_changed(new_count: int)
signal ammo_pickup(amount: int)

## Current number of blocks in inventory
@export var block_count: int = 25  # Starting blocks for prototyping

## Maximum blocks that can be carried (0 = unlimited)
@export var max_blocks: int = 0

## Current amount of ammo in inventory
@export var ammo_count: int = 60  # Starting ammo

## Maximum ammo that can be carried (0 = unlimited)
@export var max_ammo: int = 0


func _ready() -> void:
	# Emit initial count for UI initialization
	blocks_changed.emit(block_count)
	ammo_changed.emit(ammo_count)


## Add blocks to inventory
func add_blocks(amount: int) -> void:
	var old_count = block_count
	block_count += amount

	# Enforce max limit if set
	if max_blocks > 0:
		block_count = min(block_count, max_blocks)

	var actual_added = block_count - old_count

	if actual_added > 0:
		blocks_changed.emit(block_count)
		block_pickup.emit(actual_added)


## Try to spend blocks for placement
## Returns true if successful, false if not enough blocks
func try_spend_blocks(amount: int = 1) -> bool:
	# Infinite blocks in debug mode
	if DebugModeManager.is_debug_mode_active():
		return true

	if block_count < amount:
		return false

	block_count -= amount
	blocks_changed.emit(block_count)
	return true


## Check if player has enough blocks
func has_blocks(amount: int = 1) -> bool:
	return block_count >= amount


## Get current block count
func get_block_count() -> int:
	return block_count


## Add ammo to inventory
func add_ammo(amount: int) -> void:
	var old_count = ammo_count
	ammo_count += amount

	# Enforce max limit if set
	if max_ammo > 0:
		ammo_count = min(ammo_count, max_ammo)

	var actual_added = ammo_count - old_count

	if actual_added > 0:
		ammo_changed.emit(ammo_count)
		ammo_pickup.emit(actual_added)


## Try to spend ammo for shooting
## Returns true if successful, false if not enough ammo
func try_spend_ammo(amount: int = 1) -> bool:
	# Infinite ammo in debug mode
	if DebugModeManager.is_debug_mode_active():
		return true

	if ammo_count < amount:
		return false

	ammo_count -= amount
	ammo_changed.emit(ammo_count)
	return true


## Check if player has enough ammo
func has_ammo(amount: int = 1) -> bool:
	return ammo_count >= amount


## Get current ammo count
func get_ammo_count() -> int:
	return ammo_count
