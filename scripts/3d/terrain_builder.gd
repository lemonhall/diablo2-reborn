class_name TerrainBuilder
## Turns a MapGen layout into 3D terrain (splat-shaded mesh, water/lava planes, ground dressing).

const CELL := 2.0


static func tex_prefix(terrain_name: String) -> Array:
	match terrain_name:
		"grass": return ["grass", Color(1, 1, 1)]
		"dirt": return ["dirt", Color(1, 1, 1)]
		"path": return ["path", Color(1, 1, 1)]
		"cobble": return ["cobble", Color(1, 1, 1)]
		"stone": return ["stone_floor", Color(1, 1, 1)]
		"cave": return ["cave_floor", Color(1, 1, 1)]
		"sand": return ["sand", Color(1, 1, 1)]
		"sand_cobble": return ["cobble", Color(1.1, 0.94, 0.72)]
		"jungle": return ["grass", Color(0.6, 0.8, 0.5)]
		"jungle_cobble": return ["cobble", Color(0.58, 0.76, 0.54)]
		"hell": return ["hell_floor", Color(0.8, 0.72, 0.68)]
		"hell_stone": return ["stone_floor", Color(0.72, 0.58, 0.55)]
		"snow": return ["snow", Color(0.86, 0.9, 0.98)]
		"snow_stone": return ["cobble", Color(0.8, 0.88, 1.02)]
		"ice": return ["ice_floor", Color(1, 1, 1)]
		"wood": return ["wood", Color(1, 1, 1)]
		"water": return ["cave_floor", Color(0.32, 0.42, 0.48)]
		"swamp": return ["cave_floor", Color(0.4, 0.5, 0.34)]
		"lava": return ["hell_floor", Color(0.5, 0.35, 0.3)]
		_: return ["dirt", Color(1, 1, 1)]


static func material_for(area: Dictionary, map: Dictionary) -> ShaderMaterial:
	var b: Dictionary = area.biome
	var ground: Array = tex_prefix(str(b.ground))
	var second_name := str(b.get("second", ""))
	var second: Array = tex_prefix(second_name) if second_name != "" else ground
	var path_name := str(b.get("path", "dirt"))
	var path: Array = ["path", Color(1, 1, 1)] if path_name in ["dirt", "path"] else tex_prefix(path_name)
	var tint: Color = ground[1]
	# a touch of extra overall tint for special grounds
	if ground[0] == "stone_floor" and str(b.ground) == "stone":
		tint = tint * Color(0.9, 0.93, 1.0)
	# per-biome colour modulation (defined in WorldDB biomes)
	var mod: Color = b.get("modulate", Color(1, 1, 1))
	tint = tint * Color(mod.r, mod.g, mod.b)
	var wt := str(map.get("water_type", ""))
	var shore_kind := 0
	var wet := 0.0
	if wt != "":
		if wt == "lava":
			shore_kind = 2
			wet = 0.0
		else:
			shore_kind = 1
			wet = 0.15
	return MatLib.terrain_material(ground[0], second[0], path[0], tint, wet, shore_kind)


static func compute_heights(map: Dictionary, area: Dictionary) -> void:
	var w: int = map.w; var h: int = map.h
	var heights := PackedFloat32Array(); heights.resize(w * h); heights.fill(0.0)
	if str(area["kind"]) == "wild":
		var ph := float(hash(str(area["id"])) % 1000) * 0.01
		var is_hills: bool = str(area["id"]) in ["stony_field", "tamoe_highland", "dry_hills", "arreat_plateau", "frigid_highlands", "bloody_foothills", "plains_of_despair", "outer_steppes"]
		var amp := 0.5 if is_hills else 0.32
		var dt := str(area.biome.get("ground", ""))
		if dt in ["sand", "hell", "snow"]:
			amp *= 1.15
		var rid_amp := 0.62 if is_hills else 0.28
		if dt in ["sand", "hell", "snow"]:
			rid_amp *= 1.2
		var sp: Vector2i = map.spawn
		for ty in h:
			for tx in w:
				var i := ty * w + tx
				var hh := sin(tx * 0.19 + ph) * 0.5 + sin(ty * 0.16 + ph * 1.7) * 0.5 + sin((tx + ty) * 0.27 + ph * 0.3) * 0.35
				hh *= amp
				# low-frequency ridges & knolls give each wild map some readable relief
				var ridge := sin(tx * 0.075 + ph * 1.3) * cos(ty * 0.06 + ph * 0.7)
				var ridge2 := (sin(tx * 0.12 + ty * 0.09 + ph * 2.1) + sin(tx * 0.05 - ty * 0.11 + ph * 0.4)) * 0.5
				hh += (ridge + ridge2) * rid_amp
				# keep the spawn area easy to read and walk
				var ds := Vector2(tx - sp.x, ty - sp.y).length()
				hh *= lerpf(0.3, 1.0, clampf(ds / 9.0, 0.0, 1.0))
				if map.water[i] == 1:
					hh = -1.1
				elif map.path[i] == 1:
					hh = hh * 0.22
				heights[i] = hh
	map["heights"] = heights


static func cell_height(map: Dictionary, tx: int, ty: int) -> float:
	if not map.has("heights"):
		return 0.0
	if tx < 0 or ty < 0 or tx >= map.w or ty >= map.h:
		return 0.0
	return map.heights[ty * map.w + tx]


static func build(map: Dictionary, area: Dictionary, parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "Terrain"
	parent.add_child(root)
	var w: int = map.w; var h: int = map.h
	if not map.has("heights"):
		compute_heights(map, area)
	var heights: PackedFloat32Array = map["heights"]
	var vw := w + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ty in vw:
		for tx in vw:
			var hsum := 0.0; var cnt := 0
			var rsum := 0.0; var gsum := 0.0
			var wsum := 0.0
			for dy in [-1, 0]:
				for dx in [-1, 0]:
					var cx: int = tx + dx; var cy: int = ty + dy
					if cx < 0 or cy < 0 or cx >= w or cy >= h:
						continue
					var ci: int = cy * w + cx
					hsum += heights[ci]; cnt += 1
					rsum += float(map.second[ci]); gsum += float(map.path[ci])
					wsum += float(map.water[ci])
			var y := hsum / maxf(1.0, float(cnt))
			var n2 := sin(tx * 0.31) * cos(ty * 0.23) * 0.06
			st.set_color(Color(rsum / maxf(1.0, float(cnt)), gsum / maxf(1.0, float(cnt)), wsum / maxf(1.0, float(cnt)), 1.0))
			st.set_uv(Vector2(float(tx) / float(w), float(ty) / float(h)))
			st.add_vertex(Vector3(tx * CELL, y + n2, ty * CELL))
	for ty in h:
		for tx in w:
			var a := ty * vw + tx
			var bidx := a + 1
			var c := a + vw
			var d := c + 1
			st.add_index(a); st.add_index(bidx); st.add_index(c)
			st.add_index(bidx); st.add_index(d); st.add_index(c)
	st.generate_normals()
	st.generate_tangents()
	var mesh := st.commit()
	var mat := material_for(area, map)
	var tmi := MeshInstance3D.new()
	tmi.mesh = mesh
	tmi.material_override = mat
	tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tmi)
	# water / lava plane
	var wt: String = str(map.get("water_type", ""))
	if wt != "":
		var wmat: Material
		if wt == "lava":
			wmat = MatLib.lava_material()
		else:
			var wc := Color(0.05, 0.16, 0.22, 0.88)
			if wt == "swamp":
				wc = Color(0.08, 0.14, 0.07, 0.92)
			wmat = MatLib.water_material(wc)
		var pm := MeshKit.plane(w * CELL + 2.0, h * CELL + 2.0, wmat, Vector3(w * CELL * 0.5, -0.28 if wt != "lava" else -0.35, h * CELL * 0.5), 40)
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(pm)
	# ground dressing (tufts, dry grass, reeds, embers...)
	_dress_ground(map, area, root)
	_build_decals(map, area, root)
	return root


static func _dress_ground(map: Dictionary, area: Dictionary, root: Node3D) -> void:
	var ground_name := str(area.biome.ground)
	match ground_name:
		"grass", "jungle":
			var gtint: Color = Color(1, 1, 1) if ground_name == "grass" else Color(0.62, 0.82, 0.55)
			_build_tufts(map, area, root, "card_grass.png", gtint, 0.95, 0.7, 1.45, false)
			if ground_name == "jungle":
				_build_tufts(map, area, root, "card_fern.png", Color(0.58, 0.78, 0.5), 0.22, 0.85, 1.4, false)
			if str(map.get("water_type", "")) == "swamp":
				_build_tufts(map, area, root, "card_grass.png", Color(0.42, 0.56, 0.34), 0.55, 1.0, 1.9, true)
		"sand":
			_build_tufts(map, area, root, "card_grass.png", Color(0.8, 0.68, 0.42), 0.26, 0.5, 0.95, false)
		"snow":
			_build_tufts(map, area, root, "card_grass.png", Color(0.86, 0.9, 1.0), 0.17, 0.45, 0.85, false)
		"wood":
			_build_tufts(map, area, root, "card_grass.png", Color(0.55, 0.72, 0.45), 0.5, 0.7, 1.3, false)
		"hell", "hell_stone":
			_build_tufts(map, area, root, "card_grass.png", Color(0.34, 0.14, 0.1), 0.14, 0.5, 0.9, false)


static func _build_tufts(map: Dictionary, area: Dictionary, root: Node3D, tex: String, tint: Color, density: float, s_min: float, s_max: float, near_water_only: bool) -> void:
	var w: int = map.w; var h: int = map.h
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(area["id"]) + "tuft" + tex + str(density) + str(near_water_only))
	var transforms: Array[Transform3D] = []
	var target := int(float(w * h) * density)
	var attempts := 0
	while transforms.size() < target and attempts < target * 5 + 8:
		attempts += 1
		var tx := rng.randi_range(1, w - 2); var ty := rng.randi_range(1, h - 2)
		var i := ty * w + tx
		if map.blocked[i] == 1 or map.water[i] == 1 or map.path[i] == 1 or map.second[i] == 1:
			continue
		if near_water_only:
			var near_w := false
			for dy2 in range(-1, 2):
				for dx2 in range(-1, 2):
					var nx: int = tx + dx2; var ny: int = ty + dy2
					if nx >= 0 and ny >= 0 and nx < w and ny < h and map.water[ny * w + nx] == 1:
						near_w = true
			if not near_w:
				continue
		elif rng.randf() > 0.75:
			continue
		var p := Vector3((tx + rng.randf()) * CELL, 0.0, (ty + rng.randf()) * CELL)
		p.y = cell_height(map, tx, ty)
		var s := rng.randf_range(s_min, s_max)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s))
		p.y += 0.42 * s
		transforms.append(Transform3D(basis, p))
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _grass_quad_mesh()
	mm.instance_count = transforms.size()
	for k in transforms.size():
		mm.set_instance_transform(k, transforms[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.material_override = MatLib.card(tex, tint)
	root.add_child(mmi)


static func _grass_quad_mesh() -> ArrayMesh:
	# two crossed quads, 1x0.85m, bottom at y=0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var a := float(k) * PI * 0.5
		var dx := cos(a) * 0.5; var dz := sin(a) * 0.5
		var p0 := Vector3(-dx, -0.42, -dz); var p1 := Vector3(dx, -0.42, dz)
		var p2 := Vector3(dx, 0.42, dz); var p3 := Vector3(-dx, 0.42, -dz)
		st.set_uv(Vector2(1, 1)); st.add_vertex(p0)
		st.set_uv(Vector2(0, 1)); st.add_vertex(p1)
		st.set_uv(Vector2(0, 0)); st.add_vertex(p2)
		st.set_uv(Vector2(1, 0)); st.add_vertex(p3)
		var b := k * 4
		st.add_index(b); st.add_index(b + 1); st.add_index(b + 2)
		st.add_index(b); st.add_index(b + 2); st.add_index(b + 3)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _decal_quad_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := [Vector3(-0.5, 0.0, 0.5), Vector3(0.5, 0.0, 0.5), Vector3(0.5, 0.0, -0.5), Vector3(-0.5, 0.0, -0.5)]
	var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for k in 4:
		st.set_normal(Vector3.UP)
		st.set_tangent(Plane(1.0, 0.0, 0.0, 1.0))
		st.set_uv(uv[k])
		st.add_vertex(p[k])
	st.add_index(0); st.add_index(1); st.add_index(2)
	st.add_index(0); st.add_index(2); st.add_index(3)
	return st.commit()


static func _build_decals(map: Dictionary, area: Dictionary, root: Node3D) -> void:
	var w: int = map.w
	var h: int = map.h
	var kind: String = str(area.get("kind", "wild"))
	var ground: String = str(area.biome.get("ground", ""))
	var wt: String = str(map.get("water_type", ""))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(area["id"]) + "decals")
	var specs: Array = []
	if kind == "town":
		specs = [[14, "decal_leaves.png", Color(1, 1, 1), 1.3, 2.2], [8, "decal_footprints.png", Color(0.8, 0.74, 0.66), 1.3, 1.9]]
	elif kind == "dungeon":
		specs = [[24, "decal_blood.png", Color(0.8, 0.7, 0.7), 1.2, 2.3], [22, "decal_crack.png", Color(1, 1, 1), 1.6, 2.8], [14, "decal_moss.png", Color(0.78, 0.88, 0.78), 1.4, 2.3]]
	else:
		match ground:
			"grass", "jungle":
				specs = [[42, "decal_leaves.png", Color(1, 1, 1), 1.5, 2.5], [26, "decal_moss.png", Color(0.85, 0.95, 0.8), 1.2, 2.2], [22, "decal_footprints.png", Color(0.78, 0.72, 0.64), 1.2, 1.9], [18, "decal_crack.png", Color(1, 1, 1), 1.4, 2.2]]
			"sand":
				specs = [[30, "decal_crack.png", Color(1, 0.95, 0.85), 1.5, 2.4], [20, "decal_footprints.png", Color(0.9, 0.82, 0.68), 1.3, 2.0], [10, "decal_scorch.png", Color(0.9, 0.8, 0.7), 1.2, 2.0]]
			"snow":
				specs = [[32, "decal_footprints.png", Color(0.7, 0.76, 0.88), 1.2, 1.9], [16, "decal_crack.png", Color(0.86, 0.9, 0.98), 1.4, 2.0], [12, "decal_blood.png", Color(0.8, 0.72, 0.78), 1.0, 1.6]]
			"hell", "hell_stone":
				specs = [[32, "decal_scorch.png", Color(1, 0.85, 0.75), 1.4, 2.4], [28, "decal_crack.png", Color(1, 0.9, 0.82), 1.5, 2.4], [12, "decal_blood.png", Color(0.8, 0.6, 0.55), 1.0, 1.8]]
			"wood":
				specs = [[20, "decal_moss.png", Color(0.8, 0.9, 0.75), 1.2, 2.0], [14, "decal_footprints.png", Color(0.7, 0.65, 0.55), 1.2, 1.8]]
			_:
				specs = [[16, "decal_blood.png", Color(0.85, 0.8, 0.8), 1.2, 2.2], [16, "decal_crack.png", Color(1, 1, 1), 1.4, 2.4]]
	if wt == "lava":
		specs = [[22, "decal_scorch.png", Color(1, 0.8, 0.7), 1.4, 2.4], [18, "decal_crack.png", Color(1, 0.88, 0.8), 1.5, 2.4]]
	for sp in specs:
		var count: int = int(sp[0])
		var tex: String = str(sp[1])
		var tint: Color = sp[2]
		var smin: float = float(sp[3])
		var smax: float = float(sp[4])
		var transforms: Array[Transform3D] = []
		var attempts := 0
		while transforms.size() < count and attempts < count * 14:
			attempts += 1
			var tx := rng.randi_range(2, w - 3)
			var ty := rng.randi_range(2, h - 3)
			var i := ty * w + tx
			if map.water[i] == 1 or map.blocked[i] == 1:
				continue
			if map.path[i] == 1 and kind != "dungeon":
				continue
			var p := Vector3((tx + 0.5) * CELL, cell_height(map, tx, ty) + 0.13, (ty + 0.5) * CELL)
			var s := rng.randf_range(smin, smax) * 1.25
			var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, 1.0, s))
			transforms.append(Transform3D(b, p))
		if transforms.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _decal_quad_mesh()
		mm.instance_count = transforms.size()
		for k in transforms.size():
			mm.set_instance_transform(k, transforms[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.material_override = MatLib.decal(tex, tint)
		root.add_child(mmi)
