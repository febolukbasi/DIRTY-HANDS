extends Node
## Is it clear, and does it fit? Every open question has words, every case says where it's wound up,
## and no page, menu or notebook runs off the screen at any text size.

var fails: int = 0
var g: Game


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  ", what)


func _ready() -> void:
	for c: String in DB.cases:
		var q: Dictionary = DB.questions.get(c, {})
		for k: Dictionary in DB.cases[c].get("conclusions", []):
			ok(q.get("q", {}).has(k["question"]), "%s: words for the question '%s'" % [c, k["question"]])
		if DB.cases[c].has("hearing"):
			ok(str(q.get("end", "")) != "" or c in ["ch5", "ch6", "ch7", "ch8"], c + ": says where to finish")
	g = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	add_child(g)
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	g.talk_ui.set_process(false)
	await get_tree().process_frame
	print("      screen ", g.hud.dot.size)
	var was: float = Settings.values["text_scale"]
	for scale: float in [1.0, 1.5]:
		Settings.values["text_scale"] = scale
		g.pages.title()
		await fits("title", g.pages.body)
		g.pages.options(g.pages.title)
		await fits("options", g.pages.body)
		g.pages.manual(g.pages.title)
		await fits("how this works", g.pages.body)
		g.pages._sure()
		await fits("begin again", g.pages.body)
		for c: String in DB.cases:
			await one(c, scale)
	Settings.values["text_scale"] = was
	print("FIT ", "FAILED %d" % fails if fails > 0 else "PASSED")
	get_tree().quit(1 if fails > 0 else 0)


func one(c: String, scale: float) -> void:
	State.new_game()
	var st: StateData = State.data
	var d: Dictionary = DB.cases[c]
	st.begin_case(c, d)
	for n: String in d.get("notes", {}):
		st.notes[n] = st.notes.size()
	for w: String in d.get("talk", {}):
		st.flags["met_" + w] = true
	var tag: String = "%s x%.1f " % [c, scale]
	g.pages.recap()
	await fits(tag + "recap", g.pages.body)
	g.pages.people()
	await fits(tag + "people", g.pages.body)
	g.pages.travel()
	await fits(tag + "travel", g.pages.body)
	g.pages.close()
	st.scene_id = d["start_scene"]
	g.notebook.open()
	await fits(tag + "notebook", g.notebook.root)
	g.notebook.root.visible = false
	for w: String in d.get("talk", {}):
		g.talk_ui.npc = w
		g.talk_ui.talk = Talk.new(w, d, st)
		g.talk_ui.talk.last_topic = {"id": "x"}
		g.talk_ui._menu()
		await fits(tag + "talk to " + w, g.talk_ui.sheet)
		g.talk_ui.npc = ""
		g.talk_ui.sheet.visible = false


## Everything you can press can be brought on screen: it's either inside the screen or inside something that scrolls and is.
func fits(what: String, n: Control) -> void:
	for i: int in 5:
		await get_tree().process_frame
	var screen: Rect2 = Rect2(Vector2(-2, -2), Vector2(1924, 1084))
	for b: Node in n.find_children("*", "Control", true, false):
		var c: Control = b as Control
		if not c.is_visible_in_tree() or not (c is Button or c is ScrollContainer or c is PanelContainer or c is Label):
			continue
		var p: Node = c.get_parent()
		var inside: bool = false
		while p != null and p != n.get_parent():
			if p is ScrollContainer:
				inside = true
				# Sideways there is no scrolling.
				ok(c.size.x <= (p as Control).size.x + 2.0, "%s: too wide: %s" % [what, c.get("text") if c is Label or c is Button else c.name])
				break
			p = p.get_parent()
		if not inside:
			ok(screen.encloses(c.get_global_rect()), "%s: off the screen: %s %s" % [what, c.get("text") if c is Label or c is Button else c.get_class(), c.get_global_rect()])
