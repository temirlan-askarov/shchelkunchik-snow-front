shader_type spatial;
// The view out of the menu room window: night sky with the moon, snowy rooftops with warm windows, falling snow.
render_mode unshaded, shadows_disabled;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	float x = UV.x; float y = 1.0 - UV.y;
	vec3 col = mix(vec3(0.1, 0.13, 0.28), vec3(0.02, 0.03, 0.09), smoothstep(0.1, 0.9, y));
	float dm = length((vec2(x, y) - vec2(0.7, 0.8)) * vec2(1.3, 1.0));
	col += vec3(0.85, 0.9, 1.0) * (1.0 - smoothstep(0.035, 0.045, dm)) * 1.4 + vec3(0.15, 0.2, 0.4) * exp(-dm * 6.0) * 0.6;
	float bx = floor(x * 7.0); float bh = 0.2 + hash(vec2(bx, 1.0)) * 0.2;
	float roof = bh + 0.07 * (1.0 - abs(fract(x * 7.0) * 2.0 - 1.0)) * step(0.45, hash(vec2(bx, 3.0)));
	if (y < roof) {
		vec3 b = vec3(0.03, 0.035, 0.06);
		vec2 wc = vec2(x * 28.0, y * 26.0); vec2 wi = floor(wc); vec2 wf = fract(wc);
		float lit = step(0.55, hash(wi)) * step(0.25, wf.x) * step(wf.x, 0.75) * step(0.3, wf.y) * step(wf.y, 0.75) * step(y, bh - 0.04) * step(0.1, y);
		b += vec3(1.0, 0.72, 0.38) * lit * 0.9;
		col = mix(b, vec3(0.62, 0.68, 0.85), smoothstep(roof - 0.015, roof, y));
	}
	col = mix(col, vec3(0.55, 0.6, 0.78), 1.0 - smoothstep(0.08, 0.1, y));
	for (int l = 0; l < 3; l++) {
		float fl = float(l);
		float sc = 16.0 + fl * 12.0;
		vec2 q = vec2(x, y + TIME * (0.05 + 0.025 * fl)) * sc;
		q.x += sin(q.y * 0.4 + fl + TIME * 0.5) * 0.5;
		vec2 qi = floor(q); vec2 qf = fract(q) - 0.5;
		vec2 o = vec2(hash(qi + 1.3) - 0.5, hash(qi + 2.7) - 0.5) * 0.6;
		float d = length(qf - o);
		col += vec3(0.9, 0.95, 1.0) * (1.0 - smoothstep(0.05, 0.1 + 0.03 * (2.0 - fl), d)) * step(0.5, hash(qi + fl * 7.0)) * (0.45 + 0.25 * (2.0 - fl));
	}
	ALBEDO = col;
}
