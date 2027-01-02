extends Node3D
# Измаил: входы в здания, покупки, украшения
var g; var w; var S; var D; var K := {}; var room := 0; var cart := []; var deco := []; var armed := true; var stay := 0.0; var marks := []; var T := 0.0
const BAY := Vector2(39.6, -7)
const TY = preload("res://tyre.gd")
func mesh(n): return TY.gen(n) if n in ["K_TW", "K_TS", "K_Rack", "K_Dice"] else load("res://scn/p_%s.res" % n)
func setup(m):
	g = m; w = g.w; S = g.S; D = JSON.parse_string(FileAccess.get_file_as_string("res://data/iz.json")); D.KT.merge(TY.IT)
	for i in [1, 2, 3, 4]: var o := MeshInstance3D.new(); o.mesh = mesh("In%d" % i); o.visible = false; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); K[i] = o
	for q in D.PORT:
		var o := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.52; t.outer_radius = 0.60; t.rings = 32; t.ring_segments = 6; o.mesh = t; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(0.35, 0.72, 1.0, 0.85); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; o.material_override = mt; o.visibility_range_end = 60; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); marks.append(o)
		var y = 0.15 if q.i else maxf(q.y, w.floor_at(q.x, q.z)); o.position = Vector3(q.x, y + 0.05, q.z); o.visible = q.i == 0
	for k in D.ORD.size(): # товары на стендах
		var t = D.ORD[k]; var M := MeshInstance3D.new(); M.mesh = mesh("K_" + D.KT[t].m) if D.KT[t].has("m") else mesh("K_Gift"); K[2].add_child(M); var sc = float(D.KT[t].get("s", 1.0)); M.position = Vector3(D.SX[k % 3], 0.15 + 0.32, D.SZ[k / 3]); M.scale = Vector3.ONE * (0.85 if sc < 0.6 else 1.0); M.rotation.y = 0.4
	if not S.d.get("iz2", 0): # город перестроен: украшения и прицеп переезжают вместе с кварталами
		for q in S.d.get("deco", []): var p = w.mv(q.x, q.z); q.a = w.mvh(q.x, q.z, q.a); q.x = p.x; q.z = p.y
		var v = S.d.get("van"); if v is Array and v.size() > 2: var p = w.mv(v[0], v[1]); v[2] = w.mvh(v[0], v[1], v[2]); v[0] = p.x; v[1] = p.y
		S.d.iz2 = 1; S.save()
	for q in S.d.get("deco", []): put(q)
func put(q):
	var o := Node3D.new(); var M := MeshInstance3D.new(); M.mesh = mesh("K_" + D.KT[q.t].m) if D.KT[q.t].has("m") else mesh("K_Gift"); o.add_child(M); add_child(o); o.position = Vector3(q.x, q.y, q.z); o.rotation.y = q.a; q.o = o; deco.append(q); dress(q)
func dress(q): # гирлянда, шары и звезда на ёлке
	for c in q.o.get_children().slice(1): c.queue_free()
	if q.t != "tree": return
	if q.get("star"): var s := MeshInstance3D.new(); s.mesh = mesh("K_Star"); s.position.y = 1.93; s.scale = Vector3.ONE * 0.85; q.o.add_child(s)
	for k in ["ball", "gir"]:
		if not q.get(k): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var sp := SphereMesh.new(); sp.radius = 0.045 if k == "ball" else 0.016; sp.height = sp.radius * 2; sp.radial_segments = 12; sp.rings = 6; var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.roughness = 0.2; mt.metallic = 0.4
		if k == "gir": mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(2.2, 2.2, 2.2)
		sp.material = mt; mm.mesh = sp; var n = 26 if k == "ball" else 90; mm.instance_count = n; var pal = [Color("#d42a2a"), Color("#e8b23a"), Color("#2f6fd6"), Color("#c9d2dc"), Color("#1f9a55")] if k == "ball" else [Color("#ffd27a"), Color("#ff5a4a"), Color("#6ab8ff"), Color("#7dff8a")]
		for i in n: var t = float(i) / n; var y = 0.35 + 1.45 * t; var a = i * 2.4 if k == "ball" else t * TAU * 5.5; var r = 0.72 * (1 - (y - 0.25) / 1.75) + 0.02; mm.set_instance_transform(i, Transform3D(Basis(), Vector3(sin(a) * r, y, cos(a) * r))); mm.set_instance_color(i, pal[i % pal.size()])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; q.o.add_child(mi)
var tro: Node3D; var trn := -1
func trolley():
	if tro == null: tro = Node3D.new(); var o := MeshInstance3D.new(); o.mesh = mesh("Cart"); tro.add_child(o); tro.position = Vector3(0, 0, 0.92); g.hero.add_child(tro)
	tro.visible = room == 2 and cart.size() > 0
	if trn == cart.size(): return
	trn = cart.size()
	for c in tro.get_children().slice(1): c.queue_free()
	for i in mini(cart.size(), 9):
		var t = D.KT[cart[i]]; var M := MeshInstance3D.new(); M.mesh = mesh("K_" + t.m) if t.has("m") else mesh("K_Gift"); var b = M.mesh.get_aabb(); var k = 0.34 / maxf(b.size.x, maxf(b.size.y * 0.6, b.size.z)); M.scale = Vector3.ONE * k; M.position = Vector3(-0.13 + 0.26 * (i % 2), 0.48 + 0.16 * (i / 6) - b.position.y * k, -0.22 + 0.24 * (i / 2 % 3)); M.rotation.y = i * 1.3; tro.add_child(M)
func pose():
	if tro == null or not tro.visible: return
	for k in [["L", 1], ["R", -1]]: g.hero.ik("upperArm" + k[0], "foreArm" + k[0], "hand" + k[0], Vector3(k[1] * 0.2, 1.04, 0.44), Vector3(k[1], -1, -0.3))
func store():
	var L = []
	for q in deco: var c = q.duplicate(); c.erase("o"); L.append(c)
	S.d.deco = L; S.save()
func total() -> int:
	var c = 0
	for t in cart: c += int(D.KT[t].c)
	return c
func inv(t, n):
	S.d.inv[t] = int(S.d.inv.get(t, 0)) + n
	if S.d.inv[t] <= 0: S.d.inv.erase(t)
func take(q):
	inv(q.t, 1)
	for z in ["gir", "ball", "star"]:
		if q.get(z): inv(z, 1)
	deco.erase(q); g.hero.shot("Pick"); g.hd.later(0.42, func(): q.o.queue_free()); store(); g.play("soft0", -8)
func near_tree() -> Variant:
	for q in deco: if q.t == "tree" and Vector2(q.x - g.hero.position.x, q.z - g.hero.position.z).length() < 1.9 and absf(q.y - g.hero.position.y) < 2: return q
	return null
func acts() -> Array:
	var a := []; if g.mode != "foot": return a
	var p = g.hero.position
	if room == 2 and not S.d.get("sh", 0) and Vector2(p.x - 30, p.z + 3.4).length() < 2.4: a.append(["Лопата для снега, 350 ₴", func(): if g.buk.pay(350, "Лопата твоя. У сугроба нажми «Копать»"): S.d.sh = 1; S.save(), 1])
	if room == 2 and Vector2(p.x - 30, p.z + 3.4).length() < 2.4: a.append_array(g.fix.shop())
	if room == 2:
		var b = ""; var bd := 1.95
		for k in D.ORD.size(): var d = Vector2(p.x - D.SX[k % 3], p.z - D.SZ[k / 3]).length(); if d < bd: bd = d; b = D.ORD[k]
		if b != "": a.append(["В тележку: %s, %s" % [D.KT[b].n, S.money(D.KT[b].c)], func(): cart.append(b); g.hd.grab("R", g, Vector3(D.SX[D.ORD.find(b) % 3], 0.75, D.SZ[D.ORD.find(b) / 3]), 0.3, 0.15, 0.3); g.play("soft0", -10); g.hint("В тележке %d, к оплате %s" % [cart.size(), S.money(total())]), 1])
		if cart.size() and p.z > -9.8 and p.z < -3.9 and p.x > 7 and p.x < 23: a.append(["Оплатить " + S.money(total()), pay_all, 1])
		if cart.size() and b != "": a.append(["Убрать последнее", func(): cart.pop_back(); g.hint("К оплате " + S.money(total())), 0])
		return a
	if room == 4: return g.fun.kino()
	if room == 3: return a
	var t: Variant = near_tree()
	if t != null:
		for q in [["gir", "Повесить гирлянду"], ["ball", "Повесить шары"], ["star", "Поставить звезду"]]:
			if S.d.inv.get(q[0], 0) and not t.get(q[0]): a.append([q[1], func(): t[q[0]] = true; inv(q[0], -1); dress(t); store(); g.play("done", -10), 1])
	if p.x < 445 or true:
		for k in S.d.inv:
			if k in ["gir", "ball", "star", "rack", "dice"] or not D.KT.has(k): continue
			a.append(["Поставить: %s ×%d" % [D.KT[k].n, S.d.inv[k]], func(): var f = p + Vector3(sin(g.hero.rotation.y), 0, cos(g.hero.rotation.y)) * 1.3; put({"t": k, "x": f.x, "y": w.floor_at(f.x, f.z), "z": f.z, "a": g.hero.rotation.y + PI}); inv(k, -1); store(); g.hero.shot("Pick"); g.play("soft0", -6), 0])
		for q in deco:
			if Vector2(q.x - p.x, q.z - p.z).length() < 1.6: a.append(["Забрать: " + D.KT[q.t].n, take.bind(q), 0]); break
	return a
func pay_all():
	var c = total()
	if not g.menu.bank.cash_pay(c, "Покупки в магазине"): g.hint("Не хватает денег: нужно " + S.money(c)); return
	for t in cart: inv(t, 1)
	cart.clear(); S.save(); g.play("cash", -6); g.hint("Оплачено. Выйди на улицу и поставь, где хочешь")
func go(v, to):
	g.fade(func():
		room = v; g.outside(v == 0); for i in K: K[i].visible = i == v
		if v: var R = D.room[str(v)]; var z = R.get("zr"); w.room = {"y": 0.15, "r": R.r, "c": Vector3.ZERO, "grid": R, "h": 4.4 if v == 2 else 3.4 if v == 1 else 6.0, "walls": R.r}
		else: w.room = null
		for i in marks.size(): marks[i].visible = int(D.PORT[i].i) == v
		g.izm_in = Vector2(to[0], to[1]); g.hero.position = Vector3(to[0], w.floor_at(to[0], to[1]), to[1]); g.hero.rotation = Vector3(0, to[2], 0); g.yaw = to[2] + PI; g.sp = 0; g.first = true; g.play("softh0", -8); g.flakes.emitting = v == 0; g.amb())
func step(dt):
	trolley(); T += dt; var c := 9.0; var p = g.hero.position
	if g.mode != "foot" or p.x > 460 or g.buk.room: return
	for i in D.PORT.size():
		var q = D.PORT[i]; if int(q.i) != room: continue
		marks[i].scale = Vector3.ONE * (0.95 + 0.07 * sin(T * 2.6)); var d = Vector2(p.x - q.x, p.z - q.z).length(); c = minf(c, d)
		if d < 0.62 and armed and g.fadeq == null:
			armed = false
			if room == 2 and cart.size(): g.hint("Сначала оплати покупки на кассе"); return
			go(int(q.w), q.to)
	if c > 1.1: armed = true
