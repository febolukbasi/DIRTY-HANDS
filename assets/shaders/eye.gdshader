shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 iris : source_color = vec3(0.24, 0.32, 0.3);
uniform float pupil : hint_range(0.1, 0.8) = 0.38;
uniform vec3 fill = vec3(0.0);
uniform float dead : hint_range(0, 1) = 0.0;
varying vec3 o;
void vertex() { o = normalize(VERTEX); }
void fragment() {
	// Local +Z looks out.
	float r = length(o.xy); float a = atan(o.y, o.x);
	float R = 0.52;
	vec3 white = mix(vec3(0.66, 0.62, 0.57), vec3(0.5, 0.26, 0.22), smoothstep(0.62, 1.0, r));
	float fib = 0.75 + 0.25 * sin(a * 23.0 + sin(a * 7.0) * 2.0) * smoothstep(0.1, 0.5, r / R);
	vec3 ir = iris * fib * mix(0.75, 1.65, smoothstep(0.35, 0.0, abs(r / R - 0.62)));
	ir = mix(ir, vec3(0.01), smoothstep(0.82, 1.0, r / R));
	ir = mix(ir, vec3(0.004), smoothstep(pupil + 0.05, pupil - 0.03, r / R));
	vec3 c = mix(ir, white, smoothstep(R - 0.03, R + 0.035, r)) * step(0.0, o.z) + white * step(o.z, 0.0);
	ALBEDO = mix(c, vec3(0.42, 0.43, 0.42), dead * 0.55);
	ROUGHNESS = 0.08 + dead * 0.4; SPECULAR = 0.65; CLEARCOAT = 1.0 - dead; CLEARCOAT_ROUGHNESS = 0.03;
	EMISSION = ALBEDO * fill * clamp(dot(NORMAL, VIEW), 0.0, 1.0) * smoothstep(5.0, 1.5, length(VERTEX));
}
