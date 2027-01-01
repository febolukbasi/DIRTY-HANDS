class_name TalkUI
extends CanvasLayer
## Conversation. The camera sits close and slightly off centre; your questions are on a strip of notepaper.

var game: Game
var npc: String = ""
var person: Person
var talk: Talk
var queue: Array[Dictionary] = []
var line: Dictionary = {}
var sheet: PanelContainer
var list: VBoxContainer
var playing: bool = false
var cam_from: Transform3D
var cam_to: Transform3D
var t: float = 0.0
var opened_book: int = -9


func _ready() -> void:
	layer = 7
	sheet = Look.paper("Questions")
	sheet.visible = false
	sheet.rotation_degrees = 0.7
	add_child(sheet)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	sheet.add_child(Look.scroller(list, 940.0))
	sheet.minimum_size_changed.connect(func() -> void:
		if sheet.visible:
			sheet.reset_size()
			_place.call_deferred())


func start(who: String) -> void:
	if not game.case().get("talk", {}).has(who):
		return
	npc = who
	person = game.builder.people[who]
	talk = Talk.new(who, game.case(), State.data)
	game.set_mode(Game.Mode.TALK)
	game.hud.hint.text = ""
	var cam: Camera3D = game.player.cam
	cam_from = cam.global_transform
	var face: Vector3 = person.eye_point()
	var dir: Vector3 = cam_from.origin - face
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.2 else person.global_basis.z
	# Never film the back of somebody's head.
	var fwd: Vector3 = person.global_basis.z
	if dir.dot(fwd) < 0.45:
		dir = (fwd + dir * 0.4).normalized()
	var eye: Vector3 = face + dir * 0.92 + Vector3.UP * 0.02
	var side: Vector3 = dir.cross(Vector3.UP).normalized()
	cam_to = Transform3D(Basis.looking_at(face - eye + side * -0.17 + Vector3.DOWN * 0.03), eye)
	t = 0.0
	game.player.fov_goal = 36.0
	game.hud.bar_goal = 1.0
	Sound.duck(true)
	_play(talk.open(), "How we began")


func _process(dt: float) -> void:
	if npc == "":
		return
	if game.notebook.root.visible:
		opened_book = Engine.get_process_frames()
		return
	if Engine.get_process_frames() <= opened_book + 1:
		return
	t = minf(1.0, t + dt * 1.5)
	var k: float = t * t * (3.0 - 2.0 * t)
	var cam: Camera3D = game.player.cam
	var drift: Vector3 = Vector3(sin(game.time * 0.3), cos(game.time * 0.23), 0) * 0.004 * (1.0 if Settings.g("sway") else 0.0)
	cam.global_transform = cam_from.interpolate_with(cam_to.translated_local(drift), k)
	game.player.dof(0.9 * k)
	person.talking = lerpf(person.talking, 1.0 if playing and line.get("who", "") == npc and game.hud.reveal < game.hud.sub.text.length() + 6 else 0.0, 1.0 - exp(-dt * 10.0))
	if not playing:
		if Input.is_action_just_pressed("cancel"):
			finish()
		return
	if Input.is_action_just_pressed("jot"):
		_jot()
	elif Input.is_action_just_pressed("touch") or Input.is_action_just_pressed("cancel"):
		if game.hud.reveal < game.hud.sub.text.length():
			game.hud.reveal = 9999.0
		else:
			_next()
	elif game.hud.sub.text == "":
		_next()


var about: String = ""


## "what" is the question this answers. Without one it's the same question, pushed harder.
func _play(lines: Array[Dictionary], what: String = "") -> void:
	if what != "":
		about = what
	State.data.remember(npc, about, lines)
	_speak(lines)


func _speak(lines: Array[Dictionary]) -> void:
	queue = lines.duplicate()
	sheet.visible = false
	playing = true
	_next()


func _next() -> void:
	if queue.is_empty():
		playing = false
		line = {}
		game.hud.hush()
		game.after_change()
		if State.data.outcome != "" or State.data.pending_scene != "":
			finish()
			return
		_menu()
		return
	line = queue.pop_front()
	var who: String = line.get("who", "")
	var secs: float = game.hud.say(who, line["t"])
	Sound.voice(who, line["t"], secs)
	if line.has("tell") and line["tell"] != "" and game.builder.people.has(who if who != "" else npc):
		(game.builder.people[who if who != "" else npc] as Person).tell(line["tell"])
	# The room listens too: the better the lie, the less music there is.
	Sound.tension(float(line.get("lie", 0.0)))


func _jot() -> void:
	if line.is_empty():
		return
	if line.has("jot") and line["jot"] != "":
		game.record({"note": line["jot"]})
	else:
		var who: String = line.get("who", "")
		var q: String = line["t"] if who == "" else "%s: \"%s\"" % ["Me" if who == "silas" else DB.person_name(who).split(" ")[-1 if who in ["vera"] else 0], line["t"]]
		game.record({"say": q})


func _menu() -> void:
	Look.clear(list)
	var w: float = 520.0
	if not talk.lawyered():
		if not talk.last_topic.is_empty() and not talk.last_topic.get("hint", false) and not talk.last_topic.get("report", false):
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 20)
			for a: String in Talk.APPROACHES:
				row.add_child(Look.choice({"charm": "charm", "provoke": "provoke", "flatter": "flatter", "silence": "say nothing", "lie": "lie"}[a], 26, func() -> void: _play(talk.press(a)), "hand", Look.RED))
			list.add_child(row)
			list.add_child(_rule())
		for tp: Dictionary in talk.topics():
			if tp.has("choices"):
				for i: int in (tp["choices"] as Array).size():
					if not State.check(tp["choices"][i].get("when")):
						continue
					list.add_child(Look.choice(tp["choices"][i]["label"], 29, func() -> void: _play(talk.ask(tp["id"], i), tp["choices"][i]["label"]), "hand", Look.INK, w))
				list.add_child(_rule())
				continue
			var label: String = tp["ask"]
			if tp.has("confirm"):
				label += "  (%s)" % tp["confirm"]
			list.add_child(Look.choice(label, 29, func() -> void: _ask(tp), "hand", Look.INK, w))
		if not State.data.notes.is_empty():
			list.add_child(Look.choice("Show them something from the notebook...", 26, func() -> void: game.notebook.open(true), "hand", Look.FADED, w))
			list.add_child(Look.choice("Read them a note, and get it wrong...", 26, func() -> void: game.notebook.open(true, true), "hand", Look.FADED, w))
	if not State.data.talks.get(npc, {}).is_empty():
		list.add_child(Look.choice("Go back over what was said...", 26, _over_again, "hand", Look.FADED, w))
	list.add_child(Look.choice("That's all, for now.", 26, finish, "hand", Look.FADED, w))
	sheet.visible = true
	sheet.reset_size()
	_place.call_deferred()
	Look.grab_first.call_deferred(list)


func _rule() -> Control:
	var l: ColorRect = ColorRect.new()
	l.color = Color(Look.FADED, 0.35)
	l.custom_minimum_size = Vector2(0, 1.5)
	return l


func _place() -> void:
	var s: Vector2 = game.hud.dot.size
	sheet.position = Vector2(s.x - sheet.size.x - 60, maxf(30.0, (s.y - sheet.size.y) * 0.5))


func _ask(tp: Dictionary) -> void:
	var lines: Array[Dictionary] = [{"who": "silas", "t": tp["ask"]}]
	if tp.get("report", false) or tp.get("hint", false):
		lines.clear()
	lines.append_array(talk.ask(tp["id"]))
	_play(lines, tp["ask"])


## Nobody has to catch everything the first time. It changes nothing: they only say it again in his head.
func _over_again() -> void:
	Look.clear(list)
	list.add_child(Look.label("What was it they said?", 26, "type", Look.FADED))
	for q: String in State.data.talks.get(npc, {}):
		var l: Array[Dictionary] = []
		l.assign(State.data.talks[npc][q])
		list.add_child(Look.choice(q, 29, _speak.bind(l), "hand", Look.INK, 520.0))
	list.add_child(Look.choice("Never mind.", 26, _menu, "hand", Look.FADED, 520.0))
	sheet.reset_size()
	_place.call_deferred()
	Look.grab_first.call_deferred(list)


func present(note: String, wrongly: bool = false) -> void:
	_play(talk.wrong(note) if wrongly else talk.show(note), "What I showed them")


func finish(back: bool = true) -> void:
	if npc == "":
		return
	talk.leave()
	person.talking = 0.0
	npc = ""
	playing = false
	sheet.visible = false
	game.hud.hush()
	game.hud.bar_goal = 0.0
	Sound.duck(false)
	Sound.tension(0.0)
	game.player.dof(0.0)
	game.player.fov_goal = Settings.g("fov")
	var cam: Camera3D = game.player.cam
	cam.transform = Transform3D(Basis(Vector3.RIGHT, game.player.pitch), Vector3(0, Player.EYE, 0))
	State.data.gossip(game.builder.people.keys(), game.case().get("contradictions", []))
	if not back:
		return
	game.set_mode(Game.Mode.WALK)
	var sc: String = State.data.pending_scene
	if sc != "":
		game.enter(sc)
	else:
		game.after_change()
