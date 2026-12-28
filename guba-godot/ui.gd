extends CanvasLayer
# кнопки в стиле матового стекла и джойстик
var g; var R: Control; var B := {}; var fps: Label; var spd: Label; var hint: Label; var joy := -1; var j0 := Vector2.ZERO; var jr: Control; var cams := {}; var pinch := 0.0; var ft := 0.0
func _ready():
	R = Control.new(); R.set_anchors_preset(Control.PRESET_FULL_RECT); R.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(R); R.draw.connect(draw_)
	var f = load("res://data/Inter-SemiBold.otf")
	for q in [["jump", "Прыжок", 46], ["run", "Бег", 40], ["cam", "Камера", 26], ["night", "Ночь", 26], ["hb", "Ручник", 34], ["horn", "Сигнал", 26], ["menu", "Меню", 26]]: B[q[0]] = {"t": q[1], "r": float(q[2]), "p": Vector2.ZERO, "on": -1, "v": true}
	fps = lab(f, 15); spd = lab(f, 38); hint = lab(f, 17); purse = lab(f, 20); B.f = f; hint.modulate.a = 0
	mini = Control.new(); mini.custom_minimum_size = Vector2(128, 128); mini.size = Vector2(128, 128); mini.clip_contents = true; mini.mouse_filter = Control.MOUSE_FILTER_IGNORE; R.add_child(mini); mini.draw.connect(draw_mini)
	fd = ColorRect.new(); fd.color = Color(0, 0, 0, 0); fd.set_anchors_preset(Control.PRESET_FULL_RECT); fd.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(fd)
	for k in 2:
		var s := StyleBoxFlat.new(); s.set_corner_radius_all(19); s.bg_color = Color(0.92, 0.96, 1.0, 0.18) if k == 0 else Color(0.20, 0.52, 1.0, 0.78); s.set_border_width_all(1); s.border_color = Color(1, 1, 1, 0.38); s.shadow_color = Color(0, 0, 0, 0.18); s.shadow_size = 3; s.anti_aliasing = true; psb[k] = s
func lab(f, s):
	var l := Label.new(); l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5)); l.add_theme_constant_override("shadow_offset_y", 1); R.add_child(l); return l
func safe():
	var s = R.size; var w = Vector2(DisplayServer.window_get_size()); var a = DisplayServer.get_display_safe_area(); var k = s.x / maxf(w.x, 1); if OS.get_name() != "iOS": return Rect2(Vector2.ZERO, s)
	return Rect2(Vector2(a.position) * k, Vector2(a.size) * k)
func _process(dt):
	ft = lerpf(ft, dt, 0.05) if ft > 0 else dt; var A = safe(); var dv = g.mode == "drive"; var e = A.end
	B.jump.p = e - Vector2(84, 92); B.run.p = e - Vector2(190, 66); B.hb.p = e - Vector2(284, 58); B.cam.p = Vector2(e.x - 44, A.position.y + 44); B.night.p = B.cam.p - Vector2(66, 0); B.menu.p = B.cam.p - Vector2(132, 0); B.horn.p = B.cam.p - Vector2(198, 0)
	var sl = g.mode in ["ski", "tube", "sled"]; var dn = g.mode == "drone"; B.jump.t = "Выше" if dn else "Газ" if dv or g.mode == "sled" else "Прыжок"; B.run.t = "Ниже" if dn else "Тормоз" if dv or sl else "Бег"; B.night.t = "День" if g.nt > 0.5 else "Ночь"
	B.hb.v = dv; B.horn.v = dv; var s = not g.mode in ["seq", "busy"]; B.jump.v = s; B.run.v = s
	g.gas = 1.0 if (dv or dn or g.mode == "sled") and B.jump.on >= 0 else 0.0; g.brake = 1.0 if (dv or dn or sl) and B.run.on >= 0 else 0.0; g.hb = dv and B.hb.on >= 0; g.run = g.mode == "foot" and B.run.on >= 0
	fps.position = A.position + Vector2(18, 40); fps.text = "%d FPS" % roundi(1.0 / maxf(ft, 1e-4)); var v = absf(g.cars[g.ci].vf) if dv else g.sp; spd.visible = dv or sl; spd.text = "%d км/ч" % roundi(v * 3.6); spd.position = Vector2(R.size.x / 2 - spd.size.x / 2, e.y - 64)
	purse.text = g.S.money(g.S.d.m) + (" · скипас" if g.S.d["pass"] else " · билеты: %d" % g.S.d.tk if g.S.d.tk > 0 else ""); purse.position = A.position + Vector2(18, 10)
	tt -= dt; hint.modulate.a = clampf(tt * 2, 0, 1); hint.size.x = 0; hint.position = Vector2(R.size.x / 2 - hint.size.x / 2, A.position.y + (210 if g.fun.ms else 60))
	at -= dt
	if at <= 0: at = 0.15; list = g.acts() if g.mode != "seq" else []
	fps.visible = g.opt("fps", true); mini.queue_redraw(); mini.position = A.position + Vector2(18, 68); mini.visible = g.w.room == null; pills.clear(); var y = e.y - 170
	for i in list.size():
		var q = list[i]; var ww = B.f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 34; var c = i / 5; pills.append([Rect2(e.x - 24 - ww - c * 250, y - (i % 5) * 46, ww, 38), q])
	R.queue_redraw()
	fd.color.a = 0.0 if g.fadeq == null else clampf(g.fadeq.t / 0.3, 0, 1) if g.fadeq.t < 0.45 else clampf((0.9 - g.fadeq.t) / 0.4, 0, 1)
var mini: Control; var purse: Label; var tt := 0.0; var at := 0.0; var list := []; var pills := []; var fd: ColorRect; var psb := {}
func toast(t): hint.text = t; tt = clampf(t.length() * 0.075, 2.5, 7)
func glass(p, r, on):
	R.draw_circle(p + Vector2(0, 2), r + 1, Color(0, 0, 0, 0.16), true, -1, true); R.draw_circle(p, r, Color(0.92, 0.96, 1.0, 0.42 if on else 0.17), true, -1, true); R.draw_arc(p, r - 0.8, 0, TAU, 64, Color(1, 1, 1, 0.34), 1.4, true); R.draw_arc(p, r - 2.2, PI * 1.08, PI * 1.62, 24, Color(1, 1, 1, 0.5), 1.6, true)
func draw_():
	for k in B:
		if k == "f": continue
		var b = B[k]; if not b.v: continue
		glass(b.p, b.r, b.on >= 0); var z = 15 if b.r > 30 else 11; var s = B.f.get_string_size(b.t, HORIZONTAL_ALIGNMENT_LEFT, -1, z); R.draw_string(B.f, b.p + Vector2(-s.x / 2, z * 0.36), b.t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color.WHITE)
	for q in pills: R.draw_style_box(psb[1 if q[1][2] else 0], q[0]); R.draw_string(B.f, q[0].position + Vector2(17, 25), q[1][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	if g.fun.otxt != "":
		var os = B.f.get_string_size(g.fun.otxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16); var op = Vector2(safe().position.x + 160, safe().position.y + 14 + ([0, 118, 160][g.fun.ms])); R.draw_style_box(psb[0], Rect2(op, Vector2(os.x + 32, 34))); R.draw_string(B.f, op + Vector2(16, 23), g.fun.otxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ffe08a"))
	if g.fun.ms == 1 or g.fun.ms == 2 and not g.scr.has.has(g.ci):
		var mw = Vector2(300, 107) if g.fun.ms == 1 else Vector2(420, 150); var mp = Vector2(R.size.x / 2 - mw.x / 2, 8); R.draw_rect(Rect2(mp - Vector2(4, 4), mw + Vector2(8, 8)), Color(0.05, 0.06, 0.08, 0.95)); R.draw_set_transform(Vector2(mp.x + mw.x, mp.y), 0, Vector2(-1, 1)); R.draw_texture_rect(g.fun.sv.get_texture(), Rect2(Vector2.ZERO, mw), false); R.draw_set_transform(Vector2.ZERO)
	if hint.modulate.a > 0.01: psb[0].bg_color.a = 0.0; var hs := StyleBoxFlat.new(); hs.set_corner_radius_all(14); hs.bg_color = Color(0.05, 0.08, 0.13, 0.5 * hint.modulate.a); R.draw_style_box(hs, Rect2(hint.position - Vector2(16, 7), hint.size + Vector2(32, 14))); psb[0].bg_color.a = 0.18
	var c = j0 if joy >= 0 else Vector2(safe().position.x + 118, R.size.y - 112); glass(c, 62, false); glass(c + g.inp * 46, 27, joy >= 0)
func _input(e):
	if g.menu and g.menu.root.visible: return
	if e is InputEventScreenTouch:
		if e.pressed:
			for q in pills:
				if q[0].grow(5).has_point(e.position): g.play("ui", -10); q[1][1].call(); at = 0; return
			for k in B:
				if k == "f": continue
				var b = B[k]
				if b.v and b.p.distance_to(e.position) < b.r + 8: b.on = e.index; hit(k); return
			if e.position.x < R.size.x * 0.42 and e.position.y > R.size.y * 0.3 and joy < 0: joy = e.index; j0 = e.position; return
			cams[e.index] = e.position
		else:
			for k in B: if k != "f" and B[k].on == e.index: B[k].on = -1
			if e.index == joy: joy = -1; g.inp = Vector2.ZERO
			cams.erase(e.index); pinch = 0.0
	elif e is InputEventScreenDrag:
		if e.index == joy: var d = (e.position - j0) / 46.0; g.inp = d.limit_length(1.0)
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
		"menu": g.play("ui", -10); g.menu.open()
		"cam": g.play("ui", -10); g.zoom()
		"night": g.play("ui", -10); g.nt = 1.0 - g.nt
		"horn": g.play("horn", -8)

func draw_mini():
	var p = g.focus(); var z = 0.55; var c = Vector2(64, 64); var T = load("res://tex/map.webp"); mini.draw_texture_rect(T, Rect2((g.menu.M0 - Vector2(p.x, p.z)) * z + c, g.menu.MS * z), false); mini.draw_rect(Rect2(Vector2.ZERO, Vector2(128, 128)), Color(1, 1, 1, 0.5), false, 2.0)
	for q in g.cars: mini.draw_circle((Vector2(q.o.position.x - p.x, q.o.position.z - p.z)) * z + c, 3, Color("#ff9d2e"), true, -1, true)
	if g.menu.way != null: mini.draw_circle(((g.menu.way - Vector2(p.x, p.z)) * z).limit_length(60) + c, 4.5, Color("#ff3b4e"), true, -1, true)
	if g.fun.goal != null: mini.draw_circle(((g.fun.goal - Vector2(p.x, p.z)) * z).limit_length(60) + c, 5, Color("#ffc83a"), true, -1, true)
	var a = g.heading(); var d = Vector2(sin(a), cos(a)); var n = Vector2(-d.y, d.x); mini.draw_colored_polygon(PackedVector2Array([c + d * 9, c - d * 6 + n * 6, c - d * 3, c - d * 6 - n * 6]), Color("#0a63ff"))
