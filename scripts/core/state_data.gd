class_name StateData
extends RefCounted
## Everything the game remembers. No nodes, so tests can run thousands of these.

signal cue(name: String)
signal noted(id: String)
signal finished(outcome: String)

const VERSION: int = 1

var case_id: String = ""
var scene_id: String = ""
var clock: int = 0
var flags: Dictionary = {}
var vars: Dictionary = {}
## note id -> order written. Free jottings are stored as "free/<n>" with their text in `jottings`.
var notes: Dictionary = {}
var jottings: Dictionary = {}
## question -> conclusion id currently believed
var beliefs: Dictionary = {}
var changed_mind: Dictionary = {}
## item id -> "clean" | "tainted"
var items: Dictionary = {}
## npc -> {fact: true}
var knowledge: Dictionary = {}
## npc -> {claim: clock when told}
var claims: Dictionary = {}
## Things Silas did. {act: public?}. The papers and later chapters read this.
var acts: Dictionary = {}
## How the player works: bluff, breakin, plant, charm, force, patient
var method: Dictionary = {}
var outcomes: Dictionary = {}
var outcome: String = ""
var pending_scene: String = ""
var pending_case: String = ""
var player: Dictionary = {}
var props: Dictionary = {}
var wall: Dictionary = {}
## Every note ever written: id -> case. Free jottings keep their own text.
var archive: Dictionary = {}
var old_words: Dictionary = {}
## One line for anybody he's summed up: who -> {t, case, was, back}. "back" means he took it back.
var lines: Dictionary = {}
## What's been said to his face in this case: npc -> {question: [lines]}. He has a good memory for it.
var talks: Dictionary = {}


func num(k: String) -> float:
	if k == "proven":
		# What Rook could show a magistrate: acts somebody saw, and lies told where they were written down.
		return float(acts.values().count(true)) + num("k_lied_on_record") + num("k_lies_to_inez")
	return float(vars.get(k, 0.0))


## How Silas mostly gets his way. Whoever is watching him would know.
func habit() -> String:
	var best: String = "watch"
	var most: float = 2.0
	for k: Array in [["plant", ["plant"]], ["bluff", ["bluff", "lie"]], ["breakin", ["breakin", "cruelty"]]]:
		var n: float = 0.0
		for m: String in k[1]:
			n += float(method.get(m, 0.0))
		for a: String in acts:
			if k[0] == "plant" and "plant" in a:
				n += 3.0
		if n > most:
			most = n
			best = k[0]
	return best


func write_note(id: String) -> bool:
	if notes.has(id):
		return false
	notes[id] = notes.size() + 1
	noted.emit(id)
	return true


func jot(text: String) -> bool:
	for k: String in jottings:
		if jottings[k] == text:
			return false
	var id: String = "free/%d" % jottings.size()
	jottings[id] = text
	return write_note(id)


func believes(id: String) -> bool:
	return beliefs.values().has(id)


func believe(question: String, id: String) -> void:
	if beliefs.has(question) and beliefs[question] != id:
		changed_mind[question] = int(changed_mind.get(question, 0)) + 1
	beliefs[question] = id


func learn(npc: String, fact: String) -> void:
	if not knowledge.has(npc):
		knowledge[npc] = {}
	knowledge[npc][fact] = true


func knows(npc: String, fact: String) -> bool:
	return knowledge.has(npc) and knowledge[npc].has(fact)


func record_claim(npc: String, claim: String) -> void:
	if not claims.has(npc):
		claims[npc] = {}
	claims[npc][claim] = clock


func said(npc: String, claim: String) -> bool:
	return claims.has(npc) and claims[npc].has(claim)


## People who share a room compare notes. Returns contradictions found: [[npc_a, npc_b, topic]].
func gossip(npcs: Array, contradictions: Array) -> Array:
	var caught: Array = []
	for a: String in npcs:
		for b: String in npcs:
			if a == b:
				continue
			for c: Array in contradictions:
				if said(a, c[0]) and said(b, c[1]):
					if not knows(a, "silas_lied") or not knows(b, "silas_lied"):
						learn(a, "silas_lied")
						learn(b, "silas_lied")
						caught.append([a, b, c[2] if c.size() > 2 else ""])
	return caught


func record_act(act: String, public: bool) -> void:
	acts[act] = public or acts.get(act, false)


func finish(o: String) -> void:
	if outcome != "":
		return
	outcome = o
	outcomes[case_id] = o
	flags["k_last"] = case_id
	keep_notes()
	finished.emit(o)


func remember(npc: String, about: String, spoken: Array) -> void:
	var all: Dictionary = talks.get_or_add(npc, {})
	var l: Array = all.get_or_add(about, [])
	for x: Dictionary in spoken:
		if not l.any(func(y: Dictionary) -> bool: return y["t"] == x["t"]):
			l.append(x.duplicate())


func keep_notes() -> void:
	for id: String in notes:
		var k: String = id
		if jottings.has(id):
			k = "%s/%s" % [case_id, id]
			old_words[k] = jottings[id]
		archive[k] = case_id


## What the wall has led Silas to believe about the larger story. Survives every case.
func wall_beliefs() -> Dictionary:
	if not wall.has("beliefs"):
		wall["beliefs"] = {}
	return wall["beliefs"]


func begin_case(id: String, data: Dictionary) -> void:
	keep_notes()
	case_id = id
	outcome = ""
	pending_case = ""
	clock = Rules.parse_time(data.get("clock", "12:00"))
	notes.clear()
	jottings.clear()
	beliefs.clear()
	changed_mind.clear()
	items.clear()
	claims.clear()
	talks.clear()
	props.clear()
	# Flags prefixed with "k_" are kept for the rest of the story.
	for f: String in flags.keys():
		if not f.begins_with("k_"):
			flags.erase(f)
	for v: String in vars.keys():
		if not v.begins_with("k_"):
			vars.erase(v)
	Rules.apply(data.get("begin", []), self)
	pending_scene = data["start_scene"]


const FIELDS: PackedStringArray = ["case_id", "scene_id", "clock", "flags", "vars", "notes", "jottings", "beliefs",
	"changed_mind", "items", "knowledge", "claims", "acts", "method", "outcomes", "outcome", "pending_scene",
	"pending_case", "player", "props", "wall", "archive", "old_words", "lines", "talks"]


func to_dict() -> Dictionary:
	var d: Dictionary = {"version": VERSION}
	for f: String in FIELDS:
		var v: Variant = get(f)
		d[f] = v.duplicate(true) if v is Dictionary else v
	return d


func from_dict(d: Dictionary) -> void:
	for f: String in FIELDS:
		if not d.has(f):
			continue
		var v: Variant = d[f]
		if f == "clock":
			v = int(v)
		set(f, v.duplicate(true) if v is Dictionary else v)
