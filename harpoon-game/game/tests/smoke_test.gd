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
