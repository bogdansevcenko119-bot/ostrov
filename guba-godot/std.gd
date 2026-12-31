extends Node3D
# стадион «Бешикташ» на набережной Стамбула и концерт под музыку из папки игры
const C := Vector3(-559.6, 0.1, 1834.0)
const E := 2.7
const SX := 34.0 # центр сцены
const DK := 2.6 # высота настила
var g; var S; var R; var on := false; var rdy := false
func setup(m):
	g = m; S = g.S; g.w.std = self; position = C; R = load("res://scn/std.scn").instantiate(); add_child(R)
	var t := Label3D.new()
	for sg in [-1, 1]:
		t = Label3D.new(); t.text = "BEŞİKTAŞ"; t.font = g.ui.f; t.font_size = 160; t.pixel_size = 0.012; t.modulate = Color("#f4f6f8"); t.outline_size = 0; t.position = Vector3(sg * 94.0, 9.3, 0); t.rotation.y = PI / 2 * sg; t.visibility_range_end = 320; add_child(t)
	var A = g.nav.A; var id = 990000; var L = [Vector2(-107, -108), Vector2(-108, -60), Vector2(-104, 0), Vector2(-60, 0)]; var p0 = A.get_closest_point(Vector2(C.x - 107, C.z - 112))
	for q in L: A.add_point(id, q + Vector2(C.x, C.z)); A.connect_points(p0, id); p0 = id; id += 1
	g.menu.poi.p.append(["Стадион Бешикташ", C.x - 104, C.z, "star", "#22262c", "Стадион Бешикташ", 0]); visible = false
# ---------- форма: полуоси A и A-18.28
func ring(x, z) -> float:
	var a = 18.4; var b = 130.0; x = absf(x); z = absf(z)
	for i in 14:
		var c = (a + b) / 2
		if pow(x / c, E) + pow(z / (c - 18.28), E) > 1.0: a = c
		else: b = c
	return (a + b) / 2
func sd(x, z) -> float: # до края площадки: внутри минус
	var q = Vector2(absf(x + 6.5) - 118.5 + 22, absf(z + 1.5) - 96.5 + 22); return Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0) - 22
func has(x, z) -> bool: return x > -690 and x < -440 and z > 1734 and z < 1931 and sd(x - C.x, z - C.z) < 0
func tier(A) -> float: return 1.62 + clampf((A - 57.0) * 0.605, 0, 7.98)
func lane(x, z) -> float: # лесенка с поля: 0 внизу, 1 вверху, меньше нуля мимо
	if absf(absf(x) - 25) > 1.35: return -1.0
	var zw = 38.72 * pow(1.0 - pow(absf(x) / 57.0, E), 1.0 / E); var k = (absf(z) - zw + 3.3) / 3.3; return minf(k, 1.0) if k > 0 and absf(z) < zw + 0.8 else -1.0
func deck(x, z) -> bool: return on and absf(x - SX) < 6.0 and absf(z) < 13.0
func fl(wx, wz): # высота пола или null
	if not has(wx, wz): return null
	var x = wx - C.x; var z = wz - C.z; var A = ring(x, z)
	if on:
		if deck(x, z): return C.y + DK
		if absf(x - SX - 2.0) < 1.6 and absf(z) < 16.4 and absf(z) >= 13.0: return C.y + lerpf(DK, 0.18, (absf(z) - 13.0) / 3.4)
	if A > 93.0: return C.y + 0.10
	if absf(z) < 4.8 and absf(x) > 50: return C.y + 0.22
	var k = lane(x, z)
	if k >= 0: return C.y + lerpf(0.18, 1.63, k)
	if A < 56.8: return C.y + 0.18
	if A < 72.5: return C.y + tier(A)
	return C.y + 0.5
func nrm(x, z) -> Vector2: var d = 0.2; return Vector2(ring(x + d, z) - ring(x - d, z), ring(x, z + d) - ring(x, z - d)).normalized()
func push(p: Vector2, r) -> Array:
	var x = p.x - C.x; var z = p.y - C.z; var hit = null
	if absf(z) < 5.0 and absf(x) > 50 and ring(x, z) < 96: # проезд под трибуной
		var m = 4.8 - r
		if absf(z) > m and ring(x, z) > 56.6 and ring(x, z) < 91: hit = Vector3(0, -signf(z), absf(z) - m); z = signf(z) * m
	else:
		var A = ring(x, z); var n = nrm(x, z)
		if A < 60 and lane(x, z) >= 0: pass
		elif A < 56.9 and A > 56.7 - r: hit = Vector3(-n.x, -n.y, A - 56.7 + r); x += hit.x * hit.z; z += hit.y * hit.z
		elif A >= 56.9 and A < 72.0:
			if absf(z) < 5.2 + r and absf(x) > 50: hit = Vector3(0, signf(z), 5.2 + r - absf(z)); z = signf(z) * (5.2 + r)
			elif A > 70.6: hit = Vector3(-n.x, -n.y, A - 70.6); x += hit.x * hit.z; z += hit.y * hit.z
			elif A < 57.2 + r * 0.5: hit = Vector3(n.x, n.y, 57.2 + r * 0.5 - A); x += hit.x * hit.z; z += hit.y * hit.z
		elif A >= 72.0 and A < 88.6 + r: hit = Vector3(n.x, n.y, 88.6 + r - A); x += hit.x * hit.z; z += hit.y * hit.z
	if on: # сцена: на неё только по лестницам сбоку
		var up = g.hero.position.y - C.y > 1.0 and absf(x - SX) < 6.4 and absf(z) < 13.4
		if absf(x - SX - 2.0) < 1.6 - r * 0.5 and absf(z) < 16.6 and absf(z) > 12.4: pass
		elif up and g.mode == "foot":
			var cx = clampf(x, SX - 5.7, SX + 5.0); var cz = clampf(z, -12.7, 12.7)
			if cx != x or cz != z: hit = Vector3(signf(cx - x), signf(cz - z), 0.05).normalized(); x = cx; z = cz
		else:
			var h = g.w.box(x - SX - 1.2, z, 7.4, 13.0, r)
			if h != null: x += h.x * h.z; z += h.y * h.z; hit = h
			h = g.w.box(x - SX, absf(z) - 16.2, 3.6, 1.6, r) if absf(z) > 14 and x < SX + 0.4 else null
			if h != null: x += h.x * h.z; z += h.y * signf(z) * h.z; hit = h
		if g.mode == "foot" and pf != null and up:
			var d := Vector2(x - pf.p.x, z - pf.p.z); var l = d.length()
			if l < 0.75 and l > 0.01: x += d.x / l * (0.75 - l); z += d.y / l * (0.75 - l)
	return [Vector2(x + C.x, z + C.z), hit]
func edge(p: Vector2, m) -> Variant: # край площадки у воды
	var x = p.x - C.x; var z = p.y - C.z; var d = sd(x, z)
	if d <= -m: return null
	var e = 0.2; var n := Vector2(sd(x + e, z) - sd(x - e, z), sd(x, z + e) - sd(x, z - e)).normalized(); p -= n * (d + m); return [p, Vector3(-n.x, -n.y, d + m)]
func solid(x, y, z) -> bool:
	x -= C.x; z -= C.z; y -= C.y; var A = ring(x, z)
	if on and absf(z) < 13.2 and (x > SX - 6 and x < SX + 9 and y < DK or x > SX + 6 and x < SX + 8.5 and y < 13): return true
	if A < 56.6 or A > 92.5: return y < 0.1
	if absf(z) < 4.8 and absf(x) > 50 and y < 5.4: return false
	if A < 71.6: return y < tier(A) - 0.1
	return A < 88.5 and y < 13.4 + clampf((A - 73.0) * 0.67, 0, 9.6)
func near(p) -> bool: return Vector2(p.x - C.x, p.z - C.z).length() < 760
# ---------- концерт
class Pad extends Control:
	var fn: Callable
	func _draw(): fn.call(self)
var st: Node3D; var pf = null; var mus: AudioStreamPlayer; var ana; var T := 0.0; var bt := 0.0; var lv := 0.0; var bass := 0.0; var ks := []; var beams := []; var real := []; var led; var ledp; var cv; var cvc; var pool := []; var fwq := []; var fwt := 6.0; var sparks := []; var conf; var cur := 0; var cnt := -1.0; var jm := false; var dm := 0; var ht := 0.0; var oldnt := 0.0; var cm := []; var crm; var rig; var hr; var L := []; var ph: MultiMeshInstance3D; var boom: AudioStreamWAV; var bp := []; var hue := 0.6; var bpm := 2.0; var lastk := 0.0; var avg := 0.2; var ribm
const RIG = preload("res://rig.gd")
const MO = preload("res://mo.gd")
func songs() -> Array: g.rad.scan(); return g.rad.L
func artist() -> String:
	var c := {}; var b = ""
	for q in songs():
		if q.a != "": c[q.a] = c.get(q.a, 0) + 1
	for k in c:
		if b == "" or c[k] > c[b]: b = k
	return b
func bus():
	if AudioServer.get_bus_index("Live") >= 0: return
	var b = AudioServer.bus_count; AudioServer.add_bus(b); AudioServer.set_bus_name(b, "Live"); AudioServer.set_bus_send(b, "Master")
	var eq := AudioEffectEQ6.new(); eq.set_band_gain_db(0, 4.0); eq.set_band_gain_db(1, 5.0); eq.set_band_gain_db(5, -2.0); var rv := AudioEffectReverb.new(); rv.room_size = 0.85; rv.damping = 0.45; rv.wet = 0.20; rv.dry = 0.95; rv.predelay_msec = 90.0; var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 18000; var an := AudioEffectSpectrumAnalyzer.new(); an.buffer_length = 0.2
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -0.6; lim.pre_gain_db = 0.0
	for e in [an, eq, rv, lp, lim]: AudioServer.add_bus_effect(b, e)
	ana = AudioServer.get_bus_effect_instance(b, 0)
func buy(k := 0): # из доната: билет куплен, переносимся на поле
	if on: stop()
	g.fade(func():
		if g.mode == "drive": g.cars[g.ci].vf = 0.0; g.mode = "foot"; g.gbx.out(g.cars[g.ci])
		g.hero.visible = true; g.hero.position = Vector3(C.x + 6.0, C.y + 0.18, C.z + 1.0); g.hero.rotation = Vector3(0, PI / 2, 0); g.yaw = -PI / 2; g.pit = 0.08; g.first = true; g.view = 0; begin(k))
func begin(k):
	if not rdy: build()
	L = songs(); cur = posmod(k, L.size()); on = true; st.visible = true; cnt = 5.0; oldnt = g.nt; g.nt = 1.0; T = 0.0; bt = 0.0; fwt = 3.0; bus()
	if g.rad.on: g.rad.on = false; g.rad.p.stop()
	visible = true; jm = false; dm = 0; g.hint("Концерт начинается! Кнопки справа: прыгать, танцевать, подняться на сцену")
	if L[0].a == "ONYX FM": g.hint("Своих песен нет: положи mp3 в папку ONYX RP в «Файлах», и на сцене заиграют они")
func stop():
	if not on: return
	on = false; st.visible = false; ph_ = 0; pt_ = 0.0; mus.stop(); g.nt = oldnt; jm = false; dm = 0; g.hint("Концерт окончен. Спасибо, что пришёл!")
	fw.clear(); g.std_dark(0.0)
	if g.hero.position.y - C.y > 1.0 and absf(g.hero.position.x - C.x - SX) < 7: g.hero.position.y = C.y + 0.18
func play_(d := 0):
	cur = posmod(cur + d, L.size()); mus.stream = g.rad.load_(L[cur].f)
	if mus.stream != null: mus.play()
	bt = 0.0; avg = 0.2; g.hint((L[cur].a + " — " if L[cur].a != "" else "") + L[cur].t)
func mt(c, r := 0.5, m := 0.0, em = null) -> StandardMaterial3D:
	var q := StandardMaterial3D.new(); q.albedo_color = Color(c); q.roughness = r; q.metallic = m
	if em != null: q.emission_enabled = true; q.emission = Color(em); q.emission_energy_multiplier = 2.0
	return q
func bx(s: SurfaceTool, p, z, b := Basis()): var q := BoxMesh.new(); q.size = z; s.append_from(q, 0, Transform3D(b, p))
func truss(s: SurfaceTool, a: Vector3, b: Vector3, w := 0.4): # ферма: четыре трубы и раскосы
	var d = b - a; var l = d.length(); var z = d / l; var x = z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized(); var y = x.cross(z); var B := Basis(x, y, z)
	for i in [-1, 1]:
		for j in [-1, 1]: bx(s, (a + b) / 2 + x * i * w / 2 + y * j * w / 2, Vector3(0.05, 0.05, l), B)
	var n = maxi(1, int(l / 0.6))
	for k in n:
		var o = a + z * (l * (k + 0.5) / n); var h = atan2(w, l / n) * (1 if k % 2 else -1); var q = sqrt(w * w + l * l / n / n)
		for i in [-1, 1]:
			bx(s, o + x * i * w / 2, Vector3(0.025, 0.025, q), B * Basis(Vector3.RIGHT, h)); bx(s, o + y * i * w / 2, Vector3(0.025, 0.025, q), B * Basis(Vector3.UP, h))
func mk(s, m, p = null, sh := false) -> MeshInstance3D: var o := MeshInstance3D.new(); o.mesh = s.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (p if p else st).add_child(o); return o
func srf() -> SurfaceTool: var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); return s
func glow(sz, col) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.albedo_color = col; m.disable_fog = true; var t := GradientTexture2D.new(); t.width = 32; t.height = 32; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0); var gr := Gradient.new(); gr.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)]); gr.offsets = PackedFloat32Array([0, 0.3, 1]); t.gradient = gr; m.albedo_texture = t; return m
func ramp(cs, os) -> GradientTexture1D: var t := GradientTexture1D.new(); var q := Gradient.new(); q.colors = PackedColorArray(cs); q.offsets = PackedFloat32Array(os); t.gradient = q; return t
func build():
	rdy = true; st = Node3D.new(); add_child(st); mus = AudioStreamPlayer.new(); mus.bus = "Live"; bus(); add_child(mus); mus.finished.connect(func(): if on: play_(1))
	var blk = mt("#0c0d0f", 0.7); var alu = mt("#b9bfc6", 0.35, 0.85); var s = srf()
	bx(s, Vector3(SX, DK / 2 + 0.05, 0), Vector3(12, DK - 0.1, 26)); bx(s, Vector3(SX + 8, 0.6, 0), Vector3(4, 1.2, 26))
	for sg in [-1, 1]:
		for k in 10: var h = DK * (10 - k) / 10.0 - 0.09; bx(s, Vector3(SX + 2, h / 2 + 0.09, sg * (13.17 + 0.34 * k)), Vector3(3.2, h, 0.34))
		bx(s, Vector3(SX - 5.4, DK + 0.18, sg * 4.2), Vector3(0.7, 0.36, 0.55), Basis(Vector3.BACK, 0.35)) # мониторы
	bx(s, Vector3(SX + 3.2, DK + 0.5, 5.6), Vector3(1.0, 1.0, 2.2)) # пульт диджея
	mk(s, blk, null, true); s = srf(); bx(s, Vector3(SX, DK + 0.005, 0), Vector3(12.05, 0.03, 26.05)); var dm_ = mt("#17181b", 0.32); dm_.normal_enabled = true; dm_.normal_texture = load("res://tex/n_asph_n.webp"); dm_.uv1_triplanar = true; mk(s, dm_)
	s = srf(); var H = 12.5; var xa = SX - 5.6; var xb = SX + 6.2 # фермы
	for z in [-13.6, 13.6]:
		for x in [xa, xb]: truss(s, Vector3(x, 0.1, z), Vector3(x, H + 1.2, z), 0.5)
		truss(s, Vector3(xa, H, z), Vector3(xb, H, z), 0.5)
	for x in [xa, (xa + xb) / 2, xb]: truss(s, Vector3(x, H, -13.6), Vector3(x, H, 13.6), 0.5)
	mk(s, alu, null, true); s = srf(); bx(s, Vector3(SX + 0.3, H + 0.45, 0), Vector3(12.6, 0.12, 28)); mk(s, blk)
	s = srf() # линейный массив: колонки дугой, сабы на земле
	for sg in [-1, 1]:
		for k in 10: bx(s, Vector3(xa - 0.4 + 0.022 * k * k * 0.5, H - 1.0 - k * 0.42, sg * 15.2), Vector3(0.75, 0.38, 1.35), Basis(Vector3.BACK, -0.06 * k * 0.5))
		for k in 6: bx(s, Vector3(SX - 6.9, 0.55 + 1.0 * (k % 2), sg * (3.0 + 1.35 * (k / 2) * 1.0 + 4.0)), Vector3(1.0, 0.96, 1.3))
	mk(s, mt("#101113", 0.85), null, true); s = srf()
	for sg in [-1, 1]: truss(s, Vector3(xa - 0.2, H + 1.0, sg * 14.0), Vector3(xa - 0.2, H + 1.0, sg * 16.2), 0.4)
	mk(s, alu); s = srf() # ограждение перед сценой
	for k in 15: var z = -14 + 2.0 * k; bx(s, Vector3(SX - 9.2, 1.05, z), Vector3(0.05, 0.05, 1.96)); bx(s, Vector3(SX - 9.2, 0.62, z), Vector3(0.02, 0.8, 1.9)); bx(s, Vector3(SX - 9.2, 0.6, z + 0.98), Vector3(0.05, 1.0, 0.05))
	mk(s, alu)
	# экраны
	var mkp = func(w, h, fn):
		var v := SubViewport.new(); v.size = Vector2i(w, h); v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_DISABLED; var p := Pad.new(); p.fn = fn; p.size = Vector2(w, h); v.add_child(p); add_child(v); return [v, p]
	var q = mkp.call(1024, 448, show_); led = q[0]; ledp = q[1]
	cv = SubViewport.new(); cv.size = Vector2i(400, 460); cv.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(cv); cvc = Camera3D.new(); cvc.cull_mask = 1 << 18; cvc.fov = 25; cv.add_child(cvc); cvc.current = true; var ce := Environment.new(); ce.background_mode = Environment.BG_COLOR; ce.background_color = Color("#24104a"); ce.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; ce.ambient_light_color = Color("#b9b4ff"); ce.ambient_light_energy = 0.9; cvc.environment = ce
	var scr = func(tx, p, sz, ry):
		var o := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = sz; o.mesh = m; var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded; uniform sampler2D t : source_color, filter_linear_mipmap; uniform vec2 n = vec2(256.0, 128.0); void fragment(){ vec3 c = texture(t, UV).rgb; vec2 q = abs(fract(UV * n) - 0.5); float d = clamp(1.0 - max(fwidth(UV.x) * n.x, fwidth(UV.y) * n.y), 0.0, 1.0); ALBEDO = c * 1.5 * mix(1.0, 1.35 * smoothstep(0.5, 0.30, max(q.x, q.y)), d); }"; sm.shader = sh; sm.set_shader_parameter("t", tx); sm.set_shader_parameter("n", sz * 24.0); o.material_override = sm; o.position = p; o.rotation.y = ry; st.add_child(o); var b = srf(); bx(b, Vector3.ZERO, Vector3(sz.x + 0.3, sz.y + 0.3, 0.3)); var f = mk(b, blk, o); f.position.z = -0.17
	scr.call(led.get_texture(), Vector3(SX + 5.6, 7.2, 0), Vector2(20.5, 9.0), -PI / 2)
	for sg in [-1, 1]: scr.call(cv.get_texture(), Vector3(SX + 1.0, 7.2, sg * 20.4), Vector2(8.0, 9.2), -PI / 2 + sg * 0.22)
	s = srf()
	for sg in [-1, 1]:
		for e in [-3.6, 3.6]: truss(s, Vector3(SX + 1.5, 0.1, sg * 20.4 + e), Vector3(SX + 1.5, 12.3, sg * 20.4 + e), 0.4)
	mk(s, alu)
	# лучи: 14 на фермах, 12 на крыше стадиона
	for k in 3: var l := SpotLight3D.new(); l.spot_range = 62; l.spot_angle = 34; l.light_energy = 0; l.shadow_enabled = false; l.position = Vector3(xa, H, [-10.0, 0.0, 10.0][k]); st.add_child(l); real.append(l)
	var kl := SpotLight3D.new(); kl.spot_range = 30; kl.spot_angle = 20; kl.light_color = Color("#fff3e2"); kl.position = Vector3(SX - 18, 11, 0); kl.light_cull_mask = 0xFFFFF; st.add_child(kl); real.append(kl); var bl := OmniLight3D.new(); bl.omni_range = 17; bl.position = Vector3(SX + 1, 6.5, 0); st.add_child(bl); real.append(bl)
	people(); singer(); fire(); boom_(); fw = load("res://fwk.gd").new(); st.add_child(fw); fw.setup(func(): return g.cam.global_position, boom); rigs()
	var fi := OmniLight3D.new(); fi.omni_range = 75; fi.omni_attenuation = 0.7; fi.position = Vector3(0, 24, 0); st.add_child(fi); real.append(fi)
	for o in R.get_children(): if String(o.name) == "X_ribbon": ribm = o.mesh.surface_get_material(0)
var fw; var ph_ := 0; var pt_ := 0.0; var lgt := []; var stb := []; var las := []; var strobe := 0.0; var dkk := 0.0; var hz := []
func rigs(): # поворотные головы: корпус, скоба, линза; световые панели и лазеры
	var nzt = load("res://tex/noise.png"); var bs = load("res://shd/beam.gdshader"); var blk = mt("#0d0e10", 0.45, 0.4); var me := {}
	for q in [["a", 36.0, 1.5], ["b", 78.0, 2.7]]:
		var a = srf()
		for i in 25:
			var t = TAU * i / 24
			for e in 2: a.set_normal(Vector3(cos(t), 0, sin(t))); a.set_uv(Vector2(i / 24.0, e)); a.add_vertex(Vector3(cos(t) * (0.13 if e == 0 else q[2]), -q[1] * e - 0.30, sin(t) * (0.13 if e == 0 else q[2])))
		for i in 24:
			for v in [0, 1, 2, 1, 3, 2]: a.add_index(i * 2 + v)
		me[q[0]] = a.commit()
	var hd = srf(); var cy := CylinderMesh.new(); cy.top_radius = 0.12; cy.bottom_radius = 0.17; cy.height = 0.42; cy.radial_segments = 14; hd.append_from(cy, 0, Transform3D(Basis(), Vector3(0, -0.08, 0)))
	for k in 5: var r := CylinderMesh.new(); r.top_radius = 0.175; r.bottom_radius = 0.175; r.height = 0.018; r.radial_segments = 14; hd.append_from(r, 0, Transform3D(Basis(), Vector3(0, 0.08 - k * 0.045, 0)))
	var hm = hd.commit(); var yk = srf()
	for sg in [-1, 1]: bx(yk, Vector3(sg * 0.215, 0.10, 0), Vector3(0.05, 0.42, 0.12))
	bx(yk, Vector3(0, 0.33, 0), Vector3(0.48, 0.05, 0.14)); bx(yk, Vector3(0, 0.44, 0), Vector3(0.38, 0.16, 0.30)); var ym = yk.commit(); var ln_ := CylinderMesh.new(); ln_.top_radius = 0.135; ln_.bottom_radius = 0.135; ln_.height = 0.02; ln_.radial_segments = 14
	var P := []; var xa = SX - 5.6; var xb = SX + 6.2; var H = 12.5
	for r in 3:
		for k in 9: P.append([Vector3([xa, (xa + xb) / 2, xb][r], H - 0.86, -12.4 + 3.1 * k), "a", r, k, 1.0])
	for k in 8: P.append([Vector3(SX + 4.9, DK + 0.62, -11.9 + 3.4 * k), "a", 3, k, -1.0]) # с пола вверх
	for sg in [-1, 1]:
		for k in 4: P.append([Vector3(xa - 0.35, 3.2 + 2.4 * k, sg * 13.6), "a", 4, k + (4 if sg > 0 else 0), 1.0])
	for k in 20: var t = TAU * (k + 0.5) / 20; P.append([Vector3(cos(t) * 50, 26.6, sin(t) * 33), "b", 5, k, 1.0])
	for q in P:
		var o := Node3D.new(); o.position = q[0]; st.add_child(o)
		if q[4] < 0: o.rotation.x = PI
		var y := MeshInstance3D.new(); y.mesh = ym; y.material_override = blk; o.add_child(y); var h := Node3D.new(); o.add_child(h); var c := MeshInstance3D.new(); c.mesh = hm; c.material_override = blk; h.add_child(c); var l := MeshInstance3D.new(); l.mesh = ln_; l.position.y = -0.30; var lm := StandardMaterial3D.new(); lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; l.material_override = lm; h.add_child(l)
		var b := MeshInstance3D.new(); b.mesh = me[q[1]]; var m := ShaderMaterial.new(); m.shader = bs; m.set_shader_parameter("nz", nzt); b.material_override = m; h.add_child(b); var gw = fw.glow(1.5 if q[1] == "a" else 3.0, Color.WHITE); fw.remove_child(gw); h.add_child(gw); gw.position.y = -0.34; gw.visible = true
		if q[1] == "b": o.scale = Vector3.ONE * 1.5; b.scale = Vector3.ONE / 1.5
		for e in [y, c, l, b]: e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for e in [y, c, l]: e.visibility_range_end = 90.0
		lgt.append({"h": h, "m": m, "l": lm, "g": gw.material_override, "r": q[2], "k": q[3], "s": q[4]})
	for r in 2: # панели-ослепители: ячейки ламп
		for k in 6:
			var o := MeshInstance3D.new(); var qd := QuadMesh.new(); qd.size = Vector2(1.7, 0.85); o.mesh = qd; o.position = Vector3(xa - 0.36, H + 0.05 if r == 0 else DK - 0.75, -11.5 + 4.6 * k); o.rotation.y = -PI / 2; var m := ShaderMaterial.new(); var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, cull_disabled; uniform float p = 0.0; uniform vec3 c = vec3(1.0, 0.9, 0.75); void fragment(){ vec2 q = fract(UV * vec2(4.0, 2.0)) - 0.5; float d = length(q); float r = smoothstep(0.46, 0.42, d); float h = smoothstep(0.42, 0.0, d); ALBEDO = mix(vec3(0.015), vec3(0.05) + c * p * (0.6 + 5.0 * h * h), r); }"; m.shader = sh; o.material_override = m; st.add_child(o); stb.append(m)
	for sg in [-1, 1]: # лазеры: веер тонких лучей
		var s = srf(); var N := 14; var c := 0
		for k in N:
			for ax in 2:
				var a = (k - (N - 1) / 2.0) * 0.075; var d = Vector3(-cos(a), 0, sin(a)); var w = (Vector3(sin(a), 0, cos(a)) if ax == 0 else Vector3.UP) * 0.022
				for v in [[-w, 0.0], [w, 0.0], [d * 105 - w * 2.4, 1.0], [d * 105 + w * 2.4, 1.0]]: s.set_uv(Vector2(v[1], float(k) / N)); s.set_normal(Vector3.UP); s.add_vertex(v[0])
				for v in [0, 1, 2, 1, 3, 2]: s.add_index(c + v)
				c += 4
		var m := ShaderMaterial.new(); var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled; uniform float p = 0.0; uniform vec3 c = vec3(0.1, 1.0, 0.3); uniform sampler2D nz : repeat_enable; void fragment(){ float s = texture(nz, vec2(UV.x * 2.0 + TIME * 0.05, UV.y)).r; ALBEDO = c * 2.2; ALPHA = p * (1.0 - UV.x * 0.8) * (0.35 + s); }"; m.shader = sh; m.set_shader_parameter("nz", nzt); var o = mk(s, m); o.position = Vector3(xa - 0.4, 9.4, sg * 12.6); las.append([o, m, sg])
	for k in 9: var q = fw.glow(17.0, Color.WHITE); fw.remove_child(q); st.add_child(q); q.position = Vector3(SX - 6 + (k % 3) * 4.5, DK + 1.0 + (k % 2) * 2.0, -13 + 3.2 * k); q.visible = true; hz.append(q)
func phase(dt, pl): # обычный звук, затишье, и всё на максимум
	pt_ += dt; var o = ph_
	if not pl: ph_ = 0; pt_ = 0.0
	elif ph_ == 0 and pt_ > 22.0 and (lv > 0.28 or pt_ > 34.0): ph_ = 1
	elif ph_ == 1 and (pt_ > 3.6 and bass == 1.0 or pt_ > 6.5): ph_ = 2
	elif ph_ == 2 and pt_ > 24.0: ph_ = 0
	if o != ph_:
		pt_ = 0.0
		if ph_ == 2: drop()
		elif ph_ == 0: fwt = 5.0
	var b = AudioServer.get_bus_index("Live"); var eq = AudioServer.get_bus_effect(b, 1); var rv = AudioServer.get_bus_effect(b, 2); var k = 1 - exp(-dt * (14.0 if ph_ == 2 else 2.0)); mxv = lerpf(mxv, [-6.5, -11.0, 2.5][ph_], k); cut = lerpf(cut, [17000.0, 900.0, 20000.0][ph_], 1 - exp(-dt * (20.0 if ph_ == 2 else 0.9)))
	eq.set_band_gain_db(0, lerpf(eq.get_band_gain_db(0), [1.0, -4.0, 9.0][ph_], k)); eq.set_band_gain_db(1, lerpf(eq.get_band_gain_db(1), [1.0, -3.0, 8.0][ph_], k)); eq.set_band_gain_db(5, lerpf(eq.get_band_gain_db(5), [-1.0, -6.0, 3.0][ph_], k)); rv.wet = lerpf(rv.wet, [0.10, 0.34, 0.20][ph_], k)
var mxv := -6.5; var cut := 17000.0
func drop(): # удар: колонки на полную, вспышка, залп, конфетти
	volley(); fwt = 1.4; strobe = 1.0; conf.restart(); conf.emitting = true; g.shake = maxf(g.shake, 0.22)
	for k in 3: shoot(1.0 + k * 0.25)
func moves(dt, pl):
	phase(dt, pl); strobe = maxf(0.0, strobe - dt * 0.35); var mx = ph_ == 2; var pat = int(T / 7.0) % 4; var hit = 0.35 + 0.65 * bass
	if mx and bass == 1.0: g.shake = maxf(g.shake, 0.045)
	for q in lgt:
		var k = q.k; var r = q.r; var h = fposmod(hue + (0.42 if (k + r) % 3 == 0 else 0.0) + (0.10 if k % 2 else 0.0), 1.0); var a: float; var b: float; var p = 1.0
		if r == 5: a = sin(T * (0.9 if mx else 0.4) + k * 0.6) * 0.45; b = 0.55 + 0.35 * sin(T * (0.8 if mx else 0.3) + k * (0.31 if pat % 2 else 1.7))
		elif r == 3: a = sin(T * (1.7 if mx else 0.6) + k * 0.45) * 0.55; b = 0.45 + 0.4 * sin(T * 0.7 + k * 0.8)
		else:
			match pat:
				0: a = sin(T * (1.8 if mx else 0.7) + k * 0.55) * 0.8; b = 0.65 + 0.45 * sin(T * 0.9 + r)
				1: a = (k - 4) * 0.20 * sin(T * (2.0 if mx else 0.8)); b = 0.75 + 0.35 * cos(T * (2.0 if mx else 0.8) + r)
				2: a = (k - 4) * 0.16; b = 0.35 + 0.75 * absf(sin(T * (1.5 if mx else 0.6) + r * 0.5))
				_: a = sin(T * 1.1 + r * 2.1 + k * PI) * 0.65; b = 0.7 + 0.5 * sin(T * 1.3 + k * 0.7)
		if ph_ == 1: # все лучи сходятся на артисте
			if r == 5 or r == 3: p = 0.0
			else: p = 0.25 + 0.75 * minf(1.0, pt_ / 5.0) * (0.6 + 0.4 * sin(T * lerpf(6.0, 26.0, minf(1.0, pt_ / 5.0)) + k)); var d = (pf.p + Vector3(0, 1.0, 0) - q.h.get_parent().position).normalized(); q.h.basis = Basis(Quaternion(Vector3.DOWN, d)); h = fposmod(0.08 + hue * 0.0, 1.0)
		elif mx: p = hit * (1.0 if (k + int(bt)) % 2 == 0 or strobe > 0 else 0.45)
		else: p = (0.50 + 0.30 * bass) * (1.0 if (k + r + int(bt * 0.5)) % 3 != 0 else 0.0) * (0.8 if pl else 0.35)
		if ph_ != 1: q.h.basis = (Basis(Vector3.UP, -TAU * (k + 0.5) / 20) * Basis(Vector3.BACK, -b - 0.2) * Basis(Vector3.RIGHT, a)) if r == 5 else Basis(Vector3.RIGHT, a) * Basis(Vector3.BACK, -b * q.s)
		var c = Color.from_hsv(h, 0.25 if ph_ == 1 else 0.78, 1.0); q.m.set_shader_parameter("c", c); q.m.set_shader_parameter("p", p * (0.62 if r == 5 else 1.05)); q.l.albedo_color = Color(0.03, 0.03, 0.03).lerp(c.lerp(Color.WHITE, 0.6), minf(1.0, p * 1.4)); q.g.albedo_color = Color(c.r, c.g, c.b, minf(1.0, p) * 0.75)
	var sb = 1.0 if mx and (strobe > 0.25 and fposmod(T * 11.0, 1.0) < 0.35 or bass > 0.85) else 0.0
	for i in stb.size(): stb[i].set_shader_parameter("p", maxf(sb, (0.12 + 0.35 * bass if pl and i >= 6 and ph_ != 1 else 0.0)))
	for q in las: q[1].set_shader_parameter("p", move_toward(q[1].get_shader_parameter("p") if q[1].get_shader_parameter("p") != null else 0.0, (0.45 + 0.4 * bass) if mx and fposmod(pt_, 9.0) > 2.5 else 0.0, dt * 3)); var lc = Color.from_hsv(fposmod(0.36 + hue * 0.5, 1), 0.95, 1); q[1].set_shader_parameter("c", Vector3(lc.r, lc.g, lc.b)); q[0].rotation = Vector3(sin(T * 0.9 + q[2]) * 0.5, sin(T * 0.7) * 0.25 * q[2], 0.06 + 0.16 * sin(T * 1.3 + q[2]))
	for i in hz.size(): var c = Color.from_hsv(fposmod(hue + i * 0.04, 1), 0.7, 1); hz[i].position.y = DK + 1.6 + sin(T * 0.23 + i) * 1.1; hz[i].material_override.albedo_color = Color(c.r, c.g, c.b, (0.030 + 0.045 * bass) * (1.0 if pl else 0.4) * (0.4 if ph_ == 1 else 1.0))
func people(): # зрители на поле, на нижнем ярусе и огоньки телефонов
	var K = load("res://scn/crowd.scn").instantiate(); var me := {}; var rn := RandomNumberGenerator.new(); rn.seed = 11
	for o in K.get_children(): me[String(o.name)] = o.mesh
	K.free(); crm = me["ca00"].surface_get_material(0); var G := {}
	var put = func(p, ry, lo): # [сетка, клетка]
		var k = [0, 2, 1, 3, 0, 2, 0, 3][rn.randi() % 8]; var v = [0, 0, 1, 2][rn.randi() % 4]; var key = "%s%d%d|%d|%d" % ["b" if lo else "a", k, v, floori(p.x / 26), floori(p.z / 26)]
		if not G.has(key): G[key] = []
		var c = Color(["1d2430", "20262b", "8b1f1f", "7a5a34", "2c4a6a", "c9ccd0", "19191b", "3a4a2e", "b04a18", "e2e2de", "4a2f6a"][rn.randi() % 11]).srgb_to_linear(); c.a = rn.randf(); G[key].append([Transform3D(Basis(Vector3.UP, ry + rn.randf_range(-0.25, 0.25)).scaled(Vector3.ONE * rn.randf_range(0.92, 1.05)), p), c])
	for i in 330: # перед сценой плотно, к центру реже
		var x = SX - 10.2 - pow(rn.randf(), 1.35) * 38; var z = rn.randf_range(-22, 22) * (0.75 + 0.25 * rn.randf()); var p = Vector3(x, 0.18, z)
		if Vector2(x - 6, z - 1).length() < 1.7: continue
		var ok = true
		ok = not cm.any(func(q): return Vector2(x, z).distance_squared_to(q) < 0.42)
		if ok: put.call(p, atan2(SX - x, -z * 0.35), false); cm.append(Vector2(x, z))
	var B = load("res://std.gd"); var P := []
	for i in 2300: # трибуны: на креслах
		var t = rn.randf() * TAU; var up = rn.randf() < 0.45; var r = rn.randi() % (18 if up else 20); var A = (73.68 + r * 0.744 if up else 57.36 + r * 0.693) + 0.1; var c = cos(t); var s = sin(t); var x = signf(c) * pow(absf(c), 2 / E) * A; var z = signf(s) * pow(absf(s), 2 / E) * (A - 18.28)
		if x > 44 or not up and absf(z) < 7 or absf(absf(x) - 25) < 1.8: continue # за сценой пусто
		var y = 13.72 + r * 0.5 if up else 1.63 + r * 0.4195; P.append(Vector3(x, y + 1.5, z))
		if rn.randf() < 0.30: put.call(Vector3(x, y, z), atan2(SX - x, -z), true)
	for key in G:
		var a = key.split("|"); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = me["c" + a[0]]; var A = G[key]; mm.instance_count = A.size(); var c := Vector3.ZERO
		for q in A: c += q[0].origin / A.size()
		for i in A.size(): var X = A[i][0]; X.origin -= c; mm.set_instance_transform(i, X); mm.set_instance_custom_data(i, A[i][1]); mm.set_instance_color(i, Color.WHITE)
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.position = c; o.extra_cull_margin = 1.0; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; st.add_child(o)
	var qm := QuadMesh.new(); qm.size = Vector2(0.55, 0.55); var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, shadows_disabled; varying float a; void vertex(){ float f = INSTANCE_CUSTOM.x; MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); VERTEX.x += sin(TIME * 1.7 + f * 20.0) * 0.25; a = step(0.45, fract(f * 5.0 + floor(TIME * 0.11 + f * 3.0) * 0.37)) * (0.7 + 0.3 * sin(TIME * 5.0 + f * 40.0)); } void fragment(){ float d = length(UV - 0.5) * 2.0; ALBEDO = vec3(0.86, 0.93, 1.0) * 2.0; ALPHA = pow(max(0.0, 1.0 - d), 2.5) * a; }"
	var lm := ShaderMaterial.new(); lm.shader = sh; qm.material = lm; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = qm; mm.instance_count = P.size()
	for i in P.size(): mm.set_instance_transform(i, Transform3D(Basis(), P[i])); mm.set_instance_custom_data(i, Color(rn.randf(), 0, 0))
	ph = MultiMeshInstance3D.new(); ph.multimesh = mm; ph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; st.add_child(ph)
func singer(): # артист на сцене: выдуманный человек, не портрет
	var o := Node3D.new(); st.add_child(o); var b = load("res://ped/ped0.glb").instantiate(); o.add_child(b); var sk = b.find_children("*", "Skeleton3D", true, false)[0]; var me = b.find_children("*", "MeshInstance3D", true, false)[0]; var cmt := ShaderMaterial.new(); cmt.shader = load("res://shd/ped.gdshader"); cmt.set_shader_parameter("cn", load("res://ped/cn.jpg")); cmt.set_shader_parameter("cc", load("res://ped/cc.jpg")); var fm := StandardMaterial3D.new(); fm.albedo_texture = load("res://ped/s0.jpg"); fm.roughness = 0.62; me.set_surface_override_material(0, cmt); me.set_surface_override_material(1, fm); me.extra_cull_margin = 2.0; me.layers = 1 | 1 << 18
	for q in [["c1", Vector3(0.21, 0.215, 0.235)], ["c2", Vector3(0.015, 0.016, 0.02)], ["c3", Vector3(0.02, 0.02, 0.022)], ["c4", Vector3(0.5, 0.02, 0.02)]]: me.set_instance_shader_parameter(q[0], q[1])
	var ap := AnimationPlayer.new(); sk.get_parent().add_child(ap); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; ap.root_node = NodePath(".."); var l := AnimationLibrary.new()
	for n in ["Shift", "Walk"]: l.add_animation(n, MO.anim(n, sk, String(sk.name), 1.0, 7.0))
	ap.add_animation_library("", l); rig = RIG.new(); rig.setup(o, sk)
	var mi := BoneAttachment3D.new(); mi.bone_name = "handR"; sk.add_child(mi); var c := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.016; cy.bottom_radius = 0.020; cy.height = 0.19; c.mesh = cy; c.material_override = mt("#141518", 0.4, 0.5); var h := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.030; sp.height = 0.06; h.mesh = sp; h.material_override = mt("#6d7278", 0.45, 0.8); h.position.y = 0.115; c.add_child(h); st.add_child(c)
	for e in [c, h]: e.layers = 1 | 1 << 18
	pf = {"o": o, "ap": ap, "sk": sk, "mic": c, "p": Vector3(SX - 2, DK, 0), "to": Vector3(SX - 2, DK, 0), "t": 2.0, "mv": 0, "mt": 0.0, "h": -PI / 2, "w": 0.0}
	for k in 2: var li := SpotLight3D.new(); li.light_cull_mask = 1 << 18; li.spot_range = 12; li.spot_angle = 40; li.light_energy = 0.8; st.add_child(li); real.append(li)
	hr = RIG.new(); hr.setup(g.hero, g.hero.sk)
func parts(n, life, m, vis := 60.0) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.one_shot = true; p.explosiveness = 1.0; p.emitting = false; p.visibility_aabb = AABB(Vector3.ONE * -vis, Vector3.ONE * vis * 2); var q := QuadMesh.new(); q.size = Vector2(0.5, 0.5); q.material = m; p.draw_pass_1 = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; st.add_child(p); return p
func fire():
	var gm = glow(1, Color(1.5, 1.5, 1.5)); gm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; gm.billboard_keep_scale = true
	for k in 6: # фонтаны искр и огонь у края сцены
		var p = parts(150, 1.3, gm, 12.0); p.one_shot = false; p.explosiveness = 0.0; p.position = Vector3(SX - 5.6, DK, -11.5 + 4.6 * k); var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 6.0; m.initial_velocity_min = 9.0; m.initial_velocity_max = 13.0; m.gravity = Vector3(0, -9.8, 0); m.scale_min = 0.18; m.scale_max = 0.40; m.color_ramp = ramp([Color(1, 1, 0.9), Color(1, 0.8, 0.4), Color(1, 0.4, 0.1, 0)], [0, 0.5, 1]); p.process_material = m; sparks.append(p)
	conf = parts(420, 7.0, null, 30.0); conf.explosiveness = 0.85; var cq := QuadMesh.new(); cq.size = Vector2(0.09, 0.055); var cmm := StandardMaterial3D.new(); cmm.vertex_color_use_as_albedo = true; cmm.cull_mode = BaseMaterial3D.CULL_DISABLED; cmm.roughness = 0.4; cq.material = cmm; conf.draw_pass_1 = cq; conf.position = Vector3(SX - 12, 7.0, 0); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(8, 1, 16); pm.direction = Vector3(-0.4, 1, 0); pm.spread = 40; pm.initial_velocity_min = 6; pm.initial_velocity_max = 12; pm.gravity = Vector3(0, -2.6, 0); pm.damping_min = 2.0; pm.damping_max = 3.0; pm.particle_flag_rotate_y = true; pm.angle_min = 0; pm.angle_max = 360; pm.angular_velocity_min = -300; pm.angular_velocity_max = 300; pm.color_initial_ramp = ramp([Color("#e8e8e8"), Color("#ff3355"), Color("#ffd23c"), Color("#3c9bff"), Color("#1c1c1e")], [0, 0.25, 0.5, 0.75, 1]); conf.process_material = pm
func boom_(): # хлопок салюта: шум, быстро глохнет
	boom = AudioStreamWAV.new(); boom.format = AudioStreamWAV.FORMAT_16_BITS; boom.mix_rate = 22050; var D := PackedByteArray(); var n = 30000; D.resize(n * 2); var y := 0.0; var y2 := 0.0; seed(5)
	for i in n:
		var t = i / 22050.0; var w = randf_range(-1, 1); y += (w - y) * 0.09; y2 += (w - y2) * 0.5; var v = (y * 3.4 + sin(TAU * 52 * t * (1.0 - t * 0.25)) * 0.8) * exp(-t * 5.5) + y2 * exp(-t * 34) * 0.8 + (w * 0.22 * exp(-t * 3.0) if t > 0.35 and randf() < 0.05 else 0.0); D.encode_s16(i * 2, int(clampf(v, -1, 1) * 30000))
	boom.data = D; randomize()
const FT := ["peony", "chrys", "willow", "ring", "crackle", "palm", "peony", "chrys"]
func shoot(dl := 0.0): # ракета из-за трибуны, потом шар одного из видов
	var sg = [-1, 1][randi() % 2]; fw.fire(Vector3(randf_range(-58, 62), 27, sg * randf_range(34, 64)), randf_range(24, 50), FT[randi() % FT.size()], Color.from_hsv(randf(), randf_range(0.75, 0.95), 1.0), dl)
func volley(): # залп по кругу: одинаковые шары разом, веером искры со сцены
	var h = randf(); var ty = FT[randi() % FT.size()]
	for k in 6: var t = TAU * k / 6 + 0.4; fw.fire(Vector3(cos(t) * 62, 27, sin(t) * 46), 30.0, ty, Color.from_hsv(fposmod(h + (k % 2) * 0.12, 1), 0.88, 1.0), 0.05 * k)
	for k in 6: fw.fire(Vector3(SX + 6, 13.6, -13.0 + 5.2 * k), 0.0, "fan", Color.from_hsv(fposmod(h + k * 0.05, 1), 0.8, 1.0), 0.07 * absf(k - 2.5))
func lamps(k):
	for o in R.get_children():
		if String(o.name) == "X_lamp": o.mesh.surface_get_material(0).set_shader_parameter("off", k)
func act_salut():
	volley()
	for k in 6: shoot(0.9 + k * 0.32)
func show_(c): # большой экран
	var W = 1024.0; var H = 448.0; var f = g.rad.f; var h1 = Color.from_hsv(hue, 0.85, 0.22); var h2 = Color.from_hsv(fposmod(hue + 0.12, 1), 0.9, 0.55)
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)]), PackedColorArray([Color("#06040d"), h1, h2.darkened(0.55), Color("#06040d")]))
	if cnt > 0: c.draw_string(f, Vector2(0, 300), str(int(ceil(cnt))), HORIZONTAL_ALIGNMENT_CENTER, W, 260, Color.WHITE); return
	if ph_ == 1 or fposmod(T, 20.0) > 9.0 or not mus.playing: # крупный план артиста во весь экран
		var t = cv.get_texture(); c.draw_texture_rect_region(t, Rect2(0, 0, W, H), Rect2(0, 72, 400, 175), Color(1.05, 1.02, 1.1)); c.draw_rect(Rect2(0, 0, W, H), Color(h1, 0.18))
		for i in 32:
			var h = 6 + 110 * ks[i] if ks.size() > 31 else 6.0; var col = Color.from_hsv(fposmod(hue + i * 0.012, 1), 0.75, 1)
			for sg in 2: c.draw_rect(Rect2((4 + i * 9.5) if sg == 0 else (W - 12 - i * 9.5), H - h, 6, h), col)
		if L.size() and ph_ != 1: c.draw_string(f, Vector2(24, 46), L[cur].t, HORIZONTAL_ALIGNMENT_LEFT, W, 32, Color(1, 1, 1, 0.9))
		return
	var cc = Vector2(W / 2, H / 2 - 6); var N = 96 # кольцо под музыку
	for ring_ in 2:
		var P := PackedVector2Array()
		for i in N + 1: var a = TAU * i / N; var k = ks[int(absf(fposmod(a / TAU * 2.0 + 0.25, 2.0) - 1.0) * 31)] if ks.size() > 31 else 0.0; P.append(cc + Vector2(cos(a), sin(a)) * (150 + ring_ * 22 + k * (90 - ring_ * 40) + bass * 22))
		c.draw_polyline(P, Color.from_hsv(fposmod(hue + 0.4 + ring_ * 0.1, 1), 0.7, 1, 0.85 - ring_ * 0.4), 5 - ring_ * 2, true)
	for i in 32:
		var h = 8 + 150 * ks[i] if ks.size() > 31 else 8.0; var col = Color.from_hsv(fposmod(hue + i * 0.012, 1), 0.75, 1)
		for sg in 2: var x = (W / 2 - 14 - i * 15.6) if sg == 0 else (W / 2 + 4 + i * 15.6); c.draw_rect(Rect2(x, H - h, 11, h), col); c.draw_rect(Rect2(x, 0, 11, h * 0.4), Color(col, 0.35))
	if L.size():
		var q = L[cur]; var z = 96.0
		while z > 30 and f.get_string_size(q.a if q.a != "" else q.t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(z)).x > 860: z -= 4
		var pl = 1.0 + bass * 0.10; c.draw_set_transform(Vector2(W / 2, H / 2), 0, Vector2(pl, pl)); c.draw_string(f, Vector2(-W / 2, 14), (q.a if q.a != "" else q.t).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, W, int(z), Color.WHITE)
		if q.a != "": c.draw_string(f, Vector2(-W / 2, 70), q.t, HORIZONTAL_ALIGNMENT_CENTER, W, 38, Color(1, 1, 1, 0.86))
		c.draw_set_transform(Vector2.ZERO)
func hear(dt): # громкость и удары берутся из самой песни
	if ks.size() < 32: ks.resize(32); ks.fill(0.0)
	if ana == null or not mus.playing: bass = lerpf(bass, 0.0, dt * 4); return
	var a = 40.0; var sum = 0.0
	for i in 32:
		var b = a * 1.21; var m = ana.get_magnitude_for_frequency_range(a, b).length(); var v = clampf((60.0 - mxv + linear_to_db(maxf(m, 1e-6))) / 52.0, 0, 1); ks[i] = maxf(v, ks[i] - dt * 2.6); a = b; sum += v
	lv = lerpf(lv, clampf(sum / 20.0, 0, 1), 1 - exp(-dt * 6)); var bb = ana.get_magnitude_for_frequency_range(38, 130).length(); avg = lerpf(avg, bb, 1 - exp(-dt * 0.9))
	var k = clampf((bb / maxf(avg, 1e-4) - 0.9) * 1.1, 0, 1)
	if k > 0.45 and T - lastk > 0.27:
		var d = T - lastk; lastk = T; bass = 1.0
		if d < 1.2 and 1.0 / d < 2.9: bpm = lerpf(bpm, clampf(1.0 / d * (2.0 if d > 0.75 else 1.0), 1.4, 2.9), 0.12)
	else: bass = maxf(0.0, bass - dt * 4.5)
func sing(dt): # артист ходит по сцене, пританцовывает, поёт в микрофон
	var o = pf.o; pf.t -= dt; pf.mt -= dt
	if pf.t < 0: pf.t = randf_range(4, 9); pf.to = Vector3(SX + randf_range(-4.6, 0.5), DK, randf_range(-8.5, 8.5))
	if pf.mt < 0: pf.mt = randf_range(3, 6); pf.mv = randi() % 5
	var d = pf.to - pf.p; d.y = 0; var w = d.length() > 0.25; var v = minf(1.5, d.length() * 1.5) if w else 0.0; pf.w = lerpf(pf.w, v, 1 - exp(-dt * 5))
	if d.length() > 0.02: pf.p += d.normalized() * minf(pf.w * dt, d.length())
	var hh = atan2(d.x, d.z) if pf.w > 0.5 and pf.to.x < pf.p.x + 1.5 else -PI / 2 + clampf(-pf.p.z * 0.02, -0.3, 0.3); pf.h = lerp_angle(pf.h, hh, 1 - exp(-dt * 5)); o.position = pf.p; o.rotation.y = pf.h
	var n = "Walk" if pf.w > 0.45 else "Shift"
	if pf.ap.current_animation != n: pf.ap.play(n, 0.3)
	pf.ap.speed_scale = maxf(0.6, pf.w / 1.3) if n == "Walk" else 1.0; pf.ap.advance(dt)
	var b = fposmod(bt, 2.0); var up = absf(sin(bt * PI)); var j = 0.0; var en = clampf(lv * 1.5, 0.3, 1.0)
	if n == "Shift":
		var fl_ = rig.pos("footL"); var fr = rig.pos("footR"); if pf.mv == 0: j = maxf(0, sin(bt * TAU)) * 0.20 * en
		rig.move(Vector3(sin(bt * PI) * 0.07, -0.05 - 0.05 * (1.0 - up) + j, 0)); var sd_ = maxf(0, sin(bt * PI)) * 0.09; var se = maxf(0, -sin(bt * PI)) * 0.09; rig.leg("L", fl_ + Vector3(0.05, sd_ + j, 0.04)); rig.leg("R", fr + Vector3(-0.05, se + j, 0.04)) # ноги шире, качается на месте
	rig.bend("spine", Vector3.RIGHT, 0.10 + 0.08 * sin(bt * TAU) * en); rig.bend("chest", Vector3.UP, sin(bt * PI) * 0.16); rig.bend("head", Vector3.RIGHT, 0.10 * sin(bt * TAU + 0.5))
	var hp = rig.pos("head"); var fw = Vector3(-0.02, 0.035, 0.165) + hp; rig.arm("R", fw + Vector3(-0.055, -0.10, 0.055)) # микрофон у рта
	var tl = [Vector3(0.36, 1.90 + 0.10 * up, 0.18), Vector3(0.48 + 0.1 * sin(bt * PI), 1.30 + 0.12 * up, 0.38), Vector3(0.46, 1.50 + 0.12 * sin(bt * TAU), 0.42), Vector3(0.34 * cos(bt * PI) + 0.2, 1.85, 0.22), Vector3(0.30, 1.05, 0.25)][pf.mv]; pf.la = pf.get("la", tl).lerp(tl, 1 - exp(-dt * 8)); rig.arm("L", pf.la + Vector3(0, j, 0))
	var X = o.transform; var hr_ = X * rig.pos("handR"); var mo = X * (rig.pos("head") + Vector3(0.0, 0.03, 0.125)); var ax = (mo - hr_).normalized(); var px = ax.cross(Vector3.UP).normalized(); pf.mic.transform = Transform3D(Basis(px, ax, px.cross(ax)), mo - ax * 0.135)
	var cp = Vector3(pf.p.x - 5.2, DK + 1.25, pf.p.z + sin(T * 0.21) * 1.6); cvc.global_position = C + cp; cvc.look_at(C + pf.p + Vector3(0, 1.18, 0)); real[5].position = pf.p + Vector3(-5, 4, 3); real[5].look_at(C + pf.p + Vector3(0, 1.2, 0)); real[6].position = pf.p + Vector3(3, 4, -4); real[6].look_at(C + pf.p + Vector3(0, 1.4, 0)); real[6].light_color = Color.from_hsv(hue, 0.6, 1)
func me_(dt): # герой прыгает и танцует под музыку
	var on_ = g.mode == "foot" and (jm or dm > 0) and absf(g.sp) < 0.4 and not g.air
	ht = move_toward(ht, 1.0 if on_ else 0.0, dt * 4)
	if ht <= 0.0 or g.mode != "foot": return
	var k = ht; var H = g.hero; hr.sk = H.sk; var up = absf(sin(bt * PI)); var j = maxf(0, sin(bt * TAU)) * 0.30 * k if jm else 0.0; var a = hr.pos("footL"); var b = hr.pos("footR"); var hl = hr.pos("handL"); var hrr = hr.pos("handR")
	hr.o = H; hr.move(Vector3(sin(bt * PI) * 0.08 * k * (0.0 if jm else 1.0), j - 0.06 * (1 - up) * k, 0)); var s1 = maxf(0, sin(bt * PI)) * 0.10 * k * (0.0 if jm else 1.0); var s2 = maxf(0, -sin(bt * PI)) * 0.10 * k * (0.0 if jm else 1.0); hr.leg("L", a + Vector3(0.05 * k, j * 0.92 + s1, 0)); hr.leg("R", b + Vector3(-0.05 * k, j * 0.92 + s2, 0)); hr.bend("chest", Vector3.UP, sin(bt * PI) * 0.18 * k)
	var LT; var RT
	if jm: LT = Vector3(0.30, 1.98 + 0.06 * up, 0.16); RT = Vector3(-0.30, 2.02 + 0.06 * up, 0.16)
	else:
		match dm:
			1: LT = Vector3(0.34, 1.12 + 0.22 * up, 0.34); RT = Vector3(-0.34, 1.34 - 0.22 * up, 0.34)
			2: var cl = 0.04 + 0.20 * (1.0 - absf(sin(bt * PI))); LT = Vector3(cl, 1.75, 0.30); RT = Vector3(-cl, 1.75, 0.30)
			_: LT = Vector3(0.30 + 0.16 * sin(bt * PI), 1.98, 0.12); RT = Vector3(-0.30 + 0.16 * sin(bt * PI), 1.98, 0.12)
	hr.arm("L", hl.lerp(LT + Vector3(0, j, 0), k)); hr.arm("R", hrr.lerp(RT + Vector3(0, j, 0), k))
func step(dt):
	var p = g.cam.global_position; visible = p.z > 900 and p.x < 500 and Vector2(p.x - C.x, p.z - C.z).length() < 1500
	if not on: return
	if g.focus().distance_to(C) > 900: stop(); return
	visible = true
	T += dt
	if cnt > 0:
		var o = int(ceil(cnt)); cnt -= dt
		if int(ceil(cnt)) != o: g.play("ui", -4, 0.8)
		if cnt <= 0: play_(0); act_salut(); conf.restart(); conf.emitting = true
	g.std_dark(1.0); hear(dt); bt += dt * bpm if mus.playing else dt * 0.6; hue = fposmod(hue + dt * 0.035 + (0.09 if bass == 1.0 else 0.0), 1.0)
	var pl = mus.playing; var fc = g.focus(); var ds = Vector2(fc.x - C.x, fc.z - C.z); var A = ring(ds.x, ds.y); var out = clampf((A - 60) / 60.0, 0, 1); mus.volume_db = linear_to_db(maxf(0.0001, lerpf(0.95, 0.10, out) * clampf(1.2 - ds.length() / 700.0, 0, 1))) + mxv; AudioServer.get_bus_effect(AudioServer.get_bus_index("Live"), 3).cutoff_hz = minf(cut, lerpf(20000, 500, sqrt(out)))
	var pw = (0.35 + 0.65 * bass) * (1.0 if pl else 0.25)
	moves(dt, pl)
	for k in 3:
		real[k].look_at(C + Vector3(SX - 26 + sin(T * 0.7 + k) * 14, 0, (k - 1) * 13 + sin(T * 0.9 + k * 2) * 9)); real[k].light_color = Color.from_hsv(fposmod(hue + k * 0.17, 1), 0.7, 1); real[k].light_energy = [16.0, 3.0, 70.0][ph_] * pw
	real[3].look_at(C + pf.p + Vector3(0, 1.1, 0)); real[3].spot_attenuation = 0.5; real[3].light_energy = 24.0 if pl or cnt < 0 else 0.0; real[4].light_color = Color.from_hsv(hue, 0.75, 1); real[4].light_energy = [9.0, 2.5, 15.0][ph_] * pw
	crm.set_shader_parameter("t", bt * 0.5 * 2.0); crm.set_shader_parameter("e", clampf(lv * 1.4, 0.1, 1.0) if pl else 0.05); crm.set_shader_parameter("led", [0.35, 0.15, 1.6][ph_] * pw); var lc = Color.from_hsv(hue, 0.55, 1); crm.set_shader_parameter("lc", Vector3(lc.r, lc.g, lc.b))
	if ribm: ribm.set_shader_parameter("a", Color.from_hsv(hue, 0.7, 1)); ribm.set_shader_parameter("sp", 0.25); ribm.set_shader_parameter("pw", [0.12, 0.03, 0.4 + 1.2 * bass][ph_])
	real[7].light_color = Color.from_hsv(fposmod(hue + 0.55, 1), 0.45, 1); real[7].light_energy = [0.35, 0.12, 1.0 + 1.6 * bass][ph_]
	sing(dt)
	if Engine.get_process_frames() % 2 == 0: ledp.queue_redraw(); led.render_target_update_mode = SubViewport.UPDATE_ONCE
	else: cv.render_target_update_mode = SubViewport.UPDATE_ONCE
	fw.step(dt); fwt -= dt
	if fwt < 0 and pl:
		fwt = randf_range(0.8, 1.7) if ph_ == 2 else 99.0 if ph_ == 1 else randf_range(5, 10)
		for k in (2 if ph_ == 2 else 1) + randi() % 2: shoot(k * 0.3)
	var sp_ = pl and ph_ == 2 and (pt_ < 3.0 or fposmod(pt_, 6.0) < 1.8)
	for e in sparks:
		if e.emitting != sp_: e.emitting = sp_
func late(dt): if on: me_(dt)
func acts() -> Array:
	var a := []; var h = g.hero.position
	if g.w.room != null or not near(h) and not on: return a
	var x = h.x - C.x; var z = h.z - C.z
	if not on:
		if g.mode == "foot" and ring(x, z) < 100: a.append(["Концерт: билеты в «Донате»", func(): g.menu.open("donate") if g.menu.has_method("open") else g.hint("Открой телефон, раздел «Донат»"), 0])
		return a
	if cnt > 0: return a
	if g.mode == "foot":
		a.append(["Хватит прыгать" if jm else "Прыгать под музыку", func(): jm = not jm; dm = 0, 1])
		a.append([["Танцевать", "Хлопать", "Руки вверх", "Стоять"][dm], func(): dm = (dm + 1) % 4; jm = false, 0])
		if h.y - C.y < 1.0: a.append(["На сцену", func(): g.fade(func(): g.hero.position = Vector3(C.x + SX - 1, C.y + DK, C.z - 5); g.hero.rotation.y = -PI / 2; g.yaw = PI / 2; g.first = true), 0])
		else: a.append(["Спрыгнуть в толпу", func(): g.fade(func(): g.hero.position = Vector3(C.x + 6, C.y + 0.18, C.z + 1); g.hero.rotation.y = PI / 2; g.yaw = -PI / 2; g.first = true), 0])
	a.append(["Салют!", act_salut, 0]); a.append(["Следующая песня", play_.bind(1), 0]); a.append(["Закончить концерт", stop, 0]); return a
