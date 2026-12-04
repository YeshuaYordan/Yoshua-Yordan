extends Node
## Runs on GitHub before every APK build. Prints "ALL TESTS PASSED" or fails the build.

const GameServer := preload("res://server/game_server.gd")
const Rules := preload("res://shared/rules.gd")
const Tiles := preload("res://shared/tiles.gd")
const WorldGen := preload("res://shared/world_gen.gd")
const TileArt := preload("res://client/world/tile_art.gd")
const PlayerPhysics := preload("res://shared/player_physics.gd")
const Items := preload("res://shared/items.gd")
const DeviceGuard := preload("res://client/device_guard.gd")

var failures := 0
var clock := [1000000.0]


func _ready() -> void:
	await get_tree().process_frame
	test_rules()
	test_world_gen()
	test_physics()
	test_server()
	test_gameplay()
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


func events_of(sv: GameServer, token: String) -> Array:
	var kinds := []
	for ev in sv.take_events(token):
		kinds.append(ev["e"])
	return kinds


func act(sv: GameServer, token: String, kind: String, x: int, y: int, item: int = 0) -> Dictionary:
	tick(0.2)
	return sv.handle(token, {"type": kind, "x": x, "y": y, "item": item})


func chat(sv: GameServer, token: String, text: String) -> Dictionary:
	tick(2.0)
	return sv.handle(token, {"type": "chat", "text": text})


func test_gameplay() -> void:
	print("Gameplay (server)")
	var sv := fresh_server()
	sv.rng.seed = 42
	var ta := str(sv.handle("", {"type": "login_dev", "name": "Ann", "device_id": "PA"})["token"])
	var tb := str(sv.handle("", {"type": "login_dev", "name": "Ben", "device_id": "PB"})["token"])
	var a_id: String = sv._sessions[ta]["account_id"]
	var b_id: String = sv._sessions[tb]["account_id"]
	var ann: Dictionary = sv._accounts[a_id]
	check(sv._inv_count(ann, Tiles.WORLD_LOCK) == 1 and sv._inv_count(ann, Tiles.WOOD_PLANK) == 30, "starter items given")
	tick()
	sv.handle(ta, {"type": "enter_world", "name": "PLAY"})
	tick()
	var r := sv.handle(tb, {"type": "enter_world", "name": "PLAY"})
	check(r["world"]["players"].size() == 1, "sees the other player on enter")
	check(events_of(sv, ta).has("player_enter"), "other player told about new player")
	var sx: int = sv._tiles_for("PLAY")["spawn"].x

	# Breaking
	r = act(sv, ta, "punch", sx + 1, 50)
	check(r.get("hit") == 1 and r.get("max") == 3, "first punch damages grass")
	check(events_of(sv, tb).has("hit"), "others see the hit")
	act(sv, ta, "punch", sx + 1, 50)
	r = act(sv, ta, "punch", sx + 1, 50)
	check(r.get("broken", false) and int(r["drops"].get(str(Tiles.DIRT), 0)) == 1, "3rd punch breaks grass, gives dirt")
	check(sv._tiles_for("PLAY")["fg"][50 * 100 + sx + 1] == Tiles.AIR, "tile is now air")
	check(events_of(sv, tb).has("tile"), "others see the broken tile")
	check(events_of(sv, ta).has("you"), "inventory update sent")
	check(act(sv, ta, "punch", sx + 10, 50).get("error") == "too_far", "can't reach far tiles")
	check(act(sv, ta, "punch", sx, 49).get("error") == "unbreakable", "spawn door can't be broken")
	check(act(sv, ta, "punch", -1, 50).get("error") == "out_of_world", "outside world rejected")

	# Placing
	r = act(sv, ta, "place", sx + 1, 50, Tiles.WOOD_PLANK)
	check(r.get("ok", false) and sv._inv_count(ann, Tiles.WOOD_PLANK) == 29, "place plank uses 1 plank")
	check(act(sv, ta, "place", sx + 1, 50, Tiles.WOOD_PLANK).get("error") == "occupied", "can't place on a block")
	check(act(sv, ta, "place", sx + 1, 49, Tiles.BEDROCK).get("error") == "no_item", "can't place items you don't have")
	r = act(sv, ta, "place", sx - 1, 49, Tiles.WALLPAPER)
	check(r.get("ok", false) and sv._tiles_for("PLAY")["bg"][49 * 100 + sx - 1] == Tiles.WALLPAPER, "wallpaper goes in background")
	tick(0.1)
	sv.handle(tb, {"type": "move", "x": sv._sessions[tb]["pos"].x - 15, "y": sv._sessions[tb]["pos"].y})
	tick(0.1)
	sv.handle(tb, {"type": "move", "x": sv._sessions[tb]["pos"].x - 15, "y": sv._sessions[tb]["pos"].y})
	check(act(sv, ta, "place", sx - 1, 49, Tiles.BRICK).get("error") == "player_in_the_way", "can't place a block on a player")
	tick()
	var fast := 0
	for i in 8:
		if sv.handle(ta, {"type": "punch", "x": sx + 20, "y": 50}).get("error") == "too_fast":
			fast += 1
	check(fast == 8 - Rules.MAX_ACTIONS_PER_SEC, "punch spam limited")
	tick(5.0)

	# World Lock
	r = act(sv, ta, "place", sx + 2, 49, Tiles.WORLD_LOCK)
	check(r.get("ok", false) and sv._worlds["PLAY"]["owner_id"] == a_id, "World Lock makes you the owner")
	check(act(sv, tb, "punch", sx - 2, 50).get("error") == "no_permission", "others can't break in locked world")
	check(act(sv, tb, "place", sx - 2, 48, Tiles.WOOD_PLANK).get("error") == "no_permission", "others can't build in locked world")
	check(act(sv, tb, "punch", sx + 2, 49).get("error") == "no_permission", "others can't break the lock")
	tick()
	var lob := sv.handle(ta, {"type": "lobby"})
	check(lob["mine"].size() == 1 and lob["mine"][0]["name"] == "PLAY", "locked world in My Worlds")
	tick()
	check(sv.handle(ta, {"type": "lock_add_friend", "name": "ben"}).get("ok", false), "add friend")
	check(act(sv, tb, "punch", sx - 2, 50).get("ok", false), "friend can build")
	tick()
	sv.handle(ta, {"type": "lock_remove_friend", "id": b_id})
	check(act(sv, tb, "punch", sx - 2, 50).get("error") == "no_permission", "removed friend can't build")
	tick()
	sv.handle(ta, {"type": "lock_set_public", "public": true})
	check(act(sv, tb, "punch", sx - 2, 50).get("ok", false), "public build lets anyone build")
	tick()
	sv.handle(ta, {"type": "lock_set_public", "public": false})
	tick()
	check(sv.handle(tb, {"type": "lock_add_friend", "name": "Ben"}).get("error") == "not_owner", "only owner changes lock")
	for i in 8:
		r = act(sv, ta, "punch", sx + 2, 49)
	check(r.get("broken", false) and sv._worlds["PLAY"]["owner_id"] == "" and sv._inv_count(ann, Tiles.WORLD_LOCK) == 1, "owner breaks lock, gets it back")
	act(sv, ta, "place", sx + 2, 49, Tiles.WORLD_LOCK)

	# Moderation
	tick()
	check(sv.handle(tb, {"type": "world_kick", "id": a_id}).get("error") == "not_owner", "only owner can kick")
	tick()
	sv.handle(ta, {"type": "world_mute", "id": b_id})
	check(chat(sv, tb, "hi").get("error") == "muted_here", "muted player can't chat here")
	sv.take_events(tb)
	tick()
	check(sv.handle(ta, {"type": "world_kick", "id": b_id}).get("ok", false), "owner kicks player")
	check(events_of(sv, tb).has("kicked") and sv._sessions[tb]["world"] == "", "kicked player is removed")
	tick()
	check(sv.handle(tb, {"type": "enter_world", "name": "PLAY"}).get("error") == "banned_from_world", "kicked player waits before coming back")
	tick(61.0)
	check(sv.handle(tb, {"type": "enter_world", "name": "PLAY"}).get("ok", false), "can come back after a minute")
	tick()
	sv.handle(ta, {"type": "world_ban", "id": b_id, "seconds": -1})
	tick(100000.0)
	check(sv.handle(tb, {"type": "enter_world", "name": "PLAY"}).get("error") == "banned_from_world", "forever ban lasts")
	tick()
	sv.handle(ta, {"type": "world_unban", "id": b_id})
	tick()
	check(sv.handle(tb, {"type": "enter_world", "name": "PLAY"}).get("ok", false), "unban works")
	sv.take_events(tb)

	# Chat
	check(chat(sv, ta, "hello everyone").get("ok", false), "chat works")
	check(events_of(sv, tb).has("chat"), "others receive chat")
	check(chat(sv, ta, "visit www.example.com").get("error") == "no_links", "links blocked")
	check(chat(sv, ta, "join abc dot com now").get("error") == "no_links", "sneaky links blocked")
	sv.take_events(tb)
	chat(sv, ta, "you anjing")
	var masked := ""
	for ev in sv.take_events(tb):
		if ev["e"] == "chat":
			masked = ev["text"]
	check(masked == "you ******", "bad words masked (%s)" % masked)
	chat(sv, ta, "same")
	chat(sv, ta, "same")
	check(chat(sv, ta, "same").get("error") == "duplicate", "repeated message blocked")
	tick(10.0)
	sv.handle(ta, {"type": "chat", "text": "a1"})
	sv.handle(ta, {"type": "chat", "text": "a2"})
	sv.handle(ta, {"type": "chat", "text": "a3"})
	check(sv.handle(ta, {"type": "chat", "text": "a4"}).get("error") == "spam_muted", "chat spam gets muted")
	check(chat(sv, ta, "still here?").get("error") == "muted", "muted for a while")
	tick(60.0)
	check(chat(sv, ta, "back").get("ok", false), "mute ends")

	# Reports
	var reporters := []
	for n in ["Rex", "Sam", "Tom"]:
		var tr := str(sv.handle("", {"type": "login_dev", "name": n, "device_id": "R" + n})["token"])
		reporters.append(tr)
	tick()
	sv.handle(reporters[0], {"type": "report", "id": b_id, "reason": "spam"})
	tick()
	check(sv.handle(reporters[0], {"type": "report", "id": b_id}).get("error") == "already_reported", "can't report twice")
	tick()
	sv.handle(reporters[1], {"type": "report", "id": b_id})
	sv.handle(reporters[2], {"type": "report", "id": b_id})
	check(float(sv._accounts[b_id]["muted_until"]) < sv._now(), "reports from new accounts don't auto-mute")
	for i in 3:
		var tr := str(sv.handle("", {"type": "login_dev", "name": "Vet%d" % i, "device_id": "V%d" % i})["token"])
		var vacc: Dictionary = sv._accounts[sv._sessions[tr]["account_id"]]
		vacc["playtime"] = 4 * 3600.0
		vacc["xp"] = 500
		tick()
		sv.handle(tr, {"type": "report", "id": b_id})
	check(float(sv._accounts[b_id]["muted_until"]) > sv._now(), "3 trusted reports auto-mute")

	# Farming
	sv._inv_add(ann, Items.seed_of(Tiles.DIRT), 5)
	tick(5.0)
	check(act(sv, ta, "place", sx + 1, 46, Items.seed_of(Tiles.DIRT)).get("error") == "needs_ground", "seed needs ground")
	r = act(sv, ta, "place", sx + 1, 49, Items.seed_of(Tiles.DIRT))
	check(r.get("ok", false) and sv._tiles_for("PLAY")["fg"][49 * 100 + sx + 1] == Tiles.TREE, "seed planted")
	r = act(sv, ta, "punch", sx + 1, 49)
	check(r.get("broken", false) and r["drops"].is_empty(), "young tree gives nothing")
	act(sv, ta, "place", sx + 1, 49, Items.seed_of(Tiles.DIRT))
	tick(31.0)
	var dirt_before := sv._inv_count(ann, Tiles.DIRT)
	r = act(sv, ta, "punch", sx + 1, 49)
	check(r.get("broken", false) and sv._inv_count(ann, Tiles.DIRT) > dirt_before, "grown tree gives blocks")
	ann["break_day"] = Time.get_date_string_from_unix_time(int(sv._now()))
	ann["breaks_today"] = 5000
	check(is_equal_approx(sv._reward_factor(ann), 0.1), "daily cap shrinks rewards")

	# Saving
	sv.save_all()
	var sv2 := GameServer.new(sv._dir, func() -> float: return clock[0])
	check(sv2._worlds["PLAY"]["owner_id"] == a_id, "owner saved")
	check(sv2._tiles_for("PLAY")["fg"][50 * 100 + sx + 1] == Tiles.WOOD_PLANK, "placed blocks saved")
	check(sv2._accounts[a_id]["inventory"].get(str(Tiles.WOOD_PLANK)) == 29, "inventory saved")

	# Test bots (100 players)
	tick()
	r = sv.handle(ta, {"type": "dev_spawn_bots", "count": 98})
	check(r.get("spawned") == 98, "98 test bots spawned")
	tick()
	check(sv.handle(tb, {"type": "lobby"})["top"][0]["players"] == 100, "world shows 100 players")
	sv.take_events(ta)
	for i in 30:
		tick(0.1)
		sv.update()
	var bad := 0
	for t in sv._sessions:
		if sv._sessions[t].get("bot", false):
			bad += int(sv._sessions[t]["bad_moves"])
	check(bad == 0, "bot moves all pass the server checks (%d bad)" % bad)
	check(events_of(sv, ta).has("player_move"), "players see bots moving")
	tick()
	check(sv.handle(tb, {"type": "dev_clear_bots"}).get("ok", false), "bots removed")
	sv.allow_dev_login = false
	tick()
	check(sv.handle(ta, {"type": "dev_spawn_bots", "count": 5}).get("error") == "dev_only", "bots are test-only")

	# Device checks
	tick()
	check(sv.handle(tb, {"type": "device_report", "flags": {"hook": true}}).get("error") == "cheat_tool", "cheat tool ends session")
	check(not sv._sessions.has(tb), "cheater logged out")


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
	await test_ui_world(main.current)
	await get_tree().create_timer(1.2).timeout
	main.current.exit_requested.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.current.name == "LobbyScreen", "back to lobby after Exit")
	check(get_viewport().canvas_transform == Transform2D.IDENTITY, "lobby not moved by world camera")
	check(main.current.recent_list.get_child_count() >= 1, "recent list filled")

	# Leaving because of a hooking tool ends the session and shows the login screen.
	main.current.world_edit.text = "UITEST"
	main.current.enter_button.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.current.name == "WorldScreen", "can enter the world again")
	main.current.apply_guard_result({"hook": true})
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.current.name == "LoginScreen", "hooking tool found -> back to login")
	check(main.current.error_label.text.contains("cheating"), "login explains why")
	check(Net.token == "", "logged out after hooking tool")
	main.queue_free()


func screen_of(t: Vector2i) -> Vector2:
	return get_viewport().canvas_transform * ((Vector2(t) + Vector2(0.5, 0.5)) * TileArt.S)


func find_air(view) -> Vector2i:
	var c := Vector2i(((view.player_pos + PlayerPhysics.BOX / 2.0) / TileArt.S).floor())
	for dy in [0, -1, 1, -2]:
		for dx in [2, -2, 3, -3]:
			var t: Vector2i = c + Vector2i(dx, dy)
			if view.fg_at(t) == Tiles.AIR and view.in_reach(t) and view.trees.get(t.y * view._w + t.x) == null:
				return t
	return Vector2i(-1, -1)


func punch_until_gone(ws, t: Vector2i) -> void:
	ws.select_item(0)
	for i in 14:
		if ws.world_view.fg_at(t) == Tiles.AIR:
			return
		ws._hold_first = true
		ws.act_at(screen_of(t))
		await get_tree().create_timer(0.22).timeout


func test_ui_world(ws) -> void:
	print("UI: building, bag, chat, lock, players, cheat checks")
	var view = ws.world_view
	for i in 30:
		await get_tree().physics_frame
	check(ws.hotbar.get_child_count() >= 2, "hotbar shows fist + items + bag")
	check(ws.item_count(Tiles.WOOD_PLANK) == 30, "starter planks in inventory")

	# Place a plank, then break it again.
	var t := find_air(view)
	check(t.x >= 0, "found an empty tile in reach")
	ws.select_item(Tiles.WOOD_PLANK)
	await get_tree().physics_frame
	check(view.marks.has(t), "white placement marks show where the plank can go (%d marks)" % view.marks.size())
	var feet := Vector2i(((view.player_pos + PlayerPhysics.BOX / 2.0) / TileArt.S).floor())
	check(not view.marks.has(feet), "no mark on the tile you stand in")
	var far_mark := false
	for m in view.marks:
		if not view.in_reach(m) or view.fg_at(m) != Tiles.AIR:
			far_mark = true
	check(not far_mark, "marks only on empty tiles in reach")
	check(view.tile_at_screen(screen_of(t)) == t, "screen tap maps to the right tile")
	var r: Dictionary = ws.act_at(screen_of(t))
	check(r.get("ok", false), "tap places the held block (%s)" % str(r))
	check(view.fg_at(t) == Tiles.WOOD_PLANK and view.fg_layer.get_cell_source_id(t) != -1, "placed block is drawn")
	check(ws.item_count(Tiles.WOOD_PLANK) == 29, "placing uses one plank")
	check(ws.hotbar_items().has(Tiles.WOOD_PLANK), "plank is in the hotbar")
	await get_tree().create_timer(0.3).timeout
	await get_tree().physics_frame
	check(not view.marks.has(t), "mark disappears once the block is placed")
	await punch_until_gone(ws, t)
	await get_tree().physics_frame
	check(view.marks.is_empty(), "no marks while holding the fist")
	check(view.fg_at(t) == Tiles.AIR and view.fg_layer.get_cell_source_id(t) == -1, "punching breaks the block on screen")
	check(ws.item_count(Tiles.WOOD_PLANK) == 30, "broken plank goes back into the bag")
	check(int(Net.you.get("xp", 0)) >= 2, "building gives xp")
	var far := Vector2i(t.x, t.y - 8)
	ws._hold_first = true
	check(ws.act_at(screen_of(far)).is_empty() and ws.last_message == Rules.error_text("too_far"), "far tiles are not sent")

	# Bag
	ws.open_panel("bag")
	await get_tree().process_frame
	check(ws.modal.visible and ws.panel_body.get_child(0).get_child_count() == ws.owned_items().size() + 1, "bag lists every item")
	check(ws.over_ui(Vector2(5, 5)), "taps are blocked while a panel is open")
	ws.close_panel()

	# Chat
	ws.open_chat()
	ws.chat_edit.text = "hello world"
	ws.send_chat()
	await get_tree().process_frame
	var last: Label = ws.chat_log.get_child(ws.chat_log.get_child_count() - 1)
	check(last.text.contains("hello world"), "chat shows in the chat log")
	check(view._bubbles.has(view.my_id), "speech bubble over your head")
	check(not ws.chat_bar.visible, "chat box closes after sending")
	ws.open_chat()
	ws.chat_edit.text = "visit www.spam.com"
	ws.send_chat()
	last = ws.chat_log.get_child(ws.chat_log.get_child_count() - 1)
	check(last.text == Rules.error_text("no_links"), "blocked chat shows the reason")
	ws.close_chat()

	# World Lock
	await get_tree().create_timer(0.3).timeout
	t = find_air(view)
	ws.select_item(Tiles.WORLD_LOCK)
	r = ws.act_at(screen_of(t))
	check(r.get("ok", false), "World Lock placed (%s)" % str(r))
	check(ws.is_owner() and ws.owner_label.text.contains("UiTester"), "you own the world now")
	check(ws.selected == 0, "hand empties when the last item is used")
	ws.open_panel("world")
	await get_tree().process_frame
	check(ws.panel_body.get_child_count() >= 5, "owner sees lock settings")
	ws._lock_request({"type": "lock_set_public", "public": true})
	check(bool(ws.info.get("public", false)) and ws.owner_label.text.contains("public"), "public build toggle works")
	ws._lock_request({"type": "lock_set_public", "public": false})
	ws.close_panel()

	# Test bots + moderation from the Players panel
	await get_tree().create_timer(0.3).timeout
	ws._spawn_bots(10)
	await get_tree().process_frame
	check(view.remotes.size() == 10, "10 bots appear as other players")
	ws.open_panel("players")
	await get_tree().process_frame
	check(ws.panel_body.get_child_count() == 12, "players panel lists everyone")
	var bot_id: String = view.remotes.keys()[0]
	ws._moderate("world_kick", bot_id, 0)
	await get_tree().process_frame
	check(not view.remotes.has(bot_id), "kicked bot disappears")
	await get_tree().create_timer(0.3).timeout
	Net.request({"type": "dev_clear_bots"})
	await get_tree().process_frame
	check(view.remotes.is_empty(), "bots removed")
	ws.close_panel()

	# Unlock again: break the World Lock (owner only), it returns to the bag.
	await punch_until_gone(ws, t)
	check(ws.item_count(Tiles.WORLD_LOCK) == 1 and not ws.is_owner(), "owner can break the lock and get it back")

	# Trees and cracks are drawn.
	var tt := find_air(view)
	view.set_tile(tt.x, tt.y, "fg", Tiles.TREE, {"seed": Tiles.DIRT, "t": view.server_now()})
	var idx: int = tt.y * view._w + tt.x
	check(view._tree_nodes.has(idx) and float(view.tree_info(tt)["seconds_left"]) > 25.0, "young tree drawn with a timer")
	view.set_tile(tt.x, tt.y, "fg", Tiles.TREE, {"seed": Tiles.DIRT, "t": view.server_now() - 999.0})
	check(float(view.tree_info(tt)["seconds_left"]) == 0.0, "grown tree is ready")
	view.set_tile(tt.x, tt.y, "fg", Tiles.AIR)
	check(not view._tree_nodes.has(idx), "tree sprite removed")
	view.apply_event({"e": "hit", "x": tt.x, "y": tt.y, "layer": "fg", "hits": 1, "max": 3})
	check(view._cracks.size() == 1, "crack shown on a damaged block")

	# Phone cheat checks
	check(DeviceGuard.find_clicker("com.google.android.marvin.talkback/com.google.android.marvin.talkback.TalkBackService") == "", "TalkBack is not an auto-clicker")
	check(DeviceGuard.find_clicker("a.b/.X:com.truedevelopersstudio.automatictap.autoclicker/.services.AutoClickService") != "", "known auto-clicker found")
	check(DeviceGuard.find_clicker("com.foo.supermacro/.Svc") != "", "macro app found by name")
	check(DeviceGuard.maps_have_hook("/data/local/tmp/re.frida.server/frida-agent-64.so"), "frida found in memory map")
	check(not DeviceGuard.maps_have_hook("/system/lib64/libc.so\n/apex/com.android.art/lib64/libart.so"), "normal memory map is clean")
	check(DeviceGuard.scan()["clicker"] == "", "scan is empty on a computer")
	ws.apply_guard_result({"clicker": "com.x.autoclicker"})
	check(ws.guard_overlay.visible and not view.input_enabled and ws.over_ui(Vector2(640, 300)), "auto-clicker blocks the game")
	ws.apply_guard_result({})
	check(not ws.guard_overlay.visible and view.input_enabled, "game continues after it is turned off")
