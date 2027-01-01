class_name Road
extends Node3D
## Driving to a case with Rook beside you. She knows the way and says so; there's no arrow and no map.
## Stop anywhere and press twice, and she'll drive the rest.

const SCENE: String = "the_road"
const TALK: String = "res://data/road.json"

var game: Game
var plan: District
var drive: Drive
var rook: Person
var here: Vector2i = Vector2i(-9, -9)
var lines: Array = []
var talk: Array[String] = []
var quiet: float = 5.0
var told: String = ""
var offered: float = 0.0
var over: bool = false


## Lays the streets for the case in hand. The same case always gets the same ones, so a saved game wakes up on them.
static func lay(st: StateData) -> District:
	var p: District = District.plan(st.case_id)
	DB.scenes[SCENE] = p.scene(str(DB.cases[st.case_id].get("subtitle", "the case")))
	return p


func start(g: Game) -> void:
	game = g
	plan = District.plan(State.data.case_id)
	var car: Prop = g.builder.props["my_car"]
	drive = Drive.new()
	drive.road = self
	g.world.add_child(drive)
	drive.start(g, car)
	rook = Person.new()
	rook.setup({"who": "inez", "pose": "sit_low", "at": [0, 0, 0], "look_at_player": true})
	car.add_child(rook)
	rook.position = Vector3(0.38, 0.1, -0.5)
	rook.setup_done = true
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TALK))
	for i: int in (all["talk"] as Array).size():
		if not State.data.flags.has("k_road_%d" % i) and State.check(all["talk"][i].get("when")):
			lines.append([i, all["talk"][i]["say"]])
	lines = lines.slice(0, 3)


func _say(who: String, t: String) -> void:
	game.hud.say(who, t)
	quiet = game.hud.timer + 1.2


func _process(dt: float) -> void:
	if over or game.mode != Game.Mode.DRIVE:
		return
	offered = maxf(0.0, offered - dt)
	quiet -= dt
	var car: Node3D = drive.car
	var t: Vector2i = plan.tile_at(car.global_position)
	if t != here and plan.ways.has(t):
		here = t
		_direct(car)
	elif quiet <= 0.0 and not talk.is_empty():
		var l: String = talk.pop_front()
		var i: int = l.find(": ")
		_say(l.substr(0, i), l.substr(i + 2))
	elif quiet < -3.0 and not lines.is_empty():
		var n: Array = lines.pop_front()
		State.data.flags["k_road_%d" % int(n[0])] = true
		talk.assign(n[1])


## Which way the bonnet points, to the nearest street.
func heading(car: Node3D) -> Vector2i:
	var f: Vector3 = car.global_transform.basis.z
	return Vector2i(int(signf(f.x)), 0) if absf(f.x) > absf(f.z) else Vector2i(0, int(signf(f.z)))


func _direct(car: Node3D) -> void:
	var way: Array[Vector2i] = plan.route(here, plan.goal)
	var said: String = ""
	if way.size() <= 1:
		said = _one(["There. Where the big light is. Pull in anywhere.", "This is us. Stop where you like, everybody else has."])
	else:
		var h: Vector2i = heading(car)
		var now: String = District.turn(h, way[1] - here)
		var then: String = "on" if way.size() < 3 else District.turn(way[1] - here, way[2] - way[1])
		match now:
			"back": said = _one(["That was it. Behind us. Turn round.", "No. Turn round. I'll look the other way.", "We want to be going the other way, Silas."])
			"left", "right": said = _one(["%s here.", "This one. %s.", "%s. Here, here, here."]) % now.capitalize()
			_:
				if then in ["left", "right"]:
					said = _one(["Next %s.", "It's the next %s.", "%s at the corner, when we get to it."]) % (then if then == "left" or then == "right" else "")
					said = said.left(1).to_upper() + said.substr(1)
				elif told != "on":
					said = _one(["Straight on.", "Keep on."])
		told = now if now != "on" else then
	if said != "":
		_say("inez", said)


func _one(a: Array) -> String:
	return a[randi() % a.size()]


## The hand on the door. True when she's dealt with it.
func leave() -> void:
	if over:
		return
	if here == plan.goal:
		arrive()
	elif offered > 0.0:
		_say("inez", "Shove over, then.")
		arrive()
	else:
		offered = 6.0
		_say("inez", "We're not there. Do you want me to drive?")
		game.hud.hint.text = "[E] again: Rook drives the rest"


func arrive() -> void:
	over = true
	drive.quit()
	game.hud.hint.text = ""
	Sound.play("car_door", -6.0)
	game.enter(str(DB.cases[State.data.case_id]["start_scene"]))
