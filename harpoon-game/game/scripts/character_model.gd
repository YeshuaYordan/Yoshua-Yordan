extends Node3D
## A Kenney Mini Character (CC0, see assets/characters/LICENSE-Kenney-Mini-Characters.txt)
## with its animations. Use play("walk"), play("idle"), ... and attach() to hang things on bones.

const SCALE := 2.4   ## the models are ~0.7 m tall; our people are ~1.7 m
const LOOPING := ["idle", "walk", "sprint", "holding-both", "holding-right", "holding-left",
		"holding-right-shoot", "sit", "crouch", "drive"]

var model: Node3D
var anim: AnimationPlayer
var skeleton: Skeleton3D
var current := ""


func setup(character: String) -> void:
	var scene: PackedScene = load("res://assets/characters/character-%s.glb" % character)
	model = scene.instantiate()
	model.scale = Vector3.ONE * SCALE
	model.rotation.y = PI   # the models face +Z; our game's "forward" is -Z
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	skeleton = model.find_child("*", true, false) as Skeleton3D
	if skeleton == null:
		for n in model.find_children("*", "Skeleton3D", true, false):
			skeleton = n
	if anim != null:
		for n: String in LOOPING:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	play("idle")


func play(anim_name: String, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	if current == anim_name:
		anim.speed_scale = speed
		return
	current = anim_name
	anim.play(anim_name, 0.15)
	anim.speed_scale = speed


## Play a one-shot animation (like "pick-up"), then go back to `then`.
func play_once(anim_name: String, then: String) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	current = anim_name
	anim.play(anim_name, 0.1)
	await anim.animation_finished
	if current == anim_name:
		play(then)


## Hang a node on a bone (e.g. "arm-right", "head"); it follows the animation.
func attach(bone: String, node: Node3D) -> BoneAttachment3D:
	if skeleton == null:
		add_child(node)
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skeleton.add_child(att)
	att.add_child(node)
	return att
