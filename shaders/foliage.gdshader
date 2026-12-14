shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float sway_amp = 0.05;
uniform float sway_speed = 1.5;
uniform vec3 backlight_col : source_color = vec3(0.2, 0.24, 0.16);

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// uv.y == 0 at the top of our foliage quads/grass cards -> top sways most
	float w = clamp(1.0 - UV.y, 0.0, 1.0);
	float ph = origin.x * 0.55 + origin.z * 0.41;
	float t = TIME * sway_speed;
	float s = sin(t + ph) + 0.4 * sin(t * 2.1 + ph * 1.7);
	float c = cos(t * 0.85 + ph * 1.3);
	VERTEX.x += s * sway_amp * w;
	VERTEX.z += c * sway_amp * 0.65 * w;
	VERTEX.y += sin(t * 1.3 + ph) * sway_amp * 0.12 * w;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	if (c.a < 0.42) {
		discard;
	}
	ALBEDO = c.rgb * tint.rgb;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	SPECULAR = 0.2;
	BACKLIGHT = backlight_col;
}
