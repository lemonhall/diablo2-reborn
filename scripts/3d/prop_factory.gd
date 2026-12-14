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


static var _tree_templates: Dictionary = {}


static func _make_tree_direct(prop_name: String, seed_val: int) -> Node3D:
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
	if prop_name.begins_with("bush_flower"):
		return _bush(rng, true)
	if prop_name.begins_with("bush"):
		return _bush(rng, false)
	return _oak(rng, false)


## Trees & bushes are expensive to synthesize; keep 8 baked variants of each kind and clone them.
static func _tree_instance(prop_name: String, seed_val: int) -> Node3D:
	var variant: int = absi(hash(prop_name) + int(hash(str(seed_val)))) % 8
	var key: String = prop_name + "|" + str(variant)
	if _tree_templates.has(key) and is_instance_valid(_tree_templates[key]):
		return (_tree_templates[key] as Node3D).duplicate()
	var node: Node3D = _make_tree_direct(prop_name, seed_val)
	_tree_templates[key] = node.duplicate()
	return node


static func make(prop_name: String, seed_val: int = 0) -> Node3D:
	if prop_name.begins_with("tree_") or prop_name.begins_with("bush"):
		return _tree_instance(prop_name, seed_val)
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


const LEAF_TINTS: Array = [Color(0.7, 0.77, 0.7), Color(0.84, 0.9, 0.8), Color(0.97, 1.0, 0.9), Color(1.08, 1.08, 0.94)]
const GOLD_TINTS: Array = [Color(0.76, 0.7, 0.62), Color(0.93, 0.86, 0.76), Color(1.06, 0.97, 0.84), Color(1.16, 1.04, 0.86)]
const DARK_TINTS: Array = [Color(0.58, 0.68, 0.62), Color(0.76, 0.86, 0.78), Color(0.92, 0.98, 0.88)]
const PINE_TINTS: Array = [Color(0.66, 0.8, 0.72), Color(0.78, 0.9, 0.8), Color(0.9, 1.0, 0.88)]
const PINE_SNOW_TINTS: Array = [Color(0.72, 0.82, 0.95), Color(0.86, 0.93, 1.0), Color(1.0, 1.0, 1.0)]
const MOSS_TINTS: Array = [Color(0.72, 0.8, 0.7), Color(0.86, 0.94, 0.82), Color(0.96, 1.0, 0.9)]


static func _leaf_quad(parent: Node3D, tex: String, tint: Color, sx: float, sy: float, pos: Vector3, rot_deg: Vector3) -> void:
	parent.add_child(MeshKit.quad(sx, sy, MatLib.card(tex, tint), pos, rot_deg))


static func _leaf_cluster(parent: Node3D, tex: String, tints: Array, center: Vector3, radius: float, count: int, size_min: float, size_max: float, rng: RandomNumberGenerator) -> void:
	for k in count:
		var a: float = rng.randf_range(0.0, TAU)
		var rr: float = radius * pow(rng.randf(), 0.55)
		var el: float = rng.randf_range(-0.55, 1.0)
		var p: Vector3 = center + Vector3(cos(a) * rr, el * radius * 0.6, sin(a) * rr)
		var sz: float = rng.randf_range(size_min, size_max)
		var ti: int = clampi(int(floor((el * 0.5 + 0.5) * 2.99 + rng.randf_range(-0.6, 0.6))), 0, tints.size() - 1)
		var tint: Color = tints[ti]
		var rot: Vector3 = Vector3(rng.randf_range(-38.0, 38.0), rng.randf_range(0.0, 360.0), rng.randf_range(-26.0, 26.0))
		_leaf_quad(parent, tex, tint, sz, sz * rng.randf_range(0.86, 1.0), p, rot)


static func _collect_prop_mi(node: MeshInstance3D, base_xf: Transform3D, groups: Dictionary) -> void:
	var mat: Material = node.material_override
	var key: int = mat.get_instance_id()
	if not groups.has(key):
		groups[key] = {"mat": mat, "items": []}
	groups[key]["items"].append({"mi": node, "xf": base_xf})
	for ch in node.get_children():
		if ch is MeshInstance3D:
			_collect_prop_mi(ch, base_xf * (ch as MeshInstance3D).transform, groups)


## Merge every MeshInstance3D under root by material -> a handful of draw calls per tree.
static func _merge_prop(root: Node3D) -> void:
	var groups: Dictionary = {}
	var tops: Array = []
	for ch in root.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null and (ch as MeshInstance3D).material_override != null:
			tops.append(ch)
			_collect_prop_mi(ch, (ch as MeshInstance3D).transform, groups)
	if groups.is_empty():
		return
	for mat_id in groups.keys():
		var g: Dictionary = groups[mat_id]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var items: Array = g["items"]
		for it in items:
			var mi: MeshInstance3D = it["mi"]
			var xf: Transform3D = it["xf"]
			var mesh: Mesh = mi.mesh
			if mesh == null:
				continue
			for s in mesh.get_surface_count():
				st.append_from(mesh, s, xf)
		var am: ArrayMesh = st.commit()
		if am == null or am.get_surface_count() == 0:
			continue
		var out := MeshInstance3D.new()
		out.mesh = am
		out.material_override = g["mat"]
		root.add_child(out)
	for t in tops:
		root.remove_child(t)
		t.free()


static func _oak(rng: RandomNumberGenerator, autumn: bool) -> Node3D:
	var root := Node3D.new()
	var s: float = rng.randf_range(0.95, 1.25)
	root.scale = Vector3(s, s * rng.randf_range(0.95, 1.12), s)
	var bark: Material = MatLib.pbr("bark", 0.36, Color(0.84, 0.8, 0.74), 0.95, 0.0, 1.15, 0.0, true)
	var lean := Vector3(rng.randf_range(-0.18, 0.18), 0.0, rng.randf_range(-0.18, 0.18))
	var ys: Array = [0.0, 0.3, 0.8, 1.4, 2.0, 2.6, 3.1, 3.5]
	var rs: Array = [0.52, 0.42, 0.35, 0.31, 0.28, 0.23, 0.16, 0.09]
	var rings: Array = []
	for i in ys.size():
		var t: float = float(i) / float(ys.size() - 1)
		var off: Vector3 = lean * (t * t * 2.4)
		rings.append({"y": float(ys[i]), "rx": float(rs[i]), "rz": float(rs[i]), "cx": off.x + sin(t * 4.0 + float(i)) * 0.015, "cz": off.z})
	root.add_child(MeshKit.loft(rings, bark, Vector3.ZERO, Vector3.ZERO, 12, true, true, 1.0, 1.0))
	# buttress roots
	for k in 5:
		var a: float = float(k) * TAU / 5.0 + rng.randf_range(-0.3, 0.3)
		var r1: float = rng.randf_range(0.78, 1.12)
		root.add_child(MeshKit.sweep([Vector3(cos(a) * 0.2 + lean.x * 0.12, 0.62, sin(a) * 0.2), Vector3(cos(a) * 0.42, 0.3, sin(a) * 0.42), Vector3(cos(a) * r1, 0.02, sin(a) * r1)], [0.15, 0.12, 0.03], bark, 7, true, Vector2(1.0, 0.8)))
	var top := Vector3(lean.x * 1.12, 3.5, lean.z * 1.12)
	var anchors: Array = []
	var n_limb: int = rng.randi_range(4, 5)
	for k in n_limb:
		var a: float = float(k) * TAU / float(n_limb) + rng.randf_range(-0.35, 0.35)
		var y0: float = rng.randf_range(2.0, 3.0)
		var out_len: float = rng.randf_range(1.5, 2.3)
		var rise: float = rng.randf_range(0.7, 1.4)
		var p0 := Vector3(lean.x * (y0 / 3.5) * 1.1, y0, lean.z * (y0 / 3.5) * 1.1)
		var p1 := p0 + Vector3(cos(a) * out_len * 0.5, rise * 0.55, sin(a) * out_len * 0.5)
		var p2 := p0 + Vector3(cos(a) * out_len, rise, sin(a) * out_len)
		root.add_child(MeshKit.sweep([p0, p1 + Vector3(0, 0.12, 0), p2], [0.14, 0.095, 0.04], bark, 7, true))
		anchors.append(p2)
		for b_i in 2:
			var a2: float = a + (0.55 + rng.randf_range(0.0, 0.35)) * (1.0 if b_i == 0 else -1.0)
			var blen: float = rng.randf_range(0.8, 1.25)
			var bstart: Vector3 = p1.lerp(p2, 0.35) if b_i == 0 else p2
			var btip: Vector3 = bstart + Vector3(cos(a2) * blen, rng.randf_range(0.35, 0.85), sin(a2) * blen)
			var bmid: Vector3 = bstart.lerp(btip, 0.5) + Vector3(0, 0.12, 0)
			root.add_child(MeshKit.sweep([bstart, bmid, btip], [0.06, 0.04, 0.014], bark, 6, true))
			anchors.append(btip)
	var tex: String = "card_leaves_gold.png" if autumn else "card_leaves.png"
	var tints: Array = GOLD_TINTS if autumn else LEAF_TINTS
	for an in anchors:
		_leaf_cluster(root, tex, tints, (an as Vector3) + Vector3(0, 0.12, 0), rng.randf_range(0.72, 0.98), 6, 1.05, 1.6, rng)
	_leaf_cluster(root, tex, tints, top + Vector3(0, 0.65, 0), 1.0, 8, 1.2, 1.75, rng)
	_leaf_cluster(root, tex, tints, Vector3(top.x * 0.7, 3.35, top.z * 0.7), 0.95, 5, 1.3, 1.7, rng)
	_leaf_cluster(root, tex, tints, Vector3(top.x * 0.4 + 0.4, 3.0, top.z * 0.4 - 0.3), 0.75, 3, 1.2, 1.6, rng)
	if rng.randf() < 0.7:
		var a3: float = rng.randf_range(0.0, TAU)
		_leaf_cluster(root, tex, tints, Vector3(cos(a3) * 1.9, rng.randf_range(2.6, 3.2), sin(a3) * 1.9), 0.65, 3, 1.0, 1.4, rng)
	_merge_prop(root)
	return root


static func _pine(rng: RandomNumberGenerator, snow: bool) -> Node3D:
	var root := Node3D.new()
	var s: float = rng.randf_range(0.92, 1.32)
	root.scale = Vector3(s, s * rng.randf_range(0.95, 1.12), s)
	var bark: Material = MatLib.pbr("bark", 0.34, Color(0.7, 0.64, 0.56), 0.95, 0.0, 1.2, 0.0, true)
	var lean := Vector3(rng.randf_range(-0.14, 0.14), 0.0, rng.randf_range(-0.14, 0.14))
	var h: float = rng.randf_range(6.4, 7.6)
	var ys2: Array = [0.0, 0.4, 1.0, 1.6, 3.0, 4.5, 5.8, h]
	var rs2: Array = [0.4, 0.3, 0.25, 0.21, 0.16, 0.11, 0.06, 0.012]
	var rings: Array = []
	for i in ys2.size():
		var t2: float = clampf(float(ys2[i]) / h, 0.0, 1.0)
		rings.append({"y": float(ys2[i]), "rx": float(rs2[i]), "rz": float(rs2[i]), "cx": lean.x * t2 * 1.6, "cz": lean.z * t2 * 1.6})
	root.add_child(MeshKit.loft(rings, bark, Vector3.ZERO, Vector3.ZERO, 10, true, true, 1.0, 1.0))
	for k in 4:
		var a: float = float(k) * TAU / 4.0 + rng.randf_range(0.0, 0.5)
		root.add_child(MeshKit.sweep([Vector3(cos(a) * 0.16, 0.5, sin(a) * 0.16), Vector3(cos(a) * 0.34, 0.22, sin(a) * 0.34), Vector3(cos(a) * 0.62, 0.02, sin(a) * 0.62)], [0.11, 0.09, 0.025], bark, 6, true, Vector2(1.0, 0.8)))
	var tex: String = "card_pine_bough_snow.png" if snow else "card_pine_bough.png"
	var tints: Array = PINE_SNOW_TINTS if snow else PINE_TINTS
	var core_m: Material = MatLib.solid(Color(0.04, 0.075, 0.048), 0.95)
	var n_tiers: int = 11
	for i in n_tiers:
		var t3: float = float(i) / float(n_tiers - 1)
		var y: float = lerpf(1.35, h - 0.55, t3)
		var tier_r: float = lerpf(2.15, 0.62, pow(t3, 0.82)) * rng.randf_range(0.9, 1.08)
		var basep := Vector3(lean.x * (y / h) * 1.6, y, lean.z * (y / h) * 1.6)
		if t3 < 0.55:
			root.add_child(MeshKit.cone(tier_r * 0.24, 0.85 * (1.0 - 0.35 * t3), core_m, basep + Vector3(0, 0.26, 0), Vector3(0, rng.randf_range(0.0, 360.0), 0), 8))
		var nb: int = 4
		for k in nb:
			var a2: float = float(k) * TAU / float(nb) + rng.randf_range(-0.28, 0.28) + float(i) * 0.6
			var blen: float = tier_r * rng.randf_range(0.95, 1.22)
			var droop: float = rng.randf_range(10.0, 24.0) * (1.0 - 0.3 * t3)
			var sz: float = blen * 1.2
			var e: float = -deg_to_rad(droop)
			var dirv := Vector3(cos(e) * cos(a2), sin(e), cos(e) * sin(a2))
			var cpos: Vector3 = basep + Vector3(0, 0.1, 0) + dirv * (0.47 * sz)
			var ti: int = clampi(int(floor(rng.randf_range(0.0, 2.99))), 0, tints.size() - 1)
			root.add_child(MeshKit.quad(sz, sz, MatLib.card(tex, tints[ti]), cpos, Vector3(90.0 + droop, rad_to_deg(PI * 0.5 - a2), rng.randf_range(-16.0, 16.0))))
		# short inner boughs between the main ones for density
		if t3 < 0.93:
			for k in 3:
				var a3: float = float(k) * TAU / 3.0 + rng.randf_range(-0.3, 0.3) + float(i) * 0.9 + 0.5
				var sz3: float = tier_r * 0.72
				var droop3: float = rng.randf_range(24.0, 44.0)
				var e3: float = -deg_to_rad(droop3)
				var dv3 := Vector3(cos(e3) * cos(a3), sin(e3), cos(e3) * sin(a3))
				var ti3: int = clampi(int(floor(rng.randf_range(0.0, 2.99))), 0, tints.size() - 1)
				root.add_child(MeshKit.quad(sz3, sz3, MatLib.card(tex, tints[ti3]), basep + Vector3(0, 0.24, 0) + dv3 * (0.47 * sz3), Vector3(90.0 + droop3, rad_to_deg(PI * 0.5 - a3), rng.randf_range(-20.0, 20.0))))
	# top spire
	var tipp := Vector3(lean.x * 1.6, h, lean.z * 1.6)
	root.add_child(MeshKit.cone(0.14, 0.9, core_m, tipp + Vector3(0, -0.3, 0), Vector3.ZERO, 8))
	for k in 4:
		root.add_child(MeshKit.quad(1.3, 2.2, MatLib.card(tex, tints[tints.size() - 1]), tipp + Vector3(0, 0.82, 0), Vector3(rng.randf_range(-6.0, 6.0), 45.0 * float(k), rng.randf_range(-6.0, 6.0))))
	_merge_prop(root)
	return root


static func _dead_branch(root: Node3D, from: Vector3, dir: Vector3, length: float, radius: float, depth: int, rng: RandomNumberGenerator, mat: Material, snow: bool) -> void:
	var endp: Vector3 = from + dir * length
	var mid: Vector3 = from.lerp(endp, 0.5) + Vector3(rng.randf_range(-0.12, 0.12), 0.1 * length, rng.randf_range(-0.12, 0.12))
	root.add_child(MeshKit.sweep([from, mid, endp], [radius, radius * 0.7, radius * 0.42], mat, 6, true))
	if snow and radius > 0.035 and depth <= 2:
		root.add_child(MeshKit.sphere(radius * 2.4, MatLib.solid(Color(0.82, 0.88, 0.97), 0.86), mid + Vector3(0, radius * 1.3, 0), Vector3.ZERO, Vector3(1.4, 0.42, 1.15)))
	if depth >= 3 or radius < 0.016:
		return
	var n_child: int = rng.randi_range(2, 3)
	var az: float = atan2(dir.x, dir.z)
	var el: float = asin(clampf(dir.y, -0.95, 0.95))
	for k in n_child:
		var az2: float = az + rng.randf_range(-1.0, 1.0)
		var el2: float = clampf(el + rng.randf_range(-0.35, 0.45), -0.4, 1.25)
		var dir2 := Vector3(cos(el2) * sin(az2), sin(el2), cos(el2) * cos(az2))
		var start2: Vector3 = endp if k == 0 else mid.lerp(endp, rng.randf_range(0.7, 0.95))
		_dead_branch(root, start2, dir2, length * rng.randf_range(0.55, 0.78), radius * 0.52, depth + 1, rng, mat, snow)


static func _dead_tree(rng: RandomNumberGenerator, snow: bool) -> Node3D:
	var root := Node3D.new()
	var s: float = rng.randf_range(0.95, 1.3)
	root.scale = Vector3(s, s * rng.randf_range(0.95, 1.1), s)
	var tint_c: Color = Color(0.72, 0.68, 0.62) if not snow else Color(0.78, 0.76, 0.74)
	var mat: Material = MatLib.pbr("bark", 0.36, tint_c, 0.95, 0.0, 1.25, 0.0, true)
	var lean := Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2))
	var lo: float = 3.1 + rng.randf_range(-0.3, 0.4)
	root.add_child(MeshKit.loft([
		{"y": 0.0, "rx": 0.42, "rz": 0.42, "cx": 0.0, "cz": 0.0},
		{"y": 0.35, "rx": 0.3, "rz": 0.3, "cx": lean.x * 0.05, "cz": lean.z * 0.05},
		{"y": 1.2, "rx": 0.24, "rz": 0.24, "cx": lean.x * 0.35, "cz": lean.z * 0.35},
		{"y": 2.2, "rx": 0.2, "rz": 0.2, "cx": lean.x * 0.8, "cz": lean.z * 0.8},
		{"y": lo, "rx": 0.13, "rz": 0.13, "cx": lean.x * 1.1, "cz": lean.z * 1.1},
	], mat, Vector3.ZERO, Vector3.ZERO, 10, true, true, 1.0, 1.0))
	for k in 5:
		var a: float = float(k) * TAU / 5.0 + rng.randf_range(-0.3, 0.3)
		var r1: float = rng.randf_range(0.75, 1.1)
		root.add_child(MeshKit.sweep([Vector3(cos(a) * 0.18, 0.55, sin(a) * 0.18), Vector3(cos(a) * 0.4, 0.24, sin(a) * 0.4), Vector3(cos(a) * r1, 0.02, sin(a) * r1)], [0.14, 0.11, 0.028], mat, 7, true, Vector2(1.0, 0.8)))
	var top := Vector3(lean.x * 1.1, lo, lean.z * 1.1)
	for k in 2:
		var az: float = float(k) * PI + rng.randf_range(-0.5, 0.5)
		var el: float = rng.randf_range(1.0, 1.3)
		var d := Vector3(cos(el) * sin(az), sin(el), cos(el) * cos(az))
		_dead_branch(root, top, d, rng.randf_range(1.0, 1.5), 0.09, 0, rng, mat, snow)
	for k in 4:
		var a2: float = float(k) * TAU / 4.0 + rng.randf_range(-0.4, 0.4)
		var y0: float = rng.randf_range(1.8, lo - 0.2)
		var from := Vector3(lean.x * (y0 / lo) * 1.1, y0, lean.z * (y0 / lo) * 1.1)
		var el2: float = rng.randf_range(0.15, 0.6)
		var d2 := Vector3(cos(el2) * cos(a2), sin(el2), cos(el2) * sin(a2))
		_dead_branch(root, from, d2, rng.randf_range(1.0, 1.6), 0.07, 1, rng, mat, snow)
	_merge_prop(root)
	return root


static func _palm(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var s: float = rng.randf_range(0.95, 1.22)
	root.scale = Vector3(s, s, s)
	var bark: Material = MatLib.pbr("bark", 0.4, Color(0.92, 0.82, 0.66), 0.95, 0.0, 1.2, 0.0, true)
	var lean := Vector3(rng.randf_range(-0.7, 0.7), 0.0, rng.randf_range(-0.7, 0.7))
	var rings: Array = []
	var n_seg: int = 12
	var h: float = 5.0
	for i in n_seg + 1:
		var t: float = float(i) / float(n_seg)
		var y: float = t * h
		var off: Vector3 = lean * (pow(t, 1.7) * 1.6)
		var rr: float = (0.21 - 0.07 * t) * (1.12 if i % 2 == 0 else 0.9)
		rings.append({"y": y, "rx": rr, "rz": rr, "cx": off.x, "cz": off.z})
	root.add_child(MeshKit.loft(rings, bark, Vector3.ZERO, Vector3.ZERO, 10, true, true, 1.0, 1.0))
	var top: Vector3 = Vector3(lean.x * 1.6, h, lean.z * 1.6)
	var n_fr: int = rng.randi_range(12, 15)
	var tints_g: Array = [Color(0.8, 0.92, 0.76), Color(0.92, 1.0, 0.86), Color(1.0, 1.0, 0.9)]
	var tints_d: Array = [Color(0.72, 0.62, 0.48), Color(0.86, 0.74, 0.56)]
	for k in n_fr:
		var a: float = float(k) * TAU / float(n_fr) + rng.randf_range(-0.22, 0.22)
		var dir_h := Vector3(cos(a), 0.0, sin(a))
		var dry: bool = k < 2 and rng.randf() < 0.6
		var tex: String = "card_palm_frond_dry.png" if dry else "card_palm_frond.png"
		var tints: Array = tints_d if dry else tints_g
		var tint: Color = tints[rng.randi_range(0, tints.size() - 1)]
		var e1: float = deg_to_rad(rng.randf_range(16.0, 38.0)) * (-1.0 if dry else 1.0)
		var l1: float = rng.randf_range(1.25, 1.5)
		var sz1: float = l1 / 0.86
		var d1 := Vector3(dir_h.x * cos(e1), sin(e1), dir_h.z * cos(e1))
		var basep: Vector3 = top + Vector3(0, 0.12, 0)
		var c1: Vector3 = basep + d1 * (0.47 * sz1)
		root.add_child(MeshKit.quad(sz1 * 0.55, sz1, MatLib.card(tex, tint), c1, Vector3(90.0 - rad_to_deg(e1), rad_to_deg(PI * 0.5 - a), rng.randf_range(-12.0, 12.0))))
		var midpos: Vector3 = basep + d1 * (0.82 * l1)
		var e2: float = deg_to_rad(rng.randf_range(-52.0, -30.0)) if not dry else deg_to_rad(rng.randf_range(-80.0, -55.0))
		var l2: float = rng.randf_range(1.2, 1.5)
		var sz2: float = l2 / 0.86
		var d2 := Vector3(dir_h.x * cos(e2), sin(e2), dir_h.z * cos(e2))
		var c2: Vector3 = midpos + d2 * (0.47 * sz2)
		root.add_child(MeshKit.quad(sz2 * 0.55, sz2, MatLib.card(tex, tint), c2, Vector3(90.0 - rad_to_deg(e2), rad_to_deg(PI * 0.5 - a), rng.randf_range(-14.0, 14.0))))
	for k in 4:
		var a3: float = float(k) * TAU / 4.0 + 0.4
		root.add_child(MeshKit.sphere(0.16, MatLib.pbr("bark", 1.0, Color(0.42, 0.32, 0.2), 0.9), top + Vector3(cos(a3) * 0.22, -0.1, sin(a3) * 0.22)))
	_merge_prop(root)
	return root


static func _swamp_tree(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var s: float = rng.randf_range(1.0, 1.3)
	root.scale = Vector3(s, s, s)
	var bark: Material = MatLib.pbr("bark", 0.36, Color(0.68, 0.72, 0.64), 0.95, 0.0, 1.2, 0.0, true)
	var lean := Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2))
	var ys: Array = [0.0, 0.4, 1.0, 1.7, 2.4, 3.0, 3.5]
	var rs: Array = [0.66, 0.48, 0.36, 0.32, 0.28, 0.2, 0.1]
	var rings: Array = []
	for i in ys.size():
		var t: float = float(i) / float(ys.size() - 1)
		var off: Vector3 = lean * (t * t * 2.2)
		rings.append({"y": float(ys[i]), "rx": float(rs[i]), "rz": float(rs[i]), "cx": off.x, "cz": off.z})
	root.add_child(MeshKit.loft(rings, bark, Vector3.ZERO, Vector3.ZERO, 12, true, true, 1.0, 1.0))
	for k in 6:
		var a: float = float(k) * TAU / 6.0 + rng.randf_range(-0.25, 0.25)
		var r1: float = rng.randf_range(0.9, 1.35)
		root.add_child(MeshKit.sweep([Vector3(cos(a) * 0.28, 0.85, sin(a) * 0.28), Vector3(cos(a) * 0.6, 0.42, sin(a) * 0.6), Vector3(cos(a) * r1, 0.02, sin(a) * r1)], [0.2, 0.15, 0.035], bark, 7, true, Vector2(1.0, 0.8)))
	var top := Vector3(lean.x * 1.1, 3.5, lean.z * 1.1)
	var anchors: Array = []
	for k in 4:
		var a2: float = float(k) * TAU / 4.0 + rng.randf_range(-0.35, 0.35)
		var y0: float = rng.randf_range(2.1, 3.0)
		var out_len: float = rng.randf_range(1.3, 1.9)
		var p0 := Vector3(lean.x * (y0 / 3.5) * 1.1, y0, lean.z * (y0 / 3.5) * 1.1)
		var p1 := p0 + Vector3(cos(a2) * out_len * 0.5, rng.randf_range(0.3, 0.7), sin(a2) * out_len * 0.5)
		var p2 := p0 + Vector3(cos(a2) * out_len, rng.randf_range(0.1, 0.5), sin(a2) * out_len)
		root.add_child(MeshKit.sweep([p0, p1 + Vector3(0, 0.15, 0), p2], [0.12, 0.08, 0.03], bark, 7, true))
		anchors.append(p2)
		anchors.append(p1)
		for m_i in 2:
			var msz: float = rng.randf_range(0.8, 1.3)
			var yaw: float = rng.randf_range(0.0, 180.0)
			var ap: Vector3 = p2 if m_i == 0 else p1
			var mtint: Color = MOSS_TINTS[rng.randi_range(0, MOSS_TINTS.size() - 1)]
			for q in 2:
				root.add_child(MeshKit.quad(msz * 0.62, msz, MatLib.card("card_moss.png", mtint), ap + Vector3(rng.randf_range(-0.15, 0.15), -msz * 0.42, rng.randf_range(-0.15, 0.15)), Vector3(rng.randf_range(-8.0, 8.0), yaw + 90.0 * float(q), rng.randf_range(-6.0, 6.0))))
	for an in anchors:
		_leaf_cluster(root, "card_leaves_dark.png", DARK_TINTS, (an as Vector3) + Vector3(0, 0.15, 0), rng.randf_range(0.6, 0.85), 5, 0.95, 1.45, rng)
	_leaf_cluster(root, "card_leaves_dark.png", DARK_TINTS, top + Vector3(0, 0.5, 0), 0.85, 6, 1.05, 1.5, rng)
	_merge_prop(root)
	return root


static func _bush(rng: RandomNumberGenerator, flowers: bool) -> Node3D:
	var root := Node3D.new()
	var s: float = rng.randf_range(0.85, 1.2)
	root.scale = Vector3(s, s, s)
	var tints: Array = LEAF_TINTS if not flowers else GOLD_TINTS
	_leaf_cluster(root, "card_leaves.png" if not flowers else "card_leaves_gold.png", tints, Vector3(0, 0.62, 0), 0.5, 7, 0.95, 1.45, rng)
	for k in 3:
		var a: float = rng.randf_range(0.0, TAU)
		_leaf_cluster(root, "card_leaves.png", tints, Vector3(cos(a) * 0.35, 0.4, sin(a) * 0.35), 0.35, 2, 0.8, 1.15, rng)
	if flowers:
		var cols: Array = [Color(0.95, 0.85, 0.4), Color(0.85, 0.4, 0.45), Color(0.65, 0.65, 0.95), Color(0.95, 0.92, 0.85)]
		for k in 6:
			var a2: float = rng.randf_range(0.0, TAU)
			var r2: float = rng.randf_range(0.12, 0.55)
			root.add_child(MeshKit.sphere(0.055, MatLib.solid(cols[k % cols.size()], 0.8, 0.0, 0.25), Vector3(cos(a2) * r2, rng.randf_range(0.55, 1.0), sin(a2) * r2)))
	_merge_prop(root)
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
