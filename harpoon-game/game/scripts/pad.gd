extends Node3D
## Upgrade pad. Stand on it and your cash flows in. When it's fully paid, the upgrade happens.

const Map := preload("res://scripts/map.gd")
const Upgrades := preload("res://scripts/upgrades.gd")

const SIZE := 1.9
const WAIT_BEFORE_PAY := 0.25
const PAY_TIME := 1.2      ## seconds to pay a full price when you have enough cash

var id := ""
var main: Node      ## the game (holds cash, levels, paid)
var player: Node3D

var _stand_time := 0.0
var _bill_timer := 0.0
var _title: Label3D
var _price: Label3D
var _fill: MeshInstance3D
var _slab: MeshInstance3D


func _ready() -> void:
	position.y = Map.height(position.x, position.z)
	_build()
	refresh()


func player_on_pad() -> bool:
	if player == null:
		return false
	var d := player.global_position - global_position
	return absf(d.x) < SIZE * 0.5 + 0.1 and absf(d.z) < SIZE * 0.5 + 0.1


func _process(delta: float) -> void:
	if not player_on_pad():
		_stand_time = 0.0
		return
	_stand_time += delta
	var level := int(main.call("level_of", id))
	if _stand_time < WAIT_BEFORE_PAY or level >= Upgrades.max_level(id):
		return
	var cash := int(main.get("cash"))
	if cash <= 0:
		return
	var cost := Upgrades.price(id, level)
	var remaining := cost - int(main.call("paid_of", id))
	var pay := mini(mini(cash, remaining), maxi(1, int(ceil(cost * delta / PAY_TIME))))
	main.call("pay_into", id, pay)
	_bill_timer -= delta
	if _bill_timer <= 0.0:
		_bill_timer = 0.07
		_fly_bill()
	refresh()


func refresh() -> void:
	if main == null or _price == null:
		return
	var level := int(main.call("level_of", id))
	if Upgrades.max_level(id) == 1:
		_title.text = "%s\n%s" % [Upgrades.LIST[id]["name"], "OWNED" if level >= 1 else "NEW"]
	else:
		_title.text = "%s\nLv %d" % [Upgrades.LIST[id]["name"], level + 1]
	if level >= Upgrades.max_level(id):
		_price.text = "MAX"
		_fill.scale.x = 0.001
		return
	var cost := Upgrades.price(id, level)
	var paid := int(main.call("paid_of", id))
	_price.text = "$%d" % (cost - paid)
	_fill.scale.x = maxf(float(paid) / cost, 0.001)
	_fill.position.x = -SIZE * 0.5 * (1.0 - _fill.scale.x)


func bounce() -> void:
	_stand_time = -0.8   # short pause before paying for the next level
	var tw := create_tween()
	tw.tween_property(_slab, "scale", Vector3(1.15, 1.6, 1.15), 0.08)
	tw.tween_property(_slab, "scale", Vector3.ONE, 0.15)


func _fly_bill() -> void:
	var bill := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.4, 0.05, 0.22)
	bill.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.8, 0.35)
	bill.material_override = m
	get_parent().add_child(bill)
	bill.global_position = player.global_position + Vector3(0, 1.3, 0)
	var tw := bill.create_tween()
	tw.tween_property(bill, "global_position", global_position + Vector3(0, 0.15, 0), 0.25)
	tw.tween_callback(bill.queue_free)


func _build() -> void:
	_slab = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(SIZE, 0.1, SIZE)
	_slab.mesh = box
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.25, 0.28, 0.33)
	_slab.material_override = dark
	_slab.position.y = 0.05
	add_child(_slab)

	_fill = MeshInstance3D.new()
	var fbox := BoxMesh.new()
	fbox.size = Vector3(SIZE, 0.02, SIZE)
	_fill.mesh = fbox
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.3, 0.75, 0.35)
	_fill.material_override = green
	_fill.position.y = 0.11
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fill)

	_title = _flat_label(36, Vector3(0, 0.13, -0.35))
	_price = _flat_label(60, Vector3(0, 0.13, 0.45))
	_price.modulate = Color(1.0, 0.95, 0.5)


func _flat_label(size: int, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.font_size = size
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 0.5)
	l.pixel_size = 0.0075
	l.rotation.x = -PI * 0.5
	l.position = pos
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l
