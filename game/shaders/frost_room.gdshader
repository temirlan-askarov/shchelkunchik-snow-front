// v35: hoarfrost over the frozen room (an overlay): crystals grow on every surface, thickest on top faces and in the
// lower part of the walls; `amount` 1 = frozen solid, 0 = gone (it melts patch by patch, not as a uniform fade)
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float tri(vec3 p, vec3 bw, float s) {
	return texture(noise_tex, p.yz * s).r * bw.x + texture(noise_tex, p.xz * s).r * bw.y + texture(noise_tex, p.xy * s).r * bw.z;
}

void fragment() {
	vec3 bw = abs(wnrm); bw = bw / (bw.x + bw.y + bw.z);
	float n1 = tri(wpos, bw, 0.35);
	float n2 = tri(wpos, bw, 2.2);
	float n3 = tri(wpos, bw, 9.0);
	float up = clamp(wnrm.y, 0.0, 1.0);
	float low = clamp(1.0 - (wpos.y - 0.2) / 3.2, 0.0, 1.0);
	float f = n1 * 0.55 + n2 * 0.3 + up * 0.35 + low * 0.25;
	float th = 1.25 - amount * 1.05;
	float a = smoothstep(th, th + 0.12, f) * smoothstep(0.0, 0.08, amount);
	float sparkle = smoothstep(0.78, 0.86, n3) * 0.6;
	ALBEDO = mix(vec3(0.74, 0.85, 0.98), vec3(0.96, 0.98, 1.0), n2 * 0.7 + sparkle);
	ROUGHNESS = 0.3 - sparkle * 0.25;
	SPECULAR = 0.7;
	EMISSION = vec3(0.12, 0.2, 0.32) * (0.4 + sparkle) * a;
	ALPHA = clamp(a * (0.5 + n2 * 0.32 + up * 0.12 + sparkle * 0.3), 0.0, 0.9);
}
