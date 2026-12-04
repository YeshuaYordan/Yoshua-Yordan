extends CanvasLayer
## On-screen multi-touch controls: walk left/right (bottom left), jump (bottom right).
## Uses TouchScreenButton so you can walk and jump with two fingers at the same time.
## Keyboard also works (A/D or arrows, Space/W/Up) for testing on a computer.

const UI := preload("res://client/ui/ui_kit.gd")
const SIZE := 130

var left: TouchScreenButton
var right: TouchScreenButton
var jump: TouchScreenButton


static func setup_actions() -> void:
	var keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE, KEY_W, KEY_UP],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


func _ready() -> void:
	layer = 5
	setup_actions()
	left = _make("move_left", _arrow_texture(false))
	right = _make("move_right", _arrow_texture(true))
	jump = _make("jump", _jump_texture())
	get_viewport().size_changed.connect(_layout)
	_layout()


func _make(action: String, tex: Texture2D) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal = tex
	b.action = action
	b.passby_press = true
	b.modulate = Color(1, 1, 1, 0.75)
	add_child(b)
	b.pressed.connect(func() -> void: b.modulate = Color(1, 1, 1, 1))
	b.released.connect(func() -> void: b.modulate = Color(1, 1, 1, 0.75))
	return b


func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var probe := Control.new()
	add_child(probe)
	var safe := UI.safe_area_insets(probe)
	probe.queue_free()
	var bottom := vp.y - SIZE - 24 - safe.w
	left.position = Vector2(24 + safe.x, bottom)
	right.position = Vector2(24 + safe.x + SIZE + 20, bottom)
	jump.position = Vector2(vp.x - SIZE - 24 - safe.z, bottom)


static func _circle(img: Image, color: Color) -> void:
	var c := Vector2(SIZE, SIZE) / 2.0
	for y in SIZE:
		for x in SIZE:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d <= SIZE / 2.0 - 1.0:
				img.set_pixel(x, y, color if d < SIZE / 2.0 - 6.0 else color.darkened(0.4))


static func _arrow_texture(point_right: bool) -> Texture2D:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	_circle(img, Color(0.2, 0.25, 0.32, 0.8))
	for i in 40:
		var h := 40 - i
		var x := SIZE / 2 - 20 + i if point_right else SIZE / 2 + 20 - i
		img.fill_rect(Rect2i(x, SIZE / 2 - h, 1, h * 2), Color.WHITE)
	return ImageTexture.create_from_image(img)


static func _jump_texture() -> Texture2D:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	_circle(img, Color(0.24, 0.66, 0.31, 0.85))
	for i in 34:
		var y := SIZE / 2 - 24 + i
		img.fill_rect(Rect2i(SIZE / 2 - i, y, i * 2, 1), Color.WHITE)
	img.fill_rect(Rect2i(SIZE / 2 - 10, SIZE / 2 + 10, 20, 18), Color.WHITE)
	return ImageTexture.create_from_image(img)


## True if a screen position is on (or right next to) one of the buttons.
func covers(pos: Vector2) -> bool:
	for b in [left, right, jump]:
		if b and Rect2(b.position - Vector2(20, 20), Vector2(SIZE + 40, SIZE + 40)).has_point(pos):
			return true
	return false
