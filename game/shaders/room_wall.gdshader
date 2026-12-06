shader_type spatial;
// Menu room walls: carved wood wainscot panels below the chair rail, dark green damask wallpaper with a gold lattice above.
render_mode diffuse_burley;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float u = abs(wn.x) > 0.5 ? wp.z : wp.x;
	float y = wp.y;
	vec3 col; float rough; float metal = 0.0;
	if (y < 2.24) {
		float grain = 0.86 + 0.14 * sin(u * 37.0 + sin(y * 3.1 + u * 5.0) * 2.0);
		vec3 wood = vec3(0.2, 0.1, 0.05) * grain;
		float pw = 1.8; float px = fract(u / pw) * pw;
		float inside = step(0.2, px) * step(px, pw - 0.2) * step(0.6, y) * step(y, 2.0);
		float d = min(min(px - 0.2, pw - 0.2 - px), min(y - 0.6, 2.0 - y));
		float line = inside * (1.0 - smoothstep(0.015, 0.05, d));
		col = wood * mix(1.0, 0.78, inside);
		col = mix(col, wood * 1.7, line * 0.65);
		rough = 0.42;
	} else {
		vec2 p = vec2(u / 0.9, (y - 2.24) / 1.15);
		vec2 c = fract(p) - 0.5;
		float lattice = 1.0 - smoothstep(0.0, 0.018, abs(abs(c.x) + abs(c.y) - 0.48));
		float r = length(c * vec2(1.0, 0.85)); float a = atan(c.y, c.x);
		float petal = 1.0 - smoothstep(0.0, 0.015, r - (0.1 + 0.05 * cos(a * 4.0)));
		float dotc = 1.0 - smoothstep(0.03, 0.04, r);
		vec3 base = vec3(0.07, 0.15, 0.11) * (0.9 + 0.1 * step(0.5, fract(u * 2.2)));
		float g = max(lattice * 0.6, petal * 0.42 - dotc * 0.3);
		col = mix(base, vec3(0.6, 0.45, 0.2), g);
		metal = g * 0.6; rough = mix(0.8, 0.35, g);
	}
	ALBEDO = col; ROUGHNESS = rough; METALLIC = metal;
}
