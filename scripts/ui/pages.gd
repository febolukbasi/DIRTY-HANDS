class_name Pages
extends CanvasLayer
## Full pages: title, pause, options, travel, newspaper, credits, reconstruction.

var game: Game
var root: Control
var bg: ColorRect
var glass: ColorRect
var body: Control
var back: Callable = Callable()
var opened: int = 0


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#07090b")
	root.add_child(bg)
	glass = ColorRect.new()
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/title.gdshader")
	glass.material = m
	root.add_child(glass)
	body = Control.new()
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(body)


func _process(_dt: float) -> void:
	if root.visible and Engine.get_process_frames() > opened and back.is_valid() and Input.is_action_just_pressed("cancel"):
		var b: Callable = back
		back = Callable()
		b.call_deferred()


func close() -> void:
	back = Callable()
	root.visible = false
	Look.clear(body)


func _page(shade: float, title_glass: bool = false) -> void:
	Look.clear(body)
	opened = Engine.get_process_frames()
	root.visible = true
	bg.color.a = shade
	glass.visible = title_glass


func _column(at: Vector2, w: float, on_paper: bool = false) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size.x = w
	if on_paper:
		var p: PanelContainer = Look.paper()
		p.add_child(Look.scroller(v, 940.0))
		body.add_child(p)
		_centre.call_deferred(p, at)
		p.minimum_size_changed.connect(func() -> void: _centre.call_deferred(p, at))
	else:
		var sc: ScrollContainer = Look.scroller(v, 1050.0 - at.y)
		body.add_child(sc)
		sc.position = at
	return v


func _centre(p: Control, off: Vector2) -> void:
	if not is_instance_valid(p):
		return
	p.reset_size()
	p.position = (game.hud.dot.size - p.size) / 2 + off


func title() -> void:
	game.mode = Game.Mode.MENU
	_page(1.0, true)
	game.hud.hush()
	game.hud.fade.color.a = 0.0
	Sound.music("title")
	Sound.ambience(["rain_window"])
	game.mouse(true)
	var v: VBoxContainer = _column(Vector2(150, 210), 700)
	var tl: Label = Look.label("DIRTY HANDS", 128, "type", Look.PAPER)
	v.add_child(tl)
	v.add_child(Look.label("an obituary in several parts\n", 34, "book", Color(Look.PAPER, 0.6)))
	var last: String = _latest()
	if last != "":
		v.add_child(Look.choice("Go on", 46, func() -> void:
			if State.load_game(last):
				recap(), "type", Look.PAPER))
	v.add_child(Look.choice("Begin" if last == "" else "Begin again", 46, game.new_game if last == "" else _sure, "type", Look.PAPER))
	v.add_child(Look.choice("Options", 46, options.bind(title), "type", Look.PAPER))
	v.add_child(Look.choice("Leave", 46, func() -> void: get_tree().quit(), "type", Look.PAPER))
	Look.grab_first.call_deferred(v)


## Starting over writes over the automatic save, so ask once.
func _sure() -> void:
	_page(0.96)
	back = title
	var v: VBoxContainer = _column(Vector2.ZERO, 760, true)
	v.add_child(Look.label("Begin again from the first page? The game you're in the middle of will be written over, unless you've saved it yourself from the pause menu.", 30, "book", Look.INK, 740))
	v.add_child(Look.choice("No. Go back.", 34, title, "hand", Look.INK))
	v.add_child(Look.choice("Yes. A clean page.", 34, game.new_game, "hand", Look.RED))
	Look.grab_first.call_deferred(v)


## Everything the hands can do, on one sheet.
func manual(ret: Callable) -> void:
	_page(0.94)
	back = ret
	var v: VBoxContainer = _column(Vector2(150, 90), 1500)
	v.add_child(Look.label("How this works", 50, "type", Look.PAPER))
	for l: Array in [
		["forward", "Walk. Drive, in a car."], ["touch", "Pick up, use, open, talk. Skip to the end of a line, then on to the next."],
		["jot", "Write down whatever you're pointing at, or what's just been said. If you missed it, ask to go back over it."], ["turn", "Hold, to turn over what you're holding."],
		["focus", "Hold, to slow the room down and study somebody."], ["notebook", "The notebook. Tick two or more notes to see what they might mean together."],
		["crouch", "Crouch. Behind somebody, crouch and touch to try a pocket."], ["cancel", "Put it back. Step away. Close the book."],
		["pause", "Stop everything, at any moment."], ["quicksave", "Quick save."], ["quickload", "Quick load."]]:
		if Controls.key(l[0]) != "-":
			v.add_child(Look.label("%s   %s" % [Controls.key(l[0]), l[1]], 27, "type", Look.PAPER, 1450))
	v.add_child(Look.label("\nNobody will tell you that you're wrong. The notebook lists what's still bothering you, and where to go when you're sure. If you're stuck, ask Rook. If you're wrong, the story carries on.\n", 27, "book", Color(Look.PAPER, 0.75), 1450))
	v.add_child(Look.choice("Done", 34, func() -> void: ret.call(), "type", Look.PAPER))
	Look.grab_first.call_deferred(v)


func _latest(slots: Array = ["auto", "manual", "quick"]) -> String:
	var best: String = ""
	var bt: int = 0
	for s: String in slots:
		if State.has_save(s):
			var mt: int = FileAccess.get_modified_time("%s/%s.json" % [StateBridge.SAVE_DIR, s])
			if mt >= bt:
				bt = mt
				best = s
	return best


func recap() -> void:
	_page(0.96)
	var st: StateData = State.data
	var v: VBoxContainer = _column(Vector2.ZERO, 760, true)
	v.add_child(Look.label("THE STORY SO FAR", 26, "type", Look.FADED))
	for l: String in Lives.so_far(st, game.case()):
		v.add_child(Look.label(l, 31, "hand", Look.INK, 740))
	if not st.notes.is_empty():
		v.add_child(Look.label("The last things I wrote down:", 24, "type", Look.FADED))
	var ids: Array = st.notes.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return st.notes[a] > st.notes[b])
	for i: int in mini(3, ids.size()):
		v.add_child(Look.label("- " + DB.note_text(ids[i]), 29, "hand", Look.INK, 740))
	for q: String in st.beliefs:
		v.add_child(Look.label("* " + str(Deduction.find(game.case(), st.beliefs[q]).get("statement", "")), 29, "hand", Color("#27384a"), 740))
	v.add_child(Look.choice("Go on", 36, game.resume, "type"))
	Look.grab_first.call_deferred(v)


func _resume() -> void:
	close()
	game.redress()
	game.set_mode(Game.Mode.WALK)


const OPTIONS: Array = [
	["preset", "Graphics", ["Low", "Medium", "High", "Ultra"]], ["upscale", "Upscaling", ["Off", "FSR quality", "FSR balanced", "FSR performance"]], ["dynamic", "Hold the frame rate for me", null],
	["fps_cap", "Frame cap", {"None": 0, "30": 30, "60": 60, "120": 120, "144": 144}], ["vsync", "Vertical sync", null], ["fullscreen", "Full screen", null], ["show_fps", "Show frame rate", null],
	["grain", "Film grain", null], ["blur", "Depth of field", null], ["sway", "Camera movement", null], ["gore", "Gore", ["Reduced", "Full"]],
	["text_scale", "Text size", {"Small": 0.85, "Normal": 1.0, "Large": 1.25, "Largest": 1.5}], ["readable_font", "Plain handwriting", null],
	["tips", "Reminders", null], ["names", "Names of doors and people you've met", null],
	["difficulty", "Difficulty", ["Relaxed", "Detective", "Unforgiving"]], ["sens", "Look speed", {"Slow": 0.5, "Gentle": 0.75, "Normal": 1.0, "Quick": 1.5, "Fast": 2.0}], ["invert_y", "Invert look", null], ["fov", "Field of view", {"60": 60.0, "68": 68.0, "76": 76.0, "85": 85.0}],
	["vol_master", "Volume", {"0": 0.0, "10": 0.1, "20": 0.2, "35": 0.35, "50": 0.5, "75": 0.75, "100": 1.0}], ["vol_music", "Music", {"0": 0.0, "35": 0.35, "70": 0.7, "100": 1.0}], ["vol_fx", "Effects", {"0": 0.0, "45": 0.45, "90": 0.9, "100": 1.0}], ["vol_voice", "Voices", {"0": 0.0, "50": 0.5, "100": 1.0}]]


func options(ret: Callable, focus: String = "") -> void:
	_page(0.94)
	back = ret
	var v: VBoxContainer = _column(Vector2(150, 90), 1200)
	v.add_theme_constant_override("separation", 0)
	v.add_child(Look.label("Options", 50, "type", Look.PAPER))
	for o: Array in OPTIONS:
		if o[0] == "difficulty" and State.replaying():
			continue
		var names: Array = ["Off", "On"]
		var vals: Array = [false, true]
		if o[2] is Array:
			names = o[2]
			vals = range(names.size())
		elif o[2] is Dictionary:
			names = (o[2] as Dictionary).keys()
			vals = (o[2] as Dictionary).values()
		var i: int = maxi(0, vals.find(Settings.g(o[0])))
		var b: Button = Look.choice("%s:  %s" % [o[1], names[i]], 25, func() -> void:
			Settings.put(o[0], vals[(i + 1) % vals.size()])
			options(ret, o[0]), "type", Look.PAPER)
		v.add_child(b)
		if o[0] == focus:
			b.grab_focus.call_deferred()
	v.add_child(Look.choice("Done", 34, func() -> void: ret.call(), "type", Look.PAPER))
	if focus == "":
		Look.grab_first.call_deferred(v)


func travel() -> void:
	game.set_mode(Game.Mode.PAGE)
	_page(0.5)
	back = _resume
	var v: VBoxContainer = _column(Vector2.ZERO, 640, true)
	v.add_child(Look.label("Where to?          %s" % Rules.format_time(State.data.clock), 28, "type", Look.FADED))
	for d: Dictionary in game.case().get("travel", []):
		if not State.check(d.get("when")):
			continue
		v.add_child(Look.choice(d["label"], 36, _go.bind(d), "hand", Look.INK, 620))
		if d.has("confirm"):
			v.add_child(Look.label("      " + str(d["confirm"]), 24, "hand", Look.FADED, 600))
	v.add_child(Look.choice("Stay a little longer.", 32, _resume, "hand", Look.FADED))
	Look.grab_first.call_deferred(v)


func _go(d: Dictionary) -> void:
	close()
	game.set_mode(Game.Mode.CUT)
	await game.hud.fade_to(1.0, 0.6)
	State.apply(d.get("do", []))
	Sound.play("car_door")
	if d.has("say"):
		await game.hud.show_card(d["say"], 3.0 + (d["say"] as String).length() * 0.028)
	if State.data.outcome != "":
		game.conclude()
	elif State.data.pending_scene != "":
		game.enter(State.data.pending_scene)
	else:
		game.set_mode(Game.Mode.WALK)
		await game.hud.fade_to(0.0, 0.8)
		game.after_change()


func newspaper(o: Dictionary) -> void:
	game.mouse(true)
	_page(1.0)
	var v: VBoxContainer = _column(Vector2.ZERO, 860, true)
	v.add_child(_mid(Look.label("THE VESPER COURIER", 62, "book")))
	v.add_child(_mid(Look.label("PRICE TWOPENCE      RAIN, THEN RAIN", 19, "type", Look.FADED)))
	v.add_child(_mid(Look.label(o["title"], 46, "book", Look.INK, 840)))
	v.add_child(Look.label(o["press"], 31, "book", Look.INK, 840))
	v.add_child(Look.label("\nSilas Crane, unfinished:", 22, "type", Look.FADED))
	v.add_child(Look.label(o["line"], 30, "type", Look.INK, 840))
	# The rival solves in print whatever Silas left open. He's always nearly right.
	var pell: String = (DB.main["pell"] as Dictionary).get(State.data.case_id, "")
	if pell != "" and State.data.outcomes.get(State.data.case_id, State.data.outcome) in ["open", "wrong", "collapse"]:
		v.add_child(Look.label("\nPELL PERCEIVES, by Lucian Pell", 22, "type", Look.FADED))
		v.add_child(Look.label(pell, 27, "book", Look.INK, 840))
	if not Lives.letters(State.data, DB.main.get("letters", [])).is_empty():
		v.add_child(Look.choice("Letters to the editor", 34, letters, "hand", Look.INK))
	v.add_child(Look.choice("Turn the page", 34, after_page, "hand", Look.RED))
	Look.grab_first.call_deferred(v)


## The public has opinions. Some are even about the right thing.
func letters() -> void:
	var ls: Array[Dictionary] = Lives.letters(State.data, DB.main.get("letters", []))
	_page(1.0)
	var v: VBoxContainer = _column(Vector2.ZERO, 860, true)
	v.add_child(_mid(Look.label("LETTERS TO THE EDITOR", 44, "book")))
	for l: Dictionary in ls:
		State.data.flags[Lives.letter_key(l)] = true
		v.add_child(Look.label("Sir, " + str(l["t"]), 26, "book", Look.INK, 840))
		var by: Label = Look.label(str(l["by"]) + "\n", 21, "type", Look.FADED)
		by.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_child(by)
	v.add_child(Look.choice("Turn the page", 34, after_page, "hand", Look.RED))
	Look.grab_first.call_deferred(v)


# --- one line each

func people() -> void:
	game.set_mode(Game.Mode.PAGE)
	_page(0.55)
	back = _resume
	var st: StateData = State.data
	var v: VBoxContainer = _column(Vector2.ZERO, 860, true)
	v.add_child(Look.label("One line each. Old habit.", 26, "type", Look.FADED))
	for who: String in Lives.met(game.case(), st):
		var has: bool = st.lines.has(who)
		v.add_child(Look.choice(str(st.lines[who]["t"]) if has else DB.person_name(who) + ", ...", 29, sum_up.bind(who, ""), "hand", Look.INK if has else Look.FADED, 840))
	v.add_child(Look.choice("Close the book.", 28, _resume, "hand", Look.FADED))
	Look.grab_first.call_deferred(v)


func sum_up(who: String, first: String) -> void:
	_page(0.55)
	back = people
	var v: VBoxContainer = _column(Vector2.ZERO, 860, true)
	v.add_child(Look.label(DB.person_name(who) + "," + ("" if first == "" else " " + first + ","), 34, "type", Look.INK, 840))
	var o: Array = Lives.offers(who)
	for t: String in (o[0] if first == "" else o[1]):
		v.add_child(Look.choice("... " + t, 30, func() -> void:
			if first == "":
				sum_up(who, t)
			else:
				Lives.write(State.data, who, first, t)
				Sound.play("scribble")
				people(), "hand", Look.INK, 840))
	v.add_child(Look.choice("I don't know yet.", 27, people, "hand", Look.FADED))
	Look.grab_first.call_deferred(v)


func _mid(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Case replay: what was written down, how much was walked past. Never says which mattered to the larger story.
func after_page() -> void:
	_page(1.0)
	var st: StateData = State.data
	var all: Dictionary = game.case().get("notes", {})
	var v: VBoxContainer = _column(Vector2.ZERO, 900, true)
	var got: int = 0
	for n: String in all:
		if st.notes.has(n):
			got += 1
	v.add_child(Look.label("The file, closed", 26, "type", Look.FADED))
	v.add_child(Look.label("Written down: %d. Walked past: %d. Help asked for: %d." % [got, all.size() - got, int(st.num("hints_used"))], 34, "hand", Look.INK, 880))
	for c: Dictionary in game.case().get("conclusions", []):
		if st.believes(c["id"]):
			v.add_child(Look.label(("I thought: " if c.get("true", false) else "I thought, and I was wrong: ") + c["statement"], 29, "hand", Color("#27384a") if c.get("true", false) else Look.RED, 880))
	var said: Array[String] = Lives.in_case(st, st.case_id)
	if not said.is_empty():
		v.add_child(Look.label("What I wrote when I met them:", 24, "type", Look.FADED))
	for who: String in said:
		var gone: bool = st.lines[who]["back"]
		v.add_child(Look.choice(("(Taken back.)  " if gone else "") + str(st.lines[who]["t"]), 25, func() -> void:
			st.lines[who]["back"] = not gone
			Sound.play("scribble")
			after_page(), "hand", Look.FADED if gone else Look.INK, 880))
	var over: bool = game.case()["outcomes"][st.outcome].has("epitaph")
	v.add_child(Look.choice("Go on", 36, last_obituary if over else game.next_case, "type"))
	Look.grab_first.call_deferred(v)


## The end: the whole notice, and every line of it is something the player did.
func last_obituary() -> void:
	_page(1.0)
	var st: StateData = State.data
	var o: Dictionary = game.case()["outcomes"][st.outcome]
	State.apply(["set k_the_end"])
	Sound.music("obituary")
	var ls: Array[String] = life_so_far(st)
	ls.erase(str(o["line"]))
	if Lives.tally(st) != "":
		ls.append(Lives.tally(st))
	ls.append(str(o["line"]))
	_obituary_page(ls, 0, o)


func _obituary_page(ls: Array[String], from: int, o: Dictionary) -> void:
	_page(1.0)
	var v: VBoxContainer = _column(Vector2.ZERO, 900, true)
	if from == 0:
		v.add_child(Look.label("CRANE, Silas.", 38, "type"))
		v.add_child(Look.label("Formerly of the Vesper Courier, who was able to describe anybody.", 25, "type", Look.INK, 880))
	var to: int = mini(ls.size(), from + 9)
	for i: int in range(from, to):
		v.add_child(Look.label(ls[i], 25, "type", Look.INK, 880))
	if to < ls.size():
		v.add_child(Look.choice("Turn over", 34, _obituary_page.bind(ls, to, o), "hand", Look.RED))
	else:
		v.add_child(Look.label(str(o["epitaph"]) + "\n", 27, "type", Look.INK, 880))
		v.add_child(Look.choice("Full stop", 34, credits, "hand", Look.RED))
	Look.grab_first.call_deferred(v)


func credits() -> void:
	game.mouse(true)
	_page(1.0, true)
	State.save_game("auto")
	var v: VBoxContainer = _column(Vector2(150, 260), 1100)
	var over: bool = State.data.flags.has("k_the_end")
	v.add_child(Look.label("DIRTY HANDS" if over else "That's as far as the ink goes.", 58, "type", Look.PAPER))
	v.add_child(Look.label(("It could have ended otherwise. Some of it was up to you.\n" if over else "What you did has been kept.\n"), 32, "book", Color(Look.PAPER, 0.7), 1000))
	v.add_child(Look.choice("Back to the title", 40, title, "type", Look.PAPER))
	Look.grab_first.call_deferred(v)


## Things that can be done to somebody who can't object.
func body_acts(a: Dictionary) -> bool:
	var p: Person = a["person"]
	var acts: Array = (p.data.get("acts", []) as Array).filter(func(x: Dictionary) -> bool: return x["region"] == a["region"] and State.check(x.get("when")))
	if acts.is_empty():
		return false
	game.set_mode(Game.Mode.PAGE)
	_page(0.35)
	back = _resume
	var v: VBoxContainer = _column(Vector2(380, 0), 460, true)
	for x: Dictionary in acts:
		v.add_child(Look.choice(x["label"], 32, func() -> void:
			_resume()
			State.apply(x.get("do", []))
			if x.has("seen") and game.seen_by(x["seen"][0]):
				State.apply(["set " + str(x["seen"][1])])
			if x.has("say"):
				game.say_raw(x["say"])
			game.after_change(), "hand", Look.INK, 440))
	v.add_child(Look.choice("Just look", 30, func() -> void:
		_resume()
		game.jot_person(a), "hand", Look.INK))
	v.add_child(Look.choice("Leave him be", 30, _resume, "hand", Look.FADED))
	Look.grab_first.call_deferred(v)
	return true


# --- between cases

func wall() -> void:
	game.set_mode(Game.Mode.PAGE)
	_page(1.0)
	back = _resume
	var w: WallPage = WallPage.new()
	w.game = game
	body.add_child(w)


func files() -> void:
	game.set_mode(Game.Mode.PAGE)
	_page(0.5)
	back = _resume
	var v: VBoxContainer = _column(Vector2.ZERO, 820, true)
	v.add_child(Look.label("Rook's tray", 26, "type", Look.FADED))
	var n: int = 0
	for f: Dictionary in DB.main.get("tray", []):
		if State.data.outcomes.has(f["id"]) or not DB.cases.has(f["id"]) or not State.check(f.get("when")):
			continue
		n += 1
		v.add_child(Look.choice(f["label"], 36, func() -> void:
			_way_there(f), "hand", Look.INK, 800))
		v.add_child(Look.label("      " + str(f["blurb"]), 25, "hand", Look.FADED, 780))
		if n >= 6:
			break
	if n == 0:
		v.add_child(Look.label("Empty. It won't last.", 34, "hand", Look.FADED))
	if not _closed().is_empty():
		v.add_child(Look.choice("The bottom drawer. Cases that are over.", 30, drawer, "hand", Look.INK, 800))
	v.add_child(Look.choice("Not tonight.", 30, _resume, "hand", Look.FADED))
	Look.grab_first.call_deferred(v)


## Chapters stay shut: they lean on everything that came before them.
func _closed() -> Array:
	return ([{"id": "house_arrest", "label": "The laundry"}] + (DB.main.get("tray", []) as Array)).filter(func(f: Dictionary) -> bool:
		return State.data.outcomes.has(f["id"]) and not (f["id"] as String).begins_with("ch"))


func drawer() -> void:
	_page(0.5)
	back = files
	var v: VBoxContainer = _column(Vector2.ZERO, 820, true)
	v.add_child(Look.label("Do one again, the hard way. Rook won't help, the clock's quicker, locks are stiffer, and the judge has heard of me. It changes nothing that's happened.", 28, "hand", Look.INK, 800))
	for f: Dictionary in _closed():
		var id: String = f["id"]
		var done: bool = State.data.flags.get("k_hard_" + id, "") in ["clean", "found", "kept", "saved"]
		v.add_child(Look.choice(str(f["label"]) + ("   (done, the hard way)" if done else ""), 32, func() -> void:
			State.begin_replay()
			game.start_case(id), "hand", Look.INK, 800))
	v.add_child(Look.choice("Close the drawer.", 30, files, "hand", Look.FADED))
	Look.grab_first.call_deferred(v)


## The first trip out of the station is worth driving. So is the tenth, but not when it's two in the morning.
func _way_there(f: Dictionary) -> void:
	_page(0.5)
	back = _resume
	var v: VBoxContainer = _column(Vector2.ZERO, 820, true)
	v.add_child(Look.label(str(f["label"]), 26, "type", Look.FADED))
	var go: Callable = func(drive: bool) -> void:
		_resume()
		if drive:
			State.data.flags["by_car"] = true
		State.apply(["case " + str(f["id"])])
		game.after_change()
	v.add_child(Look.choice("I'll drive. Rook can read the streets.", 36, go.bind(true), "hand", Look.INK, 800))
	v.add_child(Look.choice("Rook drives. I'll be there when I look up.", 36, go.bind(false), "hand", Look.INK, 800))
	v.add_child(Look.choice("Not that one.", 30, files, "hand", Look.FADED))
	Look.grab_first.call_deferred(v)


## Somebody has put his lamp through the car window, and wants an answer.
func barrier(who: String, n: Dictionary, pick: Callable) -> void:
	_page(0.0)
	back = func() -> void: pass
	var v: VBoxContainer = _column(Vector2(0, 260), 900, true)
	v.add_child(Look.label(who, 24, "type", Look.FADED))
	v.add_child(Look.label(n["say"], 32, "type", Look.INK, 880))
	for p: Array in n["pick"]:
		v.add_child(Look.choice(p[0], 36, pick.bind(p[1]), "hand", Look.INK, 880))
	Look.grab_first.call_deferred(v)


## The wireless reports what Silas did, as far as anybody knows.
func radio() -> void:
	var st: StateData = State.data
	var fresh: Array = (DB.main.get("radio", []) as Array).filter(func(r: Dictionary) -> bool: return State.check(r.get("when")) and not st.flags.has("k_heard_%d" % hash(r["t"])))
	if fresh.is_empty():
		game.hud.say("", "Shipping forecast. Gannet, Harrow, Outer Vesper: rain, then rain. Poor, becoming poor.")
		return
	st.flags["k_heard_%d" % hash(fresh[0]["t"])] = true
	Sound.play("creak", -20.0, 2.0)
	game.hud.say("", fresh[0]["t"])


## Two registers, and only what could be known: words said on a record, and acts somebody logged or saw.
static func life_so_far(st: StateData) -> Array[String]:
	var out: Array[String] = []
	for l: Dictionary in DB.main.get("obituary", []):
		if Rules.check(l.get("when"), st):
			out.append(l["t"])
	for c: String in st.outcomes:
		var o: Dictionary = DB.cases.get(c, {}).get("outcomes", {}).get(st.outcomes[c], {})
		if o.has("line"):
			out.append(o["line"])
	return out


func obituary() -> void:
	game.set_mode(Game.Mode.PAGE)
	_page(0.6)
	back = _resume
	State.apply(["set k_read_obituary"])
	var v: VBoxContainer = _column(Vector2.ZERO, 860, true)
	v.add_child(Look.label("CRANE, Silas.", 34, "type"))
	var ls: Array[String] = life_so_far(State.data)
	for i: int in range(maxi(0, ls.size() - 9), ls.size()):
		v.add_child(Look.label(ls[i], 25, "type", Look.INK, 840))
	v.add_child(Look.label("He is survived by", 25, "type", Look.INK))
	v.add_child(Look.choice("Put it down", 30, _resume, "hand", Look.RED))
	Look.grab_first.call_deferred(v)


# --- reconstruction

var theory: Dictionary = {}


func reconstruct() -> void:
	game.set_mode(Game.Mode.PAGE)
	_page(0.45)
	back = _resume
	var r: Dictionary = game.case()["recon"]
	var v: VBoxContainer = _column(Vector2.ZERO, 760, true)
	v.add_child(Look.label("How it went, then:", 26, "type", Look.FADED))
	var first: Button = null
	for s: Dictionary in r["slots"]:
		var i: int = -1
		for k: int in (s["options"] as Array).size():
			if s["options"][k][0] == theory.get(s["id"], ""):
				i = k
		var cur: String = s["options"][i][1] if i >= 0 else "..."
		var b: Button = Look.choice("%s   %s" % [s["ask"], cur], 33, func() -> void:
			theory[s["id"]] = s["options"][(i + 1) % (s["options"] as Array).size()][0]
			theory["_at"] = s["id"]
			reconstruct(), "hand", Look.INK if i >= 0 else Look.FADED, 740)
		v.add_child(b)
		if first == null or theory.get("_at", "") == s["id"]:
			first = b
	if Reconstruction.complete(r, theory):
		v.add_child(Look.choice("Go on, then. Show me.", 36, func() -> void:
			close()
			var st: Stage = Stage.new()
			st.game = game
			st.theory = theory.duplicate()
			game.add_child(st)
			st.run(), "hand", Look.RED))
	v.add_child(Look.choice("Not yet.", 28, _resume, "hand", Look.FADED))
	first.grab_focus.call_deferred()


# --- court

var court: Hearing
var trial_lines: Array[String] = []


func hearing() -> void:
	game.set_mode(Game.Mode.PAGE)
	court = Hearing.new(game.case(), State.data)
	_accuse()


## A case may end somewhere other than a courtroom, with its own words for it.
func _word(key: String, normal: String) -> String:
	return court.h.get("words", {}).get(key, normal)


func _court_page(line: String) -> VBoxContainer:
	_page(0.28)
	var v: VBoxContainer = _column(Vector2(330, 0), 780, true)
	if line != "":
		v.add_child(Look.label(line, 29, "book", Look.INK, 760))
	return v


func _accuse() -> void:
	back = _resume
	var v: VBoxContainer = _court_page(_word("ask", "\"Mr Crane,\" says the judge. \"Whom are we here about?\""))
	for a: Array in game.case()["hearing"]["accusable"]:
		v.add_child(Look.choice(a[1], 34, func() -> void:
			court.accused = a[0]
			if a[0] == "nobody":
				_verdict()
			else:
				_exhibits(""), "hand", Look.INK, 760))
	v.add_child(Look.choice(_word("wait", "A moment, your honour."), 28, _resume, "hand", Look.FADED))
	Look.grab_first.call_deferred(v)


func _exhibits(focus: String) -> void:
	back = _accuse
	var v: VBoxContainer = _court_page(_word("put", "What goes in front of the court. Anything you put in, counsel may ask how you got."))
	var target: Button = null
	for e: Dictionary in court.available():
		var on: bool = court.submitted.has(e["id"])
		var b: Button = Look.choice(("x  " if on else "-  ") + str(e["name"]), 27, func() -> void:
			if on:
				court.submitted.erase(e["id"])
			else:
				court.submitted.append(e["id"])
			_exhibits(e["id"]), "hand", Look.RED if on else Look.INK, 760)
		v.add_child(b)
		if e["id"] == focus:
			target = b
	v.add_child(Look.choice(_word("done", "That's the case, your honour."), 32, _witness, "type", Look.INK))
	if target != null:
		target.grab_focus.call_deferred()
	else:
		Look.grab_first.call_deferred(v)


## Somebody from an earlier case has written in to say what Silas is like.
func _witness() -> void:
	var w: Dictionary = court.witness()
	if w.is_empty():
		_cross(0)
		return
	back = Callable()
	var v: VBoxContainer = _court_page("Rook has a letter. It came to the station, and it asks to be read out the next time I do this. It's from %s.\n\n\"%s\"\n\n%s" % [w["who"], w["t"],
		"She folds it up, and for a moment they all look at me as if I might be worth hearing." if w["good"] else "She reads all of it. She doesn't look at me, and then everybody does."])
	v.add_child(Look.choice("Go on", 32, _cross.bind(0), "type"))
	Look.grab_first.call_deferred(v)


func _cross(i: int) -> void:
	back = Callable()
	var ch: Array[String] = court.challenged()
	if i >= ch.size():
		_verdict()
		return
	var e: Dictionary = court.exhibit(ch[i])
	var v: VBoxContainer = _court_page(_word("cross", "Counsel rises, holding %s as if it might drip.\n\n\"%s\"") % [(e["name"] as String).left(1).to_lower() + (e["name"] as String).substr(1), e["challenge"]["q"]])
	for a: Array in [["truth", "Tell the truth"], ["lie", _word("lie", "Lie, under oath")], ["deflect", "Make them laugh"]]:
		v.add_child(Look.choice(a[1], 34, func() -> void:
			var r: String = court.answer(ch[i], a[0])
			var w: VBoxContainer = _court_page(r)
			w.add_child(Look.choice("Go on", 32, func() -> void: _cross(i + 1), "type"))
			Look.grab_first.call_deferred(w), "hand"))
	Look.grab_first.call_deferred(v)


func _verdict() -> void:
	back = Callable()
	State.apply(["outcome " + court.verdict()])
	close()
	Sound.play("metronome", 4.0, 0.5)
	game.set_mode(Game.Mode.WALK)
	game.after_change()
