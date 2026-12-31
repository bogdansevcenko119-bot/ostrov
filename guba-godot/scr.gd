extends Node3D
# живые экраны: приборы и карта в машинах, фильм в кинотеатре
const F0 := "res://data/Inter-SemiBold.otf"
class Pad extends Control:
	var fn: Callable
	func _draw(): fn.call(self)
var g; var f: Font; var cl: SubViewport; var ce: SubViewport; var ki: SubViewport; var pcl; var pce; var pki; var film := 0.0; var t := 0.0; var kt := 0.0; var has := {}; var ci := -1
func vp(w, h, fn) -> Array:
	var s := SubViewport.new(); s.size = Vector2i(w, h); s.disable_3d = true; s.render_target_update_mode = SubViewport.UPDATE_DISABLED; var p := Pad.new(); p.fn = fn; p.size = Vector2(w, h); s.add_child(p); add_child(s); return [s, p]
func paint(root, name, v) -> bool:
	var ok := false; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_texture = v.get_texture(); m.disable_fog = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var L = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		L.append(root)
	for o in L:
		for s in o.mesh.get_surface_count():
			var q = o.mesh.surface_get_material(s)
			if q != null and q.resource_name == name: o.set_surface_override_material(s, m); ok = true; last = [o, bounds(o.mesh.surface_get_arrays(s)[0])]
	return ok
var last = null; var pad := {}; var sec := -1
func bounds(P) -> AABB:
	var a := AABB(P[0], Vector3.ZERO)
	for v in P: a = a.expand(v)
	return a
func tap(r) -> bool: # палец по экрану машины: карта или заставка с часами
	if not pad.has(g.ci): return false
	var q = pad[g.ci]; var I = q[0].global_transform.affine_inverse()
	if q[1].grow(0.03).intersects_ray(I * r[0], (I.basis * r[1]).normalized()) == null: return false
	var v = not g.opt("cmap", true); g.S.d.set.cmap = v; g.S.save(); sec = -1; g.play("ui", -10); g.hint("Карта на экране машины" if v else "Заставка с часами"); return true
func clock(p): # заставка: вечерние горы, время и дата
	var W = p.size.x; var H = p.size.y; var d = Time.get_datetime_dict_from_system(); var A = [Color("#16264d"), Color("#c9705a")] if g.nt < 0.5 else [Color("#060a1c"), Color("#2b2756")]
	p.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)]), PackedColorArray([A[0], A[0], A[1], A[1]]))
	for i in 46:
		p.draw_circle(Vector2(fmod(i * 197.3, W), fmod(i * 61.7, H * 0.45)), 1.0 + i % 3 * 0.5, Color(1, 1, 1, 0.55))
	for q in [[0.70, 0.20, 0.0062, 0.0, "#4a4a7d"], [0.82, 0.15, 0.0095, 60.0, "#2c335c"], [0.93, 0.10, 0.0150, 20.0, "#151b38"]]:
		var L := PackedVector2Array([Vector2(0, H + 1)])
		for x in range(0, int(W) + 13, 12):
			L.append(Vector2(x, H * q[0] - H * q[1] * absf(sin((x + q[3]) * q[2])) - H * 0.03 * sin(x * q[2] * 3.1)))
		L.append(Vector2(W + 12, H + 1)); p.draw_colored_polygon(L, Color(q[4]))
	tx(p, "%d:%02d" % [d.hour, d.minute], W / 2, H * 0.34, 150); tx(p, "%s, %d %s" % [["воскресенье", "понедельник", "вторник", "среда", "четверг", "пятница", "суббота"][d.weekday], d.day, ["января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря"][d.month - 1]], W / 2, H * 0.60, 34, Color(1, 1, 1, 0.9)); tx(p, "−4 °C" + (", метель" if g.sm > 0.3 else ""), W / 2, H * 0.72, 26, Color(1, 1, 1, 0.75))
func setup(m):
	g = m; f = load(F0); var a = vp(768, 288, dash); cl = a[0]; pcl = a[1]; a = vp(768, 432, center); ce = a[0]; pce = a[1]; a = vp(640, 270, cinema); ki = a[0]; pki = a[1]
	for i in g.cars.size():
		if paint(g.cars[i].o, "CarCenter", ce): has[i] = true; pad[i] = last; paint(g.cars[i].o, "CarScreen", cl)
	a = vp(1216, 192, wide); wv = a[0]; pwv = a[1]
	for i in [0, 1, 3]: wd[i] = paint(g.cars[i].o, "CarScreen", wv)
	paint(g.izm.K[4], "InScr", ki)
func tx(p, s, x, y, z, c := Color.WHITE, al := 1): # al: 0 слева, 1 по центру
	var w = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; p.draw_string(f, Vector2(x - (w / 2 if al else 0.0), y + z * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
var wv: SubViewport; var pwv; var wd := {}; var wt := 0.0
func wide(p): # широкий экран простых машин: приборы, магнитола, карта
	var c = g.cars[g.ci]; var am = Color("#ff8a2a") if g.ci == 0 else Color("#ff3b2c") if g.ci == 1 else Color("#58d6c0"); var v = absf(c.vf) * 3.6; var gy = Color("#93a0ad"); var R = Rect2(600, 14, 300, 164); var e = R.get_center(); var k = 1.6 / (0.75 + minf(1.2, v * 0.008)); p.draw_rect(R, Color("#24282a")); p.set_meta("t", Transform2D(0, Vector2(k, k), 0, e)); p.draw_set_transform_matrix(p.get_meta("t")); land(p, k); var oo = Vector2(c.o.position.x, c.o.position.z)
	if g.nav.way.size() > 1:
		var L := PackedVector2Array()
		for q in g.nav.way: L.append(q - oo)
		p.draw_polyline(L, Color("#2f8bff"), 6 / k)
	if g.menu.way != null: p.draw_circle(g.menu.way - oo, 8 / k, Color("#ff453a"))
	p.draw_set_transform(Vector2.ZERO)
	for q in [Rect2(0, 0, 600, 192), Rect2(900, 0, 316, 192), Rect2(0, 0, 1216, 14), Rect2(0, 178, 1216, 14)]: p.draw_rect(q, Color("#05070a"))
	p.draw_rect(Rect2(606, 20, 136, 28), Color(0, 0, 0, 0.6)); tx(p, place(), 616, 35, 18, Color.WHITE, 0)
	var rp = clampf(g.aud.rpm / 8000.0, 0, 1)
	for q in [[110.0, v / 280, str(roundi(v)), "км/ч"], [470.0, rp, "%.1f" % (g.aud.rpm / 1000.0), "x1000"]]:
		for i in 31:
			var a = deg_to_rad(140 + i * 8.67); var d = Vector2(cos(a), sin(a)); var o = Vector2(q[0], 100); p.draw_line(o + d * (74 if i % 5 else 68), o + d * 84, am if i / 30.0 <= q[1] else Color("#5c6672"), 3 if i % 5 else 5, true)
		tx(p, q[2], q[0], 92, 50); tx(p, q[3], q[0], 132, 17, gy)
	tx(p, c.sel if c.sel != "D" else str(g.gbx.gr), 290, 70, 70, Color.WHITE); tx(p, {"R": "назад", "D": "передача", "P": "стоянка"}.get(c.sel, ""), 290, 116, 18, gy)
	tx(p, "Давление в шине!" if c.flat >= 0 else "Проверь двигатель!" if c.hp < 40 else "Зимняя резина" if c.ty.count("w") == 4 else "Летняя резина", 290, 152, 18, Color("#ffb020") if c.flat >= 0 or c.hp < 40 else gy)
	var a = Vector2(sin(c.o.rotation.y), cos(c.o.rotation.y)); var b = Vector2(-a.y, a.x); p.draw_colored_polygon(PackedVector2Array([e + a * 15, e - a * 10 + b * 11, e - a * 4, e - a * 10 - b * 11]), Color("#2f8bff"))
	var d = Time.get_time_dict_from_system(); tx(p, "%d:%02d" % [d.hour, d.minute], 920, 48, 52, Color.WHITE, 0); tx(p, "−4 °C" + (", метель" if g.sm > 0.3 else ""), 1068, 50, 20, gy, 0)
	if g.rad.on: g.rad.banner(p, Rect2(916, 92, 286, 82), am)
	else: p.draw_rect(Rect2(916, 92, 286, 82), Color("#10171f")); tx(p, "Радио выключено", 1059, 132, 20, gy)
func dash(p):
	var c = g.cars[g.ci]; var am = Color("#ff8a2a") if g.ci == 2 else Color("#3f9bff") if g.ci == 5 else Color("#ff3b2c"); var v = absf(c.vf) * 3.6; var gr = g.gbx.mg if g.gbx.manual() else clampi(1 + int(v / 32), 1, 8); var rp = 0.8 + fmod(v / 32.0, 1.0) * 4.4 + minf(v / 90, 1.4) if v > 1 else 0.8 + g.gas * 1.6; if g.gbx.manual(): rp = g.aud.rpm / 1000.0
	p.draw_rect(Rect2(0, 0, 768, 288), Color("#05070a"))
	for q in [[150.0, v / 280, str(roundi(v)), "км/ч"], [618.0, rp / 8, "%.1f" % rp, "x1000 об/мин"]]:
		for i in 41:
			var a = deg_to_rad(140 + i * 6.5); var d = Vector2(cos(a), sin(a)); var o = Vector2(q[0], 144); p.draw_line(o + d * (104 if i % 5 else 97), o + d * 116, am if i / 40.0 <= q[1] else Color("#5c6672"), 3 if i % 5 else 5, true)
		tx(p, q[2], q[0], 128, 66); tx(p, q[3], q[0], 178, 19, Color("#93a0ad"))
	var k = c.sel; tx(p, ("M" if g.gbx.manual() else k) + (str(gr) if k == "D" else ""), 384, 84, 72)
	for i in 4: var h = ["P", "R", "N", "D"][i]; tx(p, h, 318 + i * 44, 146, 24, am if h == k else Color("#55606c"))
	var bad = c.flat >= 0 or c.hp < 40; tx(p, "Давление в шине!" if c.flat >= 0 else "Проверь двигатель!" if bad else c.K.n + (" · Stage %d" % g.fix.stg(c) if g.fix.stg(c) else ""), 384, 196, 20, Color("#ffb020") if bad else Color("#93a0ad")); tx(p, "−4 °C" + (", метель" if g.sm > 0.3 else ""), 384, 232, 20, Color("#93a0ad"))
func land(p, k): # вся карта: Измаил, трасса, Буковель, Стамбул, Нюрбургринг. Начало координат в машине
	var o = g.cars[g.ci].o.position; var oo = Vector2(o.x, o.z); p.draw_rect(Rect2(Vector2(-1640, 770) - oo, Vector2(5410, 2400)), Color("#1a4c5e")); p.draw_texture_rect(load("res://tex/gmapd.png"), Rect2(g.menu.M0 - oo, g.menu.MS), false)
	if o.z > 500: p.draw_texture_rect(load("res://tex/gm2d.png"), Rect2(Vector2(-1640, 770) - oo, Vector2(2200, 1100)), false); var C = Vector2(g.std.C.x, g.std.C.z) - oo; p.draw_rect(Rect2(C - Vector2(125, 98), Vector2(237, 193)), Color("#34383c")); p.draw_set_transform_matrix(p.get_meta("t") * Transform2D(0, Vector2(1, 0.79), 0, C)); p.draw_circle(Vector2.ZERO, 88, Color("#5a6066")); p.draw_circle(Vector2.ZERO, 57, Color("#24502c")); p.draw_set_transform_matrix(p.get_meta("t"))
	if o.z < -60:
		p.draw_rect(Rect2(Vector2(1240, -2210) - oo, Vector2(2210, 1130)), Color("#243c1b"))
		for P in [g.nur.rmap, g.nur.mini]:
			var L := PackedVector2Array()
			for v in P: L.append(v - oo)
			p.draw_polyline(L, Color("#c9ced4") if P == g.nur.mini else Color("#8a6a1c"), maxf(9.0, 3 / k))
	if o.z > 500:
		var q = Vector2(g.ext.boat().x, g.ext.boat().y) - oo if g.ext.has_method("boat") else null
		if q != null: p.draw_circle(q, 7 / k, Color("#e8eef2"))
func place() -> String:
	var o = g.cars[g.ci].o.position; return "Нюрбургринг" if g.w.nz(o.x, o.z) else "Стамбул" if o.z > 1000 and o.x < 440 else "Море" if o.z > 780 and o.x < 440 else "Буковель" if o.x > 2440 else "Трасса" if o.x > 440 else "Измаил"
func center(p):
	var W = p.size.x; var H = p.size.y; var cw = W if W < 900 else 746.0; var R0 = W - 276; var c = g.cars[g.ci]; var o = c.o; var am = Color("#ff8a2a") if g.ci == 2 else Color("#3f9bff") if g.ci == 5 else Color("#ff3b2c"); p.draw_rect(Rect2(0, 0, W, H), Color("#080b10"))
	if g.fun.ms == 2: # камера заднего вида с линиями
		p.draw_set_transform(Vector2(cw, 0), 0, Vector2(-1, 1)); p.draw_texture_rect(g.fun.sv.get_texture(), Rect2(0, 0, cw, H), false); p.draw_set_transform(Vector2.ZERO)
		for q in [[0.0, 0.18, "#ff2b2b"], [0.18, 0.5, "#ffd21f"], [0.5, 1.0, "#35e06a"]]:
			for s in [-1.0, 1.0]:
				var L := PackedVector2Array()
				for i in 9:
					L.append(guide(s, lerpf(q[0], q[1], i / 8.0), c.sang / 7.86, cw, H))
				p.draw_polyline(L, Color(q[2]), 6, true)
			p.draw_line(guide(-1.0, q[1], c.sang / 7.86, cw, H), guide(1.0, q[1], c.sang / 7.86, cw, H), Color(q[2]), 6, true)
		p.draw_rect(Rect2(0, 0, cw, 66), Color(0, 0, 0, 0.7)); tx(p, "Камера заднего вида" if g.gbx.bd > 2.6 else "До препятствия %.1f м" % g.gbx.bd if g.gbx.bd > 0.25 else "СТОП", 24, 38, 30, Color.WHITE if g.gbx.bd > 0.9 else Color("#ff5a4d"), 0)
		if W > 900: tx(p, "%d км/ч" % roundi(absf(c.vf) * 3.6), (cw + W) / 2, 180, 60); tx(p, "Смотри по сторонам", (cw + W) / 2, 250, 24, Color("#93a0ad"))
		return
	if not g.opt("cmap", true): clock(p); g.rad.banner(p, Rect2(24, H - 100, minf(W - 48, 560), 76), am); return
	var z = 0.62 + minf(1.1, absf(c.vf) * 0.03); var k = 1.5 * z; var h = o.rotation.y; var mc = Vector2((W - 276) / 2, 250)
	p.draw_set_transform(mc, h + PI, Vector2(k, k)); p.set_meta("t", Transform2D(h + PI, Vector2(k, k), 0, mc)); land(p, k)
	if g.fun.goal != null: p.draw_circle(g.fun.goal - Vector2(o.position.x, o.position.z), 9 / k, Color("#ffc83a"))
	var W2 = g.nav.way; var oo = Vector2(o.position.x, o.position.z)
	if W2.size() > 1:
		var L := PackedVector2Array()
		for v in W2: L.append(v - oo)
		p.draw_polyline(L, Color("#2f8bff"), 7 / k)
	if g.menu.way != null: p.draw_circle(g.menu.way - oo, 10 / k, Color.WHITE); p.draw_circle(g.menu.way - oo, 7 / k, Color("#ff453a"))
	p.draw_set_transform(Vector2.ZERO); p.draw_colored_polygon(PackedVector2Array([mc + Vector2(0, -20), mc + Vector2(14, 14), mc + Vector2(0, 6), mc + Vector2(-14, 14)]), Color("#2f8bff"))
	for r in [Rect2(0, 0, 20, H), Rect2(W - 296, 0, 296, H), Rect2(0, 0, W, 20), Rect2(0, H - 20, W, 20)]: p.draw_rect(r, Color("#080b10"))
	g.rad.banner(p, Rect2(20, H - 96, W - 316, 76), am)
	p.draw_rect(Rect2(34, 34, 210, 44), Color(0, 0, 0, 0.6)); tx(p, place(), 50, 57, 24, Color.WHITE, 0)
	var d = Time.get_time_dict_from_system(); p.draw_rect(Rect2(R0, 20, 256, 140), Color("#10171f")); tx(p, "%d:%02d" % [d.hour, d.minute], R0 + 22, 80, 68, Color.WHITE, 0); tx(p, "−4 °C, метель" if g.sm > 0.3 else "−4 °C, ясно", R0 + 24, 134, 21, Color("#93a0ad"), 0)
	p.draw_rect(Rect2(R0, 176, 256, 104), Color("#10171f")); tx(p, "Климат", R0 + 24, 204, 20, Color("#93a0ad"), 0); tx(p, "21,5°", R0 + 24, 246, 40, Color.WHITE, 0); p.draw_rect(Rect2(R0 + 148, 242, 84, 8), am); p.draw_rect(Rect2(R0, 296, 256, H - 316), am); tx(p, c.K.n, R0 + 24, 332, 32, Color.WHITE, 0); tx(p, "Двигатель %d%%" % roundi(c.hp), R0 + 24, 368, 19, Color.WHITE, 0)
func guide(s, u, st, cw, H) -> Vector2: var d = 0.4 + u * 5.4; var w = 1.05 * s - st * d * d * 0.17; var q = 205 / (d + 0.85); return Vector2((256 + w * q) * cw / 512, (300 - minf(1, 1 - 1 / (1 + d * 0.72)) * 238) * H / 300)
# ---------- мультфильм «Перевал»
func grad(p, a, b, y0 := 0.0, y1 := 270.0): p.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(640, y0), Vector2(640, y1), Vector2(0, y1)]), PackedColorArray([Color(a), Color(a), Color(b), Color(b)]))
func hill(p, y, a, k, q, c):
	var L := PackedVector2Array([Vector2(0, 271)])
	for x in range(0, 649, 8):
		L.append(Vector2(x, minf(270, y - a * absf(sin((x + q) * k)) - a * 0.35 * sin((x + q) * k * 2.7))))
	L.append(Vector2(648, 271)); p.draw_colored_polygon(L, Color(c))
func fir(p, x, y, k):
	for i in 3:
		p.draw_colored_polygon(PackedVector2Array([Vector2(x - k * (0.5 - 0.1 * i), y - k * i * 0.42), Vector2(x + k * (0.5 - 0.1 * i), y - k * i * 0.42), Vector2(x, y - k * (0.75 + i * 0.42))]), Color("#12322c"))
func car(p, x, y, k):
	var P = func(L):
		var o := PackedVector2Array()
		for q in L: o.append(Vector2(x + q[0] * k, y + q[1] * k))
		return o
	p.draw_colored_polygon(P.call([[-1.3, 0], [-1.25, -0.38], [-0.62, -0.46], [-0.3, -0.82], [0.42, -0.82], [0.86, -0.44], [1.3, -0.34], [1.34, 0]]), Color("#e9edf2")); p.draw_colored_polygon(P.call([[-0.5, -0.46], [-0.22, -0.74], [0.36, -0.74], [0.7, -0.44]]), Color("#1b2430"))
	for e in [-0.8, 0.82]: p.draw_circle(Vector2(x + e * k, y), k * 0.25, Color("#0c0d10")); p.draw_circle(Vector2(x + e * k, y), k * 0.12, Color("#aab2bb"))
	p.draw_rect(Rect2(x - k * 1.3, y - k * 0.34, k * 0.12, k * 0.1), Color("#ff4a3d")); p.draw_rect(Rect2(x + k * 1.22, y - k * 0.3, k * 0.12, k * 0.1), Color("#fff3c4"))
func man(p, x, y, k, j := 0.0): p.draw_rect(Rect2(x - k * 0.2, y - k, k * 0.4, k * 0.5), Color("#c42a26")); p.draw_rect(Rect2(x - k * 0.17, y - k * 0.5, k * 0.13, k * 0.5 + j), Color("#1d2733")); p.draw_rect(Rect2(x + k * 0.04, y - k * 0.5, k * 0.13, k * 0.5 - j), Color("#1d2733")); p.draw_circle(Vector2(x, y - k * 1.14), k * 0.15, Color("#d8a98a")); p.draw_rect(Rect2(x - k * 0.16, y - k * 1.32, k * 0.32, k * 0.13), Color("#25324a"))
func snow(p, n, q):
	for i in n:
		p.draw_circle(Vector2(fposmod(i * 137.5 - q * (30 + i % 7 * 9), 640), fposmod(i * 71.3 + q * (40 + i % 5 * 12), 270)), 1.0 + i % 3 * 0.5, Color(1, 1, 1, 0.8))
func cinema(p):
	var W := 640.0; var H := 270.0; var s = fmod(film, 66.0); var A = func(v): return clampf(v, 0, 1)
	if s < 5: p.draw_rect(Rect2(0, 0, W, H), Color("#05060a")); var a = A.call(minf(s / 1.2, 5 - s)); tx(p, "ГУБА ФІЛЬМ", W / 2, H * 0.42, 44, Color(1, 0.84, 0.42, a)); tx(p, "представляє", W / 2, H * 0.6, 20, Color(0.8, 0.84, 0.88, a))
	elif s < 11: grad(p, "#0d1c44", "#e07a4a"); hill(p, H * 0.72, 70, 0.009, 0, "#232a4f"); hill(p, H * 0.84, 40, 0.014, 90, "#151a33"); tx(p, "ПЕРЕВАЛ", W / 2, H * 0.38, 58, Color(1, 1, 1, A.call((s - 5) / 1.5))); tx(p, "дорога в гори", W / 2, H * 0.56, 20, Color(1, 0.88, 0.7, A.call((s - 6.5) / 1.5)))
	elif s < 22:
		var u = s - 11; grad(p, "#2a4f86", "#f0b48a", 0, H * 0.7); hill(p, H * 0.62, 46, 0.008, u * 10, "#5b6f97"); hill(p, H * 0.70, 26, 0.013, u * 34, "#3d4f74"); p.draw_rect(Rect2(0, H * 0.7, W, H * 0.3), Color("#dfe7ef"))
		for i in 9: fir(p, fposmod(i * 97 - u * 150, W + 97) - 48, H * 0.76, 34 + i % 3 * 9)
		p.draw_rect(Rect2(0, H * 0.8, W, H * 0.2), Color("#31353c"))
		for i in 8:
			p.draw_rect(Rect2(fposmod(i * 90 - u * 320, W + 90) - 60, H * 0.895, 42, 5), Color("#e8e2c8"))
		car(p, W * 0.42 + sin(u) * 14, H * 0.89 + sin(u * 9) * 1.2, 46); snow(p, 50, s); tx(p, "Він їхав у гори, щоб встигнути до свята", W / 2, H * 0.95, 15)
	elif s < 32:
		var u = s - 22; grad(p, "#06080f", "#1a2442"); hill(p, H * 0.66, 60, 0.007, 20, "#101728"); p.draw_rect(Rect2(0, H * 0.72, W, H * 0.28), Color("#1c2434")); car(p, W * 0.40, H * 0.86, 52); p.draw_colored_polygon(PackedVector2Array([Vector2(W * 0.4 + 66, H * 0.8), Vector2(W, H * 0.62), Vector2(W, H * 0.98)]), Color(1, 0.91, 0.66, 0.25)); man(p, W * (1.05 - 0.03 * u - 0.2 * minf(1, u / 5)), H * 0.86, 48, sin(u * 6) * (4 if u < 5 else 0)); fir(p, W * 0.9, H * 0.78, 60); fir(p, W * 0.8, H * 0.76, 44); snow(p, 90, s); tx(p, "Серед ночі хтось вийшов на дорогу..." if u < 5 else "— Підкинь до Буковеля, друже!", W / 2, H * 0.94, 16)
	elif s < 44:
		var u = s - 32; grad(p, "#79b4ea", "#e8f3fb"); hill(p, H * 0.5, 80, 0.006, 30, "#c3d6ea"); p.draw_colored_polygon(PackedVector2Array([Vector2(0, H * 0.35), Vector2(W, H * 0.9), Vector2(W, H), Vector2(0, H)]), Color("#f6fafd"))
		for i in 7: var x = fposmod(i * 110 - u * 170, W + 110) - 50; fir(p, x, H * (0.40 + 0.55 * x / W) - 4, 40)
		for q in [[0.0, 0.0, "#c42a26"], [1.0, -120.0, "#2358c8"]]: var x = W * 0.52 + q[1] + sin(u * 1.6 + q[0]) * 50; p.draw_set_transform(Vector2(x, H * (0.35 + 0.55 * x / W)), 0.42); p.draw_rect(Rect2(-30, -3, 60, 4), Color("#15181d")); p.draw_rect(Rect2(-7, -38, 15, 22), Color(q[2])); p.draw_rect(Rect2(-6, -17, 13, 15), Color("#1d2733")); p.draw_circle(Vector2(1, -45), 7, Color("#d8a98a")); p.draw_line(Vector2(8, -30), Vector2(26, -4), Color("#30343a"), 2); p.draw_set_transform(Vector2.ZERO)
		snow(p, 40, s); tx(p, "І гори стали їхніми", W / 2, H * 0.12, 18, Color("#112233"))
	elif s < 56:
		var u = s - 44
		grad(p, "#070a18", "#2c2350")
		for i in 60:
			p.draw_circle(Vector2(i * 83 % 640, i * 37 % 135), 0.9, Color(1, 1, 1, 0.7))
		hill(p, H * 0.74, 50, 0.01, 40, "#141a34"); p.draw_rect(Rect2(0, H * 0.8, W, H * 0.2), Color("#e4ebf4"))
		for i in 6:
			p.draw_rect(Rect2(40 + i * 100, H * 0.62, 62, H * 0.18), Color("#3a2b26"))
			for k in 3:
				p.draw_rect(Rect2(48 + i * 100 + k * 17, H * 0.68, 9, 12), Color("#ffd98a"))
		fir(p, W * 0.5, H * 0.82, 110)
		for i in 14:
			p.draw_circle(Vector2(W * 0.5 + sin(i * 2.1) * (34 - i * 2), H * 0.8 - i * 9), 3.4, [Color("#ff4a4a"), Color("#ffd24a"), Color("#4ab0ff")][(i + int(u * 3)) % 3])
		for k in 4:
			var q = fmod(u * 0.7 + k * 0.31, 1.0); var o = Vector2(W * (0.18 + 0.22 * k), H * 0.30); var c = [Color("#ff6b6b"), Color("#ffe27a"), Color("#7ad0ff"), Color("#a6ff9a")][k]; c.a = 1 - q
			for i in 14: var d = Vector2.from_angle(i * PI / 7); p.draw_line(o + d * q * 30, o + d * q * 52 + Vector2(0, q * 8), c, 2.4, true)
		man(p, W * 0.36, H * 0.9, 40); man(p, W * 0.42, H * 0.9, 38); tx(p, "З Новим 2027 роком!", W / 2, H * 0.12, 26, Color("#ffe7a8"))
	else:
		p.draw_rect(Rect2(0, 0, W, H), Color("#05060a")); var L = ["КІНЕЦЬ", "", "Сценарій: Богдан Спелий", "Машина: ZENITH", "Гори: Буковель", "", "Дякуємо за перегляд"]
		for i in 7: tx(p, L[i], W / 2, H * (1.05 - (s - 56) * 0.16) + i * 30, 18 if i else 34, Color("#dfe5ec") if i else Color("#ffd66b"))
func step(dt):
	if g.izm.room == 4:
		film += dt; kt -= dt
		if kt < 0 and g.hero.position.z > 152: kt = 1.0 / 15; pki.queue_redraw(); ki.render_target_update_mode = SubViewport.UPDATE_ONCE
	if g.mode == "drive" and g.view == 1 and wd.has(g.ci):
		wt -= dt
		if wt < 0: wt = 0.07; pwv.queue_redraw(); wv.render_target_update_mode = SubViewport.UPDATE_ONCE
	if g.mode != "drive" or g.view != 1 or not has.has(g.ci): t = 0; return
	if ci != g.ci:
		ci = g.ci; var z = Vector2i(1180, 420) if ci in [5, 7] else Vector2i(768, 432); ce.size = z; pce.size = z; sec = -1
	t -= dt
	if t < 0: t = 0.07; pcl.queue_redraw(); cl.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n = Time.get_ticks_msec() / 1000 # карта и камера каждый кадр, заставка раз в секунду
	if g.fun.ms == 2 or g.opt("cmap", true) or g.rad.on: sec = -1
	elif sec == n: return
	else: sec = n
	pce.queue_redraw(); ce.render_target_update_mode = SubViewport.UPDATE_ONCE
