class_name Perf
extends CanvasLayer
## Keeps play smooth: lowers 3D resolution a little before frames are dropped, shows the frame rate, runs the benchmark.

const LOW: float = 0.5

var game: Game
var label: Label
var hold: float = 3.0
var gpu: float = 0.0
var cpu: float = 0.0
var scale_now: float = 1.0
var measuring: bool = false
var text_t: float = 0.0
## Effects given up in this place (see Builder.ease), and the place they were given up in.
var eased: int = 0
var place: Builder
const MOST_EASED: int = 4


func _ready() -> void:
	layer = 20
	label = Look.label("", 18, "type", Color("#ffb46b"))
	label.position = Vector2(14, 10)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	add_child(label)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Settings.changed.connect(_reset)
	_reset()


func ceiling() -> float:
	return [1.0, 0.67, 0.59, 0.5][int(Settings.g("upscale"))]


func _reset() -> void:
	scale_now = ceiling()
	eased = 0
	hold = 3.0
	label.visible = Settings.g("show_fps")


## Pure rule, so it can be tested without a graphics card.
static func next_scale(now: float, top: float, ms: float, budget: float) -> float:
	if ms > budget * 0.94:
		return maxf(minf(LOW, top), now - (0.12 if ms > budget * 1.3 else 0.06))
	if ms < budget * 0.62:
		return minf(top, now + 0.05)
	return now


## Only once the 3D size can't go any lower, and never back up until the next place: effects that come and go are worse than none.
static func next_ease(now: int, scale: float, top: float, ms: float, budget: float) -> int:
	return mini(now + 1, MOST_EASED) if ms > budget * 0.94 and scale <= minf(LOW, top) + 0.001 else now


func _process(dt: float) -> void:
	var real: float = dt / maxf(Engine.time_scale, 0.01)
	var rid: RID = get_viewport().get_viewport_rid()
	gpu = lerpf(gpu, RenderingServer.viewport_get_measured_render_time_gpu(rid), 0.08)
	cpu = lerpf(cpu, RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu(), 0.08)
	text_t -= real
	if label.visible and text_t < 0.0:
		text_t = 0.4
		label.text = "%d fps   gpu %.1f ms   cpu %.1f ms   3D at %d%%%s" % [Engine.get_frames_per_second(), gpu, cpu, int(scale_now * 100), "   effects off: %d" % eased if eased > 0 else ""]
	if game.builder != place:
		# A new place gets one effect back, in case it's a lighter one.
		place = game.builder
		eased = maxi(eased - 1, 0)
		hold = 3.0
		if place != null and eased > 0:
			place.ease(int(Settings.g("preset")), eased)
	hold -= real
	if hold > 0.0 or measuring or not Settings.g("dynamic") or gpu <= 0.0:
		return
	var cap: int = Settings.g("fps_cap")
	var budget: float = 1000.0 / float(cap if cap > 0 else 60)
	var give: int = next_ease(eased, scale_now, ceiling(), gpu, budget)
	if give != eased and place != null:
		eased = give
		place.ease(int(Settings.g("preset")), eased)
		hold = 2.0
		return
	var want: float = next_scale(scale_now, ceiling(), gpu, budget)
	# Changing size reallocates buffers, so do it rarely; go down quickly, come back slowly.
	hold = 1.5 if want < scale_now else 5.0
	if not is_equal_approx(want, scale_now):
		scale_now = want
		get_viewport().scaling_3d_scale = want


## One slow turn where you stand. Writes user://benchmark.txt.
func benchmark() -> String:
	measuring = true
	var was: float = game.player.yaw
	var times: Array[float] = []
	var vs: DisplayServer.VSyncMode = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var fps: int = Engine.max_fps
	Engine.max_fps = 0
	var t: float = 0.0
	var last: int = Time.get_ticks_usec()
	while t < 12.0:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		var d: float = (now - last) / 1000000.0
		last = now
		t += d
		game.player.yaw = was + TAU * t / 12.0
		game.player._aim()
		if t > 1.0:
			times.append(d * 1000.0)
	DisplayServer.window_set_vsync_mode(vs)
	Engine.max_fps = fps
	game.player.yaw = was
	game.player._aim()
	measuring = false
	times.sort()
	var sum: float = 0.0
	for x: float in times:
		sum += x
	var worst: float = times[int(times.size() * 0.99)]
	var out: String = "%s, %s, %s at %dx%d, 3D at %d%%, %d effects off: average %d fps, slowest 1%% %d fps, longest frame %.0f ms" % [RenderingServer.get_video_adapter_name(), State.data.scene_id, Settings.PRESETS[int(Settings.g("preset"))], get_window().size.x, get_window().size.y, int(scale_now * 100), eased, int(1000.0 * times.size() / sum), int(1000.0 / worst), times[-1]]
	var f: FileAccess = FileAccess.open("user://benchmark.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://benchmark.txt") else FileAccess.WRITE)
	f.seek_end()
	f.store_line(out)
	return out
