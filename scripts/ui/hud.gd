class_name Hud
extends CanvasLayer
## Always-on layer: the dot, subtitles, the scribble that shows you wrote something, fades.

signal line_done
signal wrote

var dot: Control
var dot_open: float = 0.0
var touchable: bool = false
var sub: Label
var speaker: Label
var sub_box: VBoxContainer
var scribble: PanelContainer
var scribble_label: Label
var fade: ColorRect
var card: Label
var hint: Label
var named: Label
var bars: Array[ColorRect] = []
var bar_amt: float = 0.0
var bar_goal: float = 0.0
var film: ShaderMaterial
var cursor_mode: bool = false
var cursor: Vector2 = Vector2.ZERO
var timer: float = 0.0
var reveal: float = 0.0
var scribble_t: float = 0.0
var scribble_for: float = 3.4


func _ready() -> void:
	layer = 5
	var fl: CanvasLayer = CanvasLayer.new()
	fl.layer = 1
	add_child(fl)
	var fr: ColorRect = ColorRect.new()
	fr.set_anchors_preset(Control.PRESET_FULL_RECT)
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film = ShaderMaterial.new()
	film.shader = load("res://assets/shaders/film.gdshader")
	fr.material = film
	fl.add_child(fr)
	for i: int in 2:
		var b: ColorRect = ColorRect.new()
		b.color = Color("#060708")
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		add_child(b)
		bars.append(b)
	dot = Control.new()
	dot.set_anchors_preset(Control.PRESET_FULL_RECT)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.draw.connect(_draw_dot)
	add_child(dot)
	sub_box = VBoxContainer.new()
	sub_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sub_box.offset_left = 380
	sub_box.offset_right = -380
	sub_box.offset_top = -190
	sub_box.offset_bottom = -64
	sub_box.alignment = BoxContainer.ALIGNMENT_END
	sub_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sub_box)
	speaker = Look.label("", 21, "type", Color("#c9a468"))
	speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub = Look.label("", 32, "book", Color("#f0e8d6"), 600)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for l: Label in [speaker, sub]:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 2)
		l.add_theme_constant_override("shadow_outline_size", 7)
		sub_box.add_child(l)
	scribble = Look.paper("Scribble")
	scribble.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	scribble.rotation_degrees = -2.4
	scribble.modulate.a = 0.0
	scribble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scribble_label = Look.label("", 30, "hand", Look.INK, 400)
	scribble.add_child(scribble_label)
	add_child(scribble)
	named = Look.label("", 21, "type", Color(0.93, 0.89, 0.8, 0.85))
	named.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	named.offset_left = -500
	named.offset_right = 500
	named.offset_top = 22
	named.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	named.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(named)
	hint = Look.label("", 24, "type", Color(0.95, 0.91, 0.82, 0.92))
	for l: Label in [hint, named]:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_constant_override("shadow_outline_size", 7)
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hint.offset_top = 26
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	fade = ColorRect.new()
	fade.color = Color("#040506")
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	card = Look.label("", 34, "type", Look.PAPER, 1000)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.offset_left = 360
	card.offset_right = -360
	card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.modulate.a = 0.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	Settings.changed.connect(_settings)
	_settings()


func _settings() -> void:
	film.set_shader_parameter("grain", 0.035 if Settings.g("grain") else 0.0)
	film.set_shader_parameter("paint", 0.35 if int(Settings.g("preset")) > 0 else 0.0)
	sub.add_theme_font_size_override("font_size", Look.size(32))
	speaker.add_theme_font_size_override("font_size", Look.size(21))
	scribble_label.add_theme_font_size_override("font_size", Look.size(30))


func _draw_dot() -> void:
	var c: Vector2 = cursor if cursor_mode else dot.size / 2
	var r: float = 2.4 + dot_open * 1.6
	dot.draw_circle(c, r + 1.2, Color(0, 0, 0, 0.45))
	dot.draw_circle(c, r, Color(0.95, 0.9, 0.8, 0.55 + 0.35 * dot_open))


## Shows a line. Voice files, if added later, set the length; otherwise reading speed does.
func say(who: String, text: String, hold: float = 0.0) -> float:
	speaker.text = DB.person_name(who).to_upper() if who not in ["", "silas"] else ("SILAS" if who == "silas" else "")
	sub.text = text
	sub.visible_ratio = 0.0
	reveal = 0.0
	timer = hold if hold > 0.0 else clampf(1.3 + text.length() * 0.052, 1.8, 9.0)
	return timer


func name_it(t: String) -> void:
	if named.text != t:
		named.text = t


func hush() -> void:
	sub.text = ""
	speaker.text = ""
	timer = 0.0


var wrote_at: int = -1


func write(text: String) -> void:
	# Two things found at once share the page.
	if Engine.get_process_frames() == wrote_at and scribble_label.text != text:
		text = scribble_label.text + "\n" + text
	wrote_at = Engine.get_process_frames()
	scribble_label.text = text
	scribble.reset_size()
	scribble_for = maxf(3.4, text.length() / 18.0)
	scribble_t = scribble_for
	wrote.emit()
	Sound.play("scribble", -8.0)


func _process(dt: float) -> void:
	var real: float = dt / maxf(Engine.time_scale, 0.01)
	dot_open = lerpf(dot_open, 1.0 if touchable else 0.0, 1.0 - exp(-real * 14.0))
	dot.queue_redraw()
	if sub.text != "":
		reveal += real * 46.0
		sub.visible_characters = int(reveal)
		timer -= real
		if timer <= 0.0:
			hush()
			line_done.emit()
	bar_amt = lerpf(bar_amt, bar_goal, 1.0 - exp(-real * 5.0))
	var vh: float = dot.size.y
	bars[0].size = Vector2(dot.size.x, vh * 0.105 * bar_amt)
	bars[1].size = Vector2(dot.size.x, vh * 0.105 * bar_amt)
	bars[1].position.y = vh - bars[1].size.y
	scribble_t -= real
	var a: float = clampf(minf(scribble_t * 2.0, (scribble_for - scribble_t) * 5.0), 0.0, 1.0)
	scribble.modulate.a = a
	scribble.position = Vector2(46, dot.size.y - scribble.size.y - 50 + (1.0 - a) * 40)


func fade_to(a: float, secs: float) -> void:
	var t: Tween = create_tween()
	t.set_ignore_time_scale(true)
	t.tween_property(fade, "color:a", a, secs)
	await t.finished


func show_card(text: String, secs: float) -> void:
	card.text = text
	var t: Tween = create_tween()
	t.tween_property(card, "modulate:a", 1.0, 0.8)
	t.tween_interval(secs)
	t.tween_property(card, "modulate:a", 0.0, 0.8)
	await t.finished
