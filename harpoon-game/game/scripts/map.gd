extends RefCounted
## Shape of the island and the sea. Pure functions, so the tests can check them.
## Sea is to the north (negative Z), land to the south (positive Z).
## The water shader uses the same shore formula: keep both in sync.

const SEA_LEVEL := 0.0
const SWIM_Y := -0.3          ## player root height while swimming
const WATER_DEPTH := -0.35    ## ground lower than this = swimming
const LAND_HEIGHT := 0.4

const MIN_X := -45.0
const MAX_X := 45.0
const MIN_Z := -70.0
const MAX_Z := 30.0

## Crocodile Lake, inland to the east of the base. The water shader has the same numbers.
const LAKE_CENTER := Vector2(23.0, 11.0)
const LAKE_RADIUS := 8.0
const FENCE_GAP := 1.6       ## the fence stands this far outside the lake edge


static func shore_z(x: float) -> float:
	return sin(x * 0.12) * 2.5 + sin(x * 0.31 + 1.0) * 0.8


## Distance from the lake edge: negative inside the lake.
static func lake_dist(x: float, z: float) -> float:
	return Vector2(x, z).distance_to(LAKE_CENTER) - LAKE_RADIUS


## Distance from the nearest water edge: positive on land, negative in the sea or the lake.
static func inland(x: float, z: float) -> float:
	return minf(z - shore_z(x), lake_dist(x, z))


static func in_lake(x: float, z: float) -> bool:
	return lake_dist(x, z) < 0.0


## Inside the fence ring around the lake (blocked while the lake is locked).
static func behind_lake_fence(x: float, z: float) -> bool:
	return lake_dist(x, z) < FENCE_GAP


static func height(x: float, z: float) -> float:
	var d := inland(x, z)
	if d >= 1.5:
		return LAND_HEIGHT + 0.15 * smoothstep(3.0, 7.0, d)
	return lerpf(-3.0, LAND_HEIGHT, smoothstep(-8.0, 1.5, d))


static func is_water(x: float, z: float) -> bool:
	return height(x, z) < WATER_DEPTH


static func clamp_pos(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, MIN_X, MAX_X), p.y, clampf(p.z, MIN_Z, MAX_Z))
