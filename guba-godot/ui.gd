extends CanvasLayer
# экран игры: тёмное стекло, тонкие значки, янтарный цвет для главного действия
const AM := Color("#ffb648"); const INK := Color("#0c1018")
var g; var R: Control; var B := {}; var hint: Label; var joy := -1; var j0 := Vector2.ZERO; var cams := {}; var taps := {}; var pinch := 0.0; var ft := 0.0; var mini: ColorRect; var mk: Control; var tt := 0.0; var at := 0.0; var list := []; var pills := []; var fd: ColorRect; var sb := {}; var ic := {}; var f: Font; var fm: Font; var photo := 0.0; var jk := 0.0
func style(c, r, bw := 1.0, bc := Color(1, 1, 1, 0.16)) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(int(r)); s.corner_detail = 12; s.set_border_width_all(int(bw)); s.border_color = bc; s.anti_aliasing = true; return s
func _ready():
	R = Control.new(); R.set_anchors_preset(Control.PRESET_FULL_RECT); R.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(R); R.draw.connect(draw_); f = load("res://data/Inter-SemiBold.otf"); fm = load("res://data/Inter-Medium.otf")
	for q in [["jump", "jump", 88], ["run", "run", 70], ["bst", "bst", 62], ["fist", "fist", 52], ["hb", "hb", 58], ["horn", "horn", 48], ["wip", "wip", 48], ["rad", "rad", 48], ["pdn", "pdn", 56], ["pup", "pup", 56], ["phone", "phone", 48], ["cam", "eye", 48], ["fire", "fire", 88], ["aim", "aim", 62], ["rel", "reload", 50], ["gun", "gun", 48], ["rl", "rl", 54], ["rr", "rr", 54], ["cr", "crouch", 46]]: B[q[0]] = {"i": q[1], "s": float(q[2]), "p": Vector2.ZERO, "on": -1, "v": true, "k": 0.0}
	for k in ["bst", "jump", "run", "fist", "hb", "horn", "wip", "rad", "pdn", "pup", "phone", "eye", "gas", "brake", "up", "dn", "x", "back", "fire", "aim", "reload", "gun", "rl", "rr", "crouch"]: ic[k] = load("res://ui/%s.svg" % k)
	mini = ColorRect.new(); mini.size = Vector2(138, 138); mini.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shd/mini.gdshader"); m.set_shader_parameter("map", load("res://tex/gmap.png")); m.set_shader_parameter("dark", load("res://tex/gmapd.png")); m.set_shader_parameter("map2", load("res://tex/gm2.png")); m.set_shader_parameter("dark2", load("res://tex/gm2d.png")); mini.material = m; R.add_child(mini); mk = Control.new(); mk.size = mini.size; mk.mouse_filter = Control.MOUSE_FILTER_IGNORE; mini.add_child(mk); mk.draw.connect(marks); mk.material = null; mk.use_parent_material = false
	hint = Label.new(); hint.add_theme_font_override("font", f); hint.add_theme_font_size_override("font_size", 16); hint.modulate.a = 0; hint.visible = false; R.add_child(hint)
	fd = ColorRect.new(); fd.color = Color(0, 0, 0, 0); fd.set_anchors_preset(Control.PRESET_FULL_RECT); fd.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(fd)
	sb.a = style(AM, 26, 0); sb.d = style(Color(0.04, 0.06, 0.10, 0.52), 24); sb.h = style(Color(0.04, 0.06, 0.10, 0.72), 18, 0)
func safe():
	var s = R.size
	if OS.get_name() != "iOS":
		return Rect2(Vector2.ZERO, s)
	var w = Vector2(DisplayServer.window_get_size()); var a = DisplayServer.get_display_safe_area(); var k = s.x / maxf(w.x, 1); return Rect2(Vector2(a.position) * k, Vector2(a.size) * k)
func _process(dt):
	ft = lerpf(ft, dt, 0.05) if ft > 0 else dt; var A = safe(); var e = Vector2(minf(A.end.x, R.size.x - 16), R.size.y - 8); var tl = Vector2(maxf(A.position.x, 14), 10); var dv = g.mode == "drive"; var dn = g.mode in ["drone", "crane"]; var sl = g.mode in ["ski", "tube", "sled"]
	var mo = g.menu != null and g.menu.root.visible; photo = maxf(0, photo - dt); R.visible = not mo and photo <= 0
	B.jump.p = e - Vector2(70, 72); B.run.p = e - Vector2(162, 54); B.hb.p = e - Vector2(238, 48); B.fist.p = e - Vector2(236, 46); B.cam.p = Vector2(e.x - 38, tl.y + 28); B.phone.p = B.cam.p - Vector2(60, 0); B.horn.p = B.phone.p - Vector2(60, 0); B.wip.p = B.horn.p - Vector2(60, 0); B.rad.p = B.wip.p - Vector2(60, 0)
	B.jump.i = "up" if dn else "gas" if dv or g.mode == "sled" else "jump"; B.run.i = "dn" if dn else "brake" if dv or sl else "run"; var s = not g.mode in ["seq", "busy", "helm"]; B.jump.v = s; B.run.v = s; B.hb.v = dv; B.horn.v = dv; B.wip.v = dv; B.rad.v = dv; B.pdn.v = dv and g.ci in g.gbx.PDL; B.pup.v = B.pdn.v; B.pup.p = e - Vector2(306, 118); B.pdn.p = e - Vector2(372, 118); B.fist.v = g.mode == "foot" and not g.fun.skt
	var gu = g.gun.ok() and g.mode == "foot"; B.fire.v = gu; B.aim.v = gu; B.rel.v = gu; B.gun.v = g.mode == "foot" and not g.gun.has().is_empty(); B.gun.p = B.phone.p - Vector2(60, 0); var ro = g.mode == "foot" and g.gun.crouch; B.rl.v = ro; B.rr.v = ro; B.cr.v = gu
	if gu: B.fist.v = false; B.fire.p = e - Vector2(72, 74); B.jump.p = e - Vector2(166, 46); B.run.p = e - Vector2(236, 44); B.aim.p = e - Vector2(158, 122); B.rel.p = e - Vector2(64, 158); B.cr.p = e - Vector2(300, 42)
	B.bst.v = g.mode in ["ski", "sled"]; B.bst.p = e - Vector2(66, 164)
	B.jump.s = 62.0 if gu else 88.0; B.run.s = 60.0 if gu else 70.0; B.rl.p = e - Vector2(296, 104); B.rr.p = e - Vector2(230, 112)
	for k in B: # своя расстановка
		var c = g.S.d.get("btn", {}).get(k)
		if c != null:
			B[k].p += Vector2(c[0], c[1]) * R.size
			B[k].s *= c[2]
	g.gun.fire = B.fire.on >= 0 and gu
	g.gas = 1.0 if (dv or dn or g.mode == "sled") and B.jump.on >= 0 else 0.0; g.brake = 1.0 if (dv or dn or sl) and B.run.on >= 0 else 0.0; g.hb = dv and B.hb.on >= 0; g.run = g.mode == "foot" and B.run.on >= 0; g.pad.mix(dt)
	for k in B: B[k].k = move_toward(B[k].k, 1.0 if B[k].on >= 0 else 0.0, dt * 9)
	jk = move_toward(jk, 1.0 if joy >= 0 else 0.0, dt * 6); tt -= dt; hint.modulate.a = clampf(tt * 3, 0, 1); at -= dt
	if at <= 0: at = 0.15; list = g.acts() if g.mode != "seq" else []
	pills.clear(); var y = e.y - (232 if g.gun.ok() and g.mode == "foot" else 158); var L = list.filter(func(q): return q[2]) + list.filter(func(q): return not q[2])
	for i in L.size(): var q = L[i]; var w = f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 38; pills.append([Rect2(e.x - 20 - w - (i / 4) * 268, y - (i % 4) * 50, w, 42), q])
	mini.visible = g.w.room == null and not g.vw.on; mini.position = tl
	if mini.visible: var p = g.focus(); var m = mini.material; var z = 98.0 if not dv else 150.0; m.set_shader_parameter("c", (Vector2(p.x, p.z) - g.menu.M0) / g.menu.MS); m.set_shader_parameter("sc", Vector2(z, z) / g.menu.MS); m.set_shader_parameter("nt", g.night); my = 0.0 if g.opt("north", false) else g.yaw; mo_ = Vector2(p.x, p.z); m.set_shader_parameter("a", my); m.set_shader_parameter("hp", g.S.d.hp / 100.0); m.set_shader_parameter("fd", g.S.d.food / 100.0); mk.queue_redraw()
	R.queue_redraw(); fd.color.a = 0.0 if g.fadeq == null else clampf(g.fadeq.t / 0.3, 0, 1) if g.fadeq.t < 0.45 else clampf((0.9 - g.fadeq.t) / 0.4, 0, 1)
func toast(t): hint.text = t; tt = clampf(t.length() * 0.075, 2.5, 7)
func txt(s, p, z, c := Color.WHITE, al := 0, ft_ = null): var q = f if ft_ == null else ft_; var w = q.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; p.x -= w * al * 0.5; R.draw_string(q, p + Vector2(0, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(0, 0, 0, 0.45 * c.a)); R.draw_string(q, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c); return w
func draw_():
	if ed: draw_ed(); return
	var A = safe(); var x0 = maxf(A.position.x, 14) + (152 if mini.visible else 4); var y0 = 32.0
	txt(g.S.money(g.S.d.m), Vector2(x0, y0), 22); y0 += 20
	if g.menu.bank != null and g.menu.bank.has(): txt("Карта " + g.S.money(g.menu.bank.card()), Vector2(x0, y0), 14); y0 += 18
	var ex = "Скипас" if g.S.d["pass"] else "Билеты: %d" % g.S.d.tk if g.S.d.tk > 0 else ""
	if g.opt("fps", true):
		ex = "%d FPS" % roundi(1.0 / maxf(ft, 1e-4)) + ("   " + ex if ex != "" else "")
	if ex != "": txt(ex, Vector2(x0, y0), 13, Color(1, 1, 1, 0.75), 0, fm); y0 += 12
	if g.fun.otxt != "": var w = f.get_string_size(g.fun.otxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; R.draw_style_box(sb.h, Rect2(x0 - 4, y0, w + 40, 34)); R.draw_circle(Vector2(x0 + 12, y0 + 17), 5, AM, true, -1, true); R.draw_string(f, Vector2(x0 + 26, y0 + 22), g.fun.otxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	if g.nav.txt != "" and mini.visible: # подсказка навигатора под картой
		var n = g.nav; var s1 = ("через " + n.dist(n.td)) if n.turn != 0 and n.td < 400 else "прямо"; var w = maxf(f.get_string_size(n.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, 90); var q = Rect2(mini.position + Vector2(2, mini.size.y + 4), Vector2(w + 58, 44)); var bs = style(Color("#1a73e8"), 13, 0); bs.bg_color.a = 0.92; R.draw_style_box(bs, q); arrow(q.position + Vector2(21, 22), n.turn if n.td < 400 else 0); R.draw_string(f, q.position + Vector2(42, 19), n.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE); R.draw_string(fm, q.position + Vector2(42, 36), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.85))
	for k in B:
		var b = B[k]
		if not b.v:
			continue
		var s = b.s * (1 - 0.07 * b.k)
		var act = k == ("fire" if B.fire.v else "jump")
		var q = Rect2(b.p - Vector2(s, s) / 2, Vector2(s, s))
		var st = style(AM.lerp(Color.WHITE, 0.25 * b.k) if act else Color(0.04, 0.06, 0.10, 0.50).lerp(Color(1, 1, 1, 0.85), b.k), s * 0.36, 0 if act else 1)
		if act:
			st.bg_color.a = 0.92
		if k == "wip" and g.cab.working() or k == "rad" and g.rad.on: st.border_color = AM; st.border_width_left = 2; st.border_width_right = 2; st.border_width_top = 2; st.border_width_bottom = 2
		R.draw_style_box(st, q); var z = s * (0.50 if act else 0.52); R.draw_texture_rect(ic[b.i], Rect2(b.p - Vector2(z, z) / 2, Vector2(z, z)), false, INK if act else Color.WHITE.lerp(INK, b.k))
		if k == "bst": R.draw_arc(b.p, s * 0.60, -PI / 2, -PI / 2 + TAU, 48, Color(0, 0, 0, 0.35), 5, true); R.draw_arc(b.p, s * 0.60, -PI / 2, -PI / 2 + TAU * maxf(0.001, g.buk.en), 48, AM if g.buk.en > 0.2 else Color("#ff5a4d"), 4, true)
		if k == "jump" and g.mode == "ski" and g.buk.chg > 0: R.draw_arc(b.p, s * 0.56, -PI / 2, -PI / 2 + TAU * g.buk.chg / 0.6, 40, Color.WHITE, 4, true)
		if k == "aim" and g.gun.aim or k == "cr" and g.gun.crouch: R.draw_arc(b.p, s * 0.54, 0, TAU, 40, AM, 3, true)
		if k == "phone" and g.life.due(): R.draw_circle(b.p + Vector2(17, -17), 6, Color("#ff5a4d"), true, -1, true)
	for q in pills: R.draw_style_box(sb.a if q[1][2] else sb.d, q[0]); R.draw_string(f, q[0].position + Vector2(19, 27), q[1][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK if q[1][2] else Color.WHITE)
	g.rad.draw(self); g.vw.draw(self); g.nur.draw(self)
	if g.mode == "drive" and not (g.view == 1 and (g.scr.has.has(g.ci) or g.scr.wd.has(g.ci))) or g.mode in ["ski", "tube", "sled"]: dial()
	if g.fun.ms == 2 and not g.scr.has.has(g.ci): var mw = Vector2(384, 216); var mp = Vector2(R.size.x / 2 - mw.x / 2, 10); R.draw_style_box(style(INK, 14, 0), Rect2(mp - Vector2(5, 5), mw + Vector2(10, 10))); R.draw_set_transform(Vector2(mp.x + mw.x, mp.y), 0, Vector2(-1, 1)); R.draw_texture_rect(g.fun.sv.get_texture(), Rect2(Vector2.ZERO, mw), false); R.draw_set_transform(Vector2.ZERO)
	var ah = 58.0; var aw = ah * alp.get_width() / alp.get_height(); R.draw_texture_rect(alp, Rect2(maxf(A.position.x, 6), R.size.y - ah - 2, aw, ah), false) # название сервера в углу
	if g.gun.ok(): # патроны и прицел
		var G = g.gun; txt("%d / %d" % [G.am[G.eq], int(g.S.d.amo)], Vector2(B.fire.p.x, B.fire.p.y + B.fire.s * 0.5 + 19), 15, Color.WHITE, 1)
		if G.k > 0.3 and G.roll <= 0:
			var o = R.size / 2
			var r = 7.0 + G.spread * 700 + (0.0 if G.aim else 8.0) + g.sp * 2
			var c1 = Color(1, 1, 1, 0.9) if G.hitm <= 0 else Color("#ff5a4d")
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				R.draw_line(o + d * r, o + d * (r + 9), Color(0, 0, 0, 0.5), 4, true)
				R.draw_line(o + d * r, o + d * (r + 9), c1, 2, true)
			R.draw_circle(o, 1.7, c1, true, -1, true)
			if G.hitm > 0:
				for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: R.draw_line(o + d * 6, o + d * 13, Color(1, 1, 1, G.hitm), 2.4, true)
	if hint.modulate.a > 0.01: var w = f.get_string_size(hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x; var o = Vector2(R.size.x / 2, 142 if g.fun.otxt.length() > 22 and g.fun.ms != 2 else 96 if g.fun.ms != 2 or g.scr.has.has(g.ci) else 250); sb.h.bg_color.a = 0.78 * hint.modulate.a; R.draw_style_box(sb.h, Rect2(o.x - w / 2 - 22, o.y - 24, w + 44, 38)); sb.h.bg_color.a = 0.72; R.draw_string(f, Vector2(o.x - w / 2, o.y + 1), hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, hint.modulate.a))
	if g.mode in ["seq", "busy"] and g.fun.on != "swing": return
	var c = j0 if joy >= 0 else Vector2(maxf(A.position.x, 14) + 104, R.size.y - 124); R.draw_arc(c, 58, 0, TAU, 72, Color(1, 1, 1, 0.16 + 0.22 * jk), 2.0, true); R.draw_circle(c, 57, Color(0.04, 0.06, 0.10, 0.22), true, -1, true); var k = c + g.inp * 44; R.draw_circle(k, 25, Color(1, 1, 1, 0.80 if joy >= 0 else 0.42), true, -1, true)
	if g.inp.length() > 0.3: var d = g.inp.normalized(); var a = d.angle(); R.draw_arc(c, 58, a - 0.45, a + 0.45, 24, AM, 4.0, true)
func dial(): # спидометр дугой внизу
	var v = absf(g.cars[g.ci].vf) if g.mode == "drive" else g.sp if g.mode != "sled" else absf(g.buk.SL.v); var top = (g.cars[g.ci].K.top if g.mode == "drive" else 69.4 if g.mode == "ski" else 46.0 if g.mode == "sled" else 28.0); var c = Vector2(R.size.x / 2, R.size.y - 34); var r = 66.0; var k = clampf(v / top, 0, 1)
	R.draw_arc(c, r, PI * 1.02, PI * 1.98, 64, Color(0.04, 0.06, 0.10, 0.45), 9, true)
	R.draw_arc(c, r, PI * 1.02, PI * 1.98, 64, Color(1, 1, 1, 0.20), 4, true)
	if k > 0.005:
		R.draw_arc(c, r, PI * 1.02, PI * (1.02 + 0.96 * k), 64, AM if k < 0.82 else Color("#ff5a4d"), 5, true)
	txt(str(roundi(v * 3.6)), c + Vector2(0, 0), 40, Color.WHITE, 1); txt("км/ч", c + Vector2(0, 18), 13, Color(1, 1, 1, 0.75), 1, fm)
var my := 0.0; var mo_ := Vector2.ZERO
func pt(d: Vector2, z) -> Vector2: var y = my; var fw = Vector2(-sin(y), -cos(y)); var rt = Vector2(-fw.y, fw.x); return Vector2(d.dot(rt), -d.dot(fw)) * z
var jt := 0; var alp = load("res://lau/alpha.png"); var mi := {}
func arrow(c, k): # стрелка поворота
	var P = [Vector2(-5, 8), Vector2(-5, -1), Vector2(-1, -5), Vector2(6, -5)] if k > 0 else [Vector2(5, 8), Vector2(5, -1), Vector2(1, -5), Vector2(-6, -5)] if k < 0 else [Vector2(0, 8), Vector2(0, -7)]
	var q := PackedVector2Array()
	for v in P:
		q.append(c + v)
	R.draw_polyline(q, Color.WHITE, 3.0, true); var e = q[-1]; var d = (q[-1] - q[-2]).normalized(); var n = Vector2(-d.y, d.x); R.draw_colored_polygon(PackedVector2Array([e + d * 5, e - d * 2 + n * 5, e - d * 2 - n * 5]), Color.WHITE)
func mico(p, q, r): # значок места
	mk.draw_circle(p, r + 1.3, Color.WHITE, true, -1, true); mk.draw_circle(p, r, Color(q[4]), true, -1, true)
	if not mi.has(q[3]): mi[q[3]] = load("res://ui/m_%s.svg" % q[3])
	mk.draw_texture_rect(mi[q[3]], Rect2(p - Vector2(r, r) * 0.86, Vector2(r, r) * 1.72), false)
func marks():
	var o = mo_; var z = mk.size.x * 0.4275 / (98.0 if g.mode != "drive" else 150.0); var c = mk.size / 2; var rr = mk.size.x * 0.395; var W = g.nav.way
	g.port.map_mini(mk, o, func(d): return pt(d, z), rr + 5.0, c)
	if o.y < -120.0: # дорога и круг Нюрбургринга
		for P in [g.nur.rmap, g.nur.mini]:
			for i in range(0, P.size() - 1):
				if P[i].distance_to(o) > 330: continue
				var a = pt(P[i] - o, z); var b = pt(P[i + 1] - o, z)
				if a.length() < rr and b.length() < rr: mk.draw_line(c + a, c + b, Color("#6d7480"), 6.0, true); mk.draw_line(c + a, c + b, Color("#ffd35c") if P == g.nur.mini else Color.WHITE, 3.6, true)
		for r in g.nur.riv:
			var q = pt(r.p - o, z)
			if q.length() < rr: mk.draw_circle(c + q, 3.4, Color("#ff453a"), true, -1, true)
	if W.size() > 1: # маршрут
		var S := PackedVector2Array()
		for i in W.size() - 1:
			var a = pt(W[i] - o, z)
			var b = pt(W[i + 1] - o, z)
			if a.length() > rr * 4 and b.length() > rr * 4 and S.size() > 1:
				break
			var h = Geometry2D.segment_intersects_circle(a, b, Vector2.ZERO, rr)
			var ai = a.length() <= rr
			if not ai and h < 0:
				continue
			var s = a if ai else a.lerp(b, h); var h2 = Geometry2D.segment_intersects_circle(b, a, Vector2.ZERO, rr); var e = b if b.length() <= rr else b.lerp(a, maxf(h2, 0)); mk.draw_line(c + s, c + e, Color.WHITE, 7.5, true); S.append(c + s); S.append(c + e)
		for i in S.size() / 2: mk.draw_line(S[i * 2], S[i * 2 + 1], Color("#1a73e8"), 4.6, true); mk.draw_circle(S[i * 2 + 1], 2.3, Color("#1a73e8"), true, -1, true)
	for q in g.menu.poi.p:
		if q[6] != 2:
			var e = pt(Vector2(q[1], q[2]) - o, z)
			if e.length() < rr - 4:
				mico(c + e, q, 6.6)
	for t in g.life.npc:
		if t.o.visible:
			var q = pt(t.p - o, z)
			if q.length() < rr:
				mk.draw_circle(c + q, 2, Color(0.35, 0.38, 0.45, 0.9), true, -1, true)
	for t in g.cars:
		if not t.get("own", true): continue
		var q = pt(Vector2(t.o.position.x, t.o.position.z) - o, z)
		if q.length() < rr:
			mk.draw_circle(c + q, 3.4, AM, true, -1, true)
	for w in [[g.menu.way, "#1a73e8"], [g.fun.goal, "#ffb648"]]:
		if w[0] != null:
			var q = c + pt(w[0] - o, z).limit_length(rr)
			mk.draw_circle(q, 6.5, INK, true, -1, true)
			mk.draw_circle(q, 5, Color(w[1]), true, -1, true)
	var n = c + pt(Vector2(0, -1), 1).normalized() * (rr - 2); mk.draw_circle(n, 8, Color(0.05, 0.07, 0.11, 0.85), true, -1, true); mk.draw_string(f, n + Vector2(-4.5, 4.5), "С", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	var a = pt(Vector2(sin(g.heading()), cos(g.heading())), 1).normalized(); var s = Vector2(-a.y, a.x); mk.draw_colored_polygon(PackedVector2Array([c + a * 13, c - a * 9 + s * 9.5, c - a * 4, c - a * 9 - s * 9.5]), Color.WHITE); mk.draw_colored_polygon(PackedVector2Array([c + a * 9, c - a * 6 + s * 6, c - a * 2.5, c - a * 6 - s * 6]), Color("#0a84ff"))
var ed := false; var es := "jump"; var eg := 0; var ei := -1; const EG := [["Пешком", ["jump", "run", "fist", "phone", "cam", "gun", "rl", "rr"]], ["С оружием", ["fire", "aim", "rel", "jump", "run", "cr", "rl", "rr", "gun"]], ["В машине", ["jump", "run", "hb", "horn", "wip", "rad", "phone", "cam", "pdn", "pup"]]]
var EP := {}
func edit(): ed = true; eg = 0; es = "jump"; place()
func place(): # места кнопок для выбранного режима
	var A = safe(); var e = Vector2(minf(A.end.x, R.size.x - 16), R.size.y - 8); var ph = Vector2(e.x - 98, maxf(10, 10) + 28); var G = eg == 1; EP = {"jump": e - Vector2(166, 46) if G else e - Vector2(70, 72), "run": e - Vector2(236, 44) if G else e - Vector2(162, 54), "fist": e - Vector2(236, 46), "hb": e - Vector2(238, 48), "phone": ph, "cam": ph + Vector2(60, 0), "gun": ph - Vector2(60, 0), "horn": ph - Vector2(60, 0), "wip": ph - Vector2(120, 0), "rad": ph - Vector2(180, 0), "pup": e - Vector2(306, 118), "pdn": e - Vector2(372, 118), "fire": e - Vector2(72, 74), "aim": e - Vector2(158, 122), "rel": e - Vector2(64, 158), "cr": e - Vector2(300, 42), "rl": e - Vector2(296, 104), "rr": e - Vector2(230, 112)}
func es_(k) -> float: return {"jump": 62.0 if eg == 1 else 88.0, "run": 60.0 if eg == 1 else 70.0, "fist": 52.0, "hb": 58.0, "fire": 88.0, "aim": 62.0, "rel": 50.0, "pdn": 56.0, "pup": 56.0, "rl": 54.0, "rr": 54.0, "cr": 46.0}.get(k, 48.0)
func bc(k) -> Array: var d = g.S.d.get("btn", {}).get(k); return d.duplicate() if d != null else [0.0, 0.0, 1.0]
func setb(k, c):
	if not g.S.d.has("btn"):
		g.S.d.btn = {}
	g.S.d.btn[k] = c
func tools() -> Array:
	var x = R.size.x / 2; return [[Rect2(x - 330, 14, 130, 44), EG[eg][0]], [Rect2(x - 190, 14, 60, 44), "−"], [Rect2(x - 122, 14, 60, 44), "+"], [Rect2(x - 52, 14, 120, 44), "Сбросить"], [Rect2(x + 78, 14, 120, 44), "Готово"]]
func draw_ed():
	R.draw_rect(Rect2(Vector2.ZERO, R.size), Color(0.03, 0.05, 0.09, 0.62))
	for i in 5:
		var t = tools()[i]
		R.draw_style_box(sb.a if i == 4 else sb.d, t[0])
		R.draw_string(f, t[0].position + Vector2(0, 28), t[1], HORIZONTAL_ALIGNMENT_CENTER, t[0].size.x, 16, INK if i == 4 else Color.WHITE)
	txt("Двигай кнопки пальцем. Минус и плюс меняют размер выбранной", Vector2(R.size.x / 2, 84), 14, Color(1, 1, 1, 0.8), 1, fm)
	for k in EG[eg][1]:
		var c = bc(k); var s = es_(k) * c[2]; var p = EP[k] + Vector2(c[0], c[1]) * R.size; var q = style(AM if k == es else Color(0.10, 0.13, 0.19, 0.95), s * 0.36, 1); R.draw_style_box(q, Rect2(p - Vector2(s, s) / 2, Vector2(s, s))); var z = s * 0.52; R.draw_texture_rect(ic[{"hb": "hb", "fist": "fist", "cam": "eye", "rel": "reload", "cr": "crouch", "jump": "gas" if eg == 2 else "jump", "run": "brake" if eg == 2 else "run"}.get(k, k)], Rect2(p - Vector2(z, z) / 2, Vector2(z, z)), false, INK if k == es else Color.WHITE)
func input_ed(e):
	if e is InputEventScreenTouch and e.pressed:
		for i in 5:
			if not tools()[i][0].has_point(e.position): continue
			g.play("ui", -10); var c = bc(es)
			match i:
				0: eg = (eg + 1) % 3; es = EG[eg][1][0]; place()
				1: c[2] = clampf(c[2] - 0.1, 0.6, 1.8); setb(es, c)
				2: c[2] = clampf(c[2] + 0.1, 0.6, 1.8); setb(es, c)
				3: g.S.d.btn = {}
				4: ed = false; g.S.save(); g.hint("Кнопки сохранены")
			return
		for k in EG[eg][1]:
			var c = bc(k)
			if (EP[k] + Vector2(c[0], c[1]) * R.size).distance_to(e.position) < es_(k) * c[2] * 0.6 + 6:
				es = k
				ei = e.index
	elif e is InputEventScreenTouch: ei = -1
	elif e is InputEventScreenDrag and e.index == ei:
		var c = bc(es); var p = EP[es] + Vector2(c[0], c[1]) * R.size + e.relative; p = p.clamp(Vector2(30, 30), R.size - Vector2(30, 30)); p -= EP[es]; c[0] = p.x / R.size.x; c[1] = p.y / R.size.y; setb(es, c)
func _input(e):
	if ed: input_ed(e); return
	if g.menu and g.menu.root.visible: return
	if g.vw.press(e) or g.rad.press(e): return
	if e is InputEventScreenTouch:
		if e.pressed:
			for q in pills:
				if q[0].grow(4).has_point(e.position):
					g.play("ui", -10)
					q[1][1].call()
					at = 0
					return
			for k in B:
				if B[k].v and B[k].p.distance_to(e.position) < B[k].s * 0.5 + 9:
					B[k].on = e.index
					hit(k)
					return
			if mini.visible and e.position.distance_to(mini.position + mini.size / 2) < 70: g.play("ui", -10); g.menu.open("map"); return
			if e.position.x < R.size.x * 0.42 and e.position.y > R.size.y * 0.32 and joy < 0: joy = e.index; j0 = e.position; taps[e.index] = [e.position, Time.get_ticks_msec()]; return
			cams[e.index] = e.position; taps[e.index] = [e.position, Time.get_ticks_msec()]
		else:
			for k in B:
				if B[k].on == e.index:
					B[k].on = -1
			if e.index == joy:
				joy = -1; g.inp = Vector2.ZERO; var n = Time.get_ticks_msec()
				if taps.has(e.index) and n - taps[e.index][1] < 260 and taps[e.index][0].distance_to(e.position) < 26:
					if n - jt < 420: g.gun.toggle_crouch(); jt = 0
					else: jt = n
					taps.erase(e.index)
			if taps.has(e.index) and taps[e.index][0].distance_to(e.position) < 14 and Time.get_ticks_msec() - taps[e.index][1] < 350: g.touch.tap(e.position)
			taps.erase(e.index); cams.erase(e.index); pinch = 0.0
	elif e is InputEventScreenDrag:
		if e.index == joy: g.inp = ((e.position - j0) / 46.0).limit_length(1.0)
		elif cams.has(e.index):
			cams[e.index] = e.position
			if cams.size() == 2:
				var v = cams.values(); var d = v[0].distance_to(v[1])
				if pinch > 0 and g.mode == "drive": g.cd = clampf(g.cd * pinch / d, 4.0, 16.0)
				elif pinch > 0: g.dist = clampf(g.dist * pinch / d, 1.8, 12.0)
				pinch = d
			elif g.mode == "drone": g.ext.D.ty -= e.relative.x * 0.0055; g.ext.D.tp = clampf(g.ext.D.tp - e.relative.y * 0.0045, -1.5, 0.35)
			else: g.yaw -= e.relative.x * 0.0052; g.pit = clampf(g.pit + e.relative.y * 0.004, -0.25, 1.1); g.drag = 1.6
func hit(k):
	match k:
		"jump": if g.mode in ["foot", "ski", "tube"]: g.jump()
		"phone": g.play("ui", -10); g.menu.open("home")
		"cam": g.play("ui", -10); g.zoom()
		"horn": g.play("horn", -8)
		"wip": g.cab.toggle()
		"pdn": g.gbx.paddle(-1)
		"pup": g.gbx.paddle(1)
		"rad": g.rad.open = not g.rad.open; g.play("ui", -10)
		"fist": g.touch.punch()
		"aim": g.gun.aim = not g.gun.aim; g.play("latchl", -14, 1.4)
		"rel": g.gun.reload()
		"gun": g.gun.swap()
		"cr": g.gun.toggle_crouch()
		"rl": g.gun.do_roll(-1)
		"rr": g.gun.do_roll(1)
