class_name TerrainBuilder
## Turns a MapGen layout into 3D terrain (splat-shaded mesh, water/lava planes, grass).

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
		"hell": return ["hell_floor", Color(1, 1, 1)]
		"hell_stone": return ["stone_floor", Color(0.82, 0.48, 0.42)]
		"snow": return ["snow", Color(1, 1, 1)]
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
	return MatLib.terrain_material(ground[0], second[0], path[0], tint, 0.15 if map.water_type != "" else 0.0)


static func compute_heights(map: Dictionary, area: Dictionary) -> void:
	var w: int = map.w; var h: int = map.h
	var heights := PackedFloat32Array(); heights.resize(w * h); heights.fill(0.0)
	if str(area["kind"]) == "wild":
		var ph := float(hash(str(area["id"])) % 1000) * 0.01
		var is_hills: bool = str(area["id"]) in ["stony_field", "tamoe_highland", "dry_hills", "arreat_plateau", "frigid_highlands", "bloody_foothills", "plains_of_despair", "outer_steppes"]
		var amp := 0.55 if is_hills else 0.32
		var dt := str(area.biome.get("ground", ""))
		if dt in ["sand", "hell", "snow"]:
			amp *= 1.15
		for ty in h:
			for tx in w:
				var i := ty * w + tx
				var hh := sin(tx * 0.19 + ph) * 0.5 + sin(ty * 0.16 + ph * 1.7) * 0.5 + sin((tx + ty) * 0.27 + ph * 0.3) * 0.35
				hh = hh * amp
				if map.water[i] == 1:
					hh = -1.1
				elif map.path[i] == 1:
					hh = hh * 0.25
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
			for dy in [-1, 0]:
				for dx in [-1, 0]:
					var cx: int = tx + dx; var cy: int = ty + dy
					if cx < 0 or cy < 0 or cx >= w or cy >= h:
						continue
					var ci: int = cy * w + cx
					hsum += heights[ci]; cnt += 1
					rsum += float(map.second[ci]); gsum += float(map.path[ci])
			var y := hsum / maxf(1.0, float(cnt))
			var n2 := sin(tx * 0.31) * cos(ty * 0.23) * 0.06
			st.set_color(Color(rsum / maxf(1.0, float(cnt)), gsum / maxf(1.0, float(cnt)), 0.0, 1.0))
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
	# grass tufts (MultiMesh)
	var ground_name := str(area.biome.ground)
	if ground_name in ["grass", "jungle"]:
		_build_grass(map, area, root)
	return root


static func _build_grass(map: Dictionary, area: Dictionary, root: Node3D) -> void:
	var w: int = map.w; var h: int = map.h
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(area["id"]) + "grass" + str(w))
	var transforms: Array[Transform3D] = []
	var target := int(w * h * 0.95)
	var attempts := 0
	while transforms.size() < target and attempts < target * 4:
		attempts += 1
		var tx := rng.randi_range(1, w - 2); var ty := rng.randi_range(1, h - 2)
		var i := ty * w + tx
		if map.blocked[i] == 1 or map.water[i] == 1 or map.path[i] == 1 or map.second[i] == 1:
			continue
		if rng.randf() > 0.75:
			continue
		var p := Vector3((tx + rng.randf()) * CELL, 0.0, (ty + rng.randf()) * CELL)
		p.y = cell_height(map, tx, ty)
		var s := rng.randf_range(0.7, 1.45)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s))
		p.y += 0.42 * s
		transforms.append(Transform3D(basis, p))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _grass_quad_mesh()
	mm.instance_count = transforms.size()
	for k in transforms.size():
		mm.set_instance_transform(k, transforms[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tint := Color(1, 1, 1) if str(area.biome.ground) == "grass" else Color(0.62, 0.82, 0.55)
	mmi.material_override = MatLib.card("card_grass.png", tint)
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
	return st.commit()
