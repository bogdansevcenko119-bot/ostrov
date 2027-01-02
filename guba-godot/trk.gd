extends Node3D
# база дальнобойщиков, тягач с полуприцепом и рейсы: сцепка, дорога, разгрузка
const I := 8 # номер тягача в списке машин
const O := Vector2(-667.3, 389.2); const H0 := -0.176 # центр склада и куда смотрят ворота
const KP := 7.4; const FW := -1.62 # от тележки прицепа до шкворня; седло тягача
const DK := [-11.0, -5.5, 0.0] # ворота склада, к которым стоят прицепы
var g; var w; var S; var c; var wy := 40.0; var V := {"k": -1, "on": false, "x": 0.0, "z": 0.0, "h": 0.0, "y": 0.0, "sp": 0.0, "spin": 0.0, "lh": null, "gap": 0.0, "gx": 0.0, "gz": 0.0, "leg": 1.0, "box": true}; var T := []; var bx_: MeshInstance3D; var vs := 0.0; var nm := []; var nam := ""
static func loc(x, z) -> Vector2: var a = x - O.x; var b = z - O.y; return Vector2(a * cos(H0) - b * sin(H0), a * sin(H0) + b * cos(H0)) # вправо вдоль склада, вперёд к дороге
static func wl(a, b) -> Vector2: return Vector2(O.x + a * cos(H0) + b * sin(H0), O.y - a * sin(H0) + b * cos(H0))
static func inb(x, z) -> bool: # тут не растут деревья
	if absf(x - O.x) > 60 or absf(z - O.y) > 60: return false
	var q = loc(x, z); return absf(q.x) < 29 and q.y > -10 and q.y < 41 or absf(q.x) < 12 and q.y > 30 and q.y < 50
func setup(m):
	g = m; w = g.w; S = g.S; c = g.cars[I]; c.own = false
	wy = 38.0
	while wy < 60.0 and not w.road(wl(0, wy).x, wl(0, wy).y): wy += 0.25
	for k in w.gd.keys():
		var A = w.gd[k]; if A.any(func(e): return e[4] > 0.5 and inb(e[0], e[1]) and w.floor_at(e[0], e[1]) < 1.0): w.gd[k] = A.filter(func(e): return not (e[4] > 0.5 and inb(e[0], e[1])))
	for k in w.gs.keys():
		if w.gs[k].any(func(e): return e[2] < 1.0 and e[3] < 1.0 and inb(e[0], e[1])): w.gs[k] = w.gs[k].filter(func(e): return not (e[2] < 1.0 and e[3] < 1.0 and inb(e[0], e[1])))
	w.trk = self; c.K.drv = "r"; c.K.yr = 0.62; base()
	for i in 2:
		var o = load("res://scn/trl%d.scn" % i).instantiate(); add_child(o); o.visible = false; T.append(o)
		for s in [1, -1]: var l := Label3D.new(); l.font = g.ui.f; l.font_size = 160; l.pixel_size = 0.0075; l.outline_size = 0; l.modulate = Color("#f4f6f8"); l.shaded = true; l.double_sided = false; l.position = Vector3(s * 1.295, 2.75, 2.1); l.rotation.y = s * PI / 2; l.visibility_range_end = 160; l.visible = i == 0; o.get_node("Root").add_child(l); nm.append(l)
	bx_ = MeshInstance3D.new(); bx_.rotation.y = PI / 2; bx_.position = Vector3(0, 1.245, 2.20); T[1].add_child(bx_)
	away()
# ---------- площадка и склад
func fl(x, z) -> Variant:
	if absf(x - O.x) > 60 or absf(z - O.y) > 60: return null
	var q = loc(x, z)
	if absf(q.x) < 26.0 and q.y > 5.8 and q.y < 38.0: return 0.24
	if absf(q.x) < 9.0 and q.y >= 38.0 and q.y < wy + 0.3: return lerpf(0.02, 0.24, clampf((wy - q.y) / 2.4, 0, 1)) if wy < 59 else 0.2
	return null
func road(x, z) -> bool: return fl(x, z) != null
func quad(st, x0, z0, x1, z1, y0, y1, k):
	var P := []
	for q in [[x0, z0, y0], [x1, z0, y0], [x1, z1, y1], [x0, z1, y1]]: var p = wl(q[0], q[1]); P.append(Vector3(p.x, q[2], p.y))
	for i in [0, 1, 2, 0, 2, 3]: st.set_normal(Vector3.UP); st.set_color(Color.WHITE); st.set_uv(Vector2(P[i].x, -P[i].z) * k); st.add_vertex(P[i])
func base():
	var s = g.sal; var h := Node3D.new(); h.position = Vector3(O.x, 0.2, O.y); h.rotation.y = H0; add_child(h)
	var wall = s.mt("#c8ccd0", 0.55, 0.15); wall.albedo_texture = load("res://tex/c_met.webp"); wall.uv1_triplanar = true; wall.uv1_scale = Vector3(0.4, 0.4, 0.4); var dk = s.mt("#1c1f24", 0.5, 0.3); var bl = s.mt("#1f4f8f", 0.45, 0.2); var gl = s.mt("#0d1a24", 0.05); gl.metallic_specular = 0.9; s.glm.append(gl); s.ln = -1.0; var rb = s.mt("#15161a", 0.9); var con = s.mt("#8a8b8a", 0.9); con.albedo_texture = load("res://tex/i_con.webp"); con.uv1_triplanar = true; con.uv1_scale = Vector3(0.3, 0.3, 0.3)
	s.mk(h, [[Vector3(31, 1.3, 12), Vector3(0, 0.45, 0)]], con); s.mk(h, [[Vector3(30.8, 6.4, 11.8), Vector3(0, 4.3, 0)]], wall); s.mk(h, [[Vector3(31.2, 0.9, 12.2), Vector3(0, 7.5, 0)], [Vector3(0.35, 7.0, 12.1), Vector3(9.2, 3.6, 0.05)]], bl)
	var rib := []
	for i in 60: var x = -15.2 + i * 0.5; if x < 9.0: rib.append([Vector3(0.05, 5.9, 0.05), Vector3(x, 4.1, 5.93)])
	s.mk(h, rib, wall, false); var D := []; var R := []; var L := []
	for x in DK + [5.5]:
		D.append([Vector3(3.0, 3.4, 0.10), Vector3(x, 2.85, 5.96)]); for k in 5: L.append([Vector3(2.96, 0.03, 0.02), Vector3(x, 1.75 + k * 0.56, 6.02)])
		R.append_array([[Vector3(0.45, 3.9, 0.55), Vector3(x - 1.62, 2.95, 6.2)], [Vector3(0.45, 3.9, 0.55), Vector3(x + 1.62, 2.95, 6.2)], [Vector3(3.7, 0.5, 0.55), Vector3(x, 4.75, 6.2)], [Vector3(0.35, 0.5, 0.25), Vector3(x - 1.1, 0.95, 6.15)], [Vector3(0.35, 0.5, 0.25), Vector3(x + 1.1, 0.95, 6.15)]])
		s.txt(h, str(DK.find(x) + 1 if x in DK else 4), Vector3(x, 5.45, 6.0), 0.7)
	s.mk(h, D, s.mt("#dfe3e6", 0.5)); s.mk(h, L, s.mt("#8f979e", 0.6), false); s.mk(h, R, rb)
	s.mk(h, [[Vector3(5.6, 2.3, 0.08), Vector3(12.3, 2.2, 5.93)], [Vector3(5.6, 1.9, 0.08), Vector3(12.3, 5.2, 5.93)]], gl); var F := []
	for i in 5: F.append([Vector3(0.07, 2.3, 0.1), Vector3(9.6 + i * 1.35, 2.2, 5.97)]); F.append([Vector3(0.07, 1.9, 0.1), Vector3(9.6 + i * 1.35, 5.2, 5.97)])
	s.mk(h, F + [[Vector3(3.2, 0.18, 1.5), Vector3(12.3, 3.55, 6.6)]], dk); s.mk(h, [[Vector3(1.9, 2.25, 0.06), Vector3(12.3, 1.15, 5.98)]], s.mt("#3d5566", 0.06, 0.2, 0.25), false)
	s.txt(h, "ТРАНСПОРТ И ЛОГИСТИКА", Vector3(-4.0, 7.5, 6.13), 0.62); var n2 = s.txt(h, "ONYX CARGO", Vector3(12.3, 7.5, 6.13), 0.5); n2.name = "co"
	s.mk(h, [[Vector3(31.0, 0.14, 12.0), Vector3(0, 8.02, 0)]], load("res://gen/m/51.res"))
	var c0 = wl(0, 0); w.ob(w.gs, PackedFloat32Array([c0.x, c0.y, 15.6, 6.1, cos(H0), sin(H0), 1.0]), 2.6); w.ob(w.gb, PackedFloat32Array([c0.x, c0.y, 15.7, 6.2, cos(H0), sin(H0), -1.0, 8.2]), 0.5)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ps := SurfaceTool.new(); ps.begin(Mesh.PRIMITIVE_TRIANGLES); var k := 0.25
	quad(st, -26, 5.8, 26, 38.0, 0.245, 0.245, k); quad(st, -9, 38.0, 9, wy - 2.4, 0.245, 0.245, k); quad(st, -9, wy - 2.4, 9, wy + 0.3, 0.245, 0.02, k)
	for x in DK + [5.5]:
		for s_ in [-1.9, 1.9]: quad(ps, x + s_ - 0.06, 6.4, x + s_ + 0.06, 20.0, 0.252, 0.252, 1.0)
	for i in 5: quad(ps, 12.0 + i * 2.8, 15.0, 12.1 + i * 2.8, 20.5, 0.252, 0.252, 1.0)
	done_(st, load("res://gen/m/77.res")); done_(ps, s.mt("#d9dbdd", 0.9))
	for x in [-20, 20]:
		var q = wl(x, 24); w.C.lamps.append([q.x, q.y, 9.4]); w.ad(w.gd, q.x, q.x, q.y, q.y, 2.6, PackedFloat32Array([q.x, q.y, 0.15, 0.0, 1.0])); s.mk(h, [[Vector3(0.18, 9.4, 0.18), Vector3(x, 4.7, 24)], [Vector3(0.9, 0.16, 0.5), Vector3(x, 9.4, 24)]], dk)
	var p = wl(12.3, 8.6); g.ckp.add({"k": "trk", "t": "trk", "p": p, "n": "База ТК", "c": p, "R": 1.1}); g.menu.poi.p.append(["База дальнобойщиков", c0.x, c0.y, "car", "#e0662a", "", 0])
func done_(st, m): st.generate_tangents(); var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
# ---------- тягач и прицеп
func away(): # тягача и прицепа нет на карте
	c.own = false; c.o.visible = false; c.o.position = Vector3(-2600, -140, 60); c.vf = 0.0; c.gy = -140.0; V.k = -1; V.on = false; for o in T: o.visible = false
func truck(p: Vector2, h: float): c.own = true; c.o.visible = true; c.vf = 0.0; c.vl = 0.0; c.yaw = 0.0; c.o.position = Vector3(p.x, w.floor_at(p.x, p.y), p.y); c.o.rotation = Vector3(0, h, 0); c.gy = c.o.position.y; g.gy(c, -1.0)
func trailer(k: int, p: Vector2, h: float, full := true): # p: центр тележки
	V.merge({"k": k, "on": false, "x": p.x, "z": p.y, "h": h, "sp": 0.0, "lh": null, "gap": 0.0, "leg": 1.0, "box": full}, true); V.y = w.floor_at(p.x, p.y); for i in 2: T[i].visible = i == k
	bx_.visible = full; pose(1.0)
func name_(s): # имя компании на тенте
	nam = s; for i in 2: nm[i].text = s
	for l in nm: l.pixel_size = minf(0.0075, 8.5 / maxf(1.0, g.ui.f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 160).x))
func at(f) -> Vector2: return Vector2(V.x + sin(V.h) * f, V.z + cos(V.h) * f)
func seat() -> Vector2: return Vector2(c.o.position.x + sin(c.o.rotation.y) * FW, c.o.position.z + cos(c.o.rotation.y) * FW)
func can() -> bool: # седло под шкворнем
	if V.k < 0 or V.on or not c.own: return false
	var d = at(KP) - seat(); var h = c.o.rotation.y; return absf(d.x * cos(h) - d.y * sin(h)) < 0.9 and absf(d.x * sin(h) + d.y * cos(h)) < 0.9 and absf(wrapf(h - V.h, -PI, PI)) < 0.5
func hitch(): var d = at(KP) - seat(); V.on = true; V.gap = 1.0; V.gx = d.x; V.gz = d.y; V.lh = null; c.vf = 0.0; g.play("latch", -1, 0.7); g.play("meth0", -4); g.hint("Сцепка защёлкнулась. Опоры подняты")
func drop(): V.on = false; V.sp = 0.0; g.play("latch", -2, 0.8); g.hint("Прицеп отцеплен")
func big() -> bool: return g.mode == "drive" and g.ci == I
func pull(dt): # прицеп идёт за седлом
	V.leg = move_toward(V.leg, 0.0 if V.on else 1.0, dt * 0.7)
	if V.k < 0: return
	if V.on:
		var h = seat(); var x = h.x; var z = h.y; var ch = c.o.rotation.y
		if V.gap > 0: V.gap = maxf(0, V.gap - dt / 0.8); var k = V.gap * V.gap * (3 - 2 * V.gap); x += V.gx * k; z += V.gz * k
		var l = V.lh if V.lh != null else Vector2(x, z); var mx = x - l.x; var mz = z - l.y
		if V.gap > 0 or V.lh == null or mx * mx + mz * mz > 1e-9:
			var nh = atan2(x - V.x, z - V.z); var m = mx * sin(nh) + mz * cos(nh); var f = wrapf(nh - ch, -PI, PI)
			if m < 0 and V.gap <= 0: f *= maxf(0, 1 + m * 0.14) # помощь при движении назад
			nh = ch + clampf(f, -1.25, 1.25); V.x = x - sin(nh) * KP; V.z = z - cos(nh) * KP; V.h = wrapf(nh, -PI, PI); V.lh = Vector2(x, z); V.sp += (m / maxf(dt, 0.001) - V.sp) * 0.4; V.spin += m / 0.515
			if V.gap <= 0:
				for o in [-3.6, -1.6, 0.4, 2.4, 4.4, 6.4]:
					var p = at(o); w.thin = true; var r = w.push(p, 1.22); w.thin = false
					if r[1] == null: var q = g.urb.push(p, 1.22, 9.0, true); if q != null: r = q
					if r[1] != null:
						var e = r[0] - p; var n = e.x * sin(V.h) + e.y * cos(V.h); V.x += e.x; V.z += e.y; hits += 1
						if absf(n) > 0.002 and n * V.sp < 0:
							if absf(c.vf) > 2.0: dmg(absf(c.vf) * 0.8); g.play("meth0", -4)
							c.vf *= 0.25; c.o.position += Vector3(sin(V.h) * n, 0, cos(V.h) * n)
						elif absf(c.vf) > 1.0: c.vf -= signf(c.vf) * minf(absf(c.vf), 7.0 * dt)
		else: V.sp = 0.0
	pose(1 - exp(-dt * 12))
var hits := 0
func pose(k):
	var o = T[V.k]; var f = at(KP); var yf = w.floor_at(f.x, f.y); var yb = w.floor_at(V.x, V.z); var n = Vector2(cos(V.h), -sin(V.h)); var yl = w.floor_at(V.x + n.x, V.z + n.y); var yr = w.floor_at(V.x - n.x, V.z - n.y)
	if V.on: yf = lerpf(c.o.position.y, yf, 0.3)
	V.y += (yb - V.y) * k; o.position = Vector3(V.x, V.y, V.z); o.rotation = Vector3(-atan((yf - V.y) / KP), V.h, atan((yl - yr) / 2.0) * 0.8); var R = o.get_node("Root")
	for i in 6: R.get_node("TW%d" % i).rotation.x = V.spin
	var L = o.find_child("Legs", true, false); L.position.y = (1.0 - V.leg) * 0.34
	var far = g.cam.position.distance_to(o.position) > 42.0; R.visible = not far; o.get_node("Far").visible = far
func push(p: Vector2, R) -> Variant: # прицеп как препятствие для людей и других машин
	if V.k < 0: return null
	var X = p.x - V.x; var Z = p.y - V.z; var q = Vector2(X * cos(V.h) - Z * sin(V.h), X * sin(V.h) + Z * cos(V.h))
	if absf(q.x) > 4 or absf(q.y) > 12: return null
	var h = w.box(q.x, q.y - 2.15, 1.28, 6.8, R)
	if h == null: return null
	q += Vector2(h.x, h.y) * h.z; return Vector2(V.x + q.x * cos(V.h) + q.y * sin(V.h), V.z - q.x * sin(V.h) + q.y * cos(V.h))
# ---------- рейсы
# куда, x, z, поворот стоянки
const DEST := [["ТАВРИЯ В", -1.0, 44.0, 0.0], ["Рынок", 192.0, 469.0, 1.57], ["Морвокзал", 83.0, 673.0, 1.57], ["Вокзал", -434.0, 90.0, 0.0], ["Дельта", -275.0, 133.0, 2.88], ["Отель «Премьер»", -106.0, 563.0, 1.57], ["Автосалон", 298.0, 244.0, 0.26], ["Морской порт", -710.0, 522.0, 2.88], ["Межигорье", 1009.0, -89.0, 1.57], ["Буковель", 2556.0, 80.0, 1.57], ["Нюрбургринг", 1721.0, -1791.0, 1.57]]
# груз, тонн, прицеп (0 тент, 1 контейнер), надбавка, хрупкость, куда возят (пусто: везде)
const CARGO := [["Бытовая техника", 12, 0, 1.10, 1.5, []], ["Продукты", 18, 0, 1.0, 1.0, [0, 1, 5, 9]], ["Стройматериалы", 22, 0, 0.95, 0.5, [4, 8, 9, 3]], ["Контейнер из порта", 24, 1, 1.12, 0.6, [1, 2, 3, 4, 7, 8]], ["Мебель", 9, 0, 0.95, 1.2, [5, 4, 8, 9]], ["Мандарины", 16, 0, 1.18, 1.3, [0, 1, 9]], ["Автозапчасти", 14, 1, 1.05, 0.8, [6, 10, 4]], ["Шины и топливо для гонок", 15, 0, 1.3, 0.9, [10]], ["Лыжи и снаряжение", 7, 0, 1.2, 1.0, [9]], ["Стекло", 11, 0, 1.35, 2.4, [5, 4, 6]]]
var R = null; var DL := []; var bay: Node3D; var sv := 0.0; var back := false
func len_(d) -> float: # путь от базы до места по дорогам
	if DL.is_empty():
		for q in DEST:
			var P = g.nav.build(wl(0, 44), Vector2(q[1], q[2])); var l := 0.0
			for i in P.size() - 1: l += P[i].distance_to(P[i + 1])
			DL.append(l)
	return DL[d]
func full(d, c) -> float: return roundf((6000.0 + len_(d) * 22.0) * CARGO[c][3] / 100.0) * 100.0 # цена рейса для компании
func least(k, sh) -> float: return roundf((6000.0 + len_(5) * 22.0) * sh * k / 100.0) * 100.0
func orders(n, k, sh, salt := 0) -> Array: # предложения меняются каждые 20 минут
	var t = int(Time.get_unix_time_from_system() / 1200.0); var r := RandomNumberGenerator.new(); r.seed = hash([t, salt]); var L := []; var was := []
	for i in 40:
		if L.size() >= n: break
		var c = r.randi() % CARGO.size(); var D = CARGO[c][5]; var d = D[r.randi() % D.size()] if D.size() else r.randi() % DEST.size()
		if d in was or c == 3 and d == 7: continue
		was.append(d); var p = full(d, c) * r.randf_range(0.9, 1.25) * k; L.append({"d": d, "c": c, "pay": roundf(p * sh / 100.0) * 100.0, "nm": "%s · %s" % [DEST[d][0], CARGO[c][0]], "lim": roundf(len_(d) / 6.5 + 150.0), "sh": sh})
	return L
func orow(v, o, co, own):
	var c = CARGO[o.c]; var w_ = "контейнер" if c[2] else "тент"; var fr = "хрупкий груз" if c[4] > 1.25 else "груз не боится тряски" if c[4] < 0.7 else "обычный груз"
	g.menu.row(v, o.nm, "%s · %d т, %s · %s · %d мин · %s" % [g.nav.dist(len_(o.d)), c[1], w_, fr, ceili(o.lim / 60.0), S.money(o.pay) + (" в кассу" if own else " до налога")], [["Взять рейс", func(): take(o, co, own), true]] if R == null else [])
func take(o, co, own):
	if not g.menu.jobs.cert("ce"): g.hint("Сначала получи категорию CE на курсах в Университете"); return
	if g.mode == "drive" and g.ci == I: g.hint("Сначала выйди из тягача"); return
	R = {"o": o, "co": co, "own": own, "st": "hook", "hp": 100.0, "t": 0.0, "chk": 0, "u": 0.0, "back": false}; spawn(); g.menu.close(); g.play("coin", -6)
	g.menu.way = wl(12.3, 9.0); g.hint("Тягач и прицеп готовы на базе дальнобойщиков, метка на карте")
func spawn():
	var k = CARGO[R.o.c][2]; var x = DK[int(R.o.d) % 3]; load_(); name_(R.co); trailer(k, wl(x, 11.2), H0); truck(wl(x, 30.0), H0)
func load_(): bx_.mesh = load("res://scn/p_Container_0%d.res" % (1 + int(R.o.d) % 5))
func target() -> Array: return [wl(0, 22).x, wl(0, 22).y, H0] if R.back else [DEST[R.o.d][1], DEST[R.o.d][2], DEST[R.o.d][3]]
func info() -> String:
	if R == null: return ""
	if R.st == "hook": return "Сдай назад под прицеп" if big() else "Садись в тягач на базе"
	if R.st == "unl": return "Разгрузка: %d%%" % int(R.u * 100)
	if R.st == "done": return "Груз сдан. Возьми обратный груз или закончи смену"
	var q = target(); var d = maxf(Vector2(q[0] - V.x, q[1] - V.z).length(), g.nav.L if g.nav.tgt != null else 0.0); var l = R.o.lim - R.t; return "%s · %s · груз %d%% · %s" % ["На базу" if R.back else DEST[R.o.d][0], g.nav.dist(d), ceili(R.hp), "%d:%02d" % [int(l) / 60, int(l) % 60] if l > 0 else "опаздываешь"]
func go_(): # выехали
	R.st = "go"; R.t = 0.0; var q = target(); g.menu.way = Vector2(q[0], q[1]); mark(q); g.hint("В путь! %s, %s. Поворачивай шире: прицеп срезает угол" % ["На базу" if R.back else DEST[R.o.d][0], g.nav.dist(len_(R.o.d))])
func mark(q): # светящаяся рамка стоянки
	if bay == null:
		bay = Node3D.new(); add_child(bay); var sh = ShaderMaterial.new(); sh.shader = g.ckp.shd; sh.set_shader_parameter("c", Color("#e0862a")); sh.set_shader_parameter("H", 1.3)
		for z in [[-1.9, 0.0, 19.0, PI / 2], [1.9, 0.0, 19.0, PI / 2], [0.0, -9.5, 3.8, 0.0], [0.0, 9.5, 3.8, 0.0]]: var o := MeshInstance3D.new(); var b := QuadMesh.new(); b.size = Vector2(z[2], 1.3); o.mesh = b; o.material_override = sh; o.position = Vector3(z[0], 0.66, z[1]); o.rotation.y = z[3]; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bay.add_child(o)
	bay.visible = true; bay.position = Vector3(q[0], w.floor_at(q[0], q[1]) + 0.02, q[1]); bay.rotation.y = q[2]
func inbay() -> String: # пусто: прицеп стоит в рамке
	var q = target(); var c0 = at(2.15); var x = c0.x - q[0]; var z = c0.y - q[1]; var a = x * cos(q[2]) - z * sin(q[2]); var b = x * sin(q[2]) + z * cos(q[2]); var h = absf(sin(V.h - q[2]))
	if Vector2(a, b).length() > 30: return "far"
	if absf(b) > 4.2: var k = -x * sin(V.h) - z * cos(V.h); return "%s %d м: прицеп должен стоять в рамке" % ["Проедь вперёд" if k > 0 else "Сдай назад", ceili(absf(k))]
	if absf(a) > 1.9 or h > 0.34: return "Выровняй прицеп по рамке"
	return ""
func dmg(v): # удар портит груз
	if R == null or R.st != "go" or not V.box: return
	var k = maxf(0, v - 2.0) * CARGO[R.o.c][4] * 0.9
	if k > 0.5: R.hp = maxf(0, R.hp - k)
func pay_(): # груз сдан
	var late = R.t > R.o.lim; var k = (0.35 + 0.65 * R.hp / 100.0) * (0.8 if late else 1.0) * (1.05 if R.chk else 1.0) * (0.75 if R.back else 1.0); var v = roundf(R.o.pay * k / 10.0) * 10.0; var t = "Груз %d%%%s. " % [roundi(R.hp), ", опоздание −20%" if late else ", вовремя"]
	if R.own: var f = roundf(len_(R.o.d) * 2.6 / 10) * 10; g.menu.tk.T.earn(v - f, "Твой рейс: " + DEST[R.o.d][0]); t += "В кассу ТК %s, солярка %s" % [S.money(v - f), S.money(f)]
	else: var n = g.menu.jobs.salary(v, "Зарплата: " + R.co); t += "Зарплата на карту %s, налог %s" % [S.money(n), S.money(v - n)]
	g.menu.jobs.worked("ce"); S.d.xp += 150 + int(len_(R.o.d) / 20.0); S.save(); g.play("done", -3); g.hint(t); R.st = "done"; V.box = false; bx_.visible = false; bay.visible = false; g.menu.way = null
	if R.back: R.st = "end"
func fail(t): g.hint(t); over()
func over(): # рейс закончен, тягач забрали
	var f = func(): R = null; away(); S.d.erase("run"); S.save(); g.menu.way = null; if bay != null: bay.visible = false
	if g.mode == "drive" and g.ci == I: g.climb(-1); get_tree().create_timer(0.9).timeout.connect(f)
	else: f.call()
func acts() -> Array:
	if R == null: return []
	var a := []
	if g.mode == "drive" and g.ci == I:
		if R.st == "hook":
			if can(): a.append(["Сцепить прицеп", func(): hitch(); R.t = 0.0; R.st = "chk", 1])
			else: a.append(["Механик сцепит, 300 ₴", auto_, 0])
		if R.st == "chk": a.append(["В путь без проверки", go_, 0])
		if R.st == "go":
			var s = inbay()
			if s == "" and absf(c.vf) < 0.5: a.append(["Сдать груз", func(): R.st = "unl"; R.u = 0.0; g.play("meth0", -4), 1])
		if R.st == "done" and not R.back: a.append(["Обратный груз: %s" % S.money(roundf(R.o.pay * 0.75 / 100) * 100), func(): R.back = true; R.st = "load"; R.u = 0.0, 1])
		if R.st in ["done", "end"]: a.append(["Закончить смену", over, 1 if R.st == "end" else 0])
	elif g.mode == "foot" and V.on and R.st == "chk":
		var h = at(KP)
		if Vector2(g.hero.position.x - h.x, g.hero.position.z - h.y).length() < 3.6: a.append(["Проверить замок и шланги", func(): g.hero.shot("Reach"); g.play("latch", -4); R.chk = 1; S.d.xp += 20; g.hint("Сцепка в порядке, свет и воздух подключены. За рейс доплатят 5%"); go_(), 1])
	return a
func auto_():
	if not g.menu.bank.cash_pay(300, "Механик на базе"): g.hint("Не хватает 300 ₴"); return
	g.fade(func(): var h = V.h; var p = at(KP); c.o.position = Vector3(p.x - sin(h) * FW, 0, p.y - cos(h) * FW); c.o.rotation = Vector3(0, h, 0); c.vf = 0.0; c.vl = 0.0; c.gy = w.floor_at(p.x, p.y); g.gy(c, -1.0); hitch(); R.t = 0.0; R.st = "chk"; g.first = true)
var tip := 0.0
func step(dt):
	pull(dt)
	if R == null: return
	tip -= dt
	if R.st == "hook" and big() and tip < 0 and not can(): tip = 9.0; g.hint("Включи заднюю и подай назад по прямой: седло должно зайти под прицеп")
	if R.st == "chk" and big() and tip < 0: tip = 12.0; g.hint("Выйди и проверь сцепку: доплатят 5%. Или поезжай сразу")
	if R.st == "go":
		R.t += dt
		if absf(c.vf) < 1.2 and tip < 0:
			var s = inbay()
			if s != "" and s != "far": tip = 5.0; g.hint(s)
		if R.hp <= 0.5: fail("Груз уничтожен, рейс сорван")
	if R != null and R.st in ["unl", "load"]:
		c.vf = 0.0; R.u += dt / 7.0
		if R.u >= 1:
			if R.st == "unl": pay_()
			else: R.o = R.o.duplicate(); R.hp = 100.0; V.box = true; bx_.visible = V.k == 1; R.chk = 0; go_()
	if R != null and R.st in ["done", "end"] and g.mode == "foot" and Vector2(g.hero.position.x - c.o.position.x, g.hero.position.z - c.o.position.z).length() > 110: over()
	sv -= dt
	if sv < 0 and R != null and R.st != "unl" and R.st != "load": sv = 12.0; S.d.run = {"R": R, "t": [c.o.position.x, c.o.position.z, c.o.rotation.y], "v": [V.x, V.z, V.h, V.on, V.k, V.box]}
func back_(): # рейс, не законченный в прошлый раз
	var q = S.d.get("run"); if q == null: return
	R = q.R; R.o.c = int(R.o.c); R.o.d = int(R.o.d); load_(); name_(R.co); trailer(int(q.v[4]), Vector2(q.v[0], q.v[1]), q.v[2], q.v[5]); truck(Vector2(q.t[0], q.t[1]), q.t[2]); V.on = q.v[3]; V.leg = 0.0 if V.on else 1.0
	if R.st == "go": var z = target(); mark(z); g.menu.way = Vector2(z[0], z[1])
