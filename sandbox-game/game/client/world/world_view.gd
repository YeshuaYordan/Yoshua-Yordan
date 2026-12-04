extends Node2D
## Draws a world (background + foreground tiles), moves the local player and
## keeps the camera on the player.

signal player_moved(pos: Vector2, vel: Vector2)

const WorldGen := preload("res://shared/world_gen.gd")
const PlayerPhysics := preload("res://shared/player_physics.gd")
const TileArt := preload("res://client/world/tile_art.gd")
const PlayerArt := preload("res://client/world/player_art.gd")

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


func build(tiles: Dictionary) -> bool:
	var data := WorldGen.decode(tiles)
	if data.is_empty():
		return false
	_w = int(data["w"])
	_h = int(data["h"])
	_fg = data["fg"]
	var bg: PackedByteArray = data["bg"]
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

	player = Node2D.new()
	player.name = "Player"
	add_child(player)
	player_sprite = Sprite2D.new()
	player_sprite.texture = PlayerArt.texture()
	player_sprite.centered = false
	player_sprite.position = Vector2((PlayerPhysics.BOX.x - 32.0) / 2.0, PlayerPhysics.BOX.y - 32.0)
	player.add_child(player_sprite)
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
	var input_x := Input.get_axis("move_left", "move_right")
	var jump := Input.is_action_pressed("jump")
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
