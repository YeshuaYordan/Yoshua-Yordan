extends Node
## Autoload "Net": the only way the app talks to the server.
## Offline: the server runs inside the app. Messages still go through JSON,
## exactly like they will over the internet later.

const GameServer := preload("res://server/game_server.gd")

var token := ""
var account := {}
var server_dir := "user://offline_server"

var _server: GameServer


func _ready() -> void:
	_server = GameServer.new(server_dir)
	_server.allow_dev_login = OS.is_debug_build() or OS.has_feature("dev_login")


func request(msg: Dictionary) -> Dictionary:
	var wire_in: Variant = JSON.parse_string(JSON.stringify(msg))
	var reply: Variant = JSON.parse_string(JSON.stringify(_server.handle(token, wire_in)))
	if reply is Dictionary:
		return reply
	return {"ok": false, "error": "bad_request"}


func login_dev(player_name: String) -> Dictionary:
	var r := request({"type": "login_dev", "name": player_name, "device_id": device_id()})
	if r.get("ok", false):
		token = str(r["token"])
		account = r["account"]
	return r


func logout() -> void:
	request({"type": "logout"})
	token = ""
	account = {}


func device_id() -> String:
	var id := OS.get_unique_id()
	return id if id != "" else "unknown-device"
