class_name VoiceSynth
extends RefCounted
## Procedural voices. Nobody is recorded yet, so everybody's voice is built here:
## two formants over a buzzing source, with breath on top, from the person's
## voice tag ("bass_plum", "alto_smoke"). Real recordings, when they exist,
## are played instead (see Sound.voice); this is what stands in until then.

const RATE: int = 22050

## register -> base pitch in hertz
const REGISTER: Dictionary = {"bass": 96.0, "baritone": 116.0, "tenor": 138.0, "alto": 196.0, "mezzo": 214.0, "soprano": 248.0}
## colour -> [first formant, second formant, breath, buzz, how long a syllable runs]
const COLOUR: Dictionary = {
	"plum": [520.0, 1080.0, 0.05, 0.55, 1.15], "soft": [460.0, 1180.0, 0.16, 0.22, 1.0],
	"smooth": [500.0, 1320.0, 0.07, 0.3, 1.05], "dry": [540.0, 1500.0, 0.05, 0.4, 0.82],
	"tired": [430.0, 1020.0, 0.2, 0.26, 1.2], "grand": [560.0, 1240.0, 0.04, 0.5, 1.2],
	"smoke": [470.0, 1140.0, 0.3, 0.42, 1.05], "gravel": [430.0, 980.0, 0.26, 0.7, 1.0],
	"young": [600.0, 1760.0, 0.1, 0.26, 0.9], "bright": [640.0, 1820.0, 0.07, 0.34, 0.92],
	"neat": [560.0, 1620.0, 0.05, 0.3, 0.85], "low": [420.0, 960.0, 0.08, 0.38, 1.1],
	"warm": [500.0, 1120.0, 0.08, 0.34, 1.1], "brisk": [580.0, 1540.0, 0.06, 0.34, 0.78],
	"quick": [600.0, 1680.0, 0.07, 0.3, 0.7], "firm": [520.0, 1300.0, 0.05, 0.45, 0.95],
	"loud": [560.0, 1420.0, 0.05, 0.6, 1.0], "wry": [520.0, 1380.0, 0.1, 0.32, 0.95],
	"precise": [580.0, 1660.0, 0.04, 0.28, 0.8], "paper": [500.0, 1460.0, 0.34, 0.18, 0.95],
}
## The five vowel shapes a syllable can land on, as multipliers on the formants.
const VOWELS: Array = [[0.72, 0.82], [1.0, 1.0], [1.26, 1.18], [0.86, 1.5], [1.1, 0.74]]

static var bank: Dictionary = {}


## Everything a voice tag means, with sensible stand-ins for anything unknown.
static func profile(tag: String, who: String) -> Dictionary:
	var bits: PackedStringArray = tag.split("_")
	var h: int = absi(hash(who))
	# Nobody written without a voice tag gets the same voice as everybody else:
	# their own name picks one, and a woman's part starts higher.
	var fem: bool = String(DB.people.get(who, {}).get("look", {}).get("sex", "m")) == "f"
	var fall: Array = (["alto", "mezzo", "alto", "soprano"] if fem else ["tenor", "baritone", "bass", "tenor"])
	var cols: Array = COLOUR.keys()
	var reg: String = bits[0] if bits.size() > 0 and REGISTER.has(bits[0]) else String(fall[h % fall.size()])
	var col: String = bits[1] if bits.size() > 1 and COLOUR.has(bits[1]) else String(cols[(h / 7) % cols.size()])
	var c: Array = COLOUR[col]
	# Two people with the same tag are still not the same person.
	var sway: float = float(hash(who) % 1000) / 1000.0
	return {
		"hz": REGISTER[reg] * (0.94 + 0.12 * sway),
		"f1": c[0] * (0.96 + 0.08 * sway), "f2": c[1] * (0.95 + 0.1 * (1.0 - sway)),
		"air": c[2], "buzz": c[3], "len": c[4] * (0.94 + 0.12 * sway),
	}


## One syllable, baked once and kept. step is the vowel, lift the intonation.
static func blip(p: Dictionary, step: int, lift: float) -> AudioStreamWAV:
	var key: String = "%.1f_%.0f_%.0f_%.2f_%.2f_%d_%.2f" % [p["hz"], p["f1"], p["f2"], p["air"], p["buzz"], step, lift]
	if bank.has(key):
		return bank[key]
	var secs: float = 0.115 * float(p["len"])
	var n: int = int(RATE * secs)
	var v: Array = VOWELS[step % VOWELS.size()]
	var f1: float = float(p["f1"]) * float(v[0])
	var f2: float = float(p["f2"]) * float(v[1])
	var air: float = float(p["air"])
	var buzz: float = float(p["buzz"])
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	var ph: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(key)
	var last: float = 0.0
	for i: int in n:
		var t: float = float(i) / float(n)
		# A syllable opens, holds, and falls away; the pitch slides with the line.
		var env: float = minf(t / 0.16, 1.0) * pow(1.0 - t, 1.1)
		var hz: float = float(p["hz"]) * (1.0 + lift * t * 0.22) * (1.0 + 0.012 * sin(t * 42.0))
		ph += hz / float(RATE)
		var saw: float = fposmod(ph, 1.0) * 2.0 - 1.0
		# Formants, as two resonances riding on the buzz.
		var s: float = sin(TAU * ph * roundf(f1 / hz)) * 0.6 + sin(TAU * ph * roundf(f2 / hz)) * 0.3
		s += saw * buzz * 0.35
		var noise: float = rng.randf_range(-1.0, 1.0)
		last = lerpf(last, noise, 0.4)
		s += last * air
		var val: int = clampi(int(s * env * 9000.0), -32000, 32000)
		data.encode_s16(i * 2, val)
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	bank[key] = w
	return w
