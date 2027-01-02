extends Node3D
# весь звук: моторы по типам машин, шины, ветер, места со своими звуками, шаги
const O := Vector3(2742, 0, 39.5); const TOP := [0.0, 13.0, 23.0, 34.0, 46.0, 59.0, 80.0]; const VO := ["e_r4", "e_v8", "e_d6", "e_r6", "e_v8", "e_v8", "e_v8", "e_r6", "e_d6"]; const TN := [1.0, 1.02, 0.86, 1.04, 0.98, 0.92, 0.86, 1.22, 1.05]; const RED := [6400.0, 7100.0, 4600.0, 6800.0, 6900.0, 7000.0, 6600.0, 9000.0, 2500.0]; const IDL := [820.0, 850.0, 680.0, 800.0, 820.0, 760.0, 700.0, 900.0, 620.0]; const TOPB := [0.0, 4.0, 7.5, 12.0, 17.0, 23.0, 34.0]
var g; var pool := []; var pi := 0; var st := {}; var L := {}; var E := []; var fx := {}; var rpm := 800.0; var gear := 1; var sh := 0.0; var cur := -1; var t0 := 0.0; var was := false; var n := 0; var near := []
func bus(nm, to := "Master", ef := []):
	var i = AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, nm); AudioServer.set_bus_send(i, to)
	for e in ef: AudioServer.add_bus_effect(i, e)
	return ef
func stream(k, lp := false) -> AudioStream:
	var id = k + ("~" if lp else "")
	if st.has(id):
		return st[id]
	var p = "res://snd/%s.wav" % k; var s = load(p) if ResourceLoader.exists(p) else load("res://snd/%s.mp3" % k)
	if lp and s != null:
		s = s.duplicate()
		if s is AudioStreamWAV: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate)
		else: s.loop = true
	st[id] = s; return s
func setup(m):
	while AudioServer.bus_count > 1: AudioServer.remove_bus(1)
	while AudioServer.get_bus_effect_count(0): AudioServer.remove_bus_effect(0, 0)
	g = m; var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -0.6; lim.pre_gain_db = 5.0; AudioServer.add_bus_effect(0, lim)
	for q in ["cab", "lo", "sn", "wi", "amb"]: var f := AudioEffectLowPassFilter.new(); f.cutoff_hz = 16000; fx[q] = f
	for q in ["hi", "as", "sk"]: var f := AudioEffectBandPassFilter.new(); f.cutoff_hz = 1500; f.resonance = 0.4; fx[q] = f
	var ds := AudioEffectDistortion.new(); ds.mode = AudioEffectDistortion.MODE_ATAN; ds.drive = 0.35; ds.post_gain = -2
	bus("Car", "Master", [fx.cab]); bus("Lo", "Car", [ds, fx.lo]); bus("Hi", "Car", [fx.hi]); bus("Snow", "Car", [fx.sn]); bus("Asph", "Car", [fx.as]); bus("Skid", "Car", [fx.sk]); bus("Air", "Car", [fx.wi]); bus("Amb", "Master", [fx.amb]); bus("Mus"); bus("Fx"); AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Amb"), 4.5); AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Mus"), 3.0); AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Fx"), 2.0)
	for i in 14: var p := AudioStreamPlayer.new(); p.bus = "Fx"; add_child(p); pool.append(p)
	for q in [["r1", "e_r6", "Lo"], ["r2", "e_r6", "Hi"], ["id", "l_eng", "Car"], ["sn", "t_snow", "Snow"], ["as", "t_asph", "Asph"], ["sk", "t_asph", "Skid"], ["wi", "l_wind", "Air"], ["hum", "l_hum", "Amb"], ["wind", "l_wind", "Amb"], ["gust", "l_gust", "Amb"], ["howl", "l_howl", "Amb"], ["ski", "t_snow", "Fx"]]:
		var p := AudioStreamPlayer.new(); p.stream = stream(q[1], true); p.bus = q[2]; p.volume_db = -80; add_child(p); L[q[0]] = {"p": p, "v": 0.0}
	for x in [[79, 735], [180, 735], [262, 760], [-215, 712], [-40, 735], [-987, 1115], [-1030, 1114], [-500, 1470], [-1320, 1170], [-1060, 1780], [-1240, 1765], [-640, 1735]]: loop3("l_wave" if x[0] % 2 else "l_wave2", x[0], x[1], 95, 0.42)
	var bl = g.w.mv(-15.5, 417); seq(["cbell"], bl.x, bl.y, 330, 0.62, 130, 220, 5, 2.1)
	for x in [[-360, 300], [-300, 620], [-400, 70], [170, 285], [-150, 130]]: seq(["dog0", "dog1"], g.w.mv(x[0], x[1]).x, g.w.mv(x[0], x[1]).y, 140, 0.34, 24, 70)
	for x in [[-3, 380], [-375, -19], [0, 205], [180, 690]]: seq(["crow0", "crow1"], g.w.mv(x[0], x[1]).x, g.w.mv(x[0], x[1]).y, 120, 0.22, 20, 60)
	for x in [[0, 250], [0, 480], [-375, -10], [-408, 500], [60, 120], [-20, 60]]: seq(["bird0", "bird1", "bird2"], g.w.mv(x[0], x[1]).x, g.w.mv(x[0], x[1]).y, 80, 0.20, 7, 22)
	seq(["ship"], -215, 690, 460, 0.36, 95, 240); seq(["ship"], 262, 752, 380, 0.30, 120, 260); seq(["sheep0", "sheep1"], O.x + 171, O.z + 419, 70, 0.30, 12, 34)
	for x in [[-120, 140], [-60, 270], [-200, 360]]: seq(["dog0", "dog1"], O.x + x[0], O.z + x[1], 130, 0.26, 35, 90)
	for x in [[-90, -140], [120, -200], [20, -420], [-160, 300], [200, 260]]: seq(["bird1", "bird2", "crow0"], O.x + x[0], O.z + x[1], 110, 0.16, 16, 45)
	loop3("l_fire", O.x - 23, O.z + 45, 30, 0.55); loop3("m_katok", O.x + 4, O.z + 62, 92, 0.34, "Mus"); loop3("l_fire", O.x + 190, O.z + 429, 30, 0.55); loop3("l_tub", O.x + 210, O.z + 433, 20, 0.34); loop3("m_sop", O.x + 172, O.z + 434, 60, 0.24, "Mus"); loop3("l_hum", 262, 756, 45, 0.5)
	for q in g.w.B.data.lifts: loop3("l_lift", O.x + q[0], O.z + q[1], 46, 0.40); loop3("l_lift", O.x + q[2], O.z + q[3], 46, 0.40)
	for i in 3: var a := AudioStreamPlayer3D.new(); a.stream = stream("l_fan", true); a.bus = "Amb"; a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED; a.volume_db = -80; add_child(a); near.append(a)
func p3(k, x, z, b) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	p.panning_strength = 0.8
	p.bus = b
	p.volume_db = -80
	add_child(p)
	p.position = Vector3(x, g.w.floor_at(x, z) + 1.5, z)
	if k != "":
		p.stream = stream(k, true)
	return p
func loop3(k, x, z, r, v, b := "Amb"): E.append({"p": p3(k, x, z, b), "x": Vector2(x, z), "r": float(r), "v": v, "l": true})
func seq(ks, x, z, r, v, a, b, rep := 1, gap := 1.0): E.append({"p": p3("", x, z, "Amb"), "x": Vector2(x, z), "r": float(r), "v": v, "l": false, "k": ks, "a": a, "b": b, "nx": randf_range(1, a), "rep": rep, "gap": gap, "left": 0})
func db(v) -> float: return linear_to_db(maxf(v, 0.0001))
func play(k, d := 0.0, p := 1.0):
	if pool.is_empty(): return
	var s = stream(k)
	if s == null:
		return
	var q = pool[pi]; pi = (pi + 1) % pool.size(); q.stream = s; q.volume_db = d + 6.0; q.pitch_scale = p; q.play()
func lv(k, v, dt, r := 12.0, pit := 0.0):
	var q = L[k]; q.v += (v - q.v) * (1 - exp(-dt * r)); var on = q.v > 0.003 or v > 0.003
	if on and not q.p.playing: q.p.play(randf() * 0.8)
	elif not on and q.p.playing: q.p.stop()
	q.p.volume_db = db(q.v)
	if pit > 0:
		q.p.pitch_scale = clampf(pit, 0.05, 6.0)
func car(dt):
	var sled = g.mode == "sled"; var on = g.mode == "drive" or g.mode == "seq" and cur >= 0 and g.seq != null and g.seq.s == "out0" or sled; T += dt
	if not on:
		cur = -1
		for k in ["r1", "r2", "id", "sn", "as", "sk", "wi"]: lv(k, 0, dt, 7)
		fx.cab.cutoff_hz = 16000; return
	var i = 3 if sled else g.ci; var c = g.cars[g.ci]; var vf = g.buk.SL.v if sled else c.vf; var v = absf(vf); var gas = g.gas
	if cur != i:
		cur = i; rpm = 700; t0 = T
		for k in ["r1", "r2"]: L[k].p.stream = stream("e_r4" if sled else VO[i], true)
	var TP = TOPB if i == 8 else TOP
	if g.gbx.manual() and not sled:
		if gear != g.gbx.mg: sh = 0.12
		gear = g.gbx.mg
	elif vf < -0.2 or v < 0.5: gear = 1
	else:
		var r = v / TP[gear]
		if r > (0.93 if gas > 0 else 0.72) and gear < 6:
			gear += 1
			sh = 0.16
			if gas > 0 and i in [1, 5] and rpm > 5200:
				play("bang", -20, randf_range(1.8, 2.4))
		elif gear > 1 and v < TP[gear - 1] * (0.62 if gas > 0 else 0.42): gear -= 1; sh = 0.08
	sh = maxf(0, sh - dt)
	var st_ = 0 if sled else g.fix.stg(c)
	if st_ > 1 and lg_ > 0.5 and gas < 0.2 and v > 9 and T - lb_ > 0.9: lb_ = T; for q in st_: g.get_tree().create_timer(q * randf_range(0.07, 0.13)).timeout.connect(play.bind("bang", -17 + st_ * 2, randf_range(1.6, 2.4)))
	lg_ = gas
	var red = RED[i]
	var idle = IDL[i]
	var t = idle + (red - idle) * clampf(v / TP[gear], 0, 1)
	if gas > 0 and v < 5:
		t = maxf(t, idle + (red - idle) * 0.38)
	if T - t0 < 0.7: t = idle * (1 + 1.1 * sin((T - t0) / 0.7 * PI))
	rpm += (t - rpm) * (1 - exp(-dt * (22.0 if sh > 0 else 9.0))); var k = rpm / red; var rt = rpm / 3000 * TN[i]; var ld = 0.25 if sh > 0 else gas; var inn = g.view == 1 and not sled; fx.cab.cutoff_hz = lerpf(fx.cab.cutoff_hz, 1900.0 if inn else 16000.0, 1 - exp(-dt * 10))
	lv("r1", (0.16 + 0.30 * ld + 0.20 * k) * (0.72 if inn else 0.85), dt, 16, rt); fx.lo.cutoff_hz = 260 + k * 1700 + ld * 1000; lv("r2", (0.03 + 0.16 * ld * k + 0.06 * k) * (0.6 if inn else 1.0), dt, 16, rt); fx.hi.cutoff_hz = 900 + k * 2300
	lv("id", (0.12 + 0.42 * clampf(1 - (rpm - 900) / 2600, 0, 1)) * (0.65 if inn else 0.9), dt, 10, 0.8 + rpm / 1500 * 0.42)
	var p = g.focus(); var road = 1.0 if g.w.road(p.x, p.z) and not sled else 0.0; var snow = (road < 0.5 or p.x > 1600) and not (p.z > 900 and p.x < 440) and not g.w.nz(p.x, p.z); var w = clampf(v / 22, 0, 1); lv("sn", (0.10 + 0.42 * pow(w, 0.7)) * (1.1 if road < 0.5 else 0.6) if snow and v > 0.25 else 0.0, dt, 10, 0.55 + w * 0.75); fx.sn.cutoff_hz = 600 + v * 95
	lv("as", 0.40 * w * w + 0.07 * w if road > 0.5 else 0.03 * w, dt, 10, 0.8 + w * 0.5); fx.as.cutoff_hz = 420 + v * 32; lv("wi", pow(clampf((v - 7) / 38, 0, 1), 1.6) * 0.6, dt, 8); fx.wi.cutoff_hz = 320 + v * 26; lv("sk", clampf((absf(c.vl) - 1.1) / 5, 0, 0.36) * (1.0 if not snow else 0.45) if not sled else 0.0, dt, 14, 1.3); fx.sk.cutoff_hz = 800 + v * 9 if not snow else 400
var T := 0.0; var lg_ := 0.0; var lb_ := 0.0
func ss(a, b, x) -> float: return smoothstep(a, b, x)
func step(dt):
	car(dt); n += 1; var sk = 0.0
	if g.mode in ["ski", "tube"] and not g.buk.air: sk = clampf(Vector2(g.buk.vel.x, g.buk.vel.z).length() / 16, 0, 1) * 0.55
	if g.fun.skt: sk = clampf(g.fun.sl.length() / 9, 0, 1) * 0.22
	lv("ski", sk, dt, 8, 0.7 + sk * 0.9)
	if n % 5: return
	var d5 = dt * 5; var cp = g.cam.global_position; var p = Vector2(cp.x, cp.z); var inn = g.w.room != null or g.ext.V["in"]; var cab = g.mode == "drive" and g.view == 1; fx.amb.cutoff_hz = lerpf(fx.amb.cutoff_hz, 500.0 if inn else 1500.0 if cab else 18000.0, 0.3); var k0 = 0.35 if inn else 0.55 if cab else 1.0; var sm = g.sm; var city = 1 - ss(330, 470, cp.x); var nt = g.night
	lv("hum", city * lerpf(0.24, 0.14, nt) * k0, d5, 3); lv("wind", (0.10 + 0.14 * (1 - city) + 0.12 * clampf(cp.y / 220, 0, 1) + sm * 0.22) * k0, d5, 3); lv("gust", sm * 0.46 * k0, d5, 3); lv("howl", maxf(0, sm - 0.35) * 0.18 * k0, d5, 3)
	for q in E:
		var d = q.x.distance_to(p); var k = pow(1 - d / q.r, 2) if d < q.r else 0.0
		if q.l:
			var v = k * q.v * k0
			if v > 0.002 and not q.p.playing:
				q.p.play(randf() * 3)
			elif v <= 0.002 and q.p.playing: q.p.stop()
			q.p.volume_db = db(v); continue
		q.nx -= d5
		if q.nx > 0:
			continue
		if q.left == 0: q.left = q.rep
		q.left -= 1; q.nx = q.gap if q.left > 0 else randf_range(q.a, q.b)
		if k <= 0 or nt > 0.5 and not String(q.k[0]).begins_with("dog") and not String(q.k[0]).begins_with("ship"): continue
		q.p.stream = stream(q.k[randi() % q.k.size()]); q.p.volume_db = db(q.v * sqrt(k) * k0 * 1.3); q.p.pitch_scale = 1.0 if q.rep > 1 else randf_range(0.94, 1.06); q.p.play()
	var N = g.life.npc.filter(func(t): return t.o.visible and t.p.distance_to(p) < 62); N.sort_custom(func(a, b): return a.p.distance_squared_to(p) < b.p.distance_squared_to(p)) # проезжающие машины
	for i in 3:
		var a = near[i]
		if i >= N.size() or inn: a.stop(); continue
		var t = N[i]
		var d = t.p.distance_to(p)
		a.position = t.o.position
		a.volume_db = db(pow(1 - d / 62, 2) * 0.42 * clampf(t.v / 12, 0.12, 1.2) * k0)
		a.pitch_scale = 0.55 + clampf(t.v * 0.012, 0, 0.3)
		if not a.playing:
			a.play(randf() * 2)
