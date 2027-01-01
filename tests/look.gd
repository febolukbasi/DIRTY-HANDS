extends Node
## Pictures of the real game screens: res://tests/look.tscn -- --shots part=title|talk|book|court|recon out=/path

var g: Game


func snap(n: String, frames: int = 4) -> void:
	for i: int in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(n)
	print("shot ", n)


func _ready() -> void:
	var a: Dictionary = {}
	for s: String in OS.get_cmdline_user_args():
		var p: PackedStringArray = s.split("=")
		a[p[0]] = p[1] if p.size() > 1 else ""
	Settings.values.merge({"preset": int(a.get("preset", "0")), "fullscreen": false, "upscale": 0, "dynamic": false}, true)
	g = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Game
	add_child(g)
	if a["part"] == "title":
		await snap(a["out"], 5)
		get_tree().quit()
		return
	State.new_game()
	var c: String = a.get("case", "house_arrest")
	State.data.begin_case(c, DB.cases[c])
	g._connect()
	for e: String in (a.get("do", "") as String).split(",", false):
		State.apply(e.replace("+", " "))
	g.pages.close()
	g.enter(a["scene"])
	while g.busy or g.mode not in [Game.Mode.WALK, Game.Mode.DRIVE]:
		await get_tree().process_frame
	g.hud.fade.color.a = 0.0
	g.hud.hint.text = ""
	match a["part"]:
		"talk":
			# Stand where a player would: in front, within reach.
			var pp: Person = g.builder.people[a["who"]]
			g.player.place(pp.global_position + pp.global_basis.z * 1.6 + pp.global_basis.x * 0.4, 0.0)
			g.hud.fade.visible = false
			g.talk_ui.start(a["who"])
			g.talk_ui.t = 1.0
			g.player.cam.fov = 36.0
			g.hud.bar_amt = 1.0
			if a.has("menu"):
				g.talk_ui.queue.clear()
				g.talk_ui._next()
			g.hud.reveal = 999.0
			await snap(a["out"], 5)
		"book":
			g.notebook.open()
			for k: String in (a.get("tick", "") as String).split(",", false):
				g.notebook._tick(k)
			await snap(a["out"], 4)
		"hold":
			if a.has("from"):
				var f: PackedFloat64Array = (a["from"] as String).split_floats(",")
				g.player.place(Vector3(f[0], 0, f[1]), 0.0)
				g.player.cam.look_at(g.builder.props[a["who"]].global_position)
			g.hands.pick(g.builder.props[a["who"]])
			g.hands.t = 1.0
			g.hud.reveal = 999.0
			await snap(a["out"], 5)
		"lives":
			g.hud.fade.visible = false
			for w: String in ["nell", "teddy", "gus"]:
				State.data.flags["met_" + w] = true
			Lives.write(State.data, "nell", Lives.offers("nell")[0][1], Lives.offers("nell")[1][2])
			g.pages.people()
			if a.has("book"):
				await snap(a["out"] + "_people.png", 3)
				g.pages.sum_up("teddy", "")
				await snap(a["out"] + "_sum.png", 3)
			State.data.outcomes = {"opening": "saved", "ninth_time": "collapse"}
			g.pages.recap()
			await snap(a["out"] + "_recap.png", 3)
			g.pages.letters()
			await snap(a["out"] + "_letters.png", 3)
		"flow":
			g.hud.fade.visible = false
			for n: String in ["h_dog", "h_steam", "h_crumbs", "h_wound"]:
				State.data.write_note(n)
			State.data.beliefs["stranger"] = "known"
			g.notebook.open()
			await snap(a["out"] + "_1book.png", 3)
			g.notebook.close()
			g.pages.manual(g.pages._resume)
			await snap(a["out"] + "_2how.png", 3)
			g.pages.close()
			g.set_mode(Game.Mode.WALK)
			g.hud.scribble_t = 0.0
			g.hud.hint.text = Tutor.text("touch")
			g.hud.name_it("Nell Farrow")
			await snap(a["out"] + "_3walk.png", 3)
		"glare":
			# Is it the shine or the brightness? One picture each.
			g.hud.fade.visible = false
			g.player.place(g.player.global_position, float(a.get("yaw", "0")))
			await snap(a["out"] + "_0all.png", 2)
			var spots: Array[Node] = g.world.find_children("*", "SpotLight3D", true, false)
			for n: Node in spots:
				(n as Light3D).light_specular = 0.0
			await snap(a["out"] + "_1noshine.png", 2)
			for n: Node in spots:
				(n as Light3D).light_specular = 0.35
				(n as Light3D).light_energy *= 0.35
			await snap(a["out"] + "_2dimmer.png", 2)
		"arms":
			# Every pose of Silas's hands, one picture each: out_name.png
			var ar: Arms = g.hands.arms
			g.hud.fade.visible = false
			g.player.place(g.player.global_position, float(a.get("yaw", "0")))
			var at: Vector3 = g.player.cam.global_position - g.player.cam.global_basis.z * 0.75
			for k: String in (a.get("which", "write,reach,knock,swing,hold,lock") as String).split(","):
				var secs: float = 0.75
				match k:
					"write": ar.write()
					"reach": ar.reach(at)
					"knock":
						ar.knock(at)
						secs = 0.5
					"swing":
						ar.swing(at, "crowbar")
						secs = 0.09
					"hit":
						ar.swing(at, "crowbar")
						secs = 0.2
					"lock":
						g.hands.pick(g.builder.props[a["who"]])
						g.hands._lock({"pins": 4, "do": []})
					"saw", "saw2":
						if k == "saw":
							g.hands.pick(g.builder.props[a["who"]])
							g.hands._saw({})
						var sw: SawWork = g.hands.work as SawWork
						sw.side = -0.9 if k == "saw" else 0.9
						sw.depth = 0.4
						await get_tree().process_frame
					"feel":
						g.hands.pick(g.builder.props[a["who"]])
						g.hands._reach({})
						var rw: ReachWork = g.hands.work as ReachWork
						rw.move(rw.lumps[1]["p"])
						g.say_raw(rw.lumps[1]["say"])
						await get_tree().process_frame
					"wheel":
						var car: Prop = g.builder.props["my_car"]
						var dr: Drive = Drive.new()
						g.world.add_child(dr)
						dr.start(g, car)
						await get_tree().process_frame
						await get_tree().process_frame
					_:
						g.hands.drop(true)
						g.hands.pick(g.builder.props[k])
						g.hands.t = 1.0
						g.hands.hold_process(0.01)
						if a.has("jot"):
							ar.write()
				for f: int in int(secs * 60.0):
					ar.tick(1.0 / 60.0)
				g.hud.reveal = 999.0
				await snap("%s_%s.png" % [a["out"], k], 2)
				ar.calm()
		"drive":
			g.hands.held = g.builder.props["my_car"]
			var d: Drive = Drive.new()
			g.world.add_child(d)
			var c2: Prop = g.hands.held
			g.hands.held = null
			d.start(g, c2)
			await snap(a["out"], 5)
		"road":
			# From the driver's seat at a few crossings, and once from outside.
			g.hud.fade.visible = false
			var rd: Road = g.world.find_children("*", "Road", true, false)[0] as Road
			var way: Array[Vector2i] = rd.plan.route(rd.plan.from, rd.plan.goal)
			for i: int in [0, 1, way.size() - 2]:
				var ahead: Vector2i = way[i + 1] - way[i]
				var f: Vector3 = Vector3(ahead.x, 0, ahead.y)
				rd.drive.car.global_transform = Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), rd.plan.centre(way[i]) + Vector3(f.z, 0, -f.x) * 1.8 - f * 3.0)
				if i == 1:
					rd.drive.look = Vector2(1.25, 0.0)
				await snap(a["out"] + "_%d.png" % i, 40 if i == 1 else 4)
				rd.drive.look = Vector2.ZERO
		"recon":
			var sg: Stage = Stage.new()
			sg.game = g
			sg.theory = (g.case()["recon"]["truth"] as Dictionary).duplicate()
			g.add_child(sg)
			sg.run()
			await get_tree().create_timer(float(a.get("wait", "3"))).timeout
			await snap(a["out"], 1)
		"chess":
			var ct: ChessTable = ChessTable.new()
			State.data.flags["chess_log"] = "e4 e5 Nf3 Nc6 Bc4 h6 d3 Nf6"
			State.data.flags["chess_fen"] = "r1bqkb1r/pppp1pp1/2n2n1p/4p3/2B1P3/3P1N2/PPP2PPP/RNBQK2R w KQkq - 1 5"
			ct.start(g)
			while ct.busy:
				await get_tree().process_frame
			ct.touch(5 + 32)
			await get_tree().create_timer(1.0).timeout
			await snap(a["out"], 4)
		"room":
			var q: PackedFloat64Array = (a["cam"] as String).split_floats(",")
			g.player.set_physics_process(false)
			g.set_process(false)
			g.player.cam.look_at_from_position(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]))
			g.player.cam.fov = q[6]
			await snap(a["out"], 5)
		"pause":
			g.menu.stop()
			await snap(a["out"], 4)
		"court":
			g.pages.hearing()
			await snap(a["out"], 4)
	get_tree().quit()
