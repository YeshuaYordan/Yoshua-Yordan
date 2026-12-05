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
var _tentacles: Array[Node3D] = []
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
	for i in _tentacles.size():
		_tentacles[i].rotation.z = sin(_t * 5.0 + i * 0.8) * 0.35
	if _tail != null:
		_tail.rotation.y = sin(_t * 4.0) * 0.4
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
	var belly := StandardMaterial3D.new()
	belly.albedo_color = Color(0.85, 0.82, 0.5)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color.WHITE
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.05, 0.05, 0.08)
	var body := _box_mesh(Vector3(0.6, 0.3, 1.3), _body_mat, Vector3(0, 0.05, 0))
	_visual.add_child(body)
	_visual.add_child(_box_mesh(Vector3(0.5, 0.06, 1.1), belly, Vector3(0, -0.11, 0)))
	_visual.add_child(_box_mesh(Vector3(0.5, 0.24, 0.45), _body_mat, Vector3(0, 0.08, -0.85)))   # head
	_visual.add_child(_box_mesh(Vector3(0.36, 0.14, 0.5), _body_mat, Vector3(0, 0.02, -1.3)))    # snout
	for side in [-1.0, 1.0]:
		_visual.add_child(_ball(0.08, white, Vector3(0.14 * side, 0.24, -0.85)))
		_visual.add_child(_ball(0.045, black, Vector3(0.14 * side, 0.27, -0.91)))
		for z in [-0.4, 0.4]:
			_visual.add_child(_box_mesh(Vector3(0.18, 0.1, 0.2), _body_mat, Vector3(0.38 * side, -0.05, z)))
	for i in 4:   # bumps on the back
		_visual.add_child(_box_mesh(Vector3(0.12, 0.1, 0.12), _body_mat, Vector3(0, 0.24, -0.4 + i * 0.27)))
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.05, 0.65)
	_visual.add_child(_tail)
	var tail := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.2
	cone.height = 1.0
	cone.radial_segments = 6
	tail.mesh = cone
	tail.material_override = _body_mat
	tail.rotation.x = PI * 0.5
	tail.position = Vector3(0, 0, 0.5)
	_tail.add_child(tail)


func _box_mesh(size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	return m


func _build_octopus() -> void:
	var head := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.42
	s.height = 0.95
	head.mesh = s
	head.material_override = _body_mat
	head.position = Vector3(0, 0.38, 0.08)
	head.rotation.x = 0.35
	_visual.add_child(head)

	var white := StandardMaterial3D.new()
	white.albedo_color = Color.WHITE
	if is_boss:   # white spikes on the head
		for i in 9:
			var spike := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.07
			cone.height = 0.22
			cone.radial_segments = 6
			spike.mesh = cone
			spike.material_override = white
			var a := i * TAU / 9.0
			var up := 0.55 if i % 2 == 0 else 0.25
			var dir := Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up) + 0.1)
			spike.position = Vector3(0, 0.38, 0.08) + dir * Vector3(0.4, 0.47, 0.4)
			spike.basis = Basis(Quaternion(Vector3.UP, dir.normalized()))
			_visual.add_child(spike)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.05, 0.05, 0.08)
	for side in [-1.0, 1.0]:
		var eye := _ball(0.11, white, Vector3(0.17 * side, 0.3, -0.3))
		_visual.add_child(eye)
		_visual.add_child(_ball(0.06, black, Vector3(0.17 * side, 0.3, -0.39)))

	for i in 8:
		var pivot := Node3D.new()
		pivot.rotation.y = i * TAU / 8.0
		_visual.add_child(pivot)
		var arm := Node3D.new()
		arm.position = Vector3(0, 0.05, 0)
		pivot.add_child(arm)
		var m := MeshInstance3D.new()
		var c := CapsuleMesh.new()
		c.radius = 0.08
		c.height = 0.75
		m.mesh = c
		m.material_override = _body_mat
		m.rotation.x = -1.35
		m.position = Vector3(0, -0.05, -0.38)
		arm.add_child(m)
		_tentacles.append(arm)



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
	s.radial_segments = 12
	s.rings = 6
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
