extends RefCounted
# столкновения и высота земли: те же правила, что в браузерной игре
const GS := 24.0
var C; var fl: PackedByteArray; var x0; var z0; var W; var H
var gs := {}; var gb := {}; var gd := {}; var bank := []
func _init():
	C = JSON.parse_string(FileAccess.get_file_as_string("res://data/col.json")); fl = FileAccess.get_file_as_bytes("res://data/floor.bin")
	x0 = float(C.floor.x0); z0 = float(C.floor.z0); W = int(C.floor.w); H = int(C.floor.h)
	for q in C.s: ob(gs, PackedFloat32Array([q[0], q[1], q[2], q[3], q[4], q[5], 1.0 if q.size() > 6 and q[6] else 0.0]), 2.6)
	for q in C.b: ob(gb, PackedFloat32Array(q.slice(0, 8)), 0.5)
	for q in C.stat: ad(gd, q[0], q[1], q[2], q[3], 2.6, PackedFloat32Array([q[0], q[1], q[2], q[3], 0.0]))
	for q in C.discs: ad(gd, q[0] - q[2], q[0] + q[2], q[1] - q[2], q[1] + q[2], 2.6, PackedFloat32Array([q[0], q[1], q[2], 0.0, 1.0]))
	for q in C.lamps: ad(gd, q[0], q[0], q[1], q[1], 2.6, PackedFloat32Array([q[0], q[1], 0.16, 0.0, 1.0]))
	for q in C.bank: bank.append(PackedFloat32Array(q))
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
func floor_at(x, z) -> float: return fl[idx(x, z)] / 50.0 - 0.5
func road(x, z) -> bool: return fl[idx(x, z) + 1] > 0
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
	for q in at(gd, p.x, p.y):
		if q[4] > 0.5:
			var d := Vector2(p.x - q[0], p.y - q[1]); var l := d.length(); var r = q[2] + R
			if l < r: var n = d / l if l > 1e-5 else Vector2.RIGHT; p += n * (r - l); hit = Vector3(n.x, n.y, r - l)
		else:
			var cx = (q[0] + q[1]) / 2; var cz = (q[2] + q[3]) / 2; var h = box(p.x - cx, p.y - cz, (q[1] - q[0]) / 2, (q[3] - q[2]) / 2, R)
			if h != null: p += Vector2(h.x, h.y) * h.z; hit = h
	for o in at(gs, p.x, p.y):
		if over and o[6] < 0.5: continue
		var u = p.x - o[0]; var w = p.y - o[1]; var c = o[4]; var s = o[5]; var h = box(u * c - w * s, u * s + w * c, o[2], o[3], R)
		if h == null: continue
		var n := Vector2(h.x * c + h.y * s, -h.x * s + h.y * c); p += n * h.z; hit = Vector3(n.x, n.y, h.z)
	return [p, hit]
func shore(p: Vector2, m: float) -> Array:
	var best = 1e9; var q = null
	for e in bank:
		var a = e[2] - e[0]; var b = e[3] - e[1]; var L = a * a + b * b; var t = clampf(((p.x - e[0]) * a + (p.y - e[1]) * b) / (L if L else 1.0), 0, 1); var X = e[0] + a * t; var Z = e[1] + b * t; var d = (p.x - X) ** 2 + (p.y - Z) ** 2
		if d < best: best = d; q = [X, Z, a, b]
	var l = maxf(1e-6, sqrt(q[2] * q[2] + q[3] * q[3])); var n := Vector2(q[3] / l, -q[2] / l); var s = (p.x - q[0]) * n.x + (p.y - q[1]) * n.y
	if s < m: return [p + n * (m - s), Vector3(n.x, n.y, m - s)]
	return [p, null]
func solid(x, y, z) -> bool:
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
