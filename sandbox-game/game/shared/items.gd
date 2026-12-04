extends RefCounted
## Inventory items. Block items use the same id as the tile.
## Seeds use id = 100 + block id (e.g. Dirt Seed = 101).

const Tiles := preload("res://shared/tiles.gd")

const SEED_OFFSET := 100
const MAX_STACK := 200
const MAX_SLOTS := 24

## What a new account starts with. The World Lock is a starter gift.
const STARTER := {
	Tiles.WOOD_PLANK: 30,
	Tiles.BRICK: 20,
	Tiles.GLASS: 10,
	Tiles.PLATFORM: 10,
	Tiles.WALLPAPER: 20,
	Tiles.WORLD_LOCK: 1,
}

const PLACEABLE := [
	Tiles.DIRT, Tiles.ROCK, Tiles.GLOW_ORE, Tiles.WOOD_PLANK, Tiles.BRICK, Tiles.GLASS,
	Tiles.PLATFORM, Tiles.WORLD_LOCK, Tiles.CAVE_WALL, Tiles.WALLPAPER,
]

## Blocks that can drop a seed. Seconds for a planted seed to grow.
const GROW_TIME := {
	Tiles.DIRT: 30, Tiles.ROCK: 60, Tiles.CAVE_WALL: 45, Tiles.WOOD_PLANK: 90,
	Tiles.PLATFORM: 90, Tiles.WALLPAPER: 120, Tiles.BRICK: 180, Tiles.GLASS: 180,
	Tiles.GLOW_ORE: 600,
}


static func is_seed(id: int) -> bool:
	return id > SEED_OFFSET and GROW_TIME.has(id - SEED_OFFSET)


static func seed_of(block: int) -> int:
	return block + SEED_OFFSET


static func block_of_seed(id: int) -> int:
	return id - SEED_OFFSET


static func can_have_seed(block: int) -> bool:
	return GROW_TIME.has(block)


static func grow_time(block: int) -> float:
	return float(GROW_TIME.get(block, 60))


## What you get when you break a block.
static func drop_of(block: int) -> int:
	if block == Tiles.GRASS:
		return Tiles.DIRT
	return block


static func is_valid(id: int) -> bool:
	return PLACEABLE.has(id) or is_seed(id)


static func item_name(id: int) -> String:
	if is_seed(id):
		return str(Tiles.DEFS[block_of_seed(id)]["name"]) + " Seed"
	if Tiles.DEFS.has(id):
		return str(Tiles.DEFS[id]["name"])
	return "?"
