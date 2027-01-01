extends Node
## Autoload "Settings": player options, stored in user://settings.cfg.

signal changed

const PATH: String = "user://settings.cfg"
const PRESETS: PackedStringArray = ["Low", "Medium", "High", "Ultra"]

var values: Dictionary = {
	"preset": 2, "upscale": 1, "dynamic": true, "show_fps": false, "vsync": true, "fullscreen": true, "fps_cap": 0,
	"grain": true, "blur": true, "sway": true, "gore": 1, "text_scale": 1.0, "subtitles": true,
	"readable_font": false, "sens": 1.0, "invert_y": false, "fov": 68.0,
	"difficulty": 1, "vol_master": 0.35, "vol_music": 0.7, "vol_fx": 0.9, "vol_voice": 1.0, "hold_focus": true, "tips": true, "names": true,
}


func _ready() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k: String in values:
			values[k] = cfg.get_value("options", k, values[k])
		# The first version started far too loud. Anyone still on that untouched value gets the quiet one.
		if not cfg.has_section_key("options", "quiet_start") and is_equal_approx(values["vol_master"], 0.9):
			values["vol_master"] = 0.35
	apply.call_deferred()


func g(k: String) -> Variant:
	if k == "difficulty" and State.replaying():
		return 2
	return values[k]


func put(k: String, v: Variant) -> void:
	values[k] = v
	var cfg: ConfigFile = ConfigFile.new()
	for key: String in values:
		cfg.set_value("options", key, values[key])
	cfg.set_value("options", "quiet_start", true)
	cfg.save(PATH)
	apply()


## 0 relaxed, 1 detective, 2 unforgiving
func clock_rate() -> float:
	return [0.55, 1.0, 1.35][int(g("difficulty"))] * (1.25 if State.replaying() else 1.0)


func apply() -> void:
	changed.emit()
	if DisplayServer.get_name() == "headless":
		return
	var vp: Viewport = get_viewport()
	var p: int = values["preset"]
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][p]
	vp.positional_shadow_atlas_size = [1024, 2048, 4096, 8192][p]
	# 0 native+TAA, 1 FSR2 quality, 2 FSR2 balanced, 3 FSR2 performance
	var u: int = values["upscale"]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if u > 0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = [1.0, 0.67, 0.59, 0.5][u]
	vp.use_taa = u == 0 and p >= 1
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if p == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.positional_soft_shadow_filter_set_quality([1, 2, 3, 4][p])
	RenderingServer.directional_soft_shadow_filter_set_quality([1, 2, 3, 4][p])
	RenderingServer.environment_set_volumetric_fog_volume_size([48, 64, 96, 128][p], [48, 64, 64, 128][p])
	RenderingServer.sub_surface_scattering_set_quality([0, 1, 2, 3][p])
	RenderingServer.gi_set_use_half_resolution(p < 3)
	# Contact shadows and bounce at half size: hard to see, half the price.
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][p], p < 3, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality([RenderingServer.ENV_SSIL_QUALITY_LOW, RenderingServer.ENV_SSIL_QUALITY_LOW, RenderingServer.ENV_SSIL_QUALITY_MEDIUM, RenderingServer.ENV_SSIL_QUALITY_HIGH][p], p < 3, 0.5, 4, 50.0, 300.0)
	Engine.max_fps = values["fps_cap"]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values["vsync"] else DisplayServer.VSYNC_DISABLED)
	if not OS.has_feature("editor") and not OS.get_cmdline_user_args().has("--shots"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED)
	for bus: Array in [["Master", "vol_master"], ["Music", "vol_music"], ["FX", "vol_fx"], ["Voice", "vol_voice"]]:
		var i: int = AudioServer.get_bus_index(bus[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, values[bus[1]])))


## "[[all of it~~the calendar on the wall]]": the second half is for people who've turned the gore down.
func gory(line: String) -> String:
	return RegEx.create_from_string("\\[\\[(.*?)~~(.*?)\\]\\]").sub(line, "$%d" % (1 if int(g("gore")) == 1 else 2), true)
