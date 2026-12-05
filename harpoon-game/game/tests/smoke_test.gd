extends Node
## Runs on GitHub before every APK build. Prints "ALL TESTS PASSED" or fails the build.

const Map := preload("res://scripts/map.gd")
const MainScene := preload("res://main.tscn")
const JoystickScript := preload("res://scripts/joystick.gd")
const Upgrades := preload("res://scripts/upgrades.gd")
const TEST_SAVE := "user://test_save.json"

var failures := 0


func _ready() -> void:
	DirAccess.remove_absolute(TEST_SAVE)
	await get_tree().process_frame
	test_map()
	await test_game()
	await test_combat()
	await test_base()
	test_upgrade_math()
	await test_pads_and_save()
	await test_boss()
	await test_helpers()
	await test_lake()
	await test_spawns()
	DirAccess.remove_absolute(TEST_SAVE)
	test_joystick()
	if failures == 0:
		print("ALL TESTS PASSED")
		get_tree().quit(0)
	else:
		print("TESTS FAILED: %d" % failures)
		get_tree().quit(1)


## A fresh game that saves to a test file, never the real save.
func new_main(keep_save := false) -> Node3D:
	if not keep_save:
		DirAccess.remove_absolute(TEST_SAVE)
	var main := MainScene.instantiate()
	main.set("save_path", TEST_SAVE)
	add_child(main)
	return main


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
	var main := new_main()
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
	var main := new_main()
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
	var main := new_main()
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


func test_upgrade_math() -> void:
	print("upgrade math")
	for id: String in Upgrades.ORDER:
		var ok := true
		for lv in Upgrades.max_level(id) - 1:
			ok = ok and Upgrades.price(id, lv + 1) > Upgrades.price(id, lv)
		check(ok, "%s gets more expensive every level" % id)
	check(Upgrades.carry_max(1) > Upgrades.carry_max(0), "bigger back carries more")
	check(Upgrades.fire_cooldown(1) < Upgrades.fire_cooldown(0), "harpoon fires faster")
	check(Upgrades.swim_speed(1) > Upgrades.swim_speed(0), "swims faster")
	check(Upgrades.cut_time(1) < Upgrades.cut_time(0), "knife cuts faster")


func test_pads_and_save() -> void:
	print("pads + save")
	var main := new_main()
	await get_tree().process_frame
	var player: Node3D = main.get("player")
	var pad: Node3D = main.get("pads")["carry"]
	var price0 := Upgrades.price("carry", 0)

	main.set("cash", price0 + 7)
	await _stand(player, pad.position, 45)
	check(int(main.call("level_of", "carry")) == 1, "standing on the pad buys BIGGER BACK")
	check(int(player.get("carry_max")) == Upgrades.carry_max(1), "player carries more now")
	check(int(main.get("cash")) == 7, "price was taken from cash (%d left, price %d)" % [int(main.get("cash")), price0])

	await _stand(player, pad.position, 60)
	check(int(main.get("cash")) == 0, "leftover cash goes into the next level")
	check(int(main.call("paid_of", "carry")) == 7, "partial payment is kept")
	check(int(main.call("level_of", "carry")) == 1, "not enough money: no upgrade")

	await _stand(player, Vector3(-3.5, 0, 14), 5)
	main.set("cash", 33)
	main.call("save_game")
	main.queue_free()
	await get_tree().process_frame

	var again := new_main(true)
	await get_tree().process_frame
	check(int(again.get("cash")) == 33, "cash is loaded from the save")
	check(int(again.call("level_of", "carry")) == 1, "upgrade level is loaded")
	check(int(again.call("paid_of", "carry")) == 7, "partial payment is loaded")
	check(int(again.get("player").get("carry_max")) == Upgrades.carry_max(1), "loaded upgrades are applied")
	var label: Label = again.get("hud").get("cash_label")
	check(label.text == "33", "cash counter shows the loaded cash")
	again.queue_free()
	await get_tree().process_frame


func test_boss() -> void:
	print("boss")
	var main := new_main()
	await get_tree().process_frame
	var player: Node3D = main.get("player")
	check(main.get("boss") == null, "no boss at the start")
	main.set("boss_timer", 0.05)
	await get_tree().process_frame
	await get_tree().process_frame
	var boss: Node3D = main.get("boss")
	check(boss != null and bool(boss.get("is_boss")), "boss appears when the timer runs out")
	check(int(boss.get("hp")) == 30, "boss has 30 health")
	check(boss.get_node_or_null("../") == main, "boss is in the sea")

	# swim next to it, give it 2 health left, and let the harpoon finish it
	_clear_small_animals(boss)
	boss.set("hp", 2)
	boss.set("life", 100.0)
	player.position = Vector3(boss.position.x, Map.SWIM_Y, boss.position.z + 4.0)
	boss.set_process(false)   # hold still for the test
	for i in 120:
		await get_tree().process_frame
	check(main.get("boss") == null, "boss is caught")
	var n: int = player.get("stack_items").size()
	check(n == 10, "boss gives a pile of 10 catches (%d)" % n)

	player.call("take_item")
	for i in 30:
		player.call("add_catch", player.global_position)
	player.set("carry_max", 10)
	main.set("boss_timer", 0.05)
	await get_tree().process_frame
	await get_tree().process_frame
	boss = main.get("boss")
	boss.set("life", 0.05)
	for i in 10:
		await get_tree().process_frame
	check(main.get("boss") == null, "boss swims away when time runs out")
	check(float(main.get("boss_timer")) > 60.0, "next boss comes later")
	main.queue_free()
	await get_tree().process_frame


## Removes all animals except `keep`, so random catches don't disturb a test.
func _clear_small_animals(keep: Node3D) -> void:
	for n in get_tree().get_nodes_in_group("octopus"):
		if n != keep:
			n.remove_from_group("octopus")
			n.queue_free()


func _buy(main: Node3D, id: String) -> void:
	main.set("cash", Upgrades.price(id, 0))
	main.call("pay_into", id, Upgrades.price(id, 0))


func test_helpers() -> void:
	print("helpers")
	var main := new_main()
	await get_tree().process_frame
	var player: Node3D = main.get("player")
	var base: Node3D = main.get("base")
	check(base.get("conveyor") == null and base.get("turret") == null, "no helpers before buying")
	check(main.get("pads").size() == 8, "8 pads (4 upgrades + 3 helpers + lake)")

	_buy(main, "conveyor")
	check(base.get("conveyor") != null, "conveyor is built after buying")
	base.set("plates_ready", 3)
	await _stand(player, Vector3(-3.5, 0, 16), 150)
	check(int(base.get("plates_ready")) == 0, "conveyor moved all plates")
	var sold := int(base.get("cash_pile")) + int(base.get("counter_plates")) * 5
	check(sold == 15, "plates reached the counter and were sold ($%d)" % sold)
	main.queue_free()
	await get_tree().process_frame

	main = new_main()
	await get_tree().process_frame
	player = main.get("player")
	base = main.get("base")
	_buy(main, "turret")
	var turret: Node3D = base.get("turret")
	check(turret != null, "turret is built after buying")
	var o: Node3D = main.call("spawn_octopus", turret.position + Vector3(0, 0, -6.5))
	o.set_process(false)
	await _stand(player, Vector3(-3.5, 0, 16), 150)
	check(int(base.get("table_input")) + int(base.get("plates_ready")) >= 1, "turret catch went to the table")
	check(player.get("stack_items").size() == 0, "player didn't catch it")

	turret.set_process(false)   # so only the helper moves plates now
	_buy(main, "helper")
	var helper: Node3D = base.get("helper")
	check(helper != null, "helper is hired after buying")
	base.set("table_input", 0)
	base.set("plates_ready", 4)
	base.set("cash_pile", 0)
	await _stand(player, Vector3(-3.5, 0, 16), 300)
	check(int(base.get("plates_ready")) == 0, "helper carried the plates away")
	check(int(base.get("cash_pile")) >= 20, "and they were sold ($%d)" % int(base.get("cash_pile")))

	main.call("save_game")
	main.queue_free()
	await get_tree().process_frame
	var again := new_main(true)
	await get_tree().process_frame
	var b2: Node3D = again.get("base")
	check(b2.get("turret") != null and b2.get("helper") != null, "bought helpers come back after loading")
	again.queue_free()
	await get_tree().process_frame


func _crocs() -> Array:
	var out := []
	for n in get_tree().get_nodes_in_group("octopus"):
		if n.get("species") == "croc":
			out.append(n)
	return out


func test_lake() -> void:
	print("lake")
	var c := Map.LAKE_CENTER
	check(Map.is_water(c.x, c.y), "the lake is water")
	check(not Map.is_water(c.x - Map.LAKE_RADIUS - 3.0, c.y), "around the lake is land")
	check(Map.is_water(0, -20) and not Map.in_lake(0, -20), "the sea is not the lake")

	var main := new_main()
	await get_tree().process_frame
	var player: Node3D = main.get("player")
	check(main.get_node_or_null("LakeFence") != null, "lake is fenced at the start")
	check(_crocs().is_empty(), "no crocodiles before buying")

	# walk east into the fence for 4 seconds
	player.position = Vector3(c.x - 14.0, Map.height(c.x - 14.0, c.y), c.y)
	for i in 120:
		player.call("move_step", Vector2(1, 0), 1.0 / 30.0)
	check(not Map.behind_lake_fence(player.position.x, player.position.z), "fence stops the player")

	_buy(main, "lake")
	await get_tree().process_frame
	check(not bool(player.get("lake_locked")), "lake is open after buying")
	check(_crocs().size() == 9, "9 crocodiles in the lake")
	var all_in_lake := true
	for croc in _crocs():
		all_in_lake = all_in_lake and Map.in_lake(croc.position.x, croc.position.z)
	check(all_in_lake, "crocodiles are inside the lake")
	for i in 45:
		player.call("move_step", Vector2(1, 0), 1.0 / 30.0)
	check(bool(player.get("swimming")) and Map.in_lake(player.position.x, player.position.z), "player can swim in the lake")

	# catch one crocodile: it's worth 3 plates at the table
	var croc: Node3D = _crocs()[0]
	_clear_small_animals(croc)
	croc.set_process(false)
	croc.set("hp", 1)
	player.position = Vector3(croc.position.x + 3.0, Map.SWIM_Y, croc.position.z)
	for i in 60:
		await get_tree().process_frame
	check(player.get("stack_items").size() == 1, "crocodile is caught")
	var base: Node3D = main.get("base")
	await _stand(player, base.get("TABLE_ZONE"), 20)
	check(int(base.get("table_input")) + int(base.get("plates_ready")) == 3, "one crocodile = 3 plates")

	main.call("save_game")
	main.queue_free()
	await get_tree().process_frame
	var again := new_main(true)
	await get_tree().process_frame
	check(bool(again.get("lake_open")) and _crocs().size() == 9, "lake stays open after loading")
	again.queue_free()
	await get_tree().process_frame


func test_spawns() -> void:
	print("spawns")
	var main := new_main()
	await get_tree().process_frame
	var octos := get_tree().get_nodes_in_group("octopus")
	check(octos.size() == 28, "28 octopuses in the sea (%d)" % octos.size())
	var near := true
	for o: Node3D in octos:
		near = near and o.position.z > -26.0 and absf(o.position.x) < 26.0
	check(near, "all octopuses start close to the beach")
	var o: Node3D = octos[0]
	o.call("hit", 99)
	for i in 70:   # a bit more than the 1.5 s respawn time
		await get_tree().process_frame
	check(get_tree().get_nodes_in_group("octopus").size() == 28, "a caught octopus is replaced quickly")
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
