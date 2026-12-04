extends Node2D
## Draws a world (background + foreground tiles), moves the local player and
## keeps the camera on the player.

signal player_moved(pos: Vector2, vel: Vector2)

const WorldGen := preload("res://shared/world_gen.gd")
const PlayerPhysics := preload("res://shared/player_physics.gd")
const TileArt := preload("res://client/world/tile_art.gd")
const PlayerArt := preload("res://client/world/player_art.gd")

## Zoom is set so you see between these many tiles across the screen.
const MIN_TILES_ACROSS := 20.0
const MAX_TILES_ACROSS := 35.0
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
var _zoom_tiles := 26.0       # current tiles across (zoom level)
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
	player_sprite.position = Vector2((PlayerPhysics.BOX.x - 32.0) / 2.0, PlayerPhysics.BOX.y - 64.0 + 2.0)
	player.add_child(player_sprite)
	player_pos = PlayerPhysics.spawn_pos(spawn)
	player.position = player_pos

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world_size_px.x)
	camera.limit_bottom = int(world_size_px.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 10.0
	add_child(camera)
	camera.make_current()
	_update_camera(true)
	return true


func zoom_by(factor: float) -> void:
	if camera == null:
		return
	_zoom_tiles = clampf(_zoom_tiles / factor, MIN_TILES_ACROSS, MAX_TILES_ACROSS)
	_update_camera(false)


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
	player.position = player_pos

	# Simple animation: face walking direction, bob while walking.
	if input_x != 0.0:
		player_sprite.flip_h = input_x < 0.0
	if on_floor and absf(player_vel.x) > 1.0:
		_anim_time += delta
		player_sprite.position.y = PlayerPhysics.BOX.y - 64.0 + 2.0 - absf(sin(_anim_time * 14.0)) * 2.0
	else:
		_anim_time = 0.0
		player_sprite.position.y = PlayerPhysics.BOX.y - 64.0 + 2.0

	_update_camera(false)

	_send_timer += delta
	if _send_timer >= SEND_INTERVAL:
		_send_timer = 0.0
		if player_pos.distance_to(_last_sent) > 0.5:
			_last_sent = player_pos
			player_moved.emit(player_pos, player_vel)


func _update_camera(instant: bool) -> void:
	var vp_w := get_viewport_rect().size.x
	camera.zoom = Vector2.ONE * (vp_w / (TileArt.S * _zoom_tiles))
	camera.position = player_pos + PlayerPhysics.BOX / 2.0
	if instant:
		camera.reset_smoothing()
