extends Node3D
# Нюрбургринг: дорога с тоннелем от «Таврии», покрытие, стены, круг на время с призраком и гонка с соперниками
var g; var w; var S; var D; var B: PackedByteArray; var R; var Q := []; var H := {}; var ln := PackedVector3Array(); var len_ := 0.0; var on := false; var last := 0; var NX := 0; var NZ := 0; var X0 := 0.0; var Z0 := 0.0; var mini := PackedVector2Array(); var rmap := PackedVector2Array(); var vs := []
func setup(m):
	g = m; w = g.w; S = g.S; D = JSON.parse_string(FileAccess.get_file_as_string("res://data/nur.json")); B = FileAccess.get_file_as_bytes("res://data/nur.bin"); X0 = D.x0; Z0 = D.z0; NX = int(D.nx); NZ = int(D.nz)
	for i in D.road.size():
		var q = D.road[i]; Q.append(Vector3(q[0], q[1], q[2])); var k := Vector2i(floori(q[0] / 24), floori(q[2] / 24)); rmap.append(Vector2(q[0], q[2]))
		for a in range(-1, 2):
			for b in range(-1, 2):
				var e = k + Vector2i(a, b)
				if not H.has(e): H[e] = []
				H[e].append(i)
	for i in D.line.size():
		var q = D.line[i]; ln.append(Vector3(q[0], q[1], q[2]))
		if i % 3 == 0: mini.append(Vector2(q[0], q[2]))
	mini.append(mini[0]); len_ = ln.size() * 5.0; R = load("res://scn/nur.scn").instantiate(); add_child(R)
	for o in R.get_children(): # вдали мелочь не рисуется
		var c = String(o.name)[0]
		if c == "b": o.visibility_range_end = 900.0
		elif c in ["m", "p", "l", "d"]: o.visibility_range_end = 420.0
		elif c in ["t", "e", "r"]: o.visibility_range_end = 700.0
	for o in g.outs[0].find_children("*", "MultiMeshInstance3D", true, false) + g.outs[1].find_children("*", "MultiMeshInstance3D", true, false): # кусты и деревья не растут на новой дороге
		var mm = o.multimesh; var T = o.global_transform if o.is_inside_tree() else o.transform
		for i in mm.instance_count:
			var t = mm.get_instance_transform(i); var q = T * t.origin
			if q.z < -214 and q.z > -640 and q.x > -20 and q.x < 110:
				var c = conn(q.x, q.z)
				if c != null and absf(c[0]) < 9 or q.z < -300: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), t.origin - Vector3(0, 50, 0)))
			elif q.x > 276 and q.x < 775 and q.z > 560 and q.z < 770 and g.prt.grow_(q.x, q.z): mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), t.origin - Vector3(0, 50, 0)))
	prof(); w.nur = self; var A = g.nav.A; var i0 = A.get_closest_point(Vector2(11, -196)); var id = 900000
	for i in range(0, Q.size(), 6): A.add_point(id, Vector2(Q[i].x, Q[i].z)); A.connect_points(i0, id); i0 = id; id += 1
	var f0 = id
	for i in range(0, ln.size(), 5):
		A.add_point(id, Vector2(ln[i].x, ln[i].z))
		if i: A.connect_points(id - 1, id)
		id += 1
	A.connect_points(id - 1, f0); var e = Vector2(Q[-1].x, Q[-1].z); var bi = f0
	for i in range(f0, id): if A.get_point_position(i).distance_to(e) < A.get_point_position(bi).distance_to(e): bi = i
	A.connect_points(i0, bi); g.menu.poi.p.append(["Нюрбургринг", ln[4].x, ln[4].z, "star", "#e53935", "Нюрбургринг", 0]); gh_load()
# ---------- покрытие
func conn(x, z): # дорога и тоннель: [вбок, высота, номер]
	var L = H.get(Vector2i(floori(x / 24), floori(z / 24)))
	if L == null: return null
	var b = 1e9; var j = 0
	for i in L:
		var d = (Q[i].x - x) * (Q[i].x - x) + (Q[i].z - z) * (Q[i].z - z)
		if d < b: b = d; j = i
	var a = maxi(j - 1, 0); var c = mini(j + 1, Q.size() - 1); var p := Vector2(x, z); var A0 := Vector2(Q[a].x, Q[a].z); var C0 := Vector2(Q[c].x, Q[c].z); var M0 := Vector2(Q[j].x, Q[j].z); var s0 = a; var e = A0; var f = M0
	if (p - M0).dot(C0 - A0) > 0 and j < Q.size() - 1: s0 = j; e = M0; f = C0
	elif j == 0: s0 = 0; e = M0; f = C0
	var t: Vector2 = f - e; var l = t.length(); t /= l; var u = (p - e).dot(t); var y = lerpf(Q[s0].y, Q[mini(s0 + 1, Q.size() - 1)].y, clampf(u / l, 0, 1)); return [(p - e).dot(Vector2(-t.y, t.x)), y, s0 + clampf(u / l, 0, 1), t]
func ing(x, z) -> bool: return x > X0 + 1 and x < X0 + NX - 2 and z > Z0 + 1 and z < Z0 + NZ - 2
func at(x, z) -> int: return (int(z - Z0) * NX + int(x - X0)) * 4
func hgt(x, z) -> float:
	var u = x - X0; var v = z - Z0; var i = int(u); var j = int(v); var a = u - i; var b = v - j; var o = (j * NX + i) * 4; var p = o + NX * 4; return lerpf(lerpf(B.decode_u16(o), B.decode_u16(o + 4), a), lerpf(B.decode_u16(p), B.decode_u16(p + 4), a), b) / 100.0 - 20.0
func has(x, z) -> bool:
	if z > -200: return false
	if ing(x, z): return true
	var c = conn(x, z); return c != null and absf(c[0]) < 12.0
func fl(x, z) -> Variant:
	var c = conn(x, z); var a = ing(x, z)
	if c != null and absf(c[0]) < 8.0 and c[2] < Q.size() - 1.05:
		if a: var h = hgt(x, z); return lerpf(lerpf(c[1], h, smoothstep(Q.size() - 16.0, Q.size() - 11.0, c[2])), h, smoothstep(5.9, 8.0, absf(c[0])))
		return c[1]
	return hgt(x, z) if a else null
func kind(x, z) -> int: # 0 трава, 1 асфальт, 2 гравий
	var c = conn(x, z)
	if c != null and absf(c[0]) < 6.2: return 1
	return B[at(x, z) + 2] if ing(x, z) else 0
func sd(x, z) -> float: return (B[at(x, z) + 3] - 100) / 10.0
func push(p: Vector2, r: float) -> Variant: # отбойники и дома: [точка, удар]
	var c = conn(p.x, p.y)
	if c != null and absf(c[0]) < 14.0 and c[2] > 2.0 and c[2] < Q.size() - 18 and (not ing(p.x, p.y) or absf(c[0]) < 9.5):
		var m = (6.35 if c[2] < D.t0 or c[2] > D.t1 else 5.95) - r
		if absf(c[0]) <= m: return null
		var n = Vector2(-c[3].y, c[3].x) * -signf(c[0]); var d = absf(c[0]) - m; return [p + n * d, Vector3(n.x, n.y, d)]
	if c != null and absf(c[0]) < 4.8 and c[2] >= Q.size() - 18 and c[2] < Q.size() - 1.2: return null # въезд на трассу открыт
	if not ing(p.x, p.y): return null
	var s = sd(p.x, p.y)
	if s >= r: return null
	var n := Vector2(sd(p.x + 1, p.y) - sd(p.x - 1, p.y), sd(p.x, p.y + 1) - sd(p.x, p.y - 1))
	if n.length() < 0.05: return null
	n = n.normalized(); var d = r - s; return [p + n * d, Vector3(n.x, n.y, d)]
func solid(x, y, z) -> bool:
	var c = conn(x, z)
	if c != null and c[2] > D.t0 and c[2] < D.t1 and absf(c[0]) < 14: return absf(c[0]) > 6.2 or y > c[1] + 6.0
	return false
func tun(x, z) -> bool: var c = conn(x, z); return c != null and absf(c[0]) < 8 and c[2] > D.t0 + 2 and c[2] < D.t1 - 2
# ---------- круг
var rc = null; var hold := false; var cnt := 0.0; var riv := []; var gst: Node3D; var gh := []; var rec := []; var vmax := PackedFloat32Array(); var fin := ""; var ft := 0.0
func prof(): # скорость соперников по кривизне
	var n = ln.size(); vmax.resize(n)
	for i in n: var a = ln[posmod(i - 3, n)]; var b = ln[i]; var c = ln[(i + 3) % n]; var u := Vector2(b.x - a.x, b.z - a.z); var v := Vector2(c.x - b.x, c.z - b.z); var k = absf(u.angle_to(v)) / maxf(1.0, (u.length() + v.length()) / 2); vmax[i] = minf(82.0, sqrt(10.2 / maxf(k, 0.0004)))
	for z in 2:
		for i in range(n - 1, -1, -1): vmax[i] = minf(vmax[i], sqrt(pow(vmax[(i + 1) % n], 2) + 2 * 9.5 * 5.0))
func near(p, j, r := 14) -> int:
	var b = 1e9; var k = j; var n = ln.size()
	for i in range(j - r, j + r + 1):
		var q = ln[posmod(i, n)]; var d = (q.x - p.x) * (q.x - p.x) + (q.z - p.z) * (q.z - p.z)
		if d < b: b = d; k = i
	return k
func sp(i) -> Vector3: return ln[posmod(i, ln.size())]
func dirs(i) -> Vector3: var d = sp(i + 1) - sp(i - 1); d.y = 0; return d.normalized()
func place(c, i, x): var p = sp(i); var d = dirs(i); var s = Vector3(-d.z, 0, d.x); p += s * x; c.o.position = Vector3(p.x, w.floor_at(p.x, p.z), p.z); c.o.rotation.y = atan2(d.x, d.z); c.vf = 0.0; c.vl = 0.0; c.yaw = 0.0; c.sang = 0.0; g.gy(c, -1.0); g.first = true; g.yaw = c.o.rotation.y + PI
func begin(k):
	g.fade(func():
		clear(); var c = g.cars[g.ci]; place(c, -3 if k == "time" else -9, -2.2); rc = {"k": k, "lap": 0, "n": 9999 if k == "time" else 3, "t": 0.0, "i": near(c.o.position, -3 if k == "time" else -9, 6), "best": 0.0, "last": 0.0, "off": 0.0, "pos": 6, "ok": true}; hold = true; cnt = 4.2; fin = ""; rec = []
		if k != "time":
			var U = [0, 1, 3, 4, 5, 6, 7].filter(func(q): return q != g.ci and q < g.cars.size())
			for z in 5: riv.append(rival(U[z % U.size()], -7 + z * 2, 2.2 if z % 2 == 0 else -2.2, 0.86 + z * 0.035)))
func body(i, tint = null) -> Node3D:
	var n := Node3D.new(); add_child(n); var o := MeshInstance3D.new(); o.mesh = g.cars[i].N.Far.mesh; n.add_child(o)
	if tint == null:
		for s in o.mesh.get_surface_count(): o.set_surface_override_material(s, g.cars[i].N.Far.get_surface_override_material(s))
		if g.cars[i].N.Far.material_override: o.material_override = g.cars[i].N.Far.material_override
	else: var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = tint; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
func rival(i, at_, x, sk) -> Dictionary: return {"o": body(i), "u": at_ * 5.0, "x": x, "tx": x, "v": 0.0, "sk": sk, "lap": 0, "done": false, "top": g.cars[i].K.top, "a": g.cars[i].K.acc, "p": Vector2.ZERO}
func clear():
	for r in riv: r.o.queue_free()
	riv.clear(); rc = null; hold = false
	if gst: gst.queue_free(); gst = null
func stop(t := ""):
	clear()
	if t != "": g.hint(t)
func gh_load():
	var f = FileAccess.open("user://ghost.dat", FileAccess.READ)
	if f:
		var v = f.get_var()
		if v is Array: gh = v
func fmt(t) -> String: return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]
func mybest() -> float: return float(S.d.get("nb", 0.0))
func lap(c):
	var t = rc.t; rc.last = t; rc.lap += 1
	if rc.lap > 1 or rc.k == "time" and rc.lap >= 1:
		if rc.ok and rc.lap > 1:
			if rc.best == 0 or t < rc.best: rc.best = t
			if mybest() == 0 or t < mybest():
				S.d.nb = snappedf(t, 0.01); S.save(); gh = [g.ci, rec.duplicate()]; var f = FileAccess.open("user://ghost.dat", FileAccess.WRITE); f.store_var(gh); f.close(); g.buk.earn(5000); g.play("done", -4); g.hint("Новый рекорд круга: %s, +5 000 ₴" % fmt(t))
			else: g.play("coin", -6); g.hint("Круг: %s, рекорд %s" % [fmt(t), fmt(mybest())])
		elif rc.lap > 1: g.hint("Круг с выездом за пределы: %s, в рекорд не идёт" % fmt(t))
	rc.t = 0.0; rc.ok = true; rec = []
	if rc.k == "time" and gh.size() == 2 and gh[1].size() > 20:
		if gst: gst.queue_free()
		gst = body(int(gh[0]) if int(gh[0]) < g.cars.size() else 0, Color(0.45, 0.75, 1.0, 0.28))
	if rc.k != "time" and rc.lap > rc.n:
		var P = rc.pos; var m = [0, 25000, 15000, 9000, 5000, 3000, 1500][P]; var t2 = rc.best; stop(); g.buk.earn(m); g.play("done", -2); fin = "Финиш: %d место" % P; ft = 7.0; g.hint("%d место, +%s. Лучший круг %s" % [P, S.money(m), fmt(t2)])
func step(dt):
	var cp = g.cam.position; on = w.nz(cp.x, cp.z); visible = on or cp.z < 350 and absf(cp.x) < 700; ft = maxf(0, ft - dt)
	var c = g.cars[g.ci]; var p = c.o.position; var n = ln.size()
	for r in riv: run(r, dt, c)
	if rc == null: return
	if g.mode != "drive" and g.mode != "seq" or not w.nz(p.x, p.z): stop("Заезд прерван"); return
	if hold:
		var o = int(ceil(cnt)); cnt -= dt
		if int(ceil(cnt)) != o and cnt < 3.0: g.play("ui" if cnt > 0 else "horn", -2, 1.0 if cnt > 0 else 1.4)
		if cnt <= 0: hold = false
		return
	var i0 = rc.i; rc.i = near(p, rc.i); var q = sp(rc.i); var d = Vector2(q.x - p.x, q.z - p.z).length(); rc.t += dt
	if floori(float(rc.i) / n) > floori(float(i0) / n): lap(c)
	if rc == null: return
	if d > 14.0 and kind(p.x, p.z) != 1: rc.ok = false; rc.off += dt
	else: rc.off = maxf(0, rc.off - dt)
	if d > 90: stop("Ты уехал с трассы, заезд остановлен"); return
	if rec.size() * 0.1 < rc.t and rec.size() < 6000: rec.append([snappedf(p.x, .01), snappedf(p.y, .01), snappedf(p.z, .01), snappedf(c.o.rotation.y, .001)])
	if gst != null:
		var k = rc.t * 10.0; var a = int(k); gst.visible = a + 1 < gh[1].size()
		if gst.visible: var A0 = gh[1][a]; var B0 = gh[1][a + 1]; gst.position = Vector3(A0[0], A0[1], A0[2]).lerp(Vector3(B0[0], B0[1], B0[2]), k - a); gst.rotation.y = lerp_angle(A0[3], B0[3], k - a)
	if rc.k != "time": # место: по пройденному пути
		rc.pos = 1
		for r in riv: if r.u / 5.0 > rc.i: rc.pos += 1
func run(r, dt, me): # соперник едет по траектории
	if hold: r.v = 0.0
	else:
		var i = int(r.u / 5.0); var ease = lerpf(0.82, 1.03, float(g.opt("nd", 0.5))); var t = minf(vmax[posmod(i + 2, ln.size())] * r.sk * ease, r.top * 0.95); var gap = (rc.i * 5.0 - r.u) if rc != null else 0.0
		t *= clampf(1.0 + gap / 900.0, 0.93, 1.07) # не отрываются совсем и не липнут
		for o in riv + [{"u": rc.i * 5.0 if rc else -1e9, "x": lat(me.o.position), "v": me.vf}]:
			if o.u > r.u + 0.5 and o.u - r.u < 14 and absf(o.x - r.x) < 2.3:
				if o.u - r.u < 8: t = minf(t, maxf(0.0, o.v - 1.0))
				r.tx = clampf(o.x + (2.7 if o.x < 0 else -2.7), -3.2, 3.2)
		r.v = move_toward(r.v, t, dt * (r.a * 1.15 * (1.0 - r.v / (r.top * 1.05)) if t > r.v else 13.0)); r.u += r.v * dt
		if randf() < dt * 0.15: r.tx = randf_range(-2.4, 2.4)
	r.x = move_toward(r.x, r.tx, dt * minf(1.8, r.v * 0.12)); var k = r.u / 5.0; var i2 = floori(k); var a = sp(i2).lerp(sp(i2 + 1), k - i2); var d = dirs(i2).lerp(dirs(i2 + 1), k - i2).normalized(); a += Vector3(-d.z, 0, d.x) * r.x; r.p = Vector2(a.x, a.z); var f = a + d * 1.4; var b = a - d * 1.4; var y1 = hgt(f.x, f.z); var y2 = hgt(b.x, b.z); r.o.position = Vector3(a.x, (y1 + y2) / 2, a.z); r.o.rotation = Vector3(-atan2(y1 - y2, 2.8), atan2(d.x, d.z), 0); r.o.visible = g.cam.position.distance_to(a) < 700
func lat(p) -> float:
	if rc == null: return 0.0
	var q = sp(rc.i); var d = dirs(rc.i); return (p.x - q.x) * -d.z + (p.z - q.z) * d.x
func bump(p: Vector2, r) -> Variant: # удар о соперника
	for q in riv:
		if q.p.distance_to(p) > 5: continue
		var d = dirs(int(q.u / 5.0))
		for o in [1.5, 0.0, -1.5]:
			var e = p - (q.p + Vector2(d.x, d.z) * o); var l = e.length()
			if l < r + 0.93 and l > 1e-4: e /= l; return [p + e * (r + 0.93 - l), Vector3(e.x, e.y, r + 0.93 - l)]
	return null
func acts() -> Array:
	var a := []
	if g.mode != "drive": return a
	var c = g.cars[g.ci]; var p = c.o.position
	if rc != null: return [["Закончить заезд", stop.bind("Заезд окончен"), 0]] if absf(c.vf) < 4 or rc.k == "time" and rc.lap > 1 else a
	if not ing(p.x, p.z) or absf(c.vf) > 6: return a
	return [["Круг на время", begin.bind("time"), 1], ["Гонка: 3 круга, 5 соперников", begin.bind("race"), 1], ["Обратно к «Таврии»", func(): g.fade(func(): c.o.position = Vector3(11, 0, -120); c.o.rotation.y = 0.0; c.vf = 0.0; g.gy(c, -1.0); g.first = true; g.yaw = PI), 0]]
func draw(u): # табло
	if ft > 0 and fin != "": u.txt(fin, Vector2(u.R.size.x / 2, 170), 44, u.AM, 1)
	if rc == null: return
	var x = u.R.size.x / 2; var W = 300.0; u.R.draw_style_box(u.sb.h, Rect2(x - W / 2, 8, W, 58))
	if hold:
		u.txt("Приготовься", Vector2(x, 44), 20, Color.WHITE, 1); var k = int(ceil(cnt))
		for i in 3: u.R.draw_circle(Vector2(x - 60 + i * 60, 130), 24, Color("#ff3b30") if k <= 3 - i else Color(0.1, 0.1, 0.12, 0.8), true, -1, true)
		return
	u.txt(fmt(rc.t), Vector2(x, 34), 24, Color.WHITE if rc.ok else Color("#ff8a7a"), 1)
	var s = ("Рекорд " + (fmt(mybest()) if mybest() > 0 else "ещё нет") + (" · прошлый " + fmt(rc.last) if rc.last > 0 and rc.lap > 1 else "")) if rc.k == "time" else "Круг %d из %d · место %d из 6" % [maxi(1, rc.lap), rc.n, rc.pos]; u.txt(s, Vector2(x, 56), 13, Color(1, 1, 1, 0.8), 1, u.fm)
