extends Node
## Sounds made in code (autoload Sfx): chimes, ticks, thuds, whooshes and a
## looping hiss for the beam, synthesized once at start. No sound files.

const RATE := 22050

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _beam: AudioStreamPlayer
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_streams["catch"] = _tones([880.0, 1320.0], 0.07, 0.35)
	_streams["catch_rare"] = _tones([880.0, 1175.0, 1568.0, 2093.0], 0.06, 0.4)
	_streams["tick"] = _tones([1800.0], 0.025, 0.25)
	_streams["land"] = _tones([440.0, 330.0], 0.06, 0.45)
	_streams["hand"] = _tones([523.0, 659.0, 784.0, 1047.0, 1319.0], 0.08, 0.4)
	_streams["jackpot"] = _tones([523.0, 659.0, 784.0, 1047.0, 784.0, 1047.0, 1319.0, 1568.0], 0.09, 0.45)
	_streams["nothing"] = _tones([300.0, 220.0], 0.12, 0.3)
	_streams["hurt"] = _thud(90.0, 0.25, 0.6)
	_streams["slam"] = _thud(55.0, 0.6, 0.8)
	_streams["orb"] = _sweep(300.0, 900.0, 0.18, 0.35)
	_streams["conjure"] = _sweep(600.0, 1200.0, 0.1, 0.2)
	_streams["surge"] = _noise(0.3, 0.35, true)
	_streams["slap"] = _thud(140.0, 0.15, 0.5)
	_streams["kill"] = _tones([1200.0], 0.02, 0.08)
	_streams["coin"] = _tones([1568.0, 2093.0], 0.05, 0.3)
	_streams["click"] = _tones([1000.0], 0.03, 0.25)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_beam = AudioStreamPlayer.new()
	var hiss := _noise(1.0, 0.18, false)
	hiss.loop_mode = AudioStreamWAV.LOOP_FORWARD
	hiss.loop_end = RATE
	_beam.stream = hiss
	add_child(_beam)


func play(name: String, pitch := 1.0) -> void:
	if not _streams.has(name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = pitch
	p.play()


func beam(on: bool) -> void:
	if on and not _beam.playing:
		_beam.play()
	elif not on and _beam.playing:
		_beam.stop()


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func _tones(freqs: Array, each: float, vol: float) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	for f in freqs:
		var n := int(each * RATE * 1.6)
		for i in n:
			var t := float(i) / RATE
			var env := exp(-t * 18.0) * minf(1.0, t * 400.0)
			s.append(sin(TAU * f * t) * env * vol + sin(TAU * f * 2.0 * t) * env * vol * 0.2)
		s.resize(s.size() - int(each * RATE * 0.6))
	return _wav(s)


func _thud(freq: float, length: float, vol: float) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	var phase := 0.0
	for i in int(length * RATE):
		var t := float(i) / RATE
		var f := freq * (1.0 - 0.5 * t / length)
		phase += TAU * f / RATE
		s.append((sin(phase) + randf_range(-0.3, 0.3) * exp(-t * 30.0)) * exp(-t * 6.0 / length) * vol)
	return _wav(s)


func _sweep(a: float, b: float, length: float, vol: float) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	var phase := 0.0
	for i in int(length * RATE):
		var t := float(i) / RATE
		phase += TAU * lerpf(a, b, t / length) / RATE
		s.append(sin(phase) * sin(PI * t / length) * vol)
	return _wav(s)


func _noise(length: float, vol: float, swell: bool) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	var last := 0.0
	for i in int(length * RATE):
		var t := float(i) / RATE
		last = lerpf(last, randf_range(-1.0, 1.0), 0.25)
		var env := sin(PI * t / length) if swell else 1.0
		s.append(last * env * vol)
	return _wav(s)
