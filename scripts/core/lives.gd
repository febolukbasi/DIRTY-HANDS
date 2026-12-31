class_name Lives
extends RefCounted
## Two habits Silas can't break: summing people up in a line, and telling the story so far. Pure text, so it can be tested.

const WHO: PackedStringArray = [
	"who had an answer ready before the question", "who looked at the door more than at me", "who was kinder than the room deserved",
	"who'd been tired since about Easter", "who smiled with everything but the eyes", "who'd have made a good priest, or a good thief",
	"who talked so as not to be asked", "who listened, which is rarer", "who had ironed everything that could be ironed",
	"who was frightened of somebody, and it wasn't me", "who was exactly as advertised", "who told the truth, and was annoyed about it",
	"who took up less room than the coat did", "who laughed one beat late", "who'd rehearsed, but not for this",
	"who had been lied to, and was being polite about it"]
const AND: PackedStringArray = [
	"and who did it.", "and who didn't do it.", "and will be missed by at least one dog.", "and knew more than is good for anybody.",
	"and leaves a great many questions, neatly folded.", "and was loved, which surprised people.", "and would have lent you the money.",
	"and ought not to be left alone with a will.", "and deserved a better evening.", "and is survived by a grudge.",
	"and had it coming, though not from there.", "and never did any harm on purpose.", "and would do it again.",
	"and should have been asked sooner."]


## The people in this case Silas has spoken to, in the order the case lists them.
static func met(case: Dictionary, st: StateData) -> Array[String]:
	var out: Array[String] = []
	for who: String in case.get("talk", {}):
		if st.flags.has("met_" + who):
			out.append(who)
	return out


## Seven openings and six endings for one person: always the same ones, always including the two that can be wrong.
static func offers(who: String) -> Array:
	var a: Array[String] = []
	var b: Array[String] = [AND[0], AND[1]]
	var h: int = absi(hash("line" + who))
	for i: int in 7:
		a.append(WHO[(h + i * 5) % WHO.size()])
	for i: int in 4:
		b.append(AND[2 + (h / 7 + i * 5) % (AND.size() - 2)])
	return [a, b]


static func write(st: StateData, who: String, first: String, second: String) -> void:
	var old: Dictionary = st.lines.get(who, {})
	st.lines[who] = {"t": "%s, %s, %s" % [DB.person_name(who), first, second], "case": st.case_id, "was": old.get("t", ""), "back": false}


static func in_case(st: StateData, case_id: String) -> Array[String]:
	var out: Array[String] = []
	for who: String in st.lines:
		if st.lines[who]["case"] == case_id:
			out.append(who)
	return out


## For the last page.
static func tally(st: StateData) -> String:
	var n: int = st.lines.size()
	if n == 0:
		return ""
	var back: int = 0
	for who: String in st.lines:
		if st.lines[who]["back"]:
			back += 1
	var some: String = "one person" if n == 1 else "%d people" % n
	if back == 0:
		return "He put %s into one line each, and never took one back." % some
	if back == n:
		return "He put %s into one line each, and took back every one." % some
	return "He put %s into one line each. He took back %s." % [some, "one" if back == 1 else str(back)]


## What's still bothering him: a question appears once he's written down something that bears on it, and goes when he's made up his mind.
static func open_questions(case: Dictionary, st: StateData) -> Array[String]:
	var out: Array[String] = []
	var q: Dictionary = DB.questions.get(st.case_id, {}).get("q", {})
	for c: Dictionary in case.get("conclusions", []):
		var k: String = c["question"]
		if st.beliefs.has(k) or not q.has(k) or out.has(q[k]):
			continue
		if (c.get("from", []) as Array).any(func(n: String) -> bool: return st.notes.has(n)):
			out.append(q[k])
	return out


## "Previously", as he'd tell it to a barman. Only what he knows, and only what he did.
static func so_far(st: StateData, case: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var closed: Array = st.outcomes.keys().filter(func(c: String) -> bool: return c != "opening")
	if closed.is_empty():
		out.append("I used to write people up once they'd stopped moving. Now I do it slightly before.")
	else:
		var last: String = closed[-1]
		var o: Dictionary = DB.cases.get(last, {}).get("outcomes", {}).get(st.outcomes[last], {})
		out.append("%s behind me. The last was %s. The paper said: %s." % ["One file" if closed.size() == 1 else "%d files" % closed.size(), DB.cases.get(last, {}).get("title", "a bad one"), str(o.get("title", "nothing")).trim_suffix(".")])
	if st.outcomes.values().has("wrong"):
		out.append("I've been sure, at least once, about the wrong person. They write to me.")
	if st.outcomes.values().has("collapse"):
		out.append("I've been right in court, and lost. It's a specific feeling. It's like a stair that isn't there.")
	if st.flags.has("k_seen_inez_file"):
		out.append("Rook's keeping a second notebook. I'm in it.")
	if st.flags.has("k_chair_moved"):
		out.append("My chair wasn't where I'd left it.")
	for q: String in st.wall_beliefs():
		out.append("On the wall: " + str(Deduction.find(DB.main, st.wall_beliefs()[q]).get("statement", "")))
	if not case.get("hub", false):
		out.append("And now it's %s, it's %s, and it's raining. I assume it's raining." % [case.get("title", "this"), Rules.format_time(st.clock)])
	return out


## Up to three letters: the ones about this case first, then ones about how he works, never twice.
static func letters(st: StateData, all: Array) -> Array[Dictionary]:
	var mine: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for l: Dictionary in all:
		if st.flags.has(letter_key(l)) or not Rules.check(l.get("when"), st):
			continue
		if l.has("case"):
			if l["case"] == st.case_id:
				mine.append(l)
		else:
			rest.append(l)
	mine.append_array(rest)
	return mine.slice(0, 3)


static func letter_key(l: Dictionary) -> String:
	return "k_letter_%d" % hash(l["t"])


# --- one thing moved

const MOVED: Dictionary = {
	"kettle": "The kettle's handle is to the wall. I'm not a man who puts a handle to the wall.",
	"cup": "The cup's on the other side of its ring.",
	"wireless": "The wireless is facing the bed. I've never listened to anything lying down.",
	"phone": "The telephone's been turned round, so that it's easier for somebody standing at the door.",
	"old_satchel": "The satchel's buckle is on the outside. It's never on the outside. It catches my trousers."}


## Which thing isn't where he left it, on this visit. Mostly nothing. The game never mentions it.
static func moved_now(st: StateData) -> String:
	var n: int = st.outcomes.size()
	if n < 3 or n % 3 == 1:
		return ""
	return MOVED.keys()[(n * 7 + n / 3) % MOVED.size()]
