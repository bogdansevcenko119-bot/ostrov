extends Node3D
# капот и багажник, сугробы с лопатой и отвалом, паром, дрон, дом на колёсах
var g; var w; var S; var B; var iz
func part(n) -> MeshInstance3D: var o = MeshInstance3D.new(); o.mesh = load("res://scn/p_%s.res" % n); return o
func setup(m):
	g = m; w = g.w; S = g.S; iz = g.izm.D; ferry_init(); drone_init(); van_init(); drift_init()
# ---------- паром «Измаил-Стамбул»
var F = {"X": 262.0, "Z": 738.65, "ox": 0.0, "oz": 0.0, "s": 0, "d": 0.0, "v": 0.0, "t": 0.0, "a": 0.0, "at": 0}; var cur: Curve3D; var fo: Node3D; var ra: Node3D; var rb: Node3D; var rad
const PF := [[-4.6, 4.2, 1.6, 36.4], [-3.2, 3.2, 0.35, 37.7], [3.4, 7.1, 32.35, 33.2], [4.0, 7.1, 4.9, 8.6], [5.4, 6.25, 27.0, 32.6], [4.75, 6.6, 9.15, 27.05]]
func ferry_init():
	fo = Node3D.new(); add_child(fo); fo.add_child(part("Ferry")); ra = Node3D.new(); ra.add_child(part("Ramp")); fo.add_child(ra); rb = Node3D.new(); rb.add_child(part("Ramp")); rb.position.z = 38; rb.rotation.y = PI; fo.add_child(rb); rad = part("Radar"); rad.position = Vector3(0.7, 9.65, 17.75); fo.add_child(rad); cur = Curve3D.new(); var L = [[0, 0], [0, 45], [-60, 120], [-260, 175], [-620, 195], [-1000, 200], [-1180, 232], [-1238, 280], [-1249, 312], [-1249, 336.15]]
	for i in L.size(): var a = Vector3(L[maxi(i - 1, 0)][0], 0, L[maxi(i - 1, 0)][1]); var b = Vector3(L[mini(i + 1, L.size() - 1)][0], 0, L[mini(i + 1, L.size() - 1)][1]); var t = (b - a) / 6.0; cur.add_point(Vector3(L[i][0], 0, L[i][1]), -t, t)
	name_(); F.at = 1 if S.d.get("fat", 0) else 0
	if F.at: F.ox = -1249.0; F.oz = 336.15
	ferry_pose()
func name_(): # новое имя на бортах и рубке
	var m = fo.get_child(0); m.mesh = load("res://cab.gd").strip(m.mesh, func(v): return v.y > 0.26 and v.y < 0.93 and v.z > 16.7 and v.z < 31.3 and (v.x < -5.352 and v.x > -5.40 or v.x > 7.652 and v.x < 7.70) or v.y > 5.60 and v.y < 6.25 and absf(v.x) < 1.7 and (v.z < 15.50 and v.z > 15.3 or v.z > 20.50 and v.z < 20.7))
	for q in [[Vector3(-5.385, 0.56, 21.0), -PI / 2, 0.62, "#f2f4f2"], [Vector3(7.69, 0.56, 24.0), PI / 2, 0.62, "#f2f4f2"], [Vector3(0.6, 5.88, 15.44), PI, 0.55, "#1f4f7c"], [Vector3(0.6, 5.88, 20.56), 0.0, 0.55, "#1f4f7c"]]:
		var l := Label3D.new(); l.text = "ИЗМАИЛ-СТАМБУЛ"; l.font = g.ui.f; l.font_size = 128; l.pixel_size = q[2] / 128.0; l.modulate = Color(q[3]); l.outline_size = 0; l.shaded = true; l.double_sided = false; l.position = q[0]; l.rotation.y = q[1]; fo.add_child(l)
func ferry_pose(): fo.position = Vector3(F.X + F.ox, 0, F.Z + F.oz); ra.rotation.x = -(F.a if F.at == 0 else 1.0) * 1.15; rb.rotation.x = -(F.a if F.at == 1 else 1.0) * 1.15
func pl(x, z) -> Vector2: return Vector2(x - F.X - F.ox, z - F.Z - F.oz)
func on_deck(x, z) -> bool: var q = pl(x, z); return q.x > -5.4 and q.x < 7.7 and q.y > 0.2 and q.y < 37.9
func deck_y(x, z) -> float:
	var q = pl(x, z)
	if q.x > 5.05 and q.x < 6.6 and q.y > 27.05 and q.y < 32.4: return 2.98 * clampf((32.35 - q.y) / 5.1, 0, 1)
	return 2.98 if q.x > 4.4 and q.y > 8.8 and q.y < 27.2 and g.hero.position.y > 1.2 else 0.02
func deck_floor(x, z) -> Variant:
	var q = pl(x, z)
	if q.y < -5 or q.y > 43 or absf(q.x) > 9:
		return null
	if F.s == 0 and absf(q.x) < 3.5 and (F.at == 0 and q.y > -4.35 and q.y <= 0.2 or F.at == 1 and q.y >= 37.9 and q.y < 42.3): return 0.04
	return deck_y(x, z) if on_deck(x, z) else null
func deck_walk(p: Vector2, y) -> Variant:
	var q = pl(p.x, p.y)
	if F.s:
		if not (q.y > -1 and q.y < 39 and q.x > -7 and q.x < 9):
			return null
	if F.s == 0 and F.at == 0 and (not (p.y > 734.5 and q.x > -7 and q.x < 9 and q.y < 39) or q.y < 0.2 and absf(q.x) > 3.6): return null
	if F.s == 0 and F.at == 1 and (not (q.y < 42.1 and q.y > -1 and q.x > -7 and q.x < 9) or q.y > 37.8 and absf(q.x) > 3.6): return null
	var hi = y > 1.2
	var m = 1e9
	var b = q
	var L = PF.duplicate()
	if F.s == 0:
		L.append([-3.05, 3.05, -9.0, 0.6] if F.at == 0 else [-3.05, 3.05, 37.5, 47.0])
	for i in L.size():
		if hi and i != 5 and i != 4 or not hi and i == 5: continue
		var r = L[i]; var c = Vector2(clampf(q.x, r[0], r[1]), clampf(q.y, r[2], r[3])); var d = c.distance_to(q)
		if d < m: m = d; b = c
	return Vector2(b.x + F.X + F.ox, b.y + F.Z + F.oz)
func deck_car(p: Vector2, R) -> Variant:
	var q = pl(p.x, p.y)
	if F.s:
		if not (q.y > -2 and q.y < 40 and absf(q.x) < 10):
			return null
	if F.s == 0 and F.at == 0 and not (p.y > 734.4 - R and q.y < 40 and absf(q.x) < (4.4 if q.y < 0 else 9.0)): return null
	if F.s == 0 and F.at == 1 and not (q.y < 42.3 + R and q.y > -2 and absf(q.x) < (4.4 if q.y > 38 else 9.0)): return null
	var n = q.y < 1.9 or q.y > 36.1; var x = clampf(q.x, (-3.45 if n else -4.95) + R, (3.45 if n else 4.3) - R); var z = clampf(q.y, -99.0 if F.s == 0 and F.at == 0 else R + 0.1, 99.0 if F.s == 0 and F.at == 1 else 37.75 - R); var d = Vector2(x, z) - q; var l = d.length()
	return [p + d, Vector3(d.x / l, d.y / l, l) if l > 1e-4 else null]
func ferry(dt):
	if g.hero.position.distance_to(fo.position) < 400: rad.rotation.y += dt * 1.6
	if F.s == 0: return
	F.t += dt
	if F.s == 1:
		F.a = move_toward(F.a, 1.0, dt / 2.5)
		if F.t > 3.0: F.s = 2; F.t = 0.0
	elif F.s == 2:
		var L = cur.get_baked_length(); F.v += (minf(16.0, 0.6 + (L - F.d) * 0.16) - F.v) * (1 - exp(-dt * 0.35)); F.d = minf(L, F.d + F.v * dt); var q = cur.sample_baked(F.d if F.at == 0 else L - F.d); ferry_move(q.x, q.z)
		if F.d > L - 0.3: arrive()
	else:
		F.a = move_toward(F.a, 0.0, dt / 2.5)
		if F.a <= 0: F.s = 0; g.hint("Стамбул. Hoş geldiniz! Можно съезжать" if F.at else "Измаил. Можно съезжать")
	ferry_pose()
func arrive(): # пришли в другой порт
	F.at = 1 - F.at; ferry_move(-1249.0 if F.at else 0.0, 336.15 if F.at else 0.0); F.s = 3; F.t = 0.0; F.a = 1.0; F.v = 0.0; S.d.fat = F.at; S.save(); g.play("horn", -4, 0.35)
func ticket(): return "Билет в Измаил, 350 ₴" if F.at else "Билет в Стамбул, 350 ₴"
func buy_t():
	if g.life.pay(350):
		S.d.ftk = 1
		S.save()
		g.hint("Билет есть. Заходи или заезжай на паром и нажми «Отплыть»")
func call_ferry(): # паром на другом берегу
	g.fade(func(): F.at = 1 - F.at; ferry_move(-1249.0 if F.at else 0.0, 336.15 if F.at else 0.0); S.d.fat = F.at; S.save(); ferry_pose())
func fare() -> Array:
	if S.d.get("ftk", 0): return ["Отплыть в " + ("Измаил" if F.at else "Стамбул"), sail, 1]
	return [ticket(), buy_t, 1]
func ferry_move(x, z):
	var d = Vector3(x - F.ox, 0, z - F.oz)
	var cs = []
	for c in g.cars:
		if on_deck(c.o.position.x, c.o.position.z):
			cs.append(c)
	var h = g.hero.get_parent() == g and on_deck(g.hero.position.x, g.hero.position.z); var me = h or g.mode == "drive" and cs.has(g.cars[g.ci]); F.ox = x; F.oz = z
	for c in cs: c.o.position += d
	if h: g.hero.position += d
	if me:
		g.cam.position += d
		g.L += d
		if g.lp != null:
			g.lp += d
# ---------- сугробы
var cleared := 0; var DR = []; var sh_on = false; var du = 0.0; var shovel: Node3D; var plough: Node3D; var smat: StandardMaterial3D
const NX := 18; const NZ := 14; const LZ := 8.4
func drift_init():
	smat = StandardMaterial3D.new(); smat.albedo_texture = load("res://tex/n_snow.webp"); smat.albedo_color = Color(1.02, 1.0, 0.98); smat.normal_enabled = true; smat.normal_texture = load("res://tex/n_snow_n.webp"); smat.roughness = 0.95; smat.uv1_triplanar = true; smat.uv1_world_triplanar = true; smat.uv1_scale = Vector3.ONE * 0.35
	for q in [[-187, 426.5, -0.13, 4], [25.2, 579.5, 1.55, 4], [-123.6, 239, -0.04, 4], [78.2, 66.1, 1.57, 4.25], [-259.4, 358.2, 1.52, 4], [95.4, 411.6, -0.06, 4], [-199.1, 12.5, -0.13, 4.5], [245.5, 156.5, 0.11, 4.5]]: var p = w.mv(q[0], q[1]); if w.road(p.x, p.y): DR.append({"x": p.x, "z": p.y, "h": float(q[2]), "w": float(q[3])})
	for q in [[1, 60], [1, 170], [2, 205], [2, 640], [2, 1010], [2, 1390], [2, 1690], [3, 420], [3, 760], [3, 1330]]:
		var P = w.B.PT[q[0]]; var i = roundi(q[1] / 2.0)
		if i < P.n - 6: DR.append({"x": P.X[i] + w.OX, "z": P.Z[i] + w.OZ, "h": atan2(P.X[i + 1] - P.X[i - 1], P.Z[i + 1] - P.Z[i - 1]), "w": 4.1 if q[0] >= 2 else 4.6})
	for d in DR:
		d.got = 0
		d.t = -999.0
		d.a = -99.0
		d.on = randf() < 0.62
		d.LX = (d.w + 0.9) * 2
		d.H = PackedFloat32Array()
		d.m = MeshInstance3D.new()
		d.m.material_override = smat
		d.m.visibility_range_end = 220
		d.m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.m.position = Vector3(d.x, 0, d.z)
		d.m.rotation.y = d.h
		add_child(d.m)
		if d.on:
			drop(d)
	shovel = Node3D.new(); g.hero.add_child(shovel); shovel.visible = false; box(shovel, Vector3(0.035, 1.25, 0.035), Vector3(0, 0, 0), Color("#8a5a2c")); box(shovel, Vector3(0.42, 0.40, 0.03), Vector3(0, -0.78, 0.05), Color("#c23a2a"))
	plough = Node3D.new()
	g.cars[2].o.add_child(plough)
	plough.position = Vector3(0, 0, 2.72)
	plough.visible = S.d.get("pl", 0) > 0
	box(plough, Vector3(2.5, 0.72, 0.06), Vector3(0, 0.46, 0.16), Color("#e0b020"))
	box(plough, Vector3(2.5, 0.10, 0.10), Vector3(0, 0.10, 0.22), Color("#25282c"))
	for s in [-1, 1]:
		box(plough, Vector3(0.10, 0.10, 0.7), Vector3(s * 0.55, 0.42, -0.2), Color("#25282c"))
func box(p, s, o, c): var m = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; m.mesh = b; m.position = o; var t = StandardMaterial3D.new(); t.albedo_color = c; t.roughness = 0.55; t.metallic = 0.2; m.material_override = t; p.add_child(m)
func drop(d):
	d.H.resize((NX + 1) * (NZ + 1)); d.got = 0; d.on = true; d.V0 = 0.0; d.gy = PackedFloat32Array(); d.gy.resize(d.H.size()); var c = cos(d.h); var s = sin(d.h)
	for j in NZ + 1:
		for i in NX + 1:
			var lx = (float(i) / NX - 0.5) * d.LX; var lz = (float(j) / NZ - 0.5) * LZ; var ez = 1 - pow(absf(lz) / (LZ / 2), 2.2); var ex = smoothstep(1.0, 0.80, absf(lx) / (d.LX / 2)); var h = maxf(0, ez * (0.56 + 0.24 * sin(lx * 1.3 + d.x) * cos(lz * 0.9 + d.z)) + 0.05 * sin(lx * 5) * sin(lz * 4.3) * ez) * ex * (1 + 0.35 * sin(lx * 0.55 + d.x)) * 1.05; var k = j * (NX + 1) + i; d.H[k] = h; d.V0 += h; d.gy[k] = w.floor_at(d.x + c * lx + s * lz, d.z - s * lx + c * lz)
	lay(d)
func lay(d):
	var V = PackedVector3Array(); var N = PackedVector3Array(); var I = PackedInt32Array(); var W = NX + 1
	for j in NZ + 1:
		for i in W:
			var k = j * W + i; V.append(Vector3((float(i) / NX - 0.5) * d.LX, d.gy[k] + d.H[k] - (0.05 if d.H[k] < 0.02 else 0.0), (float(j) / NZ - 0.5) * LZ)); var a = d.H[k - 1 if i else k]; var b = d.H[k + 1 if i < NX else k]; var e = d.H[k - W if j else k]; var f = d.H[k + W if j < NZ else k]; N.append(Vector3((a - b) / (2 * d.LX / NX), 1, (e - f) / (2 * LZ / NZ)).normalized())
			if i < NX and j < NZ: I.append_array([k, k + 1, k + W, k + 1, k + W + 1, k + W])
	var A = []; A.resize(Mesh.ARRAY_MAX); A[0] = V; A[1] = N; A[Mesh.ARRAY_INDEX] = I; var m = ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); d.m.mesh = m; d.m.visible = d.on
func loc(d, x, z) -> Vector2: var X = x - d.x; var Z = z - d.z; var c = cos(d.h); var s = sin(d.h); return Vector2(((X * c - Z * s) / d.LX + 0.5) * NX, ((X * s + Z * c) / LZ + 0.5) * NZ)
func hat(d, x, z) -> float: var q = loc(d, x, z); var i = roundi(q.x); var j = roundi(q.y); return d.H[j * (NX + 1) + i] if i >= 0 and j >= 0 and i <= NX and j <= NZ else 0.0
func cut(d, x, z, R, lo, k):
	var q = loc(d, x, z); var ax = d.LX / NX; var az = LZ / NZ; var n = ceili(R / minf(ax, az)); var got = 0.0
	for j in range(maxi(0, int(q.y) - n), mini(NZ, int(q.y) + n + 1) + 1):
		for i in range(maxi(0, int(q.x) - n), mini(NX, int(q.x) + n + 1) + 1):
			var l = Vector2((i - q.x) * ax, (j - q.y) * az).length()
			if l < R: var e = j * (NX + 1) + i; var o = d.H[e]; d.H[e] = lerpf(o, minf(o, lo), k * (1 - 0.5 * l / R)); got += o - d.H[e]
	return got
func pile(d, x, z, s):
	var q = loc(d, x, z); var i = roundi(q.x); var j = roundi(q.y)
	for b in range(-1, 2):
		for a in range(-1, 2):
			if i + a < 1 or j + b < 1 or i + a >= NX or j + b >= NZ: continue
			var k = (j + b) * (NX + 1) + i + a; d.H[k] = minf(1.15, d.H[k] + s * (0.28 if a == 0 and b == 0 else 0.06 if a != 0 and b != 0 else 0.12))
const RES := [27.0, 29.0, 10.0, 29.0, 29.0, 27.0, 11.0, 30.0, 14.0]
func check(d): # свободна ли полоса посередине
	var v = 0.0; var n = 0
	for j in range(3, NZ - 2):
		for i in NX + 1:
			if absf(float(i) / NX - 0.5) * d.LX < 1.6: v += d.H[j * (NX + 1) + i]; n += 1
	if v / n < 0.13 and not d.got: d.got = 1; d.on = false; d.t = g.T; d.m.visible = false; sh_on = false; cleared += 1; S.d.m += 200; S.save(); g.play("done", -6); g.hint("Дорога расчищена, +200 ₴")
func near_drift() -> Variant:
	for d in DR:
		if not d.on: continue
		var q = loc(d, g.hero.position.x, g.hero.position.z)
		if q.x > -2.5 and q.y > -2.5 and q.x < NX + 2.5 and q.y < NZ + 2.5: return d
	return null
func slow(c, vf, dt) -> float: # сугроб держит машину и раздвигается
	if not g.opt("drift", true): return vf
	for d in DR:
		if not d.on: continue
		var p = c.o.position
		if Vector2(p.x - d.x, p.z - d.z).length() > 11:
			continue
		var jeep = g.cars.find(c) == 2; var pw = jeep and S.d.get("pl", 0) and vf > 0; var fx = sin(c.o.rotation.y); var fz = cos(c.o.rotation.y); var z0 = (2.95 if pw else 2.32) * (-1.0 if vf < 0 else 1.0); var s = 0.0
		for a in range(-2, 3): s += hat(d, p.x + fx * z0 + fz * a * 0.44, p.z + fz * z0 - fx * a * 0.44)
		s /= 5
		if s < 0.03 or absf(vf) < 0.02:
			continue
		for a in range(-2, 3):
			var o = a * (0.52 if pw else 0.44); var x = p.x + fx * z0 + fz * o; var z = p.z + fz * z0 - fx * o; var sg = signf(z0); var q = cut(d, x, z, 0.62, 0.015 if pw else 0.045, minf(1, dt * (6 + absf(vf) * 3)))
			if q < 0.02: continue
			var u = 1.0 if pw or a > 0 else -1.0; var l = 1.75 if pw else 1.35; pile(d, p.x + fx * (z0 + 0.2 * sg) + fz * u * l, p.z + fz * (z0 + 0.2 * sg) - fx * u * l, q * 0.62)
			if not pw: pile(d, x + fx * sg * 0.6, z + fz * sg * 0.6, q * 0.30)
		lay(d); check(d); g.buk.spray.emitting = true; vf = signf(vf) * maxf(0, absf(vf) - s * (2.6 if pw else RES[g.cars.find(c)]) * dt)
		if absf(vf) < 0.25 and s > 0.2 and g.T - d.a > 10: d.a = g.T; g.hint("Снег не пускает: сдай назад и разгонись или " + ("поставь отвал" if jeep else "расчисти лопатой"))
	return vf
func drifts(dt):
	var p = g.focus()
	for d in DR:
		var r = Vector2(p.x - d.x, p.z - d.z).length()
		if not d.on and g.T - d.t > 240 and r > 160 and randf() < dt / 60: drop(d)
		if d.on and r < 48 and g.T - d.a > 90 and g.mode == "drive": d.a = g.T; g.hint("Впереди замело дорогу")
	shovel.visible = sh_on
	if sh_on:
		var d = near_drift()
		if d == null or g.mode != "foot" or g.sp > 3:
			sh_on = false
			return
		du += dt
		if du > 1.0: du = 0.0; var a = g.hero.rotation.y; var h = g.hero.position; cut(d, h.x + sin(a) * 1.0, h.z + cos(a) * 1.0, 1.05, 0.0, 0.8); lay(d); check(d); g.play("st_snow%d" % (randi() % 5), -4)
# ---------- дрон
var D = {"s": "", "t": 0.0, "view": 0, "v": Vector3.ZERO, "yaw": 0.0, "ty": 0.0, "gp": -0.12, "tp": -0.12, "bat": 100.0, "spin": 0.0}; var dr: Node3D; var pr = []
func drone_init():
	dr = Node3D.new(); dr.add_child(part("Drone")); add_child(dr); dr.visible = false
	for q in iz.dp:
		if q[0].length() == 6:
			var o = part("DrProp")
			o.position = Vector3(q[1], q[2], q[3])
			dr.add_child(o)
			pr.append(o)
func drone_go(): g.mode = "drone"; D.s = "up"; D.t = 0.0; D.v = Vector3.ZERO; D.bat = 100.0; D.spin = 0.0; D.view = 1; D.yaw = g.hero.rotation.y; D.ty = D.yaw; var h = g.hero.position; dr.position = h + Vector3(sin(D.yaw), 0.06, cos(D.yaw)) * Vector3(0.9, 1, 0.9); D.home = dr.position; dr.visible = true; g.hero.shot("Tablet", 1.0, false, true); g.hint("Джойстик ведёт дрон, пальцем поворачивай камеру. «Выше» и «Ниже» справа"); g.play("latch", -10)
func drone(dt):
	D.t += dt
	D.spin = move_toward(D.spin, 0.0 if D.s == "off" else 1.0, dt)
	for i in pr.size():
		pr[i].rotation.y += (1 if i in [0, 3] else -1) * D.spin * dt * 46
	if D.s == "up" and D.t > 1.1: D.s = "fly"; D.v.y = 2.0
	if D.s == "fly" or D.s == "back":
		var a = g.axis() if D.s == "fly" else Vector2.ZERO; var x = a.x; var y = -a.y; var u = (1.0 if g.gas > 0 else 0.0) - (1.0 if g.brake > 0 else 0.0); var t = Vector3((sin(D.yaw) * y - cos(D.yaw) * x) * 14, u * 4.6, (cos(D.yaw) * y + sin(D.yaw) * x) * 14); var p = dr.position
		if D.s == "back":
			var h = Vector2(D.home.x - p.x, D.home.z - p.z); var d = h.length(); var safe = maxf(D.home.y, w.floor_at(p.x, p.z)) + 21
			if d > 1.2:
				t.y = clampf(((safe if d > 5 else p.y) - p.y) * 1.4, -3, 5); var go = minf(16, d * 1.1 + 0.4) if p.y > safe - 1.5 or d < 5 else 0.0; t.x = h.x / d * go; t.z = h.y / d * go
				if d > 2: D.ty = atan2(h.x, h.y)
			else: t = Vector3(h.x * 1.6, -clampf((p.y - D.home.y) * 0.9, 0.35, 4.5), h.y * 1.6)
			if d <= 1.2 and p.y <= D.home.y + 0.05: D.s = "off"; D.t = 0.0
		var k = 1 - exp(-dt * 2.3); var acc = (t - D.v) * k / maxf(dt, 0.001); D.v += (t - D.v) * k; p += D.v * dt; var f = w.floor_at(p.x, p.z) + 0.08
		if p.y < f: p.y = f; D.v.y = maxf(0, D.v.y)
		p.y = minf(p.y, f + 330)
		if w.solid(p.x, p.y, p.z): p = D.get("lp", p); D.v = Vector3(-D.v.x * 0.35, maxf(0, D.v.y) + 0.6, -D.v.z * 0.35); g.play("tin0", -14)
		else: D.lp = p
		dr.position = p; D.yaw += wrapf(D.ty - D.yaw, -PI, PI) * (1 - exp(-dt * 5)); D.gp += (D.tp - D.gp) * (1 - exp(-dt * 7)); var af = (acc.x * 0.55 + D.v.x * 0.32) * sin(D.yaw) + (acc.z * 0.55 + D.v.z * 0.32) * cos(D.yaw); var ar = (acc.x * 0.55 + D.v.x * 0.32) * cos(D.yaw) - (acc.z * 0.55 + D.v.z * 0.32) * sin(D.yaw); dr.rotation = Vector3(clampf(af * 0.075, -0.42, 0.42), D.yaw, clampf(-ar * 0.075, -0.42, 0.42)); D.bat = maxf(0, D.bat - dt * 0.13)
		if D.bat < 12 and D.s == "fly": D.s = "back"
	if D.s == "back" and D.t > 60: D.s = "off"
	if D.s == "off" and D.t > 1.0: dr.visible = false; D.s = ""; g.mode = "foot"; g.hero.one = null; g.first = true; g.yaw = g.hero.rotation.y + PI
func drone_cam():
	var p = dr.position; var f = Vector3(sin(D.yaw) * cos(D.gp), sin(D.gp), cos(D.yaw) * cos(D.gp))
	if D.view == 0: g.cam.position = p + Vector3(sin(D.yaw) * 0.16, -0.05, cos(D.yaw) * 0.16); g.cam.look_at(g.cam.position + f); g.cam.fov = 62; g.cam.near = 0.05
	else: var e = p - Vector3(sin(D.yaw), 0, cos(D.yaw)) * 2.4 + Vector3(0, 0.75 - D.gp * 0.8, 0); e.y = maxf(e.y, w.floor_at(e.x, e.z) + 0.3); g.cam.position = g.cam.position.lerp(e, 0.25) if not g.first else e; g.first = false; g.cam.look_at(p + f * 1.5); g.cam.fov = 55
# ---------- дом на колёсах
var V = {"x": -7.0, "z": 39.2, "h": PI / 2, "hi": -1, "gap": 0.0, "gx": 0.0, "gz": 0.0, "sp": 0.0, "spin": 0.0, "awn": 0, "in": 0, "door": 0.0, "lh": null, "y": 0.0}; var vo: Node3D; var vp = {}
const RE := [2.66, 2.76, 2.62, 2.70, 2.70, 2.72, 2.50, 2.36, 2.70]
const VI := [[0.50, 1.4, -1.5, 1.5], [-1.4, -0.28, -1.5, 0.47], [-1.4, 1.4, -3.5, -1.44], [0.40, 1.4, 1.6, 3.6], [-1.4, -0.40, 1.6, 3.6], [-0.36, 0.36, 1.84, 2.7], [1.08, 1.6, -4, 4], [-1.6, -1.08, -4, 4]]
func van_init():
	var v0 = w.mv(V.x, V.z); V.h = w.mvh(V.x, V.z, V.h); V.x = v0.x; V.z = v0.y
	var q = S.d.get("van")
	if q:
		V.x = q[0]
		V.z = q[1]
		V.h = q[2]
	vo = Node3D.new()
	add_child(vo)
	vo.rotation_order = EULER_ORDER_YXZ
	vo.add_child(part("Van"))
	for k in iz.van:
		var o = part(k)
		var p = iz.van[k]
		o.position = Vector3(p[0], p[1], p[2])
		vo.add_child(o)
		vp[k] = o
	vp.VIn.visible = false; vp.VAwn.visible = false; van_pose(1.0)
func vl(x, z) -> Vector2: var X = x - V.x; var Z = z - V.z; return Vector2(X * cos(V.h) - Z * sin(V.h), X * sin(V.h) + Z * cos(V.h))
func vw(a, b) -> Vector2: return Vector2(V.x + a * cos(V.h) + b * sin(V.h), V.z - a * sin(V.h) + b * cos(V.h))
func van_pose(k):
	var wv = w.van; w.van = null
	var s = sin(V.h)
	var c = cos(V.h)
	var f = 5.0 if V.hi >= 0 else 2.6
	var y0 = w.floor_at(V.x, V.z)
	var yf = w.floor_at(V.x + s * f, V.z + c * f)
	var yb = y0 if V.hi >= 0 else w.floor_at(V.x - s * 2.6, V.z - c * 2.6)
	var yl = w.floor_at(V.x + c * 1.05, V.z - s * 1.05)
	var yr = w.floor_at(V.x - c * 1.05, V.z + s * 1.05)
	V.y += ((yl + yr) / 2 - V.y) * k
	vo.position = Vector3(V.x, V.y, V.z)
	vo.rotation = Vector3(-atan((yf - yb) / (5.0 if V.hi >= 0 else 5.2)), V.h, atan((yl - yr) / 2.1))
	for i in 4:
		vp["VW%d" % i].rotation.x = V.spin
	w.van = wv; vp.VStep.visible = absf(V.sp) < 0.4; vp.VJack.visible = V.hi < 0; vp.VBar.visible = V.hi >= 0 and V.gap <= 0; vp.VAwn.visible = V.awn > 0; vp.VIn.visible = V["in"] > 0 or V.door > 0; vp.VDoor.rotation.y = g.ease_(V.door) * 1.75
func hook(i) -> Vector3: var o = g.cars[i].o; return Vector3(o.position.x - sin(o.rotation.y) * RE[i], o.rotation.y, o.position.z - cos(o.rotation.y) * RE[i])
func can(i) -> bool:
	if V.hi >= 0 or g.cars[i].K.has("big"): return false
	var h = hook(i); var b = vw(0, 5); var dx = b.x - h.x; var dz = b.y - h.z; return Vector2(dx, dz).length() < 6 and -(dx * sin(h.y) + dz * cos(h.y)) > -0.8 and absf(dx * cos(h.y) - dz * sin(h.y)) < 4 and absf(wrapf(h.y - V.h, -PI, PI)) < 1.15
func van_save(): S.d.van = [V.x, V.z, V.h]; S.save()
func hitch(i): var h = hook(i); var b = vw(0, 5); V.hi = i; V.gap = 1.0; V.gx = b.x - h.x; V.gz = b.y - h.z; V.awn = 0; V.lh = null; g.play("latch", -4); g.hint("Прицеп на крюке. Поворачивай шире, тормози раньше")
func free_van(): V.hi = -1; V.sp = 0.0; V.gap = 0.0; van_save(); g.play("latch", -4); g.hint("Прицеп отцеплен и стоит на опорах")
func van(dt):
	V.door = move_toward(V.door, float(V.get("dt", 0)), dt * 2.2)
	if V.get("dtt", 0.0) > 0:
		V.dtt -= dt
		if V.dtt <= 0:
			V.dt = 0
	if V.hi >= 0:
		var h = hook(V.hi); var x = h.x; var z = h.z; var ch = h.y
		if V.gap > 0: V.gap = maxf(0, V.gap - dt / 1.15); var k = V.gap * V.gap * (3 - 2 * V.gap); x += V.gx * k; z += V.gz * k
		var l = V.lh if V.lh != null else Vector2(x, z); var mx = x - l.x; var mz = z - l.y
		if V.gap > 0 or V.lh == null or mx * mx + mz * mz > 1e-9:
			var nh = atan2(x - V.x, z - V.z)
			var m = mx * sin(nh) + mz * cos(nh)
			var f = wrapf(nh - ch, -PI, PI)
			if m < 0 and V.gap <= 0:
				f *= maxf(0, 1 + m * 0.34)
			nh = ch + clampf(f, -1.2, 1.2); V.x = x - sin(nh) * 5; V.z = z - cos(nh) * 5; V.h = wrapf(nh, -PI, PI); V.lh = Vector2(x, z); V.sp += (m / maxf(dt, 0.001) - V.sp) * 0.4; V.spin += m / 0.33
			if V.gap <= 0:
				for o in [-2.35, -0.4, 1.5, 3.1]:
					var p = Vector2(V.x + sin(V.h) * o, V.z + cos(V.h) * o); var r = w.push(p, 1.16)
					if r[1] != null:
						var e = r[0] - p
						V.x += e.x
						V.z += e.y
						var n = e.x * sin(V.h) + e.y * cos(V.h)
						if absf(n) > 0.002 and n * V.sp < 0:
							var c = g.cars[V.hi]
							c.vf *= 0.15
							c.o.position += Vector3(sin(V.h) * n, 0, cos(V.h) * n)
		else: V.sp = 0.0
		van_pose(1 - exp(-dt * 14))
	elif V.door > 0 or V["in"]: van_pose(1.0)
func van_go(k):
	V.dt = 1; V.dtt = 1.3; g.play("softh0", -10); g.fade(func():
		V["in"] = k; var p = vw(-0.38, 1.06) if k else vw(-2.05, 1.06); w.van = V if k else null; g.hero.position = Vector3(p.x, w.floor_at(p.x, p.y), p.y); g.hero.rotation = Vector3(0, V.h + (PI / 2 if k else -PI / 2), 0); g.yaw = V.h + (0.12 if k else PI / 2); g.sp = 0; g.first = true; van_pose(1.0); if k: g.hint("Кухня напротив двери, стол слева, кровать справа"))
func van_push(p: Vector2, R) -> Variant:
	var q = vl(p.x, p.y)
	if absf(q.x) > 5 or absf(q.y) > 7:
		return null
	var o = q
	for b in (VI if V["in"] else [[-1.2, 1.2, -3.42, 4.18], [-0.10, 0.10, 4.1, 5.1]]):
		var h = w.box(q.x - (b[0] + b[1]) / 2, q.y - (b[2] + b[3]) / 2, (b[1] - b[0]) / 2, (b[3] - b[2]) / 2, R)
		if h != null:
			q += Vector2(h.x, h.y) * h.z
	return null if q == o else vw(q.x, q.y)
# ---------- кнопки
const RU := {"Hood": "капот", "Trunk": "багажник", "DoorFL": "дверь водителя", "DoorFR": "дверь пассажира", "DoorRL": "заднюю дверь", "DoorRR": "заднюю дверь"}
const PZ := {"Hood": Vector2(0, 2.7), "Trunk": Vector2(0, -2.8), "DoorFR": Vector2(-1.5, 0.3), "DoorRL": Vector2(1.5, -0.9), "DoorRR": Vector2(-1.5, -0.9)}
func acts() -> Array:
	var a = []; var p = g.hero.position; var foot = g.mode == "foot"
	if g.mode == "drone":
		if D.s == "fly": a.append(["Вернуть дрон", func(): D.s = "back"; D.t = 0.0, 1]); a.append(["Вид сзади" if D.view == 0 else "Вид с камеры", func(): D.view = 1 - D.view; g.first = true, 0])
		elif D.s == "back": a.append(["Сразу в руки", func(): D.s = "off"; D.t = 2.0, 0])
		return a
	if V["in"]:
		var q = vl(p.x, p.z)
		if q.x < 0.1 and q.y > 0.45 and q.y < 1.65: a.append(["Выйти", van_go.bind(0), 1])
		if q.y < -0.75: a.append(["Поспать", func(): g.fade(func(): g.nt = 0.0; g.mood(0.0); g.hint("Выспался. Утро")), 1])
		if q.y > -0.8 and q.y < 1.0 and q.x > 0.02: a.append(["Приготовить поесть", func(): g.buk.food = {"t": 0.0}; g.life.eat(60); g.play("plate0", -8); g.hint("Горячий чай и яичница"), 1])
		return a
	if g.mode == "drive":
		if on_deck(g.focus().x, g.focus().z) and F.s == 0: a.append(fare())
		if absf(g.cars[g.ci].vf) < 1.6:
			if V.hi == g.ci: a.append(["Отцепить дом", free_van, 0])
			elif can(g.ci): a.append(["Прицепить дом", hitch.bind(g.ci), 1])
	if on_deck(g.focus().x, g.focus().z) and F.s == 2 and F.d < cur.get_baked_length() - 60 and g.mode in ["foot", "drive"]: a.append(["Сразу к причалу", func(): g.fade(func(): arrive(); g.first = true), 0])
	if not foot or g.w.room != null: return a
	if on_deck(p.x, p.z) and F.s == 0: a.append(fare())
	for i in g.ist.kas.size():
		if g.ist.kas[i].distance_to(Vector2(p.x, p.z)) > 2.2: continue
		if F.s == 0 and F.at != i: a.append(["Вызвать паром сюда", call_ferry, 1])
		elif S.d.get("ftk", 0): a.append(["Билет уже есть", func(): g.hint("Паром стоит у причала"), 0])
		elif F.s == 0: a.append([ticket(), buy_t, 1])
	var q = vl(p.x, p.z)
	if (q - Vector2(-1.75, 1.07)).length() < 1.35: a.append(["Зайти в дом на колёсах", van_go.bind(1), 1])
	elif q.x < -1 and q.x > -4.4 and absf(q.y) < 3 and V.hi < 0: a.append(["Сложить навес" if V.awn else "Разложить навес", func(): V.awn = 1 - V.awn; van_pose(1.0); g.play("soft0", -8), 0])
	if (q - Vector2(0, 5)).length() < 2.6:
		if V.hi >= 0: a.append(["Отцепить дом", free_van, 1])
		else:
			for i in g.cars.size():
				if can(i):
					a.append(["Прицепить: " + g.cars[i].K.n, hitch.bind(i), 1])
					break
	var d = near_drift()
	if d != null: a.append(["Хватит копать" if sh_on else "Копать", func(): sh_on = not sh_on, 1] if S.d.get("sh", 0) else ["Нужна лопата", func(): g.hint("Лопата есть в «ТАВРИИ В» за 350 ₴ или у джипа"), 0])
	for i in g.cars.size():
		var c = g.cars[i]
		if c.o.position.distance_to(p) > 4.6:
			continue
		var l = (p - c.o.position).rotated(Vector3.UP, -c.o.rotation.y)
		if i == 2:
			if not S.d.get("sh", 0): a.append(["Взять лопату с джипа", func(): S.d.sh = 1; S.save(); g.play("tin0", -8); g.hint("Лопата у тебя. У сугроба нажми «Копать»"), 0])
			if absf(l.x) < 1.6 and l.z > 1.9: a.append(["Снять отвал" if S.d.get("pl", 0) else "Поставить отвал", func(): S.d.pl = 0 if S.d.get("pl", 0) else 1; plough.visible = S.d.pl > 0; S.save(); g.play("meth0", -8); g.hint("Отвал стоит. Теперь джип сдвигает сугробы" if S.d.pl else "Отвал снят"), 0])
		break
	return a
func sail(): S.d.ftk = 0; S.save(); F.s = 1; F.t = 0.0; F.d = 0.0; F.v = 0.0; g.play("horn", -2, 0.35); g.hint("Паром отходит. Можно выйти из машины и подняться наверх")
func step(dt):
	ferry(dt); drifts(dt); van(dt)
	if g.mode == "drone": drone(dt)
	if sh_on: shovel.position = Vector3(-0.05, 0.95 + 0.12 * sin(du * TAU), 0.55); shovel.rotation.x = -0.9 - 0.35 * sin(du * TAU)
func pose():
	if sh_on: var h = g.hero; var s = 0.12 * sin(du * TAU); h.ik("upperArmR", "foreArmR", "handR", Vector3(-0.10, 1.22 + s, 0.28), Vector3(-0.8, -1, -0.2)); h.ik("upperArmL", "foreArmL", "handL", Vector3(0.06, 0.85 + s, 0.62), Vector3(0.8, -1, 0))
