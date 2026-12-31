extends SceneTree
# сборка стадиона (scn/std.scn) и людей концерта (scn/crowd.scn)
const D := "/home/claude/crowd/"
var f: PackedByteArray; var M := {}; var R := Node3D.new(); var CR := Node3D.new()
func fa(q) -> PackedFloat32Array: return f.slice(int(q[0]), int(q[0]) + int(q[1]) * 4).to_float32_array()
func v3(q) -> PackedVector3Array: return f.slice(int(q[0]), int(q[0]) + int(q[1]) * 4).to_vector3_array()
func mat(k) -> Material:
	if M.has(k): return M[k]
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 0.85; m.metallic_specular = 0.3; m.resource_name = "st_" + k
	match k:
		"smooth": m.albedo_texture = load("res://tex/i_con.webp"); m.normal_enabled = true; m.normal_texture = load("res://tex/i_con_n.webp"); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 0.22; m.albedo_color = Color(1.55, 1.55, 1.75)
		"pave": m.albedo_texture = load("res://tex/i_pav.webp"); m.normal_enabled = true; m.normal_texture = load("res://tex/i_pav_n.webp"); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 0.4; m.albedo_color = Color(1.3, 1.3, 1.35)
		"ashlar": m.albedo_texture = load("res://tex/i_stn.webp"); m.normal_enabled = true; m.normal_texture = load("res://tex/i_stn_n.webp"); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 0.3
		"glassd": m.vertex_color_use_as_albedo = false; m.albedo_color = Color(0.03, 0.045, 0.06); m.roughness = 0.08; m.metallic = 0.5; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"steel": m.metallic = 0.45; m.roughness = 0.42
		"membrane": m.vertex_color_use_as_albedo = false; m.albedo_color = Color("#c4c9ce"); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.75; m.backlight_enabled = true; m.backlight = Color(0.25, 0.26, 0.28)
		"lamp": var q := ShaderMaterial.new(); var s := Shader.new(); s.code = "shader_type spatial; render_mode unshaded, cull_disabled; global uniform float night; uniform float off = 0.0; void fragment(){ ALBEDO = mix(mix(vec3(0.75, 0.78, 0.8), vec3(2.6, 2.7, 2.9), night), vec3(0.03, 0.032, 0.036), off); }"; q.shader = s; M[k] = q; return q
		"ribbon": var q := ShaderMaterial.new(); var s := Shader.new(); s.code = "shader_type spatial; render_mode unshaded, cull_disabled; uniform vec3 a : source_color = vec3(0.92); uniform vec3 b : source_color = vec3(0.02); uniform float sp = 0.06; uniform float pw = 0.9; void fragment(){ float u = fract(UV.x * 1.0 + TIME * sp); float d = step(0.5, fract(u * 3.0)); ALBEDO = mix(b, a, d * (0.75 + 0.25 * step(0.2, fract(UV.y * 24.0)))) * pw; }"; q.shader = s; M[k] = q; return q
		"cloth": m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.95
		"board": m.albedo_color = Color(0.32, 0.33, 0.35)
		"seatm": m.albedo_color = Color(0.5, 0.5, 0.5); m.roughness = 0.5
		"far": m.roughness = 0.9
		"crowd": var q := ShaderMaterial.new(); q.shader = load("res://shd/crowd.gdshader"); q.resource_name = "crowd"; M[k] = q; return q
	M[k] = m; return m
func own(n, r): for c in n.get_children(): c.owner = r
func put(r, n, me, mt, sh := false) -> MeshInstance3D: var o := MeshInstance3D.new(); o.name = n; o.mesh = me; me.surface_set_material(0, mt if mt else me.surface_get_material(0)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; r.add_child(o); return o
const AC := 2.7
static func el(A, t) -> Vector2: # точка сверхэллипса: полуоси A и A-18.28
	var c = cos(t); var s = sin(t); return Vector2(signf(c) * pow(absf(c), 2.0 / AC) * A, signf(s) * pow(absf(s), 2.0 / AC) * (A - 18.28))
func _init():
	f = FileAccess.get_file_as_bytes(D + "st.bin"); R.name = "Std"; CR.name = "Crowd"
	for q in JSON.parse_string(FileAccess.get_file_as_string(D + "st.json")):
		var A := []; A.resize(Mesh.ARRAY_MAX); A[0] = v3(q.p); A[1] = v3(q.nn); var c = fa(q.c); var C := PackedColorArray(); C.resize(c.size() / 4)
		for i in C.size(): C[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
		A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV] = f.slice(int(q.u[0]), int(q.u[0]) + int(q.u[1]) * 4).to_vector2_array(); A[Mesh.ARRAY_INDEX] = f.slice(int(q.i[0]), int(q.i[0]) + int(q.i[1]) * 4).to_int32_array()
		if q.m != "crowd" and q.m != "far": A[Mesh.ARRAY_TANGENT] = null
		var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
		if q.m == "crowd": put(CR, q.n, me, mat("crowd")); continue
		var o = put(R, "X_" + q.n if q.m != "far" else "FAR", me, mat(q.m), q.m in ["smooth", "membrane"])
		if q.m == "far": o.visibility_range_begin = 330.0
		elif q.m == "steel" or q.m == "cloth": o.visibility_range_end = 380.0
		else: o.visibility_range_end = 340.0
	# поле
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_normal(Vector3.UP); s.set_uv(Vector2.ZERO); s.add_vertex(Vector3.ZERO)
	for i in 97: var p = el(56.6, TAU * i / 96); s.set_normal(Vector3.UP); s.set_uv(p); s.add_vertex(Vector3(p.x, 0, p.y))
	for i in 96:
		for v in [0, i + 1, i + 2]: s.add_index(v)
	s.generate_tangents(); var pm := ShaderMaterial.new(); pm.shader = load("res://shd/pitch.gdshader"); pm.set_shader_parameter("gr", load("res://tex/st_gr.webp")); pm.set_shader_parameter("gn", load("res://tex/st_gr_n.webp")); pm.set_shader_parameter("nz", load("res://tex/noise.png")); var g = put(R, "Pitch", s.commit(), pm); g.position.y = 0.18
	# проход в воротах и под трибуной
	var am := StandardMaterial3D.new(); am.albedo_texture = load("res://tex/n_asph.webp"); am.normal_enabled = true; am.normal_texture = load("res://tex/n_asph_n.webp"); am.uv1_triplanar = true; am.uv1_scale = Vector3.ONE * 0.2; am.roughness = 0.9
	for x in [-73.9, 73.9]: var b := PlaneMesh.new(); b.size = Vector2(36.0, 9.6); var o = put(R, "Gate%d" % int(x > 0), am_(b, am), null); o.position = Vector3(x, 0.20, 0)
	goals(); seats(); pad()
	var ps := PackedScene.new(); own(R, R); ps.pack(R); print("стадион ", ResourceSaver.save(ps, "res://scn/std.scn", ResourceSaver.FLAG_COMPRESS)); ps = PackedScene.new(); own(CR, CR); ps.pack(CR); print("толпа ", ResourceSaver.save(ps, "res://scn/crowd.scn", ResourceSaver.FLAG_COMPRESS)); quit()
func am_(b, m): var a := ArrayMesh.new(); a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.get_mesh_arrays()); a.surface_set_material(0, m); return a
func goals():
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sg in [-1.0, 1.0]:
		for q in [[Vector3(sg * 46.5, 1.22, -3.66), Vector3(0.12, 2.44, 0.12)], [Vector3(sg * 46.5, 1.22, 3.66), Vector3(0.12, 2.44, 0.12)], [Vector3(sg * 46.5, 2.44, 0), Vector3(0.12, 0.12, 7.44)]]: var b := BoxMesh.new(); b.size = q[1]; s.append_from(b, 0, Transform3D(Basis(), q[0]))
	var m := StandardMaterial3D.new(); m.albedo_color = Color("#eef0f2"); m.roughness = 0.35; var o = put(R, "Goals", s.commit(), m); o.position.y = 0.18; o.visibility_range_end = 260
	var n := SurfaceTool.new(); n.begin(Mesh.PRIMITIVE_LINES) # сетка из нитей
	for sg in [-1.0, 1.0]:
		for i in 38:
			var z = -3.66 + 7.32 * i / 37
			for e in [[0.0, 2.44], [0.9, 2.40], [0.9, 2.40], [1.9, 0.0]]: n.add_vertex(Vector3(sg * (46.55 + e[0]), e[1], z))
		for i in 13:
			var k = i / 12.0; var a = Vector2(0.9, 2.4).lerp(Vector2(1.9, 0.0), k)
			for z in [-3.66, 3.66]: n.add_vertex(Vector3(sg * (46.55 + a.x), a.y, z))
	var w := StandardMaterial3D.new(); w.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; w.albedo_color = Color(0.85, 0.87, 0.9, 0.55); w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var o2 = put(R, "Net", n.commit(), w); o2.position.y = 0.18; o2.visibility_range_end = 70
func seat() -> ArrayMesh: # пластиковое кресло: сиденье, спинка с изгибом, ножка
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_smooth_group(0); var pr = [Vector2(0.21, 0.40), Vector2(0.20, 0.43), Vector2(-0.10, 0.395), Vector2(-0.17, 0.43), Vector2(-0.23, 0.80), Vector2(-0.25, 0.80)]
	for i in pr.size() - 1:
		var a = pr[i]; var b = pr[i + 1]; var v = [Vector3(-0.22, a.y, a.x), Vector3(0.22, a.y, a.x), Vector3(-0.22, b.y, b.x), Vector3(0.22, b.y, b.x)]
		for k in [0, 1, 2, 1, 3, 2]: s.add_vertex(v[k])
	for k in [Vector3(-0.03, 0.40, -0.05), Vector3(0.03, 0.40, -0.05), Vector3(-0.03, 0.0, -0.12), Vector3(0.03, 0.40, -0.05), Vector3(0.03, 0.0, -0.12), Vector3(-0.03, 0.0, -0.12)]: s.add_vertex(k)
	s.generate_normals(); return s.commit()
func seats():
	var me = seat(); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 0.45; m.metallic_specular = 0.45; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.resource_name = "st_seat"; me.surface_set_material(0, m); var S := {}; var n := 0
	var fs := SurfaceTool.new(); fs.begin(Mesh.PRIMITIVE_TRIANGLES); var vi := 0
	for t in [[57.08, 1.63, 0.693, 0.4195, 20, 0], [73.40, 13.72, 0.744, 0.500, 18, 1]]:
		for r in t[4]:
			var A = t[0] + 0.28 + r * t[2]; var y = t[1] + r * t[3]; var L := PackedVector2Array(); var N = 1440
			for i in N + 1: L.append(el(A, TAU * i / N))
			var ac := 0.0; var nx := 0.27; var cnt := 0; var on := false
			for i in N:
				var d = L[i].distance_to(L[i + 1])
				while nx < ac + d:
					var p = L[i].lerp(L[i + 1], (nx - ac) / d); var th = TAU * (i + 0.5) / N; var ai = fposmod(th / TAU * 32.0, 1.0); var tn = (L[i + 1] - L[i]).normalized(); var ny = Vector2(-tn.y, tn.x) # внутрь
					if ny.dot(p) > 0: ny = -ny
					nx += 0.52
					if ai < 0.055 or ai > 0.945 or t[5] == 0 and absf(p.y) < 6.4 and absf(p.x) > 40 or t[5] == 0 and absf(absf(p.x) - 25) < 1.7: on = false; continue
					var se = int(th / TAU * 24) % 24 + 24 * t[5]
					if not S.has(se): S[se] = []
					var w = (int(floorf(th / TAU * 32.0)) + (r / 5)) % 4 == 0 # чёрные ряды с белыми блоками
					S[se].append([Transform3D(Basis(Vector3(-tn.x, 0, -tn.y) if Vector3(tn.x, 0, tn.y).cross(Vector3.UP).dot(Vector3(ny.x, 0, ny.y)) > 0 else Vector3(tn.x, 0, tn.y), Vector3.UP, Vector3(ny.x, 0, ny.y)), Vector3(p.x, y, p.y)), Color(0.62, 0.62, 0.61) if w else Color(0.022, 0.023, 0.026)]); n += 1
				ac += d
			for i in 480: # вдали ряд кресел одной лентой
				var th = TAU * (i + 0.5) / 480; var p = el(A, TAU * i / 480.0); var q = el(A, TAU * (i + 1) / 480.0); var ai = fposmod(th / TAU * 32.0, 1.0)
				if ai < 0.055 or ai > 0.945 or t[5] == 0 and absf(p.y) < 6.4 and absf(p.x) > 40: continue
				var cc = Color(0.52, 0.52, 0.51) if (int(floorf(th / TAU * 32.0)) + (r / 5)) % 4 == 0 else Color(0.018, 0.019, 0.022); var ny3 = -Vector3(p.x, 0, p.y).normalized(); var ip = 1.0 - 0.42 / Vector2(p.x, p.y).length()
				for v in [Vector3(p.x, y + 0.78, p.y), Vector3(q.x, y + 0.78, q.y), Vector3(p.x, y + 0.42, p.y), Vector3(q.x, y + 0.42, q.y), Vector3(p.x * ip, y + 0.42, p.y * ip), Vector3(q.x * ip, y + 0.42, q.y * ip)]: fs.set_normal((ny3 + Vector3.UP).normalized()); fs.set_color(cc); fs.add_vertex(v)
				for v in [0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4]: fs.add_index(vi + v)
				vi += 6
	var fo = put(R, "SeatsFar", fs.commit(), m); fo.visibility_range_begin = 0; fo.visibility_range_end = 420
	for k in S:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = me; mm.instance_count = S[k].size(); var c := Vector3.ZERO
		for q in S[k]: c += q[0].origin / S[k].size()
		for i in S[k].size(): var T = S[k][i][0]; T.origin -= c; mm.set_instance_transform(i, T); mm.set_instance_color(i, S[k][i][1])
		var o := MultiMeshInstance3D.new(); o.name = "Seat%d" % k; o.multimesh = mm; o.position = c; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visibility_range_end = 46.0; R.add_child(o)
	print("кресел ", n)
func pad(): # площадка на воде: плитка, бетонная стенка, перила у воды
	var P := []; var x0 = -125.0; var x1 = 112.0; var z0 = -98.0; var z1 = 95.0; var r = 22.0
	for q in [[x1 - r, z1 - r, 0.0], [x0 + r, z1 - r, 0.5], [x0 + r, z0 + r, 1.0], [x1 - r, z0 + r, 1.5]]:
		for i in 13: var a = PI * (q[2] + 0.5 * i / 12.0); P.append(Vector2(q[0] + cos(a) * r, q[1] + sin(a) * r))
	var pv := StandardMaterial3D.new(); pv.albedo_texture = load("res://tex/i_pav.webp"); pv.normal_enabled = true; pv.normal_texture = load("res://tex/i_pav_n.webp"); pv.uv1_triplanar = true; pv.uv1_scale = Vector3.ONE * 0.3; pv.roughness = 0.9; pv.albedo_color = Color(0.66, 0.76, 0.90)
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var L = P.size() # кольцо: внутри стадион
	for i in L:
		s.set_normal(Vector3.UP); s.add_vertex(Vector3(P[i].x, 0, P[i].y)); var d = P[i].normalized(); var t = 86.0
		while pow(absf(d.x) * t / 88.0, AC) + pow(absf(d.y) * t / 69.7, AC) > 1.0: t -= 1.0
		s.set_normal(Vector3.UP); s.add_vertex(Vector3(d.x * t, 0, d.y * t))
	for i in L:
		var a = i * 2; var b = ((i + 1) % L) * 2
		for v in [a, b, a + 1, a + 1, b, b + 1]: s.add_index(v)
	var o = put(R, "PadTop", s.commit(), pv); o.position.y = 0.10
	var c := StandardMaterial3D.new(); c.albedo_texture = load("res://tex/i_con.webp"); c.uv1_triplanar = true; c.uv1_scale = Vector3.ONE * 0.25; c.roughness = 0.9; s = SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in L:
		var a = P[i]; var b = P[(i + 1) % L]; var n2 = Vector2(b.y - a.y, a.x - b.x).normalized(); var nn = Vector3(n2.x, 0, n2.y)
		for v in [Vector3(a.x, 0.1, a.y), Vector3(b.x, 0.1, b.y), Vector3(a.x, -4, a.y), Vector3(b.x, 0.1, b.y), Vector3(b.x, -4, b.y), Vector3(a.x, -4, a.y)]: s.set_normal(nn); s.add_vertex(v)
	c.cull_mode = BaseMaterial3D.CULL_DISABLED; put(R, "PadSide", s.commit(), c)
	var me := StandardMaterial3D.new(); me.albedo_color = Color("#30343a"); me.metallic = 0.6; me.roughness = 0.4; s = SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in L:
		var a = P[i]; var b = P[(i + 1) % L]; var l = a.distance_to(b); var m = maxi(1, int(l / 2.4)); var an = atan2(b.x - a.x, b.y - a.y)
		for k in m:
			var p = a.lerp(b, (k + 0.5) / m)
			if p.y < -88 and p.x < -78: continue # проход с берега
			var B = Basis(Vector3.UP, an)
			for q in [[Vector3(0.05, 0.05, l / m), 1.05], [Vector3(0.03, 0.03, l / m), 0.62], [Vector3(0.03, 0.03, l / m), 0.30]]: var bx := BoxMesh.new(); bx.size = q[0]; s.append_from(bx, 0, Transform3D(B, Vector3(p.x, q[1] + 0.1, p.y)))
			var po := BoxMesh.new(); po.size = Vector3(0.06, 1.05, 0.06); s.append_from(po, 0, Transform3D(B, Vector3(p.x, 0.62, p.y) + B * Vector3(0, 0, l / m / 2)))
	var ra = put(R, "Rail", s.commit(), me); ra.visibility_range_end = 180
	# лесенки с поля на нижний ярус
	s = SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [-25.0, 25.0]:
		for sg in [-1.0, 1.0]:
			var zw = (57.0 - 18.28) * pow(1.0 - pow(absf(x) / 57.0, AC), 1.0 / AC)
			for k in 8: var b := BoxMesh.new(); var h = 1.45 * (k + 1) / 8; b.size = Vector3(2.6, h, 0.4); s.append_from(b, 0, Transform3D(Basis(), Vector3(x, 0.18 + h / 2, sg * (zw - 3.2 + 0.4 * k + 0.2))))
	put(R, "Steps", s.commit(), c)
