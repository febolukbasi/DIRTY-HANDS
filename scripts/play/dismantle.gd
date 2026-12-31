class_name Dismantle
extends RefCounted
## Takes a prop apart, piece by piece. Data: x.parts = {node: {"name","screws","hits","glass","inside":{...}}}.
## Unscrewing is slow and quiet. Force is fast, loud, and leaves a photograph waiting to be taken.

var game: Game
var prop: Prop
var aimed_part: String = ""
var force: Dictionary = {}


func parts() -> Dictionary:
	return prop.info.get("parts", {})


static func flag(p: Prop, part: String) -> String:
	return "off_%s_%s" % [p.id(), part]


func is_off(part: String) -> bool:
	return State.data.flags.has(flag(prop, part))


func part_at(collider: Object) -> String:
	var n: Node = collider as Node
	while n != null and n != prop:
		if parts().has(String(n.name)):
			return n.name
		n = n.get_parent()
	return ""


func unscrew() -> void:
	var d: Dictionary = parts().get(aimed_part, {})
	if d.is_empty() or is_off(aimed_part):
		return
	if d.get("glass", false):
		game.hud.say("silas", "It's glass. There's nothing to unscrew. That's rather the point of glass.")
		return
	State.data.clock += int(d.get("screws", 2))
	Sound.play("pin_set", -4.0, 0.7)
	game.hands.arms.reach(game.hands.last_point)
	_come_off(d, 0.35)


func hit() -> void:
	var d: Dictionary = parts().get(aimed_part, {})
	if d.is_empty() or is_off(aimed_part):
		return
	var n: int = int(force.get(aimed_part, 0)) + 1
	force[aimed_part] = n
	game.hands.arms.swing(game.hands.last_point, "crowbar")
	game.player.shake = 1.0
	var st: StateData = State.data
	st.vars["smashed_" + prop.id()] = st.num("smashed_" + prop.id()) + 1
	if d.get("glass", false):
		Sound.play("glass")
		if n == 1 and int(d.get("hits", 2)) > 1:
			_crack()
			return
		_shards()
		_remove(d)
		return
	Sound.play("metal_big" if n % 2 == 0 else "metal_hit")
	dent(node(aimed_part), game.hands.last_point, 0.24, 0.05)
	if n >= int(d.get("hits", 3)):
		_come_off(d, 2.6)
	var w: Dictionary = prop.info.get("wrecked", {})
	if not w.is_empty() and st.num("smashed_" + prop.id()) >= float(w["at"]) and not st.flags.has(w["flag"]):
		State.apply(["set " + str(w["flag"])] + (w.get("do", []) as Array))
		if w.has("say"):
			game.say_raw(w["say"])


func node(part: String) -> MeshInstance3D:
	var n: Node = prop.model.find_child(part, true, false)
	if n is MeshInstance3D:
		return n as MeshInstance3D
	if n != null:
		for c: Node in n.find_children("*", "MeshInstance3D", true, false):
			return c as MeshInstance3D
	return null


func _remove(d: Dictionary) -> void:
	State.data.flags[flag(prop, aimed_part)] = true
	refresh(prop, State.data)
	if d.has("inside") and Rules.check((d["inside"] as Dictionary).get("when"), State.data):
		var i: Dictionary = d["inside"]
		State.apply(i.get("do", []))
		if i.has("note") and State.data.write_note(i["note"]):
			game.hud.write(DB.note_text(i["note"]))
		if i.has("say"):
			game.say_raw(i["say"])
	aimed_part = ""
	game.after_change()


## The panel becomes a loose, heavy thing.
func _come_off(d: Dictionary, push: float) -> void:
	var src: MeshInstance3D = node(aimed_part)
	if src != null:
		var rb: RigidBody3D = RigidBody3D.new()
		var cs: CollisionShape3D = CollisionShape3D.new()
		var bx: BoxShape3D = BoxShape3D.new()
		var ab: AABB = src.get_aabb()
		bx.size = ab.size.max(Vector3.ONE * 0.03)
		cs.shape = bx
		rb.add_child(cs)
		var vis: MeshInstance3D = src.duplicate(0) as MeshInstance3D
		for c: Node in vis.get_children():
			vis.remove_child(c)
			c.free()
		vis.transform = Transform3D(Basis.IDENTITY, -ab.get_center())
		rb.add_child(vis)
		rb.mass = 14.0
		rb.collision_layer = 0
		rb.collision_mask = 1
		game.world.add_child(rb)
		var xf: Transform3D = src.global_transform
		rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf * ab.get_center())
		var out: Vector3 = (rb.global_position - prop.global_position) * Vector3(1, 0, 1)
		rb.add_collision_exception_with(game.player)
		rb.apply_central_impulse((out.normalized() * push + Vector3.UP * push * 0.4) * rb.mass)
		rb.apply_torque_impulse(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * push * 5.0)
	Sound.play("panel_off", -3.0 if push > 1.0 else -10.0)
	_remove(d)


func _crack() -> void:
	var m: MeshInstance3D = node(aimed_part)
	if m == null:
		return
	var sm: StandardMaterial3D = StandardMaterial3D.new()
	sm.albedo_color = Color(0.75, 0.82, 0.85, 0.55)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.roughness = 0.4
	var fn: FastNoiseLite = FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_CELLULAR
	fn.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	fn.frequency = 0.03
	var nt: NoiseTexture2D = NoiseTexture2D.new()
	nt.noise = fn
	nt.as_normal_map = true
	nt.bump_strength = 22.0
	sm.normal_enabled = true
	sm.normal_texture = nt
	sm.uv1_triplanar = true
	m.material_override = sm


func _shards() -> void:
	var m: MeshInstance3D = node(aimed_part)
	if m == null:
		return
	var p: CPUParticles3D = CPUParticles3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = Vector3(0.022, 0.016, 0.003)
	b.material = Mats.surface("glass_clear", false, false)
	p.mesh = b
	p.amount = 90
	p.one_shot = true
	p.explosiveness = 0.96
	p.lifetime = 1.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = m.get_aabb().size * 0.45
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.4
	p.angular_velocity_max = 500.0
	game.world.add_child(p)
	p.global_transform = Transform3D(m.global_transform.basis.orthonormalized(), m.global_transform * m.get_aabb().get_center())
	p.emitting = true
	p.finished.connect(p.queue_free)


## Pushes the metal in around a point. Works on any mesh.
static func dent(mi: MeshInstance3D, point: Vector3, radius: float, depth: float) -> void:
	if mi == null or mi.mesh == null:
		return
	var src: Mesh = mi.mesh
	var out: ArrayMesh = ArrayMesh.new()
	var local: Vector3 = mi.global_transform.affine_inverse() * point
	var inward: Vector3 = (src.get_aabb().get_center() - local)
	inward = Vector3(signf(inward.x), 0, 0) if absf(inward.x) > absf(inward.z) else Vector3(0, 0, signf(inward.z))
	for s: int in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i: int in v.size():
			var d: float = v[i].distance_to(local) / radius
			if d < 1.0:
				var k: float = (1.0 - d * d) * (1.0 - d * d)
				v[i] += (inward * depth + Vector3(sin(v[i].y * 60.0), cos(v[i].z * 71.0), sin(v[i].x * 53.0)) * depth * 0.16) * k
		arr[Mesh.ARRAY_VERTEX] = v
		var tool_: SurfaceTool = SurfaceTool.new()
		tool_.create_from_arrays(arr)
		tool_.generate_normals()
		out = tool_.commit(out)
		out.surface_set_material(s, src.surface_get_material(s))
	mi.mesh = out


static func refresh(p: Prop, st: StateData) -> void:
	if p.model == null:
		return
	for k: String in p.info.get("parts", {}):
		if st.flags.has(flag(p, k)):
			var n: Node3D = p.model.find_child(k, true, false) as Node3D
			if n != null:
				n.visible = false
				for c: Node in n.find_children("*", "CollisionShape3D", true, false):
					(c as CollisionShape3D).disabled = true
