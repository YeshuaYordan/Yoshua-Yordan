extends Node3D
## The diver. Walks on land, swims in the sea. Model is built from simple shapes for now
## (replaced by a low-poly model in the art stage).

const Map := preload("res://scripts/map.gd")
const JoystickScript := preload("res://scripts/joystick.gd")
const OctopusScript := preload("res://scripts/octopus.gd")
const HarpoonScript := preload("res://scripts/harpoon.gd")

const WALK_SPEED := 6.0
const SWIM_SPEED := 4.8
const TURN_SPEED := 12.0
const STACK_STEP := {"catch": 0.42, "plate": 0.13}
const BaseScript := preload("res://scripts/base.gd")

var carry_max := 10
var fire_cooldown := 0.45
var fire_range := 7.5
var swim_speed := SWIM_SPEED
var lake_locked := true   ## the fence keeps you out of Crocodile Lake until it's bought

var joystick: JoystickScript = null
var test_input := Vector2.ZERO   ## used by the automatic tests
var swimming := false
var moving := false

var visual: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D

var _anim_t := 0.0
var _swim_blend := 0.0
var _wake_timer := 0.0
var _cooldown := 0.0
var _aim_target: Node3D = null

var stack: Node3D
var stack_items: Array[Node3D] = []
var stack_kind := ""     ## "", "catch" or "plate": you carry one kind at a time
var max_label: Label3D


func _ready() -> void:
	_build_model()
	_build_stack()
	position.y = Map.height(position.x, position.z)
	swimming = Map.is_water(position.x, position.z)


func _process(delta: float) -> void:
	var input := test_input
	if input == Vector2.ZERO and joystick != null:
		input = joystick.direction
	if input == Vector2.ZERO:
		input = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	move_step(input, delta)
	update_combat(delta)
	_animate(delta)
	_update_stack(delta)
	_update_wake(delta)


func move_step(input: Vector2, delta: float) -> void:
	if input.length() > 1.0:
		input = input.normalized()
	moving = input.length() > 0.1
	var speed := swim_speed if swimming else WALK_SPEED
	var p := position + Vector3(input.x, 0.0, input.y) * speed * delta
	p = Map.clamp_pos(p)
	if lake_locked and Map.behind_lake_fence(p.x, p.z):
		# slide along the fence instead of walking through it
		var slide_x := Vector3(p.x, p.y, position.z)
		var slide_z := Vector3(position.x, p.y, p.z)
		if not Map.behind_lake_fence(slide_x.x, slide_x.z):
			p = slide_x
		elif not Map.behind_lake_fence(slide_z.x, slide_z.z):
			p = slide_z
		else:
			p = Vector3(position.x, p.y, position.z)
	swimming = Map.is_water(p.x, p.z)
	var target_y := Map.SWIM_Y if swimming else Map.height(p.x, p.z)
	p.y = lerpf(position.y, target_y, clampf(delta * 10.0, 0.0, 1.0))
	position = p
	if moving:
		var want := atan2(-input.x, -input.y)
		rotation.y = lerp_angle(rotation.y, want, clampf(delta * TURN_SPEED, 0.0, 1.0))


# ---------------------------------------------------------------- harpoon + catch stack

func is_full() -> bool:
	return stack_items.size() >= carry_max


func update_combat(delta: float) -> void:
	_cooldown -= delta
	_aim_target = _find_target()
	if _aim_target != null and not moving:
		var to := _aim_target.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(delta * TURN_SPEED, 0.0, 1.0))
	if _cooldown > 0.0 or _aim_target == null:
		return
	_cooldown = fire_cooldown
	fire_at(_aim_target)


func can_take(kind: String) -> bool:
	return not is_full() and (stack_kind == "" or stack_kind == kind)


func _find_target() -> Node3D:
	if not can_take("catch") or not is_inside_tree():
		return null
	var best: Node3D = null
	var best_d := fire_range
	for n in get_tree().get_nodes_in_group("octopus"):
		var o := n as Node3D
		if o == null or not bool(o.get("alive")):
			continue
		if int(o.get("incoming")) >= int(o.get("hp")):
			continue   # enough spears already on the way
		var to := o.global_position - global_position
		to.y = 0.0
		var d := to.length() - float(o.get("radius"))
		if d < best_d:
			best_d = d
			best = o
	return best


func fire_at(target: Node3D) -> void:
	var h := HarpoonScript.new()
	h.target = target
	h.shooter = self
	target.set("incoming", int(target.get("incoming")) + 1)
	get_parent().add_child(h)
	var fwd := -global_transform.basis.z
	h.global_position = global_position + Vector3(0, 0.9 if not swimming else 0.3, 0) + fwd * 0.6
	h.look_at(target.global_position, Vector3.UP)


func on_harpoon_hit(target: Node3D) -> void:
	if not is_instance_valid(target):
		return
	target.set("incoming", maxi(int(target.get("incoming")) - 1, 0))
	var from := target.global_position
	var reward := int(target.get("reward"))
	var value := int(target.get("plates"))
	if bool(target.call("hit", 1)):   # caught (the node is only freed at the end of this frame)
		for i in reward:   # a boss gives a big pile, even past the carry limit
			var off := Vector3(randf_range(-1, 1), randf_range(0, 1.5), randf_range(-1, 1)) if reward > 1 else Vector3.ZERO
			add_item("catch", from + off, reward > 1, value, target.call("make_catch_node"))


func add_catch(from_world: Vector3) -> bool:
	return add_item("catch", from_world)


## value = how many plates this item makes at the table (crocodiles make 3).
func add_item(kind: String, from_world: Vector3, force := false, value := 1, look: Node3D = null) -> bool:
	if not can_take(kind) and not (force and (stack_kind == "" or stack_kind == kind)):
		if look != null:
			look.free()
		return false
	stack_kind = kind
	var item := look
	if item == null:
		item = OctopusScript.make_catch() if kind == "catch" else BaseScript.make_plate()
	item.set_meta("value", value)
	stack.add_child(item)
	var slot := Vector3(0, stack_items.size() * float(STACK_STEP[kind]), 0)
	stack_items.append(item)
	if stack.is_inside_tree():
		item.global_position = from_world
		var final_scale := item.scale
		item.scale = final_scale * 1.6
		var tw := item.create_tween().set_parallel(true)
		tw.tween_property(item, "position", slot, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(item, "scale", final_scale, 0.35)
	else:
		item.position = slot
	return true


## Removes the top item of the stack. Returns its value (0 when the stack is empty).
func take_catch() -> int:
	return take_item()


func take_item() -> int:
	if stack_items.is_empty():
		return 0
	var item: Node3D = stack_items.pop_back()
	var value := int(item.get_meta("value", 1))
	item.queue_free()
	if stack_items.is_empty():
		stack_kind = ""
	return value


func _build_stack() -> void:
	stack = Node3D.new()
	stack.name = "Stack"
	stack.position = Vector3(0, 1.15, 0.42)
	add_child(stack)
	max_label = Label3D.new()
	max_label.text = "MAX"
	max_label.font_size = 72
	max_label.outline_size = 18
	max_label.modulate = Color(1.0, 0.25, 0.2)
	max_label.outline_modulate = Color.WHITE
	max_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	max_label.no_depth_test = true
	max_label.pixel_size = 0.008
	max_label.visible = false
	add_child(max_label)


func _update_stack(delta: float) -> void:
	var b := _swim_blend
	stack.position = Vector3(0, lerpf(1.15, 0.35, b), lerpf(0.42, 0.75, b))
	var lean := 0.15 if moving else 0.0
	stack.rotation.x = lerpf(stack.rotation.x, lean + sin(_anim_t * 4.0) * 0.03, clampf(delta * 6.0, 0.0, 1.0))
	max_label.visible = is_full()
	if max_label.visible:
		max_label.position = stack.position + Vector3(0, stack_items.size() * float(STACK_STEP[stack_kind]) + 0.6, 0)
		max_label.scale = Vector3.ONE * (1.0 + sin(_anim_t * 8.0) * 0.08)


# ---------------------------------------------------------------- animation

func _animate(delta: float) -> void:
	_swim_blend = move_toward(_swim_blend, 1.0 if swimming else 0.0, delta * 4.0)
	_anim_t += delta * (1.0 if moving else 0.35)
	var b := _swim_blend

	visual.rotation.x = -1.25 * b
	visual.position.y = sin(_anim_t * 3.0) * 0.05 * b

	var walk := sin(_anim_t * 11.0) * 0.7 if moving else 0.0
	var kick := sin(_anim_t * 16.0) * 0.35
	left_leg.rotation.x = lerpf(walk, kick, b)
	right_leg.rotation.x = lerpf(-walk, -kick, b)

	if b > 0.5:
		left_arm.rotation.x = fmod(_anim_t * 7.0, TAU)   # front-crawl stroke
	else:
		left_arm.rotation.x = lerpf(-walk * 0.8, 0.0, b * 2.0)
	# right hand holds the harpoon gun: forward on land, over the head while swimming
	right_arm.rotation.x = lerpf(PI * 0.42, PI * 0.97, b)


func _update_wake(delta: float) -> void:
	if not swimming or get_parent() == null:
		return
	_wake_timer -= delta
	if _wake_timer > 0.0:
		return
	_wake_timer = 0.22 if moving else 0.9
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.5
	torus.outer_radius = 0.58
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 1, 1, 0.7)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(ring)
	ring.global_position = Vector3(global_position.x, Map.SEA_LEVEL + 0.05, global_position.z)
	ring.scale = Vector3(1.0, 0.3, 1.0)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(2.6, 0.3, 2.6), 0.9)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.9)
	tw.chain().tween_callback(ring.queue_free)


# ---------------------------------------------------------------- model

func _build_model() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)

	var suit := _mat(Color(1.0, 0.55, 0.15))
	var pants := _mat(Color(0.16, 0.27, 0.45))
	var skin := _mat(Color(1.0, 0.8, 0.62))
	var mask := _mat(Color(0.1, 0.85, 0.85))
	var metal := _mat(Color(0.55, 0.6, 0.65))
	var tip := _mat(Color(1.0, 0.85, 0.2))

	left_leg = _pivot(visual, Vector3(-0.13, 0.55, 0.0))
	right_leg = _pivot(visual, Vector3(0.13, 0.55, 0.0))
	for leg: Node3D in [left_leg, right_leg]:
		_capsule(leg, 0.11, 0.6, pants, Vector3(0, -0.28, 0))

	_capsule(visual, 0.26, 0.78, suit, Vector3(0, 0.92, 0))

	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.25
	sphere.height = 0.5
	head.mesh = sphere
	head.material_override = skin
	head.position = Vector3(0, 1.48, 0)
	visual.add_child(head)

	var goggles := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(0.38, 0.15, 0.1)
	goggles.mesh = gbox
	goggles.material_override = mask
	goggles.position = Vector3(0, 1.52, -0.21)
	visual.add_child(goggles)

	var snorkel := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.035
	tube.bottom_radius = 0.035
	tube.height = 0.4
	snorkel.mesh = tube
	snorkel.material_override = tip
	snorkel.position = Vector3(0.2, 1.62, -0.05)
	visual.add_child(snorkel)

	left_arm = _pivot(visual, Vector3(-0.34, 1.16, 0.0))
	right_arm = _pivot(visual, Vector3(0.34, 1.16, 0.0))
	for arm: Node3D in [left_arm, right_arm]:
		_capsule(arm, 0.08, 0.55, suit, Vector3(0, -0.25, 0))

	# harpoon gun in the right hand, pointing along the arm
	var gun := MeshInstance3D.new()
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.045
	barrel.bottom_radius = 0.06
	barrel.height = 0.8
	gun.mesh = barrel
	gun.material_override = metal
	gun.position = Vector3(0, -0.6, 0)
	right_arm.add_child(gun)
	var point := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.07
	cone.height = 0.2
	point.mesh = cone
	point.material_override = tip
	point.position = Vector3(0, -1.08, 0)
	point.rotation.x = PI
	right_arm.add_child(point)


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _capsule(parent: Node3D, radius: float, h: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = h
	m.mesh = c
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	return m
