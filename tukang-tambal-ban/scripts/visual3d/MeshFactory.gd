class_name MeshFactory
extends RefCounted

## Pembangun & cache mesh 3D low-poly prosedural di sisi CPU sesuai VISUAL_STYLE_GUIDE.md §4.
## - Semua segmen dijaga rendah (box 0 subdiv, cyl 10, sphere 12x6, capsule 10x4, torus 12x8, slab 44 tris).
## - Mesh digabung di CPU menjadi satu ArrayMesh berwarna verteks sebelum diunggah ke GPU.
## - Tidak pernah memanggil mesh.surface_get_arrays() di runtime gameplay.

static var _mesh_cache: Dictionary[String, ArrayMesh] = {}
static var _tri_counts: Dictionary[String, int] = {}
static var _prim_cache: Dictionary[String, Array] = {}


class MeshBuilder:
	extends RefCounted

	const SHADE_UP_TINT := Color("FFF6E2")
	const SHADE_DOWN_TINT := Color("422818")
	const SHADE_SIDE_DARK := Color("4A2E1C")
	const SHADE_SIDE_LIGHT := Color("FFF3D6")

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func triangle_count() -> int:
		return indices.size() / 3

	static func _shade_vertex_color(base_c: Color, normal_world: Vector3) -> Color:
		# Gradien hemisphere hangat yang dipanggang ke warna verteks (tanpa shader tambahan!):
		# Permukaan menghadap atas sedikit lebih cerah keemasan, sisi bawah masuk ke bayangan karamel hangat.
		if base_c.a < 0.99:
			return base_c
		var up_dot: float = clampf(normal_world.y, -1.0, 1.0)
		var side_dot: float = clampf(normal_world.x * 0.55 - normal_world.z * 0.35, -1.0, 1.0)
		var c: Color = base_c
		if up_dot > 0.0:
			c = c.lerp(SHADE_UP_TINT, up_dot * 0.065)
		elif up_dot < 0.0:
			c = c.lerp(SHADE_DOWN_TINT, (-up_dot) * 0.24)
		if side_dot < 0.0:
			c = c.lerp(SHADE_SIDE_DARK, (-side_dot) * 0.085)
		elif side_dot > 0.0:
			c = c.lerp(SHADE_SIDE_LIGHT, side_dot * 0.035)
		c.a = base_c.a
		return c

	func add_tri(v0: Vector3, v1: Vector3, v2: Vector3, n0: Vector3, n1: Vector3, n2: Vector3, c: Color) -> void:
		var base: int = verts.size()
		var n_avg: Vector3 = (n0 + n1 + n2).normalized()
		var cross: Vector3 = (v1 - v0).cross(v2 - v0)
		verts.resize(base + 3)
		normals.resize(base + 3)
		colors.resize(base + 3)
		verts[base] = v0
		verts[base + 1] = v1
		verts[base + 2] = v2
		normals[base] = n0
		normals[base + 1] = n1
		normals[base + 2] = n2
		colors[base] = _shade_vertex_color(c, n0)
		colors[base + 1] = _shade_vertex_color(c, n1)
		colors[base + 2] = _shade_vertex_color(c, n2)
		var ib: int = indices.size()
		indices.resize(ib + 3)
		indices[ib] = base
		if cross.dot(n_avg) > 0.0:
			indices[ib + 1] = base + 2
			indices[ib + 2] = base + 1
		else:
			indices[ib + 1] = base + 1
			indices[ib + 2] = base + 2

	func add_quad(v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3, n0: Vector3, n1: Vector3, n2: Vector3, n3: Vector3, c: Color) -> void:
		var base: int = verts.size()
		var n_avg: Vector3 = (n0 + n1 + n2 + n3).normalized()
		var cross: Vector3 = (v1 - v0).cross(v2 - v0)
		verts.resize(base + 4)
		normals.resize(base + 4)
		colors.resize(base + 4)
		verts[base] = v0
		verts[base + 1] = v1
		verts[base + 2] = v2
		verts[base + 3] = v3
		normals[base] = n0
		normals[base + 1] = n1
		normals[base + 2] = n2
		normals[base + 3] = n3
		colors[base] = _shade_vertex_color(c, n0)
		colors[base + 1] = _shade_vertex_color(c, n1)
		colors[base + 2] = _shade_vertex_color(c, n2)
		colors[base + 3] = _shade_vertex_color(c, n3)
		var ib: int = indices.size()
		indices.resize(ib + 6)
		if cross.dot(n_avg) > 0.0:
			# Swap winding menjadi CW
			indices[ib] = base
			indices[ib + 1] = base + 2
			indices[ib + 2] = base + 1
			indices[ib + 3] = base
			indices[ib + 4] = base + 3
			indices[ib + 5] = base + 2
		else:
			indices[ib] = base
			indices[ib + 1] = base + 1
			indices[ib + 2] = base + 2
			indices[ib + 3] = base
			indices[ib + 4] = base + 2
			indices[ib + 5] = base + 3

	func add_shadow_disc(xform: Transform3D, segments: int, radius: float, center_alpha: float) -> void:
		var base: int = verts.size()
		var n_up: Vector3 = (xform.basis.inverse().transposed() * Vector3.UP).normalized()
		var center_col := Color(Palette.SHADOW_BLOB.r, Palette.SHADOW_BLOB.g, Palette.SHADOW_BLOB.b, center_alpha)
		var edge_col := Color(Palette.SHADOW_BLOB.r, Palette.SHADOW_BLOB.g, Palette.SHADOW_BLOB.b, 0.0)
		verts.resize(base + 1 + segments)
		normals.resize(base + 1 + segments)
		colors.resize(base + 1 + segments)
		verts[base] = xform * Vector3.ZERO
		normals[base] = n_up
		colors[base] = center_col
		var step_a: float = TAU / float(segments)
		for s: int in segments:
			var a: float = step_a * float(s)
			verts[base + 1 + s] = xform * Vector3(cos(a) * radius, 0.0, sin(a) * radius)
			normals[base + 1 + s] = n_up
			colors[base + 1 + s] = edge_col
		var ib: int = indices.size()
		indices.resize(ib + segments * 3)
		for s: int in segments:
			var next_s: int = ((s + 1) % segments) + 1
			var o: int = ib + s * 3
			indices[o] = base
			indices[o + 1] = base + s + 1
			indices[o + 2] = base + next_s

	func add_ao_strip(xform: Transform3D, width: float, depth: float, alpha_inner: float) -> void:
		var base: int = verts.size()
		var hw: float = width * 0.5
		var n_up: Vector3 = (xform.basis.inverse().transposed() * Vector3.UP).normalized()
		var c_in := Color(Palette.SHADOW_BLOB.r, Palette.SHADOW_BLOB.g, Palette.SHADOW_BLOB.b, alpha_inner)
		var c_out := Color(Palette.SHADOW_BLOB.r, Palette.SHADOW_BLOB.g, Palette.SHADOW_BLOB.b, 0.0)
		verts.resize(base + 4)
		normals.resize(base + 4)
		colors.resize(base + 4)
		verts[base] = xform * Vector3(-hw, 0.0, 0.0)
		verts[base + 1] = xform * Vector3(hw, 0.0, 0.0)
		verts[base + 2] = xform * Vector3(hw, 0.0, depth)
		verts[base + 3] = xform * Vector3(-hw, 0.0, depth)
		normals[base] = n_up
		normals[base + 1] = n_up
		normals[base + 2] = n_up
		normals[base + 3] = n_up
		colors[base] = c_in
		colors[base + 1] = c_in
		colors[base + 2] = c_out
		colors[base + 3] = c_out
		var ib: int = indices.size()
		indices.resize(ib + 6)
		indices[ib] = base
		indices[ib + 1] = base + 1
		indices[ib + 2] = base + 2
		indices[ib + 3] = base
		indices[ib + 4] = base + 2
		indices[ib + 5] = base + 3

	func append_arrays(prim_arrays: Array, xform: Transform3D, c: Color) -> void:
		var pv: PackedVector3Array = prim_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var pn: PackedVector3Array = prim_arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
		var pi: PackedInt32Array = prim_arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
		var base: int = verts.size()
		var v_cnt: int = pv.size()
		var i_cnt: int = pi.size()
		var n_basis: Basis = xform.basis.inverse().transposed()
		var det_neg: bool = xform.basis.determinant() < 0.0
		verts.resize(base + v_cnt)
		normals.resize(base + v_cnt)
		colors.resize(base + v_cnt)
		for i: int in v_cnt:
			var n_w: Vector3 = (n_basis * pn[i]).normalized()
			var dst: int = base + i
			verts[dst] = xform * pv[i]
			normals[dst] = n_w
			colors[dst] = _shade_vertex_color(c, n_w)
		var ib: int = indices.size()
		indices.resize(ib + i_cnt)
		if not det_neg:
			for i: int in i_cnt:
				indices[ib + i] = base + pi[i]
		else:
			for t: int in range(0, i_cnt, 3):
				indices[ib + t] = base + pi[t]
				indices[ib + t + 1] = base + pi[t + 2]
				indices[ib + t + 2] = base + pi[t + 1]

	func add_box(xform: Transform3D, size: Vector3, c: Color) -> void:
		var scaled: Transform3D = xform.scaled_local(size)
		append_arrays(MeshFactory._prim_box(), scaled, c)

	func add_cylinder(xform: Transform3D, radius_top: float, radius_bot: float, height: float, c: Color, segs: int = 10) -> void:
		if absf(radius_top - radius_bot) < 0.0005 and radius_top > 0.0005:
			var scaled: Transform3D = xform.scaled_local(Vector3(radius_top, height, radius_top))
			append_arrays(MeshFactory._prim_unit_cylinder(segs), scaled, c)
		else:
			var arr: Array = MeshFactory._prim_cylinder(radius_top, radius_bot, height, segs)
			append_arrays(arr, xform, c)

	func add_sphere(xform: Transform3D, radius_vec: Vector3, c: Color) -> void:
		var scaled: Transform3D = xform.scaled_local(radius_vec * 2.0)
		var max_r: float = maxf(absf(radius_vec.x), maxf(absf(radius_vec.y), absf(radius_vec.z)))
		append_arrays(MeshFactory._prim_sphere_lod(max_r), scaled, c)

	func add_capsule(xform: Transform3D, radius: float, height: float, c: Color) -> void:
		var arr: Array = MeshFactory._prim_capsule(radius, height)
		append_arrays(arr, xform, c)

	func add_torus(xform: Transform3D, inner_r: float, outer_r: float, c: Color) -> void:
		var arr: Array = MeshFactory._prim_torus(inner_r, outer_r)
		append_arrays(arr, xform, c)

	func add_rounded_slab(xform: Transform3D, size: Vector3, bevel: float, c: Color) -> void:
		var hx: float = maxf(0.01, size.x * 0.5)
		var hy: float = maxf(0.01, size.y * 0.5)
		var hz: float = maxf(0.01, size.z * 0.5)
		var min_h: float = minf(hx, minf(hy, hz))
		var b: float = clampf(bevel, 0.002, 0.90 * min_h)
		var ix: float = hx - b
		var iy: float = hy - b
		var iz: float = hz - b

		var n_basis: Basis = xform.basis.inverse().transposed()
		var n_px: Vector3 = (n_basis * Vector3.RIGHT).normalized()
		var n_nx: Vector3 = (n_basis * Vector3.LEFT).normalized()
		var n_py: Vector3 = (n_basis * Vector3.UP).normalized()
		var n_ny: Vector3 = (n_basis * Vector3.DOWN).normalized()
		var n_pz: Vector3 = (n_basis * Vector3.BACK).normalized()
		var n_nz: Vector3 = (n_basis * Vector3.FORWARD).normalized()

		# 6 flat faces (12 tris)
		add_quad(
			xform * Vector3(hx, -iy, -iz), xform * Vector3(hx, iy, -iz),
			xform * Vector3(hx, iy, iz), xform * Vector3(hx, -iy, iz),
			n_px, n_px, n_px, n_px, c
		)
		add_quad(
			xform * Vector3(-hx, -iy, iz), xform * Vector3(-hx, iy, iz),
			xform * Vector3(-hx, iy, -iz), xform * Vector3(-hx, -iy, -iz),
			n_nx, n_nx, n_nx, n_nx, c
		)
		add_quad(
			xform * Vector3(-ix, hy, -iz), xform * Vector3(-ix, hy, iz),
			xform * Vector3(ix, hy, iz), xform * Vector3(ix, hy, -iz),
			n_py, n_py, n_py, n_py, c
		)
		add_quad(
			xform * Vector3(-ix, -hy, iz), xform * Vector3(-ix, -hy, -iz),
			xform * Vector3(ix, -hy, -iz), xform * Vector3(ix, -hy, iz),
			n_ny, n_ny, n_ny, n_ny, c
		)
		add_quad(
			xform * Vector3(-ix, -iy, hz), xform * Vector3(-ix, iy, hz),
			xform * Vector3(ix, iy, hz), xform * Vector3(ix, -iy, hz),
			n_pz, n_pz, n_pz, n_pz, c
		)
		add_quad(
			xform * Vector3(ix, -iy, -hz), xform * Vector3(ix, iy, -hz),
			xform * Vector3(-ix, iy, -hz), xform * Vector3(-ix, -iy, -hz),
			n_nz, n_nz, n_nz, n_nz, c
		)

		# 12 beveled edge ribbons (24 tris) with smooth outward normals
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var n_edge: Vector3 = (n_basis * Vector3(0.0, sy, sz).normalized()).normalized()
				var p0: Vector3 = xform * Vector3(-ix, sy * hy, sz * iz)
				var p1: Vector3 = xform * Vector3(ix, sy * hy, sz * iz)
				var p2: Vector3 = xform * Vector3(ix, sy * iy, sz * hz)
				var p3: Vector3 = xform * Vector3(-ix, sy * iy, sz * hz)
				add_quad(p0, p1, p2, p3, n_edge, n_edge, n_edge, n_edge, c)

		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var n_edge: Vector3 = (n_basis * Vector3(sx, 0.0, sz).normalized()).normalized()
				var p0: Vector3 = xform * Vector3(sx * hx, -iy, sz * iz)
				var p1: Vector3 = xform * Vector3(sx * hx, iy, sz * iz)
				var p2: Vector3 = xform * Vector3(sx * ix, iy, sz * hz)
				var p3: Vector3 = xform * Vector3(sx * ix, -iy, sz * hz)
				add_quad(p0, p1, p2, p3, n_edge, n_edge, n_edge, n_edge, c)

		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var n_edge: Vector3 = (n_basis * Vector3(sx, sy, 0.0).normalized()).normalized()
				var p0: Vector3 = xform * Vector3(sx * hx, sy * iy, -iz)
				var p1: Vector3 = xform * Vector3(sx * hx, sy * iy, iz)
				var p2: Vector3 = xform * Vector3(sx * ix, sy * hy, iz)
				var p3: Vector3 = xform * Vector3(sx * ix, sy * hy, -iz)
				add_quad(p0, p1, p2, p3, n_edge, n_edge, n_edge, n_edge, c)

		# 8 corner triangles (8 tris)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var n_corner: Vector3 = (n_basis * Vector3(sx, sy, sz).normalized()).normalized()
					var px: Vector3 = xform * Vector3(sx * hx, sy * iy, sz * iz)
					var py: Vector3 = xform * Vector3(sx * ix, sy * hy, sz * iz)
					var pz: Vector3 = xform * Vector3(sx * ix, sy * iy, sz * hz)
					add_tri(px, py, pz, n_corner, n_corner, n_corner, c)

	func add_lathe(xform: Transform3D, profile: PackedVector2Array, seg_colors: PackedColorArray, segments: int = 12) -> void:
		if profile.size() < 2:
			return
		var segs: int = clampi(segments, 3, 48)
		var n_basis: Basis = xform.basis.inverse().transposed()
		var pts_count: int = profile.size()

		# Hitung normal 2D per segmen profil (x = radius, y = tinggi)
		var seg_normals: Array[Vector2] = []
		for i: int in pts_count - 1:
			var dp: Vector2 = profile[i + 1] - profile[i]
			var n2d := Vector2(dp.y, -dp.x)
			if n2d.length_squared() < 1e-8:
				n2d = Vector2.RIGHT
			else:
				n2d = n2d.normalized()
			seg_normals.append(n2d)

		for i: int in pts_count - 1:
			var p_bot: Vector2 = profile[i]
			var p_top: Vector2 = profile[i + 1]
			if p_bot.distance_squared_to(p_top) < 1e-8:
				continue
			var col: Color = seg_colors[mini(i, seg_colors.size() - 1)]
			var n_seg: Vector2 = seg_normals[i]
			var n_bot2: Vector2 = n_seg
			var n_top2: Vector2 = n_seg

			# Haluskan lipatan < 40 deg (VISUAL_STYLE_GUIDE §4.1)
			if i > 0:
				var prev_n: Vector2 = seg_normals[i - 1]
				if prev_n.angle_to(n_seg) < deg_to_rad(40.0) and absf(prev_n.angle_to(n_seg)) < deg_to_rad(40.0):
					n_bot2 = (prev_n + n_seg).normalized()
			if i < pts_count - 2:
				var next_n: Vector2 = seg_normals[i + 1]
				if absf(n_seg.angle_to(next_n)) < deg_to_rad(40.0):
					n_top2 = (n_seg + next_n).normalized()

			for s: int in segs:
				var a0: float = TAU * float(s) / float(segs)
				var a1: float = TAU * float(s + 1) / float(segs)
				var c0: float = cos(a0)
				var s0: float = sin(a0)
				var c1: float = cos(a1)
				var s1: float = sin(a1)

				var v00 := xform * Vector3(p_bot.x * c0, p_bot.y, p_bot.x * s0)
				var v10 := xform * Vector3(p_bot.x * c1, p_bot.y, p_bot.x * s1)
				var v11 := xform * Vector3(p_top.x * c1, p_top.y, p_top.x * s1)
				var v01 := xform * Vector3(p_top.x * c0, p_top.y, p_top.x * s0)

				var n00 := (n_basis * Vector3(n_bot2.x * c0, n_bot2.y, n_bot2.x * s0)).normalized()
				var n10 := (n_basis * Vector3(n_bot2.x * c1, n_bot2.y, n_bot2.x * s1)).normalized()
				var n11 := (n_basis * Vector3(n_top2.x * c1, n_top2.y, n_top2.x * s1)).normalized()
				var n01 := (n_basis * Vector3(n_top2.x * c0, n_top2.y, n_top2.x * s0)).normalized()

				add_quad(v00, v10, v11, v01, n00, n10, n11, n01, col)

	func add_checker_plane(xform: Transform3D, width: float, depth: float, cols: int, rows: int, color_a: Color, color_b: Color) -> void:
		var cw: float = width / float(cols)
		var cd: float = depth / float(rows)
		var x0_base: float = -width * 0.5
		var z0_base: float = -depth * 0.5
		var n_up: Vector3 = (xform.basis.inverse().transposed() * Vector3.UP).normalized()
		for r: int in rows:
			for col_i: int in cols:
				var c: Color = color_a if ((r + col_i) % 2 == 0) else color_b
				var x0: float = x0_base + float(col_i) * cw
				var x1: float = x0 + cw
				var z0: float = z0_base + float(r) * cd
				var z1: float = z0 + cd
				var p0 := xform * Vector3(x0, 0.0, z0)
				var p1 := xform * Vector3(x1, 0.0, z0)
				var p2 := xform * Vector3(x1, 0.0, z1)
				var p3 := xform * Vector3(x0, 0.0, z1)
				add_quad(p0, p1, p2, p3, n_up, n_up, n_up, n_up, c)

	func build() -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


static func _prim_box() -> Array:
	if not _prim_cache.has("box"):
		var m := BoxMesh.new()
		m.size = Vector3.ONE
		_prim_cache["box"] = m.get_mesh_arrays()
	return _prim_cache["box"]


static func _prim_sphere() -> Array:
	return _prim_sphere_lod(0.25)


static func _prim_sphere_lod(max_r: float) -> Array:
	# Auto-LOD berdasarkan radius agar detail mungil (mata, kilau, bunga, baut) tidak membakar 144 tris per bola.
	var key: String
	var rad_segs: int
	var ring_cnt: int
	if max_r <= 0.055:
		key = "sphere_tiny"
		rad_segs = 6
		ring_cnt = 3
	elif max_r <= 0.16:
		key = "sphere_med"
		rad_segs = 8
		ring_cnt = 4
	else:
		key = "sphere_hi"
		rad_segs = 10
		ring_cnt = 5
	if not _prim_cache.has(key):
		var m := SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		m.radial_segments = rad_segs
		m.rings = ring_cnt
		_prim_cache[key] = m.get_mesh_arrays()
	return _prim_cache[key]


static func _prim_unit_cylinder(segs: int) -> Array:
	var key: String = "ucyl_%d" % segs
	if not _prim_cache.has(key):
		var m := CylinderMesh.new()
		m.top_radius = 1.0
		m.bottom_radius = 1.0
		m.height = 1.0
		m.radial_segments = segs
		m.rings = 1
		_prim_cache[key] = m.get_mesh_arrays()
	return _prim_cache[key]


static func _prim_cylinder(r_top: float, r_bot: float, height: float, segs: int) -> Array:
	var key: String = "cyl_%.3f_%.3f_%.3f_%d" % [r_top, r_bot, height, segs]
	if not _prim_cache.has(key):
		var m := CylinderMesh.new()
		m.top_radius = r_top
		m.bottom_radius = r_bot
		m.height = height
		m.radial_segments = segs
		m.rings = 1
		_prim_cache[key] = m.get_mesh_arrays()
	return _prim_cache[key]


static func _prim_capsule(radius: float, height: float) -> Array:
	var key: String = "cap_%.3f_%.3f" % [radius, height]
	if not _prim_cache.has(key):
		var m := CapsuleMesh.new()
		m.radius = radius
		m.height = height
		m.radial_segments = 10
		m.rings = 4
		_prim_cache[key] = m.get_mesh_arrays()
	return _prim_cache[key]


static func _prim_torus(inner_r: float, outer_r: float) -> Array:
	var key: String = "tor_%.3f_%.3f" % [inner_r, outer_r]
	if not _prim_cache.has(key):
		var m := TorusMesh.new()
		m.inner_radius = inner_r
		m.outer_radius = outer_r
		m.rings = 12
		m.ring_segments = 8
		_prim_cache[key] = m.get_mesh_arrays()
	return _prim_cache[key]


static func get_or_build(cache_key: String, build_fn: Callable) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]
	var builder := MeshBuilder.new()
	build_fn.call(builder)
	var mesh: ArrayMesh = builder.build()
	_mesh_cache[cache_key] = mesh
	_tri_counts[cache_key] = builder.triangle_count()
	return mesh


static func get_cached_triangle_count(cache_key: String) -> int:
	return int(_tri_counts.get(cache_key, 0))


static func get_shadow_disc(segments: int, radius: float, center_alpha: float) -> ArrayMesh:
	var key: String = "shadow_%d_%.3f_%.2f" % [segments, radius, center_alpha]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	var center_col := Color(Palette.SHADOW_BLOB.r, Palette.SHADOW_BLOB.g, Palette.SHADOW_BLOB.b, center_alpha)
	var edge_col := Color(Palette.SHADOW_BLOB.r, Palette.SHADOW_BLOB.g, Palette.SHADOW_BLOB.b, 0.0)
	verts.append(Vector3.ZERO)
	normals.append(Vector3.UP)
	colors.append(center_col)
	for s: int in segments:
		var a: float = TAU * float(s) / float(segments)
		verts.append(Vector3(cos(a) * radius, 0.0, sin(a) * radius))
		normals.append(Vector3.UP)
		colors.append(edge_col)
	for s: int in segments:
		var next_s: int = ((s + 1) % segments) + 1
		# CW winding menghadap +Y (cross(0->s+1, 0->next_s) menunjuk -Y -> tampak dari atas)
		indices.append(0)
		indices.append(s + 1)
		indices.append(next_s)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh_cache[key] = mesh
	_tri_counts[key] = segments
	return mesh


static func get_glow_disc(segments: int, radius: float, glow_col: Color, center_alpha: float) -> ArrayMesh:
	var key: String = "glow_%d_%.3f_%s_%.2f" % [segments, radius, glow_col.to_html(false), center_alpha]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	var center_c := Color(glow_col.r, glow_col.g, glow_col.b, center_alpha)
	var edge_c := Color(glow_col.r, glow_col.g, glow_col.b, 0.0)
	verts.append(Vector3.ZERO)
	normals.append(Vector3.BACK)
	colors.append(center_c)
	for s: int in segments:
		var a: float = TAU * float(s) / float(segments)
		verts.append(Vector3(cos(a) * radius, sin(a) * radius, 0.0))
		normals.append(Vector3.BACK)
		colors.append(edge_c)
	for s: int in segments:
		var next_s: int = ((s + 1) % segments) + 1
		indices.append(0)
		indices.append(next_s)
		indices.append(s + 1)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh_cache[key] = mesh
	_tri_counts[key] = segments
	return mesh


static func get_ao_strip(width: float, depth: float, alpha_inner: float) -> ArrayMesh:
	# Pita bayangan kontak halus di pertemuan dinding & lantai (z = 0 gelap -> z = +depth transparan)
	var key: String = "ao_strip_%.2f_%.2f_%.2f" % [width, depth, alpha_inner]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var hw: float = width * 0.5
	var c_in := Color(Palette.SHADOW_BLOB.r, Palette.SHADOW_BLOB.g, Palette.SHADOW_BLOB.b, alpha_inner)
	var c_out := Color(Palette.SHADOW_BLOB.r, Palette.SHADOW_BLOB.g, Palette.SHADOW_BLOB.b, 0.0)
	var verts := PackedVector3Array([
		Vector3(-hw, 0.0, 0.0),
		Vector3(hw, 0.0, 0.0),
		Vector3(hw, 0.0, depth),
		Vector3(-hw, 0.0, depth),
	])
	var normals := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	var colors := PackedColorArray([c_in, c_in, c_out, c_out])
	var indices := PackedInt32Array([0, 1, 2, 0, 2, 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh_cache[key] = mesh
	_tri_counts[key] = 2
	return mesh
