extends Node3D
# поломки и инструменты: двигатель, колёса, набор ключей, домкрат, герметик
const SHOP := [["kit", "Набор инструментов", 900, "Открой капот и почини двигатель"], ["jack", "Домкрат и запаска", 650, "Поможет поменять пробитое колесо"], ["seal", "Герметик для шин", 180, "Одноразовый, заклеит прокол"]]
const WN := ["переднее левое", "переднее правое", "заднее левое", "заднее правое"]; const WP := [Vector2(1.35, 1.55), Vector2(-1.35, 1.55), Vector2(1.35, -1.55), Vector2(-1.35, -1.55)]
var g; var S; var sm: CPUParticles3D; var job = null; var tl := {}
func setup(m):
	g = m; S = g.S; if not S.d.has("tl"): S.d.tl = {}
	for i in g.cars.size(): g.cars[i].hp = float(S.d.get("chp", {}).get(str(i), 100)); g.cars[i].flat = int(S.d.get("cfl", {}).get(str(i), -1))
	sm = CPUParticles3D.new(); sm.mesh = g.buk.spray.draw_pass_1; sm.amount = 30; sm.lifetime = 2.2; sm.direction = Vector3.UP; sm.spread = 14; sm.gravity = Vector3(0.2, 0.6, 0); sm.initial_velocity_min = 0.6; sm.initial_velocity_max = 1.2; sm.scale_amount_min = 1.4; sm.scale_amount_max = 3.0; sm.color = Color(0.25, 0.25, 0.27, 0.5); sm.emitting = false; add_child(sm)
func save():
	var a = {}; var b = {}
	for i in g.cars.size(): a[str(i)] = roundf(g.cars[i].hp); b[str(i)] = g.cars[i].flat
	S.d.chp = a; S.d.cfl = b; S.save()
var hit_ := -9.0
func crash(c, v): # v — скорость удара, м/с
	if v < 9 or not g.opt("dmg", true) or g.T - hit_ < 1.2: return # до 32 км/ч без последствий, один удар считается один раз
	hit_ = g.T; var o = c.hp; c.hp = maxf(5, c.hp - (v - 8) * 0.55)
	if v > 21 and c.flat < 0 and randf() < 0.15: c.flat = randi() % 4; g.play("pop", -2, 0.6); g.hint("Пробито колесо: " + WN[c.flat])
	elif o >= 40 and c.hp < 40: g.hint("Двигатель повреждён. Открой капот и почини")
	save()
const STG := [[0, 1.0, 1.0], [25000, 1.14, 1.05], [70000, 1.30, 1.10], [180000, 1.52, 1.18]] # стейджи: цена, разгон, максималка
func stg(c) -> int: return int(S.d.get("stg", {}).get(str(g.cars.find(c)), 0))
func stage_up(i):
	var n = int(S.d.get("stg", {}).get(str(i), 0)) + 1
	if n > 3 or not g.life.pay(STG[n][0]): return
	if not S.d.has("stg"): S.d.stg = {}
	S.d.stg[str(i)] = n; S.save(); g.play("done", -6); g.hint("%s: Stage %d. Разгон +%d%%, максималка +%d%%" % [g.cars[i].K.n, n, roundi(STG[n][1] * 100 - 100), roundi(STG[n][2] * 100 - 100)])
func acc(c) -> float: return STG[stg(c)][1] * (1.0 if c.hp > 60 else 0.5 + 0.5 * c.hp / 60) * (0.55 if c.flat >= 0 else 1.0)
func top(c) -> float: return 0.38 if c.flat >= 0 else STG[stg(c)][2]
func pull(c) -> float: return 0.0 if c.flat < 0 else 0.035 if c.flat % 2 == 0 else -0.035
func start(t, dur, f, n = null, p := Vector3.ZERO):
	job = {"t": 0.0, "d": dur, "f": f, "n": t}; g.hd.work(dur, n, p)
	if g.gun.eq != "": g.gun.equip("")
	if p.y < 0.6: g.gun.crouch = true
	g.hint(t); g.play("meth0", -10)
func step(dt):
	var c = null
	for q in g.cars: if q.hp < 30 and q.o.position.distance_to(g.focus()) < 60: c = q
	sm.emitting = c != null
	if c != null: sm.global_position = c.o.global_transform * Vector3(0, 0.95, 1.9)
	if job != null:
		var k = int(job.t / 0.8); job.t += dt
		if int(job.t / 0.8) != k: g.play("meth0", -14, randf_range(1.2, 1.6))
		if g.mode != "foot" or g.sp > 1.0: job = null; g.hero.one = null; g.hd.L.clear(); g.hint("Ремонт прерван")
		elif job.t > job.d: var f = job.f; job = null; g.hero.one = null; g.gun.crouch = false; f.call(); save(); g.play("done", -8)
func shop() -> Array:
	var a = []
	for q in SHOP:
		if q[0] != "seal" and S.d.tl.get(q[0], 0): continue
		a.append(["%s, %s" % [q[1], S.money(q[2])], func(): if g.buk.pay(q[2], q[3]): S.d.tl[q[0]] = int(S.d.tl.get(q[0], 0)) + 1; S.save(), 0])
	return a
func acts() -> Array:
	var a = []; if g.mode != "foot" or g.w.room != null or job != null: return a
	for c in g.cars:
		if c.o.position.distance_to(g.hero.position) > 4.2: continue
		var l = (g.hero.position - c.o.position).rotated(Vector3.UP, -c.o.rotation.y); var p = Vector2(l.x, l.z)
		if c.hp < 97 and p.distance_to(Vector2(0, 2.7)) < 1.4:
			if c.op.get("Hood", Vector2.ZERO).x > 0.8:
				if S.d.tl.get("kit", 0): a.append(["Починить двигатель (%d%%)" % roundi(c.hp), func(): start("Чиню двигатель…", 4.5, func(): c.hp = 100.0; g.hint("Двигатель как новый"), c.o, Vector3(0, 0.92, 1.75)), 1])
				else: a.append(["Нужен набор инструментов", func(): g.hint("Набор продаётся в «ТАВРИИ В», на стенде у лопат, и в «Сильпо» в Буковеле"), 0])
		if c.flat >= 0:
			if p.distance_to(WP[c.flat]) < 1.3:
				if S.d.tl.get("jack", 0): a.append(["Поменять колесо", func(): start("Меняю колесо…", 6.0, func(): c.flat = -1; g.hint("Колесо стоит"), c.o, Vector3(WP[c.flat].x * 0.7, 0.40, WP[c.flat].y)), 1])
				if S.d.tl.get("seal", 0): a.append(["Заклеить герметиком ×%d" % S.d.tl.seal, func(): start("Заклеиваю прокол…", 3.0, func(): c.flat = -1; S.d.tl.seal -= 1; g.hint("Прокол заклеен"), c.o, Vector3(WP[c.flat].x * 0.7, 0.40, WP[c.flat].y)), 1])
			a.append(["Шиномонтаж приедет сюда, 600 ₴", func(): if g.buk.pay(600, "Мастер поменял колесо"): c.flat = -1; save(), 0])
		break
	return a
