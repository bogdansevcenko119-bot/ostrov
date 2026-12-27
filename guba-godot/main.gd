extends Node3D
const SEAT := Vector2(0.38, -0.20)
const IN := Vector2(1.22, -0.06)
const PAINT := {1: Color("#0f1113")}
var w; var hero; var cars := []; var ci := 5; var cam: Camera3D; var sun: DirectionalLight3D; var env: Environment; var spots := []; var ui
var mode := "foot"; var sp := 0.0; var vy := 0.0; var air := false; var leap := false; var jq := 0.0; var turn := 0.0; var run := false
var yaw := 0.35; var pit := 0.13; var drag := 0.0; var dist := 4.4; var cd := 7.0; var view := 0; var first := true; var shake := 0.0; var look := Vector3.ZERO; var lp = null; var L := Vector3.ZERO
var inp := Vector2.ZERO; var gas := 0.0; var brake := 0.0; var hb := false; var seq = null; var night := 0.0; var nt := 0.0; var T := 0.0; var lt := 0.0; var beam: SpotLight3D
var snd := {}; var eng: AudioStreamPlayer; var wind: AudioStreamPlayer; var flakes: GPUParticles3D
func _ready():
	w = load("res://world.gd").new(); add_child(load("res://scn/city.scn").instantiate()); add_child(load("res://scn/nature.scn").instantiate())
	for i in w.C.cars.size():
		var K = w.C.cars[i]; var c = {"K": K, "o": load("res://scn/car%d.scn" % i).instantiate(), "vf": 0.0, "vl": 0.0, "wheel": 0.0, "spin": 0.0, "roll": 0.0, "pitch": 0.0, "yaw": 0.0, "gy": 0.0, "gp": 0.0, "gr": 0.0, "op": {}, "N": {}}
		add_child(c.o); c.o.position = Vector3(K.x, 0, K.z); c.o.rotation.y = K.h
		for n in ["Root", "cab", "DoorFL", "DoorFR", "SteeringWheel", "WheelFL", "WheelFR", "WheelRL", "WheelRR", "CalFL", "CalFR", "CalRL", "CalRR", "Far", "Shade"]: c.N[n] = c.o.find_child(n, true, false)
		c.N.Far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.sw = c.N.SteeringWheel.transform.basis if c.N.SteeringWheel else Basis(); c.op.DoorFL = Vector2.ZERO; cars.append(c); gy(c, -1.0)
	hero = load("res://hero.gd").new(); add_child(hero); hero.setup(); hero.position = Vector3(-10, 0, 33.6); hero.rotation.y = 2.9; hero.position.y = w.floor_at(-10, 33.6)
	light(); sounds(); cam = Camera3D.new(); cam.near = 0.1; cam.far = 1500; cam.keep_aspect = Camera3D.KEEP_HEIGHT; add_child(cam); cam.make_current()
	ui = load("res://ui.gd").new(); ui.g = self; add_child(ui); mood(0.0)
func light():
	sun = DirectionalLight3D.new(); add_child(sun); sun.look_at_from_position(Vector3(-0.55, 0.50, 0.72) * 10, Vector3.ZERO); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 95.0; sun.directional_shadow_split_1 = 0.22; sun.directional_shadow_blend_splits = false; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.2; sun.directional_shadow_fade_start = 0.85; sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	env = Environment.new(); var s := Sky.new(); var m := ShaderMaterial.new(); m.shader = load("res://shd/sky.gdshader"); m.set_shader_parameter("s_day", load("res://tex/sky.png")); m.set_shader_parameter("s_night", load("res://tex/skyn.png")); m.set_shader_parameter("s_env", load("res://tex/env.png")); s.sky_material = m; s.radiance_size = Sky.RADIANCE_SIZE_128; s.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY; env.sky = s; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 6.0
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_sky_affect = 0.0; env.fog_depth_curve = 1.0; env.fog_density = 1.0; env.fog_light_energy = 1.0; env.fog_sun_scatter = 0.0
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	for i in 4:
		var l := OmniLight3D.new(); l.omni_range = 19.0; l.light_color = Color("#ffe3b8"); l.light_energy = 0.0; l.omni_attenuation = 1.1; l.shadow_enabled = false; add_child(l); spots.append(l)
	beam = SpotLight3D.new(); beam.spot_range = 42.0; beam.spot_angle = 32.0; beam.spot_attenuation = 0.8; beam.light_color = Color("#eaf2ff"); beam.visible = false; add_child(beam)
	flakes = GPUParticles3D.new(); flakes.amount = 700; flakes.lifetime = 7.0; flakes.preprocess = 7.0; flakes.visibility_aabb = AABB(Vector3(-20, -12, -20), Vector3(40, 24, 40)); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(14, 6, 14); pm.direction = Vector3(0.3, -1, 0.1); pm.spread = 20.0; pm.initial_velocity_min = 0.6; pm.initial_velocity_max = 1.2; pm.gravity = Vector3.ZERO; pm.turbulence_enabled = false; flakes.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.03, 0.03); var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; fm.albedo_color = Color(1, 1, 1, 0.85); fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1, 0.5); var gr := Gradient.new(); gr.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)]); gt.gradient = gr; gt.width = 32; gt.height = 32; fm.albedo_texture = gt; q.material = fm; flakes.draw_pass_1 = q; add_child(flakes)
func mood(k):
	night = k; RenderingServer.global_shader_parameter_set("night", k); sun.light_energy = lerpf(1.25, 0.16, k); sun.light_color = Color("#ffe6c4").lerp(Color("#9db4e8"), k); env.tonemap_exposure = lerpf(0.86, 1.5, k)
	var c = Color("#c9d7e6").lerp(Color("#262c40"), k); env.fog_light_color = c; env.fog_light_energy = lerpf(1.35, 0.30, k); env.fog_depth_begin = lerpf(110, 55, k); env.fog_depth_end = lerpf(360, 230, k)
func sounds():
	for f in ["horn", "latch", "softh0", "softh1", "meth0", "ui", "crow0", "dog0", "bird0", "bird1"]: snd[f] = load("res://snd/%s.mp3" % f)
	for i in 5: snd["st_snow%d" % i] = load("res://snd/st_snow%d.mp3" % i); snd["st_conc%d" % i] = load("res://snd/st_conc%d.mp3" % i)
	eng = AudioStreamPlayer.new(); var e = load("res://snd/l_eng.mp3"); e.loop = true; eng.stream = e; add_child(eng)
	wind = AudioStreamPlayer.new(); var b = load("res://snd/l_wind.mp3"); b.loop = true; wind.stream = b; wind.volume_db = -26; add_child(wind); wind.play()
func play(n, db := 0.0, p := 1.0):
	var a := AudioStreamPlayer.new(); a.stream = snd[n]; a.volume_db = db; a.pitch_scale = p; add_child(a); a.finished.connect(a.queue_free); a.play()
static func ease_(k): k = clampf(k, 0, 1); return k * k * (3 - 2 * k)
func face(a, dt, k): var d = wrapf(a - hero.rotation.y, -PI, PI); var m = d * (1 - exp(-dt * k)); hero.rotation.y += m; turn += (m / maxf(dt, 1e-4) - turn) * (1 - exp(-dt * 8))
func key(a, b): return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)
func axis():
	var x = inp.x + (1.0 if key(KEY_D, KEY_RIGHT) else 0.0) - (1.0 if key(KEY_A, KEY_LEFT) else 0.0); var y = inp.y + (1.0 if key(KEY_S, KEY_DOWN) else 0.0) - (1.0 if key(KEY_W, KEY_UP) else 0.0); return Vector2(x, y)
func near() -> int:
	var b := -1; var bd := 4.2
	for i in cars.size():
		var d = Vector2(cars[i].o.position.x - hero.position.x, cars[i].o.position.z - hero.position.z).length()
		if d < bd: bd = d; b = i
	return b
func jump():
	if mode != "foot": return
	if air: jq = 0.16; return
	if w.low(Vector2(hero.position.x, hero.position.z), hero.rotation.y): sp = maxf(sp, 4.8)
	jq = 0; hero.one = null; air = true; hero.at = 0.0; leap = sp > 2.3; vy = 6.1 if leap else 5.7
	if leap: sp = minf(sp + 0.5, 7.0)
func car_pt(c, x, z): return c.o.position + Vector3(x, 0, z).rotated(Vector3.UP, c.o.rotation.y)
func enter():
	if mode != "foot" or air: return
	var i = near(); if i < 0: return
	ci = i; mode = "seq"; var c = cars[i]; var l = (hero.position - c.o.position).rotated(Vector3.UP, -c.o.rotation.y); var W := []
	if l.x < 0.4: W.append(Vector2(-1.9 if l.x < 0 else 1.7, 3.3 if l.z > -0.5 else -3.3)); W.append(Vector2(1.9, 3.3 if l.z > -0.5 else -3.3))
	W.append(Vector2(1.55, -0.1)); seq = {"s": "go", "t": 0.0, "w": W, "a": 0, "b": 0}
func leave():
	if mode != "drive" or absf(cars[ci].vf) > 2.5: return
	mode = "seq"; cars[ci].op.DoorFL.y = 1.0; play("latch", -8); seq = {"s": "out0", "t": 0.0}; gas = 0; brake = 0; hb = false; view = 0
func reparent_(n, p): var g = n.global_transform; n.get_parent().remove_child(n); p.add_child(n); n.global_transform = g
func sequence(dt):
	var q = seq; q.t += dt; var c = cars[ci]; var K = c.K; var sy = K.sy; var sz = K.sz
	match q.s:
		"go":
			var p = car_pt(c, q.w[0].x, q.w[0].y); var d := Vector2(p.x - hero.position.x, p.z - hero.position.z); var l = d.length()
			if l < 0.12 or q.t > 9:
				q.w.pop_front()
				if q.w.is_empty(): hero.position.x = p.x; hero.position.z = p.z; q.s = "door"; q.t = 0.0; sp = 0
				return
			var v = minf(2.3 if q.w.size() > 1 or l > 1.4 else 1.32, l * 4 + 0.3); sp += (v - sp) * (1 - exp(-dt * 7)); face(atan2(d.x, d.y), dt, 9); d = d / l * minf(l, sp * dt); hero.position.x += d.x; hero.position.z += d.y; hero.position.y = w.floor_at(hero.position.x, hero.position.z)
		"door":
			sp = 0; face(c.o.rotation.y - PI / 2, dt, 12)
			if not q.a and q.t > 0.12: q.a = 1; hero.shot("Reach")
			if not q.b and q.t > 0.42: q.b = 1; c.op.DoorFL.y = 1.0; play("latch", -8)
			if q.t > 1.0: reparent_(hero, c.N.cab); q.p = hero.position; q.r = wrapf(hero.rotation.y, -PI, PI); hero.one = null; q.s = "step"; q.t = 0.0
		"step":
			var k = ease_(q.t / 0.45); hero.position = Vector3(lerpf(q.p.x, IN.x, k), q.p.y * (1 - k), lerpf(q.p.z, IN.y, k)); hero.rotation = Vector3(0, q.r * (1 - k), 0); sp = 1.1 * (1 - k)
			if q.t >= 0.45: sp = 0; hero.shot("EnterCar", 1.5, false, true); q.s = "sit"; q.t = 0.0
		"sit":
			var k = ease_((q.t - 0.35) / 0.8); hero.position = Vector3(lerpf(IN.x, SEAT.x, k), sy * k, lerpf(IN.y, SEAT.y + sz, k)); hero.rotation = Vector3.ZERO
			if q.t > 1.5: c.op.DoorFL.y = 0.0; q.s = "shut"; q.t = 0.0
		"shut":
			if q.t > 0.55: hero.one = null; mode = "drive"; seq = null; play("softh0", -6); eng.play(); yaw = c.o.rotation.y + PI
		"out0":
			if q.t > 0.55: hero.shot("EnterCar", 1.4, true, true); q.s = "out"; q.t = 0.0; eng.stop()
		"out":
			var k = ease_((q.t - 0.35) / 0.8); hero.position = Vector3(lerpf(SEAT.x, 1.5, k), sy * (1 - k), lerpf(SEAT.y + sz, IN.y, k))
			if q.t > 1.4:
				hero.one = null; reparent_(hero, self); hero.rotation = Vector3(0, c.o.rotation.y, 0); hero.scale = Vector3.ONE; solve(); hero.position.y = w.floor_at(hero.position.x, hero.position.z); c.op.DoorFL.y = 0.0; mode = "foot"; seq = null; yaw = c.o.rotation.y + PI; play("softh1", -6)
func solve():
	var p := Vector2(hero.position.x, hero.position.z); p = w.push(p, 0.34, air and hero.position.y > w.floor_at(p.x, p.y) + 0.42)[0]; p = w.shore(p, 0.5)[0]
	for c in cars:
		var l = Vector3(p.x - c.o.position.x, 0, p.y - c.o.position.z).rotated(Vector3.UP, -c.o.rotation.y); var X = 1.36; var Z = 2.8
		if absf(l.x) < X and absf(l.z) < Z:
			if X - absf(l.x) < Z - absf(l.z): l.x = X * (1.0 if l.x >= 0 else -1.0)
			else: l.z = Z * (1.0 if l.z >= 0 else -1.0)
			l = l.rotated(Vector3.UP, c.o.rotation.y) + c.o.position; p = Vector2(l.x, l.z)
	hero.position.x = clampf(p.x, -590, 436); hero.position.z = clampf(p.y, -245, 734.6)
func foot(dt):
	var a = axis(); var l = minf(1.0, a.length()); var p = hero.position; var fast = run or Input.is_physical_key_pressed(KEY_SHIFT)
	var want = 0.0; if l > 0.12: want = 6.6 if fast else 2.5 + 1.5 * l if l > 0.62 else 1.6
	if l > 0.12 and drag < 0: yaw -= a.x * clampf(sp / 4, 0, 1) * dt * 1.15
	sp += clampf(want - sp, -dt * (2.5 if air else 16.0), dt * (2.5 if air else 12.0)); if sp < 0.03: sp = 0
	if l > 0.12: face(atan2(a.x, a.y) + yaw, dt, 3.5 if air else 10.0 if sp > 5 else 14.0)
	if sp > 0:
		hero.position.x += sin(hero.rotation.y) * sp * dt; hero.position.z += cos(hero.rotation.y) * sp * dt; var q = hero.position; solve()
		if Vector2(hero.position.x - q.x, hero.position.z - q.z).length() > sp * dt * 0.8: sp *= 0.85
	p = hero.position; var f = w.floor_at(p.x, p.z)
	if air:
		vy -= 18 * dt; hero.position.y += vy * dt; jq -= dt
		if hero.position.y <= f and vy < 0:
			hero.position.y = f; air = false; hero.ph = 0.0; step_snd(-4)
			if jq > 0: jump()
			elif sp < 1.2: hero.shot("Land", 0.3)
	else: hero.position.y += (f - hero.position.y) * (1 - exp(-dt * 18))
	if hero.one and hero.one.n == "Land" and sp > 1.2: hero.one = null
func step_snd(db): play(("st_conc%d" if w.road(hero.position.x, hero.position.z) else "st_snow%d") % (randi() % 5), db, randf_range(0.94, 1.07))
func gy(c, dt):
	var q = c.o.position; var n = sin(c.o.rotation.y); var k = cos(c.o.rotation.y); var a = w.floor_at(q.x + n * 1.45, q.z + k * 1.45); var b = w.floor_at(q.x - n * 1.45, q.z - k * 1.45); var l = w.floor_at(q.x + k * 0.8, q.z - n * 0.8); var r = w.floor_at(q.x - k * 0.8, q.z + n * 0.8); var e = 1.0 if dt < 0 else 1 - exp(-dt * 13)
	c.gy += ((a + b + l + r) / 4 - c.gy) * e; c.gp += (-clampf((a - b) / 2.9, -0.2, 0.2) - c.gp) * e; c.gr += (clampf((l - r) / 1.6, -0.2, 0.2) - c.gr) * e; c.o.position.y = c.gy; c.N.cab.rotation = Vector3(c.pitch + c.gp, 0, c.roll + c.gr)
func push_car(p: Vector2, R, me):
	var r = w.push(p, R); p = r[0]; var hit = r[1]
	for c in cars:
		if c == me: continue
		for o in [1.55, 0.0, -1.55]:
			var d = p - Vector2(c.o.position.x + sin(c.o.rotation.y) * o, c.o.position.z + cos(c.o.rotation.y) * o); var l = d.length()
			if l < R + 0.93 and l > 1e-4: d /= l; p += d * (R + 0.93 - l); hit = Vector3(d.x, d.y, R + 0.93 - l)
	r = w.shore(p, R + 0.75); p = r[0]; if r[1] != null: hit = r[1]
	var U := Vector2.ZERO; var y = minf(w.floor_at(p.x, p.y), me.gy)
	for i in 8:
		var d := Vector2(cos(i * PI / 4), sin(i * PI / 4))
		if w.floor_at(p.x + d.x * R, p.y + d.y * R) - y > 0.36: U -= d
	if U.length() > 0.01: U = U.normalized(); p += U * 0.12; hit = Vector3(U.x, U.y, 0.12)
	return [p, hit]
func drive(c, dt):
	var on = mode == "drive" and c == cars[ci]; var K = c.K; var g = 0.0; var b = 0.0; var h = false; var x = 0.0
	if on:
		g = maxf(gas, 1.0 if key(KEY_W, KEY_UP) else 0.0); b = maxf(brake, 1.0 if key(KEY_S, KEY_DOWN) else 0.0); h = hb or Input.is_physical_key_pressed(KEY_SPACE); x = clampf(-inp.x + (1.0 if key(KEY_A, KEY_LEFT) else 0.0) - (1.0 if key(KEY_D, KEY_RIGHT) else 0.0), -1, 1)
	elif absf(c.vf) < 0.01 and absf(c.vl) < 0.01: return
	var vf = c.vf; var vl = c.vl; var t = signf(x) * pow(absf(x), 1.35); c.wheel += (t - c.wheel) * (1 - exp(-dt * (8.5 if absf(t) < absf(c.wheel) else 4.6 + 1.4 / (1 + absf(vf) * 0.1)))); var steer = c.wheel * 0.60 / (1 + absf(vf) * 0.062 + vf * vf * 0.0011)
	var a = 0.0
	if g > 0: a += g * (12.0 if vf < -0.2 else K.acc * (1 - clampf(vf / K.top, 0, 1)))
	if b > 0: a -= b * (11.5 if vf > 0.3 else 4.2 * (1 - clampf(-vf / 9, 0, 1)))
	if h: a -= signf(vf) * 3.6
	a -= vf * 0.045 + signf(vf) * (0.1 if g > 0 or b > 0 else 0.55); if not on: a -= vf * 3
	var o = vf; vf += a * dt; if g == 0 and b == 0 and absf(vf) < 0.06: vf = 0.0
	var om = vf * tan(steer) / 2.95; var m = K.grip * (1.6 if h else 1.02) / maxf(absf(vf), 3.0); c.yaw += (clampf(om, -m, m) - c.yaw) * (1 - exp(-dt * (9.0 if h or absf(om) < absf(c.yaw) else 6.5))); if absf(vf) < 0.05: c.yaw = 0.0
	om = c.yaw; vl += (-om * vf * (0.42 if h else 0.13) - vl) * (1 - exp(-dt * (0.75 if h else K.grip))); c.o.rotation.y += om * dt * (1.6 if h else 1.0); var cs = cos(c.o.rotation.y); var n = sin(c.o.rotation.y); c.o.position.x += (n * vf + cs * vl) * dt; c.o.position.z += (cs * vf - n * vl) * dt
	for s in [1.55, 0.0, -1.55]:
		var q := Vector2(c.o.position.x + n * s, c.o.position.z + cs * s); var r = push_car(q, K.r, c)
		if r[1] != null:
			var e = r[0] - q; c.o.position.x += e.x; c.o.position.z += e.y; var Hx = r[1].x; var Hz = r[1].y; var I = (n * vf + cs * vl) * Hx + (cs * vf - n * vl) * Hz
			if I < 0:
				if I < -1.2: play("meth0", linear_to_db(clampf(-I * 0.05, 0.05, 0.6))); shake = clampf(-I * 0.02, 0, 0.25)
				vf -= I * (n * Hx + cs * Hz) * 1.25; vl -= I * (cs * Hx - n * Hz); c.o.rotation.y += clampf(-I * s * 0.012 * (n * Hz - cs * Hx), -0.05, 0.05)
	c.o.position.x = clampf(c.o.position.x, -590, 434); c.o.position.z = clampf(c.o.position.z, -245, 733); var acc = (vf - o) / maxf(dt, 0.001)
	c.roll += (clampf(om * vf * 0.0052, -0.06, 0.06) - c.roll) * (1 - exp(-dt * 6)); c.pitch += (clampf(-acc * 0.0032, -0.035, 0.035) - c.pitch) * (1 - exp(-dt * 7)); gy(c, dt); c.N.cab.position.y = -absf(c.roll) * 0.12; c.spin = fmod(c.spin + vf / K.rad * dt, TAU); c.vf = vf; c.vl = vl
	for k in ["FL", "FR", "RL", "RR"]:
		var f = steer if k[0] == "F" else 0.0; c.N["Wheel" + k].basis = Basis(Vector3.UP, f) * Basis(Vector3.RIGHT, c.spin); if c.N["Cal" + k]: c.N["Cal" + k].rotation = Vector3(0, f, 0)
	if c.N.SteeringWheel: c.N.SteeringWheel.basis = Basis(Vector3(0, sin(0.42), -cos(0.42)), c.wheel * deg_to_rad(62)) * c.sw
	if on: var r = absf(vf) / K.top; eng.pitch_scale = 0.7 + fmod(r * 4.0, 1.0) * 0.55 + r * 0.7 + g * 0.12; eng.volume_db = -17 + g * 5 + r * 4
func step(dt):
	T += dt; turn *= exp(-dt * 4)
	if mode == "foot": foot(dt)
	elif mode == "seq": sequence(dt)
	hero.rotation.z += (clampf(-turn * sp * 0.016, -0.13, 0.13) - hero.rotation.z) * (1 - exp(-dt * 8))
	for c in cars:
		drive(c, dt); var o = c.op.DoorFL
		if o.x != o.y: o.x = move_toward(o.x, o.y, dt * 1.7); c.op.DoorFL = o; c.N.DoorFL.rotation.y = c.K.open.DoorFL * ease_(o.x)
	hero.tick(dt, mode, sp, air, leap, cars[ci].wheel); if hero.stepped and mode != "drive": step_snd(-13)
	shake *= exp(-dt * 7); drag -= dt; camera(dt)
	if nt != night: mood(move_toward(night, nt, dt * 0.8))
	if randf() < dt * 0.05: play(["crow0", "dog0", "bird0", "bird1"][randi() % 4], randf_range(-30, -20))
func camera(dt):
	var dv = mode == "drive" or hero.get_parent() != self; var K = cars[ci]; var c = K.o.position if dv else hero.position; var eye: Vector3; var inside = mode == "drive" and view == 1; var vf = K.vf
	if inside:
		var h = K.o.rotation.y + PI; yaw = h + clampf(wrapf(yaw - h, -PI, PI), -1.45, 1.45)
		if drag < 0: yaw += wrapf(h + K.wheel * 0.20 * clampf(absf(vf) / 6, 0, 1) - yaw, -PI, PI) * (1 - exp(-dt * 5.5)); pit += (0.04 - pit) * (1 - exp(-dt * 4))
		eye = K.N.cab.global_transform * v3(K.K.eye); look = eye + Vector3(-sin(yaw) * cos(pit), -sin(pit) - 0.05, -cos(yaw) * cos(pit)) * 5
	else:
		if mode == "drive" and drag < 0:
			if absf(vf) > 1: yaw += wrapf(K.o.rotation.y + (0.0 if vf < -1.5 else PI) - yaw, -PI, PI) * (1 - exp(-dt * clampf(absf(vf) * 0.35, 0, 3.2)))
			pit += (0.17 - pit) * (1 - exp(-dt * 1.5))
		var far = cd + absf(vf) * 0.03 if dv else dist; var ty = c.y + 1.15 if dv else c.y * 0.6 + 1.45; var X = sin(yaw) * cos(pit); var Z = cos(yaw) * cos(pit); var sh = 0.0 if dv else 0.35; look = Vector3(c.x + cos(yaw) * sh, ty, c.z - sin(yaw) * sh); var d = far; var k = 0.6
		while k <= far:
			if w.solid(look.x + X * k, ty + sin(pit) * k, look.z + Z * k): d = maxf(0.8, k - 0.3); break
			k += 0.2
		eye = Vector3(look.x + X * d, maxf(w.floor_at(c.x, c.z) + 0.3, ty + sin(pit) * d), look.z + Z * d)
	var k = 1.0 if first or inside else 1 - exp(-dt * (7.0 if mode == "drive" else 11.0))
	if lp != null and k < 1 and lp.distance_squared_to(look) < 16: var m = look - lp; m.y = 0; cam.position += m; L += m
	lp = look; first = false; cam.position = cam.position.lerp(eye, k); L = L.lerp(look, k); if shake > 0.002: cam.position.y += (randf() - 0.5) * shake
	var fv = 62.0 if inside else 50.0 + (clampf(absf(vf) * 0.3, 0, 10) if mode == "drive" else clampf((sp - 4) / 2.6, 0, 1) * 8); cam.fov += (fv - cam.fov) * (1.0 if inside else 0.12); cam.near = 0.03 if inside else 0.1
	if cam.position.distance_squared_to(L) > 1e-4: cam.look_at(L)
	flakes.position = cam.position + Vector3(0, 1, 0); flakes.visible = not inside
	for q in cars:
		var d = cam.position.distance_to(q.o.position); var f = d > 24 and q != K
		if q.get("isf") != f:
			q.isf = f; q.N.Root.visible = not f; q.N.Far.visible = f
	lt -= dt
	if night > 0.01 and lt <= 0:
		lt = 0.2
		var A := []
		for q in w.C.lamps:
			var d = absf(q[0] - c.x) + absf(q[1] - c.z); if d < 60: A.append([d, q])
		A.sort_custom(func(a, b): return a[0] < b[0])
		for i in 4: spots[i].visible = i < A.size(); if i < A.size(): spots[i].position = Vector3(A[i][1][0], 6.6, A[i][1][1])
	for s in spots: s.light_energy = 3.2 * night
	beam.visible = mode == "drive" and night > 0.3
	if beam.visible:
		var t = K.N.cab.global_transform; beam.global_position = t * Vector3(0, 0.75, 2.6); beam.look_at(t * Vector3(0, 0.1, 14)); beam.light_energy = 9.0
func v3(a): return Vector3(a[0], a[1], a[2])
func zoom():
	if mode == "drive":
		if view: view = 0; cd = 4.8; first = true; return
		var A = [4.8, 7.0, 12.0]; var i = A.find_custom(func(q): return q > cd + 0.3); if i < 0: view = 1; first = true
		else: cd = A[i]
	else: var A = [2.5, 4.4, 8.0]; var i = A.find_custom(func(q): return q > dist + 0.3); dist = A[maxi(i, 0)]
func _process(dt): step(minf(dt, 0.05))
func _unhandled_key_input(e):
	if not e.pressed or e.echo: return
	match e.physical_keycode:
		KEY_SPACE: jump()
		KEY_E: leave() if mode == "drive" else enter()
		KEY_C: zoom()
		KEY_N: nt = 1.0 - nt
