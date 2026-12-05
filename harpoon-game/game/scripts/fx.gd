extends Node
## Small one-shot particle effects. All static: FX.splash(parent, pos), etc.
## Each spawns a CPUParticles3D that frees itself when it finishes (GL Compatibility safe).

static func _emitter(parent: Node, pos: Vector3, mesh_radius: float, color: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.explosiveness = 0.95
	var sphere := SphereMesh.new()
	sphere.radius = mesh_radius
	sphere.height = mesh_radius * 2.0
	sphere.radial_segments = 6
	sphere.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color * 0.6
	sphere.material = mat
	p.mesh = sphere
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	return p


## A watery splash where a harpoon hits or the player dives in.
static func splash(parent: Node, pos: Vector3, color := Color(0.75, 0.9, 1.0), amount := 14) -> void:
	if parent == null:
		return
	var p := _emitter(parent, pos, 0.12, color)
	p.amount = amount
	p.lifetime = 0.55
	p.direction = Vector3(0, 1, 0)
	p.spread = 60.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.damping_min = 1.0
	p.damping_max = 2.0


## A burst of gold coins/sparkles, e.g. when cash is collected.
static func sparkle(parent: Node, pos: Vector3, color := Color(1.0, 0.85, 0.25), amount := 18) -> void:
	if parent == null:
		return
	var p := _emitter(parent, pos, 0.1, color)
	p.amount = amount
	p.lifetime = 0.7
	p.direction = Vector3(0, 1, 0)
	p.spread = 45.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -10, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.1


## A quick colored puff, e.g. muzzle smoke or a caught-pop.
static func puff(parent: Node, pos: Vector3, color := Color(1.0, 1.0, 1.0), amount := 10) -> void:
	if parent == null:
		return
	var p := _emitter(parent, pos, 0.14, color)
	p.amount = amount
	p.lifetime = 0.35
	p.direction = Vector3(0, 0.3, 0)
	p.spread = 120.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -3, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
