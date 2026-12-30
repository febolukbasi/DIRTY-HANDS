shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.012, 0.03, 0.035);
uniform float choppy = 1.0;
varying vec3 wp;
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	#define H(q) fract(sin(dot(q, vec2(41.3, 289.1))) * 43758.5)
	return mix(mix(H(i), H(i + vec2(1, 0)), f.x), mix(H(i + vec2(0, 1)), H(i + vec2(1, 1)), f.x), f.y); }
float ripple(vec2 p, float t) { vec2 id = floor(p); float r = H(id); vec2 c = fract(p) - 0.5 - (vec2(H(id + 4.0), H(id + 8.0)) - 0.5) * 0.5;
	float a = fract(t * 0.9 + r); float d = length(c); return sin((d - a * 0.5) * 60.0) * smoothstep(0.06, 0.0, abs(d - a * 0.5)) * (1.0 - a); }
float hgt(vec2 p) { return (n(p * 1.3 + TIME * 0.25) + 0.5 * n(p * 3.1 - TIME * 0.4) + 0.2 * n(p * 8.0 + TIME * 0.7)) * 0.05 * choppy + (ripple(p * 3.0, TIME) + ripple(p * 4.3 + 2.0, TIME * 1.1)) * 0.004; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; VERTEX.y += hgt(wp.xz) * 0.6; }
void fragment() {
	float e = 0.02; float h = hgt(wp.xz);
	vec3 wn = normalize(vec3(h - hgt(wp.xz + vec2(e, 0)), e * 0.9, h - hgt(wp.xz + vec2(0, e))));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	float z = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float th = max(0.0, -(v.z / v.w) + VERTEX.z);
	vec3 b = textureLod(screen, SCREEN_UV + wn.xz * 0.03, 1.0).rgb;
	float k = 1.0 - exp(-th * 2.6);
	ALBEDO = deep; EMISSION = b * (1.0 - k) * 0.7;
	ROUGHNESS = 0.07; SPECULAR = 0.55; METALLIC = 0.0;
}
