class_name Notebook
extends CanvasLayer
## Left page: what you wrote. Right page: what it might mean. Tick two or more notes and see what they say together.

var game: Game
var root: Control
var left: VBoxContainer
var right: VBoxContainer
var picked: Array[String] = []
var showing: bool = false
var wrongly: bool = false
var head: Label
var scroll: ScrollContainer
var opened: int = 0


func _ready() -> void:
	layer = 9
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.01, 0.012, 0.016, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 170
	row.offset_right = -170
	row.offset_top = 60
	row.offset_bottom = -60
	row.add_theme_constant_override("separation", 4)
	root.add_child(row)
	for i: int in 2:
		var p: PanelContainer = Look.paper()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(p)
		var v: VBoxContainer = VBoxContainer.new()
		p.add_child(v)
		if i == 0:
			head = Look.label("", 24, "type", Look.FADED)
			v.add_child(head)
		var sc: ScrollContainer = ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.follow_focus = true
		v.add_child(sc)
		var inner: VBoxContainer = VBoxContainer.new()
		inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inner.add_theme_constant_override("separation", 7)
		sc.add_child(inner)
		if i == 0:
			left = inner
			scroll = sc
		else:
			right = inner


func open(show_mode: bool = false, wrong_mode: bool = false) -> void:
	showing = show_mode
	wrongly = wrong_mode
	picked.clear()
	if not showing:
		game.set_mode(Game.Mode.PAGE)
	root.visible = true
	opened = Engine.get_process_frames()
	Sound.play("page")
	_fill()
	Look.grab_first.call_deferred(left)


func close() -> void:
	root.visible = false
	if not showing:
		game.set_mode(Game.Mode.WALK)
		game.after_change()


func _process(_dt: float) -> void:
	if root.visible and Engine.get_process_frames() > opened and (Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("notebook")):
		get_viewport().set_input_as_handled()
		close.call_deferred()


func _fill() -> void:
	var st: StateData = State.data
	head.text = "%s        %s" % [game.case().get("title", ""), Rules.format_time(st.clock)]
	Look.clear(left)
	var ids: Array = st.notes.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return st.notes[a] > st.notes[b])
	if ids.is_empty():
		left.add_child(Look.label("Nothing yet. I should look at things, and write down the ones that look back.", 32, "hand", Look.FADED, 560))
	for id: String in ids:
		var on: bool = picked.has(id)
		var b: Button = Look.choice(("x  " if on else "-  ") + DB.note_text(id), 30, func() -> void: _tick(id), "hand", Look.RED if on else Look.INK, 560)
		b.set_meta("id", id)
		left.add_child(b)
	_right()


func _tick(id: String) -> void:
	if showing:
		root.visible = false
		game.talk_ui.present(id, wrongly)
		return
	if picked.has(id):
		picked.erase(id)
	else:
		picked.append(id)
	Sound.play("scribble", -14.0)
	_fill()
	for b: Node in left.get_children():
		if b.has_meta("id") and b.get_meta("id") == id:
			(b as Button).grab_focus()


func _right() -> void:
	Look.clear(right)
	if showing:
		right.add_child(Look.label(("Get which one wrong, for %s?" if wrongly else "Show %s which?") % DB.person_name(game.talk_ui.npc), 34, "hand", Look.FADED, 560))
		if wrongly:
			right.add_child(Look.label("I read it out with one small thing changed. Most people let it go. It's the ones who can't.", 27, "hand", Look.FADED, 560))
		right.add_child(Look.choice("Never mind.", 30, close, "hand", Look.INK))
		return
	var st: StateData = State.data
	if picked.size() >= 2:
		var r: Array[Dictionary] = Deduction.readings(game.case(), picked, st)
		if r.is_empty():
			right.add_child(Look.label("Side by side, they've nothing to say to each other.", 32, "hand", Look.FADED, 560))
		else:
			right.add_child(Look.label("Side by side, that could mean:", 24, "type", Look.FADED))
			for c: Dictionary in r:
				right.add_child(Look.choice(c["statement"], 34, func() -> void: _accept(c), "hand", Look.INK, 560))
	elif picked.size() == 1:
		right.add_child(Look.label("And what else?", 32, "hand", Look.FADED, 560))
	else:
		right.add_child(Look.label("Tick two or more things that belong together.", 28, "hand", Look.FADED, 560))
	if picked.is_empty() and not Lives.met(game.case(), st).is_empty():
		right.add_child(Look.choice("Sum somebody up in a line.", 28, func() -> void:
			root.visible = false
			game.pages.people(), "hand", Look.INK))
	if not st.beliefs.is_empty():
		right.add_child(Look.label("\nWhat I think, today:", 24, "type", Look.FADED))
		for q: String in st.beliefs:
			var c: Dictionary = Deduction.find(game.case(), st.beliefs[q])
			right.add_child(Look.label("* " + str(c.get("statement", "")), 32, "hand", Color("#27384a"), 560))
	var asks: Array[String] = Lives.open_questions(game.case(), st)
	if picked.is_empty() and not asks.is_empty():
		right.add_child(Look.label("\nStill bothering me:", 24, "type", Look.FADED))
		for q: String in asks:
			right.add_child(Look.label("?  " + q, 30, "hand", Look.INK, 560))
	var end: String = DB.questions.get(st.case_id, {}).get("end", "")
	if picked.is_empty() and end != "" and not st.beliefs.is_empty():
		right.add_child(Look.label("\nWhen I'm sure:", 24, "type", Look.FADED))
		right.add_child(Look.label(end, 30, "hand", Look.INK, 560))
	if picked.is_empty() and game.case().has("recon") and st.beliefs.size() >= 2 and game.case()["recon"]["scene"] != st.scene_id and Rules.check(game.case()["recon"].get("when", ""), st):
		right.add_child(Look.label("I could walk it through, back at: %s." % DB.scenes[game.case()["recon"]["scene"]]["name"], 27, "hand", Look.FADED, 560))
	if game.case().has("recon") and game.case()["recon"]["scene"] == st.scene_id and st.beliefs.size() >= 2 and Rules.check(game.case()["recon"].get("when", ""), st):
		right.add_child(Look.choice("\nStage it. Walk it through.", 34, func() -> void:
			root.visible = false
			game.pages.reconstruct(), "hand", Look.RED))


func _accept(c: Dictionary) -> void:
	Deduction.accept(c, State.data)
	picked.clear()
	Sound.play("scribble")
	_fill()
	Look.grab_first.call_deferred(right)
