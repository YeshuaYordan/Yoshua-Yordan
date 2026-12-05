extends Node3D
## Builds the world: sky and light, island ground, sea, decorations, player, camera, HUD.

const Map := preload("res://scripts/map.gd")
const PlayerScript := preload("res://scripts/player.gd")
const JoystickScript := preload("res://scripts/joystick.gd")
const HudScript := preload("res://scripts/hud.gd")
const OctopusScript := preload("res://scripts/octopus.gd")
const BaseScript := preload("res://scripts/base.gd")
const PadScript := preload("res://scripts/pad.gd")
const Upgrades := preload("res://scripts/upgrades.gd")
const SaveFile := preload("res://scripts/save.gd")
const WaterShader := preload("res://shaders/water.gdshader")
const Audio := preload("res://scripts/audio.gd")
const FX := preload("res://scripts/fx.gd")

const CAM_OFFSET := Vector3(0.0, 11.5, 8.0)
const GRID_STEP := 1.0
const START_POS := Vector3(0.0, 0.0, 6.0)
const OCTOPUS_COUNT := 28
const RESPAWN_TIME := 1.5
const HUNT_FAR_Z := -24.0     ## octopuses live between the beach and this line
const HUNT_HALF_WIDTH := 24.0 ## ...and this far left/right of the base
const PAD_ROW_Z := 11.8
const AUTOSAVE_TIME := 5.0
const FIRST_BOSS_TIME := 45.0
const BOSS_INTERVAL := 90.0
const LAKE_PAD_POS := Vector3(12.0, 0, 5.0)
const CROC_COUNT := 9
const CROC_RESPAWN := 2.0

var player: PlayerScript
var joystick: JoystickScript
var hud: HudScript
var camera: Camera3D
var rng := RandomNumberGenerator.new()
var base: BaseScript
var cash := 0
var levels := {}       ## upgrade id -> level
var paid := {}         ## upgrade id -> cash already paid toward the next level
var pads := {}         ## upgrade id -> pad node
var save_path := SaveFile.DEFAULT_PATH
var _dirty := false
var boss: Node3D = null
var boss_timer := FIRST_BOSS_TIME
var _autosave := 0.0
var lake_open := false
var lake_fence: Node3D


func _ready() -> void:
	add_child(Audio.new())
	_build_environment()
	_build_ground()
	_build_water()
	_build_decor()
	_build_lake_fence()

	player = PlayerScript.new()
	player.name = "Player"
	player.position = START_POS
	add_child(player)

	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 52.0
	camera.far = 200.0
	add_child(camera)
	_snap_camera()

	hud = HudScript.new()
	add_child(hud)
	joystick = JoystickScript.new()
	hud.add_child(joystick)
	player.joystick = joystick

	base = BaseScript.new()
	base.name = "Base"
	base.player = player
	base.cash_collected.connect(_on_cash_collected)
	add_child(base)

	_load_game()
	for i in Upgrades.ORDER.size():
		var id: String = Upgrades.ORDER[i]
		var pad := PadScript.new()
		pad.id = id
		pad.main = self
		pad.player = player
		pad.position = Vector3(-7.6 + (i % 4) * 2.5, 0, PAD_ROW_Z + (i / 4) * 2.5)
		if id == "lake":
			pad.position = LAKE_PAD_POS
		add_child(pad)
		pads[id] = pad
	apply_upgrades()
	hud.set_cash(cash)

	rng.randomize()
	for i in OCTOPUS_COUNT:
		# the first few spawn close to the beach so they're easy to find
		spawn_octopus(_random_sea_spot(HUNT_FAR_Z, -4.5, 0.0))


# ---------------------------------------------------------------- Crocodile Lake

func _open_lake() -> void:
	lake_open = true
	player.lake_locked = false
	if lake_fence != null:
		var fence := lake_fence
		lake_fence = null
		var tw := fence.create_tween()
		tw.tween_property(fence, "position:y", -2.5, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(fence.queue_free)
	for i in CROC_COUNT:
		spawn_croc(_random_lake_spot())


func spawn_croc(pos: Vector3) -> Node3D:
	var c := OctopusScript.new()
	c.species = "croc"
	c.position = pos
	c.home = pos
	c.caught.connect(_on_croc_caught)
	add_child(c)
	return c


func _on_croc_caught(_c: Node3D) -> void:
	await get_tree().create_timer(CROC_RESPAWN).timeout
	if is_inside_tree():
		spawn_croc(_random_lake_spot())


func _random_lake_spot() -> Vector3:
	for i in 30:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * (Map.LAKE_RADIUS - 2.5)
		var p := Vector3(Map.LAKE_CENTER.x + cos(a) * r, 0.0, Map.LAKE_CENTER.y + sin(a) * r)
		if Map.height(p.x, p.z) < -1.6:
			return p
	return Vector3(Map.LAKE_CENTER.x, 0.0, Map.LAKE_CENTER.y)


func _build_lake_fence() -> void:
	lake_fence = Node3D.new()
	lake_fence.name = "LakeFence"
	add_child(lake_fence)
	var wood := _mat(Color(0.72, 0.5, 0.3))
	var ring := Map.LAKE_RADIUS + Map.FENCE_GAP - 0.4
	var posts := 48
	for i in posts:
		var a := i * TAU / posts
		var x := Map.LAKE_CENTER.x + cos(a) * ring
		var z := Map.LAKE_CENTER.y + sin(a) * ring
		var post := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.16, 1.1, 0.16)
		post.mesh = b
		post.material_override = wood
		post.position = Vector3(x, Map.height(x, z) + 0.55, z)
		lake_fence.add_child(post)
		# rails to the next post
		var a2 := (i + 1) * TAU / posts
		var x2 := Map.LAKE_CENTER.x + cos(a2) * ring
		var z2 := Map.LAKE_CENTER.y + sin(a2) * ring
		for h in [0.45, 0.85]:
			var rail := MeshInstance3D.new()
			var rb := BoxMesh.new()
			rb.size = Vector3(Vector2(x2 - x, z2 - z).length(), 0.1, 0.06)
			rail.mesh = rb
			rail.material_override = wood
			rail.position = Vector3((x + x2) * 0.5, Map.height(x, z) + h, (z + z2) * 0.5)
			rail.rotation.y = -atan2(z2 - z, x2 - x)
			lake_fence.add_child(rail)
	var sign := Label3D.new()
	sign.text = "CROC LAKE\nbuy at the pad"
	sign.font_size = 56
	sign.outline_size = 12
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.pixel_size = 0.01
	sign.position = Vector3(Map.LAKE_CENTER.x, 2.5, Map.LAKE_CENTER.y)
	lake_fence.add_child(sign)


func spawn_boss(pos: Vector3) -> Node3D:
	var o := OctopusScript.new()
	o.is_boss = true
	o.position = pos
	o.home = pos
	o.caught.connect(_on_boss_gone.bind(true))
	o.escaped.connect(_on_boss_gone.bind(false))
	add_child(o)
	boss = o
	Audio.sfx("boss")
	hud.toast("BOSS OCTOPUS!")
	return o


func _on_boss_gone(_o: Node3D, was_caught: bool) -> void:
	boss = null
	boss_timer = BOSS_INTERVAL
	if was_caught:
		Audio.sfx("win")
	hud.toast("BOSS CAUGHT!" if was_caught else "The boss swam away...")


func _update_boss(delta: float) -> void:
	if boss == null:
		boss_timer -= delta
		if boss_timer <= 0.0:
			spawn_boss(_random_sea_spot(HUNT_FAR_Z - 8.0, -10.0, 12.0))
		hud.set_boss_pointer(false, Vector2.ZERO, 0.0)
		return
	if not is_instance_valid(boss):
		boss = null
		return
	# arrow at the screen edge when the boss is off screen
	var rect := get_viewport().get_visible_rect()
	var screen := camera.unproject_position(boss.global_position)
	var margin := 70.0
	var inner := rect.grow(-margin)
	if inner.has_point(screen) and not camera.is_position_behind(boss.global_position):
		hud.set_boss_pointer(false, Vector2.ZERO, 0.0)
		return
	var center := rect.get_center()
	var dir := (screen - center).normalized()
	var t := minf(absf((inner.size.x * 0.5) / dir.x) if dir.x != 0.0 else INF,
			absf((inner.size.y * 0.5) / dir.y) if dir.y != 0.0 else INF)
	hud.set_boss_pointer(true, center + dir * t, dir.angle())


func _on_cash_collected(amount: int) -> void:
	cash += amount
	hud.set_cash(cash)
	_dirty = true
	Audio.sfx("cash")
	FX.sparkle(self, player.global_position + Vector3(0, 1.4, 0))


# ---------------------------------------------------------------- upgrades + saving

func level_of(id: String) -> int:
	return int(levels.get(id, 0))


func paid_of(id: String) -> int:
	return int(paid.get(id, 0))


func pay_into(id: String, amount: int) -> void:
	amount = mini(amount, cash)
	if amount <= 0 or level_of(id) >= Upgrades.max_level(id):
		return
	cash -= amount
	paid[id] = paid_of(id) + amount
	hud.set_cash(cash)
	_dirty = true
	if paid_of(id) >= Upgrades.price(id, level_of(id)):
		levels[id] = level_of(id) + 1
		paid[id] = 0
		apply_upgrades()
		Audio.sfx("upgrade")
		var nm: String = Upgrades.LIST[id]["name"]
		hud.toast(("NEW: %s!" % nm) if Upgrades.max_level(id) == 1 else ("%s UP!" % nm))
		if pads.has(id):
			pads[id].call("bounce")
		save_game()


func apply_upgrades() -> void:
	player.carry_max = Upgrades.carry_max(level_of("carry"))
	player.fire_cooldown = Upgrades.fire_cooldown(level_of("harpoon"))
	player.fire_range = Upgrades.fire_range(level_of("harpoon"))
	player.swim_speed = Upgrades.swim_speed(level_of("swim"))
	base.cut_time = Upgrades.cut_time(level_of("cut"))
	base.set_unlocks(level_of("conveyor") > 0, level_of("turret") > 0, level_of("helper") > 0)
	if level_of("lake") > 0 and not lake_open:
		_open_lake()
	for id: String in pads:
		pads[id].call("refresh")


func save_game() -> void:
	SaveFile.save_data(save_path, {"version": 1, "cash": cash, "levels": levels, "paid": paid})
	_dirty = false


func _load_game() -> void:
	var data := SaveFile.load_data(save_path)
	cash = int(data.get("cash", 0))
	levels = {}
	paid = {}
	var lv: Variant = data.get("levels", {})
	var pd: Variant = data.get("paid", {})
	for id: String in Upgrades.ORDER:
		if lv is Dictionary and lv.has(id):
			levels[id] = clampi(int(lv[id]), 0, Upgrades.max_level(id))
		if pd is Dictionary and pd.has(id):
			paid[id] = maxi(int(pd[id]), 0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_inside_tree() and player != null:
			save_game()


func spawn_octopus(pos: Vector3) -> Node3D:
	var o := OctopusScript.new()
	o.position = pos
	o.home = pos
	o.caught.connect(_on_octopus_caught)
	add_child(o)
	return o


func _on_octopus_caught(_o: Node3D) -> void:
	await get_tree().create_timer(RESPAWN_TIME).timeout
	if is_inside_tree():
		spawn_octopus(_random_sea_spot(HUNT_FAR_Z, -4.5, 6.0))


## A random spot in deep water, between min_z and (shore + max_rel_z), away from the player.
func _random_sea_spot(min_z: float, max_rel_z: float, keep_away: float) -> Vector3:
	var p := Vector3.ZERO
	for i in 30:
		var x := rng.randf_range(-HUNT_HALF_WIDTH, HUNT_HALF_WIDTH)
		var z := rng.randf_range(min_z, Map.shore_z(x) + max_rel_z)
		p = Vector3(x, 0.0, z)
		if Map.height(x, z) > -1.5:
			continue
		if player != null and keep_away > 0.0 and p.distance_to(player.position) < keep_away:
			continue
		break
	return p


func _process(delta: float) -> void:
	var want := player.global_position + CAM_OFFSET
	camera.global_position = camera.global_position.lerp(want, clampf(delta * 5.0, 0.0, 1.0))
	camera.look_at(camera.global_position - CAM_OFFSET)
	if player.moving:
		hud.hide_hint()
	_update_boss(delta)
	_autosave -= delta
	if _dirty and _autosave <= 0.0:
		_autosave = AUTOSAVE_TIME
		save_game()


func _snap_camera() -> void:
	camera.position = player.position + CAM_OFFSET
	camera.look_at(player.position)


# ---------------------------------------------------------------- world

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.8, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, -30.0, 0.0)
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _build_ground() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.09
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := Map.MIN_X - 30.0
	var z0 := Map.MIN_Z - 30.0
	var nx := int((Map.MAX_X + 30.0 - x0) / GRID_STEP)
	var nz := int((Map.MAX_Z + 30.0 - z0) / GRID_STEP)
	for iz in nz + 1:
		for ix in nx + 1:
			var x := x0 + ix * GRID_STEP
			var z := z0 + iz * GRID_STEP
			st.set_color(_ground_color(x, z, noise.get_noise_2d(x, z)))
			st.add_vertex(Vector3(x, Map.height(x, z), z))
	for iz in nz:
		for ix in nx:
			var a := iz * (nx + 1) + ix
			var b := a + 1
			var c := a + nx + 1
			var d := c + 1
			st.add_index(a); st.add_index(b); st.add_index(d)
			st.add_index(a); st.add_index(d); st.add_index(c)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)


func _ground_color(x: float, z: float, n: float) -> Color:
	var d := Map.inland(x, z)
	var sand := Color(0.96, 0.84, 0.6)
	var wet_sand := Color(0.78, 0.68, 0.5)
	var grass := Color(0.45, 0.76, 0.32).lerp(Color(0.36, 0.66, 0.28), n * 0.5 + 0.5)
	if d > 6.0:
		return grass
	if d > 4.5:
		return sand.lerp(grass, (d - 4.5) / 1.5)
	if d > 0.0:
		return sand
	return wet_sand.lerp(sand, clampf(1.0 + d / 4.0, 0.0, 1.0))


func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(Map.MAX_X - Map.MIN_X + 80.0, Map.MAX_Z - Map.MIN_Z + 80.0)
	plane.subdivide_width = 60
	plane.subdivide_depth = 60
	var mat := ShaderMaterial.new()
	mat.shader = WaterShader
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3((Map.MIN_X + Map.MAX_X) * 0.5, Map.SEA_LEVEL, (Map.MIN_Z + Map.MAX_Z) * 0.5)
	add_child(mi)


func _build_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var trunk := _mat(Color(0.5, 0.33, 0.2))
	var leaves := _mat(Color(0.16, 0.5, 0.27))
	var rock := _mat(Color(0.62, 0.64, 0.66))
	var weed := _mat(Color(0.2, 0.55, 0.35))

	var placed := 0
	while placed < 70:
		var x := rng.randf_range(Map.MIN_X - 20.0, Map.MAX_X + 20.0)
		var z := rng.randf_range(Map.shore_z(x) + 7.0, Map.MAX_Z + 25.0)
		if x > -8.0 and x < 16.0 and z < 30.0:
			continue   # keep the base and the customer path clear
		if Map.lake_dist(x, z) < 3.0:
			continue
		_tree(Vector3(x, Map.height(x, z), z), rng.randf_range(0.8, 1.3), trunk, leaves)
		placed += 1

	for i in 14:
		var x := rng.randf_range(Map.MIN_X, Map.MAX_X)
		var z := Map.shore_z(x) + rng.randf_range(1.0, 8.0)
		if (x > -7.0 and x < 8.0) or Map.lake_dist(x, z) < 2.0:
			continue
		_rock(Vector3(x, Map.height(x, z), z), rng.randf_range(0.25, 0.6), rng, rock)

	for i in 60:
		var x := rng.randf_range(Map.MIN_X, Map.MAX_X)
		var z := rng.randf_range(Map.MIN_Z, Map.shore_z(x) - 7.0)
		var pos := Vector3(x, Map.height(x, z), z)
		if rng.randf() < 0.5:
			_rock(pos, rng.randf_range(0.4, 1.0), rng, rock)
		else:
			_weed(pos, rng, weed)


func _tree(pos: Vector3, s: float, trunk: Material, leaves: Material) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	add_child(root)
	_cyl(root, 0.15, 0.22, 1.0, trunk, Vector3(0, 0.5, 0))
	_cyl(root, 0.0, 1.1, 1.6, leaves, Vector3(0, 1.6, 0))
	_cyl(root, 0.0, 0.8, 1.3, leaves, Vector3(0, 2.4, 0))


func _rock(pos: Vector3, s: float, rng: RandomNumberGenerator, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radial_segments = 8
	sphere.rings = 4
	m.mesh = sphere
	m.material_override = mat
	m.position = pos
	m.scale = Vector3(s * rng.randf_range(1.0, 1.6), s * 0.7, s * rng.randf_range(1.0, 1.4))
	m.rotation.y = rng.randf() * TAU
	add_child(m)


func _weed(pos: Vector3, rng: RandomNumberGenerator, mat: Material) -> void:
	for i in 3:
		var h := rng.randf_range(0.8, 1.8)
		var off := Vector3(rng.randf_range(-0.3, 0.3), h * 0.5, rng.randf_range(-0.3, 0.3))
		var c := _cyl(self, 0.04, 0.08, h, mat, pos + off)
		c.rotation.z = rng.randf_range(-0.25, 0.25)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _cyl(parent: Node3D, top: float, bottom: float, h: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 10
	m.mesh = c
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m
