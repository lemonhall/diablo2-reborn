class_name CharBuilder2
## v2 humanoid models: sculpted heads, hands, clothing, armor and weapons built from lofts/sweeps.

const HIP_Y := 0.985
const TORSO_Y := 0.115
const SHOULDER_Y := 0.375
const HEAD_Y := 0.545
const UPPER_ARM := 0.29
const FOREARM := 0.27
const THIGH := 0.45
const SHIN := 0.45
const ANKLE := 0.075
const FEMALE_KINDS := ["hero_amazon", "hero_sorceress", "npc_priestess", "npc_rogue", "rogue_archer", "succubus"]
const WRAP_KINDS := ["mummy"]

static var _templates: Dictionary = {}
static var _double_cache: Dictionary = {}


static func _tc(c: Color, tint: Color) -> Color:
	return Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, 1.0)


static func _add(p: Node3D, m: MeshInstance3D) -> MeshInstance3D:
	p.add_child(m)
	return m


static func _ring(y: float, rx: float, rz: float, cz: float = 0.0, cx: float = 0.0) -> Dictionary:
	return {"y": y, "rx": rx, "rz": rz, "cx": cx, "cz": cz}


static func _loft(p: Node3D, rings: Array, mat: Material, segs: int = 16, cap_top: bool = true, cap_bottom: bool = true) -> MeshInstance3D:
	return _add(p, MeshKit.loft(rings, mat, Vector3.ZERO, Vector3.ZERO, segs, cap_top, cap_bottom, 1.0, 1.0))


static func _sw(p: Node3D, pts: Array, radii: Array, mat: Material, segs: int = 8, caps: bool = true, flat: Vector2 = Vector2.ONE) -> MeshInstance3D:
	return _add(p, MeshKit.sweep(pts, radii, mat, segs, caps, flat))


static func _sp(p: Node3D, r: float, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _add(p, MeshKit.sphere(r, mat, pos, rot, scl))


static func _cyl(p: Node3D, rt: float, rb: float, h: float, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	return _add(p, MeshKit.cylinder(rt, rb, h, mat, pos, rot, segs))


static func _box(p: Node3D, sz: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _add(p, MeshKit.box(sz, mat, pos, rot))


static func _cone(p: Node3D, r: float, h: float, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, segs: int = 10) -> MeshInstance3D:
	return _add(p, MeshKit.cone(r, h, mat, pos, rot, segs))


static func _torus(p: Node3D, ri: float, ro: float, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return _add(p, MeshKit.torus(ri, ro, mat, pos, rot, scl))


static func _double(mat: Material) -> Material:
	var key: int = mat.get_instance_id()
	if _double_cache.has(key):
		return _double_cache[key]
	var m: StandardMaterial3D = mat.duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_double_cache[key] = m
	return m


static func _loop(p: Node3D, center: Vector3, rx: float, ry: float, mat: Material, r: float, segs: int = 20, plane: String = "xy", zb: float = 0.0, flat: Vector2 = Vector2.ONE) -> MeshInstance3D:
	var pts: Array = []
	for i in segs + 1:
		var a: float = TAU * float(i % segs) / float(segs)
		match plane:
			"xz":
				pts.append(center + Vector3(cos(a) * rx, 0.0, sin(a) * ry))
			"yz":
				pts.append(center + Vector3(zb, sin(a) * ry, cos(a) * rx))
			_:
				pts.append(center + Vector3(cos(a) * rx, sin(a) * ry, zb))
	return _sw(p, pts, [r], mat, 7, false, flat)


## Fold-perturbed loft: cloth skirts, robes, capes.
static func _fold_mesh(rings: Array, segs: int = 20, fold_amp: float = 0.08, fold_freq: int = 6, y_freq: float = 1.6, ragged: float = 0.0, seed_v: int = 1) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = rings.size()
	var cols: int = segs + 1
	for i in n:
		var rg: Dictionary = rings[i]
		var y: float = rg.get("y", 0.0)
		var rx: float = rg.get("rx", 0.1)
		var rz: float = rg.get("rz", rx)
		var cx: float = rg.get("cx", 0.0)
		var cz: float = rg.get("cz", 0.0)
		for s in cols:
			var a: float = TAU * float(s % segs) / float(segs)
			var k: float = 1.0 + fold_amp * sin(a * float(fold_freq) + y * y_freq + float(seed_v)) * (0.3 + 0.7 * clampf(float(i) / float(maxi(1, n - 1)), 0.0, 1.0))
			var yy: float = y
			if ragged > 0.0 and i >= n - 1:
				yy += (sin(a * 9.0 + float(seed_v)) * 0.5 + sin(a * 4.0 + 1.3)) * ragged
			st.set_uv(Vector2(float(s) / float(segs) * 2.0, y * 1.2))
			st.add_vertex(Vector3(cx + cos(a) * rx * k, yy, cz + sin(a) * rz * k))
	for i in n - 1:
		for s in segs:
			var i0: int = i * cols + s
			var i1: int = i0 + 1
			var i2: int = i0 + cols
			var i3: int = i2 + 1
			st.add_index(i0); st.add_index(i1); st.add_index(i2)
			st.add_index(i1); st.add_index(i3); st.add_index(i2)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _fold(p: Node3D, rings: Array, mat: Material, segs: int = 20, fold_amp: float = 0.08, fold_freq: int = 6, y_freq: float = 1.6, ragged: float = 0.0, seed_v: int = 1, double_sided: bool = true) -> MeshInstance3D:
	var mesh := _fold_mesh(rings, segs, fold_amp, fold_freq, y_freq, ragged, seed_v)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _double(mat) if double_sided else mat
	p.add_child(mi)
	return mi


## Cloth panel hanging from its top edge (pivot at local origin, hangs along -Y, faces +Z).
static func _panel_mesh(w_top: float, w_bot: float, h: float, fold_amp: float = 0.02, folds: int = 3, nx: int = 10, ny: int = 8, bow: float = 0.03, ragged: float = 0.03) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = nx + 1
	for iy in ny + 1:
		var v: float = float(iy) / float(ny)
		var w: float = lerpf(w_top, w_bot, v)
		for ix in nx + 1:
			var u: float = float(ix) / float(nx)
			var x: float = (u - 0.5) * w
			var y: float = -v * h
			if iy == ny:
				y += (sin(u * 17.0 + 0.5) * 0.6 + sin(u * 7.0)) * ragged
			var z: float = sin(v * PI) * bow + sin(u * PI * float(folds) + v * 2.5) * fold_amp * (0.25 + v)
			st.set_uv(Vector2(u * 1.6, v * 1.4))
			st.add_vertex(Vector3(x, y, z))
	for iy in ny:
		for ix in nx:
			var i0: int = iy * cols + ix
			var i1: int = i0 + 1
			var i2: int = i0 + cols
			var i3: int = i2 + 1
			st.add_index(i0); st.add_index(i2); st.add_index(i1)
			st.add_index(i1); st.add_index(i2); st.add_index(i3)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _panel(p: Node3D, w_top: float, w_bot: float, h: float, mat: Material, fold_amp: float = 0.02, folds: int = 3, bow: float = 0.03, ragged: float = 0.03) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _panel_mesh(w_top, w_bot, h, fold_amp, folds, 10, 8, bow, ragged)
	mi.material_override = _double(mat)
	p.add_child(mi)
	return mi


static func _cloth_panel_mesh(w: float, h: float, fold_amp: float, folds: int, nx: int, ny: int) -> ArrayMesh:
	return _panel_mesh(w, w, h, fold_amp, folds, nx, ny, 0.02, 0.02)


static func make_mats(spec: Dictionary, tint: Color) -> Dictionary:
	var _outfit: String = str(spec.get("outfit", "leather"))
	var emissive: float = float(spec.get("emissive", 0.0))
	var skin_c: Color = spec.get("skin", Color(0.82, 0.64, 0.5))
	var hair_c: Color = spec.get("hair", Color(0.16, 0.11, 0.08))
	var primary_c: Color = spec.get("primary", Color(0.35, 0.25, 0.16))
	var secondary_c: Color = spec.get("secondary", Color(0.25, 0.2, 0.14))
	var metal_c: Color = _tc(spec.get("metal", Color(0.6, 0.62, 0.7)), tint)
	var trim_c: Color = _tc(spec.get("trim", Color(0.8, 0.66, 0.34)), tint)
	var m: Dictionary = {}
	m["skin"] = MatLib.detail("skin", _tc(skin_c, tint), 0.6, 0.0, 1.8, 0.9)
	m["skin_dark"] = MatLib.detail("skin", _tc(skin_c.darkened(0.2), tint), 0.64, 0.0, 1.8, 0.9)
	m["hair"] = MatLib.detail("leather", _tc(hair_c, tint), 0.46, 0.0, 2.4, 1.6)
	m["brow"] = MatLib.detail("leather", _tc(hair_c.darkened(0.2), tint), 0.5, 0.0, 2.4, 1.3)
	m["cloth"] = MatLib.detail("cloth", _tc(primary_c, tint), 0.88, 0.0, 2.8, 1.4, emissive)
	m["cloth_dark"] = MatLib.detail("cloth", _tc(secondary_c, tint), 0.86, 0.0, 2.8, 1.4, emissive)
	m["leather"] = MatLib.detail("leather", _tc(secondary_c, tint), 0.7, 0.0, 2.4, 1.3)
	m["leather2"] = MatLib.detail("leather", _tc(primary_c.darkened(0.15), tint), 0.72, 0.0, 2.4, 1.3)
	m["metal"] = MatLib.detail("metal", metal_c, 0.34, 0.82, 2.6, 1.3, emissive * 0.4)
	m["steel"] = MatLib.detail("metal", Color(0.74, 0.76, 0.82).lerp(metal_c, 0.22), 0.26, 0.93, 2.8, 1.2)
	m["darksteel"] = MatLib.detail("metal", metal_c.darkened(0.45), 0.4, 0.82, 2.6, 1.3)
	m["trim"] = MatLib.detail("gold", trim_c, 0.28, 0.92, 2.8, 1.1)
	m["gold"] = m["trim"]
	m["wood"] = MatLib.detail("leather", Color(0.33, 0.22, 0.12), 0.76, 0.0, 2.2, 1.5)
	m["bone"] = MatLib.detail("bone", _tc(spec.get("skin", Color(0.78, 0.74, 0.64)), tint), 0.55, 0.0, 2.0, 1.1)
	m["eye_white"] = MatLib.solid(Color(0.86, 0.85, 0.8), 0.22)
	m["eye_dark"] = MatLib.solid(Color(0.018, 0.015, 0.014), 0.45)
	m["lips"] = MatLib.solid(_tc(skin_c.darkened(0.28).lerp(Color(0.46, 0.16, 0.15), 0.32), tint), 0.52)
	m["dark"] = MatLib.solid(Color(0.012, 0.012, 0.014), 0.88)
	m["fur"] = MatLib.detail("cloth", _tc(Color(0.36, 0.28, 0.19), tint), 0.96, 0.0, 3.2, 2.0)
	m["fur_grey"] = MatLib.detail("cloth", _tc(Color(0.52, 0.5, 0.48), tint), 0.96, 0.0, 3.2, 2.0)
	m["bandage"] = MatLib.detail("cloth", _tc(primary_c, tint), 0.92, 0.0, 3.0, 1.5)
	var glow_c: Color = spec.get("glow", Color(0.6, 0.8, 1.0))
	m["glow"] = MatLib.glow(glow_c, 3.0)
	m["gem"] = MatLib.glow(glow_c, 1.5)
	var eye_c: Color = spec.get("eye_glow", Color(0.15, 0.11, 0.08))
	m["eye"] = MatLib.glow(eye_c, 2.8) if spec.has("eye_glow") else MatLib.solid(eye_c, 0.28)
	if bool(spec.get("rusty", false)):
		m["metal"] = MatLib.detail("rust", Color(0.52, 0.42, 0.32), 0.85, 0.32, 2.6, 1.4)
		m["steel"] = m["metal"]
		m["darksteel"] = m["metal"]
		m["trim"] = m["metal"]
	m["shield_face"] = MatLib.detail("leather", _tc(primary_c.darkened(0.1), tint), 0.78, 0.0, 2.6, 1.4)
	m["string"] = MatLib.solid(Color(0.78, 0.74, 0.62), 0.7)
	return m


static func build_humanoid(spec: Dictionary, tint: Color, scale_override: float, actor_kind: String) -> ActorModel:
	var sp: Dictionary = spec.duplicate()
	if actor_kind in FEMALE_KINDS:
		sp["female"] = true
	if actor_kind in WRAP_KINDS:
		sp["outfit"] = "wraps"
	if actor_kind == "hero_amazon":
		sp["is_hero_amz"] = true
	var key: String = actor_kind + "|" + tint.to_html() + "|" + str(scale_override)
	if _templates.has(key):
		var cached_tmpl = _templates[key]
		if is_instance_valid(cached_tmpl):
			var m: ActorModel = cached_tmpl.duplicate()
			var rg: Dictionary = {}
			for k in (cached_tmpl as ActorModel).rig.keys():
				var n: Node = m.find_child(str(k), true, false)
				if n != null:
					rg[k] = n
			m.rig = rg
			m.base = (cached_tmpl as ActorModel).base.duplicate(true)
			m.extra = {}
			m.kind = "humanoid"
			m.weapon_type = (cached_tmpl as ActorModel).weapon_type
			m.action = ""
			m.action_t = 0.0
			m.action_style = ""
			m.dead = false
			m.dead_t = 0.0
			m.t = 0.0
			m.move_amp = 0.0
			m.move_target = 0.0
			m.phase = randf() * TAU
			m.rotation = Vector3.ZERO
			m.position = Vector3.ZERO
			m.meshes = []
			m.register_meshes(m)
			return m
	var built: ActorModel = _build(sp, tint, scale_override)
	var tmpl: ActorModel = built.duplicate()
	# Node.duplicate() doesn't guarantee script-state dictionaries are copied reliably; rebuild the template's rig explicitly.
	tmpl.rig = {}
	for k in built.rig.keys():
		var nn: Node = tmpl.find_child(str(k), true, false)
		if nn != null:
			tmpl.rig[k] = nn
	tmpl.base = built.base.duplicate(true)
	tmpl.kind = "humanoid"
	tmpl.weapon_type = built.weapon_type
	tmpl.extra = {}
	_templates[key] = tmpl
	return built


static func _build(spec: Dictionary, tint: Color, scale_override: float) -> ActorModel:
	var model := ActorModel.new()
	model.kind = "humanoid"
	var h: float = float(spec.get("height", 1.82))
	var base_scale: float = h / 1.88
	if scale_override > 0.0:
		base_scale *= scale_override
	model.scale = Vector3(base_scale, base_scale, base_scale)
	var bw: float = float(spec.get("bulk", 1.0))
	var outfit: String = str(spec.get("outfit", "leather"))
	var is_skel: bool = outfit == "skeleton"
	var mats: Dictionary = make_mats(spec, tint)
	var rig: Dictionary = model.rig
	var shoulder_x: float = 0.195 * bw + 0.03
	var hip_x: float = 0.062 + 0.03 * bw
	var hips := CharBuilder._register_joint(model, "hips", Vector3(0, HIP_Y, 0), rig)
	var torso := CharBuilder._register_joint(hips, "torso", Vector3(0, TORSO_Y, 0), rig)
	var head := CharBuilder._register_joint(torso, "head", Vector3(0, HEAD_Y, 0.004), rig)
	var arm_l := CharBuilder._register_joint(torso, "arm_l", Vector3(-shoulder_x, SHOULDER_Y, 0.0), rig)
	var arm_r := CharBuilder._register_joint(torso, "arm_r", Vector3(shoulder_x, SHOULDER_Y, 0.0), rig)
	var fore_l := CharBuilder._register_joint(arm_l, "fore_l", Vector3(0, -UPPER_ARM, 0), rig)
	var fore_r := CharBuilder._register_joint(arm_r, "fore_r", Vector3(0, -UPPER_ARM, 0), rig)
	var hand_l := CharBuilder._register_joint(fore_l, "hand_l", Vector3(0, -FOREARM, 0), rig)
	var hand_r := CharBuilder._register_joint(fore_r, "hand_r", Vector3(0, -FOREARM, 0), rig)
	var leg_l := CharBuilder._register_joint(hips, "leg_l", Vector3(-hip_x, -0.035, 0), rig)
	var leg_r := CharBuilder._register_joint(hips, "leg_r", Vector3(hip_x, -0.035, 0), rig)
	var shin_l := CharBuilder._register_joint(leg_l, "shin_l", Vector3(0, -THIGH, 0), rig)
	var shin_r := CharBuilder._register_joint(leg_r, "shin_r", Vector3(0, -THIGH, 0), rig)
	var foot_l := CharBuilder._register_joint(shin_l, "foot_l", Vector3(0, -SHIN, 0), rig)
	var foot_r := CharBuilder._register_joint(shin_r, "foot_r", Vector3(0, -SHIN, 0), rig)
	model.base = {
		"hips_y": HIP_Y, "hip_x": hip_x, "hip_dy": -0.035, "leg_l1": THIGH, "leg_l2": SHIN, "ankle": ANKLE,
		"hunch": float(spec.get("hunch", 0.0)), "scale": base_scale, "phase": randf() * TAU, "bulk": bw, "outfit": outfit,
		"has_shield": str(spec.get("offhand", "none")) != "none", "two_handed": str(spec.get("weapon", "none")) in ["greatsword", "axe2h", "staff", "bow", "crossbow", "club"],
	}
	model.weapon_type = str(spec.get("weapon", "none"))
	# ---------------- body
	_build_legs(leg_l, leg_r, shin_l, shin_r, foot_l, foot_r, spec, mats, bw, hip_x)
	_build_hips(hips, spec, mats, bw)
	_build_torso(torso, spec, mats, bw)
	_build_arms(arm_l, arm_r, fore_l, fore_r, hand_l, hand_r, spec, mats, bw)
	_build_head(head, spec, mats, bw)
	# neck (on torso)
	if not is_skel:
		_cyl(torso, 0.045 * bw + 0.012, 0.052 * bw + 0.014, 0.09, mats["skin"], Vector3(0, 0.49, 0.0), Vector3.ZERO, 12)
	else:
		_cyl(torso, 0.022, 0.026, 0.1, mats["bone"], Vector3(0, 0.49, 0.0), Vector3.ZERO, 8)
		for k in 3:
			_sp(torso, 0.03, mats["bone"], Vector3(0, 0.46 + k * 0.032, 0.004), Vector3(0.9, 0.7, 0.9))
	# cape
	if spec.has("cape"):
		_build_cape(torso, spec, mats)
	# quiver
	if bool(spec.get("quiver", false)):
		_build_quiver(torso, spec, mats, bw)
	# gear
	CharGear2.build_weapon(model, spec, hand_r, hand_l, mats)
	CharGear2.build_offhand(model, spec, fore_l, hand_l, mats, rig)
	# optional secondary joints (hair tails etc.) registered on the model
	for ch in head.get_children():
		if ch.has_meta("is_extra"):
			rig[ch.name] = ch
	if torso.has_node("cape"):
		rig["cape"] = torso.get_node("cape")
	model.merge_child_meshes()
	model.register_meshes(model)
	model.reset_anim()
	return model


# ===========================================================================
# LEGS
# ===========================================================================
static func _build_legs(leg_l: Node3D, leg_r: Node3D, shin_l: Node3D, shin_r: Node3D, foot_l: Node3D, foot_r: Node3D, spec: Dictionary, mats: Dictionary, bw: float, _hip_x: float) -> void:
	var outfit: String = str(spec.get("outfit", "leather"))
	var is_skel: bool = outfit == "skeleton"
	var pairs: Array = [[leg_l, shin_l, foot_l, -1], [leg_r, shin_r, foot_r, 1]]
	for inf in pairs:
		var leg: Node3D = inf[0]
		var shin: Node3D = inf[1]
		var foot: Node3D = inf[2]
		var side: int = inf[3]
		if is_skel:
			# femur + knee cap + tibia/fibula + ankle + foot bones
			_sw(leg, [Vector3(0, 0.03, 0), Vector3(0, 0.0, 0.004), Vector3(0, -0.2, 0), Vector3(0, -THIGH + 0.02, 0)], [0.026, 0.034, 0.03, 0.036], mats["bone"], 8)
			_sp(leg, 0.045, mats["bone"], Vector3(0, -0.02, 0), Vector3(1.1, 0.8, 1.1))
			_sp(leg, 0.052, mats["bone"], Vector3(0, -THIGH, 0), Vector3(1.0, 0.85, 1.05))
			_sp(shin, 0.026, mats["bone"], Vector3(0, -THIGH, 0.004))
			_sw(shin, [Vector3(-0.012, -0.02, 0), Vector3(-0.014, -0.22, 0.01), Vector3(-0.01, -SHIN + 0.01, 0)], [0.022, 0.02, 0.026], mats["bone"], 7)
			_sw(shin, [Vector3(0.016, -0.05, 0), Vector3(0.018, -0.24, 0.005), Vector3(0.014, -SHIN + 0.03, 0)], [0.012, 0.011, 0.016], mats["bone"], 6)
			_sp(shin, 0.032, mats["bone"], Vector3(0, -SHIN, 0), Vector3(1.0, 0.85, 1.2))
			_sw(foot, [Vector3(0, 0.0, -0.02), Vector3(0, -0.03, 0.05), Vector3(0, -0.05, 0.12), Vector3(0, -0.06, 0.17)], [0.03, 0.038, 0.034, 0.014], mats["bone"], 7, true, Vector2(0.80, 1.0))
			if side < 0:
				_box(shin, Vector3(0.1, 0.24, 0.085), _double(mats["cloth_dark"]), Vector3(0, -0.14, 0.03), Vector3(4, 0, 0))
			continue
		var thigh_m: Material = mats["leather"]
		var shin_m: Material = mats["leather"]
		var boot_m: Material = mats["leather"]
		var knee_m: Material = mats["leather"]
		var r_thigh: float = 0.07 * bw + 0.008
		var r_calf: float = 0.052 * bw + 0.008
		match outfit:
			"plate":
				thigh_m = mats["metal"]; shin_m = mats["metal"]; boot_m = mats["metal"]; knee_m = mats["metal"]
			"robe":
				thigh_m = mats["cloth_dark"]; shin_m = mats["leather"]; boot_m = mats["leather"]; knee_m = mats["leather"]
			"leather":
				thigh_m = mats["leather"]; shin_m = mats["leather"]; boot_m = mats["leather2"]; knee_m = mats["leather2"]
			"bare", "demon":
				thigh_m = mats["skin"]; shin_m = mats["skin"]; boot_m = mats["leather"]; knee_m = mats["skin"]
			"furs":
				thigh_m = mats["leather"]; shin_m = mats["leather"]; boot_m = mats["fur"]; knee_m = mats["leather2"]
			"rags":
				thigh_m = mats["cloth_dark"]; shin_m = mats["skin_dark"]; boot_m = mats["leather"]; knee_m = mats["skin_dark"]
			"wraps":
				thigh_m = mats["bandage"]; shin_m = mats["bandage"]; boot_m = mats["bandage"]; knee_m = mats["bandage"]
		# thigh: muscle / armor tapered sweep
		_sw(leg, [Vector3(0, 0.045, 0), Vector3(0, 0.0, 0.0), Vector3(0, -0.16, 0.004), Vector3(0, -THIGH * 0.72, 0.0), Vector3(0, -THIGH + 0.03, 0.0)],
			[r_thigh * 1.08, r_thigh * 1.02, r_thigh * 0.98, r_thigh * 0.84, r_thigh * 0.74], thigh_m, 14, true, Vector2(1.0, 0.95))
		_sp(leg, r_thigh * 0.98, thigh_m, Vector3(0, 0.0, 0), Vector3(1.0, 0.85, 1.02))
		# knee
		if outfit == "plate":
			_sp(shin, r_calf * 1.06, knee_m, Vector3(0, 0.0, 0.014), Vector3(0.95, 1.0, 0.98))
			_cone(shin, 0.03, 0.075, knee_m, Vector3(0, 0.0, 0.055), Vector3(90, 0, 0), 7)
			_torus(shin, r_calf * 0.86, r_calf * 1.02, mats["trim"], Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.0))
		else:
			_sp(shin, r_calf * 0.96, knee_m, Vector3(0, 0.0, 0.01), Vector3(0.94, 0.9, 1.0))
			if outfit in ["leather", "rags", "furs", "bare", "demon"]:
				_sp(shin, r_calf * 0.94, knee_m, Vector3(0, -0.005, 0.03), Vector3(0.9, 0.78, 0.52))
		# calf / greave
		_sw(shin, [Vector3(0, 0.02, 0), Vector3(0, -0.06, -0.004), Vector3(0, -0.17, -0.012), Vector3(0, -SHIN * 0.82, 0.0), Vector3(0, -SHIN + 0.015, 0.005)],
			[r_calf * 0.86, r_calf * 0.98, r_calf * 1.06, r_calf * 0.78, r_calf * 0.68], shin_m, 14, true, Vector2(1.0, 0.95))
		# trims / wraps
		if outfit == "plate":
			_torus(shin, r_calf * 0.78, r_calf * 0.95, mats["trim"], Vector3(0, -SHIN + 0.03, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.95))
		elif outfit == "wraps":
			for k in 4:
				_loop(shin, Vector3(0, -0.08 - k * 0.09, 0), r_calf * 0.95, r_calf * 0.98, mats["bandage"], 0.017, 14, "xz")
		elif outfit == "rags":
			_loop(shin, Vector3(0, -0.3, 0), r_calf * 1.12, r_calf * 1.12, mats["bandage"], 0.03, 14, "xz", 0.0, Vector2(1, 1))
		# boot shaft
		var boot_top: float = -0.2
		if outfit == "robe":
			boot_top = -0.27
		elif outfit == "plate":
			boot_top = -0.24
		elif outfit == "bare":
			boot_top = -0.22
		else:
			boot_top = -0.24
		_loft(shin, [
			_ring(-SHIN + 0.02, 0.05 * bw + 0.012, 0.052 * bw + 0.014, 0.008),
			_ring(-SHIN + 0.08, 0.054 * bw + 0.012, 0.056 * bw + 0.014, 0.006),
			_ring(boot_top, 0.066 * bw + 0.014, 0.068 * bw + 0.016, 0.004),
		], boot_m, 14, false, false)
		_loop(shin, Vector3(0, boot_top, 0.004), 0.066 * bw + 0.018, 0.068 * bw + 0.02, mats["leather2"] if outfit != "plate" else mats["trim"], 0.016, 16, "xz")
		if outfit == "furs":
			_loop(shin, Vector3(0, boot_top + 0.015, 0.004), 0.082 * bw + 0.018, 0.086 * bw + 0.02, mats["fur_grey"], 0.034, 16, "xz")
		# foot: heel + instep + toe cap + sole
		_sp(foot, 0.045 * bw + 0.008, boot_m, Vector3(0, 0.005, -0.02), Vector3(1.0, 0.82, 1.0))
		_sw(foot, [Vector3(0, 0.02, -0.03), Vector3(0, -0.01, 0.04), Vector3(0, -0.035, 0.11), Vector3(0, -0.055, 0.16), Vector3(0, -0.06, 0.2)],
			[0.048 * bw + 0.01, 0.054 * bw + 0.01, 0.052 * bw + 0.01, 0.046 * bw + 0.01, 0.03], boot_m, 12, true, Vector2(1.0, 0.72))
		_box(foot, Vector3(0.082 * bw + 0.02, 0.022, 0.25), mats["leather2"] if outfit != "plate" else mats["darksteel"], Vector3(0, -0.075, 0.07))
		if outfit == "plate":
			_sp(foot, 0.052 * bw + 0.01, mats["metal"], Vector3(0, -0.035, 0.16), Vector3(1.05, 0.68, 1.25))
		else:
			_box(foot, Vector3(0.086 * bw + 0.02, 0.02, 0.03), mats["trim"] if outfit == "leather" else mats["leather2"], Vector3(0, -0.03, 0.157), Vector3(-30, 0, 0))
		if outfit == "demon" or outfit == "bare":
			for s2 in [-1, 1]:
				_cone(foot, 0.018, 0.05, mats["darksteel"] if outfit == "demon" else mats["skin"], Vector3(s2 * 0.02, -0.05, 0.2), Vector3(90, 0, 0), 5)


# ===========================================================================
# HIPS / BELT / SKIRT
# ===========================================================================
static func _build_hips(hips: Node3D, spec: Dictionary, mats: Dictionary, bw: float) -> void:
	var outfit: String = str(spec.get("outfit", "leather"))
	var female: bool = bool(spec.get("female", false))
	if outfit == "skeleton":
		for s in [-1, 1]:
			_sp(hips, 0.094, mats["bone"], Vector3(s * 0.075, 0.0, 0.0), Vector3(0.72, 0.78, 0.5), Vector3(0, 0, s * -14))
		_sp(hips, 0.045, mats["bone"], Vector3(0, 0.03, -0.04), Vector3(1.1, 0.95, 0.8))
		_sp(hips, 0.058, mats["bone"], Vector3(0, -0.035, 0.045), Vector3(0.85, 0.9, 0.5))
		# tattered loincloth
		_panel(hips, 0.17, 0.2, 0.34, mats["cloth_dark"], 0.02, 3, 0.03, 0.06).position = Vector3(0, 0.04, 0.105)
		_panel(hips, 0.19, 0.22, 0.3, mats["cloth_dark"], 0.02, 3, 0.02, 0.06).position = Vector3(0, 0.04, -0.1)
		_loop(hips, Vector3(0, 0.06, 0), 0.108, 0.088, mats["cloth_dark"], 0.022, 16, "xz")
		return
	var pelvis_m: Material = mats["leather"]
	if outfit in ["robe", "rags"]:
		pelvis_m = mats["cloth_dark"]
	elif outfit == "wraps":
		pelvis_m = mats["bandage"]
	_sp(hips, 0.155 * bw + 0.015, pelvis_m, Vector3(0, -0.005, 0.0), Vector3(1.06, 0.78, 0.72))
	# belt
	var belt_m: Material = mats["leather2"] if outfit != "plate" else mats["leather"]
	_loft(hips, [_ring(-0.02, 0.152 * bw + 0.018, 0.108 * bw + 0.016), _ring(0.065, 0.15 * bw + 0.018, 0.106 * bw + 0.016)], belt_m, 18, false, false)
	if outfit != "bare" or true:
		_box(hips, Vector3(0.062, 0.058, 0.03), mats["trim"], Vector3(0, 0.03, 0.106 * bw + 0.022))
		_sp(hips, 0.017, mats["gem"], Vector3(0, 0.03, 0.106 * bw + 0.04))
	# pouches
	for s in [-1, 1]:
		if outfit in ["leather", "rags", "furs"]:
			_box(hips, Vector3(0.06, 0.075, 0.045), mats["leather"], Vector3(s * (0.11 * bw + 0.03), -0.01, 0.075), Vector3(0, s * 25, 0))
			_sp(hips, 0.014, mats["trim"], Vector3(s * (0.11 * bw + 0.03), 0.03, 0.1))
	var seed_v: int = int(bw * 10.0) + 3
	match outfit:
		"plate":
			# fauld (metal skirt lames) + tabard front/back + tassets
			_fold(hips, [_ring(0.04, 0.155 * bw + 0.024, 0.112 * bw + 0.024), _ring(-0.08, 0.17 * bw + 0.034, 0.125 * bw + 0.032), _ring(-0.2, 0.19 * bw + 0.05, 0.14 * bw + 0.04)], mats["metal"], 18, 0.02, 8, 1.0, 0.0, seed_v, false)
			_loop(hips, Vector3(0, -0.2, 0), 0.19 * bw + 0.055, 0.14 * bw + 0.045, mats["trim"], 0.012, 22, "xz")
			for s in [-1, 1]:
				# tassets: 2 overlapping angled plates per side
				for k in 2:
					_box(hips, Vector3(0.115, 0.19 + k * 0.02, 0.022), mats["metal"], Vector3(s * (0.145 + k * 0.03), -0.1 - k * 0.17, 0.085 * bw + 0.03 - k * 0.01), Vector3(8, s * 28, s * (10 + k * 6)))
					_box(hips, Vector3(0.118, 0.024, 0.028), mats["trim"], Vector3(s * (0.146 + k * 0.03), -0.03 - k * 0.17, 0.088 * bw + 0.033 - k * 0.01), Vector3(8, s * 28, s * (10 + k * 6)))
				_sp(hips, 0.018, mats["trim"], Vector3(s * (0.15 + 0.03), -0.19, 0.1 * bw + 0.03))
			var front := _panel(hips, 0.2 * bw + 0.02, 0.24 * bw + 0.04, 0.62, mats["cloth"], 0.02, 3, 0.04, 0.025)
			front.position = Vector3(0, 0.03, 0.118 * bw + 0.035)
			# emblem cross
			_box(front, Vector3(0.05, 0.26, 0.012), mats["trim"], Vector3(0, -0.25, 0.03))
			_box(front, Vector3(0.17, 0.05, 0.012), mats["trim"], Vector3(0, -0.21, 0.034))
			var back := _panel(hips, 0.21 * bw + 0.02, 0.24 * bw + 0.04, 0.66, mats["cloth"], 0.02, 3, 0.035, 0.025)
			back.position = Vector3(0, 0.03, -0.112 * bw - 0.035)
			back.rotation.y = PI
			# hanging side straps / belt tails
			_panel(hips, 0.06, 0.07, 0.3, mats["leather"], 0.008, 2, 0.015, 0.02).position = Vector3(0.12, 0.0, 0.075 * bw + 0.03)
		"leather":
			# tunic hem
			_fold(hips, [_ring(0.03, 0.155 * bw + 0.02, 0.112 * bw + 0.018), _ring(-0.12, 0.175 * bw + 0.03, 0.125 * bw + 0.026), _ring(-0.27, 0.2 * bw + 0.035, 0.145 * bw + 0.03)], mats["cloth_dark"] if bool(spec.get("is_hero_amz", false)) else mats["leather2"], 18, 0.05, 7, 2.0, 0.02, seed_v)
			_panel(hips, 0.05, 0.06, 0.32, mats["cloth"], 0.006, 2, 0.02, 0.03).position = Vector3(-0.13, 0.0, 0.08 * bw + 0.03)
			# short tabard for heroes with a cape colour etc.
			if str(spec.get("cape", "")) != "":
				_panel(hips, 0.12, 0.16, 0.42, mats["cloth"], 0.01, 2, 0.02, 0.03).position = Vector3(0, 0.02, 0.115 * bw + 0.03)
		"robe":
			# long folded skirt + sash tails + hem trim
			var robe_m: Material = mats["cloth"]
			_fold(hips, [_ring(0.04, 0.155 * bw + 0.02, 0.115 * bw + 0.02), _ring(-0.22, 0.2 * bw + 0.04, 0.155 * bw + 0.035), _ring(-0.5, 0.245 * bw + 0.06, 0.2 * bw + 0.05), _ring(-0.78, 0.29 * bw + 0.075, 0.24 * bw + 0.06), _ring(-0.92, 0.32 * bw + 0.085, 0.27 * bw + 0.07)], robe_m, 22, 0.075, 7, 1.3, 0.0, seed_v)
			_loop(hips, Vector3(0, -0.905, 0), 0.325 * bw + 0.09, 0.275 * bw + 0.075, mats["trim"], 0.022, 26, "xz")
			# front opening panel & sash
			var fr := _panel(hips, 0.15 * bw + 0.02, 0.21 * bw + 0.04, 0.86, mats["cloth_dark"], 0.012, 2, 0.05, 0.02)
			fr.position = Vector3(0, 0.03, 0.125 * bw + 0.045)
			_loop(hips, Vector3(0, 0.02, 0.0), 0.16 * bw + 0.03, 0.118 * bw + 0.028, mats["trim"], 0.024, 20, "xz")
			_sp(hips, 0.036, mats["gem"], Vector3(0.09 * bw + 0.02, 0.02, 0.085 * bw + 0.04))
			_panel(hips, 0.075, 0.095, 0.42, mats["cloth_dark"], 0.014, 2, 0.03, 0.04).position = Vector3(0.09 * bw + 0.02, 0.0, 0.1 * bw + 0.045)
			_panel(hips, 0.06, 0.075, 0.3, mats["cloth_dark"], 0.014, 2, 0.02, 0.04).position = Vector3(-0.07 * bw, 0.0, 0.105 * bw + 0.04)
		"bare":
			var kilt_m: Material = mats["leather"] if not bool(spec.get("fur_kilt", false)) else mats["fur"]
			_fold(hips, [_ring(0.03, 0.16 * bw + 0.02, 0.112 * bw + 0.02), _ring(-0.14, 0.185 * bw + 0.03, 0.132 * bw + 0.03), _ring(-0.34, 0.22 * bw + 0.04, 0.16 * bw + 0.035)], kilt_m, 20, 0.07, 6, 1.8, 0.055, seed_v)
			_loop(hips, Vector3(0, -0.3, 0), 0.215 * bw + 0.04, 0.158 * bw + 0.035, mats["trim"], 0.026, 24, "xz")
			# center fur strip
			_panel(hips, 0.11, 0.14, 0.44, mats["fur_grey"], 0.014, 2, 0.04, 0.06).position = Vector3(0, 0.0, 0.13 * bw + 0.03)
			_loop(hips, Vector3(0, 0.06, 0), 0.158 * bw + 0.025, 0.112 * bw + 0.022, mats["leather2"], 0.024, 18, "xz")
			_sp(hips, 0.055, mats["trim"], Vector3(0.0, 0.03, 0.118 * bw + 0.03), Vector3(0.8, 1.0, 0.5))
		"furs":
			_fold(hips, [_ring(0.03, 0.155 * bw + 0.02, 0.112 * bw + 0.02), _ring(-0.13, 0.18 * bw + 0.03, 0.13 * bw + 0.03), _ring(-0.3, 0.215 * bw + 0.04, 0.16 * bw + 0.035)], mats["fur"], 20, 0.06, 6, 1.9, 0.06, seed_v)
			for s in [-1, 1]:
				_panel(hips, 0.07, 0.09, 0.34, mats["leather"], 0.01, 2, 0.03, 0.05).position = Vector3(s * 0.1, 0.01, 0.09 * bw + 0.04)
			_loop(hips, Vector3(0, 0.06, 0), 0.156 * bw + 0.024, 0.112 * bw + 0.022, mats["leather2"], 0.022, 18, "xz")
		"demon":
			if female:
				# short split wrap skirt + chain belt
				_fold(hips, [_ring(0.03, 0.13 * bw + 0.02, 0.098 * bw + 0.02), _ring(-0.18, 0.17 * bw + 0.03, 0.125 * bw + 0.03), _ring(-0.44, 0.21 * bw + 0.04, 0.15 * bw + 0.035)], mats["cloth_dark"], 20, 0.055, 7, 2.0, 0.07, seed_v)
				_panel(hips, 0.13, 0.17, 0.5, mats["cloth"], 0.016, 2, 0.04, 0.06).position = Vector3(0, 0.01, 0.11 * bw + 0.035)
				_loop(hips, Vector3(0, 0.05, 0), 0.136 * bw + 0.022, 0.1 * bw + 0.022, mats["trim"], 0.018, 18, "xz")
			else:
				_panel(hips, 0.11, 0.13, 0.3, mats["cloth"], 0.012, 2, 0.03, 0.05).position = Vector3(0, 0.01, 0.1 * bw + 0.035)
				_panel(hips, 0.12, 0.13, 0.26, mats["cloth"], 0.012, 2, 0.02, 0.05).position = Vector3(0, 0.01, -0.095 * bw - 0.03)
		"rags":
			_fold(hips, [_ring(0.03, 0.15 * bw + 0.02, 0.108 * bw + 0.02), _ring(-0.12, 0.17 * bw + 0.03, 0.123 * bw + 0.028), _ring(-0.3, 0.185 * bw + 0.035, 0.135 * bw + 0.03)], mats["cloth_dark"], 18, 0.05, 5, 1.6, 0.075, seed_v)
			for k in 3:
				_panel(hips, 0.03, 0.04, 0.28 + k * 0.05, mats["cloth_dark"], 0.008, 2, 0.02, 0.06).position = Vector3(-0.1 + k * 0.1, 0.0, 0.1 * bw + 0.045)
		"wraps":
			_fold(hips, [_ring(0.03, 0.15 * bw + 0.02, 0.11 * bw + 0.02), _ring(-0.14, 0.17 * bw + 0.03, 0.125 * bw + 0.026), _ring(-0.32, 0.18 * bw + 0.03, 0.132 * bw + 0.03)], mats["bandage"], 18, 0.02, 6, 0.8, 0.06, seed_v)
			for k in 3:
				_panel(hips, 0.055, 0.065, 0.32 + k * 0.08, mats["bandage"], 0.012, 2, 0.02, 0.06).position = Vector3(-0.09 + k * 0.09, 0.02, 0.105 * bw + 0.04)


# ===========================================================================
# TORSO
# ===========================================================================
static func _build_torso(torso: Node3D, spec: Dictionary, mats: Dictionary, bw: float) -> void:
	var outfit: String = str(spec.get("outfit", "leather"))
	var female: bool = bool(spec.get("female", false))
	if outfit == "skeleton":
		_build_skeleton_torso(torso, mats)
		return
	var base_m: Material = mats["cloth"]
	if outfit == "plate":
		base_m = mats["metal"]
	elif outfit in ["bare", "demon"]:
		base_m = mats["skin"]
	elif outfit == "leather":
		base_m = mats["leather"]
	elif outfit == "rags":
		base_m = mats["cloth_dark"]
	elif outfit == "wraps":
		base_m = mats["bandage"]
	elif outfit == "furs":
		base_m = mats["leather"]
	var r_waist: float = 0.138 * bw + 0.012
	var r_belly: float = 0.152 * bw + 0.012
	var r_chest: float = 0.19 * bw + 0.02
	var r_up: float = 0.198 * bw + 0.014
	var rings: Array = [
		_ring(0.0, r_waist, r_waist * 0.66), _ring(0.08, r_belly, r_belly * 0.66),
		_ring(0.2, 0.172 * bw + 0.018, 0.112 * bw + 0.014), _ring(0.32, r_chest, 0.123 * bw + 0.016),
		_ring(0.4, r_up, 0.12 * bw + 0.012), _ring(0.455, 0.14 * bw + 0.02, 0.098 * bw + 0.014),
		_ring(0.485, 0.082 * bw + 0.028, 0.078 * bw + 0.02),
	]
	_loft(torso, rings, base_m, 18, true, false)
	var sh_x: float = 0.195 * bw + 0.03
	if outfit in ["robe", "leather"] and female:
		for s in [-1, 1]:
			_sp(torso, 0.056 * bw + 0.012, base_m, Vector3(s * 0.06 * bw, 0.275, 0.094 * bw + 0.02), Vector3(1.0, 0.86, 0.72))
	match outfit:
		"plate":
			# breastplate: swept muscle cuirass plates, centre ridge, gorget, abdomen lames
			for s in [-1, 1]:
				_sp(torso, 0.088 * bw + 0.016, mats["metal"], Vector3(s * 0.078 * bw, 0.30, 0.088 * bw + 0.03), Vector3(1.0, 0.82, 0.42), Vector3(0, 0, s * -6))
			_sw(torso, [Vector3(0, 0.12, 0.102 * bw + 0.02), Vector3(0, 0.26, 0.117 * bw + 0.03), Vector3(0, 0.38, 0.1 * bw + 0.02), Vector3(0, 0.45, 0.07 * bw + 0.01)], [0.02, 0.026, 0.022, 0.01], mats["trim"], 8, true, Vector2(1.0, 0.7))
			for yb in [0.1, 0.2, 0.3]:
				_loop(torso, Vector3(0, yb, 0), lerpf(r_waist, r_chest, clampf((yb - 0.02) / 0.3, 0.0, 1.0)) + 0.012, lerpf(r_waist, r_chest, clampf((yb - 0.02) / 0.3, 0.0, 1.0)) * 0.66 + 0.01, mats["darksteel"], 0.011, 20, "xz")
			_torus(torso, 0.085 * bw + 0.02, 0.112 * bw + 0.026, mats["metal"], Vector3(0, 0.468, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.86))
			_torus(torso, 0.088 * bw + 0.02, 0.106 * bw + 0.024, mats["trim"], Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.86))
			# back ridge
			_sw(torso, [Vector3(0, 0.1, -0.095 * bw - 0.02), Vector3(0, 0.3, -0.115 * bw - 0.022), Vector3(0, 0.43, -0.085 * bw - 0.02)], [0.016, 0.024, 0.012], mats["darksteel"], 7)
			# pauldrons: two layered pieces + rim + stud
			for s in [-1, 1]:
				_sp(torso, 0.104 * bw + 0.016, mats["metal"], Vector3(s * (sh_x + 0.012), 0.4, 0), Vector3(1.06, 0.62, 1.02), Vector3(0, 0, s * -14))
				_sp(torso, 0.085 * bw + 0.014, mats["metal"], Vector3(s * (sh_x + 0.032), 0.335, 0.0), Vector3(1.0, 0.55, 1.02), Vector3(0, 0, s * -20))
				_torus(torso, 0.072 * bw + 0.012, 0.088 * bw + 0.016, mats["trim"], Vector3(s * (sh_x + 0.02), 0.438, 0.0), Vector3(0, 0, s * -14), Vector3(1.0, 1.0, 1.0))
				_sp(torso, 0.022, mats["trim"], Vector3(s * (sh_x + 0.02), 0.468, 0.0))
				_cone(torso, 0.022, 0.06, mats["metal"], Vector3(s * (sh_x + 0.04), 0.44, 0.0), Vector3(0, 0, s * -28), 6)
			# arm holes trim
			for s in [-1, 1]:
				_torus(torso, 0.06 * bw + 0.006, 0.075 * bw + 0.008, mats["darksteel"], Vector3(s * (sh_x - 0.028), 0.37, 0), Vector3(0, 0, 90), Vector3(1.0, 1.0, 1.0))
		"leather":
			# collar V, cross strap, chest buckle, stitched seams
			for s in [-1, 1]:
				_sw(torso, [Vector3(s * 0.06, 0.47, 0.06), Vector3(s * 0.045, 0.41, 0.085), Vector3(s * 0.01, 0.33, 0.1)], [0.024, 0.022, 0.016], mats["cloth"], 7, true, Vector2(1.8, 0.5))
				_sp(torso, 0.086 * bw + 0.012, mats["leather"], Vector3(s * (sh_x + 0.012), 0.405, 0.0), Vector3(1.05, 0.68, 1.06), Vector3(0, 0, s * -16))
				_torus(torso, 0.05 * bw + 0.01, 0.068 * bw + 0.012, mats["leather2"], Vector3(s * (sh_x + 0.02), 0.44, 0.0), Vector3(0, 0, s * -16))
			_sw(torso, [Vector3(0.1, 0.45, 0.07), Vector3(0.03, 0.3, 0.104 * bw + 0.02), Vector3(-0.07, 0.15, 0.09 * bw + 0.02), Vector3(-0.12, 0.05, 0.07 * bw + 0.02)], [0.022, 0.026, 0.026, 0.022], mats["leather2"], 8, true, Vector2(3.0, 0.32))
			_sp(torso, 0.03, mats["trim"], Vector3(0.03, 0.3, 0.104 * bw + 0.028), Vector3(1.0, 1.0, 0.5))
			_box(torso, Vector3(0.036, 0.036, 0.012), mats["trim"], Vector3(0.03, 0.3, 0.107 * bw + 0.036))
		"robe":
			for s in [-1, 1]:
				_sw(torso, [Vector3(s * 0.075, 0.46, 0.055), Vector3(s * 0.048, 0.39, 0.087), Vector3(s * 0.012, 0.31, 0.1)], [0.028, 0.026, 0.018], mats["trim"], 7, true, Vector2(1.5, 0.5))
			_sw(torso, [Vector3(0, 0.31, 0.101), Vector3(0, 0.2, 0.101 * bw + 0.012), Vector3(0, 0.05, 0.098 * bw + 0.01)], [0.024, 0.028, 0.03], mats["cloth_dark"], 8, true, Vector2(1.6, 0.4))
			for k in 4:
				_sp(torso, 0.014, mats["trim"], Vector3(0, 0.27 - k * 0.065, 0.116 * bw + 0.018 - k * 0.003))
			# shoulder mantle
			_fold(torso, [_ring(0.33, 0.225 * bw + 0.028, 0.14 * bw + 0.02), _ring(0.4, 0.232 * bw + 0.03, 0.135 * bw + 0.02), _ring(0.46, 0.17 * bw + 0.03, 0.105 * bw + 0.02), _ring(0.495, 0.1 * bw + 0.03, 0.085 * bw + 0.02)], mats["cloth_dark"], 20, 0.045, 9, 0.8, 0.03, 5, true)
			# chest gem + trim
			_loop(torso, Vector3(0, 0.36, 0.0), 0.1 * bw + 0.01, 0.085 * bw + 0.008, mats["trim"], 0.012, 18, "xz")
			_sp(torso, 0.03, mats["gem"], Vector3(0, 0.35, 0.112 * bw + 0.02), Vector3(1.0, 1.15, 0.6))
			if bool(spec.get("head", "none") in ["hood", "cowl"]):
				_fold(torso, [_ring(0.3, 0.235 * bw + 0.03, 0.145 * bw + 0.022), _ring(0.4, 0.24 * bw + 0.032, 0.14 * bw + 0.022), _ring(0.48, 0.155 * bw + 0.032, 0.11 * bw + 0.022)], mats["cloth_dark"], 18, 0.05, 8, 0.8, 0.02, 9, true)
		"bare":
			for s in [-1, 1]:
				_sp(torso, 0.074 * bw + 0.01, mats["skin"], Vector3(s * 0.072 * bw, 0.305, 0.086 * bw + 0.03), Vector3(1.05, 0.8, 0.5))
				_sp(torso, 0.036, mats["skin_dark"], Vector3(s * 0.028, 0.225, 0.098 * bw + 0.022), Vector3(0.95, 0.82, 0.4))
				_sp(torso, 0.036, mats["skin_dark"], Vector3(s * 0.028, 0.165, 0.094 * bw + 0.02), Vector3(0.95, 0.82, 0.4))
				_sp(torso, 0.034, mats["skin_dark"], Vector3(s * 0.028, 0.105, 0.087 * bw + 0.018), Vector3(0.95, 0.82, 0.4))
				_sp(torso, 0.045, mats["skin"], Vector3(s * 0.105 * bw, 0.075, 0.06 * bw + 0.018), Vector3(0.7, 1.1, 0.55))
				# traps
				_sw(torso, [Vector3(s * 0.035, 0.49, -0.02), Vector3(s * 0.1, 0.46, -0.01), Vector3(s * (sh_x - 0.02), 0.42, 0.0)], [0.05, 0.055, 0.045], mats["skin"], 8)
			# chest strap with buckles
			_sw(torso, [Vector3(0.1, 0.45, 0.07), Vector3(0.02, 0.3, 0.107 * bw + 0.025), Vector3(-0.08, 0.14, 0.09 * bw + 0.02), Vector3(-0.13, 0.04, 0.065 * bw + 0.02)], [0.026, 0.03, 0.03, 0.026], mats["leather"], 8, true, Vector2(2.9, 0.33))
			for k in 2:
				_sp(torso, 0.019, mats["trim"], Vector3(0.02 - k * 0.07, 0.32 - k * 0.1, 0.106 * bw + 0.03 - k * 0.012))
			# shoulder pad (one side)
			_sp(torso, 0.1 * bw + 0.02, mats["leather"], Vector3(sh_x + 0.02, 0.4, 0.0), Vector3(1.08, 0.62, 1.08), Vector3(0, 0, -18))
		"furs":
			_fold(torso, [_ring(0.3, 0.235 * bw + 0.035, 0.15 * bw + 0.026), _ring(0.38, 0.24 * bw + 0.04, 0.145 * bw + 0.026), _ring(0.44, 0.19 * bw + 0.035, 0.115 * bw + 0.022), _ring(0.475, 0.115 * bw + 0.03, 0.09 * bw + 0.02)], mats["fur"], 20, 0.06, 8, 1.4, 0.05, 7, true)
			for s in [-1, 1]:
				_sp(torso, 0.105 * bw + 0.015, mats["fur"], Vector3(s * (sh_x + 0.02), 0.41, 0.0), Vector3(1.1, 0.7, 1.1), Vector3(0, 0, s * -16))
			_sw(torso, [Vector3(0.1, 0.42, 0.075), Vector3(0.01, 0.28, 0.108 * bw + 0.02), Vector3(-0.09, 0.1, 0.085 * bw + 0.02)], [0.026, 0.03, 0.026], mats["leather2"], 8, true, Vector2(2.8, 0.32))
			_loop(torso, Vector3(0, 0.06, 0), 0.145 * bw + 0.018, 0.1 * bw + 0.018, mats["leather"], 0.024, 18, "xz")
		"demon":
			for s in [-1, 1]:
				_sp(torso, 0.062 * bw + 0.01, mats["skin"], Vector3(s * 0.066 * bw, 0.3, 0.086 * bw + 0.025), Vector3(1.02, 0.8, 0.5))
				_sw(torso, [Vector3(s * 0.07, 0.45, 0.07), Vector3(s * 0.0, 0.33, 0.105 * bw + 0.022), Vector3(-s * 0.07, 0.2, 0.096 * bw + 0.02)], [0.022, 0.026, 0.022], mats["leather"], 8, true, Vector2(2.0, 0.35))
			_loop(torso, Vector3(0, 0.32, 0.0), 0.145 * bw + 0.02, 0.11 * bw + 0.016, mats["leather"], 0.022, 18, "xz")
			_sp(torso, 0.04, mats["trim"], Vector3(0, 0.32, 0.1 * bw + 0.035), Vector3(1.0, 1.0, 0.5))
			_torus(torso, 0.07 * bw + 0.02, 0.088 * bw + 0.024, mats["darksteel"], Vector3(0, 0.465, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.86))
			for k in 4:
				var a2: float = -0.6 + k * 0.4
				_cone(torso, 0.018, 0.07, mats["darksteel"], Vector3(sin(a2) * 0.09 * bw, 0.47, cos(a2) * 0.075 * bw), Vector3(0, 0, 0), 6)
			if female:
				_fold(torso, [_ring(0.17, 0.176 * bw + 0.022, 0.12 * bw + 0.02), _ring(0.3, 0.2 * bw + 0.022, 0.13 * bw + 0.02), _ring(0.36, 0.2 * bw + 0.022, 0.128 * bw + 0.02)], mats["cloth_dark"], 18, 0.03, 8, 1.0, 0.0, 4, true)
				_sp(torso, 0.035, mats["gem"], Vector3(0, 0.33, 0.128 * bw + 0.03), Vector3(1.0, 1.2, 0.5))
		"rags":
			for s in [-1, 1]:
				_sp(torso, 0.06 * bw + 0.01, mats["skin_dark"], Vector3(s * (sh_x - 0.02), 0.41, 0.0), Vector3(1.05, 0.7, 1.05), Vector3(0, 0, s * -16))
			_sw(torso, [Vector3(0.09, 0.44, 0.06), Vector3(0.0, 0.3, 0.104 * bw + 0.024), Vector3(-0.09, 0.12, 0.086 * bw + 0.02)], [0.026, 0.03, 0.026], mats["cloth"], 8, true, Vector2(2.6, 0.35))
			# hanging tatters
			for k in 3:
				_panel(torso, 0.06, 0.07, 0.22 + k * 0.06, mats["cloth_dark"], 0.012, 2, 0.03, 0.07).position = Vector3(-0.09 + k * 0.09, 0.03, 0.09 * bw + 0.03)
		"wraps":
			for k in 5:
				var yb2: float = 0.1 + k * 0.075
				var rr: float = lerpf(r_belly, r_chest, clampf((yb2 - 0.08) / 0.24, 0.0, 1.0)) + 0.008
				_loop(torso, Vector3(0, yb2, 0), rr, rr * 0.66, mats["bandage"], 0.021, 20, "xz", 0.0, Vector2(1.0, 1.0))
			_loop(torso, Vector3(0, 0.28, 0), 0.212 * bw + 0.03, 0.135 * bw + 0.024, mats["bandage"], 0.028, 20, "xz")
			# hanging bandage strip
			_panel(torso, 0.07, 0.08, 0.34, mats["bandage"], 0.012, 2, 0.03, 0.06).position = Vector3(0.08, 0.42, 0.085 * bw + 0.035)
	# trims common for skin outfits maybe
	if outfit in ["bare", "furs"]:
		pass


static func _build_skeleton_torso(torso: Node3D, mats: Dictionary) -> void:
	var bone: Material = mats["bone"]
	# spine
	_sw(torso, [Vector3(0, 0.0, -0.015), Vector3(0, 0.15, -0.02), Vector3(0, 0.32, -0.02), Vector3(0, 0.47, -0.012)], [0.032, 0.03, 0.03, 0.028], bone, 8)
	for k in 6:
		_sp(torso, 0.036, bone, Vector3(0, 0.04 + k * 0.07, -0.018), Vector3(1.15, 0.62, 0.9))
	# rib cage: 5 curved pairs swept from spine around to sternum
	for k in 5:
		var y: float = 0.12 + k * 0.066
		var w: float = (0.13 + sin(float(k) * 0.9) * 0.018)
		var zf: float = 0.092 - k * 0.006
		for s in [-1, 1]:
			_sw(torso, [Vector3(s * 0.022, y, -0.03), Vector3(s * w * 0.8, y + 0.012, -0.02), Vector3(s * w, y + 0.02, 0.035), Vector3(s * w * 0.72, y + 0.022, zf), Vector3(s * 0.024, y + 0.022, zf + 0.015)], [0.016, 0.017, 0.016, 0.015, 0.012], bone, 6, true, Vector2(0.6, 1.0))
	# sternum
	_sw(torso, [Vector3(0, 0.13, 0.105), Vector3(0, 0.25, 0.108), Vector3(0, 0.37, 0.1)], [0.022, 0.028, 0.02], bone, 8, true, Vector2(1.5, 0.5))
	# clavicles + shoulders
	for s in [-1, 1]:
		_sw(torso, [Vector3(s * 0.02, 0.44, 0.06), Vector3(s * 0.1, 0.45, 0.05), Vector3(s * 0.165, 0.42, 0.0)], [0.02, 0.02, 0.024], bone, 8)
		_sp(torso, 0.05, bone, Vector3(s * 0.19, 0.41, 0.0), Vector3(1.0, 0.8, 1.0))
		_sp(torso, 0.055, bone, Vector3(s * 0.115, 0.33, -0.05), Vector3(0.8, 1.3, 0.4), Vector3(0, 0, s * -18))
	# ragged chest cloth / shoulder cloth
	_fold(torso, [_ring(0.27, 0.16, 0.105), _ring(0.36, 0.14, 0.095)], mats["cloth_dark"], 16, 0.05, 6, 1.2, 0.04, 8, true)
	_loop(torso, Vector3(0, 0.37, 0), 0.185, 0.118, mats["cloth_dark"], 0.024, 18, "xz")
	_panel(torso, 0.2, 0.24, 0.26, mats["cloth_dark"], 0.015, 3, 0.03, 0.07).position = Vector3(0, 0.33, 0.085)


# ===========================================================================
# ARMS
# ===========================================================================
static func _build_arms(arm_l: Node3D, arm_r: Node3D, fore_l: Node3D, fore_r: Node3D, hand_l: Node3D, hand_r: Node3D, spec: Dictionary, mats: Dictionary, bw: float) -> void:
	var outfit: String = str(spec.get("outfit", "leather"))
	var is_skel: bool = outfit == "skeleton"
	var infos: Array = [[arm_l, fore_l, hand_l, -1], [arm_r, fore_r, hand_r, 1]]
	for inf in infos:
		var arm: Node3D = inf[0]
		var fore: Node3D = inf[1]
		var hand: Node3D = inf[2]
		var side: int = inf[3]
		if is_skel:
			_sw(arm, [Vector3(0, -0.02, 0), Vector3(0, -0.05, 0), Vector3(0, -UPPER_ARM * 0.6, 0), Vector3(0, -UPPER_ARM + 0.01, 0)], [0.028, 0.034, 0.024, 0.028], mats["bone"], 8)
			_sp(arm, 0.042, mats["bone"], Vector3(0, -0.03, 0))
			_sp(arm, 0.046, mats["bone"], Vector3(0, -UPPER_ARM, 0), Vector3(1, 0.9, 1))
			_sp(fore, 0.024, mats["bone"], Vector3(0, -UPPER_ARM, 0.0))
			_sw(fore, [Vector3(-0.008, -0.02, 0), Vector3(-0.012, -0.14, 0.004), Vector3(-0.008, -FOREARM + 0.005, 0)], [0.02, 0.018, 0.024], mats["bone"], 7)
			_sw(fore, [Vector3(0.013, -0.03, 0), Vector3(0.016, -0.16, 0.004), Vector3(0.012, -FOREARM + 0.03, 0)], [0.011, 0.01, 0.015], mats["bone"], 6)
			_sp(fore, 0.026, mats["bone"], Vector3(0, -FOREARM, 0), Vector3(1.0, 0.85, 1.2))
			_build_hand(hand, mats, false, side, "bone", bw)
			continue
		var arm_m: Material = mats["leather"]
		var fore_m: Material = mats["leather"]
		var glove_m: Material = mats["leather"]
		var pad_m: Material = mats["leather"]
		var r_arm: float = 0.058 * bw + 0.012
		var r_fore: float = 0.048 * bw + 0.012
		var w_arm: float = 1.0
		match outfit:
			"plate":
				arm_m = mats["metal"]; fore_m = mats["metal"]; glove_m = mats["metal"]; pad_m = mats["metal"]
			"robe":
				arm_m = mats["cloth"]; fore_m = mats["cloth"]; glove_m = mats["skin"]; pad_m = mats["cloth_dark"]; w_arm = 1.22
			"leather":
				arm_m = mats["leather"]; fore_m = mats["leather2"]; glove_m = mats["leather2"]; pad_m = mats["leather"]
			"bare", "demon":
				arm_m = mats["skin"]; fore_m = mats["skin"]; glove_m = mats["skin"]; pad_m = mats["skin"]
			"furs":
				arm_m = mats["leather"]; fore_m = mats["leather"]; glove_m = mats["leather2"]; pad_m = mats["fur"]
			"rags":
				arm_m = mats["cloth_dark"]; fore_m = mats["skin_dark"]; glove_m = mats["skin_dark"]; pad_m = mats["cloth_dark"]
			"wraps":
				arm_m = mats["bandage"]; fore_m = mats["bandage"]; glove_m = mats["bandage"]; pad_m = mats["bandage"]
		# upper arm with deltoid bulge
		_sw(arm, [Vector3(0, 0.015, 0), Vector3(0, -0.03, 0), Vector3(0, -0.12, 0.004), Vector3(0, -0.22, 0.0), Vector3(0, -UPPER_ARM + 0.025, 0)],
			[r_arm * 1.16 * w_arm, r_arm * 1.18 * w_arm, r_arm * 1.02 * w_arm, r_arm * 0.93 * w_arm, r_arm * 0.82 * w_arm], arm_m, 12)
		_sp(arm, r_arm * 1.1 * w_arm, arm_m, Vector3(0, -0.005, 0), Vector3(1.05, 0.9, 1.05))
		_sp(arm, r_arm * 0.86, arm_m if outfit != "robe" else pad_m, Vector3(0, -UPPER_ARM, 0.008), Vector3(0.95, 0.95, 1.0))
		if outfit == "plate":
			_sp(arm, r_arm * 1.16, pad_m, Vector3(0, 0.005, 0.0), Vector3(1.12, 0.86, 1.1))
			_torus(arm, r_arm * 0.9, r_arm * 1.06, mats["trim"], Vector3(0, 0.05, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 1.0))
		elif outfit == "leather":
			_sp(arm, r_arm * 1.2, pad_m, Vector3(0, 0.0, 0.0), Vector3(1.08, 0.72, 1.06))
		elif outfit == "furs":
			_sp(arm, r_arm * 1.36, pad_m, Vector3(0, 0.0, 0.0), Vector3(1.1, 0.82, 1.08))
		elif outfit == "robe":
			_torus(arm, r_arm * 0.9 * w_arm, r_arm * 1.12 * w_arm, mats["trim"], Vector3(0, -UPPER_ARM - 0.02, 0))
		# forearm
		_sw(fore, [Vector3(0, 0.0, 0), Vector3(0, -0.05, 0.002), Vector3(0, -0.13, 0.0), Vector3(0, -FOREARM + 0.02, 0)],
			[r_fore * 1.02 * w_arm, r_fore * 1.06 * w_arm, r_fore * 0.95 * w_arm, r_fore * 0.78 * w_arm], fore_m, 12)
		# bracer / cuff
		if outfit == "plate":
			_sp(fore, r_fore * 1.28, mats["metal"], Vector3(0, -FOREARM * 0.42, 0), Vector3(1.05, 2.6, 1.05))
			_torus(fore, r_fore * 1.02, r_fore * 1.3, mats["trim"], Vector3(0, -FOREARM * 0.2, 0))
			_torus(fore, r_fore * 1.12, r_fore * 1.28, mats["darksteel"], Vector3(0, -FOREARM * 0.68, 0))
		elif outfit == "leather":
			_loft(fore, [_ring(-FOREARM * 0.7, r_fore * 1.02, r_fore * 1.02), _ring(-FOREARM * 0.3, r_fore * 1.12, r_fore * 1.12), _ring(-FOREARM * 0.16, r_fore * 1.2, r_fore * 1.2)], mats["leather2"], 12, false, false)
			_torus(fore, r_fore * 1.06, r_fore * 1.24, mats["trim"], Vector3(0, -FOREARM * 0.2, 0))
		elif outfit == "bare" or outfit == "furs":
			_loft(fore, [_ring(-FOREARM * 0.72, r_fore * 1.02, r_fore * 1.02), _ring(-FOREARM * 0.34, r_fore * 1.12, r_fore * 1.12), _ring(-FOREARM * 0.2, r_fore * 1.2, r_fore * 1.2)], mats["leather"] if outfit == "bare" else mats["fur"], 12, false, false)
			_torus(fore, r_fore * 1.04, r_fore * 1.24, mats["trim"] if outfit == "bare" else mats["leather2"], Vector3(0, -FOREARM * 0.22, 0))
		elif outfit == "robe":
			_loft(fore, [_ring(-FOREARM * 0.5, r_fore * 1.1 * w_arm, r_fore * 1.1 * w_arm), _ring(-FOREARM * 0.24, r_fore * 1.26 * w_arm, r_fore * 1.26 * w_arm), _ring(-FOREARM * 0.12, r_fore * 1.32 * w_arm, r_fore * 1.32 * w_arm)], mats["cloth"], 14, false, false)
			_loop(fore, Vector3(0, -FOREARM * 0.14, 0), r_fore * 1.32 * w_arm, r_fore * 1.32 * w_arm, mats["trim"], 0.016, 16, "xz")
		elif outfit == "wraps":
			for k in 3:
				_loop(fore, Vector3(0, -0.06 - k * 0.075, 0.004), r_fore * 1.0, r_fore * 1.0, mats["bandage"], 0.016, 12, "xz")
		# wrist + hand
		_sp(fore, r_fore * 0.82, glove_m, Vector3(0, -FOREARM, 0), Vector3(0.95, 0.8, 1.05))
		_build_hand(hand, mats, outfit == "plate" or outfit == "leather", side, "glove" if outfit in ["plate", "leather"] else ("skin" if outfit in ["bare", "demon", "robe"] else ("bandage" if outfit == "wraps" else "leather")), bw, glove_m)


static func _build_hand(hand: Node3D, mats: Dictionary, armored: bool, side: int, kind: String, bw: float, mat_override: Material = null) -> void:
	var m: Material = mat_override if mat_override != null else mats["skin"]
	if kind == "bone":
		m = mats["bone"]
	elif kind == "glove" and mat_override == null:
		m = mats["leather"]
	elif kind == "bandage":
		m = mats["bandage"]
	var palm_r: float = 0.036 * bw + 0.012
	_sp(hand, palm_r, m, Vector3(0, -0.025, 0.0), Vector3(0.72, 1.06, 1.12))
	if kind == "bone":
		for k in 3:
			var zz: float = -0.028 + k * 0.028
			_sw(hand, [Vector3(0, -0.05, zz), Vector3(0.004 * side, -0.10, zz), Vector3(0.012 * side, -0.14, zz)], [0.008, 0.007, 0.004], mats["bone"], 5)
		_sw(hand, [Vector3(0, -0.03, 0.035), Vector3(-0.018 * side, -0.06, 0.055), Vector3(-0.028 * side, -0.075, 0.05)], [0.009, 0.008, 0.004], mats["bone"], 5)
		return
	# knuckle guard ridge
	if armored:
		_box(hand, Vector3(0.03, 0.03, 0.09), mats["metal"], Vector3(side * 0.006, -0.045, 0.0))
	# four curled fingers
	for k in 4:
		var zz2: float = -0.033 + k * 0.022
		var ln: float = 0.062 - absf(k - 1.4) * 0.007
		_sw(hand, [Vector3(0, -0.055, zz2), Vector3(side * 0.012, -0.055 - ln * 0.6, zz2), Vector3(side * 0.03, -0.055 - ln, zz2)], [0.0125, 0.0115, 0.008], m, 6)
	# thumb
	_sw(hand, [Vector3(-side * 0.008, -0.02, 0.036), Vector3(-side * 0.03, -0.05, 0.052), Vector3(-side * 0.04, -0.075, 0.048)], [0.014, 0.012, 0.008], m, 6)


# ===========================================================================
# HEAD
# ===========================================================================
static func _build_head(head: Node3D, spec: Dictionary, mats: Dictionary, _bw: float) -> void:
	var outfit: String = str(spec.get("outfit", "leather"))
	if outfit == "skeleton":
		_build_skull(head, spec, mats)
		return
	var skin: Material = mats["skin"]
	var hd: String = str(spec.get("head", "none"))
	var hair_style: String = str(spec.get("hair_style", "short"))
	var is_female: bool = bool(spec.get("female", false))
	# --- sculpted skull
	_loft(head, [
		_ring(-0.035, 0.032, 0.04, 0.022), _ring(-0.012, 0.06, 0.066, 0.016), _ring(0.022, 0.08, 0.086, 0.008),
		_ring(0.07, 0.092, 0.098, 0.002), _ring(0.12, 0.096, 0.103, 0.0), _ring(0.17, 0.092, 0.1, -0.005),
		_ring(0.21, 0.075, 0.083, -0.012), _ring(0.238, 0.035, 0.04, -0.016), _ring(0.246, 0.008, 0.01, -0.016),
	], skin, 18, true, true)
	# jaw & chin
	_sp(head, 0.046, skin, Vector3(0, 0.008, 0.058), Vector3(0.96, 0.62, 0.82))
	_sp(head, 0.024, skin, Vector3(0, -0.012, 0.082), Vector3(1.0, 0.75, 0.8))
	# cheekbones
	for s in [-1, 1]:
		_sp(head, 0.03, skin, Vector3(s * 0.056, 0.078, 0.076), Vector3(0.9, 0.74, 0.5))
		_sp(head, 0.03, skin, Vector3(s * 0.094, 0.115, 0.005), Vector3(0.38, 1.0, 0.62), Vector3(0, 0, s * 8))
		_sp(head, 0.012, mats["skin_dark"], Vector3(s * 0.088, 0.118, 0.022), Vector3(0.3, 0.9, 0.55))
	# nose
	_sw(head, [Vector3(0, 0.14, 0.086), Vector3(0, 0.118, 0.1), Vector3(0, 0.1, 0.114), Vector3(0, 0.09, 0.112)], [0.011, 0.016, 0.022, 0.02], skin, 8, true, Vector2(0.85, 1.0))
	_sp(head, 0.014, skin, Vector3(0.017, 0.088, 0.103), Vector3(0.8, 0.7, 0.8))
	_sp(head, 0.014, skin, Vector3(-0.017, 0.088, 0.103), Vector3(0.8, 0.7, 0.8))
	# brow ridge
	_sw(head, [Vector3(-0.064, 0.146, 0.08), Vector3(-0.032, 0.152, 0.092), Vector3(0, 0.154, 0.096), Vector3(0.032, 0.152, 0.092), Vector3(0.064, 0.146, 0.08)], [0.01, 0.012, 0.012, 0.012, 0.01], skin, 6, true, Vector2(0.8, 1.1))
	var helm_cover: bool = hd in ["helm", "horned_helm"]
	if not helm_cover:
		# eyes: socket shadow + white + iris
		for s in [-1, 1]:
			_sp(head, 0.025, mats["eye_dark"], Vector3(s * 0.043, 0.128, 0.088), Vector3(1.12, 0.72, 0.5))
			_sp(head, 0.0185, mats["eye_white"], Vector3(s * 0.043, 0.127, 0.094), Vector3(1.0, 0.86, 0.66))
			_sp(head, 0.0098, mats["eye"], Vector3(s * 0.042, 0.127, 0.105))
			_sp(head, 0.0032, mats["dark"], Vector3(s * 0.042, 0.127, 0.112))
			if not is_female or true:
				_sw(head, [Vector3(s * 0.018, 0.152, 0.094), Vector3(s * 0.042, 0.157, 0.092), Vector3(s * 0.066, 0.152, 0.084)], [0.006, 0.0075, 0.0045], mats["brow"], 5, true, Vector2(0.7, 1.5))
		# mouth
		_sw(head, [Vector3(-0.027, 0.058, 0.084), Vector3(-0.012, 0.05, 0.093), Vector3(0, 0.047, 0.096), Vector3(0.012, 0.05, 0.093), Vector3(0.027, 0.058, 0.084)], [0.0045, 0.0065, 0.0075, 0.0065, 0.0045], mats["lips"], 6, true, Vector2(1.5, 0.7))
		_sp(head, 0.016, mats["skin_dark"], Vector3(0, 0.03, 0.083), Vector3(1.2, 0.5, 0.5))
	if spec.get("ears", false):
		for s in [-1, 1]:
			_sw(head, [Vector3(s * 0.09, 0.118, 0.004), Vector3(s * 0.13, 0.135, -0.01), Vector3(s * 0.17, 0.185, -0.035)], [0.03, 0.021, 0.004], skin, 7, true, Vector2(0.45, 1.0))
	# ---- hair (unless a full helm)
	if not helm_cover and hair_style in ["short", "long", "ponytail", "beard_long"] and not (hd in ["hood", "cowl"] and false):
		_build_hair(head, spec, mats, hair_style)
	# ---- headgear
	match hd:
		"hood", "cowl":
			var hood_m: Material = mats["cloth"] if hd == "hood" else mats["cloth_dark"]
			# hood shell shifted back so the face stays open
			_fold(head, [
				_ring(-0.02, 0.128, 0.11, -0.045), _ring(0.06, 0.142, 0.125, -0.04), _ring(0.13, 0.15, 0.132, -0.04),
				_ring(0.2, 0.14, 0.128, -0.045), _ring(0.265, 0.1, 0.1, -0.055), _ring(0.32, 0.055, 0.06, -0.07), _ring(0.355, 0.012, 0.014, -0.085),
			], hood_m, 18, 0.03, 7, 1.2, 0.0, 3, true)
			# opening rim
			_loop(head, Vector3(0, 0.115, 0.058), 0.105, 0.125, hood_m if hd == "cowl" else mats["cloth_dark"], 0.026, 22, "xy")
			# face inside the hood
			_sp(head, 0.108, skin, Vector3(0, 0.115, 0.025), Vector3(0.9, 1.02, 0.62))
			_sp(head, 0.05, skin, Vector3(0, 0.02, 0.06), Vector3(0.95, 0.62, 0.8))
			_sw(head, [Vector3(0, 0.14, 0.075), Vector3(0, 0.118, 0.092), Vector3(0, 0.1, 0.104), Vector3(0, 0.09, 0.102)], [0.01, 0.015, 0.02, 0.018], skin, 7, true, Vector2(0.85, 1.0))
			for s in [-1, 1]:
				_sp(head, 0.022, mats["eye_dark"], Vector3(s * 0.042, 0.128, 0.082), Vector3(1.1, 0.74, 0.45))
				_sp(head, 0.0165, mats["eye_white"], Vector3(s * 0.042, 0.127, 0.088), Vector3(1.0, 0.86, 0.6))
				_sp(head, 0.009, mats["eye"], Vector3(s * 0.041, 0.127, 0.098))
				_sp(head, 0.003, mats["dark"], Vector3(s * 0.041, 0.127, 0.104))
				_sw(head, [Vector3(s * 0.016, 0.15, 0.086), Vector3(s * 0.064, 0.15, 0.078)], [0.006, 0.0045], mats["brow"], 5, true, Vector2(0.7, 1.5))
			_sw(head, [Vector3(-0.024, 0.052, 0.09), Vector3(0, 0.044, 0.097), Vector3(0.024, 0.052, 0.09)], [0.0045, 0.006, 0.0045], mats["lips"], 6, true, Vector2(1.5, 0.7))
			# drape down to shoulders
			for s in [-1, 1]:
				_sw(head, [Vector3(s * 0.105, 0.02, 0.03), Vector3(s * 0.13, -0.04, 0.015), Vector3(s * 0.145, -0.1, 0.0)], [0.04, 0.05, 0.058], hood_m, 8, true, Vector2(0.55, 1.1))
			if hair_style in ["long", "beard_long"]:
				pass
		"helm", "horned_helm":
			# dome
			_loft(head, [_ring(0.065, 0.104, 0.112, 0.0), _ring(0.12, 0.108, 0.116, -0.002), _ring(0.18, 0.104, 0.112, -0.008), _ring(0.235, 0.082, 0.09, -0.014), _ring(0.272, 0.045, 0.05, -0.018), _ring(0.285, 0.01, 0.012, -0.018)], mats["metal"], 18, true, true)
			# lower face / cheek guards
			for s in [-1, 1]:
				_sw(head, [Vector3(s * 0.096, 0.13, 0.045), Vector3(s * 0.094, 0.07, 0.068), Vector3(s * 0.072, 0.0, 0.078), Vector3(s * 0.045, -0.03, 0.07)], [0.045, 0.046, 0.036, 0.024], mats["metal"], 8, true, Vector2(0.5, 1.0))
			# chin guard
			_sp(head, 0.05, mats["metal"], Vector3(0, -0.005, 0.062), Vector3(0.95, 0.68, 0.72))
			# visor slit
			_box(head, Vector3(0.17, 0.05, 0.045), mats["dark"], Vector3(0, 0.128, 0.093))
			for s in [-1, 1]:
				_sp(head, 0.017, mats["eye"], Vector3(s * 0.044, 0.128, 0.112))
			# nasal bar + brow band
			_sw(head, [Vector3(0, 0.17, 0.108), Vector3(0, 0.1, 0.118), Vector3(0, 0.03, 0.1), Vector3(0, -0.01, 0.082)], [0.018, 0.02, 0.018, 0.012], mats["metal"], 8, true, Vector2(0.9, 1.35))
			_loop(head, Vector3(0, 0.165, 0.0), 0.104, 0.112, mats["trim"], 0.015, 20, "xz")
			_torus(head, 0.105, 0.118, mats["trim"], Vector3(0, 0.07, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 1.07))
			# crest
			_sw(head, [Vector3(0, 0.19, -0.1), Vector3(0, 0.265, -0.06), Vector3(0, 0.3, 0.0), Vector3(0, 0.275, 0.06), Vector3(0, 0.2, 0.1)], [0.012, 0.026, 0.03, 0.024, 0.012], mats["trim"], 8, true, Vector2(0.35, 1.0))
			# neck guard flared
			_fold(head, [_ring(0.04, 0.138, 0.148, -0.03), _ring(-0.01, 0.15, 0.16, -0.035)], mats["metal"], 18, 0.02, 8, 0.5, 0.0, 2, true)
			if hd == "horned_helm" or spec.has("horns"):
				var hz: float = float(spec.get("horns", 0.8))
				for s in [-1, 1]:
					_sw(head, [Vector3(s * 0.085, 0.2, 0.0), Vector3(s * 0.16, 0.245, 0.02), Vector3(s * 0.21, 0.33, 0.05), Vector3(s * 0.235, 0.44 + 0.06 * hz, 0.075)],
						[0.048, 0.04, 0.028, 0.007], mats["darksteel"], 9, true, Vector2(0.85, 1.0))
					_torus(head, 0.045, 0.06, mats["trim"], Vector3(s * 0.105, 0.21, 0.01), Vector3(0, 0, s * -35))
		"hat":
			# brim + crown + band + feather
			_loft(head, [_ring(0.152, 0.19, 0.185, -0.005), _ring(0.168, 0.215, 0.205, -0.005), _ring(0.18, 0.195, 0.188, -0.008)], mats["cloth_dark"], 20, true, true)
			_loft(head, [_ring(0.168, 0.118, 0.122, -0.006), _ring(0.22, 0.122, 0.126, -0.012), _ring(0.27, 0.115, 0.12, -0.02), _ring(0.315, 0.088, 0.094, -0.03), _ring(0.335, 0.04, 0.045, -0.04)], mats["cloth_dark"], 16, true, false)
			_loop(head, Vector3(0, 0.18, -0.006), 0.12, 0.124, mats["trim"], 0.016, 18, "xz")
			_sp(head, 0.03, mats["trim"], Vector3(0.0, 0.182, 0.118), Vector3(1.0, 1.0, 0.5))
			_sw(head, [Vector3(0.06, 0.2, -0.02), Vector3(0.15, 0.26, -0.06), Vector3(0.22, 0.33, -0.09), Vector3(0.25, 0.4, -0.11)], [0.022, 0.03, 0.022, 0.005], mats["trim"], 7, true, Vector2(0.35, 1.0))
			_sp(head, 0.036, mats["hair"], Vector3(0, 0.13, -0.06), Vector3(1.0, 0.7, 1.0))
		"mask":
			# hair cap + cloth wrap over lower face
			_sp(head, 0.107, mats["hair"], Vector3(0, 0.155, -0.022), Vector3(1.0, 0.9, 1.02))
			_loft(head, [_ring(0.0, 0.07, 0.075, 0.03), _ring(0.045, 0.092, 0.098, 0.01), _ring(0.086, 0.097, 0.102, 0.004), _ring(0.098, 0.09, 0.096, 0.002)], mats["cloth_dark"], 16, false, true)
			_box(head, Vector3(0.11, 0.03, 0.03), mats["cloth_dark"], Vector3(0, 0.07, 0.085))
		_:
			pass
	# ---- non-helm horns
	if spec.has("horns") and not (hd in ["helm", "horned_helm"]):
		var hz2: float = float(spec.get("horns", 0.6))
		var horn_c: Color = _tc(spec.get("skin", Color(0.6, 0.55, 0.45)), Color.WHITE).lightened(0.28)
		var horn_m: Material = MatLib.detail("bone", horn_c, 0.55, 0.0, 2.0, 1.2)
		for s in [-1, 1]:
			_sw(head, [Vector3(s * 0.075, 0.21 + 0.04 * hz2, 0.0), Vector3(s * (0.11 + 0.04 * hz2), 0.25 + 0.08 * hz2, 0.01), Vector3(s * (0.13 + 0.07 * hz2), 0.31 + 0.17 * hz2, 0.03), Vector3(s * (0.11 + 0.06 * hz2), 0.36 + 0.27 * hz2, 0.055)],
				[0.038, 0.034, 0.024, 0.005], horn_m, 8, true, Vector2(0.85, 1.0))
	# ---- beard for non-hooded, or visible under hood
	if hair_style == "beard_long":
		_build_beard(head, mats)


static func _build_hair(head: Node3D, _spec: Dictionary, mats: Dictionary, style: String) -> void:
	var hair: Material = mats["hair"]
	# cap over the cranium (shifted back so the face stays clear)
	_loft(head, [
		_ring(0.075, 0.094, 0.09, -0.022), _ring(0.12, 0.103, 0.1, -0.028), _ring(0.17, 0.1, 0.1, -0.032),
		_ring(0.215, 0.083, 0.088, -0.036), _ring(0.25, 0.042, 0.046, -0.034), _ring(0.262, 0.008, 0.01, -0.032),
	], hair, 18, true, true)
	# bangs / fringe strands
	var bangs: Array = [
		[[Vector3(0.012, 0.238, 0.05), Vector3(0.03, 0.196, 0.086), Vector3(0.05, 0.156, 0.094), Vector3(0.068, 0.128, 0.078)], [0.016, 0.024, 0.02, 0.006]],
		[[Vector3(-0.012, 0.238, 0.05), Vector3(-0.03, 0.196, 0.086), Vector3(-0.05, 0.156, 0.094), Vector3(-0.068, 0.128, 0.078)], [0.016, 0.024, 0.02, 0.006]],
		[[Vector3(0.0, 0.245, 0.042), Vector3(0.0, 0.205, 0.09), Vector3(0.012, 0.168, 0.096), Vector3(0.02, 0.148, 0.088)], [0.014, 0.02, 0.014, 0.004]],
		[[Vector3(0.03, 0.236, 0.035), Vector3(0.062, 0.2, 0.068), Vector3(0.082, 0.16, 0.07), Vector3(0.09, 0.12, 0.052)], [0.014, 0.02, 0.018, 0.006]],
		[[Vector3(-0.03, 0.236, 0.035), Vector3(-0.062, 0.2, 0.068), Vector3(-0.082, 0.16, 0.07), Vector3(-0.09, 0.12, 0.052)], [0.014, 0.02, 0.018, 0.006]],
	]
	for b in bangs:
		_sw(head, b[0], b[1], hair, 7, true, Vector2(0.7, 1.0))
	# sideburns
	for s in [-1, 1]:
		_sw(head, [Vector3(s * 0.086, 0.2, 0.02), Vector3(s * 0.097, 0.15, 0.035), Vector3(s * 0.094, 0.085, 0.04)], [0.024, 0.02, 0.007], hair, 7, true, Vector2(0.6, 1.0))
	if style == "long":
		# back sheet in 3 sweeps + side locks
		for x in [-0.052, 0.0, 0.052]:
			_sw(head, [Vector3(x * 0.8, 0.235, -0.04), Vector3(x * 1.15, 0.17, -0.09), Vector3(x * 1.3, 0.06, -0.105), Vector3(x * 1.4, -0.06, -0.09), Vector3(x * 1.45, -0.16, -0.065)], [0.026, 0.044, 0.048, 0.042, 0.018], hair, 9, true, Vector2(1.35, 0.62))
		for s in [-1, 1]:
			_sw(head, [Vector3(s * 0.08, 0.16, 0.028), Vector3(s * 0.102, 0.07, 0.042), Vector3(s * 0.1, -0.04, 0.05), Vector3(s * 0.092, -0.13, 0.06)], [0.022, 0.027, 0.022, 0.007], hair, 8, true, Vector2(0.7, 1.0))
			_sw(head, [Vector3(s * 0.09, 0.12, 0.0), Vector3(s * 0.11, 0.0, -0.01), Vector3(s * 0.105, -0.12, 0.0)], [0.026, 0.03, 0.01], hair, 8, true, Vector2(0.7, 1.0))
	elif style == "ponytail":
		var tail := CharBuilder._register_joint(head, "hair_tail", Vector3(0, 0.225, -0.085), {})
		tail.name = "hair_tail"
		tail.set_meta("is_extra", true)
		_sw(tail, [Vector3(0, 0, 0), Vector3(0, -0.04, -0.04), Vector3(0.008, -0.15, -0.075), Vector3(-0.004, -0.28, -0.08), Vector3(-0.01, -0.4, -0.055), Vector3(-0.012, -0.5, -0.01)], [0.03, 0.045, 0.046, 0.038, 0.024, 0.005], hair, 9, true, Vector2(1.0, 0.8))
		_cyl(tail, 0.044, 0.046, 0.035, mats["leather2"], Vector3(0, -0.006, -0.012), Vector3(25, 0, 0), 12)
		_torus(tail, 0.036, 0.05, mats["trim"], Vector3(0, -0.004, -0.01), Vector3(25, 0, 0))
		# extra small back strands
		for s in [-1, 1]:
			_sw(head, [Vector3(s * 0.05, 0.22, -0.05), Vector3(s * 0.06, 0.14, -0.085), Vector3(s * 0.055, 0.06, -0.09)], [0.02, 0.026, 0.012], hair, 7, true, Vector2(0.8, 1.0))
	# top tuft for short hair (adds a bit of silhouette)
	if style == "short":
		_sw(head, [Vector3(0.0, 0.245, -0.03), Vector3(0.02, 0.27, 0.0), Vector3(0.04, 0.265, 0.03)], [0.016, 0.022, 0.006], hair, 7, true, Vector2(0.7, 1.0))
		_sw(head, [Vector3(-0.02, 0.245, -0.02), Vector3(-0.045, 0.268, 0.01), Vector3(-0.06, 0.255, 0.035)], [0.015, 0.02, 0.005], hair, 7, true, Vector2(0.7, 1.0))


static func _build_beard(head: Node3D, mats: Dictionary) -> void:
	var hair: Material = mats["hair"]
	for s in [-1, 1]:
		_sw(head, [Vector3(s * 0.006, 0.066, 0.094), Vector3(s * 0.032, 0.058, 0.086), Vector3(s * 0.056, 0.044, 0.07)], [0.013, 0.012, 0.005], hair, 6, true, Vector2(1.0, 0.7))
		_sw(head, [Vector3(s * 0.088, 0.12, 0.03), Vector3(s * 0.094, 0.06, 0.04), Vector3(s * 0.07, 0.0, 0.055)], [0.022, 0.026, 0.02], hair, 7, true, Vector2(0.6, 1.0))
	_sw(head, [Vector3(0, 0.022, 0.072), Vector3(0, -0.03, 0.09), Vector3(0, -0.1, 0.098), Vector3(0.005, -0.19, 0.086), Vector3(0.008, -0.28, 0.06), Vector3(0.01, -0.32, 0.04)], [0.044, 0.056, 0.055, 0.046, 0.03, 0.008], hair, 9, true, Vector2(1.15, 0.62))
	_sw(head, [Vector3(-0.035, -0.06, 0.09), Vector3(-0.03, -0.16, 0.084), Vector3(-0.02, -0.24, 0.07)], [0.026, 0.024, 0.008], hair, 7, true, Vector2(0.9, 0.62))
	_sw(head, [Vector3(0.035, -0.06, 0.09), Vector3(0.032, -0.15, 0.084), Vector3(0.025, -0.22, 0.072)], [0.026, 0.022, 0.008], hair, 7, true, Vector2(0.9, 0.62))


static func _build_skull(head: Node3D, spec: Dictionary, mats: Dictionary) -> void:
	var bone: Material = mats["bone"]
	_loft(head, [
		_ring(-0.03, 0.03, 0.036, 0.022), _ring(-0.005, 0.052, 0.06, 0.024), _ring(0.028, 0.07, 0.078, 0.014),
		_ring(0.07, 0.086, 0.096, 0.004), _ring(0.12, 0.094, 0.102, 0.0), _ring(0.17, 0.09, 0.098, -0.005),
		_ring(0.21, 0.072, 0.08, -0.012), _ring(0.238, 0.032, 0.038, -0.016), _ring(0.246, 0.008, 0.01, -0.016),
	], bone, 18, true, true)
	# brow ridge & zygomatic arches
	_sw(head, [Vector3(-0.068, 0.142, 0.075), Vector3(-0.034, 0.15, 0.09), Vector3(0, 0.152, 0.094), Vector3(0.034, 0.15, 0.09), Vector3(0.068, 0.142, 0.075)], [0.01, 0.013, 0.013, 0.013, 0.01], bone, 6, true, Vector2(0.7, 1.0))
	for s in [-1, 1]:
		_sw(head, [Vector3(s * 0.075, 0.085, 0.05), Vector3(s * 0.088, 0.08, 0.03), Vector3(s * 0.076, 0.095, 0.01)], [0.015, 0.014, 0.013], bone, 6)
		# eye sockets (glowing if eye_glow)
		_sp(head, 0.031, mats["eye_dark"], Vector3(s * 0.044, 0.118, 0.082), Vector3(1.0, 0.92, 0.68))
		_sp(head, 0.015, mats["eye"] if spec.has("eye_glow") else mats["eye_dark"], Vector3(s * 0.044, 0.118, 0.099), Vector3(1.0, 1.0, 0.7))
	# nasal cavity
	_sw(head, [Vector3(0, 0.085, 0.09), Vector3(0, 0.06, 0.1), Vector3(0, 0.045, 0.098)], [0.012, 0.02, 0.015], mats["eye_dark"], 6, true, Vector2(0.5, 1.2))
	# maxilla + upper teeth + jaw + lower teeth
	_sp(head, 0.046, bone, Vector3(0, 0.022, 0.058), Vector3(1.0, 0.5, 0.72))
	_sp(head, 0.042, bone, Vector3(0, -0.02, 0.05), Vector3(1.05, 0.5, 0.78))
	for k in 6:
		var tx: float = -0.036 + k * 0.0144
		_box(head, Vector3(0.0095, 0.022, 0.009), mats["eye_white"], Vector3(tx, 0.04, 0.088))
		_box(head, Vector3(0.009, 0.02, 0.009), mats["eye_white"], Vector3(tx, 0.025, 0.084))
	_box(head, Vector3(0.105, 0.045, 0.055), bone, Vector3(0, -0.012, 0.07), Vector3(-8, 0, 0))
	for s in [-1, 1]:
		_sp(head, 0.03, bone, Vector3(s * 0.066, 0.03, 0.025), Vector3(0.45, 1.15, 0.75))


# ===========================================================================
# CAPE / QUIVER
# ===========================================================================
static func _build_cape(torso: Node3D, spec: Dictionary, mats: Dictionary) -> void:
	var c = spec.get("cape")
	var col := Color(0.4, 0.1, 0.1)
	if c is Color:
		col = c
	elif c is Array and c.size() >= 3:
		col = Color(float(c[0]), float(c[1]), float(c[2]))
	var cm := MatLib.detail("cloth", col, 0.9, 0.0, 2.6, 1.3)
	var cape := CharBuilder._register_joint(torso, "cape", Vector3(0, 0.44, -0.105), {})
	# shoulder cowl band
	_fold(cape, [_ring(0.02, 0.19, 0.12, -0.01), _ring(-0.05, 0.215, 0.12, -0.03), _ring(-0.12, 0.235, 0.11, -0.05)], cm, 18, 0.04, 7, 1.0, 0.02, 6, true)
	# main drape hanging down the back
	for k in 3:
		var x: float = (k - 1) * 0.085
		var w: float = 0.13 if k == 1 else 0.115
		var p := _panel(cape, w * 1.25, w * 1.9, 0.95 + (0.06 if k == 1 else 0.0), cm, 0.03, 3, 0.06, 0.04)
		p.position = Vector3(x, -0.02, -0.02 - absf(x) * 0.3)
		p.rotation = Vector3(-0.1, PI + x * 1.4, 0)
		p.set_meta("cape_seg", k)
	# shoulder clasps
	for s in [-1, 1]:
		_sp(cape, 0.034, mats["trim"], Vector3(s * 0.13, 0.045, 0.05))
		_sp(cape, 0.02, mats["gem"], Vector3(s * 0.13, 0.047, 0.07))


static func _build_quiver(torso: Node3D, _spec: Dictionary, mats: Dictionary, _bw: float) -> void:
	var q := Node3D.new()
	q.position = Vector3(0.115, 0.27, -0.16)
	q.rotation_degrees = Vector3(8, 0, -20)
	torso.add_child(q)
	q.name = "quiver"
	_sw(q, [Vector3(0, 0.2, 0), Vector3(0, 0.0, 0), Vector3(0, -0.24, 0)], [0.05, 0.055, 0.042], mats["leather"], 10)
	_torus(q, 0.045, 0.06, mats["leather2"], Vector3(0, 0.19, 0))
	_torus(q, 0.04, 0.052, mats["trim"], Vector3(0, -0.2, 0))
	for k in 4:
		var a: float = float(k) * TAU / 4.0 + 0.3
		_cyl(q, 0.007, 0.007, 0.34, mats["wood"], Vector3(cos(a) * 0.022, 0.33, sin(a) * 0.022), Vector3.ZERO, 5)
		_cone(q, 0.017, 0.05, mats.get("string", mats["trim"]), Vector3(cos(a) * 0.022, 0.51, sin(a) * 0.022), Vector3.ZERO, 5)
