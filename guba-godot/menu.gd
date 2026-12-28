extends CanvasLayer
# меню: карта, настройки, вещи
var g; var root: Control; var box: Control; var tab := "map"; var tex: Texture2D; var mapv: Control; var zoom := 0.36; var ctr := Vector2.ZERO; var way = null
const M0 := Vector2(-640, -890); const MS := Vector2(3770, 1660)
const PLACES := [["ТАВРИЯ В", 18, 4], ["Кинотеатр", -264, 141], ["Отель Премьер", -105, 515], ["Порт", 120, 700], ["Особняк", -322, 508], ["Межигорье", 1042, -200], ["Буковель", 2742, 50], ["Прокат", 2650, 40], ["Подъёмник", 2696, 0], ["«Полонина»", 2932, 465], ["Панорама бар", 2756, -780]]
func st(c, r := 16, b := 0.25) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_border_width_all(1); s.border_color = Color(1, 1, 1, b); s.content_margin_left = 16; s.content_margin_right = 16; s.content_margin_top = 9; s.content_margin_bottom = 9; return s
func btn(t, f, on := false) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", load("res://data/Inter-SemiBold.otf")); b.add_theme_font_size_override("font_size", 16); var n = st(Color(0.2, 0.52, 1, 0.85) if on else Color(1, 1, 1, 0.10)); for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, n)
	b.pressed.connect(func(): g.play("ui", -10); f.call()); return b
func lab(t, s := 16) -> Label: var l := Label.new(); l.text = t; l.add_theme_font_override("font", load("res://data/Inter-Medium.otf")); l.add_theme_font_size_override("font_size", s); return l
func _ready():
	layer = 5; tex = load("res://tex/map.webp"); root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(root); root.visible = false
	var bg := ColorRect.new(); bg.color = Color(0.03, 0.05, 0.09, 0.72); bg.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(bg); box = VBoxContainer.new(); box.set_anchors_preset(Control.PRESET_FULL_RECT); box.offset_left = 70; box.offset_right = -70; box.offset_top = 18; box.offset_bottom = -22; box.add_theme_constant_override("separation", 12); root.add_child(box)
func open(t := "map"): tab = t; root.visible = true; get_tree().paused = false; g.inp = Vector2.ZERO; ctr = Vector2(g.focus().x, g.focus().z); build()
func close(): root.visible = false; g.S.save()
func build():
	for c in box.get_children(): c.queue_free()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); box.add_child(h)
	for q in [["map", "Карта"], ["job", "Задания"], ["set", "Настройки"], ["inv", "Вещи"]]: h.add_child(btn(q[1], func(): tab = q[0]; build(), tab == q[0]))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sp); h.add_child(btn("Закрыть", close))
	if tab == "map": map_tab()
	elif tab == "job": job_tab()
	elif tab == "set": set_tab()
	else: inv_tab()
func map_tab():
	mapv = Control.new(); mapv.size_flags_vertical = Control.SIZE_EXPAND_FILL; mapv.clip_contents = true; mapv.draw.connect(draw_map); mapv.gui_input.connect(map_in); box.add_child(mapv); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); box.add_child(h)
	h.add_child(btn("+", func(): zoom = minf(zoom * 1.5, 3); mapv.queue_redraw())); h.add_child(btn("−", func(): zoom = maxf(zoom / 1.5, 0.25); mapv.queue_redraw())); h.add_child(btn("Где я", func(): ctr = Vector2(g.focus().x, g.focus().z); mapv.queue_redraw()))
	if way != null: h.add_child(btn("Убрать метку", func(): way = null; build()))
	h.add_child(lab("Нажми на карту, чтобы поставить метку", 14))
func w2s(x, z) -> Vector2: return (Vector2(x, z) - ctr) * zoom + mapv.size / 2
func draw_map():
	mapv.draw_rect(Rect2(Vector2.ZERO, mapv.size), Color("#dfe6ee")); mapv.draw_texture_rect(tex, Rect2(w2s(M0.x, M0.y), MS * zoom), false); var f = load("res://data/Inter-SemiBold.otf")
	for q in PLACES:
		var p = w2s(q[1], q[2]); var ww = f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x; mapv.draw_circle(p, 4, Color("#1f6fff"), true, -1, true); mapv.draw_style_box(st(Color(0.05, 0.08, 0.14, 0.75), 8, 0.2), Rect2(p + Vector2(8, -11), Vector2(ww + 12, 20))); mapv.draw_string(f, p + Vector2(14, 4), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	for c in g.cars: mapv.draw_circle(w2s(c.o.position.x, c.o.position.z), 3.5, Color("#ff9d2e"), true, -1, true)
	if way != null: mapv.draw_circle(w2s(way.x, way.y), 7, Color("#ff3b4e"), true, -1, true)
	var p = w2s(g.focus().x, g.focus().z); var a = g.heading(); var d = Vector2(sin(a), cos(a)); var n = Vector2(-d.y, d.x); mapv.draw_colored_polygon(PackedVector2Array([p + d * 12, p - d * 8 + n * 8, p - d * 4, p - d * 8 - n * 8]), Color("#0a63ff"))
var dn = null; var mvd := 0.0
func map_in(e):
	if e is InputEventMouseButton:
		if e.pressed: dn = e.position; mvd = 0.0
		elif dn != null:
			if mvd < 8: var p = (e.position - mapv.size / 2) / zoom + ctr; way = p; g.play("pop", -10); build()
			dn = null
	elif e is InputEventMouseMotion and dn != null: mvd += e.relative.length(); ctr -= e.relative / zoom; mapv.queue_redraw()
func slider(p, t, k, a, b, d):
	var h := HBoxContainer.new(); var l = lab(t); l.custom_minimum_size.x = 330; h.add_child(l); var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = 0.05; s.value = g.S.d.set.get(k, d); s.custom_minimum_size = Vector2(320, 34); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(s); var v = lab("%d%%" % roundi(s.value * 100)); h.add_child(v); s.value_changed.connect(func(x): g.S.d.set[k] = x; v.text = "%d%%" % roundi(x * 100); g.apply()); p.add_child(h)
func tog(p, t, k, d): p.add_child(btn(t + (": да" if g.S.d.set.get(k, d) else ": нет"), func(): g.S.d.set[k] = not g.S.d.set.get(k, d); g.apply(); build(), g.S.d.set.get(k, d)))
func set_tab():
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; box.add_child(sc); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); sc.add_child(v)
	slider(v, "Быстрота руля", "sr", 0.4, 1.8, 1.0); slider(v, "Угол поворота", "sa", 0.6, 1.4, 1.0); slider(v, "Разгон машин", "acc", 0.4, 1.4, 1.0); slider(v, "Громкость", "vol", 0.0, 1.0, 0.8); slider(v, "Чёткость картинки (ниже — больше FPS)", "res", 0.5, 1.0, 0.85)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h); tog(h, "Тени", "shad", true); tog(h, "Метель в горах", "storm", true); tog(h, "Зеркало в салоне", "mir", true); tog(h, "Поломки", "dmg", true); tog(h, "Сугробы", "drift", true); tog(h, "Счётчик FPS", "fps", true); tog(h, "Предел 60 FPS", "f60", false)
	v.add_child(lab("Звуки: Kenney, SFX Kit by Wyzowl, Freesound (CC0). M5: JUST GAME, Sketchfab, CC BY 4.0, изменена.\nТекстуры Poly Haven (CC0). Шрифт Inter (OFL). Движок Godot (MIT).", 12))
func inv_tab():
	var S = g.S; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); box.add_child(v); v.add_child(lab("Деньги: " + S.money(S.d.m), 22)); var n := 0
	for q in [["ski", "Лыжи (прокат)"], ["board", "Сноуборд (прокат)"], ["sled", "Снегоход (прокат)"], ["pass", "Скипас"]]: if S.d[q[0]]: v.add_child(lab("• " + q[1])); n += 1
	for k in g.fix.SHOP: if S.d.tl.get(k[0], 0): v.add_child(lab("• " + k[1] + (" × %d" % S.d.tl[k[0]] if k[0] == "seal" else ""))); n += 1
	if S.d.get("sh", 0): v.add_child(lab("• Лопата")); n += 1
	for k in S.d.inv: if g.izm.D.KT.has(k): v.add_child(lab("• %s × %d" % [g.izm.D.KT[k].n, S.d.inv[k]])); n += 1
	if not n: v.add_child(lab("Пока пусто. Украшения продаются в «ТАВРИИ В», лыжи — в прокате Буковеля."))
	for k in S.d.best: v.add_child(lab("Рекорд, %s: %d:%02d" % [g.w.B.data.ln[k], int(S.d.best[k]) / 60, int(S.d.best[k]) % 60]))

func job_tab():
	var F = g.fun; var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; box.add_child(sc); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 7); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(v)
	for m in F.L:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h); var on = F.cur != null and F.cur.m == m; var t := VBoxContainer.new(); t.add_theme_constant_override("separation", 0); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.add_child(lab(("✓ " if g.S.d.done.get(m.id, 0) else "") + m.n + "  ·  " + g.S.money(m.r), 17)); var l = lab(m.d, 13); l.modulate.a = 0.7; t.add_child(l); h.add_child(t)
		h.add_child(btn("Отменить" if on else "Начать", func(): if on: F.cur = null; build()
		else: F.begin(m); close(), not on))
