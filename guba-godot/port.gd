extends Node3D
# Морской порт к западу от города: земля и вода, дорога от тупика, ходьба по этажам, краны, контейнеры, шлюпки
const O := Vector2(-740.6, 575.0) # начало порта: линия причала, x порта смотрит на запад, z в сторону суши
const TH := 2.9348
const Y0 := -2.75 # площадка порта вровень с городом, вода у причала на 1.55 м выше нуля порта
const GY := 0.25
const RY := 0.24
const SEA := 1.55
const HW := 4.5
const ROAD := [Vector2(-193, 63.6), Vector2(-181, 64.2), Vector2(-181, 150), Vector2(40, 150)]
const DOORS := ["Door_Deck_R", "Door_Deck_L", "Door_Bridge_R", "Door_Bridge_L"]
var g; var w; var C := cos(TH); var S := sin(TH); var R; var ship: Node3D; var on := false; var ry := 0.3; var car := true; var last = null; var rd := PackedVector2Array(); var rmap := PackedVector2Array(); var yard := PackedVector2Array(); var lmat := []; var ln := -1.0; var cr := ""; var want := ""; var cab := false; var hp := Vector3.ZERO; var an := {}; var boat := {}; var cyl := CylinderShape3D.new(); var tid := 0.0; var mast := []; var ct = null
func loc(x, z) -> Vector2: var a = x - O.x; var b = z - O.y; return Vector2(a * C - b * S, a * S + b * C)
func wld(q: Vector2) -> Vector2: return Vector2(O.x + q.x * C + q.y * S, O.y - q.x * S + q.y * C)
func setup(m):
	g = m; w = g.w; rd = smooth(); for q in rd: rmap.append(wld(q))
	for q in [Vector2(-172, 0), Vector2(152, 0), Vector2(152, 128), Vector2(-172, 128)]: yard.append(wld(q))
	R = load("res://port/logic.gd").new(); R.data_path = "res://data/port.json"; R.add_child(load("res://port/port.glb").instantiate()); R.position = Vector3(O.x, Y0, O.y); R.rotation.y = TH; R.player = g.hero; add_child(R)
	ship = load("res://port/ship.glb").instantiate(); add_child(ship); R.place_ship(ship); R.nd("Barge_1").position.y += 1.3
	R.message.connect(func(t): if on and g.mode != "crane" and inside(g.focus()): g.hint(t))
	R.case_opened.connect(func(_i, l): g.hint("%s: %s" % [l.rarity_name, l.name.to_lower()]))
	for o in R.find_children("*", "MeshInstance3D", true, false) + ship.find_children("*", "MeshInstance3D", true, false):
		for i in o.mesh.get_surface_count():
			var k = o.mesh.surface_get_material(i)
			if k is StandardMaterial3D and k.resource_name in ["Lights", "Windows"] and not lmat.has(k): lmat.append(k)
	for n in ["Interior", "Details", "Radar_1", "Radar_2"]: var o = ship.find_child(n, true, false); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if n == "Interior": o.visibility_range_end = 110.0
	anims(); land(); road_mesh(); clean(); posts(); w.port = self; show_(false)
	g.menu.poi.p.append(["Морской порт", wld(Vector2(44, 134)).x, wld(Vector2(44, 134)).y, "ship", "#1a73e8", "Морской порт", 0])
func late(): # навигатор строится позже карты
	for l in mast: l[2] = 11.0 # ореол у прожектора наверху, а сам свет ниже, иначе до земли не достаёт
	var A = g.nav.A; var p = A.get_closest_point(wld(Vector2(-190, 63.6))); var id := 980000
	for i in rd.size():
		if i % 4 and i < rd.size() - 1: continue
		A.add_point(id, wld(rd[i])); A.connect_points(p, id); p = id; id += 1
	A.add_point(id, wld(Vector2(44, 134))); A.connect_points(p, id)
func smooth() -> PackedVector2Array: # дорога с закруглёнными углами, шаг около 3 м
	var L := PackedVector2Array([ROAD[0]])
	for i in range(1, ROAD.size() - 1):
		var a = ROAD[i] + (ROAD[i - 1] - ROAD[i]).normalized() * 10.0; var b = ROAD[i] + (ROAD[i + 1] - ROAD[i]).normalized() * 10.0
		for k in 9: var t = k / 8.0; L.append(a.lerp(ROAD[i], t).lerp(ROAD[i].lerp(b, t), t))
	L.append(ROAD[-1]); var o := PackedVector2Array()
	for i in L.size() - 1:
		var n = maxi(1, roundi(L[i].distance_to(L[i + 1]) / 3.0))
		for k in n: o.append(L[i].lerp(L[i + 1], float(k) / n))
	o.append(L[-1]); return o
func plaza(q: Vector2) -> bool: return q.x > 29.0 and q.x < 59.0 and q.y > 126.0 and q.y < 187.0
func on_road(q: Vector2, m := 0.0) -> bool:
	if plaza(q): return true
	if q.x < -198 or q.x > 45 or q.y < 55 or q.y > 158: return false
	for i in rd.size() - 1:
		if Geometry2D.get_closest_point_to_segment(q, rd[i], rd[i + 1]).distance_squared_to(q) < (HW + m) * (HW + m): return true
	return false
func ramp(x) -> float: return lerpf(0.0, RY, clampf((x + 193.0) / 5.5, 0, 1))
# ---------- земля, вода, дорога
func quad(st, a, b, c, d):
	for v in [a, b, c, a, c, d]: st.set_normal(Vector3.UP); st.set_uv(Vector2(v.x, v.z)); st.set_color(Color.WHITE); st.add_vertex(v)
func mesh(st, m, sh := false) -> MeshInstance3D: st.generate_tangents(); var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); return o
func tool() -> SurfaceTool: var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); return s
func land():
	var snow = null; var wat = null
	for o in g.outs[0].find_children("*", "MeshInstance3D", true, false):
		var k = o.material_override if o.material_override else o.mesh.surface_get_material(0)
		if k == null: continue
		if o.name == "G_Snow": snow = k
		elif String(k.resource_name) == "Water": wat = k
	var s := tool(); var x = -900.0 # берег продолжается за старым краем карты, вдали его прячет туман
	while x > -1500.0:
		var z = 540.0 + (x + 900.0) * 0.20974; var z2 = z - 100.0 * 0.20974
		for zz in range(-500, 400, 100): quad(s, Vector3(x - 100, 0.2, zz), Vector3(x, 0.2, zz), Vector3(x, 0.2, zz + 100), Vector3(x - 100, 0.2, zz + 100))
		quad(s, Vector3(x - 100, 0.2, 400), Vector3(x, 0.2, 400), Vector3(x, 0.2, z), Vector3(x - 100, 0.2, z2)); quad(s, Vector3(x - 100, 0.2, z2), Vector3(x, 0.2, z), Vector3(x, -1.6, z + 4), Vector3(x - 100, -1.6, z2 + 4)); x -= 100.0
	mesh(s, snow); s = tool(); quad(s, Vector3(-1500, -1.2, 400), Vector3(-600, -1.2, 400), Vector3(-600, -1.2, 599), Vector3(-1500, -1.2, 599)); mesh(s, wat)
func p3(q: Vector2, y) -> Vector3: var v = wld(q); return Vector3(v.x, y, v.y)
func road_mesh():
	var k = null
	for o in R.find_children("*", "MeshInstance3D", true, false):
		for i in o.mesh.get_surface_count(): if String(o.mesh.surface_get_material(i).resource_name) == "Asphalt": k = o.mesh.surface_get_material(i)
	k = k.duplicate(); k.uv1_triplanar = true; k.uv1_world_triplanar = true; k.uv1_scale = Vector3.ONE * 0.11; k.vertex_color_use_as_albedo = false
	var s := tool(); var ed := tool(); var L := []
	for i in rd.size():
		var d = (rd[mini(i + 1, rd.size() - 1)] - rd[maxi(i - 1, 0)]).normalized(); L.append(Vector2(-d.y, d.x))
	for i in rd.size() - 1:
		var a = rd[i]; var b = rd[i + 1]; var ya = ramp(a.x) if i < 12 else RY; var yb = ramp(b.x) if i < 12 else RY
		if i == 0: ya = 0.02
		quad(s, p3(a - L[i] * HW, ya), p3(b - L[i + 1] * HW, yb), p3(b + L[i + 1] * HW, yb), p3(a + L[i] * HW, ya))
		if a.x > 27.0: continue
		for e in [-1, 1]: # светлая полоса по краю
			if i > 2: quad(ed, p3(a + L[i] * e * 4.15 - L[i] * 0.06, ya + 0.012), p3(b + L[i + 1] * e * 4.15 - L[i + 1] * 0.06, yb + 0.012), p3(b + L[i + 1] * e * 4.15 + L[i + 1] * 0.06, yb + 0.012), p3(a + L[i] * e * 4.15 + L[i] * 0.06, ya + 0.012))
		if i % 3 == 1: quad(ed, p3(a - L[i] * 0.07, ya + 0.012), p3(b - L[i + 1] * 0.07, yb + 0.012), p3(b + L[i + 1] * 0.07, yb + 0.012), p3(a + L[i] * 0.07, ya + 0.012))
	quad(s, p3(Vector2(29, 128), RY + 0.002), p3(Vector2(59, 128), RY + 0.002), p3(Vector2(59, 187), RY + 0.002), p3(Vector2(29, 187), RY + 0.002)); mesh(s, k).name = "Road"
	for z in range(129, 168, 5): if absf(z - 150) > 6: quad(ed, p3(Vector2(43.93, z), RY + 0.014), p3(Vector2(44.07, z), RY + 0.014), p3(Vector2(44.07, z + 2.5), RY + 0.014), p3(Vector2(43.93, z + 2.5), RY + 0.014))
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.80, 0.80, 0.78); wm.roughness = 0.8; wm.cull_mode = BaseMaterial3D.CULL_DISABLED; k.cull_mode = BaseMaterial3D.CULL_DISABLED; mesh(ed, wm)
func clean(): # деревья не растут на площадке и на дороге
	for o in g.outs[0].find_children("*", "MultiMeshInstance3D", true, false) + g.outs[1].find_children("*", "MultiMeshInstance3D", true, false):
		var mm = o.multimesh; var T = o.global_transform if o.is_inside_tree() else o.transform
		for i in mm.instance_count:
			var t = mm.get_instance_transform(i); var v = T * t.origin; var q = loc(v.x, v.z)
			if q.x > -175 and q.x < 155 and q.y > -8 and q.y < 131 or q.x < 60 and on_road(q, 1.5) and q.x > -188: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), t.origin - Vector3(0, 50, 0)))
func posts(): # фонари: мачты порта и столбы вдоль новой дороги
	for m in [[-20, 31], [-20, 84.5], [64, 31.2], [64, 58.5], [134.6, 31], [134.6, 84.5], [-76, 31], [-150, 29]]: var v = wld(Vector2(m[0], m[1])); var l = [v.x, v.y, 23.8]; w.C.lamps.append(l); mast.append(l)
	for x in range(-30, 140, 24): var v = wld(Vector2(x, 90.0)); w.C.lamps.append([v.x, v.y, 7.2])
	var L := []; var d := 0.0
	for i in range(8, rd.size() - 1):
		d += rd[i].distance_to(rd[i - 1])
		if d < 30.0 or plaza(rd[i]): continue
		d = 0.0; var t = (rd[i + 1] - rd[i]).normalized(); var n = Vector2(-t.y, t.x); var q = rd[i] + n * 5.7; L.append([q, -n])
	for q in [Vector2(27.5, 133), Vector2(60.5, 133), Vector2(27.5, 172), Vector2(60.5, 172)]: L.append([q, Vector2(1 if q.x < 44 else -1, 0)]) # у ворот и на развороте
	var me := ArrayMesh.new(); var s := tool(); var sides = 6
	for z in sides:
		var a = TAU * z / sides; var b = TAU * (z + 1) / sides; var A = Vector3(cos(a), 0, sin(a)); var B = Vector3(cos(b), 0, sin(b))
		for v in [A * 0.09, B * 0.09, B * 0.055 + Vector3.UP * 6.6, A * 0.09, B * 0.055 + Vector3.UP * 6.6, A * 0.055 + Vector3.UP * 6.6]: s.set_normal(Vector3(v.x, 0, v.z).normalized()); s.add_vertex(v)
	s.commit(me); var bm := BoxMesh.new(); bm.size = Vector3(1.7, 0.09, 0.2); var sf := SurfaceTool.new(); sf.append_from(bm, 0, Transform3D(Basis(), Vector3(0.75, 6.62, 0))); sf.commit(me); var mt := StandardMaterial3D.new(); mt.albedo_color = Color("#3a4148"); mt.metallic = 0.4; mt.roughness = 0.5; mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = L.size()
	for i in L.size():
		var v = wld(L[i][0]); var e = wld(L[i][0] + L[i][1]) - v; mm.set_instance_transform(i, Transform3D(Basis(Vector3(e.x, 0, e.y), Vector3.UP, Vector3(-e.y, 0, e.x)), Vector3(v.x, 0.15, v.y))); var l = v + e * 1.4; w.C.lamps.append([l.x, l.y, 6.7]); w.ad(w.gd, v.x, v.x, v.y, v.y, 2.6, PackedFloat32Array([v.x, v.y, 0.16, 0.0, 1.0]))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = mt; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
# ---------- анимации корабля
func anims():
	var src: AnimationPlayer = ship.find_child("AnimationPlayer", true, false)
	for n in src.get_animation_list():
		if n.begins_with("Propeller") or n.begins_with("Anchor") or n.begins_with("Gangway"): continue
		var p := AnimationPlayer.new(); src.get_parent().add_child(p); p.root_node = p.get_path_to(src.get_node(src.root_node)); var b := AnimationLibrary.new(); b.add_animation(n, R.own_tracks(src.get_animation(n))); p.add_animation_library("", b); p.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS; an[String(n)] = {"p": p, "o": false, "t": 0.0}
		if n.begins_with("Radar"): src.get_animation(n).loop_mode = Animation.LOOP_LINEAR; p.play(n)
	src.stop()
	for s in ["R", "L"]: # вода здесь выше нуля корабля: шлюпка останавливается на ней
		var k = "Lifeboat_%s_Lower" % s; var p = an[k].p; var o = ship.find_child("Lifeboat_" + s, true, false); var T = p.get_animation(k).length; p.play(k); p.seek(T, true); var y = o.position.y + SEA; var t = T
		while t > 0.0 and o.position.y < y: t -= 0.05; p.seek(t, true)
		p.seek(0.0, true); p.stop(); boat[s] = t
func swing(k, open): an[k].o = open
func play_an(dt): # двери и шлюпки двигаем сами: так их можно развернуть на полпути
	for k in an:
		var a = an[k]
		if k.begins_with("Radar"): continue
		var e = (boat[k.substr(9, 1)] if k.begins_with("Life") else a.p.get_animation(k).length) if a.o else 0.0
		if absf(a.t - e) < 1e-4: continue
		a.t = move_toward(a.t, e, dt)
		if a.p.current_animation != k: a.p.speed_scale = 0.0; a.p.play(k)
		a.p.seek(a.t, true)
# ---------- покрытие и столкновения: порт многоэтажный, поэтому высоту ищем лучом от ног
func zone(q: Vector2, m := 0.0) -> bool: return q.x > -173.2 - m and q.x < 153.2 + m and q.y > -37.0 - m and q.y < 129.0 + m
func inside(p: Vector3) -> bool: var q = loc(p.x, p.z); return q.x > -172 and q.x < 152 and q.y > -37 and q.y < 128
func has(x, z) -> bool: var q = loc(x, z); return q.x > -240 and q.x < 156 and q.y > -37 and q.y < 192
func ray(a: Vector3, b: Vector3): return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b))
func fl(x, z) -> Variant:
	if x > -500.0 or z < 340.0 or z > 660.0: return null
	var q = loc(x, z)
	if zone(q):
		if not car and on:
			var h = ray(Vector3(x, ry + 0.6, z), Vector3(x, ry - 40.0, z))
			if h: return h.position.y
			return null if q.y > 0.5 else -1.2
		return GY if q.y > 0.0 and q.y < 128.0 else -1.2 if q.y <= 0.0 else 0.2
	if on_road(q): return ramp(q.x) if q.y < 75.0 and q.x < -183.0 else RY
	return null
func road(x, z) -> bool:
	if x > -500.0 or z < 340.0 or z > 660.0: return false
	var q = loc(x, z); return q.x > -172 and q.x < 152 and q.y > -37 and q.y < 128 or on_road(q)
func bnd(x, z) -> Variant: # западнее старого края пускаем только к порту
	if x > -575.0: return null
	var q = loc(x, z)
	if q.x < -242 or q.x > 158 or q.y < -39 or q.y > 194: return null
	return Vector2(x, z) if x > -588.0 else wld(Vector2(clampf(q.x, -240, 156), clampf(q.y, -37, 192)))
func push(p: Vector2, r: float) -> Variant:
	if p.x > -500.0 or not on: return null
	var q = loc(p.x, p.y)
	if not zone(q): return null
	var hit = null; var s = get_world_3d().direct_space_state; var k := PhysicsShapeQueryParameters3D.new(); cyl.radius = r; cyl.height = 1.1; k.shape = cyl; k.margin = 0.0; var y = ry + (0.95 if car else 1.15)
	for i in 4:
		k.transform = Transform3D(Basis(), Vector3(p.x, y, p.y)); var L = s.collide_shape(k, 8); var b = Vector2.ZERO
		for j in range(0, L.size() - 1, 2):
			var e = Vector2(L[j + 1].x - L[j].x, L[j + 1].z - L[j].z)
			if e.length_squared() > b.length_squared(): b = e
		var d = b.length()
		if d < 0.002: break
		d = minf(d, 0.5); b = b.normalized(); p += b * d; hit = Vector3(b.x, b.y, d)
	if car: # машина не падает с причала
		q = loc(p.x, p.y); var m = r + 1.6
		if q.y < m and q.y > -30.0: p = wld(Vector2(q.x, m)); hit = Vector3(S, C, m - q.y)
	return [p, hit]
func edge(p: Vector2) -> Vector2: # герой не шагает в пустоту: скользит вдоль края
	var q = loc(p.x, p.y)
	if not on or not zone(q) or g.mode != "foot": last = null; return p
	var lim = ry - (3.4 if g.air else 1.25)
	if last == null or last.distance_to(p) > 2.5:
		last = p; return p
	if ok(p, lim): last = p; return p
	var o = loc(last.x, last.y)
	for c in [Vector2(q.x, o.y), Vector2(o.x, q.y)]:
		var v = wld(c)
		if ok(v, lim): last = v; return v
	return last
func ok(p, lim) -> bool: var f = fl(p.x, p.y); return f == null or f > maxf(lim, -1.0)
func cam_d(a: Vector3, b: Vector3, d: float) -> float: # камера не проходит сквозь стены и борта
	if not on or not zone(loc(a.x, a.z), 8.0): return d
	var h = ray(a, a + (b - a).normalized() * d)
	return maxf(0.6, a.distance_to(h.position) - 0.25) if h else d
# ---------- карта: город на картинке кончается раньше порта, поэтому рисуем сами
const MW := [Vector2(-640, 594.5), Vector2(-900, 540), Vector2(-1500, 414), Vector2(-1640, 400), Vector2(-1640, 770), Vector2(-640, 770)]
func map_big(c: Control, f: Callable, z: float):
	var P := PackedVector2Array(); for v in MW: P.append(f.call(v.x, v.y))
	c.draw_colored_polygon(P, Color("#93d6ec")); P = PackedVector2Array(); for v in yard: P.append(f.call(v.x, v.y))
	c.draw_colored_polygon(P, Color("#d9dbe0")); P.append(P[0]); c.draw_polyline(P, Color("#9aa1ab"), maxf(1.0, 2.0 * z), true); P = PackedVector2Array(); for v in rmap: P.append(f.call(v.x, v.y))
	c.draw_polyline(P, Color("#c9ced6"), maxf(3.0, 11 * z), true); c.draw_polyline(P, Color.WHITE, maxf(2.0, 8.5 * z), true)
func map_mini(c: Control, o: Vector2, f: Callable, rr: float, m: Vector2):
	if o.x > -400.0 or o.y < 250.0 or o.y > 760.0: return
	var K := PackedVector2Array(); for i in 32: K.append(Vector2.from_angle(TAU * i / 32) * rr)
	var n = g.night
	for e in [[MW, Color("#93d6ec").lerp(Color("#1c3550"), n)], [yard, Color("#d9dbe0").lerp(Color("#3a4250"), n)]]:
		var P := PackedVector2Array(); for v in e[0]: P.append(f.call(v - o))
		for q in Geometry2D.intersect_polygons(P, K):
			for i in q.size(): q[i] += m
			if not Geometry2D.triangulate_polygon(q).is_empty(): c.draw_colored_polygon(q, e[1])
	var P := PackedVector2Array(); for v in rmap: P.append(f.call(v - o))
	for q in Geometry2D.intersect_polyline_with_polygon(P, K):
		for i in q.size(): q[i] += m
		if q.size() > 1: c.draw_polyline(q, Color("#b9bfc8").lerp(Color("#20262f"), n), 6.0, true); c.draw_polyline(q, Color.WHITE.lerp(Color("#5b6472"), n), 4.4, true)
# ---------- краны
func near_crane(q: Vector2, y) -> String:
	if y > 2.5: return ""
	for k in R.cranes:
		var c = R.cranes[k]
		if c.bz == 0.0 and absf(q.x - c.x) < 12 and q.y > 1 and q.y < 24 or c.bz > 0.0 and absf(q.x - c.x) < 8 and absf(absf(q.y - c.bz) - 11.5) < 3.5: return k
	return ""
func take(k): want = k; if not R.take_crane(k): g.hint("Кран заканчивает работу и сейчас освободится")
func enter(): cr = want; want = ""; cab = false; hp = g.hero.position; g.mode = "crane"; g.sp = 0.0; g.hero.one = null; ct = null; g.pit = 0.45; g.yaw = TH; g.hint("Джойстик ведёт кран, кнопки справа поднимают и опускают захват"); g.play("latchl", -10)
func leave():
	if R.cranes[cr].load != null: g.hint("Сначала поставь контейнер"); return
	R.release_crane(cr); cr = ""; g.mode = "foot"; g.first = true; g.yaw = g.hero.rotation.y + PI
func crane(dt):
	if g.hero.position.distance_to(hp) > 3.0: R.release_crane(cr); cr = ""; g.mode = "foot"; return
	var a = g.axis(); var l = minf(a.length(), 1.0); var d := Vector2.ZERO
	if l > 0.12:
		var t = atan2(a.x, a.y) + g.yaw; var v = Vector2(sin(t), cos(t)) * l; d = Vector2(v.x * C - v.y * S, v.x * S + v.y * C)
		if absf(d.x) < 0.25 * absf(d.y): d.x = 0.0
		elif absf(d.y) < 0.25 * absf(d.x): d.y = 0.0
	var u = (1.0 if g.gas > 0 else 0.0) - (1.0 if g.brake > 0 else 0.0)
	if d != Vector2.ZERO or u != 0.0: R.move_crane(cr, d.x, d.y, u, dt)
func cam_():
	var c = R.cranes[cr]; var T = R.global_transform; var k = g.cam
	if cab: k.position = T * Vector3(c.x + 4.3, c.top - 2.5, c.z - 1.7); k.look_at(T * Vector3(c.x + 0.4, c.y - 2.0, c.z - 3.2)); k.fov = 62.0; k.near = 0.1; return
	var t = T * Vector3(c.x, maxf(6.0, c.y * 0.55 + 4.0), c.z); ct = t if ct == null else ct.lerp(t, 0.2); var p = clampf(g.pit, 0.05, 1.2); var f = 32.0 if c.bz == 0.0 else 24.0; var e = ct + Vector3(sin(g.yaw) * cos(p), sin(p), cos(g.yaw) * cos(p)) * f; e.y = maxf(e.y, 1.6); k.position = k.position.lerp(e, 0.25) if k.position.distance_to(e) < 60 else e; k.look_at(ct); k.fov = 55.0; k.near = 0.3
# ---------- кнопки
func acts() -> Array:
	var a := []
	if g.mode == "crane":
		var c = R.cranes[cr]; a.append(["Поставить контейнер" if c.load != null else "Взять контейнер", func(): var t = R.grab_crane(cr); g.hint(t); g.play("meth0" if t.begins_with("Контейнер") else "ui", -12), 1]); a.append(["Вид снаружи" if cab else "Вид из кабины", func(): cab = not cab; ct = null, 0]); a.append(["Выйти из крана", leave, 0]); return a
	if not on or g.mode != "foot" or g.w.room != null: return a
	var p = g.hero.position; var q = loc(p.x, p.z)
	if not zone(q, 2.0): return a
	if q.y > 0:
		var i = R.near_case(p)
		if i >= 0 and p.y < 1.5:
			if R.cases[i].st == "sealed": a.append(["Открыть контейнер", func(): R.open_case(i); g.play("latchl", -4, 0.7), 1])
			elif R.cases[i].st == "open": a.append(["Закрыть контейнер", func(): R.close_case(i); g.play("latch", -4, 0.7), 0])
		var k = near_crane(q, p.y)
		if k != "" and want == "": a.append(["Управлять краном" if k.begins_with("STS") else "Управлять козловым краном", take.bind(k), 1])
		elif want != "": a.append(["Не ждать кран", func(): R.release_crane(want); want = "", 0])
	for s in boat:
		var o = ship.find_child("Davit_%s_A" % s, true, false).global_position; var b = ship.find_child("Davit_%s_B" % s, true, false).global_position; var m = (o + b) / 2.0
		if Vector2(m.x - p.x, m.z - p.z).length() < 6.0 and absf(p.y - m.y) < 4.0:
			var n = "Lifeboat_%s_Lower" % s; a.append(["Поднять шлюпку" if an[n].o else "Спустить шлюпку", func(): swing(n, not an[n].o); g.play("meth0", -14, 0.7), 1])
	return a
# ---------- каждый кадр
func show_(v):
	on = v; visible = v; process_mode = Node.PROCESS_MODE_INHERIT if v else Node.PROCESS_MODE_DISABLED
func step(dt):
	var c = g.cam.position; var q = loc(c.x, c.z); var d = Vector2(maxf(maxf(-200.0 - q.x, q.x - 156.0), 0.0), maxf(maxf(-37.0 - q.y, q.y - 190.0), 0.0)).length()
	if on and d > 470.0 and g.mode != "crane": show_(false)
	elif not on and d < 430.0: show_(true)
	if not on: return
	if ln != g.night:
		ln = g.night
		for k in lmat:
			if k.resource_name == "Lights": k.emission_energy_multiplier = lerpf(0.12, 3.0, ln)
			else: k.emission_enabled = ln > 0.02; k.emission = Color("#ffdca0"); k.emission_texture = k.albedo_texture; k.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; k.emission_energy_multiplier = 0.9 * ln
	if want != "":
		if g.mode != "foot" or not inside(g.hero.position): R.release_crane(want); want = ""
		elif R.cranes[want].task.is_empty(): enter()
	if g.mode == "crane" and cr != "": crane(dt)
	play_an(dt)
	tid -= dt
	if tid > 0: return
	tid = 0.15; var h = g.hero.global_position; var L := []
	for o in g.cars:
		if inside(o.o.position): L.append(loc(o.o.position.x, o.o.position.z))
	R.parked = L
	var f = g.focus(); var z = loc(f.x, f.z); R.guest = z if absf(z.y - 123) < 22 and absf(z.x - 44) < 9 and f.y < 2.0 else null
	if h.y > 2.0:
		for k in DOORS: var o = ship.find_child(k, true, false); swing(k + "_Open", o.global_position.distance_to(h) < 2.6)
