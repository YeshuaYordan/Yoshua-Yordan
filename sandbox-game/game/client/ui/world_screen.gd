extends Control
## In-world screen: the world, touch controls, hotbar, bag, chat, players and
## World Lock panels. Every action goes to the server, which decides what happens.

signal exit_requested
signal kicked(reason: String)
signal session_ended(reason: String)

const UI := preload("res://client/ui/ui_kit.gd")
const WorldView := preload("res://client/world/world_view.gd")
const TouchControls := preload("res://client/ui/touch_controls.gd")
const TileArt := preload("res://client/world/tile_art.gd")
const Tiles := preload("res://shared/tiles.gd")
const Items := preload("res://shared/items.gd")
const Rules := preload("res://shared/rules.gd")
const DeviceGuard := preload("res://client/device_guard.gd")

const ACTION_INTERVAL := 0.2     # hold to punch/place 5 times a second
const GUARD_INTERVAL := 15.0     # phone cheat check
const HOTBAR_RECENT := 3
const CHAT_LINES := 7

var world: Dictionary = {}
var world_view: WorldView
var controls: TouchControls
var rejected_moves := 0
var info := {}                   # owner_id, owner_name, friends, public
var selected := 0                # item id in hand, 0 = fist
var recent_items: Array[int] = []
var last_message := ""           # last toast text (tests read it)
var panel_kind := ""             # "", "bag", "players", "world"
var guard_flags := {}

var _touches := {}
var _pinch := 1.0
var _hold_index := -1
var _hold_pos := Vector2.ZERO
var _hold_timer := 0.0
var _hold_first := true
var _confirm_tile := Vector2i(-999, -999)
var _confirm_time := 0.0
var _guard_timer := 0.0
var _panel_dirty := false
var _panel_refresh_timer := 0.0
var _toast_time := 0.0

var hud: Control
var name_label: Label
var owner_label: Label
var level_label: Label
var xp_bar: ProgressBar
var hotbar: HBoxContainer
var chat_log: VBoxContainer
var chat_bar: PanelContainer
var chat_edit: LineEdit
var toast: Label
var modal: Control
var panel_title: Label
var panel_body: VBoxContainer
var guard_overlay: Control
var guard_label: Label
var _blockers: Array[Control] = []


func _ready() -> void:
	name = "WorldScreen"
	UI.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	info = world.get("info", {})
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	add_child(sky_layer)
	sky_layer.add_child(UI.full_rect(UI.color_rect(Color(0.45, 0.75, 0.97))))

	world_view = WorldView.new()
	world_view.my_id = str(world.get("you", {}).get("id", Net.account.get("id", "")))
	world_view.set_server_time(float(world.get("now", Time.get_unix_time_from_system())))
	add_child(world_view)
	var built := world_view.build(world.get("tiles", {}))
	world_view.player_moved.connect(_on_player_moved)
	for p in world.get("players", []):
		world_view.add_remote(p)
	if world.has("you"):
		Net.you = world["you"]

	_build_hud()
	controls = TouchControls.new()
	add_child(controls)
	_build_modal()
	_build_guard_overlay()
	Net.server_event.connect(_on_server_event)

	_refresh_owner()
	_refresh_you()
	if not built:
		show_toast("Could not load this world.")
	elif world.get("created", false):
		show_toast("New world created! Place a World Lock to make it yours.")
	else:
		show_toast("Welcome to %s!" % world.get("name", ""))
	_run_guard.call_deferred()


func _exit_tree() -> void:
	# Leaving the world: reset the camera so the lobby is drawn normally.
	get_viewport().canvas_transform = Transform2D.IDENTITY


# ================================================================= HUD

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	hud = UI.full_rect(Control.new())
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	var safe := UI.safe_area_insets(hud)
	var left := 20.0 + safe.x
	var right := 20.0 + safe.z
	var top := 14.0 + safe.y

	# Top left: world name, owner, level.
	var info_box := VBoxContainer.new()
	info_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_theme_constant_override("separation", 2)
	info_box.position = Vector2(left, top)
	hud.add_child(info_box)
	name_label = UI.label(str(world.get("name", "?")), 30, Color(1, 0.95, 0.6))
	info_box.add_child(name_label)
	owner_label = UI.label("", 18, Color(0.9, 0.95, 1))
	info_box.add_child(owner_label)
	var lv_row := HBoxContainer.new()
	lv_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv_row.add_theme_constant_override("separation", 8)
	info_box.add_child(lv_row)
	level_label = UI.label("Lv 1", 20)
	lv_row.add_child(level_label)
	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size = Vector2(150, 14)
	xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_bar.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.5), 6, 0))
	xp_bar.add_theme_stylebox_override("fill", UI.box(Color(0.4, 0.85, 0.35), 6, 0))
	lv_row.add_child(xp_bar)

	# Chat log under the info.
	chat_log = VBoxContainer.new()
	chat_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_log.position = Vector2(left, top + 110)
	chat_log.custom_minimum_size = Vector2(520, 0)
	hud.add_child(chat_log)

	# Top right buttons.
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	buttons.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	buttons.offset_right = -right
	buttons.offset_top = top
	hud.add_child(buttons)
	_blockers.append(buttons)
	var chat_btn := UI.button("Chat", UI.COLOR_TEAL, 24)
	chat_btn.name = "ChatButton"
	chat_btn.pressed.connect(open_chat)
	buttons.add_child(chat_btn)
	var players_btn := UI.button("Players", UI.COLOR_BLUE, 24)
	players_btn.name = "PlayersButton"
	players_btn.pressed.connect(func() -> void: open_panel("players"))
	buttons.add_child(players_btn)
	var world_btn := UI.button("World", UI.COLOR_ORANGE, 24)
	world_btn.name = "WorldButton"
	world_btn.pressed.connect(func() -> void: open_panel("world"))
	buttons.add_child(world_btn)
	var exit := UI.button("Exit", UI.COLOR_RED, 24)
	exit.name = "ExitButton"
	exit.pressed.connect(func() -> void: exit_requested.emit())
	buttons.add_child(exit)

	# Zoom buttons, right side.
	var zoom := VBoxContainer.new()
	zoom.add_theme_constant_override("separation", 10)
	zoom.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	zoom.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	zoom.grow_vertical = Control.GROW_DIRECTION_BOTH
	zoom.offset_right = -right
	zoom.offset_top = -120
	hud.add_child(zoom)
	_blockers.append(zoom)
	var zoom_in := UI.button(" + ", UI.COLOR_SLATE, 30)
	zoom_in.pressed.connect(func() -> void: world_view.zoom_by(1.2))
	zoom.add_child(zoom_in)
	var zoom_out := UI.button(" − ", UI.COLOR_SLATE, 30)
	zoom_out.pressed.connect(func() -> void: world_view.zoom_by(1.0 / 1.2))
	zoom.add_child(zoom_out)

	# Hotbar, bottom middle.
	hotbar = HBoxContainer.new()
	hotbar.name = "Hotbar"
	hotbar.add_theme_constant_override("separation", 8)
	hotbar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hotbar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hotbar.offset_bottom = -(16.0 + safe.w)
	hud.add_child(hotbar)
	_blockers.append(hotbar)

	# Message in the middle top.
	toast = UI.label("", 24, Color(1, 1, 0.85))
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.offset_top = top + 70
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(toast)

	# Chat input (hidden until Chat is tapped).
	chat_bar = PanelContainer.new()
	chat_bar.add_theme_stylebox_override("panel", UI.box(UI.COLOR_PANEL, 12, 12))
	chat_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	chat_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	chat_bar.offset_top = top
	chat_bar.custom_minimum_size = Vector2(700, 0)
	chat_bar.visible = false
	hud.add_child(chat_bar)
	_blockers.append(chat_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	chat_bar.add_child(row)
	chat_edit = UI.text_input("Say something...", Rules.CHAT_MAX_LEN, 26)
	chat_edit.custom_minimum_size = Vector2(0, 60)
	chat_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_edit.text_submitted.connect(func(_t: String) -> void: send_chat())
	row.add_child(chat_edit)
	var send := UI.button("Send", UI.COLOR_GREEN, 24)
	send.pressed.connect(send_chat)
	row.add_child(send)
	var close := UI.button("X", UI.COLOR_RED, 24)
	close.pressed.connect(close_chat)
	row.add_child(close)


func _refresh_owner() -> void:
	if world_view:
		_sync_marks()
	var owner_name := str(info.get("owner_name", ""))
	if owner_name == "":
		owner_label.text = "No owner · anyone can build"
	elif info.get("public", false):
		owner_label.text = "Owner: %s · public (anyone can build)" % owner_name
	else:
		owner_label.text = "Owner: %s" % owner_name


func _refresh_you() -> void:
	var xp := int(Net.you.get("xp", 0))
	var lv := Rules.level_for_xp(xp)
	level_label.text = "Lv %d%s" % [lv, "" if Net.you.get("established", false) else " (new)"]
	var lo := Rules.xp_for_level(lv)
	var hi := Rules.xp_for_level(lv + 1)
	xp_bar.max_value = hi - lo
	xp_bar.value = xp - lo
	if selected != 0 and item_count(selected) <= 0:
		selected = 0
	_rebuild_hotbar()
	if panel_kind == "bag":
		_panel_dirty = true


func item_count(id: int) -> int:
	return int(Net.you.get("inventory", {}).get(str(id), 0))


func owned_items() -> Array[int]:
	var list: Array[int] = []
	for k in Net.you.get("inventory", {}):
		if int(Net.you["inventory"][k]) > 0:
			list.append(int(k))
	list.sort()
	return list


func hotbar_items() -> Array[int]:
	var list: Array[int] = [0]
	for id in recent_items:
		if item_count(id) > 0 and list.size() <= HOTBAR_RECENT:
			list.append(id)
	for id in owned_items():
		if list.size() > HOTBAR_RECENT:
			break
		if not list.has(id):
			list.append(id)
	return list


## World Lock rules for you, mirrored from the server (only used for the placement marks).
func can_build_here() -> bool:
	var owner_id := str(info.get("owner_id", ""))
	if owner_id == "" or owner_id == world_view.my_id or bool(info.get("public", false)):
		return true
	for f in info.get("friends", []):
		if str(f.get("id", "")) == world_view.my_id:
			return true
	return false


func _sync_marks() -> void:
	world_view.place_item = selected
	world_view.can_build = can_build_here()
	world_view.lock_allowed = str(info.get("owner_id", "")) == ""


func select_item(id: int) -> void:
	selected = id
	if id != 0:
		recent_items.erase(id)
		recent_items.push_front(id)
		recent_items = recent_items.slice(0, HOTBAR_RECENT)
	_rebuild_hotbar()


func _rebuild_hotbar() -> void:
	_sync_marks()
	for c in hotbar.get_children():
		c.queue_free()
	for id in hotbar_items():
		var b := _item_button(id, 84)
		b.pressed.connect(select_item.bind(id))
		hotbar.add_child(b)
	var bag := UI.button("Bag", UI.COLOR_ORANGE, 24)
	bag.name = "BagButton"
	bag.custom_minimum_size = Vector2(84, 84)
	bag.pressed.connect(func() -> void: open_panel("bag"))
	hotbar.add_child(bag)


func _item_button(id: int, size_px: int) -> Button:
	var color := Color(0.95, 0.75, 0.2) if id == selected else Color(0.12, 0.16, 0.24, 0.85)
	var b := UI.button("", color, 18)
	b.custom_minimum_size = Vector2(size_px, size_px)
	b.icon = TileArt.icon(id)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if id != 0:
		var count := UI.label(str(item_count(id)), 18)
		count.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		count.grow_vertical = Control.GROW_DIRECTION_BEGIN
		count.offset_right = -4
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(count)
	return b


func show_toast(text: String, seconds: float = 2.5) -> void:
	last_message = text
	toast.text = text
	toast.visible = true
	_toast_time = seconds


func add_chat_line(text: String, color: Color = Color.WHITE) -> void:
	var l := UI.label(text, 20, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(520, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_log.add_child(l)
	l.set_meta("t", 15.0)
	while chat_log.get_child_count() > CHAT_LINES:
		var old := chat_log.get_child(0)
		chat_log.remove_child(old)
		old.queue_free()


# ================================================================= chat

func open_chat() -> void:
	chat_bar.visible = true
	chat_edit.grab_focus()
	world_view.input_enabled = false


func close_chat() -> void:
	chat_bar.visible = false
	chat_edit.release_focus()
	world_view.input_enabled = guard_overlay == null or not guard_overlay.visible


func send_chat() -> void:
	var text := chat_edit.text.strip_edges()
	if text.is_empty():
		close_chat()
		return
	var r := Net.request({"type": "chat", "text": text})
	if r.get("ok", false):
		chat_edit.text = ""
		close_chat()
	else:
		var msg := Rules.error_text(str(r.get("error", "")))
		if r.has("until"):
			msg += " (%ds)" % int(maxf(0.0, float(r["until"]) - world_view.server_now()))
		add_chat_line(msg, Color(1, 0.55, 0.5))


# ================================================================= panels (bag, players, world)

func _build_modal() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	modal = UI.full_rect(Control.new())
	modal.visible = false
	layer.add_child(modal)
	var dim := UI.full_rect(UI.color_rect(Color(0, 0, 0, 0.45)))
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.add_child(dim)
	var center := UI.full_rect(CenterContainer.new())
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(UI.COLOR_PANEL, 16, 20))
	panel.custom_minimum_size = Vector2(820, 560)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	panel_title = UI.label("", 30, Color(1, 0.95, 0.6))
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(panel_title)
	var close := UI.button("Close", UI.COLOR_RED, 24)
	close.name = "ClosePanel"
	close.pressed.connect(close_panel)
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	panel_body = VBoxContainer.new()
	panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_body.add_theme_constant_override("separation", 10)
	scroll.add_child(panel_body)


func open_panel(kind: String) -> void:
	panel_kind = kind
	modal.visible = true
	_hold_index = -1
	_fill_panel()


func close_panel() -> void:
	panel_kind = ""
	modal.visible = false


func _fill_panel() -> void:
	for c in panel_body.get_children():
		panel_body.remove_child(c)
		c.queue_free()
	match panel_kind:
		"bag":
			_fill_bag()
		"players":
			_fill_players()
		"world":
			_fill_world()


func _fill_bag() -> void:
	panel_title.text = "Bag (%d/%d)" % [owned_items().size(), Items.MAX_SLOTS]
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	panel_body.add_child(grid)
	var ids: Array[int] = [0]
	ids.append_array(owned_items())
	for id in ids:
		var b := _item_button(id, 110)
		b.pressed.connect(func() -> void:
			select_item(id)
			close_panel()
			show_toast("Holding: " + ("Fist" if id == 0 else Items.item_name(id))))
		grid.add_child(b)
	panel_body.add_child(UI.label("Tap an item to hold it. Fist breaks blocks; seeds grow into trees.", 20,
		Color(0.8, 0.85, 0.95)))


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel_body.add_child(row)
	return row


func _small_button(row: Container, text: String, color: Color, action: Callable) -> Button:
	var b := UI.button(text, color, 20)
	b.pressed.connect(action)
	row.add_child(b)
	return b


func is_owner() -> bool:
	return str(info.get("owner_id", "")) != "" and str(info.get("owner_id", "")) == world_view.my_id


func _fill_players() -> void:
	panel_title.text = "Players here: %d" % (world_view.remotes.size() + 1)
	if Net.dev_tools_enabled():
		var dev := _row()
		dev.add_child(UI.label("Test:", 22, Color(0.8, 0.85, 0.95)))
		_small_button(dev, "+10 bots", UI.COLOR_SLATE, func() -> void: _spawn_bots(10))
		_small_button(dev, "+50 bots", UI.COLOR_SLATE, func() -> void: _spawn_bots(50))
		_small_button(dev, "Clear bots", UI.COLOR_SLATE, func() -> void:
			Net.request({"type": "dev_clear_bots"})
			_panel_dirty = true)
	var me := _row()
	me.add_child(UI.label(str(Net.account.get("name", "")) + " (you)", 24, Color(1, 0.95, 0.6)))
	var owner := is_owner()
	var ids: Array = world_view.remotes.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		return str(world_view.remotes[a]["name"]).naturalnocasecmp_to(str(world_view.remotes[b]["name"])) < 0)
	for id in ids:
		var r: Dictionary = world_view.remotes[id]
		var row := _row()
		var l := UI.label(str(r["name"]) + (" [bot]" if r.get("bot", false) else ""), 24)
		l.custom_minimum_size = Vector2(220, 0)
		row.add_child(l)
		if owner:
			_small_button(row, "Kick", UI.COLOR_ORANGE, _moderate.bind("world_kick", id, 0))
			_small_button(row, "Ban 1h", UI.COLOR_RED, _moderate.bind("world_ban", id, 3600))
			_small_button(row, "1d", UI.COLOR_RED, _moderate.bind("world_ban", id, 86400))
			_small_button(row, "Forever", UI.COLOR_RED, _moderate.bind("world_ban", id, -1))
			_small_button(row, "Mute", UI.COLOR_SLATE, _moderate.bind("world_mute", id, 0))
		_small_button(row, "Report", UI.COLOR_SLATE, func() -> void: _report(id, str(r["name"])))


func _spawn_bots(n: int) -> void:
	var r := Net.request({"type": "dev_spawn_bots", "count": n})
	show_toast("Added %d test bots." % int(r.get("spawned", 0)) if r.get("ok", false)
		else Rules.error_text(str(r.get("error", ""))))
	_panel_dirty = true


func _moderate(kind: String, id: String, seconds: int) -> void:
	var r := Net.request({"type": kind, "id": id, "seconds": seconds})
	show_toast("Done." if r.get("ok", false) else Rules.error_text(str(r.get("error", ""))))
	_panel_dirty = true


func _report(id: String, who: String) -> void:
	var r := Net.request({"type": "report", "id": id, "reason": "reported in " + str(world.get("name", ""))})
	show_toast(("Thanks, %s was reported." % who) if r.get("ok", false)
		else Rules.error_text(str(r.get("error", ""))))


func _fill_world() -> void:
	panel_title.text = str(world.get("name", "")) + " · World Lock"
	var owner_name := str(info.get("owner_name", ""))
	if owner_name == "":
		panel_body.add_child(UI.label("Nobody owns this world.\nPlace a World Lock (in your Bag) to make it yours:\nthen only you and your friends can build here.", 24))
		return
	panel_body.add_child(UI.label("Owner: " + owner_name, 26))
	var friends: Array = info.get("friends", [])
	if not is_owner():
		var names := PackedStringArray()
		for f in friends:
			names.append(str(f["name"]))
		panel_body.add_child(UI.label("Friends who can build: " + (", ".join(names) if not names.is_empty() else "none"), 22))
		panel_body.add_child(UI.label("Anyone can build: " + ("yes" if info.get("public", false) else "no"), 22))
		return
	var pub := CheckButton.new()
	pub.text = "Anyone can build here (public)"
	pub.add_theme_font_size_override("font_size", 24)
	pub.button_pressed = bool(info.get("public", false))
	pub.focus_mode = Control.FOCUS_NONE
	pub.toggled.connect(func(on: bool) -> void:
		_lock_request({"type": "lock_set_public", "public": on}))
	panel_body.add_child(pub)

	panel_body.add_child(UI.label("Friends (%d/%d) can build:" % [friends.size(), Rules.MAX_FRIENDS], 24, Color(1, 0.95, 0.6)))
	for f in friends:
		var row := _row()
		var l := UI.label(str(f["name"]), 22)
		l.custom_minimum_size = Vector2(260, 0)
		row.add_child(l)
		_small_button(row, "Remove", UI.COLOR_RED, func() -> void:
			_lock_request({"type": "lock_remove_friend", "id": str(f["id"])}))
	var add_row := _row()
	var edit := UI.text_input("Player name", Rules.PLAYER_NAME_MAX, 24)
	edit.custom_minimum_size = Vector2(320, 60)
	add_row.add_child(edit)
	_small_button(add_row, "Add friend", UI.COLOR_GREEN, func() -> void:
		_lock_request({"type": "lock_add_friend", "name": edit.text.strip_edges()}))

	panel_body.add_child(UI.label("Banned players:", 24, Color(1, 0.95, 0.6)))
	var bans: Array = Net.request({"type": "world_bans"}).get("bans", [])
	if bans.is_empty():
		panel_body.add_child(UI.label("none", 22, Color(0.8, 0.85, 0.95)))
	for b in bans:
		var row := _row()
		var until := float(b["until"])
		var left := "forever" if until < 0.0 else "%d min left" % ceili((until - world_view.server_now()) / 60.0)
		var l := UI.label("%s (%s)" % [b["name"], left], 22)
		l.custom_minimum_size = Vector2(360, 0)
		row.add_child(l)
		_small_button(row, "Unban", UI.COLOR_GREEN, _moderate.bind("world_unban", str(b["id"]), 0))


func _lock_request(msg: Dictionary) -> void:
	var r := Net.request(msg)
	if r.get("ok", false):
		info = r["info"]
		_refresh_owner()
	else:
		show_toast(Rules.error_text(str(r.get("error", ""))))
	_panel_dirty = true


# ================================================================= server events

func _on_server_event(ev: Dictionary) -> void:
	world_view.apply_event(ev)
	match str(ev.get("e", "")):
		"you":
			_refresh_you()
		"chat":
			add_chat_line("%s: %s" % [ev.get("name", "?"), ev.get("text", "")])
		"world_info":
			info = ev["info"]
			_refresh_owner()
			if panel_kind == "world" or panel_kind == "players":
				_panel_dirty = true
		"player_enter", "player_leave":
			if panel_kind == "players":
				_panel_dirty = true
		"notice":
			add_chat_line(str(ev.get("text", "")), Color(1, 0.85, 0.4))
			show_toast(str(ev.get("text", "")))
		"kicked":
			kicked.emit(str(ev.get("reason", "")))


func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			toast.visible = false
	for l in chat_log.get_children():
		var t := float(l.get_meta("t", 0.0)) - delta
		l.set_meta("t", t)
		l.modulate.a = clampf(t / 2.0, 0.0, 1.0)
	if _panel_dirty:
		_panel_refresh_timer -= delta
		if _panel_refresh_timer <= 0.0:
			_panel_dirty = false
			_panel_refresh_timer = 0.3
			if modal.visible:
				_fill_panel()
	if _hold_index != -1:
		_hold_timer -= delta
		if _hold_timer <= 0.0:
			_hold_timer = ACTION_INTERVAL
			act_at(_hold_pos)
	_guard_timer += delta
	if _guard_timer >= GUARD_INTERVAL:
		_guard_timer = 0.0
		_run_guard()


# ================================================================= punching / placing

func _on_player_moved(pos: Vector2, vel: Vector2) -> void:
	var r := Net.request({"type": "move", "x": pos.x, "y": pos.y, "vx": vel.x, "vy": vel.y})
	if not r.get("ok", false) and r.get("error", "") == "bad_move":
		rejected_moves += 1
		world_view.snap_to(Vector2(float(r["x"]), float(r["y"])))


func over_ui(pos: Vector2) -> bool:
	if modal.visible or (guard_overlay and guard_overlay.visible):
		return true
	if controls and controls.covers(pos):
		return true
	for c in _blockers:
		if c.visible and c.get_global_rect().grow(8).has_point(pos):
			return true
	return false


## Punch (fist) or place (block/seed) at a screen position. Returns the server reply.
func act_at(screen_pos: Vector2) -> Dictionary:
	var first := _hold_first
	_hold_first = false
	var t := world_view.tile_at_screen(screen_pos)
	if t.x < 0 or t.y < 0 or t.x >= world_view._w or t.y >= world_view._h:
		return {}
	if not world_view.in_reach(t):
		if first:
			show_toast(Rules.error_text("too_far"), 1.2)
		return {}
	var r: Dictionary
	if selected == 0:
		if world_view.fg_at(t) == Tiles.AIR and world_view.bg_at(t) == Tiles.AIR:
			return {}
		if world_view.fg_at(t) == Tiles.TREE:
			var tree := world_view.tree_info(t)
			if not tree.is_empty() and float(tree["seconds_left"]) > 0.0:
				var now := Time.get_ticks_msec() / 1000.0
				if _confirm_tile != t or now - _confirm_time > 3.0:
					if first:
						_confirm_tile = t
						_confirm_time = now
						show_toast("%s tree: ready in %s. Tap again to cut it down." % [
							Items.item_name(int(tree["block"])), _time_text(float(tree["seconds_left"]))], 3.0)
					return {}
		r = Net.request({"type": "punch", "x": t.x, "y": t.y})
	else:
		r = Net.request({"type": "place", "x": t.x, "y": t.y, "item": selected})
	if r.get("ok", false):
		var got := PackedStringArray()
		for k in r.get("drops", {}):
			got.append("+%d %s" % [int(r["drops"][k]), Items.item_name(int(k))])
		if not got.is_empty():
			show_toast(", ".join(got), 1.5)
	elif first and str(r.get("error", "")) != "too_fast":
		show_toast(Rules.error_text(str(r.get("error", ""))), 1.5)
	return r


static func _time_text(sec: float) -> String:
	var s := ceili(sec)
	if s >= 60:
		return "%dm %02ds" % [s / 60, s % 60]
	return "%ds" % s


## Pinch with two fingers to zoom; tap or hold on the world to punch/place.
func _input(event: InputEvent) -> void:
	if world_view == null or world_view.camera == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed and event.position.y < get_viewport_rect().size.y * 0.65:
			_touches[event.index] = event.position
		elif not event.pressed:
			_touches.erase(event.index)
			_pinch = 1.0
		if _touches.size() >= 2:
			_hold_index = -1  # two fingers = zoom, not building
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
				_pinch *= new_d / old_d
				if _pinch > 1.3 or _pinch < 1.0 / 1.3:
					world_view.zoom_by(_pinch)
					_pinch = 1.0
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			world_view.zoom_by(1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			world_view.zoom_by(1.0 / 1.1)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER and not chat_bar.visible and not modal.visible:
			open_chat()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if world_view == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _hold_index == -1 and _touches.size() < 2 and not over_ui(event.position):
				if chat_bar.visible:
					close_chat()
				_hold_index = event.index
				_hold_pos = event.position
				_hold_first = true
				_hold_timer = ACTION_INTERVAL
				act_at(_hold_pos)
		elif event.index == _hold_index:
			_hold_index = -1
	elif event is InputEventScreenDrag and event.index == _hold_index:
		_hold_pos = event.position


# ================================================================= phone cheat checks

func _build_guard_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	guard_overlay = UI.full_rect(Control.new())
	guard_overlay.visible = false
	layer.add_child(guard_overlay)
	var bg := UI.full_rect(UI.color_rect(Color(0.08, 0.05, 0.08, 0.96)))
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	guard_overlay.add_child(bg)
	var center := UI.full_rect(CenterContainer.new())
	guard_overlay.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(col)
	guard_label = UI.label("", 28)
	guard_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(guard_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	col.add_child(row)
	var retry := UI.button("Retry", UI.COLOR_GREEN, 30)
	retry.pressed.connect(_run_guard)
	row.add_child(retry)
	var leave := UI.button("Exit World", UI.COLOR_RED, 30)
	leave.pressed.connect(func() -> void: exit_requested.emit())
	row.add_child(leave)


func _run_guard() -> void:
	apply_guard_result(DeviceGuard.scan())


## Reacts to a cheat scan (separate so tests can feed fake results).
func apply_guard_result(scan: Dictionary) -> void:
	var flags := {"clicker": str(scan.get("clicker", "")) != "", "hook": bool(scan.get("hook", false)),
		"root": bool(scan.get("root", false))}
	if flags != guard_flags:
		guard_flags = flags
		if flags["clicker"] or flags["hook"] or flags["root"]:
			var r := Net.request({"type": "device_report", "flags": flags})
			if str(r.get("error", "")) == "cheat_tool":
				session_ended.emit("A cheating tool (code hooking) was found on this phone. Remove it to play.")
				return
	if flags["clicker"]:
		guard_label.text = "Auto-clicker app found:\n%s\n\nTurn it off in Settings → Accessibility,\nthen tap Retry." % scan["clicker"]
		guard_overlay.visible = true
		_hold_index = -1
		world_view.input_enabled = false
	else:
		guard_overlay.visible = false
		world_view.input_enabled = not chat_bar.visible
