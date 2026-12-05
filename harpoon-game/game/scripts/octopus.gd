extends Node3D
## A small octopus that wanders in the sea. Takes a few harpoon hits, then gets caught.

const Map := preload("res://scripts/map.gd")

signal caught(octopus: Node3D)

const SWIM_SPEED := 1.2
const WANDER_RADIUS := 6.0
const BAR_WIDTH := 1.0
const SKIN := Color(0.88, 0.42, 0.62)

var max_hp := 3
var hp := 3
var alive := true
var incoming := 0          ## harpoons already flying at this octopus
var home := Vector3.ZERO

var _target := Vector3.ZERO
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _body_mat: StandardMaterial3D
var _flash := 0.0
var _visual: Node3D
var _tentacles: Array[Node3D] = []
var _bar_root: Node3D
var _bar_fg: Sprite3D


func _ready() -> void:
	add_to_group("octopus")
	_rng.randomize()
	_t = _rng.randf() * 10.0
	if home == Vector3.ZERO:
		home = position
	position.y = -0.2
	_pick_target()
	_build()


func _process(delta: float) -> void:
	if not alive:
		return
	_t += delta
	var to := _target - position
	to.y = 0.0
	if to.length() < 0.3:
		_pick_target()
	else:
		var step := to.normalized() * SWIM_SPEED * delta
		position += step
		rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), clampf(delta * 4.0, 0.0, 1.0))
	position.y = -0.12 + sin(_t * 2.0) * 0.06
	for i in _tentacles.size():
		_tentacles[i].rotation.z = sin(_t * 5.0 + i * 0.8) * 0.35
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 5.0, 0.0)
		_body_mat.albedo_color = SKIN.lerp(Color.WHITE, _flash)


## Returns true when this hit catches the octopus.
func hit(damage: int) -> bool:
	if not alive:
		return false
	hp -= damage
	_flash = 1.0
	_bar_root.visible = true
	_bar_fg.scale.x = BAR_WIDTH * clampf(float(hp) / max_hp, 0.0, 1.0)
	_bar_fg.modulate = Color(0.35, 0.9, 0.3) if hp * 2 > max_hp else Color(0.95, 0.3, 0.25)
	if hp <= 0:
		alive = false
		remove_from_group("octopus")
		caught.emit(self)
		queue_free()
		return true
	return false


func _pick_target() -> void:
	for i in 10:
		var p := home + Vector3(_rng.randf_range(-WANDER_RADIUS, WANDER_RADIUS), 0.0,
				_rng.randf_range(-WANDER_RADIUS, WANDER_RADIUS))
		p = Map.clamp_pos(p)
		if Map.height(p.x, p.z) < -1.4:
			_target = p
			return
	_target = home


# ---------------------------------------------------------------- model

func _build() -> void:
	_visual = Node3D.new()
	_visual.scale = Vector3.ONE * 1.45
	add_child(_visual)
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = SKIN
	_body_mat.roughness = 0.5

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

	# health bar (hidden until hit). Camera never turns, so world +X is screen right.
	_bar_root = Node3D.new()
	_bar_root.position = Vector3(0, 1.3, 0)
	_bar_root.visible = false
	add_child(_bar_root)
	_bar_root.top_level = true
	var bg := _bar_sprite(Color(0.1, 0.1, 0.12, 0.85), 0)
	bg.scale = Vector3(BAR_WIDTH + 0.08, 0.2, 1)
	bg.position = Vector3(-0.04, -0.03, 0)
	_bar_fg = _bar_sprite(Color(0.35, 0.9, 0.3), 1)
	_bar_fg.scale = Vector3(BAR_WIDTH, 0.14, 1)


func _physics_process(_delta: float) -> void:
	if _bar_root != null and _bar_root.visible:
		_bar_root.global_position = global_position + Vector3(-BAR_WIDTH * 0.5, 1.7, 0)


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
