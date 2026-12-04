extends Control
## World lobby: type a world name to enter it (it is created if it doesn't exist),
## or tap a world in Top / My / Recently Visited.

signal world_entered(world: Dictionary)
signal logout_requested

const UI := preload("res://client/ui/ui_kit.gd")
const Rules := preload("res://shared/rules.gd")

var world_edit: LineEdit
var enter_button: Button
var error_label: Label
var online_label: Label
var top_list: HFlowContainer
var mine_list: HFlowContainer
var recent_list: HFlowContainer


func _ready() -> void:
	name = "LobbyScreen"
	UI.full_rect(self)
	add_child(UI.full_rect(UI.color_rect(Color(0.1, 0.2, 0.3))))

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(UI.full_rect(margin))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)

	# Top bar
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 20)
	col.add_child(bar)
	bar.add_child(UI.label("Hi, " + str(Net.account.get("name", "?")), 32, Color(1, 0.95, 0.6)))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	online_label = UI.label("", 28)
	bar.add_child(online_label)
	var logout := UI.button("Logout", UI.COLOR_RED, 26)
	logout.pressed.connect(func() -> void: logout_requested.emit())
	bar.add_child(logout)

	# World name row
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	row.add_child(UI.label("World Name:", 34))
	world_edit = UI.text_input("e.g. MYHOUSE", Rules.WORLD_NAME_MAX, 36)
	world_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_edit.text_changed.connect(_on_text_changed)
	world_edit.text_submitted.connect(func(_t: String) -> void: _on_enter())
	row.add_child(world_edit)
	enter_button = UI.button("Enter World", UI.COLOR_GREEN, 36)
	enter_button.custom_minimum_size = Vector2(260, 76)
	enter_button.pressed.connect(_on_enter)
	row.add_child(enter_button)

	error_label = UI.label("", 26, Color(1, 0.55, 0.5))
	col.add_child(error_label)

	# World lists
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var lists := VBoxContainer.new()
	lists.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lists.add_theme_constant_override("separation", 10)
	scroll.add_child(lists)
	top_list = _section(lists, "Top Worlds")
	mine_list = _section(lists, "My Worlds")
	recent_list = _section(lists, "Recently Visited")

	refresh()


func _section(parent: Container, title: String) -> HFlowContainer:
	parent.add_child(UI.label(title, 28, Color(0.75, 0.85, 1)))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 12)
	parent.add_child(flow)
	return flow


func refresh() -> void:
	var r := Net.request({"type": "lobby"})
	if not r.get("ok", false):
		error_label.text = Rules.error_text(str(r.get("error", "")))
		return
	online_label.text = "Online: %d" % int(r.get("online", 0))
	_fill(top_list, r.get("top", []), UI.COLOR_ORANGE, "No worlds yet. Create the first one!")
	_fill(mine_list, r.get("mine", []), UI.COLOR_TEAL, "Place a World Lock to own a world (coming in Stage 6).")
	_fill(recent_list, r.get("recent", []), UI.COLOR_SLATE, "Worlds you visit show up here.")


func _fill(flow: HFlowContainer, worlds: Array, color: Color, empty_text: String) -> void:
	for c in flow.get_children():
		c.queue_free()
	if worlds.is_empty():
		flow.add_child(UI.label(empty_text, 24, Color(1, 1, 1, 0.55)))
		return
	for w in worlds:
		var world_name := str(w["name"])
		var players := int(w.get("players", 0))
		var text := world_name if players == 0 else "%s (%d)" % [world_name, players]
		var b := UI.button(text, color, 28)
		b.pressed.connect(func() -> void:
			world_edit.text = world_name
			_on_enter())
		flow.add_child(b)


func _on_text_changed(t: String) -> void:
	# World names are capitals only; fix as the player types.
	var upper := t.to_upper()
	if upper != t:
		var caret := world_edit.caret_column
		world_edit.text = upper
		world_edit.caret_column = caret


func _on_enter() -> void:
	var world_name := Rules.normalize_world_name(world_edit.text)
	var e := Rules.validate_world_name(world_name)
	if e != "":
		error_label.text = Rules.error_text(e)
		return
	var r := Net.request({"type": "enter_world", "name": world_name})
	if not r.get("ok", false):
		error_label.text = Rules.error_text(str(r.get("error", "")))
		return
	error_label.text = ""
	world_entered.emit(r["world"])
