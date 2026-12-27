extends CanvasLayer
# кнопки в стиле матового стекла и джойстик
var g; var R: Control; var B := {}; var fps: Label; var spd: Label; var hint: Label; var joy := -1; var j0 := Vector2.ZERO; var jr: Control; var cams := {}; var pinch := 0.0; var ft := 0.0
func _ready():
	R = Control.new(); R.set_anchors_preset(Control.PRESET_FULL_RECT); R.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(R); R.draw.connect(draw_)
	var f = load("res://data/Inter-SemiBold.otf")
	for q in [["jump", "Прыжок", 46], ["run", "Бег", 40], ["act", "Сесть", 40], ["cam", "Камера", 26], ["night", "Ночь", 26], ["hb", "Ручник", 34], ["horn", "Сигнал", 26]]: B[q[0]] = {"t": q[1], "r": float(q[2]), "p": Vector2.ZERO, "on": -1, "v": true}
	fps = lab(f, 15); spd = lab(f, 38); hint = lab(f, 17); B.f = f
func lab(f, s):
	var l := Label.new(); l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5)); l.add_theme_constant_override("shadow_offset_y", 1); R.add_child(l); return l
func safe():
	var s = R.size; var w = Vector2(DisplayServer.window_get_size()); var a = DisplayServer.get_display_safe_area(); var k = s.x / maxf(w.x, 1); if OS.get_name() != "iOS": return Rect2(Vector2.ZERO, s)
	return Rect2(Vector2(a.position) * k, Vector2(a.size) * k)
func _process(dt):
	ft = lerpf(ft, dt, 0.05) if ft > 0 else dt; var A = safe(); var dv = g.mode == "drive"; var e = A.end
	B.jump.p = e - Vector2(84, 92); B.run.p = e - Vector2(190, 66); B.act.p = e - Vector2(178, 170); B.hb.p = e - Vector2(284, 58); B.cam.p = Vector2(e.x - 44, A.position.y + 44); B.night.p = B.cam.p - Vector2(66, 0); B.horn.p = B.cam.p - Vector2(132, 0)
	B.jump.t = "Газ" if dv else "Прыжок"; B.run.t = "Тормоз" if dv else "Бег"; B.act.t = "Выйти" if dv else "Сесть"; B.night.t = "День" if g.nt > 0.5 else "Ночь"
	B.act.v = dv and absf(g.cars[g.ci].vf) < 2.5 or g.mode == "foot" and g.near() >= 0; B.hb.v = dv; B.horn.v = dv; var s = g.mode != "seq"; B.jump.v = s; B.run.v = s
	g.gas = 1.0 if dv and B.jump.on >= 0 else 0.0; g.brake = 1.0 if dv and B.run.on >= 0 else 0.0; g.hb = dv and B.hb.on >= 0; g.run = not dv and B.run.on >= 0
	fps.position = A.position + Vector2(18, 12); fps.text = "%d FPS" % roundi(1.0 / maxf(ft, 1e-4)); spd.visible = dv; spd.text = "%d км/ч" % roundi(absf(g.cars[g.ci].vf) * 3.6); spd.position = Vector2(R.size.x / 2 - spd.size.x / 2, e.y - 64)
	hint.text = g.cars[g.near()].K.n if g.mode == "foot" and g.near() >= 0 else ""; hint.position = Vector2(R.size.x / 2 - hint.size.x / 2, e.y - 50); R.queue_redraw()
func glass(p, r, on):
	R.draw_circle(p + Vector2(0, 2), r + 1, Color(0, 0, 0, 0.16), true, -1, true); R.draw_circle(p, r, Color(0.92, 0.96, 1.0, 0.42 if on else 0.17), true, -1, true); R.draw_arc(p, r - 0.8, 0, TAU, 64, Color(1, 1, 1, 0.34), 1.4, true); R.draw_arc(p, r - 2.2, PI * 1.08, PI * 1.62, 24, Color(1, 1, 1, 0.5), 1.6, true)
func draw_():
	for k in B:
		if k == "f": continue
		var b = B[k]; if not b.v: continue
		glass(b.p, b.r, b.on >= 0); var z = 15 if b.r > 30 else 11; var s = B.f.get_string_size(b.t, HORIZONTAL_ALIGNMENT_LEFT, -1, z); R.draw_string(B.f, b.p + Vector2(-s.x / 2, z * 0.36), b.t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color.WHITE)
	var c = j0 if joy >= 0 else Vector2(safe().position.x + 118, R.size.y - 112); glass(c, 62, false); glass(c + g.inp * 46, 27, joy >= 0)
func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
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
			else: g.yaw -= e.relative.x * 0.0052; g.pit = clampf(g.pit + e.relative.y * 0.004, -0.25, 1.1); g.drag = 1.6
func hit(k):
	match k:
		"jump": if g.mode == "foot": g.jump()
		"act": g.play("ui", -10); g.leave() if g.mode == "drive" else g.enter()
		"cam": g.play("ui", -10); g.zoom()
		"night": g.play("ui", -10); g.nt = 1.0 - g.nt
		"horn": g.play("horn", -8)
