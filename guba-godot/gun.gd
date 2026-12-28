extends Node3D
# оружие: стойка, прицел, стрельба, перезарядка, кувырки, тир
const G := {"ak": {"n": "Автомат", "mag": 30, "rt": 0.105, "auto": true, "d": 1.0, "sp": 0.011, "rec": 0.012, "snd": "g_ak", "lh": Vector3(0.012, 0.012, 0.238), "mz": 0.615, "my": 0.05, "but": 0.305, "rl": 2.0, "c": 300},
	"pistol": {"n": "Пистолет", "mag": 15, "rt": 0.20, "auto": false, "d": 1.0, "sp": 0.010, "rec": 0.016, "snd": "g_pi", "lh": Vector3(0.018, -0.022, 0.008), "mz": 0.143, "my": 0.047, "but": 0.0, "rl": 1.4, "c": 120},
	"shot": {"n": "Ружьё", "mag": 7, "rt": 0.85, "auto": false, "d": 3.0, "sp": 0.035, "rec": 0.034, "snd": "g_sh", "lh": Vector3(0.012, 0.004, 0.30), "mz": 0.642, "my": 0.058, "but": 0.345, "rl": 2.4, "c": 220}}
const TR := Vector2(66, 52) # тир
var g; var S; var eq := ""; var N := {}; var cur: Node3D; var aim := false; var k := 0.0; var up := 0.0; var fire := false; var cd := 0.0; var am := {}; var rl := 0.0; var kick := 0.0; var fl: MeshInstance3D; var li: OmniLight3D; var ft := 0.0; var cr := 0.0; var crouch := false; var roll := 0.0; var rd := 0.0; var bul := []; var dec: MultiMesh; var di := 0; var shl := []; var puff: CPUParticles3D; var spark: CPUParticles3D; var tg := []; var pts := 0; var hitm := 0.0; var spread := 0.0; var axs := {}; var bk := {}; var lhp := Vector3.ZERO; var last := false; var T := 0.0; var rw := 0.0
func setup(m):
	g = m
	S = g.S
	if not S.d.has("guns"):
		S.d.guns = {}
		S.d.amo = 120
		S.d.cry = 0
	for n in G:
		var o = load("res://gun/%s.glb" % n).instantiate(); add_child(o); o.visible = false; N[n] = o; am[n] = G[n].mag; var b = load("res://gun/%s.glb" % n).instantiate(); var at := BoneAttachment3D.new(); at.bone_name = "hips" if n == "pistol" else "chest"; g.hero.sk.add_child(at); at.add_child(b); b.transform = worn(n); b.visible = false; bk[n] = b
		for q in o.find_children("*", "MeshInstance3D", true, false) + b.find_children("*", "MeshInstance3D", true, false): q.extra_cull_margin = 0.5
		for q in ["Mag", "Bolt"]: var z = o.find_child(q, true, false); if z != null: z.set_meta("p0", z.position)
	var sk = g.hero.sk
	for s in ["L", "R"]:
		var r = func(b): return sk.get_bone_global_rest(sk.find_bone(b + s)).origin
		axs[s] = [(r.call("f32") - r.call("hand")).normalized(), (r.call("f21") - r.call("f51")).normalized()]
	var qm := QuadMesh.new(); qm.size = Vector2(0.42, 0.42); var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled; uniform float s = 0.0; void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); } void fragment(){ vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) + s; float f = pow(max(0.0, 1.0 - r * (1.15 + 0.9 * abs(sin(a * 2.5)))), 2.0); ALBEDO = mix(vec3(1.0, 0.45, 0.08), vec3(1.0, 0.95, 0.7), f) * f * 5.0; }"
	var fm := ShaderMaterial.new(); fm.shader = sh; qm.material = fm; fl = MeshInstance3D.new(); fl.mesh = qm; fl.visible = false; fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(fl); li = OmniLight3D.new(); li.light_color = Color("#ffb45a"); li.omni_range = 9.0; li.light_energy = 0.0; add_child(li)
	var tm := StandardMaterial3D.new(); tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tm.albedo_color = Color(1.0, 0.85, 0.5, 0.7); tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; tm.disable_fog = true
	for i in 10: var o := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.012, 0.012, 1.0); b.material = tm; o.mesh = b; o.visible = false; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); bul.append({"o": o, "t": 9.0})
	dec = MultiMesh.new(); dec.transform_format = MultiMesh.TRANSFORM_3D; var dq := QuadMesh.new(); dq.size = Vector2(0.055, 0.055); var dm := ShaderMaterial.new(); var ds := Shader.new(); ds.code = "shader_type spatial; render_mode cull_disabled, shadows_disabled, depth_draw_never; void fragment(){ float r = length(UV - 0.5) * 2.0; ALBEDO = mix(vec3(0.008), vec3(0.30, 0.28, 0.26), smoothstep(0.35, 0.6, r)); ALPHA = 1.0 - smoothstep(0.62, 1.0, r); ROUGHNESS = 1.0; }"; dm.shader = ds; dq.material = dm; dec.mesh = dq; dec.instance_count = 80
	for i in 80: dec.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = dec; mi.custom_aabb = AABB(Vector3(-1000, -50, -1200), Vector3(5000, 600, 2500)); add_child(mi)
	var cm := CylinderMesh.new(); cm.top_radius = 0.0045; cm.bottom_radius = 0.0055; cm.height = 0.036; cm.radial_segments = 8; var cs := StandardMaterial3D.new(); cs.albedo_color = Color("#b8862e"); cs.metallic = 1.0; cs.roughness = 0.3; cm.material = cs
	for i in 14: var o := MeshInstance3D.new(); o.mesh = cm; o.visible = false; add_child(o); shl.append({"o": o, "v": Vector3.ZERO, "t": 9.0, "y": 0.0})
	puff = dust(Color(0.75, 0.74, 0.72, 0.55), 0.10, 16, 2.4); spark = dust(Color(1.0, 0.75, 0.3, 1.0), 0.016, 12, 5.0); range_()
	holster(); wear()
func worn(n) -> Transform3D: # автомат плашмя за спиной стволом вверх, пистолет в кобуре стволом вниз
	if n == "pistol": return Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(-0.252, 0.055, 0.045))
	var z = Vector3(sin(0.62), cos(0.62), 0); var x = Vector3(0, 0, -1); return Transform3D(Basis(x, z.cross(x), z), Vector3(0.0, 0.06, -0.212) - z * 0.155)
func holster(): # кобура на поясе справа
	hol = Node3D.new(); bk.pistol.get_parent().add_child(hol); var m := StandardMaterial3D.new(); m.albedo_color = Color("#15161a"); m.roughness = 0.62
	for q in [[Vector3(0.040, 0.135, 0.058), Vector3(-0.252, -0.045, 0.085)], [Vector3(0.012, 0.10, 0.075), Vector3(-0.228, 0.030, 0.075)], [Vector3(0.046, 0.016, 0.064), Vector3(-0.252, -0.005, 0.085)]]:
		var o := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = q[0]; b.material = m; o.mesh = b; o.position = q[1]; o.extra_cull_margin = 0.5; hol.add_child(o)
var hol: Node3D
func wear(): # что не в руках, то на поясе и за спиной
	var L = S.d.get("lg", "ak"); if not S.d.guns.has(L): L = "ak" if S.d.guns.has("ak") else "shot"
	for n in bk: bk[n].visible = S.d.guns.has(n) and n != eq and (n == "pistol" or n == L)
	hol.visible = S.d.guns.has("pistol")
func dust(c, z, n, v) -> CPUParticles3D:
	var p := CPUParticles3D.new(); var s := SphereMesh.new(); s.radius = z; s.height = z * 2; s.radial_segments = 8; s.rings = 4; var m := StandardMaterial3D.new(); m.albedo_color = c; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if z < 0.05 else BaseMaterial3D.SHADING_MODE_PER_PIXEL; s.material = m; p.mesh = s; p.amount = n; p.one_shot = true; p.explosiveness = 1.0; p.lifetime = 0.55; p.emitting = false; p.spread = 50; p.initial_velocity_min = v * 0.4; p.initial_velocity_max = v; p.gravity = Vector3(0, -6, 0); p.scale_amount_min = 0.3; p.scale_amount_max = 1.0; add_child(p); return p
# ---------- тир
func bx(p, s, o, c, r := 0.85): var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; m.mesh = b; m.position = o; var t := StandardMaterial3D.new(); t.albedo_color = Color(c); t.roughness = r; m.material_override = t; p.add_child(m); return m
func range_():
	var y = g.w.floor_at(TR.x, TR.y); var R := Node3D.new(); add_child(R); R.position = Vector3(TR.x, y, TR.y)
	bx(R, Vector3(0.10, 0.08, 7.0), Vector3(1.0, 0.98, 0), "#7a5230")
	for z in [-3.3, 0.0, 3.3]:
		bx(R, Vector3(0.10, 0.96, 0.10), Vector3(1.0, 0.48, z), "#5d3f26")
	for i in 13: bx(R, Vector3(0.07, 2.5 + 0.10 * (i % 3), 0.96), Vector3(44.0, 1.25, -6.0 + i), ["#6d4c2f", "#7a5636", "#604229"][i % 3])
	var L := Label3D.new(); L.text = "ТИР"; L.font = g.ui.f; L.font_size = 220; L.pixel_size = 0.004; L.modulate = Color("#ffb648"); L.outline_size = 24; L.position = Vector3(43.9, 3.0, 0); L.rotation.y = -PI / 2; R.add_child(L)
	var tx = target_tex()
	for q in [[14, -2.2, 0.0], [20, 1.6, 0.0], [28, -0.6, 0.0], [36, 2.6, 0.0], [32, 0.0, 1.0]]: # мишени, последняя ездит
		var o := Node3D.new(); R.add_child(o); o.position = Vector3(q[0], 0, q[1]); bx(o, Vector3(0.05, 1.2, 0.05), Vector3(0.03, 0.6, 0), "#4a3624"); var h := Node3D.new(); h.position.y = 1.45; o.add_child(h); var c := MeshInstance3D.new(); var b := CylinderMesh.new(); b.top_radius = 0.40; b.bottom_radius = 0.40; b.height = 0.03; b.radial_segments = 40; c.mesh = b; c.rotation.z = PI / 2; h.add_child(c); var m := StandardMaterial3D.new(); m.albedo_color = Color("#cfc6b2"); c.material_override = m
		var f := MeshInstance3D.new(); var qd := QuadMesh.new(); qd.size = Vector2(0.80, 0.80); f.mesh = qd; f.rotation.y = -PI / 2; f.position.x = -0.017; var fm := StandardMaterial3D.new(); fm.albedo_texture = tx; fm.roughness = 0.9; fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; f.material_override = fm; h.add_child(f); tg.append({"o": o, "h": h, "k": "disc", "mv": q[2], "z0": q[1], "dn": 0.0, "a": 0.0})
	bx(R, Vector3(0.5, 0.06, 3.0), Vector3(9.0, 0.86, 4.2), "#7a5230")
	for z in [2.9, 5.5]:
		bx(R, Vector3(0.4, 0.84, 0.08), Vector3(9.0, 0.42, z), "#5d3f26")
	for i in 6: # банки
		var o := Node3D.new(); R.add_child(o); o.position = Vector3(9.0, 0.95, 3.0 + i * 0.46); var c := MeshInstance3D.new(); var b := CylinderMesh.new(); b.top_radius = 0.035; b.bottom_radius = 0.035; b.height = 0.13; c.mesh = b; var m := StandardMaterial3D.new(); m.albedo_color = Color(["#b3202a", "#1f5fae", "#2c8a4a"][i % 3]); m.metallic = 0.7; m.roughness = 0.3; c.material_override = m; o.add_child(c); tg.append({"o": o, "h": c, "k": "can", "mv": 0.0, "z0": 0.0, "dn": 0.0, "a": 0.0, "p0": o.position, "v": Vector3.ZERO})
func target_tex() -> ImageTexture:
	var im := Image.create(256, 256, true, Image.FORMAT_RGBA8); var C = [Color("#e8b400"), Color("#e8b400"), Color("#c8252b"), Color("#c8252b"), Color("#2a6db8"), Color("#2a6db8"), Color("#1a1a1c"), Color("#1a1a1c"), Color("#efece4"), Color("#efece4")]
	for y in 256:
		for x in 256:
			var r = Vector2(x - 127.5, y - 127.5).length() / 126.0
			var i = int(r * 10)
			var c = Color(0, 0, 0, 0) if r > 1 else C[mini(i, 9)]
			if r < 1 and fposmod(r * 10, 1.0) < 0.05:
				c = c.lerp(Color.BLACK if i != 6 and i != 7 else Color.WHITE, 0.6)
			im.set_pixel(x, y, c)
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
# ---------- управление
func has() -> Array: return ["ak", "pistol", "shot"].filter(func(n): return S.d.guns.has(n))
func swap(): # следующее оружие, потом пустые руки
	var H = has()
	if H.is_empty():
		g.hint("Оружие бесплатно в планшете, раздел «Донат»")
		return
	var i = H.find(eq); equip("" if i == H.size() - 1 else H[i + 1])
func equip(n):
	if eq != "": N[eq].visible = false
	if n in ["ak", "shot"]: S.d.lg = n
	eq = n; cur = N.get(n); aim = false; rl = 0.0; up = 0.0; fire = false; g.play("latchl", -4); wear()
	if n != "": cur.visible = true; S.d.eq = n; g.hint("%s: %d в магазине, запас %d" % [G[n].n, am[n], int(S.d.amo)])
func ok() -> bool: return eq != "" and g.mode == "foot" and g.fun.on == "" and not g.ext.V["in"] and not g.fun.skt and g.fig.down <= 0
func act() -> bool: return ok() and (aim or up > 0) and rl <= 0 and roll <= 0
func toggle_crouch():
	if g.mode == "foot" and not g.air and g.fun.on == "":
		crouch = not crouch
		g.play("cloth", -10)
func do_roll(d): # d: -1 влево, 1 вправо
	if roll > 0 or g.mode != "foot" or g.air or g.hero.pre > 0: return
	roll = 1.0; rd = d; var f = g.yaw + PI; g.hero.rotation.y = wrapf(f - d * PI / 2, -PI, PI); g.hero.shot("Roll", 0.80); g.hero.one.q = 1; g.play("cloth", -4, 0.8); rw = 0.0
func reload():
	if not ok() or rl > 0 or am[eq] >= G[eq].mag: return
	if S.d.amo <= 0: g.hint("Патроны закончились. Возьми бесплатно в «Донате»"); return
	rl = G[eq].rl; g.play("latch", -4, 1.2)
func step(dt):
	T += dt; var H = g.hero; cd -= dt; kick *= exp(-dt * 13); spread = maxf(0, spread - dt * 0.06); hitm = maxf(0, hitm - dt * 4)
	if g.mode != "foot" or g.air: crouch = false
	cr += ((1.0 if crouch and roll <= 0 else 0.0) - cr) * (1 - exp(-dt * 9))
	if cr < 0.004:
		cr = 0.0
	if roll > 0: # кувырок: путь снят с настоящего движения
		var w = H.MO.info("Roll").way; var u = clampf(1 - roll + dt / 0.80, 0, 1); var i = u * (w.size() - 1); var a = int(i); var s = lerpf(w[a], w[mini(a + 1, w.size() - 1)], i - a); var d = Vector2(sin(H.rotation.y), cos(H.rotation.y)) * (s - rw) * 2.2; rw = s; H.position.x += d.x; H.position.z += d.y; g.solve(); roll = maxf(0, roll - dt / 0.80); g.sp = 0
		if roll <= 0: H.rotation.y = g.yaw + PI; crouch = true; cr = 0.8
	ft -= dt; fl.visible = ft > 0; li.light_energy = 3.5 if ft > 0 else 0.0
	for q in bul:
		q.t += dt
		if q.t > 0.05:
			q.o.visible = false
	for q in shl:
		if q.t > 2.5: q.o.visible = false; continue
		q.t += dt
		if q.o.position.y > q.y or q.v.y > 0:
			q.v.y -= 9.8 * dt
			q.o.position += q.v * dt
			q.o.rotation += Vector3(19, 7, 23) * dt
		elif q.v != Vector3.ZERO: q.v = Vector3.ZERO; q.o.position.y = q.y; g.play("tin1", -30, 2.2)
	for b in bk.values(): b.get_parent().visible = g.mode in ["foot", "seq"] and roll <= 0
	targets(dt)
	var on = ok()
	if not on:
		aim = false
		up = 0.0
	if cur != null: cur.visible = on or g.mode == "foot"
	if not on: k = 0.0; return
	var Q = G[eq]; up = maxf(0, up - dt); var f = fire or Input.is_physical_key_pressed(KEY_F)
	if rl > 0:
		rl -= dt
		if rl <= 0:
			var n = mini(Q.mag - am[eq], int(S.d.amo))
			am[eq] += n
			S.d.amo -= n
			S.save()
			g.play("met0", -8, 1.5)
	if f and roll <= 0 and rl <= 0:
		up = 1.3
		if cd <= 0 and (Q.auto or not last) and k > 0.75:
			if am[eq] > 0: shoot(Q); last = true
			else: last = true; g.play("g_dry", -4); cd = 0.3; reload()
	if not f: last = false
	k = move_toward(k, 1.0 if act() else 0.0, dt * 5.5); H.guard = 0.0
func ray(o: Vector3, d: Vector3, L := 160.0) -> Dictionary: # куда попали
	var r = {"t": L, "k": "", "o": null}
	for q in tg:
		if q.dn > 0: continue
		var c = q.h.global_position
		var t = (c - o).dot(d)
		if t < 0 or t > r.t:
			continue
		if (o + d * t).distance_to(c) < (0.41 if q.k == "disc" else 0.085): r = {"t": t, "k": "tg", "o": q}
	for p in g.peds.ps:
		if p.gone or p.s in ["fall", "down"]: continue
		var a = p.o.position
		var t = (a + Vector3(0, 0.9, 0) - o).dot(d)
		if t < 0 or t > r.t:
			continue
		var h = o + d * t
		if Vector2(h.x - a.x, h.z - a.z).length() < 0.30 and h.y > a.y and h.y < a.y + 1.8 * p.o.scale.y:
			r = {"t": t, "k": "ped", "o": p}
	for i in g.cars.size() + g.life.npc.size():
		var c = g.cars[i].o if i < g.cars.size() else g.life.npc[i - g.cars.size()].o
		if not c.visible or c.position.distance_to(o) > r.t + 4:
			continue
		var I = c.global_transform.affine_inverse(); var a = I * o; var b = I.basis * d; var h = AABB(Vector3(-0.95, 0.12, -2.45), Vector3(1.9, 0.85, 4.9)).intersects_ray(a, b); var h2 = AABB(Vector3(-0.75, 0.9, -1.7), Vector3(1.5, 0.55, 2.6)).intersects_ray(a, b)
		for z in [h, h2]:
			if z != null and a.distance_to(z) < r.t:
				r = {"t": a.distance_to(z), "k": "car", "o": i, "l": z}
	var t = 0.4; var gr = false
	while t < r.t: # земля и стены
		var p = o + d * t
		if p.y < g.w.floor_at(p.x, p.z):
			gr = true
		if gr or g.w.solid(p.x, p.y, p.z):
			var a = t - 0.4; var b = t
			for i in 6:
				var m = (a + b) / 2
				var q = o + d * m
				if (q.y < g.w.floor_at(q.x, q.z)) if gr else g.w.solid(q.x, q.y, q.z):
					b = m
				else: a = m
			r = {"t": a, "k": "gr" if gr else "wall", "o": null}; break
		t += 0.4 if t < 60 else 0.9
	return r
func shoot(Q):
	var H = g.hero; cd = Q.rt; am[eq] -= 1; kick = 1.0; ft = 0.045; fl.material_override = null; fl.mesh.material.set_shader_parameter("s", randf() * 6); var mz = cur.global_transform * Vector3(0, Q.my, Q.mz + 0.03); fl.position = mz; li.position = mz; g.play(Q.snd, -5.0, randf_range(0.96, 1.05)); g.shake = maxf(g.shake, 0.012 if Q.auto else 0.025)
	var C = g.cam.global_transform
	for n in 8 if eq == "shot" else 1:
		var s = Q.sp * (0.35 if aim else 1.0) * (0.6 if crouch else 1.0) + spread + (0.02 if g.sp > 1.5 else 0.0); var d = (-C.basis.z + C.basis.x * randfn(0, s) + C.basis.y * randfn(0, s)).normalized(); var o = C.origin + d * (C.origin.distance_to(H.position + Vector3(0, 1.4, 0)) * 0.9); var r = ray(o, d); var p = o + d * r.t; hit(r, p, d, n)
		var b = bul[(di + n) % 10]
		var a = mz.lerp(p, randf_range(0.25, 0.5))
		var l = minf(6.0, a.distance_to(p))
		if l > 0.5:
			b.o.look_at_from_position(a, p, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)
			b.o.scale = Vector3(1, 1, l)
			b.o.visible = true
			b.t = 0.0
	spread = minf(0.03, spread + (0.0035 if Q.auto else 0.0)); g.pit -= Q.rec * (0.75 if crouch else 1.0); g.yaw += randfn(0, Q.rec * 0.28)
	if eq != "shot": var c = shl[di % 14]; c.t = 0.0; c.o.visible = true; c.o.position = cur.global_transform * Vector3(-0.03, 0.075, 0.04); c.v = cur.global_transform.basis * Vector3(randf_range(-2.2, -1.5), randf_range(1.6, 2.4), randf_range(-0.6, 0.2)) + Vector3(0, 0.5, 0); c.y = g.w.floor_at(c.o.position.x, c.o.position.z) + 0.01
	di += 1; g.peds.boom(Vector2(H.position.x, H.position.z)); S.d.xp += 0.05
func hit(r, p, d, n):
	match r.k:
		"tg":
			var q = r.o; q.dn = 3.0; hitm = 1.0; g.play("g_hit", -4 if n == 0 else -14, 1.0 if q.k == "disc" else 1.5); var c = 5
			if q.k == "disc": var e = p - q.h.global_position; c = maxi(1, 10 - int(Vector2(e.y, e.z).length() / 0.04))
			else: q.v = d * 5.0 + Vector3(randf_range(-1, 1), 3.5, randf_range(-1, 1))
			pts += c; S.d.m += c * 5; S.d.tir = maxi(int(S.d.get("tir", 0)), pts); g.hint("+%d. Всего %d очков, рекорд %d" % [c, pts, int(S.d.tir)])
		"ped":
			hitm = 1.0
			if r.o.k == 0: g.peds.fall(r.o, Vector2(d.x, d.z).normalized(), 1.6); r.o.brave = false
			else: g.peds.scare(r.o, Vector2(g.hero.position.x, g.hero.position.z), 12.0)
		"car":
			boom(spark, p, -d); g.play("met%d" % (randi() % 3), -8, randf_range(1.2, 1.6)); hitm = 0.6
			if r.o < g.cars.size():
				var c = g.cars[r.o]; c.hp = maxf(5, c.hp - 0.4)
				for i in 4:
					var w = Vector2([0.9, -0.9, 0.9, -0.9][i], [1.45, 1.45, -1.45, -1.45][i])
					if c.flat < 0 and r.l.y < 0.68 and Vector2(r.l.x, r.l.z).distance_to(w) < 0.42:
						c.flat = i
						g.play("pop", 0, 0.6)
						g.fix.save()
		"gr":
			boom(puff, p, Vector3.UP)
			if n == 0: g.play("st_snow%d" % (randi() % 5), -10, 1.5)
		"wall":
			boom(puff, p, -d)
			if n == 0:
				g.play("wd1" if g.w.room != null else "st_conc%d" % (randi() % 5), -8, 1.4)
			var e = 0.12
			var nn := Vector3.ZERO
			for a in 8:
				var u = Vector3(cos(a * PI / 4), 0, sin(a * PI / 4))
				if not g.w.solid(p.x + u.x * e, p.y, p.z + u.z * e):
					nn += u
			if nn.length() > 0.1: nn = nn.normalized(); dec.set_instance_transform(di * 3 % 80, Transform3D(Basis.looking_at(-nn), p + nn * 0.012))
	if r.k in ["gr", "wall"] and n == 0: g.urb.push(Vector2(p.x, p.z), 0.18, 8.0)
func boom(e, p, d): e.position = p; e.direction = d; e.restart(); e.emitting = true
func targets(dt):
	for q in tg:
		if q.mv > 0: q.o.position.z = q.z0 + sin(T * 0.9) * 4.2
		if q.k == "disc": q.dn = maxf(0, q.dn - dt); q.a = move_toward(q.a, 1.0 if q.dn > 0.4 else 0.0, dt * 6); q.h.rotation.z = -q.a * 1.45
		elif q.dn > 0:
			q.dn -= dt
			q.o.position += q.v * dt
			q.v.y -= 9.8 * dt
			q.h.rotation += Vector3(9, 3, 7) * dt
			if q.o.position.y < 0.05:
				q.v = Vector3.ZERO
				q.o.position.y = 0.05
				q.h.rotation = Vector3(PI / 2, q.h.rotation.y, 0)
			if q.dn <= 0: q.dn = 0.0; q.o.position = q.p0; q.h.rotation = Vector3.ZERO
# ---------- руки и оружие в позе
func grip(s, c): # пальцы сжаты
	var sk = g.hero.sk; var ax = axs[s][1] * (1.0 if s == "R" else -1.0)
	for i in range(2, 6):
		for j in 3:
			var b = sk.find_bone("f%d%d%s" % [i, j + 1, s])
			if b >= 0:
				sk.set_bone_pose_rotation(b, Quaternion(ax, deg_to_rad([34.0, 52.0, 34.0][j] * c)))
func hand(s, w: Vector3, fw: Vector3, t: Vector3, c := 1.35): # запястье в точку, кисть по направлению (координаты героя)
	var H = g.hero; var sg = 1.0 if s == "L" else -1.0; H.ik("upperArm" + s, "foreArm" + s, "hand" + s, w, Vector3(sg * 0.75, -1.0, -0.25))
	fw = fw.normalized(); var A = axs[s]; var q := Basis(Quaternion(A[0], fw)); var kn = q * A[1]; kn = (kn - fw * kn.dot(fw)).normalized(); t = (t - fw * t.dot(fw)).normalized(); var a = kn.signed_angle_to(t, fw); q = Basis(fw, a) * q
	H.at_(H.bn("hand" + s), Transform3D(), Basis(H.xf().basis.get_rotation_quaternion().inverse() * q.get_rotation_quaternion())); grip(s, c)
func pose():
	if cur == null or not ok(): return
	var H = g.hero; var Q = G[eq]; var X := Transform3D()
	if roll > 0 or H.air_() or H.one != null and H.one.n != "Roll": # оружие просто в правой руке
		grip("R", 1.4); var b = H.sk.global_transform * H.sk.get_bone_global_pose(H.bn("handR")); var f = (b.basis.orthonormalized() * axs.R[0]); var u = (b.basis.orthonormalized() * axs.R[1]); cur.global_transform = Transform3D(Basis(u.cross(f).normalized(), f.cross(u.cross(f)).normalized(), f), b.origin + f * 0.07); return
	var e = smoothstep(0, 1, k); var pt = g.pit * e; var drop = -0.36 * cr; var ck = kick * 0.035
	var sho = Vector3(-0.13, 1.45 + drop, 0.02 + 0.05 * cr)
	var low = Transform3D(Basis(Vector3.UP, 0.62) * Basis(Vector3.RIGHT, 0.50), Vector3(-0.13, 1.13 + drop, 0.24))
	if eq == "pistol":
		low = Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, 0.75), Vector3(-0.10, 1.10 + drop, 0.30))
	var bob = sin(H.ph * TAU * 2) * 0.012 * clampf(g.sp / 3, 0, 1); low.origin.y += bob; var B := Basis(Vector3.RIGHT, pt - kick * 0.03); var off = Vector3(0.0, 0.03, Q.but + 0.02 - ck) if eq != "pistol" else Vector3(0.10, 0.09, 0.46 - ck); var hi = Transform3D(B, sho + B * off); X = Transform3D(Basis(low.basis.get_rotation_quaternion().slerp(hi.basis.get_rotation_quaternion(), e)), low.origin.lerp(hi.origin, e))
	if e > 0.02:
		H.bend("neck", Vector3.RIGHT, pt * 0.4 + 0.10 * e)
		H.bend("head", Vector3.RIGHT, pt * 0.4)
		if eq != "pistol":
			H.bend("head", Vector3.BACK, -0.16 * e)
	var lh = X * Q.lh
	var lf = X.basis * (Vector3(-0.62, 0.55, 0.42) if eq != "pistol" else Vector3(-0.25, 0.10, 0.95))
	var lt = X.basis * (Vector3(0, 0, 1) if eq != "pistol" else Vector3(0, 1, -0.1))
	var mg = cur.find_child("Mag", true, false)
	var bt = cur.find_child("Bolt", true, false)
	if mg != null:
		mg.visible = true
	var mgp = null
	if rl > 0: # перезарядка: магазин вниз, новый с пояса, затвор
		var u = 1 - rl / Q.rl; var pm = X * Vector3(0.0, -0.10, 0.11 if eq == "ak" else -0.02); var belt = Vector3(0.20, 0.96 + drop, 0.14); var bl = X * Vector3(0.03, 0.10, 0.05); var P = [[0.0, lh], [0.18, pm], [0.42, belt], [0.55, belt], [0.74, pm], [0.88, bl], [0.94, bl - X.basis.z * 0.08], [1.0, lh]]
		for i in P.size() - 1:
			if u >= P[i][0] and u <= P[i + 1][0]:
				lh = P[i][1].lerp(P[i + 1][1], smoothstep(0, 1, (u - P[i][0]) / (P[i + 1][0] - P[i][0])))
		if mg != null: mg.visible = u < 0.42 or u > 0.55; mgp = lh + X.basis.y * 0.10 if u > 0.18 and u < 0.74 else null
		X.basis = X.basis * Basis(Vector3.BACK, 0.35 * sin(u * PI)); lf = X.basis * Vector3(-0.5, 0.75, 0.3)
	cur.global_transform = H.global_transform.orthonormalized() * X
	if mg != null:
		if mgp != null: mg.global_position = H.global_transform * mgp
		else: mg.position = mg.get_meta("p0")
	if bt != null:
		var mvb = -0.07 * clampf(kick * 1.6 - 0.5, 0, 1)
		if eq == "shot":
			var z = clampf(1 - cd / Q.rt, 0, 1) if cd > 0 else 1.0
			mvb = -0.11 * sin(clampf((z - 0.3) / 0.6, 0, 1) * PI)
			lh += X.basis.z * mvb
		bt.position = bt.get_meta("p0") + Vector3(0, 0, mvb)
	hand("R", X * Vector3(-0.012, -0.028, -0.072), X.basis * Vector3(0.05, -0.12, 1.0), X.basis * Vector3(0.0, 1.0, 0.18), 1.25); hand("L", lh - (lf.normalized() * 0.075), lf, lt, 1.0)
