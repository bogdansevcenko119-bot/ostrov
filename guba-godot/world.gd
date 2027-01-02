extends RefCounted
# столкновения и высота земли: те же правила, что в браузерной игре
const GS := 24.0
var C; var fl: PackedByteArray; var x0; var z0; var W; var H
var gs := {}; var gb := {}; var gd := {}; var bank := []
const OX := 2742.0
const OZ := 39.5
var hg := []; var B; var rp := {}
func _init():
	C = JSON.parse_string(FileAccess.get_file_as_string("res://data/col.json")); fl = FileAccess.get_file_as_bytes("res://data/floor.bin")
	x0 = float(C.floor.x0); z0 = float(C.floor.z0); W = int(C.floor.w); H = int(C.floor.h)
	for q in C.s: ob(gs, PackedFloat32Array([q[0], q[1], q[2], q[3], q[4], q[5], 1.0 if q.size() > 6 and q[6] else 0.0]), 2.6)
	for q in C.b: ob(gb, PackedFloat32Array(q.slice(0, 8)), 0.5)
	for q in C.stat: ad(gd, q[0], q[1], q[2], q[3], 2.6, PackedFloat32Array([q[0], q[1], q[2], q[3], 0.0]))
	for q in C.discs: ad(gd, q[0] - q[2], q[0] + q[2], q[1] - q[2], q[1] + q[2], 2.6, PackedFloat32Array([q[0], q[1], q[2], 0.0, 1.0]))
	for q in C.lamps: ad(gd, q[0], q[0], q[1], q[1], 2.6, PackedFloat32Array([q[0], q[1], 0.16, 0.0, 1.0]))
	for q in C.bank: bank.append(PackedFloat32Array(q))
	var q2 = JSON.parse_string(FileAccess.get_file_as_string("res://data/colb.json"))
	for q in q2.s:
		var r := PackedFloat32Array([q[0], q[1], q[2], q[3], q[4], q[5], q[6]]); ob(gs, r, 2.6)
		if q[6] > 0.5 and q[2] > 0.8 and q[3] > 0.8: var h = -1.0; hb.append([r, h])
	for q in q2.d: ad(gd, q[0] - q[2], q[0] + q[2], q[1] - q[2], q[1] + q[2], 2.6, PackedFloat32Array([q[0], q[1], q[2], 0.0, 1.0]))
	for q in q2.lamps: ad(gd, q[0], q[0], q[1], q[1], 2.6, PackedFloat32Array([q[0], q[1], 0.16, 0.0, 1.0])); C.lamps.append(q)
	for i in 3:
		var f = q2.floor[i]; hg.append([float(f[0]), float(f[1]), int(f[2]), int(f[3]), float(f[4]), FileAccess.get_file_as_bytes("res://data/h%d.bin" % i)])
	hg.reverse()
	for e in hb: var y = floor_at(e[0][0], e[0][1]); ob(gb, PackedFloat32Array([e[0][0], e[0][1], e[0][2], e[0][3], e[0][4], e[0][5], y - 3.0, y + 7.0]), 0.5)
	B = JSON.parse_string(FileAccess.get_file_as_string("res://data/buk.json"))
	for k in B.PT.size():
		var P = B.PT[k]
		for i in int(P.n):
			var c := Vector2i(floori((P.X[i] + OX) / 16.0), floori((P.Z[i] + OZ) / 16.0))
			if not rp.has(c): rp[c] = []
			rp[c].append(Vector4(P.X[i] + OX, P.Z[i] + OZ, k, i))
var hb := []
# ближайшая точка трассы: [расстояние, дорога, номер точки]
func near_road(x, z):
	var b := 1e9; var r = null; var ci := floori(x / 16.0); var cj := floori(z / 16.0)
	for i in range(ci - 1, ci + 2):
		for j in range(cj - 1, cj + 2):
			for q in rp.get(Vector2i(i, j), []):
				var d = (q.x - x) * (q.x - x) + (q.y - z) * (q.y - z)
				if d < b: b = d; r = q
	return [sqrt(b), int(r.z), int(r.w)] if r != null else null
func buk_floor(x, z) -> float:
	var X = x - OX; var Z = z - OZ
	for g in hg:
		var u = (X - g[0]) / g[4]; var v = (Z - g[1]) / g[4]
		if u < 0 or v < 0 or u >= g[2] - 1 or v >= g[3] - 1: continue
		var i := int(u); var j := int(v); var a = u - i; var b = v - j; var d: PackedByteArray = g[5]; var o = (j * g[2] + i) * 2; var p = o + g[2] * 2
		return lerpf(lerpf(d.decode_u16(o), d.decode_u16(o + 2), a), lerpf(d.decode_u16(p), d.decode_u16(p + 2), a), b) / 100.0 - 20.0
	return 0.0
func bound(x, z) -> Vector2:
	if room != null: return Vector2(x, z)
	if nur != null and z < -200.0 and nur.has(x, z): return Vector2(x, z)
	if ext != null and z > 734.0 and x < 340.0 and ext.deck_floor(x, z) != null: return Vector2(x, z)
	if z > 900.0 and x < 441.0: return Vector2(x, z)
	if port != null and x < -575.0:
		var q = port.bnd(x, z)
		if q != null: return q
	if x < 441.0: return Vector2(maxf(x, -590), clampf(z, -245, 734.6))
	var X = x - OX; var Z = z - OZ
	if absf(Z - 16.5) < 170: X = minf(X, 372)
	else: X = minf(X, 372) if X < -400 else clampf(X, -372, 372)
	Z = clampf(Z, -372, 330) if X < -372 else clampf(Z, -900, 604)
	return Vector2(X + OX, Z + OZ)
func ob(g, r, m):
	var ex = absf(r[2] * r[4]) + absf(r[3] * r[5]); var ez = absf(r[2] * r[5]) + absf(r[3] * r[4]); ad(g, r[0] - ex, r[0] + ex, r[1] - ez, r[1] + ez, m, r)
func ad(g, a, b, c, d, m, r):
	for i in range(floori((a - m) / GS), floori((b + m) / GS) + 1):
		for j in range(floori((c - m) / GS), floori((d + m) / GS) + 1):
			var k := Vector2i(i, j)
			if not g.has(k): g[k] = []
			g[k].append(r)
func at(g, x, z) -> Array: return g.get(Vector2i(floori(x / GS), floori(z / GS)), [])
func idx(x, z) -> int:
	var i = clampi(roundi((x - x0) * 2.0), 0, W - 1); var j = clampi(roundi((z - z0) * 2.0), 0, H - 1); return (j * W + i) * 2
var std = null; var nur = null; var port = null; var sal = null; var trk = null; var thin := false # thin: прицеп не цепляется за столбики
# старые места Измаила -> места в уменьшенном городе (куски и сдвиги в data/tiles.json)
var TL
func tl(x, z) -> int:
	if TL == null:
		TL = JSON.parse_string(FileAccess.get_file_as_string("res://data/tiles.json"))
		for q in TL.t: for i in q.p.size(): q.p[i] = PackedVector2Array(q.p[i].map(func(v): return Vector2(v[0], v[1])))
	for q in TL.t:
		for p in q.p:
			if Geometry2D.is_point_in_polygon(Vector2(x, z), p): return int(q.i)
	return -1
func mv(x, z) -> Vector2:
	if x > 441 or z > 760 or z < -250: return Vector2(x, z)
	var t = tl(x, z)
	if t < 0: t = 2 if x < -160 else 1
	if t == 4: return Vector2(TL.M[0] + x * TL.M[2] - z * TL.M[3], TL.M[1] + x * TL.M[3] + z * TL.M[2])
	return Vector2(x + TL.d[t][0], z + TL.d[t][1])
func mvh(x, z, h) -> float: return h - atan2(TL.M[3], TL.M[2]) if x < 441 and z < 760 and z > -250 and tl(x, z) == 4 else h
func nz(x, z) -> bool: return z < -1000.0 or z < -334.0 and x < 1300.0 # трасса: своя погода и покрытие
var ist = null; var ext = null; var van = null; var room = null; var gate := 0.0
func room_y(x, z) -> float:
	if room.has("grid"):
		var G = room.grid; var i = clampi(roundi((x - G.x0) / G.st), 0, int(G.w) - 1); var j = clampi(roundi((z - G.z0) / G.st), 0, int(G.h) - 1); return G.f[j * int(G.w) + i]
	if room.has("st"):
		var X = x - room.c.x; var Z = z - room.c.z
		if X > 5.7 and Z <= -1.2 and Z > -10.1 and absf(X) < 7.9: return room.y + 3.98 * clampf((-1.2 - Z) / 8.9, 0, 1)
		if room.get("hi", false): return room.y + 3.98
	return room.y
func floor_at(x, z) -> float:
	if room != null: return room_y(x, z)
	if van != null: return van.y + 0.62
	if nur != null and z < -198.0:
		var q = nur.fl(x, z)
		if q != null: return q
	if ext != null and z > 734.0 and x < 340.0:
		var q = ext.deck_floor(x, z)
		if q != null: return q
	if std != null and z > 1700.0:
		var q = std.fl(x, z)
		if q != null: return q
	if z > 900.0 and x < 440.0: return ist.fl(x, z) if ist != null else 0.18
	if port != null and x < -500.0:
		var q = port.fl(x, z)
		if q != null: return q
	if sal != null and x > 250.0 and x < 346.0 and z > 174.0 and z < 268.0:
		var q = sal.fl(x, z)
		if q != null: return q
	if trk != null and x < -600.0 and z < 455.0 and z > 325.0:
		var q = trk.fl(x, z)
		if q != null: return q
	return fl[idx(x, z)] / 50.0 - 0.5 if x < 440.0 else buk_floor(x, z)
func road(x, z) -> bool:
	if nur != null and z < -198.0 and nur.has(x, z): return nur.kind(x, z) == 1
	if z > 900.0 and x < 440.0: return ist != null and ist.road(x, z)
	if port != null and x < -500.0 and port.road(x, z): return true
	if sal != null and x > 250.0 and x < 346.0 and z > 174.0 and z < 268.0 and sal.road(x, z): return true
	if trk != null and x < -600.0 and z < 455.0 and z > 325.0 and trk.road(x, z): return true
	if x < 440.0: return fl[idx(x, z) + 1] > 0
	var r = near_road(x, z)
	return r != null and r[0] < 6.6 or x > 2457.0 and z > 35.0 and z < 111.0 and x < 3042.0
# прямоугольник: ближайшая точка и толчок наружу
func box(lx, lz, hx, hz, R):
	var x = clampf(lx, -hx, hx); var z = clampf(lz, -hz, hz); var dx = lx - x; var dz = lz - z; var l = sqrt(dx * dx + dz * dz)
	if l >= R: return null
	if l > 1e-5: return Vector3(dx / l, dz / l, R - l)
	var e = [lx + hx + R, hx - lx + R, lz + hz + R, hz - lz + R]; var k = e.min(); var i = e.find(k)
	return Vector3(-1 if i == 0 else 1 if i == 1 else 0, -1 if i == 2 else 1 if i == 3 else 0, k)
# p — Vector2(x,z); возвращает [новая точка, удар]
func push(p: Vector2, R: float, over := false) -> Array:
	var hit = null
	if room != null:
		for q in (room.up if room.get("hi", false) else room.r):
			var cx = (q[0] + q[1]) / 2 + room.c.x; var cz = (q[2] + q[3]) / 2 + room.c.z; var h = box(p.x - cx, p.y - cz, (q[1] - q[0]) / 2, (q[3] - q[2]) / 2, R)
			if h != null: p += Vector2(h.x, h.y) * h.z; hit = h
		return [p, hit]
	if nur != null and p.y < -200.0 and nur.has(p.x, p.y):
		var c = nur.push(p, R)
		return c if c != null else [p, null]
	if std != null and p.y > 1700.0 and std.has(p.x, p.y): return std.push(p, R)
	if port != null and p.x < -500.0:
		var c = port.push(p, R)
		if c != null: return c
	for q in at(gd, p.x, p.y):
		if q[4] > 0.5:
			if thin and q[2] < 0.3: continue
			var d := Vector2(p.x - q[0], p.y - q[1]); var l := d.length(); var r = q[2] + R
			if l < r: var n = d / l if l > 1e-5 else Vector2.RIGHT; p += n * (r - l); hit = Vector3(n.x, n.y, r - l)
		else:
			var cx = (q[0] + q[1]) / 2; var cz = (q[2] + q[3]) / 2; var h = box(p.x - cx, p.y - cz, (q[1] - q[0]) / 2, (q[3] - q[2]) / 2, R)
			if h != null: p += Vector2(h.x, h.y) * h.z; hit = h
	for o in at(gs, p.x, p.y):
		if over and o[6] < 0.5 or thin and o[2] < 0.3 and o[3] < 0.3: continue
		var u = p.x - o[0]; var w = p.y - o[1]; var c = o[4]; var s = o[5]; var h = box(u * c - w * s, u * s + w * c, o[2], o[3], R)
		if h == null: continue
		var n := Vector2(h.x * c + h.y * s, -h.x * s + h.y * c); p += n * h.z; hit = Vector3(n.x, n.y, h.z)
	if p.y > 900.0 and p.x < 440.0 and ist != null:
		var c = ist.cpush(p, R)
		if c != null: p = c[0]; hit = c[1]
	return [p, hit]
func shore(p: Vector2, m: float) -> Array:
	if p.x > 480.0 or room != null or p.y < -200.0: return [p, null]
	if p.y > 900.0:
		if ext != null and ext.F.s == 0 and ext.F.at == 1: # трап парома в Стамбуле: берег тут не держит
			var q = ext.pl(p.x, p.y)
			if absf(q.x) < 4.4 and q.y > 36.0 and q.y < 48.0: return [p, null]
		if std != null and p.y > 1725.0: # площадка стадиона
			var sq = std.edge(p, m)
			if sq == null: return [p, null]
			if sq[1].z < 5.0 and not ist.inside(p): return sq
		var k = ist.keep(p, m) if ist != null and not ist.tower else null
		return k if k != null else [p, null]
	if port != null and p.x < -500.0 and port.on and port.zone(port.loc(p.x, p.y)): return [p, null] # край причала держит сам порт
	var best = 1e9; var q = null
	for e in bank:
		var a = e[2] - e[0]; var b = e[3] - e[1]; var L = a * a + b * b; var t = clampf(((p.x - e[0]) * a + (p.y - e[1]) * b) / (L if L else 1.0), 0, 1); var X = e[0] + a * t; var Z = e[1] + b * t; var d = (p.x - X) ** 2 + (p.y - Z) ** 2
		if d < best: best = d; q = [X, Z, a, b]
	var l = maxf(1e-6, sqrt(q[2] * q[2] + q[3] * q[3])); var n := Vector2(q[3] / l, -q[2] / l); var s = (p.x - q[0]) * n.x + (p.y - q[1]) * n.y
	if s < m: return [p + n * (m - s), Vector3(n.x, n.y, m - s)]
	return [p, null]
func solid(x, y, z) -> bool:
	if room != null:
		var X = x - room.c.x; var Z = z - room.c.z
		if y > room.y + room.get("h", 4.0): return true
		for q in room.get("walls", room.r):
			if X > q[0] and X < q[1] and Z > q[2] and Z < q[3] and y < room.y + 3.2: return true
		return false
	if nur != null and z < -300.0 and nur.solid(x, y, z): return true
	if std != null and z > 1730.0 and std.has(x, z): return std.solid(x, y, z)
	if z > 900.0 and x < 440.0 and ist != null and ist.csolid(x, y, z): return true
	for b in at(gb, x, z):
		if y > b[6] and y < b[7]:
			var u = x - b[0]; var w = z - b[1]
			if absf(u * b[4] - w * b[5]) < b[2] and absf(u * b[5] + w * b[4]) < b[3]: return true
	return false
func low(p: Vector2, h: float) -> bool:
	for d in [0.4, 0.8, 1.2, 1.6]:
		var q: Vector2 = p + Vector2(sin(h), cos(h)) * d
		if push(q, 0.15)[1] != null and push(q, 0.15, true)[1] == null: return true
	return false
