class_name LockPick
extends Control
## Drawn as a pencil diagram: what the fingers know. Push a pin until it binds at the shear line, then set it.
## Only one pin binds at a time. Pushing it too far drops the ones already set.

signal done(ok: bool)

var pins: Array[Dictionary] = []
var order: Array[int] = []
var cur: int = 0
var tight: float = 0.5
var game: Game
var t: float = 0.0
var msg: String = ""


func setup(l: Dictionary, g: Game) -> void:
	game = g
	set_anchors_preset(Control.PRESET_FULL_RECT)
	tight = [0.15, 0.1, 0.07][int(Settings.g("difficulty"))]
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.seed = hash(str(l))
	for i: int in int(l["pins"]):
		pins.append({"y": 0.0, "line": r.randf_range(0.42, 0.85), "set": false})
		order.insert(r.randi_range(0, order.size()), i)
	msg = "up: push    left/right: next pin    touch: set it    back: leave it"


func binding() -> int:
	for i: int in order:
		if not pins[i]["set"]:
			return i
	return -1


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_push(-(e as InputEventMouseMotion).relative.y * 0.0022)
		get_viewport().set_input_as_handled()


func _push(d: float) -> void:
	var p: Dictionary = pins[cur]
	if p["set"]:
		return
	# The binding pin is stiff: that is the tell.
	p["y"] = clampf(p["y"] + d * (0.35 if cur == binding() else 1.0), 0.0, 1.0)
	if cur == binding() and p["y"] > p["line"] + tight * 1.6:
		Sound.play("pin_drop")
		for q: Dictionary in pins:
			q["set"] = false
			q["y"] = 0.0


func _process(dt: float) -> void:
	t += dt
	_push((Input.get_action_strength("forward") - Input.get_action_strength("back")) * dt * 0.7)
	if Input.is_action_just_pressed("right"):
		cur = (cur + 1) % pins.size()
	if Input.is_action_just_pressed("left"):
		cur = posmod(cur - 1, pins.size())
	if Input.is_action_just_pressed("touch"):
		try_set()
	if Input.is_action_just_pressed("cancel"):
		done.emit(false)
	for i: int in pins.size():
		if i != cur and not pins[i]["set"]:
			pins[i]["y"] = move_toward(pins[i]["y"], 0.0, dt * 2.0)
	queue_redraw()


func try_set() -> bool:
	var p: Dictionary = pins[cur]
	if cur == binding() and absf(p["y"] - p["line"]) <= tight:
		p["set"] = true
		p["y"] = p["line"]
		Sound.play("pin_set")
		if binding() < 0:
			done.emit(true)
		else:
			cur = (cur + 1) % pins.size()
		return true
	Sound.play("pin_slip", -6.0)
	p["y"] = 0.0
	return false


func _draw() -> void:
	var c: Vector2 = size / 2
	var w: float = 130.0
	var x0: float = c.x - w * pins.size() / 2
	draw_rect(Rect2(x0 - 60, c.y - 230, w * pins.size() + 120, 480), Color(Look.PAPER, 0.95))
	var ink: Color = Look.INK
	_pencil(Vector2(x0 - 30, c.y), Vector2(x0 + w * pins.size() + 30, c.y), ink, 3)
	for i: int in pins.size():
		var p: Dictionary = pins[i]
		var x: float = x0 + w * (i + 0.5)
		var stiff: float = sin(t * 60.0) * 1.6 if i == cur and i == binding() and p["y"] > p["line"] - 0.25 and not p["set"] else 0.0
		var y: float = c.y + 150 - p["y"] * 150.0 / p["line"] + stiff
		var col: Color = ink if i == cur else Look.FADED
		for s: float in [-24.0, 24.0]:
			_pencil(Vector2(x + s, c.y - 170), Vector2(x + s, c.y + 190), Color(col, 0.35), 2)
		draw_rect(Rect2(x - 18, y - 60, 36, 60), Color(col, 0.55 if p["set"] else 0.22))
		_pencil(Vector2(x - 18, y), Vector2(x + 18, y), col, 4)
		for k: int in 7:
			var sy: float = c.y - 170 + (y - 60 - c.y + 170) * k / 7.0
			_pencil(Vector2(x - 14, sy), Vector2(x + 14, sy + (y - 60 - c.y + 170) / 14.0), Color(col, 0.6), 2)
		if i == cur:
			_pencil(Vector2(x0 - 50, c.y + 214), Vector2(x, y + 60), ink, 5)
			_pencil(Vector2(x, y + 60), Vector2(x, y + 4), ink, 5)
	draw_string(Look.font("type"), Vector2(x0 - 40, c.y - 196), msg, HORIZONTAL_ALIGNMENT_LEFT, w * pins.size() + 100, Look.size(17), Look.FADED)


func _pencil(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	draw_line(a + Vector2(sin(a.y) * 1.2, 0), b, col, w, true)
	draw_line(a, b + Vector2(0, cos(b.x) * 1.4), Color(col, col.a * 0.5), w * 0.6, true)
