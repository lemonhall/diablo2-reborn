class_name Showcase
extends Node3D
## Character close-up stage used for visual QA screenshots.

var env: WorldEnvironment
var sun: DirectionalLight3D
var cam: Camera3D
var models: Array = []
var post_mat: ShaderMaterial
var backdrop: MeshInstance3D


func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	env = WorldEnvironment.new()
	env.environment = EnvKit.make_environment()
	add_child(env)
	EnvKit.apply_preset(env.environment, sun, null, "day_grass")
	if env.environment:
		env.environment.volumetric_fog_enabled = false
		env.environment.fog_density = 0.002
		env.environment.ssao_enabled = true
		add_child(_make_fill())
	# stage floor
	var floor_mat := MatLib.pbr("stone_floor", 0.8, Color(0.82, 0.8, 0.76), 0.85)
	backdrop = MeshKit.plane(40.0, 40.0, floor_mat, Vector3.ZERO, 12)
	add_child(backdrop)
	# back wall
	var wall := MeshKit.box(Vector3(18, 7, 0.3), MatLib.pbr("brick_crypt", 0.7, Color(0.7, 0.68, 0.7), 0.9), Vector3(0, 3.5, -4.2))
	add_child(wall)
	cam = Camera3D.new()
	cam.fov = 26.0
	cam.near = 0.1
	cam.far = 200.0
	add_child(cam)
	cam.current = true
	# post processing
	post_mat = EnvKit.make_post_material()
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var rect := ColorRect.new()
	rect.material = post_mat
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	post_mat.set_shader_parameter("vignette_strength", 0.5)
	post_mat.set_shader_parameter("grain_strength", 0.02)


func _make_fill() -> Node3D:
	# soft rim/fill light from the front-left to reveal the silhouettes
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.75, 0.82, 1.0)
	fill.light_energy = 1.4
	fill.omni_range = 14.0
	fill.position = Vector3(-3.0, 2.6, 3.5)
	fill.shadow_enabled = false
	add_child(fill)
	var rim := OmniLight3D.new()
	rim.light_color = Color(1.0, 0.8, 0.55)
	rim.light_energy = 1.6
	rim.omni_range = 12.0
	rim.position = Vector3(3.0, 2.8, -1.5)
	rim.shadow_enabled = false
	add_child(rim)
	return fill


func setup(kinds: Array, poses: Array, spacing: float = 1.5, dist: float = 5.5, yaw: float = 0.0) -> void:
	var n: int = kinds.size()
	var any_tree: bool = false
	var any_prop: bool = false
	for i in n:
		var kind: String = str(kinds[i]).strip_edges()
		if kind == "":
			continue
		var parts: PackedStringArray = kind.split(":")
		var spec: String = parts[0]
		var tint := Color.WHITE
		if parts.size() > 1:
			tint = Color.html("#" + parts[1])
		var sc_override := 1.0
		if parts.size() > 2:
			sc_override = float(parts[2])
		var m: Node3D
		if spec == "dummy" or spec == "training_dummy":
			m = CharCreatures2.build_dummy(sc_override)
		elif spec.begins_with("tree_") or spec.begins_with("prop_"):
			any_prop = true
			if spec.begins_with("tree_"):
				any_tree = true
			var pname: String = spec.trim_prefix("prop_")
			if parts.size() > 1 and parts[1].is_valid_int():
				pass
			m = PropFactory.make(pname, 1000 + i * 37)
			if sc_override != 1.0:
				m.scale *= sc_override
		else:
			m = CharBuilder.build(spec, tint, sc_override)
		m.position = Vector3((float(i) - float(n - 1) * 0.5) * spacing, 0.0, 0.0)
		add_child(m)
		if m is ActorModel:
			models.append(m)
			var pose: String = str(poses[i]) if i < poses.size() else "idle"
			if pose != "":
				_apply_pose(m, pose)
	# camera framing
	var width: float = maxf(1.0, float(n - 1) * spacing + 1.1)
	var fov_v: float = deg_to_rad(cam.fov)
	var aspect: float = 16.0 / 9.0
	var need_w: float = width * 0.5 / (tan(fov_v * 0.5) * aspect)
	var frame_h: float = 6.4 if any_tree else (2.2 if any_prop else 1.35)
	var need_h: float = frame_h / tan(fov_v * 0.5)
	var d: float = maxf(dist, maxf(need_w, need_h) * 1.06)
	var target := Vector3(0.0, 3.7 if any_tree else (1.0 if any_prop else 1.02), 0.0)
	cam.position = target + Vector3(sin(deg_to_rad(yaw)) * d, 0.35 if not any_tree else 1.6, cos(deg_to_rad(yaw)) * d)
	cam.look_at(target, Vector3.UP)


func _apply_pose(m: ActorModel, pose: String) -> void:
	var pp: PackedStringArray = pose.split(":")
	var pname: String = pp[0]
	var ph: float = float(pp[1]) if pp.size() > 1 else 0.0
	var big := 1000.0
	match pname:
		"walk":
			m.set_move(clampf(ph if ph > 0.0 else 1.0, 0.0, 1.0))
		"run":
			m.set_move(1.0)
		"attack":
			m.play_action("attack", big, "")
			m.action_t = big * (1.0 - ph)
		"attack_bow":
			m.play_action("attack", big, "bow")
			m.action_t = big * (1.0 - ph)
		"cast":
			m.play_action("cast", big, "cast")
			m.action_t = big * (1.0 - ph)
		"hit":
			if m.kind == "dummy":
				m.hit_flash()
				m.hit_flash()
			else:
				m.play_action("hit", big, "")
				m.action_t = big * (1.0 - ph)
		"dead":
			m.die()
			m.dead_t = maxf(0.01, ph if ph > 0.0 else 0.7)
		_:
			pass

