extends Node2D
# Lantern Post, Phase 1: the wooden desk prototype. Greybox shapes, no art yet.
# Layout (1080x1920 portrait): window top 30%, desk middle 40%, tray bottom 30%.

const DESK_TOP := 576.0
const TRAY_TOP := 1344.0
const HOLD_TIME := 0.4 # seconds to heat the stamp
const TAP_SLOP := 14.0 # px of movement before a press counts as a drag
const PARCEL_HOME := Vector2(540, 900)
const PARCEL_SIZE := Vector2(300, 220)

var RECIPIENTS := [
	{"name": "Sailor Otter", "color": Color("#4fa3c7"), "tone": 659.0, "hint": "smells like sea salt"},
	{"name": "Moon Hare", "color": Color("#c9b6ff"), "tone": 784.0, "hint": "smells of moonlight"},
	{"name": "Ember Fox", "color": Color("#ff8f5a"), "tone": 523.0, "hint": "smells of cinnamon"},
]
var PAPERS := [Color("#e8d3a8"), Color("#9ed9b0")]
var KRAFT := Color("#b98a57")

var cubbies: Array[Rect2] = []
var swatches: Array[Rect2] = []
var stamp_rect := Rect2(780, 1400, 200, 200)

var parcel := {}
var drag := {}
var stamp_hold := 0.0
var holding_stamp := false
var cam_shake := 0.0
var sway_t := 0.0
var score := 0
var message := ""
var message_t := 0.0
var particles: Array = []
var sounds: Array[AudioStreamPlayer] = [] # one chime per recipient
var pop_player: AudioStreamPlayer
var crinkle_player: AudioStreamPlayer


func _ready() -> void:
	for i in 3:
		cubbies.append(Rect2(60 + i * 340, 150, 280, 180))
	for i in PAPERS.size():
		swatches.append(Rect2(120 + i * 300, 1400, 220, 200))
	for r in RECIPIENTS:
		sounds.append(_player(_wav(0.7, func(t: float) -> float: return sin(TAU * r["tone"] * t) * exp(-t * 5.0))))
	pop_player = _player(_wav(0.25, func(t: float) -> float: return sin(TAU * 330.0 * t) * exp(-t * 14.0)))
	crinkle_player = _player(_wav(0.3, func(t: float) -> float: return randf_range(-1.0, 1.0) * exp(-t * 18.0)))
	drag = _drag("", -1, Vector2.ZERO, Vector2.ZERO)
	_new_parcel()


func _process(delta: float) -> void:
	sway_t += delta
	cam_shake = maxf(0.0, cam_shake - delta * 2.5)
	message_t = maxf(0.0, message_t - delta)
	if parcel["shake"] > 0.0:
		parcel["shake"] = maxf(0.0, parcel["shake"] - delta * 1.4)
	if holding_stamp:
		stamp_hold += delta
	for p in particles:
		p["life"] -= delta
		p["pos"] = p["pos"] + p["vel"] * delta
		p["vel"] = p["vel"] * 0.96
	particles = particles.filter(func(p): return p["life"] > 0.0)
	queue_redraw()


# ---- Input ----------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_on_press(event.position)
		else:
			_on_release(event.position)
	elif event is InputEventMouseMotion and drag["kind"] != "":
		_on_drag(event.position)


func _on_press(p: Vector2) -> void:
	if stamp_rect.has_point(p):
		drag = _drag("stamp", -1, p, Vector2.ZERO)
		holding_stamp = true
		stamp_hold = 0.0
		return
	for i in swatches.size():
		if swatches[i].has_point(p):
			drag = _drag("paper", i, p, Vector2.ZERO)
			return
	if _parcel_rect().has_point(p):
		drag = _drag("parcel", -1, p, parcel["pos"] - p)


func _on_drag(p: Vector2) -> void:
	drag["pos"] = p
	if p.distance_to(drag["start"]) > TAP_SLOP:
		drag["moved"] = true
	if drag["kind"] == "parcel" and drag["moved"]:
		parcel["pos"] = p + drag["offset"]


func _on_release(p: Vector2) -> void:
	if drag["kind"] == "":
		return
	var kind: String = drag["kind"]
	var idx: int = drag["index"]
	var moved: bool = drag["moved"]
	drag = _drag("", -1, p, Vector2.ZERO)
	match kind:
		"stamp":
			holding_stamp = false
			var hot := stamp_hold >= HOLD_TIME
			stamp_hold = 0.0
			if _parcel_rect().has_point(p):
				if hot:
					try_seal()
				else:
					_say("Hold the stamp to heat the wax")
		"paper":
			if _parcel_rect().has_point(p):
				try_wrap(PAPERS[idx])
		"parcel":
			if not moved:
				_shake()
				return
			var c := _cubby_at(p)
			if c >= 0:
				try_deliver(c)
			else:
				parcel["pos"] = PARCEL_HOME


# ---- Actions (public so tests can call them directly) ---------------------

func try_wrap(paper: Color) -> bool:
	if parcel["wrapped"]:
		_say("Already wrapped")
		return false
	parcel["wrapped"] = true
	parcel["paper"] = paper
	crinkle_player.play()
	_say("Wrapped")
	return true


func try_seal() -> bool:
	if not parcel["wrapped"]:
		_say("Wrap it first")
		return false
	if parcel["sealed"]:
		return false
	parcel["sealed"] = true
	_burst(_parcel_rect().get_center(), Color("#ff6a4d"), 14)
	pop_player.play()
	cam_shake = 0.5
	Input.vibrate_handheld(40)
	_say("Sealed")
	return true


func try_deliver(cubby: int) -> bool:
	if not parcel["sealed"]:
		parcel["pos"] = PARCEL_HOME
		_say("Seal it before sending")
		return false
	if cubby != parcel["recipient"]:
		# No fail state: the parcel slides back with a hint.
		parcel["pos"] = PARCEL_HOME
		_say("Ooh, %s. Try the next cubby over!" % RECIPIENTS[parcel["recipient"]]["hint"])
		return false
	score += 1
	_burst(cubbies[cubby].get_center(), RECIPIENTS[cubby]["color"], 24)
	sounds[cubby].play()
	cam_shake = 0.3
	Input.vibrate_handheld(30)
	_say("Delivered to %s!" % RECIPIENTS[cubby]["name"])
	_new_parcel()
	return true


# ---- Helpers --------------------------------------------------------------

func _new_parcel() -> void:
	parcel = {
		"recipient": randi() % RECIPIENTS.size(),
		"wrapped": false,
		"paper": PAPERS[0],
		"sealed": false,
		"pos": PARCEL_HOME,
		"shake": 0.0,
	}


func _shake() -> void:
	parcel["shake"] = 1.0
	sounds[parcel["recipient"]].play()
	Input.vibrate_handheld(20)
	_say("*rattle*")


func _drag(kind: String, index: int, p: Vector2, offset: Vector2) -> Dictionary:
	return {"kind": kind, "index": index, "offset": offset, "start": p, "pos": p, "moved": false}


func _parcel_rect() -> Rect2:
	return Rect2(parcel["pos"] - PARCEL_SIZE / 2.0, PARCEL_SIZE)


func _cubby_at(p: Vector2) -> int:
	for i in cubbies.size():
		if cubbies[i].has_point(p):
			return i
	return -1


func _say(text: String) -> void:
	message = text
	message_t = 2.5


func _burst(at: Vector2, color: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		var speed := randf_range(120.0, 380.0)
		particles.append({"pos": at, "vel": Vector2(cos(a), sin(a)) * speed, "life": 0.8, "color": color})


func _player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	return p


# Builds a short 16-bit mono sound from a function of time (seconds).
func _wav(seconds: float, fn: Callable) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * seconds)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := int(clampf(fn.call(float(i) / rate), -1.0, 1.0) * 32000.0)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


# ---- Drawing --------------------------------------------------------------

func _draw() -> void:
	# Camera shake applies to everything drawn.
	draw_set_transform(Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * cam_shake * 10.0)
	_draw_window()
	_draw_desk()
	_draw_cubbies()
	_draw_tray()
	_draw_parcel()
	_draw_particles()
	if drag["kind"] == "paper":
		var r := Rect2(drag["pos"] - Vector2(110, 100), Vector2(220, 200))
		draw_rect(r, PAPERS[drag["index"]])
		draw_rect(r, Color("#5a4630"), false, 4.0)
	if message_t > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(60, 640), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1, 1, 1, minf(1.0, message_t)))
	draw_string(ThemeDB.fallback_font, Vector2(60, 1880), "Delivered: %d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color("#f2e6d0"))


func _draw_window() -> void:
	draw_rect(Rect2(0, 0, 1080, DESK_TOP), Color("#141a33"))
	# Moon drifts with the train sway.
	var sway := sin(sway_t * 0.8) * 10.0
	draw_circle(Vector2(860 + sway, 90), 42, Color("#f7eed2"))
	# Lake and hills move the other way, like scenery passing a window.
	var drift := cos(sway_t * 0.8) * 14.0
	draw_rect(Rect2(0, 430, 1080, 146), Color("#1f3c5c"))
	for i in 4:
		draw_circle(Vector2(120 + i * 280 + drift, 430), 120, Color("#23314f"))
	# Glowing mushrooms.
	for i in 5:
		draw_circle(Vector2(150 + i * 200 + drift * 1.5, 470), 9, Color("#7ff5d0"))
	draw_rect(Rect2(20, 20, 1040, DESK_TOP - 40), Color("#5b3f2a"), false, 12.0)


func _draw_desk() -> void:
	draw_rect(Rect2(0, DESK_TOP, 1080, TRAY_TOP - DESK_TOP), Color("#6b4a2f"))
	var y := DESK_TOP
	while y < TRAY_TOP:
		draw_line(Vector2(0, y), Vector2(1080, y), Color("#5a3d26"), 2.0)
		y += 48.0
	# Lantern glow in the corner.
	draw_circle(Vector2(980, 660), 110, Color(1.0, 0.8, 0.4, 0.12))
	draw_circle(Vector2(980, 660), 36, Color("#ffd27a"))


func _draw_cubbies() -> void:
	for i in cubbies.size():
		var r: Rect2 = cubbies[i]
		draw_rect(r, Color("#3d2a1c"))
		draw_rect(r, Color("#8a6444"), false, 6.0)
		draw_rect(Rect2(r.position + Vector2(20, 20), Vector2(r.size.x - 40, 40)), RECIPIENTS[i]["color"])
		draw_string(ThemeDB.fallback_font, r.position + Vector2(20, 130), RECIPIENTS[i]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#f2e6d0"))
		if drag["kind"] == "parcel" and drag["moved"] and r.has_point(drag["pos"]):
			draw_rect(r, Color("#ffd76a"), false, 8.0)


func _draw_tray() -> void:
	draw_rect(Rect2(0, TRAY_TOP, 1080, 1920 - TRAY_TOP), Color("#2d1f15"))
	for i in swatches.size():
		draw_rect(swatches[i], PAPERS[i])
		draw_rect(swatches[i], Color("#5a4630"), false, 4.0)
	# Stamp: warms from brass-red to hot orange while held.
	var heat := clampf(stamp_hold / HOLD_TIME, 0.0, 1.0)
	var c := stamp_rect.get_center()
	draw_rect(Rect2(c.x - 14, c.y - 130, 28, 80), Color("#c9a24a"))
	draw_circle(c, 80, Color("#b03a2e").lerp(Color("#ff6a4d"), heat))


func _draw_parcel() -> void:
	var r := _parcel_rect()
	r.position.x += sin(sway_t * 55.0) * parcel["shake"] * 18.0
	var body: Color = parcel["paper"] if parcel["wrapped"] else KRAFT
	draw_rect(r, body)
	draw_rect(r, body.darkened(0.3), false, 4.0)
	# Recipient tag stripe.
	draw_rect(Rect2(r.position.x + 40, r.position.y + 20, 80, 36), RECIPIENTS[parcel["recipient"]]["color"])
	if parcel["wrapped"]:
		draw_rect(Rect2(r.position.x + r.size.x / 2.0 - 6, r.position.y, 12, r.size.y), Color("#f2e6d0"))
	if parcel["sealed"]:
		var center := r.get_center()
		draw_circle(center, 26, Color("#b03a2e"))
		draw_circle(center, 10, Color("#ff9a7a"))


func _draw_particles() -> void:
	for p in particles:
		var col: Color = p["color"]
		col.a = clampf(p["life"], 0.0, 1.0)
		draw_circle(p["pos"], 7.0 * minf(1.0, p["life"] * 1.5), col)
