extends "res://scripts/customer.gd"
## Helper worker: carries plates from the plate stand to the counter, forever.

const CARRY := 6
const STEP := 0.13
const WORK_INTERVAL := 0.15

var base: Node3D
var state := "to_plates"
var carrying := 0

var _work := 0.0
var _hands: Node3D


func _ready() -> void:
	super._ready()
	wants = 0
	var cap := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.2
	c.bottom_radius = 0.25
	c.height = 0.16
	cap.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.55, 0.15)
	cap.material_override = m
	cap.position = Vector3(0, 1.5, 0)
	_visual.add_child(cap)
	_hands = Node3D.new()
	_hands.position = Vector3(0, 0.95, -0.45)
	_visual.add_child(_hands)


func _process(delta: float) -> void:
	super._process(delta)
	if base == null:
		return
	_work -= delta
	if state == "to_plates":
		target = base.get("PLATES_ZONE") + Vector3(0.5, 0, 0.3)
		if not arrived or _work > 0.0:
			return
		if carrying < CARRY and bool(base.call("take_ready_plate")):
			_add_plate()
			_work = WORK_INTERVAL
		elif carrying > 0:
			state = "to_counter"
	else:
		target = base.get("COUNTER_ZONE") + Vector3(-0.5, 0, -0.3)
		if not arrived or _work > 0.0:
			return
		if carrying > 0:
			_remove_plate()
			base.call("add_counter_plate")
			_work = WORK_INTERVAL
		else:
			state = "to_plates"


func _add_plate() -> void:
	var p: Node3D = base.call("make_plate")
	p.position = Vector3(0, carrying * STEP, 0)
	_hands.add_child(p)
	carrying += 1


func _remove_plate() -> void:
	carrying -= 1
	var last := _hands.get_child(_hands.get_child_count() - 1)
	_hands.remove_child(last)
	last.queue_free()
