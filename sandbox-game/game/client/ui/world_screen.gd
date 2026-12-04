extends Control
## In-world screen: the world view, the player, touch controls and the HUD.

signal exit_requested

const UI := preload("res://client/ui/ui_kit.gd")
const WorldView := preload("res://client/world/world_view.gd")
const TouchControls := preload("res://client/ui/touch_controls.gd")

var world: Dictionary = {}
var world_view: WorldView
var controls: TouchControls
var rejected_moves := 0
var _touches := {}


func _ready() -> void:
	name = "WorldScreen"
	UI.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full_rect(UI.color_rect(Color(0.45, 0.75, 0.97))))

	var container := SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full_rect(container))
	var vp := SubViewport.new()
	vp.transparent_bg = true
	container.add_child(vp)
	world_view = WorldView.new()
	vp.add_child(world_view)
	var built := world_view.build(world.get("tiles", {}))
	world_view.player_moved.connect(_on_player_moved)

	# HUD
	var hud := MarginContainer.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.full_rect(hud))
	UI.apply_safe_margins(hud, 20)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hud.add_child(top)
	top.add_child(UI.label(str(world.get("name", "?")), 34, Color(1, 0.95, 0.6)))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	var exit := UI.button("Exit World", UI.COLOR_RED, 28)
	exit.name = "ExitButton"
	exit.pressed.connect(func() -> void: exit_requested.emit())
	top.add_child(exit)

	var hint_text := "◀ ▶ walk · jump button · pinch or +/− to zoom"
	if world.get("created", false):
		hint_text = "New world created!  " + hint_text
	if not built:
		hint_text = "Could not load this world."
	var hint := UI.label(hint_text, 22, Color(1, 1, 1, 0.85))
	var hint_box := VBoxContainer.new()
	hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 64)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_box.add_child(gap)
	hint_box.add_child(hint)
	hud.add_child(hint_box)

	var zoom_row := HBoxContainer.new()
	zoom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zoom_row.alignment = BoxContainer.ALIGNMENT_END
	zoom_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	zoom_row.add_theme_constant_override("separation", 12)
	hud.add_child(zoom_row)
	var zoom_out := UI.button(" − ", UI.COLOR_SLATE, 34)
	zoom_out.pressed.connect(func() -> void: world_view.zoom_by(1.0 / 1.2))
	zoom_row.add_child(zoom_out)
	var zoom_in := UI.button(" + ", UI.COLOR_SLATE, 34)
	zoom_in.pressed.connect(func() -> void: world_view.zoom_by(1.2))
	zoom_row.add_child(zoom_in)

	controls = TouchControls.new()
	add_child(controls)


func _on_player_moved(pos: Vector2, vel: Vector2) -> void:
	var r := Net.request({"type": "move", "x": pos.x, "y": pos.y, "vx": vel.x, "vy": vel.y})
	if not r.get("ok", false) and r.get("error", "") == "bad_move":
		rejected_moves += 1
		world_view.snap_to(Vector2(float(r["x"]), float(r["y"])))


## Pinch with two fingers (in the upper part of the screen, away from the
## walk/jump buttons) to zoom. Mouse wheel zooms on a computer.
func _input(event: InputEvent) -> void:
	if world_view == null or world_view.camera == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed and event.position.y < get_viewport_rect().size.y * 0.65:
			_touches[event.index] = event.position
		elif not event.pressed:
			_touches.erase(event.index)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		var prev: Vector2 = _touches[event.index]
		_touches[event.index] = event.position
		if _touches.size() == 2:
			var other_pos := Vector2.ZERO
			for k in _touches:
				if k != event.index:
					other_pos = _touches[k]
			var old_d := prev.distance_to(other_pos)
			var new_d: float = event.position.distance_to(other_pos)
			if old_d > 10.0:
				world_view.zoom_by(new_d / old_d)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			world_view.zoom_by(1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			world_view.zoom_by(1.0 / 1.1)
