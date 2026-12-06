class_name Sfx
extends Node
## All sound is synthesised at start-up into AudioStreamWAV buffers (no audio files):
## short effects plus a looping waltz in 3/4 built on the Nutcracker's march motif.

const SR := 22050
var streams := {}
var pool: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer
var next := 0
# music: a background playlist (the user's Christmas mix) plus mood loops for tense / mysterious moments,
# cross-faded on their own "Music" bus so the player can set the music level apart from the sounds
const TRACKS := {"playlist": "res://music/playlist.ogg", "mystery": "res://music/mystery.ogg", "battle": "res://music/battle.ogg", "boss": "res://music/boss.ogg"}
const TRACK_DB := {"playlist": 0.0, "mystery": 6.0, "battle": 1.0, "boss": -4.5}
const PLAYLIST_STARTS := [0.0, 131.0, 386.0, 514.0, 686.0, 948.0, 1223.0, 1363.0, 1535.0, 1689.0, 1890.0, 2067.0]
var mplayers: Array[AudioStreamPlayer] = []
var mcur := 0
var mood_name := ""
var music_bus := 0
var duck := 0.0
var duck_want := 0.0


func _ready() -> void:
	var defs := {
		"throw": func(b): _noise(b, 0.12, 0.22, 2600); _tone(b, 420, 0.1, "sine", 0.05, 1.9),
		"splat": func(b): _noise(b, 0.14, 0.3, 1100),
		"thud": func(b): _noise(b, 0.16, 0.32, 700); _tone(b, 120, 0.12, "sine", 0.12, 0.6),
		"freeze": func(b):
			for i in 3: _tone(b, [1568, 2093, 2637][i], 0.25, "triangle", 0.08, 1.0, i * 0.05)
			_noise(b, 0.3, 0.15, 5000),
		"thaw": func(b): _noise(b, 0.35, 0.12, 3000); _tone(b, 1800, 0.3, "triangle", 0.04, 0.5),
		"hitme": func(b): _tone(b, 200, 0.3, "sawtooth", 0.12, 0.5); _noise(b, 0.4, 0.25, 3000),
		"scoop": func(b): _noise(b, 0.1, 0.16, 900); _noise(b, 0.06, 0.08, 2400, 0.05),
		"pat": func(b): _noise(b, 0.09, 0.32, 520); _tone(b, 95, 0.08, "sine", 0.16, 0.7),
		"build_start": func(b): _noise(b, 0.25, 0.22, 600); _tone(b, 110, 0.2, "sine", 0.12, 0.6),
		"marker": func(b): _tone(b, 1200, 0.06, "square", 0.06),
		"tick": func(b): _tone(b, 1500, 0.05, "triangle", 0.06); _tone(b, 2250, 0.06, "triangle", 0.04, 1.0, 0.05),
		"deny": func(b): _tone(b, 180, 0.12, "square", 0.05, 0.9); _tone(b, 150, 0.14, "square", 0.05, 0.9, 0.09),
		"charge": func(b): _tone(b, 300, 0.25, "sine", 0.03, 1.6),
		"jump": func(b): _noise(b, 0.08, 0.1, 1500),
		"land": func(b): _noise(b, 0.12, 0.18, 700),
		"go": func(b):
			for i in 4: _tone(b, [659, 784, 988, 1319][i], 0.2, "triangle", 0.14, 1.0, i * 0.08),
		"beep": func(b): _tone(b, 660, 0.12, "triangle", 0.12),
		"win": func(b):
			for i in 5: _tone(b, [523, 659, 784, 1047, 1319][i], 0.35, "triangle", 0.18, 1.0, i * 0.12),
		"lose": func(b):
			for i in 4: _tone(b, [392, 330, 262, 196][i], 0.4, "triangle", 0.18, 1.0, i * 0.2),
		"wind": func(b): _noise(b, 4.0, 0.1, 600, 0.0, 0.8),
		"click": func(b): _tone(b, 880, 0.04, "triangle", 0.07); _noise(b, 0.03, 0.05, 4000),
		"hover": func(b): _tone(b, 1320, 0.03, "sine", 0.025),
		"ach": func(b):
			for i in 3: _tone(b, [784, 1175, 1568][i], 0.5, "sine", 0.1, 1.0, i * 0.09)
			_tone(b, 2349, 0.6, "triangle", 0.03, 1.0, 0.27),
		"coin": func(b): _tone(b, 1976, 0.08, "triangle", 0.06); _tone(b, 2637, 0.16, "sine", 0.05, 1.0, 0.045),
		"buy": func(b):
			_noise(b, 0.08, 0.1, 3500)
			for i in 4: _tone(b, [1047, 1319, 1568, 2093][i], 0.3, "triangle", 0.09, 1.0, 0.04 + i * 0.06)
			for i in 6: _tone(b, 2637 + i * 180, 0.07, "sine", 0.03, 1.0, 0.3 + i * 0.045),
		"whoosh": func(b): _noise(b, 0.35, 0.07, 1400, 0.0, 1.0),
		"tab": func(b): _tone(b, 1100, 0.035, "triangle", 0.05); _noise(b, 0.02, 0.04, 5000),
		"open": func(b): _tone(b, 523, 0.12, "sine", 0.06, 1.5); _tone(b, 1047, 0.1, "triangle", 0.03, 1.0, 0.05),
		"close": func(b): _tone(b, 784, 0.12, "sine", 0.05, 0.65),
		"chest_shake": func(b):
			for i in 5: _noise(b, 0.07, 0.22, 650, i * 0.13); _tone(b, 140, 0.06, "sine", 0.1, 0.8, i * 0.13),
		"chest_open": func(b):
			_noise(b, 0.25, 0.25, 900); _tone(b, 90, 0.3, "sine", 0.2, 0.6)
			for i in 6: _tone(b, [784, 988, 1175, 1568, 1976, 2349][i], 0.7, "sine", 0.07, 1.0, 0.12 + i * 0.07)
			_noise(b, 0.8, 0.05, 7000, 0.15, 1.0),
		"slam": func(b): _noise(b, 0.7, 0.5, 260); _tone(b, 70, 0.6, "sine", 0.3, 0.5); _noise(b, 0.5, 0.12, 2400, 0.05),
		"lights": func(b):
			for i in 8: _tone(b, [1047, 1319, 1568, 2093, 1568, 2093, 2637, 3136][i], 0.6, "sine", 0.07, 1.0, i * 0.09)
			_noise(b, 1.2, 0.04, 8000, 0.1, 1.0),
		"boss": func(b): _tone(b, 110, 1.4, "sawtooth", 0.12, 0.85); _tone(b, 82, 1.4, "sawtooth", 0.1, 0.9, 0.1); _noise(b, 1.2, 0.1, 500, 0.0, 0.6),
		"warm": func(b): _noise(b, 0.6, 0.06, 1800, 0.0, 0.7); _tone(b, 660, 0.5, "sine", 0.03, 1.3),
		"magic": func(b):
			for i in 16: _tone(b, [523, 659, 784, 1047, 1319, 1568, 2093, 1568, 1319, 1568, 2093, 2637, 2093, 2637, 3136, 4186][i], 1.2, "sine", 0.05, 1.0, i * 0.15)
			_noise(b, 3.0, 0.03, 9000, 0.0, 1.0),
		"gift": func(b):
			for i in 4: _tone(b, [1319, 1568, 2093, 2637][i], 0.35, "sine", 0.08, 1.0, i * 0.06)
			_noise(b, 0.3, 0.04, 7000, 0.05, 1.0),
		"talk": func(b): _tone(b, 520, 0.05, "triangle", 0.03); _tone(b, 780, 0.05, "triangle", 0.025, 1.0, 0.05),
	}
	var lens := {"magic": 3.6, "gift": 0.7, "talk": 0.15, "slam": 0.8, "lights": 1.6, "boss": 1.6, "warm": 0.7, "buy": 0.8, "chest_shake": 0.8, "chest_open": 1.3, "ach": 1.0, "wind": 4.2, "win": 1.2, "lose": 1.3, "go": 0.6}
	for k in defs:
		var buf := PackedFloat32Array(); buf.resize(int(SR * lens.get(k, 0.6)))
		defs[k].call(buf)
		streams[k] = _wav(buf, false)
	for i in 10:
		var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	AudioServer.add_bus(); music_bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(music_bus, "Music"); AudioServer.set_bus_send(music_bus, "Master")
	for i in 2:
		var mp := AudioStreamPlayer.new(); mp.bus = "Music"; mp.volume_db = -80.0
		# web: stream through the mixer instead of the default "sample" mode, which would decode
		# the whole 38-minute playlist into one browser buffer (~0.9 GB) and silently fail
		mp.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(mp); mplayers.append(mp)
		mp.finished.connect(_on_music_end.bind(mp))
	music_player = mplayers[0]
	apply_volume()
	preload_tracks.call_deferred()


func apply_volume() -> void:
	var v: float = 0.0 if G.settings["mute"] else G.settings["vol"] / 100.0
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
	_music_bus_db()


func _music_bus_db() -> void:
	var m: float = float(G.settings.get("music", 35)) / 100.0
	AudioServer.set_bus_volume_db(music_bus, linear_to_db(maxf(m, 0.0001)) - duck * 7.0)


func play(n: String, v := 1.0) -> void:
	if not streams.has(n) or v < 0.02: return
	var p := pool[next]; next = (next + 1) % pool.size()
	p.stream = streams[n]; p.volume_db = linear_to_db(v); p.pitch_scale = randf_range(0.94, 1.06) if n in ["splat", "pat", "scoop", "throw", "thud"] else 1.0
	p.play()


func music(on: bool) -> void:
	## old switch: on = the festive playlist (unless a mood is already playing), off = keep the playlist going quietly
	if on and mood_name == "": mood("playlist")
	elif not on and mood_name != "playlist": mood("playlist")


var _tracks := {}
func _track(n: String) -> AudioStream:
	## v42: every track is loaded once and kept — load() at a mood change (the 11 MB finale playlist, the 2.6 MB
	## opening theme) used to stall the game for a moment right when the story starts and when it ends
	if not _tracks.has(n):
		var path: String = TRACKS[n]
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_tracks[n] = ResourceLoader.load_threaded_get(path)
		else:
			_tracks[n] = load(path)
	return _tracks[n]


func preload_tracks() -> void:
	## asked for in the background while the menu / comic is up
	for n in TRACKS:
		if not _tracks.has(n): ResourceLoader.load_threaded_request(TRACKS[n])


func mood(n: String, fade := 1.6) -> void:
	## cross-fade to a track ("" = silence)
	if n == mood_name: return
	mood_name = n
	var old := mplayers[mcur]
	if old.playing:
		var tw := create_tween(); tw.tween_property(old, "volume_db", -60.0, fade); tw.tween_callback(old.stop)
	if n == "": return
	mcur = 1 - mcur
	var p := mplayers[mcur]
	var st = _track(n)
	if st is AudioStreamOggVorbis: (st as AudioStreamOggVorbis).loop = n != "playlist"
	p.stream = st; p.volume_db = -40.0
	var at := 0.0
	if n == "playlist": at = PLAYLIST_STARTS[randi() % PLAYLIST_STARTS.size()]
	p.play(at)
	var tw2 := create_tween(); tw2.tween_property(p, "volume_db", TRACK_DB[n], fade).set_trans(Tween.TRANS_SINE)


func _on_music_end(p: AudioStreamPlayer) -> void:
	if p == mplayers[mcur] and mood_name == "playlist": p.play(0.0)


func set_duck(on: bool) -> void:
	## dialogue: the music steps back a little
	duck_want = 1.0 if on else 0.0


func _process(dt: float) -> void:
	if absf(duck - duck_want) > 0.001:
		duck = move_toward(duck, duck_want, dt * 1.5); _music_bus_db()


# ---------------------------------------------------------------- synthesis
func _tone(b: PackedFloat32Array, f: float, dur: float, type: String, vol: float, slide := 1.0, delay := 0.0) -> void:
	var i0 := int(delay * SR); var n := int(dur * SR)
	var ph := 0.0
	for i in n:
		var j := i0 + i
		if j >= b.size(): break
		var t := float(i) / n
		var fr := f * pow(slide, t)
		ph += fr / SR
		var x := ph - floorf(ph)
		var s := 0.0
		match type:
			"sine": s = sin(TAU * x)
			"square": s = 1.0 if x < 0.5 else -1.0
			"triangle": s = 4.0 * absf(x - 0.5) - 1.0
			"sawtooth": s = 2.0 * x - 1.0
		var env := vol * pow(0.0005 / vol, t) if vol > 0.0005 else 0.0
		env *= minf(1.0, i / 60.0)
		b[j] += s * env


func _noise(b: PackedFloat32Array, dur: float, vol: float, freq: float, delay := 0.0, swell := 0.0) -> void:
	var i0 := int(delay * SR); var n := int(dur * SR)
	var a := 1.0 - exp(-TAU * freq / SR)
	var y := 0.0
	for i in n:
		var j := i0 + i
		if j >= b.size(): break
		var t := float(i) / n
		y += a * (randf() * 2.0 - 1.0 - y)
		var env := vol * pow(0.0005 / vol, t)
		if swell > 0.0: env = vol * sin(PI * t) * (0.7 + 0.3 * sin(t * 23.0))
		b[j] += y * env * (1.0 + a)


func _music() -> AudioStreamWAV:
	var MEL := [64, 67, 71, 72, 71, 67, 69, 66, 62, 64, 0, 0, 64, 67, 71, 76, 74, 72, 71, 69, 66, 67, 0, 0,
		72, 71, 69, 71, 69, 67, 69, 67, 66, 64, 66, 67, 69, 72, 71, 69, 67, 66, 64, 0, 0, 0, 0, 0]
	var ROOTS := [40, 36, 38, 40, 40, 36, 35, 40, 33, 40, 38, 40, 33, 35, 40, 40]
	var beat := 60.0 / 176.0
	var buf := PackedFloat32Array(); buf.resize(int(SR * beat * MEL.size()) + 10)
	for i in MEL.size():
		var d := i * beat
		if MEL[i] > 0: _tone_soft(buf, _midi(MEL[i]), beat * 0.9, 0.05, d, true)
		var r: int = ROOTS[i / 3]
		var bt := i % 3
		if bt == 0: _tone_soft(buf, _midi(r), beat * 0.9, 0.09, d, false)
		else: _tone_soft(buf, _midi(r + (19 if bt == 1 else 24)), beat * 0.4, 0.028, d, false)
	return _wav(buf, true)


func _tone_soft(b: PackedFloat32Array, f: float, dur: float, vol: float, delay: float, tri: bool) -> void:
	var i0 := int(delay * SR); var n := int(dur * SR)
	for i in n:
		var j := i0 + i
		if j >= b.size(): break
		var t := float(i) / n
		var x := fmod(f * i / SR, 1.0)
		var s := (4.0 * absf(x - 0.5) - 1.0) if tri else sin(TAU * x)
		b[j] += s * vol * pow(0.01, t) * minf(1.0, i / 80.0)


func _midi(n: int) -> float:
	return 440.0 * pow(2.0, (n - 69) / 12.0)


func _wav(buf: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray(); data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = SR; w.stereo = false; w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = buf.size()
	return w
