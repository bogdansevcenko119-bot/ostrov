extends RefCounted
# транспортная компания: тягачи с водителями ездят по настоящим часам, даже когда игра закрыта
const REG := 200000
# название, цена, доход рейса, расход рейса, в сутки, шанс поломки, нужен уровень, пояснение
const TR := [["Тягач с пробегом", 1650000, 25500, 8200, 32000, 0.075, 1, "Дёшево для старта, но ломается чаще"], ["ONYX 480", 4200000, 44000, 11500, 42000, 0.030, 1, "Новый, экономичный, на гарантии"], ["ONYX 560 Mega", 7400000, 69000, 16000, 55000, 0.025, 3, "Высокий прицеп, берёт больше груза"]]
const LV := [0, 60, 220, 560, 1200, 2400, 4200]
const DEP := [["disp", "Диспетчерская", "Доход рейсов +4%", 260000], ["srv", "Свой сервис", "Поломки реже на 18%, ремонт дешевле", 340000], ["edu", "Школа водителей", "Аварии и штрафы реже на 20%", 220000]]
const TRIP := 10800.0; const DAY := 86400.0
var S; var B; var clk := -1.0; var news := []
func _init(s, b): S = s; B = b
func now() -> float: return clk if clk >= 0 else Time.get_unix_time_from_system()
func K() -> Dictionary: return S.d.get("tc", {})
func has() -> bool: return not K().is_empty()
func L() -> Array: return K().get("trk", [])
func rn(a, b := 0) -> float: return float(hash(Vector3i(int(a), int(b), 4421)) & 0xFFFFFF) / 16777215.0
func lvl() -> int:
	var n := 1
	while n < LV.size() and float(K().xp) >= LV[n]: n += 1
	return n
func slots() -> int: return lvl() + 2
func dep(k) -> int: return int(K().dep.get(k, 0))
func depc(k) -> float: return DEP.filter(func(q): return q[0] == k)[0][3] * (1.0 + dep(k) * 0.9)
func office() -> float: return 4000.0 + 3000.0 * lvl()
func daily() -> float:
	var v := office()
	for q in L(): v += TR[int(q.cls)][4]
	return v
func ix(t) -> float: # индекс грузоперевозок
	var k = floorf(t / 21600.0); var f = fmod(t, 21600.0) / 21600.0; var n = lerpf(rn(k, 1), rn(k + 1, 1), f * f * (3 - 2 * f)) - 0.5
	return clampf(0.99 + 0.16 * sin(t / DAY * TAU / 5.3 + 1.0) + 0.09 * sin(t / 41000.0) + 0.22 * n, 0.6, 1.45)
func fuel(t) -> float: return 1.0 + 0.13 * sin(t / DAY * TAU / 9.0) + 0.05 * sin(t / 52000.0)
func found(nm) -> bool:
	nm = nm.strip_edges()
	if nm == "" or has() or not B.cash_pay(REG, "Регистрация ТК", false): return false
	B.gov(REG, "reg"); S.d.tc = {"name": nm, "t": now(), "td": now(), "xp": 0.0, "kas": 0.0, "rep": 0.0, "los": 0.0, "tb": 0.0, "nid": 1, "trk": [], "dep": {}, "log": [], "days": [], "sum": {"n": 0, "in": 0.0, "out": 0.0, "tax": 0.0, "me": 0}}; S.save(); return true
func say(t): news.append(t); if news.size() > 4: news.pop_front()
func log_(t, v, q = null, at := -1.0): K().log.push_front([at if at > 0 else now(), t, roundf(v), q.nm if q != null else ""]); K().log = K().log.slice(0, 30)
func buyw(c) -> String:
	if lvl() < TR[c][6]: return "Нужен %d уровень ТК" % TR[c][6]
	if L().size() >= slots(): return "Все места в гараже заняты, нужен следующий уровень"
	if B.card() < TR[c][1] and K().kas < TR[c][1]: return "Не хватает денег на карте и в кассе"
	return ""
func buy(c) -> bool:
	if buyw(c) != "": return false
	if B.card() >= TR[c][1]:
		if not B.pay(TR[c][1], "Тягач: " + TR[c][0]): return false
	else: K().kas -= TR[c][1]; B.gov(TR[c][1] / 6.0, "vat")
	var n = int(K().nid); K().nid = n + 1; L().append({"id": n, "cls": c, "nm": "№ %d" % n, "hp": 82.0 if c == 0 else 100.0, "t1": now() + TRIP * (0.6 + 0.6 * rn(now(), n)), "n": 0, "net": 0.0, "out": 0}); S.save(); return true
func price(q) -> float: return roundf(TR[int(q.cls)][1] * 0.62 * (0.6 + 0.4 * q.hp / 100.0) / 1000.0) * 1000.0
func sell(q): var v = price(q); K().kas += v; log_("Продан тягач", v, q); L().erase(q); S.save()
func depup(k) -> bool:
	if dep(k) >= 3 or K().kas < depc(k): return false
	K().kas -= depc(k); K().dep[k] = dep(k) + 1; S.save(); return true
func put(v) -> bool:
	if not B.pay(v, "Взнос в ТК", false): return false
	K().kas += v; S.save(); return true
func take() -> float: # дивиденды на карту, налог 10%
	var v = floorf(maxf(0, K().kas)); if v < 1: return 0.0
	K().kas -= v; var n = roundf(v * 0.1); B.gov(n, "div"); B.add(v - n, "Дивиденды ТК"); S.save(); return v - n
func earn(v, t): K().kas += v; K().tb += v; K().sum["in"] += maxf(0, v); K().sum.me += 1; K().xp += 6; K().rep = minf(100, K().rep + 1); log_(t, v); S.save() # рейс, который привёз сам хозяин
func trip(q, t): # рейс закончен
	var c = TR[int(q.cls)]; var r = rn(t, q.id); var e = rn(t, q.id + 500); var x = rn(t, q.id + 900); q.out = 0
	var gr = c[2] * ix(t) * (0.78 + 0.44 * r) * (1 + 0.04 * dep("disp")) * (1.06 if not S.d.get("sk", {}).is_empty() else 1.0); var co = c[3] * fuel(t); var nx = TRIP * (0.75 + 0.5 * x); var w := ""
	var p = c[5] * (1 - 0.18 * dep("srv")) * (1 + (100 - q.hp) / 55.0); var a = 0.018 * (1 - 0.2 * dep("edu"))
	if e < p: var v = c[1] * lerpf(0.005, 0.014, x) * (1 - 0.1 * dep("srv")); co += v; nx += 21600; w = "Поломка в дороге"; q.hp = maxf(20, q.hp - 4)
	elif e < p + a: co += c[1] * lerpf(0.006, 0.013, x); q.hp = maxf(20, q.hp - lerpf(12, 28, r)); gr *= 0.4; nx += 28800; w = "Авария, груз помят"; K().rep = maxf(0, K().rep - 2)
	elif e < p + a * 2: var v = roundf(lerpf(8000, 21000, x) / 100) * 100; co += v; B.gov(v, "fine"); w = "Штраф: перегруз" if x > 0.5 else "Штраф: превышен режим труда"
	elif e < p + a * 2 + 0.03: gr *= 0.55; w = "Простой на границе"
	elif e > 0.972: gr *= 1.9; w = "Срочный заказ, двойная оплата"; K().rep = minf(100, K().rep + 1)
	q.hp = maxf(20, q.hp - 0.4)
	if q.hp < 62 and w == "": co += (100 - q.hp) * c[1] * 0.00012 * (1 - 0.1 * dep("srv")); q.hp = 100.0; nx += 10800; w = "Плановый ремонт"
	var n = roundf(gr - co); q.n += 1; q.net += n; K().kas += n; K().tb += n; K().xp += 1.0 + 0.5 * int(q.cls); K().sum.n += 1; K().sum["in"] += roundf(gr); K().sum.out += roundf(co); K().rep = minf(100, K().rep + 0.1)
	if w != "": log_(w, n, q, t); q.out = 1 if nx > TRIP * 1.6 else 0
	q.w = w; q.t1 = t + nx
func close_(t): # конец суток: постоянные расходы и налог
	var v = daily(); K().kas -= v; K().tb -= v; K().sum.out += v; var n = K().tb; K().days.append([t, roundf(n)]); K().days = K().days.slice(-14); K().tb = 0.0
	if n < 0: K().los += -n
	else:
		var u = minf(K().los, n); K().los -= u; var x = roundf((n - u) * 0.18)
		if x > 0: K().kas -= x; K().sum.tax += x; B.gov(x, "prof"); log_("Налог на прибыль 18%", -x, null, t)
func tick() -> bool:
	if not has(): return false
	var t = now(); var ch := false; var g0 := 0; var old = lvl()
	if t - float(K().td) > 30 * DAY:
		K().td = t - 30 * DAY
		for q in L(): q.t1 = maxf(q.t1, t - 30 * DAY)
	while g0 < 3000:
		g0 += 1; var b = null
		for q in L(): if b == null or q.t1 < b.t1: b = q
		var d = float(K().td) + DAY
		if d <= t and (b == null or d <= b.t1): K().td = d; close_(d); ch = true
		elif b != null and b.t1 <= t: trip(b, b.t1); ch = true
		else: break
	if ch:
		if lvl() > old: say("ТК выросла до %d уровня: ещё одно место для тягача" % lvl())
		S.save()
	return ch
