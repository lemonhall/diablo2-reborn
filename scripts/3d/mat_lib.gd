class_name MatLib
## Material factory for the 3D renderer (procedural PBR textures in res://assets/gen3d/tex).

const TEX_DIR := "res://assets/gen3d/tex/"
static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _shader_cache: Dictionary = {}


static func tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var full := TEX_DIR + path
	var t: Texture2D = null
	if ResourceLoader.exists(full):
		t = load(full)
	_tex_cache[path] = t
	return t


static func pbr(name: String, uv_scale: float = 0.5, tint: Color = Color.WHITE, rough: float = 0.9, metallic: float = 0.0,
		normal_scale: float = 1.0, emission_energy: float = 0.0, triplanar: bool = false) -> StandardMaterial3D:
	var key := "pbr|%s|%.2f|%s|%.2f|%.2f|%.2f|%.2f|%s" % [name, uv_scale, tint.to_html(), rough, metallic, normal_scale, emission_energy, str(triplanar)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(name + "_albedo.png")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = tex(name + "_normal.png")
	m.normal_scale = normal_scale
	m.roughness = rough
	m.metallic = metallic
	m.metallic_specular = 0.45
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
	if emission_energy > 0.0:
		var et := tex(name + "_emit.png")
		m.emission_enabled = true
		m.emission = Color.WHITE
		m.emission_energy_multiplier = emission_energy
		if et != null:
			m.emission_texture = et
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat_cache[key] = m
	return m


static func detail(kind: String, color: Color, rough: float = 0.85, metallic: float = 0.0, uv_scale: float = 1.0, normal_scale: float = 1.0, emission_energy: float = 0.0) -> StandardMaterial3D:
	var key := "detail|%s|%s|%.2f|%.2f|%.2f|%.2f|%.2f" % [kind, color.to_html(), rough, metallic, uv_scale, normal_scale, emission_energy]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := pbr("mat_" + kind, uv_scale, color, rough, metallic, normal_scale, emission_energy)
	_mat_cache[key] = m
	return m


static func solid(color: Color, rough: float = 0.8, metallic: float = 0.0, emission_energy: float = 0.0) -> StandardMaterial3D:
	var key := "solid|%s|%.2f|%.2f|%.2f" % [color.to_html(), rough, metallic, emission_energy]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metallic
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = Color(color.r, color.g, color.b)
		m.emission_energy_multiplier = emission_energy
	_mat_cache[key] = m
	return m


static func glow(color: Color, energy: float = 3.0) -> StandardMaterial3D:
	var key := "glow|%s|%.2f" % [color.to_html(), energy]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	_mat_cache[key] = m
	return m


static func additive(color: Color, energy: float = 2.0, tex_name: String = "") -> StandardMaterial3D:
	var key := "add|%s|%.2f|%s" % [color.to_html(), energy, tex_name]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, color.a)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if tex_name != "":
		m.albedo_texture = tex(tex_name)
	m.no_depth_test = false
	m.vertex_color_use_as_albedo = true
	_mat_cache[key] = m
	return m


static var _foliage_shader: Shader = null


static func card(tex_name: String, tint: Color = Color.WHITE, energy_boost: float = 0.0, wind: bool = true) -> Material:
	if wind:
		var sway: float = 0.05
		if tex_name.begins_with("card_grass"):
			sway = 0.075
		elif tex_name.begins_with("card_fern"):
			sway = 0.05
		elif tex_name.contains("pine"):
			sway = 0.028
		elif tex_name.contains("palm"):
			sway = 0.05
		elif tex_name.contains("moss"):
			sway = 0.028
		elif tex_name.contains("oak") or tex_name.contains("leaves"):
			sway = 0.045
		var fkey := "foliage|%s|%s|%.2f|%.3f" % [tex_name, tint.to_html(), energy_boost, sway]
		if _mat_cache.has(fkey):
			return _mat_cache[fkey]
		if _foliage_shader == null:
			_foliage_shader = load("res://shaders/foliage.gdshader")
		var fm := ShaderMaterial.new()
		fm.shader = _foliage_shader
		fm.set_shader_parameter("albedo_tex", tex(tex_name))
		fm.set_shader_parameter("tint", tint)
		fm.set_shader_parameter("sway_amp", sway)
		fm.set_shader_parameter("sway_speed", 1.5)
		fm.set_shader_parameter("backlight_col", Color(0.26, 0.3, 0.18) * (1.0 + energy_boost))
		_mat_cache[fkey] = fm
		return fm
	var key := "card|%s|%s|%.2f|%s" % [tex_name, tint.to_html(), energy_boost, str(wind)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(tex_name)
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	m.metallic_specular = 0.2
	m.backlight_enabled = true
	m.backlight = Color(0.35, 0.4, 0.25) * 0.6
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if wind:
		m.vertex_color_use_as_albedo = false
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	_mat_cache[key] = m
	return m


static func decal(tex_name: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key := "decal|%s|%s" % [tex_name, tint.to_html()]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(tex_name)
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	_mat_cache[key] = m
	return m


static func particle(tex_name: String, color: Color = Color.WHITE, additive_blend: bool = true, unshaded: bool = true) -> StandardMaterial3D:
	var key := "particle|%s|%s|%s|%s" % [tex_name, color.to_html(), str(additive_blend), str(unshaded)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(tex_name)
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive_blend:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mat_cache[key] = m
	return m


static func ghost(color: Color, alpha: float = 0.45, energy: float = 1.0) -> StandardMaterial3D:
	var key := "ghost|%s|%.2f|%.2f" % [color.to_html(), alpha, energy]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 0.8
	_mat_cache[key] = m
	return m


static func shader_mat(shader: Shader, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


static func terrain_material(ground: String, second: String, path: String, tint: Color = Color.WHITE, wet: float = 0.0, shore_kind: int = 0) -> ShaderMaterial:
	var key := "terrain|%s|%s|%s|%s|%.2f|%d" % [ground, second, path, tint.to_html(), wet, shore_kind]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var sh: Shader = load("res://shaders/terrain.gdshader")
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ground_albedo", tex(ground + "_albedo.png"))
	m.set_shader_parameter("ground_normal", tex(ground + "_normal.png"))
	m.set_shader_parameter("second_albedo", tex(second + "_albedo.png"))
	m.set_shader_parameter("second_normal", tex(second + "_normal.png"))
	m.set_shader_parameter("path_albedo", tex(path + "_albedo.png"))
	m.set_shader_parameter("path_normal", tex(path + "_normal.png"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("wet", wet)
	m.set_shader_parameter("shore_kind", shore_kind)
	_mat_cache[key] = m
	return m


static func water_material(color: Color = Color(0.05, 0.16, 0.22, 0.86)) -> ShaderMaterial:
	var key := "water|%s" % color.to_html()
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("water_color", color)
	m.set_shader_parameter("water_normal", tex("water_normal.png"))
	_mat_cache[key] = m
	return m


static func lava_material() -> ShaderMaterial:
	var key := "lava_mat"
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lava.gdshader")
	_mat_cache[key] = m
	return m
