extends RefCounted
## Small helpers so every screen looks the same. Built in code (no big .tscn files).

const COLOR_GREEN := Color(0.24, 0.66, 0.31)
const COLOR_BLUE := Color(0.22, 0.47, 0.78)
const COLOR_ORANGE := Color(0.91, 0.55, 0.16)
const COLOR_TEAL := Color(0.12, 0.6, 0.6)
const COLOR_SLATE := Color(0.35, 0.4, 0.48)
const COLOR_RED := Color(0.78, 0.25, 0.22)
const COLOR_PANEL := Color(0.09, 0.13, 0.2, 0.92)


static func box(color: Color, radius: int = 12, pad: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad * 0.5
	sb.content_margin_bottom = pad * 0.5
	sb.border_color = color.darkened(0.35)
	sb.border_width_bottom = 5
	return sb


static func button(text: String, color: Color, font_size: int = 34) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_stylebox_override("normal", box(color))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.2)))
	b.add_theme_stylebox_override("disabled", box(color.darkened(0.45)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	b.add_theme_constant_override("outline_size", 6)
	return b


static func label(text: String, font_size: int = 30, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 8)
	return l


static func text_input(placeholder: String, max_len: int, font_size: int = 34) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.max_length = max_len
	e.custom_minimum_size = Vector2(0, 76)
	e.add_theme_font_size_override("font_size", font_size)
	e.add_theme_stylebox_override("normal", box(Color(0.93, 0.95, 0.98), 10, 18))
	e.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	e.add_theme_color_override("font_color", Color(0.1, 0.1, 0.15))
	e.add_theme_color_override("font_placeholder_color", Color(0.45, 0.48, 0.55))
	e.add_theme_color_override("caret_color", Color(0.1, 0.1, 0.15))
	return e


static func full_rect(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func color_rect(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
