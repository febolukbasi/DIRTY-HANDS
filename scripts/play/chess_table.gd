class_name ChessTable
extends Node3D
## A real game of chess on a real board in the room. The case file says who with, and what winning or losing does.
## Leaving the table keeps the game: the position is part of the save.

const SQ: float = 0.05
const TOP: float = 0.026

var game: Game
var cfg: Dictionary
var rules: Chess
var men: Dictionary = {}
var marks: Node3D
var other: Person
var hidden: Person
var from: int = -1
var cursor: int = 20
var pointer: bool = true
var busy: bool = true
var closed: bool = false
var r: RandomNumberGenerator = RandomNumberGenerator.new()
var layer: CanvasLayer
var sheet: Label
var word: Label
var acts: VBoxContainer
var last: int = 0
var cam_back: Transform3D
var fov_back: float
var log_text: PackedStringArray = PackedStringArray()


## Any board prop with a "fen" shows that position, piece by piece.
static func dress(board: Node3D, fen: String) -> Dictionary:
	var out: Dictionary = {}
	var c: Chess = Chess.new(fen if " " in fen else fen + " w - - 0 1")
	for sq: int in 128:
		if sq & 0x88 == 0 and c.b[sq] != 0:
			out[sq] = _man(board, c.b[sq], sq)
	return out


static func spot(sq: int) -> Vector3:
	return Vector3(((sq & 7) - 3.5) * SQ, TOP, (3.5 - (sq >> 4)) * SQ)


static func _man(board: Node3D, p: int, sq: int) -> Node3D:
	var n: Node3D = (load("res://assets/models/chess_%s%d.glb" % ["w" if p > 0 else "b", absi(p)]) as PackedScene).instantiate() as Node3D
	Mats.dress(n)
	board.add_child(n)
	n.set_meta("man", true)
	n.position = spot(sq)
	# Nobody sets a piece down dead straight.
	n.rotation.y = (PI if p > 0 else 0.0) + sin(sq * 12.9) * 0.22
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return n


func start(g: Game) -> void:
	game = g
	cfg = game.case()["chess"]
	r.randomize()
	var st: StateData = State.data
	rules = Chess.new(str(st.flags.get("chess_fen", Chess.START)))
	log_text = PackedStringArray(str(st.flags.get("chess_log", "")).split(" ", false))
	var board: Prop = game.builder.props[cfg["board"]]
	game.world.add_child(self)
	global_transform = board.global_transform
	scale = Vector3.ONE
	game.set_mode(Game.Mode.WORK)
	await game.hud.fade_to(1.0, 0.4)
	var who: String = cfg["with"]
	hidden = game.builder.people.get(who)
	if hidden != null:
		hidden.visible = false
	other = Person.new()
	other.setup({"who": who, "pose": cfg["pose"], "at": [0, 0, 0]})
	add_child(other)
	other.position = Builder.v3(cfg["seat"])
	other.setup_done = true
	_clear_board(board.model)
	men = dress(self, rules.fen())
	marks = Node3D.new()
	add_child(marks)
	cam_back = game.player.cam.transform
	fov_back = game.player.cam.fov
	var eye: Vector3 = global_transform * Vector3(0.0, 0.55, 0.6)
	game.player.cam.global_transform = Transform3D(Basis.looking_at(global_transform * Vector3(0.0, 0.13, -0.4) - eye), eye)
	game.player.cam.fov = 64.0
	_paper()
	game.mouse(true)
	await game.hud.fade_to(0.0, 0.5)
	_say("start" if log_text.is_empty() else "resume")
	busy = false
	if rules.side == -1:
		_reply()


static func _clear_board(model: Node3D) -> void:
	for n: Node in model.get_children():
		if n.has_meta("man"):
			model.remove_child(n)
			n.queue_free()


func _paper() -> void:
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var p: PanelContainer = Look.paper("ScoreSheet")
	layer.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	p.offset_left = -390
	p.offset_right = -40
	p.offset_top = -330
	p.offset_bottom = 330
	p.rotation_degrees = 0.8
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(Look.label("S. Crane  v.  %s" % DB.person_name(cfg["with"]), 25, "type"))
	sheet = Look.label("", 25, "hand", Look.INK, 270)
	sheet.custom_minimum_size.y = 330
	v.add_child(sheet)
	word = Look.label("", 21, "hand", Look.RED, 270)
	v.add_child(word)
	acts = VBoxContainer.new()
	v.add_child(acts)
	_choices()
	_write()


func _choices() -> void:
	Look.clear(acts)
	if int(Settings.g("difficulty")) < 2 and log_text.size() >= 2 and rules.side == 1 and rules.undo.size() >= 2:
		acts.add_child(Look.choice("Ask to take that back", 23, back))
	acts.add_child(Look.choice("Leave the board as it is", 23, leave))
	acts.add_child(Look.choice("Lay down my king", 23, finish.bind("loss", "resign")))
	for b: Node in acts.get_children():
		(b as Control).focus_mode = Control.FOCUS_NONE


func _write() -> void:
	var out: String = ""
	var first: int = maxi(0, (log_text.size() - 1) / 2 - 7)
	for i: int in range(first, (log_text.size() + 1) / 2):
		out += "%d.  %s    %s\n" % [i + 1, log_text[i * 2], log_text[i * 2 + 1] if i * 2 + 1 < log_text.size() else ""]
	sheet.text = out
	word.text = "Check." if rules.in_check() and rules.side == 1 else ""


func _say(k: String) -> void:
	var l: Variant = (cfg["lines"] as Dictionary).get(k)
	if l != null:
		game.hud.reveal = 0.0
		game.hud.say(cfg["with"], l[randi() % (l as Array).size()] if l is Array else l)


# --- the player's hand

func _process(_dt: float) -> void:
	if closed or busy or game.menu.on:
		return
	for a: Array in [["left", -1], ["right", 1], ["forward", 16], ["back", -16]]:
		if Input.is_action_just_pressed(a[0]) and cursor + int(a[1]) >= 0 and (cursor + int(a[1])) & 0x88 == 0:
			cursor += int(a[1])
			pointer = false
			_show()
	if Input.is_action_just_pressed("cancel"):
		if from >= 0:
			_lift(false)
		else:
			leave()


func _unhandled_input(e: InputEvent) -> void:
	if closed or game.menu.on:
		return
	if e is InputEventMouseMotion:
		var s: int = _under((e as InputEventMouseMotion).position)
		if s >= 0 and s != cursor:
			cursor = s
			pointer = true
			if not busy:
				_show()
	elif e.is_action_pressed("touch") and not busy:
		if e is InputEventMouseButton:
			var s: int = _under((e as InputEventMouseButton).position)
			if s < 0:
				return
			cursor = s
		touch(cursor)


func _under(at: Vector2) -> int:
	var cam: Camera3D = game.player.cam
	var o: Vector3 = to_local(cam.project_ray_origin(at))
	var d: Vector3 = global_transform.basis.inverse() * cam.project_ray_normal(at)
	if absf(d.y) < 0.001:
		return -1
	var h: Vector3 = o + d * ((TOP + 0.012 - o.y) / d.y)
	var f: int = floori(h.x / SQ + 4.0)
	var k: int = floori(4.0 - h.z / SQ)
	return k * 16 + f if f >= 0 and f < 8 and k >= 0 and k < 8 else -1


func touch(sq: int) -> void:
	if busy or rules.side != 1:
		return
	if from >= 0:
		var can: Array[int] = []
		for m: int in rules.legal():
			if m & 127 == from and m >> 7 & 127 == sq:
				can.append(m)
		if can.size() == 1:
			await mine(can[0])
			return
		if can.size() > 1:
			_promote(can)
			return
		_lift(false)
	if rules.b[sq] > 0:
		from = sq
		_lift(true)
		Sound.play("pick_up", -8.0)


func _lift(on: bool) -> void:
	if from >= 0 and men.has(from):
		create_tween().tween_property(men[from], "position:y", TOP + (0.022 if on else 0.0), 0.12)
	if not on:
		from = -1
	_show()


func _promote(can: Array[int]) -> void:
	Look.clear(acts)
	word.text = "It's got to the end. What is it now?"
	for m: int in can:
		var b: Button = Look.choice(["", "", "A knight", "A bishop", "A rook", "A queen"][m >> 14 & 7], 25, mine.bind(m))
		acts.add_child(b)
	Look.grab_first(acts)


func _show() -> void:
	Look.clear(marks)
	_mark(cursor, Color(1.0, 0.75, 0.4, 0.32), 0.047)
	if last != 0:
		_mark(last & 127, Color(0.5, 0.65, 0.75, 0.16), 0.047)
		_mark(last >> 7 & 127, Color(0.5, 0.65, 0.75, 0.24), 0.047)
	if from >= 0 and int(Settings.g("difficulty")) < 2:
		for m: int in rules.legal():
			if m & 127 == from:
				_mark(m >> 7 & 127, Color(0.95, 0.85, 0.6, 0.6), 0.014)


func _mark(sq: int, c: Color, s: float) -> void:
	var q: MeshInstance3D = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(s, s)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	pm.material = m
	q.mesh = pm
	marks.add_child(q)
	q.position = spot(sq) + Vector3(0, 0.0012 + c.a * 0.001, 0)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- moves

func mine(m: int) -> void:
	busy = true
	from = -1
	await _move(m)
	if closed or _ended():
		return
	await _reply()


func _reply() -> void:
	busy = true
	_choices()
	var c: Chess = Chess.new(rules.fen())
	c.seen = rules.seen.duplicate()
	var best: Array[int] = [0]
	var s: int = r.randi()
	var think: Callable = func() -> void:
		var q: RandomNumberGenerator = RandomNumberGenerator.new()
		q.seed = s
		best[0] = c.choose(cfg["man"], q)
	if DisplayServer.get_name() == "headless":
		think.call()
	else:
		# He takes his time. Some of it is real.
		var t: int = WorkerThreadPool.add_task(think)
		var least: float = r.randf_range(0.9, 2.8)
		while least > 0.0 or not WorkerThreadPool.is_task_completed(t):
			await get_tree().process_frame
			least -= get_process_delta_time()
			if closed:
				c.stop = true
		WorkerThreadPool.wait_for_task_completion(t)
	if closed:
		return
	await _move(best[0])
	if closed or _ended():
		return
	if rules.in_check():
		_say("check")
	elif rules.moves_said.size() == 8:
		_say("early")
	busy = false
	_choices()
	_show()


func _move(m: int) -> void:
	var a: int = m & 127
	var t: int = m >> 7 & 127
	var took: int = t if men.has(t) else ((t - 16 * rules.side) if m >> 17 == 2 else -1)
	var said: String = rules.play(m)
	log_text.append(said)
	last = m
	State.data.flags["chess_fen"] = rules.fen()
	State.data.flags["chess_log"] = " ".join(log_text)
	State.data.clock += 1
	_learn()
	Look.clear(marks)
	var n: Node3D = men[a]
	men.erase(a)
	if took >= 0:
		var gone: Node3D = men[took]
		men.erase(took)
		var tw2: Tween = create_tween()
		tw2.tween_property(gone, "position", Vector3(0.27 * (1.0 if n.rotation.y > 1.6 else -1.0), 0.0, r.randf_range(-0.17, 0.17)), 0.35).set_trans(Tween.TRANS_SINE)
	men[t] = n
	await _carry(n, t)
	Sound.play("put_down", -9.0, 1.5 if took < 0 else 1.2)
	if m >> 17 == 3:
		var short: bool = t > a
		var ra: int = t + (1 if short else -2)
		var rb: int = t + (-1 if short else 1)
		men[rb] = men[ra]
		men.erase(ra)
		await _carry(men[rb], rb)
	if m >> 14 & 7:
		n.queue_free()
		men[t] = _man(self, rules.b[t], t)
	if not closed:
		_write()
		_show()


## You only know his habit once you've watched him do it.
func _learn() -> void:
	if log_text.size() >= 12 and rules.b[103] != -1 and log_text.has("h6"):
		State.apply(cfg.get("seen", []))


func _carry(n: Node3D, sq: int) -> void:
	var to: Vector3 = spot(sq)
	var up: Vector3 = (n.position + to) / 2.0
	up.y = TOP + 0.06
	var o: Vector3 = n.position
	var tw: Tween = create_tween()
	tw.tween_method(func(k: float) -> void: n.position = o.lerp(up, k).lerp(up.lerp(to, k), k), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE)
	await tw.finished


func back() -> void:
	if busy or rules.undo.size() < 2:
		return
	rules.unmake()
	rules.unmake()
	log_text.resize(log_text.size() - 2)
	rules.seen = [rules.key()]
	State.data.flags["chess_fen"] = rules.fen()
	State.data.flags["chess_log"] = " ".join(log_text)
	for k: int in men:
		(men[k] as Node3D).queue_free()
	men = dress(self, rules.fen())
	last = 0
	from = -1
	_say("back")
	_choices()
	_write()
	_show()


func _ended() -> bool:
	var o: String = rules.over()
	if o == "":
		return false
	finish(("loss" if rules.side == 1 else "win") if o == "mate" else "draw", o)
	return true


func finish(how: String, _why: String = "") -> void:
	if closed:
		return
	busy = true
	closed = true
	if how == "loss":
		for sq: int in men:
			if rules.b[sq] == 6:
				var tw: Tween = create_tween()
				tw.tween_property(men[sq], "rotation:x", -PI / 2, 0.5).set_trans(Tween.TRANS_BOUNCE)
	layer.visible = false
	Look.clear(marks)
	State.data.flags.erase("chess_fen")
	State.data.flags.erase("chess_log")
	State.apply(["set chess_played"])
	_learn()
	State.apply(cfg.get(how, []))
	for l: String in cfg["lines"][how]:
		var line: String = l
		var who: String = cfg["with"]
		if ": " in line and line.split(": ")[0] in ["silas", "inez"]:
			who = line.split(": ")[0]
			line = line.substr(who.length() + 2)
		await get_tree().create_timer(game.hud.say(who, line) if DisplayServer.get_name() != "headless" else 0.05, false).timeout
	await _stand()


func leave() -> void:
	if closed:
		return
	closed = true
	_say("leave")
	await _stand()


func _stand() -> void:
	await game.hud.fade_to(1.0, 0.4)
	game.hud.hush()
	# The board in the room shows whatever was left on it.
	dress((game.builder.props[cfg["board"]] as Prop).model, State.data.flags.get("chess_fen", Chess.START))
	if hidden != null:
		hidden.visible = true
		hidden.refresh(State.data)
	game.player.cam.transform = cam_back
	game.player.cam.fov = fov_back
	game.set_mode(Game.Mode.WALK)
	game.after_change()
	game.hud.fade_to(0.0, 0.5)
	queue_free()
