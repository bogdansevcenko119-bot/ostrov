extends SceneTree
# правки готовых сцен 0.11.4: дома с дороги, склоны Буковеля по высоте столкновений, холмы у порталов тоннеля
var w; var n; var lods := true
const HS := [[-254.8, 203.2, 13.5, 6.0, -0.52, 0.86, -3.7, -6.2], [-50.5, 268.5, 17.0, 6.5, 0.0, 1.0, 0.0, 1.8]]
func rebuild(o, s, A): # заменить поверхность s
	var M := ArrayMesh.new(); var old = o.mesh; M.resource_name = old.resource_name
	for i in old.get_surface_count():
		var B = A if i == s else old.surface_get_arrays(i); M.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, B, [], {}, old.surface_get_format(i) & (Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | (0xFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE))); M.surface_set_material(i, old.surface_get_material(i)); M.surface_set_name(i, old.surface_get_name(i))
	if lods: var im := ImporterMesh.from_mesh(M); im.generate_lods(60.0, 25.0, []); M = im.get_mesh()
	o.mesh = M
func own(o, r): for c in o.get_children(): if c.owner == null: c.owner = r
func save(R, p):
	var ps := PackedScene.new(); ps.pack(R); print(p, " ", ResourceSaver.save(ps, "res://scn/%s.scn" % p, ResourceSaver.FLAG_COMPRESS))
func _init(): go.call_deferred()
func go():
	w = load("res://world.gd").new(); var pk = OS.get_cmdline_user_args()
	if "city" in pk: city()
	if "buk" in pk: buk()
	if "nur" in pk: nur()
	if "ist" in pk: ist()
	if "pro" in pk: pro()
	quit()
func city():
	var R = load("res://scn/city.scn").instantiate(); var moved := 0
	for o in R.get_children():
		if not o is MeshInstance3D: continue
		var a = o.transform * o.mesh.get_aabb()
		for s in o.mesh.get_surface_count():
			var mt = o.mesh.surface_get_material(s); var nm = mt.resource_name if mt else ""
			if not nm.begins_with("g"): continue
			var A = o.mesh.surface_get_arrays(s); var V = A[0]; var ch := 0
			for h in HS:
				if not a.grow(2).intersects(AABB(Vector3(h[0] - 15, -1, h[1] - 18), Vector3(30, 30, 36))): continue
				for i in V.size():
					var p = o.transform * V[i]; var u = p.x - h[0]; var q = p.z - h[1]; var lx = u * h[4] - q * h[5]; var lz = u * h[5] + q * h[4]
					if absf(lx) < h[2] + 1.6 and absf(lz) < h[3] + 1.8: V[i] = o.transform.affine_inverse() * (p + Vector3(h[6], 0, h[7])); ch += 1
			if ch: A[0] = V; rebuild(o, s, A); moved += ch
	print("вершин домов ", moved); n = JSON.parse_string(FileAccess.get_file_as_string("res://data/nur.json")).road; lods = false
	for o in R.get_children(): # снег не лежит поверх дороги к тоннелю
		if o is MeshInstance3D and (o.transform * o.mesh.get_aabb()).position.z < -200:
			for s in o.mesh.get_surface_count(): if o.mesh.surface_get_material(s) and o.mesh.surface_get_material(s).resource_name in ["Snow", "Pave", "zKerb"]: slice(o, s, 6.35)
	save(R, "city"); R.free()
	var f = "res://data/col.json"; var C = JSON.parse_string(FileAccess.get_file_as_string(f))
	for k in ["b", "s"]:
		for q in C[k]:
			for h in HS: if absf(q[0] - h[0]) < 0.12 and absf(q[1] - h[1]) < 0.12: q[0] += h[6]; q[1] += h[7]; print(k, " ", q)
	C.s = C.s.filter(func(q): return not (absf(q[0] + 262) < 0.1 and absf(q[1] - 214) < 0.1 and absf(q[2] - 2.2) < 0.1))
	var t = FileAccess.open(f, FileAccess.WRITE); t.store_string(JSON.stringify(C, "", false)); t.close()
func buk():
	var R = load("res://scn/buk.scn").instantiate(); var c := 0
	for o in R.get_children():
		if not o is MeshInstance3D or o.mesh.get_surface_count() != 1: continue
		var A = o.mesh.surface_get_arrays(0); var V: PackedVector3Array = A[0]
		if V.size() != 1681: continue
		var ab = o.transform * o.mesh.get_aabb()
		if absf(ab.size.x - 200) > 1 or absf(ab.size.z - 200) > 1 or ab.position.z < -300 or ab.position.x < 2300: continue
		var ch := 0; var N: PackedVector3Array = A[1]; var T = o.transform; var iv = T.affine_inverse()
		for i in V.size():
			var p = T * V[i]; var h = w.buk_floor(p.x, p.z)
			if h - p.y < 0.5: continue
			var r = w.near_road(p.x, p.z)
			if r != null and r[0] < 8.5: continue
			V[i] = iv * Vector3(p.x, h - 0.02, p.z); ch += 1
			var gx = w.buk_floor(p.x + 2, p.z) - w.buk_floor(p.x - 2, p.z); var gz = w.buk_floor(p.x, p.z + 2) - w.buk_floor(p.x, p.z - 2); N[i] = Vector3(-gx, 4, -gz).normalized()
		if ch: A[0] = V; A[1] = N; rebuild(o, 0, A); c += ch; print(o.name, " ", ab.position, " ", ch)
	print("вершин склонов ", c); save(R, "buk"); R.free()
func conn(x, z): # ближайшая точка дороги к трассе
	var b = 1e9; var j = 0
	for i in range(0, n.size()):
		var d = (n[i][0] - x) * (n[i][0] - x) + (n[i][2] - z) * (n[i][2] - z)
		if d < b: b = d; j = i
	var a = n[maxi(j - 1, 0)]; var c = n[mini(j + 1, n.size() - 1)]; var t := Vector2(c[0] - a[0], c[2] - a[2]).normalized(); var p := Vector2(x - n[j][0], z - n[j][2]); return [absf(p.dot(Vector2(-t.y, t.x))), n[j][1], j, absf(p.dot(t))]
func nur():
	lods = false
	var R = load("res://scn/nur.scn").instantiate(); n = JSON.parse_string(FileAccess.get_file_as_string("res://data/nur.json")).road
	for nm in ["h0_70_0", "h1_35_35"]: carve(R.get_node(nm), 0, 6.75, 6.2)
	save(R, "nur")
func ist(): # ворота посёлка: без будки посередине дороги
	var R = load("res://scn/ist.scn").instantiate(); var o = R.get_node("P_gate"); var c := 0
	for s in o.mesh.get_surface_count():
		var A = o.mesh.surface_get_arrays(s); var V = A[0]; var X = A[12]; var Y := PackedInt32Array()
		for t in range(0, X.size(), 3):
			var k = true
			for i in 3: var v = V[X[t + i]]; k = k and absf(v.x) < 6.3 and v.y < 5.15
			if k: c += 1
			else: Y.append_array([X[t], X[t + 1], X[t + 2]])
		if Y.size() == 0: Y = PackedInt32Array([X[0], X[0], X[0]])
		A[12] = Y; rebuild(o, s, A)
	print("будка: треугольников ", c); hill(R); save(R, "ist")
func carve(o, s, half, up): # убрать куски сетки, которые лежат в коридоре дороги
	var A = o.mesh.surface_get_arrays(s); var V: PackedVector3Array = A[0]; var X: PackedInt32Array = A[12]; var Y := PackedInt32Array(); var cut := 0
	var P := V; var Nn: PackedVector3Array = A[1]; var U = A[4]; var K = A[3]; var st := []
	for t in range(0, X.size(), 3): st.append([X[t], X[t + 1], X[t + 2]])
	while st.size():
		var t = st.pop_back(); var a = o.transform * P[t[0]]; var b = o.transform * P[t[1]]; var c = o.transform * P[t[2]]; var m = (a + b + c) / 3; var L = maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
		if m.z - L > -200.0: Y.append_array([t[0], t[1], t[2]]); continue
		var q = conn(m.x, m.z)
		if q[0] > half + L or q[3] > 4 + L or m.y > q[1] + up + L or m.y < q[1] - 0.3 - L: Y.append_array([t[0], t[1], t[2]]); continue
		if L < 0.7:
			if q[0] < half and m.y > q[1] - 0.25 and m.y < q[1] + up and m.z < -198.0: cut += 1
			else: Y.append_array([t[0], t[1], t[2]])
			continue
		var e = [a.distance_to(b), b.distance_to(c), c.distance_to(a)]; var i = e.find(e.max()); var i0 = t[i]; var i1 = t[(i + 1) % 3]; var i2 = t[(i + 2) % 3]; var id = P.size()
		P.append((P[i0] + P[i1]) / 2); Nn.append((Nn[i0] + Nn[i1]).normalized())
		if U != null: U.append((U[i0] + U[i1]) / 2)
		if K != null: K.append((K[i0] + K[i1]) / 2)
		st.append([i0, id, i2]); st.append([id, i1, i2])
	A[0] = P; A[1] = Nn; A[4] = U; A[3] = K; A[12] = Y; A[2] = null; print(o.name, " вырезано ", cut, " было ", X.size() / 3, " стало ", Y.size() / 3)
	if cut: rebuild(o, s, A)
func slice(o, s, half): # точный вырез плоской земли по коридору дороги
	var A = o.mesh.surface_get_arrays(s); var P: PackedVector3Array = A[0]; var N: PackedVector3Array = A[1]; var U = A[4]; var K = A[3]; var X: PackedInt32Array = A[12]; var Y := PackedInt32Array(); var Q := []; var i := 1; var cut := 0
	while i < n.size() - 1 and n[i][2] > -1100: # выпуклые куски, пока направление почти не меняется
		var j = i + 1; var d0 = Vector2(n[i + 1][0] - n[i][0], n[i + 1][2] - n[i][2]).normalized()
		while j < n.size() - 1 and j - i < 40 and Vector2(n[j + 1][0] - n[j][0], n[j + 1][2] - n[j][2]).normalized().dot(d0) > 0.9998: j += 1
		var a := Vector2(n[i][0], n[i][2]); var b := Vector2(n[j][0], n[j][2]); var d: Vector2 = (b - a).normalized(); var r: Vector2 = Vector2(-d.y, d.x) * half
		Q.append([[a, d], [b, -d], [a + r, -r.normalized()], [a - r, r.normalized()], AABB(Vector3(minf(a.x, b.x) - half, -5, minf(a.y, b.y) - half), Vector3(absf(a.x - b.x) + half * 2, 10, absf(a.y - b.y) + half * 2))]); i = j
	for t in range(0, X.size(), 3):
		var L := [[X[t], X[t + 1], X[t + 2]]]; var bb := AABB(o.transform * P[X[t]], Vector3.ZERO).expand(o.transform * P[X[t + 1]]).expand(o.transform * P[X[t + 2]])
		for q in Q:
			if not bb.grow(0.01).intersects(q[4]): continue
			var L2 := []
			for g in L:
				var ins = g
				for e in 4:
					if ins.size() < 3: break
					var I := []; var O := []; var D := []
					for v in ins: var w3 = o.transform * P[v]; D.append((Vector2(w3.x, w3.z) - q[e][0]).dot(q[e][1]))
					for k in ins.size():
						var k2 = (k + 1) % ins.size()
						if D[k] >= 0: I.append(ins[k])
						if D[k] <= 0: O.append(ins[k])
						if D[k] * D[k2] < 0:
							var f = D[k] / (D[k] - D[k2]); var a = ins[k]; var b = ins[k2]; var id = P.size(); P.append(P[a].lerp(P[b], f)); N.append(N[a].lerp(N[b], f).normalized())
							if U != null: U.append(U[a].lerp(U[b], f))
							if K != null: K.append(K[a].lerp(K[b], f))
							I.append(id); O.append(id)
					if O.size() > 2: L2.append(O)
					ins = I
				if ins.size() > 2: cut += 1
			L = L2
		for g in L:
			for k in range(1, g.size() - 1): Y.append_array([g[0], g[k], g[k + 1]])
	A[0] = P; A[1] = N; A[4] = U; A[3] = K; A[12] = Y; A[2] = null; print(o.name, " срезано ", cut, " было ", X.size() / 3, " стало ", Y.size() / 3, " кусков дороги ", Q.size())
	if cut: rebuild(o, s, A)
func pro(): # тёмный кирпич h14 сливался в чёрное пятно
	var R = load("res://scn/pro.scn").instantiate()
	for o in R.get_children():
		if not String(o.name).begins_with("P_h14__"): continue
		for s in o.mesh.get_surface_count():
			if not o.mesh.surface_get_material(s).resource_name in ["p_wal", "p_std"]: continue
			var A = o.mesh.surface_get_arrays(s); var C = A[3]; var c := 0
			for i in C.size():
				var q = C[i]
				if maxf(q.r, maxf(q.g, q.b)) < 0.32 and q.r > 0.18: C[i] = Color(q.r * 2.1, q.g * 2.0, q.b * 1.95, q.a); c += 1
			A[3] = C; print(o.name, " ", o.mesh.surface_get_material(s).resource_name, " светлее ", c)
			if c: rebuild(o, s, A)
	save(R, "pro")
func hill(R): # земля под горной дорогой: высоты берём из новой сетки, разницу со старой переносим на вершины
	var D = JSON.parse_string(FileAccess.get_file_as_string("res://data/ist.json")); var nx := int(D.nx); var c: int = nx * int(D.nz) * 4; var a := FileAccess.get_file_as_bytes("/home/claude/godot/keep/scn3/isth.bin").slice(0, c).to_float32_array(); var b := FileAccess.get_file_as_bytes("res://data/isth.bin").slice(0, c).to_float32_array(); var tot := 0; lods = true
	var df = func(x, z):
		var u = clampf((x - D.x0) / 2.0, 0, nx - 1.01); var v = clampf((z - D.z0) / 2.0, 0, int(D.nz) - 1.01); var i = int(u); var j = int(v); var o = j * nx + i; var fx = u - i; var fz = v - j; return lerpf(lerpf(b[o] - a[o], b[o + 1] - a[o + 1], fx), lerpf(b[o + nx] - a[o + nx], b[o + nx + 1] - a[o + nx + 1], fx), fz)
	for o in R.get_children():
		if not o is MeshInstance3D or String(o.name).begins_with("P_"): continue
		var ab = o.transform * o.mesh.get_aabb()
		if ab.position.x > -1330 or ab.end.x < -1460: continue
		for s in o.mesh.get_surface_count():
			var A = o.mesh.surface_get_arrays(s); var V: PackedVector3Array = A[0]; var N: PackedVector3Array = A[1]; var ch := 0
			for i in V.size():
				var p = o.transform * V[i]; var e = df.call(p.x, p.z)
				if absf(e) < 0.01: continue
				V[i].y += e; ch += 1; var gx = df.call(p.x + 1, p.z) - df.call(p.x - 1, p.z); var gz = df.call(p.x, p.z + 1) - df.call(p.x, p.z - 1); var n0 = N[i]
				if n0.y > 0.2: N[i] = Vector3(n0.x / n0.y - gx / 2, 1, n0.z / n0.y - gz / 2).normalized()
			if ch: A[0] = V; A[1] = N; tot += ch; rebuild(o, s, A); print(o.name, " ", ch, " из ", V.size())
	print("холм: вершин ", tot)
