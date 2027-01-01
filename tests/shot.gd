extends Node3D
## Camera shots through a real renderer. godot --path . res://tests/shot.tscn -- --shots scene=parlor out=/tmp/a.png cam=x,y,z look=x,y,z fov=60 frames=40 flags=a,b


func _ready() -> void:
	var a: Dictionary = {}
	for s: String in OS.get_cmdline_user_args():
		var p: PackedStringArray = s.split("=")
		a[p[0]] = p[1] if p.size() > 1 else ""
	Settings.values["preset"] = int(a.get("preset", "2"))
	Settings.values["fullscreen"] = false
	Settings.apply()
	print("start ", Time.get_ticks_msec())
	State.new_game()
	State.data.begin_case(a.get("case", "opening"), DB.cases[a.get("case", "opening")])
	for f: String in (a.get("flags", "") as String).split(",", false):
		State.data.flags[f] = true
	if a.has("clock"):
		State.data.clock = Rules.parse_time((a["clock"] as String).replace(".", ":"))
	var b: Builder = Builder.new()
	var sd: Dictionary = DB.scenes.get(a["scene"], {})
	if a["scene"] == "studio":
		# people=vera:sit_low,inez:pockets in a row, neutral light
		var list: Array = []
		var i: int = 0
		for q: String in (a["people"] as String).split(","):
			list.append({"who": q.split(":")[0], "pose": q.split(":")[1], "at": [i * 0.8, 0, 0], "yaw": 0})
			i += 1
		sd = {"env": {"sky": "#20262b", "ambient": "#5a6a75", "ambient_energy": 0.6, "fog": 0.0}, "people": list, "lights": [
			{"type": "spot", "at": [-1.8, 2.6, 2.6], "to": [i * 0.4 - 0.4, 1.3, 0], "color": "#ffd2a0", "energy": 7, "range": 9, "angle": 45, "shadow": true, "fog": 0},
			{"type": "spot", "at": [i * 0.8 + 1.6, 2.0, 1.2], "to": [i * 0.4 - 0.4, 1.3, 0], "color": "#9cc4dd", "energy": 3, "range": 9, "angle": 45, "fog": 0}]}
	add_child(b.build(sd, State.data))
	if not OS.get_cmdline_user_args().has("bare"):
		b.dress(sd, a["scene"])
	print("built ", Time.get_ticks_msec())
	if a.has("noprobe"):
		for pn: Node in find_children("*", "ReflectionProbe", true, false):
			(pn as ReflectionProbe).visible = false
	var shots: PackedStringArray = (a["cam"] as String).split(";")
	var cam: Camera3D = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.near = 0.03
	if a.has("film"):
		var cl: CanvasLayer = CanvasLayer.new()
		var cr: ColorRect = ColorRect.new()
		cr.set_anchors_preset(Control.PRESET_FULL_RECT)
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = load("res://assets/shaders/film.gdshader")
		cr.material = m
		cl.add_child(cr)
		add_child(cl)
	var n: int = 0
	for s: String in shots:
		var v: PackedFloat64Array = s.split_floats(",")
		cam.position = Vector3(v[0], v[1], v[2])
		cam.look_at(Vector3(v[3], v[4], v[5]))
		cam.fov = v[6] if v.size() > 6 else 60.0
		for id: String in b.people:
			(b.people[id] as Person).target = cam.position
			(b.people[id] as Person).attention = 1.0
		var t0: int = Time.get_ticks_msec()
		for i: int in int(a.get("frames", "24")):
			b.tick(Time.get_ticks_msec() * 0.001, State.data)
			await get_tree().process_frame
			if i < 3:
				print("frame ", i, " ", Time.get_ticks_msec())
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a["out"], n])
		print("shot ", n, " ", Time.get_ticks_msec() - t0, "ms")
		n += 1
	OS.kill(OS.get_process_id())  # shortcut: software Vulkan hangs on the way out, drop it when quit() works here
