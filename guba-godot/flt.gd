extends RefCounted
# судоходный бизнес: контейнеровоз ходит в рейсы по настоящим часам, даже когда игра закрыта
# деньги рейса: фрахт − топливо − зарплаты − порт − страховка − ремонт − процент управляющего
const PRICE := 12000000
const FIRST := 2400000 # первый взнос в лизинг
const LEASE := 10800000 # остаток банку вместе с процентами
const LSH := 0.4 # доля прибыли рейса, которую забирает банк
const TANK := 600.0
const TEU0 := 700
# порт, мили, нужна репутация
const PORTS := [["Констанца", 130, 0], ["Стамбул", 380, 0], ["Пирей", 730, 0], ["Порт-Саид", 1150, 5], ["Барселона", 1950, 10], ["Роттердам", 3600, 20], ["Нью-Йорк", 5300, 35], ["Шанхай", 8300, 50]]
# груз: название, ставка, вес, репутация, требование, пояснение
const CARGO := [["Бытовая техника", 1.0, 1.0, 0, "", "Обычный груз"], ["Стройматериалы", 0.9, 1.1, 0, "", "Тяжёлый, топлива уйдёт больше"], ["Одежда и обувь", 0.96, 0.95, 0, "", "Лёгкий груз"], ["Автозапчасти", 1.07, 1.03, 0, "", "Обычный груз"], ["Новогодние подарки", 1.2, 0.95, 0, "ny", "Только зимой, везти надо вовремя"], ["Мандарины и бананы", 1.3, 1.0, 0, "ref", "Нужны розетки для холодильных контейнеров. За опоздание двойной штраф"], ["Удобрения", 1.22, 1.08, 20, "", "Опасный груз, страховка дороже"], ["Электроника", 1.35, 0.95, 40, "", "Дорогой груз, нужна репутация"], ["Лопасти ветряков", 1.55, 1.05, 60, "pro", "Только с опытным экипажем"]]
const CREW := [["Эконом", 0.72, 1.45, 1.25, 1.04, "Дёшево, но чаще поломки и ошибки"], ["Обычный", 1.0, 1.0, 1.0, 1.0, "Надёжная команда из 18 человек"], ["Опытный", 1.42, 0.55, 0.8, 0.95, "Идут быстрее, берегут судно, берут сложный груз"]]
const SPD := [["Экономный", 1.25, 0.72, 0.8], ["Обычный", 1.0, 1.0, 1.0], ["Полный", 0.8, 1.5, 1.45]]
# улучшения: ключ, название, цена, пояснение
const UPS := [["teu", "Расширенные крепления", 950000, "+200 контейнеров на борт, фрахт до 28% больше"], ["eco", "Экономичный двигатель", 1400000, "Топлива уходит на 18% меньше"], ["ref", "Розетки для холодильников", 620000, "Открывает фрукты: ставка на 30% выше"], ["nav", "Спутниковая навигация", 480000, "Шторма и поломки случаются вдвое реже"], ["hul", "Новая покраска корпуса", 360000, "Корпус изнашивается вдвое медленнее"]]
# события в рейсе: заголовок, рассказ, варианты [текст, что будет], что выберет капитан без тебя
const EV := {
	"storm": ["Шторм впереди", "Волны до семи метров. Капитан ждёт решения", [["Обойти", "Дольше на 12%, топлива +10%"], ["Идти прямо", "Быстро, но можно повредить корпус и потерять груз"]], 0],
	"eng": ["Стучит двигатель", "Механик просит остановиться", [["Чинить самим", "Дольше на 14%, получится не всегда"], ["Вызвать мастера", "Дорого, зато без задержки"]], 0],
	"extra": ["Попутный груз", "В порту рядом просят забрать ещё партию", [["Забрать", "Дольше на 9%, фрахт больше"], ["Отказаться", "Идём по графику"]], 1],
	"sos": ["Сигнал SOS", "Рыбацкая лодка тонет в часе хода", [["Идти на помощь", "Дольше на 7%, репутация и настрой команды вырастут"], ["Передать координаты", "Без задержки, репутация немного упадёт"]], 0],
	"cust": ["Таможенный досмотр", "Хотят проверить все контейнеры", [["Ждать проверки", "Дольше на 10%"], ["Ускоренное оформление", "Платно, зато сразу"]], 0],
	"bunk": ["Дешёвое топливо", "Бункеровщик отдаёт остатки на 30% дешевле рынка", [["Взять 120 т", "Оплата из кассы компании"], ["Не надо", "Идём дальше"]], 1],
	"prem": ["Команда просит премию", "Ребята работают без выходных", [["Дать премию", "Настрой вырастет, рейсы пойдут ровнее"], ["Отказать", "Настрой упадёт"]], 1],
	"lash": ["Ослабли крепления", "Верхний ярус качается", [["Сбавить ход", "Дольше на 9%, груз цел"], ["Не сбавлять", "Часть контейнеров может упасть за борт"]], 0]}
var S; var clk := -1.0; var hold := false; var news := [] # news: сообщения, которые игра покажет игроку
func _init(s): S = s
func now() -> float: return clk if clk >= 0 else Time.get_unix_time_from_system()
func f() -> Dictionary: return S.d.get("flt", {})
func own() -> bool: return not f().is_empty()
func say(t): news.append(t); if news.size() > 6: news.pop_front()
func rn(a, b := 0) -> float: return float(hash(Vector3i(int(a), int(b), 7717)) & 0xFFFFFF) / 16777215.0
func rep() -> int: return int(f().rep)
func cap() -> int: return TEU0 + (200 if f().up.has("teu") else 0)
func fresh(nm) -> Dictionary: return {"name": nm, "t": now(), "born": now(), "kas": 0.0, "debt": 0.0, "fuel": 180.0, "hull": 100.0, "eng": 100.0, "crew": 1, "mor": 75.0, "rep": 0.0, "auto": 1, "ins": 1, "spd": 1, "up": {}, "st": "port", "ct": null, "t0": 0.0, "t1": 0.0, "ask": null, "evs": [], "used": [], "log": [], "chk": {}, "sum": {"n": 0, "in": 0.0, "fuel": 0.0, "crew": 0.0, "port": 0.0, "fix": 0.0, "mgr": 0.0, "net": 0.0}}
func buy(lease: bool, nm := "") -> bool:
	if own() or S.d.m < (FIRST if lease else PRICE): return false
	S.d.m -= FIRST if lease else PRICE; S.d.flt = fresh(nm if nm != "" else "ONYX STAR"); f().debt = float(LEASE) if lease else 0.0; S.save(); return true
# ---------- рынок
func fuel_at(t: float) -> int: var k = floorf(t / 10800.0); return roundi(640 + 120 * sin(t / 42000.0) + 55 * sin(t / 15500.0 + 1.3) + (rn(k, 3) - 0.5) * 70)
func fuel() -> int: return fuel_at(now())
func fuel_word() -> String: var p = fuel(); return "дёшево" if p < 560 else ("дорого" if p > 720 else "обычная цена")
func winter(t) -> bool: var m = Time.get_datetime_dict_from_unix_time(int(t)).month; return m == 12 or m <= 2
func can(c) -> String: # почему груз пока нельзя взять
	if rep() < maxi(CARGO[c.c][3], PORTS[c.p][2]): return "Нужна репутация %d" % maxi(CARGO[c.c][3], PORTS[c.p][2])
	if CARGO[c.c][4] == "ref" and not f().up.has("ref"): return "Нужны розетки для холодильников"
	if CARGO[c.c][4] == "pro" and int(f().crew) < 2: return "Нужен опытный экипаж"
	return ""
func offers(t := -1.0) -> Array: # доска контрактов обновляется каждые два часа
	var at = now() if t < 0 else t; var b = int(at / 7200.0); var L := []; var r0 = rep(); var i := 0
	while L.size() < 6 and i < 40:
		i += 1; var p = int(rn(b, i * 5) * 5.99) if r0 < 20 else int(rn(b, i * 5) * 7.99); var c = int(rn(b, i * 5 + 1) * 8.99)
		if CARGO[c][4] == "ny" and not winter(at): continue
		if L.any(func(q): return q.p == p and (q.c == c or L.size() < 4)) or PORTS[p][2] > r0 + 20 or CARGO[c][3] > r0 + 25: continue
		var n = roundi(cap() * lerpf(0.62, 1.0, rn(b, i * 5 + 2)) / 10.0) * 10; var id = b * 50 + i
		if f().used.any(func(u): return int(u) == id): continue
		L.append({"id": id, "p": p, "c": c, "n": n, "pay": roundi(n / 700.0 * (19000 + PORTS[p][1] * 88.0) * CARGO[c][1] * (1 + r0 / 400.0) * lerpf(0.92, 1.14, rn(b, i * 5 + 3)) / 100.0) * 100.0})
	return L
# ---------- расчёт рейса
func wearf() -> float: return CREW[int(f().crew)][3] * (1.15 if f().mor < 35 else 1.0)
func secs(c, sp) -> float: return (4 + PORTS[c.p][1] * 0.066) * 60.0 * SPD[sp][1] * CREW[int(f().crew)][4] * (1.0 + maxf(0, 60 - f().eng) / 150.0)
func tons(c, sp) -> float: return PORTS[c.p][1] * 0.052 * SPD[sp][2] * CARGO[c.c][2] * (0.82 if f().up.has("eco") else 1.0) * (1.0 + (100 - f().eng) / 260.0 + (100 - f().hull) / 420.0)
func wage(c) -> float: return roundf((4 + PORTS[c.p][1] * 0.066) * 250.0 * CREW[int(f().crew)][1] / 100.0) * 100.0
func insur(c) -> float: return roundf(c.pay * (0.05 if c.c == 6 else 0.03) / 100.0) * 100.0
func est(c, sp) -> Dictionary: # смета: всё, что спишется за рейс
	var q := {"t": secs(c, sp), "tons": tons(c, sp), "crew": wage(c), "pilot": 2000.0, "port": 2500.0 + roundf(c.pay * 0.0002) * 100.0, "ins": insur(c) if f().ins else 0.0}; q.fuel = roundf(q.tons * fuel() / 100.0) * 100.0
	q.wear = (PORTS[c.p][1] / 1000.0) * (1.0 * (0.5 if f().up.has("hul") else 1.0) * 2500 + 1.5 * SPD[sp][3] * 3000) * wearf(); q.net = c.pay - q.fuel - q.crew - q.pilot - q.port - q.ins - q.wear; return q
func short_(c, sp) -> float: return maxf(0, ceilf(tons(c, sp) * 1.12 - f().fuel)) # сколько топлива докупить, с запасом на обход шторма
func adv(c) -> float: return roundf(c.pay * 0.003) * 100.0 # аванс 30%
func why(c, sp) -> String: # почему рейс нельзя начать
	var q = f(); var w = can(c)
	if q.st != "port": return "Судно занято"
	if w != "": return w
	if q.hull < 20: return "Корпус изношен, нужен док"
	if q.eng < 20: return "Двигатель изношен, нужен ремонт"
	if tons(c, sp) * 1.12 > TANK: return "Не хватит бака: выбери экономный ход"
	var need = short_(c, sp) * fuel() + insur(c) * q.ins
	if q.kas + adv(c) < need: return "В кассе не хватает %s" % S.money(need - q.kas - adv(c))
	return ""
func refuel(t, pay := true) -> bool: # купить топливо из кассы компании
	var q = f(); t = minf(t, TANK - q.fuel); var c = roundf(t * fuel())
	if t <= 0 or pay and q.kas < c: return false
	q.kas -= c; q.sum.fuel += c; q.fuel += t; return true
func depart(c, sp, me := false) -> bool:
	if why(c, sp) != "": return false
	var q = f(); var a = adv(c); q.kas += a; var t = short_(c, sp); var fc := 0.0
	if t > 0: fc = roundf(t * fuel()); refuel(t, false)
	var i = insur(c) if q.ins else 0.0; q.kas -= i; q.used.append(c.id); q.used = q.used.slice(-30)
	q.ct = c.duplicate(); q.ct.merge({"sp": sp, "got": a, "ins": i, "x": 0.0, "fx": 0.0, "me": me, "lost": 0.0, "late": 0.0, "px": fuel(), "notes": []}, true); q.ct.T = secs(c, sp); q.ct.dl = q.ct.T * 1.16; q.ct.tons = tons(c, sp); q.ct.crew = wage(c)
	q.ct.port = 2500.0 + roundf(c.pay * 0.0002) * 100.0 + (0.0 if me else 2000.0); q.st = "sea"; q.t0 = now(); q.t1 = now() + q.ct.T; q.ask = null; q.evs = []
	# события: чаще в долгих рейсах, реже с опытной командой и навигацией
	var k = clampf(PORTS[c.p][1] / 1400.0, 0.35, 2.4) * CREW[int(q.crew)][2] * (1.2 if q.mor < 35 else 1.0); var n = int(k) + (1 if rn(c.id, 91) < k - int(k) else 0)
	for j in n:
		var W = [["storm", 1.3 * (0.5 if q.up.has("nav") else 1.0)], ["eng", (0.5 + (100 - q.eng) / 40.0) * (0.5 if q.up.has("nav") else 1.0) * (0.3 if q.chk.get("eng", 0) else 1.0)], ["extra", 1.1], ["sos", 0.6], ["cust", 0.8], ["bunk", 0.7], ["prem", 0.5 if q.mor < 85 else 0.0], ["lash", 0.15 if q.chk.get("lash", 0) else 1.0]].filter(func(w): return not q.evs.any(func(e): return e.k == w[0])); var s := 0.0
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
func hurt(k, v): # повреждение: страховка возвращает 80% цены ремонта
	var q = f(); q[k] = maxf(3, q[k] - v)
	if q.ct.ins > 0: q.ct.x -= v * (2500 if k == "hull" else 3000) * 0.8
func decide(i: int, own_ := true):
	var q = f(); var e = q.ask
	if e == null: return
	q.ask = null; var c = q.ct; var r = e.r; var t = ""; var pro = int(q.crew) == 2
	match [e.k, i]:
		["storm", 0]: delay(0.12); burn(0.10); t = "Обошли шторм"
		["storm", 1]:
			if r < (0.72 if pro else 0.55): t = "Прошли шторм без потерь"; q.rep = minf(100, q.rep + 1)
			else: var d = 5 + r * 8; hurt("hull", d); c.lost += 0.04 + r * 0.06; t = "Шторм помял корпус (−%d%%) и смыл часть груза" % roundi(d)
		["eng", 0]:
			if r < (0.85 if pro else 0.62): delay(0.14); t = "Механики сами починили двигатель"
			else: delay(0.26); hurt("eng", 6); t = "Чинили долго, двигатель сдал на 6%"
		["eng", 1]: c.x += roundf(c.pay * 0.0006) * 100.0; c.fx += roundf(c.pay * 0.0006) * 100.0; q.eng = minf(100, q.eng + 4); t = "Мастер быстро починил двигатель"
		["extra", 0]: delay(0.09); var v = roundf(c.pay * (0.0010 + r * 0.0007)) * 100.0; c.x -= v; t = "Взяли попутный груз: +" + S.money(v)
		["extra", 1]: t = "От попутного груза отказались"
		["sos", 0]: delay(0.07); q.rep = minf(100, q.rep + 5); q.mor = minf(100, q.mor + 10); t = "Спасли рыбаков, репутация +5"
		["sos", 1]: q.rep = maxf(0, q.rep - 2); t = "Передали координаты спасателям"
		["cust", 0]: delay(0.10); t = "Прошли таможенный досмотр"
		["cust", 1]: c.x += roundf(c.pay * 0.0004) * 100.0; t = "Оплатили ускоренное оформление"
		["bunk", 0]:
			var v = minf(120, TANK - q.fuel); var m = roundf(v * fuel_at(q.t) * 0.7)
			if q.kas >= m and v > 5: q.kas -= m; q.fuel += v; q.sum.fuel += m; t = "Взяли %d т дешёвого топлива" % roundi(v)
			else: t = "На топливо не хватило кассы или места в баке"
		["bunk", 1]: t = "Дешёвое топливо не взяли"
		["prem", 0]: c.x += roundf(c.pay * 0.0003) * 100.0; q.mor = minf(100, q.mor + 22); t = "Команда получила премию"
		["prem", 1]: q.mor = maxf(0, q.mor - 12); t = "В премии отказали, настрой упал"
		["lash", 0]: delay(0.09); t = "Сбавили ход и закрепили груз"
		["lash", 1]:
			if r < 0.5: t = "Груз устоял"
			else: c.lost += 0.03 + r * 0.05; t = "За борт ушла часть контейнеров"
	c.notes.append(t); if own_: S.save()
# ---------- приход
func arrive():
	var q = f(); var c = q.ct; q.fuel = maxf(0, q.fuel - c.tons); var nm = PORTS[c.p][1] / 1000.0; var w = wearf()
	q.hull = maxf(3, q.hull - nm * (0.5 if q.up.has("hul") else 1.0) * w); q.eng = maxf(3, q.eng - nm * 1.5 * SPD[c.sp][3] * w)
	var late = maxf(0, c.late - 0.16); var pen = c.pay * minf(0.35, late * 1.3) * (2.0 if c.c == 5 or c.c == 4 else 1.0); var loss = c.pay * minf(0.5, c.lost) * (0.25 if c.ins > 0 else 1.0)
	pen = roundf(pen / 100) * 100; loss = roundf(loss / 100) * 100; var left = c.pay - c.got - pen - loss - c.x; var fu = roundf(c.tons * c.px / 100) * 100; var wr = nm * ((0.5 if q.up.has("hul") else 1.0) * 2500 + 1.5 * SPD[c.sp][3] * 3000) * w
	var net = c.pay - pen - loss - c.x - c.crew - c.port - c.ins - fu; var mg := 0.0; q.kas += left - c.crew - c.port
	if q.auto and net > 0: mg = roundf(net * 0.0012) * 100; q.kas -= mg; net -= mg
	var bank := 0.0
	if q.debt > 0 and net - wr > 0: bank = minf(q.debt, roundf((net - wr) * LSH / 100) * 100); bank = minf(bank, maxf(0, q.kas)); q.debt -= bank; q.kas -= bank; if q.debt <= 0: say("Лизинг выплачен! Судно «%s» полностью твоё" % q.name)
	q.rep = clampf(q.rep + (0.7 + nm * 0.28 if late <= 0 and loss <= 0 else (-2.5 if pen > 0 else -0.5)), 0, 100); q.mor = clampf(q.mor + (1.5 if int(q.crew) else -1.0) - (3.0 if c.sp == 2 else 0.0), 0, 100)
	q.sum.n += 1; q.sum["in"] += c.pay - pen - loss; q.sum.crew += c.crew; q.sum.port += c.port + c.ins; q.sum.mgr += mg; q.sum.net += net
	q.log.push_front({"t": q.t1, "p": c.p, "c": c.c, "n": c.n, "in": c.pay, "fuel": fu, "crew": c.crew, "port": c.port, "ins": c.ins, "pen": pen, "loss": loss, "x": c.x, "mgr": mg, "bank": bank, "net": net - bank, "me": c.me, "ev": c.notes}); q.log = q.log.slice(0, 25)
	q.st = "port"; q.ct = null; q.evs = []; q.ask = null; q.t = q.t1; q.new = int(q.get("new", 0)) + 1
	if q.kas < 0 and not q.auto: say("Касса «%s» в минусе. Пополни её в приложении «Флот»" % q.name)
# ---------- ремонт
func fixc(k) -> float: return roundf((100 - f()[k]) * (2500 if k == "hull" else 3000) / 100.0) * 100.0
func fixt(k) -> float: return (100 - f()[k]) * (30.0 if k == "hull" else 22.0) # секунд
func repair(k, pay := true) -> bool:
	var q = f(); var c = fixc(k)
	if q.st != "port" or c <= 0 or pay and q.kas < c: return false
	var t = fixt(k); q.kas -= c; q.sum.fix += c; q.st = "dock"; q.dk = k; q.t0 = now(); q.t1 = now() + t; return true
# ---------- время идёт
func best(t) -> Variant: # управляющий выбирает самый выгодный рейс в час
	var b = null; var bv := 0.0; var sp = int(f().spd)
	for c in offers(t):
		if why(c, sp) != "": continue
		var q = est(c, sp); var v = q.net / (q.t + 240.0)
		if v > bv: bv = v; b = c
	return b
func boss(): # решения управляющего в порту
	var q = f()
	for k in ["eng", "hull"]:
		if q[k] < 62 and q.kas >= fixc(k): repair(k); return
	if fuel() < 560 and q.fuel < 400 and q.kas > 150000: refuel(minf(TANK - q.fuel, (q.kas - 100000) / fuel()))
	var c = best(now())
	if c != null: depart(c, int(q.spd))
func tick() -> bool: # догнать настоящее время; true, если что-то изменилось
	if not own(): return false
	var q = f(); var end = now(); var real = clk; var ch := false; var g := 0
	if end < q.t - 86400: # часы на телефоне перевели назад
		var d = q.t - end; q.t -= d; q.t0 -= d; q.t1 -= d
	if q.t < end - 5184000: q.t = end - 5184000
	while g < 4000:
		g += 1
		if q.st == "port":
			if not q.auto or hold and end - q.t < 900: q.t = end; break # пока хозяин на борту, судно ждёт
			var at = q.t + 150 # стоянка: выгрузка и погрузка
			if at > end: break
			clk = at; q.t = at; boss(); clk = real
			if q.st == "port": q.t = at + 1200; if q.t > end: q.t = end; break
			ch = true
		elif q.st == "dock":
			if q.t1 > end: break
			q[q.dk] = 100.0; q.st = "port"; q.t = q.t1; ch = true; say(("Двигатель" if q.dk == "eng" else "Корпус") + " «%s» как новый" % q.name)
		else:
			if q.ask != null:
				if q.ask.till > end and q.ask.till < q.t1: break
				q.t = q.ask.till; decide(EV[q.ask.k][3], false); ch = true; continue
			var e = null
			for x in q.evs: if not x.get("ok", 0): e = x; break
			if e != null:
				var at = q.t0 + q.ct.T * e.u
				if at > end: break
				e.ok = 1; q.t = at; q.ask = {"k": e.k, "r": e.r, "till": at + clampf(q.ct.T * 0.1, 60, 900)}; ch = true
				if end - at < 900: say("«%s»: %s. Реши в приложении «Флот»" % [q.name, EV[e.k][0].to_lower()])
				continue
			if q.t1 > end: break
			arrive(); ch = true
			if end - q.t < 900: say("«%s» вернулся. Прибыль рейса %s" % [q.name, S.money(q.log[0].net)])
	if ch: S.save()
	return ch
# ---------- касса
func take(v := -1.0) -> float: var q = f(); var c = maxf(0, q.kas) if v < 0 else minf(v, maxf(0, q.kas)); c = floorf(c); q.kas -= c; S.d.m += c; S.save(); return c
func put(v) -> bool:
	if S.d.m < v: return false
	S.d.m -= v; f().kas += v; S.save(); return true
func paydebt() -> bool: # досрочно закрыть лизинг из своих денег
	if f().debt <= 0 or S.d.m < f().debt: return false
	S.d.m -= ceilf(f().debt); f().debt = 0.0; S.save(); return true
func upg(k) -> bool:
	for u in UPS:
		if u[0] == k and not f().up.has(k) and S.d.m >= u[2]: S.d.m -= u[2]; f().up[k] = 1; S.save(); return true
	return false
func sell() -> int: # цена продажи
	var q = f(); var v = PRICE * 0.6 * (0.5 + (q.hull + q.eng) / 400.0) - q.debt
	for u in UPS: if q.up.has(u[0]): v += u[2] * 0.4
	return int(maxf(0, v) + q.kas)
static func dur(s) -> String: s = int(maxf(0, s)); return "%d ч %02d мин" % [s / 3600, s / 60 % 60] if s >= 3600 else ("%d мин" % ceili(s / 60.0) if s >= 60 else "%d с" % s)
func frac() -> float: var q = f(); return clampf((now() - q.t0) / maxf(1, q.t1 - q.t0), 0, 1)
