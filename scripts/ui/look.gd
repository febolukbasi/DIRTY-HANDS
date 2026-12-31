class_name Look
extends RefCounted
## Shared interface style: paper, ink, handwriting.

const INK: Color = Color("#1d1a18")
const PAPER: Color = Color("#e4d8bd")
const FADED: Color = Color("#6d6252")
const RED: Color = Color("#7a2420")


static func size(px: float) -> int:
	return int(px * float(Settings.g("text_scale")))


static func font(kind: String) -> Font:
	if Settings.g("readable_font") and kind != "type":
		return Paint.font("book")
	return Paint.font(kind)


static func label(text: String, px: float, kind: String = "hand", col: Color = INK, wrap: float = 0.0) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size(px * (0.82 if Settings.g("readable_font") and kind == "hand" else 1.0)))
	l.add_theme_color_override("font_color", col)
	if wrap > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wrap
	return l


static func paper(name: String = "") -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxTexture = StyleBoxTexture.new()
	s.texture = Mats.tex("paper", "albedo")
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.content_margin_left = 34
	s.content_margin_right = 34
	s.content_margin_top = 26
	s.content_margin_bottom = 26
	p.add_theme_stylebox_override("panel", s)
	p.name = name if name != "" else "Paper"
	return p


## A line of text you can choose. Underlined when it has the pointer or pad focus; no boxes, no icons.
static func choice(text: String, px: float, on: Callable, kind: String = "hand", col: Color = INK, wrap: float = 0.0) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", font(kind))
	b.add_theme_font_size_override("font_size", size(px * (0.82 if Settings.g("readable_font") and kind == "hand" else 1.0)))
	for c: String in ["font_color", "font_pressed_color"]:
		b.add_theme_color_override(c, col)
	for c: String in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, RED if col != PAPER else Color("#ffb46b"))
	b.add_theme_color_override("font_disabled_color", Color(col, 0.4))
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var e: StyleBox = StyleBoxEmpty.new()
		if st == "focus":
			var ln: StyleBoxFlat = StyleBoxFlat.new()
			ln.bg_color = Color.TRANSPARENT
			ln.border_width_bottom = 2
			ln.border_color = Color(RED if col != PAPER else Color("#ffb46b"), 0.6)
			e = ln
		b.add_theme_stylebox_override(st, e)
	if wrap > 0.0:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = wrap
	b.pressed.connect(on)
	b.mouse_entered.connect(b.grab_focus)
	return b


## Puts a list in something that scrolls, so that large text can never push a choice off the paper.
static func scroller(v: VBoxContainer, tallest: float) -> ScrollContainer:
	var sc: ScrollContainer = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	sc.add_child(v)
	var fit: Callable = func() -> void:
		var m: Vector2 = v.get_combined_minimum_size()
		sc.custom_minimum_size = Vector2(m.x + (14.0 if m.y > tallest else 0.0), minf(m.y, tallest))
	v.minimum_size_changed.connect(fit)
	return sc


static func clear(n: Node) -> void:
	for c: Node in n.get_children():
		n.remove_child(c)
		c.queue_free()


static func grab_first(n: Node) -> void:
	for c: Node in n.find_children("*", "Button", true, false):
		if not (c as Button).disabled and (c as Button).is_visible_in_tree():
			(c as Button).grab_focus()
			return
