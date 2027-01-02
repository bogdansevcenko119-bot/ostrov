extends RefCounted
# «Мегабанк»: карта, вклад, кредит и госсчёт, куда уходят все налоги
# наличные (S.d.m) лежат в кармане, деньги на карте лежат на счёте. В интернете платят только картой, внести наличные можно в банкомате
const KIND := {"prof": "Налог на прибыль", "sal": "Налоги с зарплат", "vat": "НДС с покупок", "div": "Налог на дивиденды", "reg": "Регистрация компаний и машин", "port": "Портовые сборы", "fine": "Штрафы и пени", "pct": "Налог на проценты по вкладу"}
const SAVP := 0.004 # вклад: 0,4% в день
const LONP := 0.006 # кредит: 0,6% в день от остатка
const LDAY := 20 # на сколько дней кредит
var S; var clk := -1.0; var news := []
func _init(s): S = s
func now() -> float: return clk if clk >= 0 else Time.get_unix_time_from_system()
func b() -> Dictionary: return S.d.get("bk", {})
func has() -> bool: return not b().is_empty()
func open_(): # карта выпускается сразу и бесплатно
	if has(): return
	S.d.bk = {"no": "%04d" % (1000 + randi() % 9000), "card": 0.0, "sav": 0.0, "loan": 0.0, "pay": 0.0, "late": 0, "t": now(), "hist": []}; S.save()
func card() -> float: return float(b().get("card", 0.0))
func note(v, t): b().hist.push_front([now(), t, roundf(v)]); b().hist = b().hist.slice(0, 40)
func add(v, t): # пришло на карту
	if absf(v) < 1: return
	open_(); b().card += roundf(v); note(v, t)
func pay(v, t, vat := true) -> bool: # оплата картой
	if not has() or card() < v: return false
	b().card -= v; note(-v, t)
	if vat: gov(v / 6.0, "vat")
	S.save(); return true
func cash_pay(v, _t := "", vat := true) -> bool: # в обычном магазине: сначала наличные, потом карта
	if S.d.m >= v:
		S.d.m -= v
		if vat: gov(v / 6.0, "vat")
		S.save(); return true
	return pay(v, _t, vat)
func dep(v) -> bool: # внести наличные в банкомате
	v = floorf(minf(v, S.d.m))
	if v < 1: return false
	open_(); S.d.m -= v; b().card += v; note(v, "Внесение наличных"); S.save(); return true
func take(v) -> bool:
	v = floorf(minf(v, card()))
	if v < 1: return false
	b().card -= v; S.d.m += v; note(-v, "Снятие наличных"); S.save(); return true
func save_in(v) -> bool:
	v = floorf(minf(v, card()))
	if v < 1: return false
	b().card -= v; b().sav += v; note(-v, "На вклад"); S.save(); return true
func save_out(v) -> bool:
	v = floorf(minf(v, b().sav))
	if v < 1: return false
	b().sav -= v; b().card += v; note(v, "Со вклада"); S.save(); return true
func limit() -> float: # сколько банк даст: зависит от уровня игрока и компании
	var k = S.d.get("sk", {}); var q := 150000.0 + 60000.0 * float(S.d.get("lv", 0))
	if not k.is_empty(): q += 400000.0 + 500000.0 * float(k.get("lvl", 1))
	return maxf(0, q * (0.5 if int(b().get("late", 0)) > 2 else 1.0) - float(b().get("loan", 0.0)))
func borrow(v) -> bool:
	v = floorf(minf(v, limit()))
	if v < 1000: return false
	open_(); b().loan += v; b().pay = ceilf(b().loan / LDAY + b().loan * LONP); b().card += v; note(v, "Кредит"); S.save(); return true
func repay(v) -> bool:
	v = floorf(minf(v, minf(card(), ceilf(b().loan))))
	if v < 1: return false
	b().card -= v; b().loan = maxf(0, b().loan - v); note(-v, "Погашение кредита")
	if b().loan < 1: b().loan = 0.0; b().pay = 0.0; b().late = 0
	S.save(); return true
func day(): # раз в сутки: проценты по вкладу и платёж по кредиту
	var q = b()
	if q.sav > 0: var p = floorf(q.sav * SAVP); q.sav += p * 0.8; gov(p * 0.2, "pct")
	if q.loan > 0:
		q.loan += ceilf(q.loan * LONP); var p = minf(q.pay, q.loan)
		if q.card >= p: q.card -= p; q.loan -= p; note(-p, "Платёж по кредиту"); q.late = maxi(0, int(q.late) - 1)
		else: q.loan += ceilf(p * 0.05); q.late = int(q.late) + 1; news.append("На карте не хватило на платёж по кредиту: %s. Банк начислил пеню" % S.money(p))
		if q.loan < 1: q.loan = 0.0; q.pay = 0.0; news.append("Кредит в «Мегабанке» погашен")
func tick() -> bool:
	if not has(): return false
	var q = b(); var n := 0
	if now() < q.t - 86400: q.t = now()
	while now() - q.t >= 86400 and n < 60: q.t += 86400.0; n += 1; day()
	if n: S.save()
	return n > 0
# ---------- госсчёт
func g() -> Dictionary:
	if not S.d.has("gov"): S.d.gov = {"bal": 0.0, "k": {}, "t": now()}
	return S.d.gov
func gov(v, k): # налог ушёл государству и копится там
	if v <= 0: return
	var q = g(); v = roundf(v); q.bal += v; q.k[k] = float(q.k.get(k, 0.0)) + v
