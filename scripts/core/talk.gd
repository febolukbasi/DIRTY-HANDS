class_name Talk
extends RefCounted
## One conversation. Pure rules: resolves what is said and applies its effects at once, so saving mid-talk is safe.
## The interface only plays back the returned lines.

const APPROACHES: PackedStringArray = ["charm", "provoke", "flatter", "silence", "lie"]

var npc: String
var d: Dictionary
var case: Dictionary
var st: StateData
var last_topic: Dictionary = {}


func _init(npc_: String, case_: Dictionary, st_: StateData) -> void:
	npc = npc_
	case = case_
	st = st_
	d = case_.get("talk", {}).get(npc_, {})
	if not st.vars.has("nerve_" + npc):
		st.vars["nerve_" + npc] = float(d.get("nerve", 99))


func open() -> Array[Dictionary]:
	if lawyered():
		return resolve(["%s: I'd like to wait for my solicitor now." % npc])
	var first: bool = not st.flags.has("met_" + npc)
	st.flags["met_" + npc] = true
	if first:
		return resolve(d.get("open", []))
	var again: Array = d.get("again", [])
	if again.is_empty():
		return []
	return resolve([again[int(st.num("visits_" + npc)) % again.size()]])


func lawyered() -> bool:
	return st.flags.has(npc + "_lawyer")


func topics() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if lawyered():
		return out
	for t: Dictionary in d.get("topics", []):
		if t.get("hint", false) and st.flags.has("k_replay"):
			continue
		if asked(t["id"]) and not t.get("repeat", false) and not t.get("hint", false) and not t.get("report", false):
			continue
		if Rules.check(t.get("when"), st):
			out.append(t)
	return out


func asked(topic: String) -> bool:
	return st.flags.has("asked_%s_%s" % [npc, topic])


func find_topic(id: String) -> Dictionary:
	for t: Dictionary in d.get("topics", []):
		if t["id"] == id:
			return t
	return {}


func ask(id: String, choice: int = -1) -> Array[Dictionary]:
	var t: Dictionary = find_topic(id)
	last_topic = t
	st.flags["asked_%s_%s" % [npc, id]] = true
	st.clock += int(case.get("talk_cost", 2))
	if t.get("hint", false):
		return resolve([hint()])
	if t.get("report", false):
		return resolve(_report())
	if t.has("choices"):
		var c: Dictionary = t["choices"][maxi(choice, 0)]
		var said: Array[Dictionary] = resolve(c["lines"])
		Rules.apply(c.get("do", []), st)
		return said
	var out: Array[Dictionary] = resolve(t["lines"])
	Rules.apply(t.get("do", []), st)
	_check_nerve(out)
	return out


func press(approach: String) -> Array[Dictionary]:
	st.clock += 1
	st.method[approach] = float(st.method.get(approach, 0.0)) + 1.0
	var p: Dictionary = last_topic.get("press", {}).get(approach, {})
	var key: String = "pressed_%s_%s_%s" % [npc, last_topic.get("id", ""), approach]
	var out: Array[Dictionary] = []
	if not p.is_empty() and not st.flags.has(key) and Rules.check(p.get("when"), st):
		st.flags[key] = true
		if p.has("ask"):
			out.append({"who": "silas", "t": p["ask"]})
		out.append_array(resolve(p["lines"]))
		Rules.apply(p.get("do", []), st)
		if approach in ["provoke", "silence"] and not p.has("do"):
			st.vars["nerve_" + npc] = st.num("nerve_" + npc) - 0.5
	else:
		out.append_array(resolve(d.get("fallback", {}).get(approach, [])))
	_check_nerve(out)
	return out


func show(note: String) -> Array[Dictionary]:
	st.clock += 1
	var table: Dictionary = d.get("show", {})
	var key: String = "shown_%s_%s" % [npc, note]
	var e: Dictionary = table.get(note, table.get("*", {}))
	var out: Array[Dictionary] = resolve(e.get("lines", []))
	if not st.flags.has(key):
		Rules.apply(e.get("do", []), st)
	st.flags[key] = true
	st.learn(npc, note)
	_check_nerve(out)
	return out


## Read somebody a note with one thing wrong in it. Whoever wasn't there will let it pass. Whoever was, now and then, can't bear to.
func wrong(note: String) -> Array[Dictionary]:
	st.clock += 2
	st.method["lie"] = float(st.method.get("lie", 0.0)) + 0.5
	var e: Dictionary = d.get("wrong", {}).get(note, {})
	var key: String = "misread_%s_%s" % [npc, note]
	var out: Array[Dictionary] = []
	if not e.is_empty() and Rules.check(e.get("when"), st):
		out = resolve(e["lines"])
		if not st.flags.has(key):
			Rules.apply(e.get("do", []), st)
	elif npc == "inez":
		out = resolve(["silas: I'm going to read you one of these.", "inez: That's not what it says. I can see it from here. Do it to somebody who doesn't know you."])
	else:
		out.append({"who": "", "t": "I read it out, with one thing wrong in it."})
		out.append({"who": "", "t": SHRUGS[absi(hash(npc + note)) % SHRUGS.size()]})
	st.flags[key] = true
	_check_nerve(out)
	return out


const SHRUGS: PackedStringArray = [
	"They nodded. People will nod at anything, if it's read out.", "Nothing. Either they don't know, or they know what I'm doing.",
	"They waited for the rest of it.", "They said how sad. It wasn't that sort of note.", "Not a flicker. I felt rather silly.",
	"They looked at the notebook, not at me. But they let it go by."]


func leave() -> void:
	st.vars["visits_" + npc] = st.num("visits_" + npc) + 1


## When a person runs out of nerve they stop talking. Partners and doctors never do (nerve 99).
func _check_nerve(out: Array[Dictionary]) -> void:
	var start: float = float(d.get("nerve", 99))
	if start >= 50 or lawyered() or d.get("no_lawyer", false):
		return
	if st.num("nerve_" + npc) <= 0.0:
		st.flags[npc + "_lawyer"] = true
		out.append({"who": npc, "t": d.get("lawyer", "I think I'd like a solicitor now. I think I'd like two."), "tell": "lean_back"})


func resolve(lines: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw: Variant in lines:
		var l: Dictionary = {"t": raw} if raw is String else (raw as Dictionary).duplicate(true)
		if not Rules.check(l.get("if"), st):
			continue
		var text: String = l["t"]
		var i: int = text.find(": ")
		if i > 0 and i < 12:
			l["who"] = text.substr(0, i)
			l["t"] = text.substr(i + 2)
		if l.get("narr", false):
			l["who"] = ""
		Rules.apply(l.get("do", []), st)
		out.append(l)
	return out


## The partner nudges towards the first question still open. Later nudges are plainer; the last one repeats.
func hint() -> String:
	var hints: Dictionary = case.get("hints", {})
	for c: Dictionary in case.get("conclusions", []):
		if not c.get("essential", false) or st.beliefs.has(c["question"]) or not hints.has(c["question"]):
			continue
		var list: Array = hints[c["question"]]
		var k: String = "hint_" + str(c["question"])
		var n: int = mini(int(st.num(k)), list.size() - 1)
		st.vars[k] = n + 1
		st.vars["hints_used"] = st.num("hints_used") + 1
		return list[n]
	return "inez: You've got more in that notebook than I've got in the file. Go and sit down with it."


func _report() -> Array:
	var out: Array = []
	for q: String in st.beliefs:
		var id: String = st.beliefs[q]
		if st.knows("inez", id):
			continue
		var c: Dictionary = Deduction.find(case, id)
		if c.is_empty() or not case.get("report", {}).has(id):
			continue
		st.learn("inez", id)
		out.append("silas: " + str(c["statement"]))
		out.append(case["report"][id])
	if out.is_empty():
		out = ["silas: ... No. It's gone.", "inez: Take your time. He's not in a hurry."]
	return out
