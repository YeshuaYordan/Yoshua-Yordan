extends Node
## Runs on GitHub before every APK build. Prints "ALL TESTS PASSED" or fails the build.

const Map := preload("res://scripts/map.gd")
const MainScene := preload("res://main.tscn")
const JoystickScript := preload("res://scripts/joystick.gd")

var failures := 0


func _ready() -> void:
	await get_tree().process_frame
	test_map()
	await test_game()
	await test_combat()
	await test_base()
	test_joystick()
	if failures == 0:
		print("ALL TESTS PASSED")
		get_tree().quit(0)
	else:
		print("TESTS FAILED: %d" % failures)
		get_tree().quit(1)


func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		failures += 1
		print("  FAIL ", what)


func test_map() -> void:
	print("map")
	check(Map.height(0, 20) > 0.0, "land is above water")
	check(Map.height(0, -30) < -1.0, "far sea is deep")
	check(not Map.is_water(0, 6), "start spot is on land")
	check(Map.is_water(0, -20), "sea counts as water")
	var p := Map.clamp_pos(Vector3(999, 0, -999))
	check(p.x == Map.MAX_X and p.z == Map.MIN_Z, "positions are kept inside the map")


func test_game() -> void:
	print("game")
	var main := MainScene.instantiate()
	add_child(main)
	await get_tree().process_frame
	var player: Node3D = main.get("player")
	check(player != null, "player exists")
	check(main.get_node_or_null("Ground") != null, "ground exists")
	check(main.get_node_or_null("Water") != null, "water exists")
	check(not player.get("swimming"), "player starts on land")

	var z0 := player.position.z
	for i in 150:   # 5 seconds swimming north
		player.call("move_step", Vector2(0, -1), 1.0 / 30.0)
	check(player.position.z < z0 - 15.0, "player moves north")
	check(player.get("swimming"), "player swims in the sea")
	check(absf(player.position.y - Map.SWIM_Y) < 0.1, "player floats at swim height")

	for i in 150:   # back to the beach
		player.call("move_step", Vector2(0, 1), 1.0 / 30.0)
	check(not player.get("swimming"), "player walks again on land")

	for i in 600:
		player.call("move_step", Vector2(1, -1), 1.0 / 30.0)
	check(player.position.x <= Map.MAX_X and player.position.z >= Map.MIN_Z, "player can't leave the map")
	main.queue_free()


func test_combat() -> void:
	print("combat")
	var main := MainScene.instantiate()
	add_child(main)
	await get_tree().process_frame
	var player: Node3D = main.get("player")

	var far: Node3D = main.call("spawn_octopus", Vector3(40, 0, Map.MIN_Z + 5.0))
	check(not bool(far.call("hit", 1)), "1st hit doesn't catch")
	check(not bool(far.call("hit", 1)), "2nd hit doesn't catch")
	check(bool(far.call("hit", 1)), "3rd hit catches the octopus")

	player.position = Vector3(0, Map.SWIM_Y, -12)
	main.call("spawn_octopus", Vector3(0, 0, -15.5))
	for i in 150:
		await get_tree().process_frame
	var caught: int = player.get("stack_items").size()
	check(caught >= 1, "harpoon fires by itself and the catch goes on the back (%d)" % caught)

	for i in 20:
		player.call("add_catch", player.global_position)
	var items: Array = player.get("stack_items")
	check(items.size() == int(player.get("carry_max")), "stack stops at the carry limit")
	check(bool(player.call("is_full")), "player is full")
	await get_tree().process_frame
	var label: Label3D = player.get("max_label")
	check(label.visible, "MAX label shows when full")
	check(player.call("_find_target") == null, "no shooting when full")
	check(bool(player.call("take_catch")), "can take a catch off the stack")
	check(player.get("stack_items").size() == int(player.get("carry_max")) - 1, "stack got smaller")
	main.queue_free()
	await get_tree().process_frame


func _stand(player: Node3D, zone: Vector3, frames: int) -> void:
	player.position = Vector3(zone.x, Map.height(zone.x, zone.z), zone.z)
	for i in frames:
		await get_tree().process_frame


func test_base() -> void:
	print("base")
	var main := MainScene.instantiate()
	add_child(main)
	await get_tree().process_frame
	var player: Node3D = main.get("player")
	var base: Node3D = main.get("base")
	for i in 5:
		player.call("add_catch", player.global_position)

	await _stand(player, base.get("TABLE_ZONE"), 30)
	check(player.get("stack_items").size() == 0, "catch is dropped at the table")
	check(int(base.get("table_input")) + int(base.get("plates_ready")) == 5, "table got all 5")

	await _stand(player, Vector3(-3.5, 0, 12), 120)
	check(int(base.get("plates_ready")) == 5, "table cut everything into 5 plates")

	await _stand(player, base.get("PLATES_ZONE"), 30)
	check(player.get("stack_items").size() == 5 and player.get("stack_kind") == "plate", "plates picked up")
	check(player.call("_find_target") == null, "no hunting while carrying plates")

	await _stand(player, base.get("COUNTER_ZONE"), 30)
	check(player.get("stack_items").size() == 0, "plates put on the counter")
	check(player.get("stack_kind") == "", "hands are free again")

	await _stand(player, Vector3(0, 0, 12), 90)
	check(int(base.get("cash_pile")) == 25, "customers bought all 5 plates ($%d)" % int(base.get("cash_pile")))

	await _stand(player, base.get("CASH_ZONE"), 10)
	check(int(main.get("cash")) == 25, "cash collected")
	check(int(base.get("cash_pile")) == 0, "cash pile is empty")
	var label: Label = main.get("hud").get("cash_label")
	check(label.text == "25", "cash counter shows 25")

	await _stand(player, Vector3(0, 0, 12), 200)
	check(base.get("customers").size() == int(base.get("QUEUE_SIZE")), "queue refills with new customers")
	main.queue_free()
	await get_tree().process_frame


func test_joystick() -> void:
	print("joystick")
	var j := JoystickScript.new()
	add_child(j)
	var down := InputEventScreenTouch.new()
	down.pressed = true
	down.position = Vector2(300, 700)
	j._input(down)
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(300, 400)
	j._input(drag)
	check(j.direction.distance_to(Vector2(0, -1)) < 0.01, "drag up = move up, capped at full speed")
	var up := InputEventScreenTouch.new()
	up.pressed = false
	j._input(up)
	check(j.direction == Vector2.ZERO, "letting go stops")
	j.queue_free()
