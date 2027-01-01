extends Node
## Rules-level tests, no rendering:  godot --headless --path . res://tests/logic.tscn
## 1 data sanity  2 every note reachable  3 essential conclusions survive losing any clue  4 every outcome reachable
## 5 random play never dead-ends  6 save/load round trip

var fails: int = 0


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  ", what)


func _ready() -> void:
	for id: String in DB.cases:
		sanity(id)
		if DB.cases[id].get("hub", false):
			continue
		clues(id)
		play(id)
	saves()
	lives()
	Sound.ambience(["sea"])
	for f: int in 400:
		Sound._process(1.0 / 60.0)
	var before: int = Sound.sent
	for f: int in 400:
		Sound._process(1.0 / 60.0)
	ok(before > 5 and Sound.sent == before, "a steady sound isn't sent its volume again (%d then %d)" % [before, Sound.sent])
	Sound.ambience([])
	ok(Perf.next_scale(0.67, 0.67, 22.0, 16.6) < 0.67, "slow frames lower the 3D size")
	ok(Perf.next_scale(0.5, 0.67, 8.0, 16.6) > 0.5, "fast frames raise it")
	ok(Perf.next_scale(0.5, 0.67, 40.0, 16.6) >= 0.5, "never below half")
	ok(Perf.next_ease(0, 0.6, 0.67, 40.0, 16.6) == 0, "effects stay while the 3D size can still go down")
	ok(Perf.next_ease(0, 0.5, 0.67, 40.0, 16.6) == 1, "then they go one at a time")
	ok(Perf.next_ease(1, 0.5, 0.67, 5.0, 16.6) == 1, "and don't flicker back")
	ok(Perf.next_ease(Perf.MOST_EASED, 0.5, 0.67, 40.0, 16.6) == Perf.MOST_EASED, "down to a floor")
	for id: String in DB.main["pell"]:
		ok(DB.cases.has(id), "Pell writes about a real case: " + id)
	print("LOGIC ", "FAILED %d" % fails if fails > 0 else "PASSED")
	get_tree().quit(1 if fails > 0 else 0)


func scenes_of(c: Dictionary) -> Array[String]:
	var out: Array[String] = [c["start_scene"]]
	var todo: Array = [c]
	while not todo.is_empty():
		var v: Variant = todo.pop_back()
		if v is String and (v as String).begins_with("goto ") and not out.has(v.substr(5)):
			out.append(v.substr(5))
			todo.append(DB.scenes.get(v.substr(5), {}))
		elif v is Array:
			todo.append_array(v)
		elif v is Dictionary:
			todo.append_array((v as Dictionary).values())
	return out


func sanity(id: String) -> void:
	var c: Dictionary = DB.cases[id]
	for s: String in scenes_of(c):
		ok(DB.scenes.has(s), "%s: scene %s exists" % [id, s])
		var d: Dictionary = DB.scenes.get(s, {})
		for p: Dictionary in d.get("props", []):
			ok(p.has("pic") or ResourceLoader.exists("res://assets/models/%s.glb" % p["m"]), "%s: model %s" % [s, p["m"]])
			for t: Dictionary in (p.get("x", {}) as Dictionary).get("details", []):
				ok(not t.has("note") or c["notes"].has(t["note"]), "%s: note %s" % [s, t.get("note", "")])
		for p: Dictionary in d.get("people", []):
			ok(DB.people.has(p["who"]), "%s: person %s" % [s, p["who"]])
			ok(ResourceLoader.exists("res://assets/models/people/%s_%s.glb" % [p["who"], p["pose"]]), "%s: pose %s" % [p["who"], p["pose"]])
	# Someone whose words can end the story must never be able to stop talking.
	for w: String in c.get("talk", {}):
		var v: Dictionary = c["talk"][w]
		if "\"outcome " in JSON.stringify(v) and not v.get("no_lawyer", false):
			ok(false, "%s: %s can end the case but may ask for a lawyer" % [id, w])
	for k: Dictionary in c.get("conclusions", []):
		for n: String in k["from"]:
			ok(c["notes"].has(n), "%s: conclusion %s uses unknown note %s" % [id, k["id"], n])
		if k.get("essential", false):
			ok((k["from"] as Array).size() >= 3, "%s: %s has under three clues" % [id, k["id"]])


func clues(id: String) -> void:
	var c: Dictionary = DB.cases[id]
	for k: Dictionary in c.get("conclusions", []):
		if not k.get("essential", false):
			continue
		# Lose any one clue, whichever it is: the rest must still carry it.
		for lost: String in k["from"]:
			var left: Array = (k["from"] as Array).filter(func(n: String) -> bool: return n != lost)
			var got: bool = false
			for i: int in left.size():
				for j: int in range(i + 1, left.size()):
					var st: StateData = StateData.new()
					st.begin_case(id, c)
					for r: Dictionary in Deduction.readings(c, [left[i], left[j]], st):
						got = got or r["id"] == k["id"]
			ok(got, "%s: %s fails without %s" % [id, k["id"], lost])


## A random but tireless player. Every action it takes is one the real game offers.
func play(id: String) -> void:
	var c: Dictionary = DB.cases[id]
	var seen: Dictionary = {}
	var notes: Dictionary = {}
	var runs: int = 400 if (c["outcomes"] as Dictionary).size() < 8 else 1600
	for r: int in runs:
		seed(r * 7919 + 13)
		var o: String = Bot.new().run(id, r, notes)
		seen[o] = int(seen.get(o, 0)) + 1
	print(id, " outcomes over ", runs, " runs: ", seen)
	ok(not seen.has(""), "%s: some run never ended" % id)
	for o: String in c["outcomes"]:
		ok(seen.has(o), "%s: outcome %s never reached" % [id, o])
	for n: String in c["notes"]:
		ok(notes.has(n), "%s: note %s never written by any run" % [id, n])


func saves() -> void:
	State.new_game()
	State.data.begin_case("house_arrest", DB.cases["house_arrest"])
	State.data.write_note("h_dog")
	State.apply(["set a_flag", "item ledger tainted", "method lie 3", "know iris x", "say gus dead"])
	State.data.believe("time", "early")
	# Numbers come back from JSON as floats, so both sides go through it once.
	var a: String = JSON.stringify(JSON.parse_string(JSON.stringify(State.data.to_dict())))
	ok(State.save_game("test"), "saving")
	State.new_game()
	ok(State.load_game("test"), "loading")
	ok(JSON.stringify(JSON.parse_string(JSON.stringify(State.data.to_dict()))) == a, "save and load give the same state")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/test.json"))


## The recap, the one-liners, the letters and the thing that moves.
func lives() -> void:
	var st: StateData = StateData.new()
	st.begin_case("house_arrest", DB.cases["house_arrest"])
	ok(Lives.met(DB.cases["house_arrest"], st).is_empty(), "nobody to sum up before anybody's been met")
	st.flags["met_nell"] = true
	ok(Lives.met(DB.cases["house_arrest"], st) == ["nell"], "then there is")
	for who: String in DB.people:
		var o: Array = Lives.offers(who)
		var seen: Dictionary = {}
		for t: String in o[0] + o[1]:
			seen[t] = true
		ok(seen.size() == 13, "thirteen different phrases for " + who)
	Lives.write(st, "nell", Lives.WHO[0], Lives.AND[0])
	st.lines["nell"]["back"] = true
	var again: StateData = StateData.new()
	again.from_dict(JSON.parse_string(JSON.stringify(st.to_dict())))
	ok(again.lines["nell"]["t"] == st.lines["nell"]["t"] and again.lines["nell"]["back"], "a line survives saving")
	ok(Lives.tally(again).contains("took back every one"), "and is counted at the end")
	ok(not Lives.so_far(again, DB.cases["house_arrest"]).is_empty(), "there is a story so far")
	var all: Array = DB.main["letters"]
	var first: Array[Dictionary] = Lives.letters(st, all)
	ok(first.size() == 3 and first[0]["case"] == "house_arrest", "letters about this case come first")
	for l: Dictionary in first:
		st.flags[Lives.letter_key(l)] = true
	for l: Dictionary in Lives.letters(st, all):
		ok(not first.has(l), "no letter is printed twice")
	for l: Dictionary in all:
		ok(not l.has("case") or DB.cases.has(l["case"]), "a letter about a real case")
	var spots: Dictionary = {}
	for n: int in 26:
		st.outcomes["x%d" % n] = "clean"
		spots[Lives.moved_now(st)] = true
	ok(spots.size() >= 5, "different things move, and sometimes nothing does")
	var ids: Array = (DB.scenes["apartment"]["props"] as Array).map(func(p: Dictionary) -> String: return p.get("id", ""))
	for k: String in Lives.MOVED:
		ok(ids.has(k), "the flat has a " + k)
