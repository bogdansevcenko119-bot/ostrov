extends RefCounted
# судоходная компания (СК): много судов, рейсы по настоящим часам, даже когда игра закрыта
# рейс: фрахт − топливо − зарплаты − порт − страховка − процент управляющего. Каждые сутки: стоянка, офис, лизинг, налог на прибыль
# рынок качается: бывают недели, когда выгоднее стоять, чем возить
const REG := 500000 # открыть СК в «Стакане»
const LD := 60 # дней лизинга
const TEU0 := 700
# id, название, контейнеров, цена, топливо, экипаж, расходы в сутки, нужен уровень СК, скорость, о судне, чем возит
const CL := [["dun", "Дунай 350", 350, 4800000, 0.58, 0.62, 84000, 1, 1.0, "Маленькое и неприхотливое. Хорошо для старта", "box"], ["onx", "ONYX 700", 700, 12000000, 1.0, 1.0, 235000, 1, 1.0, "Рабочая лошадка, 143 метра, экипаж 18 человек", "box"], ["bal", "Балкер «Степь»", 820, 15000000, 1.0, 0.9, 330000, 2, 1.08, "Возит зерно и руду. Цены скачут сильнее всего", "bulk"], ["chr", "Черномор 1300", 1300, 29000000, 1.66, 1.3, 700000, 4, 0.97, "Большой фрахт, но в спад много стоит на простое", "box"], ["ocn", "Океан 2600", 2600, 68000000, 3.0, 1.7, 1500000, 6, 0.92, "Гигант для дальних линий. Ошибка в рынке обходится дорого", "box"]]
const PORTS := [["Констанца", 130, 0], ["Стамбул", 380, 0], ["Пирей", 730, 0], ["Порт-Саид", 1150, 5], ["Барселона", 1950, 10], ["Роттердам", 3600, 20], ["Нью-Йорк", 5300, 35], ["Шанхай", 8300, 50]]
const REGP := [0, 0, 1, 1, 1, 2, 2, 2]; const REGN := ["Чёрное море", "Средиземье", "Океан", "Зерно и руда"]
# груз: название, ставка, вес, репутация, требование, пояснение
const CARGO := [["Бытовая техника", 1.0, 1.0, 0, "", "Обычный груз"], ["Стройматериалы", 0.9, 1.1, 0, "", "Тяжёлый, топлива уйдёт больше"], ["Одежда и обувь", 0.96, 0.95, 0, "", "Лёгкий груз"], ["Автозапчасти", 1.07, 1.03, 0, "", "Обычный груз"], ["Новогодние подарки", 1.2, 0.95, 0, "ny", "Только зимой, везти надо вовремя"], ["Мандарины и бананы", 1.3, 1.0, 0, "ref", "Нужны розетки для холодильных контейнеров. За опоздание двойной штраф"], ["Удобрения", 1.22, 1.08, 20, "", "Опасный груз, страховка дороже"], ["Электроника", 1.35, 0.95, 40, "", "Дорогой груз, нужна репутация"], ["Лопасти ветряков", 1.55, 1.05, 60, "pro", "Только с опытным экипажем"]]
const BULK := [["Пшеница", 1.0, 1.0, 0, "", "Спокойный груз"], ["Кукуруза", 0.95, 1.0, 0, "", "Спокойный груз"], ["Железная руда", 1.08, 1.22, 0, "", "Очень тяжёлая, топлива уйдёт больше"], ["Удобрения", 1.16, 1.05, 12, "", "Нужна репутация"], ["Подсолнечник", 1.10, 0.95, 5, "", "Хорошая ставка"]]
const CREW := [["Эконом", 0.72, 1.45, 1.25, 1.04, "Дёшево, но чаще поломки и ошибки"], ["Обычный", 1.0, 1.0, 1.0, 1.0, "Надёжная команда из 18 человек"], ["Опытный", 1.42, 0.55, 0.8, 0.95, "Идут быстрее, берегут судно, берут сложный груз"]]
const SPD := [["Экономный", 1.25, 0.72, 0.8], ["Обычный", 1.0, 1.0, 1.0], ["Полный", 0.8, 1.5, 1.45]]
# улучшения: ключ, название, цена, пояснение
const UPS := [["teu", "Расширенные крепления", 950000, "+200 контейнеров на борт, фрахт до 28% больше"], ["eco", "Экономичный двигатель", 1400000, "Топлива уходит на 18% меньше"], ["ref", "Розетки для холодильников", 620000, "Открывает фрукты: ставка на 30% выше"], ["nav", "Спутниковая навигация", 480000, "Шторма и поломки случаются вдвое реже"], ["hul", "Новая покраска корпуса", 360000, "Корпус изнашивается вдвое медленнее"]]
# события в рейсе: заголовок, рассказ, варианты [текст, что будет], что выберет капитан без тебя
# отделы: что даёт каждый уровень
const DEP := [["sale", "Отдел продаж", "Фрахт +2,5%", 220000], ["fuel", "Снабжение", "Топливо дешевле на 2,5%", 200000], ["tech", "Техническая служба", "Износ и ремонт −6%", 180000], ["safe", "Безопасность", "Происшествий меньше на 7%", 200000], ["fin", "Бухгалтерия", "Процент управляющих −1%, налоги платятся вовремя сами", 160000]]
const LV := [0, 300, 1200, 3200, 7000, 13000, 22000, 34000, 50000, 75000] # опыт для уровня СК
# беды на берегу: раз в несколько недель, доля цены судна
const BAD := [["Утечка топлива: экологический штраф", 0.030], ["Сломался бортовой кран", 0.022], ["Судно задело причал, порт требует компенсацию", 0.036], ["Сгорел дизель-генератор", 0.028], ["Инспекция задержала судно, пришлось срочно чинить", 0.018]]
# новости рынка: текст, где, ставка, топливо
const NW := [["Судов больше, чем груза: ставки падают везде", -1, -0.30, 0], ["Забастовки в портах Европы", 2, -0.38, 0], ["Праздники близко: товар везут срочно", -1, 0.34, 0], ["Дунай обмелел, суда идут полупустыми", 0, -0.30, 0], ["Конкурент демпингует на Чёрном море", 0, -0.42, 0], ["Канал закрыт, суда идут в обход: океан дорожает", 2, 0.46, 70], ["Нефть подскочила", -1, 0.0, 190], ["Нефть подешевела", -1, 0.0, -120], ["Неделя штормов на Средиземном море", 1, -0.28, 0], ["Завод ищет суда на Чёрном море", 0, 0.40, 0], ["Торговля встала: кризис", -1, -0.44, 30], ["Открыли новую торговую линию", 1, 0.36, 0], ["Рекордный урожай: зерно некому везти", 3, 0.60, 0], ["Запрет на вывоз зерна", 3, -0.55, 0], ["Новый договор: грузов больше везде", -1, 0.24, 0]]
const EV := {
	"storm": ["Шторм впереди", "Волны до семи метров. Капитан ждёт решения", [["Обойти", "Дольше на 12%, топлива +10%"], ["Идти прямо", "Быстро, но можно повредить корпус и потерять груз"]], 0],
	"eng": ["Стучит двигатель", "Механик просит остановиться", [["Чинить самим", "Дольше на 14%, получится не всегда"], ["Вызвать мастера", "Дорого, зато без задержки"]], 0],
	"extra": ["Попутный груз", "В порту рядом просят забрать ещё партию", [["Забрать", "Дольше на 9%, фрахт больше"], ["Отказаться", "Идём по графику"]], 1],
	"sos": ["Сигнал SOS", "Рыбацкая лодка тонет в часе хода", [["Идти на помощь", "Дольше на 7%, репутация и настрой команды вырастут"], ["Передать координаты", "Без задержки, репутация немного упадёт"]], 0],
	"cust": ["Таможенный досмотр", "Хотят проверить все контейнеры", [["Ждать проверки", "Дольше на 10%"], ["Ускоренное оформление", "Платно, зато сразу"]], 0],
	"bunk": ["Дешёвое топливо", "Бункеровщик отдаёт остатки на 30% дешевле рынка", [["Взять 120 т", "Оплата из кассы компании"], ["Не надо", "Идём дальше"]], 1],
	"prem": ["Команда просит премию", "Ребята работают без выходных", [["Дать премию", "Настрой вырастет, рейсы пойдут ровнее"], ["Отказать", "Настрой упадёт"]], 1],
	"lash": ["Ослабли крепления", "Верхний ярус качается", [["Сбавить ход", "Дольше на 9%, груз цел"], ["Не сбавлять", "Часть контейнеров может упасть за борт"]], 0],
	"ice": ["Лёд на Дунае", "Русло забито льдом, без ледокола не пройти", [["Вызвать ледокол", "Дорого, зато без задержки"], ["Ждать", "Дольше на 18%, топлива +6%"]], 1],
	"strike": ["Забастовка в порту", "Краны стоят, разгрузки нет", [["Ждать", "Дольше на 20%"], ["Уйти в соседний порт", "Клиент удержит 12% фрахта"]], 0],
	"mel": ["Сели на мель", "Судно не движется, корпус под нагрузкой", [["Буксиры", "Очень дорого, корпус почти цел"], ["Ждать большую воду", "Дольше на 15%, корпус пострадает"]], 0],
	"claim": ["Претензия клиента", "Говорит, что часть груза намокла", [["Заплатить", "Минус 10% фрахта, репутация цела"], ["Идти в суд", "Можно выиграть или отдать вдвое больше"]], 0]}
var S; var B; var clk := -1.0; var hold := -1; var news := []; var cur := 0; var behind := false # hold: номер судна, где сейчас хозяин; news: сообщения игроку
func _init(s, bank = null): S = s; B = bank; move_()
func now() -> float: return clk if clk >= 0 else Time.get_unix_time_from_system()
func K() -> Dictionary: return S.d.get("sk", {})
func sk() -> bool: return not K().is_empty()
func L() -> Array: return K().get("ships", [])
func own() -> bool: return not L().is_empty()
func f() -> Dictionary:
	var a = L()
	if a.is_empty(): return {}
	cur = clampi(cur, 0, a.size() - 1); return a[cur]
func by(id) -> Variant:
	for q in L(): if int(q.id) == int(id): return q
	return null
func pick(id): for i in L().size(): if int(L()[i].id) == int(id): cur = i
func cl(q = null) -> Array: return CL[int((q if q != null else f()).cls)]
func bulk(q = null) -> bool: return cl(q)[10] == "bulk"
func crg(c) -> Array: return (BULK if c.get("b", 0) else CARGO)[int(c.c)]
func say(t): news.append(t); if news.size() > 6: news.pop_front()
func rn(a, b := 0) -> float: return float(hash(Vector3i(int(a), int(b), 7717)) & 0xFFFFFF) / 16777215.0
func rep() -> int: return int(K().rep)
func lvl() -> int: return int(K().get("lvl", 1))
func dep(k) -> int: return int(K().dep.get(k, 0))
func slots() -> int: return lvl() + 1
func cap() -> int: return roundi(cl()[2] * (1.285 if f().up.has("teu") else 1.0) / 10.0) * 10
func tank(q = null) -> float: return roundf(600.0 * cl(q)[4])
func big(q = null) -> float: return cl(q)[3] / 12000000.0
# ---------- компания
func found(nm) -> bool: # регистрация СК: пошлина уходит на госсчёт
	if sk() or not B.cash_pay(REG, "Регистрация СК", false): return false
	B.gov(REG, "reg"); S.d.sk = {"name": nm if nm != "" else "ONYX LINES", "t": now(), "td": now(), "lvl": 1, "xp": 0.0, "kas": 0.0, "rep": 0.0, "dep": {}, "tb": 0.0, "los": 0.0, "due": 0.0, "nid": 1, "ships": [], "used": [], "log": [], "days": [], "dv": 0.0, "sum": {"n": 0, "in": 0.0, "fuel": 0.0, "crew": 0.0, "port": 0.0, "fix": 0.0, "mgr": 0.0, "day": 0.0, "tax": 0.0, "bank": 0.0, "net": 0.0}}; S.save(); return true
func move_(): # старое сохранение: одно судно без компании
	var o = S.d.get("flt", {})
	if o.is_empty() or sk(): return
	S.d.sk = {"name": "ONYX LINES", "t": now(), "td": now(), "lvl": 1, "xp": 200.0, "kas": float(o.kas), "rep": float(o.rep), "dep": {}, "tb": 0.0, "los": 0.0, "due": 0.0, "nid": 2, "ships": [], "used": [], "log": o.log.map(func(e): e["id"] = 1; e["nm"] = o.name; return e), "days": [], "dv": 0.0, "sum": {"n": 0, "in": 0.0, "fuel": 0.0, "crew": 0.0, "port": 0.0, "fix": 0.0, "mgr": 0.0, "day": 0.0, "tax": 0.0, "bank": 0.0, "net": 0.0}}
	for k in o.sum: K().sum[k] = o.sum[k]
	var q = fresh(1, o.name); q.id = 1
	for k in ["debt", "fuel", "hull", "eng", "crew", "mor", "auto", "ins", "spd", "up", "st", "ct", "t0", "t1", "ask", "evs", "chk", "dk"]: if o.has(k): q[k] = o[k]
	q.lp = ceilf(q.debt / LD); q.w = now() + 150; K().ships.append(q); S.d.erase("flt"); S.save()
func fresh(c, nm) -> Dictionary: return {"id": 0, "cls": c, "name": nm, "born": now(), "w": now() + 150, "debt": 0.0, "lp": 0.0, "fuel": roundf(180.0 * CL[c][4]), "hull": 100.0, "eng": 100.0, "crew": 1, "mor": 75.0, "auto": 1, "ins": 1, "spd": 1, "up": {}, "st": "port", "ct": null, "t0": 0.0, "t1": 0.0, "ask": null, "evs": [], "chk": {}, "dk": "", "new": 0, "n": 0, "net": 0.0}
func cost(c, how) -> float: return roundf(CL[c][3] * (0.2 if how == "lease" else 1.0))
func buyw(c, how) -> String: # почему нельзя купить
	if not sk(): return "Сначала открой СК в «Стакане»"
	if lvl() < CL[c][7]: return "Нужен %d уровень СК" % CL[c][7]
	if L().size() >= slots(): return "Все места заняты. Новое место даёт следующий уровень СК"
	var v = cost(c, how)
	if how == "kas": return "" if K().kas >= v else "В кассе СК не хватает " + S.money(v - K().kas)
	return "" if B.card() >= v else "На карте не хватает " + S.money(v - B.card())
func buy(c, how, nm := "") -> bool: # how: card, kas, lease
	if buyw(c, how) != "": return false
	var v = cost(c, how); nm = nm if nm != "" else "ONYX STAR"
	if how == "kas": K().kas -= v; B.gov(v / 6.0, "vat")
	elif not B.pay(v, ("Первый взнос: " if how == "lease" else "Судно: ") + nm): return false
	var q = fresh(c, nm); q.id = int(K().nid); K().nid += 1
	if how == "lease": q.debt = roundf(CL[c][3] * 0.8 * 1.125); q.lp = ceilf(q.debt / LD)
	L().append(q); cur = L().size() - 1; S.save(); return true
func xp(v): # опыт и уровень СК
	var k = K(); k.xp += v
	while k.lvl < LV.size() and k.xp >= LV[int(k.lvl)]: k.lvl += 1; say("СК «%s» получила %d уровень: теперь можно держать %d судов" % [k.name, k.lvl, slots()])
func depc(k) -> float: return DEP.filter(func(q): return q[0] == k)[0][3] * pow(1.9, dep(k))
func depup(k) -> bool:
	if dep(k) >= 5 or K().kas < depc(k): return false
	K().kas -= depc(k); K().sum.fix += depc(k); K().dep[k] = dep(k) + 1; S.save(); return true
func office() -> float: return 12000.0 + 9000.0 * lvl() + 8000.0 * K().dep.values().reduce(func(a, x): return a + x, 0)
func keep_(q) -> float: return cl(q)[6] * (0.3 if q.get("lay", 0) and q.st == "port" else 1.0) # стоянка, команда и страховка судна в сутки; на приколе дешевле
func daily() -> float: return L().reduce(func(a, q): return a + keep_(q), office())
func cred() -> float: return L().reduce(func(a, q): return a + cl(q)[3] * 0.05, 0.0) # поставщики отпускают топливо в долг, пока касса не ушла слишком глубоко
func lease_() -> float: return L().reduce(func(a, q): return a + minf(q.lp, q.debt), 0.0)
# ---------- рынок
func shock(t: float, r: int) -> Array: # что случилось: ставка, топливо, новость
	var a := [0.0, 0.0]
	for j in [0, 1]: # две независимые цепочки новостей
		var b = floorf((t + j * 31000.0) / 62000.0); var u = fposmod(t + j * 31000.0, 62000.0) / 62000.0
		if rn(b, 500 + j) < 0.45: continue
		var e = NW[int(rn(b, 510 + j) * (NW.size() - 0.01))]; var k = smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.8, 1.0, u))
		if e[1] == -1 and r != 3 or e[1] == r: a[0] += e[2] * k
		a[1] += e[3] * k
	return a
func idx(r: int, t := -1.0) -> float: # индекс фрахта, 1.0 это норма
	if t < 0: t = now()
	var v = 0.99 + 0.24 * sin(t / 138000.0 + r * 1.1) + 0.15 * sin(t / 47000.0 + r * 0.9)
	if r == 3: v = 0.99 + 0.36 * sin(t / 119000.0) + 0.20 * sin(t / 41000.0 + 0.7)
	return clampf(v + shock(t, r)[0], 0.40, 1.95)
func feed(t := -1.0) -> Array: # лента новостей за двое суток: [время, текст, хорошо ли]
	if t < 0: t = now()
	var o := []
	for j in [0, 1]:
		for n in 4:
			var b = floorf((t + j * 31000.0) / 62000.0) - n
			if b < 0 or rn(b, 500 + j) < 0.45: continue
			var e = NW[int(rn(b, 510 + j) * (NW.size() - 0.01))]; o.append([b * 62000.0 - j * 31000.0 + 4000.0, e[0], e[2] > 0 or e[3] < 0])
	o = o.filter(func(q): return q[0] <= t); o.sort_custom(func(x, y): return x[0] > y[0]); return o
func fuel_at(t: float) -> int: var k = floorf(t / 10800.0); return roundi(640 + 110 * sin(t / 42000.0) + 50 * sin(t / 15500.0 + 1.3) + (rn(k, 3) - 0.5) * 60 + shock(t, 9)[1])
func fuel() -> float: return roundf(fuel_at(now()) * (1.0 - 0.025 * dep("fuel")) if sk() else fuel_at(now()))
func fuel_word() -> String: var p = fuel_at(now()); return "дёшево" if p < 560 else ("дорого" if p > 740 else "обычная цена")
func winter(t) -> bool: var m = Time.get_datetime_dict_from_unix_time(int(t)).month; return m == 12 or m <= 2
func can(c) -> String: # почему груз пока нельзя взять
	var g = crg(c)
	if rep() < maxi(g[3], PORTS[c.p][2]): return "Нужна репутация %d" % maxi(g[3], PORTS[c.p][2])
	if g[4] == "ref" and not f().up.has("ref"): return "Нужны розетки для холодильников"
	if g[4] == "pro" and int(f().crew) < 2: return "Нужен опытный экипаж"
	return ""
func offers(t := -1.0) -> Array: # доска контрактов обновляется каждые два часа, у каждого класса судов своя
	var at = now() if t < 0 else t; var b = int(at / 7200.0); var o := []; var r0 = rep(); var i := 0; var s = int(f().cls) * 211; var bk = bulk()
	while o.size() < 6 and i < 40:
		i += 1; var p = int(rn(b, s + i * 5) * 5.99) if r0 < 20 else int(rn(b, s + i * 5) * 7.99); var c = int(rn(b, s + i * 5 + 1) * ((BULK if bk else CARGO).size() - 0.01)); var g = (BULK if bk else CARGO)[c]
		if g[4] == "ny" and not winter(at): continue
		if f().cls >= 4 and p < 2: continue # гиганту в маленький порт нельзя
		if o.any(func(q): return q.p == p and (q.c == c or o.size() < 4)) or PORTS[p][2] > r0 + 20 or g[3] > r0 + 25: continue
		var x = idx(3 if bk else REGP[p], b * 7200.0); var n = roundi(cap() * lerpf(0.62, 1.0, rn(b, s + i * 5 + 2)) * clampf(x + 0.28, 0.5, 1.0) / 10.0) * 10; var id = b * 1000 + s % 900 + i
		if K().used.any(func(u): return int(u) == id): continue
		o.append({"id": id, "p": p, "c": c, "b": int(bk), "n": n, "x": x, "pay": roundi(n / 700.0 * (19000 + PORTS[p][1] * 88.0) * g[1] * (1 + r0 / 400.0) * x * (1.0 + 0.025 * dep("sale")) * lerpf(0.92, 1.14, rn(b, s + i * 5 + 3)) / 100.0) * 100.0})
	return o
# ---------- расчёт рейса
func wearf() -> float: return CREW[int(f().crew)][3] * (1.15 if f().mor < 35 else 1.0) * (1.0 - 0.06 * dep("tech"))
func secs(c, sp) -> float: return (4 + PORTS[c.p][1] * 0.066) * 60.0 * SPD[sp][1] * CREW[int(f().crew)][4] * cl()[8] * (1.0 + maxf(0, 60 - f().eng) / 150.0)
func tons(c, sp) -> float: return PORTS[c.p][1] * 0.052 * cl()[4] * SPD[sp][2] * crg(c)[2] * (0.82 if f().up.has("eco") else 1.0) * (1.0 + (100 - f().eng) / 260.0 + (100 - f().hull) / 420.0)
func wage(c) -> float: return roundf((4 + PORTS[c.p][1] * 0.066) * 250.0 * cl()[5] * CREW[int(f().crew)][1] / 100.0) * 100.0
func insur(c) -> float: return roundf(c.pay * (0.05 if crg(c)[0] == "Удобрения" else 0.03) / 100.0) * 100.0
func pfee(c) -> float: return 2500.0 * cl()[5] + roundf(c.pay * 0.0002) * 100.0
func wr(c, sp) -> float: return (PORTS[c.p][1] / 1000.0) * ((0.5 if f().up.has("hul") else 1.0) * 2500 + 1.5 * SPD[sp][3] * 3000) * wearf() * big()
func est(c, sp) -> Dictionary: # смета: всё, что спишется за рейс
	var q := {"t": secs(c, sp), "tons": tons(c, sp), "crew": wage(c), "pilot": 2000.0, "port": pfee(c), "ins": insur(c) if f().ins else 0.0}; q.fuel = roundf(q.tons * fuel() / 100.0) * 100.0
	q.wear = wr(c, sp); q.net = c.pay - q.fuel - q.crew - q.pilot - q.port - q.ins - q.wear; return q
func short_(c, sp) -> float: return maxf(0, ceilf(tons(c, sp) * 1.12 - f().fuel)) # сколько топлива докупить, с запасом на обход шторма
func adv(c) -> float: return roundf(c.pay * 0.003) * 100.0 # аванс 30%
func why(c, sp) -> String: # почему рейс нельзя начать
	var q = f(); var w = can(c)
	if q.st != "port": return "Судно занято"
	if w != "": return w
	if q.hull < 20: return "Корпус изношен, нужен док"
	if q.eng < 20: return "Двигатель изношен, нужен ремонт"
	if tons(c, sp) * 1.12 > tank(): return "Не хватит бака: выбери экономный ход"
	var need = short_(c, sp) * fuel() + insur(c) * q.ins
	if K().kas + adv(c) + cred() < need: return "В кассе не хватает %s" % S.money(need - K().kas - adv(c) - cred())
	return ""
func refuel(t, pay := true) -> bool: # купить топливо из кассы компании
	var q = f(); t = minf(t, tank() - q.fuel); var c = roundf(t * fuel())
	if t <= 0 or pay and K().kas < c: return false
	K().kas -= c; K().sum.fuel += c; K().tb -= c; q.fuel += t; return true
func depart(c, sp, me := false) -> bool:
	if why(c, sp) != "": return false
	var q = f(); K().kas += adv(c); var t = short_(c, sp)
	if t > 0: refuel(t, false)
	var i = insur(c) if q.ins else 0.0; K().kas -= i; K().used.append(c.id); K().used = K().used.slice(-60); q.lay = 0
	q.ct = c.duplicate(); q.ct.merge({"sp": sp, "got": adv(c), "ins": i, "x": 0.0, "me": me, "lost": 0.0, "late": 0.0, "px": fuel(), "notes": []}, true); q.ct.T = secs(c, sp); q.ct.tons = tons(c, sp); q.ct.crew = wage(c)
	q.ct.port = pfee(c) + (0.0 if me else 2000.0); q.st = "sea"; q.t0 = now(); q.t1 = now() + q.ct.T; q.ask = null; q.evs = []
	# события: чаще в долгих рейсах, реже с опытной командой, навигацией и отделом безопасности
	var k = clampf(PORTS[c.p][1] / 1400.0, 0.35, 2.4) * CREW[int(q.crew)][2] * (1.2 if q.mor < 35 else 1.0) * (1.0 - 0.07 * dep("safe")); var n = int(k) + (1 if rn(c.id, 91) < k - int(k) else 0); var nv = 0.5 if q.up.has("nav") else 1.0
	for j in n:
		var W = [["storm", 1.3 * nv], ["eng", (0.5 + (100 - q.eng) / 40.0) * nv * (0.3 if q.chk.get("eng", 0) else 1.0)], ["extra", 1.0], ["sos", 0.5], ["cust", 0.8], ["bunk", 0.6], ["prem", 0.5 if q.mor < 85 else 0.0], ["lash", 0.0 if c.get("b", 0) else 0.15 if q.chk.get("lash", 0) else 1.0], ["ice", 1.1 if winter(now()) else 0.0], ["strike", 0.6], ["mel", 0.45 * nv], ["claim", 0.5]].filter(func(w): return not q.evs.any(func(e): return e.k == w[0])); var s := 0.0
		for w in W: s += w[1]
		var r = rn(c.id, 100 + j) * s; var e = W[-1][0]
		for w in W:
			r -= w[1]
			if r <= 0: e = w[0]; break
		q.evs.append({"k": e, "u": 0.16 + (j + rn(c.id, 120 + j)) * 0.66 / n, "r": rn(c.id, 140 + j)})
	q.evs.sort_custom(func(x, y): return x.u < y.u); q.chk = {}; return true
# ---------- события
func delay(k): var c = f().ct; f().t1 += c.T * k; c.late += k
func burn(k): f().ct.tons *= 1 + k
func pc(k) -> float: return roundf(f().ct.pay * k / 100.0) * 100.0
func hurt(k, v): # повреждение: страховка возвращает 80% цены ремонта
	var q = f(); q[k] = maxf(3, q[k] - v)
	if q.ct.ins > 0: q.ct.x -= v * (2500 if k == "hull" else 3000) * big() * 0.8
func rp(v): K().rep = clampf(K().rep + v, 0, 100)
func decide(i: int, own_ := true):
	var q = f(); var e = q.ask
	if e == null: return
	q.ask = null; var c = q.ct; var r = e.r; var t = ""; var pro = int(q.crew) == 2
	match [e.k, i]:
		["storm", 0]: delay(0.12); burn(0.10); t = "Обошли шторм"
		["storm", 1]:
			if r < (0.72 if pro else 0.55): t = "Прошли шторм без потерь"; rp(1)
			else: var d = 5 + r * 8; hurt("hull", d); c.lost += 0.04 + r * 0.06; t = "Шторм помял корпус (−%d%%) и смыл часть груза" % roundi(d)
		["eng", 0]:
			if r < (0.85 if pro else 0.62): delay(0.14); t = "Механики сами починили двигатель"
			else: delay(0.26); hurt("eng", 6); t = "Чинили долго, двигатель сдал на 6%"
		["eng", 1]: c.x += pc(0.06); q.eng = minf(100, q.eng + 4); t = "Мастер быстро починил двигатель"
		["extra", 0]: delay(0.09); var v = pc(0.10 + r * 0.07); c.x -= v; t = "Взяли попутный груз: +" + S.money(v)
		["extra", 1]: t = "От попутного груза отказались"
		["sos", 0]: delay(0.07); rp(5); q.mor = minf(100, q.mor + 10); t = "Спасли рыбаков, репутация +5"
		["sos", 1]: rp(-2); t = "Передали координаты спасателям"
		["cust", 0]: delay(0.10); t = "Прошли таможенный досмотр"
		["cust", 1]: c.x += pc(0.04); t = "Оплатили ускоренное оформление"
		["bunk", 0]:
			var v = minf(120.0 * cl()[4], tank() - q.fuel); var m = roundf(v * fuel() * 0.7)
			if K().kas >= m and v > 5: K().kas -= m; q.fuel += v; K().sum.fuel += m; K().tb -= m; t = "Взяли %d т дешёвого топлива" % roundi(v)
			else: t = "На топливо не хватило кассы или места в баке"
		["bunk", 1]: t = "Дешёвое топливо не взяли"
		["prem", 0]: c.x += pc(0.03); q.mor = minf(100, q.mor + 22); t = "Команда получила премию"
		["prem", 1]: q.mor = maxf(0, q.mor - 12); t = "В премии отказали, настрой упал"
		["lash", 0]: delay(0.09); t = "Сбавили ход и закрепили груз"
		["lash", 1]:
			if r < 0.5: t = "Груз устоял"
			else: c.lost += 0.03 + r * 0.05; t = "За борт ушла часть контейнеров"
		["ice", 0]: c.x += pc(0.07); t = "Ледокол провёл судно"
		["ice", 1]: delay(0.18); burn(0.06); t = "Ждали, пока откроется русло"
		["strike", 0]: delay(0.20); t = "Простояли из-за забастовки"
		["strike", 1]: c.x += pc(0.12); t = "Разгрузились в соседнем порту"
		["mel", 0]: c.x += pc(0.22); hurt("hull", 2); t = "Буксиры сняли судно с мели"
		["mel", 1]: delay(0.15); hurt("hull", 6 + r * 9); t = "Сошли с мели сами, корпус пострадал"
		["claim", 0]: c.x += pc(0.10); t = "Заплатили клиенту по претензии"
		["claim", 1]:
			if r < 0.5: t = "Выиграли суд с клиентом"
			else: c.x += pc(0.20); rp(-2); t = "Проиграли суд: отдали вдвое больше"
	c.notes.append(t)
	if own_: S.save()
# ---------- приход
func arrive():
	var q = f(); var k = K(); var c = q.ct; q.fuel = maxf(0, q.fuel - c.tons); var nm = PORTS[c.p][1] / 1000.0; var w = wearf()
	q.hull = maxf(3, q.hull - nm * (0.5 if q.up.has("hul") else 1.0) * w); q.eng = maxf(3, q.eng - nm * 1.5 * SPD[c.sp][3] * w)
	var late = maxf(0, c.late - 0.16); var g = crg(c); var pen = c.pay * minf(0.35, late * 1.3) * (2.0 if g[4] in ["ref", "ny"] else 1.0); var loss = c.pay * minf(0.5, c.lost) * (0.25 if c.ins > 0 else 1.0)
	pen = roundf(pen / 100) * 100; loss = roundf(loss / 100) * 100; var left = c.pay - c.got - pen - loss - c.x; var fu = roundf(c.tons * c.px / 100) * 100
	var net = c.pay - pen - loss - c.x - c.crew - c.port - c.ins - fu; var mg := 0.0; k.kas += left - c.crew - c.port
	if q.auto and net > 0: mg = roundf(net * (0.12 - 0.01 * dep("fin")) / 100.0) * 100; k.kas -= mg; net -= mg
	B.gov(c.crew * 0.23, "sal"); B.gov(c.port * 0.5, "port"); k.tb += net + fu # топливо уже учтено при покупке
	rp(0.5 + nm * 0.2 if late <= 0 and loss <= 0 else (-2.5 if pen > 0 else -0.5)); q.mor = clampf(q.mor + (1.5 if int(q.crew) else -1.0) - (3.0 if c.sp == 2 else 0.0), 0, 100)
	var s = k.sum; s.n += 1; s["in"] += c.pay - pen - loss; s.crew += c.crew; s.port += c.port + c.ins; s.mgr += mg; s.net += net; q.n += 1; q.net += net; k.dn = float(k.get("dn", 0.0)) + net
	k.log.push_front({"t": now(), "id": q.id, "nm": q.name, "p": c.p, "c": c.c, "b": c.get("b", 0), "n": c.n, "in": c.pay, "fuel": fu, "crew": c.crew, "port": c.port, "ins": c.ins, "pen": pen, "loss": loss, "x": c.x, "mgr": mg, "net": net, "me": c.me, "ev": c.notes}); k.log = k.log.slice(0, 40)
	xp(5.0 + clampf(net / 12000.0, -2.0, 25.0)); q.st = "port"; q.ct = null; q.evs = []; q.ask = null; q.w = now() + 150; q.new = int(q.get("new", 0)) + 1
# ---------- ремонт
func fixc(k) -> float: return roundf((100 - f()[k]) * (2500 if k == "hull" else 3000) * big() * (1.0 - 0.06 * dep("tech")) / 100.0) * 100.0
func fixt(k) -> float: return (100 - f()[k]) * (30.0 if k == "hull" else 22.0) # секунд
func repair(k, pay := true) -> bool:
	var q = f(); var c = fixc(k)
	if q.st != "port" or c <= 0 or pay and K().kas < c: return false
	K().kas -= c; K().sum.fix += c; K().tb -= c; q.st = "dock"; q.dk = k; q.t0 = now(); q.t1 = now() + fixt(k); return true
# ---------- время идёт: все суда и сутки компании по порядку
func best() -> Variant: # управляющий выбирает самый выгодный рейс в час; в убыток сам не повезёт
	var b = null; var bv := 0.0; var sp = int(f().spd)
	for c in offers():
		if why(c, sp) != "": continue
		var q = est(c, sp); var v = q.net / (q.t + 240.0)
		if v > bv: bv = v; b = c
	return b
func boss(): # решения управляющего в порту
	var q = f(); var k = K()
	for z in ["eng", "hull"]:
		if q[z] < 62 and k.kas >= fixc(z): repair(z); return
	if fuel_at(now()) < 560 and q.fuel < tank() * 0.65 and k.kas > 150000 * big() + 2 * daily(): refuel(minf(tank() - q.fuel, (k.kas - 100000 * big() - daily()) / fuel()))
	var c = best()
	if c != null: depart(c, int(q.spd))
	else: q.w = now() + 1800.0
func day(): # сутки: стоянка, офис, лизинг, налог
	var k = K(); var v = daily(); k.kas -= v; k.sum.day += v; k.tb -= v; var d = float(k.get("dn", 0.0)) - v; k.dn = 0.0; B.gov(office() * 0.15, "sal")
	for q in L():
		var z = rn(k.td / 86400.0, 700 + int(q.id))
		if z < 0.07 * (1.0 - 0.12 * dep("safe")): # беда на берегу
			var e = BAD[int(z * 9973.0) % BAD.size()]; var c = roundf(cl(q)[3] * e[1] * (0.5 if q.ins else 1.0) / 1000.0) * 1000.0; k.kas -= c; k.tb -= c; k.sum.fix += c; d -= c; say("«%s». %s: %s" % [q.name, e[0], S.money(c)]); k.bad = k.get("bad", []); k.bad.push_front([now(), q.name + ". " + e[0], c]); k.bad = k.bad.slice(0, 6)
			if "штраф" in e[0]: B.gov(c, "fine")
		if q.debt > 0:
			var p = minf(q.lp, q.debt)
			if k.kas >= p:
				k.kas -= p; q.debt -= p; k.sum.bank += p; d -= p
				if q.debt <= 0: say("Лизинг выплачен! «%s» полностью твоё" % q.name)
			else: q.debt += roundf(p * 0.03); rp(-1); say("Касса СК пуста: банк начислил пеню за лизинг «%s»" % q.name)
	if k.due > 0: # прошлый налог не оплачен вовремя
		var fine = roundf(k.due * 0.1); k.due += fine; k.fine = float(k.get("fine", 0.0)) + fine; rp(-1); say("Налог СК просрочен: пеня %s" % S.money(fine))
	if k.tb > 0: var u = minf(k.los, k.tb); k.los -= u; var tx = roundf((k.tb - u) * 0.18); k.due += tx; k.sum.tax += tx; d -= tx
	else: k.los -= k.tb
	k.tb = 0.0
	if dep("fin") > 0 and k.due > 0 and k.kas >= k.due: paytax()
	k.days.append([now(), roundf(d)]); k.days = k.days.slice(-30)
	if k.kas < 0: k.kas += k.kas * 0.01
	if k.kas < 0 and k.kas > -v * 1.5: say("Касса СК «%s» в минусе: %s. Внеси деньги или продай судно" % [k.name, S.money(k.kas)])
func paytax() -> bool:
	var k = K()
	if k.due <= 0 or k.kas < k.due: return false
	var fi = float(k.get("fine", 0.0)); k.kas -= k.due; B.gov(k.due - fi, "prof"); B.gov(fi, "fine"); k.due = 0.0; k.fine = 0.0; S.save(); return true
func nx(q) -> float: # когда у судна следующее событие
	if q.st == "port": return q.w if q.auto else 1e18
	if q.st == "dock": return q.t1
	if q.ask != null: return minf(q.ask.till, q.t1)
	for x in q.evs: if not x.get("ok", 0): return q.t0 + q.ct.T * x.u
	return q.t1
func one(q, end): # одно событие судна
	var t = now()
	if q.st == "port":
		if hold == int(q.id) and end - t < 900: q.w = end + 60; return
		boss(); return
	if q.st == "dock": q[q.dk] = 100.0; q.st = "port"; q.w = t + 60; say(("Двигатель" if q.dk == "eng" else "Корпус") + " «%s» как новый" % q.name); return
	if q.ask != null: decide(EV[q.ask.k][3], false); return
	for e in q.evs:
		if e.get("ok", 0): continue
		e.ok = 1; q.ask = {"k": e.k, "r": e.r, "till": t + clampf(q.ct.T * 0.1, 60, 900)}
		if end - t < 900: say("«%s»: %s. Реши в приложении «Бизнес»" % [q.name, EV[e.k][0].to_lower()])
		return
	arrive()
	if end - t < 900: say("«%s» вернулся: %s" % [q.name, ("прибыль " if K().log[0].net >= 0 else "убыток ") + S.money(K().log[0].net)])
func tick(ms := 9.0) -> bool: # догнать настоящее время; true, если что-то изменилось
	if not sk(): return false
	var k = K(); var end = now(); var real = clk; var ch := false; var t0 = Time.get_ticks_usec(); var c0 = cur; behind = false; var sh := 0.0
	if end < k.td - 86400: sh = end - k.td # часы на телефоне перевели назад
	elif end - k.td > 1209600: sh = end - k.td - 1209600 # дольше двух недель не считаем
	if sh != 0: 
		k.td += sh
		for q in L(): q.w += sh; q.t0 += sh; q.t1 += sh; if q.ask != null: q.ask.till += sh
	var n := 0
	while true:
		n += 1
		if n % 6 == 0 and Time.get_ticks_usec() - t0 > ms * 1000.0: behind = true; break
		var b := -1; var t = k.td + 86400.0
		for i in L().size(): var x = nx(L()[i]); if x < t: t = x; b = i
		if t > end: break
		clk = t
		if b < 0: k.td += 86400.0; day()
		else: cur = b; one(L()[b], end)
		clk = real; ch = true
	clk = real; cur = c0
	if ch and not behind: S.save()
	return ch
# ---------- касса
func take(v := -1.0) -> float: # дивиденды хозяину: на карту, минус налог 10%
	var k = K(); var c = maxf(0, k.kas) if v < 0 else minf(v, maxf(0, k.kas)); c = floorf(c)
	if c < 1: return 0.0
	k.kas -= c; var tx = roundf(c * 0.1); B.gov(tx, "div"); B.add(c - tx, "Дивиденды СК"); k.dv = float(k.get("dv", 0.0)) + c; S.save(); return c - tx
func put(v) -> bool: # хозяин вносит деньги с карты
	if not B.pay(v, "Взнос в СК", false): return false
	K().kas += v; S.save(); return true
func paydebt() -> bool: # досрочно закрыть лизинг из кассы
	var q = f()
	if q.debt <= 0 or K().kas < q.debt: return false
	K().kas -= ceilf(q.debt); K().sum.bank += q.debt; q.debt = 0.0; S.save(); return true
func upc(u) -> float: return roundf(u[2] * big() / 10000.0) * 10000.0
func upg(k) -> bool: # улучшения покупает компания
	for u in UPS:
		if u[0] == k and not f().up.has(k) and K().kas >= upc(u): K().kas -= upc(u); K().sum.fix += upc(u); K().tb -= upc(u); f().up[k] = 1; S.save(); return true
	return false
func sellc() -> float: # цена продажи
	var q = f(); var v = cl()[3] * 0.62 * (0.5 + (q.hull + q.eng) / 400.0) * clampf(idx(3 if bulk() else 1), 0.75, 1.2) - q.debt
	for u in UPS: if q.up.has(u[0]): v += upc(u) * 0.4
	return roundf(v)
func sell() -> float:
	var v = sellc(); var q = f()
	if q.st != "port": return 0.0
	K().kas += v; L().erase(q); cur = 0; S.save(); return v
static func dur(s) -> String: s = int(maxf(0, s)); return "%d ч %02d мин" % [s / 3600, s / 60 % 60] if s >= 3600 else ("%d мин" % ceili(s / 60.0) if s >= 60 else "%d с" % s)
func frac(q = null) -> float: q = q if q != null else f(); return clampf((now() - q.t0) / maxf(1, q.t1 - q.t0), 0, 1)
