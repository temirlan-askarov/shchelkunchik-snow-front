shader_type spatial;
// v32: a soft northern-lights curtain far in the sky over the town (additive, never fogged)
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform float strength = 1.0;

void fragment() {
	float x = UV.x;
	float y = 1.0 - UV.y;
	float t = TIME * 0.035;
	float curtain = sin(x * 17.0 + sin(x * 4.7 + t * 3.0) * 2.2 + t * 5.0) * 0.5 + 0.5;
	float rays = pow(sin(x * 95.0 + sin(x * 11.0 + t * 2.0) * 3.0) * 0.5 + 0.5, 2.5);
	float fall = smoothstep(0.0, 0.22, y) * (1.0 - smoothstep(0.3, 1.0, y));
	float edge = smoothstep(0.0, 0.15, x) * (1.0 - smoothstep(0.85, 1.0, x));
	vec3 g = mix(vec3(0.12, 0.85, 0.55), vec3(0.5, 0.32, 0.95), smoothstep(0.25, 0.85, y));
	float a = (0.3 + 0.7 * curtain) * (0.45 + 0.55 * rays) * fall * edge * 0.42 * strength;
	ALBEDO = g * a;
}
