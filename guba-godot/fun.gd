extends Node3D
# «Полонина», каток, салют, зеркало заднего вида и задания
const O := Vector3(2742, 0, 39.5); const PI2 := PI
const CHN := [[205.0, 437.0], [216.0, 429.0]]; const SWG := Vector2(210, 411.5); const FLD := Vector2(171, 419); const TRM := Vector2(193, 409.5); const PFR := Vector2(190, 429); const SR := 6.95; const SWH := 8.35
var g; var w; var S; var PY := 73.488; var on := ""; var ci := 0; var sa := 0.0; var sw := 0.0; var seat; var fl; var sheep = []; var wat = []; var steam; var tr = 0.0; var jp = null; var jt = 0.0; var rc = null; var hk := 0.0; var rng := RandomNumberGenerator.new()
func part(n) -> MeshInstance3D: var o = MeshInstance3D.new(); o.mesh = load("res://scn/p_%s.res" % n); return o
func setup(m):
	g = m; w = g.w; S = g.S; PY = float(w.B.data.pol[2])
	seat = part("SwSeat"); seat.position = O + Vector3(SWG.x, PY + SWH - 0.12, SWG.y); add_child(seat); fl = part("Flame"); fl.position = O + Vector3(PFR.x, PY + 0.02, PFR.y); add_child(fl)
	var mt = StandardMaterial3D.new(); mt.albedo_color = Color(0.20, 0.40, 0.40, 0.88); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.roughness = 0.08; mt.metallic = 0.25; mt.normal_enabled = true; mt.normal_texture = load("res://tex/n_snow_n.webp"); mt.normal_scale = 0.5; wm = mt
	for c in CHN:
		var o = MeshInstance3D.new(); var q = CylinderMesh.new(); q.top_radius = 1.2; q.bottom_radius = 1.2; q.height = 0.01; q.radial_segments = 40; o.mesh = q; o.material_override = mt; o.position = O + Vector3(c[0], PY + 1.30, c[1]); add_child(o); wat.append(o)
		var s = CPUParticles3D.new(); s.mesh = g.buk.spray.draw_pass_1; s.amount = 26; s.lifetime = 3.2; s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; s.emission_sphere_radius = 0.9; s.direction = Vector3.UP; s.spread = 12; s.gravity = Vector3(0.05, 0.12, 0); s.initial_velocity_min = 0.3; s.initial_velocity_max = 0.6; s.scale_amount_min = 1.2; s.scale_amount_max = 2.6; s.color = Color(1, 1, 1, 0.35); s.position = o.position; s.visibility_range_end = 120; add_child(s); wat.append(s)
	for i in 5: var o = part("Sheep%d" % (i % 2)); add_child(o); var x = FLD.x + [-2.6, 1.2, -0.6, 2.6, -3.6][i]; var z = FLD.y + [-1.0, 0.6, 1.8, 1.7, 1.6][i]; o.scale = Vector3.ONE * (0.72 if i == 4 else 1.0); sheep.append({"o": o, "x": x, "z": z, "a": i * 1.7, "t": i * 2.0, "tx": x, "tz": z, "go": false})
	for i in 2: var b = part("Blade"); b.visible = false; g.hero.add_child(b); bl.append(b)
	beacon = MeshInstance3D.new(); var cy = CylinderMesh.new(); cy.top_radius = 0.9; cy.bottom_radius = 0.9; cy.height = 60; cy.cap_top = false; cy.cap_bottom = false; beacon.mesh = cy; var bm = StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.albedo_color = Color(1.0, 0.78, 0.2, 0.30); bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.cull_mode = BaseMaterial3D.CULL_DISABLED; bm.disable_fog = true; beacon.material_override = bm; beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; beacon.visible = false; add_child(beacon)
	sv = SubViewport.new(); sv.size = Vector2i(420, 150); sv.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(sv); mc = Camera3D.new(); mc.fov = 34; mc.near = 0.05; mc.far = 260; sv.add_child(mc); missions()
var wm; var bl = []; var skt := false; var sl := Vector2.ZERO; var beacon; var sv: SubViewport; var mc: Camera3D; var mk := 0
func lp() -> Vector2: return Vector2(g.hero.position.x - O.x, g.hero.position.z - O.z)
func nr(v: Vector2, r) -> bool: return lp().distance_to(v) < r
func at_(k, r := 3.4) -> bool: var d = w.B.data.door[k]; return nr(Vector2(d[0], d[1] + 0.8), r)
# ---------- каток
func in_rink() -> bool: var p = lp(); return p.x > -15.5 and p.x < 23.5 and p.y > 51.4 and p.y < 72.6
func skates(v):
	skt = v
	sl = Vector2.ZERO
	for b in bl:
		b.visible = v
		g.sp = 0
		if v:
			g.hint("Коньки надеты. На льду веди джойстик вперёд, «Бег» разгоняет")
func skate(dt): # лёд: разгон и поворот с заносом
	var a = g.axis(); var l = minf(1.0, a.length()); var ice = in_rink(); var h = g.hero; var want = 0.0
	if l > 0.12:
		want = ((7.4 if g.run else 4.8) * l) if ice else 1.3
		g.face(atan2(a.x, a.y) + g.yaw, dt, 3.4 if ice else 12.0)
		if g.drag < 0:
			g.yaw -= a.x * clampf(g.sp / 4, 0, 1) * dt * 1.15
	var t = Vector2(sin(h.rotation.y), cos(h.rotation.y)) * want
	sl += (t - sl) * (1 - exp(-dt * (1.15 if ice else 9.0)))
	h.position.x += sl.x * dt
	h.position.z += sl.y * dt
	var q = h.position
	g.solve()
	var e = Vector2(h.position.x - q.x, h.position.z - q.z)
	if e.length() > 0.001:
		var n = e.normalized()
		var d = sl.dot(n)
		if d < 0:
			sl -= n * d * 1.4
	h.position.y += (w.floor_at(h.position.x, h.position.z) + 0.05 - h.position.y) * (1 - exp(-dt * 18)); g.sp = sl.length() * (0.36 if ice else 1.0); hk += sl.length() * dt
	if ice and sl.length() > 1.2 and hk > 1.9: hk = 0.0; g.play("st_snow%d" % (randi() % 5), -20, 1.7)
# ---------- «Полонина»
func swing_off():
	var v = sw * SR; var h = g.hero; on = ""; g.mode = "foot"; h.rotation = Vector3(0, 0.0 if v > 0 else PI, 0); g.air = true; g.leap = true; g.vy = maxf(0, absf(v) * sin(absf(sa))) * 1.05 + 2.0; g.sp = absf(v) * cos(sa) * 1.10; jp = lp(); jt = 0.2; h.position.z += 0.35 if v > 0 else -0.35; g.play("soft0", -6, 0.8)
func pol(dt):
	var p = lp()
	var near = p.distance_to(Vector2(190, 426)) < 170
	for q in [seat, fl]:
		q.visible = near
	for q in sheep: q.o.visible = near
	if not near: return
	fl.scale = Vector3(1 + 0.10 * sin(g.T * 9), 1 + 0.18 * sin(g.T * 7.3 + 1), 1 + 0.10 * sin(g.T * 8.1 + 2)); wm.uv1_offset = Vector3(g.T * 0.03, g.T * 0.021, 0); var push = 0.0
	if on == "swing" and g.inp.y < -0.25 or on == "swing" and Input.is_physical_key_pressed(KEY_W): push = 2.9 * (signf(sw) if sw != 0 else 1.0) * (1.0 if absf(sa) < 0.95 else 0.25)
	var w0 = sw; sw += (-9.81 / SR * sin(sa) + push / SR * 3.2) * dt; sw *= exp(-dt * (0.07 if on == "swing" else 0.45)); sa += sw * dt
	if absf(sa) > 1.42: sa = signf(sa) * 1.42; sw *= -0.1
	seat.rotation.x = -sa
	if on == "swing":
		if signf(w0) != signf(sw) and absf(sa) > 0.3: g.play("soft1", -16, 0.55)
		g.hero.position = O + Vector3(SWG.x, PY + SWH - 0.12 - cos(sa) * SR - 0.30, SWG.y + sin(sa) * SR); g.hero.rotation = Vector3(sa * 0.95, PI, 0); g.hero.position -= g.hero.basis.z * 0.11
	elif on == "chan": var c = CHN[ci]; g.hero.position = O + Vector3(c[0], PY + 0.50 + 0.02 * sin(g.T * 1.6), c[1])
	for q in sheep:
		q.t -= dt
		if q.t < 0: q.t = randf_range(3, 9); q.go = randf() < 0.55; q.tx = FLD.x + randf_range(-4, 4); q.tz = FLD.y + randf_range(-0.6, 3)
		var d = Vector2(q.tx - q.x, q.tz - q.z)
		if q.go and d.length() > 0.15: q.a += wrapf(atan2(d.x, d.y) - q.a, -PI, PI) * (1 - exp(-dt * 3)); q.x = clampf(q.x + sin(q.a) * 0.55 * dt, FLD.x - 4.3, FLD.x + 4.3); q.z = clampf(q.z + cos(q.a) * 0.55 * dt, FLD.y - 0.8, FLD.y + 3.3)
		else: q.go = false
		q.o.position = O + Vector3(q.x, PY + (0.03 * absf(sin(g.T * 7 + q.t)) if q.go else 0.0), q.z); q.o.rotation = Vector3(0, q.a, 0.03 * sin(g.T * 7) if q.go else 0.0)
func road_near(P, p: Vector2) -> Array:
	var b = 1e9; var j = 0
	for i in range(0, int(P.n), 6):
		var d = Vector2(P.X[i] - p.x, P.Z[i] - p.y).length_squared()
		if d < b:
			b = d
			j = i
	for i in range(maxi(0, j - 6), mini(int(P.n), j + 7)):
		var d = Vector2(P.X[i] - p.x, P.Z[i] - p.y).length_squared()
		if d < b:
			b = d
			j = i
	return [j * 2.0, sqrt(b)]
func race(dt):
	if jp != null:
		jt -= dt
		if jt < 0 and not g.air:
			var d = lp().distance_to(jp); jp = null
			if d > 1.5 and g.mode == "foot":
				var b = float(S.d.get("swb", 0))
				if d > b + 0.05: S.d.swb = snappedf(d, 0.1); S.save(); g.hint("Прыжок с тарзанки: %.1f м, твой рекорд" % d)
				else: g.hint("Прыжок с тарзанки: %.1f м, рекорд %.1f м" % [d, b])
	if rc == null: return
	if g.mode != "drive": rc = null; g.hint("Спуск прерван"); return
	var P = w.B.PT[3]; var c = g.cars[g.ci].o.position; var q = road_near(P, Vector2(c.x - O.x, c.z - O.z)); rc.t += dt
	if q[1] < 9:
		rc.off = 0.0
		if q[0] < 70 and rc.t > 5:
			var t = rc.t
			var b = float(S.d.get("rcb", 0))
			var m = 1500 if t < 75 else 900 if t < 95 else 500
			rc = null
			if b == 0 or t < b:
				S.d.rcb = snappedf(t, 0.1)
			g.buk.earn(m); g.play("done", -6); g.hint("Спуск за %.1f с, +%s%s" % [t, S.money(m), ". Это рекорд" if b == 0 or t < b else ". Рекорд %.1f с" % b]); return
		if int(rc.t) != rc.n: rc.n = int(rc.t); g.hint("Спуск: %d с, осталось %d м" % [rc.n, maxi(0, roundi(q[0] - 60))])
	else:
		rc.off += dt
		if rc.off > 5:
			rc = null
			g.hint("Ты уехал с дороги, спуск не засчитан")
# ---------- салют
var fw := 0; var ft := 0.0
func fire():
	var s = CPUParticles3D.new(); var m = SphereMesh.new(); m.radius = 0.28; m.height = 0.56; m.radial_segments = 6; m.rings = 3; var t = StandardMaterial3D.new(); t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.albedo_color = Color.from_hsv(randf(), 0.75, 1.0) * 2.0; t.disable_fog = true; m.material = t; s.mesh = m; s.amount = 90; s.lifetime = 2.0; s.one_shot = true; s.explosiveness = 1.0; s.spread = 180; s.initial_velocity_min = 13; s.initial_velocity_max = 21; s.damping_min = 9; s.damping_max = 11; s.gravity = Vector3(0, -5, 0); var c = Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0)); s.scale_amount_curve = c
	s.position = O + Vector3(randf_range(-70, 60), randf_range(62, 96), randf_range(-60, -10)); add_child(s); s.emitting = true; get_tree().create_timer(3.0).timeout.connect(s.queue_free); g.play("pop", -2, 0.5)
# ---------- кнопки
func acts() -> Array:
	var a = []
	if on == "swing": return [["Спрыгнуть", swing_off, 1], ["Слезть", func(): on = ""; g.mode = "foot"; sw *= 0.3; g.sp = 0; g.hero.position = O + Vector3(SWG.x, PY + 0.05, SWG.y + 1.6); g.hero.rotation = Vector3(0, PI, 0), 0]]
	if on == "kino": return [["Встать", func(): on = ""; g.mode = "foot"; g.hero.position = Vector3(-265.2, 0, 142.5 - st.y); g.hero.position.y = w.floor_at(g.hero.position.x, g.hero.position.z); g.sp = 0; g.first = true, 1]]
	if on == "chan": return [["Вылезти из чана", func(): g.fade(func(): on = ""; g.mode = "foot"; g.sp = 0; g.hero.position = O + Vector3(CHN[ci][0], PY + 0.05, CHN[ci][1] - 4.0); g.hero.rotation = Vector3(0, PI, 0); g.yaw = 0; g.first = true; g.play("splash", -8)), 1]]
	if g.mode == "drive" and rc == null and absf(g.cars[g.ci].vf) < 8 and g.focus().x > 2742:
		var P = w.B.PT[3]; var c = g.focus(); var q = road_near(P, Vector2(c.x - O.x, c.z - O.z)); if q[1] < 12 and q[0] > P.n * 2 - 190: a.append(["Спуск на время", func(): rc = {"t": 0.0, "n": -1, "off": 0.0}; g.play("coin", -6); g.hint("Вниз, до главной улицы. Время пошло"), 1])
	if g.mode != "foot": return a
	if g.izm.room == 4: return kino()
	if w.room != null: if g.buk.room == 2 and not S.d.get("loaf", 0) and nr(Vector2(w.B.MD.loaf[0], w.B.MD.loaf[1]), 2.0): a.append(["Рассмотреть золотой батон", func(): S.d.loaf = 1; S.save(); g.play("done", -8); g.hint("Тот самый золотой батон. Тяжёлый"), 1])
	if w.room != null or g.hero.position.x < 700: return a
	if at_("Skate", 4): a.append(["Сдать коньки", func(): S.d.sk = 0; skates(false); S.save(); g.hint("Коньки сданы"), 0] if S.d.get("sk", 0) else ["Взять коньки, 120 ₴", func(): if g.buk.pay(120, "Коньки твои. Надень их у льда"): S.d.sk = 1; S.save(), 1])
	var p = lp(); if S.d.get("sk", 0) and p.x > -20 and p.x < 28 and p.y > 46 and p.y < 80: a.append(["Снять коньки" if skt else "Надеть коньки", func(): skates(not skt), 1])
	if at_("Kiosk", 3.4) and fw == 0: a.append(["Салют, 300 ₴", func(): if g.buk.pay(300, "Смотри в небо над склоном"): fw = 12; ft = 1.5, 0])
	if absf(p.x - 190) > 60 or absf(p.y - 426) > 50: return a
	for i in 2: if nr(Vector2(CHN[i][0], CHN[i][1] - 2.6), 2.2): a.append(["Залезть в чан", func(): g.fade(func(): on = "chan"; ci = i; g.mode = "busy"; g.buk.busy = null; g.hero.one = null; g.hero.rotation = Vector3(0, PI, 0); g.yaw = PI * 0.9; g.pit = 0.42; g.dist = maxf(g.dist, 4.2); g.first = true; g.play("splash", -6); g.hint("Горячая вода с травами. Силы возвращаются")), 1])
	if nr(SWG, 2.6) and absf(sa) < 0.5: a.append(["Сесть на тарзанку", func(): on = "swing"; g.mode = "busy"; g.buk.busy = null; sw += 0.35; g.hero.one = null; g.yaw = PI * 0.62; g.pit = 0.10; g.dist = maxf(g.dist, 6.0); g.first = true; g.hint("Держи джойстик вперёд, чтобы раскачаться"), 1])
	if nr(TRM + Vector2(0, 1.6), 2.2) and g.T > tr: a.append(["Затрубить в трембиту", func(): tr = g.T + 9; g.play("tremb", 2); get_tree().create_timer(5.2).timeout.connect(func(): g.play("sheep0", -8)), 1])
	if nr(FLD + Vector2(0, 2.4), 4.4): a.append(["Покормить овец", func():
		for q in sheep: q.go = true; q.t = 9.0; q.tx = FLD.x - 2.2 + randf_range(-1.4, 1.4); q.tz = FLD.y - 0.7
		g.play("sheep0", -4); g.hint("Овцы идут к кормушке"), 1])
	return a
const ROWS := [-15.2, -16.35, -17.5, -18.65, -19.8, -20.95, -22.1, -23.25]
var st = null; var s0 := 0.0
func chair() -> Variant: # ближайшее свободное кресло
	var a = -265.5 - g.hero.position.x; var b = 142.5 - g.hero.position.z; var q = null; var m = 1.3
	for z in ROWS:
		for k in 16:
			var x = -8.3 + k * 0.98 + (1.1 if k > 7 else 0.0); var d = Vector2(a - x, b - z).length()
			if d < m: m = d; q = Vector2(x, z)
	return q
func kino() -> Array:
	var p = g.hero.position; var a = -265.5 - p.x; var b = 142.5 - p.z; var L = []
	if b > -11.4:
		if not S.d.get("kt", 0): L.append(["Купить билет, 120 ₴", func(): if g.buk.pay(120, "Билет твой. Зал прямо, места любые"): S.d.kt = 1; S.save(), 1])
		if Vector2(a - 9, b + 6.8).length() < 2.8: L.append(["Попкорн, 60 ₴", g.buk.eat.bind("Попкорн", 60), 0])
	elif S.d.get("kt", 0):
		var q = chair()
		if q != null: L.append(["Сесть и смотреть", func(): st = q; on = "kino"; g.mode = "busy"; g.buk.busy = null; s0 = g.scr.film; g.hero.one = null; g.sp = 0; g.yaw = PI; g.pit = 0.02; g.dist = 2.2; g.first = true; g.hint("Приятного просмотра"), 1])
	return L
# ---------- задания
var L = []; var cur = null; var goal = null; var otxt := ""; var jumps := 0; var tricks := 0
func bk(x, z, r) -> Array: return [x + O.x, z + O.z, r]
func trees() -> int:
	var n = 0
	for q in g.izm.deco: n += 1 if q.t == "tree" and Vector2(q.x + 105.3, q.z - 510).length() < 30 else 0
	return n
func missions():
	var e = g.ext; var V = e.V; var mz = w.B.mz
	var dr_ = func(_b): return g.mode == "drive"
	L = [
		{"id": "warm", "n": "Разминка", "r": 1000, "d": "Освой бег и прыжок", "s": [["Добеги до жёлтого столба", [-3, 19, 3], null], ["Подпрыгни три раза", null, func(b): return jumps - b.j >= 3], ["Спринт к гостинице «Измаил»", [85, 71, 4], null]]},
		{"id": "cour", "n": "Срочная доставка", "r": 3500, "time": 240, "d": "Порт, дворец культуры и назад за 4 минуты", "s": [["Сядь в машину", null, dr_], ["Отвези посылку на морвокзал", [85, 665, 12], null], ["Забери документы у дворца", [49, 581, 9], null], ["Вернись к «ТАВРИИ В»", [-9, 56, 9], null]]},
		{"id": "kino", "n": "Вечер в кино", "r": 2000, "d": "Кинотеатр на площади", "s": [["Приходи к кинотеатру и зайди", [-264.75, 140.65, 0], func(_b): return g.izm.room == 4], ["Купи билет", null, func(_b): return S.d.get("kt", 0) == 1], ["Сядь в зале и посмотри начало фильма", null, func(_b): return on == "kino" and g.scr.film - s0 > 20]]},
		{"id": "kupol", "n": "Гость особняка", "r": 3000, "d": "Дом с красным куполом", "s": [["Подъезжай к воротам особняка", [-314.7, 556, 9], null], ["Поднимись на крыльцо и войди", [-322, 508, 0], func(_b): return g.izm.room == 3], ["Поднимись в башню к большому окну", null, func(_b): return g.izm.room == 3 and g.hero.position.y > 2.5]]},
		{"id": "tree", "n": "Ёлка для отеля", "r": 5000, "d": "Купить ёлку и поставить у «Премьера»", "s": [["Зайди в «ТАВРИЮ В»", [18, 4, 0], func(_b): return g.izm.room == 2], ["Купи ёлку и оплати", null, func(_b): return S.d.inv.get("tree", 0) > 0], ["Поставь ёлку у отеля", [-105.3, 510.2, 26], func(b): return trees() > b.t]]},
		{"id": "tour", "n": "Весь Измаил", "r": 4000, "d": "Объехать пять районов", "s": [["Железнодорожный вокзал", [-460, 89, 14], null], ["Парк Памяти", [-346, -14, 12], null], ["Рынок", [179, 484, 12], null], ["Грузовой порт", [-146, 652, 11], null], ["Набережная", [-28, 722, 9], null]]},
		{"id": "par", "n": "Паром в Стамбул", "r": 2500, "d": "Купить билет и переплыть море", "s": [["Зайди или заедь на паром", [262, 752, 12], null], ["Купи билет и отплыви", null, func(_b): return e.F.s == 2], ["Дождись, пока паром придёт в порт", null, func(_b): return e.F.s == 3 or e.F.s == 0]]},
		{"id": "road", "n": "Дорога в Буковель", "r": 6000, "d": "Доехать из Измаила в горы", "s": [["Сядь в машину", null, dr_], ["Доберись до Буковеля", bk(-60, 16.5, 16), dr_]]},
		{"id": "van", "n": "Дом на колёсах", "r": 8000, "d": "Отвезти прицеп через перевал", "s": [["Прицепи дом к машине", [-1.8, 39.2, 0], func(_b): return V.hi >= 0], ["Привези дом в Буковель", bk(-60, 16.5, 0), func(_b): return V.hi >= 0 and V.x > 2620 and V.x < 2800 and absf(V.z - 56) < 40], ["Остановись и зайди в дом", null, func(_b): return V["in"] > 0]]},
		{"id": "mezh", "n": "Экскурсия в Межигорье", "r": 5000, "d": "Говорят, там хранится золотой батон", "s": [["Приедь к воротам", bk(-1734, -154, 14), null], ["Войди в дом", bk(mz.x, mz.z + 4, 0), func(_b): return g.buk.room == 2], ["Найди золотой батон у входа", null, func(_b): return S.d.get("loaf", 0) == 1 and g.buk.room == 2]]},
		{"id": "run", "n": "Первый спуск", "r": 4000, "d": "Прокат, билет, подъёмник, трасса", "s": [["Возьми лыжи или сноуборд в прокате", bk(-91.5, 1, 0), func(_b): return S.d.ski or S.d.board], ["Купи билет в кассе", bk(-58, 2, 0), func(_b): return S.d.tk > 0 or S.d["pass"] or g.mode == "busy"], ["Поднимись на вершину", bk(-24, -782, 40), func(_b): return g.mode != "busy"], ["Съезжай до посёлка", bk(-10, -50, 0), func(b): return S.d.runs > b.r]]},
		{"id": "spin", "n": "Фристайл", "r": 3000, "d": "Вращение 360° в прыжке", "s": [["Разгонись, прыгни и сделай полный оборот", null, func(b): return tricks > b.k]]},
		{"id": "sled", "n": "Обед на вершине", "r": 3500, "d": "Доставка на снегоходе", "s": [["Арендуй снегоход", bk(-91.5, 1, 0), func(_b): return S.d.sled], ["Сядь на снегоход", null, func(_b): return g.mode == "sled"], ["Довези продукты до «Панорамы»", bk(14, -816, 18), func(_b): return g.mode == "sled"]]},
		{"id": "snow", "n": "Расчистить дорогу", "r": 1500, "d": "Убрать два сугроба лопатой или отвалом", "s": [["Убери два сугроба на дорогах", null, func(b): return e.cleared - b.c >= 2]]}]
	for m in L:
		for q in m.s:
			if q[1] is Array and q[1][0] < 441:
				var p = w.mv(q[1][0], q[1][1])
				q[1][0] = p.x
				q[1][1] = p.y
	L.insert(1, {"id": "auto", "n": "Первая машина", "r": 15000, "d": "Выбрать и купить машину в автосалоне", "s": [["Приезжай в автосалон на такси и зайди внутрь", [303.3, 233.3, 0], func(_b): return g.sal.inn], ["Купи любую машину. Не хватает денег? Возьми кредит в «Мегабанке»", null, func(_b): return not g.sal.own().is_empty()]]})
func base() -> Dictionary: return {"j": jumps, "t": trees(), "r": S.d.runs, "k": tricks, "c": g.ext.cleared}
func begin(m):
	if m.id in ["cour", "road", "van", "snow"] and g.sal.own().is_empty(): g.hint("Для этого задания нужна машина. Она продаётся в автосалоне"); return
	cur = {"m": m, "i": 0, "t": float(m.get("time", 0)), "b": base()}
	if m.id == "kino":
		S.d.kt = 0
	if m.id == "mezh": S.d.loaf = 0
	g.play("coin", -8); g.hint("Задание «%s» началось" % m.n)
func quest(dt):
	if cur == null: goal = null; otxt = g.rig.info(); beacon.visible = false; return
	if cur.m.has("time"):
		cur.t -= dt
		if cur.t <= 0:
			g.hint("Время вышло. Попробуй ещё раз")
			cur = null
			return
	var s = cur.m.s[cur.i]; var p = s[1]; var f = g.focus(); var d = Vector2(p[0] - f.x, p[1] - f.z).length() if p != null else 0.0
	if (p == null or p[2] <= 0 or d < p[2]) and (s[2] == null or s[2].call(cur.b)):
		cur.i += 1; cur.b = base(); g.play("coin", -6)
		if cur.i >= cur.m.s.size(): var m = cur.m; cur = null; S.d.done[m.id] = int(S.d.done.get(m.id, 0)) + 1; g.buk.earn(m.r); g.play("done", -4); g.hint("Задание «%s» выполнено: +%s" % [m.n, S.money(m.r)])
		return
	goal = Vector2(p[0], p[1]) if p != null else null; otxt = s[0] + (" · %d м" % roundi(d) if p != null else "") + (" · %d:%02d" % [int(cur.t) / 60, int(cur.t) % 60] if cur.m.has("time") else "")
	beacon.visible = goal != null and w.room == null
	if goal != null: beacon.position = Vector3(p[0], (w.floor_at(p[0], p[1]) if d < 400 else 0.0) + 29, p[1]); var k = clampf(d / 90, 1, 6); beacon.scale = Vector3(k, 1.0 + (k - 1) * 0.5, k)
# ---------- зеркало
var ms := 0; var rt := 0.0
func mirror():
	var c1 = g.cars[g.ci]; var v = g.mode == "drive" and g.view == 1
	if v and c1.sel == "R": rt = 0.3
	else: rt = maxf(0, rt - g.dt_)
	if v and c1.vf > 3.0: rt = 0.0
	v = v and rt > 0; ms = 2 if v else 0; var sz = Vector2i(640, 360)
	if v and sv.size != sz: sv.size = sz
	mk += 1
	if v: var c = g.cars[g.ci].o; mc.global_transform = c.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.25 if ms == 1 else 0.85, -2.75)); mc.rotate_object_local(Vector3.RIGHT, -0.02 if ms == 1 else -0.34); mc.fov = 30.0 if ms == 1 else 80.0; sv.render_target_update_mode = SubViewport.UPDATE_ONCE
func step(dt):
	if on == "kino": g.hero.position = Vector3(-265.5 - st.x, w.floor_at(-265.5 - st.x, 142.5 - st.y - 0.35) + 0.10, 142.5 - st.y - 0.02); g.hero.rotation = Vector3.ZERO
	pol(dt); race(dt); quest(dt); mirror()
	if fw > 0:
		ft -= dt
		if ft < 0:
			ft = randf_range(0.35, 0.9)
			fw -= 1
			fire()
	if skt and (g.mode != "foot" or w.room != null or lp().distance_to(Vector2(4, 62)) > 45): skates(false)
	if g.mode == "foot" and not skt and in_rink():
		var p = lp()
		var up = p.y - 51.3 < 72.7 - p.y
		g.hero.position.z = O.z + (51.3 if up else 72.7)
		if g.ui.tt <= 0:
			g.hint("На лёд пускают в коньках. Возьми их в будке у катка")
func pose():
	var h = g.hero; var sd = [["L", 1], ["R", -1]]
	if skt:
		for i in 2:
			var q = h.pos("foot" + sd[i][0])
			bl[i].position = Vector3(q.x, q.y - 0.135, q.z + 0.05)
	if on == "" or on == "kino": return
	h.low(0.42 if on == "swing" else 0.02)
	for k in sd:
		h.ik("thigh" + k[0], "shin" + k[0], "foot" + k[0], Vector3(k[1] * (0.10 if on == "swing" else 0.14), 0.12 - (0.10 * sin(sa * 1.2) if on == "swing" else 0.0), 0.46), Vector3(k[1] * (0.5 if on == "swing" else 0.0), 0.4, 1))
		if on == "swing":
			h.ik("upperArm" + k[0], "foreArm" + k[0], "hand" + k[0], Vector3(k[1] * 0.035, 1.42 if k[1] < 0 else 1.22, 0.20), Vector3(k[1], -0.8, -0.2))
