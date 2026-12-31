extends SceneTree
# сборка Нюрбургринга: куски трассы, дорога с тоннелем от «Таврии», холмы вокруг
const D := "/home/claude/nur/"
var R := Node3D.new(); var M := {}; var J; var B: PackedByteArray
func mat(im, al, t, fc = [1, 1, 1]) -> Material:
	var k = im + al + t + str(fc)
	if M.has(k): return M[k]
	var m := StandardMaterial3D.new(); m.roughness = 0.92; m.metallic_specular = 0.25
	if im.begins_with("Image_"): m.albedo_texture = load("res://tex/nu_%s.webp" % im.substr(6))
	else: m.albedo_color = Color({"c15": "#c9ced4", "c6": "#cfd2d4", "c17": "#2c6b3c"}.get(im, "#9a9da0")); m.roughness = 0.6
	if al == "S": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.42; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif al == "B": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.render_priority = 1
	if t == "24": m.roughness = 0.82; m.normal_enabled = true; m.normal_texture = load("res://tex/n_asph_n.webp"); m.normal_scale = 0.5
	if t == "22": m.albedo_color = Color(0.86, 0.90, 0.80); m.roughness = 1.0; m.detail_enabled = false
	if im == "Image_16": m.albedo_color = Color(0.72, 0.78, 0.68)
	if im in ["Image_6"]: m.metallic = 0.6; m.roughness = 0.3
	var tn = Color(m.albedo_color.r * pow(fc[0], 0.4545), m.albedo_color.g * pow(fc[1], 0.4545), m.albedo_color.b * pow(fc[2], 0.4545)); m.albedo_color = Color(tn.r * 0.80, tn.g * 0.80, tn.b * 0.82)
	m.resource_name = k.replace(",", "").replace(" ", ""); M[k] = m; return m
func add(n, mesh, pos, mt, sh := false) -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.name = n; o.mesh = mesh; o.position = pos; mesh.surface_set_material(0, mt); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; R.add_child(o); o.owner = R; return o
func arr(P, N, U, I, C = null) -> ArrayMesh:
	var A := []; A.resize(Mesh.ARRAY_MAX); A[0] = P; A[1] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_INDEX] = I
	if C != null: A[Mesh.ARRAY_COLOR] = C
	A[Mesh.ARRAY_TANGENT] = null; var st := SurfaceTool.new(); st.create_from_arrays(A); st.generate_tangents(); return st.commit()
func gr(x, z) -> float:
	var i = clampi(roundi(x - J.x0), 0, int(J.nx) - 1); var j = clampi(roundi(z - J.z0), 0, int(J.nz) - 1); return B.decode_u16((j * int(J.nx) + i) * 4) / 100.0 - 20.0
func gr2(x, z) -> float:
	var u = clampf(x - J.x0, 0, J.nx - 2); var v = clampf(z - J.z0, 0, J.nz - 2); var i = int(u); var j = int(v); var a = u - i; var b = v - j; var o = (j * int(J.nx) + i) * 4; var p = o + int(J.nx) * 4; return lerpf(lerpf(B.decode_u16(o), B.decode_u16(o + 4), a), lerpf(B.decode_u16(p), B.decode_u16(p + 4), a), b) / 100.0 - 20.0
func fill(): # заплатки там, где в модели нет земли: по высоте столкновений
	if not FileAccess.file_exists(D + "fill.json"): return
	var F = JSON.parse_string(FileAccess.get_file_as_string(D + "fill.json")); var f := FileAccess.get_file_as_bytes(D + "fill.bin"); var c := 0
	for q in F:
		var P := f.slice(int(q.o), int(q.o) + int(q.nv) * 12).to_vector3_array(); var o2 = int(q.o) + int(q.nv) * 12; var N := f.slice(o2, o2 + int(q.nv) * 12).to_vector3_array(); o2 += int(q.nv) * 12; var X := f.slice(o2, o2 + int(q.ni) * 4).to_int32_array(); var U := PackedVector2Array()
		for v in P: U.append(Vector2(v.x + q.c[0], v.z + q.c[2]) / 6.0)
		var m := StandardMaterial3D.new(); m.roughness = 0.95; m.metallic_specular = 0.2; m.albedo_texture = load("res://tex/%s.webp" % ["nu_11", "n_asph", "nu_18"][int(q.k)]); m.albedo_color = [Color(0.72, 0.76, 0.66), Color(0.75, 0.75, 0.75), Color(0.8, 0.8, 0.8)][int(q.k)]
		if int(q.k) == 2 and m.albedo_texture == null: m.albedo_color = Color("#a99a80")
		add("gf%d" % c, arr(P, N, U, X), Vector3(q.c[0], q.c[1], q.c[2]), m); c += 1
	print("заплаток ", c)
func _init():
	R.name = "Nur"; J = JSON.parse_string(FileAccess.get_file_as_string("res://data/nur.json")); B = FileAccess.get_file_as_bytes("res://data/nur.bin")
	var cq := Curve3D.new()
	for i in PT.size(): var a = PT[maxi(i - 1, 0)]; var b = PT[mini(i + 1, PT.size() - 1)]; var t = Vector3(b[0] - a[0], 0, b[1] - a[1]) / 6.0; cq.add_point(Vector3(PT[i][0], 0, PT[i][1]), -t, t)
	for p in cq.get_baked_points(): if p.x > 1230 and p.x < 1450: CR.append(Vector2(p.x, p.z))
	var I = JSON.parse_string(FileAccess.get_file_as_string(D + "nur.idx")); var f := FileAccess.open(D + "nur.geo", FileAccess.READ); var n := 0
	for q in I:
		f.seek(int(q.o)); var nv = int(q.nv); var P := f.get_buffer(nv * 12).to_vector3_array(); var N := f.get_buffer(nv * 12).to_vector3_array(); var U := f.get_buffer(nv * 8).to_vector2_array(); var X := f.get_buffer(int(q.ni) * 4).to_int32_array()
		if q.im == "Image_15": # лишние стоячие треугольники модели
			var Y := PackedInt32Array()
			for t in range(0, X.size(), 3):
				var h = maxf(P[X[t]].y, maxf(P[X[t + 1]].y, P[X[t + 2]].y)) - minf(P[X[t]].y, minf(P[X[t + 1]].y, P[X[t + 2]].y))
				if h < 5.0: Y.append_array([X[t], X[t + 1], X[t + 2]])
			X = Y
			if X.is_empty(): continue
		if not q.t in ["22", "18", "26", "24", "41", "38"]:
			var o0 = Vector3(q.c[0], q.c[1], q.c[2])
			if o0.x < 1900 and CR.size():
				var Y := PackedInt32Array()
				for t in range(0, X.size(), 3):
					var hit = false
					for v in 3: var w0 = P[X[t + v]] + o0; hit = hit or w0.x > 1240 and w0.x < 1440 and cd_(w0.x, w0.z) < 6.4
					if not hit: Y.append_array([X[t], X[t + 1], X[t + 2]])
				X = Y
				if X.is_empty(): continue
		if q.im in ["Image_15", "Image_39", "Image_37", "Image_14"]: # предметы, стоящие прямо на гоночной полосе
			var Y := PackedInt32Array(); var o1 = Vector3(q.c[0], q.c[1], q.c[2])
			for t in range(0, X.size(), 3):
				var c0 = (P[X[t]] + P[X[t + 1]] + P[X[t + 2]]) / 3.0 + o1; var h0 = c0.y - gr2(c0.x, c0.z)
				if h0 > 0.12 and h0 < 3.0 and ld_(c0) < 5.0: continue
				Y.append_array([X[t], X[t + 1], X[t + 2]])
			X = Y
			if X.is_empty(): continue
		var big = q.t in ["22", "18", "26", "24"]; var o = add("%s%d" % ["g" if big else "b" if q.t != "34" else "s", n], arr(P, N, U, X), Vector3(q.c[0], q.c[1], q.c[2]), mat(q.im, q.al, q.t, q.f), not big and q.al == "O"); n += 1
		if q.t == "34": o.visibility_range_end = 260.0
		if q.t == "38": o.position.y += 0.02
	road(); hills(); fill()
	var ps := PackedScene.new(); ps.pack(R); print("сохранено ", ResourceSaver.save(ps, "res://scn/nur.scn", ResourceSaver.FLAG_COMPRESS), " кусков ", n, " материалов ", M.size()); quit()
# ---------- дорога и тоннель
const PT := [[11, -196], [11, -250], [11, -330], [24, -470], [80, -680], [230, -940], [480, -1240], [760, -1530], [960, -1728], [1100, -1812], [1220, -1826], [1330, -1810], [1412, -1789], [1470, -1777]]
func road():
	var c := Curve3D.new()
	for i in PT.size(): var a = PT[maxi(i - 1, 0)]; var b = PT[mini(i + 1, PT.size() - 1)]; var t = Vector3(b[0] - a[0], 0, b[1] - a[1]) / 6.0; c.add_point(Vector3(PT[i][0], 0, PT[i][1]), -t, t)
	c.bake_interval = 1.0; var L = c.get_baked_length(); var n = int(L / 5.0); var e = PT[-1]; var y1 = gr(e[0], e[1]); var Q := []
	for i in n + 1:
		var p = c.sample_baked(L * i / n); var s = L * i / n; var k = smoothstep(120.0, L - 200.0, s); p.y = lerpf(0.02, y1, k)
		if p.x > J.x0 + 6: p.y = lerpf(p.y, gr(p.x, p.z), smoothstep(J.x0 + 6, J.x0 + 40, p.x))
		Q.append(p)
	print("дорога ", L, " м, высота ", y1); var W := []
	for i in n + 1: var t = (Q[mini(i + 1, n)] - Q[maxi(i - 1, 0)]).normalized(); W.append(Vector3(-t.z, 0, t.x).normalized()) # вправо по ходу
	var gg := []; var ie = n - int(265.0 / 5) # насыпь: дорога не ниже травы модели
	for i in n + 1:
		var m = -1e9
		gg.append(m)
	for i in range(ie, n + 1):
		if Q[i].x > J.x0 + 4:
			var m = -1e9
			for u in 27: m = maxf(m, gr(Q[i].x + W[i].x * (-6.5 + 0.5 * u), Q[i].z + W[i].z * (-6.5 + 0.5 * u)))
			gg[i] = m + 0.05
			if i > n - 14: Q[i].y = gr(Q[i].x, Q[i].z)
	for it in 900:
		for i in range(ie, n - 13): Q[i].y = maxf((Q[i - 1].y + Q[i + 1].y) / 2, gg[i])
	var s0 = int(140.0 / 5); var s1 = n - int(265.0 / 5); J.road = Q.map(func(q): return [snappedf(q.x, .01), snappedf(q.y, .01), snappedf(q.z, .01)]); J.t0 = s0; J.t1 = s1
	var h = FileAccess.open("/home/claude/godot/p/data/nur.json", FileAccess.WRITE); h.store_string(JSON.stringify(J)); h.close()
	var asp := StandardMaterial3D.new(); asp.albedo_texture = load("res://tex/n_asph.webp"); asp.normal_enabled = true; asp.normal_texture = load("res://tex/n_asph_n.webp"); asp.roughness = 0.88; var wh := StandardMaterial3D.new(); wh.albedo_color = Color("#d9dad4"); wh.roughness = 0.8
	var con := StandardMaterial3D.new(); con.albedo_texture = load("res://tex/i_con.webp"); con.normal_enabled = true; con.normal_texture = load("res://tex/i_con_n.webp"); con.albedo_color = Color("#969da8"); con.roughness = 0.9; con.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lam := StandardMaterial3D.new(); lam.albedo_color = Color("#fff1d2"); lam.emission_enabled = true; lam.emission = Color("#ffe2ad"); lam.emission_energy_multiplier = 3.0; var met := StandardMaterial3D.new(); met.albedo_color = Color("#aeb4ba"); met.metallic = 0.8; met.roughness = 0.4; met.cull_mode = BaseMaterial3D.CULL_DISABLED
	var step = 40
	for a in range(0, n, step): # куски по 200 м
		var b = mini(a + step, n); strip(Q, W, a, b, [[-5.9, 0.03], [-4.0, 0.03], [-2.0, 0.03], [0.0, 0.03], [2.0, 0.03], [4.0, 0.03], [5.9, 0.03]], asp, "r", 6.0)
		for x in [-5.3, 5.3]: strip(Q, W, a, mini(b, n - 9), [[x - 0.07, 0.045], [x + 0.07, 0.045]], wh, "l", 1.0)
		dash(Q, W, a, mini(b, n - 12), wh)
	var tm := ShaderMaterial.new(); tm.shader = load("res://shd/tunnel.gdshader"); tm.set_shader_parameter("con", load("res://tex/i_con.webp")); tm.set_shader_parameter("cn", load("res://tex/i_con_n.webp")); tm.set_shader_parameter("nz", load("res://tex/noise.png"))
	var tr = tm.duplicate(); tr.set_shader_parameter("con", load("res://tex/n_asph.webp")); tr.set_shader_parameter("cn", load("res://tex/n_asph_n.webp")); tr.set_shader_parameter("road", 1.0)
	var pr := [] # свод тоннеля
	for k in 17: var u = PI * k / 16; pr.append([-cos(u) * 6.7, 2.6 + sin(u) * 4.3])
	pr.push_front([-6.7, 1.0]); pr.push_front([-6.0, 0.95]); pr.push_front([-5.9, 0.0]); pr.append([6.7, 1.0]); pr.append([6.0, 0.95]); pr.append([5.9, 0.0])
	var pl := 0.0
	for k in range(1, pr.size()): pl += Vector2(pr[k][0] - pr[k - 1][0], pr[k][1] - pr[k - 1][1]).length()
	tm.set_shader_parameter("len", pl)
	for a in range(s0, s1, step): var b = mini(a + step, s1); strip(Q, W, a, b, pr, tm, "t", 5.0, true); strip(Q, W, a, b, [[-5.88, 0.04], [5.88, 0.04]], tr, "r2", 6.0); strip(Q, W, a, b, [[-6.55, 1.55], [-6.60, 1.72]], met, "t", 1.0); strip(Q, W, a, b, [[6.60, 1.72], [6.55, 1.55]], met, "t", 1.0); lamps(Q, W, a, b, lam)
	for r in [[4, s0], [s1, n - 18]]: # отбойники на открытых участках
		for sg in [-1.0, 1.0]: strip(Q, W, r[0], r[1], [[sg * 6.45, 0.42], [sg * 6.40, 0.58], [sg * 6.45, 0.74]], met, "m", 1.0); posts(Q, W, r[0], r[1], sg, met)
	J.q = Q; J.w = W; portal(Q[s0], W[s0], con, false); portal(Q[s1], W[s1], con, true); J.q = Q; J.w = W
func strip(Q, W, a, b, pr, m, nm, uv, inn := false):
	if b <= a: return
	var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var X := PackedInt32Array(); var o = Q[a]; var k = pr.size(); var L := [0.0]
	for i in range(1, k): L.append(L[-1] + Vector2(pr[i][0] - pr[i - 1][0], pr[i][1] - pr[i - 1][1]).length())
	for i in range(a, b + 1):
		for j in k:
			var v3 = Q[i] + W[i] * pr[j][0]; if absf(pr[j][0]) < 6.0: v3.y = lerpf(v3.y, gr2(v3.x, v3.z), smoothstep(Q.size() - 27.0, Q.size() - 13.0, float(i))) # в конце дорога ложится на рельеф трассы
			P.append(v3 + Vector3(0, pr[j][1], 0) - o); var d = Vector2(pr[mini(j + 1, k - 1)][0] - pr[maxi(j - 1, 0)][0], pr[mini(j + 1, k - 1)][1] - pr[maxi(j - 1, 0)][1]).normalized(); var nn = W[i] * -d.y + Vector3(0, d.x, 0)
			N.append(-nn if inn else nn); U.append(Vector2(L[j] / uv, i * 5.0 / uv))
	for i in b - a:
		for j in k - 1: var s = i * k + j; X.append_array([s, s + 1, s + k, s + 1, s + k + 1, s + k] if inn else [s, s + k, s + 1, s + 1, s + k, s + k + 1])
	add("%s_%d_%d" % [nm, a, roundi(pr[0][0] * 10) + 99], arr(P, N, U, X), o, m)
func dash(Q, W, a, b, m):
	if b <= a: return
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var o = Q[a]; var c := 0
	for i in range(a, b, 2):
		var p = Q[i] - o; var q = Q[i].lerp(Q[i + 1], 0.8) - o
		for v in [p - W[i] * 0.07, p + W[i] * 0.07, q - W[i] * 0.07, q + W[i] * 0.07]: s.set_normal(Vector3.UP); s.set_uv(Vector2.ZERO); s.add_vertex(v + Vector3(0, 0.045, 0))
		for v in [0, 2, 1, 1, 2, 3]: s.add_index(c + v)
		c += 4
	add("d_%d" % a, s.commit(), o, m)
func bx(s, sz, t): var b := BoxMesh.new(); b.size = sz; s.append_from(b, 0, t)
func lamps(Q, W, a, b, m):
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var o = Q[a]
	for i in range(a, b, 3):
		for x in [-3.2, 3.2]: bx(s, Vector3(0.35, 0.10, 1.9), Transform3D(Basis(W[i], Vector3.UP, W[i].cross(Vector3.UP)), Q[i] - o + W[i] * x + Vector3(0, 6.25, 0)))
	add("e_%d" % a, s.commit(), o, m)
func posts(Q, W, a, b, sg, m):
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var o = Q[a]
	for i in range(a, b): bx(s, Vector3(0.09, 0.85, 0.09), Transform3D(Basis(), Q[i] - o + W[i] * sg * 6.52 + Vector3(0, 0.36, 0)))
	add("p_%d_%d" % [a, int(sg) + 1], s.commit(), o, m)
func portal(q, w, m, ex): # бетонный фасад с аркой
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var P := []; var F := []
	for k in 25: var u = PI * k / 24; P.append(Vector2(-cos(u) * 6.7, 2.6 + sin(u) * 4.3)); var d = Vector2(-cos(u), sin(u)); var e = minf(13.0 / maxf(absf(d.x), 0.001), 8.4 / maxf(d.y, 0.001)); F.append(Vector2(0, 2.6) + d * e)
	P.push_front(Vector2(-6.7, -1)); F.push_front(Vector2(-13, -1)); P.append(Vector2(6.7, -1)); F.append(Vector2(13, -1)); var fw = w.cross(Vector3.UP).normalized() * (-1.0 if ex else 1.0) # наружу
	for z in [0.9, -0.2]:
		for i in P.size() - 1:
			var L := [P[i], P[i + 1], F[i], F[i + 1]]; var c := []
			for v in L: s.set_normal(fw * (1 if z > 0 else -1)); s.set_uv(v / 5.0); s.add_vertex(w * v.x + Vector3(0, v.y, 0) - fw * z * -1.0)
	var id := 0
	for z in 2:
		for i in P.size() - 1:
			for v in ([0, 2, 1, 1, 2, 3] if z == 0 else [0, 1, 2, 1, 3, 2]): s.add_index(id + v)
			id += 4
	s.generate_tangents(); add("q_%d" % int(ex), s.commit(), q, m, true)
# ---------- холмы
var ns := FastNoiseLite.new()
func hills():
	ns.seed = 7; ns.frequency = 0.006; ns.fractal_octaves = 4; var Q = J.q; var W = J.w; var a = Q[int(J.t0)]
	var sn := ShaderMaterial.new(); var sh := Shader.new(); sh.code = """shader_type spatial; render_mode diffuse_burley;
uniform sampler2D a : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D n : hint_normal, repeat_enable, filter_linear_mipmap; uniform sampler2D r : source_color, repeat_enable, filter_linear_mipmap; uniform float s = 0.12; uniform vec3 tint = vec3(1.0);
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() { float k = smoothstep(0.80, 0.62, normalize(wn).y); vec3 c = texture(a, wp.xz * s).rgb * mix(0.86, 1.1, texture(a, wp.xz * s * 0.13).g) * tint; vec2 v = abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy; vec3 q = texture(r, v * 0.10).rgb; q = mix(vec3(dot(q, vec3(0.33))), q, 0.25) * 0.8; ALBEDO = mix(c, q, k) * COLOR.rgb; ROUGHNESS = 0.95; SPECULAR = 0.2; }"""
	sn.shader = sh; sn.set_shader_parameter("a", load("res://tex/n_snow.webp")); sn.set_shader_parameter("r", load("res://tex/i_rok.webp")); sn.set_shader_parameter("tint", Vector3(0.60, 0.63, 0.70))
	var pz = a.z; var px = a.x
	var hf = func(x, z): # гора над въездом
		var d = pz - z; var e = smoothstep(0, 1, clampf(1 - absf(x - px - d * 0.12) / (170.0 + d * 0.3), 0, 1)) * smoothstep(-22.0, 150.0, d) * (1 - smoothstep(330.0, 480.0, d)); var h = 92.0 * e * (0.75 + 0.5 * ns.get_noise_2d(x, z)); var c = absf(x - px)
		if d > -20 and d < 40 and c < 60: h = maxf(h, 10.6 * smoothstep(-20.0, -1.0, d) * (1 - smoothstep(20.0, 60.0, c)))
		if d > 0 and d < 300 and c < 40: h = maxf(h, 10.6)
		if c < 16.0 and d < 1.0: h = -0.6
		return h - 0.4
	hole = func(x, z): return absf(x - px) < 7.6 and absf(z - pz) < 6.0
	grid("h0", px - 260, pz - 500, 104, 105, 5.0, hf, sn, 0.0)
	var gn = sn.duplicate(); gn.set_shader_parameter("a", load("res://tex/nu_11.webp")); gn.set_shader_parameter("s", 0.07); gn.set_shader_parameter("tint", Vector3(0.60, 0.64, 0.54)); var ex = Q[int(J.t1)]; var x0 = float(J.x0); var z0 = float(J.z0)
	var inside = func(x, z): return minf(minf(x - x0 - 4, x0 + float(J.nx) - 30 - x), minf(z - z0 - 40, z0 + float(J.nz) - 30 - z))
	var hf2 = func(x, z, low := false):
		var d = inside.call(x, z); var b = gr(clampf(x, x0 + 5, x0 + float(J.nx) - 40), clampf(z, z0 + 45, z0 + float(J.nz) - 40)); var o = -d
		if d > 45: return b - 9.0
		var h = b - 0.9 + (smoothstep(-10.0, 420.0, o) * 120.0 + smoothstep(300.0, 900.0, o) * 90.0) * (0.70 + 0.7 * ns.get_noise_2d(x * 0.6, z * 0.6)) + (0.0 if o > 0 else -1.2 * d / 45.0)
		var dx = ex.x - x; var c = absf(z - ex.z) # выезд из тоннеля
		if c < 90 and x < x0 + 30: # врезка дороги
			if dx > 0: h = maxf(h, ex.y + 10.8 * (1 - smoothstep(30.0, 90.0, c)))
			else:
				var yy = road_y(x, z); var y = yy[0]; c = yy[1]; h = lerpf(y - 0.5, maxf(h, y - 0.5 + 10.6 * smoothstep(15.0, 38.0, c) * smoothstep(70.0, 0.0, -dx)), smoothstep(14.0, 36.0, c))
		if low and x > ex.x - 50 and x < ex.x + 160 and absf(z - ex.z) < 90: h -= 14.0
		return h
	grid("h1", x0 - 900, z0 - 800, 200, 135, 20.0, func(x, z): return hf2.call(x, z, true), gn, 1.0)
	hole = func(x, z): return absf(z - ex.z) < 7.6 and absf(x - ex.x) < 4.5
	grid("h2", ex.x - 68, ex.z - 112, 62, 56, 4.0, hf2, gn, 0.25); var i1 = int(J.t1); var nq = Q.size() - 1
	for sg in [-1.0, 1.0]: strip(Q, W, i1 + 1, nq - 13, [[sg * 5.9, 0.02], [sg * 7.2, -0.12], [sg * 11.0, -2.4], [sg * 19.0, -8.0]] if sg > 0 else [[sg * 19.0, -8.0], [sg * 11.0, -2.4], [sg * 7.2, -0.12], [sg * 5.9, 0.02]], gn, "k", 6.0)
	pines(hf2, inside)
func road_y(x, z) -> Array:
	var b = 1e9; var y = 0.0
	for q in J.q:
		var d = Vector2(q.x - x, q.z - z).length_squared()
		if d < b: b = d; y = q.y
	return [y, sqrt(b)]
var LH := {}
func ld_(p) -> float: # до осевой линии круга
	if LH.is_empty():
		for q in J.line:
			for a in range(-1, 2):
				for b in range(-1, 2):
					var k = Vector2i(floori(q[0] / 10) + a, floori(q[2] / 10) + b)
					if not LH.has(k): LH[k] = []
					LH[k].append(Vector2(q[0], q[2]))
	var m = 1e9
	for q in LH.get(Vector2i(floori(p.x / 10), floori(p.z / 10)), []): m = minf(m, q.distance_to(Vector2(p.x, p.z)))
	return m
var CR := []
func cd_(x, z) -> float:
	var b = 1e9
	for q in CR: b = minf(b, Vector2(x, z).distance_squared_to(q))
	return sqrt(b)
var hole := func(_x, _z): return false
func grid(nm, x0, z0, nx, nz, st, f, m, fo):
	var H := PackedFloat32Array(); H.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1: H[j * (nx + 1) + i] = f.call(x0 + i * st, z0 + j * st)
	var c = 35
	for bb in range(0, ceili(float(nz) / c) * ceili(float(nx) / c)):
		var bj = (bb / ceili(float(nx) / c)) * c; var bi = (bb % ceili(float(nx) / c)) * c
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var o := Vector3(x0 + bi * st, 0, z0 + bj * st); var mx = mini(c, nx - bi); var mz = mini(c, nz - bj)
		for jj in (mz + 1) * (mx + 1):
			var j = jj / (mx + 1); var i = jj % (mx + 1)
			var a = (bj + j) * (nx + 1) + bi + i; var gx = H[a + (1 if bi + i < nx else 0)] - H[a - (1 if bi + i > 0 else 0)]; var gz = H[a + (nx + 1 if bj + j < nz else 0)] - H[a - (nx + 1 if bj + j > 0 else 0)]; var k = 1.0 - 0.35 * fo * clampf(ns.get_noise_2d(o.x + i * st + 500, o.z + j * st) * 1.6 + 0.4, 0, 1)
			s.set_normal(Vector3(-gx, 2 * st, -gz).normalized()); s.set_color(Color(k, k, k)); s.set_uv(Vector2.ZERO); s.add_vertex(Vector3(i * st, H[a], j * st))
		for j in mz:
			for i in mx:
				if hole.call(o.x + (i + 0.5) * st, o.z + (j + 0.5) * st): continue
				var a = j * (mx + 1) + i
				for v in [a, a + 1, a + mx + 1, a + 1, a + mx + 2, a + mx + 1]: s.add_index(v)
		add("%s_%d_%d" % [nm, bi, bj], s.commit(), o, m)
func pines(f, inside): # лес на холмах: полосы ёлок крест-накрест
	seed(3); var q := QuadMesh.new(); q.size = Vector2(1, 1); var T := []
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in 2:
		for v in [[-0.5, 1.0, 0.0, 0.0], [0.5, 1.0, 1.0, 0.0], [-0.5, 0.0, 0.0, 0.49], [0.5, 0.0, 1.0, 0.49]]: s.set_normal(Vector3(0, 0.8, 0.6)); s.set_uv(Vector2(v[2], v[3])); s.add_vertex(Vector3(v[0], v[1], 0) if a == 0 else Vector3(0, v[1], v[0]))
	for a in 2:
		for v in [0, 1, 2, 1, 3, 2]: s.add_index(a * 4 + v)
	var me = s.commit(); me.surface_set_material(0, mat("Image_16", "S", "")); var x0 = float(J.x0); var z0 = float(J.z0); var n := 0
	while T.size() < 900 and n < 30000:
		n += 1; var x = randf_range(x0 - 700, x0 + J.nx + 700); var z = randf_range(z0 - 650, z0 + J.nz + 650); var d = -inside.call(x, z)
		if d < 40 or ns.get_noise_2d(x + 500, z) < -0.12 or Vector2(x - J.q[int(J.t1)].x, z - J.q[int(J.t1)].z).length() < 70: continue
		var w = randf_range(46, 72); T.append(Transform3D(Basis(Vector3.UP, randf() * PI).scaled(Vector3(w, randf_range(17, 25), w)), Vector3(x, f.call(x, z) - 2.0, z)))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = T.size()
	for i in T.size(): mm.set_instance_transform(i, T[i])
	var o := MultiMeshInstance3D.new(); o.name = "pines"; o.multimesh = mm; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; R.add_child(o); o.owner = R; print("ёлок ", T.size())
