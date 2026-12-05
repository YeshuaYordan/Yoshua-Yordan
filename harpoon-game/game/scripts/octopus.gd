extends Node3D
## A sea creature: octopus (sea), boss octopus (sea) or crocodile (the lake).
## Wanders in its water, takes a few harpoon hits, then gets caught.

const Map := preload("res://scripts/map.gd")

signal caught(octopus: Node3D)
signal escaped(octopus: Node3D)

const SKIN := Color(0.88, 0.42, 0.62)
const BOSS_SKIN := Color(0.52, 0.3, 0.85)
const BOSS_HP := 30
const BOSS_REWARD := 10
const BOSS_LIFE := 75.0
const CROC_SKIN := Color(0.36, 0.62, 0.3)
const CROC_HP := 6
const CROC_PLATES := 3   ## one crocodile catch makes 3 plates

var is_boss := false     ## set before adding to the scene
var species := "octopus"  ## "octopus" or "croc", set before adding to the scene
var plates := 1          ## plates one catch of this animal makes
var reward := 1          ## catches you get
var life := -1.0         ## seconds until it swims away (-1 = never)

var max_hp := 3
var hp := 3
var alive := true
var incoming := 0          ## harpoons already flying at this octopus
var home := Vector3.ZERO
var radius := 0.6          ## body size, the harpoon range counts from its edge

var _speed := 1.2
var _wander := 4.0
var _bar_width := 1.0
var _bar_height := 1.7
var _float_y := -0.12
var _skin := SKIN

var _target := Vector3.ZERO
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _body_mat: StandardMaterial3D
var _flash := 0.0
var _visual: Node3D
var _joints: Array[Node3D] = []   ## tentacle / tail joints, animated in _process
var _joint_info: Array[Vector3] = []   ## per joint: (chain index, segment index, rest curl)
var _blink := 0.0
var _eyes: Array[Node3D] = []
var _tail: Node3D
var _bar_root: Node3D
var _bar_fg: Sprite3D


func _ready() -> void:
	add_to_group("octopus")
	if is_boss:
		max_hp = BOSS_HP
		hp = BOSS_HP
		reward = BOSS_REWARD
		life = BOSS_LIFE
		radius = 1.6
		_speed = 0.9
		_wander = 7.0
		_bar_width = 2.6
		_bar_height = 4.3
		_float_y = 0.0
		_skin = BOSS_SKIN
	elif species == "croc":
		max_hp = CROC_HP
		hp = CROC_HP
		plates = CROC_PLATES
		radius = 0.9
		_speed = 1.5
		_wander = 4.0
		_bar_height = 1.3
		_float_y = -0.08
		_skin = CROC_SKIN
	_rng.randomize()
	_t = _rng.randf() * 10.0
	if home == Vector3.ZERO:
		home = position
	position.y = _float_y
	_pick_target()
	_build()
	if is_boss:
		_show_bar()


func _process(delta: float) -> void:
	if not alive:
		return
	if life > 0.0:
		life -= delta
		if life <= 0.0:
			_escape()
			return
	_t += delta
	var to := _target - position
	to.y = 0.0
	if to.length() < 0.3:
		_pick_target()
	else:
		var step := to.normalized() * _speed * delta
		position += step
		rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), clampf(delta * 4.0, 0.0, 1.0))
	position.y = _float_y + sin(_t * 2.0) * 0.06
	_animate_parts(delta)
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 5.0, 0.0)
		_body_mat.albedo_color = _skin.lerp(Color.WHITE, _flash)


## Returns true when this hit catches the octopus.
func hit(damage: int) -> bool:
	if not alive:
		return false
	hp -= damage
	_flash = 1.0
	_show_bar()
	if is_boss:
		var tw := _visual.create_tween()
		tw.tween_property(_visual, "scale", Vector3.ONE * 3.2, 0.05)
		tw.tween_property(_visual, "scale", Vector3.ONE * 3.4, 0.1)
	if hp <= 0:
		alive = false
		remove_from_group("octopus")
		caught.emit(self)
		queue_free()
		return true
	return false


func _show_bar() -> void:
	_bar_root.visible = true
	_bar_fg.scale.x = _bar_width * clampf(float(hp) / max_hp, 0.0, 1.0)
	_bar_fg.modulate = Color(0.35, 0.9, 0.3) if hp * 2 > max_hp else Color(0.95, 0.3, 0.25)
	_physics_process(0.0)


func _escape() -> void:
	alive = false
	remove_from_group("octopus")
	_bar_root.visible = false
	escaped.emit(self)
	var tw := create_tween()
	tw.tween_property(self, "position:y", -4.0, 1.5)
	tw.tween_callback(queue_free)


func _pick_target() -> void:
	for i in 10:
		var p := home + Vector3(_rng.randf_range(-_wander, _wander), 0.0,
				_rng.randf_range(-_wander, _wander))
		p = Map.clamp_pos(p)
		var in_lake := Map.lake_dist(p.x, p.z) < -1.5
		if species == "croc" and not in_lake:
			continue
		if species != "croc" and Map.lake_dist(p.x, p.z) < 2.0:
			continue
		if Map.height(p.x, p.z) < (-2.2 if is_boss else -1.4):
			_target = p
			return
	_target = home


# ---------------------------------------------------------------- model

func _build() -> void:
	_visual = Node3D.new()
	_visual.scale = Vector3.ONE * (3.4 if is_boss else 1.45)
	add_child(_visual)
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = _skin
	_body_mat.roughness = 0.5
	if species == "croc":
		_visual.scale = Vector3.ONE * 1.3
		_build_croc()
	else:
		_build_octopus()
	_build_bar()


## The caught version of this animal, for the back stack and the table.
func make_catch_node() -> Node3D:
	return make_croc_catch() if species == "croc" else make_catch()


func _build_croc() -> void:
	var belly := _mat(Color(0.93, 0.88, 0.58))
	var white := _mat(Color.WHITE)
	var black := _mat(Color(0.05, 0.05, 0.08))
	var dark := _mat(_skin.darkened(0.25))
	# body, belly, head and long flat snout
	_visual.add_child(_blob(Vector3(0.36, 0.2, 0.62), _body_mat, Vector3(0, 0.06, 0)))
	_visual.add_child(_blob(Vector3(0.3, 0.1, 0.55), belly, Vector3(0, -0.04, 0)))
	_visual.add_child(_blob(Vector3(0.3, 0.18, 0.3), _body_mat, Vector3(0, 0.1, -0.68)))
	_visual.add_child(_blob(Vector3(0.22, 0.1, 0.42), _body_mat, Vector3(0, 0.03, -1.05)))
	_visual.add_child(_blob(Vector3(0.19, 0.05, 0.38), belly, Vector3(0, -0.04, -1.03)))
	for side in [-1.0, 1.0]:
		# big bulging eyes on top of the head
		var eye := Node3D.new()
		eye.position = Vector3(0.13 * side, 0.27, -0.72)
		_visual.add_child(eye)
		eye.add_child(_blob(Vector3(0.1, 0.1, 0.1), _body_mat, Vector3(0, -0.02, 0.02)))
		eye.add_child(_ball(0.085, white, Vector3(0, 0.02, -0.02)))
		eye.add_child(_ball(0.045, black, Vector3(0.01 * side, 0.03, -0.09)))
		_eyes.append(eye)
		_visual.add_child(_ball(0.03, dark, Vector3(0.07 * side, 0.12, -1.4)))   # nostril
		for k in 4:   # little white teeth along the snout
			var tooth := _cone(0.035, 0.08, white)
			tooth.position = Vector3(0.19 * side, -0.02, -0.82 - k * 0.15)
			tooth.rotation.x = PI
			_visual.add_child(tooth)
		for z in [-0.35, 0.35]:   # stubby legs
			var leg := _blob(Vector3(0.11, 0.08, 0.13), _body_mat, Vector3(0.36 * side, -0.07, z))
			leg.rotation.z = -0.5 * side
			_visual.add_child(leg)
	for i in 5:   # bumpy ridge on the back
		var r := _cone(0.07, 0.14, dark)
		r.position = Vector3(0, 0.25 - absf(i - 2) * 0.015, -0.4 + i * 0.2)
		_visual.add_child(r)
	# wiggly tail made of shrinking pieces
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.05, 0.55)
	_visual.add_child(_tail)
	var parent := _tail
	var size := 0.24
	for k in 4:
		var joint := Node3D.new()
		parent.add_child(joint)
		joint.add_child(_blob(Vector3(size, size * 0.6, 0.17), _body_mat, Vector3(0, 0, 0.13)))
		var ridge := _cone(0.05 * size / 0.24, 0.1, dark)
		ridge.position = Vector3(0, size * 0.6, 0.13)
		joint.add_child(ridge)
		_joints.append(joint)
		_joint_info.append(Vector3(0, k, 0))
		var next := Node3D.new()
		next.position = Vector3(0, 0, 0.22)
		joint.add_child(next)
		parent = next
		size *= 0.75


func _box_mesh(size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	return m


func _build_octopus() -> void:
	var white := _mat(Color.WHITE)
	var black := _mat(Color(0.05, 0.05, 0.08))
	var spot := _mat(_skin.lightened(0.35))
	# round mantle that leans back a little, like a cartoon octopus
	var head := _blob(Vector3(0.43, 0.5, 0.45), _body_mat, Vector3(0, 0.45, 0.1))
	head.rotation.x = 0.3
	_visual.add_child(head)
	_visual.add_child(_blob(Vector3(0.38, 0.22, 0.38), _body_mat, Vector3(0, 0.12, -0.02)))   # face / skirt
	for v: Vector3 in [Vector3(0.2, 0.72, 0.18), Vector3(-0.24, 0.6, 0.32), Vector3(0.05, 0.85, 0.32),
			Vector3(-0.1, 0.5, 0.48), Vector3(0.3, 0.45, 0.38)]:   # lighter spots
		var sp := _blob(Vector3(0.07, 0.07, 0.03), spot, v)
		sp.look_at_from_position(v, Vector3(0, 0.45, 0.1) + (v - Vector3(0, 0.45, 0.1)) * 2.0)
		_visual.add_child(sp)
	if is_boss:   # white spikes on the head and angry brows
		for i in 9:
			var a := i * TAU / 9.0
			var up := 0.55 if i % 2 == 0 else 0.25
			var dir := Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up) + 0.1)
			var spike := _cone(0.07, 0.24, white)
			spike.position = Vector3(0, 0.45, 0.1) + dir * Vector3(0.42, 0.5, 0.44)
			spike.basis = Basis(Quaternion(Vector3.UP, dir.normalized()))
			_visual.add_child(spike)
	for side in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(0.16 * side, 0.3, -0.3)
		_visual.add_child(eye)
		eye.add_child(_blob(Vector3(0.13, 0.15, 0.08), white, Vector3.ZERO))
		eye.add_child(_ball(0.075, black, Vector3(0.015 * side, -0.01, -0.06)))
		eye.add_child(_ball(0.025, white, Vector3(0.03 * side + 0.02, 0.03, -0.12)))   # shine
		_eyes.append(eye)
		if is_boss:
			var brow := _blob(Vector3(0.15, 0.035, 0.04), black, Vector3(0.16 * side, 0.47, -0.33))
			brow.rotation.z = 0.45 * side
			_visual.add_child(brow)
	_visual.add_child(_blob(Vector3(0.07, 0.035, 0.03), _mat(Color(0.45, 0.1, 0.2)), Vector3(0, 0.14, -0.37)))   # mouth

	# eight curly tentacles, each a chain of shrinking pieces
	for i in 8:
		var pivot := Node3D.new()
		pivot.rotation.y = i * TAU / 8.0 + TAU / 16.0
		pivot.position.y = 0.04
		_visual.add_child(pivot)
		var parent: Node3D = pivot
		var r := 0.105
		for k in 4:
			var joint := Node3D.new()
			parent.add_child(joint)
			joint.add_child(_blob(Vector3(r, r * 0.8, 0.16), _body_mat, Vector3(0, 0, -0.13)))
			var rest := -0.25 if k == 0 else 0.35 + k * 0.12   # go down and out, then curl up
			_joints.append(joint)
			_joint_info.append(Vector3(i, k, rest))
			var next := Node3D.new()
			next.position = Vector3(0, 0, -0.24)
			joint.add_child(next)
			parent = next
			r *= 0.78
		var tip := _ball(r * 1.1, _body_mat, Vector3.ZERO)
		parent.add_child(tip)


func _animate_parts(delta: float) -> void:
	for n in _joints.size():
		var info := _joint_info[n]
		var j := _joints[n]
		if species == "croc":
			j.rotation.y = sin(_t * 4.0 - info.y * 0.7) * (0.25 + info.y * 0.08)
		else:
			var wave := sin(_t * 3.5 + info.x * 0.8 - info.y * 0.9)
			j.rotation.x = info.z + wave * (0.18 + info.y * 0.07)
			j.rotation.y = sin(_t * 2.3 + info.x) * 0.08
	# blink every few seconds
	_blink -= delta
	var squash := 1.0
	if _blink < 0.12:
		squash = 0.15
	if _blink < 0.0:
		_blink = _rng.randf_range(2.0, 5.0)
	for e in _eyes:
		e.scale.y = squash


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	return m


## Sphere stretched into an egg / blob shape.
func _blob(radii: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := _ball(1.0, mat, pos)
	m.scale = radii
	return m


func _cone(r: float, h: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 6
	c.rings = 1
	m.mesh = c
	m.material_override = mat
	return m


func _build_bar() -> void:
	# health bar (hidden until hit). Camera never turns, so world +X is screen right.
	_bar_root = Node3D.new()
	_bar_root.position = Vector3(0, 1.3, 0)
	_bar_root.visible = false
	add_child(_bar_root)
	_bar_root.top_level = true
	var thick := 0.3 if is_boss else 0.14
	var bg := _bar_sprite(Color(0.1, 0.1, 0.12, 0.85), 0)
	bg.scale = Vector3(_bar_width + 0.08, thick + 0.06, 1)
	bg.position = Vector3(-0.04, -0.03, 0)
	_bar_fg = _bar_sprite(Color(0.35, 0.9, 0.3), 1)
	_bar_fg.scale = Vector3(_bar_width, thick, 1)


func _physics_process(_delta: float) -> void:
	if _bar_root != null and _bar_root.visible:
		_bar_root.global_position = global_position + Vector3(-_bar_width * 0.5, _bar_height, 0)


func _bar_sprite(c: Color, priority: int) -> Sprite3D:
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var sp := Sprite3D.new()
	sp.texture = ImageTexture.create_from_image(img)
	sp.pixel_size = 1.0
	sp.centered = false
	sp.modulate = c
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = true
	sp.render_priority = 10 + priority
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar_root.add_child(sp)
	return sp


func _ball(r: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 7
	m.mesh = s
	m.material_override = mat
	m.position = pos
	return m


## The cooked-looking catch that sits in the player's back stack.
static func make_catch() -> Node3D:
	var root := Node3D.new()
	root.scale = Vector3.ONE * 1.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.45, 0.22)
	mat.roughness = 0.5
	var body := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.24
	s.height = 0.3
	s.radial_segments = 12
	s.rings = 6
	body.mesh = s
	body.material_override = mat
	root.add_child(body)
	for i in 6:
		var leg := MeshInstance3D.new()
		var c := CapsuleMesh.new()
		c.radius = 0.05
		c.height = 0.34
		c.radial_segments = 6
		c.rings = 2
		leg.mesh = c
		leg.material_override = mat
		var a := i * TAU / 6.0
		leg.position = Vector3(sin(a) * 0.24, -0.04, cos(a) * 0.24)
		leg.rotation = Vector3(cos(a) * 1.2, 0, -sin(a) * 1.2)
		root.add_child(leg)
	return root


static func make_croc_catch() -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.66, 0.32)
	mat.roughness = 0.6
	var body := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.2
	c.height = 0.95
	c.radial_segments = 8
	c.rings = 2
	body.mesh = c
	body.material_override = mat
	body.rotation.z = PI * 0.5
	root.add_child(body)
	var tag := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.5, 0.06, 0.3)
	tag.mesh = b
	var belly := StandardMaterial3D.new()
	belly.albedo_color = Color(0.9, 0.85, 0.55)
	tag.material_override = belly
	tag.position.y = 0.19
	root.add_child(tag)
	return root
