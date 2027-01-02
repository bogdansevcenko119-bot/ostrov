extends Node3D
# коробка передач: рычаг в каждой машине, правая рука переключает, руль с перехватом, парктроник, кубики на зеркале
const RATIO := 13.1 # руль поворачивается на 450° в каждую сторону
const AT := [Vector3(0, 0.530, 0.22), Vector3(0, 0.530, 0.22), Vector3(0.045, 0.785, 0.125), Vector3(0, 0.530, 0.22), Vector3(0.045, 0.545, 0.125), Vector3(0, 0.713, 0.20), Vector3(0, 1.066, 0.15), Vector3(0.005, 0.645, 0.17), Vector3(0.20, 1.44, 2.20)]
const MIR := [Vector3(-0.02, 1.285, 0.375), Vector3(-0.02, 1.295, 0.37), Vector3(-0.02, 1.545, 0.31), Vector3(-0.02, 1.295, 0.37), Vector3(-0.02, 1.262, 0.215), Vector3(-0.02, 1.19, 0.435), Vector3(-0.02, 1.655, 0.475), Vector3(-0.005, 1.135, 0.20), Vector3(0.0, 2.93, 2.72)]
const MAN := [0, 1, 3] # механика, у остальных автомат
const H := 0.128
const G6 := {"1": Vector2(0.30, 0.26), "2": Vector2(0.30, -0.26), "3": Vector2(0, 0.26), "4": Vector2(0, -0.26), "5": Vector2(-0.30, 0.26), "6": Vector2(-0.30, -0.26), "R": Vector2(0.46, 0.26), "P": Vector2.ZERO, "N": Vector2.ZERO}
const AU := {"P": Vector2(0, 0.30), "R": Vector2(0, 0.12), "N": Vector2(0, -0.06), "D": Vector2(0, -0.26)}
var g; var lev := []; var act = null; var w := 0.0; var idle := 0.0; var cuba := []; var bp: AudioStreamPlayer; var bt := 0.0; var bd := 9.0; var bn := 0.0; var pv := 0.0; var lt := 0.0; var gr := 1
static func mat(c, r, m := 0.0, tx := "") -> StandardMaterial3D:
	var t := StandardMaterial3D.new(); t.albedo_color = Color(c); t.roughness = r; t.metallic = m
	if tx != "": t.albedo_texture = load("res://%s_c.png" % tx); t.normal_enabled = true; t.normal_texture = load("res://%s_n.png" % tx); t.uv1_scale = Vector3(2, 2, 2)
	return t
static func turn(L: Array, m, n := 24) -> MeshInstance3D: # тело вращения: список [радиус, высота]
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in L.size():
		for k in n + 1: var a = TAU * k / n; s.set_uv(Vector2(float(k) / n * 2, float(i) / L.size() * 2)); s.add_vertex(Vector3(cos(a) * L[i][0], L[i][1], sin(a) * L[i][0]))
	for i in L.size() - 1:
		for k in n: var a = i * (n + 1) + k; var b = a + n + 1; for v in [a, a + 1, b, a + 1, b + 1, b]: s.add_index(v)
	s.generate_normals(); s.generate_tangents(); var o := MeshInstance3D.new(); o.mesh = s.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return o
func setup(m):
	g = m; var lea = mat("#34312f", 0.62, 0.0, "hero_leather"); var chr = mat("#cfd4da", 0.22, 1.0); var red = mat("#b5121b", 0.35); var blk = mat("#101114", 0.3)
	for i in g.cars.size():
		var c = g.cars[i]; var n := Node3D.new(); c.N.cab.add_child(n); n.position = AT[i]; var man = i in MAN
		n.add_child(turn([[0.060, 0.0], [0.060, 0.007], [0.054, 0.010], [0.050, 0.010]], chr)); var boot = turn([[0.053, 0.006], [0.050, 0.020], [0.043, 0.026], [0.041, 0.036], [0.034, 0.042], [0.030, 0.052], [0.022, 0.058], [0.014, 0.072], [0.009, 0.076]], lea); n.add_child(boot)
		var r := Node3D.new(); n.add_child(r); r.add_child(turn([[0.0065, 0.03], [0.0065, 0.108]], chr, 12))
		if man: r.add_child(turn([[0.0, 0.096], [0.013, 0.098], [0.022, 0.108], [0.0255, 0.121], [0.024, 0.134], [0.018, 0.144], [0.009, 0.149], [0.0, 0.150]], lea)); r.add_child(turn([[0.011, 0.150], [0.0, 0.1505]], chr)); r.add_child(turn([[0.0135, 0.092], [0.0155, 0.096], [0.0135, 0.100]], red))
		else:
			var k = turn([[0.0, 0.094], [0.016, 0.096], [0.021, 0.106], [0.022, 0.124], [0.019, 0.140], [0.010, 0.147], [0.0, 0.148]], lea); k.scale = Vector3(0.85, 1, 1.35); r.add_child(k); var e = turn([[0.0165, 0.093], [0.0185, 0.098], [0.0165, 0.103]], chr); e.scale = Vector3(0.9, 1, 1.35); r.add_child(e); var b = turn([[0.0055, 0.1475], [0.0, 0.1495]], red, 12); r.add_child(b)
		lev.append({"r": r, "b": boot, "a": Vector2.ZERO, "n": n}); c.sel = "P"; c.sang = 0.0; cuba.append(dice(c, i)); paddles(c, i)
	bp = AudioStreamPlayer.new(); bp.bus = "Fx"; var s := AudioStreamWAV.new(); s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = 22050; var D := PackedByteArray(); var N = 1760; D.resize(N * 2)
	for q in N: var e = minf(1, minf(q / 60.0, (N - q) / 240.0)); D.encode_s16(q * 2, int((sin(q * TAU * 1180 / 22050.0) * 0.8 + sin(q * TAU * 2360 / 22050.0) * 0.2) * e * 9000))
	s.data = D; bp.stream = s; bp.volume_db = -5; add_child(bp)
# ---------- выбор передачи. Возвращает true, пока рука переключает и тяги нет
func want(c, gas, brk) -> bool:
	var v = c.vf; var s = ""
	if brk > 0 and v < 0.32 and gas <= 0: s = "R"
	elif gas > 0 and v > -0.35: s = "D"
	if s != "": idle = 0.0
	elif absf(v) < 0.05:
		idle += g.dt_
		if idle > 2.5: s = "P"
	else: idle = 0.0
	if s == "" or s == c.sel: return false
	if act == null or act.k != "lever" or act.to != s: act = {"k": "lever", "to": s, "t": -0.02 if w < 0.8 else 0.2, "d": 0.0}
	return s != "P"
func shift(c): # механика: рука идёт к рычагу на каждой передаче
	if act == null or act.k == "lever" and act.to == c.sel: act = {"k": "lever", "to": c.sel, "t": 0.0 if w < 0.8 else 0.2, "d": 0.0}
func touch_(node, f, tw := 0.0): act = {"k": "knob", "n": node, "f": f, "t": 0.0, "tw": tw, "d": 0.0, "done": false}
func out(c): c.sel = "P"; act = null; w = 0.0
func gate(i, c) -> Vector2:
	if not i in MAN: return AU.get(c.sel, Vector2.ZERO)
	return G6.get(str(gr) if c.sel == "D" else c.sel, Vector2.ZERO)
func step(dt):
	var on = g.mode == "drive"; var c = g.cars[g.ci]; var i = g.ci
	mt = maxf(0, mt - dt) if not (on and g.gas > 0.6 and mt > 0) else mt - dt * 0.35
	for k in 2: pk[k] = maxf(0, pk[k] - dt * 4.5)
	if pads.has(i): for k in 2: var h = pads[i][k]; h.rotation = Vector3.ZERO; var N = Vector3(0, -sin(0.42), cos(0.42)); var U = Vector3(0, cos(0.42), sin(0.42)); h.basis = Basis(U, (0.20 if k == 0 else -0.20) * sin(minf(1.0, pk[k] * 1.6) * PI * 0.5)) * Basis(Vector3.RIGHT, U, N)
	if on and absf(c.vf) < 0.8: mg = 1
	if on:
		if i in MAN and c.sel == "D" and g.aud.gear != gr:
			gr = g.aud.gear; shift(c)
		elif c.sel != "D": gr = 1
		if act != null:
			act.t += dt
			if act.k == "lever" and act.t > 0.24 and c.sel != act.to:
				c.sel = act.to; g.play("latchl", -17, 1.5); if act.to == "R": bt = 0.25
			elif act.k == "knob" and act.t > 0.26 and not act.done: act.done = true; act.f.call(); g.play("ui", -14, 1.3)
			if act.t > (0.62 if act.k == "lever" else 0.60): act = null
		w = move_toward(w, 1.0 if act != null else 0.0, dt / (0.20 if act != null else 0.26))
	else: act = null; w = 0.0
	for k in lev.size():
		var q = lev[k]; if g.cars[k].o.position.distance_to(g.cam.position) > 20: continue
		var t = gate(k, g.cars[k]) if not (k == i and act != null and act.k == "lever" and act.t < 0.22) else q.a
		q.a = q.a.move_toward(t, dt * 4.2); q.r.basis = Basis(Vector3.RIGHT, q.a.y) * Basis(Vector3.BACK, -q.a.x); q.b.basis = Basis(Vector3.RIGHT, q.a.y * 0.55) * Basis(Vector3.BACK, -q.a.x * 0.55)
	beep(dt, on, c); swing(dt)
# ---------- руль и лепестки
const PDL := [5, 7] # у M5 и Порше
var mg := 1; var mt := 0.0; var pk := [0.0, 0.0]; var pads := {}
const TURN := 3.49 # руль крутится на 200° в каждую сторону
func vis(c) -> float: # на парковке до упора, на скорости меньше, но движение всегда видно
	var a = c.sang / RATIO / 0.62; return signf(a) * minf(1.0, pow(absf(a), 0.8)) * (TURN - 0.42) + c.wheel * 0.42
func manual() -> bool: return g.mode == "drive" and g.ci in PDL and g.cars[g.ci].sel == "D" and (g.opt("pm", false) or mt > 0)
func paddle(d):
	if not g.ci in PDL:
		g.hint("Лепестки есть у M5 и Порше"); return
	pk[0 if d < 0 else 1] = 1.0; g.play("latchl", -13, 1.9)
	if not manual(): mg = clampi(g.aud.gear, 1, 6)
	mt = 7.0; var v = absf(g.cars[g.ci].vf); var n = clampi(mg + d, 1, 6)
	if d < 0 and v > tg(n) * 1.12: g.hint("Слишком быстро для %d передачи" % n); return
	if n != mg: mg = n; if d > 0 and g.gas > 0.5: g.play("bang", -17, randf_range(1.7, 2.2))
func tg(n) -> float: return g.aud.TOP[n] * g.cars[g.ci].K.top * g.fix.top(g.cars[g.ci]) / 80.0 if n < 6 else 999.0
func pull(c) -> float: # тяга на выбранной передаче
	if not manual() or c != g.cars[g.ci]: return 1.0
	var v = absf(c.vf)
	if v > tg(mg): return 0.0
	return [1.0, 1.28, 1.18, 1.10, 1.02, 0.94, 0.86][mg] * lerpf(0.40, 1.0, smoothstep(0.0, 0.55, v / tg(mg)) if mg > 1 else 1.0)
func paddles(c, i): # пластины за рулём
	var W = c.N.SteeringWheel; if W == null or not i in PDL: return
	var U = Vector3(0, cos(0.42), sin(0.42)); var N = Vector3(0, -sin(0.42), cos(0.42)); var L := []; var al = mat("#b9bfc7", 0.30, 0.9); var bk = mat("#0d0e10", 0.45)
	for s in [1.0, -1.0]:
		var h := Node3D.new(); W.add_child(h); h.transform = Transform3D(Basis(Vector3.RIGHT, U, N), Vector3(s * 0.060, 0, 0) + U * 0.022 + N * 0.034); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var P := [[0.0, 0.020, -0.018], [0.030, 0.034, -0.020], [0.062, 0.052, -0.026], [0.082, 0.050, -0.040], [0.088, 0.030, -0.046]]
		for z in 2:
			for k in P.size():
				for e in 2: st.set_uv(Vector2(k, e)); st.add_vertex(Vector3(s * P[k][0], P[k][1 + e], 0.012 * pow(k / 4.0, 2) * -1.0 + z * 0.003))
		var n = P.size() * 2
		for z in 2:
			for k in P.size() - 1: var a = z * n + k * 2; for q in [a, a + 1, a + 2, a + 1, a + 3, a + 2]: st.add_index(q)
		for k in P.size() - 1: for e in 2: var a = k * 2 + e; for q in [a, a + 2, a + n, a + 2, a + n + 2, a + n]: st.add_index(q)
		st.generate_normals(); var o := MeshInstance3D.new(); o.mesh = st.commit(); var m = (al if i == 5 else bk).duplicate(); m.cull_mode = BaseMaterial3D.CULL_DISABLED; o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; h.add_child(o)
		var t := Label3D.new(); t.text = "−" if s > 0 else "+"; t.font = g.ui.f; t.font_size = 64; t.pixel_size = 0.00020; t.position = Vector3(s * 0.066, 0.034, -0.0055); t.rotation.y = PI; t.modulate = Color("#1a1c20") if i == 5 else Color("#e8ecf2"); t.outline_size = 0; h.add_child(t); L.append(h)
	pads[i] = L
func knob(i) -> Vector3: return lev[i].r.global_transform * Vector3(0, H, 0)
# ---------- парктроник
func back(c) -> float: # метры до препятствия сзади
	var o = c.o; var n = sin(o.rotation.y); var k = cos(o.rotation.y); var s = 0.0
	while s < 2.6:
		for x in [-0.75, 0.0, 0.75]:
			var z = -2.62 - s; var p := Vector2(o.position.x + n * z + k * x, o.position.z + k * z - n * x)
			if g.w.push(p, 0.10)[1] != null or absf(g.w.floor_at(p.x, p.y) - o.position.y) > 0.75 + s * 0.3: return s
			for q in g.cars:
				if q != c:
					var l = (Vector3(p.x, 0, p.y) - Vector3(q.o.position.x, 0, q.o.position.z)).rotated(Vector3.UP, -q.o.rotation.y)
					if absf(l.x) < 1.0 and absf(l.z) < 2.55: return s
			for t in g.life.npc: if t.o.visible and t.p.distance_to(p) < 1.3: return s
			for t in g.peds.ps: if not t.gone and Vector2(t.o.position.x, t.o.position.z).distance_to(p) < 0.4: return s
		s += 0.13
	return 9.0
func beep(dt, on, c):
	if not on or c.sel != "R" or not g.opt("park", true): bd = 9.0; return
	bn -= dt
	if bn < 0: bn = 0.12; bd = back(c)
	bt -= dt
	if bt <= 0:
		bt = 1.1 if bd > 2.5 else clampf(0.10 + (bd - 0.30) * 0.34, 0.08, 0.8); bp.volume_db = -14.0 if bd > 2.5 else -6.0; bp.pitch_scale = 0.8 if bd > 2.5 else 1.0; bp.play()
# ---------- пушистые кубики
static var dm = null
static func cube() -> ArrayMesh: # скруглённый кубик, 9 слоёв ворса
	if dm != null: return dm
	var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var n = 6
	for l in 9:
		for f in 6:
			var b := Basis.from_euler([Vector3.ZERO, Vector3(PI / 2, 0, 0), Vector3(PI, 0, 0), Vector3(-PI / 2, 0, 0), Vector3(0, PI / 2, 0), Vector3(0, -PI / 2, 0)][f]); var o = P.size()
			for y in n + 1:
				for x in n + 1:
					var q = b * Vector3(x * 2.0 / n - 1, y * 2.0 / n - 1, 1); var r = q.normalized(); var e = pow(pow(absf(q.x), 6) + pow(absf(q.y), 6) + pow(absf(q.z), 6), 1 / 6.0); P.append(q / e * 0.021); N.append((r * 0.5 + q / e * 0.5).normalized()); U.append(Vector2(float(x) / n, float(y) / n)); C.append(Color(l / 8.0, f / 6.0, 0))
			for y in n:
				for x in n: var a = o + y * (n + 1) + x; I.append_array([a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[0] = P; A[1] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_INDEX] = I; dm = ArrayMesh.new(); dm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	var s := Shader.new(); s.code = """shader_type spatial; render_mode cull_disabled, diffuse_burley, specular_disabled;
varying flat float fc; varying float l;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float pip(vec2 u, vec2 c) { return step(length(u - c), 0.105); }
void vertex() { l = COLOR.r; fc = floor(COLOR.g * 6.0 + 0.5); VERTEX += NORMAL * l * 0.0042; VERTEX.y -= l * l * 0.0010; }
void fragment() {
	vec2 q = UV * 46.0 + vec2(fc * 13.0); vec2 c = floor(q); float r = h2(c); vec2 d = fract(q) - 0.5 + (vec2(h2(c + 3.1), h2(c + 7.7)) - 0.5) * 0.5;
	if (l > 0.01 && (r < l * 0.86 || length(d) > 0.62 - 0.36 * l)) { discard; }
	float n = fc + 1.0; float p = 0.0; vec2 u = UV;
	if (mod(n, 2.0) > 0.5) { p = max(p, pip(u, vec2(0.5))); }
	if (n > 1.5) { p = max(p, max(pip(u, vec2(0.25)), pip(u, vec2(0.75)))); }
	if (n > 3.5) { p = max(p, max(pip(u, vec2(0.25, 0.75)), pip(u, vec2(0.75, 0.25)))); }
	if (n > 5.5) { p = max(p, max(pip(u, vec2(0.25, 0.5)), pip(u, vec2(0.75, 0.5)))); }
	vec3 k = mix(vec3(0.62, 0.012, 0.020), vec3(0.012), p); ALBEDO = k * mix(0.42, 1.12, l) * (0.82 + 0.36 * r); ROUGHNESS = 1.0;
}"""
	var m := ShaderMaterial.new(); m.shader = s; dm.surface_set_material(0, m); return dm
func dice(c, i) -> Dictionary:
	var n := Node3D.new(); c.N.cab.add_child(n); n.position = MIR[i]; n.scale = Vector3.ONE * 0.74; var D := []; var st = mat("#e9e4dc", 0.9)
	for k in 2:
		var L = [0.085, 0.112][k]; var a := Node3D.new(); n.add_child(a); a.position.x = [0.004, -0.004][k]; var s := MeshInstance3D.new(); var y := CylinderMesh.new(); y.top_radius = 0.0009; y.bottom_radius = 0.0009; y.height = L; y.radial_segments = 5; y.rings = 1; s.mesh = y; s.material_override = st; s.position.y = -L / 2; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(s)
		var o := MeshInstance3D.new(); o.mesh = cube(); o.position.y = -L - 0.019; o.rotation = [Vector3(0.5, 0.6, 0.35), Vector3(-0.4, 0.2, -0.5)][k]; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(o); D.append({"n": a, "L": L + 0.02, "a": Vector2.ZERO, "v": Vector2.ZERO, "r": [0.17, -0.15][k], "s": 0.0})
	n.visible = false; return {"n": n, "d": D}
func swing(dt): # маятник от разгона, торможения и поворотов
	var c = g.cars[g.ci]; var ac = clampf((c.vf - pv) / maxf(dt, 0.001), -12, 12); pv = c.vf; var la = clampf(c.yaw * c.vf, -9, 9); var inn = g.mode == "drive" and g.view == 1
	for i in cuba.size():
		var q = cuba[i]; q.n.visible = g.S.d.get("dice", {}).get(str(i), 0) > 0 and g.cars[i].o.position.distance_to(g.cam.position) < 14
		if not q.n.visible: continue
		var me = i == g.ci and g.mode == "drive"; var j = 0.35 * sin(g.T * 31.0) * clampf(absf(c.vf) / 25, 0, 1) if me else 0.0
		for e in q.d:
			for z in 2: # два подшага, чтобы не разносило
				var h = dt * 0.5; var f = Vector2(-la * 0.55 + j, -ac * 0.45 + j) / e.L if me else Vector2.ZERO; e.v += (-9.81 / e.L * e.a + f - e.v * 2.4) * h; e.a += e.v * h
			if e.a.length() > 0.55: e.a = e.a.normalized() * 0.55; e.v *= 0.4
			e.n.rotation = Vector3(-e.a.y, e.a.x * 0.8 + sin(g.T * 0.7 + e.L * 50) * 0.12, e.r + e.a.x)
func acts() -> Array:
	var a := []; var S = g.S
	if g.mode != "drive" or absf(g.cars[g.ci].vf) > 0.5: return a
	var k = str(g.ci); if not S.d.has("dice"): S.d.dice = {}
	if S.d.dice.get(k, 0): a.append(["Снять кубики", func(): touch_(cuba[g.ci].n, func(): S.d.dice[k] = 0; g.izm.inv("dice", 1); S.save()), 0])
	elif S.d.inv.get("dice", 0): a.append(["Повесить кубики", func(): touch_(cuba[g.ci].n, func(): S.d.dice[k] = 1; g.izm.inv("dice", -1); S.save(); g.hint("Кубики на зеркале")), 0])
	return a
