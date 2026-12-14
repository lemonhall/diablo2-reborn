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
uniform int shore_kind = 0;   // 0 = none, 1 = water, 2 = lava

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

	// second sampling pass: rotated + offset + different scale, blended in to hide tiling
	mat2 rot = mat2(vec2(0.86, 0.5), vec2(-0.5, 0.86));
	vec2 wuv2 = rot * wuv;
	vec3 ag2 = texture(ground_albedo, wuv2 * ground_scale * 0.37 + vec2(0.31, 0.17)).rgb;
	vec3 as2 = texture(second_albedo, wuv2 * second_scale * 0.41 + vec2(0.63, 0.29)).rgb;
	vec3 ap2 = texture(path_albedo, wuv2 * path_scale * 0.53 + vec2(0.11, 0.71)).rgb;

	vec3 alb_mid = mix(ag, as, w2);
	alb_mid = mix(alb_mid, ap, wp);
	vec3 alb_far = mix(ag2, as2, w2);
	alb_far = mix(alb_far, ap2, wp);
	vec3 alb = alb_mid * 0.8 + alb_far * 0.24;

	// fine grain variation
	float dn = vnoise(wuv * 4.7) * 0.55 + vnoise(wuv * 11.0) * 0.45;
	alb *= mix(0.9, 1.1, dn);

	// macro colour variation to hide tiling
	float macro = vnoise(wuv * 0.16) * 0.5 + vnoise(wuv * 0.05) * 0.5;
	alb *= mix(0.84, 1.12, macro);

	// shoreline treatment (v_col.b = share of neighbouring water cells)
	float shore = clamp(v_col.b, 0.0, 1.0);
	float shore_n = smoothstep(0.25, 0.75, shore);
	if (shore_kind == 1) {
		// wet dark rim + faint foam line
		alb = mix(alb, alb * 0.6, shore_n);
		float foam = smoothstep(0.55, 0.95, shore) * smoothstep(0.42, 0.8, vnoise(wuv * 2.6 + vec2(TIME * 0.12, TIME * 0.05)));
		alb = mix(alb, vec3(0.7, 0.76, 0.78), foam * 0.55);
	} else if (shore_kind == 2) {
		// charred rim with glowing lava cracks
		alb = mix(alb, vec3(0.06, 0.035, 0.03), shore_n * 0.72);
		float crack = smoothstep(0.5, 0.9, vnoise(wuv * 3.3 + vec2(TIME * 0.05, 0.0)));
		EMISSION = vec3(1.5, 0.48, 0.12) * shore * crack * 1.1;
	}

	vec3 ng = texture(ground_normal, ug).rgb * 2.0 - 1.0;
	vec3 ns = texture(second_normal, us).rgb * 2.0 - 1.0;
	vec3 np = texture(path_normal, up).rgb * 2.0 - 1.0;
	vec3 nm = normalize(mix(mix(ng, ns, w2), np, wp));

	ALBEDO = alb * tint;
	NORMAL_MAP = nm * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.25;
	ROUGHNESS = mix(0.92, 0.70, wp) - wet * 0.35 - shore_n * 0.25;
	METALLIC = 0.0;
	SPECULAR = 0.35;
	AO = mix(0.75, 1.0, macro);
}
