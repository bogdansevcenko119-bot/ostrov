extends RefCounted
# телефон: «Маркет» (онлайн-магазин) и «Флот» (управление контейнеровозом)
const GR := Color("#5fd98a"); const RD := Color("#ff6b5e"); const BL := Color("#4aa8ff")
var g; var m; var F; var sub := "main"; var sure := ""; var t := 0.0; var live := []; var sc: ScrollContainer; var nm_ := "ONYX STAR"
func setup(g_, m_): g = g_; m = m_; F = load("res://flt.gd").new(g.S); F.tick()
func mon(v) -> String: return g.S.money(v)
func alert() -> bool: return F.own() and (F.f().ask != null or int(F.f().get("new", 0)) > 0 and not F.f().auto)
func step(dt):
	t -= dt
	if t > 0: return
	t = 1.0; var ch = F.tick()
	while F.news.size():
		g.hint(F.news.pop_front()); g.play("ui", -4)
	if m.root.visible and m.tab == "fleet":
		if ch: rebuild()
		else:
			for c in live: c.call()
func rebuild(): # перерисовать, не теряя прокрутку
	var y = sc.scroll_vertical if is_instance_valid(sc) else 0
	m.build()
	if is_instance_valid(sc): await m.get_tree().process_frame; if is_instance_valid(sc): sc.scroll_vertical = y
func go(s): sub = s; sure = ""; m.build()
func ask(k, f: Callable): # дорогие кнопки нажимаются дважды
	if sure == k: sure = ""; f.call()
	else: sure = k
	rebuild()
func par(t_, z := 13, a := 0.62) -> Label: var l = m.lab(t_, z, a); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return l
func card(v, c := Color(1, 1, 1, 0.055)) -> VBoxContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", m.st(c, 18, 0.0, 18, 12)); p.mouse_filter = Control.MOUSE_FILTER_PASS; p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_child(p); var b := VBoxContainer.new(); b.add_theme_constant_override("separation", 6); b.mouse_filter = Control.MOUSE_FILTER_PASS; p.add_child(b); return b
func line(v) -> HBoxContainer: var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); h.mouse_filter = Control.MOUSE_FILTER_PASS; v.add_child(h); return h
func mid(c: Control) -> Control: c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return c
func bar(v, k, c: Color, h := 8) -> ProgressBar: var p := ProgressBar.new(); p.show_percentage = false; p.max_value = 1.0; p.step = 0.001; p.value = k; p.custom_minimum_size.y = h; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("background", m.st(Color(1, 1, 1, 0.12), h / 2, 0, 0, 0)); p.add_theme_stylebox_override("fill", m.st(c, h / 2, 0, 0, 0)); v.add_child(p); return p
# ---------- «Маркет»
func shop():
	var v = m.page(); sc = v.get_parent()
	if not F.own():
		var b = card(v); var h = line(b); h.add_theme_constant_override("separation", 20)
		if ResourceLoader.exists("res://tex/ship.webp"): var r := TextureRect.new(); r.texture = load("res://tex/ship.webp"); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; r.custom_minimum_size = Vector2(400, 236); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(r)
		var q := VBoxContainer.new(); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; q.add_theme_constant_override("separation", 6); q.mouse_filter = Control.MOUSE_FILTER_PASS; h.add_child(q)
		q.add_child(m.lab("Контейнеровоз, 143 метра", 24)); q.add_child(m.lab(mon(F.PRICE), 28)); q.add_child(par("До 700 контейнеров, экипаж 18 человек, стоит в порту Измаила. Возит грузы сам, даже когда игра закрыта. На управляющем приносит примерно 700 тысяч ₴ в день: топливо, зарплаты, порт и ремонт уже вычтены.", 14, 0.75))
		var e := LineEdit.new(); e.text = nm_; e.max_length = 16; e.custom_minimum_size.y = 42; e.add_theme_font_override("font", m.f1); e.add_theme_font_size_override("font_size", 16); e.placeholder_text = "Имя судна"
		for k in ["normal", "focus"]: e.add_theme_stylebox_override(k, m.st(Color(1, 1, 1, 0.10), 12, 0.0, 14, 6))
		e.text_changed.connect(func(x): nm_ = x); var n = line(q); n.add_child(mid(m.lab("Имя судна", 14, 0.7))); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; n.add_child(e)
		var a = line(b); a.alignment = BoxContainer.ALIGNMENT_END
		a.add_child(m.btn("Точно берём?" if sure == "lease" else "В лизинг, сразу %s" % mon(F.FIRST), func(): order(true))); a.add_child(m.btn("Точно покупаем?" if sure == "buy" else "Купить за %s" % mon(F.PRICE), func(): order(false), true))
		b.add_child(par("Лизинг: остаток %s банк забирает сам, по 40%% прибыли с каждого рейса. Просрочек и пени нет." % mon(F.LEASE)))
		return
	var q = F.f(); m.row(v, "Контейнеровоз «%s»" % q.name, "Куплен. Управление в приложении «Флот»", [["Открыть «Флот»", func(): m.tab = "fleet"; go("main"), true]]); v.add_child(m.lab("Улучшения для судна", 15, 0.7))
	for u in F.UPS:
		var has = q.up.has(u[0]); m.row(v, u[1], u[3], [["Стоит ✓", func(): pass, false, true]] if has else [["Точно?" if sure == u[0] else mon(u[2]), func(): ask(u[0], func(): up(u)), true]])
	v.add_child(m.lab("Продажа", 15, 0.7)); m.row(v, "Продать судно", "Вернут %s. Цена зависит от состояния и остатка лизинга" % mon(F.sell()), [["Точно продать?" if sure == "sell" else "Продать", func(): ask("sell", sell), false, q.st != "port"]])
func order(l):
	var c = F.FIRST if l else F.PRICE
	if g.S.d.m < c: g.hint("Не хватает %s. Деньги есть в «Заданиях» и «Донате»" % mon(c - g.S.d.m)); g.play("ui", -6, 0.7); return
	ask("lease" if l else "buy", func():
		if F.buy(l, nm_.strip_edges()):
			g.play("cash", -2); g.play("horn", -6, 0.35); g.hint("«%s» твой! Судно стоит в порту, управляющий уже ищет груз" % F.f().name); g.S.d.xp += 300; m.tab = "fleet"; sub = "main"
			if g.get("prt") != null: g.prt.show_ship())
func up(u):
	if F.upg(u[0]): g.play("done", -5); g.hint(u[1] + ": установлено")
	else: g.hint("Не хватает %s" % mon(u[2] - g.S.d.m)); g.play("ui", -6, 0.7)
func sell():
	var v = F.sell(); g.S.d.m += v; g.S.d.erase("flt"); g.S.save(); g.play("cash", -4); g.hint("Судно продано за " + mon(v))
	if g.get("prt") != null: g.prt.show_ship()
# ---------- «Флот»
func state() -> String:
	var q = F.f()
	if q.st == "sea": return "%s: %s · осталось %s" % ["Идёт в порт" if F.frac() < 0.5 else "Идёт домой", F.PORTS[int(q.ct.p)][0], F.dur(q.t1 - F.now())]
	if q.st == "dock": return "%s · осталось %s" % ["Ремонт двигателя" if q.dk == "eng" else "Корпус в доке", F.dur(q.t1 - F.now())]
	return "У причала, идёт погрузка" if q.auto else "У причала, ждёт контракт"
func fleet():
	live.clear()
	if not F.own():
		var v0 = m.page(); sc = v0.get_parent(); m.row(v0, "Судов пока нет", "Контейнеровоз продаётся в «Маркете». Он возит грузы и зарабатывает сам", [["Открыть «Маркет»", func(): m.tab = "shop"; m.build(), true]]); return
	var q = F.f(); q.new = 0; var h = line(m.body); h.add_theme_constant_override("separation", 8)
	for s in [["main", "Обзор"], ["job", "Контракты"], ["fuel", "Топливо"], ["team", "Экипаж и ремонт"], ["log", "Отчёты"]]: var b = m.btn(s[1], func(): go(s[0]), sub == s[0]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	var v = m.page(); sc = v.get_parent(); call("f_" + sub, v, q)
func f_main(v, q):
	var b = card(v); var h = line(b); var l = m.lab("«%s»" % q.name, 22); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); var s = mid(m.lab(state(), 15, 0.8)); h.add_child(s); live.append(func(): s.text = state())
	var d := Control.new(); d.custom_minimum_size.y = 74; d.mouse_filter = Control.MOUSE_FILTER_IGNORE; d.draw.connect(func(): route(d)); b.add_child(d); live.append(d.queue_redraw)
	if q.st == "sea":
		b.add_child(par("%s, %d контейнеров, фрахт %s, ход %s%s" % [F.CARGO[int(q.ct.c)][0], q.ct.n, mon(q.ct.pay), F.SPD[int(q.ct.sp)][0].to_lower(), ". " + ". ".join(q.ct.notes) if q.ct.notes.size() else ""], 14, 0.75))
	if q.ask != null:
		var e = F.EV[q.ask.k]; var c = card(v, Color(1.0, 0.42, 0.32, 0.20)); var hh = line(c); var w = m.lab(e[0], 19); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hh.add_child(w); var tl = mid(m.lab("", 14, 0.8)); hh.add_child(tl); var up_ = func(): if q.ask != null: tl.text = "Капитан решит сам через " + F.dur(q.ask.till - F.now())
		up_.call(); live.append(up_); c.add_child(par(e[1] + ".", 14, 0.8))
		for i in e[2].size(): m.row(c, e[2][i][0], e[2][i][1], [["Выбрать", func(): F.decide(i); g.play("done", -8); rebuild(), i == e[3]]])
	m.row(v, "Касса компании: " + mon(q.kas), "Отсюда платят за топливо, зарплаты и ремонт. Оставь запас на рейс", [["Внести 100 000", func(): put(100000)], ["Забрать", func(): take(), true, q.kas < 1]])
	m.row(v, "Управляющий " + ("работает" if q.auto else "в отпуске"), "Сам берёт контракты, топливо и ремонт за 12% прибыли" if q.auto else "Ты всё решаешь сам и не платишь 12%", [["Отпустить" if q.auto else "Нанять", func(): q.auto = 0 if q.auto else 1; q.t = F.now(); g.S.save(); rebuild(), not q.auto]])
	var gr := GridContainer.new(); gr.columns = 5; gr.add_theme_constant_override("h_separation", 8); v.add_child(gr)
	for k in [["Топливо %d т" % q.fuel, q.fuel / F.TANK, BL], ["Корпус %d%%" % q.hull, q.hull / 100.0, GR if q.hull > 45 else RD], ["Двигатель %d%%" % q.eng, q.eng / 100.0, GR if q.eng > 45 else RD], ["Настрой %d%%" % q.mor, q.mor / 100.0, GR if q.mor > 35 else RD], ["Репутация %d" % q.rep, q.rep / 100.0, Color("#ffb648")]]: var c = card(gr); c.add_child(m.lab(k[0], 14)); bar(c, k[1], k[2])
	if q.debt > 0: m.row(v, "Лизинг: осталось " + mon(q.debt), "Банк берёт 40% прибыли каждого рейса", [["Точно закрыть?" if sure == "debt" else "Закрыть сейчас", func(): ask("debt", func(): if not F.paydebt(): g.hint("Не хватает " + mon(q.debt - g.S.d.m))), false]])
	if g.get("prt") != null: m.row(v, "Поехать к судну", "Порт Измаила. По судну можно ходить, проверить груз и двигатель, вывести его в море", [["Метка на карте", func(): m.way = g.prt.gate(); m.close(); g.hint("Метка на карте"), false], ["Такси, 450 ₴", func(): g.prt.ride(), true]])
func put(c):
	if F.put(c): g.play("cash", -8)
	else: g.hint("Не хватает денег")
	rebuild()
func take(): var c = F.take(); g.play("cash", -4); g.hint("В карман: " + mon(c)); rebuild()
func route(d: Control): # путь судна: туда и обратно
	var q = F.f(); var w = d.size.x; var y = 30.0; var a = Vector2(64, y); var b = Vector2(w - 64, y); d.draw_line(a, b, Color(1, 1, 1, 0.22), 4, true); var dst = F.PORTS[int(q.ct.p)][0] if q.st == "sea" else "..."; var k = 0.0
	if q.st == "sea": var u = F.frac(); k = u * 2 if u < 0.5 else 2 - u * 2; d.draw_line(a, a.lerp(b, k) if u < 0.5 else b, BL, 4, true)
	for z in [[a, "Измаил"], [b, dst]]: d.draw_circle(z[0], 7, Color.WHITE, true, -1, true); d.draw_string(m.f1, z[0] + Vector2(-60, 32), z[1], HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(1, 1, 1, 0.8))
	var p = a.lerp(b, k); d.draw_circle(p, 17, Color("#ffb648"), true, -1, true); d.draw_texture_rect(m.ico("ship"), Rect2(p - Vector2(13, 13), Vector2(26, 26)), false, Color("#0c1018"))
func f_job(v, q):
	var S_ := []; var I := []
	for i in 3: S_.append([F.SPD[i][0], func(): q.spd = i; g.S.save(); rebuild(), int(q.spd) == i])
	m.row(v, "Ход судна", ["Дольше на 25%, топлива меньше на 28%", "Обычная скорость и расход", "Быстрее на 20%, но топлива в полтора раза больше и двигатель изнашивается"][int(q.spd)], S_)
	m.row(v, "Страховка груза", "3% фрахта. Вернёт большую часть потерь после шторма" if q.ins else "Выключена: все потери за твой счёт", [["Вкл" if q.ins else "Выкл", func(): q.ins = 0 if q.ins else 1; g.S.save(); rebuild(), bool(q.ins)]])
	var busy = q.st != "port"; var nx = 7200 - fmod(F.now(), 7200.0); v.add_child(par(("Сейчас судно занято, контракты можно посмотреть. " if busy else ("Управляющий сам возьмёт лучший контракт. Можешь успеть раньше. " if q.auto else "")) + "Новые предложения через " + F.dur(nx), 14, 0.7))
	for c in F.offers():
		var e = F.est(c, int(q.spd)); var w = F.why(c, int(q.spd)); var b = card(v); var h = line(b); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_theme_constant_override("separation", 1); l.mouse_filter = Control.MOUSE_FILTER_PASS; h.add_child(l)
		l.add_child(m.lab("%s · %s" % [F.PORTS[c.p][0], F.CARGO[c.c][0]], 18)); l.add_child(m.lab("%d контейнеров · %s · фрахт %s" % [c.n, F.dur(e.t), mon(c.pay)], 14, 0.8)); l.add_child(m.lab("Топливо %s · зарплаты %s · порт %s · страховка %s · износ %s" % [mon(e.fuel), mon(e.crew), mon(e.port + e.pilot), mon(e.ins), mon(e.wear)], 12, 0.55))
		var r := VBoxContainer.new(); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_theme_constant_override("separation", 5); r.mouse_filter = Control.MOUSE_FILTER_PASS; h.add_child(r); var n = m.lab(("≈ +" if e.net >= 0 else "≈ ") + mon(e.net), 17); n.add_theme_color_override("font_color", GR if e.net >= 0 else RD); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; r.add_child(n); var me = g.prt != null and g.prt.ask; var k = m.btn("Вывести самому" if me else "В рейс", func(): sail(c, me), true); k.disabled = w != ""; r.add_child(k)
		if w != "" and not busy or busy and F.can(c) != "": var x = par(w if not busy else F.can(c), 13, 1.0); x.add_theme_color_override("font_color", RD); b.add_child(x)
func sail(c, me := false):
	if g.prt.sail(c, me): g.play("horn", -3, 0.35); g.hint("«%s» уходит в рейс: %s" % [F.f().name, F.PORTS[c.p][0]]); sub = "main"; g.S.save()
	else: g.hint(F.why(c, int(F.f().spd)))
	if m.root.visible: m.build()
func f_fuel(v, q):
	var p = F.fuel(); var b = card(v); var h = line(b); var l = m.lab("%d ₴ за тонну" % p, 24); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); var w = mid(m.lab("Сейчас " + F.fuel_word(), 15)); w.add_theme_color_override("font_color", GR if p < 560 else (RD if p > 720 else Color.WHITE)); h.add_child(w)
	var d := Control.new(); d.custom_minimum_size.y = 120; d.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(d); d.draw.connect(func():
		var P := PackedVector2Array(); var T = F.now()
		for i in 73: P.append(Vector2(i / 72.0 * d.size.x, remap(F.fuel_at(T - (72 - i) * 3600), 420, 860, 104, 8)))
		for y in [500, 650, 800]: var yy = remap(y, 420, 860, 104, 8); d.draw_line(Vector2(0, yy), Vector2(d.size.x, yy), Color(1, 1, 1, 0.08), 1); d.draw_string(m.f2, Vector2(2, yy - 3), str(y), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.45))
		d.draw_polyline(P, BL, 3, true); d.draw_circle(P[72] - Vector2(4, 0), 5, Color.WHITE, true, -1, true))
	b.add_child(m.lab("Цена за последние трое суток", 12, 0.55)); m.row(v, "В баке %d т из %d" % [q.fuel, F.TANK], "Заправь впрок, когда дёшево. Если не хватит, перед рейсом докупят сами", [])
	for x in [50, 150, F.TANK]: var n = minf(x, F.TANK - q.fuel); m.row(v, "Полный бак" if x == F.TANK else "%d тонн" % x, mon(n * p), [["Заправить", func(): buyf(n), true, n < 1 or q.st == "sea"]])
	if q.st == "sea": v.add_child(par("Заправка только у причала.", 13))
func buyf(n):
	if F.refuel(n): g.play("coin", -6); g.S.save()
	else: g.hint("В кассе компании не хватает денег. Внеси их на экране «Обзор»")
	rebuild()
func f_team(v, q):
	v.add_child(m.lab("Экипаж: 18 человек", 15, 0.7))
	for i in 3: var c = F.CREW[i]; m.row(v, c[0], c[5] + ". Зарплата %d%%" % roundi(c[1] * 100), [["Работает" if int(q.crew) == i else "Нанять", func(): q.crew = i; g.S.save(); rebuild(), int(q.crew) != i, int(q.crew) == i or q.st == "sea"]])
	var pr = 15000; m.row(v, "Премия команде", "Настрой сейчас %d%%. С плохим настроем больше поломок" % q.mor, [["%s" % mon(pr), func(): bonus(pr), true, q.mor > 97]]); v.add_child(m.lab("Ремонт", 15, 0.7))
	for k in [["eng", "Двигатель"], ["hull", "Корпус"]]: var c = F.fixc(k[0]); m.row(v, "%s: %d%%" % [k[1], q[k[0]]], "%s, %s. Ниже 20%% в рейс нельзя" % [mon(c), F.dur(F.fixt(k[0]))] if c > 0 else "Как новый", [["Ремонтировать", func(): rep(k[0]), true, c <= 0 or q.st != "port"]])
	if q.st != "port": v.add_child(par("Ремонт и смена экипажа только у причала.", 13))
func bonus(c):
	var q = F.f()
	if q.kas < c: g.hint("В кассе не хватает денег")
	else: q.kas -= c; q.sum.crew += c; q.mor = minf(100, q.mor + 15); g.play("coin", -6); g.S.save()
	rebuild()
func rep(k):
	if F.repair(k): g.play("done", -6); g.S.save()
	else: g.hint("В кассе не хватает денег на ремонт")
	rebuild()
func f_log(v, q):
	var s = q.sum; var b = card(v); b.add_child(m.lab("Рейсов: %d. Прибыль за всё время: %s" % [s.n, mon(s.net - s.fix)], 19)); b.add_child(par("Доход %s · топливо %s · зарплаты %s · порт и страховка %s · ремонт %s · управляющий %s" % [mon(s["in"]), mon(s.fuel), mon(s.crew), mon(s.port), mon(s.fix), mon(s.mgr)], 14, 0.75))
	if q.log.is_empty(): v.add_child(par("Отчёт появится после первого рейса.", 14))
	for e in q.log:
		var c = card(v); var h = line(c); var l = m.lab("%s · %s" % [F.PORTS[int(e.p)][0], F.CARGO[int(e.c)][0]], 17); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); var n = m.lab(("+" if e.net >= 0 else "") + mon(e.net), 17); n.add_theme_color_override("font_color", GR if e.net >= 0 else RD); h.add_child(n)
		var P := ["фрахт " + mon(e["in"]), "топливо −" + mon(e.fuel), "зарплаты −" + mon(e.crew), "порт −" + mon(e.port)]
		for z in [["ins", "страховка"], ["pen", "штраф за опоздание"], ["loss", "потеря груза"], ["mgr", "управляющий"], ["bank", "лизинг"]]: if e[z[0]] > 0: P.append("%s −%s" % [z[1], mon(e[z[0]])])
		if absf(e.x) >= 1: P.append("события %s" % (("−" + mon(e.x)) if e.x > 0 else ("+" + mon(-e.x))))
		c.add_child(par(" · ".join(P), 13, 0.65)); if e.ev.size(): c.add_child(par(". ".join(e.ev), 13, 0.5))
