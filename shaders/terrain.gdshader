shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D second_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D second_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ground_scale = 0.26;
uniform float second_scale = 0.34;
uniform float path_scale = 0.45;
uniform vec3 tint : source_color = vec3(1.0);
uniform float wet = 0.0;

varying vec3 v_world;
varying vec3 v_col;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_col = COLOR.rgb;
}

void fragment() {
	vec2 wuv = v_world.xz;
	float n = vnoise(wuv * 0.9) * 0.6 + vnoise(wuv * 2.3) * 0.4;
	float n2 = vnoise(wuv * 0.35 + 17.0);
	float w2 = smoothstep(0.30, 0.70, v_col.r + (n - 0.5) * 0.55);
	float wp = smoothstep(0.28, 0.72, v_col.g + (n2 - 0.5) * 0.35);

	vec2 ug = wuv * ground_scale;
	vec2 us = wuv * second_scale;
	vec2 up = wuv * path_scale;

	vec3 ag = texture(ground_albedo, ug).rgb;
	vec3 as = texture(second_albedo, us).rgb;
	vec3 ap = texture(path_albedo, up).rgb;
	// macro colour variation to hide tiling
	float macro = vnoise(wuv * 0.16) * 0.5 + vnoise(wuv * 0.05) * 0.5;
	vec3 alb = mix(ag, as, w2);
	alb = mix(alb, ap, wp);
	alb *= mix(0.82, 1.14, macro);

	vec3 ng = texture(ground_normal, ug).rgb * 2.0 - 1.0;
	vec3 ns = texture(second_normal, us).rgb * 2.0 - 1.0;
	vec3 np = texture(path_normal, up).rgb * 2.0 - 1.0;
	vec3 nm = normalize(mix(mix(ng, ns, w2), np, wp));

	ALBEDO = alb * tint;
	NORMAL_MAP = nm * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.25;
	ROUGHNESS = mix(0.92, 0.70, wp) - wet * 0.35;
	METALLIC = 0.0;
	SPECULAR = 0.35;
	AO = mix(0.75, 1.0, macro);
}
