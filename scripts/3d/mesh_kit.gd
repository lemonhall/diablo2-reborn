class_name MeshKit
## Primitive & procedural mesh helpers for the 3D renderer.

static func attach(parent: Node3D, mi: MeshInstance3D) -> MeshInstance3D:
	parent.add_child(mi)
	return mi


static func mi(mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot
	m.scale = scl
	return m


static func box(size: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mi(m, mat, pos, rot)


static func sphere(r: float, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, segs: int = 16, rings: int = 8) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = segs
	m.rings = rings
	return mi(m, mat, pos, rot, scl)


static func capsule(r: float, h: float, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = max(h, r * 2.0 + 0.001)
	m.radial_segments = 12
	m.rings = 4
	return mi(m, mat, pos, rot, scl)


static func cylinder(r_top: float, r_bot: float, h: float, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, segs: int = 14, cap_top: bool = true) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = segs
	m.rings = 1
	m.cap_top = cap_top
	return mi(m, mat, pos, rot)


static func cone(r: float, h: float, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	return cylinder(0.001, r, h, mat, pos, rot, segs)


static func torus(inner_r: float, outer_r: float, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = inner_r
	m.outer_radius = outer_r
	m.rings = 20
	m.ring_segments = 10
	return mi(m, mat, pos, rot, scl)


static func quad(w: float, h: float, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := QuadMesh.new()
	m.size = Vector2(w, h)
	return mi(m, mat, pos, rot)


static func plane(w: float, d: float, mat: Material, pos: Vector3 = Vector3.ZERO, subdiv: int = 1, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := PlaneMesh.new()
	m.size = Vector2(w, d)
	m.subdivide_width = subdiv
	m.subdivide_depth = subdiv
	return mi(m, mat, pos, rot)


static func prism(size: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, left_to_right: float = 0.5) -> MeshInstance3D:
	var m := PrismMesh.new()
	m.size = size
	m.left_to_right = left_to_right
	return mi(m, mat, pos, rot)


## Cylinder stretched between two points.
static func limb(a: Vector3, b: Vector3, r_top: float, r_bot: float, mat: Material, segs: int = 8) -> MeshInstance3D:
	var d := b - a
	var length := d.length()
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = length
	m.radial_segments = segs
	m.rings = 1
	var node := MeshInstance3D.new()
	node.mesh = m
	node.material_override = mat
	var mid := (a + b) * 0.5
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), mid)
	return node


## Lofted elliptical rings along the Y axis. Rings: Array of Dictionary {y, rx, rz, cx, cz}
static func loft_mesh(rings: Array, segs: int = 14, cap_top: bool = true, cap_bottom: bool = true, u_repeat: float = 1.0, v_scale: float = 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := rings.size()
	var cols := segs + 1
	for i in n:
		var r: Dictionary = rings[i]
		var y: float = r.get("y", 0.0)
		var rx: float = r.get("rx", 0.1)
		var rz: float = r.get("rz", rx)
		var cx: float = r.get("cx", 0.0)
		var cz: float = r.get("cz", 0.0)
		for s in cols:
			var a := TAU * float(s) / float(segs)
			st.set_uv(Vector2(float(s) / float(segs) * u_repeat, y * v_scale))
			st.add_vertex(Vector3(cx + cos(a) * rx, y, cz + sin(a) * rz))
	for i in n - 1:
		for s in segs:
			var i0 := i * cols + s
			var i1 := i0 + 1
			var i2 := i0 + cols
			var i3 := i2 + 1
			st.add_index(i0); st.add_index(i1); st.add_index(i2)
			st.add_index(i1); st.add_index(i3); st.add_index(i2)
	if cap_bottom:
		var r0: Dictionary = rings[0]
		var _ci: int = st.get_aabb().size.x
		var base_idx: int = n * cols
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(Vector3(r0.get("cx", 0.0), r0.get("y", 0.0), r0.get("cz", 0.0)))
		for s in segs:
			var i0 := s
			var i1 := s + 1
			st.add_index(base_idx); st.add_index(i0); st.add_index(i1)
	if cap_top:
		var rt: Dictionary = rings[n - 1]
		var base_idx2: int = n * cols + (1 if cap_bottom else 0)
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(Vector3(rt.get("cx", 0.0), rt.get("y", 0.0), rt.get("cz", 0.0)))
		var o := (n - 1) * cols
		for s in segs:
			var i0 := o + s
			var i1 := o + s + 1
			st.add_index(base_idx2); st.add_index(i1); st.add_index(i0)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func loft(rings: Array, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, segs: int = 14, cap_top: bool = true, cap_bottom: bool = true, u_repeat: float = 1.0, v_scale: float = 1.0) -> MeshInstance3D:
	var mesh := loft_mesh(rings, segs, cap_top, cap_bottom, u_repeat, v_scale)
	return mi(mesh, mat, pos, rot)


## Displaced sphere rock (smooth, lumpy).
static func rock_mesh(seed: int, lon: int = 14, lat: int = 9, roughness: float = 0.22, flatten: float = 0.45) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var freqs: Array[Vector3] = []
	var phases: Array[float] = []
	var amps: Array[float] = []
	for k in 4:
		freqs.append(Vector3(rng.randf_range(-2.6, 2.6), rng.randf_range(-2.6, 2.6), rng.randf_range(-2.6, 2.6)))
		phases.append(rng.randf_range(0.0, TAU))
		amps.append(1.0 / (k + 1.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := lon + 1
	for i in lat + 1:
		# from bottom to top so the winding matches loft()
		var theta := PI * (1.0 - float(i) / float(lat))
		var y := cos(theta)
		var rr := sin(theta)
		for j in cols:
			var phi := TAU * float(j % lon) / float(lon)
			var dirv := Vector3(rr * cos(phi), y, rr * sin(phi))
			var nsum := 0.0
			for k in 4:
				nsum += sin(dirv.dot(freqs[k]) + phases[k]) * amps[k]
			var rad := 1.0 + nsum * roughness
			var pos := dirv * rad
			if pos.y < -flatten * 0.5:
				pos.y = -flatten * 0.5 + (pos.y + flatten * 0.5) * 0.2
			st.set_uv(Vector2(phi / TAU * 2.0, float(i) / float(lat)))
			st.add_vertex(pos)
	for i in lat:
		for j in lon:
			var i0 := i * cols + j
			var i1 := i0 + 1
			var i2 := i0 + cols
			var i3 := i2 + 1
			st.add_index(i0); st.add_index(i1); st.add_index(i2)
			st.add_index(i1); st.add_index(i3); st.add_index(i2)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func rock(seed: int, size: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO, rot_y: float = 0.0, roughness: float = 0.22) -> MeshInstance3D:
	var mesh := rock_mesh(seed, 14, 9, roughness)
	var node := mi(mesh, mat, pos, Vector3(0, rot_y, 0), size)
	return node


## Flat ring mesh in XZ plane (inner/outer radius) with UVs, used for AoE effects.
static func ring_mesh(inner: float, outer: float, segs: int = 40) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in segs + 1:
		var a := TAU * float(s) / float(segs)
		var d := Vector3(cos(a), 0, sin(a))
		st.set_uv(Vector2(float(s) / float(segs), 0.0)); st.add_vertex(d * inner)
		st.set_uv(Vector2(float(s) / float(segs), 1.0)); st.add_vertex(d * outer)
	for s in segs:
		var i0 := s * 2
		st.add_index(i0); st.add_index(i0 + 1); st.add_index(i0 + 2)
		st.add_index(i0 + 1); st.add_index(i0 + 3); st.add_index(i0 + 2)
	st.generate_normals()
	return st.commit()


## Disc mesh in XZ plane (fan) with UVs (y = 0).
static func disc_mesh(radius: float = 1.0, segs: int = 32) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(Vector3.ZERO)
	for s in segs + 1:
		var a := TAU * float(s) / float(segs)
		st.set_uv(Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5))
		st.add_vertex(Vector3(cos(a), 0, sin(a)) * radius)
	for s in segs:
		st.add_index(0); st.add_index(s + 1); st.add_index(s + 2)
	st.generate_normals()
	return st.commit()


## Sweeps an elliptical cross-section along a polyline (hair strands, horns, tails, fingers, blades, limbs).
## points: Array[Vector3]; radii: Array[float] (or [start, end]); flatten: (x, z) scale of the cross-section.
static func sweep_mesh(points: Array, radii: Array, segs: int = 10, caps: bool = true, flatten: Vector2 = Vector2(1, 1)) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = points.size()
	if n < 2:
		return st.commit()
	var tangents: Array[Vector3] = []
	for i in n:
		var a: Vector3 = points[maxi(0, i - 1)]
		var b: Vector3 = points[mini(n - 1, i + 1)]
		var tv: Vector3 = (b - a)
		if tv.length() < 1e-6:
			tv = Vector3.UP
		tangents.append(tv.normalized())
	# initial frame
	var t0: Vector3 = tangents[0]
	var n0: Vector3 = Vector3.UP.cross(t0)
	if n0.length() < 0.01:
		n0 = Vector3.RIGHT.cross(t0)
	if n0.length() < 0.01:
		n0 = Vector3.FORWARD
	n0 = n0.normalized()
	var normals: Array[Vector3] = [n0]
	for i in range(1, n):
		var prev: Vector3 = normals[i - 1]
		var tv2: Vector3 = tangents[i]
		var nn: Vector3 = prev - tv2 * prev.dot(tv2)
		if nn.length() < 1e-5:
			nn = Vector3.UP.cross(tv2)
			if nn.length() < 1e-4:
				nn = Vector3.RIGHT.cross(tv2)
		normals.append(nn.normalized())
	var cols: int = segs + 1
	var r0: float = float(radii[0]) if radii.size() == 1 else float(radii[0])
	var r1: float = float(radii[radii.size() - 1]) if radii.size() > 1 else r0
	for i in n:
		var p: Vector3 = points[i]
		var tv3: Vector3 = tangents[i]
		var nn2: Vector3 = normals[i]
		var bb: Vector3 = nn2.cross(tv3).normalized()
		var rr: float = r0
		if radii.size() > 1:
			if radii.size() == n:
				rr = float(radii[i])
			else:
				rr = lerpf(r0, r1, float(i) / float(n - 1))
		for s in cols:
			var ang: float = TAU * float(s % segs) / float(segs)
			var vx: float = cos(ang) * rr * flatten.x
			var vy: float = sin(ang) * rr * flatten.y
			var v: Vector3 = p + nn2 * vx + bb * vy
			st.set_uv(Vector2(float(s) / float(segs), float(i) / float(n - 1)))
			st.add_vertex(v)
	for i in n - 1:
		for s in segs:
			var i0: int = i * cols + s
			var i1: int = i0 + 1
			var i2: int = i0 + cols
			var i3: int = i2 + 1
			st.add_index(i0); st.add_index(i1); st.add_index(i2)
			st.add_index(i1); st.add_index(i3); st.add_index(i2)
	if caps:
		# bottom cap
		var c0: Vector3 = points[0] - tangents[0] * (r0 * 0.15)
		var base_idx: int = n * cols
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(c0)
		for s in segs:
			st.add_index(base_idx); st.add_index(s); st.add_index(s + 1)
		# top cap
		var c1: Vector3 = points[n - 1] + tangents[n - 1] * (r1 * 0.15)
		var base_idx2: int = n * cols + 1
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(c1)
		var o: int = (n - 1) * cols
		for s in segs:
			st.add_index(base_idx2); st.add_index(o + s + 1); st.add_index(o + s)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func sweep(points: Array, radii: Array, mat: Material, segs: int = 10, caps: bool = true, flatten: Vector2 = Vector2(1, 1)) -> MeshInstance3D:
	var mesh := sweep_mesh(points, radii, segs, caps, flatten)
	return mi(mesh, mat)
