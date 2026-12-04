extends RefCounted
## Original placeholder pixel art for every tile, drawn in code (32x32).
## Later the owner can replace this with real art files.

const Tiles := preload("res://shared/tiles.gd")
const S := 32

static var _tileset: TileSet


static func tileset() -> TileSet:
	if _tileset:
		return _tileset
	var atlas := Image.create(S * Tiles.COUNT, S, false, Image.FORMAT_RGBA8)
	for id in Tiles.COUNT:
		atlas.blit_rect(draw_tile(id), Rect2i(0, 0, S, S), Vector2i(id * S, 0))
	var src := TileSetAtlasSource.new()
	src.texture = ImageTexture.create_from_image(atlas)
	src.texture_region_size = Vector2i(S, S)
	for id in range(1, Tiles.COUNT):
		src.create_tile(Vector2i(id, 0))
	var ts := TileSet.new()
	ts.tile_size = Vector2i(S, S)
	ts.add_source(src, 0)
	_tileset = ts
	return ts


static func draw_tile(id: int) -> Image:
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + id
	if id == Tiles.DIRT:
		_dirt(img, rng)
	elif id == Tiles.GRASS:
		_dirt(img, rng)
		var green := Color(0.3, 0.68, 0.25)
		img.fill_rect(Rect2i(0, 0, S, 6), green)
		img.fill_rect(Rect2i(0, 0, S, 2), green.lightened(0.25))
		for x in range(0, S, 2):
			img.fill_rect(Rect2i(x, 6, 2, rng.randi_range(0, 4)), green.darkened(0.15))
	elif id == Tiles.ROCK:
		_rock(img, rng)
	elif id == Tiles.BEDROCK:
		img.fill(Color(0.17, 0.17, 0.2))
		_speckle(img, rng, Color(0.17, 0.17, 0.2), 0.35, 0.35, 4)
		_border(img, Color(0.08, 0.08, 0.1))
	elif id == Tiles.GLOW_ORE:
		_rock(img, rng)
		for i in 4:
			var cx := rng.randi_range(5, 25)
			var cy := rng.randi_range(5, 25)
			img.fill_rect(Rect2i(cx - 1, cy - 3, 3, 7), Color(0.15, 0.75, 0.75))
			img.fill_rect(Rect2i(cx - 3, cy - 1, 7, 3), Color(0.15, 0.75, 0.75))
			img.fill_rect(Rect2i(cx - 1, cy - 1, 3, 3), Color(0.55, 1, 0.95))
			img.set_pixel(cx, cy, Color.WHITE)
	elif id == Tiles.WOOD_PLANK:
		var wood := Color(0.72, 0.5, 0.28)
		img.fill(wood)
		for y in range(0, S, 8):
			img.fill_rect(Rect2i(0, y + 7, S, 1), wood.darkened(0.35))
			var seam := (y * 3 + 11) % S
			img.fill_rect(Rect2i(seam, y, 1, 7), wood.darkened(0.3))
			img.fill_rect(Rect2i(0, y, S, 1), wood.lightened(0.15))
		_border(img, wood.darkened(0.45))
	elif id == Tiles.BRICK:
		img.fill(Color(0.78, 0.74, 0.66))
		for row in 4:
			var off := 0 if row % 2 == 0 else -8
			for col in 3:
				var red := Color(0.66, 0.26, 0.2).lightened(rng.randf_range(-0.08, 0.08))
				img.fill_rect(Rect2i(off + col * 16 + 1, row * 8 + 1, 14, 6), red)
				img.fill_rect(Rect2i(off + col * 16 + 1, row * 8 + 1, 14, 1), red.lightened(0.2))
	elif id == Tiles.GLASS:
		img.fill(Color(0.7, 0.88, 1.0, 0.3))
		_border(img, Color(0.85, 0.95, 1.0, 0.95))
		for i in 10:
			img.fill_rect(Rect2i(6 + i, 16 - i, 2, 2), Color(1, 1, 1, 0.8))
	elif id == Tiles.PLATFORM:
		var wood := Color(0.72, 0.5, 0.28)
		img.fill_rect(Rect2i(0, 0, S, 7), wood)
		img.fill_rect(Rect2i(0, 0, S, 1), wood.lightened(0.2))
		img.fill_rect(Rect2i(0, 6, S, 2), wood.darkened(0.4))
		img.fill_rect(Rect2i(4, 8, 3, 4), wood.darkened(0.3))
		img.fill_rect(Rect2i(25, 8, 3, 4), wood.darkened(0.3))
	elif id == Tiles.SPAWN_DOOR:
		img.fill_rect(Rect2i(3, 1, 26, 31), Color(0.32, 0.33, 0.4))
		img.fill_rect(Rect2i(6, 4, 20, 28), Color(0.55, 0.34, 0.2))
		for x in [11, 16, 21]:
			img.fill_rect(Rect2i(x, 4, 1, 28), Color(0.42, 0.25, 0.14))
		img.fill_rect(Rect2i(21, 17, 3, 3), Color(1, 0.82, 0.25))
		img.fill_rect(Rect2i(10, 1, 12, 3), Color(0.35, 0.9, 0.45))
	elif id == Tiles.WORLD_LOCK:
		var gold := Color(0.95, 0.75, 0.2)
		img.fill_rect(Rect2i(10, 3, 12, 3), gold.darkened(0.15))
		img.fill_rect(Rect2i(10, 3, 3, 11), gold.darkened(0.15))
		img.fill_rect(Rect2i(19, 3, 3, 11), gold.darkened(0.15))
		img.fill_rect(Rect2i(6, 13, 20, 16), gold)
		img.fill_rect(Rect2i(6, 13, 20, 2), gold.lightened(0.3))
		img.fill_rect(Rect2i(6, 27, 20, 2), gold.darkened(0.35))
		img.fill_rect(Rect2i(14, 18, 4, 4), Color(0.2, 0.12, 0.05))
		img.fill_rect(Rect2i(15, 21, 2, 4), Color(0.2, 0.12, 0.05))
	elif id == Tiles.CAVE_WALL:
		var c := Color(0.32, 0.23, 0.17)
		img.fill(c)
		_speckle(img, rng, c, 0.18, 0.3, 4)
	elif id == Tiles.WALLPAPER:
		var c := Color(0.55, 0.47, 0.62)
		img.fill(c)
		for x in range(0, S, 8):
			img.fill_rect(Rect2i(x, 0, 3, S), c.lightened(0.15))
		for y in range(4, S, 16):
			for x in range(4, S, 8):
				img.fill_rect(Rect2i(x, y, 2, 2), c.lightened(0.4))
	return img


static func _dirt(img: Image, rng: RandomNumberGenerator) -> void:
	var c := Color(0.47, 0.31, 0.18)
	img.fill(c)
	_speckle(img, rng, c, 0.15, 0.35, 2)


static func _rock(img: Image, rng: RandomNumberGenerator) -> void:
	var c := Color(0.5, 0.5, 0.53)
	img.fill(c)
	_speckle(img, rng, c, 0.12, 0.35, 2)
	for i in 3:
		var x := rng.randi_range(2, 26)
		var y := rng.randi_range(2, 26)
		for j in 5:
			img.fill_rect(Rect2i(x + j, y + (j % 2), 1, 1), c.darkened(0.4))
	_border(img, c.darkened(0.2))


static func _speckle(img: Image, rng: RandomNumberGenerator, base: Color, amount: float, chance: float, block: int) -> void:
	for y in range(0, S, block):
		for x in range(0, S, block):
			if rng.randf() < chance:
				var c := base.lightened(amount) if rng.randf() < 0.5 else base.darkened(amount)
				img.fill_rect(Rect2i(x, y, block, block), c)


static func _border(img: Image, c: Color) -> void:
	img.fill_rect(Rect2i(0, S - 1, S, 1), c)
	img.fill_rect(Rect2i(S - 1, 0, 1, S), c)


static var _icons := {}
static var _extra := {}


## Icon for an inventory item (0 = fist).
static func icon(item_id: int) -> Texture2D:
	if _icons.has(item_id):
		return _icons[item_id]
	var img: Image
	if item_id == 0:
		img = Image.create(S, S, false, Image.FORMAT_RGBA8)
		var skin := Color(0.96, 0.78, 0.62)
		img.fill_rect(Rect2i(8, 9, 17, 15), Color(0.1, 0.08, 0.08))
		img.fill_rect(Rect2i(9, 10, 15, 13), skin)
		for x in [12, 16, 20]:
			img.fill_rect(Rect2i(x, 10, 1, 6), skin.darkened(0.3))
		img.fill_rect(Rect2i(5, 14, 5, 7), Color(0.1, 0.08, 0.08))
		img.fill_rect(Rect2i(6, 15, 4, 5), skin)
	elif item_id > 100:
		img = seed_image(item_id - 100)
	else:
		img = draw_tile(item_id)
	var tex := ImageTexture.create_from_image(img)
	_icons[item_id] = tex
	return tex


## Average colour of a block, used for seeds and tree fruit.
static func block_color(block: int) -> Color:
	var img := draw_tile(block)
	var c := Color(0, 0, 0, 0)
	var n := 0
	for y in range(0, S, 4):
		for x in range(0, S, 4):
			var p := img.get_pixel(x, y)
			if p.a > 0.5:
				c += p
				n += 1
	return (c / max(n, 1)) if n > 0 else Color.GRAY


static func seed_image(block: int) -> Image:
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var c := block_color(block)
	img.fill_rect(Rect2i(10, 9, 12, 16), Color(0.1, 0.08, 0.08))
	img.fill_rect(Rect2i(8, 12, 16, 10), Color(0.1, 0.08, 0.08))
	img.fill_rect(Rect2i(11, 10, 10, 14), c)
	img.fill_rect(Rect2i(9, 13, 14, 8), c)
	img.fill_rect(Rect2i(12, 11, 3, 3), c.lightened(0.4))
	return img


## stage: 0 = sapling, 1 = growing, 2 = grown (with fruit of that block).
static func tree_texture(block: int, stage: int) -> Texture2D:
	var key := "tree_%d_%d" % [block, stage]
	if _extra.has(key):
		return _extra[key]
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var trunk := Color(0.45, 0.3, 0.16)
	var leaf := Color(0.25, 0.62, 0.22)
	if stage == 0:
		img.fill_rect(Rect2i(15, 20, 2, 12), trunk)
		img.fill_rect(Rect2i(10, 16, 6, 5), leaf)
		img.fill_rect(Rect2i(17, 13, 6, 5), leaf.lightened(0.1))
	else:
		var top := 2 if stage == 2 else 10
		img.fill_rect(Rect2i(14, 18, 4, 14), trunk)
		img.fill_rect(Rect2i(5, top, 22, 20 - top + 2), leaf.darkened(0.2))
		img.fill_rect(Rect2i(6, top + 1, 20, 20 - top), leaf)
		img.fill_rect(Rect2i(8, top + 2, 6, 3), leaf.lightened(0.2))
		if stage == 2:
			var fruit := block_color(block)
			for p in [Vector2i(8, 6), Vector2i(19, 5), Vector2i(13, 12), Vector2i(21, 14)]:
				img.fill_rect(Rect2i(p.x - 1, p.y - 1, 6, 6), Color(0.1, 0.08, 0.08))
				img.fill_rect(Rect2i(p.x, p.y, 4, 4), fruit)
	var tex := ImageTexture.create_from_image(img)
	_extra[key] = tex
	return tex


static func crack_texture() -> Texture2D:
	if _extra.has("crack"):
		return _extra["crack"]
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var c := Color(0, 0, 0, 0.85)
	var lines := [[16, 16, 4, 3], [16, 16, 28, 6], [16, 16, 6, 28], [16, 16, 27, 26], [16, 16, 16, 2]]
	for l in lines:
		var a := Vector2(l[0], l[1])
		var b := Vector2(l[2], l[3])
		for i in 24:
			var p := a.lerp(b, i / 23.0)
			img.fill_rect(Rect2i(int(p.x), int(p.y), 2, 2), c)
	var tex := ImageTexture.create_from_image(img)
	_extra["crack"] = tex
	return tex
