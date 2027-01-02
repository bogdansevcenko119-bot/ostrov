extends Node3D
# Буковель: подъёмники, лыжи, сноуборд, снегоход, тюбинг, троллей, касса, прокат, еда
const O := Vector3(2742, 0, 39.5)
var g; var w; var S; var B; var LF := []; var LN := {}; var crowd := []; var cm := []; var mz := {}
var gear := "ski"; var skis; var board; var poles := []; var tube; var sled; var rent; var minside; var flame
var vel := Vector3.ZERO; var air := 0; var vy := 0.0; var airT := 0.0; var lastDy := 0.0; var fall := 0.0; var edge := 0.0; var tuck := 0.0; var spin := 0.0; var pla := 0.0; var plp := 0.0; var brk := 0; var rest := {}; var offp := [-5.0, ""]; var oft := 0; var rn = null; var alb := 0.0; var alw := 0.0
var busy = null; var lift := 0; var SL := {"h": PI / 2, "v": 0.0, "vx": 0.0, "vz": 0.0, "vy": 0.0, "air": 0, "at": 0.0, "st": 0.0, "on": 0}
var spray: GPUParticles3D; var room := 0; var food = null; var tcab := 0.0
const FOOD := {"Vogon": [["Борщ", 160], ["Банош", 190], ["Чай", 60]], "Kolyba": [["Бограч", 210], ["Банош", 190], ["Чай с травами", 70]], "Pano": [["Сырники", 170], ["Какао", 90]], "Kiosk": [["Чай с травами", 50], ["Банош", 120]], "Mini": [["Вода", 30], ["Шоколад", 55]], "Kol": [["Бринза с банушем", 190], ["Чай из трав", 60], ["Узвар", 50]], "Grib": [["Грибной суп", 150], ["Вареники", 140]], "Grog": [["Безалкогольный глинтвейн", 80], ["Пряник", 45]], "Silpo": [["Вода", 28], ["Булочка", 32]]}
const RENT := [["ski", "Лыжи", 500, -5.3, 0.2, 2.6], ["board", "Сноуборд", 600, 5.3, -1.2, 2.6], ["sled", "Снегоход", 1200, 0.0, -0.9, 2.0]]
func prop(n, vis := true) -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.mesh = load("res://scn/p_%s.res" % n); o.visible = vis; return o
const VM := 69.45 # 250 км/ч
var fo := Vector3.ZERO; var en := 1.0; var bo := false; var chg := -1.0; var flp := 0.0; var flv := 0.0; var grab := 0.0; var pts := 0; var bq := Quaternion.IDENTITY; var ram := []; var skl := []
func hp() -> Vector3: return g.hero.position - O - fo
func bst() -> bool: return g.ui.B.bst.on >= 0 or g.pad.boost() or Input.is_physical_key_pressed(KEY_SHIFT)
func held() -> bool: return g.ui.B.jump.on >= 0 or g.pad.id >= 0 and g.pad.val("jump") > 0.5 or Input.is_physical_key_pressed(KEY_SPACE)
func ramp(x, z) -> float: # высота трамплинов над склоном
	for q in ram:
		var dx = x - q.x; var dz = z - q.z
		if absf(dx) > 18 or absf(dz) > 18: continue
		var u = dx * q.fx + dz * q.fz; var s = absf(dx * q.fz - dz * q.fx)
		if u > 0 and u < q.l and s < q.w: return q.h * pow(u / q.l, 1.7) * smoothstep(q.w, q.w - 0.25, s)
	return 0.0
func ramps(): # снежные трамплины вдоль трасс: их видно, на них взлетаешь
	for q in [["red", 0.30, 5.0, 2.0], ["red", 0.62, -5.5, 2.8], ["blue", 0.24, -4.5, 1.5], ["blue", 0.50, 4.5, 2.0], ["blue", 0.78, -4.5, 2.3], ["black", 0.34, 4.5, 2.6], ["black", 0.68, -4.0, 3.2], ["red2", 0.45, 4.0, 2.4], ["black2", 0.48, 4.5, 3.0], ["blue2", 0.50, 4.5, 1.7]]:
		var a = along(q[0], LN[q[0]][-1].z * q[1]); ram.append({"x": a[0] - a[3] * q[2], "z": a[1] + a[2] * q[2], "fx": a[2], "fz": a[3], "l": 9.0 + q[3], "w": 3.4, "h": q[3]})
	var sn := StandardMaterial3D.new(); sn.albedo_texture = load("res://tex/n_snow.webp"); sn.normal_enabled = true; sn.normal_texture = load("res://tex/n_snow_n.webp"); sn.uv1_triplanar = true; sn.uv1_world_triplanar = true; sn.uv1_scale = Vector3.ONE * 0.35; sn.roughness = 0.8; sn.albedo_color = Color(0.93, 0.95, 1.0); var bl := StandardMaterial3D.new(); bl.albedo_color = Color("#1f55c8"); bl.roughness = 0.7
	for q in ram:
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var gy = func(u, v): return g.w.buk_floor(q.x + q.fx * u + q.fz * v + O.x, q.z + q.fz * u - q.fx * v + O.z)
		var pt = func(u, v, h): return Vector3(q.x + q.fx * u + q.fz * v, gy.call(u, v) + h, q.z + q.fz * u - q.fx * v)
		var N := 14; var vs := [-q.w - 0.7, -q.w, -q.w / 2, 0.0, q.w / 2, q.w, q.w + 0.7]
		for i in N + 1:
			var u = q.l * i / N; var h = q.h * pow(u / q.l, 1.7)
			for j in 7: s.add_vertex(pt.call(u, vs[j], -0.25 if j in [0, 6] else h))
		for j in 7: s.add_vertex(pt.call(q.l + 0.45, vs[j], -0.35))
		for i in N + 1:
			for j in 6:
				var a = i * 7 + j
				for v in [a, a + 7, a + 1, a + 1, a + 7, a + 8]: s.add_index(v)
		s.generate_normals(); sn.cull_mode = BaseMaterial3D.CULL_DISABLED; var o := MeshInstance3D.new(); o.mesh = s.commit(); o.material_override = sn; o.position = O; o.visibility_range_end = 700; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); var k := 0
		for v in [-q.w + 0.35, q.w - 0.35]:
			for i in N + 1:
				var u = q.l * i / N; var h = q.h * pow(u / q.l, 1.7) + 0.02
				for e in [-0.07, 0.07]: t.set_normal(Vector3.UP); t.add_vertex(pt.call(u, v + e, h))
			for i in N:
				for e in [0, 2, 1, 1, 2, 3]: t.add_index(k + i * 2 + e)
			k += (N + 1) * 2
		var h = q.h + 0.02
		for v in [Vector2(q.l - 0.35, -q.w + 0.35), Vector2(q.l - 0.35, q.w - 0.35), Vector2(q.l - 0.2, -q.w + 0.35), Vector2(q.l - 0.2, q.w - 0.35)]: t.set_normal(Vector3.UP); t.add_vertex(pt.call(v.x, v.y, h * pow(v.x / q.l, 1.7) + 0.02))
		for e in [0, 2, 1, 1, 2, 3]: t.add_index(k + e)
		bl.cull_mode = BaseMaterial3D.CULL_DISABLED; o = MeshInstance3D.new(); o.mesh = t.commit(); o.material_override = bl; o.position = O; o.visibility_range_end = 300; add_child(o)

func P(x, z) -> Vector2: return Vector2(x + O.x, z + O.z)
func fl(x, z) -> float: return w.floor_at(x + O.x, z + O.z) + (ramp(x, z) if z < -46 else 0.0)
func setup(m):
	g = m; w = g.w; S = g.S; B = w.B; position = Vector3.ZERO
	for k in B.LN:
		var L = []; for p in B.LN[k]: L.append(Vector3(p[0], p[1], p[2]))
		LN[k] = L
	for q in B.LF:
		var L = q.duplicate(); var sup = []; for a in q.sup: sup.append(Vector2(a[0], a[1]))
		L.sup = sup; L.off = 0.0; L.boost = 1.0; L.n = int(q.n); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = load("res://scn/p_Chair%d.res" % int(q.i)); mm.instance_count = L.n; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = O; mi.custom_aabb = AABB(Vector3(-400, -10, -950), Vector3(800, 500, 1100)); mi.visibility_range_end = 0; add_child(mi); L.mm = mm; L.mi = mi; LF.append(L)
	var per := [0, 0, 0]
	for c in B.CR: crowd.append({"k": c.k, "s": float(c.s), "v": float(c.v), "a": float(c.a), "f": float(c.f), "h": float(c.h), "t": int(c.t), "i": per[int(c.t)]}); per[int(c.t)] += 1
	for t in 3:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = load("res://scn/p_Skier%d.res" % t); mm.instance_count = per[t]; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = O; mi.custom_aabb = AABB(Vector3(-400, -10, -950), Vector3(800, 500, 1100)); add_child(mi); cm.append(mm)
	skis = prop("Skis", false); board = prop("Board", false); tube = prop("Tube", false); g.hero.add_child(skis); g.hero.add_child(board); g.hero.add_child(tube)
	for i in 2: var q = prop("Pole", false); g.hero.add_child(q); poles.append(q)
	sled = prop("Sled", S.d.sled > 0); add_child(sled); sled.position = O + Vector3(-74, 0, 3.4); sled.rotation.y = PI / 2
	rent = prop("Rent", false); rent.position = O + Vector3(0, -300, 0); add_child(rent); minside = prop("MInside", false); minside.position = O + Vector3(0, -360, 0); add_child(minside)
	flame = prop("Flame"); flame.position = O + Vector3(-23, 0.03, 45); add_child(flame)
	var M = B.mz
	for i in 2:
		var q = prop("MGateL" if i == 0 else "MGateR"); add_child(q); mz["g%d" % i] = q; gate_pos(q, i, null, 0.0)
	spray = GPUParticles3D.new(); spray.amount = 160; spray.lifetime = 0.8; spray.local_coords = false; spray.emitting = false; var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(0, 0.6, -1); pm.spread = 35; pm.initial_velocity_min = 1.0; pm.initial_velocity_max = 3.2; pm.gravity = Vector3(0, -4.5, 0); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(0.35, 0.05, 0.3); pm.scale_min = 0.5; pm.scale_max = 1.6; spray.process_material = pm; var qm: QuadMesh = g.flakes.draw_pass_1.duplicate(); qm.size = Vector2(0.12, 0.12); var mt = qm.material.duplicate(); mt.albedo_color = Color(0.95, 0.97, 1.0, 0.55); qm.material = mt; spray.draw_pass_1 = qm; add_child(spray)
	ramps(); lifts(0.0); people(0.0)
	for k in 2: var q = prop("SledSki"); sled.add_child(q); q.position = Vector3(-0.46 + 0.92 * k, 0, 0.98); skl.append(q)
func along(k, s) -> Array:
	var L = LN[k]; s = clampf(s, 0, L[-1].z - 0.01); var a := 0; var b: int = L.size() - 1
	while b - a > 1:
		var m := (a + b) >> 1
		if L[m].z > s: b = m
		else: a = m
	var t = (s - L[a].z) / (L[b].z - L[a].z); var d = Vector2(L[b].x - L[a].x, L[b].y - L[a].y).normalized(); return [lerpf(L[a].x, L[b].x, t), lerpf(L[a].y, L[b].y, t), d.x, d.y]
func piste(x, z) -> Array:
	var b := 1e9; var n := ""
	for k in LN:
		var r = B.data.w[k]
		for p in LN[k]:
			var d = sqrt((p.x - x) * (p.x - x) + (p.y - z) * (p.y - z)) - r
			if d < b: b = d; n = k
	return [b, n]
func cable(L, d) -> float:
	var A = L.sup; var i := 0
	while i < A.size() - 2 and A[i + 1].x < d: i += 1
	var t = (d - A[i].x) / (A[i + 1].x - A[i].x); return lerpf(A[i].y, A[i + 1].y, t) - 1.3 * sin(PI * clampf(t, 0, 1)) * (A[i + 1].x - A[i].x) / 85.0
func chair_at(L, d) -> Array:
	var R = L.r; var n = L.L; d = fposmod(d, L.len); var l; var o; var a
	if d < n: l = d; o = R; a = atan2(L.fx, L.fz)
	elif d < n + PI * R: var t = (d - n) / R; l = n + sin(t) * R; o = cos(t) * R; a = atan2(L.fx, L.fz) + t
	elif d < 2 * n + PI * R: l = n - (d - n - PI * R); o = -R; a = atan2(-L.fx, -L.fz)
	else: var t = (d - 2 * n - PI * R) / R; l = -sin(t) * R; o = -cos(t) * R; a = atan2(-L.fx, -L.fz) + t
	return [Vector3(L.x0 + L.fx * l - L.fz * o, cable(L, clampf(l, 0, n)), L.z0 + L.fz * l + L.fx * o), a]
func lifts(dt):
	for L in LF:
		L.off = fmod(L.off + L.v * L.boost * dt, L.len)
		for i in L.n: var q = chair_at(L, L.off + i * L.sp); L.mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[1]), q[0]))
func people(dt):
	for c in crowd:
		c.s += c.v * dt
		if c.s > LN[c.k][-1].z - 6: c.s = 4.0
		var q = along(c.k, c.s); var o = sin(c.s * c.f + c.h) * c.a; var e = cos(c.s * c.f + c.h) * c.a * c.f; var X = q[0] - q[3] * o; var Z = q[1] + q[2] * o; var a = atan2(q[2] - q[3] * e, q[3] + q[2] * e); var y = fl(X, Z); var y2 = fl(X + sin(a) * 1.2, Z + cos(a) * 1.2)
		cm[c.t].set_instance_transform(c.i, Transform3D(Basis.from_euler(Vector3(atan2(y - y2, 1.2), a, -e * 0.55), EULER_ORDER_YXZ), Vector3(X, y, Z)))
func pay(c, t) -> bool:
	if S.d.m < c and g.menu.bank.card() < c: g.hint("Не хватает денег: нужно %s. Заработай на спусках" % S.money(c)); return false
	g.menu.bank.cash_pay(c, t); g.play("cash", -8); g.hint(t); return true
func earn(c): S.d.m += c; S.d.xp += 5 + c / 60.0; S.save(); g.play("coin", -8)
func by(k, R := 2.6) -> bool:
	var D = B.data.door.get(k)
	if D == null: return false
	var p = hp(); return Vector2(p.x - D[0], p.z - D[1]).length() < R and absf(p.y - D[2]) < 4
func at_lift(top) -> int:
	var p = hp()
	for i in LF.size():
		var L = LF[i]
		if not top and Vector2(p.x - L.x0, p.z - L.z0 - 9).length() < 6.8: return i
		if top and Vector2(p.x - L.x1, p.z - L.z1 + 6).length() < 8.5 and absf(p.y - L.yt) < 9: return i
	return -1
func acts() -> Array:
	var a := []; var p = hp(); var m = g.mode; var v = Vector2(vel.x, vel.z).length()
	if m == "tube":
		if v < 1.8 and not air: a.append(["Слезть с тюба", tube_off, 1])
		return a
	if m == "busy":
		if busy and busy.t == "lift":
			if busy.near >= 0 or busy.up: a.append(["Встаю на станции…" if busy.up else "Встать", func(): busy.up = 1, 1])
			else: a.append(["Обычная скорость" if busy.fast else "Быстрее", func(): busy.fast = not busy.fast, 1])
		return a
	if m == "sled":
		if absf(SL.v) < 1: a.append(["Слезть", sled_off, 1])
		return a
	if m == "ski":
		if v < 1.6 and fall <= 0:
			if at_lift(false) >= 0: a.append(["На подъёмник", ride.bind(0), 1])
			if at_lift(true) >= 0: a.append(["Спуститься на кресле", ride.bind(1), 0])
			a.append(["Снять сноуборд" if gear == "board" else "Снять лыжи", unski, 0])
		return a
	if m != "foot": return a
	if room == 1:
		if p.z > 3.1 and absf(p.x) < 1.5: a.append(["Выйти", enter.bind(0), 1])
		for q in RENT:
			var ok = Vector2(p.x - q[3], p.z - q[4]).length() < q[5] if q[0] == "sled" else absf(p.x - q[3]) < q[5] * 0.75 and absf(p.z - q[4]) < 4.2
			if not ok: continue
			if S.d[q[0]]: a.append(["Сдать: " + q[1].to_lower(), func(): S.d[q[0]] = 0; S.save(); sled.visible = S.d.sled > 0; g.hint(q[1] + ": прокат закрыт. Спасибо!"), 0])
			else: a.append(["%s, %s" % [q[1], S.money(q[2])], func(): if pay(q[2], {"ski": "Лыжи твои. Надень их на снегу за аркой", "board": "Сноуборд твой. Вставай на него на снегу за аркой", "sled": "Снегоход ждёт у входа, справа от двери"}[q[0]]): S.d[q[0]] = 1; S.save(); park_sled() if q[0] == "sled" else null, 1])
		return a
	if room == 2:
		if p.z > -3.1 and absf(p.x) < 1.9: a.append(["Выйти", enter.bind(0), 1])
		return a
	if g.hero.position.x < 700: return a
	var M = Vector2(p.x - (B.mz.x), p.z - (B.mz.z)); if absf(M.x) < 2.6 and M.y > 0 and M.y < 6: a.append(["Войти в дом", enter.bind(2), 1])
	if by("Silpo", 5) or by("Silpo2", 4) or by("Silpo3", 4): a.append_array(g.fix.shop())
	if by("Rent", 3.4): a.append(["Войти в прокат", enter.bind(1), 1])
	if by("Kasa", 4.4):
		if S.d["pass"]: a.append(["Скипас уже есть", func(): g.hint("Проходи к подъёмнику за аркой"), 0])
		else:
			for q in [["1 подъём", 90, 1], ["5 подъёмов", 400, 5], ["Скипас на день", 900, 0]]:
				a.append(["%s, %s" % [q[0], S.money(q[1])], func(): if pay(q[1], "Скипас активен: катайся сколько хочешь" if q[2] == 0 else "Билеты: %d. Подъёмник за аркой" % (S.d.tk + q[2])): S.d.tk += q[2]; S.d["pass"] = 1 if q[2] == 0 else S.d["pass"]; S.save(), 1])
	if S.d.sled and Vector2(g.hero.position.x - sled.position.x, g.hero.position.z - sled.position.z).length() < 2.6: a.append(["Сесть на снегоход", sled_on, 1])
	for k in FOOD:
		if by(k, 3.0 if k == "Kiosk" else 4.0):
			for q in FOOD[k]: a.append(["%s, %s" % [q[0], S.money(q[1])], eat.bind(q[0], q[1]), 1])
	for k in ["HotelA", "HotelB", "HotelC", "HotelD", "Hostel"]:
		if by(k, 4): a.append(["Отдохнуть до утра" if g.nt > 0.5 else "Отдохнуть до вечера", func(): g.fade(func(): g.nt = 1.0 - g.nt; g.mood(g.nt); g.hint("Вечер. На склонах включили свет" if g.nt > 0.5 else "Доброе утро. Склоны свежие")), 1])
	if at_lift(false) >= 0: a.append(["На подъёмник", ride.bind(0), 1])
	if at_lift(true) >= 0: a.append(["Спуститься на кресле", ride.bind(1), 0])
	if by("TubeB", 5) or Vector2(p.x - 271, p.z + 46).length() < 5: a.append(["Тюбинг, 80 ₴", func(): if pay(80, "Лента поднимет тебя наверх"): busy = {"t": "belt", "u": 0.0}; g.mode = "busy", 1])
	var zb = B.zip[1]; if Vector2(p.x - zb[0], p.z - zb[2]).length() < 8: a.append(["Троллей, 150 ₴", func(): if pay(150, "Держись крепче!"): g.fade(func(): busy = {"t": "zip", "u": 0.0, "k": 0.0, "v": 4.0}; g.mode = "busy"), 1])
	if (p.z < -25 or p.y > 3) and p.x > -400 and room == 0:
		if S.d.ski: a.append(["Надеть лыжи", do_ski.bind("ski"), 1])
		if S.d.board: a.append(["Встать на сноуборд", do_ski.bind("board"), 1])
		if g.near() < 0 and (absf(p.x - 190) > 60 or absf(p.z - 426) > 50): a.append(["Сесть на тюб", tube_on, 0])
	return a
func eat(n, c): if pay(c, n + ". Приятного аппетита!"): food = {"t": 0.0}; g.life.eat(15 if c < 80 else 45); g.play("gls0" if c < 80 else "plate0", -10)
func enter(k):
	g.fade(func():
		var p; var was = room; room = k; rent.visible = k == 1; minside.visible = k == 2; g.play("softh0", -8); g.flakes.emitting = k == 0
		if k == 1: w.room = {"y": -300.0, "r": [[-9, -6.65, -6, 6], [6.65, 9, -6, 6], [-9, 9, -7, -4.6], [-9, 9, 4.65, 7], [-2.1, 2.1, -4.3, -1.6], [2.5, 5.5, 2.4, 3.2], [-3.6, -1.6, 1, 1.5]], "c": O}; p = O + Vector3(0, -300, 3.6); g.hint("Лыжи слева, сноуборды справа, снегоход прямо")
		elif k == 2: w.room = {"y": -360.0, "r": B.MD.ins[0], "c": O, "st": true, "up": B.MD.ins[1]}; p = O + Vector3(0, -360, -2.8)
		else:
			w.room = null
			if was == 1: p = O + Vector3(B.data.door.Rent[0], 0, B.data.door.Rent[1] + 0.8)
			else: p = O + Vector3(B.mz.x, 0, B.mz.z + 5.5)
			p.y = w.floor_at(p.x, p.z)
		g.hero.position = p; g.hero.rotation = Vector3(0, PI if k else 0.0, 0); g.yaw = g.hero.rotation.y + PI; g.sp = 0; g.first = true)
func do_ski(k):
	gear = k; g.mode = "ski"; skis.visible = k == "ski"; board.visible = k == "board"; for q in poles: q.visible = k == "ski"
	vel = Vector3.ZERO; spin = 0; air = 0; fall = 0; lastDy = 0; rest = {}; g.dist = maxf(g.dist, 5.4); g.play("wd0", -10); g.hint("Наклоняйся джойстиком. Молния справа даёт ускорение. Держи прыжок, чтобы взлететь выше, в воздухе крути стик" if k == "board" else "Молния справа даёт ускорение до 250. Держи прыжок, чтобы взлететь выше, в воздухе крути стик")
func unski():
	g.hero.position -= fo; fo = Vector3.ZERO; flp = 0.0; chg = -1.0
	g.mode = "foot"; skis.visible = false; board.visible = false; for q in poles: q.visible = false
	g.sp = 0; vel = Vector3.ZERO; g.hero.rotation = Vector3(0, head(), 0); g.hero.get_child(0).rotation.y = 0; g.air = false
func head() -> float: var f = g.hero.basis.z; return atan2(f.x, f.z)
var hd := 0.0
func grad(x, z, e := 0.45) -> Vector2: return Vector2(fl(x + e, z) - fl(x - e, z), fl(x, z + e) - fl(x, z - e)) / (2 * e)
func ride(dir):
	var li = at_lift(dir == 1)
	if li < 0: return
	if dir == 0:
		if S.d["pass"]: g.hint("Скипас принят. Кресло подъезжает…")
		elif S.d.tk > 0: S.d.tk -= 1; S.save(); g.hint("Билет принят, осталось: %d. Кресло подъезжает…" % S.d.tk)
		else: g.hint("Нужен билет. Касса на улице, слева от арки, если смотреть на гору"); return
		g.play("done", -10)
	else: g.hint("Кресло подъезжает…")
	lift = li; var L = LF[li]; var d0 = L.L + PI * L.r + 1.2 if dir else 1.2; var q = chair_at(L, d0); var b := 0; var bd := 1e9
	for i in L.n:
		var k = fposmod(d0 - (L.off + i * L.sp), L.len)
		if k > 4 and k < bd: bd = k; b = i
	var p = q[0] + Vector3(sin(q[1]), 0, cos(q[1])) * 0.55; p.y = fl(p.x, p.z) + 0.1; g.hero.position = p + O; g.hero.rotation = Vector3(0, q[1], 0); vel = Vector3.ZERO
	busy = {"t": "wait", "i": b, "u": 0.0, "d0": d0, "a": q[1], "ski": g.mode == "ski", "last": 1e9}; g.mode = "busy"; g.yaw = q[1] + (-0.35 if dir else -0.5); g.pit = 0.16; g.first = true; for z in poles: z.visible = false
func trip(dt):
	var b = busy; b.u += dt; var L = LF[lift]; var h = g.hero
	match b.t:
		"wait":
			var k = fposmod(b.d0 - (L.off + b.i * L.sp), L.len); L.boost = 0.5 if k < 12 else 1.6
			if k > b.last + 1 or k < 0.25: b.t = "lift"; b.u = 0.0; b.from = h.position - O; b.near = -1; b.up = 0; b.fast = false; b.said = 0; g.play("soft0", -8)
			b.last = k
		"lift":
			var d = fposmod(L.off + b.i * L.sp, L.len); var q = chair_at(L, d); var k = g.ease_(b.u / 0.7); var sw = sin(b.u * 1.1) * 0.018 * k; h.position = O + b.from.lerp(q[0] - Vector3(0, 2.91, 0), k); h.basis = Basis.from_euler(Vector3(sw, q[1], sw * 0.6)); var E = [L.len - PI * L.r - 2.5, L.L - 2.5]; var e0 = fposmod(E[0] - d, L.len); var e1 = fposmod(E[1] - d, L.len); var n = 0 if e0 < e1 else 1; var r = minf(e0, e1); b.near = n if r < 46 else -1
			if b.u < 1.4: L.boost = 0.5
			elif r < 17 or fposmod(d - E[n], L.len) < 5: L.boost = 0.42
			else: L.boost = 4.5 if b.fast else 1.0
			if b.near >= 0 and not b.said and r < 44: b.said = 1; g.hint("Станция %s. Нажми «Встать»" % ("наверху" if n else "внизу"))
			if b.said and r > 60: b.said = 0; b.up = 0; g.hint("Проехал станцию. Встанешь на следующей")
			if b.up and (r < 1.2 or fposmod(d - E[n], L.len) < 3.4): var s = 1 if n else -1; var p = h.position - O; b.t = "off"; b.u = 0.0; b.n = n; b.from = p; b.a = q[1]; b.to = Vector3(p.x + L.fx * 9 * s + (1.6 if n else -1.6), 0, p.z + L.fz * 9 * s); g.yaw = q[1] + PI - 0.5; g.pit = 0.22
		"off":
			L.boost = 0.42; var k = clampf(b.u / 1.5, 0, 1); var p = b.from.lerp(b.to, k); var y = fl(p.x, p.z); p.y = lerpf(b.from.y, y, g.ease_(b.u / 0.55)); h.position = p + O; h.rotation = Vector3(0, b.a, 0)
			if k >= 1:
				L.boost = 1.0; busy = null; h.position.y = y; lastDy = 0; g.mode = "ski" if b.ski else "foot"; vel = Vector3(sin(b.a), 0, cos(b.a)) * (2.5 if b.ski else 0.0); hd = b.a; for z in poles: z.visible = b.ski and gear == "ski"
				g.hint(["Вершина. Чёрные слева, красные по центру, синяя справа", "Средняя станция. Отсюда идёт синяя 1A", "Верхняя станция. Синяя 1B рядом, «Панорама бар» выше"][lift] if b.n else "Ты внизу, у посёлка")
		"belt":
			var p = h.position - O; if b.u <= dt * 1.5: p = Vector3(271, 0, -46)
			p.z -= dt * 9; p.y = fl(p.x, p.z) + 0.16; h.position = p + O; h.rotation = Vector3(0, PI, 0)
			if p.z < -184: b.t = "slide"; b.u = 0.0; b.v = 1.5; b.spin = 0.0; h.position = O + Vector3(243 + 8 * (randi() % 3), 0, -180); tube.visible = true; g.yaw = PI; g.first = true; g.hint("Поехали!")
		"slide":
			var p = h.position - O; var k = (fl(p.x, p.z + 1) - fl(p.x, p.z - 1)) / 2; b.v = maxf(0, b.v + (-k * 9.4 - 0.35 - 0.0035 * b.v * b.v - (3.6 if p.z > -52 else 0.0)) * dt); b.spin += (g.axis().x * 1.5 + 0.35) * dt * clampf(b.v / 8, 0, 1); p.z += b.v * dt; p.y = fl(p.x, p.z); h.position = p + O; h.basis = Basis(Vector3.RIGHT, atan(-k)) * Basis(Vector3.UP, b.spin); vel = Vector3(0, 0, b.v)
			if p.z > -20 or b.v < 0.4 and b.u > 2: busy = null; tube.visible = false; g.mode = "foot"; g.sp = 0; vel = Vector3.ZERO; h.rotation = Vector3(0, b.spin, 0); h.position.x += 1.2; earn(40); g.hint("Ещё разок? +40 ₴ за смелость")
		"zip":
			var A = Vector3(B.zip[0][0], B.zip[0][1], B.zip[0][2]); var Z = Vector3(B.zip[1][0], B.zip[1][1], B.zip[1][2]); b.v = clampf(b.v + dt * (3.4 if b.k < 0.8 else -5.0), 3, 17); b.k += b.v * dt / A.distance_to(Z); var k = minf(1, b.k); var c = A.lerp(Z, k); c.y -= 9 * sin(PI * k); var a = atan2(Z.x - A.x, Z.z - A.z); h.position = O + c - Vector3(0, 1.75, 0); h.basis = Basis.from_euler(Vector3(0.10, a, sin(b.u * 2) * 0.05)); hd = a
			if k >= 1: busy = null; h.position = O + Vector3(Z.x + 3, fl(Z.x + 3, Z.z - 5), Z.z - 5); h.rotation = Vector3(0, a, 0); g.mode = "foot"; g.sp = 0; g.first = true; g.hint("Вот это полёт! Внизу озеро Молодости")
func tilt(gr: Vector2, q: Basis, dt, k):
	var n := Vector3(-gr.x, 1, -gr.y).normalized()
	if air: n = n.lerp(Vector3.UP, 0.5).normalized()
	g.hero.quaternion = g.hero.quaternion.slerp((Basis(Quaternion(Vector3.UP, n)) * q).get_rotation_quaternion(), 1 - exp(-dt * k))
func hit(R) -> bool:
	var p := Vector2(g.hero.position.x, g.hero.position.z); var r = w.push(p, R); var q = w.bound(r[0].x, r[0].y); g.hero.position.x = q.x; g.hero.position.z = q.y; return r[1] != null or q.distance_to(p) > 0.05
func ski(dt):
	g.hero.position -= fo; fo = Vector3.ZERO
	if flp != 0.0: g.hero.quaternion = bq
	var v0 = Vector2(vel.x, vel.z).length()
	if v0 > VM: vel.x *= VM / v0; vel.z *= VM / v0
	var n = clampi(ceili(Vector2(vel.x, vel.z).length() * dt / 0.45), 1, 5)
	for i in n:
		if g.mode == "ski": ski1(dt / n)
	if air: trick(dt)
	elif flp != 0.0: flp = 0.0
	var h = g.hero; bq = h.quaternion
	if absf(flp) > 0.001: h.quaternion = bq * Quaternion(Vector3.RIGHT, flp); fo = bq * Vector3(0, 0.95, 0) - h.quaternion * Vector3(0, 0.95, 0); h.position += fo
	var v = Vector2(vel.x, vel.z).length(); g.shake = maxf(g.shake, clampf((v - 32) / 40, 0, 1) * 0.035 if not air else 0.0)
	# прыжок: держи дольше, взлетишь выше
	if chg < 0 and not air and fall <= 0 and held(): chg = 0.0
	if chg >= 0:
		chg = minf(chg + dt, 0.6)
		if fall > 0 or air and (airT > 0.35 or not held()): chg = -1.0
		elif not held(): var k = chg / 0.6; chg = -1.0; air = 1; airT = 0.0; spin = 0.0; flp = 0.0; flv = 0.0; grab = 0.0; vy = clampf(lastDy, -30, 14) + 3.6 + 4.6 * k; g.hero.position.y += 0.05; g.play("soft0", -10)
var frt := 6.0
func left_(p) -> float: # сколько ещё лететь до склона
	var t := 0.0
	while t < 5.0:
		t += 0.08
		if p.y + vy * t - 4.905 * t * t <= fl(p.x + vel.x * t, p.z + vel.z * t): return t
	return t
func trick(dt): # сальто стиком вверх и вниз, вращение влево и вправо, грэб кнопкой ускорения
	var a = g.axis(); var y = a.y if absf(a.y) > 0.35 else 0.0
	if airT > 0.08 and y != 0 and absf(flp - roundf(flp / TAU) * TAU) < 0.25 and absf(flv) < 3.0: # хватит ли высоты на оборот
		var p = hp(); var t = left_(p); frt = clampf(TAU / maxf(0.1, t * 0.82), 5.4, 11.5) if t > 0.62 else 0.0
	if airT > 0.08 and y != 0 and frt > 0: flv = lerpf(flv, -signf(y) * frt, 1 - exp(-dt * 9))
	else:
		var t = roundf(flp / TAU) * TAU
		if absf(flv) > 3.0 and absf(flp - t) > 0.7: flv = signf(flv) * maxf(minf(5.4, frt), absf(flv) - dt * 1.0) # докручивает сам
		else: flv = clampf((t - flp) * 7.0, -7, 7)
	flp += flv * dt
	if bst(): grab += dt
func ski1(dt):
	var a = g.axis(); var x = a.x; var y = a.y; var p = hp(); var h = hd; var gr = grad(p.x, p.z); var y0 = fl(p.x, p.z); var bd = gear == "board"
	if fall > 0:
		fall -= dt; vel *= exp(-dt * 2.2); x = 0; y = 0
		if fall <= 0: g.hint("Вставай и поехали дальше"); g.hero.one = null
	var v = Vector2(vel.x, vel.z).length(); x = signf(x) * pow(absf(x), 1.25); var up = gr.x * sin(h) + gr.y * cos(h); var wk = y < -0.3 and not air and fall <= 0 and not g.brake and v < 6 and up > -0.20; pla += ((1.0 if wk else 0.0) - pla) * (1 - exp(-dt * 7))
	if wk or pla > 0.1:
		var o = plp; plp = fmod(plp + dt * (1.25 if bd else 0.95 + 0.05 * v), 1.0)
		if wk and plp >= 0.12 and o < 0.12: g.play("st_snow%d" % (randi() % 5), -14)
	bo = bst() and en > 0.0 and fall <= 0 and not air; en = clampf(en + (-dt / 9.0 if bo else dt / (5.0 if not bst() else 1e9)), 0, 1)
	brk = 1 if (g.brake > 0 or y > 0.55) and not air else 0; tuck += ((1.0 if (y < -0.4 or bo or chg > 0) and (v > 5 or chg > 0) and not brk else 0.42 if v > 5 else 0.0) - tuck) * (1 - exp(-dt * 3.6)); edge += ((0.0 if fall > 0 else x) * clampf(v / 6, 0.15, 1) - edge) * (1 - exp(-dt * 6))
	if fall <= 0:
		var q = x * dt * ((4.6 if bd else 3.4) if air else (2.5 if bd else 2.9) / (1 + v * 0.034)); h -= q
		if air: spin += q
	var fx = sin(h); var fz = cos(h); hd = h
	if air:
		vy -= 9.81 * dt; p.y += vy * dt; p.x += vel.x * dt; p.z += vel.z * dt; airT += dt; var n = fl(p.x, p.z)
		if p.y <= n:
			p.y = n; air = 0; g.play("soft0", -6); var tr = roundi(absf(spin) / PI) * 180; var rs = absf(absf(spin) - tr / 180.0 * PI); var fn = roundi(absf(flp) / TAU); var fr = absf(absf(flp) - fn * TAU); spin = 0; g.fun.tricks += 1 if tr >= 360 or fn > 0 else 0
			var vh = Vector2(vel.x, vel.z).length()
			if fr > 1.05 or rs > 1.15 and airT > 0.5 and vh > 6: fall = 1.9; g.hero.shot("Crouch", 1.9); vel *= 0.45; g.play("soft1", 0); g.hint("Приземлился боком. Докручивай до ровного" if fr <= 1.05 else "Не докрутил сальто")
			elif airT > 0.55:
				var L := []; var b = airT * 60 + tr / 3.0 + fn * 220 + grab * 60
				if fn > 0: L.append(["", "Сальто", "Двойное сальто", "Тройное сальто"][mini(fn, 3)])
				if tr >= 180: L.append("вращение %d°" % tr)
				if grab > 0.25: L.append("грэб")
				b = roundi(b * (1.0 + 0.5 * maxi(0, L.size() - 1))); en = minf(1.0, en + 0.15 + 0.2 * L.size()); earn(b); var t_ = " + ".join(L); g.hint((t_.left(1).to_upper() + t_.substr(1) + ". " if t_ != "" else "") + "Прыжок %.1f с, %d м: +%s" % [airT, roundi(airT * vh), S.money(b)])
			if vh > 3 and fall <= 0: h = atan2(vel.x, vel.z); hd = h # лыжи сами встают по ходу
			vy = 0; grab = 0.0; flp = 0.0; flv = 0.0
	else:
		var k = 9.81 / (1 + gr.length_squared()); vel.x -= gr.x * k * dt; vel.z -= gr.y * k * dt; var A = vel.x * fx + vel.z * fz; var b = vel.x * fz - vel.z * fx; oft -= 1
		if oft <= 0: oft = 6; offp = piste(p.x, p.z)
		var off = offp[0] > 1.5 and p.z < -46; b *= exp(-dt * (2.2 if brk else 4.4 + 1.8 * absf(edge)) * (0.86 if bd else 1.0)); A -= signf(A) * minf(absf(A), ((1.0 if bd else 1.5) if off else 0.38 if bd else 0.32) * dt + ((0.02 if off else 0.0030 - 0.0011 * tuck) * A * A + absf(edge) * 0.5 + (5.6 if brk else 0.0) + (1.1 if p.z > -46 else 0.0)) * dt)
		if bo and A > -1: A += 17.0 * (1.0 - pow(clampf(A / 77.0, 0, 1), 4)) * dt + 0.0009 * A * A * dt
		A = minf(A, VM)
		if y < -0.3 and A < 6 and not brk: var u = plp; A += ((7.0 if u < 0.3 else 0.0) if bd else 13 * sin((u - 0.10) / 0.42 * PI) if u > 0.10 and u < 0.52 else 0.2) * dt
		if A < 0 and gr.x * fx + gr.y * fz < 0.02: A *= exp(-dt * 3)
		vel.x = A * fx + b * fz; vel.z = A * fz - b * fx; p.x += vel.x * dt; p.z += vel.z * dt; var n = fl(p.x, p.z); var dy = (n - y0) / maxf(dt, 0.001)
		if dy < lastDy - 3.2 - v * 0.09 and v > 6 and lastDy > -1.5 - v * 0.12 or p.y - n > 0.5: air = 1; airT = 0; spin = 0; flp = 0.0; flv = 0.0; grab = 0.0; vy = minf(maxf(lastDy, dy) + 0.4, 15.0); p.y = maxf(p.y, n)
		else: p.y = n
		lastDy += (dy - lastDy) * clampf(dt * 18, 0, 1)
	g.hero.position = p + O
	if hit(0.3) and fall <= 0:
		if v > 6: fall = 1.7; g.hero.shot("Crouch", 1.7); vel *= 0.25; g.play("soft1", -2); g.hint("Упал. Тормози раньше")
		else: vel *= 0.4
	tilt(gr, Basis.from_euler(Vector3(0.35 * sin(fall * 4) if fall > 0 else 0.0, h + (0.7 * signf(edge if edge else 1.0) * clampf(v / 6, 0, 1) if brk else 0.0), (minf(1.35, fall * 1.6) if fall > 0 else 0.0) - edge * (0.62 if bd else 0.46) * clampf(v / 9, 0, 1))), dt, 14); g.sp = v; run(dt, v, p)
	puff(not air and v > 5 and (brk or bo or absf(edge) > 0.5 or v > 30), 0.8)
func run(dt, v, p):
	if rn == null and (p.z < -735 and p.z > -788 or Vector2(p.x + 226, p.z + 452).length() < 26) and v > 2.5: rn = {"t": 0.0, "max": 0.0, "d": {}}
	if rn == null: return
	rn.t += dt; rn.max = maxf(rn.max, v)
	if offp[1] != "" and offp[0] < 2: rn.d[offp[1]] = rn.d.get(offp[1], 0.0) + dt
	if p.z > -62:
		var k = "blue"; var bt = -1.0
		for q in rn.d: if rn.d[q] > bt: bt = rn.d[q]; k = q
		var c = 150 if k == "blue2" else {"blue": 250, "red": 350, "black": 500}[B.data.lc[k]]; var old = S.d.best.get(k); var rec = old == null or rn.t < old
		if rec: S.d.best[k] = snappedf(rn.t, 0.1)
		S.d.runs += 1; earn(c); g.play("done", -6); g.hint("%s: %d:%02d%s. До %d км/ч. +%s" % [B.data.ln[k], int(rn.t) / 60, int(rn.t) % 60, ", рекорд" if rec else "", roundi(rn.max * 3.6), S.money(c)]); rn = null
func puff(on, k): spray.emitting = on; if on: spray.global_position = g.hero.global_position + Vector3(0, 0.08, 0); spray.global_rotation = Vector3(0, hd, 0); spray.amount_ratio = clampf(k, 0.1, 1)
func tube_on(): g.mode = "tube"; tube.visible = true; hd = g.hero.rotation.y; vel = Vector3(sin(hd), 0, cos(hd)) * 2.2; alb = hd; alw = 0; air = 0; lastDy = 0; g.dist = maxf(g.dist, 5); g.play("soft0", -8); g.hint("Наклоняй джойстик, чтобы рулить. «Тормоз» упирается ногами")
func tube_off(): g.mode = "foot"; tube.visible = false; vel = Vector3.ZERO; g.sp = 0; g.air = false; g.hero.rotation = Vector3(0, hd, 0)
func tubing(dt):
	var a = g.axis(); var x = a.x; var y = a.y; var p = hp(); var gr = grad(p.x, p.z, 0.5); var y0 = fl(p.x, p.z); var v = Vector2(vel.x, vel.z).length(); brk = 1 if (g.brake > 0 or y > 0.55) and not air else 0; var fx = vel.x / v if v > 0.4 else sin(hd); var fz = vel.z / v if v > 0.4 else cos(hd)
	if air:
		vy -= 9.81 * dt; p += Vector3(vel.x, vy, vel.z) * dt; airT += dt; var n = fl(p.x, p.z)
		if p.y <= n:
			p.y = n; air = 0; alw += randf_range(-1.6, 1.6); vy = 0; g.play("soft0", -4)
			if airT > 0.6: var b = roundi(airT * 70); earn(b); g.hint("Полёт на тюбе %.1f с: +%s" % [airT, S.money(b)])
	else:
		var k = 9.81 / (1 + gr.length_squared()); vel.x -= gr.x * k * dt; vel.z -= gr.y * k * dt; var st = x * clampf(v / 5, 0, 1) * 7.2 * dt; vel.x -= fz * st; vel.z += fx * st; var fr = minf(v, (0.42 + 0.0036 * v * v + (6.5 if brk else 0.0) + (1.3 if p.z > -46 and p.z < 90 else 0.0)) * dt); vel.x -= fx * fr; vel.z -= fz * fr
		if y < -0.4 and v < 2.6: vel.x += sin(g.yaw + PI) * 3.2 * dt; vel.z += cos(g.yaw + PI) * 3.2 * dt
		p.x += vel.x * dt; p.z += vel.z * dt; var n = fl(p.x, p.z); var dy = (n - y0) / maxf(dt, 0.001)
		if dy < lastDy - 3.6 and v > 7 and lastDy > -1.5 or p.y - n > 0.5: air = 1; airT = 0; vy = maxf(lastDy, dy) + 0.6
		else: p.y = n
		lastDy += (dy - lastDy) * clampf(dt * 18, 0, 1)
	alw += (x * 2.4 * clampf(v / 8, 0, 1) - alw * 0.55) * dt * 1.6; alb += alw * dt; g.hero.position = p + O; var o = g.hero.position
	if hit(0.55) and v > 2.5:
		var n := Vector3(g.hero.position.x - o.x, 0, g.hero.position.z - o.z).normalized(); var i = vel.dot(n)
		if i < 0: vel -= n * i * 1.55
		alw += randf_range(-3, 3); g.play("soft1", -4)
	if v > 0.5: hd = atan2(vel.x, vel.z)
	tilt(gr, Basis(Vector3.UP, alb), dt, 12); g.sp = v; puff(not air and v > 4, 0.5)
func park_sled(): sled.visible = true; sled.position = O + Vector3(-74, 0, 3.4); SL.h = PI / 2; sled.rotation = Vector3(0, SL.h, 0)
func sled_on(): g.mode = "sled"; SL.on = 1; SL.v = 0.0; SL.vx = 0.0; SL.vz = 0.0; SL.air = 0; SL.vy = 0.0; g.dist = maxf(g.dist, 5.6); g.hint("Газ справа. Джойстик рулит")
func sled_off(): g.mode = "foot"; SL.on = 0; var p = sled.position + Vector3(1.2, 0, 0).rotated(Vector3.UP, SL.h); g.hero.position = p; g.solve(); g.hero.position.y = w.floor_at(p.x, p.z); g.hero.rotation = Vector3(0, SL.h, 0); g.sp = 0; g.air = false
func sledge(dt):
	var a = g.axis(); var x = a.x; var gs = maxf(g.gas, 1.0 if a.y < -0.6 and g.inp == Vector2.ZERO else 0.0); var b = 1 if g.brake > 0 or g.hb else 0; var p = sled.position; var fx = sin(SL.h); var fz = cos(SL.h); var e = 0.9; var f = func(X, Z): return w.floor_at(X, Z)
	var gA = f.call(p.x + fx * e, p.z + fz * e); var gB = f.call(p.x - fx * e, p.z - fz * e); var gL = f.call(p.x + fz * 0.5, p.z - fx * 0.5); var gR = f.call(p.x - fz * 0.5, p.z + fx * 0.5); var sl = (gA - gB) / (2 * e); SL.st += (-x - SL.st) * (1 - exp(-dt * 8))
	if not SL.air:
		var v = SL.vx * fx + SL.vz * fz; var l = (SL.vx * fz - SL.vz * fx) * exp(-dt * 3.6); bo = bst() and en > 0.0 and gs > 0; en = clampf(en + (-dt / 8.0 if bo else dt / 6.0), 0, 1); var top = (15.0 if w.road(p.x, p.z) else 27.0) + (19.0 if bo else 0.0)
		v += (gs * (15.0 if bo else 9.4) * (1 - maxf(0, v) / top) - (12.0 if b and v > 0.4 else 3.2 if b and v > -4 else 0.0) - signf(v) * minf(absf(v) / dt, 0.75) - (0.0014 if bo else 0.0028) * v * absf(v) - 9.4 * sl / sqrt(1 + sl * sl)) * dt
		if gs == 0 and not b and absf(v) < 0.7 and absf(sl) < 0.45: v = 0.0
		SL.h -= x * dt * 1.75 * clampf(v / 5, -1, 1) / (1 + absf(v) * 0.022); SL.v = v; SL.vx = v * fx + l * fz; SL.vz = v * fz - l * fx; p.x += SL.vx * dt; p.z += SL.vz * dt; var n = w.floor_at(p.x, p.z); var dy = (n - p.y) / maxf(dt, 0.001)
		if dy < SL.vy - 3.4 and v > 7 or p.y - n > 0.6: SL.air = 1; SL.at = 0.0; SL.vy = maxf(SL.vy, dy) + 0.3
		else: p.y = n; SL.vy += (dy - SL.vy) * clampf(dt * 16, 0, 1)
	else:
		SL.at += dt; SL.vy -= 9.81 * dt; p += Vector3(SL.vx, SL.vy, SL.vz) * dt; var n = w.floor_at(p.x, p.z)
		if p.y <= n:
			p.y = n; SL.air = 0; SL.vy = 0.0; g.play("soft1", 0)
			if SL.at > 0.7: var m = roundi(SL.at * 50); earn(m); g.hint("Прыжок на снегоходе: +" + S.money(m))
	var q := Vector2(p.x, p.z); var r = w.push(q, 0.72); var z = w.bound(r[0].x, r[0].y)
	if r[1] != null or z.distance_to(q) > 0.03:
		if Vector2(SL.vx, SL.vz).length() > 5: g.play("meth0", -4); g.hint("Осторожнее, это прокат")
		SL.vx *= -0.18; SL.vz *= -0.18; p.x = z.x; p.z = z.y
	sled.position = p; var n := Vector3(-(gA - gB) / (2 * e) * fx - (gL - gR) * fz, 1, -(gA - gB) / (2 * e) * fz + (gL - gR) * fx).normalized(); if SL.air: n = n.lerp(Vector3.UP, 0.6).normalized()
	sled.quaternion = sled.quaternion.slerp((Basis(Quaternion(Vector3.UP, n)) * Basis.from_euler(Vector3(-0.05 * gs + 0.05 * b, SL.h, SL.st * clampf(SL.v / 14, -1, 1) * -0.10))).get_rotation_quaternion(), 1 - exp(-dt * 12)); hd = SL.h; vel = Vector3(SL.vx, 0, SL.vz); g.sp = absf(SL.v); g.hero.quaternion = sled.quaternion; g.hero.position = p + sled.basis * Vector3(0, 0.27, -0.32)
	puff(gs > 0 and absf(SL.v) > 1.5 and not SL.air, 1.0 if bo else 0.6)
	for z_ in skl: z_.rotation.y = lerpf(z_.rotation.y, SL.st * 0.38, 1 - exp(-dt * 9))
func pose():
	var h = g.hero; var m = g.mode; var sd = [["L", 1], ["R", -1]]
	if m == "tube" or m == "busy" and busy and busy.t == "slide":
		h.low(0.62, 0.1); for k in sd: h.ik("upperArm" + k[0], "foreArm" + k[0], "hand" + k[0], Vector3(k[1] * 0.47, 0.36, 0.06), Vector3(k[1], -0.4, -0.7)); h.ik("thigh" + k[0], "shin" + k[0], "foot" + k[0], Vector3(k[1] * 0.17, 0.34 if not brk else 0.1, 0.92 if not brk else 0.8), Vector3(k[1] * 0.3, 1, 0.2))
	elif m == "busy" and busy and busy.t == "lift": h.low(0.42); for k in sd: h.ik("thigh" + k[0], "shin" + k[0], "foot" + k[0], Vector3(k[1] * 0.14, 0.12, 0.5), Vector3(0, 0.4, 1))
	elif m == "busy" and busy and busy.t == "zip": for k in sd: h.ik("upperArm" + k[0], "foreArm" + k[0], "hand" + k[0], Vector3(k[1] * 0.1, 1.72, 0.2), Vector3(k[1] * 0.6, -1, 0.1))
	elif m == "sled": for k in sd: h.ik("upperArm" + k[0], "foreArm" + k[0], "hand" + k[0], Vector3(k[1] * 0.36 + SL.st * 0.06, 0.79, 0.41 - k[1] * SL.st * 0.10), Vector3(k[1] * 0.9, -0.7, -0.4)); h.ik("thigh" + k[0], "shin" + k[0], "foot" + k[0], Vector3(k[1] * 0.33, 0.16, 0.54), Vector3(k[1] * 0.35, 1, 0.4))
	elif m == "ski" and gear == "ski" and air and (grab > 0.05 and bst() or absf(flv) > 2.0):
		var c = 0.42 if absf(flv) > 2.0 else 0.34; h.low(c, 0.10); h.bend("spine", Vector3.RIGHT, 0.55)
		for k in sd: h.ik("thigh" + k[0], "shin" + k[0], "foot" + k[0], Vector3(k[1] * 0.13, 0.14, -0.02), Vector3(k[1] * 0.12, 0, 1)); h.ik("upperArm" + k[0], "foreArm" + k[0], "hand" + k[0], Vector3(0.20 if k[1] > 0 else -0.10, 0.22, 0.42) if k[1] < 0 or absf(flv) > 2.0 else Vector3(0.62, 1.25, 0.05), Vector3(k[1] * 0.7, -0.4, -0.6)); var q = poles[0 if k[1] > 0 else 1]; q.position = Vector3(k[1] * 0.42, 0.62, 0.15); q.basis = Basis.from_euler(Vector3(1.5, 0, k[1] * 0.2))
	elif m == "ski" and gear == "ski":
		if rest.is_empty(): for k in sd: rest[k[0]] = h.rot("foot" + k[0]); rest["p" + k[0]] = h.pos("foot" + k[0])
		var u = plp; var pk = pla * (1 - tuck); var ps = g.ease_(u / 0.12) if u < 0.12 else 1 - g.ease_((u - 0.12) / 0.40) if u < 0.52 else 0.0; var bk = 0.0 if u < 0.12 else g.ease_((u - 0.12) / 0.40) if u < 0.52 else 1 - g.ease_((u - 0.52) / 0.48); var cr = pk * sin(PI * clampf((u - 0.05) / 0.6, 0, 1)); var c = 0.10 + 0.19 * tuck + 0.05 * absf(edge) + 0.13 * cr; h.low(c, c * 0.42); var ln = 0.28 + 0.40 * tuck + 0.34 * cr; h.bend("spine", Vector3.RIGHT, ln * 0.6); h.bend("chest", Vector3.RIGHT, ln * 0.4); h.bend("head", Vector3.RIGHT, -ln * 0.72)
		for k in sd:
			var s = k[1]; h.ik("thigh" + k[0], "shin" + k[0], "foot" + k[0], Vector3(s * 0.13, rest["p" + k[0]].y + 0.05, rest["p" + k[0]].z), Vector3(s * 0.12, 0, 1)); h.keep("foot" + k[0], rest[k[0]]); var y = 0.93 - c + 0.02 * tuck + s * edge * 0.07 + pk * (0.40 * ps * (1 - bk) - 0.14 * bk); var z = 0.33 + 0.16 * tuck + pk * (0.24 * (1 - bk) - 0.62 * bk); h.ik("upperArm" + k[0], "foreArm" + k[0], "hand" + k[0], Vector3(s * (0.33 - 0.09 * tuck), y, z), Vector3(s * 0.7, -1, -0.35)); var q = poles[0 if s > 0 else 1]; q.position = Vector3(s * (0.34 - 0.09 * tuck), y - 0.02, z + 0.05); q.basis = Basis.from_euler(Vector3((0.62 + 1.02 * tuck) * (1 - pk) + pk * (-0.05 + 1.15 * bk + (0.30 if u > 0.52 else 0.0)), 0, s * (0.16 - 0.10 * tuck)))
	elif m == "ski":
		h.get_child(0).rotation.y = 1.22; var c = 0.17 + 0.13 * tuck + 0.13 * absf(edge) + (0.14 if air else 0.0); h.low(c); var bx = Basis(Vector3.UP, 1.22); h.bend("spine", bx * Vector3.RIGHT, 0.22 + 0.16 * tuck - edge * 0.16); h.bend("chest", bx * Vector3.RIGHT, 0.12 - edge * 0.16); h.bend("chest", Vector3.UP, -0.35 - edge * 0.28); h.bend("head", Vector3.UP, -0.55)
		for k in sd: var s = -k[1]; h.ik("thigh" + k[0], "shin" + k[0], "foot" + k[0], Vector3(-0.03, 0.16, -s * 0.27), Vector3(0.9, 0.2, -s * 0.35)); h.ik("upperArm" + k[0], "foreArm" + k[0], "hand" + k[0], Vector3(0.10 - edge * 0.24, 1.10 - c - s * edge * 0.16, -s * (0.54 - 0.12 * tuck)), Vector3(-0.2, -1, -s * 0.3))
	elif food: var u = fmod(food.t, 2.2); var k = g.ease_(u / 0.9) if u < 0.9 else 1.0 if u < 1.5 else 1 - g.ease_((u - 1.5) / 0.7); h.ik("upperArmR", "foreArmR", "handR", Vector3(-0.13 + 0.06 * k, 1.12 + 0.30 * k, 0.34 - 0.10 * k), Vector3(-0.6, -1, -0.2))
func step(dt):
	var on = g.bk > 0.3 or g.mode in ["ski", "tube", "sled", "busy"]
	if on: lifts(dt); people(dt); flame.scale.y = 1 + 0.16 * sin(g.T * 11) + 0.10 * sin(g.T * 17.3)
	if food: food.t += dt; if food.t > 8: food = null
	match g.mode:
		"ski": ski(dt)
		"tube": tubing(dt)
		"sled": sledge(dt)
		"busy": if busy: trip(dt)
		_: spray.emitting = false
	# ворота Межигорья открываются сами
	if absf(g.hero.position.x - O.x - B.mz.x) < 260:
		var gp = Vector2(-1734, -160); var P2 = g.cars[g.ci].o.position if g.mode == "drive" else g.hero.position; var near = Vector2(P2.x - O.x - gp.x, P2.z - O.z - gp.y).length() < (20.0 if g.mode == "drive" else 8.0); mz.k = move_toward(mz.get("k", 0.0), 1.0 if near else 0.0, dt * 0.6); w.gate = mz.k
		for i in 2: var q = mz["g%d" % i]; q.visible = true; gate_pos(q, i, gp, mz.k)
func gate_pos(q, i, gp, k): q.position = O + Vector3(-1737.2 if i == 0 else -1730.8, 1.6, -160); q.rotation.y = (1 if i == 0 else -1) * k * 1.5
func hop():
	if air or fall > 0: return
	if g.mode == "ski": chg = maxf(chg, 0.0); return
	air = 1; airT = 0; spin = 0; vy = lastDy + (4.4 if g.mode == "ski" else 3.4); g.hero.position.y += 0.05; g.play("soft0", -12)
