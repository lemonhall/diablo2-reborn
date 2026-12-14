shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.9;
uniform float vignette_start : hint_range(0.0, 1.0) = 0.42;
uniform float grain_strength : hint_range(0.0, 0.2) = 0.035;
uniform float aberration : hint_range(0.0, 0.01) = 0.0018;
uniform float sharpen : hint_range(0.0, 1.5) = 0.35;
uniform vec3 tint : source_color = vec3(1.0, 0.99, 0.97);
uniform float contrast : hint_range(0.5, 2.0) = 1.05;
uniform float saturation : hint_range(0.0, 2.0) = 1.02;
uniform float damage_flash : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - vec2(0.5);
	float r2 = dot(c, c);
	vec2 dir = c * (aberration * (0.4 + r2 * 5.0));
	vec3 col;
	col.r = texture(screen_tex, uv + dir).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - dir).b;

	// sharpen
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 blur = (texture(screen_tex, uv + vec2(px.x, 0.0)).rgb + texture(screen_tex, uv - vec2(px.x, 0.0)).rgb
		+ texture(screen_tex, uv + vec2(0.0, px.y)).rgb + texture(screen_tex, uv - vec2(0.0, px.y)).rgb) * 0.25;
	col += (col - blur) * sharpen;

	// colour grade
	col *= tint;
	float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(l), col, saturation);
	col = (col - 0.5) * contrast + 0.5;

	// vignette
	float v = smoothstep(vignette_start, 1.05, length(c) * 1.45);
	col *= 1.0 - v * vignette_strength;

	// film grain
	float g = hash(FRAGCOORD.xy + vec2(TIME * 61.0, TIME * 37.0)) - 0.5;
	col += g * grain_strength;

	// damage flash (red edges)
	col = mix(col, vec3(0.55, 0.02, 0.01), damage_flash * smoothstep(0.15, 0.7, length(c)));

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
