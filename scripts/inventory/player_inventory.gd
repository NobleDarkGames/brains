extends Node
## Player inventory system for managing blocks and items
## Tracks consumable resources like building blocks

class_name PlayerInventory

signal blocks_changed(new_count: int)
signal block_pickup(amount: int)

## Current number of blocks in inventory
@export var block_count: int = 25  # Starting blocks for prototyping

## Maximum blocks that can be carried (0 = unlimited)
@export var max_blocks: int = 0


func _ready() -> void:
	# Emit initial count for UI initialization
	blocks_changed.emit(block_count)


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
