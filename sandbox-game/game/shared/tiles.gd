extends RefCounted
## Every block/tile in ViceTopia. The id is stored in the world data (1 byte per tile).

const AIR := 0
const DIRT := 1
const GRASS := 2
const ROCK := 3
const BEDROCK := 4
const GLOW_ORE := 5
const WOOD_PLANK := 6
const BRICK := 7
const GLASS := 8
const PLATFORM := 9
const SPAWN_DOOR := 10
const WORLD_LOCK := 11
const CAVE_WALL := 12
const WALLPAPER := 13
const TREE := 14          # a planted seed (sapling / grown tree), drawn separately
const COUNT := 15

## hits = punches to break (0 = can't be broken). layer = "fg" or "bg".
const DEFS := {
	DIRT: {"name": "Dirt", "layer": "fg", "hits": 3, "solid": true},
	GRASS: {"name": "Grass", "layer": "fg", "hits": 3, "solid": true},
	ROCK: {"name": "Rock", "layer": "fg", "hits": 5, "solid": true},
	BEDROCK: {"name": "Bedrock", "layer": "fg", "hits": 0, "solid": true},
	GLOW_ORE: {"name": "Glow Ore", "layer": "fg", "hits": 6, "solid": true},
	WOOD_PLANK: {"name": "Wood Plank", "layer": "fg", "hits": 3, "solid": true},
	BRICK: {"name": "Brick", "layer": "fg", "hits": 5, "solid": true},
	GLASS: {"name": "Glass", "layer": "fg", "hits": 2, "solid": true},
	PLATFORM: {"name": "Platform", "layer": "fg", "hits": 2, "solid": false},
	SPAWN_DOOR: {"name": "Spawn Door", "layer": "fg", "hits": 0, "solid": false},
	WORLD_LOCK: {"name": "World Lock", "layer": "fg", "hits": 8, "solid": true},
	CAVE_WALL: {"name": "Cave Wall", "layer": "bg", "hits": 2, "solid": false},
	WALLPAPER: {"name": "Wallpaper", "layer": "bg", "hits": 2, "solid": false},
	TREE: {"name": "Tree", "layer": "fg", "hits": 1, "solid": false},
}
