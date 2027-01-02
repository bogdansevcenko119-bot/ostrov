extends Node3D
# улицы и трасса: знаки, светофоры, остановки, лавочки, реклама, столбики
var g; var S := {}; var smat: ShaderMaterial; var lmat: ShaderMaterial; var cm: StandardMaterial3D; var gm: StandardMaterial3D; var cell := {}; var stops := []; var fall := []; var hitT := 0.0
const RNG := {"sign": 170.0, "km": 130.0, "name": 120.0, "chev": 210.0, "del": 150.0, "bench": 110.0, "bin": 90.0, "bins3": 130.0, "stop": 210.0, "light": 260.0, "ad": 340.0, "board": 260.0, "wide": 280.0}
func box(st, o: Vector3, s: Vector3, c: Color, b := Basis()):
	st.set_color(c)
	for a in 3:
		for e in [-1.0, 1.0]:
			var n := Vector3.ZERO; n[a] = e; var u := Vector3.ZERO; u[(a + 1) % 3] = 1; var v := Vector3.ZERO; v[(a + 2) % 3] = 1; var h = s / 2; var q = []
			for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: q.append(o + b * (n * h[a] + u * k[0] * h[(a + 1) % 3] + v * k[1] * h[(a + 2) % 3]))
			for i in ([0, 2, 1, 0, 3, 2] if e > 0 else [0, 1, 2, 0, 2, 3]): st.set_normal(b * n); st.add_vertex(q[i])
func cyl(st, a: Vector3, b: Vector3, r0: float, r1: float, c: Color, n := 10, cap := true):
	st.set_color(c); var d = (b - a).normalized(); var x = d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP).normalized(); var y = d.cross(x)
	for i in n:
		var A = i * TAU / n; var B = (i + 1) * TAU / n; var u = x * cos(A) + y * sin(A); var v = x * cos(B) + y * sin(B)
		for q in [[u, a + u * r0], [v, b + v * r1], [v, a + v * r0], [u, a + u * r0], [u, b + u * r1], [v, b + v * r1]]: st.set_normal(q[0]); st.add_vertex(q[1])
		if cap:
			for q in [b, b + v * r1, b + u * r1]: st.set_normal(d); st.add_vertex(q)
func model(f: Callable) -> ArrayMesh: var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); f.call(st); st.set_material(cm); return st.commit()
func posters(): # световые короба на фасаде «Таврии»
	var hp := Node3D.new(); add_child(hp); var p0 = g.w.mv(0, 0); hp.position = Vector3(p0.x, 0, p0.y); hp.rotation.y = g.w.mvh(0, 0, 0.0); hp.translate_object_local(Vector3(1, 0, 1.56))
	var sh := Shader.new(); sh.code = "shader_type spatial; global uniform float night; uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform vec2 o; void fragment(){ vec3 c = texture(t, o + UV * 0.5).rgb; ALBEDO = c * 0.8; ROUGHNESS = 0.35; EMISSION = c * mix(0.06, 0.75, night); }"
	var fr := StandardMaterial3D.new(); fr.albedo_color = Color("#17191d"); fr.metallic = 0.5; fr.roughness = 0.4
	for i in 4:
		var x = [-29.0, -13.5, 2.0, 17.5][i]; var b := MeshInstance3D.new(); var bm_ := BoxMesh.new(); bm_.size = Vector3(4.56, 2.36, 0.14); bm_.material = fr; b.mesh = bm_; b.position = Vector3(x, 1.42, 0.09); b.visibility_range_end = 260; hp.add_child(b)
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(4.40, 2.20); var mt := ShaderMaterial.new(); mt.shader = sh; mt.set_shader_parameter("t", load("res://tex/tavria.png")); mt.set_shader_parameter("o", Vector2(i % 2, i / 2) * 0.5); qm.material = mt; q.mesh = qm; q.position = Vector3(x, 1.42, 0.165); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.visibility_range_end = 260; hp.add_child(q)
func setup(m):
	g = m; S = JSON.parse_string(FileAccess.get_file_as_string("res://data/signs.json")); var D = JSON.parse_string(FileAccess.get_file_as_string("res://data/urb.json"))
	posters()
	cm = StandardMaterial3D.new(); cm.vertex_color_use_as_albedo = true; cm.vertex_color_is_srgb = true; cm.roughness = 0.6; cm.metallic = 0.05; gm = StandardMaterial3D.new(); gm.albedo_color = Color(0.72, 0.84, 0.90, 0.24); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.roughness = 0.05; gm.metallic = 0.3; gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode cull_disabled; global uniform float night; uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic, repeat_disable; varying flat vec4 r; void vertex(){ r = INSTANCE_CUSTOM; } void fragment(){ vec2 u = FRONT_FACING ? UV : vec2(1.0 - UV.x, UV.y); vec4 c = texture(t, r.xy + u * r.zw); vec3 k = FRONT_FACING ? c.rgb : vec3(0.30, 0.31, 0.33); ALBEDO = k; ROUGHNESS = 0.45; METALLIC = FRONT_FACING ? 0.0 : 0.5; EMISSION = FRONT_FACING ? c.rgb * night * 0.35 : vec3(0.0); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5; if (!FRONT_FACING) { NORMAL = -NORMAL; } }"
	smat = ShaderMaterial.new(); smat.shader = sh; smat.set_shader_parameter("t", load("res://tex/urb.png"))
	var s2 := Shader.new(); s2.code = "shader_type spatial; uniform float ph = 0.0; varying flat vec4 r; void vertex(){ r = INSTANCE_CUSTOM; } void fragment(){ float p = mod(ph + r.x * 13.0, 26.0); float on = r.y < 0.5 ? step(13.0, p) : r.y < 1.5 ? step(10.0, p) * step(p, 13.0) : step(p, 10.0) * (p > 8.0 ? step(0.5, fract(p * 1.5)) : 1.0); vec3 c = r.y < 0.5 ? vec3(1.0, 0.07, 0.04) : r.y < 1.5 ? vec3(1.0, 0.62, 0.05) : vec3(0.05, 0.95, 0.45); float e = length(UV - 0.5) * 2.0; if (e > 1.0) discard; float d = 0.75 + 0.25 * sin(UV.x * 60.0) * sin(UV.y * 60.0); ALBEDO = c * 0.07; EMISSION = c * on * 3.2 * d * smoothstep(1.05, 0.5, e); ROUGHNESS = 0.3; }"
	lmat = ShaderMaterial.new()
	lmat.shader = s2
	for q in D.l:
		stops.append([Vector2(q[0], q[1]), Vector2(q[2], q[3]), int(q[4])])
	var ME := models(); var quad := QuadMesh.new(); quad.size = Vector2.ONE; quad.material = smat; var lamp := QuadMesh.new(); lamp.size = Vector2(0.21, 0.21); lamp.material = lmat; var K := {}
	for q in D.o: # всё раскладывается по клеткам 120 м: далёкое не рисуется
		var t: String = q[0]
		var c = t + "|%d|%d" % [floori(q[1] / 120.0), floori(q[3] / 120.0)]
		if not K.has(c):
			K[c] = []
		K[c].append(q)
	for c in K:
		var L = K[c]
		var t: String = L[0][0]
		var o := Vector3.ZERO
		for q in L:
			o += Vector3(q[1], q[2], q[3]) / L.size()
		var B := []; var P := []; var W := []
		for q in L:
			var T := Transform3D(Basis(Vector3.UP, q[4]), Vector3(q[1], q[2], q[3])); var it := {"T": T, "i": B.size(), "pl": [], "t": t, "o": o, "f": 0.0}; B.append(T.translated(-o))
			for e in plates(t, q[5]): it.pl.append([P.size(), e[0]]); P.append([(T * e[0]).translated(-o), e[1]])
			if t == "light":
				for k in 3:
					W.append([(T * Transform3D(Basis(), Vector3(0, 3.62 - 0.29 * k, 0.135))).translated(-o), Color(q[6], k, 0, 0)])
			L[L.find(q)] = it
		var b = mm(ME[t], B, null, o, RNG[t], t != "del")
		var p = mm(quad, P.map(func(e): return e[0]), P.map(func(e): return e[1]), o, RNG[t], t in ["ad", "board", "wide"]) if P.size() else null
		if W.size():
			mm(lamp, W.map(func(e): return e[0]), W.map(func(e): return e[1]), o, RNG[t], false)
		if t == "stop": mm(ME.glass, B, null, o, RNG[t], false)
		for it in L: it.mb = b; it.mp = p; reg(it)
func mm(me, T, C, o, r, sd) -> MultiMesh:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = C != null; m.mesh = me; m.instance_count = T.size()
	for i in T.size():
		m.set_instance_transform(i, T[i])
		if C != null:
			m.set_instance_custom_data(i, C[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = m; n.position = o; n.visibility_range_end = r + 85; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sd else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return m
func plates(t, s) -> Array: # щитки: место на столбе и кусок общей картинки
	var R := []; var y := 2.95
	for q in s:
		var r = S[q[0]]; var c := Color(r[0], r[1], r[2], r[3]); var a = r[2] * 2048 / (r[3] * 2304); var z := Vector2(q[1], q[1] / a)
		if t == "name": R.append([Transform3D(Basis(Vector3.UP, q[1]).scaled_local(Vector3(1.35, 0.25, 1)), Vector3(0, 2.75 - 0.30 * (s.find(q)), 0) + Basis(Vector3.UP, q[1]) * Vector3(0.72, 0, 0.0)), c]); continue
		if t == "ad": z = Vector2(6.0, 3.0); y = 6.1
		elif t == "board": z = Vector2(2.7, 1.62); y = 3.4
		elif t == "wide": z = Vector2(2.6, 0.92); y = 2.7
		elif t == "km": z = Vector2(0.62, 0.42); y = 1.75
		elif t == "chev": y = 1.55
		R.append([Transform3D(Basis().scaled(Vector3(z.x, z.y, 1)), Vector3(0, y - z.y / 2, 0.16 if t == "ad" else 0.075 if t in ["board", "wide"] else 0.045)), c]); y -= z.y + 0.05
	return R
func models() -> Dictionary:
	var zn = Color("#9aa0a4"); var dk = Color("#24272b"); var sn = Color("#e9eef4"); var wd = Color("#8a5a33"); var M := {}
	M.sign = model(func(st):
		cyl(st, Vector3.ZERO, Vector3(0, 3.0, 0), 0.03, 0.03, zn, 8)
		cyl(st, Vector3.ZERO, Vector3(0, 0.05, 0), 0.10, 0.07, Color("#6d7175"), 8))
	M.name = model(func(st):
		cyl(st, Vector3.ZERO, Vector3(0, 2.95, 0), 0.03, 0.03, zn, 8)
		cyl(st, Vector3(0, 2.95, 0), Vector3(0, 3.0, 0), 0.045, 0.02, dk, 8))
	M.km = model(func(st):
		cyl(st, Vector3.ZERO, Vector3(0, 1.8, 0), 0.028, 0.028, zn, 8))
	M.chev = model(func(st):
		for x in [-0.2, 0.2]:
			cyl(st, Vector3(x, 0, 0), Vector3(x, 1.5, 0), 0.022, 0.022, zn, 6))
	M["del"] = model(func(st):
		box(st, Vector3(0, 0.5, 0), Vector3(0.11, 1.0, 0.09), Color("#eceae6"))
		box(st, Vector3(0, 0.80, 0), Vector3(0.115, 0.17, 0.095), Color("#17181a"))
		box(st, Vector3(0, 0.80, 0), Vector3(0.05, 0.12, 0.10), Color("#ff6a1f"))
		box(st, Vector3(0, 1.02, 0), Vector3(0.12, 0.05, 0.10), sn))
	M.bench = model(func(st):
		for x in [-0.72, 0.72]: box(st, Vector3(x, 0.22, 0.02), Vector3(0.06, 0.44, 0.42), dk); box(st, Vector3(x, 0.64, -0.23), Vector3(0.06, 0.52, 0.05), dk, Basis(Vector3.RIGHT, -0.18)); box(st, Vector3(x, 0.03, 0.02), Vector3(0.10, 0.05, 0.52), dk)
		for k in 4: box(st, Vector3(0, 0.46, 0.19 - 0.115 * k), Vector3(1.8, 0.035, 0.095), wd.lightened(0.05 * (k % 2)))
		for k in 3: box(st, Vector3(0, 0.60 + 0.13 * k, -0.215 - 0.024 * k), Vector3(1.8, 0.10, 0.03), wd.darkened(0.06 * (k % 2)), Basis(Vector3.RIGHT, -0.18))
		box(st, Vector3(-0.25, 0.495, 0.04), Vector3(0.95, 0.035, 0.30), sn); box(st, Vector3(0, 0.935, -0.27), Vector3(1.78, 0.03, 0.05), sn))
	M.bin = model(func(st):
		cyl(st, Vector3(0, 0.08, 0), Vector3(0, 0.78, 0), 0.19, 0.22, Color("#30363b"), 14)
		cyl(st, Vector3(0, 0.78, 0), Vector3(0, 0.82, 0), 0.24, 0.24, Color("#565d63"), 14)
		cyl(st, Vector3(0, 0, 0), Vector3(0, 0.08, 0), 0.10, 0.10, dk, 8)
		cyl(st, Vector3(0, 0.82, 0), Vector3(0, 0.86, 0), 0.22, 0.12, sn, 14))
	M.bins3 = model(func(st):
		var i = 0
		for c in ["#1f6b3a", "#1d4f8f", "#c79a1c"]:
			var x = -1.15 + 1.15 * i; i += 1; box(st, Vector3(x, 0.62, 0), Vector3(0.98, 0.95, 0.80), Color(c)); box(st, Vector3(x, 1.13, 0), Vector3(1.04, 0.08, 0.86), Color(c).darkened(0.25)); box(st, Vector3(x, 1.20, 0), Vector3(0.98, 0.06, 0.80), sn); box(st, Vector3(x, 0.92, 0.42), Vector3(0.5, 0.04, 0.05), dk)
			for q in [[-0.38, -0.3], [0.38, -0.3], [-0.38, 0.3], [0.38, 0.3]]: cyl(st, Vector3(x + q[0] - 0.03, 0.08, q[1]), Vector3(x + q[0] + 0.03, 0.08, q[1]), 0.08, 0.08, dk, 8))
	M.light = model(func(st):
		cyl(st, Vector3.ZERO, Vector3(0, 3.85, 0), 0.075, 0.055, Color("#6f767c"), 12)
		cyl(st, Vector3.ZERO, Vector3(0, 0.5, 0), 0.11, 0.11, dk, 12)
		box(st, Vector3(0, 3.33, 0.02), Vector3(0.34, 0.98, 0.22), Color("#15181a"))
		box(st, Vector3(0, 3.33, -0.10), Vector3(0.52, 1.16, 0.02), Color("#1c2023"))
		for k in 3: box(st, Vector3(0, 3.62 - 0.29 * k + 0.125, 0.22), Vector3(0.25, 0.02, 0.20), Color("#15181a")); box(st, Vector3(-0.125, 3.62 - 0.29 * k + 0.06, 0.20), Vector3(0.015, 0.13, 0.15), Color("#15181a")); box(st, Vector3(0.125, 3.62 - 0.29 * k + 0.06, 0.20), Vector3(0.015, 0.13, 0.15), Color("#15181a"))
		box(st, Vector3(0, 3.86, 0.02), Vector3(0.34, 0.05, 0.22), sn); box(st, Vector3(0.09, 1.15, 0.05), Vector3(0.10, 0.18, 0.08), Color("#e0b020")))
	M.board = model(func(st):
		for x in [-0.95, 0.95]:
			cyl(st, Vector3(x, 0, 0), Vector3(x, 3.45, 0), 0.05, 0.05, zn, 10)
		box(st, Vector3(0, 2.6, 0.045), Vector3(2.68, 1.58, 0.035), Color("#5b6166")); box(st, Vector3(0, 3.42, 0.05), Vector3(2.6, 0.05, 0.07), sn))
	M.wide = model(func(st):
		for x in [-0.95, 0.95]:
			cyl(st, Vector3(x, 0, 0), Vector3(x, 2.72, 0), 0.045, 0.045, zn, 10)
		box(st, Vector3(0, 2.24, 0.045), Vector3(2.55, 0.88, 0.03), Color("#5b6166")); box(st, Vector3(0, 2.72, 0.05), Vector3(2.5, 0.05, 0.07), sn))
	M.ad = model(func(st):
		for x in [-1.9, 1.9]:
			cyl(st, Vector3(x, 0, 0), Vector3(x, 3.2, 0), 0.12, 0.12, Color("#5e656b"), 12)
		box(st, Vector3(0, 4.6, 0.03), Vector3(6.3, 3.3, 0.22), Color("#3a4046")); box(st, Vector3(0, 6.3, 0.03), Vector3(6.2, 0.08, 0.26), sn); box(st, Vector3(0, 2.85, 0.35), Vector3(6.0, 0.05, 0.5), Color("#4b5157")); for x in [-2.0, 0.0, 2.0]: box(st, Vector3(x, 2.92, 0.62), Vector3(0.35, 0.10, 0.14), dk))
	M.stop = model(func(st):
		for x in [-1.75, 1.75]:
			for z in [-0.6, 0.55]:
				box(st, Vector3(x, 1.18, z), Vector3(0.07, 2.36, 0.07), dk)
		box(st, Vector3(0, 2.42, 0.05), Vector3(4.0, 0.12, 1.6), Color("#2b3035")); box(st, Vector3(0, 2.52, 0.05), Vector3(3.9, 0.09, 1.5), sn); box(st, Vector3(0, 2.40, 0.86), Vector3(4.0, 0.20, 0.03), Color("#1f5fae"))
		for k in 3: box(st, Vector3(-0.35, 0.47, -0.42 + 0.12 * k), Vector3(2.1, 0.04, 0.10), wd)
		for x in [-1.2, 0.5]: box(st, Vector3(x, 0.23, -0.30), Vector3(0.05, 0.46, 0.34), dk)
		box(st, Vector3(0, 0.06, -0.6), Vector3(3.5, 0.05, 0.05), dk); box(st, Vector3(1.75, 1.15, -0.02), Vector3(0.10, 1.75, 1.05), Color("#30363b")))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); box(st, Vector3(0, 1.2, -0.6), Vector3(3.4, 2.1, 0.015), Color.WHITE); box(st, Vector3(-1.75, 1.2, 0), Vector3(0.015, 2.1, 1.05), Color.WHITE); st.set_material(gm); M.glass = st.commit(); return M
# ---------- столкновения: знаки падают, тяжёлое держит
const SOL := {"light": [[0, 0, 0.12]], "ad": [[-1.9, 0, 0.16], [1.9, 0, 0.16]], "bins3": [[-1.1, 0, 0.55], [0, 0, 0.55], [1.1, 0, 0.55]], "bench": [[-0.6, 0, 0.32], [0, 0, 0.32], [0.6, 0, 0.32]], "stop": [[-1.75, -0.6, 0.1], [-1.75, 0.5, 0.1], [1.75, 0, 0.5], [-0.9, -0.55, 0.3], [0, -0.55, 0.3], [0.9, -0.55, 0.3]]}
func reg(it):
	for q in SOL.get(it.t, [[0, 0, 0.1]]):
		var p = it.T * Vector3(q[0], 0, q[1])
		var k = Vector2i(floori(p.x / 6), floori(p.z / 6))
		if not cell.has(k):
			cell[k] = []
		cell[k].append([Vector2(p.x, p.z), q[2], it])
func push(p: Vector2, R, v: float, hv := false) -> Variant: # v < 0 — пешеход
	var hit = null
	for a in range(floori((p.x - 1.6) / 6), floori((p.x + 1.6) / 6) + 1):
		for b in range(floori((p.y - 1.6) / 6), floori((p.y + 1.6) / 6) + 1):
			for q in cell.get(Vector2i(a, b), []):
				var d = p - q[0]
				var l = d.length()
				if l >= R + q[1] or l < 1e-4 or q[2].f > 0:
					continue
				if v >= 0 and (not SOL.has(q[2].t) or hv and q[2].t in ["bench", "bins3", "light"]): # фура сносит и лавки
					if v > 2.0: down(q[2], -d / l); continue
				p += d / l * (R + q[1] - l); hit = Vector3(d.x / l, d.y / l, R + q[1] - l)
	return [p, hit] if hit != null else null
func down(it, d): it.f = 0.001; it.d = d; fall.append(it); g.play("tin0", -4, randf_range(0.8, 1.1)); g.shake = 0.12
func set_(it, a):
	var ax = Vector3(it.d.y, 0, -it.d.x); var T = Transform3D(Basis(ax.normalized(), a), Vector3.ZERO); var W = Transform3D(T.basis * it.T.basis, it.T.origin); it.mb.set_instance_transform(it.i, W.translated(-it.o))
	for e in it.pl: it.mp.set_instance_transform(e[0], (W * e[1]).translated(-it.o))
func red(gr) -> bool: return fposmod(ph + gr * 13.0, 26.0) > 11.5
var ph := 0.0
func step(dt):
	ph += dt; lmat.set_shader_parameter("ph", ph); visible = g.w.room == null
	for i in range(fall.size() - 1, -1, -1):
		var it = fall[i]; it.f += dt
		if it.f < 0.6: set_(it, minf(1.50, it.f * it.f * 6.0))
		elif it.f > 45 and it.T.origin.distance_to(g.focus()) > 90: it.f = 0.0; set_(it, 0.0); fall.remove_at(i)
