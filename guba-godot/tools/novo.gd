extends SceneTree
# уменьшенный Измаил: старые сетки режутся на куски и сдвигаются, земля и новые дома добавляются (планы считает nov/exp.py)
const K := "/home/claude/godot/keep/iz5/"
var J; var mats := {}; var MT := []; var GT := {}
func _init(): go.call_deferred()
func pack(A, Y):
	var mp := {}; var O := PackedInt32Array(); var Z := PackedInt32Array(); var n = A[0].size()
	for i in Y:
		if not mp.has(i): mp[i] = O.size(); O.append(i)
		Z.append(mp[i])
	var B := []; B.resize(13); B[12] = Z
	for k in 12:
		if A[k] == null: continue
		var w = A[k].size() / n; var a = A[k].slice(0, 0)
		if w == 1:
			for i in O: a.append(A[k][i])
		else:
			for i in O:
				for j in w: a.append(A[k][i * w + j])
		B[k] = a
	return B
func save(R, p): var ps := PackedScene.new(); ps.pack(R); print(p, " ", ResourceSaver.save(ps, "res://scn/%s.scn" % p, ResourceSaver.FLAG_COMPRESS))
func go():
	J = JSON.parse_string(FileAccess.get_file_as_string(K + "cut.json")); var F := FileAccess.open(K + "cut.bin", FileAccess.READ)
	for d in J.d: MT.append(Transform3D(Basis(), Vector3(d[0], 0, d[1])))
	MT.append(Transform3D(Basis(Vector3.UP, -atan2(J.M[3], J.M[2])), Vector3(J.M[0], 0, J.M[1])))
	for q in J.X: MT.append(Transform3D(Basis(Vector3.UP, atan2(q[1], q[0])), Vector3(q[2], 0, q[3])))
	for sn in ["city", "izd", "nature"]:
		var R = ResourceLoader.load(K + sn + ".scn", "", 0).instantiate(); var Q = R.find_children("*", "", true, false); var c := 0; var kill := []
		for o in Q:
			if o is MeshInstance3D and o.mesh:
				for s in o.mesh.get_surface_count():
					var m = o.mesh.surface_get_material(s)
					if m and not (mats.has(m.resource_name) and mats[m.resource_name][1]): mats[m.resource_name] = [m, o.visibility_range_end == 0]
		for r in J.r:
			if r.s != sn: continue
			var o = Q[int(r.i)]
			if r.has("k"):
				var P := {}
				for k in r.k: # поверхность, кусок, место, число
					var t = int(k[1]); var si = int(k[0]); F.seek(int(k[2])); var X = F.get_buffer(int(k[3]) * 4).to_int32_array(); var A = o.mesh.surface_get_arrays(si)
					if not P.has(t): P[t] = [ArrayMesh.new(), 0]
					if A[12] == null or X.size() < A[12].size(): A = pack(A, X)
					P[t][0].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, (o.mesh.surface_get_format(si) if o.mesh is ArrayMesh else 0) & (Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | (0xFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE))); P[t][0].surface_set_material(P[t][0].get_surface_count() - 1, o.mesh.surface_get_material(si)); P[t][1] += X.size()
				for t in P:
					var n = o.duplicate(); var M = P[t][0]
					if P[t][1] > 900: var im := ImporterMesh.from_mesh(M); im.generate_lods(60.0, 25.0, []); M = im.get_mesh()
					n.mesh = M; n.transform = MT[t] * o.transform; n.name = "%s_%d" % [["S", "C", "W", "F", "M", "X5", "X6", "X7", "X8"][t], c]; R.add_child(n); n.owner = R; c += 1
				kill.append(o)
			elif r.has("m"):
				var P := {}
				for i in r.m.size():
					var t = int(r.m[i][0])
					if t == 5: t = 100000 + floori(r.m[i][1] / 60.0 + 100) * 500 + floori(r.m[i][2] / 60.0 + 100)
					if t >= 0: P.get_or_add(t, []).append(i)
				for t in P:
					var n = o.duplicate(); var mm = o.multimesh.duplicate(); mm.instance_count = 0; mm.instance_count = P[t].size()
					if t >= 1000:
						var mk = [o.multimesh.mesh, o.visibility_range_end, t]
						if not GT.has(mk): GT[mk] = [o.duplicate(), []]
						for i in P[t].size(): var T = o.multimesh.get_instance_transform(P[t][i]); var q = r.m[P[t][i]]; T.origin = Vector3(q[1], (o.transform * T).origin.y, q[2]); GT[mk][1].append(T)
						n.free(); continue
					for i in P[t].size(): mm.set_instance_transform(i, o.multimesh.get_instance_transform(P[t][i]))
					n.multimesh = mm; n.transform = MT[t] * o.transform; n.name = "I%s_%d" % [["S", "C", "W", "F", "M", "X5", "X6", "X7", "X8"][t], c]; R.add_child(n); n.owner = R; c += 1
				kill.append(o)
			elif r.has("l"):
				if int(r.l) < 0: kill.append(o)
				else: o.transform = MT[int(r.l)] * o.transform
			elif o is MeshInstance3D: kill.append(o)
		for mk in GT:
			var n = GT[mk][0]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mk[0]; mm.instance_count = GT[mk][1].size(); var t = mk[2]; var at := Vector3((floori((t - 100000) / 500) - 99.5) * 60, 0, ((t - 100000) % 500 - 99.5) * 60)
			for i in GT[mk][1].size(): var T = GT[mk][1][i]; T.origin -= at; mm.set_instance_transform(i, T)
			n.multimesh = mm; n.transform = Transform3D(Basis(), at); n.name = "T_%d" % c; R.add_child(n); n.owner = R; c += 1
		GT.clear()
		for o in kill: o.free()
		print(sn, " узлов ", c)
		if sn == "city": lampy(R); ground(R)
		save(R, sn); R.free()
	fresh(); quit()
func lampy(R): # фонари на новых улицах: те же столбы
	var C := {}
	for q in J.L: C.get_or_add(Vector2i(floori(q[0] / 80.0), floori(q[1] / 80.0)), []).append(q)
	var src := []
	for ve in [340.0, 220.0]:
		for o in R.find_children("*", "MultiMeshInstance3D", true, false): if absf(o.visibility_range_end - ve) < 1 and o.multimesh.mesh.get_aabb().size.x > 3.5 and o.multimesh.mesh.get_aabb().size.z < 1.0: src.append(o); break
	print("фонари: образцы ", src.size())
	for k in C:
		for o in src:
			var n = o.duplicate(); var mm = o.multimesh.duplicate(); mm.instance_count = 0; mm.instance_count = C[k].size(); var at := Vector3(k.x * 80 + 40, 0.2, k.y * 80 + 40); var i := 0
			for q in C[k]: mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0.2, q[1]) - at)); i += 1
			n.multimesh = mm; n.transform = Transform3D(Basis(), at); n.name = "L_%d_%d_%d" % [k.x, k.y, src.find(o)]; R.add_child(n); n.owner = R
func rd(f): # [слой, материал, arrays]
	var l = f.get_32(); var m = f.get_buffer(8).get_string_from_ascii(); var nv = f.get_32(); var ni = f.get_32(); var A := []; A.resize(13); A[0] = f.get_buffer(nv * 12).to_vector3_array(); A[1] = f.get_buffer(nv * 12).to_vector3_array(); A[4] = f.get_buffer(nv * 8).to_vector2_array(); return [l, m, A, nv, ni]
func ground(R):
	var f := FileAccess.open(K + "zem.bin", FileAccess.READ)
	for n in f.get_32():
		var q = rd(f); var A = q[2]; A[12] = f.get_buffer(q[4] * 4).to_int32_array(); var c := PackedColorArray(); c.resize(q[3]); c.fill(Color.WHITE); A[3] = c
		var st := SurfaceTool.new(); st.create_from_arrays(A); st.generate_tangents(); var M = st.commit(); M.surface_set_material(0, mats[q[1]][0]); var o := MeshInstance3D.new(); o.mesh = M; o.name = "G_" + q[1]; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; R.add_child(o); o.owner = R
func fresh():
	mats["gYbr"] = [load("res://gen/m/5000.res"), false]; var S := Node3D.new(); S.name = "Izn"; var J2 = JSON.parse_string(FileAccess.get_file_as_string(K + "zd.json")); var f := FileAccess.open(K + "zd.bin", FileAccess.READ); var ce := {}; var CELL := 120.0
	for n in f.get_32():
		var q = rd(f); var C = f.get_buffer(q[3] * 12).to_vector3_array(); var X = f.get_buffer(q[4] * 4).to_int32_array(); var P = q[2][0]
		for t in range(0, q[4], 3):
			var p = P[X[t]]; var k := [q[0], floori(p.x / CELL), floori(p.z / CELL), q[1]]
			if not ce.has(k): ce[k] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array(), {}]
			var e = ce[k]
			for i in 3:
				var v = X[t + i]
				if not e[5].has(v): e[5][v] = e[0].size(); e[0].append(P[v]); e[1].append(q[2][1][v]); e[2].append(q[2][4][v]); e[3].append(Color(C[v].x, C[v].y, C[v].z))
				e[4].append(e[5][v])
	var N := {}
	for k in ce:
		var e = ce[k]; var nk = [k[0], k[1], k[2]]; var A := []; A.resize(13); A[0] = e[0]; A[1] = e[1]; A[4] = e[2]; A[3] = e[3]; A[12] = e[4]; var st := SurfaceTool.new(); st.create_from_arrays(A); st.generate_tangents(); var a2 = st.commit_to_arrays(); var o = Vector3((k[1] + 0.5) * CELL, 0, (k[2] + 0.5) * CELL); var V: PackedVector3Array = a2[0]
		for i in V.size(): V[i] -= o
		a2[0] = V
		if not N.has(nk): N[nk] = [ArrayMesh.new(), o]
		var M = N[nk][0]; M.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); M.surface_set_material(M.get_surface_count() - 1, mats[k[3]][0])
	for nk in N:
		var mi := MeshInstance3D.new(); mi.name = "%s_%d_%d" % ["det" if nk[0] else "dom", nk[1], nk[2]]; mi.position = N[nk][1]; mi.mesh = N[nk][0]; mi.visibility_range_end = 190.0 if nk[0] else 620.0; mi.visibility_range_end_margin = 8.0
		if nk[0]: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		S.add_child(mi); mi.owner = S
	for q in J2.sgn:
		var b := Basis(Vector3.UP, atan2(q[6][0] * q[4] + q[6][2] * q[5], -q[6][0] * q[5] + q[6][2] * q[4])); var p = Vector3(q[7] + q[0][0] * q[4] + q[0][2] * q[5], q[9] + q[0][1], q[8] - q[0][0] * q[5] + q[0][2] * q[4]); var t := Label3D.new(); t.text = q[1]; t.font = load("res://data/Inter-SemiBold.otf"); t.font_size = 96; t.pixel_size = minf(0.0062 * q[3] / 0.75, q[2] * 0.95 / t.font.get_string_size(q[1], 0, -1, 96).x); t.outline_size = 0; t.modulate = Color("#ffffff"); t.position = p + b.z * 0.03; t.basis = b; t.visibility_range_end = 220.0; t.shaded = false; S.add_child(t); t.owner = S
	save(S, "izn")
