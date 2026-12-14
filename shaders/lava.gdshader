shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform float flow_speed = 0.045;
uniform float glow_energy = 3.4;

varying vec3 v_world;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5; float s = 0.0;
	for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + vec2(11.7, 5.3); a *= 0.5; }
	return s;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(v_world.x * 0.8 + TIME * 1.6) * 0.5 + sin(v_world.z * 0.9 - TIME * 1.3) * 0.5;
	VERTEX.y += w * 0.06;
}

void fragment() {
	vec2 p = v_world.xz * 0.22;
	p += vec2(TIME * flow_speed, TIME * flow_speed * 0.7);
	float n = fbm(p + vec2(0.0, TIME * flow_speed * 1.7));
	float n2 = fbm(p * 2.1 - vec2(TIME * flow_speed * 1.3, 0.0));
	float heat = smoothstep(0.42, 0.75, n * 0.6 + n2 * 0.5 + 0.08 * sin(TIME * 0.7));
	vec3 crust = vec3(0.045, 0.02, 0.015);
	vec3 hot = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.72, 0.25), smoothstep(0.55, 0.9, heat + n2 * 0.2));
	ALBEDO = mix(crust, vec3(0.18, 0.05, 0.02), heat);
	EMISSION = hot * heat * glow_energy;
	ROUGHNESS = 0.9;
	NORMAL_MAP = normalize(vec3((n2 - 0.5) * 0.8, (n - 0.5) * 0.8, 0.7)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
