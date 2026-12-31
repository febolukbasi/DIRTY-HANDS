class_name SawWork
extends Control
## Back and forth, long strokes. Rushing binds the blade. Reduced gore keeps the sheet on and the camera on the kettle.

signal done(ok: bool)

var game: Game
var depth: float = 0.0
var side: float = 0.0
var last: float = 0.0
var strokes: int = 0
var bound: float = 0.0
var secs: float = 0.0
var warned: bool = false
var limit: float = 26.0
var blade: Node3D
var lines: Array = ["silas: Sorry, Gideon.", "silas: Don't look at me like that.", "silas: I once wrote that a man was \"cut off in his prime.\" I'd like to apologise to his family.", "silas: Nearly."]


func setup(g: Game, b: Node3D) -> void:
	game = g
	blade = b
	set_anchors_preset(Control.PRESET_FULL_RECT)
	limit = [40.0, 26.0, 19.0][int(Settings.g("difficulty"))]


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		side = clampf(side + (e as InputEventMouseMotion).relative.x * 0.0042, -1.0, 1.0)
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	secs += dt
	var a: float = Input.get_axis("left", "right")
	side = clampf(side + a * dt * 3.4, -1.0, 1.0)
	bound = maxf(0.0, bound - dt)
	if signf(side) != signf(last) and absf(side) > 0.55:
		stroke()
	if blade != null:
		blade.position.x = side * 0.09  # across the leg
		blade.position.y = -depth * 0.085
	if secs > limit * 0.65 and not warned:
		warned = true
		Sound.play("steam", -8.0)
		game.hud.say("bunny", "Nearly there! Do you take sugar, dear?")
	if Input.is_action_just_pressed("cancel"):
		done.emit(false)
	queue_redraw()


var last_t: float = -1.0


func stroke() -> void:
	last = side
	if bound > 0.0:
		return
	if last_t > 0.0 and secs - last_t < 0.2:
		bound = 0.9
		Sound.play("metal_hit", -14.0, 1.6)
		game.hud.say("silas", "It's stuck. Slower.")
		return
	last_t = secs
	strokes += 1
	depth += 1.0 / 16.0
	Sound.play("saw_%d" % (strokes % 3), -4.0 - 8.0 * (1.0 - float(Settings.g("gore"))))
	if int(Settings.g("gore")) == 1 and strokes % 3 == 0:
		Sound.play("wet", -10.0)
	game.player.shake = 0.18
	if strokes % 5 == 1:
		game.say_raw(lines[mini(int(strokes / 5.0), lines.size() - 1)])
	if depth >= 1.0:
		done.emit(true)


func _draw() -> void:
	var c: Vector2 = size * Vector2(0.5, 0.86)
	draw_line(c + Vector2(-150, 0), c + Vector2(150, 0), Color(Look.PAPER, 0.3), 2.0)
	draw_circle(c + Vector2(side * 150, 0), 6.0, Color(Look.RED if bound > 0.0 else Look.PAPER, 0.9))
	draw_line(c + Vector2(-150, 16), c + Vector2(-150 + 300 * depth, 16), Color(Look.PAPER, 0.6), 3.0)
