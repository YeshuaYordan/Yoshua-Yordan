extends RefCounted
## Player movement + collision against the tile grid. Shared by the app (to move the
## player) and the server (to check moves are possible). No Godot physics engine needed.

const Tiles := preload("res://shared/tiles.gd")

const TILE := 32
const BOX := Vector2(22, 60)        # hitbox: a bit under 1 x 2 tiles so 2-high gaps fit
const WALK_SPEED := 160.0           # px/s = 5 tiles per second
const GRAVITY := 1800.0
const JUMP_VELOCITY := -610.0       # jump height ~3.2 tiles
const MAX_FALL := 900.0


static func spawn_pos(door: Vector2i) -> Vector2:
	return Vector2(door.x * TILE + (TILE - BOX.x) / 2.0, (door.y + 1) * TILE - BOX.y - 0.01)


static func is_solid(fg: PackedByteArray, w: int, h: int, tx: int, ty: int) -> bool:
	if tx < 0 or tx >= w or ty < 0 or ty >= h:
		return true  # world edges act like walls
	var id := fg[ty * w + tx]
	if id == Tiles.AIR:
		return false
	var def: Dictionary = Tiles.DEFS.get(id, {})
	return bool(def.get("solid", false))


static func box_hits_solid(fg: PackedByteArray, w: int, h: int, pos: Vector2) -> bool:
	var x0 := int(floor(pos.x / TILE))
	var x1 := int(floor((pos.x + BOX.x - 0.01) / TILE))
	var y0 := int(floor(pos.y / TILE))
	var y1 := int(floor((pos.y + BOX.y - 0.01) / TILE))
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			if is_solid(fg, w, h, tx, ty):
				return true
	return false


## Platforms only block you when you fall onto them from above.
static func _lands_on_platform(fg: PackedByteArray, w: int, h: int, pos: Vector2, new_y: float) -> bool:
	var ty := int(floor((new_y + BOX.y) / TILE))
	if ty < 0 or ty >= h or pos.y + BOX.y > ty * TILE + 0.5:
		return false
	var x0 := int(floor(pos.x / TILE))
	var x1 := int(floor((pos.x + BOX.x - 0.01) / TILE))
	for tx in range(maxi(x0, 0), mini(x1, w - 1) + 1):
		if fg[ty * w + tx] == Tiles.PLATFORM:
			return true
	return false


## One physics step. input_x: -1..1. Returns {"pos", "vel", "on_floor"}.
static func step(fg: PackedByteArray, w: int, h: int, pos: Vector2, vel: Vector2,
		input_x: float, jump: bool, on_floor: bool, delta: float) -> Dictionary:
	vel.x = clampf(input_x, -1.0, 1.0) * WALK_SPEED
	if jump and on_floor:
		vel.y = JUMP_VELOCITY
	vel.y = minf(vel.y + GRAVITY * delta, MAX_FALL)

	var new_x := pos.x + vel.x * delta
	if vel.x != 0.0 and box_hits_solid(fg, w, h, Vector2(new_x, pos.y)):
		if vel.x > 0.0:
			new_x = floor((new_x + BOX.x) / TILE) * TILE - BOX.x - 0.01
		else:
			new_x = (floor(new_x / TILE) + 1.0) * TILE + 0.01
		vel.x = 0.0
	pos.x = new_x

	var landed := false
	var new_y := pos.y + vel.y * delta
	if vel.y > 0.0:
		if box_hits_solid(fg, w, h, Vector2(pos.x, new_y)) or _lands_on_platform(fg, w, h, pos, new_y):
			new_y = floor((new_y + BOX.y) / TILE) * TILE - BOX.y - 0.01
			vel.y = 0.0
			landed = true
	elif vel.y < 0.0 and box_hits_solid(fg, w, h, Vector2(pos.x, new_y)):
		new_y = (floor(new_y / TILE) + 1.0) * TILE + 0.01
		vel.y = 0.0
	pos.y = new_y
	return {"pos": pos, "vel": vel, "on_floor": landed}


## Server check: can the player get from a to b without passing through walls?
## Tries "sideways then up/down" and "up/down then sideways" so jumping over a
## ledge corner is not flagged by mistake.
static func path_clear(fg: PackedByteArray, w: int, h: int, a: Vector2, b: Vector2) -> bool:
	if box_hits_solid(fg, w, h, b):
		return false
	var corner1 := Vector2(b.x, a.y)
	var corner2 := Vector2(a.x, b.y)
	return (_segment_clear(fg, w, h, a, corner1) and _segment_clear(fg, w, h, corner1, b)) \
		or (_segment_clear(fg, w, h, a, corner2) and _segment_clear(fg, w, h, corner2, b))


static func _segment_clear(fg: PackedByteArray, w: int, h: int, a: Vector2, b: Vector2) -> bool:
	var steps := int(ceil(a.distance_to(b) / 8.0))
	for i in range(1, steps + 1):
		if box_hits_solid(fg, w, h, a.lerp(b, float(i) / steps)):
			return false
	return true
