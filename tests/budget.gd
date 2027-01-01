extends Node3D
## What each place asks of the graphics card: draw calls, triangles, lights. Needs a real renderer, not --headless.
## godot --path . --resolution 160x90 res://tests/budget.tscn -- --shots part=0 of=4
## Looks from where you walk in, in four directions, and prints the worst.


func _ready() -> void:
	var a: Dictionary = {"part": "0", "of": "1"}
	for s: String in OS.get_cmdline_user_args():
		var p: PackedStringArray = s.split("=")
		a[p[0]] = p[1] if p.size() > 1 else ""
	Settings.values.merge({"preset": 2, "fullscreen": false, "upscale": 0, "dynamic": false, "vsync": false}, true)
	Settings.apply()
	# Counts stay the same with tiny shadow maps and no smoothing, and it's a hundred times quicker without a card.
	get_viewport().positional_shadow_atlas_size = 256
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().use_taa = false
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
	State.new_game()
	var names: Array = DB.scenes.keys()
	names.sort()
	if a.has("only"):
		names = Array((a["only"] as String).split(","))
	var cam: Camera3D = Camera3D.new()
	cam.near = 0.03
	cam.fov = 68.0
	add_child(cam)
	cam.current = true
	for i: int in names.size():
		if i % int(a["of"]) != int(a["part"]):
			continue
		var b: Builder = Builder.new()
		var d: Dictionary = DB.scenes[names[i]]
		var w: Node3D = b.build(d, State.data)
		add_child(w)
		var t0: int = Time.get_ticks_msec()
		b.dress(d, names[i])
		b.quality(2)
		# The counts don't depend on these, and they're slow without a graphics card.
		b.env.sdfgi_enabled = false
		b.env.ssr_enabled = false
		b.env.ssil_enabled = false
		b.env.ssao_enabled = false
		b.env.volumetric_fog_enabled = false
		for n: Node in w.find_children("*", "ReflectionProbe", true, false):
			(n as Node3D).visible = false
		var sp: Array = d["spawn"]["at"]
		cam.position = Vector3(sp[0], sp[1] + 1.65, sp[2])
		var worst: Array[int] = [0, 0, 0, 0]
		for q: int in 4:
			cam.rotation.y = TAU / 4 * q
			b.shade(1.0, cam.position)
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var r: RID = get_viewport().get_viewport_rid()
			var got: Array[int] = []
			for t: RenderingServer.ViewportRenderInfoType in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
				got.append(RenderingServer.viewport_get_render_info(r, t, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
				got.append(RenderingServer.viewport_get_render_info(r, t, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
			for k: int in 4:
				worst[k] = maxi(worst[k], got[k])
		var shade: int = 0
		var lit: int = 0
		for n: Node in w.find_children("*", "Light3D", true, false):
			lit += 1
			shade += 1 if (n as Light3D).shadow_enabled else 0
		print("BUDGET %-18s calls %5d  tris %4dk  shadow calls %5d  shadow tris %5dk  lights %2d  casting %2d  card %4d MB  ms %d" % [names[i], worst[0], worst[1] / 1000, worst[2], worst[3] / 1000, lit, shade, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, Time.get_ticks_msec() - t0])
		w.queue_free()
		await get_tree().process_frame
	OS.kill(OS.get_process_id())  # shortcut: software Vulkan hangs on the way out, drop it when quit() works here
