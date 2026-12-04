extends Node2D
## Draws a world (background + foreground tiles) and owns the camera.

const WorldGen := preload("res://shared/world_gen.gd")
const TileArt := preload("res://client/world/tile_art.gd")

const ZOOM_MIN := 0.6
const ZOOM_MAX := 3.0

var fg_layer: TileMapLayer
var bg_layer: TileMapLayer
var camera: Camera2D
var world_size_px := Vector2.ZERO
var spawn := Vector2i.ZERO


func build(tiles: Dictionary) -> bool:
	var data := WorldGen.decode(tiles)
	if data.is_empty():
		return false
	var w := int(data["w"])
	var h := int(data["h"])
	var fg: PackedByteArray = data["fg"]
	var bg: PackedByteArray = data["bg"]
	spawn = data["spawn"]

	bg_layer = TileMapLayer.new()
	bg_layer.tile_set = TileArt.tileset()
	bg_layer.modulate = Color(0.75, 0.75, 0.8)
	add_child(bg_layer)
	fg_layer = TileMapLayer.new()
	fg_layer.tile_set = TileArt.tileset()
	add_child(fg_layer)
	for y in h:
		for x in w:
			var i := y * w + x
			if fg[i] != 0:
				fg_layer.set_cell(Vector2i(x, y), 0, Vector2i(fg[i], 0))
			if bg[i] != 0:
				bg_layer.set_cell(Vector2i(x, y), 0, Vector2i(bg[i], 0))

	world_size_px = Vector2(w, h) * TileArt.S
	camera = Camera2D.new()
	camera.zoom = Vector2(1.6, 1.6)
	camera.position = (Vector2(spawn) + Vector2(0.5, 0.5)) * TileArt.S
	add_child(camera)
	camera.make_current()
	return true


func pan(screen_delta: Vector2) -> void:
	camera.position -= screen_delta / camera.zoom
	_clamp_camera()


func zoom_by(factor: float) -> void:
	var z := clampf(camera.zoom.x * factor, ZOOM_MIN, ZOOM_MAX)
	camera.zoom = Vector2(z, z)
	_clamp_camera()


func _process(_delta: float) -> void:
	if camera:
		_clamp_camera()


## Keep the camera inside the world (or centered if the world is smaller than the screen).
func _clamp_camera() -> void:
	var view := get_viewport_rect().size / camera.zoom
	var p := camera.position
	for axis in 2:
		if view[axis] >= world_size_px[axis]:
			p[axis] = world_size_px[axis] / 2.0
		else:
			p[axis] = clampf(p[axis], view[axis] / 2.0, world_size_px[axis] - view[axis] / 2.0)
	camera.position = p
