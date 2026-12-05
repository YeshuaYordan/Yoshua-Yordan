extends Node3D
## The shore base: cutting table → plate pile → counter → customers → cash pile.
## Stand on a white zone to drop or pick things up.

const Map := preload("res://scripts/map.gd")
const OctopusScript := preload("res://scripts/octopus.gd")
const CustomerScript := preload("res://scripts/customer.gd")

signal cash_collected(amount: int)

const TABLE_POS := Vector3(-3.5, 0, 4.6)
const TABLE_ZONE := Vector3(-3.5, 0, 2.5)
const PLATES_POS := Vector3(-3.5, 0, 6.8)
const PLATES_ZONE := Vector3(-3.5, 0, 8.4)
const COUNTER_POS := Vector3(2.6, 0, 6.2)
const COUNTER_ZONE := Vector3(2.6, 0, 4.5)
const CASH_ZONE := Vector3(5.2, 0, 4.4)
const QUEUE_START := Vector3(2.6, 0, 7.5)
const QUEUE_STEP := Vector3(0, 0, 1.15)
const QUEUE_SIZE := 8
const EXIT_POS := Vector3(14.0, 0, 9.0)
const SPAWN_POS := Vector3(9.0, 0, 22.0)

const ZONE_SIZE := 2.0
const TRANSFER_INTERVAL := 0.08
const CUT_TIME := 0.6
const SERVE_INTERVAL := 0.3
const PRICE := 5
const MAX_READY_PLATES := 40

var player: Node3D

var table_input := 0
var plates_ready := 0
var counter_plates := 0
var cash_pile := 0

var customers: Array[Node3D] = []

var _transfer_timer := 0.0
var _cut_progress := 0.0
var _serve_timer := 0.0
var _spawn_timer := 0.0
var _rng := RandomNumberGenerator.new()

var _input_pile: Node3D
var _plate_pile: Node3D
var _counter_pile: Node3D
var _cash_pile_node: Node3D
var _knife: Node3D


func _ready() -> void:
	_rng.randomize()
	_build()
	for i in QUEUE_SIZE:
		var c := _spawn_customer(_slot(i))
		c.position = _slot(i)


func _process(delta: float) -> void:
	_handle_player(delta)
	_cut(delta)
	_serve(delta)
	_update_queue(delta)


# ---------------------------------------------------------------- player drop / pick up

func in_zone(zone: Vector3) -> bool:
	if player == null:
		return false
	var d := player.global_position - zone
	return absf(d.x) < ZONE_SIZE * 0.5 + 0.2 and absf(d.z) < ZONE_SIZE * 0.5 + 0.2


func _handle_player(delta: float) -> void:
	_transfer_timer -= delta
	if player == null:
		return
	if in_zone(CASH_ZONE) and cash_pile > 0:
		_collect_cash()
	if _transfer_timer > 0.0:
		return
	var kind: String = player.get("stack_kind")
	if in_zone(TABLE_ZONE) and kind == "catch":
		if bool(player.call("take_item")):
			table_input += 1
			_sync_pile(_input_pile, table_input, _make_catch_small, 0.0, true)
			_transfer_timer = TRANSFER_INTERVAL
	elif in_zone(PLATES_ZONE) and plates_ready > 0 and bool(player.call("can_take", "plate")):
		plates_ready -= 1
		_sync_pile(_plate_pile, plates_ready, make_plate, 0.12, false)
		player.call("add_item", "plate", _plate_pile.global_position + Vector3(0, plates_ready * 0.12, 0))
		_transfer_timer = TRANSFER_INTERVAL
	elif in_zone(COUNTER_ZONE) and kind == "plate":
		if bool(player.call("take_item")):
			counter_plates += 1
			_sync_pile(_counter_pile, counter_plates, make_plate, 0.12, false)
			_transfer_timer = TRANSFER_INTERVAL


func _collect_cash() -> void:
	var amount := cash_pile
	cash_pile = 0
	for bill: Node3D in _cash_pile_node.get_children():
		var from := bill.global_position
		_cash_pile_node.remove_child(bill)
		add_child(bill)
		bill.global_position = from
		var tw := bill.create_tween()
		tw.tween_property(bill, "global_position", player.global_position + Vector3(0, 1.2, 0), 0.25 + _rng.randf() * 0.15)
		tw.tween_callback(bill.queue_free)
	cash_collected.emit(amount)


# ---------------------------------------------------------------- table / customers

func _cut(delta: float) -> void:
	if table_input <= 0 or plates_ready >= MAX_READY_PLATES:
		_knife.rotation.x = 0.0
		return
	_cut_progress += delta
	_knife.rotation.x = -absf(sin(_cut_progress * 18.0)) * 0.8
	if _cut_progress >= CUT_TIME:
		_cut_progress = 0.0
		table_input -= 1
		plates_ready += 1
		_sync_pile(_input_pile, table_input, _make_catch_small, 0.0, true)
		_sync_pile(_plate_pile, plates_ready, make_plate, 0.12, false)


func _serve(delta: float) -> void:
	_serve_timer -= delta
	if customers.is_empty() or counter_plates <= 0 or _serve_timer > 0.0:
		return
	var front: Node3D = customers[0]
	if not bool(front.get("arrived")):
		return
	_serve_timer = SERVE_INTERVAL
	counter_plates -= 1
	_sync_pile(_counter_pile, counter_plates, make_plate, 0.12, false)
	front.call("receive_plate")
	cash_pile += PRICE
	_add_bill()
	if int(front.get("got")) >= int(front.get("wants")):
		front.call("leave", EXIT_POS + Vector3(0, 0, _rng.randf_range(-2.0, 2.0)))
		customers.pop_front()


func _update_queue(delta: float) -> void:
	for i in customers.size():
		var c: Node3D = customers[i]
		c.set("target", _slot(i))
		c.call("set_front", i == 0)
	_spawn_timer -= delta
	if customers.size() < QUEUE_SIZE and _spawn_timer <= 0.0:
		_spawn_timer = 0.7
		_spawn_customer(_slot(customers.size()))


func _slot(i: int) -> Vector3:
	return QUEUE_START + QUEUE_STEP * i


func _spawn_customer(slot: Vector3) -> Node3D:
	var c := CustomerScript.new()
	c.wants = _rng.randi_range(1, 3)
	c.position = SPAWN_POS + Vector3(_rng.randf_range(-1.5, 1.5), 0, 0)
	c.target = slot
	add_child(c)
	customers.append(c)
	return c


# ---------------------------------------------------------------- visuals

func _sync_pile(pile: Node3D, count: int, maker: Callable, step: float, grid: bool) -> void:
	var shown := mini(count, 30)
	while pile.get_child_count() > shown:
		var last := pile.get_child(pile.get_child_count() - 1)
		pile.remove_child(last)
		last.queue_free()
	while pile.get_child_count() < shown:
		var i := pile.get_child_count()
		var item: Node3D = maker.call()
		if grid:   # 3 x 2 per layer
			item.position = Vector3((i % 3 - 1) * 0.45, (i / 6) * 0.3, ((i / 3) % 2 - 0.5) * 0.45)
		else:
			item.position = Vector3(0, i * step, 0)
		pile.add_child(item)
		item.scale = Vector3.ONE * 0.2
		item.create_tween().tween_property(item, "scale", Vector3.ONE, 0.15)


func _add_bill() -> void:
	var i := _cash_pile_node.get_child_count()
	if i >= 36:
		return
	var bill := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.5, 0.06, 0.28)
	bill.mesh = b
	bill.material_override = _mat(Color(0.35, 0.8, 0.35))
	bill.position = Vector3((i % 3 - 1) * 0.55, (i / 9) * 0.07 + 0.04, ((i / 3) % 3 - 1) * 0.34)
	_cash_pile_node.add_child(bill)


static func make_plate() -> Node3D:
	var root := Node3D.new()
	var plate := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.3
	c.bottom_radius = 0.24
	c.height = 0.06
	c.radial_segments = 16
	plate.mesh = c
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.97, 0.97, 0.95)
	plate.material_override = white
	root.add_child(plate)
	var food := StandardMaterial3D.new()
	food.albedo_color = Color(1.0, 0.5, 0.3)
	for i in 3:
		var slice := MeshInstance3D.new()
		var s := CylinderMesh.new()
		s.top_radius = 0.08
		s.bottom_radius = 0.08
		s.height = 0.05
		s.radial_segments = 10
		slice.mesh = s
		slice.material_override = food
		var a := i * TAU / 3.0
		slice.position = Vector3(sin(a) * 0.12, 0.05, cos(a) * 0.12)
		root.add_child(slice)
	return root


func _make_catch_small() -> Node3D:
	var n := OctopusScript.make_catch()
	n.scale = Vector3.ONE * 0.8
	return n


func _build() -> void:
	var wood := _mat(Color(0.62, 0.42, 0.25))
	var light_wood := _mat(Color(0.85, 0.68, 0.45))
	var white := _mat(Color(0.95, 0.95, 0.93))
	var steel := _mat(Color(0.75, 0.78, 0.82))

	# cutting table
	var table := _at(TABLE_POS)
	_box(table, Vector3(2.4, 0.14, 1.4), light_wood, Vector3(0, 0.85, 0))
	for x in [-1.05, 1.05]:
		for z in [-0.55, 0.55]:
			_box(table, Vector3(0.14, 0.85, 0.14), wood, Vector3(x, 0.42, z))
	_box(table, Vector3(0.9, 0.08, 0.7), wood, Vector3(0.6, 0.96, 0))
	_knife = Node3D.new()
	_knife.position = Vector3(0.6, 1.0, 0.35)
	table.add_child(_knife)
	_box(_knife, Vector3(0.08, 0.06, 0.5), steel, Vector3(0, 0.15, -0.25))
	_input_pile = Node3D.new()
	_input_pile.position = Vector3(-0.55, 1.12, 0)
	table.add_child(_input_pile)

	# plate stand
	var stand := _at(PLATES_POS)
	_box(stand, Vector3(1.0, 0.6, 1.0), white, Vector3(0, 0.3, 0))
	_plate_pile = Node3D.new()
	_plate_pile.position = Vector3(0, 0.65, 0)
	stand.add_child(_plate_pile)

	# counter
	var counter := _at(COUNTER_POS)
	_box(counter, Vector3(2.4, 0.9, 1.0), wood, Vector3(0, 0.45, 0))
	_box(counter, Vector3(2.5, 0.1, 1.1), white, Vector3(0, 0.95, 0))
	_counter_pile = Node3D.new()
	_counter_pile.position = Vector3(-0.6, 1.03, 0)
	counter.add_child(_counter_pile)

	# cash pile
	var cash := _at(CASH_ZONE)
	_cash_pile_node = Node3D.new()
	cash.add_child(_cash_pile_node)

	_zone_mark(TABLE_ZONE, "DROP")
	_zone_mark(PLATES_ZONE, "PLATES")
	_zone_mark(COUNTER_ZONE, "SERVE")
	_zone_mark(CASH_ZONE, "CASH")


func _zone_mark(pos: Vector3, text: String) -> void:
	var root := _at(pos)
	var label := Label3D.new()
	label.text = text
	label.font_size = 48
	label.outline_size = 10
	label.modulate = Color(1, 1, 1, 0.95)
	label.outline_modulate = Color(0, 0, 0, 0.35)
	label.pixel_size = 0.0075
	label.rotation.x = -PI * 0.5
	label.position = Vector3(0, 0.05, 0)
	label.width = 230.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(label)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 1, 1, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var h := ZONE_SIZE * 0.5
	for side: Array in [[Vector3(0, 0, -h), Vector3(ZONE_SIZE, 0.02, 0.1)], [Vector3(0, 0, h), Vector3(ZONE_SIZE, 0.02, 0.1)],
			[Vector3(-h, 0, 0), Vector3(0.1, 0.02, ZONE_SIZE)], [Vector3(h, 0, 0), Vector3(0.1, 0.02, ZONE_SIZE)]]:
		var m := _box(root, side[1], mat, side[0] + Vector3(0, 0.03, 0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _at(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(pos.x, Map.height(pos.x, pos.z), pos.z)
	add_child(n)
	return n


func _box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	return m
