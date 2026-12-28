extends SceneTree
# собирает город, машины и лес из gen/ в готовые сцены Godot
var CARM := {}
var OUTM = RegEx.create_from_string("^Car(Paint|Black|Plast|Flare|Skid|StepBar|Rack|Mesh|Grille\\d?|LampBlack|LampTx|DRL|TailLight|TailGlass|Lens|Exhaust|Plate|Carbon|Accent|Red|Badge|Metal|Glass|GlassDark|Tyre|RimS?|Disc)$|^Kt_")
var S; var G: PackedByteArray; var M := []; var SH := {}
func fl(o): return G.slice(o[0], o[0] + o[1]).to_float32_array()
func v3(o):
	var f = fl(o); var a := PackedVector3Array(); a.resize(f.size() / 3)
	for i in a.size(): a[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return a
func arr(m, tan := false):
	var A := []; A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v3(m.p); A[Mesh.ARRAY_NORMAL] = v3(m.n)
	if m.has("u"):
		var f = fl(m.u); var u := PackedVector2Array(); u.resize(f.size() / 2)
		for i in u.size(): u[i] = Vector2(f[i * 2], f[i * 2 + 1])
		A[Mesh.ARRAY_TEX_UV] = u
	if m.has("c"):
		var f = fl(m.c); var c := PackedColorArray(); c.resize(f.size() / 4)
		for i in c.size(): c[i] = Color(f[i * 4], f[i * 4 + 1], f[i * 4 + 2], f[i * 4 + 3])
		A[Mesh.ARRAY_COLOR] = c
	A[Mesh.ARRAY_INDEX] = G.slice(m.i[0], m.i[0] + m.i[1]).to_int32_array()
	if tan:
		var st := SurfaceTool.new(); st.create_from_arrays(A); st.generate_tangents(); A = st.commit_to_arrays()
	return A
func shader(defs: Array, mode: String) -> Shader:
	var k = mode + "|" + ",".join(defs)
	if SH.has(k): return SH[k]
	var s := Shader.new(); var t := "shader_type spatial;\nrender_mode " + mode + ";\n"
	for d in defs: t += "#define " + d + "\n"
	s.code = t + "#include \"res://shd/uber.gdshaderinc\"\n"
	var p = "res://shd/u%d.gdshader" % SH.size(); ResourceSaver.save(s, p); s = load(p); SH[k] = s; return s
func tx(i): return load("res://tex/t%d.webp" % int(i))
func nt(n): return load(("res://tex/%s.webp" if n.begins_with("n_") else "res://tex/%s.png") % n)
func v(c, k = 1.0): return Vector3(c[0], c[1], c[2]) * k
func mat(i):
	i = int(i)
	if M[i]: return M[i]
	var q = S.mats[i]; var d := []; var nat: String = q.nat; var P := {}
	var side = int(q.side); var md = "cull_disabled" if side == 2 else "cull_front" if side == 1 else "cull_back"
	if q.n in ["NatLeaf", "NatFar"]: d.append("LEAF")
	if q.map >= 0 and not nat.begins_with("nat"): d.append("MAP"); P.t_map = tx(q.map)
	if q.nm >= 0 and not nat.begins_with("nat"): d.append("NM"); P.t_nm = tx(q.nm); P.nscale = clampf(q.ns, 0.0, 2.0)
	if q.em >= 0: d.append("EM"); P.t_em = tx(q.em)
	if q.vc and not q.n == "gNeo": d.append("VC")
	if q.n == "gNeo": d.append("VCEM")
	if q.t == "MeshBasicMaterial": d.append("BASIC")
	if nat.begins_with("natsnow"): d.append("GSNOW"); P.t_a = nt("n_snow"); P.t_an = nt("n_snow_n"); P.t_e = nt("n_earth"); P.t_l = nt("n_lawn")
	elif nat.begins_with("natasph"): d.append("GASPH"); P.t_a = nt("n_asph"); P.t_an = nt("n_asph_n")
	elif nat.begins_with("wall"):
		d.append("WALL"); var k = nat.substr(4).split(",")
		P.dirt = float(k[3]) if k[3] != "" else 1.0
		if k[2] == "1": d.append("WSNOW")
		if k[6].length() == 3: d.append("PAVE")
	if d.has("MAP") and q.em < 0 and q.e[0] + q.e[1] + q.e[2] > 0: d.append("MAPEM")
	var scr = q.n in ["CarScreen", "CarCenter", "CarCluster", "CarRear"] and q.map < 0 and q.em < 0
	if scr: q.c = [0.004, 0.006, 0.01]; q.e = [0.012, 0.03, 0.06]; q.e2 = q.e; q.ei = 1.0; q.ei2 = 1.0
	if CARM.has(int(i)) and OUTM.search(q.n):
		d.append("CAR"); P.t_noise = nt("noise"); P.t_snow = nt("n_snow"); P.isgl = 1.0 if q.tr else 0.0
	if q.get("lm", 0): d.append("LMAP"); P.t_lm = nt("lm")
	if q.get("pt", 0): d.append("PISTE")
	if d.has("PISTE") and not d.has("VC"): d.append("VC")
	if nat != "": P.t_snow = nt("n_snow"); P.t_noise = nt("noise"); P.t_cit = nt("cit")
	if q.n == "" and q.t == "MeshBasicMaterial" and q.vc and int(i) >= int(S.M0) and int(i) < int(S.M1) and q.map < 0: md += ",fog_disabled"
	if q.tr: d.append("BLEND"); md += ",depth_draw_never" if not q.dw or q.po else ",depth_draw_opaque"
	elif q.at > 0: d.append("CUT"); P.cut = q.at
	if q.bl == 2: md += ",blend_add"
	var m := ShaderMaterial.new(); m.shader = shader(d, md); m.resource_name = q.n
	P.col = Color(q.c[0], q.c[1], q.c[2], q.op).linear_to_srgb() if false else Vector4(q.c[0], q.c[1], q.c[2], q.op)
	P.em_d = v(q.e, q.ei); P.em_n = v(q.e2, q.ei2)
	P.rough = q.r; P.metal = q.m
	if q.cc > 0: P.rough = minf(q.r, 0.32); P.spec = 0.8
	if q.po: m.render_priority = 1
	for k in P: m.set_shader_parameter(k, P[k])
	M[i] = m; ResourceSaver.save(m, "res://gen/m/%d.res" % i, ResourceSaver.FLAG_COMPRESS); M[i] = load("res://gen/m/%d.res" % i); return M[i]
func mesh(L: Array, lod := true) -> ArrayMesh:
	var im := ImporterMesh.new(); var fmt = Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
	for e in L:
		if e[0][Mesh.ARRAY_INDEX].is_empty(): continue
		var A = e[0]; if A[Mesh.ARRAY_TANGENT] == null and A[Mesh.ARRAY_TEX_UV] != null:
			var t := PackedFloat32Array(); t.resize(A[Mesh.ARRAY_VERTEX].size() * 4)
			for i in range(0, t.size(), 4):
				var n = A[Mesh.ARRAY_NORMAL][i / 4]; var u = n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized(); t[i] = u.x; t[i + 1] = u.y; t[i + 2] = u.z; t[i + 3] = 1.0
			A[Mesh.ARRAY_TANGENT] = t
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, e[1], "", fmt)
	if im.get_surface_count() == 0: return ArrayMesh.new()
	if lod: im.generate_lods(60.0, 25.0, [])
	return im.get_mesh()
func mm(me, x, n):
	var f = fl(x); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = me; m.instance_count = int(n); m.buffer = f; return m
func own(n, r):
	for c in n.get_children(): c.owner = r; own(c, r)
func save(r, p):
	own(r, r); var s := PackedScene.new(); s.pack(r); print(p, " ", ResourceSaver.save(s, p, ResourceSaver.FLAG_COMPRESS)); r.free()
func _init():
	DirAccess.make_dir_recursive_absolute("res://gen/m"); DirAccess.make_dir_recursive_absolute("res://scn")
	S = JSON.parse_string(FileAccess.get_file_as_string("res://gen/scene.json")); G = FileAccess.get_file_as_bytes("res://gen/geo.bin"); M.resize(S.mats.size())
	for c in S.cars:
		for m in c.mesh: CARM[int(m.m)] = true
	var has_nm = func(i): var q = S.mats[int(i)]; return q.nm >= 0 and not q.nat.begins_with("nat")
	# город: клетки по 80 м
	var R := Node3D.new(); R.name = "City"
	for e in S.city:
		var o := MeshInstance3D.new(); o.mesh = mesh([[arr(e, has_nm.call(e.m)), mat(e.m)]]); o.position = v(e.o)
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e.sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if o.mesh.get_surface_count() == 0: o.free(); continue
		var r = o.mesh.get_aabb().size.length() / 2.0
		if r < 90.0: o.visibility_range_end = r + (120.0 if r < 3.0 else 200.0 if r < 9.0 else 380.0)
		R.add_child(o)
	for e in S.inst:
		var me = mesh([[arr(e, has_nm.call(e.m)), mat(e.m)]]); var r = me.get_aabb().size.length()
		if me.get_surface_count() == 0: continue
		for k in e.k:
			var o := MultiMeshInstance3D.new(); o.multimesh = mm(me, k.x, k.n); o.position = v(k.o); o.visibility_range_end = 60.0 + (70.0 if r < 1.5 else 160.0 if r < 5.0 else 280.0)
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e.sh and r > 0.8 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; R.add_child(o)
	save(R, "res://scn/city.scn")
	R = Node3D.new(); R.name = "Nature"; var near := [[], [], [], []]; var far := [0, 0, 0, 0]
	for e in S.tree:
		if e.has("near"): near[int(e.near)].append([arr(e, has_nm.call(e.m)), mat(e.m)])
		else: far[int(e.far)] = mesh([[arr(e), mat(e.m)]], false)
	for i in 4: near[i] = mesh(near[i], false)
	for t in S.trees:
		for w in 2:
			var o := MultiMeshInstance3D.new(); o.multimesh = mm(far[int(t.s)] if w else near[int(t.s)], t.x, t.n); o.position = v(t.o)
			o.custom_aabb = AABB(Vector3(-24, -1, -24), Vector3(48, 18, 48))
			if w: o.visibility_range_begin = 60.0; o.visibility_range_end = 420.0; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else: o.visibility_range_end = 60.0
			R.add_child(o)
	var gd := ShaderMaterial.new(); gd.shader = shader(["VC", "GRASS"], "cull_disabled"); var gm = mesh([[arr(S.grass), gd]], false)
	for t in S.grassK:
		var o := MultiMeshInstance3D.new(); o.multimesh = mm(gm, t.x, t.n); o.position = v(t.o); o.custom_aabb = AABB(Vector3(-8, 0, -8), Vector3(16, 1, 16)); o.visibility_range_end = 34.0; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; R.add_child(o)
	save(R, "res://scn/nature.scn")
	# трасса, Межигорье, Буковель
	R = Node3D.new(); R.name = "Buk"; var BU = S.bu
	for e in BU.city:
		var o := MeshInstance3D.new(); var ter = e.get("top", 0) == 900; o.mesh = mesh([[arr(e, has_nm.call(e.m)), mat(e.m)]], not ter); o.position = v(e.o)
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e.sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if o.mesh.get_surface_count() == 0: o.free(); continue
		var r = o.mesh.get_aabb().size.length() / 2.0
		if r < 140.0 and not ter: o.visibility_range_end = r + (160.0 if r < 3.0 else 300.0 if r < 9.0 else 900.0)
		R.add_child(o)
	for e in BU.inst:
		var me = mesh([[arr(e, has_nm.call(e.m)), mat(e.m)]]); var r = me.get_aabb().size.length()
		if me.get_surface_count() == 0: continue
		for k in e.k:
			var o := MultiMeshInstance3D.new(); o.multimesh = mm(me, k.x, k.n); o.position = v(k.o); o.visibility_range_end = 70.0 + (90.0 if r < 1.5 else 260.0 if r < 5.0 else 900.0)
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e.sh and r > 0.8 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; R.add_child(o)
	for t in BU.trees:
		for w in 2:
			var o := MultiMeshInstance3D.new(); o.multimesh = mm(far[int(t.s)] if w else near[int(t.s)], t.x, t.n); o.position = v(t.o)
			o.custom_aabb = AABB(Vector3(-34, -1 - t.h, -34), Vector3(68, 19 + 2 * t.h, 68))
			if w: o.visibility_range_begin = 75.0; o.visibility_range_end = 1500.0; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else: o.visibility_range_end = 75.0
			R.add_child(o)
	save(R, "res://scn/buk.scn")
	for n in BU.prop:
		var L := []
		for m in BU.prop[n].mesh: L.append([arr(m, has_nm.call(m.m)), mat(m.m)])
		ResourceSaver.save(mesh(L, n != "Ring"), "res://scn/p_%s.res" % n, ResourceSaver.FLAG_COMPRESS)
	for n in S.iz.prop:
		var L := []
		for m in S.iz.prop[n].mesh: L.append([arr(m, has_nm.call(m.m)), mat(m.m)])
		ResourceSaver.save(mesh(L), "res://scn/p_%s.res" % n, ResourceSaver.FLAG_COMPRESS)
	var fm := ShaderMaterial.new(); fm.shader = shader(["VC", "FAR"], "cull_disabled")
	for ci in S.cars.size():
		var c = S.cars[ci]; R = Node3D.new(); R.name = "Car%d" % ci; var N := []; var by := {}
		for m in c.mesh:
			if not by.has(int(m.node)): by[int(m.node)] = []
			by[int(m.node)].append(m)
		for i in c.nodes.size():
			var n = c.nodes[i]; var o: Node3D
			if by.has(i):
				o = MeshInstance3D.new(); var L := []
				for m in by[i]: L.append([arr(m, has_nm.call(m.m)), mat(m.m)])
				o.mesh = mesh(L); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else: o = Node3D.new()
			o.name = n.n if n.n != "car" else "Root"; o.transform = Transform3D(Basis(Quaternion(n.q[0], n.q[1], n.q[2], n.q[3])).scaled_local(v(n.s)), v(n.t)); N.append(o)
			if n.p < 0: R.add_child(o)
			else: N[int(n.p)].add_child(o)
		var f := MeshInstance3D.new(); f.name = "Far"; f.mesh = mesh([[arr(c.far), fm]]); R.add_child(f)
		if c.shade:
			var h := MeshInstance3D.new(); h.name = "Shade"; h.mesh = mesh([[arr(c.shade), fm]]); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; R.add_child(h)
		save(R, "res://scn/car%d.scn" % ci)
	quit()
