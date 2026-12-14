class_name PropFactory
## Builds 3D props from recipes (procedural meshes + PBR materials).

static func _wood() -> StandardMaterial3D:
	return MatLib.pbr("wood", 0.55, Color(0.92, 0.86, 0.8), 0.86)

static func _bark() -> StandardMaterial3D:
	return MatLib.pbr("bark", 0.75, Color(0.9, 0.86, 0.8), 0.95, 0.0, 1.4)

static func _rock_mat(tint: Color = Color(0.82, 0.82, 0.84)) -> StandardMaterial3D:
	return MatLib.pbr("rock", 0.42, tint, 0.92, 0.0, 1.5)

static func _stone(tint: Color = Color(0.85, 0.86, 0.9)) -> StandardMaterial3D:
	return MatLib.pbr("stone_floor", 0.42, tint, 0.9, 0.0, 1.3)

static func _brick(style: String, tint: Color = Color(1, 1, 1)) -> StandardMaterial3D:
	return MatLib.pbr("brick_" + style, 0.5, tint, 0.92, 0.0, 1.5)

static func _iron() -> StandardMaterial3D:
	return MatLib.detail("metal", Color(0.3, 0.32, 0.36), 0.5, 0.7, 2.0)

static func _gold() -> StandardMaterial3D:
	return MatLib.detail("gold", Color(0.86, 0.68, 0.3), 0.35, 0.85, 2.0)

static func _double(mat: Material) -> Material:
	var m: StandardMaterial3D = mat.duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func make(prop_name: String, seed_val: int = 0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(prop_name) * 31 + seed_val * 7919 + 17
	if prop_name.begins_with("tree_snowpine"):
		return _pine(rng, true)
	if prop_name.begins_with("tree_pine"):
		return _pine(rng, false)
	if prop_name.begins_with("tree_snowdead"):
		return _dead_tree(rng, true)
	if prop_name.begins_with("tree_dead"):
		return _dead_tree(rng, false)
	if prop_name.begins_with("tree_oak"):
		return _oak(rng, prop_name.contains("gold") or rng.randf() < 0.14)
	if prop_name == "tree_palm":
		return _palm(rng)
	if prop_name == "tree_swamp":
		return _swamp_tree(rng)
	if prop_name.begins_with("boulder"):
		var s := Vector3(rng.randf_range(2.5, 3.3), rng.randf_range(1.9, 2.5), rng.randf_range(2.3, 3.1))
		return _rock_node(rng, s, Color(0.82, 0.82, 0.84))
	if prop_name == "rock_snow":
		return _rock_node(rng, Vector3(1.6, 1.3, 1.5), Color(0.85, 0.9, 1.0))
	if prop_name == "rock_ice":
		return _rock_node(rng, Vector3(1.5, 1.5, 1.4), Color(0.65, 0.82, 0.98))
	if prop_name.begins_with("stalagmite"):
		var h := rng.randf_range(1.6, 2.8)
		var root := Node3D.new()
		root.add_child(MeshKit.cylinder(0.06, rng.randf_range(0.35, 0.5), h, _rock_mat(Color(0.8, 0.76, 0.7)), Vector3(0, h * 0.5, 0), Vector3(rng.randf_range(-6, 6), rng.randf_range(0, 360), rng.randf_range(-6, 6)), 9))
		root.add_child(MeshKit.rock(seed_val + 3, Vector3(h * 0.5, h * 0.22, h * 0.5), _rock_mat(Color(0.78, 0.74, 0.68)), Vector3(0.1, 0.12, 0.05)))
		return root
	if prop_name.begins_with("rock"):
		var sz := Vector3(rng.randf_range(1.1, 1.9), rng.randf_range(0.8, 1.4), rng.randf_range(1.0, 1.7))
		return _rock_node(rng, sz, Color(0.82, 0.82, 0.84))
	if prop_name.begins_with("bush_flower"):
		return _bush(rng, true)
	if prop_name.begins_with("bush"):
		return _bush(rng, false)
	if prop_name.begins_with("mushroom"):
		return _mushrooms(rng)
	if prop_name.begins_with("bones"):
		return _bones(rng)
	if prop_name == "skull1":
		return _skull(rng)
	if prop_name.begins_with("tombstone"):
		return _tombstone(rng)
	if prop_name == "sarcophagus":
		return _sarcophagus()
	if prop_name.begins_with("rubble"):
		return _rubble(rng)
	if prop_name == "pillar1":
		return _pillar(rng, false)
	if prop_name == "pillar2":
		return _pillar(rng, true)
	if prop_name.begins_with("crate"):
		return _crate(rng)
	if prop_name.begins_with("barrel"):
		return _barrel(rng)
	if prop_name == "chest1":
		return _chest(false)
	if prop_name == "stash":
		return _chest(true)
	if prop_name.begins_with("tent"):
		return _tent(rng, prop_name)
	if prop_name.begins_with("wagon"):
		return _wagon(rng)
	if prop_name == "cart1":
		return _cart(rng)
	if prop_name == "campfire":
		return _campfire(rng)
	if prop_name == "torch" or prop_name == "walltorch":
		return _torch(rng)
	if prop_name == "banner":
		return _banner(rng)
	if prop_name == "well":
		return _well()
	if prop_name == "signpost":
		return _signpost()
	if prop_name == "cairn":
		return _cairn(rng)
	if prop_name.begins_with("portal_"):
		return _portal(prop_name.replace("portal_", ""))
	if prop_name == "waypoint":
		return _waypoint()
	if prop_name.begins_with("shrine"):
		return _shrine(prop_name)
	if prop_name == "cave_entrance":
		return _cave_entrance(rng)
	if prop_name == "stairs_down":
		return _stairs(false)
	if prop_name == "stairs_up":
		return _stairs(true)
	if prop_name == "web":
		return Node3D.new()
	# fallback: small rock
	return _rock_node(rng, Vector3(0.8, 0.6, 0.8), Color(0.8, 0.8, 0.82))


static func _rock_node(rng: RandomNumberGenerator, size: Vector3, tint: Color) -> Node3D:
	var root := Node3D.new()
	var mat := _rock_mat(tint)
	var mi := MeshKit.rock(rng.randi(), size, mat, Vector3(0, size.y * 0.3, 0), rng.randf_range(0, 360), 0.26)
	root.add_child(mi)
	return root


static func _cards(parent: Node3D, tex: String, count: int, center: Vector3, radius: float, v_spread: float, size_min: float, size_max: float, rng: RandomNumberGenerator, tint: Color = Color.WHITE, tilt: float = 30.0, yaw_step: float = 0.0) -> void:
	var mat := MatLib.card(tex, tint)
	for k in count:
		var a := (float(k) / float(count)) * TAU + rng.randf_range(-0.4, 0.4) + yaw_step
		var r := radius * rng.randf_range(0.25, 1.0)
		var p := center + Vector3(cos(a) * r, rng.randf_range(-v_spread, v_spread), sin(a) * r)
		var sz := rng.randf_range(size_min, size_max)
		var q := MeshKit.quad(sz, sz, mat, p, Vector3(rng.randf_range(-tilt, tilt), -rad_to_deg(a) + rng.randf_range(-40, 40), rng.randf_range(-tilt * 0.5, tilt * 0.5)))
		parent.add_child(q)


static func _oak(rng: RandomNumberGenerator, autumn: bool) -> Node3D:
	var root := Node3D.new()
	var s := rng.randf_range(0.95, 1.3)
	root.scale = Vector3(s, s, s)
	var bark := _bark()
	root.add_child(MeshKit.loft([
		{"y": 0.0, "rx": 0.42, "rz": 0.42}, {"y": 0.5, "rx": 0.3, "rz": 0.3}, {"y": 1.8, "rx": 0.24, "rz": 0.24},
		{"y": 3.0, "rx": 0.22, "rz": 0.22}, {"y": 3.6, "rx": 0.14, "rz": 0.14}], bark, Vector3.ZERO, Vector3.ZERO, 12, true, true, 3.0, 0.4))
	# root flares
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		root.add_child(MeshKit.limb(Vector3(cos(a) * 0.2, 0.5, sin(a) * 0.2), Vector3(cos(a) * 0.75, -0.05, sin(a) * 0.75), 0.13, 0.22, bark, 7))
	# limbs
	for k in 3:
		var a := k * TAU / 3.0 + rng.randf() * 1.5
		var to := Vector3(cos(a) * rng.randf_range(0.9, 1.4), rng.randf_range(4.1, 4.9), sin(a) * rng.randf_range(0.9, 1.4))
		root.add_child(MeshKit.limb(Vector3(0, 3.0, 0), to, 0.13, 0.06, bark, 7))
	root.add_child(MeshKit.limb(Vector3(0.1, 3.3, 0), Vector3(0.5, 4.6, -0.3), 0.1, 0.05, bark, 7))
	var tex := "card_oak_gold.png" if autumn else "card_oak.png"
	var tint := Color(1, 1, 1) if not autumn else Color(1.05, 0.95, 0.85)
	_cards(root, tex, 7, Vector3(0, 4.7, 0), 0.75, 0.55, 2.0, 2.7, rng, Color(0.62, 0.68, 0.62) * tint, 24.0)
	_cards(root, tex, 9, Vector3(0, 4.9, 0), 1.35, 0.6, 2.3, 3.2, rng, tint, 32.0)
	_cards(root, tex, 4, Vector3(0, 5.6, 0), 0.6, 0.3, 2.0, 2.5, rng, tint, 18.0)
	return root


static func _pine(rng: RandomNumberGenerator, snow: bool) -> Node3D:
	var root := Node3D.new()
	var s := rng.randf_range(0.95, 1.35)
	root.scale = Vector3(s, s, s)
	var bark := _bark()
	root.add_child(MeshKit.cylinder(0.12, 0.32, 4.2, bark, Vector3(0, 2.1, 0), Vector3.ZERO, 10))
	var green := MatLib.solid(Color(0.045, 0.085, 0.062), 0.95)
	var green2 := MatLib.solid(Color(0.06, 0.11, 0.075), 0.95)
	var snow_m := MatLib.solid(Color(0.8, 0.86, 0.95), 0.8)
	var card_tex := "card_pine.png"
	var layers := 7
	for i in layers:
		var t := float(i) / float(layers - 1)
		var y := 1.9 + t * 4.6
		var r := lerpf(2.05, 0.55, t) * rng.randf_range(0.92, 1.08)
		var hh := lerpf(1.7, 1.0, t)
		root.add_child(MeshKit.cylinder(0.02, r, hh, green if i % 2 == 0 else green2, Vector3(0, y, 0), Vector3(0, rng.randf_range(0, 360), 0), 11))
		if snow:
			root.add_child(MeshKit.cylinder(0.02, r * 0.78, hh * 0.72, snow_m, Vector3(0, y + hh * 0.13, 0), Vector3(0, rng.randf_range(0, 360), 0), 11))
		_cards(root, card_tex, 3, Vector3(0, y + 0.25, 0), r * 0.55, 0.15, r * 1.25, r * 1.65, rng, Color(1, 1, 1) if not snow else Color(0.85, 0.92, 1.0), 35.0)
	root.add_child(MeshKit.cylinder(0.02, 0.4, 1.1, green, Vector3(0, 6.8, 0), Vector3.ZERO, 9))
	return root


static func _dead_tree(rng: RandomNumberGenerator, snow: bool) -> Node3D:
	var root := Node3D.new()
	var s := rng.randf_range(0.95, 1.35)
	root.scale = Vector3(s, s, s)
	var bark := _bark()
	var tint := Color(0.8, 0.76, 0.72)
	var mat := MatLib.pbr("bark", 0.8, tint, 0.95, 0.0, 1.4)
	root.add_child(MeshKit.loft([
		{"y": 0.0, "rx": 0.36, "rz": 0.36}, {"y": 0.6, "rx": 0.24, "rz": 0.24}, {"y": 2.2, "rx": 0.17, "rz": 0.17}, {"y": 3.1, "rx": 0.12, "rz": 0.12}], mat, Vector3.ZERO, Vector3.ZERO, 10, true, true, 2.0, 0.4))
	var stack: Array = [[Vector3(0, 2.9, 0), 0.9, 0.11, 0]]
	var rng2 := RandomNumberGenerator.new(); rng2.seed = rng.seed + 99
	while not stack.is_empty():
		var cur: Array = stack.pop_back()
		var base: Vector3 = cur[0]
		var length: float = float(cur[1]) * 1.35
		var rad: float = cur[2]
		var depth: int = cur[3]
		var ang := rng2.randf_range(0, TAU)
		var tip := base + Vector3(cos(ang) * length * 0.6, length * 0.82, sin(ang) * length * 0.6)
		root.add_child(MeshKit.limb(base, tip, rad * 0.55, rad, mat, 6))
		if snow and depth == 1:
			root.add_child(MeshKit.sphere(rad * 1.3, MatLib.solid(Color(0.82, 0.88, 0.98), 0.85), tip + Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1.4, 0.5, 1.4)))
		if depth < 2:
			for k in 2:
				stack.append([tip, length * rng2.randf_range(0.55, 0.72), rad * 0.55, depth + 1])
	for k in 3:
		stack.append([Vector3(0, rng2.randf_range(1.6, 2.7), 0), rng2.randf_range(0.6, 0.9), 0.065, 1])
	while not stack.is_empty():
		var cur2: Array = stack.pop_back()
		var base2: Vector3 = cur2[0]
		var length2: float = float(cur2[1]) * 1.6
		var ang2 := rng2.randf_range(0, TAU)
		var tip2 := base2 + Vector3(cos(ang2) * length2 * 0.75, length2 * 0.55, sin(ang2) * length2 * 0.75)
		root.add_child(MeshKit.limb(base2, tip2, 0.025, float(cur2[2]), mat, 5))
		if int(cur2[3]) > 0:
			stack.append([tip2, length2 * 0.6, 0.03, 0])
	return root


static func _palm(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var s := rng.randf_range(0.95, 1.25)
	root.scale = Vector3(s, s, s)
	var bark := MatLib.pbr("bark", 1.2, Color(0.95, 0.85, 0.7), 0.95)
	var p := Vector3.ZERO
	var lean := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
	for k in 8:
		var t := float(k) / 8.0
		var p2 := Vector3(lean.x * t * t * 2.0, (t + 1.0 / 8.0) * 5.0, lean.z * t * t * 2.0)
		root.add_child(MeshKit.limb(p, p2, 0.16 - t * 0.04, 0.22 - t * 0.06, bark, 8))
		p = p2
	var top := p
	var fm := MatLib.card("card_fern.png", Color(0.7, 0.95, 0.55))
	for k in 9:
		var a := k * TAU / 9.0 + rng.randf_range(-0.2, 0.2)
		var q := MeshKit.quad(2.6, 2.6, fm, top + Vector3(cos(a) * 1.1, -0.55, sin(a) * 1.1), Vector3(55.0 + rng.randf_range(-10, 10), -rad_to_deg(a) + 90.0, rng.randf_range(-15, 15)))
		root.add_child(q)
	return root


static func _swamp_tree(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var s := rng.randf_range(1.0, 1.3)
	root.scale = Vector3(s, s, s)
	var bark := MatLib.pbr("bark", 0.8, Color(0.72, 0.76, 0.66), 0.95)
	root.add_child(MeshKit.loft([
		{"y": 0.0, "rx": 0.62, "rz": 0.55}, {"y": 0.5, "rx": 0.36, "rz": 0.38}, {"y": 1.8, "rx": 0.25, "rz": 0.25},
		{"y": 3.0, "rx": 0.22, "rz": 0.22}, {"y": 3.5, "rx": 0.13, "rz": 0.13}], bark, Vector3.ZERO, Vector3.ZERO, 12, true, true, 3.0, 0.4))
	for k in 4:
		var a := k * TAU / 4.0 + rng.randf()
		root.add_child(MeshKit.limb(Vector3(cos(a) * 0.2, 0.8, sin(a) * 0.2), Vector3(cos(a) * 0.95, -0.05, sin(a) * 0.95), 0.1, 0.28, bark, 7))
	for k in 4:
		var a2 := k * TAU / 4.0 + rng.randf()
		root.add_child(MeshKit.limb(Vector3(0, 2.9, 0), Vector3(cos(a2) * 1.4, 4.3, sin(a2) * 1.4), 0.11, 0.05, bark, 7))
	_cards(root, "card_oak.png", 6, Vector3(0, 4.6, 0), 0.9, 0.5, 2.0, 2.6, rng, Color(0.62, 0.74, 0.62), 30.0)
	_cards(root, "card_oak.png", 6, Vector3(0, 4.7, 0), 1.5, 0.4, 2.0, 2.6, rng, Color(0.72, 0.82, 0.68), 32.0)
	# hanging moss
	var moss := MatLib.solid(Color(0.14, 0.2, 0.12), 0.95)
	for k in 8:
		var a3 := rng.randf_range(0, TAU); var r := rng.randf_range(0.6, 1.6)
		root.add_child(MeshKit.cylinder(0.015, 0.02, rng.randf_range(1.0, 2.0), moss, Vector3(cos(a3) * r, 3.6, sin(a3) * r), Vector3.ZERO, 5))
	return root


static func _bush(rng: RandomNumberGenerator, flowers: bool) -> Node3D:
	var root := Node3D.new()
	var tint := Color(0.78, 0.95, 0.68) if not flowers else Color(0.85, 0.95, 0.72)
	_cards(root, "card_oak.png", 5, Vector3(0, 0.62, 0), 0.35, 0.15, 1.25, 1.7, rng, tint, 20.0)
	if flowers:
		var cols := [Color(0.95, 0.85, 0.4), Color(0.85, 0.4, 0.45), Color(0.65, 0.65, 0.95), Color(0.95, 0.92, 0.85)]
		for k in 5:
			var a := rng.randf_range(0, TAU); var r := rng.randf_range(0.1, 0.55)
			root.add_child(MeshKit.sphere(0.06, MatLib.solid(cols[k % cols.size()], 0.8, 0.0, 0.25), Vector3(cos(a) * r, rng.randf_range(0.5, 1.05), sin(a) * r)))
	return root


static func _mushrooms(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	for k in 3:
		var x := rng.randf_range(-0.25, 0.25); var z := rng.randf_range(-0.25, 0.25)
		var h := rng.randf_range(0.18, 0.36)
		root.add_child(MeshKit.cylinder(0.035, 0.05, h, MatLib.detail("bone", Color(0.85, 0.8, 0.7), 0.9, 0.0, 1.0), Vector3(x, h * 0.5, z), Vector3.ZERO, 7))
		var cap_col := Color(0.6, 0.14, 0.08) if k != 1 else Color(0.35, 0.25, 0.55)
		root.add_child(MeshKit.sphere(0.14, MatLib.solid(cap_col, 0.5, 0.0, 0.15), Vector3(x, h + 0.02, z), Vector3.ZERO, Vector3(1.0, 0.6, 1.0)))
	return root


static func _bones(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var bm := MatLib.detail("bone", Color(0.86, 0.82, 0.72), 0.8, 0.0, 1.5)
	for k in 5:
		var a := rng.randf_range(0, TAU)
		var p := Vector3(rng.randf_range(-0.35, 0.35), 0.06 + k * 0.02, rng.randf_range(-0.35, 0.35))
		var d := Vector3(cos(a), rng.randf_range(-0.05, 0.12), sin(a)) * rng.randf_range(0.35, 0.55)
		root.add_child(MeshKit.limb(p - d, p + d, 0.035, 0.035, bm, 6))
		root.add_child(MeshKit.sphere(0.06, bm, p - d))
		root.add_child(MeshKit.sphere(0.06, bm, p + d))
	root.add_child(MeshKit.sphere(0.14, bm, Vector3(0.1, 0.14, 0.05), Vector3(0, 30, 0), Vector3(0.85, 1.0, 1.05)))
	return root


static func _skull(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var bm := MatLib.detail("bone", Color(0.86, 0.82, 0.72), 0.8, 0.0, 1.5)
	root.add_child(MeshKit.sphere(0.17, bm, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(0.95, 1.0, 1.05)))
	root.add_child(MeshKit.box(Vector3(0.15, 0.1, 0.14), bm, Vector3(0, 0.05, 0.06)))
	var dark := MatLib.solid(Color(0.02, 0.015, 0.015), 1.0)
	root.add_child(MeshKit.sphere(0.045, dark, Vector3(-0.06, 0.17, 0.14)))
	root.add_child(MeshKit.sphere(0.045, dark, Vector3(0.06, 0.17, 0.14)))
	return root


static func _tombstone(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var sm := MatLib.pbr("rock", 0.8, Color(0.78, 0.8, 0.86), 0.9, 0.0, 1.2)
	var tilt := Vector3(rng.randf_range(-6, 6), rng.randf_range(0, 360), rng.randf_range(-8, 8))
	var pv := Node3D.new()
	pv.rotation_degrees = tilt
	root.add_child(pv)
	pv.add_child(MeshKit.box(Vector3(0.95, 1.25, 0.22), sm, Vector3(0, 0.65, 0)))
	pv.add_child(MeshKit.cylinder(0.475, 0.475, 0.22, sm, Vector3(0, 1.27, 0), Vector3(90, 0, 0), 16))
	pv.add_child(MeshKit.box(Vector3(0.5, 0.08, 0.24), MatLib.solid(Color(0.25, 0.25, 0.28), 0.9), Vector3(0, 0.95, 0.01)))
	pv.add_child(MeshKit.box(Vector3(0.08, 0.5, 0.24), MatLib.solid(Color(0.25, 0.25, 0.28), 0.9), Vector3(0, 0.95, 0.01)))
	root.add_child(MeshKit.rock(rng.randi(), Vector3(1.25, 0.22, 0.6), _rock_mat(Color(0.7, 0.7, 0.72)), Vector3(0, 0.02, 0)))
	return root


static func _sarcophagus() -> Node3D:
	var root := Node3D.new()
	var sm := _stone(Color(0.82, 0.8, 0.82))
	root.add_child(MeshKit.box(Vector3(2.3, 0.85, 1.05), sm, Vector3(0, 0.45, 0)))
	root.add_child(MeshKit.box(Vector3(2.5, 0.16, 1.22), sm, Vector3(0, 0.96, 0)))
	root.add_child(MeshKit.box(Vector3(0.5, 0.12, 1.26), _gold(), Vector3(0, 0.98, 0)))
	root.add_child(MeshKit.box(Vector3(0.9, 0.18, 0.4), _stone(Color(0.92, 0.9, 0.88)), Vector3(0, 1.12, 0)))
	root.add_child(MeshKit.sphere(0.2, _stone(Color(0.92, 0.9, 0.88)), Vector3(0.82, 1.12, 0), Vector3.ZERO, Vector3(1.0, 0.9, 0.8)))
	return root


static func _rubble(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var sm := _stone(Color(0.78, 0.79, 0.84))
	for k in 5:
		var s := rng.randf_range(0.2, 0.55)
		root.add_child(MeshKit.box(Vector3(s, s * 0.6, s * 0.8), sm, Vector3(rng.randf_range(-0.8, 0.8), s * 0.25, rng.randf_range(-0.6, 0.6)), Vector3(rng.randf_range(-30, 30), rng.randf_range(0, 360), rng.randf_range(-30, 30))))
	return root


static func _pillar(rng: RandomNumberGenerator, broken: bool) -> Node3D:
	var root := Node3D.new()
	var sm := _stone(Color(0.84, 0.85, 0.9))
	root.add_child(MeshKit.box(Vector3(1.0, 0.3, 1.0), sm, Vector3(0, 0.15, 0)))
	var h := 1.5 if broken else 3.4
	root.add_child(MeshKit.cylinder(0.33, 0.38, h, sm, Vector3(0, 0.3 + h * 0.5, 0), Vector3.ZERO, 16))
	if not broken:
		root.add_child(MeshKit.box(Vector3(0.95, 0.26, 0.95), sm, Vector3(0, 0.3 + h + 0.13, 0)))
		root.add_child(MeshKit.torus(0.34, 0.46, sm, Vector3(0, 0.3 + h + 0.28, 0)))
		var top := MeshKit.capsule(0.44, 1.9, sm, Vector3(0, 0.3 + h + 1.1, 0))
		root.add_child(top)
	else:
		root.add_child(MeshKit.cylinder(0.2, 0.33, 0.4, sm, Vector3(0.05, 0.3 + h + 0.18, 0.02), Vector3(15, 0, 25), 8))
	root.rotation_degrees = Vector3(0, rng.randf_range(0, 360), 0)
	return root


static func _crate(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var w := _wood()
	var size := rng.randf_range(0.9, 1.15)
	root.add_child(MeshKit.box(Vector3(size, size, size), w, Vector3(0, size * 0.5, 0), Vector3(0, rng.randf_range(-15, 15), 0)))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			root.add_child(MeshKit.box(Vector3(0.09, size + 0.04, 0.09), _iron(), Vector3(sx * size * 0.47, size * 0.5, sz * size * 0.47)))
	root.add_child(MeshKit.box(Vector3(size * 1.02, 0.08, size * 1.02), _wood(), Vector3(0, size * 0.98, 0)))
	return root


static func _barrel(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var w := _wood()
	var h := rng.randf_range(0.95, 1.15)
	root.add_child(MeshKit.cylinder(0.4, 0.44, h * 0.55, w, Vector3(0, h * 0.275, 0), Vector3.ZERO, 14))
	root.add_child(MeshKit.cylinder(0.44, 0.4, h * 0.45, w, Vector3(0, h * 0.775, 0), Vector3.ZERO, 14))
	root.add_child(MeshKit.cylinder(0.42, 0.42, h, w, Vector3(0, h * 0.5, 0), Vector3.ZERO, 14))
	for y in [0.2, 0.8]:
		root.add_child(MeshKit.torus(0.4, 0.445, _iron(), Vector3(0, h * y, 0)))
	root.add_child(MeshKit.cylinder(0.36, 0.36, 0.04, _wood(), Vector3(0, h + 0.0, 0), Vector3.ZERO, 14))
	return root


static func _chest(gold: bool) -> Node3D:
	var root := Node3D.new()
	var w := _wood()
	var metal := _gold() if gold else _iron()
	var s := 1.35 if gold else 1.0
	root.scale = Vector3(s, s, s)
	root.add_child(MeshKit.box(Vector3(1.1, 0.55, 0.7), w, Vector3(0, 0.3, 0)))
	root.add_child(MeshKit.cylinder(0.35, 0.35, 1.16, w, Vector3(0, 0.6, 0), Vector3(0, 0, 90), 14))
	for x in [-0.42, 0.0, 0.42]:
		root.add_child(MeshKit.box(Vector3(0.08, 0.62, 0.73), metal, Vector3(x, 0.32, 0)))
		root.add_child(MeshKit.torus(0.36, 0.385, metal, Vector3(x, 0.6, 0), Vector3(0, 0, 90), Vector3(1, 1, 1)))
	root.add_child(MeshKit.box(Vector3(0.14, 0.18, 0.06), _gold(), Vector3(0, 0.42, 0.37)))
	if gold:
		root.add_child(MeshKit.torus(0.38, 0.46, _gold(), Vector3(0, 0.03, 0)))
		FX3D.add_light(root, Color(1.0, 0.75, 0.35), 1.0, 5.0, Vector3(0, 1.0, 0), 0.15)
	return root


static func _tent(rng: RandomNumberGenerator, kind: String) -> Node3D:
	var root := Node3D.new()
	var col := Color(0.52, 0.44, 0.34)
	if kind == "tent2":
		col = Color(0.42, 0.18, 0.16)
	elif kind == "tent3":
		col = Color(0.32, 0.36, 0.42)
	var cloth := MatLib.detail("cloth", col, 0.92, 0.0, 3.0, 1.5)
	root.add_child(MeshKit.loft([
		{"y": 0.0, "rx": 2.5, "rz": 2.5}, {"y": 0.35, "rx": 2.35, "rz": 2.35}, {"y": 1.4, "rx": 1.45, "rz": 1.45},
		{"y": 2.4, "rx": 0.55, "rz": 0.55}, {"y": 2.95, "rx": 0.06, "rz": 0.06}], cloth, Vector3.ZERO, Vector3(0, 0, 0), 9, true, false, 4.0, 0.5))
	# entrance flap (dark opening) facing +Z
	var dark := MatLib.solid(Color(0.015, 0.012, 0.01), 1.0)
	root.add_child(MeshKit.quad(1.25, 1.95, dark, Vector3(0, 0.98, 1.82), Vector3(0, 0, 0)))
	root.add_child(MeshKit.box(Vector3(0.12, 2.1, 0.06), _wood(), Vector3(-0.68, 1.05, 1.86), Vector3(0, 0, 8)))
	root.add_child(MeshKit.box(Vector3(0.12, 2.1, 0.06), _wood(), Vector3(0.68, 1.05, 1.86), Vector3(0, 0, -8)))
	# trim band
	var trim_col := Color(0.75, 0.62, 0.35) if kind != "tent3" else Color(0.5, 0.6, 0.75)
	root.add_child(MeshKit.torus(2.3, 2.46, MatLib.detail("cloth", trim_col, 0.7, 0.2, 3.0), Vector3(0, 0.36, 0)))
	root.add_child(MeshKit.cylinder(0.035, 0.035, 0.8, _wood(), Vector3(0, 3.1, 0), Vector3.ZERO, 6))
	root.add_child(MeshKit.sphere(0.1, _gold(), Vector3(0, 3.55, 0)))
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		root.add_child(MeshKit.limb(Vector3(0, 2.85, 0), Vector3(cos(a) * 3.1, 0.02, sin(a) * 3.1), 0.02, 0.02, MatLib.solid(Color(0.35, 0.3, 0.22), 0.9), 5))
	root.rotation_degrees = Vector3(0, rng.randf_range(0, 360), 0)
	return root


static func _wagon(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var w := _wood()
	root.add_child(MeshKit.box(Vector3(3.2, 0.3, 1.6), w, Vector3(0, 1.15, 0)))
	root.add_child(MeshKit.box(Vector3(3.2, 0.55, 0.08), w, Vector3(0, 1.55, 0.78)))
	root.add_child(MeshKit.box(Vector3(3.2, 0.55, 0.08), w, Vector3(0, 1.55, -0.78)))
	# canopy
	root.add_child(MeshKit.cylinder(0.82, 0.82, 3.0, MatLib.detail("cloth", Color(0.62, 0.55, 0.42), 0.92, 0.0, 2.0, 1.2), Vector3(0, 1.75, 0), Vector3(0, 0, 90), 14))
	for x in [-1.1, 0.0, 1.1]:
		root.add_child(MeshKit.torus(0.83, 0.86, _wood(), Vector3(x, 1.75, 0), Vector3(0, 0, 90)))
	for x in [-1.05, 1.05]:
		for z in [-0.95, 0.95]:
			root.add_child(MeshKit.torus(0.4, 0.5, _wood(), Vector3(x, 0.52, z), Vector3(90, 0, 0)))
			root.add_child(MeshKit.torus(0.22, 0.28, _iron(), Vector3(x, 0.52, z + (0.02 if z > 0 else -0.02)), Vector3(90, 0, 0)))
	root.add_child(MeshKit.limb(Vector3(1.5, 1.05, 0.35), Vector3(3.2, 0.5, 0.5), 0.05, 0.06, w, 6))
	root.add_child(MeshKit.limb(Vector3(1.5, 1.05, -0.35), Vector3(3.2, 0.5, -0.5), 0.05, 0.06, w, 6))
	root.rotation_degrees = Vector3(0, rng.randf_range(0, 360), 0)
	return root


static func _cart(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var w := _wood()
	root.add_child(MeshKit.box(Vector3(2.2, 0.26, 1.3), w, Vector3(0, 0.85, 0)))
	root.add_child(MeshKit.box(Vector3(2.2, 0.4, 0.07), w, Vector3(0, 1.15, 0.64)))
	root.add_child(MeshKit.box(Vector3(2.2, 0.4, 0.07), w, Vector3(0, 1.15, -0.64)))
	root.add_child(MeshKit.box(Vector3(0.07, 0.4, 1.3), w, Vector3(-1.08, 1.15, 0)))
	root.add_child(MeshKit.box(Vector3(0.07, 0.4, 1.3), w, Vector3(1.08, 1.15, 0)))
	for x in [-0.7, 0.7]:
		for z in [-0.78, 0.78]:
			root.add_child(MeshKit.torus(0.32, 0.4, w, Vector3(x, 0.42, z), Vector3(90, 0, 0)))
	root.add_child(MeshKit.limb(Vector3(1.1, 0.8, 0.3), Vector3(2.4, 0.45, 0.35), 0.045, 0.05, w, 6))
	root.add_child(MeshKit.limb(Vector3(1.1, 0.8, -0.3), Vector3(2.4, 0.45, -0.35), 0.045, 0.05, w, 6))
	root.add_child(MeshKit.box(Vector3(0.5, 0.4, 0.5), w, Vector3(-0.4, 1.15, 0.1), Vector3(0, 25, 0)))
	root.rotation_degrees = Vector3(0, rng.randf_range(0, 360), 0)
	return root


static func _campfire(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var sm := _rock_mat(Color(0.7, 0.68, 0.66))
	for k in 8:
		var a := k * TAU / 8.0 + rng.randf_range(-0.15, 0.15)
		root.add_child(MeshKit.rock(rng.randi(), Vector3(0.34, 0.26, 0.34), sm, Vector3(cos(a) * 0.72, 0.1, sin(a) * 0.72), rng.randf_range(0, 360)))
	var wm := MatLib.pbr("bark", 1.4, Color(0.45, 0.33, 0.24), 0.95)
	for k in 4:
		var a2 := k * TAU / 4.0 + 0.4
		root.add_child(MeshKit.limb(Vector3(cos(a2) * 0.5, 0.1, sin(a2) * 0.5), Vector3(-cos(a2) * 0.1, 0.32, -sin(a2) * 0.1), 0.07, 0.08, wm, 7))
	var fire := FX3D.make_fire(1.0, true, 2.8, 10.0)
	fire.position = Vector3(0, 0.1, 0)
	root.add_child(fire)
	var smoke := FX3D.make_smoke_column(0.8)
	smoke.position = Vector3(0, 1.0, 0)
	root.add_child(smoke)
	return root


static func _torch(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.add_child(MeshKit.cylinder(0.045, 0.065, 1.7, _wood(), Vector3(0, 0.85, 0), Vector3.ZERO, 8))
	root.add_child(MeshKit.cylinder(0.17, 0.1, 0.22, _iron(), Vector3(0, 1.78, 0), Vector3.ZERO, 10))
	root.add_child(MeshKit.torus(0.15, 0.19, _iron(), Vector3(0, 1.88, 0)))
	var fire := FX3D.make_fire(0.42, true, 2.0, 8.0, false)
	fire.position = Vector3(0, 1.82, 0)
	root.add_child(fire)
	return root


static func _banner(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.add_child(MeshKit.cylinder(0.035, 0.045, 3.4, _wood(), Vector3(0, 1.7, 0), Vector3.ZERO, 7))
	root.add_child(MeshKit.cylinder(0.05, 0.05, 1.9, _wood(), Vector3(0.95, 3.3, 0), Vector3(0, 0, 90), 7))
	root.add_child(MeshKit.sphere(0.09, _gold(), Vector3(0, 3.45, 0)))
	var mat := _double(MatLib.detail("cloth", Color(0.34, 0.07, 0.07), 0.9, 0.0, 2.0, 1.2))
	root.add_child(MeshKit.quad(0.85, 2.0, mat, Vector3(0.95, 2.2, 0.0), Vector3(0, 0, 90)))
	root.add_child(MeshKit.quad(0.85, 2.0, mat, Vector3(0.95, 2.2, 0.0), Vector3(0, 90, 90)))
	root.add_child(MeshKit.sphere(0.14, _gold(), Vector3(0.95, 2.6, 0), Vector3.ZERO, Vector3(1, 1, 0.3)))
	root.rotation_degrees = Vector3(0, rng.randf_range(-30, 30), 0)
	return root


static func _well() -> Node3D:
	var root := Node3D.new()
	var sm := _stone(Color(0.8, 0.8, 0.84))
	root.add_child(MeshKit.cylinder(0.9, 0.95, 0.85, sm, Vector3(0, 0.42, 0), Vector3.ZERO, 16))
	root.add_child(MeshKit.cylinder(0.72, 0.72, 0.1, MatLib.solid(Color(0.02, 0.05, 0.07), 0.3), Vector3(0, 0.86, 0), Vector3.ZERO, 16))
	for sx in [-1, 1]:
		root.add_child(MeshKit.cylinder(0.07, 0.08, 2.6, _wood(), Vector3(sx * 0.85, 1.7, 0), Vector3.ZERO, 7))
	root.add_child(MeshKit.prism(Vector3(1.1, 2.2, 0.08), MatLib.detail("cloth", Color(0.3, 0.2, 0.16), 0.9), Vector3(0, 3.1, 0), Vector3(0, 0, 0)))
	root.add_child(MeshKit.cylinder(0.05, 0.05, 2.0, _wood(), Vector3(0, 2.5, 0), Vector3(0, 0, 90), 6))
	return root


static func _signpost() -> Node3D:
	var root := Node3D.new()
	root.add_child(MeshKit.cylinder(0.05, 0.06, 2.0, _wood(), Vector3(0, 1.0, 0), Vector3.ZERO, 7))
	root.add_child(MeshKit.box(Vector3(1.1, 0.42, 0.07), _wood(), Vector3(0.15, 1.65, 0.05), Vector3(0, 0, -4)))
	root.add_child(MeshKit.box(Vector3(0.8, 0.16, 0.075), MatLib.solid(Color(0.12, 0.09, 0.07), 1.0), Vector3(0.1, 1.72, 0.07)))
	root.add_child(MeshKit.box(Vector3(0.6, 0.14, 0.075), MatLib.solid(Color(0.12, 0.09, 0.07), 1.0), Vector3(0.05, 1.56, 0.07)))
	return root


static func _cairn(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var sm := _rock_mat(Color(0.74, 0.72, 0.76))
	var y := 0.0
	for k in 5:
		var s := 1.25 - k * 0.2
		var mi := MeshKit.rock(rng.randi(), Vector3(s, s * 0.55, s), sm, Vector3(rng.randf_range(-0.15, 0.15), y + s * 0.22, rng.randf_range(-0.1, 0.1)), rng.randf_range(0, 360))
		root.add_child(mi)
		y += s * 0.42
	var glow := MatLib.glow(Color(1.0, 0.35, 0.15), 4.0)
	for k in 4:
		var a := k * 1.7
		root.add_child(MeshKit.box(Vector3(0.12, 0.3, 0.06), glow, Vector3(cos(a) * 0.55, 0.45 + k * 0.22, sin(a) * 0.5), Vector3(0, rad_to_deg(a), 10)))
	FX3D.add_light(root, Color(1.0, 0.35, 0.2), 1.6, 7.0, Vector3(0, 1.6, 0), 0.3)
	var ramp := FX3D.gradient_ramp([Color(1, 0.4, 0.2, 0.0), Color(1, 0.4, 0.2, 0.8), Color(1.0, 0.2, 0.1, 0.0)], [0.0, 0.4, 1.0])
	var p := FX3D.make_particles("p_ember.png", 12, 2.0, 0.3, 0.9, 0.08, 0.16, ramp, 40.0, Vector3(0, 0.5, 0), true, 0.4)
	p.position = Vector3(0, 1.2, 0)
	root.add_child(p)
	return root


static func _portal(kind: String) -> Node3D:
	var root := Node3D.new()
	var col := Color(0.25, 0.5, 1.0)
	var tex := "p_glow_blue.png"
	if kind == "red":
		col = Color(1.0, 0.32, 0.12); tex = "p_glow_red.png"
	elif kind == "purple":
		col = Color(0.62, 0.3, 1.0); tex = "p_glow_purple.png"
	var sm := _stone(Color(0.78, 0.8, 0.88))
	root.add_child(MeshKit.cylinder(1.45, 1.6, 0.18, sm, Vector3(0, 0.09, 0), Vector3.ZERO, 16))
	# arch ring
	var ring := MeshKit.torus(1.0, 1.22, sm, Vector3(0, 1.55, 0), Vector3(90, 0, 0))
	ring.scale = Vector3(0.9, 1.0, 1.15)
	root.add_child(ring)
	for sx in [-1, 1]:
		root.add_child(MeshKit.cylinder(0.2, 0.26, 0.9, sm, Vector3(sx * 1.02, 0.55, 0), Vector3.ZERO, 8))
	var spin := Node3D.new()
	spin.set_script(load("res://scripts/3d/anim_fx.gd"))
	spin.set("pulse_scale", 0.08)
	spin.set("pulse_speed", 3.0)
	root.add_child(spin)
	var sp := Sprite3D.new()
	sp.texture = MatLib.tex(tex)
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.pixel_size = 0.011
	sp.position = Vector3(0, 1.55, 0)
	sp.shaded = false
	sp.modulate = Color(col.r * 2.2, col.g * 2.2, col.b * 2.2, 0.9)
	sp.set_meta("pulse", true)
	spin.add_child(sp)
	var sp2 := Sprite3D.new()
	sp2.texture = MatLib.tex("p_glow.png")
	sp2.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp2.pixel_size = 0.008
	sp2.position = Vector3(0, 1.55, 0)
	sp2.shaded = false
	sp2.modulate = Color(col.r * 3.0, col.g * 3.0, col.b * 3.0, 0.75)
	spin.add_child(sp2)
	FX3D.add_light(root, col, 2.2, 9.0, Vector3(0, 1.6, 0), 0.25)
	var ramp := FX3D.gradient_ramp([Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.8), Color(col.r, col.g, col.b, 0.0)], [0.0, 0.4, 1.0])
	var p := FX3D.make_particles(tex, 20, 2.2, 0.3, 1.1, 0.1, 0.26, ramp, 60.0, Vector3(0, 0.8, 0), true, 0.7)
	p.position = Vector3(0, 0.8, 0)
	root.add_child(p)
	return root


static func _waypoint() -> Node3D:
	var root := Node3D.new()
	var sm := _stone(Color(0.7, 0.74, 0.86))
	root.add_child(MeshKit.cylinder(2.3, 2.5, 0.16, sm, Vector3(0, 0.08, 0), Vector3.ZERO, 24))
	root.add_child(MeshKit.cylinder(1.85, 1.85, 0.06, MatLib.pbr("stone_floor", 0.7, Color(0.5, 0.58, 0.8)), Vector3(0, 0.19, 0), Vector3.ZERO, 24))
	var glow := MatLib.glow(Color(0.35, 0.65, 1.0), 3.5)
	root.add_child(MeshKit.torus(1.55, 1.66, glow, Vector3(0, 0.25, 0)))
	root.add_child(MeshKit.torus(0.85, 0.93, glow, Vector3(0, 0.25, 0)))
	for k in 4:
		var a := k * TAU / 4.0 + 0.78
		var p := Vector3(cos(a) * 2.1, 0, sin(a) * 2.1)
		root.add_child(MeshKit.cylinder(0.14, 0.2, 1.0, sm, p + Vector3(0, 0.5, 0), Vector3.ZERO, 8))
		root.add_child(MeshKit.sphere(0.11, glow, p + Vector3(0, 1.08, 0)))
	FX3D.add_light(root, Color(0.4, 0.65, 1.0), 1.2, 8.0, Vector3(0, 1.2, 0), 0.2)
	var beam_m := MatLib.additive(Color(0.25, 0.5, 1.0, 0.5), 0.9)
	var beam := MeshKit.cylinder(0.35, 0.8, 5.0, beam_m, Vector3(0, 2.7, 0), Vector3.ZERO, 16)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	var ramp := FX3D.gradient_ramp([Color(0.4, 0.7, 1.0, 0.0), Color(0.45, 0.75, 1.0, 0.8), Color(0.3, 0.5, 1.0, 0.0)], [0.0, 0.4, 1.0])
	var p2 := FX3D.make_particles("p_glow_blue.png", 24, 2.6, 0.4, 1.4, 0.08, 0.2, ramp, 35.0, Vector3(0, 1.0, 0), true, 1.2)
	p2.position = Vector3(0, 0.4, 0)
	root.add_child(p2)
	return root


static func _shrine(kind: String) -> Node3D:
	var root := Node3D.new()
	var sm := _stone(Color(0.8, 0.8, 0.86))
	root.add_child(MeshKit.box(Vector3(1.1, 0.3, 1.1), sm, Vector3(0, 0.15, 0)))
	root.add_child(MeshKit.cylinder(0.38, 0.46, 1.1, sm, Vector3(0, 0.85, 0), Vector3.ZERO, 12))
	root.add_child(MeshKit.box(Vector3(0.95, 0.2, 0.95), sm, Vector3(0, 1.5, 0)))
	var col := Color(0.4, 0.65, 1.0)
	if kind.contains("red"):
		col = Color(1.0, 0.35, 0.25)
	elif kind.contains("green"):
		col = Color(0.4, 0.9, 0.5)
	elif kind.contains("gold"):
		col = Color(1.0, 0.8, 0.35)
	root.add_child(MeshKit.sphere(0.28, MatLib.glow(col, 3.5), Vector3(0, 2.0, 0)))
	FX3D.add_light(root, col, 1.6, 7.0, Vector3(0, 2.0, 0), 0.2)
	return root


static func _cave_entrance(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var rm := _rock_mat(Color(0.6, 0.56, 0.52))
	root.add_child(MeshKit.rock(rng.randi(), Vector3(2.3, 3.6, 2.4), rm, Vector3(-2.2, 1.3, 0), rng.randf_range(0, 360), 0.3))
	root.add_child(MeshKit.rock(rng.randi(), Vector3(2.3, 3.6, 2.4), rm, Vector3(2.2, 1.3, 0), rng.randf_range(0, 360), 0.3))
	root.add_child(MeshKit.rock(rng.randi(), Vector3(3.6, 2.4, 2.6), rm, Vector3(0, 3.6, -0.2), rng.randf_range(0, 360), 0.3))
	root.add_child(MeshKit.rock(rng.randi(), Vector3(2.0, 1.4, 1.8), rm, Vector3(-1.2, 2.6, 0.9), rng.randf_range(0, 360), 0.3))
	root.add_child(MeshKit.rock(rng.randi(), Vector3(2.0, 1.3, 1.8), rm, Vector3(1.3, 2.7, 0.9), rng.randf_range(0, 360), 0.3))
	var dark := MeshKit.box(Vector3(2.2, 2.8, 0.4), MatLib.solid(Color(0.005, 0.005, 0.006), 1.0), Vector3(0, 1.3, -0.6))
	root.add_child(dark)
	FX3D.add_light(root, Color(1.0, 0.4, 0.22), 0.9, 6.0, Vector3(0, 1.0, 0.6), 0.3)
	return root


static func _stairs(up: bool) -> Node3D:
	var root := Node3D.new()
	var sm := _stone(Color(0.72, 0.72, 0.78))
	var steps := 6
	for i in steps:
		var y := (i + 0.5) * 0.22 if up else -(i + 0.5) * 0.22
		root.add_child(MeshKit.box(Vector3(2.0, 0.5, 0.55), sm, Vector3(0, y - 0.25, -i * 0.5)))
	for sx in [-1, 1]:
		root.add_child(MeshKit.box(Vector3(0.4, 2.2, 3.6), _stone(Color(0.55, 0.55, 0.62)), Vector3(sx * 1.25, 0.7, -1.2)))
	root.add_child(MeshKit.box(Vector3(2.4, 0.25, 3.2), sm, Vector3(0, -1.55, -1.3)))
	var dark := MeshKit.box(Vector3(1.5, 0.05, 1.0), MatLib.solid(Color(0.01, 0.01, 0.012), 1.0), Vector3(0, -1.36 if not up else -0.2, -2.6))
	root.add_child(dark)
	return root
