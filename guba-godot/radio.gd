extends Node3D
# радио: свои mp3 из папки игры в «Файлах», ручка громкости, экран с названием
const PL := [Vector3(-0.07, 0.665, 0.598), Vector3(-0.07, 0.655, 0.598), Vector3(-0.04, 0.893, 0.503), Vector3(-0.07, 0.655, 0.598), Vector3(-0.04, 0.648, 0.497), Vector3(-0.05, 0.797, 0.511), Vector3(-0.05, 1.172, 0.502), Vector3(-0.045, 0.765, 0.335), Vector3(-0.03, 1.56, 2.60)]
const FULL := [0, 1, 3]
class Pad extends Control:
	var fn: Callable
	func _draw(): fn.call(self)
var g; var S; var L := []; var i := 0; var on := false; var vol := 0.6; var p: AudioStreamPlayer; var U := []; var sv: SubViewport; var pd; var open := false; var lp := AudioEffectLowPassFilter.new(); var T := 0.0; var fade := 0.0; var pos := 0.0; var drag := -1; var cur := -1; var f: Font; var bars := []
func setup(m):
	g = m; S = g.S; f = load("res://data/Inter-SemiBold.otf"); var R = S.d.get("rad", {}); vol = float(R.get("v", 0.6)); i = int(R.get("i", 0)); on = bool(R.get("on", false))
	var b = AudioServer.bus_count; AudioServer.add_bus(b); AudioServer.set_bus_name(b, "Radio"); AudioServer.set_bus_send(b, "Master")
	var eq := AudioEffectEQ6.new(); eq.set_band_gain_db(0, 2.0); eq.set_band_gain_db(1, 5.0); eq.set_band_gain_db(2, 1.0); eq.set_band_gain_db(4, -1.5); eq.set_band_gain_db(5, -3.0) # басы динамиков в дверях
	var rv := AudioEffectReverb.new(); rv.room_size = 0.12; rv.damping = 0.8; rv.wet = 0.10; rv.dry = 1.0; rv.predelay_msec = 20.0; lp.cutoff_hz = 15000
	for e in [eq, rv, lp]: AudioServer.add_bus_effect(b, e)
	p = AudioStreamPlayer.new(); p.bus = "Radio"; add_child(p); p.finished.connect(func(): if on: go(1))
	sv = SubViewport.new(); sv.size = Vector2i(384, 104); sv.disable_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_DISABLED; pd = Pad.new(); pd.fn = show_; pd.size = Vector2(384, 104); sv.add_child(pd); add_child(sv)
	for k in g.cars.size(): U.append(unit(k))
	for k in 14: bars.append(0.2)
	scan()
# ---------- блок в машине
func unit(k) -> Dictionary:
	var G = g.gbx; var n := Node3D.new(); g.cars[k].N.cab.add_child(n); n.position = PL[k]; var tilt = {2: 0.80, 4: 0.80, 5: 0.0, 6: -0.36}.get(k, 0.0); n.basis = Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, PI - (0.17 if k == 5 else 0.0)) # лицом к водителю
	var blk = G.mat("#0d0e11", 0.28); var rub = G.mat("#1b1c20", 0.55); var chr = G.mat("#c9ced5", 0.25, 1.0); var fu = k in FULL; var kx = -0.079 if fu else 0.0; var r = 0.0145 if fu else 0.0165
	if fu:
		var o := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = Vector3(0.196, 0.062, 0.022); o.mesh = q; o.material_override = blk; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(o)
		var s := MeshInstance3D.new(); var e := QuadMesh.new(); e.size = Vector2(0.118, 0.032); s.mesh = e; s.position = Vector3(0, 0.009, 0.0116); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_texture = sv.get_texture(); mt.disable_fog = true; s.material_override = mt; n.add_child(s)
		var t = G.turn([[r, 0.0], [r, 0.014], [r - 0.002, 0.016], [0.0, 0.016]], rub, 28); n.add_child(t); t.position = Vector3(0.079, 0, 0.011); t.rotation.x = PI / 2
	else:
		var o := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = Vector3(0.128, 0.040, 0.010); o.mesh = q; o.material_override = blk; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(o)
	var z0 = 0.011 if fu else 0.005; var kn := Node3D.new(); n.add_child(kn); kn.position = Vector3(kx, 0, z0)
	for q in [G.turn([[r + 0.003, 0.0], [r + 0.003, 0.002], [r, 0.003]], chr, 28), G.turn([[r, 0.002], [r, 0.014], [r - 0.002, 0.0165], [0.0, 0.0165]], rub, 28)]: q.rotation.x = PI / 2; kn.add_child(q)
	var d := MeshInstance3D.new(); var w := BoxMesh.new(); w.size = Vector3(0.0016, 0.007, 0.0012); d.mesh = w; d.position = Vector3(0, r - 0.005, 0.0168); var wm = G.mat("#ff9a2e", 0.4); wm.emission_enabled = true; wm.emission = Color("#ff9a2e"); d.material_override = wm; kn.add_child(d); var B := []
	for s in [-1, 1]:
		var o := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = Vector3(0.022, 0.011, 0.004); o.mesh = q; o.material_override = rub; o.position = Vector3(s * (0.024 if fu else 0.043), -0.020 if fu else 0.0, z0 + 0.001); n.add_child(o); var t := Label3D.new(); t.text = "‹‹" if s < 0 else "››"; t.font = f; t.font_size = 48; t.pixel_size = 0.00018; t.position = o.position + Vector3(0, 0.0012, 0.0024); t.modulate = Color("#e8ecf2"); t.outline_size = 0; n.add_child(t); B.append(o)
	return {"n": n, "k": kn, "b": B, "a": 0.0}
func tap(r) -> bool: # палец по ручке или кнопкам в салоне
	var q = U[g.ci]; var best = 0.045; var hit = -1; var P = [q.k, q.b[0], q.b[1]]
	for k in 3:
		var c = P[k].global_position; var d = (c - r[0]).cross(r[1].normalized()).length() * (1.0 if k == 0 else 1.25)
		if d < best and (c - r[0]).dot(r[1]) > 0: best = d; hit = k
	if hit < 0: return false
	[power, next.bind(-1), next.bind(1)][hit].call(); return true
# ---------- песни
func scan():
	var N := []; DirAccess.make_dir_recursive_absolute("user://radio")
	for d in ["user://", "user://radio/"]:
		var A = DirAccess.get_files_at(d); A.sort()
		for q in A: if q.get_extension().to_lower() in ["mp3", "ogg", "wav"]: N.append(meta(d + q))
	if N.is_empty(): N = [{"f": "m_katok", "t": "Каток", "a": "ONYX FM"}, {"f": "m_sop", "t": "Полонина", "a": "ONYX FM"}]
	L = N; i = clampi(i, 0, L.size() - 1)
static func name_(q: String) -> Array: # «Артист - Песня» из имени файла
	var s = q.get_file().get_basename().replace("_", " ").replace(" – ", " - ").replace(" — ", " - ").strip_edges(); var k = s.find(" - ")
	return [s.left(k).strip_edges(), s.substr(k + 3).strip_edges()] if k > 0 else ["", s]
func meta(q) -> Dictionary:
	var n = name_(q); var o = {"f": q, "a": n[0], "t": n[1]}
	if n[0] != "" or q.get_extension().to_lower() != "mp3": return o
	var h = FileAccess.open(q, FileAccess.READ); if h == null: return o
	var b = h.get_buffer(10); if b.size() < 10 or b.slice(0, 3).get_string_from_ascii() != "ID3": return o
	var sz = (b[6] << 21) | (b[7] << 14) | (b[8] << 7) | b[9]; var D = h.get_buffer(mini(sz, 65536)); var x = 0
	while x + 10 < D.size():
		var id = D.slice(x, x + 4).get_string_from_ascii(); var l = (D[x + 4] << 24 | D[x + 5] << 16 | D[x + 6] << 8 | D[x + 7]) if b[3] < 4 else (D[x + 4] << 21 | D[x + 5] << 14 | D[x + 6] << 7 | D[x + 7])
		if id.length() < 4 or l <= 0 or x + 10 + l > D.size(): break
		if id in ["TIT2", "TPE1"]:
			var e = D[x + 10]; var t = D.slice(x + 11, x + 10 + l); var s = t.get_string_from_utf16() if e == 1 else t.get_string_from_utf8() if e == 3 else ""
			if s.strip_edges() != "": o["t" if id == "TIT2" else "a"] = s.strip_edges()
		x += 10 + l
	return o
func load_(q) -> AudioStream:
	if not q.begins_with("user://"): return g.aud.stream(q)
	match q.get_extension().to_lower():
		"mp3": return AudioStreamMP3.load_from_file(q)
		"ogg": return AudioStreamOggVorbis.load_from_file(q)
	return AudioStreamWAV.load_from_file(q)
func start(at := 0.0):
	if L.is_empty(): return
	if cur != i or p.stream == null: p.stream = load_(L[i].f); cur = i
	if p.stream == null: g.hint("Файл не читается: " + L[i].t); on = false; return
	p.play(at)
func title() -> String: return (L[i].a + " — " if L[i].a != "" else "") + L[i].t if L.size() else ""
func do_(f, tw := 0.0): # в салоне нажимает рука, снаружи сразу
	if g.view == 1 and g.mode == "drive": g.gbx.touch_(U[g.ci].k, f, tw)
	else: f.call()
func power(): do_(flip, 0.9)
func flip():
	on = not on
	if on: scan(); cur = -1; pos = 0.0; start(); g.hint("Радио: " + title() if L[0].a != "ONYX FM" else "Свои песни: «Файлы» → «На iPhone» → ONYX RP, положи туда mp3")
	else: p.stop(); g.hint("Радио выключено")
	keep()
func next(d): do_(hop.bind(d))
func hop(d):
	if on: go(d); g.hint(title())
func go(d): i = posmod(i + d, L.size()); pos = 0.0; cur = -1; start(); keep()
func setv(v): vol = clampf(v, 0, 1)
func keep(): S.d.rad = {"v": vol, "i": i, "on": on}; S.save()
func step(dt):
	T += dt; var dr = g.mode == "drive"; var inn = dr and g.view == 1; fade = move_toward(fade, 1.0 if dr and on else 0.0, dt * (2.5 if dr else 1.2))
	if on and dr and not p.playing: start(pos)
	if p.playing:
		pos = p.get_playback_position()
		if fade <= 0.0: p.stop()
	lp.cutoff_hz = lerpf(lp.cutoff_hz, 15000.0 if inn else 620.0, 1 - exp(-dt * 7)) # снаружи слышно глухо, через двери
	p.volume_db = linear_to_db(maxf(0.0001, pow(vol, 1.6) * fade * (0.62 if inn else 0.40)))
	if not dr: open = false; drag = -1; return
	var q = U[g.ci]; q.a = lerpf(q.a, lerpf(2.3, -2.3, vol) if on else 2.6, 1 - exp(-dt * 9)); q.k.rotation.z = q.a
	for k in 14: bars[k] = lerpf(bars[k], (0.25 + 0.75 * absf(sin(T * (3.1 + k * 0.63) + k * 1.9) * sin(T * 1.7 + k))) if on else 0.06, 1 - exp(-dt * 12))
	if inn and g.ci in FULL and Engine.get_process_frames() % 4 == 0: pd.queue_redraw(); sv.render_target_update_mode = SubViewport.UPDATE_ONCE
func fit(s: String, z: int, w: float) -> String:
	if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x <= w: return s
	while s.length() > 2 and f.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w: s = s.left(-1)
	return s + "…"
func show_(c): # экран магнитолы
	c.draw_rect(Rect2(0, 0, 384, 104), Color("#04060a")); var am = Color("#ff9a2e")
	if not on: var d = Time.get_time_dict_from_system(); c.draw_string(f, Vector2(0, 70), "%d:%02d" % [d.hour, d.minute], HORIZONTAL_ALIGNMENT_CENTER, 384, 52, Color(am, 0.75)); return
	c.draw_string(f, Vector2(14, 38), fit(L[i].t, 32, 356), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE); c.draw_string(f, Vector2(14, 66), fit(L[i].a, 22, 230), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, am)
	eq(c, Rect2(262, 46, 108, 40), am); c.draw_rect(Rect2(14, 88, 356, 5), Color(1, 1, 1, 0.16)); c.draw_rect(Rect2(14, 88, 356 * prog(), 5), am)
func prog() -> float: return clampf(pos / maxf(1.0, p.stream.get_length()), 0, 1) if p.stream != null else 0.0
func eq(c, r, col):
	for k in 14: var h = r.size.y * bars[k]; c.draw_rect(Rect2(r.position.x + k * r.size.x / 14, r.end.y - h, r.size.x / 14 - 2, h), col)
func banner(c, r: Rect2, am): # что играет, на большом экране машины
	if not on: return
	c.draw_rect(r, Color(0.03, 0.05, 0.08, 0.90)); c.draw_rect(Rect2(r.position, Vector2(6, r.size.y)), am); var x = r.position.x + 22; var w = r.size.x - 150
	c.draw_string(f, Vector2(x, r.position.y + 34), fit(L[i].t, 27, w), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color.WHITE); c.draw_string(f, Vector2(x, r.position.y + 62), fit(L[i].a, 20, w), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.7)); eq(c, Rect2(r.end.x - 118, r.position.y + 14, 98, r.size.y - 30), am)
	c.draw_rect(Rect2(r.position.x, r.end.y - 5, r.size.x * prog(), 5), am)
# ---------- панель на экране телефона
func rect() -> Rect2: var u = g.ui; var A = u.safe(); return Rect2(minf(A.end.x, u.R.size.x - 16) - 388, 62, 372, 62)
func spots() -> Array: var r = rect(); var y = r.get_center().y; return [Vector2(r.position.x + 30, y), Vector2(r.position.x + 74, y), Vector2(r.position.x + 118, y)]
func bar() -> Rect2: var r = rect(); return Rect2(r.position.x + 148, r.position.y + 42, 206, 6)
func draw(u):
	if not open: return
	var R = u.R; var r = rect(); R.draw_style_box(u.sb.h, r); var P = spots(); var am = u.AM
	for k in 3: R.draw_circle(P[k], 19, (am if on else Color(1, 1, 1, 0.16)) if k == 1 else Color(1, 1, 1, 0.12), true, -1, true)
	var q = P[1]; var ik = u.INK if on else Color.WHITE; R.draw_arc(q, 7.5, -PI / 2 + 0.6, PI * 1.5 - 0.6, 24, ik, 2.2, true); R.draw_line(q + Vector2(0, -10), q + Vector2(0, -2), ik, 2.2, true)
	for s in [-1, 1]:
		var e = P[0] if s < 0 else P[2]
		for d in [-3.5, 3.5]: R.draw_colored_polygon(PackedVector2Array([e + Vector2(d + 3.5 * s, 0), e + Vector2(d - 3.5 * s, -6), e + Vector2(d - 3.5 * s, 6)]), Color.WHITE)
	R.draw_string(f, Vector2(r.position.x + 148, r.position.y + 26), fit(title() if on else "Радио выключено", 14, 212), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE); var b = bar(); R.draw_style_box(u.style(Color(1, 1, 1, 0.22), 3, 0), b); R.draw_style_box(u.style(am, 3, 0), Rect2(b.position, Vector2(maxf(6, b.size.x * vol), 6))); R.draw_circle(b.position + Vector2(b.size.x * vol, 3), 8, Color.WHITE, true, -1, true)
func press(e) -> bool: # касания панели
	if not open: return false
	if e is InputEventScreenDrag and e.index == drag: setv((e.position.x - bar().position.x) / bar().size.x); return true
	if e is InputEventScreenTouch:
		if not e.pressed and e.index == drag: drag = -1; keep(); return true
		if e.pressed and rect().grow(4).has_point(e.position):
			var P = spots()
			for k in 3: if P[k].distance_to(e.position) < 22: g.play("ui", -10); [next.bind(-1), power, next.bind(1)][k].call(); return true
			if e.position.x > bar().position.x - 14: drag = e.index; setv((e.position.x - bar().position.x) / bar().size.x)
			return true
	return false
