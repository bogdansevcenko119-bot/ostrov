extends SceneTree
# снаряжение Буковеля: лыжи, сноуборд, снегоход, тарзанка
var L := []; var s: SurfaceTool; var cur = null
func m(c, r := 0.5, me := 0.0, em := 0.0) -> StandardMaterial3D:
	var q := StandardMaterial3D.new(); q.albedo_color = Color(c); q.roughness = r; q.metallic = me; q.cull_mode = BaseMaterial3D.CULL_DISABLED
	if em > 0: q.emission_enabled = true; q.emission = Color(c); q.emission_energy_multiplier = em
	return q
func begin(): L = []
func on(mt): end(); cur = mt; s = SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
func end():
	if cur != null: L.append([s, cur]); cur = null
func save(n):
	end(); var M := ArrayMesh.new()
	for q in L: q[0].index(); q[0].generate_tangents(); q[0].commit(M); M.surface_set_material(M.get_surface_count() - 1, q[1])
	var t := 0
	for i in M.get_surface_count(): t += M.surface_get_array_index_len(i) / 3
	print(n, " ", M.get_aabb(), " треуг ", t, " ", ResourceSaver.save(M, "res://scn/p_%s.res" % n)); L = []
func tri(a, b, c, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, na = null, nb = null, nc = null):
	var n = -(b - a).cross(c - a).normalized()
	if n.length() < 0.5: return
	for q in [[a, ua, na], [b, ub, nb], [c, uc, nc]]: s.set_normal(n if q[2] == null else q[2]); s.set_uv(q[1]); s.add_vertex(q[0])
func loft(R: Array, cap := true, k := 1.0, smooth := true): # сечения одинаковой длины, нормали гладкие
	var n = R[0].size(); var N := []
	for i in R.size():
		var row := []
		for j in n:
			var a = R[mini(i + 1, R.size() - 1)][j] - R[maxi(i - 1, 0)][j]; var b = R[i][(j + 1) % n] - R[i][(j - 1 + n) % n]; var q = b.cross(a); row.append(q.normalized() if q.length() > 1e-7 else Vector3.UP)
		N.append(row)
	var c := Vector3.ZERO
	for q in R[R.size() / 2]: c += q / n
	var sg = 1.0 if N[R.size() / 2][0].dot(R[R.size() / 2][0] - c) > 0 else -1.0; var u := 0.0
	for i in R.size() - 1:
		var du = R[i][0].distance_to(R[i + 1][0]) * k
		for j in n:
			var e = (j + 1) % n; var a = R[i][j]; var b = R[i][e]; var d = R[i + 1][j]; var f = R[i + 1][e]; var v0 = float(j) / n; var v1 = float(j + 1) / n
			if smooth: tri(a, b, d, Vector2(u, v0), Vector2(u, v1), Vector2(u + du, v0), N[i][j] * sg, N[i][e] * sg, N[i + 1][j] * sg); tri(b, f, d, Vector2(u, v1), Vector2(u + du, v1), Vector2(u + du, v0), N[i][e] * sg, N[i + 1][e] * sg, N[i + 1][j] * sg)
			else: tri(a, b, d); tri(b, f, d)
		u += du
	if cap:
		for i in [0, R.size() - 1]:
			var o := Vector3.ZERO
			for q in R[i]: o += q / n
			for j in n: tri(o, R[i][j], R[i][(j + 1) % n])
func tube(P: Array, r, n := 10, cap := true): # труба по точкам
	var R := []; var pv := Vector3.ZERO
	for i in P.size():
		var d = (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized(); var x = d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized() if pv == Vector3.ZERO else (pv - d * pv.dot(d)).normalized(); pv = x; var y = d.cross(x); var row := []; var rr = r[i] if r is Array else r
		for j in n: var t = TAU * j / n; row.append(P[i] + (x * cos(t) + y * sin(t)) * rr)
		R.append(row)
	loft(R, cap)
func curve(P: Array, k := 6) -> Array: # гладкая линия через точки
	var o := []
	for i in P.size() - 1:
		for j in k: o.append(P[i].cubic_interpolate(P[i + 1], P[maxi(i - 1, 0)], P[mini(i + 2, P.size() - 1)], float(j) / k))
	o.append(P[-1]); return o
func bx(c: Vector3, z: Vector3, b := Basis(), bev := 0.0): # брусок с фаской
	var h = z / 2; var e = minf(bev, minf(h.x, minf(h.y, h.z)) * 0.9); var R := []
	for q in [[-h.z, e], [-h.z + e, 0.0], [h.z - e, 0.0], [h.z, e]]:
		var x = h.x - q[1]; var y = h.y - q[1]; var row := []
		for p in [[x, y - e], [x - e, y], [-x + e, y], [-x, y - e], [-x, -y + e], [-x + e, -y], [x - e, -y], [x, -y + e]]: row.append(c + b * Vector3(p[0], p[1], q[0]))
		R.append(row)
	loft(R, true, 1.0, false)
func spring(a: Vector3, b: Vector3, r, w, t := 7):
	var P := []; var d = (b - a); var z = d.normalized(); var x = z.cross(Vector3.RIGHT).normalized(); var y = z.cross(x)
	for i in t * 12 + 1: var u = float(i) / (t * 12); var q = TAU * t * u; P.append(a + d * u + (x * cos(q) + y * sin(q)) * r)
	tube(P, w, 6)
# ---------- лыжа и доска: пластина с вырезом, загнутыми концами
func plate(x0, len_, wt, ww, wb, yt, yb, th, top: bool, edge: bool, side := 0.0): # top=верх, иначе скользяк и канты
	var N := 56; var R := []
	for i in N + 1:
		var u = float(i) / N; var z = len_ * (u - 0.5); var k = u * 2 - 1; var w = lerpf(ww, wt if k > 0 else wb, pow(absf(k), 1.8)); var e = (1 - u) * len_ if k > 0 else u * len_; var rn = w * 0.5 * (0.95 if k > 0 else 0.7)
		if e < rn: w *= sqrt(maxf(0.0, 1.0 - pow(1.0 - e / rn, 2.0)))
		var y = (yt * pow(clampf((k - 0.74) / 0.26, 0, 1), 1.9) if k > 0 else yb * pow(clampf((-k - (0.86 if yb < 0.1 else 0.74)) / (0.14 if yb < 0.1 else 0.26), 0, 1), 1.9)) + 0.006 * (1 - k * k); R.append([x0, y, z, maxf(w / 2, 0.0015), th * (0.55 + 0.45 * (1 - k * k))])
	var F := []
	for q in R:
		var a = Vector3(q[0] - q[3], q[1], q[2]); var b = Vector3(q[0] + q[3], q[1], q[2]); var h = q[4]; var bev = minf(0.006, q[3] * 0.4)
		if top: F.append([a + Vector3(0, h * 0.75, 0), a + Vector3(bev, h, 0), Vector3(q[0], q[1] + h * 1.04, q[2]), b + Vector3(-bev, h, 0), b + Vector3(0, h * 0.75, 0)])
		else: F.append([b + Vector3(0, h * 0.75, 0), b, a, a + Vector3(0, h * 0.75, 0)])
	for i in N:
		for j in F[0].size() - 1:
			var a = F[i][j]; var b = F[i][j + 1]; var c = F[i + 1][j]; var d = F[i + 1][j + 1]; var uv = func(p): return Vector2((p.x - x0) / maxf(wt, 0.01) + 0.5, p.z / len_ + 0.5)
			tri(a, c, b, uv.call(a), uv.call(c), uv.call(b)); tri(b, c, d, uv.call(b), uv.call(c), uv.call(d))
func topmat(c1, c2, c3, lines) -> ShaderMaterial: # карбон под лаком, цветные вставки у носа и пятки
	var q := ShaderMaterial.new(); var h := Shader.new(); h.code = """shader_type spatial; render_mode cull_disabled;
uniform sampler2D t : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D nz : repeat_enable, filter_linear_mipmap; uniform vec3 a : source_color; uniform vec3 b : source_color; uniform vec3 c : source_color; uniform float ln = 1.0;
void fragment() { vec2 u = UV; vec3 k = texture(t, vec2(u.x * ln, u.y * 14.0 * ln)).rgb * 0.75; float d = abs(u.y - 0.5) * 2.0; float s = u.y + (u.x - 0.5) * 0.10;
	float m1 = smoothstep(0.60, 0.604, s) * (1.0 - smoothstep(0.96, 1.2, s)); float m2 = 1.0 - smoothstep(0.236, 0.24, s); vec3 o = mix(k, a, m1); o = mix(o, b, m2);
	float l = step(0.585, s) * step(s, 0.592) + step(0.245, s) * step(s, 0.252); o = mix(o, c, clamp(l, 0.0, 1.0)); float ed = smoothstep(0.42, 0.46, abs(u.x - 0.5)) * step(d, 0.9); o = mix(o, c * 0.9, ed * 0.0);
	float w = texture(nz, u * vec2(1.0, 7.0)).r; o *= 0.90 + 0.2 * w; float sc = smoothstep(0.78, 0.86, texture(nz, u * vec2(3.0, 0.6) + 0.3).r); ALBEDO = mix(o, vec3(0.5), sc * 0.18); ROUGHNESS = 0.24 + 0.25 * w + sc * 0.2; SPECULAR = 0.55; CLEARCOAT = 0.6; CLEARCOAT_ROUGHNESS = 0.12; }"""
	q.shader = h; q.set_shader_parameter("t", load("res://tex/p_carb.png")); q.set_shader_parameter("nz", load("res://tex/noise.png")); q.set_shader_parameter("a", Color(c1)); q.set_shader_parameter("b", Color(c2)); q.set_shader_parameter("c", Color(c3)); q.set_shader_parameter("ln", lines); return q
func _init():
	var blk = m("#111214", 0.55); var rub = m("#0b0c0d", 0.9); var ste = m("#b8bec5", 0.28, 0.95); var alu = m("#8d949c", 0.4, 0.8); var red = m("#c8121c", 0.35, 0.1)
	# лыжи
	begin()
	on(topmat("#d8141f", "#e7e9ec", "#f4f5f6", 1.6))
	for x in [-0.13, 0.13]: plate(x, 1.72, 0.122, 0.072, 0.108, 0.15, 0.045, 0.016, true, false)
	on(m("#23262b", 0.35, 0.2))
	for x in [-0.13, 0.13]: plate(x, 1.72, 0.1226, 0.0726, 0.1086, 0.15, 0.045, 0.016, false, false)
	on(ste)
	for x in [-0.13, 0.13]:
		for sg in [-1.0, 1.0]: # стальные канты
			var P := []
			for i in 41: var u = 0.05 + 0.86 * i / 40.0; var k = u * 2 - 1; var w = lerpf(0.072, 0.122 if k > 0 else 0.108, pow(absf(k), 1.8)); P.append(Vector3(x + sg * w / 2, 0.15 * pow(clampf((k - 0.74) / 0.26, 0, 1), 1.9) + 0.006 * (1 - k * k) + 0.002, 1.72 * (u - 0.5)))
			tube(P, 0.0022, 4, false)
		tube([Vector3(x - 0.034, 0.062, -0.215), Vector3(x + 0.034, 0.062, -0.215)], 0.006, 8); tube([Vector3(x - 0.03, 0.055, 0.205), Vector3(x + 0.03, 0.055, 0.205)], 0.006, 8)
	on(blk)
	for x in [-0.13, 0.13]:
		bx(Vector3(x, 0.027, -0.01), Vector3(0.056, 0.012, 0.52), Basis(), 0.004); bx(Vector3(x, 0.044, 0.215), Vector3(0.066, 0.030, 0.10), Basis(), 0.008); bx(Vector3(x, 0.046, -0.225), Vector3(0.064, 0.034, 0.11), Basis(), 0.008)
		for sg in [-1.0, 1.0]: tube(curve([Vector3(x + sg * 0.040, 0.045, -0.17), Vector3(x + sg * 0.055, 0.052, -0.21), Vector3(x + sg * 0.056, 0.060, -0.30)], 4), 0.0035, 6)
	on(red)
	for x in [-0.13, 0.13]:
		loft([[Vector3(x - 0.026, 0.058, 0.17), Vector3(x + 0.026, 0.058, 0.17), Vector3(x + 0.022, 0.066, 0.17), Vector3(x - 0.022, 0.066, 0.17)], [Vector3(x - 0.030, 0.056, 0.215), Vector3(x + 0.030, 0.056, 0.215), Vector3(x + 0.022, 0.084, 0.21), Vector3(x - 0.022, 0.084, 0.21)], [Vector3(x - 0.018, 0.050, 0.27), Vector3(x + 0.018, 0.050, 0.27), Vector3(x + 0.012, 0.060, 0.265), Vector3(x - 0.012, 0.060, 0.265)]])
		loft([[Vector3(x - 0.022, 0.060, -0.165), Vector3(x + 0.022, 0.060, -0.165), Vector3(x + 0.020, 0.075, -0.165), Vector3(x - 0.020, 0.075, -0.165)], [Vector3(x - 0.028, 0.058, -0.22), Vector3(x + 0.028, 0.058, -0.22), Vector3(x + 0.022, 0.108, -0.215), Vector3(x - 0.022, 0.108, -0.215)], [Vector3(x - 0.016, 0.055, -0.30), Vector3(x + 0.016, 0.055, -0.30), Vector3(x + 0.012, 0.070, -0.295), Vector3(x - 0.012, 0.070, -0.295)]])
	save("Skis")
	# сноуборд
	begin(); on(topmat("#0f6f8f", "#f0a01c", "#f1f3f4", 2.6)); plate(0.0, 1.56, 0.295, 0.250, 0.290, 0.20, 0.20, 0.014, true, false); on(m("#e4e7ea", 0.35)); plate(0.0, 1.56, 0.296, 0.251, 0.291, 0.20, 0.20, 0.014, false, false); on(ste)
	for sg in [-1.0, 1.0]:
		var P := []
		for i in 41: var u = 0.09 + 0.82 * i / 40.0; var k = u * 2 - 1; var w = lerpf(0.250, 0.2925, pow(absf(k), 1.8)); P.append(Vector3(sg * w / 2, 0.20 * pow(clampf((absf(k) - 0.74) / 0.26, 0, 1), 1.9) + 0.008 * (1 - k * k), 1.56 * (u - 0.5)))
		tube(P, 0.0026, 4, false)
	for z in [-0.27, 0.27]:
		var B = Basis(Vector3.UP, 0.26 * signf(z)); end(); on(blk); bx(Vector3(0, 0.031, z), Vector3(0.27, 0.018, 0.115), B, 0.006); tube(curve([Vector3(0, 0.05, z) + B * Vector3(0.05, 0, 0.056), Vector3(0, 0.06, z) + B * Vector3(-0.08, 0, 0.056), Vector3(0, 0.075, z) + B * Vector3(-0.135, 0, 0.0), Vector3(0, 0.06, z) + B * Vector3(-0.08, 0, -0.056), Vector3(0, 0.05, z) + B * Vector3(0.05, 0, -0.056)], 6), 0.010, 8)
		var R := [] # хайбэк
		for i in 9:
			var h = i / 8.0; var row := []; var wd = lerpf(0.050, 0.040, h) * (1.0 if i < 8 else 0.6)
			for j in 7: var t = lerpf(-1, 1, j / 6.0); row.append(Vector3(0, 0.055 + 0.215 * h, z) + B * Vector3(-0.140 - 0.03 * h + 0.030 * t * t, 0, t * wd))
			for j in 7: var t = lerpf(1, -1, j / 6.0); row.append(Vector3(0, 0.055 + 0.215 * h, z) + B * Vector3(-0.150 - 0.03 * h + 0.030 * t * t, 0, t * wd))
			R.append(row)
		loft(R); on(red)
		for q in [[0.075, 0.115, 0.034], [-0.045, 0.165, 0.045]]: # стрепы
			var S := []
			for i in 13: var t = PI * i / 12; var c = Vector3(0, 0.045 + q[1] * 0.62 * sin(t), z) + B * Vector3(q[0] + 0.012 * sin(t), 0, 0.060 * cos(t)); var nn = B * Vector3(0, 0, cos(t)) + Vector3(0, sin(t), 0); var ax = B * Vector3(q[2] / 2, 0, 0); S.append([c - ax, c + ax, c + ax + nn * 0.007, c - ax + nn * 0.007])
			loft(S)
	save("Board")
	sled_(); swing_(); quit()
# ---------- снегоход
func sec(z, w, y0, y1, e := 3.0, sh := 0.0, n := 28) -> Array: # сечение: сверхэллипс, верх уже низа
	var o := []; var cy = (y0 + y1) / 2; var h = (y1 - y0) / 2
	for i in n: var t = TAU * i / n; var c = cos(t); var q = sin(t); var y = signf(q) * pow(absf(q), 2.0 / e); var x = signf(c) * pow(absf(c), 2.0 / e); o.append(Vector3(x * w * (1.0 - sh * (y * 0.5 + 0.5)), cy + y * h, z))
	return o
func sled_():
	var pa = m("#d9dde1", 0.22, 0.15); pa.clearcoat_enabled = true; pa.clearcoat = 0.7; pa.clearcoat_roughness = 0.1; var pr = m("#c4101b", 0.24, 0.2); pr.clearcoat_enabled = true; pr.clearcoat = 0.7; var blk = m("#131417", 0.62); var rub = m("#0c0d0e", 0.92); var alu = m("#a5abb2", 0.38, 0.85); var ste = m("#c4c9cf", 0.25, 0.95); var sea = m("#17181b", 0.8); sea.normal_enabled = true; sea.normal_texture = load("res://tex/p_nm.png"); sea.uv1_scale = Vector3(9, 14, 1); var crb = m("#ffffff", 0.3, 0.1); crb.albedo_texture = load("res://tex/p_carb.png"); crb.uv1_scale = Vector3(4, 5, 1)
	begin(); on(rub) # гусеница: лента с грунтозацепами
	var T := []; var path = curve([Vector3(0, 0.045, -0.95), Vector3(0, 0.03, -0.55), Vector3(0, 0.035, -0.10), Vector3(0, 0.115, 0.22), Vector3(0, 0.25, 0.36), Vector3(0, 0.36, 0.27), Vector3(0, 0.375, -0.10), Vector3(0, 0.375, -0.75), Vector3(0, 0.37, -1.20), Vector3(0, 0.30, -1.40), Vector3(0, 0.17, -1.40), Vector3(0, 0.085, -1.24), Vector3(0, 0.045, -0.95)], 7)
	for i in path.size(): var p = path[i]; var d = (path[(i + 1) % (path.size() - 1)] - path[(i - 1 + path.size() - 1) % (path.size() - 1)]).normalized(); var n = Vector3(0, -d.z, d.y) * -1.0; T.append([p + Vector3(-0.20, 0, 0), p + Vector3(0.20, 0, 0), p + Vector3(0.20, 0, 0) + n * 0.016, p + Vector3(-0.20, 0, 0) + n * 0.016])
	loft(T, false); var ac := 0.0
	for i in path.size() - 1:
		var a = path[i]; var b = path[i + 1]; ac += a.distance_to(b)
		if ac < 0.066: continue
		ac = 0.0; var d = (b - a).normalized(); var n = Vector3(0, -d.z, d.y); var c := Vector3(0, 0.21, -0.55)
		if n.dot(a - c) < 0: n = -n
		var B := Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n))
		for x in [-0.135, 0.0, 0.135]: bx(a + n * 0.022 + Vector3(x, 0, 0), Vector3(0.115, 0.036, 0.014), B, 0.004)
	on(blk) # полозья подвески, катки
	for x in [-0.09, 0.09]:
		tube(curve([Vector3(x, 0.10, -1.22), Vector3(x, 0.072, -0.9), Vector3(x, 0.066, -0.3), Vector3(x, 0.12, 0.06), Vector3(x, 0.21, 0.20)], 5), 0.016, 8)
	for q in [[-1.26, 0.20, 0.105], [-0.72, 0.12, 0.055], [-0.30, 0.12, 0.055], [0.20, 0.24, 0.095]]:
		for x in [-0.125, 0.0, 0.125]: tube([Vector3(x - 0.014, q[1], q[0]), Vector3(x + 0.014, q[1], q[0])], q[2], 20)
	on(alu) # туннель и подножки
	loft([[Vector3(-0.235, 0.30, -1.34), Vector3(-0.235, 0.47, -1.34), Vector3(-0.17, 0.50, -1.34), Vector3(0.17, 0.50, -1.34), Vector3(0.235, 0.47, -1.34), Vector3(0.235, 0.30, -1.34), Vector3(0.228, 0.30, -1.34), Vector3(0.225, 0.462, -1.34), Vector3(-0.225, 0.462, -1.34), Vector3(-0.228, 0.30, -1.34)], [Vector3(-0.235, 0.24, 0.10), Vector3(-0.235, 0.47, 0.10), Vector3(-0.17, 0.50, 0.10), Vector3(0.17, 0.50, 0.10), Vector3(0.235, 0.47, 0.10), Vector3(0.235, 0.24, 0.10), Vector3(0.228, 0.24, 0.10), Vector3(0.225, 0.462, 0.10), Vector3(-0.225, 0.462, 0.10), Vector3(-0.228, 0.24, 0.10)]], false, 1.0, false)
	for sg in [-1.0, 1.0]:
		for k in 15: bx(Vector3(sg * 0.325, 0.268, -1.05 + 0.085 * k), Vector3(0.17, 0.010, 0.030), Basis(), 0.003)
		tube([Vector3(sg * 0.415, 0.268, -1.12), Vector3(sg * 0.415, 0.268, 0.22), Vector3(sg * 0.38, 0.34, 0.42)], 0.013, 8); tube([Vector3(sg * 0.245, 0.268, -1.10), Vector3(sg * 0.245, 0.268, 0.22)], 0.010, 8)
	on(ste) # задний бампер
	tube(curve([Vector3(-0.20, 0.47, -1.15), Vector3(-0.215, 0.49, -1.44), Vector3(-0.15, 0.50, -1.53), Vector3(0.15, 0.50, -1.53), Vector3(0.215, 0.49, -1.44), Vector3(0.20, 0.47, -1.15)], 6), 0.013, 10)
	for sg in [-1.0, 1.0]: # рычаги и стойки
		for q in [[0.30, 0.78], [0.42, 1.06]]: tube([Vector3(sg * 0.16, 0.30, q[0] + 0.30), Vector3(sg * 0.455, 0.205, 0.96)], 0.012, 8)
		tube([Vector3(sg * 0.17, 0.42, 0.72), Vector3(sg * 0.455, 0.30, 0.96)], 0.012, 8); tube([Vector3(sg * 0.46, 0.36, 0.94), Vector3(sg * 0.46, 0.10, 0.98)], 0.022, 12); tube([Vector3(sg * 0.22, 0.60, 0.82), Vector3(sg * 0.43, 0.24, 0.94)], 0.011, 10)
	on(pr)
	for sg in [-1.0, 1.0]: spring(Vector3(sg * 0.24, 0.565, 0.83), Vector3(sg * 0.40, 0.29, 0.925), 0.030, 0.0055)
	on(blk) # днище капота
	loft([sec(-0.02, 0.235, 0.26, 0.60, 4), sec(0.25, 0.27, 0.24, 0.62, 4), sec(0.70, 0.25, 0.27, 0.58, 4), sec(1.02, 0.16, 0.34, 0.52, 3.4), sec(1.16, 0.07, 0.40, 0.48, 3)])
	on(pa) # капот
	loft([sec(-0.06, 0.150, 0.52, 0.80, 2.6, 0.35), sec(0.06, 0.205, 0.50, 0.90, 2.8, 0.34), sec(0.22, 0.265, 0.48, 0.955, 3.0, 0.36), sec(0.42, 0.292, 0.47, 0.935, 3.0, 0.40), sec(0.62, 0.285, 0.47, 0.875, 3.0, 0.42), sec(0.82, 0.250, 0.48, 0.790, 2.9, 0.42), sec(1.00, 0.190, 0.485, 0.700, 2.7, 0.40), sec(1.13, 0.110, 0.49, 0.615, 2.4, 0.34), sec(1.19, 0.035, 0.50, 0.555, 2.0, 0.2)])
	on(pr) # боковые панели с воздуховодом
	for sg in [-1.0, 1.0]:
		var R := []
		for q in [[0.00, 0.225, 0.40, 0.60], [0.14, 0.292, 0.37, 0.70], [0.36, 0.340, 0.34, 0.76], [0.60, 0.338, 0.34, 0.72], [0.82, 0.292, 0.37, 0.64], [0.98, 0.225, 0.42, 0.57]]: R.append([Vector3(sg * (q[1] - 0.10), q[2], q[0]), Vector3(sg * (q[1] - 0.012), q[2] + 0.02, q[0]), Vector3(sg * q[1], (q[2] + q[3]) / 2, q[0]), Vector3(sg * (q[1] - 0.03), q[3] - 0.02, q[0]), Vector3(sg * (q[1] - 0.12), q[3], q[0])])
		loft(R, true)
	bx(Vector3(0, 0.956, 0.30), Vector3(0.045, 0.012, 0.34), Basis(Vector3.RIGHT, 0.09), 0.005)
	on(blk)
	for sg in [-1.0, 1.0]:
		for k in 4: bx(Vector3(sg * 0.336, 0.60 - k * 0.045, 0.42 - k * 0.02), Vector3(0.012, 0.018, 0.22 - k * 0.02), Basis(Vector3.UP, sg * 0.04), 0.004) # жабры
	loft([sec(0.985, 0.150, 0.40, 0.47, 3), sec(1.18, 0.10, 0.42, 0.47, 3), sec(1.25, 0.05, 0.435, 0.462, 2.5)]) # клык
	tube(curve([Vector3(-0.22, 0.42, 0.98), Vector3(-0.15, 0.44, 1.22), Vector3(0, 0.45, 1.29), Vector3(0.15, 0.44, 1.22), Vector3(0.22, 0.42, 0.98)], 6), 0.013, 10)
	on(sea) # сиденье
	loft([sec(-1.22, 0.095, 0.50, 0.60, 3.0, 0.2), sec(-1.14, 0.150, 0.50, 0.69, 3.2, 0.2), sec(-0.95, 0.165, 0.50, 0.725, 3.4, 0.22), sec(-0.70, 0.160, 0.50, 0.705, 3.4, 0.24), sec(-0.42, 0.142, 0.50, 0.700, 3.2, 0.26), sec(-0.20, 0.125, 0.50, 0.745, 3.0, 0.28), sec(-0.03, 0.115, 0.52, 0.80, 2.8, 0.3)], true, 1.0)
	on(pr)
	for sg in [-1.0, 1.0]: tube(curve([Vector3(sg * 0.150, 0.63, -1.12), Vector3(sg * 0.163, 0.645, -0.90), Vector3(sg * 0.158, 0.63, -0.60), Vector3(sg * 0.138, 0.645, -0.30), Vector3(sg * 0.118, 0.70, -0.08)], 5), 0.0045, 6)
	on(blk) # руль, приборка, брызговик
	tube([Vector3(0, 0.80, 0.24), Vector3(0, 1.045, 0.10)], 0.022, 12); tube(curve([Vector3(-0.40, 1.055, 0.055), Vector3(-0.24, 1.065, 0.095), Vector3(-0.10, 1.050, 0.115), Vector3(0.10, 1.050, 0.115), Vector3(0.24, 1.065, 0.095), Vector3(0.40, 1.055, 0.055)], 5), 0.0115, 10); bx(Vector3(0, 0.985, 0.235), Vector3(0.20, 0.115, 0.05), Basis(Vector3.RIGHT, 0.55), 0.015); bx(Vector3(0, 1.052, 0.112), Vector3(0.10, 0.05, 0.05), Basis(), 0.012)
	loft([[Vector3(-0.20, 0.49, -1.36), Vector3(0.20, 0.49, -1.36), Vector3(0.20, 0.482, -1.36), Vector3(-0.20, 0.482, -1.36)], [Vector3(-0.21, 0.36, -1.52), Vector3(0.21, 0.36, -1.52), Vector3(0.21, 0.355, -1.51), Vector3(-0.21, 0.355, -1.51)], [Vector3(-0.205, 0.14, -1.60), Vector3(0.205, 0.14, -1.60), Vector3(0.205, 0.135, -1.59), Vector3(-0.205, 0.135, -1.59)]])
	on(rub)
	for sg in [-1.0, 1.0]: tube([Vector3(sg * 0.285, 1.062, 0.086), Vector3(sg * 0.41, 1.054, 0.053)], 0.0175, 12); tube(curve([Vector3(sg * 0.255, 1.050, 0.125), Vector3(sg * 0.30, 1.035, 0.150), Vector3(sg * 0.375, 1.03, 0.125)], 4), 0.006, 6)
	on(crb)
	for sg in [-1.0, 1.0]: # защита рук
		var R := []
		for i in 7: var t = i / 6.0; var x = sg * lerpf(0.235, 0.455, t); var z = 0.165 + 0.035 * sin(PI * t) - 0.07 * t * t; R.append([Vector3(x, 1.10 - 0.015 * t, z), Vector3(x, 0.995 + 0.015 * t, z + 0.012), Vector3(x, 0.995 + 0.015 * t, z + 0.005), Vector3(x, 1.10 - 0.015 * t, z - 0.007)])
		loft(R)
	var gl := StandardMaterial3D.new(); gl.albedo_color = Color(0.05, 0.06, 0.07, 0.55); gl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gl.roughness = 0.05; gl.cull_mode = BaseMaterial3D.CULL_DISABLED; gl.metallic_specular = 0.8; on(gl)
	var W := []
	for i in 9: # ветровое стекло
		var t = i / 8.0; var row := []; var wd = lerpf(0.255, 0.165, t * t); var y = lerpf(0.86, 1.235, t); var z = lerpf(0.52, 0.225, pow(t, 0.8))
		for j in 13: var a = lerpf(-1.15, 1.15, j / 12.0); row.append(Vector3(wd * sin(a), y - 0.03 * (1 - cos(a)), z - 0.20 * (1 - cos(a))))
		W.append(row)
	for i in 8:
		for j in 12: tri(W[i][j], W[i + 1][j], W[i][j + 1]); tri(W[i][j + 1], W[i + 1][j], W[i + 1][j + 1])
	on(m("#eaf3ff", 0.1, 0.0, 2.2)) # фары
	for sg in [-1.0, 1.0]: loft([[Vector3(sg * 0.045, 0.652, 1.105), Vector3(sg * 0.165, 0.690, 1.000), Vector3(sg * 0.168, 0.668, 1.012), Vector3(sg * 0.045, 0.630, 1.122)], [Vector3(sg * 0.045, 0.655, 1.118), Vector3(sg * 0.168, 0.694, 1.010), Vector3(sg * 0.171, 0.668, 1.024), Vector3(sg * 0.045, 0.628, 1.134)]])
	on(m("#ff1a22", 0.2, 0.0, 1.6)); bx(Vector3(0, 0.585, -1.232), Vector3(0.15, 0.035, 0.02), Basis(), 0.006)
	on(m("#2fd3ff", 0.2, 0.0, 0.9)); bx(Vector3(0, 0.995, 0.208), Vector3(0.155, 0.075, 0.004), Basis(Vector3.RIGHT, 0.55))
	save("Sled")
	begin(); on(blk) # передняя лыжа отдельно, поворачивается рулём
	var K := []
	for i in 25: var u = i / 24.0; var z = -0.50 + 1.08 * u; var w = 0.072 * (1.0 if u < 0.7 else sqrt(maxf(0.02, 1.0 - pow((u - 0.7) / 0.31, 2.0)))) * (0.75 + 0.25 * minf(1, u * 6)); var y = 0.012 + 0.19 * pow(clampf((u - 0.66) / 0.34, 0, 1), 1.8) + 0.02 * pow(clampf(1 - u * 8, 0, 1), 2); K.append([Vector3(-w, y, z), Vector3(-w * 0.35, y - 0.014, z), Vector3(w * 0.35, y - 0.014, z), Vector3(w, y, z), Vector3(w, y + 0.012, z), Vector3(w * 0.5, y + 0.022, z), Vector3(-w * 0.5, y + 0.022, z), Vector3(-w, y + 0.012, z)])
	loft(K); bx(Vector3(0, 0.075, 0.0), Vector3(0.055, 0.09, 0.15), Basis(), 0.012); on(pr); tube(curve([Vector3(-0.045, 0.20, 0.52), Vector3(-0.03, 0.27, 0.45), Vector3(0, 0.285, 0.41), Vector3(0.03, 0.27, 0.45), Vector3(0.045, 0.20, 0.52)], 5), 0.011, 8); on(ste); tube([Vector3(0, -0.006, -0.32), Vector3(0, -0.006, 0.20)], 0.007, 6); tube([Vector3(-0.045, 0.085, 0), Vector3(0.045, 0.085, 0)], 0.012, 10)
	save("SledSki")
# ---------- тарзанка: витой канат, деревянный диск, узел
func swing_():
	begin(); var ro = m("#ffffff", 0.95); ro.albedo_color = Color("#9c7f55"); ro.normal_enabled = true; ro.normal_texture = load("res://tex/n_earth_n.webp"); ro.uv1_scale = Vector3(6, 2, 1); on(ro)
	var strands = func(a: Vector3, b: Vector3, r, tw):
		for k in 3:
			var P := []; var n = int(a.distance_to(b) / 0.035)
			for i in n + 1: var u = float(i) / n; var t = TAU * k / 3 - u * a.distance_to(b) * tw; P.append(a.lerp(b, u) + Vector3(cos(t), 0, sin(t)) * r)
			tube(P, r * 1.12, 6)
	strands.call(Vector3(0, 0, 0), Vector3(0, -6.86, 0), 0.013, 26.0); strands.call(Vector3(0, -7.04, 0), Vector3(0.02, -7.42, 0.03), 0.011, 26.0)
	for q in [[-6.66, 0.034], [-7.06, 0.050], [-5.72, 0.032]]: # узлы, за них держатся
		for k in 3:
			var P := []
			for i in 17: var t = TAU * i / 16; P.append(Vector3(cos(t) * q[1], q[0] + 0.024 * (k - 1) + 0.012 * sin(t * 2 + k), sin(t) * q[1]))
			tube(P, 0.017, 8, false)
	for k in 5:
		var P := []
		for i in 17: var t = TAU * i / 16; P.append(Vector3(0, -0.02 + cos(t) * 0.10, sin(t) * 0.11) + Vector3(-0.055 + 0.0275 * k, 0, 0))
		tube(P, 0.015, 6, false)
	var wd := StandardMaterial3D.new(); wd.albedo_texture = load("res://tex/i_wod.webp"); wd.normal_enabled = true; wd.normal_texture = load("res://tex/i_wod_n.webp"); wd.roughness = 0.8; wd.uv1_triplanar = true; wd.uv1_scale = Vector3.ONE * 1.6; wd.cull_mode = BaseMaterial3D.CULL_DISABLED; on(wd)
	var R := []
	for q in [[0.205, -7.035], [0.225, -7.025], [0.225, -6.985], [0.205, -6.972]]:
		var row := []
		for i in 36: var t = TAU * i / 36; row.append(Vector3(cos(t) * q[0], q[1], sin(t) * q[0]))
		R.append(row)
	loft(R); save("SwSeat")
