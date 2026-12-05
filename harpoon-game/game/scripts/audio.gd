extends Node
## Procedural sound + music. All sounds are synthesized in code (no asset files).
## Global access: Audio.sfx("pop"). One instance lives under main and registers itself.

const RATE := 22050

static var inst: Node = null

var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _bank := {}
var _music: AudioStreamPlayer
var _muted := false


func _ready() -> void:
	inst = self
	for i in 8:
		var pl := AudioStreamPlayer.new()
		pl.bus = "Master"
		add_child(pl)
		_pool.append(pl)
	_bank["pop"] = _wav(_tone(520, 760, 0.12, 0.6, "sine"))
	_bank["catch"] = _wav(_seq([[440, 0.07], [660, 0.1]], "tri", 0.5))
	_bank["splash"] = _wav(_noise(0.3, 0.55, 2600))
	_bank["cut"] = _wav(_noise(0.05, 0.9, 5000), -6.0)
	_bank["cash"] = _wav(_seq([[784, 0.08], [1047, 0.14]], "square", 0.35), -3.0)
	_bank["upgrade"] = _wav(_seq([[523, 0.09], [659, 0.09], [784, 0.16]], "tri", 0.5))
	_bank["boss"] = _wav(_tone(150, 70, 0.55, 0.9, "saw"), 0.0)
	_bank["win"] = _wav(_seq([[523, 0.1], [659, 0.1], [784, 0.1], [1047, 0.26]], "tri", 0.5))
	_music = AudioStreamPlayer.new()
	_music.bus = "Master"
	_music.volume_db = -16.0
	_music.stream = _make_music()
	add_child(_music)
	_music.play()


static func sfx(name: String) -> void:
	if inst != null:
		inst._play(name)


static func set_muted(m: bool) -> void:
	if inst != null:
		inst._muted = m
		inst._music.stream_paused = m


func _play(name: String) -> void:
	if _muted or not _bank.has(name):
		return
	var pl := _pool[_next]
	_next = (_next + 1) % _pool.size()
	pl.stream = _bank[name]
	pl.pitch_scale = randf_range(0.96, 1.05)
	pl.play()


# ---------------------------------------------------------------- synthesis

func _wave(kind: String, phase: float) -> float:
	match kind:
		"square":
			return 1.0 if fmod(phase, TAU) < PI else -1.0
		"saw":
			return fmod(phase, TAU) / PI - 1.0
		"tri":
			var t := fmod(phase, TAU) / TAU
			return 4.0 * absf(t - 0.5) - 1.0
		_:
			return sin(phase)


## A single tone that glides from f0 to f1 over dur seconds, with exponential decay.
func _tone(f0: float, f1: float, dur: float, decay: float, kind: String) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		var f: float = lerp(f0, f1, t)
		phase += TAU * f / RATE
		var env := pow(1.0 - t, decay * 3.0)
		out[i] = _wave(kind, phase) * env
	return out


## A sequence of [freq, duration] notes played back to back.
func _seq(notes: Array, kind: String, decay: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for note: Array in notes:
		out.append_array(_tone(note[0], note[0], note[1], decay, kind))
	return out


## A decaying noise burst with a crude one-pole low-pass (cutoff in Hz-ish).
func _noise(dur: float, decay: float, cutoff: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	var a := clampf(cutoff / RATE, 0.02, 1.0)
	for i in n:
		var t := float(i) / n
		var white := randf() * 2.0 - 1.0
		prev = lerp(prev, white, a)
		out[i] = prev * pow(1.0 - t, decay * 3.0)
	return out


func _make_music() -> AudioStreamWAV:
	# A gentle looping bass + pentatonic lead, a few bars long.
	var bass := [131.0, 131.0, 165.0, 196.0]       # C3 C3 E3 G3
	var lead := [523.0, 659.0, 784.0, 659.0, 587.0, 494.0, 440.0, 523.0]  # C5 E5 G5 E5 D5 B4 A4 C5
	var beat := 0.32
	var out := PackedFloat32Array()
	for bar in 4:
		for step in 8:
			var seg := PackedFloat32Array()
			seg.resize(int(beat * RATE))
			var bf: float = bass[step % bass.size()]
			var lf: float = lead[(bar * 2 + step) % lead.size()]
			var bphase := 0.0
			var lphase := 0.0
			for i in seg.size():
				var t := float(i) / seg.size()
				bphase += TAU * bf / RATE
				lphase += TAU * lf / RATE
				var benv := 0.28 * pow(1.0 - t, 0.6)
				var lenv := 0.18 * pow(1.0 - t, 1.2)
				seg[i] = _wave("tri", bphase) * benv + _wave("sine", lphase) * lenv
			out.append_array(seg)
	var stream := _wav(out)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = out.size()
	return stream


## Pack float samples (-1..1) into a 16-bit mono AudioStreamWAV.
func _wav(samples: PackedFloat32Array, volume_db := -4.0) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		if v < 0:
			v += 65536
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	return s
