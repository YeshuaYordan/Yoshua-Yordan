extends Node
## Dev tool: renders screenshots to user:// (not part of the game). Run with a real display.

const MainScene := preload("res://main.tscn")


func _ready() -> void:
	var out := OS.get_environment("SHOT_DIR")
	DirAccess.remove_absolute("user://shot_save.json")
	var main := MainScene.instantiate()
	main.set("save_path", "user://shot_save.json")
	add_child(main)
	var player: Node3D = main.get("player")
	await _frames(30)
	if OS.get_environment("SHOT_SET") == "diver":
		var cam: Camera3D = main.get("camera")
		cam.fov = 18.0
		player.set("test_input", Vector2(0, 1))
		await _frames(8)
		player.set("test_input", Vector2.ZERO)
		await _frames(10)
		await _shot(out + "/d_face.png")
		await _stand(player, Vector3(0, 0, 6), 10)
		await _shot(out + "/d_idle.png")
		player.set("test_input", Vector2(1, 0.3))
		await _frames(12)
		await _shot(out + "/d_run.png")
		player.set("test_input", Vector2.ZERO)
		for o in get_tree().get_nodes_in_group("octopus"):
			o.queue_free()
		await _frames(2)
		player.position = Vector3(0, -0.3, -8)
		var o: Node3D = main.call("spawn_octopus", Vector3(-1.5, 0, -12.5))
		o.set_process(false)
		await _frames(12)
		await _shot(out + "/d_shoot.png")
		player.set("test_input", Vector2(0.6, -0.6))
		await _frames(25)
		await _shot(out + "/d_swim.png")
		get_tree().quit()
		return
	if OS.get_environment("SHOT_SET") == "sea":
		await _stand(player, Vector3(0, 0, 1.5), 20)
		await _shot(out + "/sea.png")
		get_tree().quit()
		return
	if OS.get_environment("SHOT_SET") == "lake":
		await _stand(player, Vector3(13.0, 0, 7.5), 30)
		await _shot(out + "/lake_locked.png")
		main.set("cash", 500)
		main.call("pay_into", "lake", 500)
		await _frames(40)
		player.position = Vector3(19.0, -0.3, 10.0)
		await _frames(90)
		await _shot(out + "/lake_open.png")
		get_tree().quit()
		return
	if OS.get_environment("SHOT_SET") == "helpers":
		for id in ["conveyor", "turret", "helper"]:
			main.set("cash", 500)
			main.call("pay_into", id, 500)
		var base: Node3D = main.get("base")
		base.set("table_input", 12)
		for p in [Vector3(-8, 0, -7), Vector3(-11, 0, -8), Vector3(-6, 0, -9)]:
			main.call("spawn_octopus", p)
		await _stand(player, Vector3(-2.5, 0, 3.5), 75)
		await _shot(out + "/helpers.png")
		get_tree().quit()
		return
	if OS.get_environment("SHOT_SET") == "stage8":
		for id in ["conveyor", "turret", "helper"]:
			main.set("cash", 800)
			main.call("pay_into", id, 800)
		var base: Node3D = main.get("base")
		base.set("table_input", 10)
		base.set("plates_ready", 8)
		base.set("counter_plates", 6)
		for p2 in [Vector3(-9, 0, -7), Vector3(-11, 0, -6), Vector3(-7, 0, -8)]:
			main.call("spawn_octopus", p2)
		var cam2: Camera3D = main.get("camera")
		cam2.fov = 34.0
		await _stand(player, Vector3(-6.5, 0, 2.0), 90)
		await _shot(out + "/stage8_turret.png")
		cam2.fov = 24.0
		await _stand(player, Vector3(-2.5, 0, 6.2), 40)
		await _shot(out + "/stage8_belt.png")
		for i in 6:
			base.call("add_counter_plate")
		cam2.fov = 17.0
		await _stand(player, Vector3(2.0, 0, 9.4), 40)
		await _shot(out + "/stage8_food.png")
		get_tree().quit()
		return
	if OS.get_environment("SHOT_SET") == "people":
		for id in ["conveyor", "helper"]:
			main.set("cash", 500)
			main.call("pay_into", id, 500)
		var cam: Camera3D = main.get("camera")
		cam.fov = 30.0
		await _stand(player, Vector3(3.5, 0, 7.5), 120)
		await _shot(out + "/people.png")
		get_tree().quit()
		return
	if OS.get_environment("SHOT_SET") == "boss":
		await _boss_shots(main, player, out)
		get_tree().quit()
		return
	await _shot(out + "/beach.png")
	player.set("test_input", Vector2(0.3, -1))
	await _frames(70)
	player.set("test_input", Vector2.ZERO)
	await _frames(20)
	player.set("test_input", Vector2(-0.6, -0.5))
	await _frames(8)
	await _shot(out + "/swim.png")
	player.set("test_input", Vector2.ZERO)
	player.position = Vector3(0, -0.3, -10)
	for p in [Vector3(-2, 0, -14), Vector3(2.5, 0, -15), Vector3(0.5, 0, -16.5), Vector3(-3, 0, -17)]:
		main.call("spawn_octopus", p)
	await _frames(150)
	await _shot(out + "/fight.png")
	for i in 12:
		player.call("add_catch", player.global_position)
	await _frames(25)
	await _shot(out + "/full.png")
	var base: Node3D = main.get("base")
	for i in 10:
		player.call("take_item")
	for i in 8:
		player.call("add_catch", player.global_position)
	await _stand(player, base.get("TABLE_ZONE"), 25)
	await _stand(player, Vector3(-1, 0, 6), 150)
	await _stand(player, base.get("PLATES_ZONE"), 30)
	await _stand(player, base.get("COUNTER_ZONE"), 6)
	await _stand(player, Vector3(1.0, 0, 5.0), 40)
	await _shot(out + "/base.png")
	main.set("cash", 40)
	main.call("pay_into", "harpoon", 8)
	await _stand(player, Vector3(-7.6, 0, 11.8), 60)
	await _stand(player, Vector3(-3.0, 0, 14.5), 10)
	await _shot(out + "/pads.png")
	get_tree().quit()


func _stand(player: Node3D, p: Vector3, frames: int) -> void:
	player.position = Vector3(p.x, 0.45, p.z)
	await _frames(frames)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)


func _boss_shots(main: Node3D, player: Node3D, out: String) -> void:
	var boss: Node3D = main.call("spawn_boss", Vector3(-25, 0, -30))
	await _frames(20)
	await _shot(out + "/boss_pointer.png")
	boss.set_process(false)
	boss.position = Vector3(1, 0, -19)
	player.position = Vector3(0, -0.3, -13.5)
	await _frames(150)
	await _shot(out + "/boss_fight.png")
