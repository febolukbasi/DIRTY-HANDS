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
## Somebody who shouldn't be in the passenger seat, and the policeman who'll ask about him.
var ride: Dictionary = {}
var crossed: int = 0
var checked: bool = false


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
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TALK))
	if State.data.flags.has("riding"):
		ride = all["rides"][State.data.case_id]
	rook = Person.new()
	rook.setup({"who": ride.get("who", "inez"), "pose": "sit_low", "at": [0, 0, 0], "look_at_player": ride.is_empty()})
	car.add_child(rook)
	rook.position = Vector3(0.38, 0.1, -0.5)
	rook.setup_done = true
	if not ride.is_empty():
		talk.assign(ride["say"])
		var hat: Node3D = (load("res://assets/models/hat.glb") as PackedScene).instantiate()
		Mats.dress(hat)
		car.add_child(hat)
		hat.position = Vector3(0.38, 1.32, -0.5)
		return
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
		crossed += 1
		if not ride.is_empty() and not checked and crossed > 2:
			_barrier("stop")
			return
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
		_say("inez" if ride.is_empty() else "silas", said)


func _one(a: Array) -> String:
	return a[randi() % a.size()]


## The hand on the door. True when she's dealt with it.
func leave() -> void:
	if over:
		return
	if not ride.is_empty() and not checked:
		_barrier("stop")
	elif here == plan.goal:
		arrive()
	elif offered > 0.0:
		if ride.is_empty():
			_say("inez", "Shove over, then.")
		arrive()
	else:
		offered = 6.0
		if ride.is_empty():
			_say("inez", "We're not there. Do you want me to drive?")
			game.hud.hint.text = "[E] again: Rook drives the rest"
		else:
			_say("silas", "I can't leave him here. I know a short cut.")
			game.hud.hint.text = "[E] again: take the short cut"


func arrive() -> void:
	over = true
	drive.quit()
	game.hud.hint.text = ""
	Sound.play("car_door", -6.0)
	if not ride.is_empty():
		State.data.flags.erase("riding")
		State.apply(ride["arrive"])
	game.enter_saying(str(DB.cases[State.data.case_id]["start_scene"]), ride.get("arrived", []))


## A lamp, a wave, and a young constable at the window.
func _barrier(at: String) -> void:
	var n: Dictionary = ride["barrier"][at]
	if not checked:
		checked = true
		drive.speed = 0.0
		var pc: Person = Person.new()
		pc.setup({"who": "nutley", "pose": "clasp", "at": [0, 0, 0], "look_at_player": true})
		game.world.add_child(pc)
		pc.global_transform = drive.car.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(100.0)), Vector3(-1.5, 0.0, 0.15))
		drive.look = Vector2(-1.2, 0.0)
		await get_tree().process_frame
		await get_tree().process_frame  # the signal comes before the camera moves, so twice, so that he's looking out of the window when the car stops
	State.apply(n.get("do", []))
	if n.has("pick"):
		game.set_mode(Game.Mode.PAGE)
		game.pages.barrier(DB.person_name("nutley"), n, _barrier)
	else:
		game.pages.close()
		game.set_mode(Game.Mode.DRIVE)
		_say("nutley", n["say"])
