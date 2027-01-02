extends Node3D
# контейнеровоз игрока: стоит в морском порту (port.gd), палубы и мостик, рейсы на виду, выход в море за штурвалом
const DN := {"Door_Deck_R": "Door_Deck_R_Open", "Door_Deck_L": "Door_Deck_L_Open", "Door_Bridge_R": "Door_Bridge_R_Open", "Door_Bridge_L": "Door_Bridge_L_Open"}
const SEA := 1.55 # вода над нулём судна
var g; var w; var S; var F; var J; var O; var sn: Node3D; var N := {}; var G := {}; var on := false; var near_ := 1e9
var BP := Vector3.ZERO; var BH := 0.0; var GATE := Vector3.ZERO; var bt := {}
var an := {}; var mats := []; var stk := []; var nm := []; var om; var od; var buoy: Node3D; var mark: Label; var wake: MeshInstance3D; var wmat: ShaderMaterial
var vm := "berth"; var tv := 0.0; var hs := {}; var hv := 0; var ask := false; var lastn := -1; var lastt := ""; var spots_ := {}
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
	g = m; w = g.w; S = g.S; F = g.menu.flt.F; O = g.port; J = JSON.parse_string(FileAccess.get_file_as_string("res://data/ship.json")); var b := FileAccess.get_file_as_bytes("res://data/ship.bin")
	BP = pw(50, 0, -13.5); BH = O.TH + PI / 2; GATE = lw(520, 300)
	for k in J.col: var q = J.col[k]; G[k] = Grid.new(b.slice(int(q[0]), int(q[0]) + int(q[1]) * 36).to_vector3_array())
	g.outs.append(self); sn = load("res://scn/ship.scn").instantiate(); add_child(sn)
	for o in sn.get_children():
		if o is MeshInstance3D: N[String(o.name)] = o
	for k in J.base: var q = J.base[k]; var o = N[k]; o.position = v3(q[0]); o.quaternion = Quaternion(q[1][0], q[1][1], q[1][2], q[1][3]); o.scale = v3(q[2])
	for o in sn.get_children():
		for i in o.mesh.get_surface_count():
			var t = o.mesh.surface_get_material(i)
			if t.emission_enabled and not mats.has(t): mats.append(t)
	for k in J.anim: an[k] = [0.0, 0.0]; pose(k, 0.0)
	for s in ["R", "L"]: # шлюпка ложится на воду, а не уходит под неё
		var u := 1.0
		pose("Lifeboat_%s_Lower" % s, u)
		while u > 0.3 and N["Lifeboat_" + s].position.y < SEA + 0.1: u -= 0.005; pose("Lifeboat_%s_Lower" % s, u)
		bt[s] = u; pose("Lifeboat_%s_Lower" % s, 0.0)
	stack(); names(); sea_(); om = OmniLight3D.new(); om.omni_range = 9.0; om.light_color = Color("#ffe2bd"); om.visible = false; sn.add_child(om); O.R.deck = deck_top; place(BP, BH); start_()
func v3(a) -> Vector3: return Vector3(a[0], a[1], a[2])
func pw(x, y, z) -> Vector3: var v = O.wld(Vector2(x, z)); return Vector3(v.x, O.Y0 + y, v.y) # порт -> мир
func lw(u, v) -> Vector3: return pw(u, 0, -v) # вдоль причала и в сторону воды
func sl(p: Vector3) -> Vector3: return sn.transform.affine_inverse() * p
func sw(p: Vector3) -> Vector3: return sn.transform * p
func place(p, h, r := 0.0, t := 0.0): sn.transform = Transform3D(Basis(Vector3.UP, h) * Basis(Vector3.RIGHT, t) * Basis(Vector3.BACK, r), p)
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
func deck_top(x, z) -> float: # верх груза на палубе для захвата крана, координаты порта
	var a = x - 50.0; var b = -(z + 13.5); var h := -6.0
	for i in maxi(lastn, 0): var q = od[i][0]; if absf(q.z - a) < 12.1 and absf(q.x - b) < 2.3: h = maxf(h, q.y + 2.60)
	return h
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
		var b := Node3D.new(); b.position = lw(520, 300 + s * 38.0); b.position.y = -1.2; buoy.add_child(b); var c := Color("#d8261c") if s > 0 else Color("#15803a") # выходя в море, красный слева по борту
		for q in [[2.1, 2.1, 1.3, 0.2], [0.30, 1.35, 4.2, 2.9], [0.55, 0.55, 0.9, 5.3]]:
			var o := MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = q[0]; m.bottom_radius = q[1]; m.height = q[2]; m.radial_segments = 20; o.mesh = m; o.position.y = q[3]; var t := StandardMaterial3D.new(); t.albedo_color = c; t.roughness = 0.45; o.material_override = t; b.add_child(o)
			if q[3] > 5: t.emission_enabled = true; t.emission = c; t.emission_energy_multiplier = 3.0
	mark = Label.new(); mark.add_theme_font_override("font", g.ui.f); mark.add_theme_font_size_override("font_size", 18); mark.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.9)); mark.add_theme_constant_override("outline_size", 8); mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; mark.size = Vector2(260, 52); mark.visible = false; mark.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.ui.R.add_child(mark)
	wake = MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(70, 260); wake.mesh = p; wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var s := Shader.new()
	s.code = "shader_type spatial; render_mode blend_mix, depth_draw_never, shadows_disabled; uniform sampler2D n : repeat_enable, filter_linear_mipmap; uniform float k = 0.0; varying vec2 p; void vertex(){ p = VERTEX.xz; } void fragment(){ float b = 78.0 - p.y; float w = b < 0.0 ? 0.0 : mix(1.5, 34.0, clamp(b / 260.0, 0.0, 1.0)) + 9.5 * smoothstep(0.0, 26.0, b); float e = abs(p.x); float q = texture(n, p * 0.045 + vec2(0.0, TIME * 0.05)).r * texture(n, p * 0.11 - vec2(0.0, TIME * 0.09)).r; float side = smoothstep(5.0, 0.0, abs(e - w)) * smoothstep(0.0, 8.0, b) * (1.0 - smoothstep(90.0, 250.0, b)); float aft = (b > 146.0 ? 1.0 : 0.0) * smoothstep(13.0, 4.0, e) * (1.0 - smoothstep(150.0, 255.0, b)); ALBEDO = vec3(0.90, 0.94, 0.96); ROUGHNESS = 0.9; ALPHA = clamp((side * 0.9 + aft) * smoothstep(0.10, 0.42, q) * k, 0.0, 0.85); }"
	wmat = ShaderMaterial.new(); wmat.shader = s; wmat.set_shader_parameter("n", load("res://tex/noise.png")); wmat.render_priority = 1; wake.material_override = wmat; wake.position = Vector3(0, SEA + 0.09, 0); wake.visible = false; sn.add_child(wake)
# ---------- подвижные части: двери, якоря, шлюпки
func pose(k, u):
	for q in J.anim[k]:
		var o = N.get(q[0])
		if o == null: continue
		var T = q[2]; var t = u * T[-1]; var i := 0
		while i < T.size() - 2 and T[i + 1] < t: i += 1
		var a = q[3][i]; var b = q[3][i + 1]; var f = clampf((t - T[i]) / maxf(1e-5, T[i + 1] - T[i]), 0, 1)
		if q[1] == "rotation": var p: Vector3 = o.position; var s: Vector3 = o.scale; o.transform = Transform3D(Basis(Quaternion(a[0], a[1], a[2], a[3]).slerp(Quaternion(b[0], b[1], b[2], b[3]), f)).scaled_local(s), p)
		elif q[1] == "translation": o.position = v3(a).lerp(v3(b), f)
		else: o.scale = v3(a).lerp(v3(b), f)
func act_(k): an[k][1] = 0.0 if an[k][1] > 0.5 else 1.0
func still(k) -> bool: return an[k][0] == an[k][1]
# ---------- ходьба по судну: port.gd спрашивает пол и стены отсюда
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
func at_(x, z) -> Variant: # точка на судне у причала
	if vm != "berth": return null
	var l := sl(Vector3(x, O.ry, z)); return l if absf(l.x) < 14 and absf(l.z) < 74 else null
func deck_y(x, z) -> Variant:
	var l = at_(x, z)
	if l == null: return null
	var h := -99.0
	for a in grids(l): h = maxf(h, a.h(l.x, l.y, l.z, 0.5))
	return h + O.Y0 if h > -50 else null
func deck_push(p: Vector2) -> Vector2:
	var l = at_(p.x, p.y)
	if l == null: return p
	for a in grids(l): l = a.push(l, 0.28)
	var v := sw(l); return Vector2(v.x, v.z)
func cam_d(a: Vector3, b: Vector3, d: float) -> float: # камера не проходит сквозь борта и каюты
	if vm != "berth" or at_(a.x, a.z) == null: return d
	var n := (b - a).normalized(); var k := 0.4
	while k < d:
		var l := sl(a + n * k)
		if G.ship.hit(l, 0.12) or G["in"].hit(l, 0.12) or l.y > 9.4 and l.y < 9.4 + 2.6 * ceilf(lastn / 42.0) and absf(l.x) < 9.6 and absf(l.z) < 43.5: return maxf(0.5, k - 0.3)
		k += 0.2
	return d
func ashore(): var h = g.hero; h.position = pw(-3, 3.0, 6); h.rotation = Vector3(0, BH + 1.9, 0); g.yaw = h.rotation.y + PI; g.sp = 0.0; g.air = false; g.first = true; g.mode = "foot"
func gate() -> Vector2: return O.wld(Vector2(44, 134))
func ride(id := -1):
	if g.mode != "foot" and g.mode != "drive" or g.w.room != null: g.hint("Сначала закончи текущее дело"); return
	if g.mode == "drive": g.hint("Выйди из машины, чтобы вызвать такси"); return
	if id >= 0 and vm != "helm" and F.by(id) != null and F.by(id).st != "sea" and not aboard(): sid = id; vm = "berth"; dress(); show_()
	if g.life.pay(450): g.menu.close(); g.fade(func(): ashore(); g.hint("Приехали: морской порт. Трап судна перед тобой" if vm == "berth" else "Приехали: морской порт. Судно в рейсе, вернётся через %s" % F.dur(F.f().t1 - F.now()) if F.own() else "Приехали: морской порт"))
# ---------- где сейчас судно
var sid := -1; var road_ := [] # sid: номер судна, которое сейчас показано у причала; road_: остальные стоят на рейде
var jb = null # судно работодателя на время смены капитана
func shift(co, pay_): jb = {"id": -9, "cls": 1, "name": ["АРГО", "МИРАЖ", "ДЕЛЬТА", "ЗАРЯ", "ОРИОН"][randi() % 5], "st": "port", "chk": {}, "hull": 96.0, "eng": 90.0, "auto": 0, "ct": {"n": 560, "p": 1, "b": 0}, "ask": null, "evs": [], "mor": 70.0, "co": co, "pay": pay_, "new": 0}; sid = -9; vm = "berth"; spots_ = {}; lastt = ""; dress(); show_(); g.hint("Смена началась. Судно «%s» ждёт у причала: проверь двигатель и крепления" % jb.name)
func D() -> Dictionary: # показанное судно
	if jb != null: return jb
	var q = F.by(sid); return q if q != null else F.f()
func turn(): # если у причала пусто, подходит следующее судно
	if jb != null: sid = -9; return
	if not F.own(): sid = -1; return
	if F.by(sid) == null: sid = -1
	if sid >= 0 and (D().st != "sea" or vm in ["out", "in", "helm", "wait"]): return
	var b = null
	for q in F.L():
		if q.st != "sea": b = q; break
	if b == null: # все в море: показываем то, что вернётся первым
		for q in F.L():
			if b == null or q.t1 < b.t1: b = q
	if b != null and int(b.id) != sid: sid = int(b.id); vm = "berth" if b.st != "sea" else "away"; dress(); show_()
func raid(): # суда в порту, которым не хватило причала, ждут на якоре
	var A = F.L().filter(func(q): return q.st != "sea" and int(q.id) != sid).slice(0, 3) if F.own() and O.on else []
	while road_.size() < A.size():
		var o = load("res://scn/ship.scn").instantiate(); for n in ["Interior", "Details"]: o.get_node(n).queue_free()
		add_child(o); road_.append([o, -1])
	for i in road_.size():
		var z = road_[i]; z[0].visible = i < A.size()
		if i < A.size():
			if z[1] != int(A[i].id): z[1] = int(A[i].id); paint_(z[0], int(A[i].cls))
			var p = lw(-230.0 + i * 210.0, 205.0 + (i % 2) * 70.0); p.y = BP.y + 0.08 * sin(g.T * 0.5 + i); z[0].transform = Transform3D(Basis(Vector3.UP, BH + 0.5 - i * 0.25), p)
func paint_(o, c): # цвет корпуса зависит от класса
	var h = o.get_node("Hull"); var t = ["", "", "_b", "_g", "_k"][c]
	if t == "": h.material_override = null; return
	if not hmat.has(c): var m = h.mesh.surface_get_material(0).duplicate(); m.albedo_texture = load("res://tex/sh_hull%s.webp" % t); hmat[c] = m
	h.material_override = hmat[c]
var hmat := {}
func start_():
	turn(); var o = F.own(); var q = D()
	if o and q.st == "sea": var a = F.now() - q.t0; var b = q.t1 - F.now(); vm = "out" if a < 190 else "in" if b < 200 and calm(q) else "away"; tv = a if vm == "out" else b
	dress(); show_()
func calm(q) -> bool: return q.ask == null and not q.evs.any(func(e): return not e.get("ok", 0))
func dress(): # имя и груз
	var o = F.own() or jb != null; var q = D(); var t = String(q.name).to_upper() if o else "ONYX STAR"
	paint_(sn, int(q.cls) if o else 1)
	if t != lastt:
		lastt = t
		for l in nm: l.text = t
	load_((0 if q.ct.get("b", 0) else clampi(roundi(float(q.ct.n) / (F.cl(q)[2] * 1.285) * 126.0), 10, 126)) if o and q.ct != null else 0 if o and F.bulk(q) else 34)
func show_ship():
	turn(); vm = "berth" if not F.own() or D().st != "sea" else vm; dress(); show_()
func show_(): sn.visible = vm != "away"; wake.visible = vm in ["out", "in", "helm"]; O.R.nd("Mooring_Lines").visible = vm == "berth"; O.R.ship_in = vm == "berth"; if vm == "berth": place(BP, BH)
func dist_(t: float) -> float: return 0.11 * t * t if t < 41 else 185.0 + 9.0 * (t - 41)
func track(t, out): # путь по времени в осях причала: отойти, дать ход, уйти вниз по каналу
	var v := lerpf(13.5, 52.0, smoothstep(0, 16, t)); var d := dist_(maxf(0, t - 14)); var k := minf(1.0, maxf(0, t - 14) / 41.0); var u := 50.0; var a := 0.0
	if out:
		if d < 60: u += d
		else: var R := 500.0; a = minf((d - 60) / R, 0.35); var q := maxf(0, d - 60 - R * 0.35); u = 110 + R * sin(a) + cos(a) * q; v = 52 + R - R * cos(a) + sin(a) * q
	elif d < 40: u -= d
	else: var R := 119.0; a = minf((d - 40) / R, PI); u = 10 - R * sin(a) + maxf(0, d - 40 - R * PI); v = 52 + R - R * cos(a); a = -a
	var p := lw(u, v); p.y = BP.y + 0.10 * sin(g.T * 0.5) * k; place(p, BH + a, 0.008 * sin(g.T * 0.6) * k, 0.004 * sin(g.T * 0.45) * k); wmat.set_shader_parameter("k", k)
func ships(dt):
	turn(); var o = F.own() or jb != null; var q = D(); var far_ = g.hero.position.distance_to(BP) > 1100 and g.mode != "helm"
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
			if b < 200 and calm(q) and not far_: vm = "in"; tv = b
		elif vm == "in":
			if b < tv: tv = move_toward(tv, maxf(b, 15.0), dt * 2.5)
	if vm in ["out", "in"]: track(tv, vm == "out")
	if vm != v0: dress(); show_()
func loose(): # перед выходом: якоря и шлюпки на место, груз с крана уходит с судном
	for s in ["R", "L"]: an["Anchor_%s_Drop" % s][1] = 0.0; an["Lifeboat_%s_Lower" % s][1] = 0.0
	var n = O.R.take_deck()
	if n > 0 and F.own(): F.K().kas += n * 900.0; F.say("Ты сам погрузил контейнеров: %d. В кассу +%s" % [n, S.money(n * 900)])
# ---------- за штурвалом
const BK := [[-633, 596], [-520, 622], [-443, 640], [-358, 664], [-70, 731], [-60, 736], [441, 736], [442, 762], [900, 762]]
func land(p: Vector3) -> bool: # берег, причал, баржа, паром
	var q = O.loc(p.x, p.z); var v = -q.y
	if p.z > 1046 or g.ext.on_deck(p.x, p.z): return true
	if q.x > -176 and q.x < 156: return v < 1.2 or q.x > -134 and q.x < -56 and v < 15.0
	if p.x < -633: return p.z < 545.0 + (p.x + 900.0) * 0.20974
	for i in BK.size() - 1: if p.x < BK[i + 1][0]: return p.z < lerpf(BK[i][1], BK[i + 1][1], (p.x - BK[i][0]) / float(BK[i + 1][0] - BK[i][0])) + 2.0
	return false
func helm_go(): # швартовы отданы
	g.mode = "helm"; vm = "helm"; hv = 0; hs = {"t": 0.0, "u": 0.0, "r": 0.0, "p": BP, "h": BH, "hit": 0, "cd": 0.0, "say": 0.0, "done": false}; loose(); show_(); dress(); buoy.visible = true; g.yaw = BH + PI + 0.5; g.pit = 0.3; g.drag = 3.0; g.first = true; g.sp = 0.0; g.play("horn", -2, 0.3); g.hint("Буксир отводит судно от причала…")
func helm(dt):
	hs.t += dt; hs.cd -= dt; var a = g.axis(); var f := Vector3(sin(hs.h), 0, cos(hs.h))
	if hs.t < 15.0: hs.p = lw(50, lerpf(13.5, 52.0, smoothstep(0, 15, hs.t)))
	else:
		if hs.say == 0.0: hs.say = 1.0; g.hint("Джойстик вперёд и назад: ход. Влево и вправо: руль. Пройди между красным и зелёным буями")
		hs.u += (clampf(-a.y, -0.45, 1.0) * 10.5 - hs.u) * (1 - exp(-dt * (0.16 if absf(a.y) > 0.1 else 0.05))); hs.r += (-a.x * (0.020 + 0.055 * minf(1, absf(hs.u) / 8.0)) - hs.r) * (1 - exp(-dt * 0.9)); hs.h += hs.r * dt; hs.p += f * hs.u * dt
		var B := Basis(Vector3.UP, hs.h)
		for q in [[-10.5, -70], [10.5, -70], [-11, -30], [11, -30], [-11, 20], [11, 20], [-6, 58], [6, 58], [0, 71]]:
			if land(hs.p + B * Vector3(q[0], 0, q[1])):
				hs.p.z += 0.5 if hs.p.z < 820 else -0.5; hs.p -= f * hs.u * dt * 1.5; hs.u *= -0.25; hs.r *= 0.3
				if hs.cd <= 0: hs.cd = 4.0; hs.hit += 1; D().hull = maxf(3, D().hull - 2); g.shake = 0.25; g.play("tremb", 0); g.hint("Задел берег! Корпус −2%. Отработай назад")
				break
	hs.p.y = BP.y + 0.08 * sin(g.T * 0.5); place(hs.p, hs.h, clampf(-hs.r * hs.u * 0.05, -0.03, 0.03) + 0.005 * sin(g.T * 0.6), 0.003 * sin(g.T * 0.45)); wmat.set_shader_parameter("k", clampf(absf(hs.u) / 8.0, 0, 1))
	g.hero.position = sw(Vector3(0, 23.1, -52.3)); g.hero.rotation = Vector3(0, hs.h, 0); var d = Vector2(hs.p.x - GATE.x, hs.p.z - GATE.z).length(); mark_(d)
	if not hs.done and d < 46: done(true)
	elif not hs.done and (d > 900 or D().st != "sea"): done(false)
func mark_(d): # подпись над выходом, за краем экрана показывает сторону
	var c: Camera3D = g.cam; var v = g.ui.R.size; var q := Vector3(GATE.x, 14, GATE.z); var l := c.global_transform.affine_inverse() * q; var p: Vector2 = c.unproject_position(q) * (v / Vector2(c.get_viewport().get_visible_rect().size)); var t := "Выход в море"
	if l.z > -1.0 or p.x < 150 or p.x > v.x - 330: var side := l.x < 0; p = Vector2(150.0 if side else v.x - 330.0, v.y * 0.36); t = "‹ Выход левее" if side else "Выход правее ›"
	mark.visible = not hs.done; mark.text = t + "\n%d м · ход %.0f уз" % [int(d), absf(hs.u) * 1.94]; mark.position = Vector2(p.x - 130, clampf(p.y - 60, 90, v.y * 0.55))
func done(ok):
	mark.visible = false
	hs.done = true; var q = D(); var t := "Дальше судно ведёт капитан"
	if jb != null:
		var v = jb.pay * (1.0 if hs.hit == 0 else maxf(0.5, 1.0 - 0.12 * hs.hit)) if ok else 0.0; var J = g.menu.jobs
		if ok: var n = J.salary(v, "Зарплата: " + jb.co); J.worked("cap"); S.d.xp += 200; S.save(); g.play("done", -4); t = "%s Зарплата на карту %s, налог %s" % ["Чистый выход!" if hs.hit == 0 else "Касаний берега: %d, часть зарплаты удержали." % hs.hit, S.money(n), S.money(roundf(v / 10) * 10 - n)]
		else: t = "Смена не зачтена: судно вывел другой капитан"
		g.play("horn", -3, 0.35); g.fade(func(): buoy.visible = false; jb = null; sid = -1; vm = "away"; ashore(); turn(); show_(); g.hint(t)); return
	if ok: var b = 15000 if hs.hit == 0 else 5000; g.menu.bank.add(b, "Премия за выход в море"); S.d.xp += 120; F.rp(1.5 if hs.hit == 0 else 0.3); q.mor = minf(100, q.mor + 4); S.save(); t = ("Чисто вышел в море! +%s, репутация растёт" if hs.hit == 0 else "Вышел в море, но задел берег. +%s") % S.money(b); g.play("done", -4)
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
	if not on or g.mode != "foot" or w.room != null: return []
	var a := []; var p: Vector3 = g.hero.position; var v = O.loc(p.x, p.z); var o = F.own() or jb != null; var f = D(); var foot_ = Vector2(v.x - 1.3, v.y - 4).length()
	if vm != "berth":
		if foot_ < 12 and o and jb == null: a.append(["Где судно?", func(): F.pick(sid); g.menu.flt.sub = "ship"; g.menu.open("fleet"), 0])
		return a
	var l := sl(p); var st = o and f.st == "port"
	if not o and (foot_ < 9 or deck(l)): a.append(["Купить это судно", func(): g.menu.open("shop"), 1])
	if not deck(l): return a
	if l.y < 8 and absf(l.x) < 7.9 and l.z > -57 and l.z < -47.9:
		a.append(["Подняться на мостик", func(): g.fade(func(): g.hero.position = sw(Vector3(0, 23.1, -52.6)); g.hero.rotation.y = BH; g.yaw = BH + PI; g.first = true), 0])
		if st and not f.chk.get("eng", 0) and l.z < -54 and absf(l.x) < 2.7: a.append(["Осмотреть двигатель", func(): f.chk.eng = 1; g.hero.shot("Reach"); g.play("met0", -6); S.d.xp += 20; S.save(); g.hint("Двигатель %d%%. Масло и давление в норме, в рейсе меньше риск поломки" % f.eng), 1])
	if l.y > 22.5 and l.y < 25 and absf(l.x) < 7.2 and l.z > -57:
		if l.z > -53.2 and absf(l.x) < 3: a.append(["Вывести судно в море", ask_, 1])
		if o and jb == null: a.append(["Связь с компанией", func(): F.pick(sid); g.menu.flt.sub = "ship"; g.menu.open("fleet"), 0])
		a.append(["Дать гудок", func(): g.play("horn", 0, 0.3), 0]); a.append(["Спуститься на палубу", func(): g.fade(func(): g.hero.position = sw(Vector3(0, 6.3, -52.6)); g.first = true), 0])
	if st and not f.chk.get("lash", 0) and absf(l.x) > 9.3 and l.y < 8:
		for i in 3:
			if absf(l.z - [-30.0, 0.0, 32.0][i]) < 4.5 and not spots_.has(i): a.append(["Проверить крепления (%d из 3)" % (spots_.size() + 1), func(): lash(i), 1])
	for s in [["R", -1.0], ["L", 1.0]]:
		var k = "Anchor_%s_Drop" % s[0]
		if by(l, s[1] * 3.6, 7.9, 54.9, 4.0) and l.x * s[1] > -0.5 and still(k): a.append(["Поднять якорь" if an[k][0] > 0.5 else "Отдать якорь", func(): act_(k); g.play("tremb", -2), 0])
		k = "Lifeboat_%s_Lower" % s[0]
		if by(l, s[1] * 7.0, 9.1, -63.0, 5.2) and l.x * s[1] > 0 and still(k): a.append(["Поднять шлюпку" if an[k][0] > 0.1 else "Спустить шлюпку", func(): boat(k, s[0]), 0])
	return a
func lash(i):
	spots_[i] = 1; g.hero.shot("Reach"); g.play("tin0", -6)
	if spots_.size() < 3: g.hint("Закреплено. Осталось проверить: %d, иди дальше вдоль борта" % (3 - spots_.size()))
	else: D().chk.lash = 1; spots_ = {}; S.d.xp += 40; S.save(); g.play("done", -6); g.hint("Крепления в порядке: в этом рейсе груз почти наверняка доедет целым")
func boat(k, s):
	if s == "R" and an[k][0] < 0.1: g.hint("С этой стороны мешает причал. Спускай шлюпку со стороны моря"); return
	an[k][1] = 0.0 if an[k][1] > 0.1 else bt[s]; g.play("meth1", -6)
func ask_(): # с мостика: выбрать рейс и вести самому
	if jb != null:
		if not jb.chk.get("eng", 0): g.hint("Сначала осмотри двигатель: спустись на палубу и зайди внутрь"); return
		if not jb.chk.get("lash", 0): g.hint("Сначала проверь крепления вдоль борта, три места"); return
		if an.Anchor_R_Drop[1] > 0 or an.Anchor_L_Drop[1] > 0: g.hint("Сначала подними якорь на носу"); return
		jb.st = "sea"; spots_ = {}; vm = "wait"; g.fade(helm_go); return
	if not F.own(): g.hint("Сначала открой СК в «Стакане» и купи судно в «Маркете»"); return
	if D().st != "port": g.hint("Судно сейчас занято"); return
	if an.Anchor_R_Drop[1] > 0 or an.Anchor_L_Drop[1] > 0: g.hint("Сначала подними якорь на носу"); return
	ask = true; F.pick(sid); g.menu.flt.sub = "job"; g.menu.open("fleet"); g.hint("Выбери рейс, и ты сам выведешь судно")
func sail(c, me) -> bool: # рейс из телефона: me = сам за штурвалом
	if me and int(F.f().id) != sid: g.hint("Сам ты выведешь только судно у причала: «%s»" % D().name); return false
	if not F.depart(c, int(F.f().spd), me): return false
	if int(F.f().id) != sid: return true
	spots_ = {}; ask = false
	if me: vm = "wait"; g.menu.close(); g.fade(helm_go)
	elif aboard(): g.menu.close()
	return true
func hold_(): # пока ты на борту, управляющий не отправляет судно
	var h = aboard() and vm == "berth"
	if h and F.hold < 0 and F.own() and D().auto and D().st == "port": g.hint("Судно подождёт: пока ты на борту, управляющий не начнёт рейс")
	F.hold = sid if h else -1
# ---------- кадр
func step(dt):
	near_ = Vector2(g.cam.position.x - BP.x, g.cam.position.z - BP.z).length(); on = near_ < 460 or g.mode == "helm"; hold_(); ships(dt); sn.visible = vm != "away" and (O.on or g.mode == "helm"); raid()
	if not g.menu.root.visible: ask = false
	for k in an:
		var q = an[k]
		if q[0] != q[1]: q[0] = move_toward(q[0], q[1], dt / {"L": 11.0, "A": 5.0}.get(k[0], 0.8)); pose(k, q[0])
	if not on: om.visible = false; return
	N.Radar_1.rotation.y += dt * 2.4; N.Radar_2.rotation.y += dt * 3.3
	if vm in ["out", "in", "helm"]: N.Propeller.rotation.z += dt * 6.0
	for t in mats: t.emission_energy_multiplier = lerpf(0.25, 2.2, g.night)
	var l := sl(g.hero.position) if sn.visible else Vector3(0, -50, 0)
	for k in DN: var n = N[k].position; an[DN[k]][1] = 1.0 if vm == "berth" and g.mode == "foot" and by(l, n.x, n.y, n.z + 0.5, 2.5) else 0.0 # двери открываются сами
	om.visible = vm in ["berth", "helm"] and sn.visible and absf(l.z + 52.5) < 8 and absf(l.x) < 9 and l.y > 5; om.light_energy = lerpf(0.25, 1.1, g.night)
	if om.visible: om.position = Vector3(0, 8.7 if l.y < 12 else 25.3, -52.5)
