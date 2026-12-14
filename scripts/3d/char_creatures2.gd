class_name CharCreatures2
## v2 non-humanoid creatures: quad beasts, spiders/scarabs, birds and worm-like monsters.
## Exposes build_quad/build_spider/build_bird/build_worm. Rig data contracts are consumed by ActorModel.

static func _tc(c: Color, tint: Color) -> Color:
	return CharBuilder2._tc(c, tint)


static func _sw(p: Node3D, pts: Array, radii: Array, mat: Material, segs: int = 8, caps: bool = true, flat: Vector2 = Vector2.ONE) -> MeshInstance3D:
	return CharBuilder2._sw(p, pts, radii, mat, segs, caps, flat)


static func _sp(p: Node3D, r: float, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return CharBuilder2._sp(p, r, mat, pos, scl, rot)


static func _loft(p: Node3D, rings: Array, mat: Material, segs: int = 14, cap_top: bool = true, cap_bottom: bool = true) -> MeshInstance3D:
	return CharBuilder2._loft(p, rings, mat, segs, cap_top, cap_bottom)


static func _cyl(p: Node3D, rt: float, rb: float, h: float, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, segs: int = 10) -> MeshInstance3D:
	return CharBuilder2._cyl(p, rt, rb, h, mat, pos, rot, segs)


static func _box(p: Node3D, sz: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return CharBuilder2._box(p, sz, mat, pos, rot)


static func _torus(p: Node3D, ri: float, ro: float, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return CharBuilder2._torus(p, ri, ro, mat, pos, rot, scl)


static func _cone(p: Node3D, r: float, h: float, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, segs: int = 8) -> MeshInstance3D:
	return CharBuilder2._cone(p, r, h, mat, pos, rot, segs)


static func _ring(y: float, rx: float, rz: float, cz: float = 0.0, cx: float = 0.0) -> Dictionary:
	return CharBuilder2._ring(y, rx, rz, cz, cx)


static func _loop(p: Node3D, center: Vector3, rx: float, ry: float, mat: Material, r: float, segs: int = 20, plane: String = "xz", zb: float = 0.0, flat: Vector2 = Vector2.ONE) -> MeshInstance3D:
	return CharBuilder2._loop(p, center, rx, ry, mat, r, segs, plane, zb, flat)


# ===========================================================================
# QUAD BEAST (quill rat)
# ===========================================================================
static func build_quad(spec: Dictionary, tint: Color, scale_override: float) -> ActorModel:
	var model := ActorModel.new()
	model.kind = "quad"
	var s: float = float(spec.get("height", 1.0)) * (scale_override if scale_override > 0.0 else 1.0)
	model.scale = Vector3(s, s, s)
	var rig: Dictionary = model.rig
	var body_c: Color = _tc(spec.get("body", Color(0.4, 0.3, 0.22)), tint)
	var fur: Material = MatLib.detail("leather", body_c, 0.9, 0.0, 2.4, 1.6)
	var fur_l: Material = MatLib.detail("leather", body_c.lightened(0.16), 0.9, 0.0, 2.4, 1.6)
	var fur_d: Material = MatLib.detail("leather", body_c.darkened(0.4), 0.9, 0.0, 2.4, 1.6)
	var spike_m: Material = MatLib.detail("bone", _tc(spec.get("spike", Color(0.82, 0.76, 0.6)), tint), 0.55, 0.0, 2.0, 1.3)
	var dark_m: Material = MatLib.solid(Color(0.02, 0.015, 0.012), 0.7)
	var claw_m: Material = MatLib.detail("bone", Color(0.16, 0.13, 0.1), 0.5, 0.0, 2.0, 1.0)
	var eye_m: Material = MatLib.glow(spec.get("eye_glow", Color(1.0, 0.7, 0.3)), 2.6)
	var tooth_m: Material = MatLib.solid(Color(0.9, 0.86, 0.72), 0.35)
	var body_y := 0.64
	var body := CharBuilder._register_joint(model, "body", Vector3(0, body_y, 0), rig)
	model.base = {"body_y": body_y, "scale": s, "leg_l1": 0.2, "leg_l2": 0.22, "ankle": 0.055}
	model.extra = {"legs": []}
	# torso sweep
	_sw(body, [Vector3(0, 0.0, -0.56), Vector3(0, 0.02, -0.36), Vector3(0, 0.035, -0.06), Vector3(0, 0.04, 0.24), Vector3(0, 0.06, 0.46), Vector3(0, 0.07, 0.56)],
		[0.16, 0.29, 0.335, 0.32, 0.25, 0.19], fur, 16, true, Vector2(1.0, 0.92))
	_sw(body, [Vector3(0, -0.04, -0.5), Vector3(0, -0.045, -0.1), Vector3(0, -0.04, 0.2), Vector3(0, -0.02, 0.42)], [0.12, 0.25, 0.25, 0.16], fur_l, 14, true, Vector2(0.92, 0.8))
	for s2 in [-1, 1]:
		_sp(body, 0.23, fur, Vector3(s2 * 0.19, -0.01, -0.4), Vector3(0.82, 0.95, 1.0))
		_sp(body, 0.2, fur, Vector3(s2 * 0.18, -0.01, 0.3), Vector3(0.82, 0.95, 1.0))
	# quills: rows on the back, leaning backwards
	var rows: Array = [-0.46, -0.3, -0.14, 0.02, 0.18, 0.32]
	for r_i in rows.size():
		var z: float = float(rows[r_i])
		var t: float = clampf((z + 0.5) / 0.9, 0.0, 1.0)
		var top_y: float = 0.27 + 0.08 * t
		for c_i in 4:
			var x: float = (float(c_i) - 1.5) * 0.14
			var h: float = (0.34 + 0.2 * sin(float(r_i) * 1.3 + float(c_i))) * (1.05 - 0.3 * t)
			var lean: float = 0.32
			_sw(body, [Vector3(x, top_y - 0.06, z), Vector3(x * 1.08, top_y + h * 0.5, z - h * lean * 0.5), Vector3(x * 1.14, top_y + h, z - h * lean)],
				[0.052, 0.038, 0.004], spike_m, 6)
		# small flank quills
		for s3 in [-1, 1]:
			_sw(body, [Vector3(s3 * 0.27, 0.1, z), Vector3(s3 * 0.36, 0.2, z - 0.05), Vector3(s3 * 0.4, 0.3, z - 0.14)], [0.04, 0.03, 0.004], spike_m, 5)
	# head
	var head := CharBuilder._register_joint(body, "head", Vector3(0, 0.14, 0.5), rig)
	_sp(head, 0.2, fur, Vector3(0, 0.02, 0.02), Vector3(0.92, 0.9, 1.05))
	_sp(head, 0.17, fur_l, Vector3(0, 0.02, 0.14), Vector3(0.9, 0.75, 1.0))
	_sw(head, [Vector3(0, 0.0, 0.14), Vector3(0, -0.02, 0.3), Vector3(0, -0.035, 0.42), Vector3(0, -0.04, 0.5)], [0.145, 0.115, 0.085, 0.055], fur_l, 12, true, Vector2(0.95, 0.86))
	_sp(head, 0.045, dark_m, Vector3(0, -0.025, 0.53), Vector3(1.0, 0.8, 0.8))
	# mouth / incisors
	_sw(head, [Vector3(0, -0.1, 0.26), Vector3(0, -0.115, 0.38), Vector3(0, -0.105, 0.47)], [0.09, 0.075, 0.05], fur, 10, true, Vector2(0.95, 0.6))
	for sd in [-1, 1]:
		_box(head, Vector3(0.032, 0.095, 0.028), tooth_m, Vector3(sd * 0.032, -0.1, 0.455), Vector3(-18, 0, 0))
		# ears
		_sp(head, 0.09, fur, Vector3(sd * 0.15, 0.2, -0.02), Vector3(0.5, 0.86, 0.32), Vector3(0, 0, sd * 18))
		_sp(head, 0.06, fur_l, Vector3(sd * 0.16, 0.2, 0.0), Vector3(0.42, 0.7, 0.14), Vector3(0, 0, sd * 18))
		# eyes
		_sp(head, 0.05, dark_m, Vector3(sd * 0.106, 0.085, 0.12), Vector3(0.8, 0.9, 0.5))
		_sp(head, 0.036, eye_m, Vector3(sd * 0.108, 0.088, 0.14), Vector3(1.0, 0.9, 0.75))
		_sp(head, 0.012, dark_m, Vector3(sd * 0.108, 0.088, 0.17))
		# cheeks + whiskers
		_sp(head, 0.075, fur, Vector3(sd * 0.1, -0.02, 0.2), Vector3(0.8, 0.75, 0.8))
		for w_i in 3:
			_sw(head, [Vector3(sd * 0.09, -0.03, 0.34), Vector3(sd * 0.24, -0.02 + w_i * 0.025, 0.38 + w_i * 0.02), Vector3(sd * 0.36, 0.01 + w_i * 0.05, 0.32 + w_i * 0.03)], [0.007, 0.005, 0.002], dark_m, 4)
	_sw(head, [Vector3(-0.07, 0.105, 0.13), Vector3(0, 0.125, 0.19), Vector3(0.07, 0.105, 0.13)], [0.03, 0.036, 0.03], fur, 7, true, Vector2(1.0, 0.55))
	# tail (quilled)
	var tail := CharBuilder._register_joint(body, "tail", Vector3(0, 0.1, -0.56), rig)
	_sw(tail, [Vector3(0, -0.02, 0.02), Vector3(0, 0.08, -0.16), Vector3(0, 0.2, -0.34), Vector3(0, 0.34, -0.48), Vector3(0, 0.48, -0.56)], [0.075, 0.06, 0.05, 0.036, 0.006], fur_d, 9)
	for k in 4:
		var tz: float = -0.06 - k * 0.1
		var ty: float = 0.08 + k * 0.08
		_sw(tail, [Vector3(0, ty, tz), Vector3(0.09 if k % 2 == 0 else -0.09, ty + 0.18, tz - 0.06), Vector3(0.13 if k % 2 == 0 else -0.13, ty + 0.34, tz - 0.14)], [0.042, 0.03, 0.004], spike_m, 5)
	# legs (2-bone chains, IK driven)
	for sd in [-1, 1]:
		for fr in [-1, 1]:
			var root := Vector3(sd * 0.19, -0.17, 0.3 * fr)
			var lname := "leg_%s_%s" % ["l" if sd < 0 else "r", "f" if fr > 0 else "b"]
			var upper := CharBuilder._register_joint(body, lname, root, rig)
			_sw(upper, [Vector3(0, 0.03, 0), Vector3(0, -0.06, 0.005), Vector3(0, -0.18, 0)], [0.1, 0.088, 0.062], fur, 10)
			_sp(upper, 0.095, fur, Vector3(0, 0.0, 0), Vector3(0.92, 0.95, 1.0))
			var lower := CharBuilder._register_joint(upper, "l_%s_%s" % ["l" if sd < 0 else "r", "f" if fr > 0 else "b"], Vector3(0, -0.2, 0), rig)
			_sw(lower, [Vector3(0, 0.01, 0), Vector3(0, -0.1, 0.003), Vector3(0, -0.2, 0)], [0.062, 0.05, 0.042], fur_d, 9)
			_sp(lower, 0.07, fur_d, Vector3(0, -0.2, 0.025), Vector3(0.9, 0.62, 1.2))
			for c_i2 in 3:
				_cone(lower, 0.016, 0.065, claw_m, Vector3((float(c_i2) - 1.0) * 0.035, -0.215, 0.1), Vector3(100, 0, 0), 5)
			model.extra.legs.append({"upper": upper, "lower": lower, "side": sd, "front": fr, "root": root})
	model.merge_child_meshes()
	model.register_meshes(model)
	model.reset_anim()
	return model


# ===========================================================================
# SPIDER / SCARAB
# ===========================================================================
static func build_spider(spec: Dictionary, tint: Color, scale_override: float) -> ActorModel:
	var model := ActorModel.new()
	model.kind = "spider"
	var shell: bool = bool(spec.get("shell", false))
	var s: float = (scale_override if scale_override > 0.0 else 1.0) * (0.9 if shell else 1.0)
	model.scale = Vector3(s, s, s)
	var rig: Dictionary = model.rig
	var body_c: Color = _tc(spec.get("body", Color(0.16, 0.14, 0.17)), tint)
	var chitin: Material = MatLib.detail("leather", body_c, 0.36 if shell else 0.44, 0.35 if shell else 0.2, 2.6, 1.5)
	var chitin_l: Material = MatLib.detail("leather", body_c.lightened(0.2), 0.4, 0.3, 2.6, 1.4)
	var dark: Material = MatLib.detail("leather", body_c.darkened(0.45), 0.42, 0.28, 2.6, 1.4)
	var mark_m: Material = MatLib.glow(spec.get("mark", Color(0.7, 0.25, 0.15)), 0.9)
	var eye_m: Material = MatLib.glow(spec.get("eye_glow", Color(1.0, 0.4, 0.25)), 2.8)
	var body_y := 0.86 if not shell else 0.52
	var body := CharBuilder._register_joint(model, "body", Vector3(0, body_y, 0), rig)
	var pairs: int = int(spec.get("leg_pairs", 4))
	model.base = {"body_y": body_y, "scale": s, "stride": 0.2, "lift": 0.11}
	model.extra = {"legs": []}
	if shell:
		# scarab: rounded armored shell, two elytra, horn, mandibles
		_sp(body, 0.36, chitin, Vector3(0, 0.02, -0.18), Vector3(1.08, 0.78, 1.22))
		for sd in [-1, 1]:
			_sp(body, 0.23, chitin_l, Vector3(sd * 0.12, 0.16, -0.2), Vector3(0.74, 0.56, 1.35), Vector3(0, 0, sd * -14))
			_sw(body, [Vector3(sd * 0.02, 0.35, -0.52), Vector3(sd * 0.04, 0.33, -0.2), Vector3(sd * 0.04, 0.27, 0.1)], [0.02, 0.028, 0.016], dark, 6)
		_sp(body, 0.2, dark, Vector3(0, -0.1, -0.1), Vector3(1.0, 0.55, 1.25))
		# head
		_sp(body, 0.16, chitin, Vector3(0, 0.0, 0.34), Vector3(0.95, 0.8, 0.95))
		for sd in [-1, 1]:
			_sw(body, [Vector3(sd * 0.08, 0.0, 0.44), Vector3(sd * 0.12, -0.02, 0.54), Vector3(sd * 0.05, -0.06, 0.6)], [0.035, 0.026, 0.006], dark, 6)
			_sp(body, 0.03, eye_m, Vector3(sd * 0.1, 0.06, 0.44), Vector3(0.9, 0.8, 0.8))
			_sp(body, 0.016, eye_m, Vector3(sd * 0.05, 0.11, 0.44))
		# big head horn + two side horns
		_sw(body, [Vector3(0, 0.1, 0.4), Vector3(0, 0.3, 0.46), Vector3(0, 0.45, 0.42), Vector3(0, 0.5, 0.3)], [0.06, 0.052, 0.036, 0.006], chitin_l, 8, true, Vector2(0.85, 1.0))
		for sd in [-1, 1]:
			_sw(body, [Vector3(sd * 0.1, 0.18, 0.2), Vector3(sd * 0.19, 0.28, 0.24), Vector3(sd * 0.22, 0.34, 0.18)], [0.04, 0.03, 0.006], chitin_l, 6)
			_sp(body, 0.055, mark_m, Vector3(sd * 0.24, 0.24, -0.14), Vector3(0.6, 0.4, 1.2))
		_sp(body, 0.07, mark_m, Vector3(0, 0.28, -0.3), Vector3(0.7, 0.4, 1.6))
	else:
		# spider: abdomen, cephalothorax, eyes, fangs, spinnerets
		_sp(body, 0.37, chitin, Vector3(0, 0.08, -0.44), Vector3(1.12, 0.86, 1.28))
		_sp(body, 0.2, chitin_l, Vector3(0, 0.2, -0.3), Vector3(0.85, 0.6, 1.05))
		for k in 3:
			_sp(body, 0.075 - k * 0.012, mark_m, Vector3(0, 0.385 - k * 0.026, 0.02 - k * 0.2), Vector3(0.72, 0.3, 1.25))
		for sd2 in [-1, 1]:
			for k in 2:
				_sp(body, 0.045, mark_m, Vector3(sd2 * 0.2, 0.29 - k * 0.05, -0.1 - k * 0.22), Vector3(0.6, 0.28, 1.1))
		_sp(body, 0.26, dark, Vector3(0, 0.0, 0.14), Vector3(1.0, 0.8, 1.0))
		_sp(body, 0.22, chitin, Vector3(0, 0.04, 0.16), Vector3(1.0, 0.74, 1.0))
		for k in 2:
			_cone(body, 0.05, 0.16, chitin, Vector3((float(k) - 0.5) * 0.12, 0.0, -0.85), Vector3(-70, 0, 0), 7)
		# eye cluster (8)
		for sd in [-1, 1]:
			_sp(body, 0.035, eye_m, Vector3(sd * 0.08, 0.1, 0.36))
			_sp(body, 0.028, eye_m, Vector3(sd * 0.14, 0.12, 0.32))
			_sp(body, 0.022, eye_m, Vector3(sd * 0.045, 0.155, 0.35))
			_sp(body, 0.02, eye_m, Vector3(sd * 0.16, 0.07, 0.29))
			# fangs (chelicerae) + pedipalps
			_sw(body, [Vector3(sd * 0.075, -0.04, 0.34), Vector3(sd * 0.085, -0.12, 0.44), Vector3(sd * 0.05, -0.2, 0.42), Vector3(sd * 0.02, -0.24, 0.36)], [0.055, 0.045, 0.03, 0.008], chitin_l, 8)
			_sw(body, [Vector3(sd * 0.15, -0.03, 0.34), Vector3(sd * 0.24, -0.1, 0.46), Vector3(sd * 0.22, -0.18, 0.54)], [0.04, 0.032, 0.01], dark, 7)
		# eyebrows / carapace ridge
		_sw(body, [Vector3(-0.12, 0.11, 0.34), Vector3(0, 0.16, 0.38), Vector3(0.12, 0.11, 0.34)], [0.03, 0.038, 0.03], chitin_l, 7, true, Vector2(1.0, 0.6))
		# leg length depends on body size
	var L1: float = 0.36 if shell else 0.5
	var L2: float = 0.5 if shell else 0.64
	var rest_span: float = 0.54 if shell else 0.72
	for sd in [-1, 1]:
		for k in pairs:
			var f: float = float(k) - float(pairs - 1) * 0.5
			var rz: float = 0.18 + f * (0.13 if shell else 0.15)
			var root := Vector3(sd * (0.14 if shell else 0.16), 0.0, rz)
			var upper := CharBuilder._register_joint(body, "leg_%d_%d" % [sd, k], root, rig)
			var r_up: float = 0.05 if shell else 0.055
			_sw(upper, [Vector3(0, 0.04, 0), Vector3(0, -L1 * 0.3, 0), Vector3(0, -L1 * 0.7, 0), Vector3(0, -L1, 0)], [r_up * 1.3, r_up * 1.1, r_up * 0.95, r_up * 1.05], chitin if not shell else chitin_l, 9)
			_sp(upper, r_up * 1.15, dark, Vector3(0, 0.0, 0))
			_sp(upper, r_up * 1.0, chitin, Vector3(0, -L1, 0))
			# small spines on upper leg
			if not shell:
				_cone(upper, 0.022, 0.1, dark, Vector3(0, -L1 * 0.45, -r_up * 0.9), Vector3(-70, 0, 0), 5)
			var lower := CharBuilder._register_joint(upper, "leg2_%d_%d" % [sd, k], Vector3(0, -L1, 0), rig)
			_sw(lower, [Vector3(0, 0.02, 0), Vector3(0, -L2 * 0.35, 0), Vector3(0, -L2 * 0.75, 0), Vector3(0, -L2, 0)], [r_up * 0.92, r_up * 0.74, r_up * 0.5, 0.012], dark if not shell else chitin, 8)
			_sp(lower, r_up * 0.72, chitin, Vector3(0, -L2 * 0.32, 0), Vector3(0.9, 0.9, 0.9))
			# rest foot target on the ground (body-local)
			var rest_x: float = sd * (rest_span + 0.06 * absf(f))
			var rest_z: float = rz + (0.06 if shell == false else 0.04) * signf(f) + f * 0.16
			model.extra.legs.append({"upper": upper, "lower": lower, "side": sd, "k": k, "L1": L1, "L2": L2, "rest": Vector3(rest_x, -body_y + 0.02, rest_z)})
	model.merge_child_meshes()
	model.register_meshes(model)
	model.reset_anim()
	return model


# ===========================================================================
# BIRD (hawk / vulture)
# ===========================================================================
static func build_bird(spec: Dictionary, tint: Color, scale_override: float) -> ActorModel:
	var model := ActorModel.new()
	model.kind = "bird"
	var s: float = (scale_override if scale_override > 0.0 else 1.0) * 1.12
	model.scale = Vector3(s, s, s)
	var rig: Dictionary = model.rig
	var body_c: Color = _tc(spec.get("body", Color(0.36, 0.23, 0.16)), tint)
	var wing_c: Color = _tc(spec.get("wing", Color(0.42, 0.26, 0.18)), tint)
	var feather: Material = MatLib.detail("cloth", body_c, 0.82, 0.0, 3.2, 1.6)
	var feather_l: Material = MatLib.detail("cloth", body_c.lightened(0.2), 0.82, 0.0, 3.2, 1.6)
	var wing_m: Material = MatLib.detail("cloth", wing_c, 0.82, 0.0, 3.2, 1.6)
	var wing_d: Material = MatLib.detail("cloth", wing_c.darkened(0.35), 0.82, 0.0, 3.2, 1.6)
	var dark: Material = MatLib.detail("cloth", body_c.darkened(0.45), 0.82, 0.0, 3.2, 1.6)
	var beak_m: Material = MatLib.detail("bone", _tc(spec.get("beak", Color(0.82, 0.68, 0.3)), tint), 0.4, 0.0, 2.0)
	var eye_m: Material = MatLib.glow(spec.get("eye_glow", Color(1.0, 0.75, 0.3)), 2.4)
	var dark_m: Material = MatLib.solid(Color(0.015, 0.012, 0.01), 0.6)
	var body_y := 2.02
	var body := CharBuilder._register_joint(model, "body", Vector3(0, body_y, 0), rig)
	model.base = {"body_y": body_y, "scale": s}
	# torso + breast
	_sw(body, [Vector3(0, 0.01, -0.32), Vector3(0, 0.02, -0.12), Vector3(0, 0.03, 0.08), Vector3(0, 0.06, 0.24), Vector3(0, 0.08, 0.34)],
		[0.055, 0.115, 0.15, 0.135, 0.09], feather, 14, true, Vector2(0.95, 0.9))
	_sw(body, [Vector3(0, -0.02, -0.2), Vector3(0, -0.03, 0.0), Vector3(0, -0.02, 0.2)], [0.09, 0.125, 0.1], feather_l, 12, true, Vector2(0.9, 0.82))
	# tail feathers
	var tail := CharBuilder._register_joint(body, "tail", Vector3(0, 0.02, -0.3), rig)
	for i in 5:
		var ang: float = (float(i) - 2.0) * 0.26
		var dirv := Vector3(sin(ang), 0.02, -cos(ang))
		_sw(tail, [Vector3(0, 0, 0.02), dirv * 0.2 + Vector3(0, 0.0, 0), dirv * 0.4 + Vector3(0, -0.01, 0)],
			[0.05, 0.055, 0.018], dark if i % 2 == 0 else wing_d, 6, true, Vector2(1.35, 0.22))
	# tucked talons
	for sd in [-1, 1]:
		_sw(body, [Vector3(sd * 0.05, -0.11, 0.02), Vector3(sd * 0.07, -0.17, -0.04), Vector3(sd * 0.06, -0.12, -0.14)], [0.022, 0.02, 0.008], beak_m, 6)
		for k in 3:
			_cone(body, 0.012, 0.06, beak_m, Vector3(sd * 0.06 + (float(k) - 1.0) * 0.02, -0.13, -0.17), Vector3(-60, 0, 0), 5)
	# head
	var head := CharBuilder._register_joint(body, "head", Vector3(0, 0.13, 0.3), rig)
	_sp(head, 0.105, feather, Vector3(0, 0.02, 0.0), Vector3(0.9, 0.94, 1.04))
	_sp(head, 0.085, feather_l, Vector3(0, 0.03, 0.05), Vector3(0.86, 0.8, 0.9))
	_sw(head, [Vector3(0, 0.0, 0.08), Vector3(0, -0.02, 0.16), Vector3(0, -0.065, 0.24), Vector3(0, -0.1, 0.27)], [0.05, 0.036, 0.022, 0.004], beak_m, 8, true, Vector2(0.85, 1.0))
	_sw(head, [Vector3(0, -0.02, 0.08), Vector3(0, -0.045, 0.16), Vector3(0, -0.075, 0.22)], [0.04, 0.028, 0.008], beak_m, 7, true, Vector2(0.9, 0.7))
	for sd in [-1, 1]:
		_sp(head, 0.035, dark_m, Vector3(sd * 0.07, 0.035, 0.055), Vector3(0.8, 0.9, 0.6))
		_sp(head, 0.024, eye_m, Vector3(sd * 0.074, 0.038, 0.07))
		_sp(head, 0.008, dark_m, Vector3(sd * 0.078, 0.038, 0.088))
		_sw(head, [Vector3(sd * 0.035, 0.09, 0.02), Vector3(sd * 0.07, 0.105, 0.04), Vector3(sd * 0.085, 0.09, 0.07)], [0.022, 0.018, 0.008], feather, 6)
	# small crest at the back of the head
	_sw(head, [Vector3(0, 0.09, -0.03), Vector3(0, 0.15, -0.09), Vector3(0, 0.17, -0.16)], [0.034, 0.03, 0.006], dark, 6, true, Vector2(0.9, 0.5))
	# wings
	for sd in [-1, 1]:
		var wing := CharBuilder._register_joint(body, "wing_l" if sd < 0 else "wing_r", Vector3(sd * 0.1, 0.06, 0.02), rig)
		# arm bone
		_sw(wing, [Vector3(0, 0, 0), Vector3(sd * 0.14, 0.02, -0.02), Vector3(sd * 0.26, 0.03, -0.05)], [0.048, 0.04, 0.03], wing_m, 8)
		_sp(wing, 0.055, feather, Vector3(0, 0.0, 0.0), Vector3(0.9, 0.8, 0.9))
		# primary feathers (long, swept back), then coverts
		for k in 8:
			var t: float = float(k) / 7.0
			var basep := Vector3(sd * (0.16 + 0.16 * t), 0.025 - 0.015 * t, -0.02 - 0.06 * t)
			var length: float = 0.74 - 0.18 * t
			var ang2: float = 0.10 + 0.52 * t
			var dirv2 := Vector3(sd * cos(ang2), -0.03, -sin(ang2))
			_sw(wing, [basep, basep + dirv2 * length * 0.5 + Vector3(0, -0.012, 0), basep + dirv2 * length + Vector3(0, -0.03, 0)],
				[0.04, 0.058, 0.016], wing_m if k % 2 == 0 else wing_d, 6, true, Vector2(1.25, 0.2))
		for k in 5:
			var t2: float = float(k) / 4.0
			var bp := Vector3(sd * (0.08 + 0.16 * t2), 0.055, 0.02 - 0.04 * t2)
			var dirv3 := Vector3(sd * 0.75, 0.0, -0.66).normalized()
			_sw(wing, [bp, bp + dirv3 * 0.1, bp + dirv3 * 0.2 + Vector3(0, -0.01, 0)], [0.03, 0.04, 0.012], feather_l if k % 2 == 0 else wing_m, 6, true, Vector2(1.2, 0.22))
	model.merge_child_meshes()
	model.register_meshes(model)
	model.reset_anim()
	return model


# ===========================================================================
# WORM-LIKE (maggot / devourer)
# ===========================================================================
static func build_worm(spec: Dictionary, tint: Color, scale_override: float) -> ActorModel:
	var model := ActorModel.new()
	model.kind = "worm"
	var s: float = (scale_override if scale_override > 0.0 else 1.0) * 1.08
	model.scale = Vector3(s, s, s)
	var body_c: Color = _tc(spec.get("body", Color(0.52, 0.46, 0.32)), tint)
	var belly_c: Color = _tc(spec.get("belly", Color(0.66, 0.6, 0.44)), tint)
	var flesh: Material = MatLib.detail("skin", body_c, 0.62, 0.0, 2.2, 1.5)
	var flesh_d: Material = MatLib.detail("skin", body_c.darkened(0.25), 0.66, 0.0, 2.2, 1.5)
	var belly: Material = MatLib.detail("skin", belly_c, 0.6, 0.0, 2.2, 1.4)
	var fang: Material = MatLib.detail("bone", _tc(spec.get("fang", Color(0.86, 0.82, 0.72)), tint), 0.5, 0.0, 2.0)
	var dark: Material = MatLib.solid(Color(0.16, 0.05, 0.05), 0.55)
	var dark_m: Material = MatLib.solid(Color(0.02, 0.016, 0.014), 0.6)
	var eye_m: Material = MatLib.glow(spec.get("eye_glow", Color(1.0, 0.8, 0.4)), 2.6)
	model.base = {"scale": s}
	model.extra = {"segments": []}
	var n_seg := 10
	for i in n_seg:
		var t: float = float(i) / float(n_seg - 1)
		var r: float = 0.16 + 0.12 * sin(t * PI) + (0.06 if i == n_seg - 1 else 0.0)
		var seg := Node3D.new()
		seg.name = "seg%d" % i
		model.add_child(seg)
		_sp(seg, r, flesh, Vector3.ZERO, Vector3(0.98, 0.86, 0.72))
		_sp(seg, r * 0.86, belly, Vector3(0, -r * 0.36, 0), Vector3(0.86, 0.5, 0.74))
		# segment ridge (a flattened ring band around the body)
		_torus(seg, r * 0.9, r * 1.02, flesh_d, Vector3(0, r * 0.05, 0), Vector3(90, 0, 0), Vector3(1.0, 0.62, 1.0))
		# dorsal spines
		if i > 0 and i % 2 == 0:
			_cone(seg, 0.045, 0.16, fang, Vector3(0, r * 0.82, 0), Vector3(-20, 0, 0), 6)
		if i < n_seg - 1 and i > 0:
			# small lateral bristles
			for sd in [-1, 1]:
				_sw(seg, [Vector3(sd * r * 0.8, 0.0, 0), Vector3(sd * r * 1.25, 0.05, -0.03)], [0.022, 0.004], flesh_d, 5)
		model.extra.segments.append(seg)
	# head details on the last segment
	var head_seg: Node3D = model.extra.segments[n_seg - 1]
	head_seg.position.z = 1.05
	_sp(head_seg, 0.31, flesh, Vector3(0, 0.03, 0.02), Vector3(1.02, 0.86, 0.95))
	_sp(head_seg, 0.26, belly, Vector3(0, -0.1, 0.02), Vector3(0.9, 0.5, 0.86))
	for sd in [-1, 1]:
		_sp(head_seg, 0.05, dark_m, Vector3(sd * 0.13, 0.16, 0.2), Vector3(0.9, 0.9, 0.6))
		_sp(head_seg, 0.04, eye_m, Vector3(sd * 0.14, 0.165, 0.225))
		_sp(head_seg, 0.022, eye_m, Vector3(sd * 0.09, 0.22, 0.22))
		# mandibles (curved fangs)
		_sw(head_seg, [Vector3(sd * 0.14, -0.02, 0.2), Vector3(sd * 0.2, -0.04, 0.36), Vector3(sd * 0.15, -0.08, 0.5), Vector3(sd * 0.04, -0.1, 0.58)], [0.06, 0.05, 0.032, 0.008], fang, 8)
		# feelers / antennae
		_sw(head_seg, [Vector3(sd * 0.16, 0.2, 0.1), Vector3(sd * 0.3, 0.34, 0.14), Vector3(sd * 0.38, 0.46, 0.08), Vector3(sd * 0.34, 0.52, -0.02)], [0.024, 0.018, 0.012, 0.003], flesh_d, 6)
		# inner teeth
		for k in 3:
			_cone(head_seg, 0.022, 0.08, fang, Vector3(sd * (0.06 + k * 0.02), -0.06, 0.28 + k * 0.03), Vector3(90, 0, 0), 5)
	# mouth opening
	_sp(head_seg, 0.1, dark, Vector3(0, -0.04, 0.27), Vector3(1.3, 0.8, 0.5))
	_sp(head_seg, 0.05, belly, Vector3(0, -0.13, 0.2), Vector3(1.1, 0.6, 0.8))
	model.merge_child_meshes()
	model.register_meshes(model)
	model.reset_anim()
	return model

# ===========================================================================
# TRAINING DUMMY (wooden practice dummy for the town camps)
# ===========================================================================
static func build_dummy(scale_override: float = 1.0) -> ActorModel:
	var model := ActorModel.new()
	model.kind = "dummy"
	var s: float = scale_override
	model.scale = Vector3(s, s, s)
	var rig: Dictionary = model.rig
	var wood: Material = MatLib.pbr("wood", 0.65, Color(0.82, 0.66, 0.48), 0.86)
	var wood_d: Material = MatLib.pbr("wood", 0.85, Color(0.5, 0.38, 0.27), 0.9)
	var sack: Material = MatLib.detail("cloth", Color(0.62, 0.52, 0.36), 0.95, 0.0, 2.8, 1.5)
	var sack_d: Material = MatLib.detail("cloth", Color(0.48, 0.4, 0.27), 0.95, 0.0, 2.8, 1.5)
	var rope: Material = MatLib.detail("cloth", Color(0.6, 0.48, 0.3), 0.95, 0.0, 3.2, 1.7)
	var straw: Material = MatLib.detail("cloth", Color(0.72, 0.6, 0.3), 0.92, 0.0, 3.4, 1.9)
	var paint_w: Material = MatLib.solid(Color(0.84, 0.8, 0.68), 0.85)
	var paint_r: Material = MatLib.solid(Color(0.55, 0.12, 0.1), 0.85)
	var dark: Material = MatLib.solid(Color(0.035, 0.03, 0.025), 0.65)
	model.base = {"scale": s}
	# crossed plank base (stays on the ground, does not wobble)
	_box(model, Vector3(1.25, 0.13, 0.22), wood_d, Vector3(0, 0.065, 0.0), Vector3(0, 42, 0))
	_box(model, Vector3(1.25, 0.13, 0.22), wood_d, Vector3(0, 0.065, 0.0), Vector3(0, -48, 0))
	_box(model, Vector3(0.34, 0.2, 0.34), wood, Vector3(0, 0.11, 0.0), Vector3(0, 12, 0))
	# wobble body pivot near the base
	var body := CharBuilder._register_joint(model, "body", Vector3(0, 0.14, 0), rig)
	_cyl(body, 0.085, 0.12, 1.5, wood, Vector3(0, 0.75, 0), Vector3.ZERO, 10)
	for k in 4:
		var a: float = float(k) * TAU / 4.0 + 0.55
		_sw(body, [Vector3(cos(a) * 0.09, 0.2, sin(a) * 0.09), Vector3(cos(a) * 0.46, 0.07, sin(a) * 0.46)], [0.062, 0.045], wood_d, 6)
	# stuffed torso
	_loft(body, [_ring(0.6, 0.2, 0.17), _ring(0.72, 0.3, 0.255), _ring(0.95, 0.335, 0.285), _ring(1.2, 0.33, 0.28), _ring(1.4, 0.25, 0.215), _ring(1.5, 0.1, 0.1)], sack, 16, true, true)
	for yb in [0.72, 1.0, 1.34]:
		_loop(body, Vector3(0, yb, 0), 0.34, 0.29, rope, 0.03, 20, "xz")
	# painted target on the chest (three concentric discs, facing +Z)
	_cyl(body, 0.175, 0.175, 0.018, paint_w, Vector3(0, 1.12, 0.288), Vector3(90, 0, 0), 22)
	_cyl(body, 0.12, 0.12, 0.02, paint_r, Vector3(0, 1.12, 0.293), Vector3(90, 0, 0), 20)
	_cyl(body, 0.062, 0.062, 0.022, paint_w, Vector3(0, 1.12, 0.298), Vector3(90, 0, 0), 16)
	# crossbar arms with rope bindings and padded fists
	_cyl(body, 0.062, 0.062, 1.76, wood, Vector3(0, 1.33, 0), Vector3(0, 0, 90), 10)
	for sd in [-1, 1]:
		_loop(body, Vector3(sd * 0.66, 1.33, 0), 0.085, 0.085, rope, 0.024, 12, "yz")
		_sp(body, 0.135, sack_d, Vector3(sd * 0.93, 1.32, 0), Vector3(0.82, 1.1, 0.95))
		_loop(body, Vector3(sd * 0.86, 1.32, 0), 0.085, 0.09, rope, 0.022, 12, "yz")
		for k2 in 3:
			var a3: float = float(k2) * 0.5 - 0.5
			_sw(body, [Vector3(sd * 1.0, 1.28, 0.0), Vector3(sd * 1.14, 1.2 + a3 * 0.1, 0.02), Vector3(sd * 1.24, 1.1 + a3 * 0.2, 0.04)], [0.03, 0.024, 0.005], straw, 5)
	# shoulder rope
	_loop(body, Vector3(0, 1.42, 0), 0.26, 0.225, rope, 0.03, 18, "xz")
	# straw skirt under the torso
	for k3 in 7:
		var a4: float = float(k3) / 7.0 * TAU + 0.3
		_sw(body, [Vector3(cos(a4) * 0.24, 0.66, sin(a4) * 0.2), Vector3(cos(a4) * 0.32, 0.48, sin(a4) * 0.27), Vector3(cos(a4) * 0.36, 0.3, sin(a4) * 0.3)], [0.04, 0.034, 0.006], straw, 5)
	# neck + sack head
	var head := CharBuilder._register_joint(body, "head", Vector3(0, 1.56, 0), rig)
	_cyl(head, 0.055, 0.072, 0.2, wood, Vector3(0, 0.08, 0), Vector3.ZERO, 8)
	_loop(head, Vector3(0, 0.16, 0), 0.085, 0.085, rope, 0.022, 12, "xz")
	_sp(head, 0.24, sack, Vector3(0, 0.37, 0), Vector3(0.94, 1.02, 0.94))
	# button eyes
	for sd2 in [-1, 1]:
		_sp(head, 0.036, dark, Vector3(sd2 * 0.085, 0.42, 0.212), Vector3(1.0, 1.0, 0.38))
		_sp(head, 0.018, paint_w, Vector3(sd2 * 0.085, 0.42, 0.226), Vector3(1.0, 1.0, 0.3))
	# stitched mouth, patch, stitched seam
	_sw(head, [Vector3(-0.09, 0.3, 0.208), Vector3(-0.04, 0.275, 0.228), Vector3(0.0, 0.27, 0.236), Vector3(0.04, 0.275, 0.228), Vector3(0.09, 0.3, 0.208)], [0.013, 0.014, 0.015, 0.014, 0.013], dark, 6)
	_box(head, Vector3(0.1, 0.09, 0.02), sack_d, Vector3(0.1, 0.34, 0.196), Vector3(0, 14, 18))
	_sw(head, [Vector3(0, 0.56, 0.12), Vector3(0, 0.5, 0.2), Vector3(0, 0.45, 0.225)], [0.006, 0.007, 0.006], rope, 4)
	# straw hat: wide brim + pointed crown + rope band
	_loft(head, [_ring(0.52, 0.4, 0.4), _ring(0.56, 0.455, 0.455), _ring(0.585, 0.21, 0.21), _ring(0.68, 0.12, 0.12), _ring(0.76, 0.03, 0.03)], straw, 18, true, true)
	_loop(head, Vector3(0, 0.57, 0), 0.375, 0.375, rope, 0.02, 20, "xz")
	for k4 in 5:
		var a5: float = float(k4) / 5.0 * TAU + 0.4
		_sw(head, [Vector3(cos(a5) * 0.2, 0.55, sin(a5) * 0.2), Vector3(cos(a5) * 0.34, 0.5, sin(a5) * 0.34), Vector3(cos(a5) * 0.4, 0.42, sin(a5) * 0.4)], [0.025, 0.02, 0.004], straw, 5)
	model.merge_child_meshes()
	model.register_meshes(model)
	model.reset_anim()
	return model
