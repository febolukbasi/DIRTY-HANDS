class_name District
extends RefCounted
## The streets between the station and a case. Laid out again for every case: a ring road, streets cut across it,
## and a quarter of the city for every crossing, chosen so that neighbours could plausibly be neighbours.
## (The quarters are settled by wave function collapse: always the least certain crossing first, then its neighbours.)

const TILE: float = 26.0
const N: Vector2i = Vector2i(0, -1)
const E: Vector2i = Vector2i(1, 0)
const S: Vector2i = Vector2i(0, 1)
const W: Vector2i = Vector2i(-1, 0)
const SIDES: Array[Vector2i] = [N, E, S, W]

## What stands on a short plot, what stands on a long one, and who it will live next to.
const QUARTERS: Dictionary = {
	"terrace": {"short": ["front_row7", "front_brick7"], "long": ["front_terrace12", "house_d"], "next": ["terrace", "shops", "docks", "park", "civic"]},
	"shops": {"short": ["front_shop7", "house_c", "front_shop7"], "long": ["front_shops12"], "next": ["shops", "civic", "terrace", "park"]},
	"docks": {"short": ["front_store7"], "long": ["front_store12"], "next": ["docks", "quay", "terrace"]},
	"quay": {"short": ["front_store7"], "long": ["front_store12"], "next": ["quay", "docks", "park"]},
	"park": {"short": ["front_park7", "front_row7"], "long": ["front_park12"], "next": ["terrace", "shops", "civic", "quay"]},
	"civic": {"short": ["front_brick7", "house_c"], "long": ["front_chapel12", "house_d"], "next": ["shops", "terrace", "park"]},
}

var size: Vector2i
var ways: Dictionary = {}
var quarter: Dictionary = {}
var from: Vector2i
var goal: Vector2i
var r: RandomNumberGenerator = RandomNumberGenerator.new()


static func plan(id: String) -> District:
	var d: District = District.new()
	d.r.seed = hash("streets " + id)
	d._streets()
	d._quarters()
	return d


func _streets() -> void:
	size = Vector2i(r.randi_range(4, 5), r.randi_range(3, 4))
	for x: int in size.x:
		for y: int in size.y:
			ways[Vector2i(x, y)] = []
	for x: int in size.x - 1:
		_join(Vector2i(x, 0), E)
		_join(Vector2i(x, size.y - 1), E)
	for y: int in size.y - 1:
		_join(Vector2i(0, y), S)
		_join(Vector2i(size.x - 1, y), S)
	# Cut across: every inside crossing gets at least two ways out of it.
	for x: int in range(1, size.x - 1):
		for y: int in range(1, size.y - 1):
			var at: Vector2i = Vector2i(x, y)
			var pick: Array[Vector2i] = SIDES.duplicate()
			for i: int in range(3, 0, -1):
				var j: int = r.randi_range(0, i)
				var t: Vector2i = pick[i]
				pick[i] = pick[j]
				pick[j] = t
			for i: int in 2:
				_join(at, pick[i])
	var corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(size.x - 1, 0), Vector2i(size.x - 1, size.y - 1), Vector2i(0, size.y - 1)]
	var c: int = r.randi_range(0, 3)
	from = corners[c]
	goal = corners[(c + 2) % 4]
	if r.randf() < 0.6:
		goal += Vector2i(1 if goal.x == 0 else -1, 0)


func _join(a: Vector2i, side: Vector2i) -> void:
	var b: Vector2i = a + side
	if not ways.has(b) or (ways[a] as Array).has(side):
		return
	(ways[a] as Array).append(side)
	(ways[b] as Array).append(-side)


func _quarters() -> void:
	for attempt: int in 40:
		var could: Dictionary = {}
		for t: Vector2i in ways:
			could[t] = QUARTERS.keys()
			if t.x > 0 and t.x < size.x - 1 and t.y > 0 and t.y < size.y - 1:
				(could[t] as Array).erase("quay")
		if _collapse(could):
			for t: Vector2i in could:
				quarter[t] = could[t][0]
			return
	for t: Vector2i in ways:
		quarter[t] = "terrace"


func _collapse(could: Dictionary) -> bool:
	while true:
		var least: Vector2i = Vector2i(-1, -1)
		for t: Vector2i in could:
			var n: int = (could[t] as Array).size()
			if n > 1 and (least.x < 0 or n < (could[least] as Array).size()):
				least = t
		if least.x < 0:
			return true
		could[least] = [could[least][r.randi_range(0, (could[least] as Array).size() - 1)]]
		var wave: Array[Vector2i] = [least]
		while not wave.is_empty():
			var t: Vector2i = wave.pop_back()
			for s: Vector2i in SIDES:
				var u: Vector2i = t + s
				if not could.has(u):
					continue
				var left: Array = (could[u] as Array).filter(func(k: String) -> bool:
					return (could[t] as Array).any(func(q: String) -> bool: return (QUARTERS[q]["next"] as Array).has(k)))
				if left.is_empty():
					return false
				if left.size() < (could[u] as Array).size():
					could[u] = left
					wave.append(u)
	return true


# --- finding the way

func centre(t: Vector2i) -> Vector3:
	return Vector3(t.x * TILE, 0, t.y * TILE)


func tile_at(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / TILE), roundi(p.z / TILE))


## The crossings from here to there, both ends included.
func route(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var back: Dictionary = {a: a}
	var line: Array[Vector2i] = [a]
	while not line.is_empty():
		var t: Vector2i = line.pop_front()
		if t == b:
			break
		for s: Vector2i in ways.get(t, []):
			if not back.has(t + s):
				back[t + s] = t
				line.append(t + s)
	var out: Array[Vector2i] = []
	if not back.has(b):
		return out
	var at: Vector2i = b
	while at != a:
		out.push_front(at)
		at = back[at]
	out.push_front(a)
	return out


static func turn(heading: Vector2i, next: Vector2i) -> String:
	if next == heading:
		return "on"
	if next == -heading:
		return "back"
	return "left" if next == Vector2i(heading.y, -heading.x) else "right"


# --- building it

func scene(place: String) -> Dictionary:
	var props: Array = []
	var blocks: Array = []
	var lights: Array = []
	for t: Vector2i in ways:
		_crossing(t, props, blocks, lights)
	var first: Vector2i = route(from, goal)[1] - from
	var lane: Vector2i = Vector2i(first.y, -first.x)
	var at: Vector3 = centre(from) + Vector3(lane.x, 0, lane.y) * 1.8
	props.append({"m": "car", "at": [at.x, 0.0, at.z], "rot": rad_to_deg(atan2(first.x, first.y)), "id": "my_car",
		"x": {"name": "A Halcyon Six", "fixed": true, "use": {"label": "Get in", "drive": true}}})
	var g: Vector3 = centre(goal)
	lights.append({"type": "omni", "at": [g.x, 4.2, g.z], "color": "#ffd9a0", "energy": 22.0, "range": 15.0, "shadow": false})
	var mid: Vector3 = Vector3((size.x - 1) * TILE * 0.5, 0, (size.y - 1) * TILE * 0.5)
	var x1: float = (size.x - 1) * TILE + 1.8
	var z1: float = (size.y - 1) * TILE + 1.8
	return {
		"name": "On the way to " + place, "floor_sound": "wet", "music": "night", "ambience": ["rain_street"],
		"env": {"sky": "#1b2932", "ambient": "#4a606c", "ambient_energy": 0.8, "fog": 0.034, "fog_color": "#8aa0ac", "exposure": 1.2, "fog_length": 40.0},
		"rooms": [{"at": [mid.x, mid.z], "size": [size.x * TILE + 34.0, size.y * TILE + 34.0], "h": 9.0, "wall": "soot", "floor": "cobble", "wet_floor": true, "trim": false, "open": []}],
		"probes": [], "props": props, "people": [], "lights": lights, "blocks": blocks,
		"spawn": {"at": [at.x, 0, at.z], "yaw": 0.0},
		"rain": {"at": [mid.x, 9.0, mid.z], "size": [26.0, 20.0], "follow": true},
		"city": {"loop": [[-1.8, -1.8], [x1, -1.8], [x1, z1], [-1.8, z1]]},
	}


func _crossing(t: Vector2i, props: Array, blocks: Array, lights: Array) -> void:
	var c: Vector3 = centre(t)
	var q: Dictionary = QUARTERS[quarter[t]]
	for s: Vector2i in SIDES:
		var out: Vector3 = Vector3(s.x, 0, s.y)
		var along: Vector3 = Vector3(-s.y, 0, s.x)
		# The front looks back at the road.
		var rot: float = rad_to_deg(atan2(-out.x, -out.z))
		var open: bool = (ways[t] as Array).has(s)
		var edge: bool = not ways.has(t + s)
		if open:
			for k: float in [-1.0, 1.0]:
				_pave(blocks, c + out * 8.18 + along * k * 4.7, along * 2.7 + out * 9.65)
			continue
		_pave(blocks, c + out * 4.7, along * 12.1 + out * 2.7)
		var wet: bool = quarter[t] == "quay" and edge
		props.append(_front("front_quay12" if wet else _any(q["long"]), c + out * 6.0, rot))
		# Along this side, the fronts of whichever arms run past it.
		for k: float in [-1.0, 1.0]:
			if (ways[t] as Array).has(Vector2i(roundi(along.x * k), roundi(along.z * k))):
				props.append(_front("front_quay7" if wet else _any(q["short"]), c + out * 6.0 + along * k * 9.5, rot))
	# Where two open arms meet there's a corner, with a front on each street.
	for i: int in 4:
		var a: Vector2i = SIDES[i]
		var b: Vector2i = SIDES[(i + 1) % 4]
		if (ways[t] as Array).has(a) and (ways[t] as Array).has(b):
			var va: Vector3 = Vector3(a.x, 0, a.y)
			var vb: Vector3 = Vector3(b.x, 0, b.y)
			props.append(_front(_any(q["short"]), c + va * 6.0 + vb * 9.5, rad_to_deg(atan2(-va.x, -va.z))))
			props.append(_front(_any(q["short"]), c + vb * 6.0 + va * 9.5, rad_to_deg(atan2(-vb.x, -vb.z))))
	var post: Vector3 = c + Vector3(3.8, 0, 3.8) * Vector3(r.randi_range(0, 1) * 2 - 1, 0, r.randi_range(0, 1) * 2 - 1)
	props.append({"m": "street_lamp", "at": [post.x, 0.06, post.z]})
	lights.append({"type": "omni", "at": [post.x, 3.6, post.z], "color": "#ffb46b", "energy": 16.0, "range": 13.0, "shadow": false})
	props.append({"m": "puddle", "at": [c.x + r.randf_range(-2, 2), 0.004, c.z + r.randf_range(-2, 2)], "rot": r.randf_range(0, 180)})
	for s: Vector2i in SIDES:
		if (ways[t] as Array).has(s) or r.randf() < 0.35:
			continue
		var p: Vector3 = c + Vector3(s.x, 0, s.y) * 5.1 + Vector3(-s.y, 0, s.x) * r.randf_range(-2.6, 2.6)
		var m: String = _any(["bin", "crate", "phone_box", "news_stand", "bin"] if quarter[t] not in ["docks", "quay"] else ["crate", "crate", "bin"])
		props.append({"m": m, "at": [p.x, 0.12, p.z], "rot": rad_to_deg(atan2(-s.x, -s.y))})


func _front(m: String, at: Vector3, rot: float) -> Dictionary:
	return {"m": m, "at": [at.x, 0.0, at.z], "rot": rot}


func _pave(blocks: Array, at: Vector3, span: Vector3) -> void:
	blocks.append({"mat": "stone_wet", "at": [at.x, 0.0, at.z], "size": [absf(span.x), 0.12, absf(span.z)]})


func _any(a: Array) -> String:
	return a[r.randi_range(0, a.size() - 1)]
