extends Node
## Runs on GitHub before every APK build. Prints "ALL TESTS PASSED" or fails the build.

const GameServer := preload("res://server/game_server.gd")
const Rules := preload("res://shared/rules.gd")
const Tiles := preload("res://shared/tiles.gd")
const WorldGen := preload("res://shared/world_gen.gd")
const TileArt := preload("res://client/world/tile_art.gd")
const PlayerPhysics := preload("res://shared/player_physics.gd")

var failures := 0
var clock := [1000000.0]


func _ready() -> void:
	await get_tree().process_frame
	test_rules()
	test_world_gen()
	test_physics()
	test_server()
	await test_ui()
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


func test_rules() -> void:
	print("Rules")
	check(Rules.validate_world_name("ABC") == "", "valid world name")
	check(Rules.validate_world_name("AB") == "name_too_short", "world name too short")
	check(Rules.validate_world_name("A".repeat(25)) == "name_too_long", "world name too long")
	check(Rules.validate_world_name("MY WORLD") == "name_bad_chars", "world name with space")
	check(Rules.validate_world_name("WWWSHOP") == "name_blocked", "blocked world name")
	check(Rules.validate_player_name("Yoshua_1") == "", "valid player name")
	check(Rules.validate_player_name("SuperAdmin") == "name_blocked", "impersonation blocked")
	check(Rules.normalize_world_name("  home1 ") == "HOME1", "world name upper-cased")


func count_tile(arr: PackedByteArray, id: int) -> int:
	var n := 0
	for b in arr:
		if b == id:
			n += 1
	return n


func test_world_gen() -> void:
	print("World generation")
	var a := WorldGen.generate(12345)
	var b := WorldGen.generate(12345)
	var c := WorldGen.generate(999)
	var fg: PackedByteArray = a["fg"]
	var W := WorldGen.W
	check(fg.size() == 100 * 100, "world is 100x100")
	check(fg == b["fg"] and a["spawn"] == b["spawn"], "same seed = same world")
	check(fg != c["fg"], "different seed = different world")
	var bottom_ok := true
	for x in W:
		if fg[(WorldGen.H - 1) * W + x] != Tiles.BEDROCK:
			bottom_ok = false
	check(bottom_ok, "bottom row is bedrock")
	check(count_tile(fg, Tiles.SPAWN_DOOR) == 1, "exactly one spawn door")
	var sp: Vector2i = a["spawn"]
	check(fg[sp.y * W + sp.x] == Tiles.SPAWN_DOOR, "spawn position is the door")
	check(fg[(sp.y + 1) * W + sp.x] == Tiles.GRASS, "door stands on grass")
	check(fg[(sp.y - 1) * W + sp.x] == Tiles.AIR, "air above door")
	var cave_air := 0
	for i in range((WorldGen.SURFACE + 5) * W, (WorldGen.H - 4) * W):
		if fg[i] == Tiles.AIR:
			cave_air += 1
	check(cave_air > 50, "caves exist (%d air tiles underground)" % cave_air)
	check(count_tile(fg, Tiles.GLOW_ORE) > 5, "ores exist")
	check(count_tile(fg.slice(0, WorldGen.SURFACE * W), Tiles.AIR) == WorldGen.SURFACE * W - 1, "sky is empty except the door")
	var round_trip := WorldGen.decode(JSON.parse_string(JSON.stringify(WorldGen.encode(a))))
	check(not round_trip.is_empty() and round_trip["fg"] == fg and round_trip["bg"] == a["bg"] and round_trip["spawn"] == sp, "encode/decode round trip")
	check(WorldGen.decode({"w": 100}).is_empty(), "damaged data rejected")
	var ts := TileArt.tileset()
	check(ts != null and ts.get_source_count() == 1, "tile art builds")


## Small 10x10 test map: floor on row 8, a wall at x=6 (rows 5-7), platform at (2,5).
func test_map() -> PackedByteArray:
	var fg := PackedByteArray()
	fg.resize(100)
	for x in 10:
		fg[8 * 10 + x] = Tiles.DIRT
		fg[9 * 10 + x] = Tiles.BEDROCK
	for y in range(5, 8):
		fg[y * 10 + 6] = Tiles.ROCK
	fg[5 * 10 + 2] = Tiles.PLATFORM
	return fg


func simulate(fg: PackedByteArray, pos: Vector2, input_x: float, jump: bool, frames: int) -> Dictionary:
	var vel := Vector2.ZERO
	var grounded := false
	var top := pos.y
	for i in frames:
		var r := PlayerPhysics.step(fg, 10, 10, pos, vel, input_x, jump, grounded, 1.0 / 60.0)
		pos = r["pos"]
		vel = r["vel"]
		grounded = r["on_floor"]
		top = minf(top, pos.y)
	return {"pos": pos, "on_floor": grounded, "top": top}


func test_physics() -> void:
	print("Player physics")
	var fg := test_map()
	var start := Vector2(1 * 32 + 5, 1 * 32)
	var r := simulate(fg, start, 0.0, false, 120)
	var floor_y := 8 * 32 - PlayerPhysics.BOX.y
	check(r["on_floor"] and absf(r["pos"].y - floor_y) < 1.0, "falls and lands on the floor")
	check(not PlayerPhysics.box_hits_solid(fg, 10, 10, r["pos"]), "never inside a block")
	var stand: Vector2 = r["pos"]
	r = simulate(fg, stand, 1.0, false, 120)
	check(r["pos"].x + PlayerPhysics.BOX.x <= 6 * 32 + 0.5, "wall stops walking")
	r = simulate(fg, stand, 0.0, true, 30)
	var rise: float = (stand.y - r["top"]) / 32.0
	check(rise > 2.9 and rise < 3.5, "jump height ~3 tiles (%.2f)" % rise)
	r = simulate(fg, Vector2(2 * 32 + 5, 1 * 32), 0.0, false, 90)
	check(r["on_floor"] and absf(r["pos"].y - (5 * 32 - PlayerPhysics.BOX.y)) < 1.0, "lands on platform from above")
	r = simulate(fg, stand + Vector2(32, 0), 0.0, true, 25)
	check(r["top"] < 5 * 32 - PlayerPhysics.BOX.y, "can jump up through a platform")
	r = simulate(fg, stand, -1.0, false, 120)
	check(r["pos"].x >= -0.5, "world edge stops the player")
	var a := Vector2(5 * 32 - 30, floor_y)
	check(not PlayerPhysics.path_clear(fg, 10, 10, a, a + Vector2(64, 0)), "path through wall is blocked")
	check(PlayerPhysics.path_clear(fg, 10, 10, a, a + Vector2(-20, -30)), "free path is clear")


func fresh_server() -> GameServer:
	var dir := "user://test_server_%d" % randi()
	return GameServer.new(dir, func() -> float: return clock[0])


func tick(seconds: float = 1.1) -> void:
	clock[0] += seconds


func test_server() -> void:
	print("Server")
	var sv := fresh_server()
	check(sv.handle("", {"type": "lobby"}).get("error") == "not_logged_in", "lobby needs login")
	check(sv.handle("", "junk").get("error") == "bad_request", "junk request rejected")
	check(sv.handle("", {"type": "login_dev", "name": "x", "device_id": "D1"}).get("error") == "name_too_short", "bad name rejected")

	var r := sv.handle("", {"type": "login_dev", "name": "Alice", "device_id": "D1"})
	check(r.get("ok", false), "login works")
	var t := str(r.get("token", ""))

	# Max 3 accounts per device
	check(sv.handle("", {"type": "login_dev", "name": "Bob", "device_id": "D1"}).get("ok", false), "2nd account on device")
	check(sv.handle("", {"type": "login_dev", "name": "Carl", "device_id": "D1"}).get("ok", false), "3rd account on device")
	check(sv.handle("", {"type": "login_dev", "name": "Dave", "device_id": "D1"}).get("error") == "device_limit", "4th account on device blocked")
	check(sv.handle("", {"type": "login_dev", "name": "Dave", "device_id": "D2"}).get("ok", false), "other device still works")
	# Existing account logging in again on its own device is fine
	r = sv.handle("", {"type": "login_dev", "name": "alice", "device_id": "D1"})
	check(r.get("ok", false) and r["account"]["name"] == "Alice", "re-login same account (case-insensitive)")
	check(sv.handle(t, {"type": "lobby"}).get("error") == "not_logged_in", "old session kicked on new login")
	t = str(r["token"])

	tick()
	check(sv.handle(t, {"type": "enter_world", "name": "a b"}).get("error") == "name_bad_chars", "bad world name rejected")
	r = sv.handle(t, {"type": "enter_world", "name": "home"})
	check(r.get("ok", false) and r["world"]["name"] == "HOME" and r["world"]["created"] == true, "new world created")
	var home_tiles := WorldGen.decode(r["world"]["tiles"])
	check(not home_tiles.is_empty(), "world tiles sent on enter")
	r = sv.handle(t, {"type": "enter_world", "name": "HOME"})
	check(r.get("ok", false) and r["world"]["created"] == false, "existing world entered")
	check(WorldGen.decode(r["world"]["tiles"])["fg"] == home_tiles["fg"], "same world tiles on re-enter")

	# 5 new worlds per day
	for i in 4:
		tick()
		sv.handle(t, {"type": "enter_world", "name": "WORLD%d" % i})
	tick()
	check(sv.handle(t, {"type": "enter_world", "name": "SIXTH"}).get("error") == "world_limit", "6th new world today blocked")
	tick()
	check(sv.handle(t, {"type": "enter_world", "name": "HOME"}).get("ok", false), "existing world still enterable")
	tick(86400.0)
	check(sv.handle(t, {"type": "enter_world", "name": "SIXTH"}).get("ok", false), "new day resets world limit")

	tick()
	var lobby := sv.handle(t, {"type": "lobby"})
	check(lobby.get("ok", false), "lobby works")
	check(lobby["recent"].size() == 6 and lobby["recent"][0]["name"] == "SIXTH", "recent worlds newest first")
	check(lobby["top"][0]["name"] == "SIXTH" and lobby["top"][0]["players"] == 1, "top worlds shows player count")
	check(lobby["mine"].is_empty(), "no owned worlds before World Lock")

	# Movement checks (anti-cheat layer 1)
	tick()
	var spawn_pos := PlayerPhysics.spawn_pos(home_tiles["spawn"])
	r = sv.handle(t, {"type": "enter_world", "name": "HOME"})
	tick(0.1)
	r = sv.handle(t, {"type": "move", "x": spawn_pos.x + 15, "y": spawn_pos.y})
	check(r.get("ok", false), "normal walk accepted")
	tick(0.1)
	r = sv.handle(t, {"type": "move", "x": spawn_pos.x + 500, "y": spawn_pos.y})
	check(r.get("error") == "bad_move" and absf(float(r["x"]) - (spawn_pos.x + 15)) < 0.1, "teleport rejected, snapped back")
	tick(0.1)
	r = sv.handle(t, {"type": "move", "x": spawn_pos.x + 15, "y": spawn_pos.y + 40})
	check(r.get("error") == "bad_move", "moving into the ground rejected")
	tick(5.0)
	r = sv.handle(t, {"type": "move", "x": spawn_pos.x + 15 + 150, "y": spawn_pos.y})
	check(r.get("error") == "bad_move", "big jump after standing still rejected")
	r = sv.handle(t, {"type": "move", "x": "abc", "y": null})
	check(r.get("error") == "bad_move", "junk move rejected")
	tick()
	var too_fast := 0
	for i in 20:
		if sv.handle(t, {"type": "move", "x": spawn_pos.x + 15, "y": spawn_pos.y}).get("error") == "too_fast":
			too_fast += 1
	check(too_fast == 5, "move spam limited")

	# Rate limit (anti-bot layer 1)
	tick()
	var blocked := 0
	for i in 20:
		if sv.handle(t, {"type": "lobby"}).get("error") == "too_fast":
			blocked += 1
	check(blocked == 20 - Rules.MAX_REQUESTS_PER_SEC, "too-fast requests blocked")

	# Saved to disk and loaded again
	var sv2 := GameServer.new(sv._dir, func() -> float: return clock[0])
	r = sv2.handle("", {"type": "login_dev", "name": "Alice", "device_id": "D1"})
	tick()
	lobby = sv2.handle(str(r["token"]), {"type": "lobby"})
	check(lobby.get("ok", false) and lobby["recent"].size() == 6, "data survives restart")
	tick()
	var t2 := str(sv2.handle("", {"type": "login_dev", "name": "Alice", "device_id": "D1"})["token"])
	tick()
	r = sv2.handle(t2, {"type": "enter_world", "name": "HOME"})
	check(r.get("ok", false) and WorldGen.decode(r["world"]["tiles"])["fg"] == home_tiles["fg"], "world tiles survive restart")
	check(sv2.handle("", {"type": "login_dev", "name": "Eve", "device_id": "D1"}).get("error") == "device_limit", "device limit survives restart")

	sv.allow_dev_login = false
	check(sv.handle("", {"type": "login_dev", "name": "Zed", "device_id": "D9"}).get("error") == "dev_login_disabled", "dev login can be turned off")


func test_ui() -> void:
	print("UI")
	var main: Node = load("res://client/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var login: Node = main.current
	check(login != null and login.name == "LoginScreen", "login screen shown")
	login.name_edit.text = "UiTester"
	login.play_button.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var lobby: Node = main.current
	check(lobby.name == "LobbyScreen", "lobby shown after login")
	lobby.world_edit.text = "UITEST"
	lobby.enter_button.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.current.name == "WorldScreen", "world screen shown after Enter World")
	var view = main.current.world_view
	check(view != null and view.fg_layer != null and view.fg_layer.get_used_cells().size() > 4000, "world tiles drawn")
	check(view.player != null, "player exists")
	for i in 40:
		await get_tree().physics_frame
	check(view.on_floor, "player stands on the ground at spawn")
	var start_x: float = view.player_pos.x
	Input.action_press("move_right")
	for i in 30:
		await get_tree().physics_frame
	Input.action_release("move_right")
	check(view.player_pos.x > start_x + 20 or view.player_pos.x >= view.world_size_px.x - 40, "walking right moves the player")
	Input.action_press("jump")
	for i in 10:
		await get_tree().physics_frame
	Input.action_release("jump")
	check(not view.on_floor, "jump leaves the ground")
	for i in 90:
		await get_tree().physics_frame
	check(view.on_floor, "lands again after jump")
	await get_tree().create_timer(0.3).timeout
	check(main.current.rejected_moves == 0, "server accepted all real moves")
	check(not view.zoom_steps.is_empty(), "zoom steps exist (%s)" % str(view.zoom_steps))
	for i in 10:
		view.zoom_by(0.5)
	check(view.zoom_index == 0 and view.tiles_across() <= view.MAX_TILES_ACROSS + 0.01, "can't zoom out too far (%.1f tiles)" % view.tiles_across())
	for i in 10:
		view.zoom_by(2.0)
	check(view.zoom_index == view.zoom_steps.size() - 1 and view.tiles_across() >= view.MIN_TILES_ACROSS - 0.01, "can't zoom in too far (%.1f tiles)" % view.tiles_across())
	var cam_target: Vector2 = view.player_pos + PlayerPhysics.BOX / 2.0
	check(view.camera.position.distance_to(cam_target) < 1.0, "camera follows the player")
	check(not view.camera.position_smoothing_enabled, "no camera smoothing (sharp pixels)")
	await get_tree().create_timer(1.2).timeout
	main.current.exit_requested.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.current.name == "LobbyScreen", "back to lobby after Exit")
	check(get_viewport().canvas_transform == Transform2D.IDENTITY, "lobby not moved by world camera")
	check(main.current.recent_list.get_child_count() >= 1, "recent list filled")
