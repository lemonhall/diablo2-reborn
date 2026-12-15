class_name CharGear2
## Higher-detail procedural weapons and shields for the v2 humanoid models.

static func _add(p: Node3D, m: MeshInstance3D) -> MeshInstance3D:
	p.add_child(m)
	return m


static func _s(p: Node3D, pts: Array, radii: Array, mat: Material, segs: int = 8, caps: bool = true, flat: Vector2 = Vector2.ONE) -> MeshInstance3D:
	return _add(p, MeshKit.sweep(pts, radii, mat, segs, caps, flat))


static func _sp(p: Node3D, r: float, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _add(p, MeshKit.sphere(r, mat, pos, rot, scl))


static func _cyl(p: Node3D, rt: float, rb: float, h: float, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	return _add(p, MeshKit.cylinder(rt, rb, h, mat, pos, rot, segs))


static func _torus(p: Node3D, ri: float, ro: float, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return _add(p, MeshKit.torus(ri, ro, mat, pos, rot, scl))


static func _box(p: Node3D, sz: Vector3, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _add(p, MeshKit.box(sz, mat, pos, rot))


static func _wrap_grip(hand: Node3D, leather: Material, y0: float, y1: float, r: float = 0.027) -> void:
	_cyl(hand, r, r * 1.06, absf(y1 - y0), leather, Vector3(0, (y0 + y1) * 0.5, 0))
	var n: int = int(absf(y1 - y0) / 0.045)
	for i in n:
		_torus(hand, r * 0.94, r * 1.1, leather, Vector3(0, minf(y0, y1) + (i + 0.5) * absf(y1 - y0) / maxf(1.0, float(n)), 0))


static func build_weapon(_model: ActorModel, spec: Dictionary, hand_r: Node3D, hand_l: Node3D, mats: Dictionary) -> void:
	var w: String = str(spec.get("weapon", "none"))
	if w == "none":
		return
	var steel: Material = mats.get("steel", mats.get("metal"))
	var dark: Material = mats.get("darksteel", steel)
	var gold: Material = mats.get("trim", mats.get("gold", steel))
	var wood: Material = mats.get("wood", mats.get("leather"))
	var leather: Material = mats.get("leather", wood)
	var glow: Material = mats.get("glow", gold)
	var gem: Material = mats.get("gem", glow)
	var hand: Node3D = hand_r
	if w == "bow" or w == "crossbow":
		hand = hand_l
	match w:
		"sword", "greatsword", "dagger":
			var is_gs: bool = w == "greatsword"
			var is_dg: bool = w == "dagger"
			var L: float = 0.92 if not is_gs else 1.26
			if is_dg:
				L = 0.36
			var W: float = 0.05 if not is_gs else 0.064
			if is_dg:
				W = 0.036
			_wrap_grip(hand, leather, -0.075, 0.11, 0.024 if not is_gs else 0.03)
			_sp(hand, 0.036, gold, Vector3(0, 0.125, 0), Vector3(1.0, 0.9, 1.0))
			_sp(hand, 0.02, gem, Vector3(0, 0.13, 0.026))
			var gw: float = 0.105 if not is_gs else 0.135
			_s(hand, [Vector3(-gw, -0.085, 0.0), Vector3(-gw * 0.5, -0.088, 0.0), Vector3(0, -0.095, 0.012), Vector3(gw * 0.5, -0.088, 0.0), Vector3(gw, -0.085, 0.0)],
				[0.014, 0.018, 0.024, 0.018, 0.014], gold, 8, true, Vector2(1.0, 1.45))
			_sp(hand, 0.024, gold, Vector3(-gw, -0.085, 0))
			_sp(hand, 0.024, gold, Vector3(gw, -0.085, 0))
			# blade: tapered, diamond-ish cross-section (thin in Z, wide in X)
			var y0: float = -0.1
			var pts: Array = []
			var rad: Array = []
			var segs_n: int = 7
			for i in segs_n:
				var t: float = float(i) / float(segs_n - 1)
				var y: float = y0 - L * t
				# slight leaf widening near the base then taper to a point
				var wf: float = 1.0
				if t < 0.12:
					wf = lerpf(0.86, 1.0, t / 0.12)
				elif t > 0.82:
					wf = lerpf(1.0, 0.08, (t - 0.82) / 0.18)
				else:
					wf = 1.0 - (t - 0.12) * 0.12
				pts.append(Vector3(0.0, y, 0.0))
				rad.append(W * wf)
			_s(hand, pts, rad, steel, 8, true, Vector2(0.2, 1.0))
			# fuller groove on both faces
			_box(hand, Vector3(0.012, L * 0.62, 0.0025), dark, Vector3(0, y0 - L * 0.44, W * 0.19 * 0.0 + 0.0105))
			_box(hand, Vector3(0.012, L * 0.62, 0.0025), dark, Vector3(0, y0 - L * 0.44, -0.0105))
			# ricasso collar
			_cyl(hand, 0.03, 0.034, 0.05, gold, Vector3(0, -0.1, 0))
		"axe", "axe2h":
			var L2: float = 0.78 if w == "axe" else 1.2
			_s(hand, [Vector3(0, 0.12, 0), Vector3(0.0, 0.06, 0.005), Vector3(0.0, -L2 * 0.4, 0.012), Vector3(0.0, -L2 * 0.8, 0.0), Vector3(0.0, -L2, 0.0)],
				[0.022, 0.026, 0.028, 0.03, 0.026], wood, 8)
			_wrap_grip(hand, leather, -0.1, 0.1, 0.03)
			var hy: float = -L2 * 0.72
			_cyl(hand, 0.052, 0.055, 0.1, dark, Vector3(0, hy, 0), Vector3.ZERO, 10)
			_torus(hand, 0.03, 0.052, gold, Vector3(0, hy + 0.055, 0))
			_torus(hand, 0.03, 0.052, gold, Vector3(0, hy - 0.055, 0))
			var bs: float = 1.0 if w == "axe" else 1.28
			# crescent blade sweeping from the socket outwards
			_s(hand, [Vector3(0, hy + 0.045 * bs, 0.03), Vector3(0, hy + 0.1 * bs, 0.14 * bs), Vector3(0, hy + 0.02 * bs, 0.25 * bs), Vector3(0, hy - 0.1 * bs, 0.3 * bs), Vector3(0, hy - 0.2 * bs, 0.25 * bs), Vector3(0, hy - 0.26 * bs, 0.12 * bs), Vector3(0, hy - 0.2 * bs, 0.02)],
				[0.03, 0.06 * bs, 0.08 * bs, 0.082 * bs, 0.074 * bs, 0.05 * bs, 0.022], steel, 8, true, Vector2(0.18, 1.0))
			# back spike
			_s(hand, [Vector3(0, hy, -0.02), Vector3(0, hy + 0.02, -0.1 * bs), Vector3(0, hy + 0.08 * bs, -0.17 * bs)], [0.035, 0.024, 0.004], dark, 6)
		"mace", "club", "hammer":
			var L3: float = 0.7 if w != "club" else 0.72
			_s(hand, [Vector3(0, 0.12, 0), Vector3(0, 0.02, 0), Vector3(0, -L3 * 0.5, 0), Vector3(0, -L3, 0)], [0.022, 0.026, 0.028, 0.026], wood, 8)
			_wrap_grip(hand, leather, -0.09, 0.1, 0.03)
			_sp(hand, 0.034, gold, Vector3(0, 0.13, 0))
			var hy2: float = -L3 * 0.9
			if w == "mace":
				_sp(hand, 0.082, steel, Vector3(0, hy2, 0), Vector3(1, 1.05, 1))
				_torus(hand, 0.03, 0.05, dark, Vector3(0, hy2 + 0.085, 0))
				for k in 6:
					var a: float = float(k) * TAU / 6.0
					_s(hand, [Vector3(cos(a) * 0.06, hy2, sin(a) * 0.06), Vector3(cos(a) * 0.125, hy2, sin(a) * 0.125), Vector3(cos(a) * 0.15, hy2, sin(a) * 0.15)], [0.03, 0.036, 0.008], steel, 6, true, Vector2(1.0, 0.55))
				_cyl(hand, 0.001, 0.03, 0.1, steel, Vector3(0, hy2 + 0.13, 0), Vector3.ZERO, 8)
			elif w == "club":
				_s(hand, [Vector3(0, -L3 * 0.7, 0), Vector3(0, -L3 * 0.85, 0), Vector3(0, -L3 - 0.1, 0), Vector3(0, -L3 - 0.2, 0)], [0.032, 0.055, 0.075, 0.06], wood, 9)
				_sp(hand, 0.028, wood, Vector3(0.05, -L3 * 0.86, 0.02))
				_sp(hand, 0.025, wood, Vector3(-0.04, -L3 * 0.96, -0.03))
				_torus(hand, 0.05, 0.075, dark, Vector3(0, -L3 - 0.04, 0))
			else:
				var _hw: float = 0.17
				_box(hand, Vector3(0.15, 0.17, 0.36), steel, Vector3(0, hy2, 0))
				_box(hand, Vector3(0.17, 0.06, 0.08), dark, Vector3(0, hy2, 0.17))
				_box(hand, Vector3(0.17, 0.06, 0.08), dark, Vector3(0, hy2, -0.17))
				_box(hand, Vector3(0.06, 0.2, 0.08), gold, Vector3(0, hy2, 0.0))
				_s(hand, [Vector3(0, hy2 + 0.085, 0), Vector3(0, hy2 + 0.2, 0)], [0.04, 0.003], dark, 6)
		"spear", "javelin":
			var L4: float = 1.95 if w == "spear" else 1.18
			var top: float = L4 - 0.62
			_s(hand, [Vector3(0.0, top, 0.0), Vector3(0.006, top * 0.5, 0.004), Vector3(0.0, 0.1, 0.0), Vector3(-0.004, -0.4, 0.0), Vector3(0.0, -0.62, 0.0)],
				[0.02, 0.022, 0.024, 0.022, 0.02], wood, 8)
			_wrap_grip(hand, leather, -0.12, 0.12, 0.026)
			# leaf blade
			_s(hand, [Vector3(0, top - 0.03, 0), Vector3(0, top + 0.02, 0), Vector3(0, top + 0.13, 0), Vector3(0, top + 0.25, 0), Vector3(0, top + 0.37, 0)],
				[0.02, 0.032, 0.05, 0.035, 0.003], steel, 8, true, Vector2(0.22, 1.0))
			_cyl(hand, 0.03, 0.026, 0.07, gold, Vector3(0, top - 0.05, 0), Vector3.ZERO, 10)
			_sp(hand, 0.03, gold, Vector3(0, top + 0.015, 0), Vector3(1, 1.1, 0.8))
			# tassel
			_s(hand, [Vector3(0, top - 0.07, 0.02), Vector3(0.03, top - 0.16, 0.04), Vector3(0.045, top - 0.3, 0.05)], [0.014, 0.012, 0.006], mats.get("cloth", leather), 6)
			# butt cap
			_cyl(hand, 0.024, 0.004, 0.1, dark, Vector3(0, -0.66, 0), Vector3.ZERO, 8)
		"staff":
			_s(hand, [Vector3(0.015, 1.32, 0.0), Vector3(0.0, 1.1, 0.012), Vector3(-0.014, 0.75, 0.0), Vector3(0.008, 0.35, -0.006), Vector3(0.0, 0.0, 0.0), Vector3(0.006, -0.35, 0.0), Vector3(-0.004, -0.68, 0.0)],
				[0.022, 0.026, 0.03, 0.032, 0.031, 0.028, 0.024], wood, 9)
			for yb in [-0.6, -0.2, 0.25, 0.62, 0.98]:
				_torus(hand, 0.024, 0.038, gold if yb > 0.9 else dark, Vector3(0, yb, 0.0))
			# claws cradling the orb
			for k in 4:
				var a: float = float(k) * TAU / 4.0 + 0.4
				var dx: float = cos(a); var dz: float = sin(a)
				_s(hand, [Vector3(dx * 0.03, 1.3, dz * 0.03), Vector3(dx * 0.1, 1.37, dz * 0.1), Vector3(dx * 0.115, 1.48, dz * 0.115), Vector3(dx * 0.07, 1.56, dz * 0.07)],
					[0.024, 0.022, 0.018, 0.006], gold, 6)
			_sp(hand, 0.088, glow, Vector3(0, 1.44, 0))
			_sp(hand, 0.06, gem, Vector3(0, 1.44, 0), Vector3(1, 1, 1))
			_cyl(hand, 0.015, 0.04, 0.04, gold, Vector3(0, 1.29, 0))
			_cyl(hand, 0.001, 0.028, 0.12, dark, Vector3(0, -0.74, 0), Vector3(180, 0, 0), 8)
		"wand":
			_s(hand, [Vector3(0, 0.36, 0), Vector3(0.01, 0.18, 0.006), Vector3(-0.006, 0.0, 0.0), Vector3(0.0, -0.14, 0.0)], [0.024, 0.022, 0.026, 0.02], wood, 8)
			# spiral gold wrap
			for k in 5:
				var yy: float = 0.22 - float(k) * 0.06
				_torus(hand, 0.02, 0.032, gold, Vector3(0, yy, 0.006))
			_sp(hand, 0.05, glow, Vector3(0, 0.42, 0))
			_sp(hand, 0.03, gem, Vector3(0, 0.42, 0))
			for s in [-1, 1]:
				_s(hand, [Vector3(0, 0.32, 0), Vector3(s * 0.05, 0.36, 0), Vector3(s * 0.06, 0.43, 0), Vector3(s * 0.03, 0.48, 0)], [0.016, 0.014, 0.012, 0.004], gold, 6)
		"bow":
			var pts2: Array = [Vector3(0, 0.64, -0.14), Vector3(0, 0.46, -0.05), Vector3(0, 0.26, 0.04), Vector3(0, 0.0, 0.075), Vector3(0, -0.26, 0.04), Vector3(0, -0.46, -0.05), Vector3(0, -0.64, -0.14)]
			var rr: Array = [0.01, 0.016, 0.022, 0.03, 0.022, 0.016, 0.01]
			_s(hand, pts2, rr, wood, 8, true, Vector2(0.75, 1.0))
			_wrap_grip(hand, leather, -0.1, 0.1, 0.036)
			_sp(hand, 0.02, gold, Vector3(0, 0.64, -0.14))
			_sp(hand, 0.02, gold, Vector3(0, -0.64, -0.14))
			_cyl(hand, 0.004, 0.004, 1.28, mats.get("string", gold), Vector3(0, 0.0, -0.14), Vector3.ZERO, 5)
		"crossbow":
			_box(hand, Vector3(0.05, 0.72, 0.06), wood, Vector3(0, -0.08, 0.0))
			_s(hand, [Vector3(-0.3, 0.2, 0.06), Vector3(-0.12, 0.24, 0.06), Vector3(0, 0.25, 0.06), Vector3(0.12, 0.24, 0.06), Vector3(0.3, 0.2, 0.06)], [0.012, 0.02, 0.026, 0.02, 0.012], dark, 7, true, Vector2(0.8, 1.0))
			_cyl(hand, 0.004, 0.004, 0.6, mats.get("string", gold), Vector3(0, 0.0, 0.16), Vector3(0, 0, 90), 5)
			_box(hand, Vector3(0.06, 0.5, 0.03), dark, Vector3(0, -0.08, 0.045))
		_:
			pass


static func build_offhand(_model: ActorModel, spec: Dictionary, fore_l: Node3D, _hand_l: Node3D, mats: Dictionary, rig: Dictionary = {}) -> void:
	var off: String = str(spec.get("offhand", "none"))
	if off == "none" or off == "":
		return
	var root := Node3D.new()
	root.name = "offhand"
	root.position = Vector3(-0.045, -0.2, 0.035)
	root.rotation_degrees = Vector3(90, 0, 0)
	fore_l.add_child(root)
	if not rig.is_empty():
		rig["offhand"] = root
	var steel: Material = mats.get("steel", mats.get("metal"))
	var gold: Material = mats.get("trim", steel)
	var face: Material = mats.get("shield_face", mats.get("leather", steel))
	var leather: Material = mats.get("leather", steel)
	var gem: Material = mats.get("gem", gold)
	match off:
		"shield_round":
			# lens-shaped domed face + rim + boss
			_sp(root, 0.3, face, Vector3(0, 0.0, 0), Vector3(1.0, 0.16, 1.0))
			_torus(root, 0.283, 0.325, steel, Vector3(0, 0.012, 0))
			for k in 16:
				var a: float = float(k) * TAU / 16.0
				_sp(root, 0.017, steel, Vector3(cos(a) * 0.305, 0.04, sin(a) * 0.305))
			_sp(root, 0.085, steel, Vector3(0, 0.045, 0), Vector3(1, 0.62, 1))
			_torus(root, 0.06, 0.09, gold, Vector3(0, 0.035, 0))
			# heraldic cross
			_box(root, Vector3(0.055, 0.022, 0.42), gold, Vector3(0, 0.04, 0.0))
			_box(root, Vector3(0.3, 0.022, 0.055), gold, Vector3(0, 0.04, 0.0))
			_sp(root, 0.03, gem, Vector3(0, 0.075, 0))
			# back straps
			_box(root, Vector3(0.22, 0.03, 0.035), leather, Vector3(0, -0.055, -0.12))
			_box(root, Vector3(0.22, 0.03, 0.035), leather, Vector3(0, -0.055, 0.12))
		"shield_small":
			_sp(root, 0.25, face, Vector3(0, 0.0, 0), Vector3(1.0, 0.16, 1.06))
			_torus(root, 0.235, 0.272, steel, Vector3(0, 0.012, 0), Vector3.ZERO, Vector3(1, 1, 1.06))
			_sp(root, 0.07, steel, Vector3(0, 0.045, 0), Vector3(1, 0.62, 1))
			_box(root, Vector3(0.045, 0.02, 0.34), gold, Vector3(0, 0.038, 0))
			_box(root, Vector3(0.24, 0.02, 0.045), gold, Vector3(0, 0.038, 0))
		"shield_kite":
			# kite: wide rounded top, tapered rounded bottom
			_sp(root, 0.235, face, Vector3(0, -0.02, -0.13), Vector3(1.0, 0.16, 1.02))
			_sp(root, 0.19, face, Vector3(0, -0.03, 0.16), Vector3(0.82, 0.16, 1.75))
			_sp(root, 0.11, face, Vector3(0, -0.04, 0.44), Vector3(0.75, 0.16, 1.6))
			# rim: follow the silhouette with a swept loop
			_s(root, [Vector3(0, 0.0, -0.375), Vector3(0.15, 0.0, -0.345), Vector3(0.235, 0.0, -0.24), Vector3(0.25, 0.0, -0.05), Vector3(0.225, 0.0, 0.16), Vector3(0.15, 0.0, 0.34), Vector3(0.065, 0.0, 0.5), Vector3(0.0, 0.0, 0.585), Vector3(-0.065, 0.0, 0.5), Vector3(-0.15, 0.0, 0.34), Vector3(-0.225, 0.0, 0.16), Vector3(-0.25, 0.0, -0.05), Vector3(-0.235, 0.0, -0.24), Vector3(-0.15, 0.0, -0.345), Vector3(0.0, 0.0, -0.375)],
				[0.018, 0.02, 0.022, 0.022, 0.022, 0.022, 0.02, 0.02, 0.02, 0.022, 0.022, 0.022, 0.022, 0.02, 0.018], steel, 7)
			_box(root, Vector3(0.055, 0.022, 0.78), gold, Vector3(0, 0.032, 0.1))
			_box(root, Vector3(0.4, 0.022, 0.055), gold, Vector3(0, 0.032, -0.12))
			_sp(root, 0.06, steel, Vector3(0, 0.07, -0.12), Vector3(1, 0.6, 1))
			_sp(root, 0.028, gem, Vector3(0, 0.1, -0.12))
			_box(root, Vector3(0.2, 0.03, 0.035), leather, Vector3(0, -0.06, -0.2))
			_box(root, Vector3(0.2, 0.03, 0.035), leather, Vector3(0, -0.06, 0.05))
		_:
			pass
