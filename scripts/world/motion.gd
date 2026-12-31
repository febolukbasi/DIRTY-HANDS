class_name Motion
extends RefCounted
## How a person carries themselves: hands while talking, weight on the feet, walking about a room.
## Rotations are in the person's own axes, on top of the pose they were sculpted in.

const REACH: float = 2.4

## Turned off by tests that need everybody to stay put.
static var roam: bool = true

var p: Person
var pose: String
var lively: float
var hands: Dictionary = {}
var want: Dictionary = {}
var next_move: float = 1.0
var hold: float = 0.0
var frozen: float = 0.0
var home: Vector3
var home_yaw: float
var path: Vector3 = Vector3.INF
var walk: float = 0.0
var phase: float = 0.0
var rest: float = 8.0
var turn_to: float = NAN
var away: bool = false
var r: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(person: Person) -> void:
	p = person
	pose = p.data["pose"]
	r.seed = hash(p.who)
	lively = r.randf_range(0.55, 1.15) * (p.look.get("lively", 1.0) as float)
	rest = r.randf_range(7.0, 26.0)
	home = p.position
	home_yaw = p.rotation.y


func standing() -> bool:
	return pose in ["stand", "clasp", "cross", "pockets", "clip"]


## Hands that stop moving are worth noticing.
func freeze(secs: float) -> void:
	frozen = secs
	want.clear()


func update(dt: float) -> void:
	_talk(dt)
	_feet(dt)
	for k: String in ["arm_l", "arm_r", "fore_l", "fore_r", "hand_l", "hand_r"]:
		hands[k] = (hands.get(k, Vector3.ZERO) as Vector3).lerp(want.get(k, Vector3.ZERO), 1.0 - exp(-dt * 5.5))


func _talk(dt: float) -> void:
	frozen = maxf(0.0, frozen - dt)
	hold -= dt
	if hold <= 0.0 and not want.is_empty():
		want.clear()
	if p.talking < 0.4 or frozen > 0.0 or walk > 0.1:
		return
	next_move -= dt
	if next_move > 0.0:
		# A small beat along with the words.
		if want.has("fore_r"):
			want["hand_r"] = Vector3(0.16 * sin(p.time * 6.1), 0.0, 0.0) * lively
		return
	next_move = r.randf_range(1.6, 3.8) / lively
	hold = r.randf_range(0.8, 1.7)
	_gesture(r.randi() % 5)


func _gesture(n: int) -> void:
	want.clear()
	var a: float = lively
	match pose:
		"stand", "pockets", "clip":
			match n:
				0, 1:
					want["fore_r"] = Vector3(-1.05, -0.15, 0.0) * a
					want["arm_r"] = Vector3(-0.22, 0.0, 0.0) * a
				2:
					want["fore_l"] = Vector3(-0.8, 0.2, 0.0) * a
					want["fore_r"] = Vector3(-0.8, -0.2, 0.0) * a
				3:
					p.shoulders_goal = 0.7
					want["fore_l"] = Vector3(-0.45, 0.35, 0.0) * a
					want["fore_r"] = Vector3(-0.45, -0.35, 0.0) * a
				_:
					want["arm_r"] = Vector3(-0.12, 0.0, 0.0) * a
			if pose == "clip":
				want.erase("fore_r")
				want.erase("arm_r")
		"clasp", "sit", "sit_low", "sit_knees":
			match n:
				0, 1: want["fore_r"] = Vector3(-0.28, -0.75, 0.0) * a
				2:
					want["fore_l"] = Vector3(-0.2, 0.6, 0.0) * a
					want["fore_r"] = Vector3(-0.2, -0.6, 0.0) * a
				3:
					want["hand_l"] = Vector3(0.0, 0.0, 0.35) * a
					want["hand_r"] = Vector3(0.0, 0.0, -0.35) * a
				_: want["fore_l"] = Vector3(-0.28, 0.7, 0.0) * a
		"cross":
			if n < 2:
				want["hand_r"] = Vector3(-0.3, 0.0, 0.25) * a
			elif n == 2:
				p.shoulders_goal = 0.6
			elif n == 3:
				want["fore_l"] = Vector3(-0.18, 0.12, 0.0) * a


## Where a person stands is theirs. They shift, they turn to you, and now and then they take a few steps.
func _feet(dt: float) -> void:
	var step: float = 0.0
	if path != Vector3.INF:
		var d: Vector3 = (path - p.position) * Vector3(1, 0, 1)
		var yaw: float = atan2(d.x, d.z)
		var off: float = absf(angle_difference(p.rotation.y, yaw))
		p.rotation.y = rotate_toward(p.rotation.y, yaw, dt * 3.4)
		if off < 0.7:
			step = minf(1.05 * dt * walk, d.length())
			p.position += d.normalized() * step
		walk = move_toward(walk, 1.0 if off < 0.9 else 0.35, dt * 3.0)
		if d.length() < 0.06:
			path = Vector3.INF
			turn_to = home_yaw if not away else p.rotation.y + r.randf_range(-1.2, 1.2)
	else:
		walk = move_toward(walk, 0.0, dt * 3.0)
		if not is_nan(turn_to):
			p.rotation.y = rotate_toward(p.rotation.y, turn_to, dt * 2.2)
			walk = maxf(walk, 0.3 if absf(angle_difference(p.rotation.y, turn_to)) > 0.15 else 0.0)
			if absf(angle_difference(p.rotation.y, turn_to)) < 0.01:
				turn_to = NAN
	phase += dt * 4.6 * maxf(walk, 0.0)


## Legs, hips and swinging arms. Called after the breathing, so the two add up.
func pose_legs() -> void:
	if not standing():
		return
	var w: float = walk
	var swing: float = sin(phase)
	var shift: float = sin(p.time * 0.23 + lively * 9.0) * 0.02 * (1.0 - w)
	for s: String in ["l", "r"]:
		var k: float = 1.0 if s == "l" else -1.0
		var sw: float = swing * k
		p._bone("thigh_" + s, Vector3(-0.42 * sw * w, 0.0, shift))
		p._bone("shin_" + s, Vector3((0.12 + 0.62 * maxf(0.0, cos(phase) * k)) * w, 0.0, 0.0))
	var i: int = p.bones["hips"]
	p.skel.set_bone_pose_position(i, p.skel.get_bone_rest(i).origin + p.skel.get_bone_global_rest(i).basis.inverse() * Vector3(shift * 0.6, -0.022 * w * absf(swing), 0.0))


func arm(k: String) -> Vector3:
	var v: Vector3 = hands.get(k, Vector3.ZERO)
	if walk > 0.0 and pose in ["stand", "clip"] and k.begins_with("arm"):
		v.x += 0.34 * sin(phase) * walk * (1.0 if k == "arm_l" else -1.0)
	return v


## Looks for a clear bit of floor nearby. `near` is the player: nobody walks off while they're being looked at.
func wander(dt: float, near: Vector3, busy: bool) -> void:
	if not roam or not standing() or p.data.get("still", false) or p.dead:
		return
	if busy:
		path = Vector3.INF
		rest = maxf(rest, 6.0)
		return
	if p.global_position.distance_to(near) < 1.9:
		# Somebody's in the way. Stop and let them come.
		if path != Vector3.INF:
			path = Vector3.INF
		rest = maxf(rest, 3.0)
		return
	if path != Vector3.INF:
		return
	rest -= dt
	if rest > 0.0:
		return
	rest = r.randf_range(9.0, 30.0)
	if away:
		if clear(home, near):
			away = false
			path = home
		return
	for i: int in 6:
		var to: Vector3 = home + Vector3(r.randf_range(-1.0, 1.0), 0.0, r.randf_range(-1.0, 1.0)) * REACH
		if to.distance_to(home) > 0.8 and clear(to, near):
			away = true
			path = to
			return


func clear(to: Vector3, near: Vector3) -> bool:
	var from: Vector3 = p.position
	if (to - near).length() < 1.4:
		return false
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var c: SphereShape3D = SphereShape3D.new()
	c.radius = 0.3
	q.shape = c
	q.collision_mask = 1 | 2 | 8 | 16
	q.exclude = p.solids
	for h: float in [0.42, 1.0]:
		for i: int in 9:
			q.transform = Transform3D(Basis.IDENTITY, from.lerp(to, i / 8.0) + Vector3(0, h, 0))
			for hit: Dictionary in space.intersect_shape(q, 8):
				var o: CollisionObject3D = hit["collider"]
				if not p.is_ancestor_of(o):
					return false
	return true


## Turn to whoever is speaking to you. Seated people only turn their heads.
func face(point: Vector3) -> void:
	if not standing() or p.data.get("still", false):
		return
	var d: Vector3 = point - p.global_position
	var yaw: float = atan2(d.x, d.z)
	path = Vector3.INF
	if absf(angle_difference(p.rotation.y, yaw)) > 0.5:
		turn_to = p.rotation.y + angle_difference(p.rotation.y, yaw) * 0.8
