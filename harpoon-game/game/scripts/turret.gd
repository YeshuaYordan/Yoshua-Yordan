extends Node3D
## Auto harpoon turret on the beach. Shoots octopuses in range; catches go straight to the table.

const Map := preload("res://scripts/map.gd")
const HarpoonScript := preload("res://scripts/harpoon.gd")
const FX := preload("res://scripts/fx.gd")
const Audio := preload("res://scripts/audio.gd")

const RANGE := 10.0
const COOLDOWN := 1.0

var base: Node3D
var _cooldown := 0.0
var _head: Node3D
var _muzzle: Node3D
var _barrel: Node3D
var _flash: MeshInstance3D
var _recoil := 0.0


func _ready() -> void:
	position.y = Map.height(position.x, position.z)
	_build()


func _process(delta: float) -> void:
	_cooldown -= delta
	_recoil = maxf(_recoil - delta * 6.0, 0.0)
	_barrel.position.z = -0.8 + _recoil * 0.25
	_flash.scale = Vector3.ONE * _recoil * 3.0
	_flash.visible = _recoil > 0.05
	var target := _find_target()
	if target == null:
		return
	var to := target.global_position - global_position
	_head.rotation.y = lerp_angle(_head.rotation.y, atan2(-to.x, -to.z), clampf(delta * 8.0, 0.0, 1.0))
	if _cooldown > 0.0:
		return
	_cooldown = COOLDOWN
	_recoil = 1.0
	Audio.sfx("pop")
	var h := HarpoonScript.new()
	h.target = target
	h.shooter = self
	target.set("incoming", int(target.get("incoming")) + 1)
	get_parent().add_child(h)
	h.global_position = _muzzle.global_position
	h.look_at(target.global_position, Vector3.UP)


func _find_target() -> Node3D:
	var best: Node3D = null
	var best_d := RANGE
	for n in get_tree().get_nodes_in_group("octopus"):
		var o := n as Node3D
		if o == null or not bool(o.get("alive")) or int(o.get("incoming")) >= int(o.get("hp")):
			continue
		var to := o.global_position - global_position
		to.y = 0.0
		var d := to.length() - float(o.get("radius"))
		if d < best_d:
			best_d = d
			best = o
	return best


func on_harpoon_hit(target: Node3D) -> void:
	if not is_instance_valid(target):
		return
	target.set("incoming", maxi(int(target.get("incoming")) - 1, 0))
	var from := target.global_position
	var reward := int(target.get("reward"))
	var value := int(target.get("plates"))
	FX.splash(get_parent(), Vector3(from.x, 0.0, from.z))
	if bool(target.call("hit", 1)) and base != null:
		Audio.sfx("catch")
		for i in reward:
			base.call("add_table_catch", from, value)


func _build() -> void:
	var grey := _mat(Color(0.42, 0.47, 0.55))
	var dark := _mat(Color(0.22, 0.25, 0.3))
	var teal := _mat(Color(0.1, 0.72, 0.78))
	var teal_dark := _mat(Color(0.07, 0.5, 0.56))
	var orange := _mat(Color(1.0, 0.55, 0.15))
	var yellow := _mat(Color(1.0, 0.85, 0.2))

	# wide round base plate and three bolt feet
	var plate := _cyl(0.72, 0.8, 0.18, grey)
	plate.position.y = 0.09
	add_child(plate)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		add_child(_at(_cyl(0.12, 0.12, 0.1, dark), Vector3(sin(a) * 0.6, 0.05, cos(a) * 0.6)))
	# pedestal
	var post := _cyl(0.26, 0.34, 0.7, grey)
	post.position.y = 0.52
	add_child(post)

	_head = Node3D.new()
	_head.position.y = 0.92
	add_child(_head)
	# rounded housing: a box body with a domed top and side plates
	var body := _box(Vector3(0.78, 0.46, 0.9), teal, Vector3(0, 0.08, 0.05))
	_head.add_child(body)
	var dome := _sphere(0.42, teal)
	dome.scale = Vector3(0.95, 0.5, 1.05)
	dome.position = Vector3(0, 0.3, 0.05)
	_head.add_child(dome)
	for side in [-0.42, 0.42]:
		_head.add_child(_box(Vector3(0.06, 0.4, 0.7), teal_dark, Vector3(side, 0.08, 0.05)))
	# little scope on top
	_head.add_child(_at(_cyl(0.06, 0.06, 0.3, dark), Vector3(0, 0.34, 0.1), Vector3(PI * 0.5, 0, 0)))

	# twin barrels on a sliding mount (recoils)
	_barrel = Node3D.new()
	_barrel.position = Vector3(0, 0.05, -0.8)
	_head.add_child(_barrel)
	for side in [-0.14, 0.14]:
		var bc := _cyl(0.07, 0.09, 1.0, orange)
		bc.rotation.x = PI * 0.5
		bc.position = Vector3(side, 0, 0)
		_barrel.add_child(bc)
		_barrel.add_child(_at(_cyl(0.11, 0.11, 0.12, dark), Vector3(side, 0, -0.5), Vector3(PI * 0.5, 0, 0)))
	_muzzle = Node3D.new()
	_muzzle.position = Vector3(0, 0, -0.55)
	_barrel.add_child(_muzzle)
	# muzzle flash (hidden until firing)
	_flash = _sphere(0.18, yellow)
	_flash.scale = Vector3.ZERO
	_flash.visible = false
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.material_override.emission_enabled = true
	_flash.material_override.emission = Color(1.0, 0.8, 0.2)
	_muzzle.add_child(_flash)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	return m


func _box(size: Vector3, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	return m


func _cyl(top: float, bot: float, h: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bot
	c.height = h
	c.radial_segments = 14
	m.mesh = c
	m.material_override = mat
	return m


func _sphere(r: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	m.mesh = s
	m.material_override = mat
	return m


func _at(m: MeshInstance3D, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	m.position = pos
	m.rotation = rot
	return m
