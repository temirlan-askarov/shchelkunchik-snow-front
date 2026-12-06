shader_type spatial;
// Menu room floor: varnished oak planks laid in staggered rows.
render_mode diffuse_burley;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void fragment() {
	vec2 p = wp.xz;
	float W = 0.34; float L = 2.6;
	float row = floor(p.y / W);
	float off = h1(row) * L;
	float ci = floor((p.x + off) / L);
	float id = h1(row * 13.7 + ci * 7.3);
	vec2 f = vec2(fract((p.x + off) / L) * L, fract(p.y / W) * W);
	float g = smoothstep(0.0, 0.01, f.y) * smoothstep(0.0, 0.01, W - f.y) * smoothstep(0.0, 0.012, f.x) * smoothstep(0.0, 0.012, L - f.x);
	float grain = 0.86 + 0.14 * sin(p.x * 8.0 + sin(p.y * 36.0 + id * 20.0) * 1.6 + id * 30.0);
	vec3 wood = mix(vec3(0.24, 0.12, 0.055), vec3(0.4, 0.22, 0.1), id) * grain;
	ALBEDO = mix(vec3(0.04, 0.02, 0.01), wood, g);
	ROUGHNESS = mix(0.9, 0.3, g);
	SPECULAR = 0.55;
}
