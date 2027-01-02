extends Node3D
# автосалон: здание у восточного выезда, чекпоинт у входа, внутри зал с машинами на подиумах
# машины больше не стоят в городе сами: купил в салоне, тогда она твоя (S.d.own)
const H0 := 0.338; const O := Vector2(299.0, 221.0) # куда смотрит фасад и где центр здания
const C := Vector3(-2600, -80, 0) # зал спрятан под землёй далеко от карты
const RW := 24.0; const RD := 13.5; const RH := 6.4
# класс, цена, л.с., масса, привод (a полный, r задний, f передний), до 100 км/ч, макс. км/ч, снег 0..1, рассказ
const SP := [["Седан", 145000, 184, 1540, "f", 15.3, 118, 0.55, "Простой и недорогой. С него удобно начать"], ["Купе", 2450000, 510, 1680, "a", 8.1, 160, 0.72, "Быстрое купе на каждый день"], ["Внедорожник", 690000, 249, 2280, "a", 18.1, 109, 1.0, "Высокий и тяжёлый, снег ему не страшен. Сюда ставится отвал"], ["Спортседан", 1850000, 450, 1790, "r", 9.7, 153, 0.45, "Задний привод: любит скользить"], ["Спорткар", 3900000, 620, 1510, "r", 8.1, 166, 0.35, "Лёгкий и злой, на снегу с ним осторожно"], ["Бизнес-класс", 6400000, 727, 2440, "a", 5.6, 197, 0.78, "Самый быстрый седан в городе"], ["Премиум-внедорожник", 7800000, 585, 2560, "a", 7.6, 156, 0.95, "Дорогой, мощный и едет везде"], ["Гоночный", 12500000, 525, 1450, "r", 5.5, 197, 0.25, "Создан для Нюрбургринга"]]
const DR := {"a": "полный", "r": "задний", "f": "передний"}
const ST := [Vector3(-17, -6.2, 0.55), Vector3(-6, -6.6, 0.45), Vector3(6, -6.6, -0.45), Vector3(17, -6.2, -0.55), Vector3(-17.2, 4.4, 0.9), Vector3(-7.2, 3.4, 0.7), Vector3(7.2, 3.4, -0.7), Vector3(17.2, 4.4, -0.9)] # место и поворот машины в зале
const ORD := [0, 2, 3, 1, 5, 6, 4, 7] # кто где стоит
var g; var w; var S; var hall: Node3D; var inn := false; var wy := 35.0; var cur := -1; var box: PanelContainer; var tx := {}; var sure := -1; var st_ := 0.0; var spt := []
static func loc(x, z) -> Vector2: var a = x - O.x; var b = z - O.y; return Vector2(a * cos(H0) - b * sin(H0), a * sin(H0) + b * cos(H0)) # вправо по фасаду, вперёд к дороге
static func inb(x, z) -> bool: # тут не растут деревья
	if absf(x - O.x) > 46 or absf(z - O.y) > 46: return false
	var q = loc(x, z); return absf(q.x) < 20.5 and q.y > -12 and q.y < 33.5 or absf(q.x) < 7 and q.y > 30 and q.y < 42
static func wl(a, b) -> Vector2: return Vector2(O.x + a * cos(H0) + b * sin(H0), O.y - a * sin(H0) + b * cos(H0))
func own() -> Array: return S.d.get("own", [])
func has_(i) -> bool: return own().any(func(q): return int(q) == i)
func setup(m):
	g = m; w = g.w; S = g.S
	if not S.d.has("own"): S.d.own = []
	wy = 31.0
	while wy < 48.0 and not w.road(wl(0, wy).x, wl(0, wy).y): wy += 0.25 # где начинается улица
	for k in w.gd.keys(): # столбики столкновений от убранных деревьев
		var A = w.gd[k]; if A.any(func(e): return e[4] > 0.5 and inb(e[0], e[1]) and w.floor_at(e[0], e[1]) < 1.0): w.gd[k] = A.filter(func(e): return not (e[4] > 0.5 and inb(e[0], e[1])))
	for k in w.gs.keys():
		if w.gs[k].any(func(e): return e[2] < 1.0 and e[3] < 1.0 and inb(e[0], e[1])): w.gs[k] = w.gs[k].filter(func(e): return not (e[2] < 1.0 and e[3] < 1.0 and inb(e[0], e[1])))
	for i in 8: var k = g.cars[i].K; k.drv = SP[i][4]; k.yr = clampf(pow(1750.0 / SP[i][3], 0.6), 0.75, 1.15) # тяжёлая машина поворачивает ленивее
	w.sal = self; house(); room_(); panel_(); cars_()
	g.ckp.add({"k": "sal", "t": "sal", "p": wl(0, 11.6), "n": "Автосалон", "c": wl(0, 11.6), "R": 1.3}); var p = wl(0, 0); g.menu.poi.p.append(["Автосалон", p.x, p.y, "car", "#ff9f0a", "", 0])
# ---------- площадка и здание
func fl(x, z) -> Variant:
	if absf(x - O.x) > 46 or absf(z - O.y) > 46: return null
	var q = loc(x, z)
	if absf(q.x) < 18.2 and q.y > 8.8 and q.y < 31.4: return 0.24
	if absf(q.x) < 4.8 and q.y >= 31.4 and q.y < wy + 0.3: return lerpf(0.02, 0.24, clampf((wy - q.y) / 2.4, 0, 1))
	return null
func road(x, z) -> bool: return fl(x, z) != null
func bx(st: SurfaceTool, s: Vector3, o: Vector3): var b := BoxMesh.new(); b.size = s; st.append_from(b, 0, Transform3D(Basis(), o))
func mt(c, r := 0.6, me := 0.0, e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(c); m.roughness = r; m.metallic = me; m.metallic_specular = 0.5
	if e > 0: m.emission_enabled = true; m.emission = Color(c); m.emission_energy_multiplier = e
	return m
func mk(par: Node3D, L: Array, m, sh := true) -> MeshInstance3D: # L: [размер, место]
	var st := SurfaceTool.new(); for q in L: bx(st, q[0], q[1])
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; par.add_child(o); return o
func txt(par: Node3D, t: String, p: Vector3, size: float, c := Color.WHITE, ry := 0.0, bill := false) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = g.ui.f; l.font_size = 128; l.pixel_size = size / 128.0; l.modulate = c; l.outline_size = 0; l.shaded = false; l.position = p; l.rotation.y = ry; l.double_sided = false
	if bill: l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	par.add_child(l); return l
func house():
	var h := Node3D.new(); h.position = Vector3(O.x, 0.2, O.y); h.rotation.y = H0; add_child(h); var gl := mt("#0d1a24", 0.04); gl.metallic_specular = 0.9; glm.append(gl); var dk := mt("#1c1f24", 0.45, 0.3); var wh := mt("#aeb4b9", 0.6); var V := []; var z0 := 9.0
	mk(h, [[Vector3(34, 0.5, 18), Vector3(0, 0.15, 0)]], mt("#4b4f55", 0.9)); mk(h, [[Vector3(33.4, 5.6, 17.4), Vector3(0, 3.0, 0)]], gl)
	mk(h, [[Vector3(34.6, 1.7, 18.8), Vector3(0, 6.6, 0.1)], [Vector3(0.7, 6.0, 18.2), Vector3(-17.0, 3.0, 0)], [Vector3(0.7, 6.0, 18.2), Vector3(17.0, 3.0, 0)], [Vector3(34, 6.0, 0.5), Vector3(0, 3.0, -8.9)]], dk)
	for i in 12: var x = -15.4 + i * 2.8; if absf(x) > 2.0: V.append([Vector3(0.10, 5.6, 0.14), Vector3(x, 3.0, 8.76)])
	V.append([Vector3(33.4, 0.10, 0.14), Vector3(0, 3.7, 8.76)]); mk(h, V, mt("#9aa3ab", 0.35, 0.7))
	mk(h, [[Vector3(5.6, 0.45, 3.2), Vector3(0, 4.55, 10.2)], [Vector3(0.4, 4.6, 0.4), Vector3(-2.5, 2.3, 11.5)], [Vector3(0.4, 4.6, 0.4), Vector3(2.5, 2.3, 11.5)]], wh); mk(h, [[Vector3(3.6, 3.3, 0.08), Vector3(0, 1.95, 8.80)]], mt("#3d5566", 0.06, 0.2, 0.25), false); mk(h, [[Vector3(0.08, 3.3, 0.14), Vector3(-1.8, 1.95, 8.84)], [Vector3(0.08, 3.3, 0.14), Vector3(0, 1.95, 8.84)], [Vector3(0.08, 3.3, 0.14), Vector3(1.8, 1.95, 8.84)], [Vector3(3.68, 0.1, 0.14), Vector3(0, 3.6, 8.84)]], dk)
	mk(h, [[Vector3(34.0, 0.06, 0.06), Vector3(0, 5.78, 9.54)], [Vector3(5.5, 0.05, 0.05), Vector3(0, 4.34, 11.8)]], mt("#ffb54a", 0.4, 0.0, 2.2), false); mk(h, [[Vector3(34.2, 0.16, 18.4), Vector3(0, 7.52, 0.1)]], load("res://gen/m/51.res"))
	txt(h, "ONYX AUTO", Vector3(0, 6.62, 9.53), 1.35); txt(h, "АВТОСАЛОН", Vector3(-12.6, 6.62, 9.53), 0.55, Color("#ffc06a")); txt(h, "НОВЫЕ АВТО", Vector3(12.6, 6.62, 9.53), 0.55, Color("#ffc06a"))
	var c0 = wl(0, 0); w.ob(w.gs, PackedFloat32Array([c0.x, c0.y, 17.3, 9.2, cos(H0), sin(H0), 1.0]), 2.6); w.ob(w.gb, PackedFloat32Array([c0.x, c0.y, 17.4, 9.3, cos(H0), sin(H0), -1.0, 7.8]), 0.5)
	for x in [-2.5, 2.5]: var q = wl(x, 11.5); w.ad(w.gd, q.x, q.x, q.y, q.y, 2.6, PackedFloat32Array([q.x, q.y, 0.3, 0.0, 1.0]))
	# асфальт, заезд и разметка
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ps := SurfaceTool.new(); ps.begin(Mesh.PRIMITIVE_TRIANGLES); var sn := SurfaceTool.new(); sn.begin(Mesh.PRIMITIVE_TRIANGLES); var k := 0.25
	quad(st, -18, 8.8, 18, 31.4, 0.245, 0.245, k); quad(st, -4.8, 31.4, 4.8, wy - 2.4, 0.245, 0.245, k); quad(st, -4.8, wy - 2.4, 4.8, wy + 0.2, 0.245, 0.02, k)
	for i in 6:
		for s in [-1, 1]: var x = s * (5.4 + i * 2.5); if absf(x) < 17.8: quad(ps, x - 0.05, 22.0, x + 0.05, 27.6, 0.252, 0.252, 1.0)
	for e in [[-19.4, 8, -18, 32.6], [18, 8, 19.4, 32.6], [-18, 31.4, -5.0, 32.8], [5.0, 31.4, 18, 32.8]]: quad(sn, e[0], e[1], e[2], e[3], 0.34, 0.34, 0.33)
	done_(st, load("res://gen/m/77.res")); done_(ps, mt("#d9dbdd", 0.9)); done_(sn, load("res://gen/m/51.res")); var q1 = wl(-14, 20); var q2 = wl(14, 20); g.w.C.lamps.append([q1.x, q1.y, 6.8]); g.w.C.lamps.append([q2.x, q2.y, 6.8])
	mk(h, [[Vector3(0.14, 6.8, 0.14), Vector3(-14, 3.4, 20)], [Vector3(0.14, 6.8, 0.14), Vector3(14, 3.4, 20)], [Vector3(0.9, 0.12, 0.4), Vector3(-13.7, 6.8, 20)], [Vector3(0.9, 0.12, 0.4), Vector3(13.7, 6.8, 20)]], dk)
	for x in [-14, 14]: var q = wl(x, 20); w.ad(w.gd, q.x, q.x, q.y, q.y, 2.6, PackedFloat32Array([q.x, q.y, 0.12, 0.0, 1.0]))
func quad(st, x0, z0, x1, z1, y0, y1, k):
	var V := []
	for q in [[x0, z0, y0], [x1, z0, y0], [x1, z1, y1], [x0, z1, y1]]: var p = wl(q[0], q[1]); V.append(Vector3(p.x, q[2], p.y))
	for i in [0, 1, 2, 0, 2, 3]: st.set_normal(Vector3.UP); st.set_color(Color.WHITE); st.set_uv(Vector2(V[i].x, -V[i].z) * k); st.add_vertex(V[i])
func done_(st, m): st.generate_tangents(); var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
# ---------- зал
func room_():
	hall = Node3D.new(); hall.position = C; hall.visible = false; add_child(hall); var fl_ := mt("#d9d2c6", 0.2); fl_.metallic_specular = 0.5; fl_.albedo_texture = load("res://tex/i_pnt.webp"); fl_.uv1_triplanar = true; fl_.uv1_scale = Vector3(0.22, 0.22, 0.22); var dark := mt("#22262c", 0.5); var wall := mt("#e4e0d8", 0.8); wall.albedo_texture = load("res://tex/c_mar.webp"); wall.uv1_triplanar = true; wall.uv1_scale = Vector3(0.3, 0.3, 0.3); var gr := []; var pod := mt("#2b3037", 0.25, 0.2)
	for i in 6:
		for j in 3: mk(hall, [[Vector3(8.0, 0.1, 9.0), Vector3(-20 + i * 8, -0.05, -9 + j * 9)]], fl_, false) # пол плитами, чтобы света хватало каждой
	for i in 25: gr.append([Vector3(0.018, 0.004, 27), Vector3(-24 + i * 2.0, 0.001, 0)])
	for i in 14: gr.append([Vector3(48, 0.004, 0.018), Vector3(0, 0.001, -13 + i * 2.0)])
	mk(hall, gr, mt("#57534c", 0.8), false)
	mk(hall, [[Vector3(49, RH, 0.4), Vector3(0, RH / 2, -RD - 0.2)], [Vector3(0.4, RH, 28), Vector3(-RW - 0.2, RH / 2, 0)], [Vector3(0.4, RH, 28), Vector3(RW + 0.2, RH / 2, 0)]], wall); mk(hall, [[Vector3(49, 0.3, 28), Vector3(0, RH + 0.15, 0)], [Vector3(49, 1.0, 0.4), Vector3(0, RH - 0.5, RD + 0.2)], [Vector3(49, 0.25, 0.4), Vector3(0, 0.12, RD + 0.2)]], dark)
	var V := []; for i in 17: V.append([Vector3(0.12, RH, 0.2), Vector3(-24 + i * 3, RH / 2, RD)])
	V.append([Vector3(48, 0.1, 0.2), Vector3(0, 3.2, RD)]); mk(hall, V, mt("#8d969e", 0.35, 0.7)); var sky := mt("#cfe4f6", 0.3, 0.0, 1.15); mk(hall, [[Vector3(48, RH, 0.05), Vector3(0, RH / 2, RD + 0.35)]], sky)
	var A := []; var B := []
	for i in 5: A.append([Vector3(7.2, 0.06, 0.22), Vector3(-18 + i * 9, RH - 0.03, -5)]); A.append([Vector3(7.2, 0.06, 0.22), Vector3(-18 + i * 9, RH - 0.03, 4)])
	for i in 9: B.append([Vector3(0.05, 0.05, 24), Vector3(-22 + i * 5.5, RH - 0.02, 0)])
	mk(hall, A, mt("#ffffff", 0.4, 0.0, 3.2), false); mk(hall, B, mt("#3a4048", 0.5), false); mk(hall, [[Vector3(16, 3.1, 0.12), Vector3(0, 3.0, -RD + 0.12)]], dark); txt(hall, "ONYX AUTO", Vector3(0, 3.5, -RD + 0.2), 1.25); txt(hall, "Выбирай. Покупай. Поезжай.", Vector3(0, 2.35, -RD + 0.2), 0.42, Color("#ffc06a"))
	mk(hall, [[Vector3(5.2, 1.05, 1.1), Vector3(0, 0.52, -11.0)], [Vector3(5.5, 0.07, 1.35), Vector3(0, 1.08, -11.0)]], mt("#8a5a34", 0.45)); mk(hall, [[Vector3(5.2, 0.04, 0.04), Vector3(0, 0.95, -10.43)]], mt("#ffb54a", 0.4, 0.0, 2.5), false)
	for i in 8:
		var q = ST[i]; var c := CylinderMesh.new(); c.top_radius = 3.0; c.bottom_radius = 3.06; c.height = 0.08; c.radial_segments = 56; var o := MeshInstance3D.new(); o.mesh = c; o.material_override = pod; o.position = Vector3(q.x, 0.04, q.y); hall.add_child(o); var t := TorusMesh.new(); t.inner_radius = 3.0; t.outer_radius = 3.07; t.rings = 56; t.ring_segments = 6; o = MeshInstance3D.new(); o.mesh = t; o.material_override = mt("#ffb54a", 0.4, 0.0, 1.8); o.position = Vector3(q.x, 0.07, q.y); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; hall.add_child(o)
		var l := SpotLight3D.new(); l.position = Vector3(q.x + signf(-q.x) * 1.2, RH - 0.2, q.y + 1.6); l.spot_range = 9.5; l.spot_angle = 42; l.light_energy = 3.4; l.light_color = Color("#fff4e2"); l.shadow_enabled = false; hall.add_child(l); l.look_at_from_position(l.position, Vector3(q.x, 0.4, q.y), Vector3.FORWARD); spt.append(l)
		var k = ORD[i]; var s := txt(hall, "", Vector3(q.x, 0.735, q.y + 3.05), 0.125, Color("#22262c")); s.rotation.x = -PI / 2 + 0.35; s.line_spacing = -14; s.name = "tag%d" % k; mk(hall, [[Vector3(0.06, 0.66, 0.06), Vector3(q.x, 0.33, q.y + 3.0)]], mt("#3a4048", 0.4, 0.6)); var pl := mk(hall, [[Vector3(1.16, 0.03, 0.46), Vector3.ZERO]], mt("#eef1f4", 0.4)); pl.position = Vector3(q.x, 0.70, q.y + 3.05); pl.rotation.x = 0.35
	for x in [-15.0, 0.0, 15.0]: var l := OmniLight3D.new(); l.position = Vector3(x, 4.6, 0); l.omni_range = 17; l.light_energy = 1.5; l.omni_attenuation = 0.9; l.light_color = Color("#fff3e0"); hall.add_child(l)
	var r := ReflectionProbe.new(); r.size = Vector3(49, RH + 0.6, 28); r.position = Vector3(0, RH / 2, 0); r.origin_offset = Vector3(0, -1.2, 0); r.interior = true; r.box_projection = true; r.update_mode = ReflectionProbe.UPDATE_ONCE; r.ambient_mode = ReflectionProbe.AMBIENT_COLOR; r.ambient_color = Color("#d2c9bb"); r.ambient_color_energy = 0.5; r.max_distance = 60; hall.add_child(r)
	var e = g.ckp.ring(Vector2(C.x, C.z + 11.6), Color("#5fd98a"), 0.9, "Выход"); remove_child(e) if e.get_parent() == self else null; e.reparent(hall); e.position = Vector3(0, 0.02, 11.6)
func cars_(): # непроданные машины стоят в зале
	for i in 8:
		var c = g.cars[i]; c.own = has_(i)
		if c.own: continue
		var q = ST[ORD.find(i)]; c.o.position = C + Vector3(q.x, 0.08, q.y); c.o.rotation = Vector3(0, q.z, 0); c.vf = 0.0; c.vl = 0.0; c.snow = 0.0; c.dirt = 0.0; c.low = 0.0; c.gs = 0.0; c.gw = 0.0; c.ga = 0.0; c.gy = C.y + 0.08; c.o.visible = inn; g.paint_(c)
	for i in 8: var l = hall.get_node("tag%d" % i); l.text = "ПРОДАНО" if has_(i) else "%s\n%s" % [g.cars[i].K.n, S.money(SP[i][1])]
# ---------- вход и выход
func enter():
	if inn: return
	if g.mode == "drive":
		var c = g.cars[g.ci]; c.vf = 0.0; var p = wl(-9.0, 18.0); g.fade(func(): g.hero.one = null; g.reparent_(g.hero, g); g.hero.scale = Vector3.ONE; g.gbx.out(c); g.mode = "foot"; c.vf = 0.0; c.vl = 0.0; c.o.position = Vector3(p.x, 0.24, p.y); c.o.rotation = Vector3(0, H0, 0); c.gy = 0.24; g.gy(c, -1.0); in_())
	else: g.fade(in_)
func in_():
	inn = true; var R := [[-25, -24, -14, 14], [24, 25, -14, 14], [-25, 25, -15, -13.5], [-25, 25, 13.3, 15], [-2.7, 2.7, -11.7, -10.3]]; var W = R.duplicate()
	for i in 8: if not has_(ORD[i]): var q = ST[i]; var a = absf(sin(q.z)); R.append([q.x - 1.15 - a * 1.2, q.x + 1.15 + a * 1.2, q.y - 2.3 + a * 0.7, q.y + 2.3 - a * 0.7])
	w.room = {"y": C.y, "r": R, "walls": W, "c": C, "h": RH}; g.outside(false); hall.visible = true; cars_(); g.flakes.emitting = false; cur = -1; sure = -1
	g.hero.position = C + Vector3(0, 0, 9.4); g.hero.rotation = Vector3(0, PI, 0); g.yaw = 0.0; g.pit = 0.12; g.sp = 0.0; g.air = false; g.first = true; g.amb(); g.play("bell", -10); g.hint("Автосалон. Подойди к машине, чтобы узнать цену и характеристики")
func out_():
	g.fade(func(): inn = false; w.room = null; hall.visible = false; box.visible = false; g.outside(true); g.flakes.emitting = true; cars_(); var p = wl(0, 14.5); g.hero.position = Vector3(p.x, 0.24, p.y); g.hero.rotation = Vector3(0, H0, 0); g.yaw = H0 + PI; g.sp = 0.0; g.first = true; g.ckp.arm = "sal"; g.amb())
# ---------- карточка машины
func panel_():
	box = PanelContainer.new(); var s = g.menu.st(Color(0.05, 0.07, 0.10, 0.90), 22, 0.16, 20, 16); box.add_theme_stylebox_override("panel", s); box.visible = false; box.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.ui.R.add_child(box); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 7); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(v)
	tx.n = g.menu.lab("", 23); tx.c = g.menu.lab("", 14, 0.7); tx.p = g.menu.lab("", 25); tx.p.add_theme_color_override("font_color", Color("#ffb648"))
	for k in ["n", "c", "p"]: v.add_child(tx[k])
	for k in ["Скорость", "До 100 км/ч", "Мощность", "Масса", "Привод", "Езда по снегу"]:
		var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(h); var a = g.menu.lab(k, 14, 0.75); a.custom_minimum_size.x = 116; h.add_child(a); var b = g.menu.lab("", 15); b.custom_minimum_size.x = 92; h.add_child(b); var p := ProgressBar.new(); p.show_percentage = false; p.max_value = 1.0; p.step = 0.001; p.custom_minimum_size = Vector2(92, 7); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("background", g.menu.st(Color(1, 1, 1, 0.14), 4, 0, 0, 0)); p.add_theme_stylebox_override("fill", g.menu.st(Color("#4aa8ff"), 4, 0, 0, 0)); h.add_child(p); tx[k] = [b, p]
	tx.d = g.menu.lab("", 13, 0.7); tx.d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tx.d.custom_minimum_size.x = 300; v.add_child(tx.d)
func show_(i):
	var q = SP[i]; tx.n.text = g.cars[i].K.n; tx.c.text = q[0]; tx.p.text = S.money(q[1]); tx.d.text = q[8] + "."
	for z in [["Скорость", "%d км/ч" % q[6], q[6] / 210.0], ["До 100 км/ч", "%.1f с" % q[5], clampf((20.0 - q[5]) / 15.5, 0.05, 1)], ["Мощность", "%d л.с." % q[2], q[2] / 750.0], ["Масса", "%d кг" % q[3], q[3] / 2800.0], ["Привод", DR[q[4]], {"a": 1.0, "r": 0.6, "f": 0.45}[q[4]]], ["Езда по снегу", ["плохо", "средне", "хорошо", "отлично"][clampi(int(q[7] * 4), 0, 3)], q[7]]]: tx[z[0]][0].text = z[1]; tx[z[0]][1].value = z[2]
	box.reset_size()
func acts() -> Array:
	if not inn or cur < 0: return []
	var i = cur; var q = SP[i]; var a := [["Точно покупаем?" if sure == i else "Купить за " + S.money(q[1]), func(): buy(i), 1], ["Другой цвет", func(): g.life.next_paint(i); g.play("pop", -8), 0]]
	if g.menu.bank.card() < q[1] and S.d.m < q[1]: a.append(["Взять кредит", func(): g.menu.flt.bt = "loan"; g.menu.open("bank"), 0])
	return a
func buy(i):
	var B = g.menu.bank; var c = SP[i][1]; var nm = g.cars[i].K.n; var card_ = B.card() >= c
	if not card_ and S.d.m < c: g.play("ui", -6, 0.7); g.hint("Не хватает %s. Можно взять кредит в «Мегабанке»" % S.money(c - maxf(B.card(), S.d.m))); return
	if sure != i: sure = i; st_ = 4.0; return
	sure = -1
	if card_: B.pay(c, "Автосалон: " + nm)
	else: B.cash_pay(c, nm)
	B.gov(c * 0.03, "reg"); S.d.own.append(i); S.d.xp += 100; S.save(); deliver(i); cars_(); cur = -1; g.play("cash", -2); g.play("done", -5); g.hint("%s твой! Машина ждёт у входа, ключи в кармане" % nm)
	w.room.r = w.room.r.filter(func(q): var z = ST[ORD.find(i)]; return not (absf((q[0] + q[1]) / 2 - z.x) < 0.1 and absf((q[2] + q[3]) / 2 - z.y) < 0.1))
func deliver(i): # купленная машина встаёт на свободное место перед салоном
	var c = g.cars[i]; var n := 0
	for k in 10:
		var p = wl(-15.4 + k * 2.5 + (4.0 if k > 5 else 0.0), 24.8)
		if g.cars.any(func(q): return q != c and Vector2(q.o.position.x, q.o.position.z).distance_to(p) < 2.2): continue
		n = k; break
	var p = wl(-15.4 + n * 2.5 + (4.0 if n > 5 else 0.0), 24.8); c.own = true; c.o.visible = true; c.o.position = Vector3(p.x, 0.24, p.y); c.o.rotation = Vector3(0, H0, 0); c.vf = 0.0; c.vl = 0.0; c.gy = 0.24; var r = w.room; w.room = null; g.gy(c, -1.0); w.room = r
func sellp(i) -> float: return roundf(SP[i][1] * 0.6 * lerpf(0.6, 1.0, clampf(g.cars[i].hp / 100.0, 0, 1)) / 100.0) * 100.0
func sell(i): # продать обратно салону
	if g.mode == "drive" and g.ci == i or g.ext.V.hi == i: g.hint("Сначала выйди из машины и отцепи прицеп"); return
	var v = sellp(i); S.d.own = own().filter(func(q): return int(q) != i); g.menu.bank.add(v, "Продажа: " + g.cars[i].K.n); S.save(); cars_(); g.play("cash", -4); g.hint("%s продан: %s на карту" % [g.cars[i].K.n, S.money(v)])
var glm := []; var ln := -1.0 # стёкла, за которыми ночью горит свет
func step(dt):
	if absf(g.night - ln) > 0.02:
		ln = g.night
		for m in glm: m.emission_enabled = ln > 0.03; m.emission = Color("#ffdfae"); m.emission_energy_multiplier = 0.30 * ln
	if not inn: return
	var p = g.hero.position - C; st_ -= dt
	if st_ < 0: sure = -1
	if Vector2(p.x, p.z - 11.6).length() < 0.9 and g.fadeq == null and not g.menu.root.visible: out_(); return
	var b := -1; var bd := 4.6
	for i in 8:
		var k = ORD[i]; var d = Vector2(p.x - ST[i].x, p.z - ST[i].y).length()
		if d < bd and not has_(k): bd = d; b = k
	if b != cur:
		cur = b; sure = -1
		if b >= 0: show_(b)
	var A = g.ui.safe(); if cur >= 0 and not box.visible: g.ui.tt = minf(g.ui.tt, 0.15)
	box.visible = cur >= 0 and not g.menu.root.visible; box.position = Vector2(maxf(A.position.x, 14), 84)
