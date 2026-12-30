shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_prepass_alpha;
// Rain on glass: slow beads, fast runners that wipe the condensation behind them.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0, 1) = 1.0;
uniform vec3 tint : source_color = vec3(0.72, 0.82, 0.86);
varying vec3 wp;
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
vec3 runners(vec2 uv, float t, float n) {
	uv.y += t * 0.11;
	vec2 g = vec2(n, n * 0.22);
	vec2 id = floor(uv * g);
	uv.y += h21(vec2(id.x, 7.0)) * 3.0;
	id = floor(uv * g);
	float r = h21(id);
	vec2 st = fract(uv * g) - vec2(0.5, 0.0);
	float x = (r - 0.5) * 0.7 + sin(uv.y * 26.0 + r * 40.0) * 0.07;
	float ti = fract(t * (0.35 + r * 0.4) + r);
	float y = (smoothstep(0.0, 0.85, ti) * smoothstep(1.0, 0.85, ti) - 0.5) * 0.9 + 0.5;
	vec2 d = (st - vec2(x, y)) * vec2(1.0, g.x / g.y);
	float drop = smoothstep(0.2, 0.05, length(d)) * step(0.35, r);
	float trail = smoothstep(0.13, 0.02, abs(st.x - x)) * smoothstep(-0.02, 0.05, st.y - y) * smoothstep(1.0, y, st.y) * step(0.35, r);
	return vec3(d * drop, max(drop, trail * 0.45));
}
vec3 beads(vec2 uv, float n, float t) {
	vec2 id = floor(uv * n);
	float r = h21(id);
	vec2 p = vec2(h21(id + 3.1), h21(id + 9.7)) - 0.5;
	vec2 d = fract(uv * n) - 0.5 - p * 0.6;
	float m = smoothstep(0.26 * r, 0.02, length(d)) * smoothstep(0.0, 0.3, fract(t * 0.07 + r)) * step(0.45, r);
	return vec3(d * m, m);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = vec2(wp.x + wp.z, wp.y);
	vec3 a = runners(uv, TIME * 0.6, 9.0) + runners(uv * 1.7 + 3.3, TIME * 0.7, 9.0) * 0.8 + beads(uv, 42.0, TIME) + beads(uv + 1.7, 90.0, TIME * 1.3) * 0.7;
	a *= amount;
	float mist = 0.55 * (1.0 - clamp(a.z * 1.6, 0.0, 1.0)) * amount;
	vec2 off = a.xy * 0.11;
	vec3 behind = textureLod(screen, SCREEN_UV - off, mist * 3.4).rgb;
	ALBEDO = tint * 0.05;
	EMISSION = behind * mix(tint, vec3(1.0), 0.35) * (0.86 + a.z * 0.35);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(a.x, a.y, 0.0, 0.0)).xyz * 1.4);
	ROUGHNESS = 0.05 + mist * 0.25;
	SPECULAR = 0.6;
	ALPHA = 1.0;
}
