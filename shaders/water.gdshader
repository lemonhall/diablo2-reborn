shader_type spatial;
render_mode cull_disabled, depth_draw_always, diffuse_burley, specular_schlick_ggx;

uniform sampler2D water_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 water_color : source_color = vec4(0.05, 0.16, 0.22, 0.86);
uniform vec4 deep_color : source_color = vec4(0.015, 0.05, 0.08, 1.0);
uniform float wave_speed = 0.06;
uniform float wave_scale = 0.25;
uniform float wave_height = 0.10;

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(v_world.x * 0.55 + TIME * 1.3) * 0.5 + sin(v_world.z * 0.7 - TIME * 1.1) * 0.5;
	VERTEX.y += w * wave_height;
}

void fragment() {
	vec2 uv = v_world.xz * wave_scale;
	vec2 flow = vec2(TIME * wave_speed, TIME * wave_speed * 0.6);
	vec3 n1 = texture(water_normal, uv + flow).rgb * 2.0 - 1.0;
	vec3 n2 = texture(water_normal, uv * 1.9 - flow * 1.4 + vec2(0.37, 0.11)).rgb * 2.0 - 1.0;
	vec3 n = normalize(vec3(n1.xy * 0.7 + n2.xy * 0.5, 1.0));
	// fresnel-ish blend toward deep color at steep view
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = mix(water_color.rgb, deep_color.rgb, fres * 0.6);
	ALPHA = mix(water_color.a, 0.97, fres * 0.5);
	ROUGHNESS = 0.06;
	METALLIC = 0.15;
	SPECULAR = 0.75;
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.4;
	EMISSION = vec3(0.0, 0.02, 0.03) * (0.5 + n2.x);
}
