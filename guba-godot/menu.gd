extends CanvasLayer
# планшет: приложения вместо длинного меню
const AM := Color("#ffb648"); const INK := Color("#0c1018"); const BG := Color("#11151d")
const M0 := Vector2(-640, -890); const MS := Vector2(3770, 1660)
const PLACES := [["ТАВРИЯ В", 18, 4], ["Кинотеатр", -264, 141], ["Отель Премьер", -105, 515], ["Порт", 120, 700], ["Особняк", -322, 508], ["Межигорье", 1042, -200], ["Буковель", 2742, 50], ["Прокат", 2650, 40], ["Подъёмник", 2696, 0], ["«Полонина»", 2932, 465], ["Панорама бар", 2756, -780]]
const APP := [["map", "Карта", "34c759", "0d8f3c"], ["job", "Задания", "ff6b5e", "e02d20"], ["taxi", "Такси", "ffd60a", "f0a500"], ["garage", "Гараж", "4aa8ff", "0a66e0"], ["drone", "Дрон", "8e7bff", "5138d6"], ["bank", "Мегабанк", "8a4dff", "4a17b8"], ["shop", "Маркет", "ff7a45", "d6336c"], ["fleet", "Бизнес", "3aa0c9", "0b4f7a"], ["food", "Еда", "ff9f40", "f0640a"], ["bag", "Сумка", "c9a06a", "8a5f2c"], ["act", "Действия", "40d3e0", "0c93a8"], ["gift", "Награды", "ff5fa8", "d81b70"], ["cam", "Фото", "8e95a3", "565c68"], ["moon", "Время", "5b74d8", "27347e"], ["donate", "Донат", "b06bff", "6a22d6"], ["set", "Настройки", "a4a9b3", "6b707b"]]
var g; var root: Control; var frame: Panel; var body: Control; var tab := "home"; var tex: Texture2D; var mapv: Control; var zoom := 0.62; var ctr := Vector2.ZERO; var way = null; var bg: TextureRect; var f1: Font; var f2: Font; var chip: Label; var go_: Button; var poi := {}; var tx2: Texture2D; var pick = null
func st(c, r := 16, b := 0.0, px := 16, py := 9) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.corner_detail = 12; s.set_border_width_all(1 if b > 0 else 0); s.border_color = Color(1, 1, 1, b); s.content_margin_left = px; s.content_margin_right = px; s.content_margin_top = py; s.content_margin_bottom = py; return s
func btn(t, f, on := false) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.mouse_filter = Control.MOUSE_FILTER_PASS; b.add_theme_font_override("font", f1); b.add_theme_font_size_override("font_size", 16); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.custom_minimum_size.y = 42
	for k in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(k, st((AM if on else Color(1, 1, 1, 0.10)).lightened(0.15 if k == "pressed" else 0.0) * (Color(1, 1, 1, 0.4) if k == "disabled" else Color.WHITE), 14))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(k, INK if on else Color.WHITE)
	b.pressed.connect(func(): g.play("ui", -10); f.call()); return b
func lab(t, s := 16, a := 1.0) -> Label: var l := Label.new(); l.text = t; l.add_theme_font_override("font", f1 if a >= 1 else f2); l.add_theme_font_size_override("font_size", s); l.modulate.a = a; return l
func _ready():
	layer = 5; f1 = load("res://data/Inter-SemiBold.otf"); f2 = load("res://data/Inter-Medium.otf"); tex = load("res://tex/gmap.png"); tx2 = load("res://tex/gm2.png"); poi = JSON.parse_string(FileAccess.get_file_as_string("res://data/poi.json")); root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(root); root.visible = false
	bg = TextureRect.new(); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode = TextureRect.STRETCH_SCALE; bg.modulate = Color(0.45, 0.48, 0.55); bg.gui_input.connect(func(e): if e is InputEventMouseButton and not e.pressed: close()); root.add_child(bg)
	frame = Panel.new(); var s := st(BG, 34, 0.18); s.shadow_color = Color(0, 0, 0, 0.45); s.shadow_size = 26; frame.add_theme_stylebox_override("panel", s); root.add_child(frame); body = VBoxContainer.new(); body.add_theme_constant_override("separation", 10); frame.add_child(body)
func open(t := "home"):
	if not root.visible: # фон размывается из текущего кадра
		var tx = get_viewport().get_texture(); var im = tx.get_image() if tx else null
		if im != null and not im.is_empty(): im.resize(300, 138, Image.INTERPOLATE_BILINEAR); im.resize(56, 26, Image.INTERPOLATE_BILINEAR); im.resize(224, 104, Image.INTERPOLATE_CUBIC); bg.texture = ImageTexture.create_from_image(im)
	tab = t
	root.visible = true
	g.inp = Vector2.ZERO
	g.ui.joy = -1
	g.ui.cams.clear()
	for k in g.ui.B:
		g.ui.B[k].on = -1
	ctr = Vector2(g.focus().x, g.focus().z); build(); frame.pivot_offset = frame.size / 2; frame.scale = Vector2(0.94, 0.94); frame.modulate.a = 0; var w = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); w.tween_property(frame, "scale", Vector2.ONE, 0.18); w.tween_property(frame, "modulate:a", 1.0, 0.14)
func close(): root.visible = false; flt.sure = ""; sub_ = ""; g.pad.wait = ""; g.S.save()
func build():
	var v = root.size
	var w = minf(v.x - 150, 1000)
	frame.position = Vector2((v.x - w) / 2, 14)
	frame.size = Vector2(w, v.y - 30)
	body.position = Vector2(26, 18)
	body.size = frame.size - Vector2(52, 34)
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); body.add_child(h); var d = Time.get_datetime_dict_from_system()
	if tab == "home":
		h.add_child(lab("%d:%02d" % [d.hour, d.minute], 34)); var t = lab("%s, %d %s" % [["воскресенье", "понедельник", "вторник", "среда", "четверг", "пятница", "суббота"][d.weekday], d.day, ["января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря"][d.month - 1]], 15, 0.7); t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(t)
	else: h.add_child(icon_btn("back", func(): tab = "home"; build())); var t = lab(APP.filter(func(q): return q[0] == tab)[0][1], 24); t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(t)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sp); var m = lab("Наличные %s%s" % [g.S.money(g.S.d.m), "   Карта " + g.S.money(bank.card()) if bank != null and bank.has() else ""], 17); m.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(m); h.add_child(icon_btn("x", close)); call("p_" + tab)
func icon_btn(i, f) -> Button:
	var b = btn("", f)
	b.icon = load("res://ui/%s.svg" % i)
	b.expand_icon = true
	b.custom_minimum_size = Vector2(46, 46)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, st(Color(1, 1, 1, 0.10 if k == "normal" else 0.2), 16, 0.0, 11, 11))
	return b
func page() -> VBoxContainer:
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.scroll_deadzone = 10; body.add_child(sc); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(v); return v
func row(v, t, s, bs := []) -> HBoxContainer: # строка: название, пояснение и кнопки
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", st(Color(1, 1, 1, 0.055), 18, 0.0, 18, 10))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(h)
	var q := VBoxContainer.new()
	q.add_theme_constant_override("separation", 0)
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q.alignment = BoxContainer.ALIGNMENT_CENTER
	q.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(q)
	q.add_child(lab(t, 17))
	if s != "":
		q.add_child(lab(s, 13, 0.62))
	for b in bs:
		var k = btn(b[0], b[1], b[2] if b.size() > 2 else false); h.add_child(k); k.disabled = b.size() > 3 and b[3]
	return h
func p_home():
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 12); body.add_child(top)
	for q in [["Здоровье", g.S.d.hp, "5fd98a"], ["Сытость", g.S.d.food, "ffb648"]]:
		var b := VBoxContainer.new(); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_constant_override("separation", 5); top.add_child(b); b.add_child(lab("%s %d%%" % [q[0], roundi(q[1])], 13, 0.75)); var p := ProgressBar.new(); p.show_percentage = false; p.value = q[1]; p.custom_minimum_size.y = 8; p.add_theme_stylebox_override("background", st(Color(1, 1, 1, 0.12), 4, 0, 0, 0)); p.add_theme_stylebox_override("fill", st(Color(q[2]), 4, 0, 0, 0)); b.add_child(p)
	if g.fun.cur != null: row(body, g.fun.cur.m.n, g.fun.otxt, [["К заданию", func(): tab = "job"; build(), true]])
	var c := CenterContainer.new(); c.size_flags_vertical = Control.SIZE_EXPAND_FILL; body.add_child(c); var gr := GridContainer.new(); gr.columns = 8; var small = g.fun.cur != null; gr.add_theme_constant_override("h_separation", 8); gr.add_theme_constant_override("v_separation", 6 if small else 20); c.add_child(gr); var z = 78 if small else 92
	for a in APP:
		var b := VBoxContainer.new(); b.custom_minimum_size.x = 106; b.add_theme_constant_override("separation", 5); gr.add_child(b); var k := Button.new(); k.focus_mode = Control.FOCUS_NONE; k.custom_minimum_size = Vector2(z, z); k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; k.icon = load("res://ui/%s.svg" % a[0]); k.expand_icon = true; k.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for s in ["normal", "hover", "pressed"]: k.add_theme_stylebox_override(s, st(Color(a[2]).lerp(Color(a[3]), 0.45 if s == "normal" else 0.1), 24, 0.0, 20, 20))
		k.pressed.connect(func(): g.play("ui", -10); app(a[0])); b.add_child(k); var l = lab(a[1], 14, 0.9); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_child(l)
		if a[0] == "gift" and g.life.due() or a[0] == "fleet" and flt.alert(): var o := Panel.new(); o.add_theme_stylebox_override("panel", st(Color("#ff3b30"), 9, 0, 0, 0)); o.size = Vector2(18, 18); o.position = Vector2(z - 13, -5); o.mouse_filter = Control.MOUSE_FILTER_IGNORE; k.add_child(o)
func app(k):
	if k == "drone":
		close()
		if g.mode != "foot" or g.w.room != null or g.fun.on != "":
			g.hint("Дрон запускают на улице, стоя на земле")
			return
		g.ext.drone_go(); return
	if k == "cam": close(); g.ui.photo = 8.0; return
	tab = k; build()
func p_map():
	mapv = Control.new(); mapv.size_flags_vertical = Control.SIZE_EXPAND_FILL; mapv.clip_contents = true; mapv.draw.connect(draw_map); mapv.gui_input.connect(map_in); var hb := HBoxContainer.new(); hb.size_flags_vertical = Control.SIZE_EXPAND_FILL; hb.add_theme_constant_override("separation", 8); body.add_child(hb); mapv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(mapv)
	var sc := ScrollContainer.new(); sc.custom_minimum_size.x = 236; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; hb.add_child(sc); var li := VBoxContainer.new(); li.size_flags_horizontal = Control.SIZE_EXPAND_FILL; li.add_theme_constant_override("separation", 5); sc.add_child(li); var me = Vector2(g.focus().x, g.focus().z)
	var P = poi.p.duplicate(); P.sort_custom(func(a, b): return Vector2(a[1], a[2]).distance_squared_to(me) < Vector2(b[1], b[2]).distance_squared_to(me))
	for q in P: # список: куда ехать
		var k := Button.new(); k.focus_mode = Control.FOCUS_NONE; k.custom_minimum_size = Vector2(0, 46); k.mouse_filter = Control.MOUSE_FILTER_PASS
		for s in ["normal", "hover", "pressed"]: k.add_theme_stylebox_override(s, st(Color(1, 1, 1, 0.07 if s == "normal" else 0.16), 12, 0, 0, 0))
		li.add_child(k); k.draw.connect(func():
			if pick == q: k.draw_style_box(st(Color("#1a73e8"), 12, 0, 0, 0), Rect2(Vector2.ZERO, k.size))
			k.draw_circle(Vector2(24, 23), 13, Color(q[4]), true, -1, true); k.draw_texture_rect(ico(q[3]), Rect2(13, 12, 22, 22), false); k.draw_string(f1, Vector2(46, 20), q[0], HORIZONTAL_ALIGNMENT_LEFT, k.size.x - 52, 14, Color.WHITE); k.draw_string(f1, Vector2(46, 37), g.nav.dist(Vector2(q[1], q[2]).distance_to(me)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.62)))
		k.pressed.connect(func(): g.play("ui", -10); pick = q; way = Vector2(q[1], q[2]); ctr = way.lerp(me, 0.5); zoom = clampf(minf(mapv.size.x, mapv.size.y) * 0.72 / maxf(way.distance_to(me), 60), 0.2, 1.6); mapv.queue_redraw(); info(); for o in li.get_children(): o.queue_redraw())
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); body.add_child(h)
	h.add_child(btn("+", func(): zoom = minf(zoom * 1.5, 3); mapv.queue_redraw())); h.add_child(btn("−", func(): zoom = maxf(zoom / 1.5, 0.2); mapv.queue_redraw())); h.add_child(btn("Где я", func(): ctr = Vector2(g.focus().x, g.focus().z); mapv.queue_redraw())); chip = lab("", 14, 0.8); chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL; chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER; chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(chip); go_ = btn("Убрать метку", func(): way = null; mapv.queue_redraw(); info()); h.add_child(go_); tx_ = btn("Такси", func(): var t = near_taxi(); if t != null: g.life.taxi(t), true); h.add_child(tx_); dr_ = btn("Поехать", func(): close(), true); h.add_child(dr_); info()
var tx_: Button; var dr_: Button
func near_taxi() -> Variant:
	for s in g.life.TAXI:
		for q in s[1]:
			if way != null and Vector2(q[1], q[2]).distance_to(way) < 45:
				return q
	return null
func info():
	var q = near_taxi()
	tx_.visible = q != null
	if q != null:
		tx_.text = "Такси, " + g.S.money(g.life.cost(q[1]))
	go_.visible = way != null; dr_.visible = way != null; chip.text = "Нажми на место или значок, чтобы поставить метку" if way == null else ("%s, " % pick[0] if pick != null else "До метки ") + "%d м" % roundi(way.distance_to(Vector2(g.focus().x, g.focus().z)))
func w2s(x, z) -> Vector2: return (Vector2(x, z) - ctr) * zoom + mapv.size / 2
var mi_ := {}
func ico(k):
	if not mi_.has(k):
		mi_[k] = load("res://ui/m_%s.svg" % k)
	return mi_[k]
func outl(p, s, z, c, a := 0.0): # подпись с белой обводкой, как на обычной карте
	var w = f1.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; mapv.draw_set_transform(p, a); mapv.draw_string_outline(f1, Vector2(-w / 2, z * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, 5, Color(1, 1, 1, 0.94)); mapv.draw_string(f1, Vector2(-w / 2, z * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c); mapv.draw_set_transform(Vector2.ZERO)
func draw_map():
	var R = Rect2(Vector2.ZERO, mapv.size); mapv.draw_rect(R, Color("#f3f1ea")); mapv.draw_rect(Rect2(w2s(-1640, 770), Vector2(5410, 2400) * zoom), Color("#93d6ec")); mapv.draw_texture_rect(tex, Rect2(w2s(M0.x, M0.y), MS * zoom), false); mapv.draw_texture_rect(tx2, Rect2(w2s(-1640, 770), Vector2(2200, 1100) * zoom), false)
	mapv.draw_rect(Rect2(w2s(1240, -2210), Vector2(2210, 1130) * zoom), Color("#cfe6bd"))
	g.port.map_big(mapv, w2s, zoom)
	for P in [g.nur.rmap, g.nur.mini]:
		var L := PackedVector2Array()
		for v in P: L.append(w2s(v.x, v.y))
		mapv.draw_polyline(L, Color("#8a9099"), maxf(4.0, 15 * zoom), true); mapv.draw_polyline(L, Color("#ffd35c") if P == g.nur.rmap else Color("#4a4f57"), maxf(2.5, 11 * zoom), true)
	if zoom > 0.62:
		for q in poi.n:
			var p = w2s(q[1], q[2])
			if R.has_point(p):
				outl(p, q[0], 11, Color("#5f6368"), q[3])
	var W = g.nav.build(Vector2(g.focus().x, g.focus().z), way) if way != null else PackedVector2Array()
	if W.size() > 1:
		var S := PackedVector2Array()
		for v in W: S.append(w2s(v.x, v.y))
		mapv.draw_polyline(S, Color.WHITE, 8.5, true); mapv.draw_polyline(S, Color("#1a73e8"), 5.0, true)
	var B = []
	for q in poi.p:
		var p = w2s(q[1], q[2])
		if not R.grow(10).has_point(p) or q[6] == 2 and zoom < 0.5:
			continue
		var r = 12.0 if pick == q else 9.5; mapv.draw_circle(p, r + 1.5, Color.WHITE, true, -1, true); mapv.draw_circle(p, r, Color(q[4]), true, -1, true); mapv.draw_texture_rect(ico(q[3]), Rect2(p - Vector2(r, r) * 0.86, Vector2(r, r) * 1.72), false)
		var s = q[5] if q[5] != "" else q[0]; var w = f1.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x / 2 + 3; var ok = true
		for b in B:
			if absf(b.x - p.x) < b.z + w and absf(b.y - p.y) < 14:
				ok = false
		if ok: B.append(Vector3(p.x, p.y, w)); outl(p + Vector2(0, r + 10), s, 12, Color("#2b2f36"))
	for t in g.cars.filter(func(q): return q.get("own", true)): var p = w2s(t.o.position.x, t.o.position.z); mapv.draw_style_box(st(Color.WHITE, 4, 0, 0, 0), Rect2(p - Vector2(6, 6), Vector2(12, 12))); mapv.draw_style_box(st(Color("#0b0d10"), 3, 0, 0, 0), Rect2(p - Vector2(4.5, 4.5), Vector2(9, 9)))
	for q in [[g.fun.goal, AM], [way, Color("#ff453a")]]:
		if q[0] != null:
			var p = w2s(q[0].x, q[0].y)
			mapv.draw_circle(p, 9, Color.WHITE, true, -1, true)
			mapv.draw_circle(p, 6.5, q[1], true, -1, true)
	var p = w2s(g.focus().x, g.focus().z); var a = g.heading(); var d = Vector2(sin(a), cos(a)); var n = Vector2(-d.y, d.x); mapv.draw_colored_polygon(PackedVector2Array([p + d * 16, p - d * 11 + n * 11, p - d * 5, p - d * 11 - n * 11]), Color.WHITE); mapv.draw_colored_polygon(PackedVector2Array([p + d * 11, p - d * 7 + n * 7, p - d * 3, p - d * 7 - n * 7]), Color("#0a84ff"))
var dn = null; var mvd := 0.0
func map_in(e):
	if e is InputEventMouseButton:
		if e.pressed: dn = e.position; mvd = 0.0
		elif dn != null:
			if mvd < 8:
				var p = (e.position - mapv.size / 2) / zoom + ctr
				way = p
				pick = null
				g.play("pop", -10)
				for q in poi.p:
					if w2s(q[1], q[2]).distance_to(e.position) < 20:
						pick = q
						way = Vector2(q[1], q[2])
				mapv.queue_redraw(); info()
			dn = null
	elif e is InputEventMouseMotion and dn != null: mvd += e.relative.length(); ctr -= e.relative / zoom; mapv.queue_redraw()

var jobs; var tk # курсы и работа; транспортная компания
func p_job():
	var v = jobs.page(); var F = g.fun
	if v == null: return
	for m in F.L: var on = F.cur != null and F.cur.m == m; row(v, ("✓ " if g.S.d.done.get(m.id, 0) else "") + m.n, m.d + ". Награда " + g.S.money(m.r), [["Отменить" if on else "Начать", func(): job(m, on), not on]])
func job(m, on):
	if on: g.fun.cur = null; build()
	else: close(); g.fun.begin(m)
func p_taxi():
	var v = page()
	for s in g.life.TAXI:
		v.add_child(lab(s[0], 15, 0.7)); var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 8); gr.add_theme_constant_override("v_separation", 8); v.add_child(gr)
		for q in s[1]: var c := VBoxContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gr.add_child(c); row(c, q[0], "%.1f км" % (Vector2(q[1], q[2]).distance_to(Vector2(g.focus().x, g.focus().z)) / 1000.0), [[g.S.money(g.life.cost(q[1])), func(): g.life.taxi(q), true]])
func p_garage():
	var v = page()
	if g.sal.own().is_empty(): row(v, "Гараж пуст", "Машины продаются в автосалоне у восточного выезда из города", [["Метка на карте", func(): way = g.ckp.pos("sal"); close(); g.hint("Метка на карте")], ["Такси", func(): g.ckp.taxi("sal"), true]])
	for i in range(g.cars.size()).filter(func(q): return g.sal.has_(q)): var c = g.cars[i]; row(v, c.K.n, "Двигатель %d%%%s · %d м отсюда" % [roundi(c.hp), ", пробито колесо" if c.flat >= 0 else "", roundi(c.o.position.distance_to(g.focus()))], [[("Stage %d · " % (g.fix.stg(c) + 1) + g.S.money(g.fix.STG[g.fix.stg(c) + 1][0])) if g.fix.stg(c) < 3 else "Stage 3 ✓", func(): g.fix.stage_up(i); build(), false, g.fix.stg(c) >= 3], ["Цвет", func(): g.life.next_paint(i)], ["Метка", func(): way = Vector2(c.o.position.x, c.o.position.z); g.hint("Метка на карте"); close()], ["Точно продать за %s?" % g.S.money(g.sal.sellp(i)) if sell_ == i else "Продать", func(): sellcar(i)], ["Пригнать, 200 ₴", func(): g.life.bring(i), true]])
	row(v, "Дом на колёсах", "Прицеп с кухней и кроватью", [["Пригнать, 200 ₴", func(): g.life.bring_van(), true]])
func p_food():
	var v = page()
	for q in g.life.FOOD:
		row(v, q[0], "Сытость +%d" % q[2], [[g.S.money(q[1]), func(): food(q), true]])
func food(q):
	if g.life.pay(q[1]):
		g.life.eat(q[2]); g.hint(q[0] + ". Приятного аппетита!")
		if g.mode == "foot" and g.gun.eq == "": close(); g.hd.eat(g.life.FOOD.find(q))
		else: build()
func p_bag():
	var v = page(); var S = g.S; var n := 0
	for q in [["ski", "Лыжи", "Прокат"], ["board", "Сноуборд", "Прокат"], ["sled", "Снегоход", "Прокат, ждёт в Буковеле"], ["pass", "Скипас", "На все подъёмники"], ["sk", "Коньки", "Надень их у льда"], ["sh", "Лопата", "Для сугробов на дороге"]]:
		if S.d.get(q[0], 0):
			row(v, q[1], q[2])
			n += 1
	for k in g.fix.SHOP:
		if S.d.get("tl", {}).get(k[0], 0):
			row(v, k[1] + (" × %d" % S.d.tl[k[0]] if k[0] == "seal" else ""), k[3])
			n += 1
	for k in S.d.inv:
		if g.izm.D.KT.has(k):
			row(v, "%s × %d" % [g.izm.D.KT[k].n, S.d.inv[k]], "Можно поставить на улице или положить в багажник")
			n += 1
	if not n: row(v, "Пока пусто", "Украшения и инструменты продаются в «ТАВРИИ В», лыжи в прокате Буковеля")
	for k in S.d.best: row(v, "Рекорд: " + g.w.B.data.ln[k], "%d:%02d" % [int(S.d.best[k]) / 60, int(S.d.best[k]) % 60])
func hero_(i): g.hero.skin(i); g.S.d.skin = i; g.S.save(); build()
func p_act():
	var v = page(); var s = g.hero.ski; row(v, "Персонаж: " + ("Данубий" if s else "Зимний"), "Парень из Измаила: олива, футболка, спортивные штаны" if s else "Красная парка, шапка и борода", [["Зимний", func(): hero_(0), s == 0], ["Данубий", func(): hero_(1), s == 1]])
	
	for q in [["Помахать", "Привет прохожим", "Wave"], ["Присесть", "Осмотреть следы на снегу", "Crouch"], ["Показать рукой", "Указать направление", "Reach"]]:
		row(v, q[0], q[1], [["Сделать", func(): close(); if g.mode == "foot": g.hero.shot(q[2]), true]])
const PACK := [[100, 10], [500, 60], [2000, 300], [10000, 2000]]
var flt
func p_shop(): flt.shop()
func p_fleet(): flt.fleet()
func p_bank(): flt.bankp()
var bank; var sell_ := -1
func sellcar(i): # вторая проверка перед продажей
	if sell_ == i: sell_ = -1; g.sal.sell(i)
	else: sell_ = i
	build()
func p_donate(): # магазин: всё бесплатно и без ограничений, настоящих платежей нет
	var v = page(); var d = g.S.d; row(v, "Кристаллы: %d" % int(d.cry), "Всё бесплатно и сколько угодно раз. Настоящие деньги не списываются")
	var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 8); gr.add_theme_constant_override("v_separation", 8); v.add_child(gr)
	for q in PACK: var c := VBoxContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gr.add_child(c); row(c, "%d кристаллов" % q[0], "и ещё %d в подарок" % q[1], [["0 ₴", func(): d.cry += q[0] + q[1]; g.S.save(); g.play("coin", -6); build(), true]])
	v.add_child(lab("Концерт на стадионе Бешикташ", 15, 0.7)); var A = g.std.artist(); var L = g.std.songs(); var own_ = L[0].a != "ONYX FM"
	row(v, ("Концерт: " + A) if A != "" and own_ else "Концерт на стадионе", "Сцена, прожекторы, салют и толпа. Играют песни из папки ONYX RP: %d" % L.size() if own_ else "Положи свои mp3 в папку ONYX RP в «Файлах», тогда на сцене заиграют они", [["Идёт", func(): pass, true, true]] if g.std.on else [["300 кристаллов", func(): buy(300, func(): close(); g.std.buy()), true]])
	if own_ and L.size() > 1:
		for k in mini(L.size(), 6): row(v, L[k].t, "Начать концерт с этой песни", [["300 кристаллов", func(): buy(300, func(): close(); g.std.buy(k)), true]])
	v.add_child(lab("Оружие", 15, 0.7))
	for n in g.gun.G: var q = g.gun.G[n]; var h = d.guns.has(n); row(v, q.n, "%d патронов в магазине%s" % [q.mag, ", стреляет очередью" if q.auto else ""], [["В руки", func(): close(); g.gun.equip(n), true]] if h else [["%d кристаллов" % q.c, func(): buy(q.c, func(): d.guns[n] = 1; g.gun.equip(n)), true]])
	row(v, "Патроны, 300 штук", "Сейчас %d" % int(d.amo), [["20 кристаллов", func(): buy(20, func(): d.amo += 300), true]])
	v.add_child(lab("Деньги", 15, 0.7))
	for q in [[50000, 50], [500000, 300], [5000000, 2000]]:
		row(v, g.S.money(q[0]), "Сразу на карту «Мегабанка»", [["%d кристаллов" % q[1], func(): buy(q[1], func(): bank.add(q[0], "Пополнение из «Доната»")), true]])
	v.add_child(lab("Инструменты и вещи", 15, 0.7)); row(v, "Полный набор", "Чемодан с инструментами, домкрат, лопата, скипас", [["150 кристаллов", func(): buy(150, func(): d.tl.kit = 1; d.tl.jack = 1; d.sh = 1; d["pass"] = 1; for i in g.cars.size(): g.touch.load_(i)), true]])
func buy(c, f):
	if g.S.d.cry < c: g.play("ui", -6, 0.7); g.hint("Нужно %d кристаллов. Возьми их выше, это бесплатно" % c); build(); return
	g.S.d.cry -= c; f.call(); g.S.save(); g.play("done", -6); build()
func p_gift():
	var v = page(); var d = g.S.d; var day = Time.get_date_string_from_system(); var can = d.day != day; var k = int(d.dn) % 7
	row(v, "Награда за сегодня" if can else "Сегодня уже получено", "День %d из 7" % (k + 1) if can else "Заходи завтра", [["Забрать " + g.S.money(300 + k * 200), func(): d.day = day; d.dn += 1; get_(300 + k * 200), true]] if can else [])
	row(v, "Новогодний подарок", "Уже открыт" if d.gift else "Деньги к Новому 2027 году", [] if d.gift else [["Открыть", func(): d.gift = 1; get_(2027), true]]); v.add_child(lab("Опыт: %d" % int(d.xp), 15, 0.7))
	for i in g.life.LV.size(): var L = g.life.LV[i]; row(v, "Уровень %d" % (i + 1), "Нужно %d опыта. Награда %s" % [L, g.S.money(g.life.RW[i])], [["Получено" if d.lv > i else "Забрать", func(): d.lv = i + 1; get_(g.life.RW[i]), true, d.lv > i]] if d.lv > i or d.lv == i and d.xp >= L else [])
func get_(c): g.S.d.m += c; g.S.save(); g.play("cash", -6); build()
func p_moon():
	var v = page(); var n = g.nt > 0.5; row(v, "Сейчас " + ("ночь" if n else "день"), "Ночью горят гирлянды и фонари, над горой бывает северное сияние", [["День", func(): g.nt = 0.0; build(), not n], ["Ночь", func(): g.nt = 1.0; build(), n]])
	var wx = int(g.S.d.set.get("wx", 0)); var W = []
	for i in 3: W.append([["Сама", "Тихо", "Метель"][i], func(): g.S.d.set.wx = i; g.S.save(); build(), wx == i])
	row(v, "Погода", "Сама: метель приходит волнами. В Стамбуле снега нет", W)
	tog(v, "Северное сияние", "Над Буковелем, только ночью", "aur", true)
func slider(p, t, k, a, b, d):
	var h = row(p, t, ""); var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = 0.05; s.value = g.S.d.set.get(k, d); s.custom_minimum_size = Vector2(300, 40); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.add_theme_stylebox_override("slider", st(Color(1, 1, 1, 0.16), 4, 0, 0, 4)); s.add_theme_stylebox_override("grabber_area", st(AM, 4, 0, 0, 4)); s.add_theme_stylebox_override("grabber_area_highlight", st(AM, 4, 0, 0, 4)); h.add_child(s); var v = lab("%d%%" % roundi(s.value * 100)); v.custom_minimum_size.x = 56; v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(v); s.value_changed.connect(func(x): v.text = "%d%%" % roundi(x * 100); g.S.d.set[k] = x; g.apply())
func tog(p, t, s, k, d): var on = g.S.d.set.get(k, d); row(p, t, s, [["Вкл" if on else "Выкл", func(): g.S.d.set[k] = not on; g.apply(); build(), on]])
var sub_ := ""
func vw_():
	if g.mode != "drive": g.hint("Сначала сядь в машину"); return
	close(); g.vw.start()
func p_set():
	var v = page()
	if sub_ == "pad": row(v, "К настройкам", "", [["Назад", func(): sub_ = ""; g.pad.wait = ""; build()]]); g.pad.page(v); return
	row(v, "Версия " + str(Engine.get_meta("ver", "0.11")), "Обновления кладутся в «Файлы» → «На iPhone» → ONYX RP"); row(v, "Лаунчер ONYX RP", "Имя, сервер, герой и место старта. Прогресс сохранится", [["Выйти", func(): g.S.save(); g.save_cars(); get_tree().change_scene_to_file("res://lau.tscn")]]); tog(v, "Имя над героем", String(g.S.d.get("nick", "")), "tag", true); row(v, "Расстановка кнопок", "Перетащи кнопки ходьбы, стрельбы и машины, поменяй размер", [["Настроить", func(): close(); g.ui.edit(), true]]); row(v, "Геймпад", "8BitDo и другие. Можно назначить любую кнопку", [["Настроить", func(): sub_ = "pad"; build(), true]]); row(v, "Вид из салона", "Положение глаз, наклон и угол обзора, своё для каждой машины", [["Настроить", vw_, true]]); var GR := []
	for i in 3: GR.append([["По бокам", "Снизу", "Одной рукой"][i], func(): g.S.d.set.grip = i; g.S.save(); build(), int(g.opt("grip", 0)) == i])
	var DR := []
	for i in 3: DR.append([g.DRV[i][0], func(): g.drv(i); build(), int(g.opt("drv", 0)) == i])
	row(v, "Управление машиной", ["Спокойно и точно, для обычной езды", "Мягкий центр и точный руль на скорости", "Газ в повороте срывает зад, машина едет боком"][int(g.opt("drv", 0))], DR)
	row(v, "Руки на руле", "Одной рукой: правая лежит на рычаге", GR); tog(v, "Лепестки всегда", "M5 и Порше переключаются только вручную. Выключено: после лепестка автомат сам вернётся", "pm", false); slider(v, "Быстрота руля", "sr", 0.4, 2.2, 1.0); slider(v, "Мягкость у центра", "sc", 1.0, 2.4, 1.35); slider(v, "Угол поворота", "sa", 0.6, 1.5, 1.0); slider(v, "Спокойнее на скорости", "ss", 0.4, 2.0, 1.0); slider(v, "Разгон машин", "acc", 0.4, 1.4, 1.0); slider(v, "Громкость", "vol", 0.0, 1.0, 0.8); slider(v, "Чёткость картинки", "res", 0.5, 1.0, 0.85)
	tog(v, "Мини-карта севером вверх", "Карта стоит, крутится только стрелка", "north", false)
	tog(v, "Тени", "Без них FPS выше", "shad", true); tog(v, "Машины на дорогах", "Встречные и попутные", "npc", true); tog(v, "Прохожие", "Люди на тротуарах и в Буковеле", "ped", true); tog(v, "Сугробы", "Лопата, отвал или разгон", "drift", true); tog(v, "Поломки", "Двигатель и колёса от сильных ударов", "dmg", true); tog(v, "Парктроник", "Пищит, когда сдаёшь назад", "park", true); tog(v, "Карта на экране машины", "Или заставка с часами. Можно нажать на сам экран в салоне", "cmap", true); tog(v, "Счётчик FPS", "", "fps", true); tog(v, "Предел 60 FPS", "Меньше греется и дольше держит заряд", "f60", false)
	var l = lab("Схема улиц Измаила: © участники OpenStreetMap, ODbL. Звуки: Kenney, SFX Kit by Wyzowl, Freesound (CC0). M5: JUST GAME, Sketchfab, CC BY 4.0, изменена. G63: Outlaw Games, Sketchfab, CC BY-NC 4.0, изменён. Porsche GT3 RS: Black Snow, Sketchfab, CC BY 4.0, изменён. Трасса Nürburgring GP: Dave Love, Sketchfab, CC BY 4.0, изменена. Текстуры Poly Haven (CC0). Руки: WebXR Input Profiles (MIT). Шрифт Inter (OFL). Движок Godot (MIT).", 12, 0.6); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
