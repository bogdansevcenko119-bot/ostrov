extends Node3D
# чекпоинты: светящиеся круги у офиса СК, банкоматов, почты, казначейства и автосалона. Встал на круг, открылось нужное
const ITEMS := [["kit", "Набор инструментов", 850, "Починить двигатель прямо на дороге"], ["jack", "Домкрат и запаска", 600, "Поменять пробитое колесо"], ["seal", "Герметик для шин, 2 шт.", 300, "Заклеить прокол"], ["sh", "Лопата для снега", 320, "Откопать сугроб на дороге"]]
# ключ, вид, x, z, поворот банкомата (градусы, куда смотрит), подпись
const PT := [["sk", "sk", 139.0, 583.6, 0, "Офис СК"], ["np", "np", 37.2, 375.4, 0, "Nenova Poshta"], ["gov", "gov", -46.9, 578.8, 0, "Казначейство"], ["uni", "uni", -285.2, 462.2, 0, "Курсы"],
	["a0", "atm", -329.5, 153.6, 337, "Банкомат"], ["a1", "atm", -38.3, 267.4, 90, "Банкомат"], ["a2", "atm", 175.8, 559.65, 130, "Банкомат"], ["a3", "atm", 131.3, 584.9, 200, "Банкомат"], ["a4", "atm", -441.6, 184.8, 67, "Банкомат"], ["a5", "atm", 256.1, 729.4, 90, "Банкомат"], ["a6", "atm", 45.6, 656.4, 90, "Банкомат"], ["a7", "atm", -8.4, 415.7, 335, "Банкомат"], ["a8", "atm", -773.8, 431.1, 12, "Банкомат"], ["a9", "atm", 2753.35, 118.5, 30, "Банкомат"], ["a10", "atm", -876.9, 1166.4, 180, "Банкомат"]]
const COL := {"sk": "#3aa0ff", "atm": "#7a3cff", "np": "#ff3b30", "gov": "#ffd60a", "sal": "#ff9f0a", "trk": "#e0662a", "uni": "#34c759"}
var g; var S; var L := []; var at := ""; var arm := ""; var sg: Label3D; var fr: MeshInstance3D; var T := 0.0
func setup(m):
	g = m; S = g.S; var me = body()
	for q in PT:
		var p := Vector2(q[2], q[3]); var k := {"k": q[0], "t": q[1], "p": p, "n": q[5], "c": p, "R": 1.05}
		if q[1] == "atm":
			var a := deg_to_rad(q[4]); var o := MeshInstance3D.new(); o.mesh = me; o.position = Vector3(p.x, g.w.floor_at(p.x, p.y), p.y); o.rotation.y = a; o.visibility_range_end = 220; add_child(o); k.c = p + Vector2(sin(a), cos(a)) * 1.15; k.R = 0.85; g.w.ob(g.w.gs, PackedFloat32Array([p.x, p.y, 0.45, 0.32, cos(a), sin(a), 1.0]), 2.6)
			for z in [["МЕГАБАНК", 1.98, 0.15, Color.WHITE], ["Банкомат 24/7", 0.62, 0.075, Color(1, 1, 1, 0.8)]]: var l := Label3D.new(); l.text = z[0]; l.font = g.ui.f; l.font_size = 64; l.pixel_size = z[2] / 64.0; l.modulate = z[3]; l.outline_size = 0; l.position = Vector3(0, z[1], 0.335 if z[1] > 1.5 else 0.298); l.double_sided = false; l.visibility_range_end = 45; o.add_child(l)
			g.menu.poi.p.append(["Банкомат", p.x, p.y, "bank", "#7a3cff", "", 0])
		k.o = ring(k.c, Color(COL[q[1]]), k.R, k.n); L.append(k)
	g.menu.poi.p.append(["Офис СК", PT[0][2], PT[0][3], "ship", "#3aa0ff", "СК", 0]); sign_()
func add(k: Dictionary): k.o = ring(k.c, Color(COL[k.t]), k.R, k.n); L.append(k)
static var shd: Shader; static var shc: Shader # столб света и стрелка над ним
func ring(p: Vector2, c: Color, R: float, n: String) -> Node3D:
	if shd == null: shd = Shader.new(); shd.code = "shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled; uniform vec4 c : source_color; uniform float H = 2.2; varying float h; void vertex(){ h = clamp(0.5 - VERTEX.y / H, 0.0, 1.0); } void fragment(){ float a = pow(h, 1.9) * (0.8 + 0.2 * sin(TIME * 2.4)); float b = smoothstep(0.94, 1.0, h); ALBEDO = c.rgb; ALPHA = clamp(a * 0.62 + b * 0.8, 0.0, 0.96); FOG = vec4(0.0); }"
	if shc == null: shc = Shader.new(); shc.code = "shader_type spatial; render_mode unshaded, shadows_disabled; uniform vec4 c : source_color; void vertex(){ VERTEX.y += sin(TIME * 3.0) * 0.12; } void fragment(){ ALBEDO = c.rgb * (0.82 + 0.3 * NORMAL.x); FOG = vec4(0.0); }"
	var o := Node3D.new(); var y = g.w.floor_at(p.x, p.y); o.position = Vector3(p.x, y + 0.02, p.y); add_child(o); var m := CylinderMesh.new(); m.top_radius = R; m.bottom_radius = R; m.height = 2.2; m.cap_top = false; m.cap_bottom = false; m.radial_segments = 40; m.rings = 0; var i := MeshInstance3D.new(); i.mesh = m; i.position.y = 1.1; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.visibility_range_end = 160; var t := ShaderMaterial.new(); t.shader = shd; t.set_shader_parameter("c", c); i.material_override = t; o.add_child(i)
	var v := CylinderMesh.new(); v.top_radius = 0.30; v.bottom_radius = 0.0; v.height = 0.52; v.radial_segments = 4; v.rings = 0; var e := MeshInstance3D.new(); e.mesh = v; e.position.y = 2.75; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; e.visibility_range_end = 160; var t2 := ShaderMaterial.new(); t2.shader = shc; t2.set_shader_parameter("c", c); e.material_override = t2; o.add_child(e)
	var l := Label3D.new(); l.text = n; l.font = g.ui.f; l.font_size = 72; l.pixel_size = 0.0062; l.outline_size = 18; l.outline_modulate = Color(0, 0, 0, 0.6); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = 3.45; l.visibility_range_end = 70; o.add_child(l); return o
func body() -> ArrayMesh: # корпус банкомата
	var am := ArrayMesh.new()
	for z in [[[[0.86, 1.72, 0.58, 0, 0.86, 0], [0.96, 0.50, 0.66, 0, 1.94, 0]], Color("#3b1a86"), 0.35, 0.0], [[[0.94, 0.10, 0.66, 0, 0.05, 0], [0.62, 0.08, 0.24, 0, 0.98, 0.30], [0.66, 0.56, 0.02, 0, 1.38, 0.292]], Color("#17181d"), 0.4, 0.0], [[[0.50, 0.36, 0.01, 0, 1.44, 0.306]], Color("#5d8cff"), 0.3, 1.6], [[[0.30, 0.02, 0.01, 0, 1.13, 0.306], [0.20, 0.10, 0.01, 0, 0.80, 0.295]], Color("#c9ced6"), 0.3, 0.0], [[[1.02, 0.05, 0.68, 0, 2.21, 0]], Color("#f2f5f8"), 0.9, 0.0]]:
		var st := SurfaceTool.new(); var b := BoxMesh.new()
		for q in z[0]: b = BoxMesh.new(); b.size = Vector3(q[0], q[1], q[2]); st.append_from(b, 0, Transform3D(Basis(), Vector3(q[3], q[4], q[5])))
		var m := StandardMaterial3D.new(); m.albedo_color = z[1]; m.roughness = z[2]; m.metallic_specular = 0.5
		if z[3] > 0: m.emission_enabled = true; m.emission = z[1]; m.emission_energy_multiplier = z[3]
		st.set_material(m); st.commit(am)
	return am
func sign_(): # имя компании на крыше «Стакана»
	var f = g.menu.flt.F
	if sg == null:
		sg = Label3D.new(); sg.font = g.ui.f; sg.font_size = 200; sg.pixel_size = 0.016; sg.outline_size = 0; sg.shaded = false; sg.modulate = Color("#bfe0ff"); sg.double_sided = false; sg.position = Vector3(139, 42.0, 591.0); sg.rotation.y = PI; sg.visibility_range_end = 900; add_child(sg)
		var b := sg.duplicate(); b.position.z = 591.4; b.rotation.y = 0; b.name = "back"; add_child(b)
		var st := SurfaceTool.new()
		for q in [[13.6, 0.12, 0, 40.55], [13.6, 0.12, 0, 43.5], [0.12, 4.2, -6.7, 41.5], [0.12, 4.2, -2.2, 41.5], [0.12, 4.2, 2.2, 41.5], [0.12, 4.2, 6.7, 41.5], [13.5, 2.9, 0, 42.02]]: var x := BoxMesh.new(); x.size = Vector3(q[0], q[1], 0.12 if q[1] != 2.9 else 0.2); st.append_from(x, 0, Transform3D(Basis(), Vector3(139 + q[2], q[3], 591.2)))
		fr = MeshInstance3D.new(); fr.mesh = st.commit(); var mm := StandardMaterial3D.new(); mm.albedo_color = Color("#10151c"); mm.metallic = 0.3; mm.roughness = 0.5; fr.material_override = mm; fr.visibility_range_end = 500; add_child(fr)
	var N = []; if f.sk(): N.append(String(f.K().name).to_upper())
	if g.menu.tk.T.has(): N.append(String(g.menu.tk.T.K().name).to_upper())
	fr.visible = N.size() > 0; sg.text = " · ".join(N); var b2 = get_node("back"); b2.text = sg.text; sg.pixel_size = minf(0.0125, 12.4 / maxf(1.0, g.ui.f.get_string_size(sg.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 200).x)); b2.pixel_size = sg.pixel_size
# ---------- посылки
func now() -> float: return Time.get_unix_time_from_system()
func parc() -> Array: return S.d.get("parc", [])
func have(k) -> bool: return bool(S.d.get("sh", 0)) if k == "sh" else k != "seal" and bool(S.d.tl.get(k, 0))
func state_(k) -> Array: # [пояснение, надпись на кнопке, если купить нельзя]
	if parc().any(func(q): return q.k == k): return [". Уже в пути", "В пути"]
	return ["", "Есть ✓" if have(k) else ""]
func send(it): var a = parc(); a.append({"k": it[0], "n": it[1], "t": now() + 120}); S.d.parc = a; S.save()
func np() -> Vector2: return pos("np")
func got():
	var a = parc(); var r = a.filter(func(q): return q.t <= now())
	if r.is_empty():
		if a.size(): g.hint("Посылка ещё в пути: осталось %s" % g.menu.flt.F.dur(a[0].t - now()))
		else: g.hint("Посылок для тебя нет. Закажи что-нибудь в «Маркете»")
		return
	for q in r:
		if q.k == "sh": S.d.sh = 1
		else: S.d.tl[q.k] = int(S.d.tl.get(q.k, 0)) + (2 if q.k == "seal" else 1)
	S.d.parc = a.filter(func(q): return q.t > now()); S.save(); g.hero.shot("Pick"); g.play("done", -5); g.hint("Забрал: " + ", ".join(r.map(func(q): return q.n.to_lower())))
# ---------- где что
func pos(k) -> Vector2:
	for q in L:
		if q.k == k: return q.c
	return Vector2.ZERO
func near_atm():
	var p = Vector2(g.focus().x, g.focus().z); var b = null
	for q in L:
		if q.t == "atm" and (b == null or q.c.distance_to(p) < b.c.distance_to(p)): b = q
	g.menu.way = b.c; g.menu.close(); g.hint("Банкомат на карте, %d м" % b.c.distance_to(p))
func taxi(k): var p = pos(k); var a = 0.0 if k == "sk" else 0.0; g.life.taxi([L.filter(func(q): return q.k == k)[0].n, p.x + (0.0 if k == "sk" else 2.0), p.y - 3.0, a])
func go(q): # встал на круг
	g.play("pop", -8)
	match q.t:
		"sk": at = "sk"; g.menu.flt.sub = "co"; g.menu.open("fleet")
		"atm": at = "atm"; g.menu.flt.bt = "card"; g.menu.open("bank")
		"gov": at = "gov"; g.menu.flt.bt = "gov"; g.menu.open("bank")
		"np": got()
		"sal": g.sal.enter()
		"uni": at = "uni"; g.menu.jobs.tab = "crs"; g.menu.open("job")
		"trk":
			at = "trk"
			if g.menu.tk.T.has() and g.menu.tk.T.L().size(): g.menu.flt.biz = "tk"; g.menu.tk.sub = "ord"; g.menu.open("fleet")
			else: g.menu.jobs.tab = "work"; g.menu.open("job")
func step(dt):
	T += dt
	if g.w.room != null or g.fadeq != null or not g.mode in ["foot", "drive"]: return
	var f = g.focus(); var p = Vector2(f.x, f.z); var c := ""; var v = g.mode == "drive"
	if v and absf(g.cars[g.ci].vf) > 2.5: arm = ""; return
	for q in L:
		if absf(q.c.x - p.x) > 4 or absf(q.c.y - p.y) > 4: continue
		if p.distance_to(q.c) < (q.R if not v else 2.6) and (not v or q.t == "sal") and absf(f.y - q.o.position.y) < 1.5:
			c = q.k
			if arm != c and not g.menu.root.visible: arm = c; go(q); return
	if c == "" and not g.menu.root.visible: arm = ""; at = ""
