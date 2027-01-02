extends Node3D
# жизнь мира: машины на дорогах, здоровье и сытость, такси, гараж, награды, северное сияние, снежные пушки
const O := Vector3(2742, 0, 39.5)
const PAL := ["eceef0", "0f1113", "8d1512", "123a6e", "4b5a45", "d06a1c", "4a2a86", "07543c", "cdd0d5"]
const LV := [100, 250, 450, 700, 1000, 1400, 1900, 2500]; const RW := [500, 800, 1200, 1600, 2200, 3000, 4000, 6000]
const FOOD := [["Чай с травами", 60, 15], ["Шаурма", 140, 45], ["Бограч с хлебом", 230, 100]]
const TAXI0 := [["Измаил", [["ТАВРИЯ В", -9.4, 35.4, 2.9], ["Горисполком", -9.5, 341, 1.57], ["Собор", -15.5, 440.5, 3.14], ["Остановка в центре", 34.6, 436, 1.57], ["Магазин «Цитрус»", -37.5, 270, -1.57], ["Больница", 22, 238, 1.57], ["Дельта", -307.4, 134.1, 2.76], ["Кинотеатр", -268.1, 149, 2.76], ["Вокзал", -471, 89, -1.57], ["Парк Памяти", -346, -14, -2.2], ["Дворец культуры", 49, 581, 3.14], ["Гостиница", 85, 73.5, 0], ["Отель Премьер", -105.3, 504, 0], ["Рынок", 179, 480, 3.14], ["Стакан", 139, 496, 0], ["Особняк с куполом", -314.7, 560, 3.14], ["Малая мечеть", -411, 512, 0], ["Часовня", 171, 691, 0], ["Грузовой порт", -146, 650, -0.23], ["Морвокзал", 84, 674, 0], ["Набережная", -28, 726, 0.8], ["Паром", 262, 729, 0]]],
	["Трасса и Буковель", [["Арка курорта", 2728, 43.5, 3.14], ["Прокат", 2650.5, 43, 3.14], ["Отели", 2650, 67.5, 0], ["Межигорье", 1008, -108, 3.14], ["Серпантин с домиками", 2622, 176.5, 0], ["Полонина: чаны и качеля", 2936, 461.5, 0], ["«Сільпо»", 2930, 63.5, 0], ["Грибова хата", 2623, 45.5, 3.14], ["Каток", 2755, 117, 0], ["Тюбинг", 3019, 6.5, 3.14], ["Вершина", 2728, -766.5, 3.14]]], ["Трасса", [["Нюрбургринг", 1700, -1772, 1.57]]]]
var TAXI := []; var g; var S; var npc := []; var R := []; var T := 0.0; var au: MeshInstance3D; var gun := []; var px := Vector2.ZERO; var mats := []
func setup(m):
	TAXI = TAXI0.duplicate(true)
	for q in TAXI[0][1]: var a = m.w.mv(q[1], q[2]); q[3] = m.w.mvh(q[1], q[2], q[3]); q[1] = a.x; q[2] = a.y
	TAXI[0][1].push_front(["Морской порт", -736.4, 569.7, 0.12]); TAXI[0][1].push_front(["Автосалон", 304.97, 238.17, 3.48])
	g = m; S = g.S; for k in ["hp", "food"]: if not S.d.has(k): S.d[k] = 100.0
	if not S.d.has("xp"): S.d.xp = 0.0; S.d.lv = 0; S.d.day = ""; S.d.dn = 0; S.d.gift = 0
	for a in JSON.parse_string(FileAccess.get_file_as_string("res://data/routes.json")): var P := PackedVector2Array(); for q in a: P.append(Vector2(q[0], q[1])); R.append(P)
	for i in 47:
		var k = 0 if i < 26 else 1 if i < 35 else 2; var n = R[k].size() * 4.0; var o := MeshInstance3D.new(); o.mesh = load("res://scn/tr%d.res" % (i * 5 % 6)); o.visible = false; o.visibility_range_end = 330; add_child(o)
		npc.append({"o": o, "k": k, "u": i * n / 26 + i % 4 * 21 if k == 0 else (i - 26) * n / 9 if k == 1 else (i - 35) * n / 12, "v": 12.0, "v0": 17 + i % 4 * 1.7, "p": Vector2(9e5, 0)})
	for i in g.cars.size():
		for o in g.cars[i].ms: for s in o.mesh.get_surface_count():
			var q = o.mesh.surface_get_material(s); if q != null and q.resource_name == "CarPaint" and mats.size() == i: mats.append(q)
		if S.d.get("paint", {}).has(str(i)): paint(i, int(S.d.paint[str(i)]))
	aurora(); fx(); if S.d.get("skin", 0): g.hero.skin(int(S.d.skin))
func at(k, u) -> Vector2: var P = R[k]; var n = P.size(); u = fposmod(u / 4.0, n); var i = int(u); return P[i].lerp(P[(i + 1) % n], u - i)
func traffic(dt):
	var f = g.focus(); var p = Vector2(f.x, f.z); var on = g.opt("npc", true) and g.w.room == null; var ob = [p]; for c in g.cars: ob.append(Vector2(c.o.position.x, c.o.position.z))
	ob.append(Vector2(g.ext.V.x, g.ext.V.z))
	if g.peds != null: ob.append_array(g.peds.onroad())
	for t in npc:
		var a = at(t.k, t.u); var q = at(t.k, t.u + 4.5); var far = a.distance_to(p) > 260; var h = q - a; var l = maxf(h.length(), 0.01); h /= l; var q2 = at(t.k, t.u + 14); var h2 = (q2 - q).normalized(); var arc = h.dot(h2) < 0.9; var city = t.k > 0 or a.x < 440 or a.x > 2552; var v = 4.5 if arc else 11.5 if city else t.v0 * clampf(h.dot(h2) * 6 - 4.9, 0.4, 1.0)
		if not far and on:
			for o in ob: v = minf(v, ahead(a, h, o, t))
			for o in npc: if o != t and o.p.distance_squared_to(a) < 1600: v = minf(v, ahead(a, h, o.p, t))
			for sp in g.urb.stops: # красный свет
				var e = sp[0] - a
				if absf(e.x) > 24 or absf(e.y) > 24 or h.dot(sp[1]) < 0.8 or not g.urb.red(sp[2]): continue
				var f2 = e.dot(h)
				if f2 > 0.5 and f2 < 22 and absf(e.x * h.y - e.y * h.x) < 4.5: v = minf(v, 0.0 if f2 < 3.0 else t.v0 * (f2 - 2.6) / 18)
		t.v += clampf(v - t.v, -9 * dt, 3 * dt); t.u = fposmod(t.u + t.v * dt, R[t.k].size() * 4.0); t.p = a if on else Vector2(9e5, 0); t.o.visible = on and not far
		if far or not on: continue
		var y = g.w.floor_at(a.x, a.y); var y1 = g.w.floor_at(q.x, q.y); t.y = lerpf(t.get("y", y), y, 1 - exp(-dt * 12)); t.o.position = Vector3(a.x, t.y, a.y); t.o.rotation = Vector3(-atan(clampf((y1 - y) / 4.5, -0.5, 0.5)), atan2(h.x, h.y), 0)
func ahead(a, h, o, t) -> float: var d = o - a; var f = d.dot(h); var s = absf(d.x * h.y - d.y * h.x); return (0.0 if f < 8 else t.v0 * (f - 8) / 20) if f > 0 and s < 1.9 and f < 9 + t.v * 1.3 else 99.0
func push(p: Vector2, r) -> Variant: # игрок и машины не проходят сквозь поток
	for t in npc:
		if t.p.distance_squared_to(p) > 36: continue
		var h = Vector2(sin(t.o.rotation.y), cos(t.o.rotation.y))
		for o in [1.5, 0.0, -1.5]: var d = p - t.p - h * o; var l = d.length(); if l < r + 0.93 and l > 1e-4: return [p + d / l * (r + 0.93 - l), Vector3(d.x / l, d.y / l, r + 0.93 - l)]
	return null
# ---------- северное сияние
func aurora(): # полотна света на небе: слои по высоте, лучи и складки
	au = MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 5200; sm.height = 5200; sm.is_hemisphere = true; sm.radial_segments = 40; sm.rings = 14; au.mesh = sm; var mt := ShaderMaterial.new(); mt.shader = load("res://shd/aurora.gdshader"); mt.set_shader_parameter("n", load("res://tex/noise.png")); mt.render_priority = -5; au.material_override = mt; au.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; au.extra_cull_margin = 9000; add_child(au)
var aul := 0.0
# ---------- снежные пушки и дым из труб
var plu: MultiMeshInstance3D; var smk: MultiMeshInstance3D
func fx():
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/fx.json")); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a = k * PI / 3; var P = func(t, e): st.set_uv(Vector2(e * 0.5 + 0.5, t)); var w = 0.42 + t * 3.1; st.add_vertex(Vector3(cos(a) * w * e, t * 4.6 - t * t * 6.4 + sin(a) * w * e, 0.9 + t * 15))
		for i in 9:
			var t0 = i / 9.0; var t1 = (i + 1) / 9.0
			for q in [[t0, -1], [t0, 1], [t1, -1], [t0, 1], [t1, 1], [t1, -1]]: P.call(q[0], q[1])
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled; global uniform float night; uniform sampler2D n : repeat_enable, filter_linear_mipmap; varying float d; void vertex(){ d = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; } void fragment(){ float e = 1.0 - abs(UV.x * 2.0 - 1.0); float a = texture(n, vec2(UV.x * 5.0, UV.y * 7.0 - TIME * 5.0) / 64.0).r * 0.6 + texture(n, vec2(UV.x * 13.0, UV.y * 19.0 - TIME * 9.0) / 64.0).r * 0.4; a *= smoothstep(0.0, 0.55, e) * smoothstep(1.0, 0.35, UV.y) * smoothstep(0.0, 0.05, UV.y) * smoothstep(170.0, 70.0, d); ALBEDO = mix(vec3(0.95), vec3(0.28, 0.32, 0.44), night); ALPHA = a * 0.5; }"
	var mt := ShaderMaterial.new(); mt.shader = sh; mt.set_shader_parameter("n", load("res://tex/noise.png")); st.set_material(mt); var me = st.commit(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = d.pl.size()
	for i in d.pl.size(): var q = d.pl[i]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[0], q[1], q[2])))
	plu = MultiMeshInstance3D.new(); plu.multimesh = mm; plu.position = O; plu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(plu)
	var s2 := Shader.new(); s2.code = "shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled; global uniform float night; varying float a; void vertex(){ float id = float(INSTANCE_ID); float u = fract(id * 0.137 + TIME * 0.11); vec3 p = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vec3(u * u * 2.6 + sin(TIME * 0.7 + id) * 0.25 * u, u * 4.2, cos(TIME * 0.5 + id * 2.0) * 0.3 * u); float s = 0.5 + u * 1.9; vec4 v = VIEW_MATRIX * vec4(p, 1.0); v.xy += VERTEX.xy * s; POSITION = PROJECTION_MATRIX * v; a = smoothstep(0.0, 0.15, u) * pow(1.0 - u, 1.3) * smoothstep(190.0, 120.0, -v.z); } void fragment(){ float r = length(UV - 0.5) * 2.0; ALBEDO = mix(vec3(0.86, 0.88, 0.92), vec3(0.20, 0.23, 0.32), night); ALPHA = a * pow(max(0.0, 1.0 - r), 1.4) * 0.42; }"
	var m2 := ShaderMaterial.new(); m2.shader = s2; var qm := QuadMesh.new(); qm.material = m2; var m3 := MultiMesh.new(); m3.transform_format = MultiMesh.TRANSFORM_3D; m3.mesh = qm; m3.instance_count = d.sm.size() * 7
	for i in m3.instance_count: var q = d.sm[i / 7]; m3.set_instance_transform(i, Transform3D(Basis(), Vector3(q[0], q[1], q[2])))
	smk = MultiMeshInstance3D.new(); smk.multimesh = m3; smk.position = O; smk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(smk)
# ---------- жизнь
func body(dt):
	var d = S.d; d.food = maxf(0, d.food - dt / 18); if d.hp < 100 and d.food > 0: d.hp = minf(100, d.hp + dt * 1.5)
	var f = Vector2(g.focus().x, g.focus().z); var l = f.distance_to(px); px = f
	if l < 6: d.xp += l / 60
	if g.fun.on == "chan": d.hp = minf(100, d.hp + dt * 4)
func tired() -> float: return 0.75 if S.d.food <= 0 else 1.0
func due() -> bool: return not S.d.gift or S.d.day != Time.get_date_string_from_system() or S.d.lv < LV.size() and S.d.xp >= LV[int(S.d.lv)]
func eat(k): S.d.food = minf(100, S.d.food + k); S.d.hp = minf(100, S.d.hp + k / 2.0); S.save()
func free_() -> bool:
	if g.mode != "foot" or g.w.room != null or g.fun.on != "" or g.ext.V["in"] or g.air: g.hint("Сначала выйди на улицу и закончи поездку"); return false
	return true
func pay(c) -> bool:
	if not g.menu.bank.cash_pay(c, "Услуги"): g.hint("Не хватает денег: нужно " + S.money(c)); return false
	g.play("cash", -8); return true
func cost(x) -> int: return 150 if (x > 1000) == (g.focus().x > 1000) else 450
func taxi(q):
	if not free_() or not pay(cost(q[1])): return
	g.menu.close(); g.fade(func(): g.hero.position = Vector3(q[1], g.w.floor_at(q[1], q[2]), q[2]); g.hero.rotation = Vector3(0, q[3], 0); g.yaw = q[3] + PI; g.sp = 0; g.first = true; g.solve(); g.hint("Приехали: " + q[0]))
func bring(i):
	if not free_() or not pay(200): return
	g.menu.close(); g.fade(func():
		if g.ext.V.hi == i: g.ext.free_van()
		var h = g.hero; var a = h.rotation.y + 1.2; var c = g.cars[i]; var p = h.position + Vector3(sin(a), 0, cos(a)) * 3.6; c.o.position = Vector3(p.x, g.w.floor_at(p.x, p.z), p.z); c.o.rotation = Vector3(0, h.rotation.y, 0); c.vf = 0.0; c.vl = 0.0; c.yaw = 0.0; g.gy(c, -1.0); g.hint(c.K.n + " ждёт рядом"))
func bring_van():
	if not free_() or not pay(200): return
	g.menu.close(); g.fade(func(): var V = g.ext.V; var h = g.hero; var a = h.rotation.y + 1.1; V.hi = -1; V.x = h.position.x + sin(a) * 5.5; V.z = h.position.z + cos(a) * 5.5; V.h = h.rotation.y; V.lh = null; V.y = g.w.floor_at(V.x, V.z); g.ext.van_pose(1.0); g.ext.van_save(); g.hint("Дом на колёсах ждёт рядом"))
func paint(i, k):
	var q = Color(PAL[k]).srgb_to_linear(); var v = mats[i].get_shader_parameter("col"); mats[i].set_shader_parameter("col", Vector4(q.r, q.g, q.b, v.w)); var d = S.d.get("paint", {}); d[str(i)] = k; S.d.paint = d
func next_paint(i): paint(i, (int(S.d.get("paint", {}).get(str(i), 0)) + 1) % PAL.size()); S.save()
func step(dt):
	T += dt; var nb = g.bk > 0.4 and g.w.room == null; plu.visible = nb; smk.visible = nb; traffic(dt); body(dt); var k = g.night * g.bk * (1 - g.sm) * (1.0 if g.opt("aur", true) else 0.0); au.visible = k > 0.02 and g.w.room == null; if au.visible: au.position = g.cam.global_position; au.material_override.set_shader_parameter("k", k); aul = k * (0.72 + 0.28 * sin(T * 0.21) * sin(T * 0.13 + 1.0))
	else: aul = 0.0
