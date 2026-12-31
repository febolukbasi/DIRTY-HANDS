extends Node3D
## Contact sheet of people in motion: res://tests/move.tscn -- --shots out=/path.png
func _ready() -> void:
	var a: Dictionary = {}
	for s: String in OS.get_cmdline_user_args():
		var p: PackedStringArray = s.split("=")
		a[p[0]] = p[1] if p.size() > 1 else ""
	Settings.values.merge({"preset": 0, "fullscreen": false, "upscale": 0}, true)
	Motion.roam = false
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("#8a8478")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("#a09888")
	add_child(we)
	var l: DirectionalLight3D = DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, 35, 0)
	add_child(l)
	var cam: Camera3D = Camera3D.new()
	add_child(cam)
	cam.fov = 13.5
	cam.look_at_from_position(Vector3(0, 1.1, 9.0), Vector3(0, 0.95, 0))
	var list: Array = [["hobb", "stand", 60, 0.0], ["hobb", "stand", 60, 1.6], ["lunn", "cross", 60, 3.1], ["sole", "clasp", 60, 1.6], ["hobb", "stand", 0, -1], ["ketter", "clasp", 0, -2], ["acre", "clasp", 0, -3], ["inez", "pockets", 0, -1]]
	var all: Array[Person] = []
	for i: int in list.size():
		var p: Person = Person.new()
		p.setup({"who": list[i][0], "pose": list[i][1], "at": [0, 0, 0]})
		add_child(p)
		p.position = Vector3(-3.5 + i, 0, 0)
		p.rotation_degrees.y = list[i][2]
		all.append(p)
	# Needs --fixed-fps 60: nothing is drawn until everybody is in position.
	RenderingServer.render_loop_enabled = false
	for f: int in 40:
		for i: int in all.size():
			var m: Motion = all[i].motion
			if m == null:
				continue
			var k: float = list[i][3]
			if k >= 0.0:
				m.walk = 1.0
				m.phase = k
				m.path = Vector3.INF
			else:
				m.hold = 9.0
				m.next_move = 9.0
				if f == 2:
					m._gesture({-1.0: 0, -2.0: 2, -3.0: 0}[k])
		await get_tree().process_frame
	for i: int in all.size():
		var m: Motion = all[i].motion
		for h: String in m.want:
			m.hands[h] = m.want[h]
	RenderingServer.render_loop_enabled = true
	for f: int in 3:
		for i: int in all.size():
			if (list[i][3] as float) >= 0.0:
				all[i].motion.walk = 1.0
				all[i].motion.phase = list[i][3]
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a["out"])
	get_tree().quit()
