shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// One shader for skin, cloth and hair. Vertex colour carries the paint; `kind` is 0 skin, .5 cloth, 1 hair.
uniform sampler2D skin_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloth_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloth_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hair_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hair_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet : hint_range(0, 1) = 0.0;
uniform float pallor : hint_range(0, 1) = 0.0;
uniform float flush : hint_range(0, 1) = 0.0;
uniform float kind = 0.0;
uniform vec3 fill = vec3(0.0);
uniform bool use_flat = false;
uniform vec3 flat_col = vec3(0.5);
varying vec3 op; varying vec3 on;
void vertex() { op = VERTEX; on = NORMAL; TANGENT = normalize(cross(vec3(0.0, 1.0, 0.001), NORMAL) + vec3(1e-4)); BINORMAL = cross(NORMAL, TANGENT); if (use_flat) { COLOR = vec4(flat_col * COLOR.rgb, 1.0); } }
vec4 tri(sampler2D s, vec3 p, vec3 w) { return texture(s, p.zy) * w.x + texture(s, p.xz) * w.y + texture(s, p.xy) * w.z; }
void fragment() {
	vec3 w = pow(abs(on), vec3(4.0)); w /= (w.x + w.y + w.z + 1e-5);
	vec3 col = COLOR.rgb;
	vec3 nm; float rough;
	if (kind < 0.25) {
		vec3 t = tri(skin_a, op * 5.0, w).rgb;
		col *= mix(vec3(1.0), t, 0.6) * 0.74;
		nm = tri(skin_n, op * 5.0, w).rgb;
		rough = 0.46 + 0.14 * (1.0 - t.r);
		col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(0.95, 1.0, 0.9), pallor * 0.6);
		col.r += flush * 0.09 * COLOR.a;
		SSS_STRENGTH = 0.32 * (1.0 - pallor * 0.6);
		RIM = 0.12; RIM_TINT = 0.6;
		NORMAL_MAP_DEPTH = 0.45;
	} else if (kind < 0.75) {
		vec3 t = tri(cloth_a, op * 2.2, w).rgb;
		col *= 0.55 + t.r * 3.2;
		nm = tri(cloth_n, op * 2.2, w).rgb;
		rough = 0.88; RIM = 0.25; RIM_TINT = 0.9;
		NORMAL_MAP_DEPTH = 0.9;
	} else {
		vec2 q = vec2(atan(op.x, op.z) * 0.35, op.y * 1.4);
		float s = texture(hair_a, q * 1.8).r;
		col *= 0.55 + s * 1.3;
		nm = texture(hair_n, q * 1.8).rgb;
		rough = 0.42; ANISOTROPY = 0.6; RIM = 0.3; RIM_TINT = 0.8;
		NORMAL_MAP_DEPTH = 1.0;
	}
	col *= 1.0 - 0.4 * wet * step(0.25, kind);
	ALBEDO = col; ROUGHNESS = mix(rough, 0.2, wet * 0.8); SPECULAR = 0.42;
	NORMAL_MAP = nm;
	// The room's own light, come back off whoever's looking: enough to read a face that has the lamp behind it.
	EMISSION = ALBEDO * fill * clamp(dot(NORMAL, VIEW), 0.0, 1.0) * smoothstep(5.0, 1.5, length(VERTEX));
}
