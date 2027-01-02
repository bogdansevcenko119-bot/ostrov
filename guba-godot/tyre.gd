extends Node3D
# летняя и зимняя резина, багажник на крышу, авто-отдел в «ТАВРИИ В»
const IT := {"tw": {"n": "Зимняя шина", "c": 1200, "m": "TW", "r": 0.36, "s": 0.4, "h": 0.6}, "ts": {"n": "Летняя шина", "c": 950, "m": "TS", "r": 0.36, "s": 0.4, "h": 0.6}, "rack": {"n": "Багажник на крышу", "c": 3500, "m": "Rack", "r": 0.6, "s": 0.3, "h": 0.5}, "dice": {"n": "Кубики на зеркало", "c": 190, "m": "Dice", "r": 0.2, "s": 1.0, "h": 1.0}}
const ROOF := [1.436, 1.454, 1.854, 1.462, 1.456, 1.478, 1.953, 1.372, 3.80]; const RZ := [-0.42, -0.45, -0.55, -0.45, -0.45, -0.40, -0.55, -0.40, 1.6]
const WK := ["FL", "FR", "RL", "RR"]; const RN := {"w": "зимн", "s": "летн"}
const SHX := {"tw": 23.45, "ts": 24.75, "rack": 26.05, "dice": 27.25}; const SHZ := -2.35
var g; var S; var rk := []; var tr := []
static var M := {}
static func gen(n) -> Mesh:
	if M.has(n): return M[n]
	var m = null
	match n:
		"K_TW": m = tyre(0.335, 0.205, 0.215, true)
		"K_TS": m = tyre(0.335, 0.225, 0.225, false)
		"K_Rack": m = rack()
		"K_Dice":
			var D = load("res://gear.gd").cube(); m = ArrayMesh.new()
			for k in 2:
				var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.append_from(D, 0, Transform3D(Basis.from_euler(Vector3(0.2, 0.7 * k, 0)).scaled(Vector3.ONE * 3.0), Vector3(-0.08 + 0.16 * k, 0.07, 0.02 * k))); m = s.commit(m); m.surface_set_material(k, D.surface_get_material(0))
	M[n] = m; return m
static func tyre(R, ri, W, win, band := false) -> ArrayMesh: # лежит на боку, рисунок протектора вырезан в резине
	var P := []; var h = W / 2; var NA = 144 if not band else 120
	if not band: P = [[ri, -h * 0.74, 0], [ri + 0.012, -h * 0.90, 0], [lerpf(ri, R, 0.45), -h, 0], [lerpf(ri, R, 0.80), -h * 0.97, 0], [R - 0.010, -h * 0.86, 0]]
	else: P = [[R - 0.024, -h * 0.90, 0]]
	var rows = 5 if win else 4; var tw = h * 1.62
	for r in rows: # ряды блоков с канавками
		var a = -tw / 2 + tw * r / rows; var b = -tw / 2 + tw * (r + 1) / rows; var e = 0.0042; var bulge = 0.004 * pow(absf((a + b) / tw), 2.0)
		P.append([R - 0.011 - bulge, a, 9]); P.append([R - bulge, a + e, 1 + r]); P.append([R - bulge, b - e, 1 + r]); P.append([R - 0.011 - bulge, b, 9])
	if not band: P.append_array([[R - 0.010, h * 0.86, 0], [lerpf(ri, R, 0.80), h * 0.97, 0], [lerpf(ri, R, 0.45), h, 0], [ri + 0.012, h * 0.90, 0], [ri, h * 0.74, 0], [ri + 0.004, 0, 0], [ri, -h * 0.74, 0]])
	else: P.append([R - 0.024, h * 0.90, 0])
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var n = P.size(); var y0 = h if not band else 0.0
	for k in NA + 1:
		for q in P:
			var r = q[0]; var sh = 0.0
			if q[2] > 0 and q[2] < 9: # поперечные прорези: у зимней чаще и глубже
				var u = k + int(q[2]) * (3 if win else 2) + (1 if q[1] > 0 else 0)
				if win and u % 6 == 0: r -= 0.010
				elif not win and u % 9 == 0 and q[2] in [1, 4]: r -= 0.007
			var a = TAU * (k % NA) / NA + sh; s.set_smooth_group(-1); s.set_uv(Vector2(float(k) / NA * 8, q[1] * 8)); s.add_vertex(Vector3(cos(a) * r, q[1] + y0, sin(a) * r))
	for k in NA:
		for i in n - 1: var a = k * n + i; var b = a + n; for v in [a, a + 1, b, a + 1, b + 1, b]: s.add_index(v)
	s.deindex(); s.set_smooth_group(-1); s.generate_normals(); s.index(); var rb := StandardMaterial3D.new(); rb.albedo_color = Color("#17181a") if win else Color("#1d1d1e"); rb.roughness = 0.86; rb.cull_mode = BaseMaterial3D.CULL_DISABLED; var m = s.commit(); m.surface_set_material(0, rb)
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	if win: # шипы
		for k in 60:
			var a = TAU * k / 60 + 0.026; var y = y0 + tw * (0.40 if k % 4 == 0 else -0.40 if k % 4 == 2 else 0.20 if k % 4 == 1 else -0.20); var b := BoxMesh.new(); b.size = Vector3(0.005, 0.006, 0.006); t.append_from(b, 0, Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * (R - 0.0005), y, sin(a) * (R - 0.0005))))
		m = t.commit(m); var st := StandardMaterial3D.new(); st.albedo_color = Color("#c8cdd3"); st.metallic = 1.0; st.roughness = 0.3; m.surface_set_material(m.get_surface_count() - 1, st)
	if not band: # цветная полоса на новой шине: синяя зимняя, жёлтая летняя
		var c := SurfaceTool.new(); c.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 73:
			for y in [-0.005, 0.005]: var a = TAU * k / 72; c.add_vertex(Vector3(cos(a) * (R + 0.0008), y0 + y + tw / rows * (0.0 if win else 0.5), sin(a) * (R + 0.0008)))
		for k in 72: var a = k * 2; for v in [a, a + 1, a + 2, a + 1, a + 3, a + 2]: c.add_index(v)
		c.generate_normals(); m = c.commit(m); var cm := StandardMaterial3D.new(); cm.albedo_color = Color("#2f7fe0") if win else Color("#e8b41c"); cm.roughness = 0.7; cm.cull_mode = BaseMaterial3D.CULL_DISABLED; m.surface_set_material(m.get_surface_count() - 1, cm)
	return m
static func tube(s: SurfaceTool, a: Vector3, b: Vector3, r: float, fl := 1.0):
	var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = a.distance_to(b); c.radial_segments = 10; c.rings = 1; var y = (b - a).normalized(); var x = y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized(); s.append_from(c, 0, Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2))
static func rack() -> ArrayMesh: # поперечины на лапах и корзина
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-0.42, 0.42]:
		var b := BoxMesh.new(); b.size = Vector3(1.10, 0.022, 0.055); s.append_from(b, 0, Transform3D(Basis(), Vector3(0, 0.075, z)))
		for x in [-0.50, 0.50]: var f := PrismMesh.new(); f.size = Vector3(0.09, 0.12, 0.07); s.append_from(f, 0, Transform3D(Basis(Vector3.BACK, 0.0), Vector3(x, 0.015, z)))
	var m = s.commit(); var k := StandardMaterial3D.new(); k.albedo_color = Color("#b9bec5"); k.metallic = 0.9; k.roughness = 0.38; m.surface_set_material(0, k); s = SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in [0.10, 0.22]:
		var C = [Vector3(-0.56, y, -0.66), Vector3(0.56, y, -0.66), Vector3(0.56, y, 0.66), Vector3(-0.56, y, 0.66)]
		for i in 4: tube(s, C[i], C[(i + 1) % 4], 0.011)
	for i in 4: for x in [-0.56, 0.56]: var z = -0.66 + 0.44 * i; tube(s, Vector3(x, 0.10, z), Vector3(x, 0.22, z), 0.009)
	for z in [-0.66, 0.66]: for x in [-0.19, 0.19]: tube(s, Vector3(x, 0.10, z), Vector3(x, 0.22, z), 0.009)
	for i in 7: var x = -0.42 + 0.14 * i; tube(s, Vector3(x, 0.10, -0.66), Vector3(x, 0.10, 0.66), 0.008)
	m = s.commit(m); var d := StandardMaterial3D.new(); d.albedo_color = Color("#141519"); d.roughness = 0.5; d.metallic = 0.3; m.surface_set_material(1, d); return m
func mi(m, p, o := Vector3.ZERO) -> MeshInstance3D: var q := MeshInstance3D.new(); q.mesh = m; q.position = o; p.add_child(q); return q
func setup(m):
	g = m; S = g.S
	for k in ["ty", "rk", "roof"]: if not S.d.has(k): S.d[k] = {}
	if not S.d.get("dg", 0): S.d.dg = 1; S.d.inv.dice = int(S.d.inv.get("dice", 0)) + 1 # первая пара в подарок
	for i in g.cars.size():
		var c = g.cars[i]; if not S.d.ty.has(str(i)): S.d.ty[str(i)] = ["s", "s", "s", "s"]
		c.ty = S.d.ty[str(i)]; var W := []; var a = c.N.WheelFL.mesh.get_aabb(); var bm = band(c.K.rad + 0.005, minf(a.size.x * 0.86, 0.25))
		for k in WK: var o = mi(bm, c.N["Wheel" + k]); o.rotation.z = PI / 2; o.visible = false; W.append(o)
		tr.append(W); var n := Node3D.new(); c.N.cab.add_child(n); n.position = Vector3(0, ROOF[i] - 0.035, RZ[i]) if i != 2 else Vector3(0, 1.92, -0.93); S.d.rk["2"] = 1; rk.append(n); show_(i); roof(i)
	shelf()
static func band(R, W) -> Mesh: return tyre(R, 0.0, W, true, true)
func show_(i):
	var c = g.cars[i]
	for k in 4: c.N["Wheel" + WK[k]].visible = c.ty[k] != null; tr[i][k].visible = c.ty[k] == "w"
func shelf(): # стеллаж у входа: шины, багажники, кубики
	var K = g.izm.K[2]; var R := Node3D.new(); K.add_child(R); var st = load("res://gear.gd").mat("#3a4048", 0.45, 0.6); var gn = load("res://gear.gd").mat("#0c7a48", 0.6); var F = 0.15
	var bx = func(s, p, t): var o := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; o.mesh = b; o.position = p; o.material_override = t; R.add_child(o)
	for x in [22.75, 24.1, 25.4, 26.7, 27.8]: for z in [-2.05, -2.70]: bx.call(Vector3(0.05, 2.1, 0.05), Vector3(x, F + 1.05, z), st)
	for y in [0.10, 0.92]: for z in [-2.05, -2.70]: bx.call(Vector3(5.1, 0.05, 0.04), Vector3(25.27, F + y, z), st)
	bx.call(Vector3(5.1, 0.03, 0.66), Vector3(25.27, F + 1.72, -2.37), st); bx.call(Vector3(5.1, 0.42, 0.06), Vector3(25.27, F + 2.30, -2.68), gn)
	var t := Label3D.new(); t.text = "АВТО · ШИНЫ · БАГАЖНИКИ"; t.font = load("res://data/Inter-SemiBold.otf"); t.font_size = 96; t.pixel_size = 0.0030; t.position = Vector3(25.27, F + 2.30, -2.72); t.rotation.y = PI; t.outline_size = 0; t.shaded = false; R.add_child(t)
	for q in [["tw", 23.42], ["ts", 24.75]]: # шины стоят рядами на рельсах
		for y in [0.10, 0.92]:
			for k in 4: var o = mi(gen("K_" + IT[q[0]].m), R, Vector3(q[1] - 0.48 + 0.255 * k, F + y + 0.352, -2.375)); o.rotation.z = -PI / 2
	for y in [0.14, 0.96]: var o = mi(gen("K_Rack"), R, Vector3(26.05, F + y + 0.32, -2.42)); o.rotation = Vector3(-1.15, PI, 0); o.scale = Vector3(0.95, 1, 0.55)
	for k in 6: var o = mi(gen("K_Dice"), R, Vector3(27.02 + 0.24 * (k % 3), F + (0.95 if k < 3 else 1.74), -2.42)); o.scale = Vector3.ONE * 0.72; o.rotation.y = PI
	bx.call(Vector3(1.05, 0.03, 0.62), Vector3(27.25, F + 0.94, -2.375), st)
	for k in SHX: var l := Label3D.new(); l.text = "%s  %s" % [IT[k].n, S.money(IT[k].c)]; l.font = t.font; l.font_size = 40; l.pixel_size = 0.0021; l.position = Vector3(SHX[k], F + 1.72, -2.73); l.rotation.y = PI; l.modulate = Color("#ffffff"); l.outline_size = 10; l.outline_modulate = Color("#0c5c38"); l.shaded = false; R.add_child(l)
	g.izm.D.room["2"].r.append([22.6, 27.95, -2.85, -1.8])
# ---------- как резина держит дорогу: [разгон, занос и поворот, торможение]
func k(c) -> Array:
	var n = 0.0
	for q in c.ty: n += 0.25 if q == "w" else 0.0
	var p = c.o.position; if p.z > 900 and p.x < 440: return [1.0, lerpf(1.0, 0.94, n), lerpf(1.0, 0.94, n)] # в Стамбуле снега нет
	if g.w.nz(p.x, p.z): return [1.05, lerpf(1.32, 1.15, n), lerpf(1.25, 1.10, n)] if g.w.road(p.x, p.z) else [0.75, 0.55, 0.5] # сухая трасса
	var sn = 1.0 if p.x > 1600 or not g.w.road(p.x, p.z) else 0.35; sn = minf(1.0, sn + g.sm * 0.6)
	return [lerpf(lerpf(1.0, 0.74, sn), 1.0 + 0.04 * sn, n), lerpf(lerpf(1.0, 0.62, sn), 1.0 + 0.06 * sn, n), lerpf(lerpf(1.0, 0.58, sn), 1.0, n)]
func ready_(c) -> bool: return not null in c.ty
# ---------- вещи: в руках, в багажнике, на крыше
func has_(i, t) -> int: return int(S.d.inv.get(t, 0)) + S.d.tr[str(i)].count(t) + S.d.roof.get(str(i), []).count(t)
func use(i, t) -> bool:
	if S.d.inv.get(t, 0): g.izm.inv(t, -1); return true
	if t in S.d.tr[str(i)]: S.d.tr[str(i)].erase(t); g.touch.load_(i); return true
	if t in S.d.roof.get(str(i), []): S.d.roof[str(i)].erase(t); roof(i); return true
	return false
func roof(i):
	for q in rk[i].get_children(): rk[i].remove_child(q); q.queue_free()
	if not S.d.rk.get(str(i), 0): return
	if i != 2: mi(gen("K_Rack"), rk[i]) # у джипа багажник свой
	var L = S.d.roof.get(str(i), [])
	for n in L.size():
		var t = g.izm.D.KT[L[n]]; var o = mi(g.izm.mesh("K_" + t.m) if t.has("m") else g.izm.mesh("K_Gift"), rk[i]); var b = o.mesh.get_aabb(); var z = (0.60 if L[n] in ["tw", "ts"] else 0.46) / maxf(b.size.x, maxf(b.size.y, b.size.z)); o.scale = Vector3.ONE * z; o.position = Vector3(-0.27 + 0.54 * (n % 2), 0.112 - b.position.y * z + (n / 4) * 0.21, 0.32 - 0.64 * (n / 2 % 2)); o.rotation.y = n * 0.8
func acts() -> Array:
	var a := []; if g.mode != "foot": return a
	var H = g.hero.position
	if g.izm.room == 2:
		for q in SHX:
			if Vector2(H.x - SHX[q], H.z + 3.3).length() > 0.95: continue
			var add = func(n): for z in n: g.izm.cart.append(q)
			a.append(["В тележку: %s, %s" % [IT[q].n, S.money(IT[q].c)], func(): add.call(1); g.hd.grab("R", g, Vector3(SHX[q], 1.1, SHZ), 0.3, 0.15, 0.3); g.play("softh0", -10); g.hint("В тележке %d, к оплате %s. Касса слева" % [g.izm.cart.size(), S.money(g.izm.total())]), 1])
			if q in ["tw", "ts"]: a.append(["Сразу 4 шины, " + S.money(IT[q].c * 4), func(): add.call(4); g.hd.grab("R", g, Vector3(SHX[q], 1.1, SHZ), 0.3, 0.3, 0.3); g.play("softh0", -10); g.hint("Комплект в тележке, к оплате " + S.money(g.izm.total())), 1])
			if g.izm.cart.size(): a.append(["Убрать последнее", func(): g.izm.cart.pop_back(); g.hint("К оплате " + S.money(g.izm.total())), 0])
			break
		return a
	if g.w.room != null or g.fix.job != null: return a
	for q in g.izm.deco: # шину с земли можно выбросить
		if q.t in ["tw", "ts"] and Vector2(q.x - H.x, q.z - H.z).length() < 1.6: a.append(["Выбросить шину", func(): g.izm.take(q); g.izm.inv(q.t, -1); g.izm.store(); g.hint("Шина выброшена"), 0]); break
	for i in g.cars.size():
		var c = g.cars[i]; if c.o.position.distance_to(H) > 3.6: continue
		var l = (H - c.o.position).rotated(Vector3.UP, -c.o.rotation.y); var p = Vector2(l.x, l.z); var s = str(i)
		if p.distance_to(Vector2(0, 2.7)) < 1.4: # мастер у капота
			for t in ["w", "s"]:
				if c.ty.all(func(q): return q == t): continue
				var pr = 6000 if t == "w" else 5000; a.append(["Мастер: 4 %sие шины, %s" % [RN[t], S.money(pr)], func(): if g.buk.pay(pr, "Резина стоит, старую мастер забрал"): c.ty.fill(t); c.flat = -1; g.fix.save(); show_(i); S.save(); g.play("met1", -8), 0])
		for k in 4:
			if p.distance_to(g.fix.WP[k]) > 0.85: continue
			var W = Vector3(g.fix.WP[k].x * 0.7, 0.40, g.fix.WP[k].y)
			if c.ty[k] != null:
				var o = "s" if c.ty[k] == "w" else "w"; if not has_(i, "t" + o) and ready_(c): continue
				if not S.d.tl.get("jack", 0): a.append(["Снять колесо", func(): g.hint("Нужен домкрат. Он в «ТАВРИИ В», на стенде у лопат"), 0]); continue
				a.append(["Снять %sюю шину" % RN[c.ty[k]], func(): g.fix.start("Снимаю колесо…", 3.0, off_.bind(i, k, W), c.o, W), 1])
			else:
				for t in ["w", "s"]:
					if has_(i, "t" + t): a.append(["Поставить %sюю шину" % RN[t], func(): g.fix.start("Ставлю колесо…", 3.0, on_.bind(i, k, t), c.o, W), 1])
		if absf(p.x) > 0.9 and absf(p.y) < 1.15:
			if S.d.rk.get(s, 0):
				if not S.d.roof.has(s): S.d.roof[s] = []
				var L = S.d.roof[s]; var n = 0
				for t in S.d.inv:
					if t == "rack" or not g.izm.D.KT.has(t) or L.size() >= 8 or n >= 2: continue
					n += 1; a.append(["На крышу: %s ×%d" % [g.izm.D.KT[t].n, S.d.inv[t]], func(): g.izm.inv(t, -1); L.append(t); up(i), 1])
				if L.size(): a.append(["Снять с крыши: " + g.izm.D.KT[L[-1]].n, func(): g.izm.inv(L.pop_back(), 1); up(i), 0])
				elif i != 2: a.append(["Снять багажник с крыши", func(): S.d.rk[s] = 0; g.izm.inv("rack", 1); up(i), 0])
			elif S.d.inv.get("rack", 0): a.append(["Поставить багажник на крышу", func(): S.d.rk[s] = 1; g.izm.inv("rack", -1); up(i); g.play("met1", -8); g.hint("Багажник на крыше, влезет 8 вещей"), 1])
		break
	return a
func up(i): roof(i); S.save(); g.play("soft0", -6); for s in ["L", "R"]: g.hd.grab(s, rk[i], Vector3(0.5 * signf((g.hero.position - g.cars[i].o.position).rotated(Vector3.UP, -g.cars[i].o.rotation.y).x), 0.1, -0.2 if s == "L" else 0.2), 0.35, 0.25, 0.3)
func off_(i, k, W):
	var c = g.cars[i]; var t = "t" + c.ty[k]; c.ty[k] = null
	if c.flat == k: c.flat = -1
	var q = c.o.global_transform * Vector3(signf(W.x) * 1.95, 0, W.z + (0.75 if k > 1 else -0.75))
	g.izm.put({"t": t, "x": q.x, "y": g.w.floor_at(q.x, q.z), "z": q.z, "a": 0.0}); g.izm.store(); show_(i); g.hint("Снято. Шина лежит рядом: забери в багажник или выбрось")
func on_(i, k, t):
	var c = g.cars[i]
	if use(i, "t" + t): c.ty[k] = t
	show_(i); S.save(); g.hint("Все колёса на месте" if ready_(c) else "Осталось поставить: %d" % c.ty.count(null))
