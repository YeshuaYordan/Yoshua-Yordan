extends CanvasLayer
## Screen overlay: cash counter, first-time hint, version number.

var cash_label: Label
var hint: Label
var _hint_hidden := false
var boss_pointer: Control


class BossPointer extends Control:
	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(34, 0), Vector2(-14, -26), Vector2(-14, 26)]),
				Color(0.62, 0.3, 0.95))
		draw_polyline(PackedVector2Array([Vector2(34, 0), Vector2(-14, -26), Vector2(-14, 26), Vector2(34, 0)]),
				Color.WHITE, 4.0, true)


func _ready() -> void:
	# cash pill, top right
	var pill := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.1, 0.16, 0.7)
	box.set_corner_radius_all(32)
	box.content_margin_left = 16
	box.content_margin_right = 28
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	pill.add_theme_stylebox_override("panel", box)
	pill.anchor_left = 1.0
	pill.anchor_right = 1.0
	pill.offset_left = -250
	pill.offset_right = -24
	pill.offset_top = 40
	pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(pill)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	pill.add_child(row)

	var bill := Panel.new()
	var bill_box := StyleBoxFlat.new()
	bill_box.bg_color = Color(0.3, 0.8, 0.3)
	bill_box.border_color = Color(0.15, 0.55, 0.2)
	bill_box.set_border_width_all(4)
	bill_box.set_corner_radius_all(6)
	bill.add_theme_stylebox_override("panel", bill_box)
	bill.custom_minimum_size = Vector2(56, 36)
	bill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bill)

	cash_label = Label.new()
	cash_label.text = "0"
	cash_label.add_theme_font_size_override("font_size", 40)
	cash_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(cash_label)

	# first-time hint
	hint = Label.new()
	hint.text = "Drag anywhere to move"
	hint.add_theme_font_size_override("font_size", 38)
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	hint.add_theme_constant_override("outline_size", 10)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.anchor_left = 0.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_top = -260
	hint.offset_bottom = -200
	add_child(hint)

	boss_pointer = BossPointer.new()
	boss_pointer.visible = false
	boss_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_pointer)
	var boss_label := Label.new()
	boss_label.text = "BOSS"
	boss_label.add_theme_font_size_override("font_size", 26)
	boss_label.add_theme_constant_override("outline_size", 8)
	boss_label.add_theme_color_override("font_outline_color", Color(0.2, 0.05, 0.35))
	boss_label.position = Vector2(-34, 28)
	boss_pointer.add_child(boss_label)

	# version, bottom left
	var ver := Label.new()
	ver.text = "v" + str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	ver.add_theme_font_size_override("font_size", 20)
	ver.modulate = Color(1, 1, 1, 0.6)
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = 16
	ver.offset_top = -40
	add_child(ver)


func toast(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 48)
	l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.15))
	l.add_theme_constant_override("outline_size", 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_right = 1.0
	l.offset_top = 300
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "offset_top", 240.0, 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.5)
	tw.tween_callback(l.queue_free)


func set_boss_pointer(show: bool, pos: Vector2, angle: float) -> void:
	boss_pointer.visible = show
	if show:
		boss_pointer.position = pos
		boss_pointer.rotation = angle
		boss_pointer.get_child(0).rotation = -angle   # keep the word upright


func set_cash(amount: int) -> void:
	cash_label.text = str(amount)


func hide_hint() -> void:
	if _hint_hidden:
		return
	_hint_hidden = true
	create_tween().tween_property(hint, "modulate:a", 0.0, 0.6)
