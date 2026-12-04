extends Node2D
## Draws a world (background + foreground tiles), moves the local player and
## keeps the camera on the player.

signal player_moved(pos: Vector2, vel: Vector2)

const WorldGen := preload("res://shared/world_gen.gd")
const PlayerPhysics := preload("res://shared/player_physics.gd")
const TileArt := preload("res://client/world/tile_art.gd")
const PlayerArt := preload("res://client/world/player_art.gd")
const Tiles := preload("res://shared/tiles.gd")
const Items := preload("res://shared/items.gd")
const Rules := preload("res://shared/rules.gd")

## Zoom uses fixed steps where 1 art pixel = a whole number of screen pixels,
## so the pixel art stays sharp. Only steps showing this many tiles across are allowed.
const MIN_TILES_ACROSS := 17.0
const MAX_TILES_ACROSS := 40.0
const TARGET_TILES_ACROSS := 26.0
const SEND_INTERVAL := 0.1

var fg_layer: TileMapLayer
var bg_layer: TileMapLayer
var camera: Camera2D
var player: Node2D
var player_sprite: Sprite2D
var world_size_px := Vector2.ZERO
var spawn := Vector2i.ZERO

var player_pos := Vector2.ZERO
var player_vel := Vector2.ZERO
var on_floor := false
var _fg := PackedByteArray()
var _w := 0
var _h := 0
var zoom_steps: Array[int] = []   # screen pixels per art pixel, smallest first
var zoom_index := 0
var _base_scale := 1.0           # screen pixels per game unit (from window stretch)
var _send_timer := 0.0
var _last_sent := Vector2.INF
var _anim_time := 0.0
var _bg := PackedByteArray()
var remotes := {}          # account id -> {"node", "sprite", "target"}
var trees := {}            # tile index (int) -> {"seed", "t"}
var _tree_nodes := {}      # tile index -> Sprite2D
var _cracks := {}          # "layer:idx" -> {"node", "t"}
var _bubbles := {}         # account id (or "me") -> {"node", "t"}
var _server_offset := 0.0  # server time - local time
var _tree_timer := 0.0
var my_id := ""
var input_enabled := true
## Placement marks: white squares on every tile in reach where the held item can go.
var place_item := 0              # item in hand (0 = fist, no marks)
var can_build := true            # world lock allows you to build here
var lock_allowed := true         # nobody owns the world yet (World Lock can be placed)
var marks: Array[Vector2i] = []
var _marks_node: Node2D


func build(tiles: Dictionary) -> bool:
	var data := WorldGen.decode(tiles)
	if data.is_empty():
		return false
	_w = int(data["w"])
	_h = int(data["h"])
	_fg = data["fg"]
	var bg: PackedByteArray = data["bg"]
	_bg = bg
	spawn = data["spawn"]

	bg_layer = TileMapLayer.new()
	bg_layer.tile_set = TileArt.tileset()
	bg_layer.modulate = Color(0.75, 0.75, 0.8)
	add_child(bg_layer)
	fg_layer = TileMapLayer.new()
	fg_layer.tile_set = TileArt.tileset()
	add_child(fg_layer)
	for y in _h:
		for x in _w:
			var i := y * _w + x
			if _fg[i] != 0:
				fg_layer.set_cell(Vector2i(x, y), 0, Vector2i(_fg[i], 0))
			if bg[i] != 0:
				bg_layer.set_cell(Vector2i(x, y), 0, Vector2i(bg[i], 0))
	world_size_px = Vector2(_w, _h) * TileArt.S
	for k in data["trees"]:
		trees[int(k)] = data["trees"][k]
		_update_tree_node(int(k))

	_marks_node = Node2D.new()
	_marks_node.name = "PlaceMarks"
	_marks_node.draw.connect(_draw_marks)
	add_child(_marks_node)

	player = Node2D.new()
	player.name = "Player"
	add_child(player)
	player_sprite = Sprite2D.new()
	player_sprite.texture = PlayerArt.texture()
	player_sprite.centered = false
	player_sprite.position = Vector2((PlayerPhysics.BOX.x - 32.0) / 2.0, PlayerPhysics.BOX.y - 32.0)
	player.add_child(player_sprite)
	player.add_child(_name_label(str(Net.account.get("name", "")), Color(1, 0.95, 0.6)))
	player_pos = PlayerPhysics.spawn_pos(spawn)
	player.position = player_pos

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world_size_px.x)
	camera.limit_bottom = int(world_size_px.y)
	add_child(camera)
	camera.make_current()
	_setup_zoom_steps()
	get_viewport().size_changed.connect(_setup_zoom_steps)
	_update_camera()
	return true


## factor > 1 zooms in one step, factor < 1 zooms out one step.
func zoom_by(factor: float) -> void:
	if camera == null or zoom_steps.is_empty():
		return
	if factor > 1.0:
		zoom_index = mini(zoom_index + 1, zoom_steps.size() - 1)
	elif factor < 1.0:
		zoom_index = maxi(zoom_index - 1, 0)
	_update_camera()


func tiles_across() -> float:
	return _screen_width() / (TileArt.S * float(zoom_steps[zoom_index]))


func _screen_width() -> float:
	var win := DisplayServer.window_get_size()
	if win.x > 0 and win.y > 0:
		return float(win.x)
	return get_viewport_rect().size.x


func _setup_zoom_steps() -> void:
	var win := Vector2(DisplayServer.window_get_size())
	var vp := get_viewport_rect().size
	_base_scale = win.y / vp.y if win.y > 0 and vp.y > 0 else 1.0
	var old_tiles := TARGET_TILES_ACROSS if zoom_steps.is_empty() else tiles_across()
	zoom_steps.clear()
	for k in range(1, 13):
		var t := _screen_width() / (TileArt.S * k)
		if t >= MIN_TILES_ACROSS and t <= MAX_TILES_ACROSS:
			zoom_steps.append(k)
	if zoom_steps.is_empty():
		zoom_steps.append(maxi(1, roundi(_screen_width() / (TileArt.S * TARGET_TILES_ACROSS))))
	zoom_index = 0
	var best := INF
	for i in zoom_steps.size():
		var d := absf(_screen_width() / (TileArt.S * zoom_steps[i]) - old_tiles)
		if d < best:
			best = d
			zoom_index = i
	if camera:
		_update_camera()


## Server said the move was not allowed: go back to the server's position.
func snap_to(pos: Vector2) -> void:
	player_pos = pos
	player_vel = Vector2.ZERO
	player.position = pos
	_last_sent = pos


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var input_x := Input.get_axis("move_left", "move_right") if input_enabled else 0.0
	var jump := Input.is_action_pressed("jump") and input_enabled
	var r := PlayerPhysics.step(_fg, _w, _h, player_pos, player_vel, input_x, jump, on_floor, delta)
	player_pos = r["pos"]
	player_vel = r["vel"]
	on_floor = r["on_floor"]

	# Simple animation: face walking direction, bob while walking.
	if input_x != 0.0:
		player_sprite.flip_h = input_x < 0.0
	if on_floor and absf(player_vel.x) > 1.0:
		_anim_time += delta
		player_sprite.position.y = PlayerPhysics.BOX.y - 32.0 - float(int(_anim_time * 8.0) % 2)
	else:
		_anim_time = 0.0
		player_sprite.position.y = PlayerPhysics.BOX.y - 32.0

	_update_camera()
	_update_remotes(delta)
	_update_effects(delta)
	update_marks()

	_send_timer += delta
	if _send_timer >= SEND_INTERVAL:
		_send_timer = 0.0
		if player_pos.distance_to(_last_sent) > 0.5:
			_last_sent = player_pos
			player_moved.emit(player_pos, player_vel)


func _update_camera() -> void:
	var k := float(zoom_steps[zoom_index]) if not zoom_steps.is_empty() else 1.0
	camera.zoom = Vector2.ONE * (k / _base_scale)
	camera.position = _snap(player_pos + PlayerPhysics.BOX / 2.0)
	player.position = _snap(player_pos)


## Round to whole screen pixels so nothing shimmers while moving.
func _snap(p: Vector2) -> Vector2:
	var px := camera.zoom.x * _base_scale
	return (p * px).round() / px


# ================================================================= world changes from the server

func set_server_time(server_now: float) -> void:
	_server_offset = server_now - Time.get_unix_time_from_system()


func apply_event(ev: Dictionary) -> void:
	match str(ev.get("e", "")):
		"tile":
			set_tile(int(ev["x"]), int(ev["y"]), str(ev["layer"]), int(ev["id"]), ev.get("tree", {}))
		"hit":
			_show_crack(int(ev["x"]), int(ev["y"]), str(ev["layer"]), float(ev["hits"]) / float(ev["max"]))
		"player_enter":
			add_remote(ev)
		"player_move":
			if remotes.has(ev["id"]):
				var r: Dictionary = remotes[ev["id"]]
				r["target"] = Vector2(float(ev["x"]), float(ev["y"]))
				r["sprite"].flip_h = bool(ev.get("f", false))
		"player_leave":
			if remotes.has(ev["id"]):
				remotes[ev["id"]]["node"].queue_free()
				remotes.erase(ev["id"])
		"chat":
			show_bubble(str(ev["id"]), str(ev["text"]))


func set_tile(x: int, y: int, layer: String, id: int, tree: Variant = {}) -> void:
	var idx := y * _w + x
	if layer == "fg":
		_fg[idx] = id
		if id == Tiles.AIR or id == Tiles.TREE:
			fg_layer.erase_cell(Vector2i(x, y))
		else:
			fg_layer.set_cell(Vector2i(x, y), 0, Vector2i(id, 0))
		if id == Tiles.TREE and tree is Dictionary and not tree.is_empty():
			trees[idx] = tree
		elif trees.has(idx):
			trees.erase(idx)
		_update_tree_node(idx)
	else:
		_bg[idx] = id
		if id == Tiles.AIR:
			bg_layer.erase_cell(Vector2i(x, y))
		else:
			bg_layer.set_cell(Vector2i(x, y), 0, Vector2i(id, 0))
	var key := "%s:%d" % [layer, idx]
	if _cracks.has(key):
		_cracks[key]["node"].queue_free()
		_cracks.erase(key)


func fg_at(t: Vector2i) -> int:
	if t.x < 0 or t.y < 0 or t.x >= _w or t.y >= _h:
		return Tiles.BEDROCK
	return _fg[t.y * _w + t.x]


func bg_at(t: Vector2i) -> int:
	if t.x < 0 or t.y < 0 or t.x >= _w or t.y >= _h:
		return Tiles.AIR
	return _bg[t.y * _w + t.x]


func tile_at_screen(screen_pos: Vector2) -> Vector2i:
	var p := get_viewport().canvas_transform.affine_inverse() * screen_pos
	return Vector2i(floori(p.x / TileArt.S), floori(p.y / TileArt.S))


func in_reach(t: Vector2i) -> bool:
	var center := player_pos + PlayerPhysics.BOX / 2.0
	var tc := (Vector2(t) + Vector2(0.5, 0.5)) * TileArt.S
	return center.distance_to(tc) <= Rules.REACH_TILES * TileArt.S


func server_now() -> float:
	return Time.get_unix_time_from_system() + _server_offset


# ================================================================= other players

func add_remote(ev: Dictionary) -> void:
	var id := str(ev["id"])
	if id == my_id or remotes.has(id):
		return
	var node := Node2D.new()
	var sprite := Sprite2D.new()
	sprite.texture = PlayerArt.texture()
	sprite.centered = false
	sprite.position = Vector2((PlayerPhysics.BOX.x - 32.0) / 2.0, PlayerPhysics.BOX.y - 32.0)
	sprite.modulate = Color.from_hsv(float(abs(id.hash()) % 1000) / 1000.0, 0.35, 1.0)
	sprite.flip_h = bool(ev.get("f", false))
	node.add_child(sprite)
	node.add_child(_name_label(str(ev.get("name", "?")), Color.WHITE))
	var pos := Vector2(float(ev["x"]), float(ev["y"]))
	node.position = pos
	add_child(node)
	if player:
		move_child(player, -1)  # keep yourself drawn on top
	remotes[id] = {"node": node, "sprite": sprite, "target": pos, "name": str(ev.get("name", "?")),
		"bot": bool(ev.get("bot", false))}


func _update_remotes(delta: float) -> void:
	for id in remotes:
		var r: Dictionary = remotes[id]
		var node: Node2D = r["node"]
		var target: Vector2 = r["target"]
		if node.position.distance_to(target) > 96.0:
			node.position = target
		else:
			node.position = node.position.lerp(target, minf(1.0, delta * 12.0))


func _name_label(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(80, 12)
	l.position = Vector2(PlayerPhysics.BOX.x / 2.0 - 40.0, -14.0)
	return l


func show_bubble(id: String, text: String) -> void:
	var holder: Node2D = null
	if id == my_id:
		holder = player
	elif remotes.has(id):
		holder = remotes[id]["node"]
	if holder == null:
		return
	if _bubbles.has(id) and is_instance_valid(_bubbles[id]["node"]):
		_bubbles[id]["node"].queue_free()
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(0.1, 0.1, 0.15))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.92)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	l.add_theme_stylebox_override("normal", sb)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(90, 0)
	l.size = Vector2(90, 0)
	l.position = Vector2(PlayerPhysics.BOX.x / 2.0 - 45.0, -30.0)
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	holder.add_child(l)
	_bubbles[id] = {"node": l, "t": 5.0}


# ================================================================= trees, cracks

func _update_tree_node(idx: int) -> void:
	if not trees.has(idx):
		if _tree_nodes.has(idx):
			_tree_nodes[idx].queue_free()
			_tree_nodes.erase(idx)
		return
	var tree: Dictionary = trees[idx]
	var block := int(tree["seed"])
	var age := server_now() - float(tree["t"])
	var grow := Items.grow_time(block)
	var stage := 0 if age < grow * 0.5 else (1 if age < grow else 2)
	var spr: Sprite2D = _tree_nodes.get(idx)
	if spr == null:
		spr = Sprite2D.new()
		spr.centered = false
		spr.position = Vector2(idx % _w, idx / _w) * TileArt.S
		add_child(spr)
		if player:
			move_child(player, -1)
		_tree_nodes[idx] = spr
	spr.texture = TileArt.tree_texture(block, stage)


func tree_info(t: Vector2i) -> Dictionary:
	var idx := t.y * _w + t.x
	if not trees.has(idx):
		return {}
	var tree: Dictionary = trees[idx]
	var left := Items.grow_time(int(tree["seed"])) - (server_now() - float(tree["t"]))
	return {"block": int(tree["seed"]), "seconds_left": maxf(0.0, left)}


func _show_crack(x: int, y: int, layer: String, amount: float) -> void:
	var key := "%s:%d" % [layer, y * _w + x]
	var c: Dictionary = _cracks.get(key, {})
	if c.is_empty():
		var spr := Sprite2D.new()
		spr.texture = TileArt.crack_texture()
		spr.centered = false
		spr.position = Vector2(x, y) * TileArt.S
		add_child(spr)
		c = {"node": spr}
		_cracks[key] = c
	c["t"] = 4.0
	c["node"].modulate = Color(1, 1, 1, clampf(amount, 0.25, 1.0))


func _update_effects(delta: float) -> void:
	for key in _cracks.keys():
		_cracks[key]["t"] = float(_cracks[key]["t"]) - delta
		if float(_cracks[key]["t"]) <= 0.0:
			_cracks[key]["node"].queue_free()
			_cracks.erase(key)
	for id in _bubbles.keys():
		_bubbles[id]["t"] = float(_bubbles[id]["t"]) - delta
		if float(_bubbles[id]["t"]) <= 0.0 or not is_instance_valid(_bubbles[id]["node"]):
			if is_instance_valid(_bubbles[id]["node"]):
				_bubbles[id]["node"].queue_free()
			_bubbles.erase(id)
	_tree_timer += delta
	if _tree_timer >= 1.0:
		_tree_timer = 0.0
		for idx in trees:
			_update_tree_node(idx)


# ================================================================= placement marks

## Same rules the server uses, so a mark means "the server will accept it".
func can_place(item: int, t: Vector2i) -> bool:
	if item == 0 or t.x < 0 or t.y < 0 or t.x >= _w or t.y >= _h or not in_reach(t):
		return false
	if Items.is_seed(item):
		return can_build and fg_at(t) == Tiles.AIR and t.y + 1 < _h \
			and PlayerPhysics.is_solid(_fg, _w, _h, t.x, t.y + 1)
	if not Tiles.DEFS.has(item):
		return false
	var def: Dictionary = Tiles.DEFS[item]
	if item == Tiles.WORLD_LOCK:
		if not lock_allowed:
			return false
	elif not can_build:
		return false
	if def["layer"] == "fg":
		if fg_at(t) != Tiles.AIR:
			return false
		if def["solid"]:
			var tile := Rect2(Vector2(t) * TileArt.S, Vector2.ONE * TileArt.S)
			if Rect2(player_pos, PlayerPhysics.BOX).intersects(tile):
				return false
			for id in remotes:
				if Rect2(remotes[id]["target"], PlayerPhysics.BOX).intersects(tile):
					return false
		return true
	return bg_at(t) == Tiles.AIR


func update_marks() -> void:
	if _marks_node == null:
		return
	var found: Array[Vector2i] = []
	if place_item != 0:
		var c := Vector2i(((player_pos + PlayerPhysics.BOX / 2.0) / TileArt.S).floor())
		var r := ceili(Rules.REACH_TILES)
		for y in range(c.y - r, c.y + r + 1):
			for x in range(c.x - r, c.x + r + 1):
				if can_place(place_item, Vector2i(x, y)):
					found.append(Vector2i(x, y))
	if found != marks:
		marks = found
		_marks_node.queue_redraw()


func _draw_marks() -> void:
	var s := float(TileArt.S)
	for t in marks:
		var r := Rect2(Vector2(t) * s + Vector2(2, 2), Vector2(s - 4, s - 4))
		_marks_node.draw_rect(r, Color(1, 1, 1, 0.16), true)
		_marks_node.draw_rect(r, Color(1, 1, 1, 0.85), false, 2.0)
