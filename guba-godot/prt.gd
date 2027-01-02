extends Node3D
# морской порт и контейнеровоз: причал без работы, палубы, рейсы на виду, выход в море за штурвалом
const C0 := Vector3(600, -1.2, 760.5) # угол порта в мире, порт повёрнут к морю
const GY := 1.8; const BH := -PI / 2; const BP := Vector3(550, -1.2, 774.0) # стоянка судна
const RX := 272.6; const RZ := 570.0; const GX := 556.0; const GZ := 632.5; const RR := 20.0; const HW := 4.3; const GATE := Vector3(300, 0, 1010) # дорога и выход в море
const DN := {"Door_Deck_R": "Door_Deck_R_Open", "Door_Deck_L": "Door_Deck_L_Open", "Door_Bridge_R": "Door_Bridge_R_Open", "Door_Bridge_L": "Door_Bridge_L_Open"}
var g; var w; var S; var F; var J; var P: Node3D; var sn: Node3D; var N := {}; var G := {}; var on := false; var near_ := 1e9
var an := {}; var mats := []; var stk := []; var nm := []; var om; var od; var gbox := {}; var buoy: Node3D; var mark: Label; var wake: MeshInstance3D; var wmat: ShaderMaterial
var vm := "berth"; var tv := 0.0; var hs := {}; var hv := 0; var safe := Vector3(594, GY, 752); var ask := false; var lastn := -1; var lastt := ""; var spots_ := {}
class Grid: # треугольники столкновений по клеткам 3×3 м
	const C := 3.0
	var A := PackedVector3Array(); var B := PackedVector3Array(); var D := PackedVector3Array(); var N := PackedVector3Array(); var lo := PackedFloat32Array(); var hi := PackedFloat32Array(); var c := {}; var on := true
	func _init(T: PackedVector3Array):
		for i in range(0, T.size(), 3):
			var n := (T[i + 1] - T[i]).cross(T[i + 2] - T[i])
			if n.length() < 1e-7: continue
			var k := A.size(); A.append(T[i]); B.append(T[i + 1]); D.append(T[i + 2]); N.append(n.normalized()); lo.append(minf(T[i].y, minf(T[i + 1].y, T[i + 2].y))); hi.append(maxf(T[i].y, maxf(T[i + 1].y, T[i + 2].y)))
			for x in range(floori((minf(T[i].x, minf(T[i + 1].x, T[i + 2].x)) - 0.35) / C), floori((maxf(T[i].x, maxf(T[i + 1].x, T[i + 2].x)) + 0.35) / C) + 1):
				for z in range(floori((minf(T[i].z, minf(T[i + 1].z, T[i + 2].z)) - 0.35) / C), floori((maxf(T[i].z, maxf(T[i + 1].z, T[i + 2].z)) + 0.35) / C) + 1):
					var e := Vector2i(x, z)
					if not c.has(e): c[e] = PackedInt32Array()
					c[e].append(k)
	func at(x, z): return c.get(Vector2i(floori(x / C), floori(z / C)))
	func h(x: float, y: float, z: float, up: float) -> float: # самая высокая опора под ногами
		var b := -99.0; var L = at(x, z)
		if L == null: return b
		for i in L:
			if absf(N[i].y) < 0.5 or lo[i] > y + up or hi[i] < b: continue
			var p := A[i]; var q := B[i]; var r := D[i]; var d := (q.z - r.z) * (p.x - r.x) + (r.x - q.x) * (p.z - r.z)
			if absf(d) < 1e-9: continue
			var u := ((q.z - r.z) * (x - r.x) + (r.x - q.x) * (z - r.z)) / d; var v := ((r.z - p.z) * (x - r.x) + (p.x - r.x) * (z - r.z)) / d
			if u < -0.001 or v < -0.001 or u + v > 1.001: continue
			var t := u * p.y + v * q.y + (1 - u - v) * r.y
			if t <= y + up and t > b: b = t
		return b
	func cl(q: Vector3, i: int) -> Vector3: # ближайшая точка треугольника
		var n := N[i]; var k := q - n * n.dot(q - A[i])
		if n.dot((B[i] - A[i]).cross(k - A[i])) >= 0 and n.dot((D[i] - B[i]).cross(k - B[i])) >= 0 and n.dot((A[i] - D[i]).cross(k - D[i])) >= 0: return k
		var a := Geometry3D.get_closest_point_to_segment(q, A[i], B[i]); var b := Geometry3D.get_closest_point_to_segment(q, B[i], D[i]); var e := Geometry3D.get_closest_point_to_segment(q, D[i], A[i])
		var l := q.distance_squared_to(a); var m := q.distance_squared_to(b); var o := q.distance_squared_to(e); return a if l <= m and l <= o else (b if m <= o else e)
	func push(p: Vector3, R: float) -> Vector3:
		var L = at(p.x, p.z)
		if L == null: return p
		for it in 3:
			var mv := false
			for dy in [0.72, 1.25]:
				var q := Vector3(p.x, p.y + dy, p.z)
				for i in L:
					if absf(N[i].y) > 0.55 or lo[i] > q.y + R or hi[i] < q.y - R or absf(N[i].dot(q - A[i])) > R: continue
					var v := q - cl(q, i); var d := v.length()
					if d >= R or d < 1e-5: continue
					var l := Vector2(v.x, v.z).length()
					if l > 1e-4: var k := (R - d) / l; p.x += v.x * k; p.z += v.z * k; q.x = p.x; q.z = p.z; mv = true
			if not mv: break
		return p
	func hit(q: Vector3, R: float) -> bool:
		var L = at(q.x, q.z)
		if L == null: return false
		for i in L:
			if lo[i] > q.y + R or hi[i] < q.y - R or absf(N[i].dot(q - A[i])) > R: continue
			if q.distance_to(cl(q, i)) < R: return true
		return false
func setup(m):
	g = m; w = g.w; S = g.S; F = g.menu.flt.F; J = JSON.parse_string(FileAccess.get_file_as_string("res://data/port.json")); var b := FileAccess.get_file_as_bytes("res://data/port.bin")
	for k in J.col: var q = J.col[k]; G[k] = Grid.new(b.slice(int(q[0]), int(q[0]) + int(q[1]) * 36).to_vector3_array())
	P = load("res://scn/port.scn").instantiate(); P.transform = Transform3D(Basis(Vector3.UP, PI), C0); add_child(P); g.outs.append(self)
	sn = load("res://scn/ship.scn").instantiate(); add_child(sn)
	for o in P.get_children() + sn.get_children():
		if o is MeshInstance3D: N[String(o.name)] = o
	for k in J.base: var q = J.base[k]; var o = N[k]; o.position = v3(q[0]); o.quaternion = Quaternion(q[1][0], q[1][1], q[1][2], q[1][3]); o.scale = v3(q[2])
	for o in P.get_children() + sn.get_children():
		for i in o.mesh.get_surface_count():
			var t = o.mesh.surface_get_material(i)
			if t.emission_enabled and not mats.has(t): mats.append(t)
	for k in J.anim: an[k] = [0.0, 0.0]; pose(k, 0.0)
	boxes(); road_(); stack(); names(); sea_()
	om = OmniLight3D.new(); om.omni_range = 9.0; om.light_color = Color("#ffe2bd"); om.visible = false; sn.add_child(om); w.prt = self
	g.menu.poi.p.append(["Морской порт", 556.0, 690.0, "ship", "#1f7fa8", "Порт", 0]); nav_(); place(BP, BH); start_()
func v3(a) -> Vector3: return Vector3(a[0], a[1], a[2])
func pw(x, y, z) -> Vector3: return Vector3(C0.x - x, C0.y + y, C0.z - z) # порт -> мир
func sl(p: Vector3) -> Vector3: return sn.transform.affine_inverse() * p
func sw(p: Vector3) -> Vector3: return sn.transform * p
func place(p, h, r := 0.0, t := 0.0): sn.transform = Transform3D(Basis(Vector3.UP, h) * Basis(Vector3.RIGHT, t) * Basis(Vector3.BACK, r), p)
# ---------- земля: площадка, насыпь, дорога
func rd(x, z) -> Vector2: # [вбок, вдоль]
	if z <= RZ + RR and x < GX - RR: return Vector2(RZ - z, x - RX)
	if z > RZ + RR: return Vector2(x - GX, GX - RR - RX + RR * PI / 2 + z - RZ - RR)
	var d := Vector2(x - GX + RR, z - RZ - RR); return Vector2(d.length() - RR, GX - RR - RX + RR * atan2(d.x, -d.y))
func ry(s: float) -> float: return lerpf(0.01, 0.235, clampf(s / 2.6, 0, 1)) + (GY - 0.235) * smoothstep(0, 1, clampf((s - LEN + 42.0) / 40.0, 0, 1))
const LEN := GX - RR - RX + RR * PI / 2 + GZ - RZ - RR
func hw(s) -> float: return HW + 3.4 * pow(clampf(1 - s / 9.0, 0, 1), 2.0) + 3.4 * smoothstep(0, 1, clampf((s - LEN + 16.0) / 13.0, 0, 1))
func rh(l: float, s: float) -> float: # высота поперёк дороги: полотно, снежный вал, откос
	var y := ry(s); var a := absf(l) - hw(s); var bk := 0.26 * clampf((s - 4.0) / 5.0, 0, 1) * clampf((LEN - 6.0 - s) / 6.0, 0, 1)
	if a <= 0: return y
	if a < 0.9: return y + bk * smoothstep(0, 1, a / 0.9)
	return lerpf(y + bk, 0.19, clampf((a - 0.9) / (1.2 + (y - 0.19) * 1.9), 0, 1))
func gnd(x, z) -> float:
	var px = C0.x - x; var pz = C0.z - z; var dx = maxf(-172.0 - px, px - 152.0); var dz = maxf(-pz, pz - 128.0)
	if dx <= 0 and dz <= 0: return GY
	var y := 0.19
	if pz > 0: var d = Vector2(maxf(dx, 0), maxf(dz, 0)).length(); y = lerpf(GY, 0.19, clampf((d - 0.35) / 4.4, 0, 1))
	else: y = lerpf(0.19, -1.8, clampf(-pz / 7.0, 0, 1))
	if z > RZ - 14 and z < GZ + 6 and x > RX: var q := rd(x, z); if q.y > -0.1 and absf(q.x) < 13.0: y = maxf(y, rh(q.x, q.y)) if absf(q.x) > hw(q.y) else rh(q.x, q.y)
	return y
func fl(x, z) -> Variant: # пол для машин, камеры и следов
	if x > 441.0: return null if x > 900.0 or z < 199.0 else (0.19 * clampf((z - 199.0) / 3.0, 0, 1) * clampf((900.0 - x) / 3.0, 0, 1) if z < 540.0 else maxf(-1.15, gnd(x, z)))
	if x > RX and z > RZ - 9.0 and z < RZ + 9.0: var q := rd(x, z); return rh(q.x, q.y) if absf(q.x) < 7.8 and q.y >= 0 else null
	return null
func road(x, z) -> bool:
	if inp(x, z): return true
	if z < RZ - 9 or z > GZ + 3 or x < RX or x > GX + 9: return false
	var q := rd(x, z); return absf(q.x) < hw(q.y) and q.y < LEN + 1
func grow_(x, z) -> bool: var q := rd(x, z); return x > 441 and z > GZ - 6 or absf(q.x) < hw(q.y) + 2.4 and q.y < LEN # тут деревья не растут
func inp(x, z) -> bool: return x > 448.0 and x < 772.0 and z > GZ and z < 760.5
func zone(x, z) -> bool: return x > 444.0 and x < 778.0 and z > 630.0 and z < 792.0
func bound(x, z) -> Variant: # поле и берег восточнее города
	if z < 360.0 or x < 441.0: return null
	if zone(x, z): return Vector2(x, z)
	if x > 895.0: return Vector2(895.0, z) if x - 895.0 < z - 369.5 else null
	return Vector2(maxf(x, 441.0), minf(z, 759.0))
func car(p: Vector2, R) -> Variant: # машине нельзя за кромку причала
	if not (p.x > 441.0 and p.y > 740.0): return null
	var m = 760.5 - 1.7 - R if p.x > 446.0 and p.x < 774.0 else 757.0 - R
	return [Vector2(p.x, m), Vector3(0, -1, p.y - m)] if p.y > m else null
func boxes(): # стены и контейнеры для машин, прохожих и камеры
	for q in J.box:
		var r := PackedFloat32Array([C0.x - (q[0] + q[3]) / 2.0, C0.z - (q[2] + q[5]) / 2.0, (q[3] - q[0]) / 2.0, (q[5] - q[2]) / 2.0, 1.0, 0.0, 1.0 if q[4] > 4.2 else 0.0])
		if q[1] < 4.7 and q[4] > 3.4 and q[5] > 0.2: w.ob(w.gs, r, 2.6)
		if q[4] - q[1] > 1.5: w.ob(w.gb, PackedFloat32Array([r[0], r[1], r[2], r[3], 1.0, 0.0, q[1] + C0.y, q[4] + C0.y]), 0.5)
	for i in [1, 2]: var c = [-47.0, -25.0][i - 1]; gbox[i] = PackedFloat32Array([C0.x - c, C0.z - 92.3, 3.1, 0.12, 1.0, 0.0, 1.0]); w.ob(w.gs, gbox[i], 2.6)
func lamps_(): # фонари: вдоль дороги и под мачтами порта
	for i in 8: var s = 22.0 + i * 38.0; var p = rp(s, -(hw(s) + 0.5)); g.w.C.lamps.append([p.x, p.z, ry(s) + 7.0])
	for q in [[-90, 24], [-30, 24], [20, 26], [64, 27], [110, 26], [44, 84], [-20, 80], [-66, 80], [44, 112], [120, 88]]: var p = pw(q[0], 0, q[1]); g.w.C.lamps.append([p.x, p.z, GY + 11.0])
func rp(s: float, l: float) -> Vector3: # точка дороги: вдоль s, вбок l
	var a := GX - RR - RX; var y := ry(s)
	if s < a: return Vector3(RX + s, y, RZ - l)
	s -= a
	if s < RR * PI / 2: var t := s / RR; return Vector3(GX - RR + sin(t) * (RR + l), y, RZ + RR - cos(t) * (RR + l))
	return Vector3(GX + l, y, RZ + RR + s - RR * PI / 2)
func strip(st: SurfaceTool, rows: Array, uvk: Vector2): # лента из рядов точек
	for i in rows.size() - 1:
		for j in rows[i].size() - 1:
			var a = rows[i][j]; var b = rows[i][j + 1]; var c = rows[i + 1][j]; var d = rows[i + 1][j + 1]; var n = (b - a).cross(c - a) + (d - c).cross(c - b) if (b - a).length() > 1e-4 and (c - a).length() > 1e-4 else (d - b).cross(c - b); n = n.normalized(); var f = n.y < 0
			if f: n = -n
			for v in ([a, b, c, b, d, c] if f else [a, c, b, b, c, d]): st.set_normal(n); st.set_color(Color.WHITE); st.set_uv(Vector2(v.x, v.z) * uvk); st.add_vertex(v)
func mk(st: SurfaceTool, m, sh := false) -> MeshInstance3D:
	st.generate_tangents(); var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); return o
func sf() -> SurfaceTool: var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); return st
func road_():
	var snow = load("res://gen/m/51.res"); var asph = load("res://gen/m/77.res"); var a := []; var l := []; var r := []; var s := 0.0
	while s <= LEN + 1.5:
		var h := hw(s); var q := []
		for k in [-1.0, -0.5, 0.0, 0.5, 1.0]: q.append(rp(s, h * k) + Vector3(0, 0.012, 0))
		a.append(q); var e1 := []; var e2 := []; var f := 1.2 + (ry(s) - 0.19) * 1.9
		for k: float in [0.0, 0.3, 0.6, 0.9, 0.9 + f * 0.5, 0.9 + f + 0.15]:
			for sd: float in [-1.0, 1.0]:
				var v := rp(s, (h + k) * sd); v.y = rh((h + k) * sd, s) + (0.0 if k < 0.9 + f else -0.06)
				if sd < 0: e1.append(v)
				else: e2.append(v)
		if s > 2.8: l.append(e1); r.append(e2)
		if s >= LEN + 1.0: break
		s = minf(s + (0.9 if s < 12.0 else 3.0), LEN + 1.0)
	var st := sf(); strip(st, a, Vector2(0.25, -0.25)); mk(st, asph); st = sf(); strip(st, l, Vector2(1, -1) / 3.0); strip(st, r, Vector2(1, -1) / 3.0)
	var sk := [] # снежная насыпь вокруг порта
	for q in ring():
		var e := []
		for k: float in [0.0, 0.35, 1.8, 3.4, 4.75, 5.3]: var v: Vector3 = q[0] + q[1] * k; v.y = lerpf(GY, 0.19, clampf((k - 0.35) / 4.4, 0, 1)) + (0.14 * sin(v.x * 0.7 + v.z * 0.5) * (1.0 if k > 0.4 and k < 4 else 0.0)) - (0.1 if k > 5 else 0.0) + 0.01; v = under(v); e.append(v)
		sk.append(e)
	strip(st, sk, Vector2(1, -1) / 3.0)
	for L in [[[441.0, 735.0], [441.0, 760.0], [449.0, 760.0]], [[771.0, 760.0], [900.0, 760.0]]]: # берег уходит под воду
		var rows := []
		for i in L.size():
			var p := Vector3(L[i][0], 0.2, L[i][1]); var e := []; var o := Vector3(0, 0, 1)
			if L[0][0] < 500: o = [Vector3(-1, 0, 0), Vector3(-1, 0, 1), Vector3(0, 0, 1)][i]
			for k: float in [0.0, 1.5, 4.0, 7.0]: var v := p + o * k; v.y = lerpf(0.2, -1.9, k / 7.0) + (0.15 if k == 1.5 else 0.0); e.append(v)
			rows.append(e)
		strip(st, rows, Vector2(1, -1) / 3.0)
	mk(st, snow); st = sf(); var k := 16.0 # разметка: прерывистая посередине, сплошные по краям
	while k < LEN - 18: strip(st, [[rp(k, -0.07) + Vector3(0, 0.022, 0), rp(k, 0.07) + Vector3(0, 0.022, 0)], [rp(k + 1.6, -0.07) + Vector3(0, 0.022, 0), rp(k + 1.6, 0.07) + Vector3(0, 0.022, 0)], [rp(k + 3.2, -0.07) + Vector3(0, 0.022, 0), rp(k + 3.2, 0.07) + Vector3(0, 0.022, 0)]], Vector2.ONE); k += 8.0
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.78, 0.79, 0.80); wm.roughness = 0.9; mk(st, wm).visibility_range_end = 160.0; posts()
func under(v: Vector3) -> Vector3: # насыпь не закрывает дорогу у ворот
	if absf(v.x - GX) < 14 and v.z < GZ + 1: var q := rd(v.x, v.z); v.y = minf(v.y, rh(q.x, minf(q.y, LEN)) - 0.06) if absf(q.x) < hw(minf(q.y, LEN)) + 2.0 else v.y
	return v
func ring() -> Array: # обход порта: точка края и направление наружу
	var L := []; var x0 := 448.0; var x1 := 772.0; var z0 := GZ; var z1 := 760.5; var z := z1
	while z > z0: L.append([Vector3(x0, 0, z), Vector3(-1, 0, 0)]); z -= 8.0
	for i in 5: L.append([Vector3(x0, 0, z0), Vector3(-cos(i * PI / 8), 0, -sin(i * PI / 8))])
	var x := x0 + 8.0
	while x < x1: L.append([Vector3(x, 0, z0), Vector3(0, 0, -1)]); x += 3.0
	for i in 5: L.append([Vector3(x1, 0, z0), Vector3(sin(i * PI / 8), 0, -cos(i * PI / 8))])
	z = z0 + 8.0
	while z < z1: L.append([Vector3(x1, 0, z), Vector3(1, 0, 0)]); z += 8.0
	L.append([Vector3(x1, 0, z1), Vector3(1, 0, 0)]); return L
func posts(): # фонарные столбы вдоль дороги
	var st := SurfaceTool.new(); var c := CylinderMesh.new(); c.top_radius = 0.055; c.bottom_radius = 0.10; c.height = 7.2; c.radial_segments = 8; c.rings = 0; st.append_from(c, 0, Transform3D(Basis(), Vector3(0, 3.6, 0)))
	var b := BoxMesh.new(); b.size = Vector3(0.06, 0.06, 1.5); st.append_from(b, 0, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 7.2, 0.7))); b = BoxMesh.new(); b.size = Vector3(0.24, 0.09, 0.62); st.append_from(b, 0, Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, 7.27, 1.6)))
	var m := StandardMaterial3D.new(); m.albedo_color = Color("#6d7478"); m.metallic = 0.5; m.roughness = 0.5; st.set_material(m); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = st.commit(); mm.instance_count = 8
	for i in 8: var s = 22.0 + i * 38.0; var p = rp(s, -(hw(s) + 1.5)); var q = rp(s, 0); p.y = rh(hw(s) + 1.5, s) - 0.05; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(q.x - p.x, q.z - p.z)), p)); w.ad(w.gd, p.x, p.x, p.z, p.z, 2.6, PackedFloat32Array([p.x, p.z, 0.16, 0.0, 1.0]))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; add_child(o)
func nav_():
	var A = g.nav.A; var id = 960000; var a = A.get_closest_point(Vector2(270.9, 570)); var s := 12.0
	while s < LEN: var p = rp(s, -5.0 * smoothstep(LEN - 22.0, LEN - 8.0, s)); A.add_point(id, Vector2(p.x, p.z)); A.connect_points(a, id); a = id; id += 1; s += 12.0
	for q in [[49, 124], [49, 86], [45, 83.2], [-7, 83.2], [-10, 79], [-13, 27], [-13, 12], [-4, 9]]:
		var p = pw(q[0], 0, q[1]); var e = A.get_point_position(a); var n = ceili(e.distance_to(Vector2(p.x, p.z)) / 12.0)
		for i in range(1, n + 1): var v = e.lerp(Vector2(p.x, p.z), float(i) / n); A.add_point(id, v); A.connect_points(a, id); a = id; id += 1
# ---------- судно: груз на палубе, имя, вода
func stack():
	var L := []
	for n in 126: L.append([Vector3((n % 7 - 3) * 2.728, 9.43, -37.2 + 13.3 * (n / 7 % 6)), n / 42])
	var r := RandomNumberGenerator.new(); r.seed = 77; od = []
	for q in L: od.append([q[0], q[1] * 42 + r.randi() % 42, r.randi() % 5, r.randf() < 0.5])
	od.sort_custom(func(a, b): return a[1] < b[1]); var hh := {} # снизу вверх без пустот под контейнером
	for q in od: var c = Vector2i(roundi(q[0].x * 10), roundi(q[0].z)); q[0].y = 9.43 + hh.get(c, 0) * 2.60; hh[c] = hh.get(c, 0) + 1
	for v in 5:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = load("res://scn/p_Container_%02d.res" % (v + 1)); var M: Array = od.filter(func(q): return q[2] == v); mm.instance_count = M.size()
		for i in M.size(): mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI / 2 if M[i][3] else -PI / 2), M[i][0]))
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; sn.add_child(o); stk.append([o, M.map(func(q): return od.find(q))])
func load_(n): # сколько контейнеров видно
	if n == lastn: return
	lastn = n
	for q in stk: q[0].multimesh.visible_instance_count = q[1].filter(func(i): return i < n).size()
func names():
	for q in [[Vector3(-11.36, 3.7, 24.5), -PI / 2, 2.0], [Vector3(11.36, 3.7, 24.5), PI / 2, 2.0], [Vector3(0, 5.3, -71.5), PI, 0.95]]:
		var l := Label3D.new(); l.font = g.ui.f; l.font_size = 160; l.pixel_size = q[2] / 160.0; l.modulate = Color("#f2f4f2"); l.outline_size = 0; l.shaded = true; l.double_sided = false; l.position = q[0]; l.rotation.y = q[1]; l.visibility_range_end = 420.0; sn.add_child(l); nm.append(l)
func sea_(): # буи на выходе и след за кормой
	buoy = Node3D.new(); add_child(buoy); buoy.visible = false
	for s in [-1, 1]:
		var b := Node3D.new(); b.position = GATE + Vector3(s * 40.0, -1.2, 0); buoy.add_child(b); var c := Color("#d8261c") if s > 0 else Color("#15803a") # выходя в море, красный слева
		for q in [[2.1, 2.1, 1.3, 0.2], [0.30, 1.35, 4.2, 2.9], [0.55, 0.55, 0.9, 5.3]]:
			var o := MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = q[0]; m.bottom_radius = q[1]; m.height = q[2]; m.radial_segments = 20; o.mesh = m; o.position.y = q[3]; var t := StandardMaterial3D.new(); t.albedo_color = c; t.roughness = 0.45; o.material_override = t; b.add_child(o)
			if q[3] > 5: t.emission_enabled = true; t.emission = c; t.emission_energy_multiplier = 3.0
	mark = Label.new(); mark.add_theme_font_override("font", g.ui.f); mark.add_theme_font_size_override("font_size", 18); mark.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.9)); mark.add_theme_constant_override("outline_size", 8); mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; mark.size = Vector2(260, 52); mark.visible = false; mark.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.ui.R.add_child(mark)
	wake = MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(70, 260); wake.mesh = p; wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var s := Shader.new()
	s.code = "shader_type spatial; render_mode blend_mix, depth_draw_never, shadows_disabled; uniform sampler2D n : repeat_enable, filter_linear_mipmap; uniform float k = 0.0; varying vec2 p; void vertex(){ p = VERTEX.xz; } void fragment(){ float b = 78.0 - p.y; float w = b < 0.0 ? 0.0 : mix(1.5, 34.0, clamp(b / 260.0, 0.0, 1.0)) + 9.5 * smoothstep(0.0, 26.0, b); float e = abs(p.x); float q = texture(n, p * 0.045 + vec2(0.0, TIME * 0.05)).r * texture(n, p * 0.11 - vec2(0.0, TIME * 0.09)).r; float side = smoothstep(5.0, 0.0, abs(e - w)) * smoothstep(0.0, 8.0, b) * (1.0 - smoothstep(90.0, 250.0, b)); float aft = (b > 146.0 ? 1.0 : 0.0) * smoothstep(13.0, 4.0, e) * (1.0 - smoothstep(150.0, 255.0, b)); ALBEDO = vec3(0.90, 0.94, 0.96); ROUGHNESS = 0.9; ALPHA = clamp((side * 0.9 + aft) * smoothstep(0.10, 0.42, q) * k, 0.0, 0.85); }"
	wmat = ShaderMaterial.new(); wmat.shader = s; wmat.set_shader_parameter("n", load("res://tex/noise.png")); wmat.render_priority = 1; wake.material_override = wmat; wake.position = Vector3(0, 0.09, 0); wake.visible = false; sn.add_child(wake)
# ---------- подвижные части: двери, якоря, шлюпки
func pose(k, u):
	for q in J.anim[k]:
		var o = N.get(q[0])
		if o == null: continue
		var T = q[2]; var t = u * T[-1]; var i := 0
		while i < T.size() - 2 and T[i + 1] < t: i += 1
		var a = q[3][i]; var b = q[3][i + 1]; var f = clampf((t - T[i]) / maxf(1e-5, T[i + 1] - T[i]), 0, 1)
		if q[1] == "rotation": var p: Vector3 = o.position; var s: Vector3 = o.scale; o.transform = Transform3D(Basis(Quaternion(a[0], a[1], a[2], a[3]).slerp(Quaternion(b[0], b[1], b[2], b[3]), f)).scaled_local(s), p)
		elif q[1] == "translation": o.position = v3(a).lerp(v3(b), f) if o.get_parent() != P or not "Gate" in k else v3(a).lerp(v3(b), f)
		else: o.scale = v3(a).lerp(v3(b), f)
func act_(k): an[k][1] = 0.0 if an[k][1] > 0.5 else 1.0
func still(k) -> bool: return an[k][0] == an[k][1]
# ---------- ходьба: причал, трап, палубы
func aboard() -> bool: return on and sn.visible and g.mode in ["foot", "helm"] and deck(sl(g.hero.position))
func deck(l: Vector3) -> bool: return absf(l.x) < 11.6 and absf(l.z) < 72.0 and l.y > 5.6
func grids(l: Vector3) -> Array: # что рядом на судне
	var L := [G.ship]
	if l.z < -44 and l.z > -60: L.append(G["in"])
	for k in DN:
		if an[DN[k]][0] < 0.35: L.append(G["s_" + k])
	for s in ["R", "L"]:
		if an["Lifeboat_%s_Lower" % s][0] < 0.05: L.append(G["s_Lifeboat_" + s])
	return L
func walk(p: Vector3) -> Vector3:
	var q := P.transform.affine_inverse() * p; q = G.port.push(q, 0.28)
	for i in [1, 2]:
		if an["WarehouseGate_%d_Open" % i][0] < 0.5: q = G["WarehouseGate_%d" % i].push(q, 0.28)
	p = P.transform * q
	if vm == "berth":
		var l := sl(p)
		if absf(l.x) < 14 and absf(l.z) < 74:
			for a in grids(l): l = a.push(l, 0.28)
			p = sw(l)
	return p
func fy(p: Vector3) -> float: # пол под героем с учётом этажа
	var h := gnd(p.x, p.z) if p.z < 760.5 else -99.0; var q := P.transform.affine_inverse() * p; h = maxf(h, G.port.h(q.x, q.y, q.z, 0.5) + C0.y)
	if vm == "berth":
		var l := sl(p)
		if absf(l.x) < 14 and absf(l.z) < 74:
			for a in grids(l): h = maxf(h, a.h(l.x, l.y, l.z, 0.5) + C0.y)
	if p.y < -1.5: wet()
	return h
func wet(): # упал в воду
	g.play("splash", -2); g.hero.position = safe; g.vy = 0.0; g.air = false; g.sp = 0.0; g.first = true; g.hint("Холодно! Тебя вытащили на причал")
func solid(x, y, z) -> bool:
	if vm != "berth" or not on or y < 4.0: return false
	var l := sl(Vector3(x, y, z))
	if absf(l.x) > 12.5 or absf(l.z) > 73: return false
	if G.ship.hit(l, 0.12) or G["in"].hit(l, 0.12): return true
	if l.y > 9.4 and absf(l.x) < 9.6 and absf(l.z) < 43.5 and lastn > 0: return l.y < 9.4 + 2.6 * ceilf(lastn / 42.0)
	return false
func ashore(): var h = g.hero; h.position = pw(-3, 3.0, 6); h.rotation = Vector3(0, 0.3, 0); g.yaw = PI + 0.6; g.sp = 0.0; g.air = false; g.first = true; g.mode = "foot"; safe = h.position
func gate() -> Vector2: return Vector2(GX, GZ - 6)
func ride():
	if g.mode != "foot" and g.mode != "drive" or g.w.room != null: g.hint("Сначала закончи текущее дело"); return
	if g.mode == "drive": g.hint("Выйди из машины, чтобы вызвать такси"); return
	if g.life.pay(450): g.menu.close(); g.fade(func(): ashore(); g.hint("Приехали: морской порт. Трап судна перед тобой" if vm == "berth" else "Приехали: морской порт. Судно в рейсе, вернётся через %s" % F.dur(F.f().t1 - F.now()) if F.own() else "Приехали: морской порт"))
# ---------- где сейчас судно
func start_():
	var o = F.own(); var q = F.f()
	if o and q.st == "sea": var a = F.now() - q.t0; var b = q.t1 - F.now(); vm = "out" if a < 190 else "in" if b < 168 and calm(q) else "away"; tv = a if vm == "out" else b
	dress(); show_()
func calm(q) -> bool: return q.ask == null and not q.evs.any(func(e): return not e.get("ok", 0))
func dress(): # имя и груз
	var o = F.own(); var q = F.f(); var t = String(q.name).to_upper() if o else "ONYX STAR"
	if t != lastt:
		lastt = t
		for l in nm: l.text = t
	load_(clampi(roundi(float(q.ct.n) / 900.0 * 126.0), 10, 126) if o and q.ct != null else 34)
func show_ship(): vm = "berth" if not F.own() or F.f().st != "sea" else vm; dress(); show_()
func show_(): sn.visible = vm != "away"; N.Moor.visible = vm == "berth"; wake.visible = vm in ["out", "in", "helm"]; if vm == "berth": place(BP, BH)
func dist_(t: float) -> float: return 0.11 * t * t if t < 41 else 185.0 + 9.0 * (t - 41)
func track(t, out): # путь по времени: отойти от причала, развернуться, уйти на юг
	var z := lerpf(BP.z, 812.0, smoothstep(0, 16, t)); var d := dist_(maxf(0, t - 14)); var v := minf(1.0, maxf(0, t - 14) / 41.0); var R := 170.0; var p := Vector3(BP.x, BP.y, z); var h := BH; var l0 := 80.0 if out else 40.0
	if d > l0:
		var a := minf((d - l0) / R, PI / 2); var s := -1.0 if out else 1.0; p.x = BP.x + s * l0 + s * R * sin(a); p.z = 812.0 + R - R * cos(a) + maxf(0, d - l0 - R * PI / 2); h = BH + (a if out else -a)
	else: p.x += -d if out else d
	p.y += 0.10 * sin(g.T * 0.5) * v; place(p, h, 0.008 * sin(g.T * 0.6) * v, 0.004 * sin(g.T * 0.45) * v); wmat.set_shader_parameter("k", v)
func ships(dt):
	var o = F.own(); var q = F.f(); var far_ = g.hero.position.distance_to(BP) > 1100 and g.mode != "helm"
	if vm == "helm": helm(dt); return
	if vm == "wait": return
	var v0 = vm
	if not o or q.st != "sea":
		if vm == "in":
			tv = move_toward(tv, 0, dt * (1.0 if tv < 16 else 2.5))
			if tv <= 0 or far_: vm = "berth"; if not far_: g.play("tin1", -8)
		elif vm != "berth": vm = "berth"
	else:
		var a = F.now() - q.t0; var b = q.t1 - F.now()
		if vm == "berth":
			if aboard(): g.fade(func(): ashore(); g.hint("Судно ушло в рейс, тебя высадили на причал"))
			vm = "out" if a < 20 and not far_ else "away"; tv = 0.0; loose()
		elif vm == "out":
			tv += dt
			if tv > 190 or far_: vm = "away"
		elif vm == "away":
			if b < 168 and calm(q) and not far_: vm = "in"; tv = b
		elif vm == "in":
			if b < tv: tv = move_toward(tv, maxf(b, 15.0), dt * 2.5)
	if vm in ["out", "in"]: track(tv, vm == "out")
	if vm != v0: dress(); show_()
func loose(): for s in ["R", "L"]: an["Anchor_%s_Drop" % s][1] = 0.0; an["Lifeboat_%s_Lower" % s][1] = 0.0
# ---------- за штурвалом
func land(p: Vector3) -> bool: return p.x > 441 and p.z < 761.2 or p.x <= 441 and p.z < 736.0 or p.x > 656 and p.x < 734 and p.z < 776.0 or g.ext.on_deck(p.x, p.z)
func helm_go(): # швартовы отданы
	g.mode = "helm"; vm = "helm"; hv = 0; hs = {"t": 0.0, "u": 0.0, "r": 0.0, "p": BP, "h": BH, "hit": 0, "cd": 0.0, "say": 0.0, "done": false}; loose(); show_(); dress(); buoy.visible = true; g.yaw = BH + PI + 0.5; g.pit = 0.3; g.drag = 3.0; g.first = true; g.sp = 0.0; g.play("horn", -2, 0.3); g.hint("Буксир отводит судно от причала…")
func helm(dt):
	hs.t += dt; hs.cd -= dt; var a = g.axis(); var f := Vector3(sin(hs.h), 0, cos(hs.h))
	if hs.t < 15.0: hs.p.z = lerpf(BP.z, 812.0, smoothstep(0, 15, hs.t))
	else:
		if hs.say == 0.0: hs.say = 1.0; g.hint("Джойстик вперёд и назад: ход. Влево и вправо: руль. Пройди между красным и зелёным буями")
		hs.u += (clampf(-a.y, -0.45, 1.0) * 10.5 - hs.u) * (1 - exp(-dt * (0.16 if absf(a.y) > 0.1 else 0.05))); hs.r += (-a.x * (0.020 + 0.055 * minf(1, absf(hs.u) / 8.0)) - hs.r) * (1 - exp(-dt * 0.9)); hs.h += hs.r * dt; hs.p += f * hs.u * dt
		var B := Basis(Vector3.UP, hs.h)
		for q in [[-10.5, -70], [10.5, -70], [-11, -30], [11, -30], [-11, 20], [11, 20], [-6, 58], [6, 58], [0, 71]]:
			if land(hs.p + B * Vector3(q[0], 0, q[1])):
				hs.p.z += 0.5 if hs.p.z < 830 else 0.0; hs.p -= f * hs.u * dt * 1.5; hs.u *= -0.25; hs.r *= 0.3
				if hs.cd <= 0: hs.cd = 4.0; hs.hit += 1; F.f().hull = maxf(3, F.f().hull - 2); g.shake = 0.25; g.play("tremb", 0); g.hint("Задел берег! Корпус −2%. Отработай назад")
				break
	hs.p.y = BP.y + 0.08 * sin(g.T * 0.5); place(hs.p, hs.h, clampf(-hs.r * hs.u * 0.05, -0.03, 0.03) + 0.005 * sin(g.T * 0.6), 0.003 * sin(g.T * 0.45)); wmat.set_shader_parameter("k", clampf(absf(hs.u) / 8.0, 0, 1))
	g.hero.position = sw(Vector3(0, 23.1, -52.3)); g.hero.rotation = Vector3(0, hs.h, 0); var d = Vector2(hs.p.x - GATE.x, hs.p.z - GATE.z).length(); mark_(d)
	if not hs.done and d < 46: done(true)
	elif not hs.done and (d > 820 or F.f().st != "sea"): done(false)
func mark_(d): # подпись над выходом, за краем экрана показывает сторону
	var c: Camera3D = g.cam; var v = g.ui.R.size; var q := Vector3(GATE.x, 14, GATE.z); var l := c.global_transform.affine_inverse() * q; var p: Vector2 = c.unproject_position(q) * (v / Vector2(c.get_viewport().get_visible_rect().size)); var t := "Выход в море"
	if l.z > -1.0 or p.x < 150 or p.x > v.x - 330: var side := l.x < 0; p = Vector2(150.0 if side else v.x - 330.0, v.y * 0.36); t = "‹ Выход левее" if side else "Выход правее ›"
	mark.visible = not hs.done; mark.text = t + "\n%d м · ход %.0f уз" % [int(d), absf(hs.u) * 1.94]; mark.position = Vector2(p.x - 130, clampf(p.y - 60, 90, v.y * 0.55))
func done(ok):
	mark.visible = false
	hs.done = true; var q = F.f(); var t := "Дальше судно ведёт капитан"
	if ok: var b = 15000 if hs.hit == 0 else 5000; S.d.m += b; S.d.xp += 120; q.rep = minf(100, q.rep + (1.5 if hs.hit == 0 else 0.3)); q.mor = minf(100, q.mor + 4); S.save(); t = ("Чисто вышел в море! +%s, репутация растёт" if hs.hit == 0 else "Вышел в море, но задел берег. +%s") % S.money(b); g.play("done", -4)
	g.play("horn", -3, 0.35); g.fade(func(): buoy.visible = false; vm = "away"; show_(); ashore(); g.hint(t + ". Лоцманский катер вернул тебя на причал"))
func quit_(): if not hs.done: done(false)
func cam_(dt): # вид с мостика или сверху
	var h: float = hs.h; var c = g.cam; var eye: Vector3; var lk: Vector3
	if g.drag < 0: g.yaw += wrapf(h + PI - g.yaw, -PI, PI) * (1 - exp(-dt * 0.9))
	if hv == 1: var y = h + clampf(wrapf(g.yaw - PI - h, -PI, PI), -2.3, 2.3); eye = sw(Vector3(1.1, 24.95, -50.1)); lk = eye + Vector3(sin(y) * cos(g.pit), -sin(g.pit) * 0.7 - 0.05, cos(y) * cos(g.pit)) * 10.0
	else: var p := clampf(g.pit, 0.10, 1.2); lk = sw(Vector3(0, 14, 10)); eye = lk + Vector3(sin(g.yaw) * cos(p), sin(p), cos(g.yaw) * cos(p)) * 165.0; eye.y = maxf(eye.y, 4.0)
	var k = 1.0 if g.first or hv == 1 else 1 - exp(-dt * 6.0); g.first = false; c.position = c.position.lerp(eye, k); g.L = g.L.lerp(lk, k); g.look = lk; g.lp = null; c.fov = 62.0 if hv == 1 else 50.0; c.near = 0.1; if c.position.distance_squared_to(g.L) > 1e-3: c.look_at(g.L)
# ---------- действия
func by(l: Vector3, x, y, z, d) -> bool: return Vector3(l.x - x, (l.y - y) * 1.6, l.z - z).length() < d
func acts() -> Array:
	if g.mode == "helm": return [["Дать гудок", func(): g.play("horn", 0, 0.3), 0], ["Вид сверху" if hv else "Вид с мостика", func(): hv = 1 - hv; g.pit = 0.05 if hv else 0.3; g.yaw = hs.h + PI; g.first = true, 0], ["Отдать штурвал капитану", quit_, 0]] if not hs.done else []
	if not on or near_ > 400 or g.mode != "foot": return []
	var a := []; var p: Vector3 = g.hero.position; var q := P.transform.affine_inverse() * p; var o = F.own(); var f = F.f()
	for i in [1, 2]: var k = "WarehouseGate_%d_Open" % i; if Vector2(q.x - [-47.0, -25.0][i - 1], q.z - 92.0).length() < 6 and still(k): a.append(["Закрыть ворота" if an[k][0] > 0.5 else "Открыть ворота", func(): act_(k); g.play("meth0", -4), 1])
	if vm != "berth":
		if Vector2(q.x - 1.3, q.z - 4).length() < 12 and o: a.append(["Где судно?", func(): g.menu.flt.sub = "main"; g.menu.open("fleet"), 0])
		return a
	var l := sl(p); var st = o and f.st == "port"
	if not o and (Vector2(q.x - 1.3, q.z - 4).length() < 9 or deck(l)): a.append(["Купить это судно", func(): g.menu.open("shop"), 1])
	if not deck(l): return a
	for k in DN: var n = N[k].position; if by(l, n.x, n.y, n.z + 0.5, 1.9) and still(DN[k]): a.append(["Закрыть дверь" if an[DN[k]][0] > 0.5 else "Открыть дверь", func(): act_(DN[k]); g.play("latch", -6), 1])
	if l.y < 8 and absf(l.x) < 7.9 and l.z > -57 and l.z < -47.9:
		a.append(["Подняться на мостик", func(): g.fade(func(): g.hero.position = sw(Vector3(0, 23.1, -52.6)); g.hero.rotation.y = BH; g.yaw = BH + PI; g.first = true), 0])
		if st and not f.chk.get("eng", 0) and l.z < -54 and absf(l.x) < 2.7: a.append(["Осмотреть двигатель", func(): f.chk.eng = 1; g.hero.shot("Reach"); g.play("met0", -6); S.d.xp += 20; S.save(); g.hint("Двигатель %d%%. Масло и давление в норме, в рейсе меньше риск поломки" % f.eng), 1])
	if l.y > 22.5 and l.y < 25 and absf(l.x) < 7.2 and l.z > -57:
		if l.z > -53.2 and absf(l.x) < 3: a.append(["Вывести судно в море", ask_, 1])
		if o: a.append(["Связь с компанией", func(): g.menu.flt.sub = "main"; g.menu.open("fleet"), 0])
		a.append(["Дать гудок", func(): g.play("horn", 0, 0.3), 0]); a.append(["Спуститься на палубу", func(): g.fade(func(): g.hero.position = sw(Vector3(0, 6.3, -52.6)); g.first = true), 0])
	if st and not f.chk.get("lash", 0) and absf(l.x) > 9.3 and l.y < 8:
		for i in 3:
			if absf(l.z - [-30.0, 0.0, 32.0][i]) < 4.5 and not spots_.has(i): a.append(["Проверить крепления (%d из 3)" % (spots_.size() + 1), func(): lash(i), 1])
	for s in [["R", -1.0], ["L", 1.0]]:
		var k = "Anchor_%s_Drop" % s[0]
		if by(l, s[1] * 3.6, 7.9, 54.9, 4.0) and l.x * s[1] > -0.5 and still(k): a.append(["Поднять якорь" if an[k][0] > 0.5 else "Отдать якорь", func(): act_(k); g.play("tremb", -2), 0])
		k = "Lifeboat_%s_Lower" % s[0]
		if by(l, s[1] * 7.0, 9.1, -63.0, 5.2) and l.x * s[1] > 0 and still(k): a.append(["Поднять шлюпку" if an[k][0] > 0.5 else "Спустить шлюпку", func(): boat(k, s[0]), 0])
	return a
func lash(i):
	spots_[i] = 1; g.hero.shot("Reach"); g.play("tin0", -6)
	if spots_.size() < 3: g.hint("Закреплено. Осталось проверить: %d, иди дальше вдоль борта" % (3 - spots_.size()))
	else: F.f().chk.lash = 1; spots_ = {}; S.d.xp += 40; S.save(); g.play("done", -6); g.hint("Крепления в порядке: в этом рейсе груз почти наверняка доедет целым")
func boat(k, s):
	if s == "R" and an[k][0] < 0.5: g.hint("С этой стороны мешает причал. Спускай шлюпку со стороны моря"); return
	act_(k); g.play("l_lift" if false else "meth1", -6)
func ask_(): # с мостика: выбрать рейс и вести самому
	if not F.own(): g.hint("Сначала купи судно в приложении «Маркет»"); return
	if F.f().st != "port": g.hint("Судно сейчас занято"); return
	if an.Anchor_R_Drop[1] > 0 or an.Anchor_L_Drop[1] > 0: g.hint("Сначала подними якорь на носу"); return
	ask = true; g.menu.flt.sub = "job"; g.menu.open("fleet"); g.hint("Выбери рейс, и ты сам выведешь судно")
func sail(c, me) -> bool: # рейс из телефона: me = сам за штурвалом
	if not F.depart(c, int(F.f().spd), me): return false
	spots_ = {}; ask = false
	if me: vm = "wait"; g.menu.close(); g.fade(helm_go)
	elif aboard(): g.menu.close()
	return true
func hold_(): # пока ты на борту, управляющий не отправляет судно
	var h = aboard() and vm == "berth"
	if h and not F.hold and F.own() and F.f().auto and F.f().st == "port": g.hint("Судно подождёт: пока ты на борту, управляющий не начнёт рейс")
	F.hold = h
# ---------- кадр
func step(dt):
	near_ = Vector2(g.cam.position.x - 585.0, g.cam.position.z - 720.0).length(); on = near_ < 420 or g.mode == "helm"; P.visible = near_ < 1500; hold_(); ships(dt)
	if not g.menu.root.visible: ask = false
	for k in an:
		var q = an[k]
		if q[0] != q[1]:
			q[0] = move_toward(q[0], q[1], dt / {"L": 11.0, "A": 5.0, "W": 3.0}.get(k[0], 1.0)); pose(k, q[0])
			if k[0] == "W": var i = int(k[14]); gbox[i][2] = 3.1 if q[0] < 0.5 else 0.0; gbox[i][3] = 0.12 if q[0] < 0.5 else 0.0
	if not on: om.visible = false; return
	N.Radar_1.rotation.y += dt * 2.4; N.Radar_2.rotation.y += dt * 3.3
	if vm in ["out", "in", "helm"]: N.Propeller.rotation.z += dt * 6.0
	for t in mats: t.emission_energy_multiplier = lerpf(0.25, 2.2, g.night)
	if g.mode == "foot" and inp(g.hero.position.x, g.hero.position.z) and g.hero.position.y > 1.5 and g.hero.position.z < 757: safe = g.hero.position
	var l := sl(g.hero.position) if sn.visible else Vector3.ZERO; om.visible = vm in ["berth", "helm"] and sn.visible and absf(l.z + 52.5) < 8 and absf(l.x) < 9 and l.y > 5; om.light_energy = lerpf(0.25, 1.1, g.night)
	if om.visible: om.position = Vector3(0, 8.7 if l.y < 12 else 25.3, -52.5)
