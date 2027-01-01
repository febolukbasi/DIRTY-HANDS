class_name Person
extends Node3D
## A character: eyes that find you, lids, breath, small tells. Everything readable on a face is driven from here.

const REST: Dictionary = {}

var data: Dictionary = {}
var who: String = ""
var look: Dictionary = {}
var skel: Skeleton3D
var faces: Array[MeshInstance3D] = []
var eyes: Array[MeshInstance3D] = []
var lids_up: Array[MeshInstance3D] = []
var lids_low: Array[MeshInstance3D] = []
var mats: Array[ShaderMaterial] = []
## What the room throws back at a face. Builder sets it before anyone's made.
static var fill: Vector3 = Vector3.ZERO
var target: Vector3 = Vector3.ZERO
var attention: float = 0.0
var talking: float = 0.0
var held_breath: float = 0.0
var blink_t: float = 2.0
var blink_rate: float = 1.0
var lid: float = 0.0
var breath: float = 0.0
var breath_rate: float = 1.0
var shapes: Dictionary = {}
var goal: Dictionary = {}
var gaze_off: Vector2 = Vector2.ZERO
var gaze_hold: float = 0.0
var lean: float = 0.0
var lean_goal: float = 0.0
var shoulders: float = 0.0
var shoulders_goal: float = 0.0
var turn: Vector2 = Vector2.ZERO
var watched: float = 0.0
var dead: bool = false
var time: float = 0.0
var meta: Dictionary = {}
var bones: Dictionary = {}
var ghost: bool = false
var setup_done: bool = false
var pushed: Dictionary = {}
var owed: float = 0.0
var motion: Motion
var solids: Array[RID] = []


func setup(d: Dictionary) -> void:
	data = d
	who = d["who"]
	name = "Person_" + who
	look = DB.people.get(who, {}).get("look", {})
	dead = look.get("dead", false)
	time = randf() * 10.0
	var path: String = "res://assets/models/people/%s_%s" % [who, d["pose"]]
	if not ResourceLoader.exists(path + ".glb"):
		push_error("No model for %s in pose %s" % [who, d["pose"]])
		return
	var m: Node3D = (load(path + ".glb") as PackedScene).instantiate() as Node3D
	add_child(m)
	meta = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	skel = m.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		for n: Node in m.find_children("*", "Skeleton3D", true, false):
			skel = n as Skeleton3D
	for n: Node in m.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for i: int in mi.mesh.get_surface_count():
			var src: String = mi.mesh.surface_get_material(i).resource_name if mi.mesh.surface_get_material(i) != null else "person_cloth"
			mi.set_surface_override_material(i, _material(src))
		if mi.mesh.get_blend_shape_count() > 0:
			faces.append(mi)
	for b: String in ["hips", "chest", "neck", "head", "arm_l", "arm_r", "fore_l", "fore_r", "hand_l", "hand_r", "thigh_l", "thigh_r", "shin_l", "shin_r"]:
		bones[b] = skel.find_bone(b)
	_eyes()
	_regions()
	if d.has("gone"):
		for g: String in d["gone"]:
			var n: Node3D = m.find_child(g, true, false) as Node3D
			if n != null:
				n.visible = false
	if dead:
		lid = 0.55
		goal["jaw"] = 0.45


## The same paint, for anybody who only needs an arm.
static func paint(kind: String) -> ShaderMaterial:
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = load("res://assets/shaders/person.gdshader")
	sm.set_shader_parameter("fill", fill)
	sm.set_shader_parameter("kind", {"person_skin": 0.0, "person_cloth": 0.5, "person_hair": 1.0}.get(kind, 0.5))
	for k: Array in [["skin", "skin"], ["cloth", "wool_grey"], ["hair", "hair"]]:
		sm.set_shader_parameter(k[0] + "_a", Mats.tex(k[1], "albedo"))
		sm.set_shader_parameter(k[0] + "_n", Mats.tex(k[1], "normal"))
	return sm


func _material(kind: String) -> ShaderMaterial:
	var sm: ShaderMaterial = paint(kind)
	sm.set_shader_parameter("wet", 1.0 if data.get("wet", false) else 0.0)
	sm.set_shader_parameter("pallor", 1.0 if dead else 0.0)
	mats.append(sm)
	return sm


func _eyes() -> void:
	var hold: BoneAttachment3D = BoneAttachment3D.new()
	skel.add_child(hold)
	hold.bone_name = "head"
	var rest: Transform3D = skel.get_bone_global_rest(bones["head"])
	var frame: Node3D = Node3D.new()
	frame.transform = rest.affine_inverse()
	hold.add_child(frame)
	if look.has("hat") and not ghost:
		var hat: Node3D = (load("res://assets/models/%s.glb" % look["hat"]) as PackedScene).instantiate() as Node3D
		Mats.dress(hat)
		for n: Node in hat.find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		hat.position = Builder.v3(meta["head"]) + Vector3(0, 0.075, 0.004)
		hat.rotation_degrees = Vector3(-5, 0, 2)
		frame.add_child(hat)
	var hs: float = meta["hs"]
	var er: float = meta["er"]
	var h: Vector3 = Builder.v3(meta["head"])
	for s: float in [-1.0, 1.0]:
		var c: Vector3 = h + Vector3(s * meta["eye"][0], meta["eye"][1], meta["eye"][2])
		var e: MeshInstance3D = MeshInstance3D.new()
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = er
		sp.height = er * 2
		sp.radial_segments = 32
		sp.rings = 24
		e.mesh = sp
		var em: ShaderMaterial = ShaderMaterial.new()
		em.shader = load("res://assets/shaders/eye.gdshader")
		em.set_shader_parameter("fill", fill)
		em.set_shader_parameter("iris", Color(look.get("iris", "#4a5a50") as String))
		em.set_shader_parameter("dead", 1.0 if dead else 0.0)
		e.material_override = em
		e.position = c
		frame.add_child(e)
		eyes.append(e)
		for up: bool in [true, false]:
			var l: MeshInstance3D = MeshInstance3D.new()
			l.mesh = _lid_mesh(er * 1.07, up)
			var lm: ShaderMaterial = _material("person_skin")
			lm.set_shader_parameter("use_flat", true)
			var sk: Color = Color(look.get("skin", "#c89a7c") as String).srgb_to_linear()
			sk = Color(sk.r * 0.78, sk.g * 0.62, sk.b * 0.6)
			if dead:
				sk = sk.lerp(Color(sk.v, sk.v, sk.v * 0.95) * 0.7, 0.6)
			lm.set_shader_parameter("flat_col", Vector3(sk.r, sk.g, sk.b))
			l.material_override = lm
			l.position = c
			frame.add_child(l)
			(lids_up if up else lids_low).append(l)


## Part of a sphere shell, hinged at the eye's centre. Its front edge carries the lashes.
func _lid_mesh(r: float, up: bool) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu: int = 24
	var nv: int = 10
	for j: int in nv + 1:
		for i: int in nu + 1:
			var a: float = PI * i / nu
			var b: float = lerpf(0.0, PI * 0.62, float(j) / nv) * (1.0 if up else -1.0)
			var p: Vector3 = Vector3(cos(a), sin(a) * sin(b), sin(a) * cos(b))
			var thick: float = 1.0 + 0.045 * exp(-pow(float(j) - 0.6, 2.0))
			st.set_normal(p)
			st.set_color(Color(0.25, 0.2, 0.2) if j == 0 and up else Color.WHITE)
			st.add_vertex(p * r * thick)
	for j: int in nv:
		for i: int in nu:
			var a: int = j * (nu + 1) + i
			var q: Array = [a, a + 1, a + nu + 2, a, a + nu + 2, a + nu + 1] if up else [a, a + nu + 2, a + 1, a, a + nu + 1, a + nu + 2]
			for k: int in q:
				st.add_index(k)
	return st.commit()


## Coarse capsules on the bones so the player can study a face, hand, chest or shoe.
func _regions() -> void:
	var defs: Dictionary = {"head": ["head", 0.125, Vector3(0, 0.06, 0.02)], "chest": ["chest", 0.21, Vector3(0, 0.12, 0.02)], "hand_l": ["hand_l", 0.085, Vector3(0, 0.07, 0)], "hand_r": ["hand_r", 0.085, Vector3(0, 0.07, 0)]}
	for k: String in defs:
		var at: BoneAttachment3D = BoneAttachment3D.new()
		skel.add_child(at)
		at.bone_name = defs[k][0]
		_region(at, k, defs[k][1], defs[k][2])
	_region(self, "feet", 0.24, Vector3(0, 0.1, 0.45 if (data["pose"] as String).begins_with("sit") else 0.08))
	var walk: StaticBody3D = StaticBody3D.new()
	walk.collision_layer = 8
	var cs: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.6
	cs.shape = cap
	cs.position.y = 0.8
	walk.add_child(cs)
	add_child(walk)


func _region(parent: Node3D, k: String, r: float, off: Vector3) -> void:
	var b: StaticBody3D = StaticBody3D.new()
	b.collision_layer = 2
	b.collision_mask = 0
	b.set_meta("person", self)
	b.set_meta("region", k)
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: SphereShape3D = SphereShape3D.new()
	sh.radius = r
	cs.shape = sh
	cs.position = off
	b.add_child(cs)
	parent.add_child(b)


func refresh(st: StateData) -> void:
	visible = Rules.check(data.get("when"), st) and not (data.has("hide_when") and Rules.check(data["hide_when"], st))
	for b: Node in find_children("*", "CollisionShape3D", true, false):
		(b as CollisionShape3D).disabled = not visible
	for g: String in data.get("gone_when", {}):
		var n: Node3D = find_child(g, true, false) as Node3D
		if n != null:
			n.visible = not Rules.check(data["gone_when"][g], st)


func eye_point() -> Vector3:
	return skel.global_transform * (skel.get_bone_global_pose(bones["head"]) * Vector3(0, 0.07, 0.06))


func region_point(k: String) -> Vector3:
	match k:
		"head": return eye_point()
		"feet": return global_position + Vector3.UP * 0.1
		_: return skel.global_transform * skel.get_bone_global_pose(bones[k]).origin


## Named, readable, momentary. Lying well means fewer of these, never none.
func tell(t: String) -> void:
	match t:
		"eyes_away": gaze_off = Vector2(0.55 if randf() > 0.5 else -0.55, -0.2); gaze_hold = 1.6
		"eyes_wide": _pose_face({"brow_up": 0.9}, 1.4); lid = -0.35
		"breath_hold": held_breath = 2.6; _pose_face({"press": 0.4}, 2.2)
		"shoulders_up": shoulders_goal = 1.0; _pose_face({"brow_down": 0.6}, 2.0)
		"hand_still":
			held_breath = 0.8
			blink_t = 3.5
			if motion != null:
				motion.freeze(3.2)
		"blink_fast", "blink": blink_rate = 5.0
		"lip_press": _pose_face({"press": 1.0}, 1.8)
		"lean_back": lean_goal = -1.0
		"lean_forward": lean_goal = 1.0
		"swallow": _pose_face({"swallow": 1.0, "press": 0.3}, 0.55)
		"smile_late": get_tree().create_timer(0.7, false).timeout.connect(_pose_face.bind({"smile": 0.85, "brow_up": 0.2}, 2.4))
		"worry": _pose_face({"brow_worry": 1.0}, 2.5)


func _pose_face(g: Dictionary, secs: float) -> void:
	for k: String in g:
		goal[k] = g[k]
	if is_inside_tree():
		get_tree().create_timer(secs, false).timeout.connect(func() -> void:
			for k: String in g:
				goal[k] = 0.0)


func _process(dt: float) -> void:
	if skel == null or not visible:
		return
	owed += dt
	if owed < 0.15 and _unseen():
		return
	dt = owed
	owed = 0.0
	time += dt
	if dead or ghost:
		if dead:
			_apply_dead()
		return
	if motion == null:
		motion = Motion.new(self)
	motion.update(dt)
	# Breath
	held_breath = maxf(0.0, held_breath - dt)
	if held_breath <= 0.0:
		breath += dt * breath_rate * 1.45
	var br: float = sin(breath) * 0.5 + 0.5
	shoulders = lerpf(shoulders, shoulders_goal, 1.0 - exp(-dt * 5.0))
	shoulders_goal = move_toward(shoulders_goal, 0.0, dt * 0.35)
	lean = lerpf(lean, lean_goal, 1.0 - exp(-dt * 2.0))
	lean_goal = move_toward(lean_goal, 0.0, dt * 0.12)
	_bone("chest", Vector3(-0.012 * br + 0.09 * -lean * -1.0, 0.012 * sin(time * 0.31), 0.01 * sin(time * 0.23)))
	for s: String in ["l", "r"]:
		var sg: float = 1.0 if s == "l" else -1.0
		var i: int = bones["arm_" + s]
		skel.set_bone_pose_position(i, skel.get_bone_rest(i).origin + skel.get_bone_global_rest(bones["chest"]).basis.inverse() * Vector3(0, 0.004 * br + 0.028 * shoulders, 0))
		_bone("arm_" + s, motion.arm("arm_" + s))
		_bone("fore_" + s, motion.arm("fore_" + s) + Vector3(0.014 * sin(time * 0.7 + sg), 0, 0.01 * sin(time * 0.43 + sg)))
		_bone("hand_" + s, motion.arm("hand_" + s))
	motion.pose_legs()
	# Looking
	gaze_hold = maxf(0.0, gaze_hold - dt)
	if gaze_hold <= 0.0:
		gaze_off = gaze_off.lerp(Vector2.ZERO, 1.0 - exp(-dt * 6.0))
		if randf() < dt * 0.35:
			gaze_off = Vector2(randf_range(-0.2, 0.2), randf_range(-0.12, 0.06))
	var hx: Transform3D = skel.global_transform * skel.get_bone_global_rest(bones["head"])
	var to: Vector3 = (global_transform.basis.inverse() * (target - eye_point())).normalized() if attention > 0.01 else Vector3(0, -0.12, 1).normalized()
	var yaw: float = clampf(atan2(to.x, to.z), -1.15, 1.15)
	var pitch: float = clampf(asin(clampf(to.y, -1.0, 1.0)), -0.6, 0.6)
	var want: Vector2 = Vector2(yaw, pitch) * attention + Vector2(gaze_off.x * 0.25, gaze_off.y * 0.2)
	turn = turn.lerp(want * 0.72, 1.0 - exp(-dt * 3.2))
	_bone("neck", Vector3(-turn.y * 0.35, turn.x * 0.4, 0.02 * sin(time * 0.4)))
	var talkbob: float = talking * 0.025 * sin(time * 5.3)
	_bone("head", Vector3(-turn.y * 0.6 + talkbob + 0.01 * sin(time * 0.6), turn.x * 0.6, 0.02 * sin(time * 0.27) + gaze_off.x * 0.05))
	var ey: Vector2 = (Vector2(yaw, pitch) * attention - turn) + gaze_off + Vector2(0.012 * sin(time * 3.1), 0.01 * sin(time * 2.3))
	ey = ey.clamp(Vector2(-0.55, -0.4), Vector2(0.55, 0.35))
	for e: MeshInstance3D in eyes:
		e.rotation = Vector3(-ey.y, ey.x, 0)
	# Lids
	blink_t -= dt * blink_rate
	blink_rate = move_toward(blink_rate, 1.0, dt * 1.1)
	var open: float = 0.0
	if blink_t < 0.0:
		open = sin(clampf(-blink_t / 0.17, 0.0, 1.0) * PI)
		if blink_t < -0.17:
			blink_t = randf_range(1.6, 5.2)
	lid = move_toward(lid, 0.0, dt * 0.5)
	_set_lids(clampf(open + lid, -0.4, 1.0), ey.y)
	# Mouth
	var jaw: float = 0.0
	if talking > 0.0:
		var syl: float = maxf(0.0, sin(time * 17.0) * 0.6 + sin(time * 11.3) * 0.5)
		jaw = syl * 0.62 * talking
		goal["round"] = maxf(0.0, sin(time * 7.7)) * 0.45 * talking
	else:
		goal["round"] = 0.0
	shapes["jaw"] = lerpf(shapes.get("jaw", 0.0), jaw, 1.0 - exp(-dt * 24.0))
	for k: String in goal:
		if k != "jaw":
			shapes[k] = lerpf(shapes.get(k, 0.0), goal[k], 1.0 - exp(-dt * 7.0))
	_push_shapes()


func _apply_dead() -> void:
	shapes["jaw"] = goal.get("jaw", 0.0)
	_push_shapes()
	_set_lids(0.62 if dead else 0.0, 0.0)
	var t: Vector3 = Builder.v3(data.get("head_turn", [0.0, 0.0, 0.0]))
	_bone("head", t)


func _push_shapes() -> void:
	# Moving a face costs a pass over all of its points, so a still one is left alone.
	for k: String in shapes:
		if absf(shapes[k] - (pushed.get(k, 0.0) as float)) < 0.002:
			continue
		pushed[k] = shapes[k]
		for f: MeshInstance3D in faces:
			var i: int = f.find_blend_shape_by_name(k)
			if i >= 0:
				f.set_blend_shape_value(i, shapes[k])


## Behind the player's back, people move a few times a second instead of every frame.
func _unseen() -> bool:
	var cam: Camera3D = get_viewport().get_camera_3d()
	return cam != null and cam.global_position.distance_to(global_position) > 2.5 \
		and (global_position - cam.global_position).normalized().dot(-cam.global_basis.z) < -0.2


func _set_lids(closed: float, look_y: float) -> void:
	var base: float = look.get("lid", 0.42)
	for i: int in 2:
		lids_up[i].rotation.x = -(base + look_y * 0.55) * (1.0 - closed) + 0.12 * closed
		lids_low[i].rotation.x = (0.48 - look_y * 0.25) * (1.0 - closed * 0.4)


func _bone(b: String, e: Vector3) -> void:
	# Rotations are given in the person's own axes, whatever way the bone points.
	var i: int = bones[b]
	var g: Basis = skel.get_bone_global_rest(i).basis.orthonormalized()
	var r: Basis = g.inverse() * Basis.from_euler(e) * g
	skel.set_bone_pose_rotation(i, (skel.get_bone_rest(i).basis.orthonormalized() * r).get_rotation_quaternion())
