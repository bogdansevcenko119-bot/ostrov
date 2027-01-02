extends Node3D
# Стамбул: остров, посёлок у марины, старые улочки, высотка и Девичья башня. Всё расставляет ist/plan.py
const Y := 0.18
var g; var D; var P := []; var HB := []; var R := []; var kas := []; var hf: PackedFloat32Array; var ty: PackedByteArray; var EG := {}; var K := {}
# район с Галатской башней: своя сетка пола, препятствий и крыш, повёрнут на пол-оборота
var CB: PackedByteArray; var C0 := Vector3.ZERO; var cx0 := 0.0; var cz0 := 0.0; var cw := 0; var chh := 0; var tw_ := 0; var th_ := 0; var oS := 0; var oT := 0; var tower := false
func setup(m):
	g = m; D = JSON.parse_string(FileAccess.get_file_as_string("res://data/ist.json")); var b = FileAccess.get_file_as_bytes("res://data/isth.bin"); var n = int(D.nx) * int(D.nz) * 4; hf = b.slice(0, n).to_float32_array(); ty = b.slice(n); CB = FileAccess.get_file_as_bytes("res://data/core.bin"); var hd = CB.slice(0, 32).to_float32_array(); cx0 = hd[0]; cz0 = hd[1]; cw = int(hd[3]); chh = int(hd[4]); tw_ = int(hd[5]); th_ = int(hd[6]); oS = 32 + cw * chh * 2; oT = oS + cw * chh; C0 = Vector3(D.core[0], D.core[1], D.core[2])
	for q in D.poly:
		var L := PackedVector2Array()
		for k in q: L.append(Vector2(k[0], k[1]))
		P.append(L)
		for i in L.size(): # берег по клеткам, чтобы искать быстро
			var a = L[i]
			var c = L[(i + 1) % L.size()]
			for x in range(floori(minf(a.x, c.x) / 24) - 1, floori(maxf(a.x, c.x) / 24) + 2):
				for z in range(floori(minf(a.y, c.y) / 24) - 1, floori(maxf(a.y, c.y) / 24) + 2):
					var k := Vector2i(x, z)
					if not EG.has(k): EG[k] = []
					EG[k].append([a, c])
	for r in D.roads:
		var L := PackedVector2Array()
		for q in r.p: L.append(Vector2(q[0], q[1]))
		R.append([float(r.w), L, r.k])
	for q in D.obb: # дома и заборы твёрдые
		var w = g.w; w.ob(w.gs, PackedFloat32Array([q[0], q[1], q[2], q[3], q[4], q[5], 0.0]), 2.6); w.ob(w.gb, PackedFloat32Array([q[0], q[1], q[2], q[3], q[4], q[5], q[6], q[7]]), 0.5)
	var S = load("res://scn/ist.scn").instantiate(); add_child(S)
	for o in S.get_children():
		if String(o.name).begins_with("P_"): K[String(o.name).substr(2)] = o.mesh; S.remove_child(o); o.queue_free()
		else: far(o)
	var co = load("res://scn/core.scn").instantiate(); co.transform = Transform3D(Basis(Vector3.UP, PI), C0); add_child(co); core = co
	S = load("res://scn/pro.scn").instantiate()
	for o in S.get_children():
		var a = String(o.name).substr(2).split("__")
		if not PR.has(a[0]): PR[a[0]] = {}
		PR[a[0]][a[1]] = o.mesh
	S.free(); var by := {}
	for q in D.inst:
		if not by.has(q[0]): by[q[0]] = []
		by[q[0]].append(Transform3D(Basis(Vector3.UP, q[4]), Vector3(q[1], q[2], q[3])))
	for k in by:
		if not PR.has(k): continue
		for e in PR[k]: many(PR[k][e], by[k], 36.0, {"a": 285.0, "b": 150.0, "c": 62.0}[e], e == "a", 9.0)
	for k in by: if K.has(k): many(K[k], by[k], 60.0 if k.left(3) in ["lux", "yal", "caf"] else 90.0 if k.left(4) in ["simi", "boat", "benc", "bin"] else 1e6, {"lux": 620.0, "yal": 620.0, "caf": 330.0, "sim": 170.0, "gat": 400.0, "ben": 90.0, "bin": 80.0, "boa": 520.0}.get(k.left(3), 0.0), not k.left(4) in ["simi", "benc", "bin"])
	moving()
	var T := [[], [], [], [], []]
	for q in D.trees:
		T[int(q[0])].append(Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * q[4]), Vector3(q[1], fl(q[1], q[2]), q[2])))
		if q[0] < 4:
			g.w.ad(g.w.gd, q[1], q[1], q[2], q[2], 2.6, PackedFloat32Array([q[1], q[2], 0.25, 0.0, 1.0]))
	for i in 5:
		many(K["t%d" % i], T[i], 48.0, 95.0, i < 4)
		many(K["f%d" % i], T[i], 96.0, 560.0 if i < 4 else 190.0, false, 0.0, 70.0)
	stones(); lines(); sea(); port(Vector3(D.xq, Y, D.zq), 1); booth(Vector3(272.5, g.w.floor_at(272.5, 726.5), 726.5), PI, "ИЗМАИЛ", "Билеты в Стамбул"); booth(Vector3(D.xq + 12.5, Y + 0.02, D.zq + 11.5), PI, "STAMBUL", "Билеты в Измаил"); lamps_()
func far(o): # подробные дома вблизи, простые копии вдали, земля видна всегда
	var c = String(o.name)[0]; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if c in ["c", "v"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if c == "c": o.visibility_range_end = NEAR
	elif c == "l": o.visibility_range_begin = NEAR
	elif c == "v": o.visibility_range_end = 260.0
	elif c == "q": o.visibility_range_end = 700.0
	elif c == "m": o.visibility_range_begin = 430.0
var core; var PR := {}
const NEAR := 240.0
func many(me, L, cell, far, sh, mar := 0.0, beg := 0.0): # одинаковые вещи одной пачкой, по клеткам
	var C := {}
	for t in L:
		var k := Vector2i(floori(t.origin.x / cell), floori(t.origin.z / cell))
		if not C.has(k): C[k] = []
		C[k].append(t)
	for k in C:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = C[k].size(); var c := Vector3.ZERO
		for t in C[k]: c += t.origin / C[k].size()
		for i in C[k].size(): var t = C[k][i]; t.origin -= c; mm.set_instance_transform(i, t)
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.position = c; o.visibility_range_end = far; o.visibility_range_end_margin = mar; o.visibility_range_begin = beg; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
func stones(): # камни у воды
	var L := []
	for q in D.rocks: var e = q[3]; L.append(Transform3D(Basis.from_euler(Vector3(sin(e * 3.0) * 0.6, e, cos(e * 5.0) * 0.6)).scaled(Vector3(1.0 + 0.4 * sin(e * 7.0), 0.75, 1.0) * q[4]), Vector3(q[0], q[1], q[2])))
	var s := SphereMesh.new(); s.radius = 0.8; s.height = 1.6; s.radial_segments = 8; s.rings = 4; var A = s.get_mesh_arrays(); var V = A[Mesh.ARRAY_VERTEX]; var I = A[Mesh.ARRAY_INDEX]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
	for i in I: var v = V[i]; st.add_vertex(v * (0.80 + 0.34 * sin(v.x * 5.1 + 1.0) * cos(v.y * 4.3) + 0.16 * sin(v.z * 7.7)))
	st.generate_normals(); var sh := Shader.new(); sh.code = "shader_type spatial; uniform sampler2D n : repeat_enable, filter_linear_mipmap; varying vec3 w; void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment(){ float a = texture(n, (w.xz + w.y * 1.7) * 0.05).r * 0.6 + texture(n, (w.xy + w.z) * 0.21).r * 0.4; ALBEDO = mix(vec3(0.11, 0.105, 0.095), vec3(0.36, 0.335, 0.30), a) * mix(0.42, 1.0, smoothstep(-1.15, -0.55, w.y)); ROUGHNESS = mix(0.35, 0.95, smoothstep(-1.15, -0.55, w.y)); }"
	var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("n", load("res://tex/noise.png")); st.set_material(m); many(st.commit(), L, 120.0, 300.0, false)
func lines(): # прерывистая разметка лежит на склоне
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.80, 0.80, 0.78); wm.roughness = 0.8
	for r in R:
		if r[2] == "a": dash(r[1], 0.045, wm)
func add(st, m): st.generate_tangents(); var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); return o
func nrm(L, i) -> Vector2:
	var a = L[maxi(i - 1, 0)]
	var b = L[mini(i + 1, L.size() - 1)]
	if L[0].distance_to(L[-1]) < 0.1 and (i == 0 or i == L.size() - 1):
		a = L[L.size() - 2]
		b = L[1]
	var d = (b - a).normalized(); return Vector2(-d.y, d.x)
func dash(L: PackedVector2Array, y, m):
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var c = 0
	for i in range(0, L.size() - 1):
		var a = L[i]; var b = L[i].lerp(L[i + 1], 0.5); var d = (b - a).normalized(); var n = Vector2(-d.y, d.x) * 0.08; var near = false
		for r in R:
			if r[1] != L and r[2] != "s":
				for k in r[1].size() - 1:
					if Geometry2D.get_closest_point_to_segment(a, r[1][k], r[1][k + 1]).distance_to(a) < 9:
						near = true
						break
		if near: continue
		for p in [a - n, b - n, a + n, a + n, b - n, b + n]: st.set_normal(Vector3.UP); st.set_uv(p); st.add_vertex(Vector3(p.x, fl(p.x, p.y) + y, p.y))
		c += 1
	if c: add(st, m)
func sea(): # море продолжается за старой водой
	var w = null
	for o in g.outs[0].find_children("*", "MeshInstance3D", true, false):
		for s in o.mesh.get_surface_count():
			var k = o.mesh.surface_get_material(s) if o.material_override == null else o.material_override
			if k != null and (String(k.resource_name).begins_with("Water") or k.resource_path.contains("Water")):
				w = k
	if w == null: var k := StandardMaterial3D.new(); k.albedo_color = Color("#1d3a46"); k.roughness = 0.08; k.metallic = 0.2; w = k
	for q in [[-5000, 1699, 10000, 3300], [-5000, 700, 3500, 999], [1500, 1699, 2500, 0.1]]:
		var o := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(q[2], q[3]); var A := p.get_mesh_arrays(); for i in A[0].size(): A[4][i] = Vector2((A[0][i].x + q[0] + q[2] / 2.0 + 1500.0) * 0.03833, (1699.0 - A[0][i].z - q[1] - q[3] / 2.0) * 0.03818)
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); o.mesh = am; o.material_override = w; o.position = Vector3(q[0] + q[2] / 2.0, -1.2, q[1] + q[3] / 2.0); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
func bx(p, s, o, c, r := 0.7, em := 0.0):
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	m.mesh = b
	m.position = o
	var t := StandardMaterial3D.new()
	t.albedo_color = Color(c)
	t.roughness = r
	if em > 0:
		t.emission_enabled = true
		t.emission = Color(c)
		t.emission_energy_multiplier = em
	m.material_override = t; p.add_child(m); return m
func lab(p, t, z, o, ry, c := "#ffffff"): var l := Label3D.new(); l.text = t; l.font = g.ui.f; l.font_size = 128; l.pixel_size = z / 128.0; l.modulate = Color(c); l.outline_size = 0; l.position = o; l.rotation.y = ry; l.shaded = false; l.double_sided = false; p.add_child(l); return l
func booth(p, ry, t, s): # касса
	var o := Node3D.new(); add_child(o); o.position = p; o.rotation.y = ry; bx(o, Vector3(2.6, 0.95, 1.9), Vector3(0, 0.47, 0), "#1f4f7c"); bx(o, Vector3(2.6, 0.55, 1.9), Vector3(0, 2.35, 0), "#f2f1ec"); bx(o, Vector3(0.12, 1.2, 1.9), Vector3(-1.24, 1.5, 0), "#f2f1ec"); bx(o, Vector3(0.12, 1.2, 1.9), Vector3(1.24, 1.5, 0), "#f2f1ec"); bx(o, Vector3(2.4, 1.2, 0.08), Vector3(0, 1.5, -0.9), "#dcd8cc"); bx(o, Vector3(3.0, 0.12, 2.5), Vector3(0, 2.68, 0.15), "#2b3138"); bx(o, Vector3(2.5, 0.06, 0.45), Vector3(0, 0.98, 1.05), "#c9b48a"); bx(o, Vector3(2.2, 0.05, 0.05), Vector3(0, 2.05, 0.8), "#fff1cf", 0.5, 2.0)
	var gl := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(2.36, 1.05); gl.mesh = q; gl.position = Vector3(0, 1.53, 0.9); var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.5, 0.65, 0.75, 0.22); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.roughness = 0.05; gl.material_override = gm; o.add_child(gl)
	lab(o, t, 0.34, Vector3(0, 2.43, 0.97), 0, "#1f4f7c"); lab(o, s, 0.17, Vector3(0, 2.18, 0.97), 0, "#3b4650"); lab(o, "350 ₴", 0.30, Vector3(0, 0.52, 0.97), 0)
	var w = Vector3(0, 0, 1.75).rotated(Vector3.UP, ry) + p; kas.append(Vector2(w.x, w.z)); var c := cos(ry); g.w.ad(g.w.gd, p.x - 1.3, p.x + 1.3, p.z - 0.95, p.z + 0.95, 2.6, PackedFloat32Array([p.x - 1.3, p.x + 1.3, p.z - 0.95, p.z + 0.95, 0.0]))
func port(p, _k):
	for s in [-1, 1]:
		for i in 5: # швартовые тумбы и кранцы
			var x = p.x + s * (6.0 + i * 8.0); var o := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.24; c.bottom_radius = 0.17; c.height = 0.55; o.mesh = c; var m := StandardMaterial3D.new(); m.albedo_color = Color("#22262b"); m.roughness = 0.5; m.metallic = 0.5; o.material_override = m; o.position = Vector3(x, Y + 0.3, p.z + 0.8); add_child(o); bx(self, Vector3(0.5, 1.0, 0.25), Vector3(x + 3, -0.45, p.z - 0.12), "#17191c", 0.95)
	for s in [-1, 1]: bx(self, Vector3(0.35, 6.4, 0.35), Vector3(p.x + s * 8.4, Y + 3.2, p.z + 17), "#d8d2c4")
	bx(self, Vector3(17.6, 1.5, 0.4), Vector3(p.x, Y + 6.2, p.z + 17), "#b0141e"); lab(self, "İSTANBUL", 1.05, Vector3(p.x, Y + 6.2, p.z + 16.78), PI); lab(self, "ISTANBUL  ·  ИЗМАИЛ", 0.8, Vector3(p.x, Y + 6.2, p.z + 17.22), 0)
	for s in [-1, 1]: g.w.ad(g.w.gd, p.x + s * 8.4 - 0.2, p.x + s * 8.4 + 0.2, p.z + 16.8, p.z + 17.2, 2.6, PackedFloat32Array([p.x + s * 8.4, p.z + 17, 0.28, 0.0, 1.0]))
func lamps_():
	var L := []
	for q in D.lamps: L.append([Vector2(q[0], q[1]), Vector2(sin(q[2]), cos(q[2])), q[3]])
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var c := CylinderMesh.new(); c.top_radius = 0.05; c.bottom_radius = 0.10; c.height = 6.6; c.radial_segments = 10; st.append_from(c, 0, Transform3D(Basis(), Vector3(0, 3.3, 0))); var b := BoxMesh.new(); b.size = Vector3(0.06, 0.06, 1.5); st.append_from(b, 0, Transform3D(Basis(), Vector3(0, 6.55, 0.7))); b = BoxMesh.new(); b.size = Vector3(0.22, 0.09, 0.62); st.append_from(b, 0, Transform3D(Basis(), Vector3(0, 6.55, 1.5)))
	var m := StandardMaterial3D.new(); m.albedo_color = Color("#2c3036"); m.metallic = 0.5; m.roughness = 0.5; st.set_material(m); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = st.commit(); mm.instance_count = L.size()
	for i in L.size(): var p = L[i][0]; var n = -L[i][1]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(n.x, n.y)), Vector3(p.x, fl(p.x, p.y), p.y))); g.w.C.lamps.append([p.x + n.x * 1.5, p.y + n.y * 1.5, fl(p.x, p.y) + 6.6]); g.w.ad(g.w.gd, p.x, p.x, p.y, p.y, 2.6, PackedFloat32Array([p.x, p.y, 0.14, 0.0, 1.0]))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; add_child(o)
	for q in D.clamps: g.w.C.lamps.append([q[0], q[2], q[1], 1])
# ---------- трамвай по кольцу и колесо обозрения
var tr := {}; var wh: Node3D; var cb: MultiMesh; var wt := 0.0
func moving():
	var o := MeshInstance3D.new(); o.mesh = K.tram; add_child(o); o.visibility_range_end = 420.0; var L := PackedVector2Array(); var S := [0.0]
	for q in D.tram: L.append(Vector2(q[0], q[1]))
	for i in L.size() - 1: S.append(S[-1] + L[i].distance_to(L[i + 1]))
	tr = {"o": o, "L": L, "S": S, "u": 20.0, "v": 0.0, "b": 0.0, "r": 0.0, "s": 1.0}
	wh = Node3D.new(); add_child(wh); wh.position = Vector3(D.wheel[0], D.wheel[1], D.wheel[2]); wh.rotation.y = D.wheel[3]; var w := MeshInstance3D.new(); w.mesh = K.wheel; w.name = "rim"; wh.add_child(w); cb = MultiMesh.new(); cb.transform_format = MultiMesh.TRANSFORM_3D; cb.mesh = K.cabin; cb.instance_count = 18; var m := MultiMeshInstance3D.new(); m.multimesh = cb; m.custom_aabb = AABB(Vector3(-24, -26, -4), Vector3(48, 50, 8)); wh.add_child(m)
func at_(u) -> Vector2:
	var S = tr.S; u = clampf(u, 0.0, S[-1]); var i = clampi(S.bsearch(u, false) - 1, 0, S.size() - 2); return tr.L[i].lerp(tr.L[i + 1], (u - S[i]) / maxf(0.01, S[i + 1] - S[i]))
func step(dt):
	var hp = g.focus()
	cstep(hp)
	var c = g.cam.global_position
	if c.z < 800.0 or c.x > 440.0: return
	wt += dt * 0.055; wh.get_child(0).rotation.z = wt
	for i in 18: var a = wt + i * PI / 9; cb.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a) * 19.0, sin(a) * 19.0, 0)))
	var f = g.focus(); var p := Vector2(f.x, f.z); var a = at_(tr.u + 2.2); var b = at_(tr.u - 2.2); var m = (a + b) / 2; var d = (a - b).normalized() * tr.s; var e = p - m; var fw = e.dot(d); var sd = e.dot(Vector2(-d.y, d.x)); var gap = 1.6 if g.mode == "foot" else 2.6; var stop = fw > 0 and fw < 9.5 and absf(sd) < gap
	for q in g.cars:
		var h = Vector2(q.o.position.x, q.o.position.z) - m
		if h.dot(d) > 0 and h.dot(d) < 9.5 and absf(h.dot(Vector2(-d.y, d.x))) < 2.4:
			stop = true
	tr.v = move_toward(tr.v, 0.0 if stop or tr.r > 0 else 4.2, dt * (5.0 if stop else 1.0)); tr.u += tr.v * dt * tr.s; tr.r -= dt; tr.b -= dt; var en = tr.S[-1] - 2.6
	if tr.u > en or tr.u < 2.6: tr.u = clampf(tr.u, 2.6, en); tr.s = 1.0 if tr.u < 5.0 else -1.0; tr.v = 0.0; tr.r = 8.0
	if stop and tr.b < 0 and e.length() < 14: tr.b = 4.0; g.play("bell", -6)
	var y0 = fl(a.x, a.y); var y1 = fl(b.x, b.y); tr.o.position = Vector3(m.x, (y0 + y1) / 2 + 0.04, m.y); var d0 = d * tr.s; tr.o.rotation = Vector3(-atan2(y0 - y1, 4.4), atan2(d0.x, d0.y), 0)
	if g.mode == "foot" and absf(fw) < 4.3 and absf(sd) < 1.5: var n = Vector2(-d.y, d.x) * (1.5 * (1.0 if sd >= 0 else -1.0) - sd); g.hero.position.x += n.x; g.hero.position.z += n.y
# ---------- правила земли
func cg(x, z) -> float: # пол района, -999 если точка не в нём
	var u = (C0.x - x - cx0) * 4.0; var v = (C0.z - z - cz0) * 4.0
	if u < 0 or v < 0 or u >= cw - 1 or v >= chh - 1: return -999.0
	var i := int(u); var j := int(v); var o = 32 + (j * cw + i) * 2; var a = CB.decode_u16(o); var b = CB.decode_u16(o + 2); var c = CB.decode_u16(o + cw * 2); var d = CB.decode_u16(o + cw * 2 + 2)
	if a == 65535 or b == 65535 or c == 65535 or d == 65535: return -999.0
	return lerpf(lerpf(a, b, u - i), lerpf(c, d, u - i), v - j) / 200.0 - 16.0 + C0.y
func csd(x, z) -> float: # расстояние до ближайшей стены или столбика, внутри минус
	var u = (C0.x - x - cx0) * 4.0; var v = (C0.z - z - cz0) * 4.0
	if u < 0 or v < 0 or u >= cw - 1 or v >= chh - 1: return 3.0
	var i := int(u); var j := int(v); var o = oS + j * cw + i
	return lerpf(lerpf(CB[o], CB[o + 1], u - i), lerpf(CB[o + cw], CB[o + cw + 1], u - i), v - j) * 0.02 - 2.0
func cpush(p: Vector2, R_: float): # толчок от препятствий района: [точка, удар] или null
	if tower:
		var q := Vector2(p.x - C0.x, p.y - C0.z); var l = maxf(q.length(), 0.01); var k = clampf(l, TR0, TR1); return [Vector2(C0.x, C0.z) + q / l * k, Vector3(q.x / l, q.y / l, k - l)] if k != l else null
	var hit = null
	for k in 4:
		var d = csd(p.x, p.y)
		if d >= R_: break
		var n := Vector2(csd(p.x + 0.3, p.y) - csd(p.x - 0.3, p.y), csd(p.x, p.y + 0.3) - csd(p.x, p.y - 0.3)); var l = n.length()
		if l < 0.02: break
		n /= l; p += n * minf(R_ - d + 0.005, 0.6); hit = Vector3(n.x, n.y, R_ - d)
	return [p, hit] if hit != null else null
func csolid(x, y, z) -> bool: # дома района для камеры
	var i := int(C0.x - x - cx0); var j := int(C0.z - z - cz0)
	if i < 0 or j < 0 or i >= tw_ or j >= th_: return false
	var t = CB[oT + j * tw_ + i]
	return t > 0 and y > C0.y - 12.0 and y < C0.y - 3.5 + (70.0 if t == 255 else t * 0.15)
const TR0 := 8.45
const TR1 := 8.95
const TY := 42.3
func fl(x, z) -> float: # высота земли
	if tower: return C0.y + TY
	var h = cg(x, z)
	if h > -900.0: return h
	var u = (x - D.x0) / 2.0; var v = (z - D.z0) / 2.0; var n = int(D.nx)
	if u < 0 or v < 0 or u >= n - 1 or v >= int(D.nz) - 1: return Y
	if absf(x - D.kiz[0] + 4.0) < 32.0 and absf(z - D.kiz[1]) < 26.0: return 0.78 if x > D.kiz[0] - 19.0 else 0.32
	if inc and cav(x, z) != null: return D.cave.y + 0.04
	var i := int(u); var j := int(v); var a = u - i; var b = v - j; var o = j * n + i
	return lerpf(lerpf(hf[o], hf[o + 1], a), lerpf(hf[o + n], hf[o + n + 1], a), b)
func kind(x, z) -> int:
	var i := int(x - D.x0); var j := int(z - D.z0)
	return ty[j * int(D.w) + i] if i >= 0 and j >= 0 and i < int(D.w) and j < int(D.h) else 16
# пещера: внутри свой пол, стены держат по радиусу прохода
var inc := false
func cav(x, z): # [ближайшая точка, радиус, номер] или null
	var L = D.cave.p; var e = L[L.size() - 1]
	if absf(x - e[0]) > 150.0 or absf(z - e[1]) > 140.0: return null
	var b = 1e9; var k = -1
	for i in range(int(D.cave.s0) - 3, L.size()):
		var d = Vector2(x - L[i][0], z - L[i][1]).length() - L[i][2]
		if d < b: b = d; k = i
	return [Vector2(L[k][0], L[k][1]), L[k][2], k] if b < 2.5 else null
func cstep(p: Vector3):
	var c = cav(p.x, p.z)
	if c == null: inc = false; return
	if inc: inc = c[2] > int(D.cave.s0) - 3
	else: inc = p.y < D.cave.y + 2.0 and c[2] >= int(D.cave.s0) - 2
func road(x, z) -> bool:
	if g.std != null and z > 1730.0 and g.std.has(x, z): return absf(z - g.std.C.z) < 4.8
	return (kind(x, z) & 15) == 1
func hard(x, z) -> bool:
	if g.std != null and z > 1730.0 and g.std.has(x, z): return g.std.ring(x - g.std.C.x, z - g.std.C.z) > 56.8
	return (kind(x, z) & 15) in [1, 2]
func inside(p) -> bool: return Geometry2D.is_point_in_polygon(p, P[0]) or Geometry2D.is_point_in_polygon(p, P[1])
func keep(p: Vector2, m) -> Variant: # держать на суше: [точка, толчок]
	if inc:
		var c = cav(p.x, p.y)
		if c != null and c[2] >= int(D.cave.s0) - 1:
			var L = D.cave.p; var b = 1e9; var q = c[0]; var r = c[1]
			for i in range(maxi(1, c[2] - 3), mini(L.size(), c[2] + 4)):
				var a0 := Vector2(L[i - 1][0], L[i - 1][1]); var a1 := Vector2(L[i][0], L[i][1]); var n = Geometry2D.get_closest_point_to_segment(p, a0, a1); var t = n.distance_to(a0) / maxf(0.01, a0.distance_to(a1)); var rr = lerpf(L[i - 1][2], L[i][2], t)
				if n.distance_to(p) - rr < b: b = n.distance_to(p) - rr; q = n; r = rr
			var d = p - q; var R_ = maxf(0.3, r - m)
			if d.length() <= R_: return null
			var u = d.normalized(); return [q + u * R_, Vector3(-u.x, -u.y, d.length() - R_)]
	var E = EG.get(Vector2i(floori(p.x / 24), floori(p.y / 24)))
	if E == null:
		if kind(p.x, p.y) < 16: return null
		E = []
		for L in P:
			for i in L.size():
				E.append([L[i], L[(i + 1) % L.size()]])
	var b = 1e9; var q = p
	for e in E:
		var c = Geometry2D.get_closest_point_to_segment(p, e[0], e[1]); var d = c.distance_squared_to(p)
		if d < b: b = d; q = c
	b = sqrt(b); var inn = inside(p)
	if inn and b >= m: return null
	var v = (p - q) if inn else (q - p)
	if v.length() < 1e-4: v = Vector2(-1000, 1420) - p
	v = v.normalized(); return [q + v * m, Vector3(v.x, v.y, m - b if inn else m + b)]
# ---------- симиты и лодка к башне
func acts() -> Array:
	var a := []
	if tower: return [["Спуститься с башни", climb.bind(false), 1]]
	if g.mode != "foot" or g.w.room != null or g.hero.position.z < 900.0: return a
	var p := Vector2(g.hero.position.x, g.hero.position.z)
	if p.distance_to(Vector2(C0.x, C0.z - 11.2)) < 3.2: a.append(["Подняться на Галатскую башню, 100 ₴", climb.bind(true), 1])
	for c in D.carts:
		if p.distance_to(Vector2(c[0], c[1])) < 2.6: a.append(["Купить симит, 20 ₴", simit, 1]); break
	if p.distance_to(Vector2(D.pier[0], D.pier[1])) < 9.0: a.append(["Лодка к Девичьей башне, 50 ₴", boat.bind(true), 1])
	if p.distance_to(Vector2(D.kiz[0] - 27.0, D.kiz[1] + 5.5)) < 9.0: a.append(["Лодка обратно на берег", boat.bind(false), 1])
	return a
func climb(to):
	if to and not g.life.pay(100): return
	g.fade(func():
		tower = to; var q = Vector2(C0.x, C0.z - (8.7 if to else 11.4)); g.hero.position = Vector3(q.x, fl(q.x, q.y), q.y); g.yaw = 0.0 if to else PI; g.hero.rotation.y = g.yaw + PI; g.sp = 0; g.first = true
		g.hint("Балкон на высоте 42 метра. Весь остров как на ладони" if to else "Площадь у Галатской башни"))
func simit():
	if not g.life.pay(20): return
	g.life.eat(12); g.play("soft1", -6); g.hint("Горячий симит с кунжутом. Приятного аппетита!")
func boat(to):
	if to and not g.life.pay(50): return
	g.fade(func():
		var q = Vector2(D.kiz[0] - 21.0, D.kiz[1] + 5.5) if to else Vector2(D.pier[0], D.pier[1])
		g.hero.position = Vector3(q.x, fl(q.x, q.y), q.y); g.yaw = -PI / 2 if to else PI / 2; g.hero.rotation.y = g.yaw + PI; g.sp = 0; g.first = true
		g.hint("Девичья башня" if to else "Ты снова на берегу"))
