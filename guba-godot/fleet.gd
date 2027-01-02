extends RefCounted
# телефон: «Маркет» (онлайн-магазин, платят картой) и «Бизнес» (судоходная компания)
const GR := Color("#5fd98a"); const RD := Color("#ff6b5e"); const BL := Color("#4aa8ff")
var g; var m; var F; var sub := "co"; var sh := "ships"; var sure := ""; var cn_ := "ONYX LINES"; var B; var t := 0.0; var live := []; var sc: ScrollContainer; var nm_ := "ONYX STAR"
func setup(g_, m_): g = g_; m = m_; B = m.bank; F = load("res://flt.gd").new(g.S, B); F.tick(40.0)
func mon(v) -> String: return g.S.money(v)
func alert() -> bool: return F.sk() and (F.K().due > 0 and F.dep("fin") < 1 or F.L().any(func(q): return q.ask != null or int(q.get("new", 0)) > 0 and not q.auto))
func step(dt):
	t -= dt
	if t > 0 and not F.behind: return
	t = 1.0; var ch = F.tick(); if F.behind: return
	B.tick()
	var c2 = m.tk.T.tick(); ch = ch or c2
	while m.tk.T.news.size(): g.hint(m.tk.T.news.pop_front()); g.play("ui", -4)
	while B.news.size(): g.hint(B.news.pop_front()); g.play("ui", -4)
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
# ---------- «Маркет»: в интернете платят только картой
func edit(v, t_, text, f: Callable, n := 16) -> LineEdit:
	var h = line(v); h.add_child(mid(m.lab(t_, 14, 0.7))); var e := LineEdit.new(); e.text = text; e.max_length = n; e.custom_minimum_size.y = 42; e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.add_theme_font_override("font", m.f1); e.add_theme_font_size_override("font_size", 16)
	for k in ["normal", "focus"]: e.add_theme_stylebox_override(k, m.st(Color(1, 1, 1, 0.10), 12, 0.0, 14, 6))
	e.text_changed.connect(f); h.add_child(e); return e
func tabs(L: Array, cur_: String, f: Callable):
	var h = line(m.body); h.add_theme_constant_override("separation", 8)
	for s in L: var b = m.btn(s[1], func(): f.call(s[0]), cur_ == s[0]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.clip_text = true; h.add_child(b)
func poor(w): g.hint(w); g.play("ui", -6, 0.7); rebuild()
func cardrow(v):
	if not B.has(): m.row(v, "Сначала открой карту", "В интернете наличными не платят. Карта «Мегабанка» бесплатная и выпускается сразу", [["Открыть карту", func(): B.open_(); g.play("done", -6); rebuild(), true]])
	else: m.row(v, "На карте " + mon(B.card()), "Оплата онлайн идёт только с карты. Наличные можно внести в банкомате", [["Мегабанк", func(): m.tab = "bank"; m.build()], ["Ближайший банкомат", func(): g.ckp.near_atm(), true]])
func shop():
	tabs([["ships", "Суда"], ["ups", "Для судна"], ["items", "Товары"]], sh, func(x): sh = x; sure = ""; m.build()); var v = m.page(); sc = v.get_parent(); cardrow(v); call("s_" + sh, v)
func s_ships(v):
	if not F.sk(): m.row(v, "Нужна судоходная компания", "Судно оформляют на СК. Компанию открывают в «Стакане», это стоит %s" % mon(F.REG), [["Подробнее", func(): m.tab = "fleet"; m.build(), true]])
	else: edit(card(v), "Имя нового судна", nm_, func(x): nm_ = x)
	for i in F.CL.size():
		var c = F.CL[i]; var b = card(v); var h = line(b); h.add_theme_constant_override("separation", 18)
		if ResourceLoader.exists("res://tex/ship.webp"):
			var r := TextureRect.new(); r.texture = load("res://tex/ship%s.webp" % ["", "", "_b", "_g", "_k"][i]) if ResourceLoader.exists("res://tex/ship%s.webp" % ["", "", "_b", "_g", "_k"][i]) else load("res://tex/ship.webp"); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; r.custom_minimum_size = Vector2(210, 124); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(r)
		var q := VBoxContainer.new(); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; q.add_theme_constant_override("separation", 3); q.mouse_filter = Control.MOUSE_FILTER_PASS; h.add_child(q); var t_ = line(q); var l = m.lab(c[1], 20); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t_.add_child(l); t_.add_child(m.lab(mon(c[3]), 20))
		q.add_child(par("%s. %s, стоянка %s в сутки%s" % [c[9], "%d контейнеров" % c[2] if c[10] == "box" else "%d партий груза" % c[2], mon(c[6]), "" if F.sk() and F.lvl() >= c[7] else ". Нужен %d уровень СК" % c[7]], 14, 0.75))
		var a = line(q); a.alignment = BoxContainer.ALIGNMENT_END
		for w in [["lease", "В лизинг, сразу %s" % mon(F.cost(i, "lease"))], ["kas", "Из кассы СК"], ["card", "Купить картой"]]:
			if w[0] == "kas" and not F.sk(): continue
			a.add_child(m.btn("Точно?" if sure == w[0] + str(i) else w[1], func(): order(i, w[0]), w[0] == "card"))
	v.add_child(par("Лизинг: 20%% сразу, остаток с наценкой 12,5%% делится на %d дней. Платёж списывается каждый день, даже если рейсы в убыток. Модель у всех судов пока одна, отличаются цвет, размер груза и расходы." % F.LD))
func order(i, how):
	var w = F.buyw(i, how)
	if w != "": poor(w); return
	ask(how + str(i), func():
		if F.buy(i, how, nm_.strip_edges()): g.play("cash", -2); g.play("horn", -6, 0.35); g.hint("«%s» твой! Управляющий уже ищет груз" % F.f().name); g.S.d.xp += 300; m.tab = "fleet"; sub = "ship"; g.prt.show_ship())
func chips(v, all := false) -> void: # выбор судна
	if F.L().size() < 2: return
	var fl := HFlowContainer.new(); fl.add_theme_constant_override("h_separation", 8); fl.add_theme_constant_override("v_separation", 8); fl.mouse_filter = Control.MOUSE_FILTER_PASS; v.add_child(fl)
	for i in F.L().size(): var q = F.L()[i]; fl.add_child(m.btn(("● " if q.ask != null else "") + q.name, func(): F.cur = i; sure = ""; m.build(), F.cur == i))
func none(v) -> bool:
	if F.own(): return false
	m.row(v, "Судов пока нет", "Выбери первое судно в «Маркете». Начать можно с «Дуная 350»", [["Открыть «Маркет»", func(): m.tab = "shop"; sh = "ships"; m.build(), true]]); return true
func s_ups(v):
	if not F.sk(): v.add_child(par("Улучшения появятся, когда у тебя будет СК и судно.", 14)); return
	if none(v): return
	chips(v); var q = F.f(); v.add_child(m.lab("Улучшения для «%s», платит касса СК: %s" % [q.name, mon(F.K().kas)], 15, 0.7))
	for u in F.UPS:
		if u[0] == "ref" and F.bulk() or u[0] == "teu" and F.bulk(): continue
		var has = q.up.has(u[0]); var c = F.upc(u); m.row(v, u[1], u[3].replace("+200 контейнеров на борт, фрахт", "Больше контейнеров на борт, фрахт"), [["Стоит ✓", func(): pass, false, true]] if has else [["Точно?" if sure == u[0] else mon(c), func(): ask(u[0], func(): up(u)), true]])
	v.add_child(m.lab("Продажа", 15, 0.7)); var z = F.sellc(); m.row(v, "Продать «%s»" % q.name, "В кассу СК придёт %s. Цена зависит от рынка, состояния и остатка лизинга" % mon(z), [["Точно продать?" if sure == "sell" else "Продать", func(): ask("sell", sell), false, q.st != "port"]])
func up(u):
	if F.upg(u[0]): g.play("done", -5); g.hint(u[1] + ": установлено")
	else: poor("В кассе СК не хватает %s" % mon(F.upc(u) - F.K().kas))
func sell():
	var nm = F.f().name
	if F.L().size() and F.f().st == "port" and int(F.f().id) == F.hold: g.hint("Сначала сойди с судна"); return
	var v = F.sell(); g.play("cash", -4); g.hint("«%s» продано: %s в кассу СК" % [nm, mon(v)]); g.prt.show_ship()
func s_items(v):
	v.add_child(par("Закажи онлайн и забери в отделении Nenova Poshta. Доставка две минуты.", 14))
	for it in g.ckp.ITEMS:
		var w = g.ckp.state_(it[0]); m.row(v, it[1], it[3] + w[0], [[w[1] if w[1] != "" else ("Точно?" if sure == it[0] else mon(it[2])), func(): buyi(it), true, w[1] != ""]])
	if g.ckp.parc().size(): m.row(v, "Посылки в пути: %d" % g.ckp.parc().size(), "Забери их в отделении Nenova Poshta", [["Метка на карте", func(): m.way = g.ckp.np(); m.close(); g.hint("Метка на карте"), true]])
func buyi(it):
	if B.card() < it[2]: poor("На карте не хватает %s" % mon(it[2] - B.card())); return
	ask(it[0], func(): if B.pay(it[2], it[1]): g.ckp.send(it); g.play("cash", -6); g.hint("Заказ оплачен. Посылка придёт через 2 минуты"))
# ---------- «Бизнес»
func state(q = null) -> String:
	q = q if q != null else F.f()
	if q.st == "sea": return "%s: %s · осталось %s" % ["Идёт в порт" if F.frac(q) < 0.5 else "Идёт домой", F.PORTS[int(q.ct.p)][0], F.dur(q.t1 - F.now())]
	if q.st == "dock": return "%s · осталось %s" % ["Ремонт двигателя" if q.dk == "eng" else "Корпус в доке", F.dur(q.t1 - F.now())]
	return "На приколе: ждёт лучшего рынка" if q.get("lay", 0) else "У причала, управляющий ищет груз" if q.auto else "У причала, ждёт контракт"
var biz := "sk"
func fleet():
	live.clear()
	if biz != "sk": m.tk.page(); return
	if not F.sk(): intro(); return
	tabs([["co", "Компания"], ["ship", "Судно"], ["job", "Контракты"], ["mark", "Рынок"], ["team", "Экипаж"], ["log", "Отчёты"]], sub, go); var v = m.page(); sc = v.get_parent()
	if sub in ["ship", "job", "team"]:
		if none(v): return
		chips(v)
	call("f_" + sub, v, F.f())
func intro():
	var v = m.page(); sc = v.get_parent(); m.tk.sw(v); var here = g.ckp.at == "sk"; var b = card(v); b.add_child(m.lab("Судоходная компания", 24))
	b.add_child(par("Своя СК владеет судами, берёт контракты, платит экипажам, налоги и растёт по уровням. Рынок меняется каждый день: в хорошие дни касса растёт, в плохие компания работает в минус. Рейсы идут по настоящим часам, даже когда игра закрыта.", 15, 0.8)); b.add_child(par("Регистрация %s. Пошлина уходит на госсчёт." % mon(F.REG), 14, 0.65))
	if here:
		edit(b, "Название СК", cn_, func(x): cn_ = x, 18); var a = line(b); a.alignment = BoxContainer.ALIGNMENT_END
		a.add_child(m.btn("Точно открываем?" if sure == "sk" else "Открыть СК за %s" % mon(F.REG), func(): ask("sk", func():
			if F.found(cn_.strip_edges()): g.play("done", -4); g.play("cash", -6); g.hint("СК «%s» зарегистрирована! Теперь выбери первое судно" % F.K().name); g.S.d.xp += 200; g.ckp.sign_()
			else: g.hint("Не хватает денег: нужно %s наличными или на карте" % mon(F.REG))), true))
	else: m.row(v, "Офис СК в «Стакане»", "Приезжай к зданию и встань на светящийся круг у входа", [["Метка на карте", func(): m.way = g.ckp.pos("sk"); m.close(); g.hint("Метка на карте")], ["Такси", func(): g.ckp.taxi("sk"), true]])
func ev_(v, q): # решение по событию
	var e = F.EV[q.ask.k]; var c = card(v, Color(1.0, 0.42, 0.32, 0.20)); var hh = line(c); var w = m.lab("%s · %s" % [q.name, e[0]], 18); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hh.add_child(w); var tl = mid(m.lab("", 14, 0.8)); hh.add_child(tl); var up_ = func(): if q.ask != null: tl.text = "Капитан решит сам через " + F.dur(q.ask.till - F.now())
	up_.call(); live.append(up_); c.add_child(par(e[1] + ".", 14, 0.8))
	for i in e[2].size(): m.row(c, e[2][i][0], e[2][i][1], [["Выбрать", func(): F.pick(q.id); F.decide(i); g.play("done", -8); g.hint(q.ct.notes[-1] if q.ct != null and q.ct.notes.size() else "Решено"); rebuild(), i == e[3]]])
func f_co(v, _q):
	m.tk.sw(v); var k = F.K(); var b = card(v); var h = line(b); var l = m.lab("СК «%s»" % k.name, 22); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(mid(m.lab("Уровень %d · репутация %d" % [k.lvl, k.rep], 15, 0.8)))
	if k.lvl < F.LV.size(): bar(b, float(k.xp - F.LV[int(k.lvl) - 1]) / (F.LV[int(k.lvl)] - F.LV[int(k.lvl) - 1]), Color("#ffb648")); b.add_child(par("Опыт %d из %d. Следующий уровень даст место ещё для одного судна%s" % [k.xp, F.LV[int(k.lvl)], "".join(F.CL.filter(func(c): return c[7] == k.lvl + 1).map(func(c): return " и откроет судно " + c[1]))], 13))
	for q in F.L():
		if q.ask != null: ev_(v, q)
	m.row(v, "Касса СК: " + mon(k.kas), "Дивиденды приходят на карту, налог 10%. Оставь запас на плохие дни", [["Внести 100 000", func(): put(100000)], ["Внести 1 млн", func(): put(1000000)], ["Забрать", func(): take(), true, k.kas < 1]])
	var ls = F.lease_(); m.row(v, "Расходы в сутки: " + mon(F.daily() + ls), "Стоянка, команды и страховка судов %s, офис %s%s. Списываются, даже если суда стоят" % [mon(F.daily() - F.office()), mon(F.office()), ", лизинг " + mon(ls) if ls > 0 else ""])
	m.row(v, "Налог на прибыль: " + (mon(k.due) + " к оплате" if k.due > 0 else "всё оплачено"), ("Бухгалтерия платит сама" if F.dep("fin") else "Плати в течение суток, иначе пеня 10% и минус к репутации") + (". Убыток прошлых дней %s уменьшит налог" % mon(k.los) if k.los > 0 else ""), [["Оплатить", func(): tax_(), true]] if k.due > 0 else [])
	v.add_child(m.lab("Суда: %d из %d" % [F.L().size(), F.slots()], 15, 0.7))
	if not none(v):
		for q in F.L(): m.row(v, "«%s» · %s" % [q.name, F.cl(q)[1]], state(q), [["Открыть", func(): F.pick(q.id); go("ship"), false]])
	v.add_child(m.lab("Отделы", 15, 0.7))
	for d in F.DEP: var n = F.dep(d[0]); m.row(v, "%s · %d из 5" % [d[1], n], d[2] + " за каждый уровень", [["Максимум", func(): pass, false, true]] if n >= 5 else [["Точно?" if sure == d[0] else mon(F.depc(d[0])), func(): ask(d[0], func(): dep_(d)), true]])
func dep_(d):
	if F.depup(d[0]): g.play("done", -5); g.hint("%s: уровень %d" % [d[1], F.dep(d[0])])
	else: poor("В кассе СК не хватает %s" % mon(F.depc(d[0]) - F.K().kas))
func tax_():
	if F.paytax(): g.play("cash", -6); g.hint("Налог оплачен, деньги ушли на госсчёт")
	else: poor("В кассе СК не хватает денег на налог")
	rebuild()
func put(c):
	if F.put(c): g.play("cash", -8); rebuild()
	else: poor("На карте не хватает денег: там %s" % mon(B.card()))
func take(): var c = F.take(); g.play("cash", -4); g.hint("На карту: %s. Налог уже удержан" % mon(c)); rebuild()
func f_ship(v, q):
	q.new = 0; var b = card(v); var h = line(b); var l = m.lab("«%s» · %s" % [q.name, F.cl(q)[1]], 21); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); var s = mid(m.lab(state(q), 15, 0.8)); h.add_child(s); live.append(func(): s.text = state(q))
	var d := Control.new(); d.custom_minimum_size.y = 74; d.mouse_filter = Control.MOUSE_FILTER_IGNORE; d.draw.connect(func(): route(d, q)); b.add_child(d); live.append(d.queue_redraw)
	if q.st == "sea": b.add_child(par("%s, %d %s, фрахт %s, ход %s%s" % [F.crg(q.ct)[0], q.ct.n, "партий" if q.ct.get("b", 0) else "контейнеров", mon(q.ct.pay), F.SPD[int(q.ct.sp)][0].to_lower(), ". " + ". ".join(q.ct.notes) if q.ct.notes.size() else ""], 14, 0.75))
	if q.ask != null: ev_(v, q)
	var gr := GridContainer.new(); gr.columns = 4; gr.add_theme_constant_override("h_separation", 8); v.add_child(gr)
	for k in [["Топливо %d т" % q.fuel, q.fuel / F.tank(), BL], ["Корпус %d%%" % q.hull, q.hull / 100.0, GR if q.hull > 45 else RD], ["Двигатель %d%%" % q.eng, q.eng / 100.0, GR if q.eng > 45 else RD], ["Настрой %d%%" % q.mor, q.mor / 100.0, GR if q.mor > 35 else RD]]: var c = card(gr); c.add_child(m.lab(k[0], 14)); bar(c, k[1], k[2])
	m.row(v, "Управляющий " + ("работает" if q.auto else "в отпуске"), "Берёт контракты, топливо и ремонт за %d%% прибыли. В убыток сам не возит" % (12 - F.dep("fin")) if q.auto else "Контракты для этого судна выбираешь ты", [["Отпустить" if q.auto else "Нанять", func(): q.auto = 0 if q.auto else 1; q.w = F.now() + 5; q.lay = 0; g.S.save(); rebuild(), not q.auto]])
	if not q.auto: m.row(v, "На приколе" if q.get("lay", 0) else "Поставить на прикол", "Сейчас стоянка %s в сутки вместо %s" % [mon(F.keep_(q)), mon(F.cl(q)[6])] if q.get("lay", 0) else "В спад выгодно постоять: расходы упадут до 30%", [["Снять" if q.get("lay", 0) else "Поставить", func(): q.lay = 0 if q.get("lay", 0) else 1; g.S.save(); rebuild(), true, q.st != "port"]])
	if q.debt > 0: m.row(v, "Лизинг: осталось " + mon(q.debt), "Банк списывает %s каждый день" % mon(q.lp), [["Точно закрыть?" if sure == "debt" else "Закрыть из кассы", func(): ask("debt", func(): if not F.paydebt(): g.hint("В кассе не хватает " + mon(q.debt - F.K().kas))), false]])
	var p = F.fuel(); m.row(v, "Топливо: %d ₴ за тонну, %s" % [p, F.fuel_word()], "В баке %d из %d т. Не хватит на рейс, докупят сами" % [q.fuel, F.tank()], [["+50 т", func(): buyf(50), false, q.st == "sea"], ["Полный бак", func(): buyf(F.tank()), true, q.st == "sea"]])
	m.row(v, "Поехать к судну", "По судну у причала можно ходить, проверить груз и двигатель, самому вывести его в море", [["Метка на карте", func(): m.way = g.prt.gate(); m.close(); g.hint("Метка на карте"), false], ["Такси, 450 ₴", func(): g.prt.ride(q.id), true]])
func buyf(n):
	n = minf(n, F.tank() - F.f().fuel)
	if F.refuel(n): g.play("coin", -6); g.S.save()
	else: g.hint("Бак полный" if n < 1 else "В кассе компании не хватает денег")
	rebuild()
func route(d: Control, q): # путь судна: туда и обратно
	var w = d.size.x; var y = 30.0; var a = Vector2(64, y); var b = Vector2(w - 64, y); d.draw_line(a, b, Color(1, 1, 1, 0.22), 4, true); var dst = F.PORTS[int(q.ct.p)][0] if q.st == "sea" else "..."; var k = 0.0
	if q.st == "sea": var u = F.frac(q); k = u * 2 if u < 0.5 else 2 - u * 2; d.draw_line(a, a.lerp(b, k) if u < 0.5 else b, BL, 4, true)
	for z in [[a, "Измаил"], [b, dst]]: d.draw_circle(z[0], 7, Color.WHITE, true, -1, true); d.draw_string(m.f1, z[0] + Vector2(-60, 32), z[1], HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(1, 1, 1, 0.8))
	var p = a.lerp(b, k); d.draw_circle(p, 17, Color("#ffb648"), true, -1, true); d.draw_texture_rect(m.ico("ship"), Rect2(p - Vector2(13, 13), Vector2(26, 26)), false, Color("#0c1018"))
func f_job(v, q):
	var S_ := []; var I := []
	for i in 3: S_.append([F.SPD[i][0], func(): q.spd = i; g.S.save(); rebuild(), int(q.spd) == i])
	m.row(v, "Ход судна", ["Дольше на 25%, топлива меньше на 28%", "Обычная скорость и расход", "Быстрее на 20%, но топлива в полтора раза больше и двигатель изнашивается"][int(q.spd)], S_)
	m.row(v, "Страховка груза", "3% фрахта. Вернёт большую часть потерь после шторма" if q.ins else "Выключена: все потери за твой счёт", [["Вкл" if q.ins else "Выкл", func(): q.ins = 0 if q.ins else 1; g.S.save(); rebuild(), bool(q.ins)]])
	var busy = q.st != "port"; var nx = 7200 - fmod(F.now(), 7200.0); v.add_child(par(("Сейчас судно занято, контракты можно посмотреть. " if busy else ("Управляющий сам возьмёт лучший контракт. Можешь успеть раньше. " if q.auto else "Минус в смете значит, что рейс убыточный. ")) + "Новые предложения через " + F.dur(nx), 14, 0.7))
	for c in F.offers():
		var e = F.est(c, int(q.spd)); var w = F.why(c, int(q.spd)); var b = card(v); var h = line(b); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_theme_constant_override("separation", 1); l.mouse_filter = Control.MOUSE_FILTER_PASS; h.add_child(l)
		l.add_child(m.lab("%s · %s" % [F.PORTS[c.p][0], F.crg(c)[0]], 18)); l.add_child(m.lab("%d %s · %s · фрахт %s · рынок %d%%" % [c.n, "партий" if c.b else "контейнеров", F.dur(e.t), mon(c.pay), roundi(c.x * 100)], 14, 0.8)); l.add_child(m.lab("Топливо %s · зарплаты %s · порт %s · страховка %s · износ %s" % [mon(e.fuel), mon(e.crew), mon(e.port + e.pilot), mon(e.ins), mon(e.wear)], 12, 0.55))
		var r := VBoxContainer.new(); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_theme_constant_override("separation", 5); r.mouse_filter = Control.MOUSE_FILTER_PASS; h.add_child(r); var n = m.lab(("≈ +" if e.net >= 0 else "≈ ") + mon(e.net), 17); n.add_theme_color_override("font_color", GR if e.net >= 0 else RD); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; r.add_child(n); var me = g.prt != null and g.prt.ask; var k = m.btn("Вывести самому" if me else "В рейс", func(): sail(c, me), true); k.disabled = w != ""; r.add_child(k)
		if w != "" and not busy or busy and F.can(c) != "": var x = par(w if not busy else F.can(c), 13, 1.0); x.add_theme_color_override("font_color", RD); b.add_child(x)
func sail(c, me := false):
	if g.prt.sail(c, me): g.play("horn", -3, 0.35); g.hint("«%s» уходит в рейс: %s" % [F.f().name, F.PORTS[c.p][0]]); sub = "ship"; g.S.save()
	else: g.hint(F.why(c, int(F.f().spd)))
	if m.root.visible: m.build()
func f_team(v, q):
	v.add_child(m.lab("Экипаж «%s»" % q.name, 15, 0.7))
	for i in 3: var c = F.CREW[i]; m.row(v, c[0], c[5] + ". Зарплата %d%%" % roundi(c[1] * 100), [["Работает" if int(q.crew) == i else "Нанять", func(): q.crew = i; g.S.save(); rebuild(), int(q.crew) != i, int(q.crew) == i or q.st == "sea"]])
	var pr = roundf(15000 * F.cl(q)[5] / 1000) * 1000; m.row(v, "Премия команде", "Настрой сейчас %d%%. С плохим настроем больше поломок" % q.mor, [["%s" % mon(pr), func(): bonus(pr), true, q.mor > 97]]); v.add_child(m.lab("Ремонт", 15, 0.7))
	for k in [["eng", "Двигатель"], ["hull", "Корпус"]]: var c = F.fixc(k[0]); m.row(v, "%s: %d%%" % [k[1], q[k[0]]], "%s, %s. Ниже 20%% в рейс нельзя" % [mon(c), F.dur(F.fixt(k[0]))] if c > 0 else "Как новый", [["Ремонтировать", func(): rep(k[0]), true, c <= 0 or q.st != "port"]])
	if q.st != "port": v.add_child(par("Ремонт и смена экипажа только у причала.", 13))
func bonus(c):
	var q = F.f()
	if F.K().kas < c: g.hint("В кассе не хватает денег")
	else: F.K().kas -= c; F.K().sum.crew += c; F.K().tb -= c; q.mor = minf(100, q.mor + 15); g.play("coin", -6); g.S.save()
	rebuild()
func rep(k):
	if F.repair(k): g.play("done", -6); g.S.save()
	else: g.hint("В кассе не хватает денег на ремонт")
	rebuild()
func f_mark(v, _q):
	var cs = [Color("#4aa8ff"), Color("#5fd98a"), Color("#ffb648"), Color("#e8a0ff")]; var b = card(v); var h = line(b); h.add_theme_constant_override("separation", 22)
	for r in 4: var x = F.idx(r); var w := VBoxContainer.new(); w.add_theme_constant_override("separation", 0); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(w); var a = m.lab("● " + F.REGN[r], 14); a.add_theme_color_override("font_color", cs[r]); w.add_child(a); w.add_child(m.lab("%d%%" % roundi(x * 100), 22)); w.add_child(m.lab("растёт" if F.idx(r, F.now() + 7200) > x + 0.015 else "падает" if F.idx(r, F.now() + 7200) < x - 0.015 else "стоит на месте", 12, 0.6))
	var d := Control.new(); d.custom_minimum_size.y = 150; d.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(d); d.draw.connect(func():
		var T = F.now(); var Y = func(x): return remap(x, 0.4, 1.8, 142, 8)
		for y in [0.5, 1.0, 1.5]: d.draw_line(Vector2(0, Y.call(y)), Vector2(d.size.x, Y.call(y)), Color(1, 1, 1, 0.20 if y == 1.0 else 0.08), 1); d.draw_string(m.f2, Vector2(2, Y.call(y) - 3), "%d%%" % (y * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.45))
		for r in 4:
			var P := PackedVector2Array()
			for i in 97: P.append(Vector2(i / 96.0 * (d.size.x - 6), Y.call(F.idx(r, T - (96 - i) * 2700.0))))
			d.draw_polyline(P, cs[r], 2.5, true); d.draw_circle(P[96], 4, cs[r], true, -1, true))
	b.add_child(par("Индекс фрахта за трое суток. 100% это обычная ставка. Ниже 75% многие рейсы убыточны, выше 125% вози как можно больше.", 13))
	var p = F.fuel(); var c = card(v); var hh = line(c); var l = m.lab("Топливо %d ₴ за тонну" % p, 18); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hh.add_child(l); hh.add_child(mid(m.lab(F.fuel_word(), 15, 0.8)))
	v.add_child(m.lab("Новости рынка", 15, 0.7)); var N = F.feed()
	if N.is_empty(): v.add_child(par("Тихо, рынок живёт обычной жизнью.", 14))
	for n in N.slice(0, 6): var a = card(v); var z = line(a); var dot = m.lab("▲" if n[2] else "▼", 16); dot.add_theme_color_override("font_color", GR if n[2] else RD); z.add_child(dot); var x = par(n[1], 15, 0.95); z.add_child(x); z.add_child(m.lab(F.dur(F.now() - n[0]) + " назад", 13, 0.55))
func f_log(v, _q):
	var k = F.K(); var s = k.sum; var b = card(v); var tot = s["in"] - s.fuel - s.crew - s.port - s.mgr - s.day - s.fix - s.tax - s.bank; b.add_child(m.lab("Рейсов: %d. Итог компании: %s" % [s.n, mon(tot)], 19)); b.add_child(par("Доход %s · топливо %s · зарплаты %s · порт и страховка %s · управляющие %s · сутки стоянки и офис %s · ремонт и улучшения %s · налог %s · лизинг %s" % [mon(s["in"]), mon(s.fuel), mon(s.crew), mon(s.port), mon(s.mgr), mon(s.day), mon(s.fix), mon(s.tax), mon(s.bank)], 14, 0.75))
	if k.days.size():
		var d := Control.new(); d.custom_minimum_size.y = 120; d.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(d); d.draw.connect(func():
			var D = k.days; var mx := 1.0; for q in D: mx = maxf(mx, absf(q[1]))
			var w = d.size.x / 30.0; d.draw_line(Vector2(0, 60), Vector2(d.size.x, 60), Color(1, 1, 1, 0.25), 1)
			for i in D.size(): var y = D[i][1] / mx * 54.0; d.draw_style_box(m.st(GR if y >= 0 else RD, 3, 0, 0, 0), Rect2(i * w + 2, 60 - maxf(y, 0), w - 4, maxf(absf(y), 2))))
		b.add_child(par("Прибыль и убыток по дням. Последний день: %s" % mon(k.days[-1][1]), 13))
	for z in k.get("bad", []): var a = card(v, Color(1.0, 0.42, 0.32, 0.12)); var h = line(a); var x = par(z[1], 14, 0.9); h.add_child(x); h.add_child(m.lab("−" + mon(z[2]), 15))
	if k.log.is_empty(): v.add_child(par("Отчёт появится после первого рейса.", 14))
	for e in k.log.slice(0, 20):
		var c = card(v); var h = line(c); var l = m.lab("%s · %s · %s" % [e.get("nm", ""), F.PORTS[int(e.p)][0], F.crg(e)[0]], 16); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); var n = m.lab(("+" if e.net >= 0 else "") + mon(e.net), 17); n.add_theme_color_override("font_color", GR if e.net >= 0 else RD); h.add_child(n)
		var P := ["фрахт " + mon(e["in"]), "топливо −" + mon(e.fuel), "зарплаты −" + mon(e.crew), "порт −" + mon(e.port)]
		for z in [["ins", "страховка"], ["pen", "штраф за опоздание"], ["loss", "потеря груза"], ["mgr", "управляющий"]]: if e[z[0]] > 0: P.append("%s −%s" % [z[1], mon(e[z[0]])])
		if absf(e.x) >= 1: P.append("события %s" % (("−" + mon(e.x)) if e.x > 0 else ("+" + mon(-e.x))))
		c.add_child(par(" · ".join(P), 13, 0.65)); if e.ev.size(): c.add_child(par(". ".join(e.ev), 13, 0.5))
# ---------- «Мегабанк»
var bt := "card"
func bankp():
	live.clear(); tabs([["card", "Карта"], ["sav", "Вклад"], ["loan", "Кредит"], ["gov", "Госсчёт"]], bt, func(x): bt = x; sure = ""; m.build()); var v = m.page(); sc = v.get_parent()
	if not B.has() and bt != "gov":
		var b = card(v); b.add_child(m.lab("Карта «Мегабанка»", 24)); b.add_child(par("Наличные лежат в кармане, деньги на карте лежат на счёте. Картой платят в «Маркете», магазинах и автосалоне. На неё приходят дивиденды и зарплата. Карта и счёт это одни и те же деньги.", 15, 0.8)); var a = line(b); a.alignment = BoxContainer.ALIGNMENT_END; a.add_child(m.btn("Открыть бесплатно", func(): B.open_(); g.play("done", -5); g.hint("Карта открыта. Внеси наличные в любом банкомате"); m.build(), true)); return
	call("b_" + bt, v)
func plastic(v): # сама карта
	var p := PanelContainer.new(); var s = m.st(Color("#5a1fc4"), 22, 0.25, 24, 18); p.add_theme_stylebox_override("panel", s); p.mouse_filter = Control.MOUSE_FILTER_PASS; p.custom_minimum_size = Vector2(0, 138); v.add_child(p); var b := VBoxContainer.new(); b.mouse_filter = Control.MOUSE_FILTER_PASS; p.add_child(b); var h = line(b); var l = m.lab("МЕГАБАНК", 19); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(m.lab("•••• " + B.b().no, 17, 0.9)); b.add_child(m.lab(mon(B.card()), 36)); b.add_child(m.lab(String(g.S.d.get("nick", "")) if String(g.S.d.get("nick", "")) != "" else "Владелец карты", 14, 0.85))
func b_card(v):
	plastic(v); var atm = g.ckp.at == "atm"
	if atm: m.row(v, "Банкомат. Наличных: " + mon(g.S.d.m), "Внести или снять без комиссии", [["Внести всё", func(): mv_(B.dep(g.S.d.m), "Деньги на карте"), true, g.S.d.m < 1], ["Снять 10 000", func(): mv_(B.take(10000), "Наличные в кармане"), false, B.card() < 1], ["Снять 100 000", func(): mv_(B.take(100000), "Наличные в кармане"), false, B.card() < 1]])
	else: m.row(v, "Наличных в кармане: " + mon(g.S.d.m), "Внести или снять деньги можно только в банкомате", [["Ближайший банкомат", func(): g.ckp.near_atm(), true]])
	v.add_child(m.lab("История", 15, 0.7))
	if B.b().hist.is_empty(): v.add_child(par("Операций пока нет.", 14))
	for e in B.b().hist.slice(0, 20): var c = card(v); var h = line(c); h.add_child(par(e[1], 15, 0.95)); var n = m.lab(("+" if e[2] > 0 else "") + mon(e[2]), 16); n.add_theme_color_override("font_color", GR if e[2] > 0 else Color.WHITE); h.add_child(n)
func mv_(ok, t_):
	if ok: g.play("coin", -6); g.hint(t_); rebuild()
	else: poor("Не получилось: денег не хватает")
func b_sav(v):
	plastic(v); var q = B.b(); m.row(v, "Вклад: " + mon(q.sav), "0,4% в день, налог на проценты 20% уходит на госсчёт. Вкладом нельзя платить, сначала переведи на карту", [["Положить всё с карты", func(): mv_(B.save_in(B.card()), "Деньги на вкладе"), false, B.card() < 1], ["Положить 100 000", func(): mv_(B.save_in(100000), "Деньги на вкладе"), true, B.card() < 1]])
	if q.sav > 0: m.row(v, "Вернуть на карту", "Без потери процентов", [["100 000", func(): mv_(B.save_out(100000), "Деньги на карте")], ["Всё", func(): mv_(B.save_out(q.sav), "Деньги на карте"), true]])
func b_loan(v):
	plastic(v); var q = B.b(); var lim = B.limit()
	if q.loan > 0: m.row(v, "Долг по кредиту: " + mon(q.loan), "Платёж %s списывается с карты каждый день. Нет денег: пеня 5%%" % mon(q.pay), [["Погасить 50 000", func(): mv_(B.repay(50000), "Часть долга погашена"), false, B.card() < 1], ["Погасить всё", func(): mv_(B.card() >= q.loan and B.repay(q.loan), "Кредит закрыт"), true]])
	m.row(v, "Доступно: " + mon(lim), "0,6%% в день на %d дней. Лимит растёт с твоим уровнем и уровнем СК" % B.LDAY)
	for x in [50000, 200000, 1000000]: if lim >= x: m.row(v, "Взять " + mon(x), "Платёж около %s в день" % mon(ceilf((q.loan + x) / B.LDAY + (q.loan + x) * B.LONP)), [["Точно берём?" if sure == "l%d" % x else "Взять", func(): ask("l%d" % x, func(): mv_(B.borrow(x), "Деньги на карте")), true]])
func b_gov(v):
	var q = B.g(); var b = card(v, Color(0.30, 0.60, 1.0, 0.16)); b.add_child(m.lab("Госсчёт", 16, 0.8)); b.add_child(m.lab(mon(q.bal), 36)); b.add_child(par("Сюда уходят все налоги, пошлины и штрафы в игре. Деньги копятся и никуда не тратятся.", 14, 0.75))
	if q.k.is_empty(): v.add_child(par("Пока пусто. Первый налог придёт с первой покупки картой или с первого рейса.", 14)); return
	var L = q.k.keys(); L.sort_custom(func(x, y): return q.k[x] > q.k[y])
	for k in L: var c = card(v); var h = line(c); h.add_child(par(B.KIND.get(k, k), 15, 0.95)); h.add_child(m.lab(mon(q.k[k]), 16)); bar(c, q.k[k] / maxf(1.0, q.bal), BL, 6)
