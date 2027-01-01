class_name ReachWork
extends Control
## Finding a key by touch, in somebody's dinner. Reduced gore never gets here: it has the calendar on the wall.

signal done(ok: bool)

const REACH: float = 46.0
var game: Game
var at: Vector2 = Vector2.ZERO
var lumps: Array[Dictionary] = []
var under: int = -1


func setup(g: Game) -> void:
	game = g
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var feel: Array = [["A chop.", "silas: No. That's his dinner."], ["Peas.", "silas: Peas. He didn't chew."],
		["More peas.", "silas: It's peas all the way down."], ["Another chop.", "silas: A man of settled habits."],
		["Something you'd rather not.", "silas: I believe that one's his."], ["Something with teeth on it.", ""]]
	var turn: float = randf() * TAU
	for i: int in feel.size():
		lumps.append({"p": Vector2.from_angle(turn + i * TAU / feel.size()) * Vector2(250, 140) * randf_range(0.75, 1.0), "feel": feel[i][0], "say": feel[i][1]})


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		move((e as InputEventMouseMotion).relative * 0.45)
		get_viewport().set_input_as_handled()


func move(d: Vector2) -> void:
	at = (at + d).clamp(Vector2(-300, -190), Vector2(300, 190))
	var was: int = under
	under = -1
	for i: int in lumps.size():
		if at.distance_to(lumps[i]["p"]) < REACH:
			under = i
	if under >= 0 and under != was:
		Sound.play("pin_slip" if lumps[under]["say"] == "" else "wet", -12.0)


func _process(dt: float) -> void:
	var v: Vector2 = Input.get_vector("left", "right", "forward", "back")
	if v != Vector2.ZERO:
		move(v * dt * 170.0)
	if Input.is_action_just_pressed("touch") and under >= 0:
		if lumps[under]["say"] == "":
			done.emit(true)
			return
		Sound.play("wet", -6.0)
		game.say_raw(lumps[under]["say"])
	if Input.is_action_just_pressed("cancel"):
		done.emit(false)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.012, 0.01, 0.95))
	var c: Vector2 = size * Vector2(0.5, 0.45)
	draw_circle(c + at, 30.0, Color(0.3, 0.07, 0.05, 0.35))
	draw_circle(c + at, 5.0, Color(Look.PAPER, 0.8))
	var f: Font = Look.font("hand")
	var line: String = lumps[under]["feel"] if under >= 0 else "You can't see a thing. Feel for it."
	draw_string(f, Vector2(0, size.y * 0.74), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, Look.size(30), Look.PAPER)
	draw_string(Look.font("type"), Vector2(0, size.y * 0.08), "%s take hold    %s leave it" % [Controls.key("touch"), Controls.key("cancel")], HORIZONTAL_ALIGNMENT_CENTER, size.x, Look.size(17), Look.FADED)
