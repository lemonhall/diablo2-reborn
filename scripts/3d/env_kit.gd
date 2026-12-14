class_name EnvKit
## Environment / lighting / post-processing presets for the 3D renderer.

const PRESETS := {
	"day_grass": {
		"bg": Color(0.03, 0.04, 0.05), "ambient": Color(0.45, 0.5, 0.62), "ambient_energy": 0.8,
		"sun": Color(1.0, 0.86, 0.68), "sun_energy": 2.4, "sun_rot": Vector3(-40, -35, 0),
		"fog": Color(0.35, 0.4, 0.46), "fog_density": 0.004, "vol_density": 0.004, "vol_albedo": Color(0.75, 0.8, 0.86),
		"exposure": 1.05, "glow": 0.55, "tint": Color(1.0, 0.985, 0.95), "contrast": 1.06, "saturation": 1.0,
		"vignette": 0.85, "grain": 0.03, "aberration": 0.0015, "sharpen": 0.35, "hero_energy": 0.5, "hero_color": Color(1.0, 0.82, 0.62), "hero_range": 9.0,
	},
	"dusk": {
		"bg": Color(0.025, 0.02, 0.035), "ambient": Color(0.36, 0.32, 0.46), "ambient_energy": 0.78,
		"sun": Color(1.0, 0.68, 0.48), "sun_energy": 2.3, "sun_rot": Vector3(-28, -52, 0),
		"fog": Color(0.2, 0.14, 0.17), "fog_density": 0.004, "vol_density": 0.008, "vol_albedo": Color(0.68, 0.56, 0.56),
		"exposure": 1.12, "glow": 0.72, "tint": Color(1.0, 0.96, 0.92), "contrast": 1.07, "saturation": 1.02,
		"vignette": 0.9, "grain": 0.035, "aberration": 0.0018, "sharpen": 0.35, "hero_energy": 0.9, "hero_color": Color(1.0, 0.78, 0.55), "hero_range": 10.0,
	},
	"dungeon": {
		"bg": Color(0.02, 0.025, 0.038), "ambient": Color(0.46, 0.5, 0.64), "ambient_energy": 1.0,
		"sun": Color(0.6, 0.7, 0.95), "sun_energy": 0.85, "sun_rot": Vector3(-55, 20, 0),
		"fog": Color(0.05, 0.06, 0.09), "fog_density": 0.008, "vol_density": 0.012, "vol_albedo": Color(0.5, 0.55, 0.68),
		"exposure": 1.16, "glow": 0.8, "tint": Color(0.95, 0.96, 1.0), "contrast": 1.06, "saturation": 0.98,
		"vignette": 0.95, "grain": 0.04, "aberration": 0.0022, "sharpen": 0.4, "hero_energy": 4.2, "hero_color": Color(1.0, 0.78, 0.55), "hero_range": 17.0,
	},
	"cave": {
		"bg": Color(0.026, 0.022, 0.02), "ambient": Color(0.56, 0.48, 0.38), "ambient_energy": 1.15,
		"sun": Color(0.68, 0.62, 0.55), "sun_energy": 0.95, "sun_rot": Vector3(-55, 20, 0),
		"fog": Color(0.06, 0.05, 0.045), "fog_density": 0.008, "vol_density": 0.013, "vol_albedo": Color(0.58, 0.5, 0.4),
		"exposure": 1.18, "glow": 0.8, "tint": Color(1.0, 0.96, 0.9), "contrast": 1.05, "saturation": 1.0,
		"vignette": 0.95, "grain": 0.04, "aberration": 0.0022, "sharpen": 0.4, "hero_energy": 4.4, "hero_color": Color(1.0, 0.76, 0.52), "hero_range": 17.0,
	},
	"desert_day": {
		"bg": Color(0.1, 0.09, 0.07), "ambient": Color(0.55, 0.5, 0.42), "ambient_energy": 0.82,
		"sun": Color(1.0, 0.9, 0.72), "sun_energy": 2.8, "sun_rot": Vector3(-48, -30, 0),
		"fog": Color(0.55, 0.45, 0.3), "fog_density": 0.004, "vol_density": 0.003, "vol_albedo": Color(0.9, 0.8, 0.6),
		"exposure": 1.0, "glow": 0.5, "tint": Color(1.0, 0.97, 0.9), "contrast": 1.06, "saturation": 1.02,
		"vignette": 0.8, "grain": 0.03, "aberration": 0.0015, "sharpen": 0.3, "hero_energy": 0.4, "hero_color": Color(1.0, 0.85, 0.65), "hero_range": 8.0,
	},
	"jungle": {
		"bg": Color(0.02, 0.035, 0.025), "ambient": Color(0.34, 0.42, 0.35), "ambient_energy": 0.72,
		"sun": Color(0.88, 0.98, 0.78), "sun_energy": 2.0, "sun_rot": Vector3(-44, -30, 0),
		"fog": Color(0.16, 0.26, 0.19), "fog_density": 0.012, "vol_density": 0.01, "vol_albedo": Color(0.6, 0.76, 0.62),
		"exposure": 1.06, "glow": 0.55, "tint": Color(0.95, 1.0, 0.92), "contrast": 1.06, "saturation": 0.98,
		"vignette": 0.9, "grain": 0.035, "aberration": 0.0018, "sharpen": 0.35, "hero_energy": 0.9, "hero_color": Color(1.0, 0.82, 0.58), "hero_range": 9.0,
	},
	"hell": {
		"bg": Color(0.04, 0.018, 0.016), "ambient": Color(0.52, 0.38, 0.34), "ambient_energy": 0.78,
		"sun": Color(1.0, 0.78, 0.66), "sun_energy": 2.25, "sun_rot": Vector3(-35, -50, 0),
		"fog": Color(0.22, 0.09, 0.07), "fog_density": 0.010, "vol_density": 0.008, "vol_albedo": Color(0.72, 0.4, 0.28),
		"exposure": 1.04, "glow": 0.72, "tint": Color(1.0, 0.96, 0.94), "contrast": 1.08, "saturation": 0.86,
		"vignette": 0.95, "grain": 0.04, "aberration": 0.0022, "sharpen": 0.4, "hero_energy": 0.7, "hero_color": Color(1.0, 0.68, 0.46), "hero_range": 10.0,
	},
	"snow": {
		"bg": Color(0.06, 0.075, 0.11), "ambient": Color(0.44, 0.5, 0.66), "ambient_energy": 0.6,
		"sun": Color(0.86, 0.92, 1.0), "sun_energy": 1.5, "sun_rot": Vector3(-38, -30, 0),
		"fog": Color(0.36, 0.42, 0.54), "fog_density": 0.006, "vol_density": 0.007, "vol_albedo": Color(0.78, 0.84, 0.94),
		"exposure": 0.9, "glow": 0.42, "tint": Color(0.95, 0.97, 1.0), "contrast": 1.02, "saturation": 0.9,
		"vignette": 0.85, "grain": 0.035, "aberration": 0.0018, "sharpen": 0.35, "hero_energy": 0.8, "hero_color": Color(1.0, 0.8, 0.58), "hero_range": 10.0,
	},
	"ice_dungeon": {
		"bg": Color(0.008, 0.012, 0.02), "ambient": Color(0.25, 0.35, 0.52), "ambient_energy": 0.5,
		"sun": Color(0.6, 0.8, 1.0), "sun_energy": 0.75, "sun_rot": Vector3(-50, 20, 0),
		"fog": Color(0.05, 0.09, 0.14), "fog_density": 0.018, "vol_density": 0.018, "vol_albedo": Color(0.5, 0.66, 0.86),
		"exposure": 1.1, "glow": 0.85, "tint": Color(0.94, 0.97, 1.0), "contrast": 1.07, "saturation": 0.98,
		"vignette": 1.0, "grain": 0.04, "aberration": 0.0022, "sharpen": 0.4, "hero_energy": 2.8, "hero_color": Color(0.72, 0.86, 1.0), "hero_range": 12.0,
	},
}

static var _env_cache: Dictionary = {}


static func make_environment() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.05
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	e.glow_intensity = 0.6
	e.glow_strength = 1.0
	e.glow_bloom = 0.1
	e.glow_hdr_threshold = 0.95
	e.glow_hdr_scale = 2.0
	var levels := [0.0, 0.35, 0.65, 0.9, 0.65, 0.35, 0.2]
	for i in range(1, 7):
		e.set_glow_level(i, levels[i])
	e.ssao_enabled = true
	e.ssao_radius = 1.6
	e.ssao_intensity = 2.4
	e.ssao_power = 1.6
	e.ssao_detail = 0.5
	e.ssao_horizon = 0.06
	e.ssao_sharpness = 0.98
	e.ssao_light_affect = 0.25
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_sky_affect = 0.3
	e.volumetric_fog_enabled = true
	e.volumetric_fog_length = 72.0
	e.volumetric_fog_detail_spread = 1.5
	e.volumetric_fog_ambient_inject = 0.25
	e.volumetric_fog_anisotropy = 0.35
	e.volumetric_fog_gi_inject = 0.0
	e.volumetric_fog_temporal_reprojection_enabled = true
	e.volumetric_fog_temporal_reprojection_amount = 0.9
	e.adjustment_enabled = true
	return e


static func apply_preset(env: Environment, sun: DirectionalLight3D, post_mat: ShaderMaterial, preset: String) -> void:
	var p: Dictionary = PRESETS.get(preset, PRESETS["day_grass"])
	env.background_color = p.bg
	env.ambient_light_color = p.ambient
	env.ambient_light_energy = float(p.ambient_energy)
	env.fog_light_color = p.fog
	env.fog_density = float(p.fog_density)
	env.volumetric_fog_density = float(p.vol_density)
	env.volumetric_fog_albedo = p.vol_albedo
	env.tonemap_exposure = float(p.exposure)
	env.glow_intensity = float(p.glow)
	env.adjustment_contrast = float(p.contrast)
	env.adjustment_saturation = float(p.saturation)
	if sun:
		sun.light_color = p.sun
		sun.light_energy = float(p.sun_energy)
		sun.rotation_degrees = p.sun_rot
	if post_mat:
		post_mat.set_shader_parameter("vignette_strength", float(p.vignette))
		post_mat.set_shader_parameter("grain_strength", float(p.grain))
		post_mat.set_shader_parameter("aberration", float(p.aberration))
		post_mat.set_shader_parameter("sharpen", float(p.sharpen))
		post_mat.set_shader_parameter("tint", p.tint)
		post_mat.set_shader_parameter("contrast", float(p.contrast))
		post_mat.set_shader_parameter("saturation", float(p.saturation))


static func preset_hero_light(preset: String) -> Dictionary:
	var p: Dictionary = PRESETS.get(preset, PRESETS["day_grass"])
	return {"energy": float(p.hero_energy), "color": p.hero_color, "range": float(p.hero_range)}


static func make_post_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/post.gdshader")
	return m
