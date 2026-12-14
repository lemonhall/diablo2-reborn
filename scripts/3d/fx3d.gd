class_name FX3D
## 3D visual effects helpers (particles, lights, spells, damage text).

static var _quad_cache: Dictionary = {}


static func quad_mesh(size: float) -> QuadMesh:
	var k := int(size * 1000.0)
	if _quad_cache.has(k):
		return _quad_cache[k]
	var m := QuadMesh.new()
	m.size = Vector2(size, size)
	_quad_cache[k] = m
	return m


static func particle_mat(tex: String, additive: bool = true, color: Color = Color.WHITE) -> StandardMaterial3D:
	return MatLib.particle(tex, color, additive)


static func gradient_ramp(colors: Array, offsets: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.colors = PackedColorArray(colors)
	g.offsets = PackedFloat32Array(offsets)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


static func make_particles(tex: String, amount: int, lifetime: float, vel_min: float, vel_max: float, size_min: float, size_max: float,
		ramp: GradientTexture1D, spread: float = 25.0, gravity: Vector3 = Vector3(0, 1.2, 0), additive: bool = true, emission_radius: float = 0.2,
		one_shot: bool = false, explosiveness: float = 0.0, local: bool = false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = explosiveness
	p.local_coords = local
	p.emitting = true
	p.visibility_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 14, 16))
	p.draw_pass_1 = quad_mesh(1.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = emission_radius
	pm.direction = Vector3(0, 1, 0)
	pm.spread = spread
	pm.initial_velocity_min = vel_min
	pm.initial_velocity_max = vel_max
	pm.gravity = gravity
	pm.scale_min = size_min
	pm.scale_max = size_max
	pm.color_ramp = ramp
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.damping_min = 0.2
	pm.damping_max = 0.8
	p.process_material = pm
	p.material_override = particle_mat(tex, additive)
	return p


static func add_light(parent: Node3D, color: Color, energy: float, light_range: float, pos: Vector3 = Vector3.ZERO, energy_var: float = 0.25) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.3
	l.position = pos
	l.shadow_enabled = false
	l.light_specular = 0.4
	if energy_var > 0.0:
		l.set_script(load("res://scripts/3d/flicker_light.gd"))
		l.set("base_energy", energy)
	parent.add_child(l)
	return l


static func make_fire(scale: float = 1.0, with_light: bool = true, light_energy: float = 2.2, light_range: float = 8.0, emissions: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = "Fire"
	var ramp := gradient_ramp([Color(1.0, 0.92, 0.6, 0.0), Color(1.0, 0.85, 0.45, 1.0), Color(1.0, 0.5, 0.15, 0.9), Color(0.6, 0.15, 0.05, 0.55), Color(0.1, 0.05, 0.05, 0.0)], [0.0, 0.12, 0.45, 0.75, 1.0])
	var p := make_particles("p_fire_0.png", 26, 0.85, 0.5 * scale, 1.6 * scale, 0.55 * scale, 1.15 * scale, ramp, 22.0, Vector3(0, 1.6, 0), true, 0.28 * scale)
	p.position = Vector3(0, 0.15, 0)
	root.add_child(p)
	if emissions:
		var eramp := gradient_ramp([Color(1.0, 0.8, 0.4, 1.0), Color(1.0, 0.4, 0.1, 0.8), Color(0.5, 0.1, 0.0, 0.0)], [0.0, 0.5, 1.0])
		var e := make_particles("p_ember.png", 10, 2.2, 0.4, 1.2, 0.06, 0.14, eramp, 30.0, Vector3(0.3, 0.4, 0), true, 0.3 * scale)
		e.position = Vector3(0, 0.3, 0)
		root.add_child(e)
	if with_light:
		add_light(root, Color(1.0, 0.62, 0.32), light_energy, light_range, Vector3(0, 0.7, 0), 0.3)
	return root


static func make_smoke_column(scale: float = 1.0) -> GPUParticles3D:
	var ramp := gradient_ramp([Color(0.3, 0.28, 0.26, 0.0), Color(0.28, 0.26, 0.25, 0.5), Color(0.2, 0.2, 0.2, 0.0)], [0.0, 0.25, 1.0])
	var p := make_particles("p_smoke.png", 14, 3.5, 0.4 * scale, 0.9 * scale, 0.8 * scale, 1.8 * scale, ramp, 18.0, Vector3(0.15, 0.5, 0), false, 0.2 * scale)
	return p


## One-shot spark/blood/explosion particle burst.
static func burst(parent: Node3D, pos: Vector3, color: Color, count: int = 18, speed: float = 4.0, life: float = 0.6, size: float = 0.35, tex: String = "p_ember.png", gravity: Vector3 = Vector3(0, -6, 0), additive: bool = true) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.92
	p.emitting = true
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-6, -4, -6), Vector3(12, 10, 12))
	p.draw_pass_1 = quad_mesh(size)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.5
	pm.initial_velocity_max = speed
	pm.gravity = gravity
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.color = color
	pm.color_ramp = gradient_ramp([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0)], [0.0, 0.5, 1.0])
	p.process_material = pm
	p.material_override = particle_mat(tex, additive, Color.WHITE)
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)


## One-shot expanding light flash.
static func flash_light(parent: Node3D, pos: Vector3, color: Color, energy: float = 3.0, light_range: float = 7.0, duration: float = 0.35) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, duration)
	tw.tween_callback(l.queue_free)


static var _label_mat: StandardMaterial3D
static func damage_text(parent: Node3D, pos: Vector3, text: String, color: Color = Color(1, 0.9, 0.8), size: float = 1.0, big: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.pixel_size = 0.0026 * size
	l.font_size = 64 if big else 48
	l.outline_size = 14
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.modulate = color
	l.font = UITheme.font(48, "ui_bold")
	l.render_priority = 10
	parent.add_child(l)
	l.global_position = pos
	var tx := l.global_position + Vector3(randf_range(-0.3, 0.3), 1.5 * size, 0)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position", tx, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.4)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.35).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)
