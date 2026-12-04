extends RefCounted
## ViceTopia server logic.
## Offline: runs inside the app. Online (later): the same code runs on a headless server.
## The client NEVER decides results. It sends requests; this code checks them and answers.
## Things that other players must see are sent as "events" (see take_events()).

const Rules := preload("res://shared/rules.gd")
const WorldGen := preload("res://shared/world_gen.gd")
const PlayerPhysics := preload("res://shared/player_physics.gd")
const Tiles := preload("res://shared/tiles.gd")
const Items := preload("res://shared/items.gd")

const MAX_MOVES_PER_SEC := 15
const MOVE_TOLERANCE := 12.0
const DAMAGE_RESET_SEC := 4.0
const SAVE_INTERVAL := 30.0
const KICK_BAN_SEC := 60
const WORLD_MUTE_SEC := 600
const AUTO_MUTE_REPORTS := 3
const AUTO_MUTE_SEC := 3600
const BOT_STEP := 0.1

var allow_dev_login := true
var rng := RandomNumberGenerator.new()

var _dir: String
var _now_func: Callable
var _accounts := {}         # account_id -> account Dictionary
var _name_to_id := {}       # lower-case name -> account_id
var _device_accounts := {}  # device_id -> Array of account_ids
var _worlds := {}           # WORLD NAME -> world record (owner, friends, bans...)
var _sessions := {}         # token -> session Dictionary
var _world_tiles := {}      # WORLD NAME -> decoded world data (loaded worlds)
var _dirty_worlds := {}     # WORLD NAME -> true (tiles changed, not saved yet)
var _damage := {}           # WORLD NAME -> {"fg:idx": {"hits", "t"}}
var _events := {}           # token -> Array of events waiting for that player
var _sort_counts := {}
var _last_save := 0.0
var _bot_counter := 0


func _init(save_dir: String, now_func: Callable = Callable()) -> void:
	_dir = save_dir
	_now_func = now_func
	rng.randomize()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	_load()
	_last_save = _now()


## Single entry point for every request. Always returns a Dictionary with "ok".
func handle(token: String, msg: Variant) -> Dictionary:
	if not (msg is Dictionary):
		return _err("bad_request")
	var req_type := str(msg.get("type", ""))
	if req_type == "login_dev":
		return _login_dev(msg)
	if not _sessions.has(token):
		return _err("not_logged_in")
	var s: Dictionary = _sessions[token]
	match req_type:
		"move":
			return _move(s, msg)
		"punch", "place":
			return _action(s, msg, req_type)
		"chat":
			return _chat(s, msg)
	if not _allow_request(s):
		return _err("too_fast")
	match req_type:
		"lobby":
			return _lobby(s)
		"enter_world":
			return _enter_world(s, msg)
		"leave_world":
			return _leave_world(s)
		"logout":
			_leave_world(s)
			_sessions.erase(token)
			_events.erase(token)
			_save()
			return {"ok": true}
		"me":
			return {"ok": true, "you": _you(_accounts[s["account_id"]])}
		"lock_add_friend", "lock_remove_friend", "lock_set_public":
			return _lock_settings(s, msg, req_type)
		"world_kick", "world_ban", "world_unban", "world_mute":
			return _moderate(s, msg, req_type)
		"world_bans":
			return _ban_list(s)
		"report":
			return _report(s, msg)
		"device_report":
			return _device_report(s, msg)
		"dev_spawn_bots":
			return _dev_spawn_bots(s, msg)
		"dev_clear_bots":
			return _dev_clear_bots(s)
	return _err("unknown_request")


## Events for this player since the last call (tile changes, other players, chat...).
func take_events(token: String) -> Array:
	var list: Array = _events.get(token, [])
	_events[token] = []
	return list


## Call regularly (every frame offline; server loop online): bots, autosave.
func update() -> void:
	var now := _now()
	_update_bots(now)
	if now - _last_save >= SAVE_INTERVAL:
		_last_save = now
		save_all()


## Saves accounts, world records and every changed world.
func save_all() -> void:
	var now := _now()
	for t in _sessions:
		var s: Dictionary = _sessions[t]
		if not s.get("bot", false):
			_add_playtime(s, now)
	_save()
	for name in _dirty_worlds.keys():
		if _world_tiles.has(name):
			_save_tiles(name, _world_tiles[name])
	_dirty_worlds.clear()


# ================================================================= login / lobby

func _login_dev(msg: Dictionary) -> Dictionary:
	if not allow_dev_login:
		return _err("dev_login_disabled")
	var name := str(msg.get("name", "")).strip_edges()
	var device := str(msg.get("device_id", ""))
	if device == "":
		return _err("bad_request")
	var e := Rules.validate_player_name(name)
	if e != "":
		return _err(e)

	var account_id := str(_name_to_id.get(name.to_lower(), ""))
	var device_list: Array = _device_accounts.get(device, [])
	if account_id == "":
		# New account: anti-bot layer 3, max accounts per device.
		if device_list.size() >= Rules.MAX_ACCOUNTS_PER_DEVICE:
			return _err("device_limit")
		account_id = _new_id()
		_accounts[account_id] = {"id": account_id, "name": name, "created_at": _now()}
		_name_to_id[name.to_lower()] = account_id
	if not device_list.has(account_id):
		if device_list.size() >= Rules.MAX_ACCOUNTS_PER_DEVICE:
			return _err("device_limit")
		device_list.append(account_id)
		_device_accounts[device] = device_list
	var acc: Dictionary = _accounts[account_id]
	_fix_account(acc)
	_save()

	# One session per account: end older sessions.
	for t in _sessions.keys():
		if _sessions[t]["account_id"] == account_id:
			_leave_world(_sessions[t])
			_sessions.erase(t)
			_events.erase(t)
	var token := _new_id()
	_sessions[token] = _new_session(token, account_id, false)
	_events[token] = []
	return {"ok": true, "token": token, "account": {"id": account_id, "name": acc["name"]}, "you": _you(acc)}


func _new_session(token: String, account_id: String, bot: bool) -> Dictionary:
	var now := _now()
	return {
		"token": token, "account_id": account_id, "bot": bot, "world": "",
		"window_start": now, "window_count": 0,
		"action_start": now, "action_count": 0,
		"chat_times": [], "last_chats": [],
		"pos": Vector2.ZERO, "flip": false, "move_time": now,
		"move_window_start": now, "move_count": 0, "bad_moves": 0,
		"play_tick": now,
	}


## Adds fields that older saves don't have yet.
func _fix_account(acc: Dictionary) -> void:
	var defaults := {
		"recent": [], "day": "", "worlds_created_today": 0,
		"inventory": {}, "xp": 0, "playtime": 0.0,
		"break_day": "", "breaks_today": 0,
		"muted_until": 0.0, "spam_strikes": 0, "reports": [], "device_flags": {},
	}
	for k in defaults:
		if not acc.has(k):
			acc[k] = defaults[k]
	if not acc.has("got_starter"):
		acc["got_starter"] = true
		for id in Items.STARTER:
			_inv_add(acc, int(id), int(Items.STARTER[id]))


func _you(acc: Dictionary) -> Dictionary:
	var xp := int(acc["xp"])
	return {
		"id": acc["id"], "name": acc["name"], "inventory": acc["inventory"], "xp": xp,
		"level": Rules.level_for_xp(xp), "established": _established(acc),
	}


func _lobby(s: Dictionary) -> Dictionary:
	var acc: Dictionary = _accounts[s["account_id"]]
	var counts := _player_counts()
	var all: Array = _worlds.values()
	_sort_counts = counts
	all.sort_custom(_top_sort)
	var top := []
	for w in all.slice(0, Rules.TOP_WORLDS_MAX):
		top.append({"name": w["name"], "players": int(counts.get(w["name"], 0))})
	var mine := []
	for w in _worlds.values():
		if w["owner_id"] == acc["id"]:
			mine.append({"name": w["name"], "players": int(counts.get(w["name"], 0))})
	var recent := []
	for n in acc["recent"]:
		if _worlds.has(n):
			recent.append({"name": n, "players": int(counts.get(n, 0))})
	return {"ok": true, "top": top, "mine": mine, "recent": recent, "online": _sessions.size()}


# ================================================================= worlds

func _enter_world(s: Dictionary, msg: Dictionary) -> Dictionary:
	var name := Rules.normalize_world_name(str(msg.get("name", "")))
	var e := Rules.validate_world_name(name)
	if e != "":
		return _err(e)
	var acc: Dictionary = _accounts[s["account_id"]]
	var created := false

	if not _worlds.has(name):
		var today := Time.get_date_string_from_unix_time(int(_now()))
		if acc["day"] != today:
			acc["day"] = today
			acc["worlds_created_today"] = 0
		if int(acc["worlds_created_today"]) >= Rules.MAX_NEW_WORLDS_PER_DAY:
			return _err("world_limit")
		acc["worlds_created_today"] = int(acc["worlds_created_today"]) + 1
		_worlds[name] = {
			"name": name,
			"owner_id": "",          # nobody owns it until a World Lock is placed
			"created_by": acc["id"],
			"created_at": _now(),
			"last_active": _now(),
			"seed": (name + str(_now())).hash(),
		}
		created = true
	var w := _wrec(name)
	var ban_until := float(w["bans"].get(acc["id"], 0.0))
	if ban_until < 0.0 or ban_until > _now():
		return _err("banned_from_world")
	if not created and s["world"] != name and int(_player_counts().get(name, 0)) >= Rules.MAX_PLAYERS_PER_WORLD:
		return _err("world_full")

	if s["world"] != "":
		_leave_world(s)
	var data := _tiles_for(name)
	s["world"] = name
	s["pos"] = PlayerPhysics.spawn_pos(data["spawn"])
	s["move_time"] = _now()
	w["last_active"] = _now()
	var recent: Array = acc["recent"]
	recent.erase(name)
	recent.push_front(name)
	acc["recent"] = recent.slice(0, Rules.RECENT_WORLDS_MAX)
	_save()

	_push_world(name, _player_event("player_enter", s), s["token"])
	var players := []
	for t in _sessions:
		var o: Dictionary = _sessions[t]
		if o["world"] == name and t != s["token"]:
			players.append(_player_event("player_enter", o))
	var tiles := WorldGen.encode(data)
	return {"ok": true, "world": {
		"name": name, "created": created, "owner_id": w["owner_id"], "tiles": tiles,
		"info": _world_info(w), "players": players, "you": _you(acc), "now": _now(),
	}}


func _leave_world(s: Dictionary) -> Dictionary:
	var name := str(s["world"])
	if name == "":
		return {"ok": true}
	s["world"] = ""
	_push_world(name, {"e": "player_leave", "id": s["account_id"]}, s["token"])
	if not s.get("bot", false):
		_add_playtime(s, _now())
	if _dirty_worlds.has(name) and _world_tiles.has(name):
		_save_tiles(name, _world_tiles[name])
		_dirty_worlds.erase(name)
	return {"ok": true}


func _wrec(name: String) -> Dictionary:
	var w: Dictionary = _worlds[name]
	if not w.has("friends"):
		w["friends"] = []
	if not w.has("bans"):
		w["bans"] = {}
	if not w.has("mutes"):
		w["mutes"] = {}
	if not w.has("public"):
		w["public"] = false
	return w


func _world_info(w: Dictionary) -> Dictionary:
	var friends := []
	for id in w["friends"]:
		if _accounts.has(id):
			friends.append({"id": id, "name": _accounts[id]["name"]})
	var owner_name := ""
	if w["owner_id"] != "" and _accounts.has(w["owner_id"]):
		owner_name = _accounts[w["owner_id"]]["name"]
	return {"owner_id": w["owner_id"], "owner_name": owner_name, "friends": friends, "public": w["public"]}


func _can_build(acc_id: String, w: Dictionary) -> bool:
	return w["owner_id"] == "" or w["owner_id"] == acc_id or w["public"] or w["friends"].has(acc_id)


## Loads a world's tiles (memory -> file -> generate new).
func _tiles_for(name: String) -> Dictionary:
	if _world_tiles.has(name):
		return _world_tiles[name]
	var path := _dir.path_join("worlds").path_join(name + ".json")
	var data := {}
	if FileAccess.file_exists(path):
		data = WorldGen.decode(JSON.parse_string(FileAccess.get_file_as_string(path)))
		if data.is_empty():
			push_error("World file damaged: " + name)
	if data.is_empty():
		var w: Dictionary = _worlds[name]
		if not w.has("seed"):
			w["seed"] = name.hash()
		data = WorldGen.generate(int(w["seed"]))
		_save_tiles(name, data)
	_world_tiles[name] = data
	return data


func _set_tile(data: Dictionary, layer: String, idx: int, id: int) -> void:
	var arr: PackedByteArray = data[layer]
	arr[idx] = id
	data[layer] = arr


func _save_tiles(name: String, data: Dictionary) -> void:
	var folder := _dir.path_join("worlds")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var f := FileAccess.open(folder.path_join(name + ".json"), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(WorldGen.encode(data)))


# ================================================================= movement

## Anti-cheat layer 1: the app moves the player, the server checks every move
## (speed limit, no teleports, no walking through blocks). Bad move = snap back.
func _move(s: Dictionary, msg: Dictionary) -> Dictionary:
	if s["world"] == "":
		return _err("not_in_world")
	var now := _now()
	if now - float(s["move_window_start"]) >= 1.0:
		s["move_window_start"] = now
		s["move_count"] = 0
	s["move_count"] = int(s["move_count"]) + 1
	if int(s["move_count"]) > MAX_MOVES_PER_SEC:
		return _err("too_fast")

	var xv: Variant = msg.get("x")
	var yv: Variant = msg.get("y")
	var numbers := (xv is float or xv is int) and (yv is float or yv is int)
	var nx := float(xv) if numbers else NAN
	var ny := float(yv) if numbers else NAN
	var old: Vector2 = s["pos"]
	if numbers and is_finite(nx) and is_finite(ny):
		var dt := clampf(now - float(s["move_time"]), 0.05, 0.25)
		var dx := nx - old.x
		var dy := ny - old.y
		var ok := absf(dx) <= PlayerPhysics.WALK_SPEED * dt + MOVE_TOLERANCE \
			and dy >= PlayerPhysics.JUMP_VELOCITY * dt - MOVE_TOLERANCE \
			and dy <= PlayerPhysics.MAX_FALL * dt + MOVE_TOLERANCE
		if ok:
			var data := _tiles_for(s["world"])
			ok = PlayerPhysics.path_clear(data["fg"], int(data["w"]), int(data["h"]), old, Vector2(nx, ny))
		if ok:
			s["pos"] = Vector2(nx, ny)
			s["move_time"] = now
			var vx := float(msg.get("vx", 0.0)) if (msg.get("vx") is float or msg.get("vx") is int) else 0.0
			if vx != 0.0:
				s["flip"] = vx < 0.0
			_push_world(s["world"], {"e": "player_move", "id": s["account_id"], "x": nx, "y": ny, "f": s["flip"]}, s["token"])
			return {"ok": true}
	s["bad_moves"] = int(s["bad_moves"]) + 1
	s["move_time"] = now
	return {"ok": false, "error": "bad_move", "x": old.x, "y": old.y}


# ================================================================= punch / place

func _action(s: Dictionary, msg: Dictionary, kind: String) -> Dictionary:
	if s["world"] == "":
		return _err("not_in_world")
	var now := _now()
	if now - float(s["action_start"]) >= 1.0:
		s["action_start"] = now
		s["action_count"] = 0
	s["action_count"] = int(s["action_count"]) + 1
	if int(s["action_count"]) > Rules.MAX_ACTIONS_PER_SEC:
		return _err("too_fast")
	var xv: Variant = msg.get("x")
	var yv: Variant = msg.get("y")
	if not ((xv is float or xv is int) and (yv is float or yv is int)):
		return _err("bad_request")
	var tx := int(xv)
	var ty := int(yv)
	var data := _tiles_for(s["world"])
	var w := int(data["w"])
	var h := int(data["h"])
	if tx < 0 or ty < 0 or tx >= w or ty >= h:
		return _err("out_of_world")
	var center: Vector2 = s["pos"] + PlayerPhysics.BOX / 2.0
	var tile_center := (Vector2(tx, ty) + Vector2(0.5, 0.5)) * PlayerPhysics.TILE
	if center.distance_to(tile_center) > Rules.REACH_TILES * PlayerPhysics.TILE:
		return _err("too_far")
	if kind == "punch":
		return _punch(s, data, tx, ty)
	var iv: Variant = msg.get("item")
	if not (iv is float or iv is int):
		return _err("bad_request")
	return _place(s, data, tx, ty, int(iv))


func _punch(s: Dictionary, data: Dictionary, tx: int, ty: int) -> Dictionary:
	var world_name: String = s["world"]
	var w := int(data["w"])
	var idx := ty * w + tx
	var fg: PackedByteArray = data["fg"]
	var bg: PackedByteArray = data["bg"]
	var layer := "fg"
	var id := fg[idx]
	if id == Tiles.AIR:
		layer = "bg"
		id = bg[idx]
	if id == Tiles.AIR:
		return {"ok": true, "nothing": true}
	var acc: Dictionary = _accounts[s["account_id"]]
	var wrec := _wrec(world_name)
	if id == Tiles.WORLD_LOCK:
		if wrec["owner_id"] != acc["id"]:
			return _err("no_permission")
	elif not _can_build(acc["id"], wrec):
		return _err("no_permission")
	var needed := int(Tiles.DEFS.get(id, {}).get("hits", 0))
	if needed <= 0:
		return _err("unbreakable")

	var now := _now()
	var key := "%s:%d" % [layer, idx]
	var dmgs: Dictionary = _damage.get(world_name, {})
	var d: Dictionary = dmgs.get(key, {"hits": 0, "t": 0.0})
	if now - float(d["t"]) > DAMAGE_RESET_SEC:
		d["hits"] = 0
	d["hits"] = int(d["hits"]) + 1
	d["t"] = now
	if int(d["hits"]) < needed:
		dmgs[key] = d
		_damage[world_name] = dmgs
		_push_world(world_name, {"e": "hit", "x": tx, "y": ty, "layer": layer, "hits": d["hits"], "max": needed})
		return {"ok": true, "hit": d["hits"], "max": needed}
	dmgs.erase(key)

	# The block breaks.
	_set_tile(data, layer, idx, Tiles.AIR)
	var drops := {}
	var factor := _reward_factor(acc)
	if id == Tiles.TREE:
		var trees: Dictionary = data["trees"]
		var tree: Dictionary = trees.get(str(idx), {})
		trees.erase(str(idx))
		if not tree.is_empty():
			var block := int(tree["seed"])
			if now - float(tree["t"]) >= Items.grow_time(block):
				var n := rng.randi_range(1, 2 if block == Tiles.GLOW_ORE else 4)
				if rng.randf() < factor:
					drops[block] = n
					if rng.randf() < 0.3:
						drops[Items.seed_of(block)] = 1
	elif id == Tiles.WORLD_LOCK:
		drops[Tiles.WORLD_LOCK] = 1
		wrec["owner_id"] = ""
		wrec["friends"] = []
		wrec["public"] = false
		_push_world(world_name, {"e": "world_info", "info": _world_info(wrec)})
		_save()
	else:
		var item := Items.drop_of(id)
		if rng.randf() < factor:
			drops[item] = 1
			if Items.can_have_seed(item) and rng.randf() < 0.2:
				drops[Items.seed_of(item)] = 1
	acc["breaks_today"] = int(acc["breaks_today"]) + 1
	if rng.randf() < factor:
		acc["xp"] = int(acc["xp"]) + 1
	var given := {}
	for item in drops:
		var n := _inv_add(acc, int(item), int(drops[item]))
		if n > 0:
			given[str(item)] = n
	_dirty_worlds[world_name] = true
	_push_world(world_name, {"e": "tile", "x": tx, "y": ty, "layer": layer, "id": Tiles.AIR})
	_push(s["token"], {"e": "you", "you": _you(acc)})
	return {"ok": true, "broken": true, "drops": given}


func _place(s: Dictionary, data: Dictionary, tx: int, ty: int, item: int) -> Dictionary:
	var world_name: String = s["world"]
	var acc: Dictionary = _accounts[s["account_id"]]
	if not Items.is_valid(item) or _inv_count(acc, item) <= 0:
		return _err("no_item")
	var w := int(data["w"])
	var h := int(data["h"])
	var idx := ty * w + tx
	var fg: PackedByteArray = data["fg"]
	var bg: PackedByteArray = data["bg"]
	var wrec := _wrec(world_name)

	if Items.is_seed(item):
		if not _can_build(acc["id"], wrec):
			return _err("no_permission")
		if fg[idx] != Tiles.AIR:
			return _err("occupied")
		if not PlayerPhysics.is_solid(fg, w, h, tx, ty + 1) or ty + 1 >= h:
			return _err("needs_ground")
		_set_tile(data, "fg", idx, Tiles.TREE)
		var tree := {"seed": Items.block_of_seed(item), "t": _now()}
		data["trees"][str(idx)] = tree
		_push_world(world_name, {"e": "tile", "x": tx, "y": ty, "layer": "fg", "id": Tiles.TREE, "tree": tree})
	else:
		var def: Dictionary = Tiles.DEFS[item]
		var layer: String = def["layer"]
		if item == Tiles.WORLD_LOCK:
			if wrec["owner_id"] != "":
				return _err("already_locked")
		elif not _can_build(acc["id"], wrec):
			return _err("no_permission")
		var arr: PackedByteArray = fg if layer == "fg" else bg
		if arr[idx] != Tiles.AIR:
			return _err("occupied")
		if layer == "fg" and def["solid"] and _tile_has_player(world_name, tx, ty):
			return _err("player_in_the_way")
		_set_tile(data, layer, idx, item)
		_push_world(world_name, {"e": "tile", "x": tx, "y": ty, "layer": layer, "id": item})
		if item == Tiles.WORLD_LOCK:
			wrec["owner_id"] = acc["id"]
			wrec["friends"] = []
			wrec["public"] = false
			_push_world(world_name, {"e": "world_info", "info": _world_info(wrec)})
			_save()
	_inv_remove(acc, item, 1)
	acc["xp"] = int(acc["xp"]) + 1
	_dirty_worlds[world_name] = true
	_push(s["token"], {"e": "you", "you": _you(acc)})
	return {"ok": true}


func _tile_has_player(world_name: String, tx: int, ty: int) -> bool:
	var tile := Rect2(Vector2(tx, ty) * PlayerPhysics.TILE, Vector2.ONE * PlayerPhysics.TILE)
	for t in _sessions:
		var o: Dictionary = _sessions[t]
		if o["world"] == world_name and Rect2(o["pos"], PlayerPhysics.BOX).intersects(tile):
			return true
	return false


## Anti-bot layer 2: rewards shrink after a normal day's amount of breaking.
func _reward_factor(acc: Dictionary) -> float:
	var today := Time.get_date_string_from_unix_time(int(_now()))
	if acc["break_day"] != today:
		acc["break_day"] = today
		acc["breaks_today"] = 0
	var b := int(acc["breaks_today"])
	if b < Rules.DAILY_FULL_REWARDS:
		return 1.0
	if b < Rules.DAILY_HALF_REWARDS:
		return 0.5
	return 0.1


func _inv_count(acc: Dictionary, id: int) -> int:
	return int(acc["inventory"].get(str(id), 0))


func _inv_add(acc: Dictionary, id: int, n: int) -> int:
	var inv: Dictionary = acc["inventory"]
	var key := str(id)
	if not inv.has(key) and inv.size() >= Items.MAX_SLOTS:
		return 0
	var cur := int(inv.get(key, 0))
	var add := mini(n, Items.MAX_STACK - cur)
	if add > 0:
		inv[key] = cur + add
	return maxi(add, 0)


func _inv_remove(acc: Dictionary, id: int, n: int) -> void:
	var inv: Dictionary = acc["inventory"]
	var key := str(id)
	var left := int(inv.get(key, 0)) - n
	if left > 0:
		inv[key] = left
	else:
		inv.erase(key)


# ================================================================= world lock settings / moderation

func _lock_settings(s: Dictionary, msg: Dictionary, kind: String) -> Dictionary:
	if s["world"] == "":
		return _err("not_in_world")
	var wrec := _wrec(s["world"])
	if wrec["owner_id"] != s["account_id"]:
		return _err("not_owner")
	var friends: Array = wrec["friends"]
	match kind:
		"lock_add_friend":
			var fid := str(_name_to_id.get(str(msg.get("name", "")).strip_edges().to_lower(), ""))
			if fid == "":
				return _err("no_such_player")
			if fid == s["account_id"]:
				return _err("cant_target")
			if not friends.has(fid):
				if friends.size() >= Rules.MAX_FRIENDS:
					return _err("friends_full")
				friends.append(fid)
		"lock_remove_friend":
			var fid := str(msg.get("id", ""))
			if fid == "":
				fid = str(_name_to_id.get(str(msg.get("name", "")).strip_edges().to_lower(), ""))
			friends.erase(fid)
		"lock_set_public":
			wrec["public"] = bool(msg.get("public", false))
	wrec["friends"] = friends
	_save()
	_push_world(s["world"], {"e": "world_info", "info": _world_info(wrec)})
	return {"ok": true, "info": _world_info(wrec)}


func _moderate(s: Dictionary, msg: Dictionary, kind: String) -> Dictionary:
	if s["world"] == "":
		return _err("not_in_world")
	var wrec := _wrec(s["world"])
	if wrec["owner_id"] != s["account_id"]:
		return _err("not_owner")
	var target := str(msg.get("id", ""))
	if target == "" or not _accounts.has(target):
		return _err("no_such_player")
	if target == s["account_id"]:
		return _err("cant_target")
	var now := _now()
	var target_session := _session_of(target)
	var in_world: bool = not target_session.is_empty() and target_session["world"] == s["world"]
	var tname := str(_accounts[target]["name"])
	match kind:
		"world_kick":
			if not in_world:
				return _err("no_such_player")
			wrec["bans"][target] = now + KICK_BAN_SEC
			_force_leave(target_session, "You were kicked from %s." % s["world"])
			_push_world(s["world"], {"e": "notice", "text": "%s was kicked." % tname})
		"world_ban":
			var secs := int(msg.get("seconds", 3600))
			if not (secs in [3600, 86400, -1]):
				return _err("bad_request")
			wrec["bans"][target] = -1.0 if secs == -1 else now + secs
			if in_world:
				_force_leave(target_session, "You were banned from %s." % s["world"])
			_push_world(s["world"], {"e": "notice", "text": "%s was banned." % tname})
		"world_unban":
			wrec["bans"].erase(target)
		"world_mute":
			if not in_world:
				return _err("no_such_player")
			wrec["mutes"][target] = now + WORLD_MUTE_SEC
			_push(target_session["token"], {"e": "notice", "text": "You were muted in this world for 10 minutes."})
	_save()
	return {"ok": true}


## Owner only: who is banned from this world right now.
func _ban_list(s: Dictionary) -> Dictionary:
	if s["world"] == "":
		return _err("not_in_world")
	var wrec := _wrec(s["world"])
	if wrec["owner_id"] != s["account_id"]:
		return _err("not_owner")
	var now := _now()
	var list := []
	for id in wrec["bans"]:
		var until := float(wrec["bans"][id])
		if (until < 0.0 or until > now) and _accounts.has(id):
			list.append({"id": id, "name": _accounts[id]["name"], "until": until})
	return {"ok": true, "bans": list}


func _force_leave(ts: Dictionary, reason: String) -> void:
	_leave_world(ts)
	_push(ts["token"], {"e": "kicked", "reason": reason})


func _session_of(account_id: String) -> Dictionary:
	for t in _sessions:
		if _sessions[t]["account_id"] == account_id:
			return _sessions[t]
	return {}


# ================================================================= chat / reports

func _chat(s: Dictionary, msg: Dictionary) -> Dictionary:
	if s["world"] == "":
		return _err("not_in_world")
	var text := ""
	for ch in str(msg.get("text", "")).strip_edges():
		if ch.unicode_at(0) >= 32:
			text += ch
	if text.is_empty() or text.length() > Rules.CHAT_MAX_LEN:
		return _err("bad_message")
	var acc: Dictionary = _accounts[s["account_id"]]
	var now := _now()
	if float(acc["muted_until"]) > now:
		return {"ok": false, "error": "muted", "until": acc["muted_until"]}
	var wrec := _wrec(s["world"])
	if float(wrec["mutes"].get(acc["id"], 0.0)) > now:
		return _err("muted_here")

	# Anti-spam (layer 4): max 3 messages per 5 seconds, growing mute if broken.
	var times: Array = s["chat_times"].filter(func(t: float) -> bool: return now - t < Rules.CHAT_RATE_WINDOW)
	if times.size() >= Rules.CHAT_RATE_COUNT:
		acc["spam_strikes"] = int(acc["spam_strikes"]) + 1
		var secs := minf(30.0 * pow(2.0, int(acc["spam_strikes"]) - 1), 3600.0)
		acc["muted_until"] = now + secs
		_save()
		return {"ok": false, "error": "spam_muted", "until": acc["muted_until"]}
	times.append(now)
	s["chat_times"] = times
	var last: Array = s["last_chats"]
	var low := text.to_lower()
	if last.size() >= 2 and last[-1] == low and last[-2] == low:
		return _err("duplicate")
	last.append(low)
	s["last_chats"] = last.slice(-3)
	if Rules.has_link(text):
		return _err("no_links")
	text = Rules.mask_bad_words(text)
	_push_world(s["world"], {"e": "chat", "id": acc["id"], "name": acc["name"], "text": text})
	return {"ok": true}


func _report(s: Dictionary, msg: Dictionary) -> Dictionary:
	var target := str(msg.get("id", ""))
	if target == s["account_id"] or not _accounts.has(target):
		return _err("no_such_player")
	var now := _now()
	var tacc: Dictionary = _accounts[target]
	_fix_account(tacc)
	var reports: Array = tacc["reports"].filter(func(r: Dictionary) -> bool: return now - float(r["t"]) < 86400.0)
	for r in reports:
		if r["by"] == s["account_id"]:
			return _err("already_reported")
	var reporter: Dictionary = _accounts[s["account_id"]]
	reports.append({"by": s["account_id"], "reason": str(msg.get("reason", "")).left(60), "t": now,
		"established": _established(reporter)})
	tacc["reports"] = reports
	# Enough reports from different established players -> automatic mute.
	var trusted := 0
	for r in reports:
		if r["established"]:
			trusted += 1
	if trusted >= AUTO_MUTE_REPORTS and float(tacc["muted_until"]) < now + AUTO_MUTE_SEC:
		tacc["muted_until"] = now + AUTO_MUTE_SEC
		var ts := _session_of(target)
		if not ts.is_empty():
			_push(ts["token"], {"e": "notice", "text": "You were reported by several players and are muted for 1 hour."})
	_save()
	return {"ok": true}


## Anti-bot layer 2/4: new accounts are limited until 3 hours of play AND level 5.
func _established(acc: Dictionary) -> bool:
	return float(acc.get("playtime", 0.0)) >= Rules.ESTABLISHED_PLAYTIME \
		and Rules.level_for_xp(int(acc.get("xp", 0))) >= Rules.ESTABLISHED_LEVEL


func _add_playtime(s: Dictionary, now: float) -> void:
	var acc: Dictionary = _accounts.get(s["account_id"], {})
	if acc.is_empty():
		return
	acc["playtime"] = float(acc.get("playtime", 0.0)) + maxf(0.0, now - float(s["play_tick"]))
	s["play_tick"] = now


## Results of the phone-side cheat checks (auto-clicker, hooking tools, root).
func _device_report(s: Dictionary, msg: Dictionary) -> Dictionary:
	var acc: Dictionary = _accounts[s["account_id"]]
	var flags: Variant = msg.get("flags", {})
	if not (flags is Dictionary):
		return _err("bad_request")
	acc["device_flags"] = {"flags": flags, "t": _now()}
	_save()
	if flags.get("hook", false):
		_leave_world(s)
		_sessions.erase(s["token"])
		return {"ok": false, "error": "cheat_tool"}
	return {"ok": true}


# ================================================================= test bots (dev only)

func _dev_spawn_bots(s: Dictionary, msg: Dictionary) -> Dictionary:
	if not allow_dev_login:
		return _err("dev_only")
	if s["world"] == "":
		return _err("not_in_world")
	var count := clampi(int(msg.get("count", 10)), 1, 99)
	var room := Rules.MAX_PLAYERS_PER_WORLD - int(_player_counts().get(s["world"], 0))
	count = mini(count, room)
	var data := _tiles_for(s["world"])
	for i in count:
		_bot_counter += 1
		var id := "bot_%d" % _bot_counter
		_accounts[id] = {"id": id, "name": "TestBot%d" % _bot_counter, "bot": true, "created_at": _now(),
			"inventory": {}, "xp": 0, "playtime": 0.0, "recent": [], "muted_until": 0.0, "reports": []}
		var token := "bottoken_%d" % _bot_counter
		var b := _new_session(token, id, true)
		b["world"] = s["world"]
		b["pos"] = PlayerPhysics.spawn_pos(data["spawn"])
		b["vel"] = Vector2.ZERO
		b["on_floor"] = false
		b["input_x"] = 0.0
		b["next_change"] = 0.0
		b["bot_time"] = _now()
		_sessions[token] = b
		_push_world(s["world"], _player_event("player_enter", b), token)
	return {"ok": true, "spawned": count}


func _dev_clear_bots(s: Dictionary) -> Dictionary:
	if not allow_dev_login:
		return _err("dev_only")
	for t in _sessions.keys():
		var b: Dictionary = _sessions[t]
		if b.get("bot", false):
			_leave_world(b)
			_sessions.erase(t)
			_accounts.erase(b["account_id"])
	return {"ok": true}


## Bots walk and jump randomly. Their moves go through the same checks as real players.
func _update_bots(now: float) -> void:
	for t in _sessions.keys():
		var b: Dictionary = _sessions.get(t, {})
		if not b.get("bot", false) or b["world"] == "":
			continue
		if now - float(b["bot_time"]) < BOT_STEP:
			continue
		b["bot_time"] = now
		if now >= float(b["next_change"]):
			b["input_x"] = [-1.0, 0.0, 1.0][rng.randi_range(0, 2)]
			b["next_change"] = now + rng.randf_range(0.5, 3.0)
		var data := _tiles_for(b["world"])
		var pos: Vector2 = b["pos"]
		var vel: Vector2 = b["vel"]
		var grounded: bool = b["on_floor"]
		var jump := rng.randf() < 0.05
		for i in 2:
			var r := PlayerPhysics.step(data["fg"], int(data["w"]), int(data["h"]), pos, vel,
				b["input_x"], jump, grounded, BOT_STEP / 2.0)
			pos = r["pos"]
			vel = r["vel"]
			grounded = r["on_floor"]
		b["vel"] = vel
		b["on_floor"] = grounded
		var res := _move(b, {"x": pos.x, "y": pos.y, "vx": vel.x})
		if not res.get("ok", false):
			b["vel"] = Vector2.ZERO


# ================================================================= helpers

func _player_event(kind: String, s: Dictionary) -> Dictionary:
	var acc: Dictionary = _accounts.get(s["account_id"], {})
	var pos: Vector2 = s["pos"]
	return {"e": kind, "id": s["account_id"], "name": acc.get("name", "?"), "x": pos.x, "y": pos.y,
		"f": s.get("flip", false), "bot": s.get("bot", false)}


func _push(token: String, ev: Dictionary) -> void:
	if not _sessions.has(token) or _sessions[token].get("bot", false):
		return
	if not _events.has(token):
		_events[token] = []
	_events[token].append(ev)


func _push_world(world_name: String, ev: Dictionary, except_token: String = "") -> void:
	for t in _sessions:
		if t != except_token and _sessions[t]["world"] == world_name:
			_push(t, ev)


## Anti-bot layer 1: limit requests per second per session.
func _allow_request(s: Dictionary) -> bool:
	var now := _now()
	if now - float(s["window_start"]) >= 1.0:
		s["window_start"] = now
		s["window_count"] = 0
	s["window_count"] = int(s["window_count"]) + 1
	return int(s["window_count"]) <= Rules.MAX_REQUESTS_PER_SEC


func _top_sort(a: Dictionary, b: Dictionary) -> bool:
	var pa := int(_sort_counts.get(a["name"], 0))
	var pb := int(_sort_counts.get(b["name"], 0))
	if pa != pb:
		return pa > pb
	return float(a["last_active"]) > float(b["last_active"])


func _player_counts() -> Dictionary:
	var counts := {}
	for t in _sessions:
		var w := str(_sessions[t]["world"])
		if w != "":
			counts[w] = int(counts.get(w, 0)) + 1
	return counts


func _now() -> float:
	if _now_func.is_valid():
		return float(_now_func.call())
	return Time.get_unix_time_from_system()


func _new_id() -> String:
	return Crypto.new().generate_random_bytes(12).hex_encode()


func _err(code: String) -> Dictionary:
	return {"ok": false, "error": code}


func _save() -> void:
	var accounts := {}
	for id in _accounts:
		if not _accounts[id].get("bot", false):
			accounts[id] = _accounts[id]
	var data := {"accounts": accounts, "devices": _device_accounts, "worlds": _worlds}
	var f := FileAccess.open(_dir.path_join("server_data.json"), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func _load() -> void:
	var path := _dir.path_join("server_data.json")
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary):
		push_error("server_data.json is damaged; starting empty")
		return
	_accounts = data.get("accounts", {})
	_device_accounts = data.get("devices", {})
	_worlds = data.get("worlds", {})
	for id in _accounts:
		_name_to_id[str(_accounts[id]["name"]).to_lower()] = id
