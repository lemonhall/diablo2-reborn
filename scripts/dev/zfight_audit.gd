extends Node
## Headless QA: find axis-independent coplanar, same-facing, overlapping
## triangles in the generated props. Those pairs are exactly the ones that
## show up as striped Z-fighting flicker when the camera moves.
## Run: --scenario=zfight_audit (logs ZFIGHT_PAIR / ZFIGHT_PROP_SUMMARY).

const PROP_NAMES := [
	"banner", "barrel1", "barrel2", "bones1", "bones2", "bush3", "bush4", "bush_flower2",
	"cart1", "chest1", "crate1", "crate2", "mushroom1", "mushroom2", "pillar1", "pillar2",
	"rock1", "rock3", "rock_ice", "rubble1", "rubble2", "sarcophagus", "signpost", "skull1",
	"stalagmite1", "stalagmite2", "tombstone1", "tombstone2", "tombstone3", "tombstone4",
	"torch", "tuft1", "tuft2", "tuft_dry", "web",
	"campfire", "walltorch", "stash", "ruin_wall", "ruin_arch", "abandoned_camp", "fallen_log",
	"standing_stones", "grave_cluster", "obelisk", "wall_drape", "wall_skull",
	"portal_purple", "portal_red", "portal_blue", "waypoint",
]

var _reported := 0
var _prop_reports := 0
var _total_pairs := 0


func run(host: Node) -> void:
	print("ZFIGHT_AUDIT START props=", PROP_NAMES.size())
	for seed_val in [0, 1, 2]:
		for nm in PROP_NAMES:
			var p: Node3D = PropFactory.make(str(nm), seed_val)
			if p == null:
				continue
			host.add_child(p)
			await host.get_tree().process_frame
			_audit_one(str(nm), seed_val, p)
			p.queue_free()
			await host.get_tree().process_frame
	print("ZFIGHT_AUDIT DONE prop_hits=", _prop_reports, " pairs=", _total_pairs, " printed=", _reported)
	host.get_tree().quit(0)


func _audit_one(prop_name: String, seed_val: int, root: Node3D) -> void:
	var faces: Array = []
	_collect_meshes(root, faces)
	var groups: Dictionary = {}
	for f in faces:
		var key: String = str(f["key"])
		if not groups.has(key):
			groups[key] = []
		groups[key].append(f)
	var local_reports: Dictionary = {}
	var local_count := 0
	for key in groups.keys():
		var g: Array = groups[key]
		if g.size() < 2:
			continue
		var n: Vector3 = (g[0]["n"] as Vector3).normalized()
		var up: Vector3 = Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT
		var u: Vector3 = up.cross(n).normalized()
		var v: Vector3 = n.cross(u).normalized()
		for ia in g.size():
			var a: Dictionary = g[ia]
			var pa: PackedVector2Array = _project(a, u, v)
			var boxa: Rect2 = _tri_rect(pa)
			for ib in range(ia + 1, g.size()):
				var b: Dictionary = g[ib]
				# Buckets use rounded normals/offsets, so confirm real coplanarity
				# before reporting (a few mm of separation is not Z-fighting).
				if ((a["n"] as Vector3) - (b["n"] as Vector3)).length() > 0.002:
					continue
				if absf((a["n"] as Vector3).dot(b["p0"] as Vector3) - float(a["d"])) > 0.001:
					continue
				var pb: PackedVector2Array = _project(b, u, v)
				if not boxa.intersects(_tri_rect(pb), false):
					continue
				var overlap: float = _min_sat_overlap(pa, pb)
				if overlap <= 0.002:
					continue
				var sig: String = "%s|%s|%s|%s" % [str(a["node_path"]), str(b["node_path"]), str(a["mesh"]), str(b["mesh"])]
				if local_reports.has(sig):
					continue
				local_reports[sig] = true
				local_count += 1
				_total_pairs += 1
				if _reported < 220:
					_reported += 1
					print("ZFIGHT_PAIR prop=", prop_name, " seed=", seed_val, " overlap=", snappedf(overlap, 0.001), " n=", snappedf(n.x, 0.01), ",", snappedf(n.y, 0.01), ",", snappedf(n.z, 0.01), " plane_d=", snappedf(float(a["d"]), 0.001), " A=", _desc(a), " B=", _desc(b))
	if local_count > 0:
		_prop_reports += 1
		print("ZFIGHT_PROP_SUMMARY prop=", prop_name, " seed=", seed_val, " pairs=", local_count, " tris=", faces.size())


func _collect_meshes(n: Node, out_meshes: Array, tri_counter: Dictionary = {}) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null and mi.visible:
			_mesh_triangles(mi, out_meshes, tri_counter)
	for c in n.get_children():
		_collect_meshes(c, out_meshes, tri_counter)


func _mat_id(f: Dictionary) -> int:
	var m = f.get("mat", null)
	if m == null:
		return 0
	return m.get_instance_id()


func _mat_desc(m) -> String:
	if m == null:
		return "null"
	if m is StandardMaterial3D:
		return "Std:" + (m as StandardMaterial3D).albedo_color.to_html(false)
	return m.get_class()


func _desc(f: Dictionary) -> String:
	return "%s/%s/%s@%s pos=%s" % [str(f["parent"]), str(f["mesh"]), _mat_desc(f.get("mat", null)), str(f["node_path"]).split("/")[-1], str(f.get("lpos", ""))]


func _mesh_triangles(mi: MeshInstance3D, out_faces: Array, tri_counter: Dictionary) -> void:
	var mesh: Mesh = mi.mesh
	var xf: Transform3D = mi.global_transform
	var parent_desc: String = str(mi.get_parent().name) if mi.get_parent() != null else "?"
	for s in mesh.get_surface_count():
		var arr: Array = []
		if mesh.has_method("surface_get_arrays"):
			arr = mesh.surface_get_arrays(s)
		if arr.is_empty():
			continue
		var verts = arr[Mesh.ARRAY_VERTEX]
		if verts == null:
			continue
		var indices = arr[Mesh.ARRAY_INDEX]
		var tri_n: int = int(indices.size()) / 3 if indices != null and indices.size() > 0 else int(verts.size()) / 3
		for ti in tri_n:
			var i0: int = int(indices[ti * 3]) if indices != null and indices.size() > 0 else ti * 3
			var i1: int = int(indices[ti * 3 + 1]) if indices != null and indices.size() > 0 else ti * 3 + 1
			var i2: int = int(indices[ti * 3 + 2]) if indices != null and indices.size() > 0 else ti * 3 + 2
			var p0: Vector3 = xf * (verts[i0] as Vector3)
			var p1: Vector3 = xf * (verts[i1] as Vector3)
			var p2: Vector3 = xf * (verts[i2] as Vector3)
			var cr: Vector3 = (p1 - p0).cross(p2 - p0)
			if cr.length_squared() < 1e-14:
				continue
			var n: Vector3 = cr.normalized()
			var qn := Vector3i(roundi(n.x * 100.0), roundi(n.y * 100.0), roundi(n.z * 100.0))
			var d: float = n.dot(p0)
			var key: String = "%d|%d|%d|%d" % [qn.x, qn.y, qn.z, roundi(d * 100.0)]
			tri_counter["n"] = int(tri_counter.get("n", 0)) + 1
			var mat: Material = mi.material_override
			if mat == null and mesh is ArrayMesh:
				mat = (mesh as ArrayMesh).surface_get_material(s)
			out_faces.append({
				"p0": p0, "p1": p1, "p2": p2, "n": n, "d": d, "key": key,
				"tri_id": int(tri_counter["n"]), "mat": mat, "mesh": mesh.get_class(),
				"parent": parent_desc, "node_path": str(mi.get_path()),
				"lpos": str(mi.position.snapped(Vector3(0.01, 0.01, 0.01))),
			})


func _project(f: Dictionary, u: Vector3, v: Vector3) -> PackedVector2Array:
	return PackedVector2Array([Vector2((f["p0"] as Vector3).dot(u), (f["p0"] as Vector3).dot(v)), Vector2((f["p1"] as Vector3).dot(u), (f["p1"] as Vector3).dot(v)), Vector2((f["p2"] as Vector3).dot(u), (f["p2"] as Vector3).dot(v))])


func _tri_rect(t: PackedVector2Array) -> Rect2:
	var r := Rect2(t[0], Vector2.ZERO)
	for i in [1, 2]:
		r = r.expand(t[i])
	return r


func _min_sat_overlap(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best := 1e9
	for t in [a, b]:
		for i in 3:
			var e: Vector2 = t[(i + 1) % 3] - t[i]
			var axis := Vector2(-e.y, e.x).normalized()
			var amin := 1e9
			var amax := -1e9
			for p in a:
				var x: float = p.dot(axis)
				amin = minf(amin, x); amax = maxf(amax, x)
			var bmin := 1e9
			var bmax := -1e9
			for p in b:
				var x: float = p.dot(axis)
				bmin = minf(bmin, x); bmax = maxf(bmax, x)
			var ov: float = minf(amax, bmax) - maxf(amin, bmin)
			if ov < best:
				best = ov
	return best
