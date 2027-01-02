extends RefCounted
# страницы транспортной компании в «Бизнесе»
var g; var m; var F; var T; var sub := "co"; var nm_ := "ONYX CARGO"
func setup(g_, m_, f_): g = g_; m = m_; F = f_; T = load("res://tko.gd").new(g.S, m.bank); T.tick()
func mon(v) -> String: return g.S.money(v)
func sw(v): # выбор компании
	var h = F.line(v); var on = F.biz
	for q in [["sk", "Судоходная (СК)"], ["tk", "Транспортная (ТК)"], ["it", "IT"]]: var b = m.btn(q[1], func(): F.biz = q[0]; F.sure = ""; m.build(), on == q[0]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
func page():
	if F.biz == "it": var v0 = m.page(); sw(v0); m.row(v0, "IT-компания", "Появится позже: сначала корабли и фуры", []); return
	if not T.has(): intro(); return
	F.tabs([["co", "Компания"], ["trk", "Тягачи"], ["ord", "Заказы"], ["log", "Отчёты"]], sub, func(s): sub = s; F.sure = ""; m.build()); var v = m.page(); F.sc = v.get_parent(); call("t_" + sub, v)
func intro():
	var v = m.page(); F.sc = v.get_parent(); sw(v); var here = g.ckp.at == "sk"; var b = F.card(v); b.add_child(m.lab("Транспортная компания", 24))
	b.add_child(F.par("Покупаешь тягачи, нанимаешь водителей, и они возят грузы круглые сутки. Бывают поломки, аварии, штрафы и слабый рынок. С категорией CE можно ездить в рейсы самому: за них платят больше.", 15, 0.8)); b.add_child(F.par("Регистрация %s. Пошлина уходит на госсчёт." % mon(T.REG), 14, 0.65))
	if here:
		F.edit(b, "Название ТК", nm_, func(x): nm_ = x, 18); var a = F.line(b); a.alignment = BoxContainer.ALIGNMENT_END
		a.add_child(m.btn("Точно открываем?" if F.sure == "tk" else "Открыть ТК за %s" % mon(T.REG), func(): F.ask("tk", func():
			if T.found(nm_): g.play("done", -4); g.hint("ТК «%s» зарегистрирована! Купи первый тягач" % T.K().name); g.S.d.xp += 150; g.ckp.sign_(); sub = "trk"
			else: g.hint("Нужно название и %s наличными или на карте" % mon(T.REG))), true))
	else: m.row(v, "Офис в «Стакане»", "Приезжай к зданию и встань на светящийся круг у входа", [["Метка на карте", func(): m.way = g.ckp.pos("sk"); m.close(); g.hint("Метка на карте")], ["Такси", func(): g.ckp.taxi("sk"), true]])
func t_co(v):
	sw(v); var k = T.K(); var n = T.lvl(); var b = F.card(v); var h = F.line(b); var l = m.lab("ТК «%s»" % k.name, 22); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(F.mid(m.lab("Уровень %d · репутация %d" % [n, int(k.rep)], 15, 0.8)))
	if n < T.LV.size(): F.bar(b, float(k.xp - T.LV[n - 1]) / (T.LV[n] - T.LV[n - 1]), Color("#ffb648")); b.add_child(F.par("Опыт %d из %d. Следующий уровень даст место ещё для одного тягача" % [k.xp, T.LV[n]], 13))
	m.row(v, "Касса ТК: " + mon(k.kas), "Дивиденды приходят на карту, налог 10%. Оставь запас на ремонт", [["Внести 100 000", func(): put(100000)], ["Внести 1 млн", func(): put(1000000)], ["Забрать", func(): g.hint("На карту: " + mon(T.take())); g.play("cash", -4); F.rebuild(), true, k.kas < 1]])
	m.row(v, "Расходы в сутки: " + mon(T.daily()), "Водители, страховка, стоянка и офис. Налог на прибыль 18% бухгалтерия платит сама" + (", убыток прошлых дней уменьшит его" if k.los > 0 else ""), [])
	m.row(v, "Рынок перевозок: %d%%" % roundi(T.ix(T.now()) * 100), "Солярка: %d%% от обычной цены%s" % [roundi(T.fuel(T.now()) * 100), ". Своя СК даёт грузы: доход +6%" if g.S.d.has("sk") else ". Своя СК добавила бы грузов из порта"], [])
	v.add_child(m.lab("Отделы", 15, 0.7))
	for d in T.DEP: var z = T.dep(d[0]); m.row(v, "%s · %d из 3" % [d[1], z], d[2] + " за каждый уровень", [["Максимум", func(): pass, false, true]] if z >= 3 else [["Точно?" if F.sure == d[0] else mon(T.depc(d[0])), func(): F.ask(d[0], func(): up(d)), true]])
func up(d): g.hint("%s: уровень %d" % [d[1], T.dep(d[0])] if T.depup(d[0]) else "В кассе ТК не хватает денег")
func put(c):
	if T.put(c): g.play("cash", -5); F.rebuild()
	else: F.poor("На карте не хватает денег")
func t_trk(v):
	v.add_child(m.lab("Тягачи: %d из %d" % [T.L().size(), T.slots()], 15, 0.7))
	for q in T.L():
		var s = "В ремонте" if q.out else "В рейсе"; m.row(v, "%s · %s" % [T.TR[int(q.cls)][0], q.nm], "%s, вернётся через %s · состояние %d%% · рейсов %d · заработал %s" % [s, F.F.dur(q.t1 - T.now()), roundi(q.hp), q.n, mon(q.net)], [["Точно?" if F.sure == "s%d" % q.id else "Продать за " + mon(T.price(q)), func(): F.ask("s%d" % q.id, func(): T.sell(q); g.play("cash", -5)), false]])
	v.add_child(m.lab("Купить тягач с водителем", 15, 0.7))
	for i in T.TR.size():
		var c = T.TR[i]; var w = T.buyw(i); m.row(v, "%s · %s" % [c[0], mon(c[1])], "%s. За рейс около %s, в сутки расход %s%s" % [c[7], mon(c[2] - c[3]), mon(c[4]), "" if w == "" else ". " + w], [["Точно?" if F.sure == "b%d" % i else "Купить", func(): F.ask("b%d" % i, func(): bought(i)), true, w != ""]])
func bought(i): if T.buy(i): g.play("done", -5); g.hint("Тягач куплен, водитель уже едет за грузом")
func t_ord(v):
	var R = g.rig
	if not m.jobs.cert("ce"): m.row(v, "Нужна категория CE", "Тогда сможешь сам водить тягач компании", [["Курсы", func(): m.jobs.tab = "crs"; m.open("job"), true]])
	if T.L().is_empty(): m.row(v, "Нет тягачей", "Купи первый на вкладке «Тягачи»", []); return
	if R.R != null: m.jobs.run(v); return
	v.add_child(F.par("Ты ведёшь сам, деньги приходят в кассу ТК. Новые заказы каждые 20 минут", 14, 0.7))
	for o in R.orders(4, 1.0 + 0.004 * T.K().rep, 1.0, 77): R.orow(v, o, T.K().name, true)
func t_log(v):
	var k = T.K(); var b = F.card(v); b.add_child(m.lab("Всего рейсов %d, твоих %d" % [k.sum.n, k.sum.me], 18)); b.add_child(F.par("Доход %s · расход %s · налог %s" % [mon(k.sum["in"]), mon(k.sum.out), mon(k.sum.tax)], 14, 0.75))
	if k.days.size(): v.add_child(m.lab("По дням", 15, 0.7))
	for i in range(k.days.size() - 1, maxi(-1, k.days.size() - 8), -1): var d = k.days[i]; line(v, Time.get_date_string_from_unix_time(int(d[0])).substr(5).replace("-", "."), d[1])
	if k.log.size(): v.add_child(m.lab("Журнал", 15, 0.7))
	for e in k.log: line(v, e[1] + (" · " + e[3] if e[3] != "" else ""), e[2])
func line(v, t, x): var h = F.line(F.card(v)); var l = m.lab(t, 15); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); var r = m.lab(("+" if x >= 0 else "−") + mon(absf(x)), 15); r.modulate = Color("#7dffa0") if x >= 0 else Color("#ff8a80"); h.add_child(r)
