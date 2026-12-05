extends Node3D
## Auto harpoon turret on the beach. Shoots octopuses in range; catches go straight to the table.

const Map := preload("res://scripts/map.gd")
const HarpoonScript := preload("res://scripts/harpoon.gd")

const RANGE := 10.0
const COOLDOWN := 1.0

var base: Node3D
var _cooldown := 0.0
var _head: Node3D
var _muzzle: Node3D


func _ready() -> void:
	position.y = Map.height(position.x, position.z)
	_build()


func _process(delta: float) -> void:
	_cooldown -= delta
	var target := _find_target()
	if target == null:
		return
	var to := target.global_position - global_position
	_head.rotation.y = lerp_angle(_head.rotation.y, atan2(-to.x, -to.z), clampf(delta * 8.0, 0.0, 1.0))
	if _cooldown > 0.0:
		return
	_cooldown = COOLDOWN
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
	if bool(target.call("hit", 1)) and base != null:
		for i in reward:
			base.call("add_table_catch", from, value)


func _build() -> void:
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.45, 0.5, 0.58)
	var teal := StandardMaterial3D.new()
	teal.albedo_color = Color(0.1, 0.75, 0.8)
	var orange := StandardMaterial3D.new()
	orange.albedo_color = Color(1.0, 0.55, 0.15)

	var foot := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.7
	c.height = 0.6
	foot.mesh = c
	foot.material_override = grey
	foot.position.y = 0.3
	add_child(foot)

	_head = Node3D.new()
	_head.position.y = 0.85
	add_child(_head)
	var body := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.8, 0.5, 0.9)
	body.mesh = b
	body.material_override = teal
	_head.add_child(body)
	var barrel := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.08
	bc.bottom_radius = 0.1
	bc.height = 1.0
	barrel.mesh = bc
	barrel.material_override = orange
	barrel.rotation.x = PI * 0.5
	barrel.position = Vector3(0, 0.05, -0.8)
	_head.add_child(barrel)
	_muzzle = Node3D.new()
	_muzzle.position = Vector3(0, 0.05, -1.35)
	_head.add_child(_muzzle)
