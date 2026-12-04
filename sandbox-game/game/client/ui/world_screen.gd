extends Control
## In-world screen: the world view plus the HUD (world name, exit, zoom).
## Stage 2: look around only. Character + building come in Stage 3-4.

signal exit_requested

const UI := preload("res://client/ui/ui_kit.gd")
const WorldView := preload("res://client/world/world_view.gd")

var world: Dictionary = {}
var world_view: WorldView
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

	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom.add_theme_constant_override("separation", 12)
	hud.add_child(bottom)
	var hint_text := "Drag to look around · pinch to zoom"
	if world.get("created", false):
		hint_text = "New world created! " + hint_text
	if not built:
		hint_text = "Could not load this world."
	bottom.add_child(UI.label(hint_text, 24, Color(1, 1, 1, 0.85)))
	var spacer2 := Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(spacer2)
	var zoom_out := UI.button(" − ", UI.COLOR_SLATE, 34)
	zoom_out.pressed.connect(func() -> void: world_view.zoom_by(1.0 / 1.25))
	bottom.add_child(zoom_out)
	var zoom_in := UI.button(" + ", UI.COLOR_SLATE, 34)
	zoom_in.pressed.connect(func() -> void: world_view.zoom_by(1.25))
	bottom.add_child(zoom_in)


## Touch: one finger drags the camera, two fingers pinch-zoom. Mouse wheel zooms (desktop).
func _input(event: InputEvent) -> void:
	if world_view == null or world_view.camera == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
	elif event is InputEventScreenDrag:
		var prev: Vector2 = _touches.get(event.index, event.position - event.relative)
		_touches[event.index] = event.position
		if _touches.size() == 1:
			world_view.pan(event.relative)
		elif _touches.size() == 2:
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
