extends Control
## Switches between screens: Login -> Lobby -> World.

const LoginScreen := preload("res://client/ui/login_screen.gd")
const LobbyScreen := preload("res://client/ui/lobby_screen.gd")
const WorldScreen := preload("res://client/ui/world_screen.gd")

var current: Control


func _ready() -> void:
	show_login()


func show_login(message: String = "") -> void:
	var s := LoginScreen.new()
	s.logged_in.connect(show_lobby)
	_swap(s)
	if message != "":
		s.error_label.text = message


func show_lobby(message: String = "") -> void:
	Net.request({"type": "leave_world"})
	var s := LobbyScreen.new()
	s.world_entered.connect(show_world)
	s.logout_requested.connect(func() -> void:
		Net.logout()
		show_login())
	_swap(s)
	if message != "":
		s.error_label.text = message


func show_world(world: Dictionary) -> void:
	var s := WorldScreen.new()
	s.world = world
	s.exit_requested.connect(show_lobby)
	s.kicked.connect(show_lobby)
	s.session_ended.connect(func(reason: String) -> void:
		Net.logout()
		show_login(reason))
	_swap(s)


func _swap(screen: Control) -> void:
	if current:
		current.queue_free()
	current = screen
	add_child(screen)


## Android back button: World -> Lobby, Lobby -> Login, Login -> quit.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if current is WorldScreen:
		show_lobby()
	elif current is LobbyScreen:
		Net.logout()
		show_login()
	else:
		get_tree().quit()
