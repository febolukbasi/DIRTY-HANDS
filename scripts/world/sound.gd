extends Node
## Autoload "Sound". Music comes in stems so it can thin out; ambience is a set of loops.

var cache: Dictionary = {}
var stems: Dictionary = {}
var track: String = ""
var amb: Dictionary = {}
var tense: float = 0.0
var tense_goal: float = 0.0
var ducked: float = 0.0
var duck_goal: float = 0.0
var low: AudioEffectLowPassFilter
var narrow: float = 0.0
var narrow_goal: float = 0.0
var babble: int = 0
var next_creak: float = 20.0
var step_i: int = 0
var mix_t: float = 0.0
## How often a volume has been sent, for the tests.
var sent: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in ["Music", "FX", "Voice"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	low = AudioEffectLowPassFilter.new()
	low.cutoff_hz = 20000
	AudioServer.add_bus_effect(AudioServer.get_bus_index("FX"), low)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), low)
	# Nothing may ever jump out louder than this, whatever happens at once.
	var lim: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
	lim.ceiling_db = -3.0
	AudioServer.add_bus_effect(0, lim)


## The pause menu turns the world down, not off.
func hush(on: bool) -> void:
	for b: String in ["Music", "FX"]:
		var i: int = AudioServer.get_bus_index(b)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, Settings.g("vol_music" if b == "Music" else "vol_fx") * (0.35 if on else 1.0))))


func stream(n: String) -> AudioStream:
	if not cache.has(n):
		var s: AudioStream = null
		for e: String in ["ogg", "wav"]:
			var p: String = "res://assets/audio/%s.%s" % [n, e]
			if ResourceLoader.exists(p):
				s = load(p)
				break
		if s == null:
			push_warning("No sound '%s'" % n)
		cache[n] = s
	return cache[n]


func play(n: String, db: float = 0.0, pitch: float = 1.0, bus: String = "FX") -> void:
	var s: AudioStream = stream(n)
	if s == null or not is_inside_tree():
		return
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.97, 1.03)
	p.bus = bus
	if bus == "Voice":
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func step(kind: String) -> void:
	step_i = (step_i + randi_range(1, 2)) % 3
	play("step_%s_%d" % [kind, step_i], -13.0, randf_range(0.9, 1.08))


func _loop(n: String, bus: String) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	var s: AudioStream = stream(n)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	p.stream = s
	p.bus = bus
	p.volume_db = -60.0
	add_child(p)
	if s != null:
		p.play()
	return p


func music(n: String) -> void:
	if n == track:
		return
	track = n
	for k: String in stems:
		_fade_out(stems[k])
	stems.clear()
	if n == "" or stream("music_%s_bass" % n) == null:
		return
	for k: String in ["bass", "brush", "top"]:
		stems[k] = _loop("music_%s_%s" % [n, k], "Music")


func ambience(list: Array) -> void:
	for k: String in amb.keys():
		if not list.has(k):
			_fade_out(amb[k])
			amb.erase(k)
	for k: String in list:
		if not amb.has(k):
			amb[k] = _loop(k, "FX")


func _fade_out(p: AudioStreamPlayer) -> void:
	var t: Tween = create_tween()
	t.set_ignore_time_scale(true)
	t.tween_property(p, "volume_db", -60.0, 1.6)
	t.tween_callback(p.queue_free)


func tension(lie: float) -> void:
	tense_goal = lie


func duck(on: bool) -> void:
	duck_goal = 1.0 if on else 0.0


func focus(on: bool) -> void:
	narrow_goal = 1.0 if on else 0.0


## Real recordings win: res://assets/voice/<person>/<md5 of the line>.ogg. Otherwise a quiet murmur.
func voice(who: String, text: String, secs: float) -> void:
	babble += 1
	if who == "":
		return
	var path: String = "res://assets/voice/%s/%s.ogg" % [who, text.md5_text()]
	if ResourceLoader.exists(path):
		cache[path] = load(path)
		play(path, 0.0, 1.0, "Voice")
		return
	var kind: String = DB.people.get(who, {}).get("voice", "")
	var p: Dictionary = VoiceSynth.profile(kind, who)
	var mine: int = babble
	# One syllable to about every three and a half letters, and never faster than the line.
	var n: int = mini(int(text.length() / 3.4), int(secs / 0.14))
	var step: float = 0.13 * float(p["len"])
	var asked: bool = text.ends_with("?")
	for i: int in n:
		if mine != babble or not is_inside_tree():
			return
		var at: int = mini(int(i * 3.4), text.length() - 1)
		var ch: String = text.substr(at, 1)
		var part: float = float(i) / float(maxi(n - 1, 1))
		# Statements fall away; questions turn up at the end; commas lift a little.
		# Quantised, so the bank of baked syllables stays small.
		var lift: float = snappedf((0.5 * part if asked else -0.35 * part) + (0.12 if ch == "," else 0.0), 0.1)
		if not ch in [" ", ".", ",", "-", "?", "!", ";", ":"]:
			var w: AudioStreamWAV = VoiceSynth.blip(p, ch.unicode_at(0) % 5, lift)
			var pl: AudioStreamPlayer = AudioStreamPlayer.new()
			pl.stream = w
			pl.volume_db = -14.0 + randf_range(-1.5, 1.5)
			pl.pitch_scale = 1.0 + randf_range(-0.03, 0.03)
			pl.bus = "Voice"
			pl.process_mode = Node.PROCESS_MODE_PAUSABLE
			add_child(pl)
			pl.finished.connect(pl.queue_free)
			pl.play()
		# A full stop is worth a breath; a comma half of one.
		await get_tree().create_timer(step + (0.16 if ch in [".", "?", "!"] else (0.09 if ch in [",", ";", ":", "-"] else 0.0)), false).timeout


func _process(dt: float) -> void:
	var real: float = dt / maxf(Engine.time_scale, 0.01)
	tense = lerpf(tense, tense_goal, 1.0 - exp(-real * 1.6))
	ducked = lerpf(ducked, duck_goal, 1.0 - exp(-real * 2.0))
	narrow = lerpf(narrow, narrow_goal, 1.0 - exp(-real * 8.0))
	low.cutoff_hz = lerpf(20000.0, 520.0, sqrt(narrow))
	next_creak -= real
	if next_creak < 0.0 and not amb.is_empty():
		next_creak = randf_range(24.0, 70.0)
		play("creak", -22.0, randf_range(0.7, 1.2))
	mix_t += real
	if mix_t < 1.0 / 30.0:
		return
	real = mix_t
	mix_t = 0.0
	# Melody goes first, brushes next, the bass last.
	var cut: Dictionary = {"top": 0.05, "brush": 0.4, "bass": 0.75}
	for k: String in stems:
		var v: float = 1.0 - clampf((tense - float(cut[k])) * 4.0, 0.0, 1.0)
		var goal: float = lerpf(-46.0, -11.0 - 5.0 * ducked, v)
		_toward(stems[k], goal, real * 26.0)
	for k: String in amb:
		var goal: float = {"clock": -17.0, "neon": -30.0, "cold_hum": -24.0, "boiler": -21.0}.get(k, -12.0)
		_toward(amb[k], goal, real * 30.0)


## Only sends a volume that has really changed. Godot swaps out a small record for each one, and very rarely its sound thread
## reads that record as it goes (a crash seen twice in many hundreds of test runs, never on demand). So: thirty times a second at most, and never for nothing.
func _toward(p: AudioStreamPlayer, goal: float, step: float) -> void:
	var v: float = move_toward(p.volume_db, goal, step)
	if absf(v - p.volume_db) > 0.02:
		p.volume_db = v
		sent += 1
