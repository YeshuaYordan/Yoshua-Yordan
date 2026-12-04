extends RefCounted
## Creates new 100x100 worlds and packs/unpacks world data for saving and sending.
## Runs on the SERVER. Same seed = same world.

const Tiles := preload("res://shared/tiles.gd")

const W := 100
const H := 100
const SURFACE := 50        # grass row; everything above is sky
const BEDROCK_ROWS := 4


static func generate(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var fg := PackedByteArray()
	fg.resize(W * H)
	var bg := PackedByteArray()
	bg.resize(W * H)

	for y in range(SURFACE, H):
		for x in W:
			var t := Tiles.DIRT
			if y >= H - BEDROCK_ROWS:
				t = Tiles.BEDROCK
			elif y == SURFACE:
				t = Tiles.GRASS
			elif y > SURFACE + 3:
				var rock_chance := clampf(float(y - SURFACE - 3) / 40.0, 0.05, 0.85)
				if rng.randf() < rock_chance:
					t = Tiles.ROCK
			fg[y * W + x] = t
			if y > SURFACE:
				bg[y * W + x] = Tiles.CAVE_WALL

	# Ores, only in rock and deeper down.
	for y in range(SURFACE + 10, H - BEDROCK_ROWS):
		for x in W:
			if fg[y * W + x] == Tiles.ROCK and rng.randf() < 0.04:
				fg[y * W + x] = Tiles.GLOW_ORE

	# Caves: a few random "worms" that dig through the ground (cave wall stays behind).
	for c in 6:
		var p := Vector2(rng.randi_range(5, W - 6), rng.randi_range(SURFACE + 8, H - 12))
		var dir := rng.randf() * TAU
		for step in rng.randi_range(25, 60):
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var cx := int(p.x) + dx
					var cy := int(p.y) + dy
					if cx >= 0 and cx < W and cy > SURFACE + 4 and cy < H - BEDROCK_ROWS:
						fg[cy * W + cx] = Tiles.AIR
			dir += rng.randf_range(-0.6, 0.6)
			p += Vector2(cos(dir), sin(dir) * 0.6)
			p.x = clampf(p.x, 2.0, W - 3.0)
			p.y = clampf(p.y, SURFACE + 6.0, H - 7.0)

	# Spawn door on the surface.
	var sx := rng.randi_range(10, W - 11)
	fg[(SURFACE - 1) * W + sx] = Tiles.SPAWN_DOOR
	return {"w": W, "h": H, "fg": fg, "bg": bg, "spawn": Vector2i(sx, SURFACE - 1), "trees": {}}


## World data -> plain Dictionary (compressed, base64) for JSON files and network.
static func encode(data: Dictionary) -> Dictionary:
	var fg: PackedByteArray = data["fg"]
	var bg: PackedByteArray = data["bg"]
	var spawn: Vector2i = data["spawn"]
	return {
		"v": 1,
		"w": int(data["w"]),
		"h": int(data["h"]),
		"fg": Marshalls.raw_to_base64(fg.compress(FileAccess.COMPRESSION_DEFLATE)),
		"bg": Marshalls.raw_to_base64(bg.compress(FileAccess.COMPRESSION_DEFLATE)),
		"spawn": [spawn.x, spawn.y],
		"trees": data.get("trees", {}),
	}


## Opposite of encode(). Returns {} if the data is damaged.
static func decode(d: Variant) -> Dictionary:
	if not (d is Dictionary) or not d.has_all(["w", "h", "fg", "bg", "spawn"]):
		return {}
	var w := int(d["w"])
	var h := int(d["h"])
	if w <= 0 or h <= 0 or w > 1000 or h > 1000:
		return {}
	var fg := Marshalls.base64_to_raw(str(d["fg"])).decompress(w * h, FileAccess.COMPRESSION_DEFLATE)
	var bg := Marshalls.base64_to_raw(str(d["bg"])).decompress(w * h, FileAccess.COMPRESSION_DEFLATE)
	if fg.size() != w * h or bg.size() != w * h:
		return {}
	var sp: Array = d["spawn"]
	var trees: Variant = d.get("trees", {})
	if not (trees is Dictionary):
		trees = {}
	return {"w": w, "h": h, "fg": fg, "bg": bg, "spawn": Vector2i(int(sp[0]), int(sp[1])), "trees": trees}
