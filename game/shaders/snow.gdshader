shader_type spatial;
// Soft snow: smooth large-scale undulation instead of a grainy texture, cool blue in the shade,
// a faint rim like light scattering in snow, and rare view-dependent sparkles.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 lit_col : source_color = vec3(0.9, 0.93, 0.99);
uniform vec3 shade_col : source_color = vec3(0.68, 0.76, 0.93);
uniform float scale = 0.14;
uniform float nrm_strength = 0.35;
uniform float detail_mix = 0.0;      // >0: keep some of the map's own albedo (footprints, roads)
uniform float sparkle = 1.0;
uniform float variation = 0.45;   // how far the soft shading wanders into the blue shade colour

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec4 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.yz) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}

void fragment() {
	vec3 w = pow(abs(wnrm), vec3(4.0));
	w /= (w.x + w.y + w.z);
	float big = tri(noise_tex, wpos * scale, w).r;
	float mid = tri(noise_tex, wpos * scale * 3.7 + 0.37, w).r;
	float v = clamp(big * 0.7 + mid * 0.3, 0.0, 1.0);
	vec3 col = mix(lit_col, shade_col, (1.0 - smoothstep(0.15, 0.85, v)) * variation);
	if (detail_mix > 0.0) {
		vec3 d = texture(detail_tex, UV).rgb;
		float l = dot(d, vec3(0.333));
		col *= mix(1.0, clamp(l / 0.88, 0.75, 1.05), detail_mix);
	}
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col = mix(col, vec3(0.72, 0.82, 1.0), fres * 0.35);
	ALBEDO = col;
	vec3 n = tri(nrm_tex, wpos * scale * 2.3, w).rgb;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = nrm_strength;
	ROUGHNESS = 0.78;
	SPECULAR = 0.35;
	// sparkles: tiny bright flecks that flicker as the camera moves
	float s1 = tri(noise_tex, wpos * 6.1, w).r;
	float s2 = texture(noise_tex, (wpos.xz + VIEW.xy * 0.35) * 5.3).r;
	float glint = smoothstep(0.78, 0.86, s1) * smoothstep(0.74, 0.86, s2);
	EMISSION = vec3(0.9, 0.95, 1.0) * glint * 1.4 * sparkle;
}
