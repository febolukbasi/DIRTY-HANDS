class_name City
extends Node3D
## Vesper between cases: the hour, the weather, other people's cars, and people with somewhere to be.
## The hour is the hub's own clock. The weather follows from the day, so a saved game wakes up to the same rain.

const HOURS: Array[int] = [1150, 500, 800, 1065, 1330]
const LANE_SPEED: float = 7.0

var game: Game
var info: Dictionary
var loop: Curve3D
var cars: Array[Dictionary] = []
var steps: Dictionary = {}


## Each closed case moves the day along.
static func waking(st: StateData) -> int:
	return HOURS[st.outcomes.size() % HOURS.size()]


## 0 at night, 1 in daylight, in between at the ends of the day.
static func daylight(clock: int) -> float:
	var h: float = fposmod(clock / 60.0, 24.0)
	return clampf(minf((h - 6.0) / 2.0, (18.8 - h) / 2.0), 0.0, 1.0)


static func weather(st: StateData) -> String:
	var n: int = st.outcomes.size()
	return "rain" if n < 2 else ["rain", "drizzle", "downpour", "fog", "rain", "dry"][absi(hash("vesper%d" % n)) % 6]


## The same place, at this hour, in this weather.
static func at_hour(d: Dictionary, st: StateData) -> Dictionary:
	var o: Dictionary = d.duplicate(true)
	var day: float = daylight(st.clock)
	var sky: String = weather(st)
	var out: bool = o.has("city")
	var e: Dictionary = o.get("env", {})
	var low: bool = day > 0.05 and day < 0.95
	var noon: Color = Color("#7d8c96") if sky != "dry" else Color("#93a9b8")
	var tone: Color = Color("#7a6a66").lerp(noon, day) if low else noon
	var night_sky: Color = Color(str(e.get("sky", "#1b2932")))
	e["sky"] = "#" + night_sky.lerp(tone, day).to_html(false)
	if out:
		e["ambient"] = "#" + Color(str(e["ambient"])).lerp(Color("#a4b0b6"), day).to_html(false)
		e["ambient_energy"] = lerpf(float(e["ambient_energy"]) * 1.45, 1.5, day)
		e["exposure"] = lerpf(float(e["exposure"]), 1.0, day)
		e["fog"] = float(e["fog"]) * {"fog": 2.6, "downpour": 1.4, "dry": 0.6}.get(sky, 1.0)
		for l: Dictionary in o["lights"]:
			l["energy"] = float(l["energy"]) * lerpf(1.0, 0.12, day)
	else:
		e["ambient_energy"] = lerpf(float(e["ambient_energy"]), float(e["ambient_energy"]) + 0.16, day)
		for l: Dictionary in o["lights"]:
			if l["type"] == "window":
				l["energy"] = float(l["energy"]) * lerpf(0.7, 1.5, day)
				l["color"] = "#" + Color(str(l["color"])).lerp(Color("#e6e2d4"), day).to_html(false)
			elif l["type"] == "neon":
				l["energy"] = float(l["energy"]) * (1.0 - day)
	if o.has("rain"):
		if sky in ["dry", "fog"]:
			o.erase("rain")
		else:
			o["rain"]["amount"] = {"drizzle": 0.4, "downpour": 1.7}.get(sky, 1.0)
	if sky in ["dry", "fog"]:
		o["ambience"] = (o.get("ambience", []) as Array).filter(func(a: String) -> bool: return not a.begins_with("rain"))
	return o


static func remark(st: StateData) -> String:
	return {"rain": "It's raining. It's Vesper. I've stopped mentioning it.", "drizzle": "It's hardly raining. People are out without their hats, and looking guilty.",
		"downpour": "It's coming down in one piece.", "fog": "There's fog. The city's been rubbed out, and there's a tram bell in it somewhere.",
		"dry": "It isn't raining. Everybody's looking up, in case it's a trick."}[weather(st)]


func start(g: Game, d: Dictionary) -> void:
	game = g
	info = d.get("city", {})
	if info.has("loop"):
		_traffic()
	# He mentions the weather once, when it's changed. It's Vesper; it's the only small talk there is.
	var seen: String = "k_weather_%d" % State.data.outcomes.size()
	if d.has("city") and not State.data.flags.has(seen):
		get_tree().create_timer(9.0, false).timeout.connect(func() -> void:
			if is_instance_valid(game) and game.world == get_parent() and game.mode == Game.Mode.WALK:
				State.data.flags[seen] = true
				game.hud.say("silas", remark(State.data)))
	for who: String in info.get("routes", {}):
		if not game.builder.people.has(who):
			continue
		var p: Person = game.builder.people[who]
		var way: Array = info["routes"][who]
		var i: int = (State.data.clock / 5 + absi(hash(who))) % way.size()
		p.position = Vector3(way[i][0], p.position.y, way[i][1])
		steps[who] = i


# --- traffic

func _traffic() -> void:
	# Vesper keeps left.
	var pts: Array = (info["loop"] as Array).duplicate()
	var mid: float = (float(pts[0][1]) + float(pts[2][1])) * 0.5
	if (float(pts[1][0]) > float(pts[0][0])) == (float(pts[0][1]) > mid):
		pts.reverse()
	loop = Curve3D.new()
	var n: int = pts.size()
	for i: int in n + 1:
		var a: Vector3 = Vector3(pts[(i - 1 + n) % n][0], 0, pts[(i - 1 + n) % n][1])
		var b: Vector3 = Vector3(pts[i % n][0], 0, pts[i % n][1])
		var c: Vector3 = Vector3(pts[(i + 1) % n][0], 0, pts[(i + 1) % n][1])
		var into: Vector3 = (b - a).normalized() * 4.5
		var away: Vector3 = (c - b).normalized() * 4.5
		loop.add_point(b - into, Vector3.ZERO, into * 0.55)
		loop.add_point(b + away, -away * 0.55, Vector3.ZERO)
	var preset: int = int(Settings.g("preset"))
	var dark: bool = daylight(State.data.clock) < 0.6
	for i: int in [1, 2, 3, 3][preset]:
		var body: AnimatableBody3D = AnimatableBody3D.new()
		body.sync_to_physics = false
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(1.7, 1.4, 3.9)
		shape.shape = box
		shape.position.y = 0.75
		body.add_child(shape)
		var m: Node3D = (load("res://assets/models/car.glb") as PackedScene).instantiate() as Node3D
		body.add_child(m)
		Mats.dress(m, true)
		if dark:
			for x: float in [-0.5, 0.5]:
				var glow: MeshInstance3D = MeshInstance3D.new()
				var s: SphereMesh = SphereMesh.new()
				s.radius = 0.075
				s.height = 0.15
				var mat: StandardMaterial3D = StandardMaterial3D.new()
				mat.emission_enabled = true
				mat.emission = Color("#ffe2b0")
				mat.emission_energy_multiplier = 6.0
				s.material = mat
				glow.mesh = s
				glow.position = Vector3(x, 0.72, 1.93)
				body.add_child(glow)
			if preset >= 1:
				var l: SpotLight3D = SpotLight3D.new()
				l.light_color = Color("#ffe2b0")
				l.light_energy = 9.0
				l.spot_range = 15.0
				l.spot_angle = 32.0
				l.position = Vector3(0, 0.75, 2.0)
				l.rotation = Vector3(0.08, PI, 0)
				l.distance_fade_enabled = true
				l.distance_fade_begin = 26.0
				body.add_child(l)
		add_child(body)
		cars.append({"node": body, "at": loop.get_baked_length() * (0.18 + i / 3.0), "speed": LANE_SPEED, "wait": 0.0})
		_place(cars[i])


func _place(c: Dictionary) -> void:
	var len: float = loop.get_baked_length()
	c["at"] = fposmod(c["at"], len)
	var a: Vector3 = loop.sample_baked(c["at"])
	var b: Vector3 = loop.sample_baked(fposmod(float(c["at"]) + 1.2, len))
	var n: Node3D = c["node"]
	n.position = a
	if a.distance_to(b) > 0.01:
		n.rotation.y = atan2(b.x - a.x, b.z - a.z)


## Is anybody in the road in front of this car?
func _blocked(c: Dictionary) -> bool:
	var things: Array[Vector3] = [game.player.global_position]
	if game.builder.props.has("my_car"):
		things.append((game.builder.props["my_car"] as Node3D).global_position)
	for o: Dictionary in cars:
		if o != c:
			things.append((o["node"] as Node3D).position)
	for ahead: float in [3.0, 5.0, 7.0, 9.0]:
		var at: Vector3 = loop.sample_baked(fposmod(float(c["at"]) + ahead, loop.get_baked_length()))
		for t: Vector3 in things:
			if Vector2(at.x - t.x, at.z - t.z).length() < 1.9:
				return true
	return false


func _physics_process(dt: float) -> void:
	for c: Dictionary in cars:
		var stop: bool = _blocked(c)
		c["speed"] = move_toward(c["speed"], 0.0 if stop else LANE_SPEED, dt * (9.0 if stop else 2.4))
		c["wait"] = float(c["wait"]) + dt if stop and float(c["speed"]) < 0.1 else 0.0
		if float(c["wait"]) > 5.0:
			c["wait"] = -8.0
			var d: float = (c["node"] as Node3D).position.distance_to(game.player.global_position)
			if d < 14.0:
				game.hud.say("", ["(A driver leans out. \"In your own time.\")", "(A horn, twice. The second one's an apology.)", "(\"I've got a *wife*!\" somebody shouts. It isn't clear how that bears on it.)"][randi() % 3])
		if float(c["speed"]) > 0.0:
			c["at"] = float(c["at"]) + float(c["speed"]) * dt
			_place(c)


# --- people with somewhere to be

func _process(_dt: float) -> void:
	for who: String in steps:
		var p: Person = game.builder.people[who]
		if not p.visible or p.motion == null:
			continue
		var m: Motion = p.motion
		if p.global_position.distance_to(game.player.global_position) < 1.8 or game.talk_ui.npc == who:
			m.path = Vector3.INF
			continue
		if m.path == Vector3.INF and m.walk < 0.6:
			var way: Array = info["routes"][who]
			var i: int = steps[who]
			var to: Vector3 = Vector3(way[i][0], p.position.y, way[i][1])
			if p.position.distance_to(to) < 0.3:
				i = (i + 1) % way.size()
				steps[who] = i
				to = Vector3(way[i][0], p.position.y, way[i][1])
			m.away = true
			m.turn_to = NAN
			m.path = to
