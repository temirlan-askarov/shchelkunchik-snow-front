shader_type canvas_item;
// frosted screen edges when the player is hit / frozen: ice creeps in from the corners with crystal veins
uniform float amount : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; } return v; }

void fragment() {
	vec2 asp = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 c = (UV - 0.5) * 2.0;
	float d = length(c * vec2(0.85, 1.0));
	float n = fbm(UV * vec2(1.0 / asp.x, 1.0) * 5.0);
	float edge = smoothstep(1.3 - amount * 0.75, 1.55 - amount * 0.75, d + n * 0.5);
	float v = abs(fract(fbm(UV * vec2(1.0 / asp.x, 1.0) * 11.0) * 7.0) - 0.5);
	float vein = smoothstep(0.07, 0.0, v) * smoothstep(1.05 - amount * 0.7, 1.45 - amount * 0.7, d + n * 0.4);
	float sp = step(0.992, hash(floor(UV * vec2(1.0 / asp.x, 1.0) * 220.0))) * edge;
	vec3 col = mix(vec3(0.7, 0.86, 1.0), vec3(1.0), clamp(vein + sp, 0.0, 1.0));
	COLOR = vec4(col, clamp(edge * 0.72 + vein * 0.45 + sp, 0.0, 0.92) * amount);
}
