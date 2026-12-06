shader_type spatial;
// frost that creeps up a frozen fighter from the feet: icy glaze, rim glow, sparkles (material_overlay)
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float top = 2.0;               // model-space height of the head top
varying vec3 lp;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void vertex() {
	lp = VERTEX;
	VERTEX += NORMAL * 0.014 * amount;
}

void fragment() {
	float line = amount * top * 1.12;
	float wob = (hash(floor(lp * 9.0)) - 0.5) * 0.12;
	float cover = 1.0 - smoothstep(line - 0.18, line, lp.y + wob);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float cell = hash(floor(lp * 46.0));
	float tw = step(0.965, cell) * (0.5 + 0.5 * sin(TIME * 6.0 + cell * 40.0));
	ALBEDO = mix(vec3(0.72, 0.87, 1.0), vec3(0.95, 0.98, 1.0), fres);
	ROUGHNESS = 0.12;
	SPECULAR = 0.9;
	EMISSION = (vec3(0.25, 0.55, 1.0) * fres * 0.7 + vec3(1.0) * tw * 1.6) * cover;
	ALPHA = cover * clamp(0.5 + 0.4 * fres + tw, 0.0, 0.95);
}
