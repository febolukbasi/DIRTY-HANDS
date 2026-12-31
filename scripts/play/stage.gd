class_name Stage
extends Node
## Plays the player's theory in the real room: lamps down, one cold light, a figure without a face.
## If something doesn't fit, it visibly doesn't, and Silas has to look at it.

var game: Game
var recon: Dictionary
var theory: Dictionary = {}


func run() -> void:
	game.set_mode(Game.Mode.CUT)
	recon = game.case()["recon"]
	await game.hud.fade_to(1.0, 0.6)
	Sound.tension(1.0)
	var lights: Array[Light3D] = []
	for n: Node in game.world.find_children("*", "Light3D", true, false):
		var l: Light3D = n as Light3D
		lights.append(l)
		l.visible = false
	var env: Environment = game.builder.env
	var amb: float = env.ambient_light_energy
	env.ambient_light_energy = amb * 0.45
	var hidden: Array[Person] = []
	for id: String in game.builder.people:
		var p: Person = game.builder.people[id]
		if p.visible and not p.dead:
			p.visible = false
			hidden.append(p)
	var spot: SpotLight3D = SpotLight3D.new()
	spot.light_color = Color("#a9c8da")
	spot.light_energy = 9.0
	spot.spot_range = 12.0
	spot.spot_angle = 26.0
	spot.shadow_enabled = true
	game.world.add_child(spot)
	var cam: Camera3D = game.player.cam
	var cam_back: Transform3D = cam.transform
	var path: Array = recon["paths"][theory["door"]]
	var who: String = recon["figures"].get(theory["who"], theory["who"])
	var ghost: Person = _figure(who)
	ghost.position = Builder.v3(path[0])
	var bad: Array[Dictionary] = Reconstruction.misfits(recon, theory)
	var beats: Array = recon["beats"]
	for b: int in beats.size():
		var bt: Dictionary = beats[b]
		_frame(cam, spot, bt)
		await game.hud.fade_to(0.0, 0.5)
		if b == 0:
			for i: int in range(1, path.size()):
				var to: Vector3 = Builder.v3(path[i])
				var d: float = ghost.position.distance_to(to)
				ghost.look_at_from_position(ghost.position, ghost.position - (to - ghost.position) * Vector3(1, 0, 1), Vector3.UP)
				var tw: Tween = create_tween()
				tw.tween_property(ghost, "position", to, d / 1.7)
				for s: int in int(d / 0.75):
					tw.parallel().tween_callback(Sound.step.bind("stone")).set_delay(s * 0.44)
				await _stride(ghost, tw)
		elif b == 1:
			var i: int = ghost.bones["arm_l" if theory.get("hand", "right") == "left" else "arm_r"]
			var rest: Quaternion = ghost.skel.get_bone_pose_rotation(i)
			var up: Quaternion = rest * Quaternion(Vector3.RIGHT, -2.1)
			var tw: Tween = create_tween()
			tw.tween_method(func(k: float) -> void: ghost.skel.set_bone_pose_rotation(i, rest.slerp(up, k)), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(0.35)
			tw.tween_method(func(k: float) -> void: ghost.skel.set_bone_pose_rotation(i, up.slerp(rest, k)), 0.0, 1.0, 0.13)
			await tw.finished
			Sound.play("put_down", 2.0, 0.6)
			game.player.shake = 0.5
		else:
			var noise: String = (recon.get("sounds", {"warm": "steam", "search": "open"}) as Dictionary).get(theory.get("after", ""), "")
			if noise != "":
				Sound.play(noise)
			await get_tree().create_timer(1.2, false).timeout
		var stuck: bool = false
		for m: Dictionary in bad:
			if int(m["beat"]) != b:
				continue
			stuck = true
			var mark: Array = recon["marks"].get(m["show"], [])
			if not mark.is_empty():
				await game.hud.fade_to(1.0, 0.25)
				_frame(cam, spot, {"cam": mark[0], "look": mark[1]})
				await game.hud.fade_to(0.0, 0.4)
			await _speak(m["text"])
			State.data.jot(m["text"])
		if stuck:
			break
		if b == beats.size() - 1:
			await _speak(recon["fits"]["text"])
			State.apply(recon["fits"].get("do", []))
		await game.hud.fade_to(1.0, 0.35)
	await game.hud.fade_to(1.0, 0.5)
	State.data.clock += 3
	ghost.queue_free()
	spot.queue_free()
	for l: Light3D in lights:
		l.visible = true
	for p: Person in hidden:
		p.visible = true
	env.ambient_light_energy = amb
	cam.transform = cam_back
	game.player.dof(0.0)
	Sound.tension(0.0)
	game.set_mode(Game.Mode.WALK)
	await game.hud.fade_to(0.0, 0.8)
	game.after_change()
	queue_free()


func _speak(t: String) -> void:
	game.hud.say("", t, clampf(2.0 + t.length() * 0.055, 3.0, 11.0))
	while game.hud.sub.text != "":
		if Input.is_action_just_pressed("touch"):
			game.hud.hush()
			game.hud.line_done.emit()
		await get_tree().process_frame


func _frame(cam: Camera3D, spot: SpotLight3D, b: Dictionary) -> void:
	var at: Vector3 = Builder.v3(b["cam"])
	var to: Vector3 = Builder.v3(b["look"])
	cam.global_transform = Transform3D(Basis.looking_at(to - at), at)
	spot.position = to + Vector3(0.7, 2.6, 1.2) if to.y < 2.0 else to + Vector3(0.4, 1.6, 0.8)
	spot.basis = Basis.looking_at(to - spot.position)


func _figure(who: String) -> Person:
	var pose: String = recon["poses"].get(who, "stand")
	var p: Person = Person.new()
	p.ghost = true
	p.setup({"who": who, "pose": pose, "at": [0, 0, 0]})
	game.world.add_child(p)
	p.setup_done = true
	for m: ShaderMaterial in p.mats:
		m.set_shader_parameter("use_flat", true)
		m.set_shader_parameter("flat_col", Vector3(0.028, 0.034, 0.04))
	for e: MeshInstance3D in p.eyes:
		e.visible = false
	return p


## The figure walks like anybody else would.
func _stride(ghost: Person, tw: Tween) -> void:
	var m: Motion = Motion.new(ghost)
	while tw.is_running():
		m.walk = 1.0
		m.phase += get_process_delta_time() * 6.4
		m.pose_legs()
		for s: String in ["arm_l", "arm_r"]:
			ghost._bone(s, m.arm(s))
		await get_tree().process_frame
	m.walk = 0.0
	m.pose_legs()
	for s: String in ["arm_l", "arm_r"]:
		ghost._bone(s, Vector3.ZERO)
