shader_type canvas_item;
// A window at night: out-of-focus street lights behind rain.
float h(vec2 p) { return fract(sin(dot(p, vec2(41.31, 289.7))) * 43758.5453); }
vec3 street(vec2 u) {
	vec3 c = mix(vec3(0.012, 0.018, 0.024), vec3(0.03, 0.045, 0.055), smoothstep(1.0, 0.2, u.y));
	for (int i = 0; i < 22; i++) { float f = float(i); vec2 p = vec2(h(vec2(f, 1.0)) * 1.9, 0.42 + h(vec2(f, 2.0)) * 0.42); float r = 0.018 + 0.045 * h(vec2(f, 3.0));
		float d = length(u - p); float k = smoothstep(r, r * 0.82, d) * (0.6 + 0.4 * smoothstep(r * 0.4, r, d)); float g = h(vec2(f, 4.0));
		vec3 col = g < 0.6 ? vec3(1.0, 0.62, 0.3) : (g < 0.8 ? vec3(0.95, 0.2, 0.26) : vec3(0.25, 0.75, 0.72)); c += col * k * (0.1 + 0.16 * h(vec2(f, 5.0))); }
	return c;
}
void fragment() {
	vec2 u = UV * vec2(1.78, 1.0); vec2 off = vec2(0.0); float m = 0.0;
	for (int l = 0; l < 3; l++) { float n = 8.0 + float(l) * 7.0; vec2 q = u * vec2(n, n * 0.4); float col = floor(q.x); q.y -= TIME * (0.25 + 0.5 * h(vec2(col, float(l)))) ; vec2 id = floor(q); vec2 f = fract(q) - 0.5; float r = h(id + float(l) * 9.0);
		vec2 d = (f - vec2((r - 0.5) * 0.6, 0.0)) * vec2(1.0, 2.5); float k = smoothstep(0.16, 0.03, length(d)) * step(0.45, r); float tr = smoothstep(0.05, 0.0, abs(d.x)) * step(f.y, 0.0) * step(0.45, r) * 0.35; off += d * k; m += k + tr; }
	vec3 c = street(u + off * 0.9) * (0.8 + m * 0.7);
	COLOR = vec4(c + (h(UV * 900.0 + fract(TIME)) - 0.5) * 0.02, 1.0);
}
