class_name Game
extends Node3D
## The conductor. One mode at a time; every screen returns here.

enum Mode { MENU, WALK, HOLD, TALK, PAGE, WORK, CUT, DRIVE }

var mode: Mode = Mode.MENU
var builder: Builder
var world: Node3D
var player: Player
var hud: Hud
var hands: Hands
var talk_ui: TalkUI
var notebook: Notebook
var pages: Pages
var menu: PauseMenu
var perf: Perf
var clock_acc: float = 0.0
var time: float = 0.0
var focus_left: float = 1.0
var tutor: Tutor = Tutor.new()
var focus_amt: float = 0.0
var focus_on: bool = false
var stare: Dictionary = {}
var busy: bool = false
var ending: bool = false
var idle_lines: Array = []
var fired: Dictionary = {}


func _ready() -> void:
	Controls.install()
	Loader.ask_surfaces()
	player = Player.new()
	add_child(player)
	player.enabled = false
	player.set_physics_process(false)
	player.step.connect(func() -> void: Sound.step(_floor_kind()))
	hud = Hud.new()
	add_child(hud)
	hands = Hands.new()
	hands.game = self
	add_child(hands)
	hud.wrote.connect(func() -> void: hands.arms.write())
	talk_ui = TalkUI.new()
	talk_ui.game = self
	add_child(talk_ui)
	notebook = Notebook.new()
	notebook.game = self
	add_child(notebook)
	pages = Pages.new()
	pages.game = self
	add_child(pages)
	menu = PauseMenu.new()
	menu.game = self
	add_child(menu)
	perf = Perf.new()
	perf.game = self
	add_child(perf)
	Settings.changed.connect(func() -> void:
		player.fov_goal = Settings.g("fov")
		if builder != null:
			builder.quality(int(Settings.g("preset"))))
	tutor.game = self
	pages.title()


func st() -> StateData:
	return State.data


func case() -> Dictionary:
	return DB.case_data()


func mouse(free: bool) -> void:
	var want: Input.MouseMode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED
	if menu != null and menu.on:
		menu.had_mouse = want
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = want
	hud.dot.visible = not free or mode == Mode.HOLD


func set_mode(m: Mode) -> void:
	mode = m
	hud.name_it("")
	player.enabled = m == Mode.WALK
	mouse(m in [Mode.MENU, Mode.PAGE, Mode.TALK])
	hud.cursor_mode = m == Mode.HOLD
	if m != Mode.WALK:
		_end_focus()


# --- cases and scenes

func new_game() -> void:
	State.new_game()
	start_case("opening")


func start_case(id: String, by_car: bool = false) -> void:
	ending = false  # the last life may have been left in the middle of its paper
	fired.clear()
	st().begin_case(id, DB.cases[id])
	if case().get("hub", false):
		st().clock = City.waking(st())
	if by_car:
		st().pending_scene = Road.SCENE
		Road.lay(st())
	_connect()
	mode = Mode.CUT
	Loader.ask(st().pending_scene)
	await hud.fade_to(1.0, 0.6)
	pages.close()
	await hud.show_card("%s\n\n%s" % [case()["subtitle"], case()["card"]], 4.6)
	await enter(st().pending_scene)


func _connect() -> void:
	if not st().cue.is_connected(_on_cue):
		st().cue.connect(_on_cue)


func resume() -> void:
	## After loading a save.
	_connect()
	ending = false
	pages.close()
	await enter(st().scene_id, true)


func enter(scene: String, keep_place: bool = false) -> void:
	busy = true
	if scene == Road.SCENE:
		Road.lay(st())
	Loader.ask(scene)
	await hud.fade_to(1.0, 0.5)
	while not Loader.collect():
		await get_tree().process_frame
	hud.hush()
	talk_ui.finish(false)
	hands.drop(true)
	if world != null:
		remove_child(world)
		world.queue_free()
	st().pending_scene = ""
	var came_from: String = st().scene_id
	st().scene_id = scene
	var d: Dictionary = DB.scenes[scene]
	if case().get("hub", false) or scene == Road.SCENE:
		d = City.at_hour(d, st())
	builder = Builder.new()
	world = builder.build(d, st())
	builder.dress(d, scene)
	add_child(world)
	Loader.settle(scene)
	if d.has("city"):
		var city: City = City.new()
		world.add_child(city)
		city.start(self, d)
	if scene == "apartment" and st().flags.has("k_guest_page") and st().outcomes.size() % 3 == 0 and not st().flags.has("k_touched_%d" % st().outcomes.size()):
		if WallPage.disturb(st()):
			st().flags["k_touched_%d" % st().outcomes.size()] = true
	if scene == "apartment":
		var it: String = Lives.moved_now(st())
		if builder.props.has(it):
			var mv: Prop = builder.props[it]
			mv.position += Vector3(0.05, 0, 0.0)
			mv.rotation.y += deg_to_rad(105.0)
			mv.home = mv.transform
			mv.set_meta("moved", it)
	if builder.props.has("wall"):
		WallPage.dress(builder.props["wall"], st())
	if builder.props.has("my_car") and scene != Road.SCENE and st().flags.has("k_car_moved"):
		var mc: Prop = builder.props["my_car"]
		mc.position = Vector3(st().num("k_car_x"), mc.position.y, st().num("k_car_z"))
		mc.rotation.y = st().num("k_car_yaw")
		mc.home = mc.transform
	if case().has("chess") and builder.props.has(case()["chess"]["board"]) and st().flags.has("chess_fen"):
		var cb: Prop = builder.props[case()["chess"]["board"]]
		ChessTable._clear_board(cb.model)
		ChessTable.dress(cb.model, st().flags["chess_fen"])
	hands.arrive()
	# Come out of the door you went in by.
	var sp: Dictionary = (d.get("spawns", {}) as Dictionary).get(came_from, d["spawn"])
	player.place(Builder.v3(sp["at"]), sp["yaw"])
	if keep_place and not st().player.is_empty():
		var p: Dictionary = st().player
		player.place(Builder.v3(p["at"]), rad_to_deg(p["yaw"]))
		player.pitch = p["pitch"]
	player.set_physics_process(true)
	player.fov_goal = Settings.g("fov")
	Sound.ambience(d.get("ambience", []))
	Sound.music(d.get("music", ""))
	mode = Mode.CUT
	await _warm()
	busy = false
	set_mode(Mode.WALK)
	hud.hint.text = ""
	if scene == Road.SCENE:
		var road: Road = Road.new()
		world.add_child(road)
		road.start(self)
	var here: Node3D = world
	await hud.fade_to(0.0, 1.2)
	if world != here or mode == Mode.MENU:
		return  # he left for the title, or another save, while it was fading in
	if d.has("on_enter") and not st().flags.has("entered_" + scene):
		run_lines(d["on_enter"])
	st().flags["entered_" + scene] = true
	if DB.cases.has(st().case_id) and not keep_place:
		State.save_game("auto")
	for who: String in builder.people:
		var p: Person = builder.people[who]
		if p.visible and p.data.get("auto_talk_start", false) and not st().flags.has("met_" + who):
			talk_ui.start(who)


## Looks once in every direction behind the black, so nothing has to be prepared while the player watches.
func _warm() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var y: float = player.yaw
	hands.arms.write()
	for i: int in 8:
		player.yaw = y + TAU * i / 8.0
		player._aim()
		await get_tree().process_frame
	player.yaw = y
	player._aim()
	hands.arms.calm()


func _on_cue(c: String) -> void:
	if c.begins_with("note:") and not busy:
		hud.write(DB.note_text(c.substr(5)))
	match c:
		"unlocked": Sound.play("lock_open")
		"hatch_lift": hands.lift_hatch()
		"chess": ChessTable.new().start.call_deferred(self)
		"realise":
			Sound.music("urgent")
			hud.say("silas", "Mrs Lisle. What time do you make it?")
	hands.cue(c)
	if builder != null:
		builder.refresh.call_deferred(st())


func after_change() -> void:
	## Call after anything that may have altered the state.
	if builder != null:
		builder.refresh(st())
	_events()


func _events() -> void:
	for i: int in (case().get("events", []) as Array).size():
		var e: Dictionary = case()["events"][i]
		var key: String = "event_%d" % i
		if st().flags.has(key) or st().clock < Rules.parse_time(e["at"]):
			continue
		if e.has("when") and not State.check(e["when"]):
			st().flags[key] = true
			continue
		st().flags[key] = true
		State.apply(e.get("do", []))
		if e.has("say"):
			say_raw(e["say"])
		if builder != null:
			builder.refresh(st())
	var dl: Dictionary = case().get("deadline", {})
	if not dl.is_empty() and st().clock >= Rules.parse_time(dl["time"]) and st().outcome == "" and not st().flags.has("deadline_done"):
		if st().flags.has("edmund_out"):
			return
		st().flags["deadline_done"] = true
		State.apply(dl["do"])
	if st().flags.has("riding") and st().scene_id != Road.SCENE and mode == Mode.WALK and not busy:
		enter(Road.SCENE)
		return
	if st().pending_case != "" and not ending and mode in [Mode.WALK, Mode.HOLD, Mode.WORK]:
		var n: String = st().pending_case
		st().pending_case = ""
		start_case(n, st().flags.has("by_car"))
		return
	if st().outcome != "" and not ending and mode in [Mode.WALK, Mode.HOLD, Mode.WORK]:
		conclude()


func conclude() -> void:
	ending = true
	mode = Mode.CUT
	player.enabled = false
	hands.drop(true)
	await get_tree().create_timer(1.2, false, false, true).timeout
	await hud.fade_to(1.0, 1.6)
	var o: Dictionary = case()["outcomes"][st().outcome]
	State.apply(o.get("after", []))
	Sound.ambience([])
	Sound.music("obituary")
	pages.newspaper(o)
	hud.fade_to(0.0, 1.0)


func next_case() -> void:
	if not ending:
		return  # a double click on the last page
	ending = false
	if State.replaying():
		State.end_replay()
		resume()
		return
	var o: Dictionary = case()["outcomes"][st().outcome]
	var n: String = o.get("next", case().get("next", ""))
	if n == "":
		n = "home"
	if n != "" and DB.cases.has(n):
		start_case(n)
	else:
		pages.credits()


# --- frame

## Most cases stay in one place, so going somewhere isn't often enough to save on.
const AUTOSAVE: float = 120.0
var unsaved: float = 0.0


func _process(dt: float) -> void:
	var real: float = dt / maxf(Engine.time_scale, 0.01)
	time += dt
	if builder == null or hud.fade.color.a > 0.99:
		Loader.collect(8)
	if builder == null:
		return
	if busy:
		hands.arms.tick(real)
		return
	builder.tick(time, st())
	builder.follow(player.cam.global_position)
	builder.shade(dt, player.cam.global_position)
	_clock(dt)
	_people(dt)
	match mode:
		Mode.WALK: _walk(real)
		Mode.HOLD: hands.hold_process(real)
	hands.arms.tick(real)
	_focus(real)
	tutor.tick(real)
	hud.hint.visible = not (pages.root.visible or notebook.root.visible)
	st().player = {"at": [player.global_position.x, player.global_position.y, player.global_position.z], "yaw": player.yaw, "pitch": player.pitch}
	unsaved += real
	if unsaved > AUTOSAVE and mode == Mode.WALK and st().outcome == "" and DB.cases.has(st().case_id):
		unsaved = 0.0
		State.save_game("auto")


func _clock(dt: float) -> void:
	if not mode in [Mode.WALK, Mode.HOLD, Mode.WORK] or st().outcome != "":
		return
	var r: Dictionary = case().get("rate", {})
	if r.is_empty():
		return
	var per: float = r["fast"] if State.check(r.get("fast_when", "never")) else r["slow"]
	clock_acc += dt * Settings.clock_rate() / per
	while clock_acc >= 1.0:
		clock_acc -= 1.0
		st().clock += 1
	st().vars["clock_frac"] = clock_acc
	_events()


func _people(dt: float) -> void:
	for id: String in builder.people:
		var p: Person = builder.people[id]
		if not p.visible or p.dead:
			continue
		p.target = player.cam.global_position
		var d: float = p.global_position.distance_to(player.global_position)
		var want: float = 0.0
		if p.data.get("look_at_player", false) and d < 4.5:
			want = 1.0 if talk_ui.npc == id else 0.55 + 0.45 * sin(time * 0.21 + hash(id) % 7)
		p.attention = lerpf(p.attention, clampf(want, 0.0, 1.0), 1.0 - exp(-dt * 2.0))
		if p.motion != null:
			var with_me: bool = talk_ui.npc == id
			p.motion.wander(dt, player.global_position, with_me or mode != Mode.WALK)
			if with_me and p.motion.walk <= 0.0 and is_nan(p.motion.turn_to):
				p.motion.face(player.global_position)
		if p.data.get("auto_talk", false) and d < 2.6 and mode == Mode.WALK and not st().flags.has("met_" + id):
			talk_ui.start(id)


func aimed() -> Dictionary:
	player.ray.force_raycast_update()
	if not player.ray.is_colliding():
		return _distant()
	var c: Object = player.ray.get_collider()
	if c.has_meta("prop"):
		var p: Prop = c.get_meta("prop")
		if p.usable():
			return {"prop": p, "point": player.ray.get_collision_point()}
	if c.has_meta("person"):
		# Something worn by the dead lies inside the area for studying them: look through to it.
		if (c.get_meta("person") as Person).dead:
			var o: Vector3 = player.ray.global_position
			var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(o, player.ray.to_global(player.ray.target_position), 2)
			var skip: Array[RID] = []
			for i: int in 3:
				skip.append((c as CollisionObject3D).get_rid())
				q.exclude = skip
				var h: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
				if h.is_empty():
					break
				c = h["collider"]
				if c.has_meta("prop") and (c.get_meta("prop") as Prop).usable() and (c.get_meta("prop") as Prop).size.length() < 0.5:
					return {"prop": c.get_meta("prop"), "point": h["position"]}
				if not c.has_meta("person"):
					break
			c = player.ray.get_collider()
		return {"person": c.get_meta("person"), "region": c.get_meta("region"), "point": player.ray.get_collision_point()}
	return {}


## House fronts and the like can be studied from across the lawn ("far": metres).
func _distant() -> Dictionary:
	if not builder.props.values().any(func(p: Prop) -> bool: return p.data.has("far")):
		return {}
	var o: Vector3 = player.ray.global_position
	var dir: Vector3 = (player.ray.to_global(player.ray.target_position) - o).normalized()
	var h: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * 30.0, 3))
	if h.is_empty() or not (h["collider"] as Object).has_meta("prop"):
		return {}
	var p: Prop = (h["collider"] as Object).get_meta("prop")
	if p.usable() and p.data.has("far") and o.distance_to(h["position"]) <= float(p.data["far"]):
		return {"prop": p, "point": h["position"]}
	return {}


## The name of a door, or of somebody he's met. Never of anything else: what matters is for the player to say.
func _name_of(a: Dictionary) -> String:
	if a.is_empty() or not Settings.g("names"):
		return ""
	if a.has("person"):
		var p: Person = a["person"]
		return DB.person_name(p.who) if st().flags.has("met_" + p.who) else ""
	var i: Dictionary = (a["prop"] as Prop).info
	var u: Dictionary = i.get("use", {})
	if i.get("travel", false) or u.get("travel", false) or (u.get("do", []) as Array).any(func(e: Variant) -> bool: return str(e).begins_with("goto ")):
		return str(i.get("name", ""))
	return ""


func hands_centre(p: Prop) -> Vector3:
	return Hands.centre_of(p)


func _walk(real: float) -> void:
	var a: Dictionary = aimed()
	hud.touchable = not a.is_empty()
	hud.name_it(_name_of(a))
	if Input.is_action_just_pressed("notebook"):
		notebook.open()
	elif Input.is_action_just_pressed("quicksave"):
		if State.save_game("quick"):
			hud.hint.text = "Saved."
			get_tree().create_timer(1.5, false).timeout.connect(func() -> void: hud.hint.text = "")
	elif Input.is_action_just_pressed("quickload") and State.load_game("quick"):
		resume()
	elif Input.is_action_just_pressed("touch") and not a.is_empty():
		if a.has("person"):
			if player.crouch > 0.5 and pocket(a["person"]):
				pass
			elif (a["person"] as Person).dead:
				if not pages.body_acts(a):
					jot_person(a)
			else:
				talk_ui.start((a["person"] as Person).who)
		else:
			hands.pick(a["prop"])
	elif Input.is_action_just_pressed("jot") and not a.is_empty():
		if a.has("person"):
			jot_person(a)
		else:
			jot_prop(a["prop"], a["point"])


## Crouch, get behind somebody, and touch. If they can see you, they'll say so, and so will everyone else.
func pocket(p: Person) -> bool:
	var d: Dictionary = p.data.get("pocket", {})
	if d.is_empty() or st().flags.has("picked_" + p.who):
		return false
	var to: Vector3 = (player.global_position - p.global_position) * Vector3(1, 0, 1)
	st().flags["picked_" + p.who] = true
	hands.arms.reach(p.global_position + Vector3.UP * 0.95)
	if to.normalized().dot(p.global_basis.z) > 0.25:
		State.apply(["set caught_pickpocket", "add nerve_%s -1" % p.who, "add warm_%s -2" % p.who, "act pickpocket"])
		p.tell("lean_back")
		hud.say(p.who, d.get("caught", "That is my coat, Mr Crane. I'm in it."))
		return true
	Sound.play("pick_up", -14.0)
	State.apply(d.get("do", []))
	if d.has("note") and st().write_note(d["note"]):
		hud.write(DB.note_text(d["note"]))
	hud.say("silas", d["say"])
	after_change()
	return true


## Could this person see the player just now?
func seen_by(who: String) -> bool:
	var p: Person = builder.people.get(who)
	if p == null or not p.visible:
		return false
	var to: Vector3 = player.global_position - p.global_position
	return to.length() < 7.0 and to.normalized().dot(p.global_basis.z) > 0.1


func jot_person(a: Dictionary) -> void:
	var p: Person = a["person"]
	var d: Dictionary = p.data.get("details", {}).get(a["region"], {})
	var far: bool = p.global_position.distance_to(player.global_position) > 1.9
	if not d.is_empty() and Rules.check(d.get("when"), st()) and (not far or focus_amt > 0.5):
		record(d)
	else:
		hud.say("silas", ["Too far. I'm guessing from here, and I don't like my guesses.", "Nothing. Or nothing I've earned yet."][0 if far else 1])


func jot_prop(p: Prop, point: Vector3) -> void:
	var local: Vector3 = p.model.global_transform.affine_inverse() * point
	var d: Dictionary = p.detail_at(local, st())
	if d.is_empty() and p.has_meta("moved"):
		var seen: String = "k_saw_moved_%d" % st().outcomes.size()
		d = {"say": Lives.MOVED[p.get_meta("moved")], "do": [] if st().flags.has(seen) else ["set " + seen, "add k_noticed_moved 1"]}
	if d.is_empty():
		var n: String = str(p.info.get("name", "Something"))
		hud.say("silas", ["%s. It has nothing further to add." % n, "%s, this side. No comment." % n, "I've looked at that. It looked back."][hash(n + str(snappedf(local.x + local.y, 0.05))) % 3])
		return
	record(d)


## Writes down what the player pointed at. The same thing happens whether it matters or not.
func record(d: Dictionary) -> void:
	var fresh: bool = false
	var text: String = ""
	if d.has("say"):
		text = (d["say"] as String).replace("$CLOCK", Rules.format_time(st().clock).capitalize())
		fresh = st().jot(text)
	if d.has("note"):
		fresh = st().write_note(d["note"])
		text = DB.note_text(d["note"])
	State.apply(d.get("do", []))
	if fresh:
		hud.write(text)
	else:
		hud.say("silas", "I've got that already.")
	after_change()


func say_raw(line: String) -> void:
	line = Settings.gory(line)
	var i: int = line.find(": ")
	hud.say(line.substr(0, i), line.substr(i + 2))


func enter_saying(scene: String, lines: Array) -> void:
	await enter(scene)
	run_lines(lines)


func run_lines(lines: Array) -> void:
	for l: String in lines:
		if mode != Mode.WALK:
			return
		say_raw(l)
		await hud.line_done


# --- focus

func _focus(real: float) -> void:
	var want: bool = mode == Mode.WALK and Input.is_action_pressed("focus") and focus_left > 0.0
	if want and not focus_on:
		focus_on = true
		Sound.focus(true)
	elif not want and focus_on:
		_end_focus()
	if focus_on:
		focus_left -= real / [6.0, 4.5, 3.4][int(Settings.g("difficulty"))]
		var a: Dictionary = aimed()
		if a.has("person") and not (a["person"] as Person).dead:
			var p: Person = a["person"]
			stare[p.who] = float(stare.get(p.who, 0.0)) + real
			if stare[p.who] > 3.0:
				stare[p.who] = -6.0
				_noticed(p)
	else:
		focus_left = minf(1.0, focus_left + real * 0.28)
	focus_amt = lerpf(focus_amt, 1.0 if focus_on else 0.0, 1.0 - exp(-real * 7.0))
	Engine.time_scale = lerpf(1.0, 0.3, focus_amt) if mode == Mode.WALK else 1.0
	hud.film.set_shader_parameter("focus", focus_amt)
	if mode == Mode.WALK:
		player.fov_goal = lerpf(float(Settings.g("fov")), 34.0, 1.0 if focus_on else 0.0)


func _end_focus() -> void:
	if focus_on:
		focus_on = false
		Sound.focus(false)


func _noticed(p: Person) -> void:
	_end_focus()
	focus_left = 0.0
	p.tell("shoulders_up")
	p.attention = 1.0
	var n: int = int(st().num("noticed_" + p.who))
	st().vars["noticed_" + p.who] = n + 1
	st().vars["warm_" + p.who] = st().num("warm_" + p.who) - 0.5
	hud.say(p.who, DB.people[p.who].get("noticed", ["Is there something on my face?", "You're doing it again.", "..."])[mini(n, 2)])


## The wall in the room follows the wall on the page.
func redress() -> void:
	if builder != null and builder.props.has("wall"):
		WallPage.dress(builder.props["wall"], st())


func _floor_kind() -> String:
	return DB.scenes.get(st().scene_id, {}).get("floor_sound", "wood")


func _input(e: InputEvent) -> void:
	Controls.heard(e)
