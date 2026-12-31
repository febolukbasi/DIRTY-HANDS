class_name Dressing
extends RefCounted
## Fills a place with the things that belong there and mean nothing: switches, stains, curtains, pencils, drains, pigeons.
## It never touches a real object, and nothing it adds can be picked up, so it can't pass for a clue.
## The same place always gets the same things. What goes where is in data/dressing.json.

const T: float = 0.22
const TOPS: Array[String] = ["desk", "tea_table", "counter", "bell_counter", "side_table", "workbench", "jury_table", "banquet_table", "bed_table", "slab_table"]
## Things that are walked on or stood against, not around.
const FLAT: Array[String] = ["puddle", "rug_big", "curtain"]
const DECALS: Array[String] = ["damp", "ring", "crack", "scuff", "drip", "worn", "grime", "dustline"]

static var _table: Dictionary = {}
static var _meshes: Dictionary = {}
static var _marks: Dictionary = {}

var b: Builder
var r: RandomNumberGenerator = RandomNumberGenerator.new()
var taken: Array[AABB] = []
var kit: Dictionary
var much: float = 1.0
var placed: int = 0
## Every box this has put down, for the tests.
var mine: Array[AABB] = []


static func table() -> Dictionary:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string("res://data/dressing.json"))
	return _table


static func files(scene: String) -> Array[String]:
	var names: Array = []
	var k: Dictionary = table()["sets"].get(table()["scenes"].get(scene, "none"), {})
	for g: String in ["big", "wall", "low", "floor", "top", "curtain", "sill"]:
		names.append_array(k.get(g, []))
	if not k.is_empty():
		names.append_array(["d_switch", "d_radiator", "d_doormat", "d_rose", "d_beam", "d_cable"])
	for s: Dictionary in (table()["outdoors"].get(scene, {}) as Dictionary).get("scatter", []):
		names.append_array(s["m"])
	if table()["outdoors"].has(scene):
		names.append_array(["d_drainpipe", "d_posters", "d_milk", "d_sacks", "d_bicycle", "d_windowbox", "d_awning", "d_gaslamp", "d_ladder", "d_boards", "d_cart", "d_steps", "d_wires", "d_planter", "d_shopfront", "d_washing"])
	var out: Array[String] = []
	for n: String in names:
		var f: String = "res://assets/models/%s.glb" % n
		if not out.has(f):
			out.append(f)
	return out


func dress(builder: Builder, d: Dictionary, scene: String) -> void:
	b = builder
	r.seed = hash("dressing " + scene)
	much = [0.6, 0.85, 1.0, 1.15][int(Settings.g("preset"))]
	for c: Node in b.root.get_children():
		if c is Prop and (str((c as Prop).data.get("m", "")).begins_with("house_") or (c as Prop).data.get("m", "") in FLAT):
			continue
		if c is Prop or c is Person:
			var box: AABB = _bounds(c as Node3D)
			if c is Person:
				var at: Vector3 = (c as Node3D).position
				box = AABB(at - Vector3(0.4, 0, 0.4), Vector3(0.8, 1.9, 0.8))
			if box.size.y < 0.05:
				box.size.y += 0.03  # a sheet of paper is thinner than the margin
			if c is Prop and ((c as Prop).data.has("x") or str((c as Prop).data.get("m", "")).begins_with("door") or c.name == "my_car"):
				# Room to stand in front of anything that can be used.
				var before: Vector3 = (c as Node3D).position + (c as Node3D).basis.z.normalized() * 0.7
				taken.append(AABB(before - Vector3(0.45, 0, 0.45) + Vector3.UP * 0.05, Vector3(0.9, 1.8, 0.9)))
			if box.size != Vector3.ZERO:
				taken.append(box)
	_roads(d.get("city", {}))
	for k: String in ["spawn"]:
		_keep(d.get(k, {}))
	for k: String in d.get("spawns", {}):
		_keep(d["spawns"][k])
	if table()["outdoors"].has(scene):
		_outdoors(table()["outdoors"][scene], d)
		return
	kit = table()["sets"].get(table()["scenes"].get(scene, "none"), {})
	if kit.is_empty():
		return
	for room: Dictionary in d.get("rooms", []):
		_room(room, d)
	_surfaces()


## Nothing stands where people drive or walk. Flat things may lie there.
func _roads(c: Dictionary) -> void:
	var lines: Array = []
	if c.has("loop"):
		lines.append([c["loop"], 2.4])
	for who: String in c.get("routes", {}):
		lines.append([c["routes"][who], 0.4])
	for l: Array in lines:
		var p: Array = l[0]
		for i: int in p.size():
			var a: Vector2 = Vector2(p[i][0], p[i][1])
			var z: Vector2 = Vector2(p[(i + 1) % p.size()][0], p[(i + 1) % p.size()][1])
			for k: int in int(a.distance_to(z)) + 1:
				var at: Vector2 = a.move_toward(z, k)
				taken.append(AABB(Vector3(at.x - l[1], 0.12, at.y - l[1]), Vector3(l[1] * 2, 1.9, l[1] * 2)))


func _keep(s: Dictionary) -> void:
	if s.has("at"):
		taken.append(AABB(Vector3(s["at"][0] - 0.6, 0.02, s["at"][2] - 0.6), Vector3(1.2, 2.0, 1.2)))


static func _bounds(n: Node3D) -> AABB:
	var out: AABB = AABB()
	var first: bool = true
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = n.transform * (Builder._rel(mi, n) * mi.get_aabb())
		out = a if first else out.merge(a)
		first = false
	return out


# --- putting things down

static func meshes(n: String) -> Array:
	if not _meshes.has(n):
		var out: Array = []
		var f: String = "res://assets/models/%s.glb" % n
		if ResourceLoader.exists(f):
			var s: Node3D = (load(f) as PackedScene).instantiate() as Node3D
			Mats.dress(s)
			for m: Node in s.find_children("*", "MeshInstance3D", true, false):
				var mi: MeshInstance3D = m as MeshInstance3D
				var mesh: Mesh = mi.mesh.duplicate() as Mesh
				for i: int in mesh.get_surface_count():
					if mi.get_surface_override_material(i) != null:
						mesh.surface_set_material(i, mi.get_surface_override_material(i))
				out.append([mesh, Builder._rel(mi, s)])
			s.free()
		else:
			push_error("Missing dressing %s" % n)
		_meshes[n] = out
	return _meshes[n]


static func box_of(n: String) -> AABB:
	var out: AABB = AABB()
	var first: bool = true
	for m: Array in meshes(n):
		var a: AABB = (m[1] as Transform3D) * (m[0] as Mesh).get_aabb()
		out = a if first else out.merge(a)
		first = false
	return out


func is_free(box: AABB) -> bool:
	for t: AABB in taken:
		if t.intersects(box):
			return false
	return true


## Puts it there if nothing else is. `gap` keeps a margin.
func put(n: String, x: Transform3D, gap: float = 0.04, solid: bool = false, force: bool = false) -> bool:
	var box: AABB = x * box_of(n)
	# The margin is sideways only, or nothing could ever stand on a table.
	var room: AABB = AABB(box.position - Vector3(gap, -0.001, gap), box.size + Vector3(gap, 0, gap) * 2.0)
	if not force and not is_free(room):
		return false
	taken.append(box)
	if not force:
		mine.append(box)
	placed += 1
	var big: float = box.get_longest_axis_size()
	for m: Array in meshes(n):
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = m[0]
		mi.transform = x * (m[1] as Transform3D)
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if big > 0.4 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 9.0 if big < 0.25 else (18.0 if big < 0.7 else (40.0 if big < 3.0 else 80.0))
		mi.set_meta("dressing", n)
		b.root.add_child(mi)
	if solid and box.size.y > 0.22 and minf(box.size.x, box.size.z) > 0.12:
		var sb: StaticBody3D = StaticBody3D.new()
		var cs: CollisionShape3D = CollisionShape3D.new()
		var sh: BoxShape3D = BoxShape3D.new()
		sh.size = box.size
		cs.shape = sh
		sb.add_child(cs)
		sb.position = box.get_center()
		b.root.add_child(sb)
	return true


static func _mark(kind: String) -> StandardMaterial3D:
	if not _marks.has(kind):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/decals/%s.webp" % kind)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.9
		m.metallic_specular = 0.15
		_marks[kind] = m
	return _marks[kind]


## A stain lying just off a surface. Local z points out of the wall, or up from the floor.
func mark(kind: String, x: Transform3D, w: float, h: float) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(w, h)
	mi.mesh = q
	mi.material_override = _mark(kind)
	mi.transform = x
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visibility_range_end = 20.0
	b.root.add_child(mi)


func pick(from: Array) -> String:
	return "" if from.is_empty() else str(from[r.randi() % from.size()])


# --- a room

func _room(room: Dictionary, d: Dictionary) -> void:
	var c: Vector3 = Vector3(room["at"][0], room.get("y", 0.0), room["at"][1])
	var w: float = room["size"][0]
	var dep: float = room["size"][1]
	var h: float = room["h"]
	var skip: Array = room.get("skip", [])
	var wear: float = float(kit.get("wear", 1.0)) * much
	var walls: Array = []
	for s: Array in [["n", Vector3(0, 0, -dep / 2), Vector3.RIGHT, w, 0.0], ["s", Vector3(0, 0, dep / 2), Vector3.RIGHT, w, 180.0], ["w", Vector3(-w / 2, 0, 0), Vector3.BACK, dep, 90.0], ["e", Vector3(w / 2, 0, 0), Vector3.BACK, dep, -90.0]]:
		if skip.has(s[0]):
			continue
		var opens: Array = (room.get("open", []) as Array).filter(func(o: Dictionary) -> bool: return o["side"] == s[0])
		walls.append({"o": c + s[1], "axis": s[2], "len": s[3], "turn": Basis(Vector3.UP, deg_to_rad(s[4])), "opens": opens, "h": h, "dado": room.has("dado")})
	# Doors need room to open before anything else is put down.
	for wl: Dictionary in walls:
		for o: Dictionary in wl["opens"]:
			if float(o["y"]) < 0.1:
				var at: Vector3 = _on(wl, o["x"], 0.02, 0.5)
				taken.append(AABB(at - Vector3(0.75, 0, 0.75), Vector3(1.5, 2.1, 1.5)))
	for wl: Dictionary in walls:
		_openings(wl)
	_big(walls, w * dep)
	for wl: Dictionary in walls:
		_wall(wl, wear)
	_floor(walls, c, w, dep, wear)
	if room.get("ceil", "") != "":
		_ceiling(c, w, dep, h, d, wear)


## A point on a wall: along it, up it, and out from it.
func _on(wl: Dictionary, x: float, y: float, out: float) -> Vector3:
	return (wl["o"] as Vector3) + (wl["axis"] as Vector3) * x + Vector3.UP * y + (wl["turn"] as Basis) * Vector3(0, 0, out)


func _hang(wl: Dictionary, n: String, x: float, y: float, out: float = 0.004, gap: float = 0.05) -> bool:
	if n == "":
		return false
	var bx: AABB = box_of(n)
	var half: float = bx.size.x / 2.0
	if absf(x) + half > float(wl["len"]) / 2.0 - 0.06 or y + bx.end.y > float(wl["h"]) - 0.12:
		return false
	for o: Dictionary in wl["opens"]:
		if absf(x - float(o["x"])) < half + float(o["w"]) / 2.0 + 0.12 and y + bx.end.y > float(o["y"]) - 0.12 and y < float(o["y"]) + float(o["h"]) + 0.1:
			return false
	if wl["dado"] and y < 0.95:
		out += 0.034
	return put(n, Transform3D(wl["turn"], _on(wl, x, y, out)), gap)


func _openings(wl: Dictionary) -> void:
	for o: Dictionary in wl["opens"]:
		var x: float = o["x"]
		var y: float = o["y"]
		var ow: float = o["w"]
		var fill: String = o.get("fill", "")
		if fill == "window_tall":
			var n: String = pick(kit.get("curtain", []))
			match n:
				"d_blind": put(n, Transform3D(wl["turn"], _on(wl, x, y + float(o["h"]) - 0.02, 0.0)), 0.0)
				"d_nets": put(n, Transform3D(wl["turn"], _on(wl, x, y + 0.92, 0.0)), 0.0)
				"": pass
				_: put(n, Transform3D(wl["turn"], _on(wl, x, y + float(o["h"]) + 0.08, 0.0)), 0.0)
		if fill.begins_with("window"):
			if r.randf() < 0.55:
				var n: String = pick(kit.get("sill", []))
				if n != "":
					put(n, Transform3D(wl["turn"], _on(wl, x, y + 0.012, 0.03)), 0.0)
			if y > 0.7 and str(kit.get("curtain", [""])).contains("d_") and r.randf() < 0.75:
				put("d_radiator", Transform3D(wl["turn"], _on(wl, x, 0.0, 0.04)), 0.03)
			mark("drip", Transform3D(wl["turn"], _on(wl, x, y - 0.42, 0.006 if not wl["dado"] or y > 1.3 else 0.026)), ow * 0.95, 0.6)
		elif fill.begins_with("door") and y < 0.1:
			for side: float in ([-1.0, 1.0] if r.randf() < 0.5 else [1.0, -1.0]):
				if _hang(wl, "d_switch", x + side * (ow / 2.0 + 0.24), 1.3):
					mark("grime", Transform3D(wl["turn"], _on(wl, x + side * (ow / 2.0 + 0.24), 1.28, 0.005)), 0.34, 0.42)
					break
			put("d_doormat", Transform3D(wl["turn"], _on(wl, x, 0.003, 0.42)), 0.0, false, true)
			mark("worn", Transform3D((wl["turn"] as Basis) * Basis(Vector3.RIGHT, -PI / 2), _on(wl, x, 0.004, 1.0)), 1.5, 2.0)


func _wall(wl: Dictionary, wear: float) -> void:
	var ln: float = wl["len"]
	var tries: int = int(ln * 3.0 * much)
	var used: Dictionary = {}
	for i: int in tries:
		var n: String = pick(kit.get("wall", []))
		# One calendar's a home. Two's a clue.
		if n == "" or used.has(n) and not n in ["d_sconce", "d_print_a", "d_print_b", "d_notices"] or n in ["d_calendar", "d_barometer", "d_thermometer"] and _have(n):
			continue
		var y: float = {"d_pipes": 0.0, "d_shelf": 1.5, "d_hooks": 1.42, "d_extinguisher": 0.55, "d_firebucket": 1.05, "d_sconce": 1.75, "d_plates": 1.6, "d_barometer": 1.3, "d_thermometer": 1.45}.get(n, 1.38 + r.randf() * 0.14)
		if _hang(wl, n, r.randf_range(-ln / 2, ln / 2), y, 0.004, 0.12):
			used[n] = true
	for i: int in int(ln / 2.6):
		var n: String = pick(kit.get("low", []))
		var y: float = {"d_meter": 0.9, "d_vent": 0.2 if r.randf() < 0.5 else float(wl["h"]) - 0.42}.get(n, 0.24)
		_hang(wl, n, r.randf_range(-ln / 2, ln / 2), y)
	# Damp comes down, dirt comes up.
	for i: int in int(ln * 0.55 * wear):
		var k: String = ["damp", "crack", "drip", "damp"][r.randi() % 4]
		var s: float = r.randf_range(0.6, 1.3)
		var x: float = r.randf_range(-ln / 2 + s * 0.6, ln / 2 - s * 0.6)
		var y: float = float(wl["h"]) - 0.1 - s * 0.5
		if _clear_wall(wl, x, y, s, s) and _behind(wl, x, y, s, s):
			mark(k, Transform3D(wl["turn"], _on(wl, x, y, 0.004 + i * 0.0006)), s, s)
	var k: float = -ln / 2 + 0.7
	while k < ln / 2 - 0.5:
		if _clear_wall(wl, k, 0.4, 1.3, 0.6):
			mark("scuff" if r.randf() < 0.55 else "dustline", Transform3D(wl["turn"], _on(wl, k, 0.45, 0.032 if wl["dado"] else 0.006)), 1.3, 0.62)
		k += r.randf_range(1.35, 2.3) / maxf(0.4, wear)


## The furniture along the walls. Only where there's still a clear way past it.
func _big(walls: Array, area: float) -> void:
	var from: Array = kit.get("big", [])
	if from.is_empty() or walls.is_empty() or area < 22.0:
		return
	var left: int = int(area / 11.0)
	var used: Dictionary = {}
	for i: int in 40:
		if left <= 0:
			return
		var n: String = pick(from)
		if int(used.get(n, 0)) >= (3 if n == "d_sidechair" else 1):
			continue
		var wl: Dictionary = walls[r.randi() % walls.size()]
		var bx: AABB = box_of(n)
		var lim: float = float(wl["len"]) / 2 - bx.size.x / 2 - 0.15
		var x: float = r.randf_range(-lim, lim)
		var ok: bool = true
		for o: Dictionary in wl["opens"]:
			# Low pieces may stand under a window, tall ones may not. Nothing stands by a door.
			if absf(x - float(o["x"])) < (bx.size.x + float(o["w"])) / 2.0 + 0.2 and bx.end.y > float(o["y"]) - 0.05:
				ok = false
		var x3: Transform3D = Transform3D(wl["turn"], _on(wl, x, 0.002, 0.04))
		var room: AABB = x3 * AABB(bx.position + Vector3(0, 0, 0), bx.size + Vector3(0, 0, 0.75))
		if ok and is_free(room) and put(n, x3, 0.1, true):
			used[n] = int(used.get(n, 0)) + 1
			left -= 1


func _have(n: String) -> bool:
	return b.root.get_children().any(func(c: Node) -> bool: return c.get_meta("dressing", "") == n)


func _clear_wall(wl: Dictionary, x: float, y: float, w: float, h: float) -> bool:
	for o: Dictionary in wl["opens"]:
		if absf(x - float(o["x"])) < (w + float(o["w"])) / 2.0 + 0.06 and y + h / 2 > float(o["y"]) - 0.1 and y - h / 2 < float(o["y"]) + float(o["h"]) + 0.1:
			return false
	return true


## No stain may lie across something hung on the wall.
func _behind(wl: Dictionary, x: float, y: float, w: float, h: float) -> bool:
	var at: Vector3 = _on(wl, x, y, 0.02)
	var half: Vector3 = (wl["axis"] as Vector3).abs() * w / 2 + Vector3.UP * h / 2 + Vector3.ONE * 0.02
	return is_free(AABB(at - half, half * 2.0))


func _floor(walls: Array, c: Vector3, w: float, dep: float, wear: float) -> void:
	if walls.is_empty():
		return
	var used: Dictionary = {}
	for i: int in int((w + dep) * 1.3 * much):
		var n: String = pick(kit.get("floor", []))
		if n == "" or used.has(n) and n != "d_boxes":
			continue
		var wl: Dictionary = walls[r.randi() % walls.size()]
		var bx: AABB = box_of(n)
		var lim: float = float(wl["len"]) / 2 - bx.size.x / 2 - 0.12
		# Corners first: that's where things end up.
		var x: float = (lim - r.randf() * 0.5) * (1.0 if r.randf() < 0.5 else -1.0) if r.randf() < 0.6 else r.randf_range(-lim, lim)
		var out: float = -bx.position.z + 0.05 if n in ["d_broom", "d_boards", "d_mopbucket"] else bx.size.z / 2 + 0.07
		var ok: bool = true
		for o: Dictionary in wl["opens"]:
			if float(o["y"]) < 0.1 and absf(x - float(o["x"])) < 0.8 + bx.size.x / 2:
				ok = false
		if ok and put(n, Transform3D((wl["turn"] as Basis) * Basis(Vector3.UP, r.randf_range(-0.12, 0.12)), _on(wl, x, 0.002, out)), 0.05, true):
			used[n] = true
	for i: int in int(w * dep * 0.05 * wear) + 1:
		var s: float = r.randf_range(0.9, 2.0)
		mark(["worn", "grime", "worn", "ring"][r.randi() % 4], Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2), c + Vector3(r.randf_range(-w / 2 + s * 0.7, w / 2 - s * 0.7), 0.0025 + i * 0.0004, r.randf_range(-dep / 2 + s * 0.7, dep / 2 - s * 0.7))), s, s * r.randf_range(0.6, 1.0))


func _ceiling(c: Vector3, w: float, dep: float, h: float, d: Dictionary, wear: float) -> void:
	for p: Dictionary in d.get("props", []):
		if str(p["m"]).begins_with("lamp_ceiling") and absf(p["at"][0] - c.x) < w / 2 and absf(p["at"][2] - c.z) < dep / 2:
			put("d_rose", Transform3D(Basis.IDENTITY, Vector3(p["at"][0], c.y + h, p["at"][2])), 0.0, false, true)
	for i: int in int(w * dep * 0.05 * wear) + 1:
		var s: float = r.randf_range(0.6, 1.5)
		mark(["ring", "crack", "damp"][r.randi() % 3], Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2), c + Vector3(r.randf_range(-w / 2 + s * 0.7, w / 2 - s * 0.7), h - 0.003 - i * 0.0005, r.randf_range(-dep / 2 + s * 0.7, dep / 2 - s * 0.7))), s, s)
	if int(Settings.g("preset")) >= 1 and DisplayServer.get_name() != "headless":
		_motes(c, w, dep, h)


## Dust, where the light finds it.
func _motes(c: Vector3, w: float, dep: float, h: float) -> void:
	var p: GPUParticles3D = GPUParticles3D.new()
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(w / 2 - 0.3, h / 2 - 0.3, dep / 2 - 0.3)
	pm.gravity = Vector3(0, -0.004, 0)
	pm.initial_velocity_min = 0.01
	pm.initial_velocity_max = 0.05
	pm.spread = 180.0
	p.process_material = pm
	p.amount = clampi(int(w * dep * h * 0.7), 40, 160)
	p.lifetime = 14.0
	p.preprocess = 14.0
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(0.0045, 0.0045)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.95, 0.85, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	p.draw_pass_1 = q
	p.position = c + Vector3(0, h / 2, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.root.add_child(p)


# --- tables and desks

func _surfaces() -> void:
	for n: Node in b.root.get_children():
		if not n is Prop or not (n as Prop).data.get("m", "") in TOPS or (n as Prop).data.has("when"):
			continue
		var p: Prop = n as Prop
		var box: AABB = AABB()
		var first: bool = true
		for m: Node in p.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = Builder._rel(m as MeshInstance3D, p) * (m as MeshInstance3D).get_aabb()
			box = a if first else box.merge(a)
			first = false
		var top: float = p.position.y + box.end.y + 0.002
		if p.data["m"] == "bell_counter" or top > 1.3:
			continue
		var used: Dictionary = {}
		for i: int in int(clampf(box.size.x * box.size.z * 14.0, 3.0, 12.0) * much):
			var k: String = pick(kit.get("top", []))
			if k == "" or used.has(k):
				continue
			var kb: AABB = box_of(k)
			var hx: float = box.size.x / 2 - maxf(kb.size.x, kb.size.z) / 2 - 0.05
			var hz: float = box.size.z / 2 - maxf(kb.size.x, kb.size.z) / 2 - 0.04
			if hx <= 0.0 or hz <= 0.0:
				continue
			# Along the back edge, mostly. People keep the middle clear.
			var at: Vector3 = box.get_center() + Vector3(r.randf_range(-hx, hx), 0, -hz * r.randf_range(0.5, 1.0) if r.randf() < 0.6 else r.randf_range(-hz, hz))
			at.y = 0.0
			var world: Vector3 = p.transform * at
			world.y = top
			var x: Transform3D = Transform3D(Basis(Vector3.UP, p.rotation.y + r.randf_range(-0.4, 0.4)), world)
			if put(k, x, 0.025):
				used[k] = true


# --- out of doors

func _outdoors(o: Dictionary, d: Dictionary) -> void:
	for at: Array in o.get("wires", []):
		put("d_wires", Transform3D(Basis(Vector3.UP, PI / 2 + r.randf_range(-0.2, 0.2)), Vector3(at[0], at[1], at[2])), 0.0, false, true)
	for n: Node in b.root.get_children():
		if n is Prop and str((n as Prop).data.get("m", "")).begins_with("house_"):
			_house(n as Prop)
	for s: Dictionary in o.get("scatter", []):
		var bx: Array = s["box"]
		var turn: Variant = s.get("rot", 0)
		for i: int in int(ceilf(float(s["n"]) * much)):
			for go: int in 5:
				var yaw: float = r.randf() * TAU if turn is String else deg_to_rad(float(turn)) + r.randf_range(-0.05, 0.05)
				var at: Vector3 = Vector3(r.randf_range(bx[0], bx[2]), float(s["y"]), r.randf_range(bx[1], bx[3]))
				if put(pick(s["m"]), Transform3D(Basis(Vector3.UP, yaw), at), 0.1, true):
					break


func _house(p: Prop) -> void:
	var half: float = {"house_a": 4.0, "house_b": 5.0, "house_c": 3.5, "house_d": 6.0}[p.data["m"]]
	var shop: float = {"house_a": 1.6, "house_c": -0.9}.get(p.data["m"], 99.0)
	var at: Callable = func(x: float, y: float, out: float, turn: float = 0.0) -> Transform3D:
		return p.transform * Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, out))
	put("d_drainpipe", at.call(half - 0.12, 0.0, 0.0), 0.0)
	if shop < 50.0:
		put("d_shopfront", at.call(shop, 0.6, 0.0), 0.0, false, true)
	if shop < 50.0 and r.randf() < 0.7:
		put("d_awning", at.call(shop, 3.12, 0.1), 0.0)
	var floors: int = {"house_a": 3, "house_b": 2, "house_c": 4, "house_d": 4}[p.data["m"]]
	var n: int = maxi(2, int(half * 2.0 / 2.1))
	var step: float = half * 2.0 / n
	for f: int in mini(floors, 2):
		for i: int in n:
			if r.randf() < 0.22:
				put("d_windowbox", at.call(-half + step * (i + 0.5), 3.6 + f * 2.9 + 0.55 - 0.1, 0.1), 0.0)
	if r.randf() < 0.35:
		put("d_washing", at.call(0.0, 6.4, 0.9), 0.0)
	var want: Array = ["d_posters", "d_sacks", "d_bicycle", "d_milk", "d_planter", "d_ladder", "d_boards", "d_cart", "d_gaslamp", "d_steps"]
	for i: int in int(7 * much):
		var k: String = pick(want)
		want.erase(k)
		var kb: AABB = box_of(k)
		var x: float = r.randf_range(-half + kb.size.x / 2 + 0.2, half - kb.size.x / 2 - 0.4)
		if absf(x - shop) < 2.0 + kb.size.x / 2 and k != "d_milk":
			continue
		var y: float = {"d_posters": 0.75, "d_gaslamp": 2.3}.get(k, 0.062)
		var out: float = 0.012 if k == "d_posters" else (0.0 if k == "d_gaslamp" else kb.size.z / 2 + 0.12)
		if k in ["d_ladder", "d_boards"]:
			out = -kb.position.z + 0.04
		put(k, at.call(x, y, out), 0.12, true)
	mark("drip", at.call(r.randf_range(-half + 1.0, half - 1.0), 2.9, 0.012), 1.4, 1.6)
	mark("dustline", at.call(0.0, 0.5, 0.013), half * 1.9, 0.9)
