class_name Rules
extends RefCounted
## The little language used by all content files.
##
## Conditions: a string, an array (all must hold) or {"any": [...]}.
##   "flag"            flag is set            "!x"               negation of any string condition
##   "note:id"         written in notebook    "believe:id"       conclusion currently held
##   "item:id"         carried / in evidence  "knows:npc:fact"   that person knows the fact
##   "last:case:how"   the case closed most recently, and how; either can be "*" or how can be left out
##   "said:npc:claim"  Silas told them that   "var>=3" "<" "=="  numeric variable
##   "time>=21:30"     game clock             "clean:id" / "taint:id" provenance of an item
## Effects: array of strings. See apply().


static func check(cond: Variant, st: StateData) -> bool:
	if cond == null:
		return true
	if cond is bool:
		return cond
	if cond is Array:
		for c: Variant in cond:
			if not check(c, st):
				return false
		return true
	if cond is Dictionary:
		if cond.has("any"):
			for c: Variant in cond["any"]:
				if check(c, st):
					return true
			return false
		if cond.has("all"):
			return check(cond["all"], st)
		if cond.has("not"):
			return not check(cond["not"], st)
		if cond.has("count"):
			var n: int = 0
			for c: Variant in cond["of"]:
				if check(c, st):
					n += 1
			return n >= int(cond["count"])
		push_error("Unknown condition %s" % [cond])
		return false
	var s: String = cond
	if s == "":
		return true
	if s.begins_with("!"):
		return not check(s.substr(1), st)
	for op: String in [">=", "==", "<"]:
		if op in s:
			var p: PackedStringArray = s.split(op)
			var a: float = float(st.clock) if p[0] == "time" else st.num(p[0])
			var b: float = float(parse_time(p[1])) if ":" in p[1] else p[1].to_float()
			match op:
				">=": return a >= b
				"==": return is_equal_approx(a, b)
				_: return a < b
	if ":" in s:
		var p: PackedStringArray = s.split(":")
		match p[0]:
			"note": return st.notes.has(p[1])
			"believe": return st.believes(p[1])
			"item": return st.items.has(p[1])
			"wall": return st.wall_beliefs().values().has(p[1])
			"done": return st.outcomes.has(p[1])
			"arch": return st.archive.has(p[1]) or st.notes.has(p[1])
			"act": return st.acts.has(p[1])
			"clean": return st.items.get(p[1], "") == "clean"
			"taint": return st.items.get(p[1], "") == "tainted"
			"knows": return st.knows(p[1], p[2])
			"said": return st.said(p[1], p[2])
			"habit": return st.flags.has("habit_" + p[1])
			"last":
				var l: String = str(st.flags.get("k_last", ""))
				return l != "" and p[1] in ["*", l] and (p.size() < 3 or st.outcomes.get(l, "") == p[2])
			"outcome": return st.outcomes.get(p[1], "") == p[2]
		push_error("Unknown condition '%s'" % s)
		return false
	return st.flags.has(s)


static func apply(effects: Variant, st: StateData) -> void:
	if effects == null:
		return
	if effects is String:
		effects = [effects]
	for e: Variant in effects:
		if e is Dictionary:
			if check(e.get("if"), st):
				apply(e.get("do", []), st)
			else:
				apply(e.get("else", []), st)
			continue
		var p: PackedStringArray = (e as String).split(" ", false)
		match p[0]:
			"set": st.flags[p[1]] = true
			"clear": st.flags.erase(p[1])
			"add": st.vars[p[1]] = st.num(p[1]) + (p[2].to_float() if p.size() > 2 else 1.0)
			"note":
				if st.write_note(p[1]):
					st.cue.emit("note:" + p[1])
			"item": st.items[p[1]] = p[2] if p.size() > 2 else "clean"
			"taint": if st.items.has(p[1]): st.items[p[1]] = "tainted"
			"drop": st.items.erase(p[1])
			"know": st.learn(p[1], p[2])
			"say": st.record_claim(p[1], p[2])
			"time": st.clock += int(p[1])
			"clock": st.clock = parse_time(p[1])
			"habit": st.flags["habit_" + st.habit()] = true
			"act": st.record_act(p[1], p.size() > 2 and p[2] == "public")
			"method": st.method[p[1]] = float(st.method.get(p[1], 0.0)) + (p[2].to_float() if p.size() > 2 else 1.0)
			"goto": st.pending_scene = p[1]
			"case": st.pending_case = p[1]
			"outcome": st.finish(p[1])
			"unlock": st.flags["open_" + p[1]] = true
			"emit": st.cue.emit(p[1])
			_: push_error("Unknown effect '%s'" % e)


static func parse_time(s: String) -> int:
	var p: PackedStringArray = s.split(":")
	return int(p[0]) * 60 + int(p[1])


static func format_time(m: int) -> String:
	m = posmod(m, 1440)
	return "%d:%02d" % [m / 60, m % 60]
