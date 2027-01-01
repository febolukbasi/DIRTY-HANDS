extends Node
## Plays the real game through its real screens, without a picture:
## godot --headless --fixed-fps 60 --path . res://tests/drive.tscn -- part=opening|laundry|morgue|court

var g: Game
var fails: int = 0
var part: String = "opening"


func ok(c: bool, what: String) -> void:
	print("ok    " if c else "FAIL  ", what)
	if not c:
		fails += 1


func frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func until(f: Callable, what: String, limit: int = 3000) -> void:
	for i: int in limit:
		if f.call():
			return
		await get_tree().process_frame
	ok(false, "waited too long for: " + what)


func press(a: String) -> void:
	Input.action_press(a)
	await frames(2)
	Input.action_release(a)
	await frames(2)


func buttons(n: Node) -> Array[Button]:
	var out: Array[Button] = []
	for b: Node in n.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree():
			out.append(b as Button)
	return out


func click(n: Node, text: String) -> bool:
	for b: Button in buttons(n):
		if text in b.text:
			b.pressed.emit()
			await frames(3)
			return true
	ok(false, "no button '%s' among %s" % [text, buttons(n).map(func(b: Button) -> String: return b.text)])
	return false


func _ready() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = s.substr(5)
	g = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	add_child(g)
	Motion.roam = part == "motion"
	await frames(3)
	if DB.cases.has(part) and part not in ["opening"]:
		await tour(part)
	else:
		await call(part)
	print("DRIVE ", part, " ", "FAILED %d" % fails if fails > 0 else "PASSED")
	get_tree().quit(1 if fails > 0 else 0)


## People stretch their legs: they set off, get somewhere clear, and come back. They never do it while spoken to.
func motion() -> void:
	var moved: int = 0
	for sc: String in ["acre_office", "chess_club", "wardrobe_room", "station"]:
		State.new_game()
		State.data.begin_case("house_arrest", DB.cases["house_arrest"])
		g._connect()
		g.pages.close()
		g.enter(sc)
		await until(walking, sc)
		g.player.set_physics_process(false)
		g.player.global_position = Vector3(40, 0, 40)
		var from: Dictionary = {}
		for id: String in g.builder.people:
			from[id] = (g.builder.people[id] as Person).position
		var went: Dictionary = {}
		for i: int in 60 * 70:
			await get_tree().process_frame
			for id: String in g.builder.people:
				var p: Person = g.builder.people[id]
				if p.visible and p.position.distance_to(from[id]) > 0.7:
					went[id] = true
				ok_quiet(p.position.distance_to(from[id]) < 3.6 and absf(p.position.y - (from[id] as Vector3).y) < 0.01, "%s wandered off in %s" % [id, sc])
		print("      %s: %s went for a walk" % [sc, went.keys()])
		moved += went.size()
	ok(moved >= 4, "people walk about: %d" % moved)
	var who: Person = g.builder.people.values()[0]
	who.talking = 1.0
	var most: float = 0.0
	for i: int in 600:
		who.talking = 1.0
		await get_tree().process_frame
		if who.motion != null:
			for k: String in who.motion.hands:
				most = maxf(most, (who.motion.hands[k] as Vector3).length())
	ok(most > 0.1, "hands move with the words: %.2f" % most)
	var reach_: Array[float] = []
	for l: String in ["lean_back", "lean_forward"]:
		who.tell(l)
		await frames(60)
		var sk: Skeleton3D = who.skel
		reach_.append((sk.get_bone_global_pose(sk.find_bone("head")).origin).z)
	ok(reach_[1] > reach_[0] + 0.05, "leaning in and back shows: %.3f m apart" % (reach_[1] - reach_[0]))
	who.tell("hand_still")
	await frames(90)
	ok(who.motion.want.is_empty(), "and stop when it matters")


func ok_quiet(c: bool, what: String) -> void:
	if not c:
		ok(false, what)


func walking() -> bool:
	return g.mode == Game.Mode.WALK and not g.busy and g.hud.fade.color.a < 0.05


## Says everything there is to say to someone, one topic at a time.
func chat(who: String) -> void:
	g.talk_ui.start(who)
	await frames(3)
	var said: int = 0
	for i: int in 4000:
		if g.talk_ui.npc == "":
			break
		if g.talk_ui.playing:
			await press("touch")
			continue
		var b: Array[Button] = buttons(g.talk_ui.list)
		if said >= 24 or b.size() <= 1:
			await press("cancel")
			break
		said += 1
		b[randi() % (b.size() - 1)].pressed.emit()
		await frames(2)
		if g.notebook.root.visible:
			buttons(g.notebook.left)[0].pressed.emit()
			await frames(2)
	await frames(3)
	ok(g.talk_ui.npc == "", "talked to %s (%d exchanges)" % [who, said])


## Picks up every object in the room and tries everything its card offers except the ones named.
func rummage(skip: Array) -> void:
	var n: int = 0
	for id: String in g.builder.props:
		var p: Prop = g.builder.props[id]
		if not p.usable() or skip.has(id):
			continue
		g.hands.pick(p)
		await frames(25)
		ok(g.mode == Game.Mode.HOLD, "holding " + id) if g.mode != Game.Mode.HOLD else null
		for d: Dictionary in p.info.get("details", []):
			g.jot_prop(p, p.model.global_transform * Builder.v3(d["at"]))
			await frames(1)
		for b: Button in buttons(g.hands.list):
			if is_instance_valid(b) and (b.text.begins_with("Smell") or b.text.begins_with("Open") or b.text.begins_with("Look") or b.text.begins_with("Lift the") or b.text.begins_with("Read") or b.text.begins_with("Go through") or b.text.begins_with("Take out")):
				b.pressed.emit()
				await frames(2)
		if g.hands.held != null:
			g.hands.drop()
		await frames(25)
		ok(p.data.has("take") or p.transform.is_equal_approx(p.home), "%s went back where it was" % id) if not p.transform.is_equal_approx(p.home) else null
		n += 1
	ok(n > 0, "handled %d objects" % n)


func link(a: String, b: String) -> void:
	g.notebook.open()
	await frames(2)
	for k: String in [a, b]:
		g.notebook._tick(k)
		await frames(1)
	var r: Array[Button] = buttons(g.notebook.right)
	ok(r.size() > 0, "%s and %s suggest something" % [a, b])
	if r.size() > 0:
		r[0].pressed.emit()
	await frames(2)
	g.notebook.close()
	await frames(2)


## Escape in the middle of whatever is going on: the clock, the speech and the fades must all stand still, then carry on.
func freeze(what: String) -> void:
	await press("pause")
	ok(g.menu.on and get_tree().paused, "Escape pauses during " + what)
	var was: Array = [g.hud.fade.color.a, g.hud.reveal, g.time, State.data.scene_id, g.mode]
	await frames(150)
	ok(was == [g.hud.fade.color.a, g.hud.reveal, g.time, State.data.scene_id, g.mode], "nothing moves while paused during " + what)
	await click(g.menu.body, "Options")
	await press("pause")
	ok(g.menu.on, "Escape steps back out of options")
	await press("pause")
	ok(not g.menu.on and not get_tree().paused, "and out of the menu, during " + what)


func opening() -> void:
	ok(Settings.g("vol_master") <= 0.4, "the game starts quiet")
	await click(g.pages.body, "Begin")
	await frames(20)
	await freeze("the opening titles")
	await until(func() -> bool: return not g.busy and State.data.scene_id == "parlor" and g.hud.fade.color.a > 0.3, "the fade")
	await freeze("a fade")
	await until(walking, "the parlor")
	ok(State.data.scene_id == "parlor", "the game starts in the parlor")
	await rummage([])
	g.talk_ui.start("vera")
	await frames(12)
	await freeze("a conversation")
	g.talk_ui.finish()
	await frames(5)
	await chat("vera")
	# Whatever was missed the first time can be heard again and written down, after a save as well.
	State.data.from_dict(JSON.parse_string(JSON.stringify(State.data.to_dict())))
	g.talk_ui.start("vera")
	await _hush()
	var missed: Array = []
	var clock: int = State.data.clock
	for q: String in State.data.talks["vera"]:
		for l: Dictionary in State.data.talks["vera"][q]:
			if l.get("jot", "") != "" and not State.data.notes.has(l["jot"]):
				missed.append(l["jot"])
				await click(g.talk_ui.list, "Go back over")
				await click(g.talk_ui.list, q)
				for i: int in 300:
					if not g.talk_ui.playing:
						break
					await press("jot" if g.talk_ui.line.get("jot", "") == l["jot"] and not State.data.notes.has(l["jot"]) else "touch")
	ok(not missed.is_empty() and missed.all(func(n: String) -> bool: return State.data.notes.has(n)) and State.data.clock == clock, "what was missed can be gone back over: %s" % [missed])
	g.talk_ui.finish()
	await frames(5)
	await press("notebook")
	ok(g.notebook.root.visible, "the notebook opens")
	await press("cancel")
	await frames(3)
	ok(g.mode == Game.Mode.WALK, "and closes")
	await press("pause")
	ok(g.menu.on and get_tree().paused, "pause opens and stops the world")
	await g.menu.photograph()
	ok(not g.menu.on and g.hud.visible and not get_tree().paused, "a photograph puts everything back")
	await press("pause")
	await click(g.menu.body, "Options")
	for o: Array in Pages.OPTIONS:
		if o[0] in ["fullscreen", "vsync"]:
			continue
		await click(g.menu.body, str(o[1]) + ":")
	await click(g.menu.body, "Done")
	await click(g.menu.body, "Save")
	await until(walking, "play after saving")
	var before: int = State.data.notes.size()
	ok(State.load_game("manual"), "the save loads")
	g.resume()
	await until(walking, "play after loading")
	ok(State.data.notes.size() == before, "notes survive a save")
	State.apply(["set knows_pier"])
	g.pages.travel()
	await click(g.pages.body, "Pier Nine")
	await until(walking, "the boathouse")
	g.hands.pick(g.builder.props["crowbar"])
	await click(g.hands.list, "Pocket")
	g.hands.pick(g.builder.props["padlock"])
	for i: int in 4:
		await click(g.hands.list, "Lever")
	await frames(5)
	ok(State.data.flags.has("hatch_open"), "the padlock gives")
	g.hands.pick(g.builder.props["hatch"])
	await click(g.hands.list, "Lift")
	await until(func() -> bool: return State.data.flags.has("edmund_out"), "the hatch")
	if g.talk_ui.npc == "":
		await frames(5)
		g.talk_ui.start("edmund")
	for i: int in 600:
		if State.data.outcome != "":
			break
		if g.talk_ui.playing:
			await press("touch")
		elif g.talk_ui.npc != "":
			var b: Array = buttons(g.talk_ui.list).filter(func(x: Button) -> bool: return not x.text.begins_with("Show") and not x.text.begins_with("Read them") and not x.text.begins_with("That's all"))
			if b.is_empty():
				await press("cancel")
			else:
				b.pick_random().pressed.emit()
			await frames(2)
		else:
			await frames(3)
			if State.data.outcome == "":
				g.talk_ui.start("edmund")
	ok(State.data.outcome == "saved", "the best ending of the opening plays")
	await until(func() -> bool: return buttons(g.pages.body).size() > 0 and g.pages.root.visible, "the newspaper")
	await click(g.pages.body, "Letters to the editor")
	await click(g.pages.body, "Turn the page")
	await click(g.pages.body, "Go on")
	await until(walking, "the next case")
	ok(State.data.case_id == "house_arrest", "the first full case follows")


func to_case(scene: String, setup: Array) -> void:
	State.new_game()
	State.data.begin_case("house_arrest", DB.cases["house_arrest"])
	g._connect()
	State.apply(setup)
	g.pages.close()
	g.enter(scene)
	await until(walking, scene)


func laundry() -> void:
	await to_case("laundry", [])
	await rummage(["street_door", "car"])
	for who: String in ["nell", "teddy", "gus", "iris", "pell"]:
		await chat(who)
	g.pages.people()
	await frames(3)
	await click(g.pages.body, DB.person_name("nell"))
	await click(g.pages.body, "...")
	await click(g.pages.body, "...")
	ok(State.data.lines.has("nell"), "Silas sums Nell up in a line")
	await click(g.pages.body, "Close the book")
	await until(walking, "and goes back to work")
	State.apply(["item screwdriver", "item crowbar"])
	var car: Prop = g.builder.props["car"]
	g.hands.pick(car)
	await frames(5)
	g.hands.apart.aimed_part = "door_fr"
	await click(g.hands.list, "Undo its screws")
	ok(State.data.items.has("ledger"), "the car gives something up")
	for k: String in car.info["parts"]:
		for n: int in 4:
			if not g.hands.apart.is_off(k):
				g.hands.apart.aimed_part = k
				g.hands.last_point = g.hands.apart.node(k).global_position
				await click(g.hands.list, "Hit it")
	ok((car.info["parts"] as Dictionary).keys().all(func(k: String) -> bool: return State.data.flags.has("off_car_" + k)), "every panel and pane comes off")
	g.hands.drop()
	await frames(30)
	var th: Array = [["who", "stranger"], ["door", "pipe"], ["hand", "right"], ["weapon", "fist"], ["when", "ten"], ["after", "ran"]]
	for x: Array in th:
		g.pages.theory[x[0]] = x[1]
	g.pages.reconstruct()
	await frames(2)
	await click(g.pages.body, "Show me")
	await until(walking, "a staged theory", 9000)
	ok(not State.data.flags.has("recon_fits"), "a bad theory doesn't fit")
	ok(g.builder.people["nell"].visible, "everyone is back afterwards")
	State.apply(["set body_moved"])
	g.after_change()
	g.pages.travel()
	await click(g.pages.body, "The morgue")
	await until(walking, "the morgue")


func morgue() -> void:
	await to_case("morgue", ["clear at_laundry", "set body_moved"])
	await rummage(["way_out", "saw"])
	await chat("bunny")
	State.apply(["clear strap_open", "clear strap_gone", "clear hold", "set bunny_away"])
	g.after_change()
	g.hands.pick(g.builder.props["saw"])
	await click(g.hands.list, "Pocket")
	g.hands.pick(g.builder.props["strap_on"])
	await click(g.hands.list, "The saw")
	ok(g.mode == Game.Mode.WORK, "sawing begins")
	for i: int in 60:
		if g.hands.work == null:
			break
		(g.hands.work as SawWork).side = 1.0 if i % 2 == 0 else -1.0
		await frames(22)
	ok(State.data.flags.has("sawed"), "sawing ends")
	await frames(30)
	ok(not (g.builder.people["gideon"].find_child("mesh_foot_l", true, false) as Node3D).visible, "the foot is gone")
	ok(g.builder.props["foot"].visible, "and is somewhere else")
	await rummage(["way_out"])


func court() -> void:
	await to_case("court", ["note h_treats", "note h_dog", "note h_blood", "note h_log", "note h_wound", "note h_void", "note h_draft", "set sawed", "set k_edmund_saved"])
	await rummage(["docket"])
	await chat("poole")
	g.hands.pick(g.builder.props["docket"])
	await click(g.hands.list, "Begin")
	await click(g.pages.body, "Iris")
	for i: int in g.pages.court.available().size():
		buttons(g.pages.body)[i].pressed.emit()
		await frames(2)
	await click(g.pages.body, "That's the case")
	ok(g.pages.body.find_children("*", "Label", true, false).any(func(l: Node) -> bool: return "Lisle" in (l as Label).text), "somebody from before has written in")
	for i: int in 12:
		if State.data.outcome != "":
			break
		buttons(g.pages.body)[0].pressed.emit()
		await frames(3)
	ok(State.data.outcome == "clean", "an honest hearing holds")
	await until(func() -> bool: return g.pages.root.visible and buttons(g.pages.body).size() > 0, "the newspaper")
	await click(g.pages.body, "Turn the page")
	await click(g.pages.body, "Go on")
	await frames(10)
	ok(g.pages.root.visible, "the credits")


## Can every object and every written detail really be pointed at by someone standing in the room?
func reach() -> void:
	for sc: String in DB.scenes:
		var c: String = "opening" if sc in ["parlor", "boathouse"] else "house_arrest"
		State.new_game()
		State.data.begin_case(c, DB.cases[c])
		State.apply(["set edmund_out", "set iris_at_laundry"] if c == "opening" else ["set iris_at_laundry"])
		g._connect()
		g.pages.close()
		g.enter(sc)
		await until(walking, sc)
		if sc == "laundry":
			g.hands.pick(g.builder.props["back_door"])
			await frames(5)
			await click(g.hands.list, "Push it")
			await until(walking, "the back door lets go of you")
			await frames(60)
			ok(not g.builder.props["back_door"].transform.is_equal_approx(g.builder.props["back_door"].home), "laundry: and it stays open")
			ok((await _legs(Vector3(2.6, 0.05, 2.5), 180.0, 150)).z > 4.4, "laundry: out of the back door and into the yard on his own legs")
			g.player.global_position = Builder.v3(DB.scenes[sc]["spawn"]["at"])
		g.player.set_physics_process(false)
		floor_map = _walk(g.player.global_position)
		for from: String in [""] + Array((DB.scenes[sc].get("spawns", {}) as Dictionary).keys()):
			var sp: Dictionary = DB.scenes[sc]["spawns"][from] if from != "" else DB.scenes[sc]["spawn"]
			var eye: Vector3 = Builder.v3(sp["at"]) + Vector3.UP * 1.5
			var look: Vector3 = Basis(Vector3.UP, deg_to_rad(sp["yaw"])) * Vector3.FORWARD
			var wall: Dictionary = get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + look * 1.4, 1))
			ok(floor_map.has(_cell(eye)) and wall.is_empty(), "%s: you come in%s on your feet, facing the room" % [sc, " from " + from if from != "" else ""])
			for who: Dictionary in DB.scenes[sc].get("people", []):
				var off: Vector3 = (Builder.v3(who["at"]) - Builder.v3(sp["at"])) * Vector3(1, 0, 1)
				ok(off.length() > 1.5 or off.normalized().dot(look) < 0.6, "%s: nobody's nose to nose with you as you come in (%s)" % [sc, who["who"]])
		var bad: Array = []
		var n: int = 0
		for id: String in g.builder.props:
			var p: Prop = g.builder.props[id]
			if not p.usable():
				continue
			n += 1
			if p.data.has("far"):
				for d: Dictionary in p.info.get("details", []):
					g.player.cam.look_at_from_position(Vector3(1.0, 1.6, 3.0), p.model.global_transform * (Builder.v3(d["at"])))
					g.player.ray.force_update_transform()
					var a: Dictionary = g.aimed()
					if a.get("prop") != p or p.detail_at(p.model.global_transform.affine_inverse() * a["point"], State.data).is_empty() and not d.has("when"):
						bad.append(id)
				continue
			if not await _can_aim(p):
				bad.append(id)
		ok(bad.is_empty(), "%s: %d things, unreachable: %s" % [sc, n, bad])
		# Opening or smelling something writes down what's in it, and shows it: through the buttons, as a player would.
		g.player.set_physics_process(true)
		var mute: Array = []
		for id: String in g.builder.props:
			for k: String in ["open", "smell"]:
				var p: Prop = g.builder.props[id]
				var o: Dictionary = p.info.get(k, {})
				var finds: Array = ([o["note"]] if o.has("note") else []) + (o.get("do", []) as Array).filter(func(e: String) -> bool: return e.begins_with("note ")).map(func(e: String) -> String: return e.substr(5))
				if finds.is_empty():
					continue
				State.data.begin_case(_home_of(finds[0]), DB.cases[_home_of(finds[0])])
				g._connect()
				if str(o.get("when", "")).begins_with("note:"):
					State.data.write_note(str(o["when"]).substr(5))
				if p.info.has("lock") and not Rules.check(o.get("when"), State.data):
					g.hands.pick(p)
					await frames(1)
					ok(not buttons(g.hands.list).any(func(b: Button) -> bool: return b.text == o.get("label", "Open it")), "%s: %s stays shut until it's unlocked" % [sc, id])
					g.hands.drop()
					await until(walking, "leaving it")
					State.apply(p.info["lock"]["do"])
				g.hands.pick(p)
				# Some locks hand over what's inside as they give.
				if k != "open" or Rules.check(o.get("when"), State.data):
					await click(g.hands.list, o.get("label", "Open it" if k == "open" else "Smell it"))
				if not finds.all(func(n: String) -> bool: return State.data.notes.has(n) and DB.note_text(n) != "" and DB.note_text(n) in g.hud.scribble_label.text):
					mute.append([id, k])
				g.hands.drop()
				await until(walking, "putting it back")
		ok(mute.is_empty(), "%s: opened, and nothing to show for it: %s" % [sc, mute])
		# Every spot that means something is on the thing itself, where a finger can land, and isn't hidden behind another.
		var lost: Array = []
		for id: String in g.builder.props:
			var p: Prop = g.builder.props[id]
			var inv: Transform3D = p.model.global_transform.affine_inverse()
			for d: Dictionary in p.info.get("details", []):
				if d.has("note") and Rules.check(d.get("when"), State.data) and not _touches(p, inv, d):
					lost.append([id, d["note"]])
		ok(lost.is_empty(), "%s: clues with nowhere to point: %s" % [sc, lost])
		# And what there is to see about people can be seen: their shoes aren't behind a counter.
		g.player.set_physics_process(false)
		var unseen: Array = []
		for who: String in g.builder.people:
			var p: Person = g.builder.people[who]
			for k: String in p.data.get("details", {}):
				if p.data["details"][k].has("note") and p.visible and not _can_see(p, k):
					unseen.append([who, k, p.data["details"][k]["note"]])
		ok(unseen.is_empty(), "%s: can't be seen on them: %s" % [sc, unseen])
		# A pocket can be got at from behind, and hands over what's in it.
		for who: String in g.builder.people:
			var p: Person = g.builder.people[who]
			var d: Dictionary = p.data.get("pocket", {})
			if d.is_empty():
				continue
			if not p.visible and p.data.get("when") is String:
				State.apply(["set " + str(p.data["when"])])
				g.builder.refresh(State.data)
				await frames(3)
			ok(_can_pick(p), "%s: room to get behind %s" % [sc, who])
			g.pocket(p)
			ok(not d.has("note") or State.data.notes.has(d["note"]), "%s: what %s carries is written down" % [sc, who])
		# People, and things that only turn up later: somewhere to stand beside each.
		var cut: Array = []
		for p: Dictionary in DB.scenes[sc]["people"] + DB.scenes[sc]["props"].filter(func(x: Dictionary) -> bool: return x.has("x") and not x.has("far")):
			var at: Vector3 = Builder.v3(p["at"])
			var near: float = 1.6 if p.has("who") else 2.1
			if not floor_map.keys().any(func(c: Vector2i) -> bool: return Vector2(c.x * STEP - at.x, c.y * STEP - at.z).length() < near):
				cut.append(p.get("who", p.get("id", p.get("m"))))
		ok(cut.is_empty(), "%s: cut off: %s" % [sc, cut])


var floor_map: Dictionary = {}
const STEP: float = 0.25


func _cell(v: Vector3) -> Vector2i:
	return Vector2i(roundi(v.x / STEP), roundi(v.z / STEP))


## Holds "forward" and sees where that gets him.
func _legs(from: Vector3, yaw: float, n: int) -> Vector3:
	g.player.global_position = from
	g.player.yaw = deg_to_rad(yaw)
	g.player.pitch = 0.0
	g.player._aim()
	Input.action_press("forward")
	await frames(n)
	Input.action_release("forward")
	return g.player.global_position


## Everywhere you can get to on foot from here: spot -> floor height.
func _walk(from: Vector3) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = get_viewport().world_3d.direct_space_state
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.24
	cap.height = 1.5
	var sq: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	sq.shape = cap
	sq.collision_mask = 9
	sq.exclude = [g.player.get_rid()]
	var seen: Dictionary = {}
	var out: Dictionary = {}
	var todo: Array = [[_cell(from), from.y]]
	var i: int = 0
	while i < todo.size() and out.size() < 90000:
		var c: Array = todo[i]
		i += 1
		if seen.has(c[0]):
			continue
		seen[c[0]] = true
		var at: Vector3 = Vector3(c[0].x * STEP, c[1], c[0].y * STEP)
		# A hair off the grid, so as not to land exactly on the edge of a step.
		var q: Vector3 = at + Vector3(0.011, 0, 0.013)
		var dn: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.5, q + Vector3.DOWN * 0.6, 1))
		if dn.is_empty() or (dn["normal"] as Vector3).y < 0.6:
			continue
		at.y = dn["position"].y
		sq.transform.origin = at + Vector3.UP * 1.0
		if not space.intersect_shape(sq, 1).is_empty():
			continue
		out[c[0]] = at.y
		for n: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			todo.append([c[0] + n, at.y])
	return out


func _can_aim(p: Prop) -> bool:
	var pts: Array = [p.global_transform * g.hands_centre(p)]
	for d: Dictionary in p.info.get("details", []):
		pts.append(p.model.global_transform * Builder.v3(d["at"]))
	var space: PhysicsDirectSpaceState3D = get_viewport().world_3d.direct_space_state
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.24
	cap.height = 1.6
	for q: Vector3 in pts:
		for i: int in 16:
			for r: float in [0.6, 1.0, 1.5, 2.1]:
				var a: float = TAU * i / 16.0
				var at: Vector3 = Vector3(q.x + cos(a) * r, 0, q.z + sin(a) * r)
				var dn: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, q.y + 0.6, at.z), Vector3(at.x, q.y - 2.4, at.z), 1))
				if dn.is_empty() or (dn["normal"] as Vector3).y < 0.7:
					continue
				at.y = dn["position"].y
				if not floor_map.has(_cell(at)):
					continue
				var sq: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
				sq.shape = cap
				sq.transform.origin = at + Vector3.UP * 0.9
				sq.collision_mask = 9
				if not space.intersect_shape(sq, 1).is_empty():
					continue
				g.player.global_position = at
				for eye: float in [Player.EYE, 0.94]:
					g.player.cam.global_position = at + Vector3.UP * eye
					if g.player.cam.global_position.distance_to(q) < 0.05:
						continue
					g.player.cam.look_at(q + Vector3(0.0005, 0, 0.0003))
					if g.aimed().get("prop") == p:
						return true
	return false


## Out of the station by car: Rook gives directions, the streets join up, and the last one leads to the case.
func road() -> void:
	var kinds: Dictionary = {}
	for id: String in DB.cases:
		var p: District = District.plan(id)
		ok(p.route(p.from, p.goal).size() >= 3, "%s: a way there" % id)
		for t: Vector2i in p.ways:
			kinds[p.quarter[t]] = true
			ok((p.ways[t] as Array).size() >= 2 and p.route(p.from, t).size() > 0, "%s: no crossing is cut off" % id)
	ok(kinds.size() == District.QUARTERS.size(), "every quarter turns up somewhere")
	State.new_game()
	g.pages.close()
	g.start_case("last_orders", true)
	await until(func() -> bool: return g.mode == Game.Mode.DRIVE and not g.busy, "the drive")
	var rd: Road = g.world.find_children("*", "Road", true, false)[0] as Road
	ok(rd.drive.free_at(rd.drive.car.global_transform), "the car starts with room round it")
	# Every street on every plan is wide enough, both ways.
	for c: Dictionary in (g.world.find_children("*", "City", true, false)[0] as City).cars:
		(c["node"] as AnimatableBody3D).collision_layer = 0
	await frames(3)
	for t: Vector2i in rd.plan.ways:
		for s: Vector2i in rd.plan.ways[t]:
			for k: float in [0.0, 5.0, 10.0]:
				var f: Vector3 = Vector3(s.x, 0, s.y)
				var side: Vector3 = Vector3(f.z, 0, -f.x) * 1.8
				ok(rd.drive.free_at(Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), rd.plan.centre(t) + f * k + side)), "room to drive %s %s %.0f" % [t, s, k])
	var from: Vector3 = rd.drive.car.global_position
	Input.action_press("forward")
	await frames(200)
	for q: String in ["l", "r"]:
		var gap: float = (g.hands.arms.arms[q]["node"] as Node3D).global_position.distance_to(g.hands.arms.wheel.global_position)
		ok(gap < 0.4, "his hands keep up with the wheel at %.0f m/s (%.2f m)" % [rd.drive.speed, gap])
	Input.action_release("forward")
	ok(rd.drive.car.global_position.distance_to(from) > 6.0, "it drives")
	await freeze("the drive there")
	ok(rd.here in rd.plan.ways, "Rook knows where they are")
	rd.drive.car.global_position = rd.plan.centre(rd.plan.goal)
	await frames(20)
	await press("touch")
	await until(func() -> bool: return g.mode == Game.Mode.WALK and State.data.scene_id == "perpetual_bar", "the case")
	ok(g.player.collision_layer != 0 and g.player.is_physics_processing(), "and Silas is on his feet")
	# The other way: stop, ask twice, and she does it.
	g.start_case("last_orders", true)
	await until(func() -> bool: return g.mode == Game.Mode.DRIVE and not g.busy, "the second drive")
	await frames(30)
	await press("touch")
	await frames(20)
	ok(g.mode == Game.Mode.DRIVE, "she asks first")
	await press("touch")
	await until(func() -> bool: return g.mode == Game.Mode.WALK and State.data.scene_id == "perpetual_bar", "Rook to drive")
	# A dead man in her seat, and a policeman at the window.
	g.start_case("understudies")
	await until(walking, "the waxworks")
	State.apply(["set found_marl", "act stole_body", "set marl_gone", "set riding"])
	g.after_change()
	await until(func() -> bool: return g.mode == Game.Mode.DRIVE and not g.busy, "the ride")
	rd = g.world.find_children("*", "Road", true, false)[0] as Road
	ok(rd.rook.data["who"] == "hollis", "he's in the passenger seat")
	for t: Vector2i in rd.plan.route(rd.plan.from, rd.plan.goal):
		if g.mode == Game.Mode.DRIVE:
			rd.drive.car.global_position = rd.plan.centre(t)
			await frames(6)
	ok(g.mode == Game.Mode.PAGE, "the checkpoint stops the car")
	var pc: Node3D = g.world.find_children("*", "Person", true, false).filter(func(x: Node) -> bool: return (x as Person).data["who"] == "nutley")[0] as Node3D
	var cam: Camera3D = g.player.cam
	ok((-cam.global_basis.z).dot((pc.global_position + Vector3.UP * 1.3 - cam.global_position).normalized()) > 0.7, "and Silas looks at the constable")
	for at: String in ride_ways(rd.ride["barrier"], "stop"):
		ok(rd.ride["barrier"].has(at), "checkpoint answer leads somewhere: " + at)
	rd._barrier("wax")
	rd._barrier("through")
	ok(g.mode == Game.Mode.DRIVE and State.check("act:fooled_police"), "talked past")
	rd.drive.car.global_position = rd.plan.centre(rd.plan.goal)
	await frames(20)
	await press("touch")
	await until(func() -> bool: return g.mode == Game.Mode.WALK and State.data.scene_id == "wax_hall", "Bunny")
	ok(State.data.flags.has("bunny_has_marl") and not State.data.flags.has("riding"), "delivered")


func ride_ways(b: Dictionary, at: String) -> Array:
	var out: Array = []
	for p: Array in b.get(at, {}).get("pick", []):
		out.append(p[1])
		out.append_array(ride_ways(b, p[1]))
	return out


## Silas's rooms and the station: travel, the wall, the wireless, the tray.
func autosave() -> void:
	await to_case("laundry", [])
	State.apply(["set tripped_here"])
	g.player.global_position = Vector3(0, 0.1, 1)
	g.unsaved = Game.AUTOSAVE
	await frames(3)
	ok(State.load_game("auto") and State.data.flags.has("tripped_here") and absf(float(State.data.player["at"][0])) < 0.2, "the game saves itself as you go, where you stand")
	ok(g.unsaved < 1.0, "and not every frame")


## Out of the bottom drawer, through to the end, and home with nothing changed.
func replay() -> void:
	State.new_game()
	State.data.outcomes.merge({"opening": "late", "house_arrest": "open", "clocks": "open"})
	g.pages.close()
	g.start_case("home")
	await until(walking, "the apartment")
	g.enter("station")
	await until(func() -> bool: return walking() and State.data.scene_id == "station", "the station")
	g.pages.files()
	await click(g.pages.body, "bottom drawer")
	await click(g.pages.body, "laundry")
	await until(func() -> bool: return walking() and State.data.case_id == "house_arrest", "the laundry again")
	ok(State.replaying() and State.data.outcomes.is_empty(), "it starts on a clean page")
	State.apply(["outcome clean"])
	g.after_change()
	await until(func() -> bool: return g.pages.root.visible and buttons(g.pages.body).size() > 0, "the newspaper")
	await click(g.pages.body, "Turn the page")
	await click(g.pages.body, "Go on")
	await until(func() -> bool: return walking() and State.data.case_id == "home", "the station again")
	ok(not State.replaying() and State.data.scene_id == "station" and State.data.outcomes["house_arrest"] == "open", "the story never heard about it")
	g.pages.files()
	await click(g.pages.body, "bottom drawer")
	await click(g.pages.body, "the hard way")
	await until(func() -> bool: return walking() and State.replaying(), "and again")
	await press("pause")
	await click(g.menu.body, "Put this file back")
	await until(func() -> bool: return walking() and not State.replaying(), "putting it back unfinished")
	ok(State.data.scene_id == "station" and State.data.flags["k_hard_house_arrest"] == "clean", "which costs nothing either")


func hub() -> void:
	await autosave()
	State.new_game()
	State.data.outcomes["opening"] = "late"
	for n: String in ["h_chair", "h_dots", "h_square"]:
		State.data.archive[n] = "house_arrest"
	State.apply(["act pickpocket"])
	State.data.outcomes.merge({"house_arrest": "open", "clocks": "open"})
	g.pages.close()
	g.start_case("home")
	await until(walking, "the apartment")
	ok(State.data.scene_id == "apartment", "between cases Silas is at home")
	await frames(3)
	ok(State.data.flags.has("k_guest_page") and g.builder.props["obit"].visible, "after two cases something is waiting for him")
	ok(not State.data.flags.has("k_chair_moved"), "and the rest waits a while longer")
	await rummage(["wall", "obit", "wireless", "phone"])
	ok(State.data.notes.has("z_ring") and State.data.notes.has("z_facts"), "the old envelope can be read")
	g.pages.wall()
	await frames(3)
	for t: String in ["Three small dots", "Clean square", "Drying loft"]:
		await click(g.pages.body, t)
	ok(WallPage.cards(State.data).size() == 3, "three cards are pinned")
	var w: WallPage = g.pages.body.find_children("*", "WallPage", true, false)[0] as WallPage
	w._choose("h_dots")
	w._choose("h_chair")
	await frames(3)
	ok((State.data.wall["strings"] as Array).size() == 1 and buttons(w.slip).size() >= 2, "string between two cards suggests something")
	buttons(w.slip)[0].pressed.emit()
	ok(State.data.wall_beliefs().size() == 1, "and Silas can believe it")
	var before: Dictionary = WallPage.cards(State.data).duplicate(true)
	ok(WallPage.disturb(State.data) and WallPage.cards(State.data) != before and WallPage.cards(State.data).size() == 3, "someone can move the cards without taking any")
	await click(g.pages.body, "Step back")
	ok(g.builder.props["wall"].get_node("Cards").get_child_count() == 4, "the wall in the room shows the same cards and string")
	g.pages.obituary()
	await frames(3)
	ok(Pages.life_so_far(State.data).size() >= 2, "the obituary knows what Silas did")
	await click(g.pages.body, "Put it down")
	g.pages.radio()
	ok(walking(), "the wireless leaves you standing where you were")
	State.apply(["clear at_home"])
	g.enter("station")
	await until(func() -> bool: return walking() and State.data.scene_id == "station", "the station")
	await rummage(["tray"])
	for who: String in ["inez", "holloway", "odile", "mara"]:
		await chat(who)
	g.enter("street")
	await until(func() -> bool: return walking() and State.data.scene_id == "street", "the street")
	ok(g.player.position.distance_to(Vector3(9.0, 0, 3.4)) < 1.0, "Silas comes out of the door he went in by")
	var from: Vector3 = g.player.position
	Input.action_press("forward")
	await frames(90)
	Input.action_release("forward")
	ok(g.player.position.distance_to(from) > 1.5, "and can walk the street")
	g.hands.arms.write()
	await frames(40)
	ok((g.hands.arms.arms["r"]["node"] as Node3D).visible and (g.hands.arms.tools["pencil"] as Node3D).visible, "his hands come up to write")
	await frames(120)
	ok(not (g.hands.arms.arms["r"]["node"] as Node3D).visible and not (g.hands.arms.tools["book"] as Node3D).visible, "and go away again")
	await chat("pip")
	var mc: Prop = g.builder.props["my_car"]
	var stood: Vector3 = mc.global_position
	g.hands.pick(mc)
	await frames(25)
	await click(g.hands.list, "Get in")
	ok(g.mode == Game.Mode.DRIVE, "Silas gets in the car")
	await frames(40)
	var arms: Arms = g.hands.arms
	for q: String in ["l", "r"]:
		var gap: float = (arms.arms[q]["node"] as Node3D).global_position.distance_to(arms.wheel.global_position)
		ok((arms.arms[q]["node"] as Node3D).visible and gap < 0.34, "a hand on the wheel (%.2f m)" % gap)
	Input.action_press("forward")
	await frames(120)
	ok(mc.global_position.distance_to(stood) > 5.0, "and drives it (%.1f m)" % mc.global_position.distance_to(stood))
	await freeze("a drive")
	await frames(900)
	Input.action_release("forward")
	ok(absf(mc.global_position.x) < 50.0 and mc.global_position.z > -49.0 and mc.global_position.z < 5.5, "no wall lets it through")
	Input.action_press("back")
	await frames(60)
	Input.action_release("back")
	await until(func() -> bool:
		var dr: Drive = g.world.find_children("*", "Drive", true, false)[0] as Drive
		return absf(dr.speed) < 0.2, "the car to stop")
	await press("touch")
	await frames(5)
	ok(g.mode == Game.Mode.WALK and g.player.position.distance_to(mc.global_position) < 2.5, "and gets out beside it")
	var city: City = g.world.find_children("*", "City", true, false)[0] as City
	ok(city.cars.size() >= 1, "other people drive too")
	# Nobody gets anywhere while a detective and a Halcyon are standing in the lane.
	mc.global_position = Vector3(0, 0, -22)
	g.player.global_position = Vector3(3, 0.1, -22)
	var c0: Dictionary = city.cars[0]
	var was: Vector3 = (c0["node"] as Node3D).position
	await frames(150)
	ok((c0["node"] as Node3D).position.distance_to(was) > 3.0, "and get somewhere")
	g.player.place(city.loop.sample_baked(fposmod(float(c0["at"]) + 14.0, city.loop.get_baked_length())) + Vector3.UP * 0.1, 0.0)
	await frames(260)
	ok((c0["node"] as Node3D).position.distance_to(g.player.position) > 2.2 and float(c0["speed"]) < 0.2, "and stop for a man standing in the road (%.1f m)" % (c0["node"] as Node3D).position.distance_to(g.player.position))
	for h: Array in [[540, 0.4, 1.1], [780, 0.99, 1.1], [1380, -0.1, 0.01]]:
		var dl: float = City.daylight(h[0])
		ok(dl > h[1] and dl < h[2], "daylight at %d is %.2f" % [h[0], dl])
	var skies: Dictionary = {}
	for i: int in 24:
		var past: StateData = StateData.new()
		for k: int in i:
			past.outcomes[str(k)] = "x"
		skies[City.weather(past)] = true
	ok(skies.size() >= 4, "the weather changes: %s" % [skies.keys()])
	for hour: int in [600, 1300]:
		State.data.clock = hour
		for place: String in ["seafront", "larks_hill", "street"]:
			g.enter(place)
			await until(func() -> bool: return walking() and State.data.scene_id == place, "%s at %s" % [place, Rules.format_time(hour)])
			var about: Array = g.builder.people.values().filter(func(p: Person) -> bool: return p.visible)
			var at: Dictionary = {}
			for p: Person in about:
				at[p.who] = p.position
			await frames(240)
			var moved: int = 0
			for p: Person in about:
				moved += 1 if p.position.distance_to(at[p.who]) > 0.8 else 0
			ok(hour > 1200 or moved >= 1, "%d of %d people have somewhere to be" % [moved, about.size()])
	g.pages.files()
	await frames(3)
	ok(buttons(g.pages.body).size() >= 1, "the tray opens")
	await click(g.pages.body, "Not tonight")
	ok(State.data.outcome == "", "home has no ending of its own")


## Any case built from cases/*.txt: every room loads, every object and person answers.
func tour(id: String) -> void:
	await finish(id)
	State.new_game()
	g.pages.close()
	g.start_case(id)
	var c: Dictionary = DB.cases[id]
	await until(walking, id)
	await staged(c)
	if c.has("chess"):
		await chess(c)
	for s: String in DB.scenes:
		if not _belongs(s, id):
			continue
		if State.data.scene_id != s:
			g.enter(s)
			await until(func() -> bool: return walking() and State.data.scene_id == s, s)
		var skip: Array = []
		for k: String in g.builder.props:
			var u: Dictionary = (g.builder.props[k] as Prop).info.get("use", {})
			if not u.is_empty():
				skip.append(k)
		if g.builder.props.size() > skip.size():
			await rummage(skip)
		for p: Dictionary in DB.scenes[s].get("people", []):
			if c.get("talk", {}).has(p["who"]) and State.check(p.get("when")) and State.data.outcome == "":
				await chat(p["who"])
		if State.data.outcome != "":
			break


## A few real moves against him, leave, come back to the same position, then win one and give one up.
func chess(c: Dictionary) -> void:
	for t: Array in [["r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", 3, 97862], ["8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", 3, 2812], ["rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", 2, 1486]]:
		ok(Chess.new(t[0]).perft(t[1]) == t[2], "the rules of chess: %s" % t[0])
	var k: Dictionary = c["chess"]
	var home: String = ""
	for s: String in DB.scenes:
		for p: Dictionary in DB.scenes[s].get("props", []):
			if p.get("id", "") == k["board"]:
				home = s
	g.enter(home)
	await until(func() -> bool: return walking() and State.data.scene_id == home, "the chess table")
	var sit: Callable = func() -> ChessTable:
		var t: ChessTable = ChessTable.new()
		t.start(g)
		return t
	var t: ChessTable = sit.call()
	await until(func() -> bool: return not t.busy, "pieces set out")
	for m: String in ["e2e4", "g1f3", "f1e2"]:
		await t.touch(Chess.square(m.substr(0, 2)))
		await t.touch(Chess.square(m.substr(2, 2)))
		await until(func() -> bool: return not t.busy, "his reply")
	ok(t.log_text.size() == 6, "three moves each: %s" % [t.log_text])
	t.back()
	ok(t.log_text.size() == 4 and t.men.size() >= 30, "a move taken back")
	var was: String = t.rules.fen()
	t.leave()
	await until(walking, "getting up from the board")
	ok(State.data.flags.get("chess_fen", "") == was, "the position is kept")
	State.data.flags["chess_fen"] = "6k1/5ppp/8/8/8/8/P7/K3R3 w - - 0 30"
	State.data.flags["chess_log"] = "e4 e5"
	t = sit.call()
	await until(func() -> bool: return not t.busy, "sitting down again")
	await t.touch(Chess.square("e1"))
	await t.touch(Chess.square("e8"))
	await until(walking, "winning")
	ok(State.data.flags.has("chess_won") and not State.data.flags.has("chess_fen"), "mate wins it")
	t = sit.call()
	await until(func() -> bool: return not t.busy, "another game")
	ok(t.log_text.is_empty(), "a fresh board")
	t.finish("loss", "resign")
	await until(walking, "giving up")
	ok(State.data.flags.has("chess_lost"), "a king laid down loses it")


## The true theory has to play out clean, every other one has to snag, and the room must come back afterwards.
func staged(c: Dictionary) -> void:
	var r: Dictionary = c.get("recon", {})
	if not r.has("truth") or State.data.outcome != "":
		return
	var all: Array[Dictionary] = [{}]
	for s: Dictionary in r["slots"]:
		var more: Array[Dictionary] = []
		for t: Dictionary in all:
			for o: Array in s["options"]:
				var n: Dictionary = t.duplicate()
				n[s["id"]] = o[0]
				more.append(n)
		all = more
	for t: Dictionary in all:
		ok(Reconstruction.misfits(r, t).is_empty() == (t == r["truth"]), "theory %s" % [t])
	if State.data.scene_id != r["scene"]:
		g.enter(r["scene"])
		await until(func() -> bool: return walking() and State.data.scene_id == r["scene"], "the scene to stage it in")
	for right: bool in [false, true]:
		g.pages.theory = (r["truth"] as Dictionary).duplicate()
		if not right:
			for o: Array in r["slots"][-1]["options"]:
				if o[0] != r["truth"][r["slots"][-1]["id"]]:
					g.pages.theory[r["slots"][-1]["id"]] = o[0]
		g.pages.reconstruct()
		await frames(2)
		await click(g.pages.body, "Show me")
		await until(walking, "a staged theory", 9000)
		ok(State.data.flags.has("recon_fits") == right, "staged, it fits: %s" % right)


## Presses every button that does something to the world, and checks that it does. Conditions are lifted: the rules are tested elsewhere.
func uses() -> void:
	var n: int = 0
	for sc: String in DB.scenes:
		var ids: Array = []
		var at: String = ""
		for p: Dictionary in DB.scenes[sc]["props"]:
			var u: Dictionary = (p.get("x", {}) as Dictionary).get("use", {})
			if u.has("do") and p.get("id", "") != "":
				ids.append(p["id"])
		for id: String in ids:
			var owner_: String = "house_arrest"
			for c: String in DB.cases:
				var mine: Dictionary = DB.cases[c]
				var use: Dictionary = (DB.scenes[sc]["props"] as Array).filter(func(x: Dictionary) -> bool: return x.get("id", "") == id)[0]["x"]["use"]
				var ends: Array = (use["do"] as Array).filter(func(e: String) -> bool: return e.begins_with("outcome "))
				if (ends.is_empty() and ('goto %s"' % sc in JSON.stringify(mine) or mine["start_scene"] == sc)) or (not ends.is_empty() and (mine["outcomes"] as Dictionary).has(ends[0].substr(8)) and _belongs(sc, c)):
					owner_ = c
			State.new_game()
			State.data.begin_case(owner_, DB.cases[owner_])
			g._connect()
			g.pages.close()
			g.ending = false
			g.enter(sc)
			await until(walking, sc)
			var p: Prop = g.builder.props[id]
			var u: Dictionary = p.info["use"].duplicate()
			var was: Dictionary = p.info
			p.info = p.info.duplicate()
			p.info["use"] = u
			u.erase("when")
			u.erase("show_when")
			p.visible = true
			at = "%s: %s: \"%s\"" % [sc, id, u["label"]]
			g.hands.pick(p)
			await frames(2)
			await click(g.hands.list, u["label"])
			n += 1
			if u.get("reach", false):
				await _feel_about(g.hands.work as ReachWork, at)
			for e: String in u["do"]:
				var w: PackedStringArray = e.split(" ")
				match w[0]:
					"set": ok_quiet(State.data.flags.has(w[1]), at + " does " + e)
					"act": ok_quiet(State.data.acts.has(w[1]), at + " does " + e)
					"note": ok_quiet(State.data.notes.has(w[1]), at + " does " + e)
					"goto": await until(func() -> bool: return State.data.scene_id == w[1] and (walking() or g.mode == Game.Mode.DRIVE), at + " goes there")
					"outcome":
						if (DB.cases[owner_]["outcomes"] as Dictionary).has(w[1]):
							await until(func() -> bool: return g.pages.root.visible and not buttons(g.pages.body).is_empty(), at + " ends it")
							ok_quiet(State.data.outcome == w[1], at + " ends it as " + w[1])
			if g.hands.held != null:
				g.hands.drop()
			if is_instance_valid(p):
				p.info = was
			await frames(2)
	ok(n > 20, "pressed %d buttons" % n)


## By touch: the wrong thing first, which mustn't do, then the key.
func _feel_about(w: ReachWork, at: String) -> void:
	ok(w != null and g.mode == Game.Mode.WORK, at + " puts a hand in")
	for i: int in [0, w.lumps.size() - 1]:
		ok(g.hands.work == w and not State.data.acts.has("searched_stomach"), at + " isn't done yet")
		w.move(w.lumps[i]["p"] - w.at)
		await press("touch")
	await frames(3)


## Somewhere to crouch, out of his sight and within arm's length. Then the hand goes in.
func _can_pick(p: Person) -> bool:
	for c: Vector2i in floor_map:
		var at: Vector3 = Vector3(c.x * STEP, floor_map[c], c.y * STEP)
		var to: Vector3 = (at - p.global_position) * Vector3(1, 0, 1)
		if to.length() > 1.6 or to.normalized().dot(p.global_basis.z) > 0.2:
			continue
		for h: float in [0.6, 0.9, 1.1, 1.3]:
			g.player.global_position = at
			g.player.cam.global_position = at + Vector3.UP * 0.94
			g.player.cam.look_at(p.global_position + Vector3(0.0005, h, 0.0003))
			if g.aimed().get("person") == p:
				return true
	return false


func _can_see(p: Person, k: String) -> bool:
	for c: Vector2i in floor_map:
		var at: Vector3 = Vector3(c.x * STEP, floor_map[c], c.y * STEP)
		if Vector2(at.x - p.global_position.x, at.z - p.global_position.z).length() > 1.85:
			continue
		for eye: float in [Player.EYE, 0.94]:
			g.player.global_position = at
			g.player.cam.global_position = at + Vector3.UP * eye
			g.player.cam.look_at(p.region_point(k) + Vector3(0.0005, 0, 0.0003))
			var a: Dictionary = g.aimed()
			if a.get("person") == p and a.get("region") == k:
				return true
	return false


func _touches(p: Prop, inv: Transform3D, d: Dictionary) -> bool:
	var c: Vector3 = Builder.v3(d["at"])
	for m: Node in p.model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m as MeshInstance3D
		var t: Transform3D = inv * mi.global_transform
		var f: PackedVector3Array = mi.mesh.get_faces()
		for i: int in range(0, f.size(), 3):
			var a: Vector3 = t * f[i]
			var b: Vector3 = t * f[i + 1]
			var e: Vector3 = t * f[i + 2]
			# The nearest point of each face, and a few round it.
			var near: Vector3 = Plane(a, b, e).project(c)
			if Geometry3D.ray_intersects_triangle(near + (b - a).cross(e - a).normalized() * 0.01, -(b - a).cross(e - a).normalized(), a, b, e) == null:
				near = Geometry3D.get_closest_point_to_segment(c, a, b)
				for q: Vector3 in [Geometry3D.get_closest_point_to_segment(c, b, e), Geometry3D.get_closest_point_to_segment(c, e, a)]:
					near = q if q.distance_to(c) < near.distance_to(c) else near
			for q: Vector3 in [near, a, b, e, (a + b + e) / 3.0, near.lerp((a + b + e) / 3.0, 0.3)]:
				if q.distance_to(c) < float(d["r"]) and p.detail_at(q, State.data) == d:
					return true
	return false


func _home_of(note: String) -> String:
	for c: String in DB.cases:
		if (DB.cases[c].get("notes", {}) as Dictionary).has(note):
			return c
	return State.data.case_id


## Everything known, every true thing worked out on the page, the right name given, and out the other side. By the buttons.
func finish(id: String) -> void:
	var c: Dictionary = DB.cases[id]
	if not c.has("hearing"):
		return
	State.new_game()
	g.pages.close()
	g.start_case(id)
	await until(walking, id)
	for n: String in c["notes"]:
		State.data.write_note(n)
	# Round every place the case has, by its doors.
	for t: Dictionary in c.get("travel", []):
		var to: Array = (t["do"] as Array).filter(func(e: String) -> bool: return e.begins_with("goto "))
		if to.is_empty() or t.has("confirm") or not State.check(t.get("when")) or State.data.scene_id == to[0].substr(5):
			continue
		var out: Array = g.builder.props.values().filter(func(p: Prop) -> bool: return p.visible and (p.info.get("travel", false) or p.info.get("use", {}).get("travel", false)))
		ok(not out.is_empty(), "%s: a door out of %s" % [id, State.data.scene_id])
		if out.is_empty():
			break
		g.hands.pick(out[0])
		await frames(3)
		await click(g.hands.list, "Go" if out[0].info.get("travel", false) else out[0].info["use"]["label"])
		await frames(2)
		await click(g.pages.body, t["label"])
		await until(func() -> bool: return walking() and State.data.scene_id == to[0].substr(5), "%s: to %s by the door" % [id, to[0]])
	for d: Dictionary in c["conclusions"]:
		if not d.get("true", false):
			continue
		g.notebook.open()
		for n: String in d["from"]:
			g.notebook._tick(n)
		await frames(1)
		await click(g.notebook.right, d["statement"])
		ok(State.data.believes(d["id"]), "%s: worked out: %s" % [id, d["id"]])
		g.notebook.close()
		await frames(1)
	var h: Dictionary = c["hearing"]
	if State.data.scene_id != h["scene"]:
		g.enter(h["scene"])
		await until(func() -> bool: return walking() and State.data.scene_id == h["scene"], "where it ends")
	var bell: Prop = g.builder.props.values().filter(func(p: Prop) -> bool: return p.info.get("use", {}).get("hearing", false))[0]
	ok(bell.visible, "%s: the thing that ends it is there" % id)
	g.hands.pick(bell)
	await frames(3)
	await click(g.hands.list, bell.info["use"]["label"])
	var who: String = (h["charge"] as Dictionary).keys().filter(func(k: String) -> bool: return k != "*")[0]
	for a: Array in h["accusable"]:
		if a[0] == who:
			await click(g.pages.body, a[1])
	for e: Dictionary in g.pages.court.available():
		if not g.pages.court.is_tainted(e["id"]):
			await click(g.pages.body, e["name"])
	await click(g.pages.body, g.pages._word("done", "That's the case"))
	for i: int in 400:
		if State.data.scene_id != h["scene"] and walking():
			break
		if g.pages.root.visible and not buttons(g.pages.body).is_empty():
			buttons(g.pages.body)[0].pressed.emit()
		await frames(5)
	ok(State.data.outcomes.get(id, "") == h["charge"][who]["held"], "%s: proved, by hand: %s" % [id, State.data.outcomes.get(id, "")])
	ok(walking(), "%s: and life goes on, in %s" % [id, State.data.scene_id])


## Chapters that end in something said, or in the clock running out, ended that way.
func endings() -> void:
	for id: String in ["ch5", "ch6", "ch7", "ch8"]:
		for who: String in DB.cases[id]["talk"]:
			for tp: Dictionary in DB.cases[id]["talk"][who]["topics"]:
				for i: int in maxi(1, (tp.get("choices", []) as Array).size()):
					var bit: Dictionary = tp["choices"][i] if tp.has("choices") else tp
					var ends: RegExMatch = RegEx.create_from_string("outcome (\\w+)").search(JSON.stringify([bit["lines"], bit.get("do", [])]))
					if ends == null:
						continue
					await _where(id, who)
					for t: Dictionary in [tp, bit]:
						t["old"] = t.get("when")
						t.erase("when")
					g.talk_ui.start(who)
					await _hush()
					await click(g.talk_ui.list, bit.get("label", tp.get("ask", "")))
					await _hush()
					await _ended(id, ends.get_string(1))
					for t: Dictionary in [tp, bit]:
						t["when"] = t["old"]
						if t["when"] == null:
							t.erase("when")
		var timed: Array = (DB.cases[id].get("events", []) as Array).duplicate()
		if DB.cases[id].has("deadline"):
			timed.append({"at": DB.cases[id]["deadline"]["time"], "do": DB.cases[id]["deadline"]["do"]})
		for e: Dictionary in timed:
			var outs: Array = (e["do"] as Array).filter(func(x: String) -> bool: return x.begins_with("outcome "))
			if outs.is_empty():
				continue
			await _where(id, "")
			var other: Array = DB.cases[id].get("events", [])
			DB.cases[id]["events"] = [e]
			var old: Variant = e.get("when")
			e.erase("when")
			State.data.clock = Rules.parse_time(e["at"])
			g.after_change()
			await _ended(id, outs[0].substr(8))
			DB.cases[id]["events"] = other
			if old != null:
				e["when"] = old


func _where(id: String, who: String) -> void:
	State.new_game()
	g.pages.close()
	g.start_case(id)
	await until(walking, id)
	if who == "":
		return
	for s: String in DB.scenes:
		if (DB.scenes[s].get("people", []) as Array).any(func(x: Dictionary) -> bool: return x["who"] == who) and _near(s, id):
			if State.data.scene_id != s:
				g.enter(s)
				await until(func() -> bool: return walking() and State.data.scene_id == s, s)
			return
	ok(false, "%s: nowhere to find %s" % [id, who])


func _near(s: String, id: String) -> bool:
	return _belongs(s, id) or DB.scenes.keys().any(func(x: String) -> bool: return _belongs(x, id) and ("goto " + s + '"') in JSON.stringify(DB.scenes[x]))


func _hush() -> void:
	for i: int in 900:
		await frames(2)
		if not g.talk_ui.playing:
			return
		await press("touch")


## The paper comes out, every page turns, and there's somewhere to go afterwards.
func _ended(id: String, how: String) -> void:
	await until(func() -> bool: return g.pages.root.visible and not buttons(g.pages.body).is_empty(), "%s: the paper, after %s" % [id, how])
	ok(State.data.outcomes.get(id, "") == how, "%s ends: %s" % [id, how])
	for i: int in 400:
		if walking() or g.mode == Game.Mode.MENU:
			break
		if g.pages.root.visible and not buttons(g.pages.body).is_empty():
			if buttons(g.pages.body)[0].text == "Back to the title":
				ok(State.data.flags.has("k_the_end"), "%s: the last notice was read to the end" % id)
				return
			buttons(g.pages.body)[-1].pressed.emit()
		await frames(5)
	ok(walking() and State.data.case_id == "home" and not DB.cases[id]["outcomes"][how].has("epitaph"), "%s: home after %s" % [id, how])


## One life, first room to last, each chapter taken from Rook's tray.
func story() -> void:
	State.new_game()
	g.pages.close()
	g.start_case("opening")
	await until(walking, "the parlour")
	State.apply(["outcome late"])
	g.after_change()
	await until(func() -> bool: return g.pages.root.visible and not buttons(g.pages.body).is_empty(), "the first paper")
	for i: int in 200:
		if State.data.case_id == "house_arrest" and walking():
			break
		if g.pages.root.visible and not buttons(g.pages.body).is_empty():
			buttons(g.pages.body)[-1].pressed.emit()
		await frames(5)
	ok(State.data.case_id == "house_arrest", "the opening leads on")
	for id: String in ["house_arrest", "ch2", "ch3", "ch4", "ch5", "ch6", "ch7", "ch8"]:
		if id != "house_arrest":
			g.enter("station")
			await until(func() -> bool: return walking() and State.data.scene_id == "station", "the station")
			var tray: Prop = g.builder.props["tray"]
			g.hands.pick(tray)
			await frames(3)
			await click(g.hands.list, tray.info["use"]["label"])
			var f: Dictionary = (DB.main["tray"] as Array).filter(func(x: Dictionary) -> bool: return x["id"] == id)[0]
			await click(g.pages.body, f["label"])
			await click(g.pages.body, "Rook drives")
			await until(func() -> bool: return State.data.case_id == id and (walking() or g.mode == Game.Mode.DRIVE), "%s, from the tray" % id)
		State.apply(["outcome " + str(DB.cases[id]["outcomes"].keys()[0])])
		g.after_change()
		await _ended(id, State.data.outcomes[id])
	# Out to the title the moment the picture comes up: nobody may start talking over it.
	State.new_game()
	g.start_case("house_arrest")
	await until(func() -> bool: return g.mode == Game.Mode.WALK and not g.busy, "the laundry, fading in")
	await press("pause")
	await click(g.menu.body, "Leave to the title")
	await frames(200)
	ok(g.mode == Game.Mode.MENU and g.hud.sub.text == "" and not buttons(g.pages.body).is_empty(), "the title stays quiet")
	g.pages.credits()
	await frames(3)
	# And again from the top: nothing of the last life may be left over.
	await click(g.pages.body, "Back to the title")
	g.new_game()
	await until(func() -> bool: return State.data.case_id == "opening" and walking(), "a second life")
	State.apply(["outcome late"])
	g.after_change()
	await until(func() -> bool: return g.pages.root.visible and not buttons(g.pages.body).is_empty(), "the second life's first paper")


func _belongs(s: String, id: String) -> bool:
	var c: Dictionary = DB.cases[id]
	return c["start_scene"] == s or ("goto " + s + "\"") in JSON.stringify([c, DB.scenes.get(c["start_scene"], {})])
