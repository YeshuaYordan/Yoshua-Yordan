extends Node3D
## A hungry customer. Walks to its spot in the queue, buys plates, then walks away.

const Map := preload("res://scripts/map.gd")

const SPEED := 3.2
const SHIRTS := [Color(0.95, 0.35, 0.3), Color(0.3, 0.6, 0.95), Color(0.98, 0.8, 0.25),
		Color(0.55, 0.85, 0.4), Color(0.75, 0.45, 0.9), Color(1.0, 0.6, 0.75)]
const SKINS := [Color(1.0, 0.82, 0.65), Color(0.85, 0.62, 0.45), Color(0.6, 0.42, 0.3)]

var target := Vector3.ZERO
var wants := 1
var got := 0
var leaving := false
var arrived := false

var _t := 0.0
var _visual: Node3D
var _bubble: Label3D


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_t = rng.randf() * 5.0
	_build(rng)
	if target == Vector3.ZERO:
		target = position
	position.y = Map.height(position.x, position.z)


func _process(delta: float) -> void:
	_t += delta
	var to := target - position
	to.y = 0.0
	if to.length() > 0.06:
		arrived = false
		var step := to.normalized() * minf(SPEED * delta, to.length())
		position += step
		rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), clampf(delta * 10.0, 0.0, 1.0))
		_visual.position.y = absf(sin(_t * 10.0)) * 0.12
	else:
		arrived = true
		if leaving:
			queue_free()
			return
		rotation.y = lerp_angle(rotation.y, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		_visual.position.y = 0.0
	position.y = Map.height(position.x, position.z)


func set_front(front: bool) -> void:
	_bubble.visible = front and not leaving
	_update_bubble()


func receive_plate() -> void:
	got += 1
	_update_bubble()
	var tw := _visual.create_tween()
	tw.tween_property(_visual, "scale", Vector3(1.15, 0.9, 1.15), 0.06)
	tw.tween_property(_visual, "scale", Vector3.ONE, 0.1)


func leave(dest: Vector3) -> void:
	leaving = true
	target = dest
	_bubble.visible = false


func _update_bubble() -> void:
	_bubble.text = "x%d" % maxi(wants - got, 0)


func _build(rng: RandomNumberGenerator) -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var shirt := _mat(SHIRTS[rng.randi() % SHIRTS.size()])
	var skin := _mat(SKINS[rng.randi() % SKINS.size()])
	var pants := _mat(Color(0.2, 0.22, 0.3))
	for side in [-0.12, 0.12]:
		_capsule(0.1, 0.5, pants, Vector3(side, 0.25, 0))
	_capsule(0.24, 0.7, shirt, Vector3(0, 0.78, 0))
	var head := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.22
	s.height = 0.44
	s.radial_segments = 12
	s.rings = 6
	head.mesh = s
	head.material_override = skin
	head.position = Vector3(0, 1.32, 0)
	_visual.add_child(head)

	_bubble = Label3D.new()
	_bubble.font_size = 64
	_bubble.outline_size = 16
	_bubble.modulate = Color.WHITE
	_bubble.outline_modulate = Color(0.1, 0.12, 0.2)
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.no_depth_test = true
	_bubble.pixel_size = 0.008
	_bubble.position = Vector3(0, 2.0, 0)
	_bubble.visible = false
	add_child(_bubble)


func _capsule(r: float, h: float, mat: Material, pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 3
	m.mesh = c
	m.material_override = mat
	m.position = pos
	_visual.add_child(m)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	return m
