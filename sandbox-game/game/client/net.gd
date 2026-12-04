extends Node
## Autoload "Net": the only way the app talks to the server.
## Offline: the server runs inside the app. Messages still go through JSON,
## exactly like they will over the internet later.

## Something happened in the world (tile changed, player moved, chat...).
signal server_event(ev: Dictionary)

const GameServer := preload("res://server/game_server.gd")

var token := ""
var account := {}
var you := {}            # your inventory, xp, level (kept up to date by "you" events)
var server_dir := "user://offline_server"

var _server: GameServer


func _ready() -> void:
	_server = GameServer.new(server_dir)
	_server.allow_dev_login = OS.is_debug_build() or OS.has_feature("dev_login")


func _process(_delta: float) -> void:
	_server.update()
	_flush_events()


func request(msg: Dictionary) -> Dictionary:
	var wire_in: Variant = JSON.parse_string(JSON.stringify(msg))
	var reply: Variant = JSON.parse_string(JSON.stringify(_server.handle(token, wire_in)))
	_flush_events()
	if reply is Dictionary:
		return reply
	return {"ok": false, "error": "bad_request"}


func _flush_events() -> void:
	if token == "":
		return
	var list := _server.take_events(token)
	if list.is_empty():
		return
	var wire: Variant = JSON.parse_string(JSON.stringify(list))
	if not (wire is Array):
		return
	for ev in wire:
		if ev is Dictionary:
			if ev.get("e") == "you":
				you = ev["you"]
			server_event.emit(ev)


func login_dev(player_name: String) -> Dictionary:
	var r := request({"type": "login_dev", "name": player_name, "device_id": device_id()})
	if r.get("ok", false):
		token = str(r["token"])
		account = r["account"]
		you = r.get("you", {})
	return r


func logout() -> void:
	request({"type": "logout"})
	token = ""
	account = {}
	you = {}


func dev_tools_enabled() -> bool:
	return _server.allow_dev_login


func device_id() -> String:
	var id := OS.get_unique_id()
	return id if id != "" else "unknown-device"


## Save everything when the app goes to the background or closes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _server:
			_server.save_all()
