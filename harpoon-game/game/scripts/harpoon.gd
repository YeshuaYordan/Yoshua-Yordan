extends Node3D
## A harpoon spear flying at an octopus. Tells the shooter when it hits.

const SPEED := 26.0
const MAX_LIFE := 1.5

var target: Node3D
var shooter: Node
var _life := 0.0


func _ready() -> void:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.75, 0.78, 0.82)
	metal.metallic = 0.4
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.85, 0.2)
	var shaft := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.025
	c.bottom_radius = 0.025
	c.height = 0.9
	c.radial_segments = 6
	shaft.mesh = c
	shaft.material_override = metal
	shaft.rotation.x = PI * 0.5
	add_child(shaft)
	var tip := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.07
	cone.height = 0.2
	cone.radial_segments = 6
	tip.mesh = cone
	tip.material_override = gold
	tip.rotation.x = -PI * 0.5
	tip.position = Vector3(0, 0, -0.5)
	add_child(tip)


func _process(delta: float) -> void:
	_life += delta
	if target == null or not is_instance_valid(target) or not bool(target.get("alive")) or _life > MAX_LIFE:
		queue_free()
		return
	var aim := target.global_position + Vector3(0, 0.3, 0)
	var to := aim - global_position
	var dist := to.length()
	if dist < 0.45 or dist <= SPEED * delta:
		if shooter != null and is_instance_valid(shooter):
			shooter.call("on_harpoon_hit", target)
		queue_free()
		return
	look_at(aim, Vector3.UP)
	global_position += to / dist * SPEED * delta
