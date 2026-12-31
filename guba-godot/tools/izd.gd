extends SceneTree
# реальные дома Измаила: убрать старые из city.scn и собрать scn/izd.scn из geo.bin (модели считает izd/build.py)
var mats := {}
const K := "/home/claude/godot/keep/iz/"
func _init(): go.call_deferred()
func go():
	var J = JSON.parse_string(FileAccess.get_file_as_string(K + "done.json")); var CC = JSON.parse_string(FileAccess.get_file_as_string(K + "col.json")); var B := []
	for q in J.done: B.append([CC.b[int(q[0])], q[1]])
	var grid := {}
	for b in B:
		var q = b[0]; var r = Vector2(q[2], q[3]).length() + 2
		for i in range(floori((q[0] - r) / 16), floori((q[0] + r) / 16) + 1):
			for j in range(floori((q[1] - r) / 16), floori((q[1] + r) / 16) + 1): 
				var k := Vector2i(i, j)
				if not grid.has(k): grid[k] = []
				grid[k].append(q)
	var R = ResourceLoader.load(K + "city.scn", "", 0).instantiate(); var cut := 0; var kept := 0
	for o in R.get_children():
		if not o is MeshInstance3D: continue
		var ch = false; var M := ArrayMesh.new(); var old = o.mesh; M.resource_name = old.resource_name
		for s in old.get_surface_count():
			var mt = old.surface_get_material(s); var nm = mt.resource_name if mt else ""
			if mt and nm.begins_with("g"): mats[nm] = mt
			var A = old.surface_get_arrays(s)
			if nm.begins_with("g"):
				var V: PackedVector3Array = A[0]; var X: PackedInt32Array = A[12]; var Y := PackedInt32Array(); var T = o.transform; var ins := PackedInt32Array(); ins.resize(V.size())
				for i in V.size():
					var p = T * V[i]; ins[i] = -1
					if p.y < 0.03: continue
					var L = grid.get(Vector2i(floori(p.x / 16), floori(p.z / 16))); if L == null: continue
					for n in L.size():
						var q = L[n]; var u = p.x - q[0]; var w = p.z - q[1]; var lx = absf(u * q[4] - w * q[5]); var lz = u * q[5] + w * q[4]
						if lx < q[2] + 0.75 and lz > -q[3] - 0.75 and lz < q[3] + 1.75: ins[i] = hash(Vector2(q[0], q[1])) & 0xFFFFFF; break
				for t in range(0, X.size(), 3):
					if ins[X[t]] >= 0 and ins[X[t]] == ins[X[t + 1]] and ins[X[t]] == ins[X[t + 2]]: cut += 1; ch = true
					else: Y.append_array([X[t], X[t + 1], X[t + 2]])
				kept += Y.size() / 3
				if Y.size() == 0: continue
				if Y.size() < X.size(): A = pack(A, Y)
			M.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, old.surface_get_format(s) & (Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | (0xFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE))); M.surface_set_material(M.get_surface_count() - 1, mt)
		if ch:
			if M.get_surface_count() == 0: o.mesh = null; o.free(); continue
			var im := ImporterMesh.from_mesh(M); im.generate_lods(60.0, 25.0, []); o.mesh = im.get_mesh()
	var yb = ResourceLoader.load("res://gen/m/180.res", "", 0).duplicate(); yb.resource_name = "gYbr"; yb.set_shader_parameter("t_map", load("res://tex/izbr.webp")); ResourceSaver.save(yb, "res://gen/m/5000.res"); mats["gYbr"] = load("res://gen/m/5000.res")
	print("убрано треугольников ", cut, " осталось ", kept); save(R, "city"); R.free()
	var f := FileAccess.open(K + "geo.bin", FileAccess.READ); var S := Node3D.new(); S.name = "Izd"; var ce := {}; var CELL := 120.0
	for n in f.get_32():
		var l = f.get_32(); var m = f.get_buffer(8).get_string_from_ascii(); var nv = f.get_32(); var ni = f.get_32(); var P = f.get_buffer(nv * 12).to_vector3_array(); var N = f.get_buffer(nv * 12).to_vector3_array(); var U = f.get_buffer(nv * 8).to_vector2_array(); var C = f.get_buffer(nv * 12).to_vector3_array(); var X = f.get_buffer(ni * 4).to_int32_array()
		var rel := {}
		for t in range(0, ni, 3):
			var p = P[X[t]]; var k := [l, floori(p.x / CELL), floori(p.z / CELL), m]
			if not ce.has(k): ce[k] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array(), {}]
			var e = ce[k]
			for i in 3:
				var v = X[t + i]
				if not e[5].has(v): e[5][v] = e[0].size(); e[0].append(P[v]); e[1].append(N[v]); e[2].append(U[v]); e[3].append(Color(C[v].x, C[v].y, C[v].z))
				e[4].append(e[5][v])
	var nodes := {}
	for k in ce:
		var e = ce[k]; var nk = [k[0], k[1], k[2]]; var A := []; A.resize(13); A[0] = e[0]; A[1] = e[1]; A[4] = e[2]; A[3] = e[3]; A[12] = e[4]
		var st := SurfaceTool.new(); st.create_from_arrays(A); st.generate_tangents(); var a2 = st.commit_to_arrays()
		var o = Vector3((k[1] + 0.5) * CELL, 0, (k[2] + 0.5) * CELL); var V: PackedVector3Array = a2[0]
		for i in V.size(): V[i] -= o
		a2[0] = V
		if not nodes.has(nk): nodes[nk] = [ArrayMesh.new(), o]
		var M = nodes[nk][0]; M.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); M.surface_set_material(M.get_surface_count() - 1, mats[k[3]])
	for nk in nodes:
		var mi := MeshInstance3D.new(); mi.name = "%s_%d_%d" % ["det" if nk[0] else "dom", nk[1], nk[2]]; mi.position = nodes[nk][1]; mi.mesh = nodes[nk][0]
		mi.visibility_range_end = 125.0 if nk[0] else 520.0; mi.visibility_range_end_margin = 8.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not nk[0]: # тень — одной общей сеткой
			var im := ImporterMesh.from_mesh(mi.mesh); im.generate_lods(60.0, 25.0, []); mi.mesh = im.get_mesh(); var V := PackedVector3Array(); var X := PackedInt32Array()
			for i in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(i).resource_name in ["gHou", "gShp"]: continue
				var A = mi.mesh.surface_get_arrays(i); var o = V.size(); V.append_array(A[0])
				for x in A[12]: X.append(x + o)
			var B2 := []; B2.resize(13); B2[0] = V; B2[12] = X; var sm := ArrayMesh.new(); sm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, B2); sm.surface_set_material(0, StandardMaterial3D.new()); var sh := MeshInstance3D.new(); sh.mesh = sm; sh.position = mi.position; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; sh.visibility_range_end = 320.0; S.add_child(sh); sh.owner = S
		S.add_child(mi); mi.owner = S
	for q in J.sgn: # вывески
		var b := Basis(Vector3.UP, atan2(q[4] * 0 + q[6][0] * q[4] + q[6][2] * q[5], -q[6][0] * q[5] + q[6][2] * q[4])); var F = q; var p = Vector3(q[7] + q[0][0] * q[4] + q[0][2] * q[5], q[9] + q[0][1], q[8] - q[0][0] * q[5] + q[0][2] * q[4])
		var t := Label3D.new(); t.text = q[1]; t.font = load("res://data/Inter-SemiBold.otf") if ResourceLoader.exists("res://data/Inter-SemiBold.otf") else null; t.font_size = 96; t.pixel_size = minf(0.0062 * q[3] / 0.75, q[2] * 0.88 / t.font.get_string_size(q[1], 0, -1, 96).x); t.outline_size = 0; t.modulate = Color("#fff4df"); t.position = p + b.z * 0.03; t.basis = b; t.visibility_range_end = 85.0; t.shaded = false; S.add_child(t); t.owner = S
		var bx := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(q[2], q[3]); var sm := StandardMaterial3D.new(); sm.albedo_color = Color(["#7a1f22", "#1f4a36", "#22365c", "#3a3230"][hash(q[1]) % 4]); sm.roughness = 0.5; qm.material = sm; bx.mesh = qm; bx.position = p; bx.basis = b; bx.visibility_range_end = 110.0; bx.cast_shadow = 0; S.add_child(bx); bx.owner = S
	print("узлов ", S.get_child_count()); save(S, "izd")
	var pf = "res://data/poi.json"; var PO = JSON.parse_string(FileAccess.get_file_as_string(K + "poi.json"))
	for q in J.poi: if not ("№" in q[0]) or "Школа" in q[0]: if not ", пр" in q[0]: PO.p.append([q[0], q[1], q[2], "bed" if "Отель" in q[0] else ("bag" if "Универсам" in q[0] else ("house" if "Дом" in q[0] else "star")), "#a5702a", "", 0])
	var t = FileAccess.open(pf, FileAccess.WRITE); t.store_string(JSON.stringify(PO, "", false)); t.close(); quit()
func pack(A, Y): # выкинуть неиспользуемые вершины
	var mp := {}; var O := PackedInt32Array(); var Z := PackedInt32Array(); var n = A[0].size()
	for i in Y:
		if not mp.has(i): mp[i] = O.size(); O.append(i)
		Z.append(mp[i])
	var B := []; B.resize(13); B[12] = Z
	for k in 12:
		if A[k] == null: continue
		var w = A[k].size() / n; var a = A[k].slice(0, 0)
		for i in O:
			for j in w: a.append(A[k][i * w + j])
		B[k] = a
	return B
func save(R, p): var ps := PackedScene.new(); ps.pack(R); print(p, " ", ResourceSaver.save(ps, "res://scn/%s.scn" % p, ResourceSaver.FLAG_COMPRESS))
