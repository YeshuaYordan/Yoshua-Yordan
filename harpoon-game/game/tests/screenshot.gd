extends Node
## Dev tool: renders screenshots to user:// (not part of the game). Run with a real display.

const MainScene := preload("res://main.tscn")


func _ready() -> void:
	var out := OS.get_environment("SHOT_DIR")
	var main := MainScene.instantiate()
	add_child(main)
	var player: Node3D = main.get("player")
	await _frames(30)
	await _shot(out + "/beach.png")
	player.set("test_input", Vector2(0.3, -1))
	await _frames(70)
	player.set("test_input", Vector2.ZERO)
	await _frames(20)
	player.set("test_input", Vector2(-0.6, -0.5))
	await _frames(8)
	await _shot(out + "/swim.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
