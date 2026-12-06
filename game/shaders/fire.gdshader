shader_type spatial;
// Fireplace flames: additive, glowing, swaying tongues (white-yellow at the base, red and fading at the tips).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
varying float hy;
void vertex() {
	float h = clamp((VERTEX.y - 0.3) / 1.4, 0.0, 1.0);
	hy = h;
	VERTEX.x += sin(TIME * 7.0 + VERTEX.y * 5.0 + VERTEX.x * 9.0) * 0.08 * h;
	VERTEX.z += cos(TIME * 5.3 + VERTEX.y * 4.0 + VERTEX.x * 3.0) * 0.05 * h;
	VERTEX.y += sin(TIME * 9.0 + VERTEX.x * 13.0) * 0.1 * h;
}
void fragment() {
	vec3 c = mix(vec3(1.0, 0.62, 0.22), vec3(0.9, 0.16, 0.02), smoothstep(0.0, 0.7, hy));
	float a = 1.0 - smoothstep(0.2, 0.95, hy);
	float soft = pow(abs(dot(NORMAL, VIEW)), 2.0);         // fade the cone edges so tongues look soft, not faceted
	ALBEDO = c * a * soft * (1.15 + 0.2 * sin(TIME * 17.0));
}
