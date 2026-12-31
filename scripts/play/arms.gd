class_name Arms
extends Node3D
## Silas's own hands. They sit in the camera's space, come up when there's something to do, and go away again.
## Nothing here changes the game: the other scripts say what's happening, and this shows it.

const REST: Vector3 = Vector3(0.24, -0.6, -0.16)
## How far each finger is bent when the model's at rest, and how much each joint takes of a curl (see tools/gen_arms.py).
const BENT: float = 0.18
const JOINT: Array[float] = [0.55, 0.95, 0.7]
const PAGE: Vector3 = Vector3(-0.05, -0.125, -0.34)
const GRIPS: Dictionary = {
	"open": [0.2, 0.22, 0.28, 0.36, 0.0], "flat": [0.05, 0.05, 0.06, 0.1, 0.1], "hold": [0.55, 0.58, 0.64, 0.7, 0.5], "pinch": [0.72, 0.82, 1.05, 1.15, 0.75],
	"fist": [1.45, 1.5, 1.5, 1.5, 1.0], "point": [0.1, 1.2, 1.4, 1.45, 0.8], "wheel": [1.05, 1.1, 1.15, 1.2, 0.7]}

var game: Game
var arms: Dictionary = {}
var act: String = ""
var act_t: float = 0.0
var act_len: float = 1.0
var act_at: Vector3 = Vector3.ZERO
var act_side: String = "r"
var tools: Dictionary = {}
var tool: String = ""
var clock: float = 0.0
var saw: Node3D
var wheel: Node3D


func _ready() -> void:
	for q: String in ["l", "r"]:
		var f: String = "res://assets/models/people/silas_arm_%s.glb" % q
		var hold: Node3D = Node3D.new()
		add_child(hold)
		var m: Node3D = (load(f) as PackedScene).instantiate() as Node3D
		hold.add_child(m)
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for n: Node in m.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n as MeshInstance3D
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 0.5
			for i: int in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, Person.paint(mi.mesh.surface_get_material(i).resource_name))
		var s: float = -1.0 if q == "l" else 1.0
		arms[q] = {"node": hold, "skel": sk, "s": s, "at": Vector3(REST.x * s, REST.y, REST.z), "rot": Quaternion(_aim(Vector3(-0.2 * s, 0.4, -0.9), Vector3(-s, 0, 0))), "curl": GRIPS["open"].duplicate(), "tight": 0.0}
	_make_tools()


## A frame for a hand: which way the fingers point, and which way the palm looks.
static func _aim(fingers: Vector3, palm: Vector3) -> Basis:
	var y: Vector3 = -fingers.normalized()
	var z: Vector3 = (palm - y * palm.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


func _box(n: String, size: Vector3, mat: String, at: Vector3, to: Node3D) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.name = n
	mi.position = at
	mi.material_override = Mats.surface(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)


func _make_tools() -> void:
	for n: String in ["pencil", "pick", "pick2", "book"]:
		var t: Node3D = Node3D.new()
		t.name = n
		t.visible = false
		tools[n] = t
		match n:
			"book":
				_box("cover", Vector3(0.102, 0.15, 0.009), "leather_black", Vector3.ZERO, t)
				_box("page", Vector3(0.095, 0.142, 0.004), "paper", Vector3(0.002, 0, 0.006), t)
				# Readable in a dark room, the way paper is.
				var pm: StandardMaterial3D = StandardMaterial3D.new()
				pm.albedo_color = Color("#e4d8bc")
				pm.roughness = 0.95
				pm.emission_enabled = true
				pm.emission = Color("#e4d8bc") * 0.07
				(t.get_node("page") as MeshInstance3D).material_override = pm
				for i: int in 5:
					_box("line%d" % i, Vector3(0.07 - 0.012 * (i % 3), 0.0016, 0.0004), "ink", Vector3(-0.004 - 0.006 * (i % 3), 0.05 - i * 0.014, 0.0083), t)
				(arms["l"]["node"] as Node3D).get_parent().add_child(t)
			"pencil":
				_box("wood", Vector3(0.0065, 0.13, 0.0065), "enamel_red", Vector3(0, 0.05, 0), t)
				_box("tip", Vector3(0.003, 0.012, 0.003), "ink", Vector3(0, -0.02, 0), t)
				add_child(t)
			_:
				_box("wire", Vector3(0.0028, 0.17, 0.0016), "steel", Vector3(0, -0.03, 0), t)
				_box("hook", Vector3(0.0028, 0.0028, 0.009), "steel", Vector3(0, -0.115, 0.004), t)
				add_child(t)


# --- what the rest of the game says

func write() -> void:
	_start("write", 1.7)


## Touch something out there in the room.
func reach(at: Vector3, side: String = "r") -> void:
	act_at = at
	act_side = side
	_start("reach", 0.95)


func knock(at: Vector3) -> void:
	act_at = at
	act_side = "r"
	_start("knock", 1.15)


## Swing something. The blow lands after `blow()` seconds.
func swing(at: Vector3, with: String) -> void:
	act_at = at
	act_side = "r"
	_start("swing", 0.6)
	if with != "" and not tools.has(with) and ResourceLoader.exists("res://assets/models/%s.glb" % with):
		var t: Node3D = (load("res://assets/models/%s.glb" % with) as PackedScene).instantiate() as Node3D
		Mats.dress(t)
		add_child(t)
		tools[with] = t
	tool = with


static func blow() -> float:
	return 0.16


func _start(n: String, secs: float) -> void:
	act = n
	act_t = 0.0
	act_len = secs


func calm() -> void:
	act = ""


# --- every frame

func tick(dt: float) -> void:
	clock += dt
	if act != "":
		act_t += dt
		if act_t >= act_len:
			act = ""
	for t: String in tools:
		(tools[t] as Node3D).visible = false
	var want: Dictionary = {}
	match game.mode:
		Game.Mode.HOLD: _holding(want)
		Game.Mode.WORK: _working(want)
		Game.Mode.DRIVE: _driving(want)
	if act != "" and game.mode in [Game.Mode.HOLD, Game.Mode.WALK, Game.Mode.CUT]:
		_acting(want)
	for q: String in arms:
		_settle(q, want.get(q, {}), dt)
	_carry(want)


func _settle(q: String, w: Dictionary, dt: float) -> void:
	var a: Dictionary = arms[q]
	var s: float = a["s"]
	var idle: bool = w.is_empty()
	var at: Vector3 = w.get("at", Vector3(REST.x * s, REST.y, REST.z))
	var rot: Quaternion = Quaternion((w.get("basis", _aim(Vector3(-0.2 * s, 0.4, -0.9), Vector3(-s, 0, 0))) as Basis).orthonormalized())
	var rate: float = w.get("rate", 9.0)
	# Things that move under the hand have to keep hold of it.
	a["tight"] = move_toward(a["tight"], 1.0 if w.get("stick", false) else 0.0, dt * 3.0)
	var k: float = maxf(1.0 - exp(-dt * rate), a["tight"] if w.get("stick", false) else 0.0)
	a["at"] = (a["at"] as Vector3).lerp(at, k)
	a["rot"] = (a["rot"] as Quaternion).slerp(rot, k)
	var grip: Array = GRIPS[w.get("grip", "open")]
	for i: int in 5:
		a["curl"][i] = lerpf(a["curl"][i], float(grip[i]) + float(w.get("fidget", 0.0)) * sin(clock * 9.0 + i), 1.0 - exp(-dt * 13.0))
	var node: Node3D = a["node"]
	node.visible = not idle or (a["at"] as Vector3).distance_to(at) > 0.03
	if not node.visible:
		return
	# The forearm comes from the shoulder; the wrist makes up the difference.
	var hand: Basis = Basis(a["rot"] as Quaternion)
	var elbow: Vector3 = Vector3(0.27 * s, -0.42, 0.08)
	var along: Vector3 = ((a["at"] as Vector3) - elbow).normalized()
	# No wrist goes further than this.
	var bent: float = along.angle_to(-hand.y)
	if bent > 0.75:
		along = along.slerp(-hand.y, 1.0 - 0.75 / bent)
	var fore: Basis = _aim(along, hand.z)
	node.transform = Transform3D(fore, a["at"])
	var sk: Skeleton3D = a["skel"]
	_turn(sk, "hand", fore.inverse() * hand)
	for f: int in 4:
		for j: int in 3:
			_turn(sk, "f%d%d" % [f, j], Basis(Vector3.RIGHT, -(float(a["curl"][f]) - BENT) * JOINT[j]))
	var th: float = a["curl"][4]
	_turn(sk, "t0", Basis(Vector3.UP, s * th * 0.85) * Basis(Vector3.RIGHT, -th * 0.2))
	_turn(sk, "t1", Basis(Vector3.UP, s * th * 0.75))


## Turns a bone by a rotation given in the arm's own axes.
static func _turn(sk: Skeleton3D, bone: String, r: Basis) -> void:
	var i: int = sk.find_bone(bone)
	var g: Basis = sk.get_bone_global_rest(i).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, (sk.get_bone_rest(i).basis.orthonormalized() * g.inverse() * r * g).get_rotation_quaternion())


# --- the poses

func _cam() -> Transform3D:
	return game.player.cam.global_transform


func _wrist(point: Vector3, fingers: Vector3, palm: Vector3, reach_by: float, off: float) -> Vector3:
	return point - fingers.normalized() * reach_by - palm.normalized() * off


## Both hands round whatever's being held, and nowhere near the face of it.
func _holding(want: Dictionary) -> void:
	var h: Hands = game.hands
	if h.held == null or h.fixed:
		return
	var inv: Transform3D = _cam().affine_inverse()
	var x: Transform3D = inv * h.held.global_transform
	var c: Vector3 = x * h.centre
	var sz: Vector3 = h.extent
	var half: Vector3 = Vector3.ZERO
	for i: int in 3:
		for j: int in 3:
			half[i] += absf(x.basis[j][i]) * sz[j] * 0.5
	var writing: bool = act == "write"
	if maxf(half.x, half.y) < 0.075:
		var s: float = -1.0 if writing else 1.0
		var f: Vector3 = Vector3(-0.5 * s, 0.8, -0.3)
		var p: Vector3 = Vector3(-0.35 * s, 0.05, 0.93)
		want["l" if writing else "r"] = {"at": _wrist(c + Vector3(half.x * 0.35 * s, -half.y * 0.7, 0), f, p, 0.1, minf(half.z, 0.05) + 0.016), "basis": _aim(f, p), "grip": "hold", "rate": 14.0}
		return
	for q: String in (["l"] if writing else (["l", "r"] if half.x > 0.13 else ["r"])):
		var s: float = arms[q]["s"]
		var f: Vector3 = Vector3(-0.3 * s, 0.32, -0.88)
		var p: Vector3 = Vector3(-s, 0.12, 0.3)
		want[q] = {"at": _wrist(c + Vector3(half.x * s * 0.98, -half.y * 0.5, 0), f, p, 0.075, 0.012), "basis": _aim(f, p), "grip": "hold", "rate": 14.0}


func _acting(want: Dictionary) -> void:
	var u: float = act_t / act_len
	var up: float = smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.78, 1.0, u))
	match act:
		"write":
			if up <= 0.01:
				return
			var page: Vector3 = PAGE
			if not want.has("l"):
				var lf: Vector3 = Vector3(0.45, 0.35, -0.8)
				want["l"] = {"at": page + Vector3(-0.045, -0.075, 0.055), "basis": _aim(lf, Vector3(0.1, 0.9, 0.4)), "grip": "hold"}
			# Small loops, going right, then back for a second line.
			var ln: float = fposmod(act_t * 1.5, 1.0)
			var nib: Vector3 = page + Vector3(-0.03 + ln * 0.06 + sin(act_t * 47.0) * 0.0015, 0.006 - floorf(act_t * 1.5) * 0.012 + cos(act_t * 41.0) * 0.003, 0.012)
			var f: Vector3 = Vector3(-0.72, 0.1, -0.68)
			var p: Vector3 = Vector3(-0.35, -0.8, -0.45)
			want["r"] = {"at": nib - f.normalized() * 0.128 - p.normalized() * 0.052, "basis": _aim(f, p), "grip": "pinch", "rate": 16.0}
		"reach", "knock", "swing":
			var to: Vector3 = _cam().affine_inverse() * act_at
			var s: float = arms[act_side]["s"]
			var from: Vector3 = Vector3(0.2 * s, -0.3, 0.05)
			var d: Vector3 = to - from
			to = from + d.limit_length(0.86)
			d = (to - from).normalized()
			if act == "reach":
				var p: Vector3 = Vector3(-0.5 * s, -0.8, 0.0)
				var b: Basis = _aim(d + Vector3(0, 0.12, 0), p)
				want[act_side] = {"at": from.lerp(to - d * 0.17 + Vector3(0, 0.03, 0), 0.35 + 0.65 * up), "basis": b, "grip": "hold" if u > 0.4 and u < 0.8 else "open", "rate": 15.0}
			elif act == "knock":
				var tap: float = pow(absf(sin(clampf((u - 0.22) / 0.56, 0.0, 1.0) * PI * 3.0)), 3.0)
				want[act_side] = {"at": to - d * (0.17 - 0.055 * tap) + Vector3(0.02 * s, 0.05, 0), "basis": _aim(d + Vector3(0, 0.55 - 0.4 * tap, 0), Vector3(-0.25 * s, -0.5, 0.9)), "grip": "fist", "rate": 26.0}
			else:
				var hit: float = smoothstep(0.45, 1.0, act_t / blow()) * (1.0 - smoothstep(0.55, 1.0, u))
				var up_f: Vector3 = Vector3(-0.1 * s, 0.75, 0.25)
				want[act_side] = {"at": (to + Vector3(0.12 * s, 0.24, 0.32)).lerp(to - d * 0.3 + Vector3(0.02 * s, 0.0, 0.0), hit), "basis": _aim(up_f.lerp(d, hit), Vector3(-s, 0, 0)), "grip": "fist", "rate": 34.0}


func _working(want: Dictionary) -> void:
	var h: Hands = game.hands
	if h.work is LockPick:
		var lp: LockPick = h.work as LockPick
		var y: float = 0.0 if lp.pins.is_empty() else float(lp.pins[lp.cur]["y"])
		for q: String in ["l", "r"]:
			var s: float = arms[q]["s"]
			var f: Vector3 = Vector3(-0.75 * s, 0.5, -0.45)
			var give: Vector3 = Vector3(0.012 * lp.cur, 0.018 * y, 0) if q == "r" else Vector3.ZERO
			want[q] = {"at": Vector3(0.175 * s, -0.235, -0.36) + give, "basis": _aim(f + Vector3(0, 0.22 * y if q == "r" else 0.0, 0), Vector3(-0.3 * s, -0.6, -0.7)), "grip": "pinch", "fidget": 0.03}
	elif saw != null and is_instance_valid(saw):
		var g: Vector3 = _cam().affine_inverse() * (saw.global_transform * Vector3(0.245, 0.035, 0.0))
		var ax: Basis = _cam().basis.inverse() * saw.global_transform.basis.orthonormalized()
		var f: Vector3 = -ax.y * 0.55 - ax.x * 0.75
		var p: Vector3 = ax * Vector3(0.1, -0.2, -1.0)
		want["r"] = {"at": _wrist(g, f, p, 0.085, 0.03), "basis": _aim(f, p), "grip": "fist", "stick": true}


func _driving(want: Dictionary) -> void:
	if wheel == null or not is_instance_valid(wheel):
		return
	var x: Transform3D = _cam().affine_inverse() * wheel.global_transform
	for q: String in ["l", "r"]:
		var s: float = arms[q]["s"]
		# The rim's round the wheel's own z, and its z looks at the driver.
		var ang: float = deg_to_rad(90.0 - 62.0 * s)
		var rim: Vector3 = Vector3(cos(ang), sin(ang), 0.0)
		var f: Vector3 = x.basis * (Vector3(-0.35 * s, 0.35, -0.85))
		var p: Vector3 = x.basis * (Vector3(-rim.x, -rim.y, -0.35))
		want[q] = {"at": _wrist(x * (rim * 0.185), f, p, 0.09, 0.022), "basis": _aim(f, p), "grip": "wheel", "stick": true}


## Pencils, picks and crowbars go where the fingers are.
func _carry(want: Dictionary) -> void:
	var tip: Callable = func(q: String, local: Vector3) -> Transform3D:
		var a: Dictionary = arms[q]
		var b: Basis = Basis(a["rot"] as Quaternion)
		return Transform3D(b, (a["at"] as Vector3) + b * Vector3(local.x * float(a["s"]), local.y, local.z))
	if act == "write" and game.mode in [Game.Mode.HOLD, Game.Mode.WALK, Game.Mode.CUT] and want.has("r"):
		var t: Transform3D = tip.call("r", Vector3(-0.022, -0.118, 0.046))
		(tools["pencil"] as Node3D).visible = true
		(tools["pencil"] as Node3D).transform = Transform3D(Basis(Quaternion(Vector3.UP, Vector3(-0.08, 0.75, 0.6).normalized())), t.origin)
		var bk: Node3D = tools["book"]
		bk.visible = true
		var u: float = act_t / act_len
		var up: float = smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.82, 1.0, u))
		bk.transform = Transform3D(Basis(Vector3.RIGHT, -0.75) * Basis(Vector3.BACK, 0.12), PAGE - Vector3(0, 0.3 * (1.0 - up), 0))
	elif act == "swing" and tools.has(tool):
		var t: Transform3D = tip.call("r", Vector3(0.0, -0.085, 0.032))
		(tools[tool] as Node3D).visible = true
		# Across the palm, sticking out past the thumb.
		(tools[tool] as Node3D).transform = t * Transform3D(Basis(Vector3.BACK, PI / 2 * 0.86), Vector3(0.1, -0.012, 0))
	elif game.mode == Game.Mode.WORK and game.hands.work is LockPick:
		for q: String in ["l", "r"]:
			var t: Transform3D = tip.call(q, Vector3(-0.022, -0.118, 0.046))
			var n: Node3D = tools["pick" if q == "r" else "pick2"]
			n.visible = true
			var s: float = arms[q]["s"]
			n.transform = Transform3D(Basis(Quaternion(Vector3.DOWN, Vector3(-0.8 * s, 0.45, -0.35).normalized())), t.origin)
