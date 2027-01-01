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
	opens()
	ways()
	replay()
	witnesses()
	asks()
	news()
	confession()
	gore()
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
	var heavy: Builder = Builder.new()
	var heavy_root: Node3D = heavy.build(DB.scenes["laundry"], State.data)
	add_child(heavy_root)
	var casting: Callable = func() -> int: return heavy.casters.filter(func(l: Light3D) -> bool: return l.shadow_enabled).size()
	heavy.ease(2, 0)
	heavy.shade(1.0, Vector3.ZERO)
	var all_: int = casting.call()
	heavy.ease(2, 4)
	heavy.shade(1.0, Vector3.ZERO)
	ok(all_ == 6 and casting.call() == 2, "a struggling card gets fewer shadows: %d, then %d" % [all_, casting.call()])
	heavy_root.free()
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
	for who: String in c.get("talk", {}):
		for t: Dictionary in c["talk"][who].get("topics", []):
			_offer(t, "%s asks %s %s" % [id, who, t["id"]])
			for k: int in (t.get("choices", []) as Array).size():
				_offer(t["choices"][k], "%s asks %s %s/%d" % [id, who, t["id"], k])
	for e: Dictionary in c.get("hearing", {}).get("exhibits", []):
		_offer(e, "%s exhibit %s" % [id, e["id"]])
	for sc: String in scenes_of(c):
		for p: Dictionary in DB.scenes[sc]["props"]:
			if (p.get("x", {}) as Dictionary).has("use"):
				_offer(p["x"]["use"], "%s uses %s in %s" % [id, p.get("id", ""), sc])


## The bot goes straight to the verdict when it gets to court, and hasn't the patience for the trap. drive.gd and confession() do these.
const BY_HAND: PackedStringArray = ["asks poole job", "asks poole cushion", "uses docket in court", "asks bunny sprung", "exhibit x_confession", "uses strap_on in morgue"]


func gore() -> void:
	var was: Variant = Settings.values["gore"]
	for v: Array in [[1, "silas: red."], [0, "silas: grey."]]:
		Settings.values["gore"] = v[0]
		ok(Settings.gory("silas: [[red~~grey]].") == v[1], "gore setting picks its own words")
	Settings.values["gore"] = was


## Three things she can't explain, and a dead man with a pulse.
func confession() -> void:
	var c: Dictionary = DB.cases["house_arrest"]
	var st: StateData = StateData.new()
	st.begin_case("house_arrest", c)
	for n: String in ["h_wrist", "h_nell_voice", "h_crumbs"]:
		st.write_note(n)
	for d: Dictionary in c["conclusions"]:
		if d["id"] == "iris_here":
			st.believe(d["question"], "iris_here")
	st.flags["body_moved"] = true
	Talk.new("inez", c, st).ask("trap")
	var t: Talk = Talk.new("iris", c, st)
	for n: String in st.notes.keys():
		t.show(n)
	t.ask("alive")
	ok(Talk.new("bunny", c, st).topics().any(func(q: Dictionary) -> bool: return q["id"] == "sprung"), "Bunny tells how the trap went")
	t.ask("charge")
	ok(st.flags.has("iris_confessed") and Hearing.new(c, st).available().any(func(e: Dictionary) -> bool: return e["id"] == "x_confession"), "a confession can be earned")


## Anything that waits for something from another case can't be seen from inside this one.
func _offer(d: Dictionary, what: String) -> void:
	ok(Bot.offered.has(what) or Array(BY_HAND).any(func(x: String) -> bool: return what == "house_arrest " + x) or "k_" in JSON.stringify(d.get("when")), "nobody's ever offered: " + what)


## A case in more than one place has a way out of each, and something that ends it where it ends.
func ways() -> void:
	for id: String in DB.cases:
		var c: Dictionary = DB.cases[id]
		var at: Array = [c["start_scene"]]
		for t: Dictionary in c.get("travel", []):
			for e: String in t["do"]:
				if e.begins_with("goto "):
					at.append(e.substr(5))
		for s: String in at:
			# Two places are meant to be the end of the road.
			if at.size() > 1 and DB.scenes.has(s) and not s in ["court", "boathouse", "last_flat"]:
				var t: String = JSON.stringify(DB.scenes[s])
				ok('"travel":true' in t or '"goto ' in t, "%s: a way out of %s" % [id, s])
		if c.has("hearing"):
			ok('"hearing":true' in JSON.stringify(DB.scenes[c["hearing"].get("scene", "court")]), "%s: something to end it with" % id)


## Whatever you open shows you something.
func opens() -> void:
	for sc: String in DB.scenes:
		for p: Dictionary in DB.scenes[sc]["props"]:
			var o: Dictionary = (p.get("x", {}) as Dictionary).get("open", {})
			if not o.is_empty():
				ok(o.has("say") or o.has("note") or (o.get("do", []) as Array).any(func(e: String) -> bool: return e.begins_with("goto ") or e.begins_with("note ")), "%s: %s has something in it" % [sc, p.get("id", p["m"])])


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


## A closed case done again must not touch the story, even through a save in the middle of it.
func replay() -> void:
	State.new_game()
	State.data.begin_case("home", DB.cases["home"])
	State.data.outcomes["clocks"] = "open"
	State.apply(["set k_tam_free", "act pickpocket"])
	var before: String = JSON.stringify(JSON.parse_string(JSON.stringify(State.data.to_dict())))
	var rate: float = Settings.clock_rate()
	var helps: Callable = func(t: Dictionary) -> bool: return t.get("hint", false)
	ok(Talk.new("inez", DB.cases["clocks"], StateData.new()).topics().any(helps), "Rook helps, as a rule")
	State.begin_replay()
	State.data.begin_case("clocks", DB.cases["clocks"])
	ok(Settings.clock_rate() > rate and int(Settings.g("difficulty")) == 2, "the clock is quicker the second time")
	ok(not State.data.acts.has("pickpocket") and Hearing.new(DB.cases["clocks"], State.data).credibility == 2, "a clean page, and a colder room")
	ok(not Talk.new("inez", DB.cases["clocks"], State.data).topics().any(helps), "but Rook won't help")
	ok(State.save_game("test") and State.load_game("test"), "a replay can be saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/test.json"))
	State.data.outcome = "clean"
	State.end_replay()
	ok(State.data.flags.get("k_hard_clocks") == "clean", "how it went is remembered")
	State.data.flags.erase("k_hard_clocks")
	ok(not State.replaying() and JSON.stringify(JSON.parse_string(JSON.stringify(State.data.to_dict()))) == before, "and the story is just as it was")


## Every hint and every answer Rook has written for her can be asked for.
func asks() -> void:
	for id: String in DB.cases:
		var c: Dictionary = DB.cases[id]
		var ts: Array = (c.get("talk", {}) as Dictionary).get("inez", {}).get("topics", [])
		if ts.is_empty() or c.get("hub", false):
			continue
		for k: Array in [["hints", "hint"], ["report", "report"]]:
			ok((c.get(k[0], {}) as Dictionary).is_empty() or ts.any(func(t: Dictionary) -> bool: return t.get(k[1], false)), "%s: Rook can be asked for her %s" % [id, k[0]])


## After every case, and however it went, the hub has something to say about that one and no other.
func news() -> void:
	var home: Dictionary = DB.cases["home"]
	for id: String in DB.cases:
		if id in ["home", "ch8"]:
			continue
		for how: String in DB.cases[id]["outcomes"]:
			var st: StateData = StateData.new()
			st.outcomes["house_arrest"] = "clean"
			st.begin_case(id, DB.cases[id])
			st.finish(how)
			st.begin_case("home", home)
			ok(Rules.check("last:%s:%s" % [id, how], st) and not Rules.check("last:clocks", st) == (id != "clocks"), "the last case is remembered: " + id)
			var said: Array = Talk.new("pip", home, st).ask("news")
			ok(said.size() == 1, "Pip has one line about %s, %s (%d)" % [id, how, said.size()])
			if Talk.new("inez", home, st).topics().any(func(t: Dictionary) -> bool: return t["id"] == "last_i"):
				ok(Talk.new("inez", home, st).ask("last_i").size() == 1, "and Rook has one")
			ok(Talk.new("odile", home, st).ask("line").size() == 1, "and Odile has one")


func witnesses() -> void:
	var st: StateData = StateData.new()
	st.begin_case("clocks", DB.cases["clocks"])
	ok(Hearing.new(DB.cases["clocks"], st).witness().is_empty(), "nobody writes in about a stranger")
	for w: Dictionary in DB.main["witnesses"]:
		ok((w["when"] as Variant) != null and str(w["t"]) != "", "a letter from " + str(w["id"]))
	Rules.apply(["set k_tench_jailed", "set k_fray_friend"], st)
	var h: Hearing = Hearing.new(DB.cases["clocks"], st)
	h.witness()
	ok(h.credibility == 2, "somebody he ruined costs him a point")
	h.witness()
	ok(h.credibility == 3 and h.witness().is_empty(), "somebody he helped gives it back, and each writes once")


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
