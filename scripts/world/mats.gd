class_name Mats
extends RefCounted
## Material library. Every model names its surfaces ("wood_dark"); this maps names to assets/materials.json entries.

static var _table: Dictionary = {}
static var _cache: Dictionary = {}


static func table() -> Dictionary:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string("res://assets/materials.json"))
	return _table


static func tex(name: String, kind: String) -> Texture2D:
	var p: String = "res://assets/textures/%s/%s.webp" % [name, kind]
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


## world=true lines textures up across walls and floors; props use their own space so they can be moved.
static func surface(name: String, world: bool = false, wet: bool = false) -> Material:
	var key: String = "%s|%s|%s" % [name, world, wet]
	if _cache.has(key):
		return _cache[key]
	var d: Dictionary = table().get(name, {})
	if not table().has(name):
		push_warning("No material '%s'" % name)
	if d.has("shader"):
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/%s.gdshader" % d["shader"])
		_cache[key] = sm
		return sm
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.resource_name = name
	if d.has("color"):
		m.albedo_color = Color(d["color"] as String)
		m.roughness = d.get("rough", 0.6)
	else:
		var t: String = d.get("tex", name)
		var tint: Color = Color(d.get("tint", "#ffffff") as String)
		m.albedo_texture = tex(t, "albedo")
		m.albedo_color = tint
		m.normal_enabled = true
		m.normal_texture = tex(t, "normal")
		m.normal_scale = d.get("bump", 1.0)
		m.roughness_texture = tex(t, "rough")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness = d.get("rough", 1.0)
		if d.has("flat"):
			# Pale materials reuse a busy texture at low strength.
			m.albedo_texture = null
			m.detail_enabled = false
			m.normal_scale = 0.35
		if d.has("uv"):
			m.uv1_scale = Vector3(d["uv"][0], d["uv"][1], 1)
			m.uv1_offset = Vector3(d["uv"][2], d["uv"][3], 0)
		else:
			var s: float = d.get("scale", 1.0)
			m.uv1_triplanar = true
			m.uv1_world_triplanar = world
			m.uv1_triplanar_sharpness = 6.0
			m.uv1_scale = Vector3(s, s, s)
	m.metallic = d.get("metal", 0.0)
	m.metallic_specular = d.get("spec", 0.45)
	if d.has("alpha"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = d["alpha"]
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if d.has("clearcoat"):
		m.clearcoat_enabled = true
		m.clearcoat = d["clearcoat"]
		m.clearcoat_roughness = 0.08
	if d.has("sheen"):
		m.rim_enabled = true
		m.rim = d["sheen"]
		m.rim_tint = 0.7
	if d.has("sss"):
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = d["sss"]
	if d.has("glow"):
		m.emission_enabled = true
		m.emission = Color(d["glow"] as String)
		m.emission_energy_multiplier = d.get("glow_energy", 1.0)
	if d.get("double", false):
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if wet:
		m.albedo_color = m.albedo_color.darkened(0.35)
		m.roughness *= 0.3
	for k: String in d.get("set", {}):
		m.set(k, d["set"][k])
	_cache[key] = m
	return m


static func dress(root: Node, wet: bool = false) -> void:
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		for i: int in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			if src != null and table().has(src.resource_name):
				var mat: Material = surface(src.resource_name, false, wet)
				mi.set_surface_override_material(i, mat)
				if src.resource_name in ["shade", "bulb", "glass_rain", "glass_car", "lace", "web"]:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
