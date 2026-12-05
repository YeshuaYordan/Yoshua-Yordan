extends Control
## Floating joystick: touch anywhere and drag. `direction` is a Vector2 with length 0..1
## (x = right, y = down on screen, which is also +Z in the world).

const RADIUS := 110.0
const DEAD_ZONE := 10.0

var direction := Vector2.ZERO
var active := false

var _touch := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _touch == -1:
			_touch = t.index
			_origin = t.position
			_knob = t.position
			active = true
			queue_redraw()
		elif not t.pressed and t.index == _touch:
			release()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _touch:
			var off := d.position - _origin
			if off.length() > RADIUS:
				off = off.normalized() * RADIUS
			_knob = _origin + off
			direction = Vector2.ZERO if off.length() < DEAD_ZONE else off / RADIUS
			queue_redraw()


func release() -> void:
	_touch = -1
	active = false
	direction = Vector2.ZERO
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release()


func _draw() -> void:
	if not active:
		return
	draw_circle(_origin, RADIUS, Color(1, 1, 1, 0.15))
	draw_arc(_origin, RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.55), 4.0, true)
	draw_circle(_knob, 46.0, Color(1, 1, 1, 0.8))
