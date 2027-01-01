class_name Builder
extends RefCounted
## Turns data/scenes/<id>.json into a place.

const T: float = 0.22

var root: Node3D
var props: Dictionary = {}
var people: Dictionary = {}
var env: Environment
var sun: DirectionalLight3D
var showers: Array[GPUParticles3D] = []
var flickers: Array[Light3D] = []
var casters: Array[Light3D] = []
var shade_t: float = 0.0
var eased: int = 0
var water: MeshInstance3D
var data: Dictionary
var dressing: Dressing


static func v3(a: Variant, d: Vector3 = Vector3.ZERO) -> Vector3:
	return Vector3(a[0], a[1], a[2]) if a is Array else d


func build(d: Dictionary, st: StateData) -> Node3D:
	data = d
	root = Node3D.new()
	root.name = "World"
	_environment(d.get("env", {}))
	for r: Dictionary in d.get("rooms", []):
		_room(r)
	for b: Dictionary in d.get("blocks", []):
		_solid(v3(b["at"]), v3(b["size"]), b["mat"], b.get("rot", 0.0), b.get("collide", true), b.get("wet", false))
	for r: Dictionary in d.get("ramps", []):
		_ramp(r)
	if d.has("rain"):
		_rain(d["rain"])
	for l: Dictionary in d.get("lights", []):
		_light(l)
	if d.has("water"):
		_water(d["water"])
	for p: Dictionary in d.get("props", []):
		add_prop(p, st)
	for p: Dictionary in d.get("people", []):
		if p.get("maybe", false) and not Rules.check(p.get("when"), st):
			continue
		var person: Person = Person.new()
		person.setup(p)
		root.add_child(person)
		person.position = v3(p["at"])
		person.rotation = Vector3(deg_to_rad(p.get("rx", 0.0)), deg_to_rad(p.get("yaw", 0.0)), 0.0)
		person.refresh(st)
		people[p["who"]] = person
	for pr: Dictionary in d.get("probes", _auto_probes(d)):
		var probe: ReflectionProbe = ReflectionProbe.new()
		probe.size = v3(pr["size"])
		probe.position = v3(pr["at"])
		probe.box_projection = true
		probe.interior = pr.get("interior", true)
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		probe.blend_distance = 0.6
		root.add_child(probe)
	return root


## Everything nobody will be asked about.
func dress(d: Dictionary, scene: String) -> void:
	dressing = Dressing.new()
	dressing.dress(self, d, scene)


func _auto_probes(d: Dictionary) -> Array:
	var out: Array = []
	for r: Dictionary in d.get("rooms", []):
		var h: float = r["h"]
		out.append({"at": [r["at"][0], r.get("y", 0.0) + h * 0.5, r["at"][1]], "size": [r["size"][0] + 0.3, h + 0.3, r["size"][1] + 0.3]})
	return out


func _environment(e: Dictionary) -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(e.get("sky", "#1a242b") as String)
	env.background_energy_multiplier = e.get("sky_energy", 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(e.get("ambient", "#33424c") as String)
	env.ambient_light_energy = e.get("ambient_energy", 0.3)
	var c: Color = env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy * 2.5
	Person.fill = Vector3(c.r * 1.15, c.g, c.b * 0.85)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = e.get("exposure", 1.0)
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 0.88
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = e.get("fog", 0.02)
	env.volumetric_fog_albedo = Color(e.get("fog_color", "#8fa3b0") as String)
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_length = e.get("fog_length", 24.0)
	env.volumetric_fog_ambient_inject = 0.15
	quality(int(Settings.g("preset")))
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	root.add_child(we)


## Low: probes and ambient only. Medium: +SSAO, fog. High: +SSIL, SSR, SDFGI at half res. Ultra: full.
func quality(p: int) -> void:
	env.volumetric_fog_enabled = p >= 1
	env.ssao_enabled = p >= 1
	env.ssao_radius = 0.7
	env.ssao_intensity = 2.2
	env.ssil_enabled = p >= 2
	env.ssil_intensity = 0.9
	env.ssr_enabled = p >= 2
	env.ssr_max_steps = 40 if p == 2 else 96
	env.sdfgi_enabled = p >= 2
	env.sdfgi_use_occlusion = true
	env.sdfgi_read_sky_light = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.1
	env.sdfgi_energy = 1.25
	env.sdfgi_bounce_feedback = 0.45


## What goes, one more at each step, when a card can't keep up even at the lowest 3D size. The cheapest to lose go first.
func ease(p: int, step: int) -> void:
	quality(p)
	eased = step
	shade_t = 0.0
	if step >= 1:
		env.ssil_enabled = false
	if step >= 2:
		env.ssr_max_steps = 24
	if step >= 3:
		env.ssr_enabled = false
	if step >= 4:
		env.volumetric_fog_enabled = false


func _solid(at: Vector3, size: Vector3, mat: String, rot: float = 0.0, collide: bool = true, wet: bool = false) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Mats.surface(mat, true, wet)
	mi.position = at
	mi.rotation.y = deg_to_rad(rot)
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	root.add_child(mi)
	if collide:
		var sb: StaticBody3D = StaticBody3D.new()
		var cs: CollisionShape3D = CollisionShape3D.new()
		var sh: BoxShape3D = BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	if size.x * size.y * size.z > 0.8:
		var oc: OccluderInstance3D = OccluderInstance3D.new()
		var bo: BoxOccluder3D = BoxOccluder3D.new()
		bo.size = size * 0.98
		oc.occluder = bo
		mi.add_child(oc)
	return mi


func _room(r: Dictionary) -> void:
	var c: Vector3 = Vector3(r["at"][0], r.get("y", 0.0), r["at"][1])
	var w: float = r["size"][0]
	var d: float = r["size"][1]
	var h: float = r["h"]
	var skip: Array = r.get("skip", [])
	if r.get("floor", "") != "":
		_solid(c + Vector3(0, -0.1, 0), Vector3(w, 0.2, d), r["floor"], 0, true, r.get("wet_floor", false))
	if r.get("ceil", "") != "":
		_solid(c + Vector3(0, h + 0.1, 0), Vector3(w + 2 * T, 0.2, d + 2 * T), r["ceil"])
	var sides: Dictionary = {
		"n": [Vector3(0, 0, -d / 2 - T / 2), Vector3.RIGHT, w + 2 * T, 0.0], "s": [Vector3(0, 0, d / 2 + T / 2), Vector3.RIGHT, w + 2 * T, 180.0],
		"w": [Vector3(-w / 2 - T / 2, 0, 0), Vector3.BACK, d, 90.0], "e": [Vector3(w / 2 + T / 2, 0, 0), Vector3.BACK, d, -90.0]}
	for s: String in sides:
		if skip.has(s):
			continue
		var opens: Array = (r.get("open", []) as Array).filter(func(o: Dictionary) -> bool: return o["side"] == s)
		opens.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["x"] < b["x"])
		var mats: Dictionary = r.get("walls", {})
		_wall(c + sides[s][0], sides[s][1], sides[s][2], h, mats.get(s, r["wall"]), opens, sides[s][3], r)


func _wall(o: Vector3, axis: Vector3, length: float, h: float, mat: String, opens: Array, face: float, r: Dictionary) -> void:
	var inward: Vector3 = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(face))
	var x: float = -length / 2
	var add: Callable = func(x0: float, x1: float, y0: float, y1: float) -> void:
		if x1 - x0 < 0.01 or y1 - y0 < 0.01:
			return
		var size: Vector3 = axis * (x1 - x0) + Vector3.UP * (y1 - y0) + inward.abs() * T
		_solid(o + axis * (x0 + x1) / 2 + Vector3.UP * (y0 + y1) / 2, size, mat)
	var spans: Array = []
	var last: float = -length / 2
	for op: Dictionary in opens:
		var a: float = op["x"] - op["w"] / 2.0
		var b: float = op["x"] + op["w"] / 2.0
		add.call(x, a, 0.0, h)
		add.call(a, b, 0.0, op["y"])
		add.call(a, b, op["y"] + op["h"], h)
		x = b
		if op["y"] < 0.1:
			spans.append([last, a])
			last = b
		if op.get("fill", "") != "":
			var pd: Dictionary = {"m": op["fill"], "id": op.get("id", ""), "at": [0, 0, 0], "x": op.get("x_", {}), "s": op.get("s", 1.0)}
			for k: String in ["when", "hide_when", "ajar_when"]:
				if op.has(k):
					pd[k] = op[k]
			var p: Prop = add_prop(pd, null)
			p.position = o + axis * op["x"] + Vector3.UP * op["y"]
			p.rotation.y = deg_to_rad(face)
			p.home = p.transform
	add.call(x, length / 2, 0.0, h)
	spans.append([last, length / 2])
	if not r.get("trim", true):
		return
	var tm: String = r.get("trim_mat", "wood_dark")
	for s: Array in spans:
		var mid: Vector3 = o + axis * (s[0] + s[1]) / 2 + inward * (T / 2 + 0.012)
		var ln: float = s[1] - s[0]
		_solid(mid + Vector3.UP * 0.08, axis * ln + Vector3.UP * 0.16 + inward.abs() * 0.028, tm, 0, false)
	_solid(o + inward * (T / 2 + 0.03) + Vector3.UP * (h - 0.05), axis * length + Vector3.UP * 0.1 + inward.abs() * 0.08, r.get("cornice", tm), 0, false)
	if r.has("dado"):
		for s: Array in _dado_spans(length, opens):
			var mid: Vector3 = o + axis * (s[0] + s[1]) / 2 + inward * (T / 2 + 0.008)
			var ln: float = s[1] - s[0]
			var dh: float = minf(0.92, s[2])
			_solid(mid + Vector3.UP * dh / 2, axis * ln + Vector3.UP * dh + inward.abs() * 0.02, r["dado"], 0, false)
			if dh > 0.9:
				_solid(mid + inward * 0.012 + Vector3.UP * dh, axis * ln + Vector3.UP * 0.05 + inward.abs() * 0.05, r["dado"], 0, false)


func _dado_spans(length: float, opens: Array) -> Array:
	var out: Array = []
	var x: float = -length / 2
	for op: Dictionary in opens:
		out.append([x, op["x"] - op["w"] / 2.0, 1.0])
		if op["y"] > 0.1:
			out.append([op["x"] - op["w"] / 2.0, op["x"] + op["w"] / 2.0, op["y"]])
		x = op["x"] + op["w"] / 2.0
	out.append([x, length / 2, 1.0])
	return out.filter(func(s: Array) -> bool: return s[1] - s[0] > 0.02)


## Invisible slope under a staircase model.
func _ramp(r: Dictionary) -> void:
	var a: Vector3 = v3(r["from"])
	var b: Vector3 = v3(r["to"])
	var sb: StaticBody3D = StaticBody3D.new()
	var cs: CollisionShape3D = CollisionShape3D.new()
	var bx: BoxShape3D = BoxShape3D.new()
	bx.size = Vector3(r["w"], 0.1, a.distance_to(b) + 0.1)
	cs.shape = bx
	sb.add_child(cs)
	root.add_child(sb)
	sb.transform = Transform3D(Basis.looking_at(b - a), (a + b) / 2)
	sb.position -= sb.basis.y * 0.05


func _rain(r: Dictionary) -> void:
	var sz: Vector2 = Vector2(r["size"][0], r["size"][1])
	var top: Vector3 = v3(r["at"])
	for kind: int in 2:
		var p: GPUParticles3D = GPUParticles3D.new()
		var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.direction = Vector3.DOWN if kind == 0 else Vector3.UP
		pm.spread = 1.5 if kind == 0 else 40.0
		pm.gravity = Vector3.ZERO if kind == 0 else Vector3(0, -6, 0)
		pm.initial_velocity_min = 9.0 if kind == 0 else 0.5
		pm.initial_velocity_max = 11.0 if kind == 0 else 1.1
		pm.emission_box_extents = Vector3(sz.x / 2, 0.05, sz.y / 2)
		p.process_material = pm
		p.amount = int(sz.x * sz.y * [2.0, 5.0, 8.0, 12.0][int(Settings.g("preset"))] * (1.0 if kind == 0 else 0.7) * float(r.get("amount", 1.0)))
		p.lifetime = top.y / 10.0 if kind == 0 else 0.25
		p.preprocess = 1.0
		p.visibility_aabb = AABB(Vector3(-sz.x / 2, -top.y, -sz.y / 2), Vector3(sz.x, top.y + 1.0, sz.y))
		var q: QuadMesh = QuadMesh.new()
		q.size = Vector2(0.005, 0.3) if kind == 0 else Vector2(0.012, 0.012)
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_color = Color(0.72, 0.8, 0.86, 0.16 if kind == 0 else 0.3)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if kind == 0 else BaseMaterial3D.BILLBOARD_ENABLED
		m.roughness = 0.2
		q.material = m
		p.draw_pass_1 = q
		p.position = top if kind == 0 else Vector3(top.x, 0.02, top.z)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(p)
		if r.get("follow", false):
			showers.append(p)


## A big place only needs rain where Silas is.
func follow(eye: Vector3) -> void:
	for p: GPUParticles3D in showers:
		p.position.x = eye.x
		p.position.z = eye.z


## Shadows are the dearest thing in a lamp-lit room. Only the lamps that matter most from here cast them.
func shade(dt: float, eye: Vector3) -> void:
	shade_t -= dt
	var most: int = [3, 4, 6, 99][clampi(int(Settings.g("preset")), 0, 3)]
	if eased > 0:
		most = maxi(2, mini(most, 6) - eased)
	if shade_t > 0.0:
		return
	shade_t = 0.5
	if casters.size() <= most:
		for l: Light3D in casters:
			l.shadow_enabled = true
		return
	var rank: Array[Light3D] = casters.duplicate()
	# A lamp that already casts gets a head start, so two equal lamps don't take turns.
	var score: Callable = func(l: Light3D) -> float:
		return l.global_position.distance_to(eye) - l.light_energy * 0.15 - (1.0 if l.shadow_enabled else 0.0)
	rank.sort_custom(func(a: Light3D, b: Light3D) -> bool: return score.call(a) < score.call(b))
	var on: Array[Light3D] = rank.slice(0, most)
	for l: Light3D in casters:
		l.shadow_enabled = on.has(l)


func _light(l: Dictionary) -> void:
	var li: Light3D
	if l["type"] in ["window", "spot"]:
		var s: SpotLight3D = SpotLight3D.new()
		s.spot_range = l.get("range", 10.0)
		s.spot_angle = l.get("angle", 30.0)
		s.spot_angle_attenuation = 0.6
		s.spot_attenuation = l.get("falloff", 0.7)
		s.light_size = l.get("size", 0.25)
		li = s
		root.add_child(li)
		li.position = v3(l["at"])
		li.basis = Basis.looking_at(v3(l["to"]) - li.position, Vector3.UP if absf((v3(l["to"]) - li.position).normalized().y) < 0.98 else Vector3.RIGHT)
	else:
		var o: OmniLight3D = OmniLight3D.new()
		o.omni_range = l.get("range", 5.0)
		o.omni_attenuation = l.get("falloff", 1.3)
		o.light_size = l.get("size", 0.08)
		li = o
		root.add_child(li)
		li.position = v3(l["at"])
	li.light_color = Color(l["color"] as String)
	li.light_energy = l["energy"]
	# Shiny floors, not mirrors: the glare from a window or a work lamp can hide a clue.
	li.light_specular = 0.05 if li is SpotLight3D else 0.35
	li.shadow_enabled = l.get("shadow", false)
	if li.shadow_enabled:
		casters.append(li)
	li.shadow_blur = 1.6
	li.shadow_bias = 0.04
	li.light_volumetric_fog_energy = l.get("fog", 1.6 if l["type"] == "window" else 0.7)
	li.light_bake_mode = Light3D.BAKE_DYNAMIC
	li.distance_fade_enabled = true
	li.distance_fade_begin = 22.0
	li.set_meta("energy", l["energy"])
	li.set_meta("kind", l["type"])
	if l.has("id"):
		li.name = l["id"]
	if l["type"] in ["fire", "flicker", "neon"]:
		flickers.append(li)


func _water(w: Dictionary) -> void:
	water = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(w["size"][0], w["size"][1])
	pm.subdivide_depth = 60
	pm.subdivide_width = 60
	water.mesh = pm
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://assets/shaders/water.gdshader")
	water.material_override = m
	water.position = v3(w.get("at")) + Vector3(0, w["from"], 0)
	water.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	root.add_child(water)


func add_prop(p: Dictionary, st: StateData) -> Prop:
	var node: Prop = Prop.new()
	node.setup(p)
	root.add_child(node)
	if p.has("pic"):
		return _decal(node, p, st)
	var path: String = "res://assets/models/%s.glb" % p["m"]
	if not ResourceLoader.exists(path):
		push_error("Missing model %s" % p["m"])
		return node
	node.model = (load(path) as PackedScene).instantiate() as Node3D
	node.add_child(node.model)
	Mats.dress(node.model, p.get("wet", false))
	if p.has("fen"):
		ChessTable.dress(node.model, p["fen"])
	var s: float = p.get("s", 1.0)
	node.model.scale = Vector3(p.get("sx", s), p.get("sy", s), p.get("sz", s))
	node.position = v3(p["at"])
	node.rotation_degrees = Vector3(p.get("rx", 0.0), p.get("rot", 0.0), p.get("rz", 0.0))
	node.home = node.transform
	var box: AABB = AABB()
	var first: bool = true
	for n: Node in node.model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		var xf: Transform3D = node.global_transform.affine_inverse() * mi.global_transform if mi.is_inside_tree() else _rel(mi, node)
		var b: AABB = xf * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC if b.get_longest_axis_size() > 0.5 and not p.has("x") else GeometryInstance3D.GI_MODE_DISABLED
		if b.get_longest_axis_size() < 0.35:
			mi.visibility_range_end = 14.0
	node.size = box.size
	_body(node, box, p)
	if p.has("paint"):
		Paint.hang(node, p["paint"])
	for t: Dictionary in p.get("text", []):
		Paint.label(node, t)
	if p.get("id", "") != "":
		props[p["id"]] = node
	if st != null:
		node.refresh(st)
	return node


## A flat stain or picture with no model of its own.
func _decal(node: Prop, p: Dictionary, st: StateData) -> Prop:
	node.model = Node3D.new()
	node.add_child(node.model)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(p.get("w", 1.6), p.get("h", 1.2))
	mi.mesh = qm
	mi.position.y = qm.size.y / 2 - 0.2
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = Paint.picture(p["pic"])
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.25
	mi.material_override = m
	node.model.add_child(mi)
	node.size = Vector3(qm.size.x, qm.size.y, 0.02)
	node.position = v3(p["at"])
	node.rotation_degrees.y = p.get("rot", 0.0)
	node.home = node.transform
	_body(node, mi.transform * mi.get_aabb(), p)
	if p.get("id", "") != "":
		props[p["id"]] = node
	if st != null:
		node.refresh(st)
	return node


static func _rel(n: Node3D, top: Node3D) -> Transform3D:
	var x: Transform3D = Transform3D.IDENTITY
	var c: Node3D = n
	while c != null and c != top:
		x = c.transform * x
		c = c.get_parent() as Node3D
	return x


func _body(node: Prop, box: AABB, p: Dictionary) -> void:
	var walk: bool = p.get("solid", box.size.x > 0.3 and box.size.y > 0.25 and box.size.z > 0.2 and not p["m"] in ["curtain", "sheet_line", "stairs_wood", "lamp_ceiling", "door", "door_service", "rug_big"])
	if p.has("x") and not (p["x"] as Dictionary).is_empty() or p["m"] == "car":
		# Precise shape for looking, layer 2.
		for n: Node in node.model.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n as MeshInstance3D
			var sb: StaticBody3D = StaticBody3D.new()
			sb.collision_layer = 2
			sb.collision_mask = 0
			var cs: CollisionShape3D = CollisionShape3D.new()
			cs.shape = mi.mesh.create_trimesh_shape()
			(cs.shape as ConcavePolygonShape3D).backface_collision = true
			sb.add_child(cs)
			sb.set_meta("prop", node)
			mi.add_child(sb)
	if p.get("aim", false):
		# Scattered little things get one solid pad to point at.
		var ab: StaticBody3D = StaticBody3D.new()
		ab.collision_layer = 2
		ab.collision_mask = 0
		var ac: CollisionShape3D = CollisionShape3D.new()
		var ah: BoxShape3D = BoxShape3D.new()
		ah.size = box.size + Vector3.ONE * 0.02
		ac.shape = ah
		ac.position = box.get_center()
		ab.add_child(ac)
		ab.set_meta("prop", node)
		node.add_child(ab)
	if walk or p["m"] in ["door", "door_service"]:
		var sb: StaticBody3D = StaticBody3D.new()
		sb.name = "Walk"
		sb.collision_layer = 8  # stops feet, not fingers
		sb.collision_mask = 0
		var cs: CollisionShape3D = CollisionShape3D.new()
		var sh: BoxShape3D = BoxShape3D.new()
		sh.size = box.size
		cs.shape = sh
		cs.position = box.get_center()
		sb.add_child(cs)
		node.add_child(sb)


func refresh(st: StateData) -> void:
	for id: String in props:
		(props[id] as Prop).refresh(st)
	for id: String in people:
		(people[id] as Person).refresh(st)


func tick(time: float, st: StateData) -> void:
	for l: Light3D in flickers:
		var e: float = l.get_meta("energy")
		if l.get_meta("kind") == "neon":
			var f: float = fmod(time * 0.37 + l.position.x, 9.0)
			l.light_energy = e * (0.15 if f < 0.08 or (f > 0.2 and f < 0.26) else 1.0)
		else:
			l.light_energy = e * (0.86 + 0.1 * sin(time * 9.1 + l.position.x) + 0.07 * sin(time * 23.7))
	if water != null and data["water"].get("mode", "") == "tide":
		var w: Dictionary = data["water"]
		var a: float = Rules.parse_time(w["start"])
		var b: float = Rules.parse_time(w["end"])
		var k: float = clampf((float(st.clock) + st.num("clock_frac") - a) / (b - a), 0.0, 1.0)
		water.position.y = lerpf(w["from"], w["to"], k)
	var h: float = float(st.clock) + st.num("clock_frac")
	for id: String in props:
		var p: Prop = props[id]
		if p.data.has("stopped"):
			_hands(p, Rules.parse_time(p.data["stopped"]))
		if p.data.get("clock", false):
			var mh: Node3D = p.part("minute")
			var hh: Node3D = p.part("hour")
			if mh != null:
				mh.rotation.z = -TAU * fmod(h, 60.0) / 60.0
			if hh != null:
				hh.rotation.z = -TAU * fmod(h / 60.0, 12.0) / 12.0
		if p.data.get("tick", false) and not st.flags.has("metronome_stopped"):
			var arm: Node3D = p.part("arm")
			if arm != null:
				arm.rotation.z = sin(time * PI * 1.2) * 0.5


func _hands(p: Prop, t: int) -> void:
	var mh: Node3D = p.part("minute")
	var hh: Node3D = p.part("hour")
	if mh != null and hh != null:
		mh.rotation.z = -TAU * (t % 60) / 60.0
		hh.rotation.z = -TAU * fmod(t / 60.0, 12.0) / 12.0
