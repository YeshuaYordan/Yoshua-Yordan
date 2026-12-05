extends Node3D
## A hungry customer. Walks to its spot in the queue, buys plates, then walks away.

const Map := preload("res://scripts/map.gd")

const SPEED := 3.2
const CharacterModel := preload("res://scripts/character_model.gd")
const LOOKS := ["male-a", "male-b", "male-c", "male-d", "male-e", "male-g",
		"female-a", "female-b", "female-c", "female-d", "female-e", "female-f"]

var target := Vector3.ZERO
var wants := 1
var got := 0
var leaving := false
var arrived := false

var _t := 0.0
var _visual: Node3D
var _body: CharacterModel
var look := ""   ## Kenney character name; random if empty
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
		_body.play("walk", 1.5)
	else:
		arrived = true
		if leaving:
			queue_free()
			return
		rotation.y = lerp_angle(rotation.y, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		_body.play("idle")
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
	_body = CharacterModel.new()
	_visual.add_child(_body)
	_body.scale = Vector3.ONE * 0.85   # a bit smaller than the diver so the queue reads clearly
	_body.setup(look if look != "" else LOOKS[rng.randi() % LOOKS.size()])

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
