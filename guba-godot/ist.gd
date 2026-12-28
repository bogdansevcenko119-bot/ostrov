extends Node3D
# Стамбул: берег по нарисованному контуру, дороги, причал и касса. Здания добавим позже
const Y := 0.10
var g; var D; var P := PackedVector2Array(); var R := []; var bb := Rect2(); var kas := []
func setup(m):
	g = m
	D = JSON.parse_string(FileAccess.get_file_as_string("res://data/ist.json"))
	for q in D.poly:
		P.append(Vector2(q[0], q[1]))
	bb = Rect2(P[0], Vector2.ZERO)
	for q in P:
		bb = bb.expand(q)
	for r in D.roads:
		var L := PackedVector2Array()
		for q in r.p:
			L.append(Vector2(q[0], q[1]))
		R.append([float(r.w), L])
	var gr = mat("n_lawn", 6.0, Color(0.78, 0.86, 0.70)); var as_ = mat("n_asph", 5.0, Color(0.95, 0.95, 0.97), "n_asph_n"); var st = tile(Color("#b9b2a4"), Color("#a39b8b")); var con := StandardMaterial3D.new(); con.albedo_color = Color("#8f8b84"); con.roughness = 0.95
	flat(P, Y, st, 2.0)
	var I := PackedVector2Array()
	for q in D.inner:
		I.append(Vector2(q[0], q[1]))
	flat(I, Y + 0.03, gr, 1.0); wall(P, con)
	for i in R.size(): strip(R[i][1], R[i][0] + 2.2, Y + 0.05 + i * 0.002, st); strip(R[i][1], R[i][0], Y + 0.085 + i * 0.003, as_)
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.86, 0.86, 0.84); wm.roughness = 0.8
	for i in R.size(): dash(R[i][1], Y + 0.112, wm)
	sea(); var J := PackedVector2Array([Vector2(D.xq - 44, D.zq - 0.2), Vector2(D.xq + 44, D.zq - 0.2), Vector2(D.xq + 44, D.zq + 14), Vector2(D.xq - 44, D.zq + 14)]); flat(J, Y + 0.045, as_, 1.0)
	port(Vector3(D.xq, Y, D.zq), 1); booth(Vector3(272.5, g.w.floor_at(272.5, 726.5), 726.5), PI, "ИЗМАИЛ", "Билеты в Стамбул"); booth(Vector3(D.xq + 12.5, Y + 0.05, D.zq + 11.5), PI, "STAMBUL", "Билеты в Измаил"); lamps_()
func mat(t, s, c, n := "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://tex/%s.webp" % t); m.albedo_color = c; m.roughness = 0.95; m.uv1_scale = Vector3.ONE / s
	if n != "": m.normal_enabled = true; m.normal_texture = load("res://tex/%s.webp" % n)
	return m
func tile(a, b) -> ShaderMaterial:
	var s := Shader.new(); s.code = "shader_type spatial; uniform vec3 a : source_color; uniform vec3 b : source_color; uniform sampler2D n : repeat_enable, filter_linear_mipmap; void fragment(){ vec2 p = UV * 2.0; p.x += 0.5 * mod(floor(p.y), 2.0); vec2 f = abs(fract(p) - 0.5); vec2 w = fwidth(p); float e = 1.0 - smoothstep(0.47 - max(w.x, w.y), 0.485, max(f.x, f.y)); float k = texture(n, floor(p) * 0.137).r; vec3 c = mix(a, b, k) * (0.86 + 0.28 * texture(n, UV * 0.21).r); ALBEDO = mix(c * 0.55, c, mix(e, 0.93, clamp(max(w.x, w.y) * 1.6, 0.0, 1.0))); ROUGHNESS = 0.9; }"
	var m := ShaderMaterial.new(); m.shader = s; m.set_shader_parameter("a", a); m.set_shader_parameter("b", b); m.set_shader_parameter("n", load("res://tex/noise.png")); return m
func add(st, m): st.generate_tangents(); var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); return o
func flat(q: PackedVector2Array, y, m, _s):
	var I = Geometry2D.triangulate_polygon(q)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in q:
		st.set_normal(Vector3.UP)
		st.set_uv(k)
		st.add_vertex(Vector3(k.x, y, k.y))
	for t in range(0, I.size(), 3):
		var a = q[I[t]]; var b = q[I[t + 1]]; var c = q[I[t + 2]]
		if (b - a).cross(c - a) > 0: st.add_index(I[t]); st.add_index(I[t + 1]); st.add_index(I[t + 2])
		else: st.add_index(I[t]); st.add_index(I[t + 2]); st.add_index(I[t + 1])
	add(st, m)
func nrm(L, i) -> Vector2:
	var a = L[maxi(i - 1, 0)]
	var b = L[mini(i + 1, L.size() - 1)]
	if L[0].distance_to(L[-1]) < 0.1 and (i == 0 or i == L.size() - 1):
		a = L[L.size() - 2]
		b = L[1]
	var d = (b - a).normalized(); return Vector2(-d.y, d.x)
func strip(L: PackedVector2Array, w, y, m):
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in L.size():
		var n = nrm(L, i)
		for s in [-1.0, 1.0]: var p = L[i] + n * w * s; st.set_normal(Vector3.UP); st.set_uv(p); st.add_vertex(Vector3(p.x, y, p.y))
	for i in L.size() - 1:
		var a = i * 2
		for k in [a, a + 2, a + 1, a + 1, a + 2, a + 3]:
			st.add_index(k)
	add(st, m)
func dash(L: PackedVector2Array, y, m):
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var c = 0
	for i in range(0, L.size() - 1):
		var a = L[i]; var b = L[i].lerp(L[i + 1], 0.5); var d = (b - a).normalized(); var n = Vector2(-d.y, d.x) * 0.08; var near = false
		for r in R:
			if r[1] != L:
				for k in r[1].size() - 1:
					if Geometry2D.get_closest_point_to_segment(a, r[1][k], r[1][k + 1]).distance_to(a) < 9:
						near = true
						break
		if near: continue
		for p in [a - n, b - n, a + n, a + n, b - n, b + n]: st.set_normal(Vector3.UP); st.set_uv(p); st.add_vertex(Vector3(p.x, y, p.y))
		c += 1
	if c: add(st, m)
func wall(q, m):
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in q.size():
		var a = q[i]; var b = q[(i + 1) % q.size()]; var d = (b - a).normalized(); var n = Vector3(d.y, 0, -d.x); var l = a.distance_to(b)
		if Geometry2D.is_point_in_polygon((a + b) / 2 + Vector2(n.x, n.z) * 0.3, q): n = -n
		for k in [[a, Y, 0, 0], [b, Y, l, 0], [b, -3, l, 3], [a, Y, 0, 0], [b, -3, l, 3], [a, -3, 0, 3]]: st.set_normal(n); st.set_uv(Vector2(k[2], k[3])); st.add_vertex(Vector3(k[0].x, k[1], k[0].y))
	m = m.duplicate(); m.cull_mode = BaseMaterial3D.CULL_DISABLED; add(st, m)
	var cm := StandardMaterial3D.new(); cm.albedo_color = Color("#d8d2c4"); cm.roughness = 0.85; var s2 := SurfaceTool.new(); s2.begin(Mesh.PRIMITIVE_TRIANGLES) # каменный бортик
	for i in q.size():
		var a = q[i]
		var b = q[(i + 1) % q.size()]
		if a.y < D.zq + 1 and b.y < D.zq + 1 and absf((a.x + b.x) / 2 - D.xq) < 50:
			continue
		var l = a.distance_to(b); var bm := BoxMesh.new(); bm.size = Vector3(0.45, 0.42, l + 0.2); s2.append_from(bm, 0, Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.y - a.y)), Vector3((a.x + b.x) / 2, Y + 0.16, (a.y + b.y) / 2)))
	var o := MeshInstance3D.new(); o.mesh = s2.commit(); o.material_override = cm; add_child(o)
func sea(): # море продолжается за старой водой
	var w = null
	for o in g.outs[0].find_children("*", "MeshInstance3D", true, false):
		for s in o.mesh.get_surface_count():
			var k = o.mesh.surface_get_material(s) if o.material_override == null else o.material_override
			if k != null and (String(k.resource_name).begins_with("Water") or k.resource_path.contains("Water")):
				w = k
	if w == null: var k := StandardMaterial3D.new(); k.albedo_color = Color("#1d3a46"); k.roughness = 0.08; k.metallic = 0.2; w = k
	for q in [[-5000, 1699, 10000, 3300], [-5000, 700, 3500, 999], [1500, 1699, 2500, 0.1]]:
		var o := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(q[2], q[3]); o.mesh = p; o.material_override = w; o.position = Vector3(q[0] + q[2] / 2.0, -1.2, q[1] + q[3] / 2.0); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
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
	for i in R.size():
		var r = R[i]
		var k = 0
		for j in range(2, r[1].size() - 1, 6):
			k += 1
			var n = nrm(r[1], j) * (1.0 if k % 2 else -1.0)
			var p = r[1][j] + n * (r[0] + 1.5)
			if not road(p.x, p.y):
				L.append([p, n])
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var c := CylinderMesh.new(); c.top_radius = 0.05; c.bottom_radius = 0.10; c.height = 6.6; c.radial_segments = 10; st.append_from(c, 0, Transform3D(Basis(), Vector3(0, 3.3, 0))); var b := BoxMesh.new(); b.size = Vector3(0.06, 0.06, 1.5); st.append_from(b, 0, Transform3D(Basis(), Vector3(0, 6.55, 0.7))); b = BoxMesh.new(); b.size = Vector3(0.22, 0.09, 0.62); st.append_from(b, 0, Transform3D(Basis(), Vector3(0, 6.55, 1.5)))
	var m := StandardMaterial3D.new(); m.albedo_color = Color("#2c3036"); m.metallic = 0.5; m.roughness = 0.5; st.set_material(m); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = st.commit(); mm.instance_count = L.size()
	for i in L.size(): var p = L[i][0]; var n = -L[i][1]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(n.x, n.y)), Vector3(p.x, Y, p.y))); g.w.C.lamps.append([p.x + n.x * 1.5, p.y + n.y * 1.5]); g.w.ad(g.w.gd, p.x, p.x, p.y, p.y, 2.6, PackedFloat32Array([p.x, p.y, 0.14, 0.0, 1.0]))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; add_child(o)
# ---------- правила земли
func on(x, z) -> bool: return z > 950.0 and x < 300.0
func road(x, z) -> bool:
	var p = Vector2(x, z)
	if absf(x - D.xq) < 44 and z < D.zq + 14:
		return true
	for r in R:
		var L = r[1]
		for i in range(0, L.size() - 1):
			if absf(L[i].x - x) < 14 and absf(L[i].y - z) < 14 and Geometry2D.get_closest_point_to_segment(p, L[i], L[i + 1]).distance_to(p) < r[0]:
				return true
	return false
func keep(p: Vector2, m) -> Variant: # держать на суше: [точка, толчок]
	var b = 1e9
	var q = p
	var n = P.size()
	for i in n:
		var c = Geometry2D.get_closest_point_to_segment(p, P[i], P[(i + 1) % n])
		var d = c.distance_to(p)
		if d < b:
			b = d
			q = c
	var inn = Geometry2D.is_point_in_polygon(p, P)
	if inn and b >= m:
		return null
	var v = (p - q) if inn else (q - p)
	if v.length() < 1e-4:
		v = Vector2(-1000, 1380) - p
	v = v.normalized(); return [q + v * m, Vector3(v.x, v.y, m - b if inn else m + b)]
