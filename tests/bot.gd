class_name Bot
extends RefCounted
## Plays a case at rules level. Styles: 0 honest, 1 crooked, 2 careless, 3 lazy. Uses only what a player could do in each scene.

var st: StateData = StateData.new()
var c: Dictionary
var id: String
var style: int = 0
var scene: String = ""
var fresh: bool = true
## Everything any player was ever offered: questions, answers, things to use, exhibits.
static var offered: Dictionary = {}
## Things this player would never do, as fragments of effects.
var shun: Array[String] = []


func never(d: Variant) -> bool:
	var s: String = JSON.stringify(d) if not shun.is_empty() else ""
	return shun.any(func(x: String) -> bool: return x in s)


func chk(v: Variant) -> bool:
	return Rules.check(v, st)


func act(v: Variant) -> void:
	Rules.apply(v if v is Array else [v], st)


func run(case_id: String, n: int, notes: Dictionary) -> String:
	id = case_id
	c = DB.cases[id]
	style = n % 4
	# A past, for cases that depend on one.
	for past: Variant in (c.get("seeds", []) if fresh else []):
		if randf() < 0.55:
			act(past)
	st.begin_case(id, c)
	scene = st.pending_scene if st.pending_scene != "" else str(c["start_scene"])
	var lazy: bool = style == 3
	for i: int in (12 if lazy else 420):
		if st.pending_scene != "":
			scene = st.pending_scene
			st.pending_scene = ""
		if st.outcome != "":
			break
		tick()
		if st.outcome != "":
			break
		var h: Dictionary = c.get("hearing", {})
		if scene != h.get("scene", "-") or (h.get("in_place", false) and i < 250):
			step(i)
		else:
			hear()
	for i: int in 200:
		if st.outcome != "" or not st.flags.has("edmund_out"):
			break
		talk("edmund")
	# Whatever is left undone, the clock or the courtroom ends it.
	if st.outcome == "" and c.has("deadline"):
		st.clock = Rules.parse_time(c["deadline"]["time"])
		tick()
	# A deadline that's been headed off still leaves the case to finish in the usual way.
	if st.outcome == "" and c.has("hearing"):
		deduce()
		hear()
	for k: String in st.notes:
		notes[k] = true
	return st.outcome


func tick() -> void:
	st.clock += randi() % 2
	for i: int in (c.get("events", []) as Array).size():
		var e: Dictionary = c["events"][i]
		if st.flags.has("event_%d" % i) or st.clock < Rules.parse_time(e["at"]):
			continue
		st.flags["event_%d" % i] = true
		if chk(e.get("when")):
			act(e.get("do", []))
	var dl: Dictionary = c.get("deadline", {})
	if not dl.is_empty() and st.outcome == "" and st.clock >= Rules.parse_time(dl["time"]) and not st.flags.has("edmund_out"):
		act(dl["do"])


func note(d: Dictionary) -> void:
	if d.has("note") and chk(d.get("when")):
		st.write_note(d["note"])
	if chk(d.get("when")):
		act(d.get("do", []))


func shown(p: Dictionary) -> bool:
	return chk(p.get("when")) and not (p.has("hide_when") and chk(p["hide_when"]))


func step(i: int) -> void:
	var d: Dictionary = DB.scenes[scene]
	var r: float = randf()
	if r < 0.45:
		var things: Array = (d["props"] as Array).filter(func(p: Dictionary) -> bool: return p.has("x") and shown(p))
		for rm: Dictionary in d.get("rooms", []):
			for o: Dictionary in rm.get("open", []):
				if o.has("x_") and shown(o):
					things.append({"id": o.get("id", ""), "x": o["x_"]})
		if not things.is_empty():
			handle(things.pick_random(), i)
	elif r < 0.6:
		var bodies: Array = (d.get("people", []) as Array).filter(shown)
		if bodies.is_empty():
			return
		var p: Dictionary = bodies.pick_random()
		var regions: Array = (p.get("details", {}) as Dictionary).values()
		if not regions.is_empty():
			note(regions.pick_random())
		if style == 1 and p.has("pocket") and not st.flags.has("picked_" + p["who"]):
			st.flags["picked_" + p["who"]] = true
			if randf() < 0.3:
				st.flags["caught_pickpocket"] = true
			else:
				note(p["pocket"])
		if style == 1:
			for x: Dictionary in p.get("acts", []):
				if chk(x.get("when")):
					act(x["do"])
	elif r < 0.9:
		var folk: Array = (d.get("people", []) as Array).filter(func(p: Dictionary) -> bool: return shown(p) and (c.get("talk", {}) as Dictionary).has(p["who"]))
		if not folk.is_empty():
			talk(folk.pick_random()["who"])
	elif r < 0.96:
		deduce()
	var hurry: bool = c.has("deadline")
	if i > (12 if hurry else 60) and randf() < (0.1 if hurry else 0.03):
		travel()


func handle(p: Dictionary, _i: int) -> void:
	var x: Dictionary = p["x"]
	st.flags["held_" + str(p.get("id", ""))] = true
	if x.has("use") and chk(x["use"].get("show_when")) and chk(x["use"].get("when")):
		offered["%s uses %s in %s" % [id, p.get("id", ""), scene]] = true
	for t: Dictionary in x.get("details", []):
		if randf() < 0.5:
			note(t)
	for k: String in ["open", "smell"]:
		if x.has(k) and randf() < 0.6:
			note(x[k])
	if x.has("use") and not never(x["use"]) and chk(x["use"].get("show_when")) and chk(x["use"].get("when")) and randf() < 0.6:
		if x["use"].get("travel", false):
			if randf() < 0.2:
				travel()
			return
		note({"note": x["use"]["note"]} if x["use"].has("note") else {})
		act(x["use"].get("do", []))
		if "emit chess" in x["use"].get("do", []):
			act(c["chess"].get("seen", []))
			act(c["chess"][["win", "loss", "loss", "draw"].pick_random()])
	if x.has("lock") and not never(x["lock"]) and randf() < 0.4:
		act(x["lock"]["do"])
	if x.has("take") and randf() < 0.6:
		act(x["take"])
	for b: Dictionary in ([x["break"]] if x.has("break") else []) + (x.get("work", []) as Array):
		if chk(b.get("when")) and (not b.has("needs") or st.items.has(b["needs"])) and (style in [1, 2]) and randf() < 0.5:
			act(b.get("do", []))
			if b.get("saw", false):
				act(["set sawed", "set strap_open"])
				if randf() < 0.3:
					act(["set bunny_saw"])
	for k: String in x.get("parts", {}):
		if (st.items.has("screwdriver") or st.items.has("crowbar")) and not st.flags.has("off_%s_%s" % [p["id"], k]) and randf() < 0.15:
			st.flags["off_%s_%s" % [p["id"], k]] = true
			note(x["parts"][k].get("inside", {}))


func talk(who: String) -> void:
	var t: Talk = Talk.new(who, c, st)
	jot(t.open())
	for n: int in 3 + randi() % 5:
		if t.lawyered() or st.outcome != "":
			break
		var ts: Array[Dictionary] = t.topics().filter(func(q: Dictionary) -> bool: return q.has("choices") or not never(q.get("lines", [])))
		for o: Dictionary in ts:
			offered["%s asks %s %s" % [id, who, o["id"]]] = true
			for k: int in (o.get("choices", []) as Array).size():
				if chk(o["choices"][k].get("when")):
					offered["%s asks %s %s/%d" % [id, who, o["id"], k]] = true
		if ts.is_empty():
			break
		var q: Dictionary = ts.pick_random()
		var can: Array = range((q.get("choices", []) as Array).size()).filter(func(k: int) -> bool: return chk(q["choices"][k].get("when")) and not never(q["choices"][k]))
		if q.has("choices") and can.is_empty():
			continue
		jot(t.ask(q["id"], can.pick_random() if q.has("choices") else -1))
		if randf() < 0.5:
			var ways: Array = ["charm", "silence", "flatter"] if style == 0 else Array(Talk.APPROACHES)
			jot(t.press(ways.pick_random()))
		if not st.notes.is_empty() and randf() < 0.45:
			jot(t.show(st.notes.keys().pick_random()))
		if not (t.d.get("wrong", {}) as Dictionary).is_empty() and randf() < 0.3:
			var w: String = (t.d["wrong"] as Dictionary).keys().pick_random()
			if st.notes.has(w):
				jot(t.wrong(w))
	t.leave()
	st.gossip([], c.get("contradictions", []))


func jot(lines: Array[Dictionary]) -> void:
	for l: Dictionary in lines:
		if l.get("jot", "") != "" and randf() < 0.85:
			st.write_note(l["jot"])


func deduce() -> void:
	var ids: Array = st.notes.keys()
	if ids.size() < 2:
		return
	for k: int in 40:
		var pair: Array = [ids.pick_random(), ids.pick_random()]
		if pair[0] == pair[1]:
			continue
		var rs: Array[Dictionary] = Deduction.readings(c, pair, st)
		if style == 0:
			rs = rs.filter(func(x: Dictionary) -> bool: return x.get("true", false))
		if not rs.is_empty():
			Deduction.accept(rs.pick_random(), st)


func travel() -> void:
	var ways: Array = (c.get("travel", []) as Array).filter(func(t: Dictionary) -> bool: return chk(t.get("when")))
	if not ways.is_empty():
		act((ways.pick_random() as Dictionary)["do"])


func hear() -> void:
	var h: Hearing = Hearing.new(c, st)
	var who: Array = c["hearing"]["accusable"]
	h.accused = who.pick_random()[0]
	if style == 0:
		for k: String in ["iris"]:
			if st.believes("iris_here"):
				h.accused = k
		if c["hearing"].has("guilty"):
			h.accused = c["hearing"]["guilty"]
	for e: Dictionary in h.available():
		offered["%s exhibit %s" % [id, e["id"]]] = true
		h.submitted.append(e["id"])
	for x: String in h.challenged():
		h.answer(x, ["truth", "lie", "deflect"].pick_random())
	act("outcome " + h.verdict())
