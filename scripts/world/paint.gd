class_name Paint
extends RefCounted
## Things drawn on things: labels, typed pages, and small procedural pictures.

static var fonts: Dictionary = {}


static func font(k: String) -> Font:
	if fonts.is_empty():
		fonts = {"type": load("res://assets/fonts/SpecialElite.ttf"), "hand": load("res://assets/fonts/Caveat.ttf"),
			"child": load("res://assets/fonts/ReenieBeanie.ttf"), "book": load("res://assets/fonts/EBGaramond.ttf")}
	return fonts.get(k, fonts["type"])


static func label(node: Node3D, t: Dictionary) -> void:
	var at: Vector3 = Builder.v3(t["at"])
	if t.has("ring"):
		var mi: MeshInstance3D = MeshInstance3D.new()
		var im: ImmediateMesh = ImmediateMesh.new()
		mi.mesh = im
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color("#3b3a3a")
		mat.roughness = 0.5
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, mat)
		for i: int in 60:
			var a: float = TAU * 1.12 * i / 59.0
			var wob: float = 1.0 + 0.06 * sin(a * 2.3)
			for r: float in [1.0, 1.0 + 0.0014 / t["ring"][1] * (1.2 + sin(a * 5.0) * 0.4)]:
				im.surface_set_normal(Vector3.BACK)
				im.surface_add_vertex(at + Vector3(cos(a) * (t["ring"][0] + (r - 1.0) * t["ring"][1]) * wob, sin(a) * t["ring"][1] * r * wob, 0))
		im.surface_end()
		node.add_child(mi)
		return
	if t.has("img"):
		var q: MeshInstance3D = MeshInstance3D.new()
		var qm: QuadMesh = QuadMesh.new()
		qm.size = Vector2(t["w"], t["h"])
		q.mesh = qm
		q.position = at
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_texture = picture(t["img"])
		m.roughness = 0.35
		q.material_override = m
		node.add_child(q)
		return
	var l: Label3D = Label3D.new()
	l.text = t["str"]
	l.font = font(t.get("font", "type"))
	l.font_size = 64
	# size is in millimetres of cap height, roughly
	l.pixel_size = float(t["size"]) * 0.001 / 40.0
	l.outline_size = 0
	l.modulate = Color(t.get("color", "#1b1817") as String)
	l.shaded = t.get("shaded", true)
	l.double_sided = false
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if "\n" in l.text and not t.get("center", false) else HORIZONTAL_ALIGNMENT_CENTER
	l.line_spacing = 6
	l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.position = at
	if t.get("flat", false):
		l.rotation_degrees.x = -90
	l.rotation_degrees.z = t.get("tilt", 0.0)
	node.add_child(l)


static func hang(node: Node3D, name: String) -> void:
	label(node, {"img": name, "at": [0, 0.28 * node.get_child(0).scale.y, 0.004 * node.get_child(0).scale.z], "w": 0.62 * node.get_child(0).scale.x, "h": 0.48 * node.get_child(0).scale.y})


static func picture(name: String) -> Texture2D:
	var p: String = "res://assets/textures/pictures/%s.webp" % name
	return load(p) as Texture2D if ResourceLoader.exists(p) else null
