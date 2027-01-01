class_name Hands
extends Node3D
## Everything Silas does to objects: hold, turn, open, smell, take, pick locks, break, saw, dismantle.

var game: Game
var held: Prop
var fixed: bool = false
var dist: float = 0.4
var spin: Basis = Basis.IDENTITY
var t: float = 0.0
var from: Transform3D
var panel: PanelContainer
var list: VBoxContainer
var title: Label
var layer: CanvasLayer
var cam_from: Transform3D
var cam_to: Transform3D
var compare: Prop
var hits: Dictionary = {}
var work: Control
var apart: Dismantle
var arms: Arms
## The held thing's middle and size, in its own space.
var centre: Vector3 = Vector3.ZERO
var extent: Vector3 = Vector3.ZERO
var last_point: Vector3 = Vector3.ZERO


func _ready() -> void:
	arms = Arms.new()
	arms.game = game
	game.player.cam.add_child(arms)
	layer = CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	panel = Look.paper("Card")
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	panel.visible = false
	layer.add_child(panel)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	title = Look.label("", 30, "type", Look.INK, 340)
	v.add_child(title)
	list = VBoxContainer.new()
	v.add_child(list)


func arrive() -> void:
	held = null
	panel.visible = false
	if State.data.flags.has("hatch_open"):
		var h: Prop = game.builder.props.get("hatch")
		if h != null and State.data.flags.has("edmund_out") and h.part("lid") != null:
			h.part("lid").rotation.x = -1.7


func pick(p: Prop) -> void:
	held = p
	t = 0.0
	spin = Basis.IDENTITY
	fixed = p.info.get("fixed", false)
	from = p.global_transform
	cam_from = game.player.cam.global_transform
	var sz: float = maxf(p.size.x, maxf(p.size.y, p.size.z)) * p.model.scale.x
	centre = _centre()
	extent = size_of(p)
	dist = clampf(sz * 1.35, 0.22, 0.85)
	if fixed:
		var hit: Dictionary = game.aimed()
		var at: Vector3 = hit.get("point", p.global_position)
		var back: Vector3 = (cam_from.origin - at).normalized()
		cam_to = Transform3D(Basis.looking_at(-back), at + back * clampf(sz * 0.55, 0.3, 0.75))
		if p.data.has("far") and not p.info.has("details"):
			cam_to = Transform3D(Basis.looking_at(-back), cam_from.origin)  # too far off: he only stares
	game.set_mode(Game.Mode.HOLD)
	game.hud.cursor = game.hud.dot.size / 2
	Sound.play("pick_up", -10.0)
	game.hud.say("silas", str(p.info.get("look", "")))
	State.data.flags["held_" + p.id()] = true
	apart = null
	if p.info.has("parts"):
		apart = Dismantle.new()
		apart.game = game
		apart.prop = p
	_menu()


func _menu() -> void:
	Look.clear(list)
	title.text = held.info.get("name", "")
	title.add_theme_font_size_override("font_size", Look.size(28))
	var i: Dictionary = held.info
	if i.has("open") and Rules.check(i["open"].get("when"), State.data):
		_verb(i["open"].get("label", "Open it"), func() -> void:
			Sound.play("open", -6.0)
			arms.reach(held.global_transform * centre if not fixed else last_point_or_middle(), "l")
			_result(i["open"]))
	if i.has("smell"):
		_verb("Smell it", func() -> void:
			Sound.play("sniff", -6.0)
			_result(i["smell"]))
	if i.has("use") and Rules.check(i["use"].get("show_when"), State.data):
		_verb(i["use"]["label"], _use)
	if i.has("lock") and not Rules.check("item:key_" + held.id(), State.data) and not _picked(i["lock"]):
		_verb("Pick it", func() -> void: _lock(i["lock"]))
	for b: Dictionary in ([i["break"]] if i.has("break") else []) + (i.get("work", []) as Array):
		if Rules.check(b.get("when"), State.data) and (not b.has("needs") or State.data.items.has(b["needs"])):
			_verb(b["label"], func() -> void: _force(b))
	if i.get("travel", false):
		_verb("Go", _travel)
	if apart != null:
		if State.data.items.has("screwdriver"):
			_verb("Undo its screws", func() -> void:
				apart.unscrew()
				_name_part())
		if State.data.items.has("crowbar"):
			_verb("Hit it", func() -> void:
				apart.hit()
				_name_part())
	if i.has("take"):
		_verb("Pocket it", func() -> void:
			arms.reach(held.global_transform * centre)
			State.apply(i["take"])
			if i.has("take_say"):
				game.say_raw(i["take_say"])
			drop()
			game.after_change())
	_verb("Write down what I'm looking at", _jot)
	_verb("Put it back" if not fixed else "Step back", drop)
	panel.visible = true
	panel.reset_size()
	Look.grab_first.call_deferred(list)
	_place_panel.call_deferred()


## A lock that has given once has nothing more to give.
func _picked(l: Dictionary) -> bool:
	return (l["do"] as Array).any(func(e: String) -> bool:
		return e.begins_with("set ") and State.data.flags.has(e.substr(4)) or e.begins_with("act ") and State.data.acts.has(e.substr(4)))


func _place_panel() -> void:
	var s: Vector2 = game.hud.dot.size
	panel.position = Vector2(s.x - panel.size.x - 60, (s.y - panel.size.y) * 0.5)
	panel.rotation_degrees = 0.8


func _verb(text: String, f: Callable) -> void:
	list.add_child(Look.choice(text, 30, f, "hand", Look.INK, 340))


func _result(d: Dictionary) -> void:
	if d.has("say"):
		game.hud.say("silas", d["say"])
	if d.has("note"):
		if State.data.write_note(d["note"]):
			game.hud.write(DB.note_text(d["note"]))
		elif not d.has("say"):
			game.hud.say("silas", "I've got that already.")
	elif d.has("say"):
		State.data.jot(d["say"])
	State.apply(d.get("do", []))
	game.after_change()


func _travel() -> void:
	drop()
	game.pages.travel()


func _name_part() -> void:
	var n: String = held.info.get("name", "")
	if apart.aimed_part != "" and not apart.is_off(apart.aimed_part):
		n += ": " + str(apart.parts()[apart.aimed_part].get("name", apart.aimed_part))
	title.text = n


func _use() -> void:
	var u: Dictionary = held.info["use"]
	if not Rules.check(u.get("when"), State.data):
		game.say_raw(u.get("else_say", "silas: No."))
		return
	if fixed:
		if str(u["label"]).begins_with("Knock"):
			arms.knock(last_point_or_middle())
		else:
			arms.reach(last_point_or_middle())
	if u.has("sound"):
		Sound.play(u["sound"])
	if u.get("travel", false):
		_travel()
		return
	for page: String in ["wall", "files", "radio", "obituary"]:
		if u.get(page, false):
			drop()
			game.pages.call(page)
			return
	if u.get("drive", false):
		var c: Prop = held
		drop(true)
		var d: Drive = Drive.new()
		game.world.add_child(d)
		d.start(game, c)
		return
	if u.get("hearing", false):
		drop()
		game.pages.hearing()
		return
	if u.get("reach", false) and int(Settings.g("gore")) == 1:
		_reach(u)
		return
	_used(u)


func _reach(u: Dictionary) -> void:
	panel.visible = false
	game.set_mode(Game.Mode.WORK)
	var w: ReachWork = ReachWork.new()
	w.setup(game)
	work = w
	game.hud.add_child(w)
	game.hud.move_child(w, 0)  # it's dark in there, but he can still be heard
	w.done.connect(func(ok: bool) -> void:
		w.queue_free()
		work = null
		game.set_mode(Game.Mode.WALK)
		if ok:
			_used(u)
		else:
			drop(), CONNECT_ONE_SHOT)


func _used(u: Dictionary) -> void:
	if u.has("say"):
		game.say_raw(u["say"])
	if u.has("note") and State.data.write_note(u["note"]):
		game.hud.write(DB.note_text(u["note"]))
	State.apply(u.get("do", []))
	var scene: String = State.data.pending_scene
	drop()
	if scene != "":
		game.enter(scene)
	else:
		game.after_change()


## Where the player last pointed on this thing, if that's still on it.
func last_point_or_middle() -> Vector3:
	var p: Vector3 = _under_cursor()
	return p if p != Vector3.INF else held.global_transform * centre


func _jot() -> void:
	var p: Vector3 = _under_cursor()
	if p == Vector3.INF:
		game.hud.say("silas", "I'm looking past it.")
	else:
		game.jot_prop(held, p)


func _under_cursor() -> Vector3:
	var cam: Camera3D = game.player.cam
	var s: Vector2 = game.hud.cursor * (Vector2(cam.get_viewport().get_visible_rect().size) / game.hud.dot.size)
	var a: Vector3 = cam.project_ray_origin(s)
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(a, a + cam.project_ray_normal(s) * 3.0, 2)
	q.hit_back_faces = true
	var h: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or not (h["collider"] as Object).has_meta("prop") or (h["collider"] as Object).get_meta("prop") != held:
		return Vector3.INF
	last_point = h["position"]
	if apart != null and not _over_panel():
		var pn: String = apart.part_at(h["collider"])
		if pn != "" and pn != apart.aimed_part:
			apart.aimed_part = pn
			_name_part()
	return h["position"]


func _input(e: InputEvent) -> void:
	if game == null or game.mode != Game.Mode.HOLD or held == null:
		return
	if e is InputEventMouseMotion:
		var m: Vector2 = (e as InputEventMouseMotion).relative
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("turn") or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			spin = Basis(Vector3.UP, m.x * 0.009) * Basis(Vector3.RIGHT, m.y * 0.009) * spin
		else:
			game.hud.cursor = (game.hud.cursor + m).clamp(Vector2.ZERO, game.hud.dot.size)
			if _over_panel():
				var b: Button = _button_at(game.hud.cursor)
				if b != null:
					b.grab_focus()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		match (e as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP: dist = maxf(0.14, dist * 0.9)
			MOUSE_BUTTON_WHEEL_DOWN: dist = minf(1.1, dist * 1.1)
			MOUSE_BUTTON_LEFT:
				var b: Button = _button_at(game.hud.cursor)
				if b != null:
					b.pressed.emit()
		get_viewport().set_input_as_handled()


func _over_panel() -> bool:
	return panel.visible and panel.get_global_rect().has_point(game.hud.cursor)


func _button_at(p: Vector2) -> Button:
	for c: Node in list.get_children():
		if (c as Button).get_global_rect().has_point(p):
			return c as Button
	return null


func hold_process(real: float) -> void:
	if held == null:
		return
	t = minf(1.0, t + real * 3.2)
	var k: float = t * t * (3.0 - 2.0 * t)
	var cam: Camera3D = game.player.cam
	var l: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	spin = (Basis(Vector3.UP, l.x * real * 2.6) * Basis(Vector3.RIGHT, l.y * real * 2.6) * spin).orthonormalized()
	var mv: Vector2 = Input.get_vector("left", "right", "forward", "back")
	game.hud.cursor = (game.hud.cursor + mv * real * 620.0).clamp(Vector2.ZERO, game.hud.dot.size)
	game.hud.touchable = _under_cursor() != Vector3.INF
	if fixed:
		var tilt: Basis = Basis(Vector3.UP, (0.5 - game.hud.cursor.x / game.hud.dot.size.x) * 0.5) * Basis(Vector3.RIGHT, (0.5 - game.hud.cursor.y / game.hud.dot.size.y) * 0.35)
		var goal: Transform3D = Transform3D(cam_to.basis * tilt, cam_to.origin)
		cam.global_transform = cam_from.interpolate_with(goal, k)
		game.player.dof(cam_to.origin.distance_to(from.origin) * k)
	else:
		var c: Transform3D = cam.global_transform
		var face: Basis = Basis.looking_at(c.basis.z, Vector3.UP).rotated(Vector3.UP, PI) if absf(c.basis.z.y) < 0.95 else c.basis
		var flat: bool = held.size.y < minf(held.size.x, held.size.z) * 0.35
		var pose: Basis = c.basis * spin * (Basis(Vector3.RIGHT, 1.15) if flat else Basis.IDENTITY)
		var mid: Vector3 = pose * _centre()
		var goal: Transform3D = Transform3D(pose, c * Vector3(-0.1 * dist, -0.02, -dist) - mid)
		held.global_transform = from.interpolate_with(goal, k)
		game.player.dof(dist * k)
	if Input.is_action_just_pressed("jot"):
		_jot()
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("notebook"):
		drop()


func _centre() -> Vector3:
	return centre_of(held)


static func centre_of(prop: Prop) -> Vector3:
	return _box_of(prop).get_center()


static func size_of(prop: Prop) -> Vector3:
	return _box_of(prop).size


static func _box_of(prop: Prop) -> AABB:
	var b: AABB = AABB()
	var first: bool = true
	for n: Node in prop.model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		var a: AABB = Builder._rel(mi, prop) * mi.get_aabb()
		b = a if first else b.merge(a)
		first = false
	return b


func drop(quiet: bool = false) -> void:
	if held == null:
		return
	var p: Prop = held
	held = null
	panel.visible = false
	game.player.dof(0.0)
	var cam: Camera3D = game.player.cam
	if fixed:
		var tw: Tween = create_tween()
		tw.tween_property(cam, "transform", Transform3D(Basis(Vector3.RIGHT, game.player.pitch), Vector3(0, cam.position.y if absf(cam.position.y - 1.3) < 0.6 else 1.66, 0)), 0.3)
	elif quiet:
		p.transform = p.home
	else:
		var tw: Tween = create_tween()
		tw.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_property(p, "transform", p.home, 0.35)
		tw.tween_callback(Sound.play.bind("put_down", -12.0))
	if not quiet:
		game.set_mode(Game.Mode.WALK)


func cue(_c: String) -> void:
	pass


# --- slower work

func _lock(l: Dictionary) -> void:
	panel.visible = false
	game.set_mode(Game.Mode.WORK)
	var lp: LockPick = LockPick.new()
	lp.setup(l, game)
	work = lp
	layer.add_child(lp)
	lp.done.connect(func(ok: bool) -> void:
		lp.queue_free()
		work = null
		if ok:
			State.apply(l["do"])
		if held != null:
			drop()
		game.set_mode(Game.Mode.WALK)
		game.after_change())


func _saw(_b: Dictionary) -> void:
	panel.visible = false
	game.set_mode(Game.Mode.WORK)
	var blade: Node3D = null
	var cam: Camera3D = game.player.cam
	if int(Settings.g("gore")) == 1:
		blade = (load("res://assets/models/saw.glb") as PackedScene).instantiate() as Node3D
		Mats.dress(blade, false)
		var hold: Node3D = Node3D.new()
		game.world.add_child(hold)
		hold.global_position = held.global_position + Vector3(0, 0.12, 0.02)
		hold.rotation = Vector3(0, 0, 0)
		hold.add_child(blade)
		arms.saw = blade
		cam.global_transform = Transform3D(Basis.looking_at(held.global_position - (held.global_position + Vector3(0.5, 0.55, 0.42))), held.global_position + Vector3(0.5, 0.55, 0.42))
	else:
		var k: Vector3 = Vector3(2.6, 0.95, -1.1)
		cam.global_transform = Transform3D(Basis.looking_at(k - Vector3(1.4, 1.5, -0.4)), Vector3(1.4, 1.5, -0.4))
	var w: SawWork = SawWork.new()
	w.setup(game, blade)
	work = w
	layer.add_child(w)
	w.done.connect(func(ok: bool) -> void:
		var late: bool = w.secs > w.limit
		w.queue_free()
		work = null
		if blade != null:
			blade.get_parent().queue_free()
		if ok:
			Sound.play("put_down", 0.0, 0.7)
			State.apply(["set sawed", "set strap_open", "act sawed_foot", "method cruelty 2", "time 4"])
			game.say_raw("silas: There. He always said he'd leave on his own two feet. Well.")
		if late:
			State.apply(["set bunny_saw", "clear bunny_away"])
			game.say_raw("bunny: ...Oh, that's very neat. That's really very neat, dear. Tea's up.")
		drop()
		game.set_mode(Game.Mode.WALK)
		game.after_change(), CONNECT_ONE_SHOT)


func _force(b: Dictionary) -> void:
	if b.get("saw", false):
		_saw(b)
		return
	var key: String = held.id() + str(b["label"])
	hits[key] = int(hits.get(key, 0)) + 1
	arms.swing(last_point_or_middle(), str(b.get("needs", "")))
	get_tree().create_timer(Arms.blow(), false).timeout.connect(func() -> void:
		Sound.play(b.get("sound", "metal_hit"))
		game.player.shake = 1.0)
	State.data.vars["clock_frac"] = 0.0
	var need: int = b.get("hits", 3)
	if not fixed:
		var kick: Tween = create_tween()
		kick.tween_property(held.model, "rotation", Vector3(randf_range(-0.2, 0.2), randf_range(-0.3, 0.3), 0), 0.05)
		kick.tween_property(held.model, "rotation", Vector3.ZERO, 0.25)
	if hits[key] < need:
		if b.has("each"):
			game.say_raw(b["each"][(int(hits[key]) - 1) % (b["each"] as Array).size()])
		return
	hits.erase(key)
	State.apply(b.get("do", []))
	if b.has("say"):
		game.say_raw(b["say"])
	drop()
	game.after_change()


func lift_hatch() -> void:
	var h: Prop = game.builder.props.get("hatch")
	if h == null:
		return
	Sound.play("hatch")
	game.player.shake = 0.6
	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(h.part("lid"), "rotation:x", -1.7, 1.3)
