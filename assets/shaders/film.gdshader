shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float grain = 0.03;
uniform float vignette = 0.35;
uniform float focus = 0.0;
uniform float paint = 0.35;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
// Two-tap-per-quadrant Kuwahara, blended lightly: turns shader noise into brushwork without eating small print.
vec3 kuwahara(vec2 uv, vec2 px) {
	vec3 best = vec3(0.0); float mv = 1e9;
	for (int q = 0; q < 4; q++) {
		vec2 s = vec2(q % 2 == 0 ? -1.0 : 1.0, q < 2 ? -1.0 : 1.0); vec3 m = vec3(0.0), v = vec3(0.0);
		for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) { vec3 c = texture(screen, uv + vec2(float(i), float(j)) * s * px).rgb; m += c; v += c * c; }
		m /= 9.0; v = abs(v / 9.0 - m * m); float t = v.r + v.g + v.b; if (t < mv) { mv = t; best = m; }
	}
	return best;
}
void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen, uv).rgb;
	if (paint > 0.0) c = mix(c, kuwahara(uv, SCREEN_PIXEL_SIZE * 1.3), paint * (1.0 - focus));
	float d = length((uv - 0.5) * vec2(1.0, 0.8));
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(l) * vec3(0.93, 0.98, 1.04), focus * smoothstep(0.1, 0.55, d) * 0.75);
	c *= 1.0 - (vignette + focus * 0.7) * smoothstep(0.28, 0.85, d);
	c += (h(uv * 917.0 + fract(TIME) * 13.0) - 0.5) * grain * (1.0 - l * 0.7);
	COLOR = vec4(c, 1.0);
}
