class_name Hearing
extends RefCounted
## A preliminary hearing. The player names someone, submits exhibits, and is cross-examined about how they were got.
## Every element of the charge needs one exhibit left standing.

var case: Dictionary
var h: Dictionary
var st: StateData
var accused: String = ""
var submitted: Array[String] = []
var struck: Dictionary = {}
var credibility: int = 3
var lies_on_stand: int = 0


func _init(case_: Dictionary, st_: StateData) -> void:
	case = case_
	h = case_["hearing"]
	st = st_
	credibility = 3 + int(st.num("k_standing")) - (1 if st.flags.has("k_replay") else 0)


func available() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in h["exhibits"]:
		if Rules.check(e.get("when"), st):
			out.append(e)
	return out


func exhibit(id: String) -> Dictionary:
	for e: Dictionary in h["exhibits"]:
		if e["id"] == id:
			return e
	return {}


func is_tainted(id: String) -> bool:
	var e: Dictionary = exhibit(id)
	return e.has("tainted_when") and Rules.check(e["tainted_when"], st)


## A letter from one person out of an earlier case, once each, helped or ruined. It moves the room by a point, and never decides it alone.
## Not in the chapters: Rook has other things on her mind there.
func witness() -> Dictionary:
	if st.case_id.begins_with("ch"):
		return {}
	for w: Dictionary in DB.main["witnesses"]:
		var key: String = "k_spoke_" + str(w["id"])
		if not st.flags.has(key) and Rules.check(w["when"], st):
			st.flags[key] = true
			if w["good"]:
				credibility += 1
			elif credibility > 1:
				credibility -= 1
			return w
	return {}


## Exhibits the defence will go after, in order.
func challenged() -> Array[String]:
	var out: Array[String] = []
	for id: String in submitted:
		if is_tainted(id):
			out.append(id)
	return out


## answer: "truth" | "lie" | "deflect"
func answer(id: String, how: String) -> String:
	var e: Dictionary = exhibit(id)
	var ch: Dictionary = e.get("challenge", {})
	match how:
		"truth":
			struck[id] = true
			st.vars["k_honest_on_record"] = st.num("k_honest_on_record") + 1
			return ch.get("truth", "The exhibit is struck. The judge thanks you for your candour in the tone of a man returning soup.")
		"lie":
			lies_on_stand += 1
			st.vars["k_lied_on_record"] = st.num("k_lied_on_record") + 1
			st.record_act("perjury_" + id, false)
			if Rules.check(ch.get("caught_when", false), st) or lies_on_stand > 1:
				struck[id] = true
				credibility -= 2
				return ch.get("caught", "Counsel turns over one sheet of paper, slowly. It is a photograph of you doing it.")
			return ch.get("lie", "It goes down on the record. It sounds very reasonable, in type.")
		_:
			credibility -= 1
			if credibility <= 0:
				struck[id] = true
				return "The judge has stopped writing. The exhibit is struck."
			return ch.get("deflect", "Laughter in the gallery. None from the bench. The exhibit stays, for now.")


func standing(for_accused: String) -> Dictionary:
	var elements: Dictionary = {}
	for id: String in submitted:
		if struck.has(id):
			continue
		var e: Dictionary = exhibit(id)
		if not (e["against"] as Array).has(for_accused):
			continue
		for el: String in e["proves"]:
			elements[el] = int(elements.get(el, 0)) + 1
	return elements


func verdict() -> String:
	if accused == "" or accused == "nobody":
		return h.get("no_charge", "wrong")
	var need: Dictionary = h["charge"][accused] if h["charge"].has(accused) else h["charge"]["*"]
	var got: Dictionary = standing(accused)
	var ok: bool = credibility > 0
	for el: String in need["elements"]:
		if not got.has(el):
			ok = false
	return need["held"] if ok else need["dismissed"]
