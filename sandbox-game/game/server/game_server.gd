extends RefCounted
## ViceTopia server logic.
## Offline: runs inside the app. Online (later): the same code runs on a headless server.
## The client NEVER decides results. It sends requests; this code checks them and answers.

const Rules := preload("res://shared/rules.gd")
const WorldGen := preload("res://shared/world_gen.gd")
const PlayerPhysics := preload("res://shared/player_physics.gd")

const MAX_MOVES_PER_SEC := 15
const MOVE_TOLERANCE := 12.0

var allow_dev_login := true

var _dir: String
var _now_func: Callable
var _accounts := {}         # account_id -> account Dictionary
var _name_to_id := {}       # lower-case name -> account_id
var _device_accounts := {}  # device_id -> Array of account_ids
var _worlds := {}           # WORLD NAME -> world Dictionary
var _sessions := {}         # token -> session Dictionary
var _sort_counts := {}
var _world_tiles := {}      # WORLD NAME -> decoded world data (loaded worlds)


func _init(save_dir: String, now_func: Callable = Callable()) -> void:
	_dir = save_dir
	_now_func = now_func
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	_load()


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
	if req_type == "move":
		return _move(s, msg)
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
			return {"ok": true}
	return _err("unknown_request")


# ---------------------------------------------------------------- requests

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
		_accounts[account_id] = {
			"id": account_id,
			"name": name,
			"created_at": _now(),
			"recent": [],
			"day": "",
			"worlds_created_today": 0,
		}
		_name_to_id[name.to_lower()] = account_id
	if not device_list.has(account_id):
		if device_list.size() >= Rules.MAX_ACCOUNTS_PER_DEVICE:
			return _err("device_limit")
		device_list.append(account_id)
		_device_accounts[device] = device_list
	_save()

	# One session per account: kick older sessions.
	for t in _sessions.keys():
		if _sessions[t]["account_id"] == account_id:
			_sessions.erase(t)
	var token := _new_id()
	_sessions[token] = {
		"account_id": account_id,
		"world": "",
		"window_start": _now(),
		"window_count": 0,
		"pos": Vector2.ZERO,
		"move_time": _now(),
		"move_window_start": _now(),
		"move_count": 0,
		"bad_moves": 0,
	}
	var acc: Dictionary = _accounts[account_id]
	return {"ok": true, "token": token, "account": {"id": account_id, "name": acc["name"]}}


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
			"owner_id": "",          # nobody owns it until a World Lock is placed (Stage 6)
			"created_by": acc["id"],
			"created_at": _now(),
			"last_active": _now(),
			"seed": (name + str(_now())).hash(),
		}
		created = true
	elif s["world"] != name and int(_player_counts().get(name, 0)) >= Rules.MAX_PLAYERS_PER_WORLD:
		return _err("world_full")

	s["world"] = name
	var w: Dictionary = _worlds[name]
	w["last_active"] = _now()

	var recent: Array = acc["recent"]
	recent.erase(name)
	recent.push_front(name)
	acc["recent"] = recent.slice(0, Rules.RECENT_WORLDS_MAX)
	_save()
	var data := _tiles_for(name)
	s["pos"] = PlayerPhysics.spawn_pos(data["spawn"])
	s["move_time"] = _now()
	var tiles := WorldGen.encode(data)
	return {"ok": true, "world": {"name": name, "created": created, "owner_id": w["owner_id"], "tiles": tiles}}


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
			return {"ok": true}
	s["bad_moves"] = int(s["bad_moves"]) + 1
	s["move_time"] = now
	return {"ok": false, "error": "bad_move", "x": old.x, "y": old.y}


func _leave_world(s: Dictionary) -> Dictionary:
	s["world"] = ""
	return {"ok": true}


# ---------------------------------------------------------------- helpers

## Anti-bot layer 1: limit requests per second per session.
func _allow_request(s: Dictionary) -> bool:
	var now := _now()
	if now - float(s["window_start"]) >= 1.0:
		s["window_start"] = now
		s["window_count"] = 0
	s["window_count"] = int(s["window_count"]) + 1
	return int(s["window_count"]) <= Rules.MAX_REQUESTS_PER_SEC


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


func _save_tiles(name: String, data: Dictionary) -> void:
	var folder := _dir.path_join("worlds")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var f := FileAccess.open(folder.path_join(name + ".json"), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(WorldGen.encode(data)))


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
	var data := {"accounts": _accounts, "devices": _device_accounts, "worlds": _worlds}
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
