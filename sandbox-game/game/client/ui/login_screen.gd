extends Control
## Login screen. Test builds: "dev login" (type a name). Google login comes with the online phase.

signal logged_in

const UI := preload("res://client/ui/ui_kit.gd")
const Rules := preload("res://shared/rules.gd")

var name_edit: LineEdit
var play_button: Button
var error_label: Label


func _ready() -> void:
	name = "LoginScreen"
	UI.full_rect(self)
	add_child(UI.full_rect(UI.color_rect(Color(0.38, 0.72, 0.95))))
	var ground := UI.color_rect(Color(0.45, 0.3, 0.18))
	add_child(ground)
	ground.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	ground.offset_top = -110
	var grass := UI.color_rect(Color(0.3, 0.7, 0.25))
	add_child(grass)
	grass.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	grass.offset_top = -126
	grass.offset_bottom = -110

	var center := CenterContainer.new()
	add_child(UI.full_rect(center))
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(620, 0)
	col.add_theme_constant_override("separation", 16)
	center.add_child(col)

	var title := UI.label("VICETOPIA", 96, Color(1, 0.95, 0.6))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var google := UI.button("Sign in with Google (online phase)", UI.COLOR_SLATE, 28)
	google.disabled = true
	google.custom_minimum_size = Vector2(0, 70)
	col.add_child(google)

	var dev_title := UI.label("Test login: type a name", 26)
	dev_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(dev_title)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	name_edit = UI.text_input("Your name", Rules.PLAYER_NAME_MAX)
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_submitted.connect(func(_t: String) -> void: _on_play())
	row.add_child(name_edit)
	play_button = UI.button("Play", UI.COLOR_GREEN, 38)
	play_button.custom_minimum_size = Vector2(170, 76)
	play_button.pressed.connect(_on_play)
	row.add_child(play_button)

	error_label = UI.label("", 26, Color(1, 0.55, 0.5))
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(error_label)

	var version := UI.label("v" + str(ProjectSettings.get_setting("application/config/version", "dev")), 28)
	add_child(version)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	version.offset_left = -220
	version.offset_top = -60
	version.offset_right = -24
	version.offset_bottom = -16
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _on_play() -> void:
	var player_name := name_edit.text.strip_edges()
	var e := Rules.validate_player_name(player_name)
	if e != "":
		error_label.text = Rules.error_text(e)
		return
	var r := Net.login_dev(player_name)
	if not r.get("ok", false):
		error_label.text = Rules.error_text(str(r.get("error", "")))
		return
	error_label.text = ""
	logged_in.emit()
