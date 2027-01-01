extends Node
## Plays the main story from the first room to the last, one memory carried all the way, nothing seeded.
## Every ending has to be reachable by things a player can really do.

const ORDER: Array[String] = ["opening", "house_arrest", "home", "ch2", "ch3", "ch4", "ch5", "understudy", "ch6", "ch7", "ch8"]


func _ready() -> void:
	var seen: Dictionary = {}
	var t: int = Time.get_ticks_msec()
	var n: int = 0
	var need: Dictionary = DB.cases["ch8"]["outcomes"]
	while Time.get_ticks_msec() - t < 90000 and (seen.size() < need.size() or n < 200):
		n += 1
		seed(n * 104729)
		var st: StateData = StateData.new()
		var o: String = ""
		var style: int = randi() % 3
		# Four players with principles: one goes by the book, one tells the truth, one goes over entirely, one only looks as if he has. The rest do as they please.
		var shun: Array[String] = []
		var kind: int = n % 6
		if kind == 0:
			style = 0
			shun = ["act forced", "act killed", "act burned", "k_lies_to_inez", "outcome no_further", "outcome alone", "outcome insufficient", "k_told_mara", "named_"]
		elif kind == 1:
			style = 0
			shun = ["k_lied_della", "k_told_vera_joke", "k_told_vera_lie", "act killed", "outcome no_further", "outcome insufficient", "outcome certified", "outcome readback", "outcome hostile", "named_"]
		elif kind == 2:
			shun = ["outcome refused", "outcome saved", "outcome staged", "outcome framed", "act killed_guest", "outcome no_further", "outcome insufficient", "outcome certified", "outcome correction", "k_told_mara", "named_", "set told_rook", "outcome people"]
		elif kind == 3:
			shun = ["k_slips", "act killed", "outcome refused", "outcome sat", "outcome no_further", "outcome insufficient", "outcome certified", "outcome correction", "outcome framed", "named_", "outcome people"]
		for id: String in ORDER:
			if id == "home":
				_home(st)
				continue
			# Whoever goes over entirely knows what he wants, and reloads the chapter until he gets it.
			var want: String = {"ch5": "k_joined", "ch6": "k_killed_moll", "ch8": "act:sat_beside"}.get(id, "") if kind == 2 else ({"ch5": "outcome:ch5:told"}.get(id, "") if kind == 3 else "")
			var before: Dictionary = JSON.parse_string(JSON.stringify(st.to_dict())) if want != "" else {}
			for go: int in (12 if want != "" else 1):
				if go > 0:
					st = StateData.new()
					st.from_dict(before.duplicate(true))
				var b: Bot = Bot.new()
				b.st = st
				b.fresh = false
				b.shun = shun
				o = b.run(id, style, {})
				if want == "" or Rules.check(want, st):
					break
			if o == "":
				print("FAIL  the story stopped in ", id)
				get_tree().quit(1)
				return
			Rules.apply(DB.cases[id]["outcomes"][o].get("after", []), st)
		if n == 1:
			print(st.outcomes)
		seen[o] = int(seen.get(o, 0)) + 1
	var bad: int = 0
	for o: String in need:
		if not seen.has(o):
			print("FAIL  no whole playthrough reached ", o)
			bad += 1
	print("whole story, ", n, " playthroughs: ", seen)
	print("CAMPAIGN DRIVE ", "FAILED %d" % bad if bad > 0 else "PASSED")
	get_tree().quit(1 if bad > 0 else 0)


## An evening at home and an hour at the station, picking up whatever's lying about.
func _home(st: StateData) -> void:
	var b: Bot = Bot.new()
	b.st = st
	b.id = "home"
	b.c = DB.cases["home"]
	b.style = 0
	st.begin_case("home", b.c)
	st.pending_scene = ""
	for s: String in ["apartment", "station"]:
		b.scene = s
		for i: int in 40:
			b.step(0)
	st.pending_case = ""
	st.pending_scene = ""
	st.outcome = ""
