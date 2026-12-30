class_name WallPage
extends Control
## The evidence wall. Pin notes from any case, drag them about, run string between two and see what they say.

var game: Game
var drawer: VBoxContainer
var board: Control
var slip: VBoxContainer
var slip_paper: PanelContainer
var chosen: String = ""
var drag: Button
var moved: float = 0.0
var last_pair: Array = []


static func cards(st: StateData) -> Dictionary:
	if not st.wall.has("cards"):
		st.wall["cards"] = {}
		st.wall["strings"] = []
	return st.wall["cards"]


static func pin(st: StateData, id: String) -> void:
	var c: Dictionary = cards(st)
	if c.has(id):
		return
	var n: int = c.size()
	c[id] = [0.06 + 0.19 * (n % 5) + 0.012 * sin(n * 5.0), 0.05 + 0.22 * (int(n / 5.0) % 4) + 0.012 * cos(n * 3.0)]


static func unpin(st: StateData, id: String) -> void:
	cards(st).erase(id)
	st.wall["strings"] = (st.wall["strings"] as Array).filter(func(s: Array) -> bool: return not s.has(id))


## String between two cards: returns the readings the whole connected cluster supports.
static func tie(st: StateData, a: String, b: String) -> Array[Dictionary]:
	cards(st)
	var pair: Array = [a, b] if a < b else [b, a]
	if not (st.wall["strings"] as Array).has(pair):
		(st.wall["strings"] as Array).append(pair)
	return Deduction.readings(DB.main, [a, b], st)


## Somebody has been here. Nothing is taken. Two cards have changed places.
static func disturb(st: StateData) -> bool:
	var c: Dictionary = cards(st)
	if c.size() < 3:
		return false
	var k: Array = c.keys()
	var i: int = hash(str(k)) % k.size()
	var j: int = (i + 1) % k.size()
	var t: Array = c[k[i]]
	c[k[i]] = c[k[j]]
	c[k[j]] = t
	st.flags["k_wall_touched"] = true
	return true


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var cork: TextureRect = TextureRect.new()
	cork.texture = Mats.tex("plaster_green", "albedo")
	cork.modulate = Color("#8a6a48")
	cork.stretch_mode = TextureRect.STRETCH_TILE
	cork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cork.offset_left = 470
	add_child(cork)
	board = Control.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.offset_left = 490
	board.offset_right = -20
	board.offset_bottom = -20
	board.offset_top = 20
	board.draw.connect(_string)
	add_child(board)
	var p: PanelContainer = Look.paper("Drawer")
	p.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	p.custom_minimum_size.x = 470
	add_child(p)
	var v: VBoxContainer = VBoxContainer.new()
	p.add_child(v)
	v.add_child(Look.label("Old notebooks", 26, "type", Look.FADED))
	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	v.add_child(sc)
	drawer = VBoxContainer.new()
	drawer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(drawer)
	v.add_child(Look.label("Choose a card, then another, to run string between them. Drag to move. Q or right click takes one down.", 20, "hand", Look.FADED, 390))
	v.add_child(Look.choice("Step back", 30, func() -> void: game.pages._resume(), "type"))
	slip_paper = Look.paper("Slip")
	slip = VBoxContainer.new()
	slip_paper.add_child(slip)
	slip_paper.visible = false
	add_child(slip_paper)
	fill()
	Look.grab_first.call_deferred(drawer)


func fill() -> void:
	var st: StateData = State.data
	var c: Dictionary = cards(st)
	Look.clear(drawer)
	var last: String = ""
	for id: String in st.archive:
		if c.has(id):
			continue
		var from: String = st.archive[id]
		if from != last:
			last = from
			drawer.add_child(Look.label(DB.cases.get(from, {}).get("title", ""), 20, "type", Look.FADED))
		drawer.add_child(Look.choice("- " + DB.any_note(id, st), 24, func() -> void:
			pin(st, id)
			Sound.play("pin_set", -8.0)
			fill(), "hand", Look.INK, 390))
	if st.archive.is_empty():
		drawer.add_child(Look.label("Empty. Close a case and it fills up.", 26, "hand", Look.FADED, 390))
	Look.clear(board)
	for id: String in c:
		var b: Button = Look.choice(DB.any_note(id, st), 20, _choose.bind(id), "hand", Look.INK, 214)
		var s: StyleBoxTexture = StyleBoxTexture.new()
		s.texture = Mats.tex("paper", "albedo")
		s.modulate_color = Color("#ffd9c8") if id == chosen else Color.WHITE
		s.set_content_margin_all(10)
		for k: String in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(k, s if k != "focus" else StyleBoxEmpty.new())
		b.set_meta("id", id)
		b.rotation_degrees = sin(hash(id) % 100) * 2.4
		b.gui_input.connect(_card_input.bind(b))
		board.add_child(b)
	_place.call_deferred()


func _place() -> void:
	for b: Node in board.get_children():
		var at: Array = cards(State.data)[b.get_meta("id")]
		(b as Button).position = Vector2(at[0], at[1]) * board.size
	board.queue_redraw()


func _string() -> void:
	var where: Dictionary = {}
	for b: Node in board.get_children():
		where[b.get_meta("id")] = (b as Button).position + Vector2((b as Button).size.x / 2, 6)
	for s: Array in State.data.wall.get("strings", []):
		if where.has(s[0]) and where.has(s[1]):
			var a: Vector2 = where[s[0]]
			var z: Vector2 = where[s[1]]
			var pts: PackedVector2Array = []
			for i: int in 17:
				var k: float = i / 16.0
				pts.append(a.lerp(z, k) + Vector2(0, sin(k * PI) * 14.0))
			board.draw_polyline(pts, Color("#8c1f1c"), 3.0, true)
	for k: String in where:
		board.draw_circle(where[k], 6.0, Color("#b03028"))


func _choose(id: String) -> void:
	if moved > 6.0:
		moved = 0.0
		return
	if chosen == "" or chosen == id:
		chosen = "" if chosen == id else id
		fill()
		return
	var r: Array[Dictionary] = tie(State.data, chosen, id)
	last_pair = [chosen, id]
	chosen = ""
	Sound.play("scribble", -8.0)
	fill()
	Look.clear(slip)
	if r.is_empty():
		slip.add_child(Look.label("Two things, and some string.", 26, "hand", Look.FADED, 420))
	for c: Dictionary in r:
		slip.add_child(Look.choice(c["statement"], 29, func() -> void:
			State.data.wall_beliefs()[c["question"]] = c["id"]
			State.apply(c.get("effects", []))
			slip_paper.visible = false, "hand", Look.INK, 420))
	slip.add_child(Look.choice("Cut the string", 22, func() -> void:
		var pair: Array = last_pair.duplicate()
		pair.sort()
		(State.data.wall["strings"] as Array).erase(pair)
		slip_paper.visible = false
		fill(), "hand", Look.FADED))
	slip_paper.visible = true
	slip_paper.reset_size()
	slip_paper.position = Vector2(size.x - 560, size.y - 330)
	Look.grab_first.call_deferred(slip)


func _card_input(e: InputEvent, b: Button) -> void:
	if e is InputEventMouseButton:
		var m: InputEventMouseButton = e as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_LEFT:
			drag = b if m.pressed else null
			if m.pressed:
				moved = 0.0
		elif m.button_index == MOUSE_BUTTON_RIGHT and m.pressed:
			unpin(State.data, b.get_meta("id"))
			fill()
	elif e is InputEventMouseMotion and drag == b:
		moved += (e as InputEventMouseMotion).relative.length()
		b.position = (b.position + (e as InputEventMouseMotion).relative).clamp(Vector2.ZERO, board.size - Vector2(120, 60))
		cards(State.data)[b.get_meta("id")] = [b.position.x / board.size.x, b.position.y / board.size.y]
		board.queue_redraw()
	elif e.is_action_pressed("jot"):
		unpin(State.data, b.get_meta("id"))
		fill()


## The same wall, in the room.
static func dress(p: Prop, st: StateData) -> void:
	var old: Node = p.get_node_or_null("Cards")
	if old != null:
		p.remove_child(old)
		old.queue_free()
	var top: Node3D = Node3D.new()
	top.name = "Cards"
	p.add_child(top)
	var c: Dictionary = cards(st)
	var at: Dictionary = {}
	for id: String in c:
		var q: MeshInstance3D = MeshInstance3D.new()
		var qm: QuadMesh = QuadMesh.new()
		qm.size = Vector2(0.17, 0.12)
		q.mesh = qm
		q.material_override = Mats.surface("paper")
		q.position = Vector3(-0.78 + float(c[id][0]) * 1.65, 1.03 - float(c[id][1]) * 1.0, 0.034)
		q.rotation.z = sin(hash(id) % 100) * 0.05
		top.add_child(q)
		at[id] = q.position + Vector3(0, 0.05, 0.004)
	var im: ImmediateMesh = ImmediateMesh.new()
	var any: bool = false
	for s: Array in st.wall.get("strings", []):
		if at.has(s[0]) and at.has(s[1]):
			if not any:
				im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, Mats.surface("yarn_red"))
				any = true
			var d: Vector3 = (at[s[1]] - at[s[0]]).normalized().cross(Vector3.BACK) * 0.0022
			for v: Vector3 in [at[s[0]] - d, at[s[0]] + d, at[s[1]] + d, at[s[0]] - d, at[s[1]] + d, at[s[1]] - d]:
				im.surface_set_normal(Vector3.BACK)
				im.surface_add_vertex(v)
	if any:
		im.surface_end()
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = im
		top.add_child(mi)
