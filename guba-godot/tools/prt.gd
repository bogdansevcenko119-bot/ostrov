extends SceneTree
# сборка контейнеровоза и контейнеров на палубу из выгрузки conv.py
const D := "/home/claude/port/out/"
var B: PackedByteArray; var ML; var M := {}
func tx(pre, n): return load("res://tex/%s_%s.webp" % [pre, n]) if pre == "sh" else load("res://port/port_%s.jpg" % n)
func mat(pre, nm, col) -> Material:
	var k = pre + "_" + nm + ("v" if col else "")
	if M.has(k): return M[k]
	var q = ML[pre + "_" + nm]; var m := StandardMaterial3D.new(); m.resource_name = "Prt_" + nm; m.roughness = q.r; m.metallic_specular = 0.4
	if q.t != "": m.albedo_texture = tx(pre, q.t)
	m.albedo_color = Color(q.f[0], q.f[1], q.f[2], q.f[3]).linear_to_srgb()
	if q.n != "": m.normal_enabled = true; m.normal_texture = tx(pre, q.n); m.normal_scale = 0.9
	if q.a == "MASK": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = q.c
	elif q.a == "BLEND": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if q.d: m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if q.e: m.emission_enabled = true; m.emission_texture = tx(pre, q.t); m.emission = Color.BLACK; m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; m.emission = Color.WHITE; m.emission_energy_multiplier = 1.0
	if nm == "Hull": m.normal_scale = 0.4
	if nm in ["Glass", "Windows"]: m.metallic_specular = 0.7
	if nm in ["Quay", "Asphalt"]: m.metallic_specular = 0.25; m.albedo_color = Color(1.0, 1.0, 1.0)
	if col: m.vertex_color_use_as_albedo = true
	M[k] = m; return m
func mesh(q, into: ArrayMesh = null, mt = null) -> ArrayMesh:
	var o = int(q.o); var n = int(q.nv); var A := []; A.resize(Mesh.ARRAY_MAX)
	A[0] = B.slice(o, o + n * 12).to_vector3_array(); o += n * 12; A[1] = B.slice(o, o + n * 12).to_vector3_array(); o += n * 12; A[Mesh.ARRAY_TEX_UV] = B.slice(o, o + n * 8).to_vector2_array(); o += n * 8
	var c := B.slice(o, o + n * 12).to_vector3_array(); o += n * 12; var I := B.slice(o, o + int(q.ni) * 4).to_int32_array()
	if q.c: var C := PackedColorArray(); for v in c: C.append(Color(v.x, v.y, v.z)); A[Mesh.ARRAY_COLOR] = C
	A[Mesh.ARRAY_INDEX] = I; var st := SurfaceTool.new(); st.create_from_arrays(A)
	if mt.normal_enabled: st.generate_tangents()
	st.set_material(mt); return st.commit(into)
func _init():
	B = FileAccess.get_file_as_bytes(D + "geo.bin"); ML = JSON.parse_string(FileAccess.get_file_as_string(D + "mat.json")); var L = JSON.parse_string(FileAccess.get_file_as_string(D + "geo.json")); var R := {}
	for s in ["ship"]: R[s] = Node3D.new(); R[s].name = s.capitalize()
	var cont := {}; var n := {}
	for q in L:
		var mt = mat("sh" if q.s == "ship" else "pt", q.m, q.c)
		if q.s == "cont": cont[q.n] = mesh(q, cont.get(q.n), mt); continue
		var r = R[q.s]
		if q.n in ["A", "B"]: # порт: по материалу на сетку
			var o := MeshInstance3D.new(); o.name = q.n + "_" + q.m; o.mesh = mesh(q, null, mt); r.add_child(o); o.owner = r; flags(o, q)
		else:
			var k = q.s + q.n
			if not n.has(k): var o := MeshInstance3D.new(); o.name = q.n; o.position = Vector3(q.p[0], q.p[1], q.p[2]); r.add_child(o); o.owner = r; n[k] = [o, ArrayMesh.new()]
			mesh(q, n[k][1], mt); n[k][0].mesh = n[k][1]; flags(n[k][0], q)
	for s in R: var e := PackedScene.new(); e.pack(R[s]); print(s, " ", R[s].get_child_count(), " ", ResourceSaver.save(e, "res://scn/%s.scn" % s, ResourceSaver.FLAG_COMPRESS))
	for k in cont: print(k, " ", cont[k].get_surface_count(), " ", ResourceSaver.save(cont[k], "res://scn/p_%s.res" % k, ResourceSaver.FLAG_COMPRESS))
	quit()
func flags(o, q):
	if q.m in ["Asphalt", "Decals", "Grime", "Glass"] and q.n in ["A", "B"]: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if q.n == "B": o.visibility_range_end = 420.0
	if q.s == "port" and q.m in ["Grime", "Decals"]: o.visibility_range_end = 330.0
	if q.n == "Hull": o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if q.n == "Interior": o.visibility_range_end = 70.0
	if q.n == "Details": o.visibility_range_end = 190.0
