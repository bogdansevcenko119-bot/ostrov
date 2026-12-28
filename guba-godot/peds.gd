extends Node3D
# прохожие: идут по тротуарам, ждут зелёный, говорят по телефону, пугаются машин, могут дать сдачи
const MO = preload("res://mo.gd")
const J := ["1d2430", "20262b", "3a4a2e", "6b1f1f", "7a5a34", "2c4a6a", "8a8d90", "b08a3a", "4a2f4a", "c9c2b4", "19191b", "7b3a1e"]
const PN := ["12151b", "1c2740", "2a2a2c", "3b3128", "26303a"]
const HT := ["17191d", "7a1f22", "c8c2b6", "2f4a3a", "3a5a86", "b7772a", "5a5a60"]
const SAY := [["Добрый день!", "Привет! Морозно сегодня", "Здоров! Как сам?", "Извини, спешу", "Дороги сегодня скользкие, аккуратней"], ["Доброго здоровья", "Раньше зимы холоднее были", "На рынок иду, пока не разобрали"], ["Привет!", "Ой, привет. Красиво на площади, да?", "Не подскажешь, где остановка?"], ["Добрый день, сынок", "Шапку не снимай, простынешь", "Собор по проспекту прямо"]]
var g; var P := PackedVector2Array(); var N := []; var L := []; var ps := []; var cell := {}; var tt := 0.0; var T := 0.0; var fr := 0; var lib := []; var talk := 0.0
func setup(m):
	g = m; var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/ped.json"))
	for q in d.p: P.append(Vector2(q[0], q[1])); N.append([])
	for e in d.e: N[int(e[0])].append([int(e[1]), e[2] == 1]); N[int(e[1])].append([int(e[0]), e[2] == 1])
	for i in P.size():
		var k = Vector2i(floori(P[i].x / 40), floori(P[i].y / 40))
		if not cell.has(k): cell[k] = []
		cell[k].append(i)
	var sh = load("res://shd/ped.gdshader"); var cm := ShaderMaterial.new(); cm.shader = sh; cm.set_shader_parameter("cn", load("res://ped/cn.jpg")); cm.set_shader_parameter("cc", load("res://ped/cc.jpg"))
	for i in 16:
		var k = [0, 2, 1, 3, 0, 2, 0, 3][i % 8]; var o := Node3D.new(); add_child(o); var b = load("res://ped/ped%d.glb" % k).instantiate(); o.add_child(b); var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]; var me: MeshInstance3D = b.find_children("*", "MeshInstance3D", true, false)[0]
		var fm := StandardMaterial3D.new(); fm.albedo_texture = load("res://ped/s%d.jpg" % k); fm.roughness = 0.62; fm.vertex_color_use_as_albedo = false
		me.set_surface_override_material(0, cm); me.set_surface_override_material(1, fm); me.extra_cull_margin = 1.0; me.lod_bias = 0.8
		var ap := AnimationPlayer.new(); sk.get_parent().add_child(ap); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; ap.root_node = NodePath("..")
		while lib.size() <= k: lib.append(null)
		if lib[k] == null:
			var l := AnimationLibrary.new()
			for n in ["Walk", "Run", "Phone", "Talk", "Shift", "Scared", "Fight", "Jab", "Cross", "Hook", "HitA", "HitB", "HitC", "Fall", "GetUp"]: l.add_animation(n, MO.anim(n, sk, String(sk.name), 1.0, 7.0))
			lib[k] = l
		ap.add_animation_library("", lib[k]); ps.append({"o": o, "k": k, "ap": ap, "me": me, "gone": true, "s": "walk", "t": 0.0, "v": 0.0, "v0": 1.3, "a": 0, "b": 0, "off": 0.0, "y": 0.0, "hp": 5.0, "sc": [1.0, 0.985, 0.94, 0.915][k], "cd": 0.0, "an": "", "brave": false, "hit": null, "vel": Vector2.ZERO, "ln": 0.0, "acc": 0.0}); o.visible = false
func col(s) -> Vector3: var c = Color(s).srgb_to_linear(); var y = c.get_luminance(); c = c.lerp(Color(y, y, y), 0.38) * randf_range(0.42, 0.62); return Vector3(c.r, c.g, c.b)
func wear(p):
	var w = p.k > 1
	p.me.set_instance_shader_parameter("c1", col(J[randi() % J.size()]))
	p.me.set_instance_shader_parameter("c2", col(PN[randi() % PN.size()]))
	p.me.set_instance_shader_parameter("c3", col(HT[randi() % HT.size()]))
	p.me.set_instance_shader_parameter("c4", col(HT[randi() % HT.size()]))
	p.o.scale = Vector3.ONE * p.sc * randf_range(0.965, 1.03)
	p.v0 = randf_range(1.15, 1.5) * (0.82 if p.k in [1, 3] else 1.0)
	p.brave = p.k == 0 and randf() < 0.6
	p.hp = 5.0
	if w:
		p.v0 *= 0.97
func anim(p, n, sp := 1.0, bl := 0.25, re := false):
	if p.an != n or re:
		if re: p.ap.stop(true)
		p.ap.play(n, bl); p.an = n
	p.ap.speed_scale = sp
func near(c: Vector2, r) -> Array:
	var o := []; var n = int(ceil(r / 40)); var k = Vector2i(floori(c.x / 40), floori(c.y / 40))
	for i in range(-n, n + 1):
		for j in range(-n, n + 1): o.append_array(cell.get(k + Vector2i(i, j), []))
	return o
func spawn(p, c: Vector2):
	var C = near(c, 80)
	if C.is_empty():
		return
	for t in 6:
		var i = C[randi() % C.size()]
		var d = P[i].distance_to(c)
		if d < 22 or d > 82:
			continue
		var q = Vector3(P[i].x, 0, P[i].y)
		q.y = g.w.floor_at(q.x, q.z)
		if d < 60 and g.cam.is_position_in_frustum(q + Vector3(0, 1, 0)) and T > 1.5:
			continue
		var bad = false
		for o in ps:
			if not o.gone and Vector2(o.o.position.x, o.o.position.z).distance_to(P[i]) < 5:
				bad = true
		if bad: continue
		p.gone = false; p.a = i; p.b = N[i][randi() % N[i].size()][0]; p.s = "walk"; p.t = 0.0; p.y = q.y; p.off = randf_range(-0.35, 0.35); p.o.position = q; p.o.rotation = Vector3(0, atan2(P[p.b].x - P[i].x, P[p.b].y - P[i].y), 0); p.vel = Vector2.ZERO; p.v = p.v0; wear(p); p.o.visible = true; p.an = ""; anim(p, "Walk", 1.0, 0.0); p.ap.seek(randf() * 1.0, true)
		if randf() < 0.22: idle(p)
		return
func idle(p): p.s = "idle"; p.t = randf_range(6, 22); p.v = 0.0; anim(p, ["Phone", "Shift", "Talk", "Shift"][randi() % 4], 1.0, 0.4)
func next(p):
	var A = N[p.b]; var h = (P[p.b] - P[p.a]).normalized(); var best = p.a; var bs = -9.0; var cr = false
	for q in A:
		if q[0] == p.a: continue
		var s = h.dot((P[q[0]] - P[p.b]).normalized()) + randf() * 0.9 - (0.35 if q[1] else 0.0)
		if s > bs: bs = s; best = q[0]; cr = q[1]
	p.a = p.b; p.b = best
	if cr: p.s = "wait"; p.t = 0.0
func clear_(p) -> bool: # можно ли переходить
	var m = (P[p.a] + P[p.b]) / 2; var h = (P[p.b] - P[p.a]).normalized(); var li = false
	for s in g.urb.stops:
		if absf(s[0].x - m.x) > 20 or absf(s[0].y - m.y) > 20 or absf(h.dot(s[1])) > 0.5: continue
		li = true
		if not g.urb.red(s[2]):
			return false
	for t in g.life.npc:
		if not t.o.visible or t.p.distance_squared_to(m) > 700: continue
		var hd = Vector2(sin(t.o.rotation.y), cos(t.o.rotation.y))
		var f = (m - t.p).dot(hd)
		if t.v > (2.5 if li else 0.8) and f > -3 and f < 20 and absf((m - t.p).dot(Vector2(-hd.y, hd.x))) < 6:
			return false
	var c = g.cars[g.ci]; return not (absf(c.vf) > 1.5 and Vector2(c.o.position.x, c.o.position.z).distance_to(m) < 20)
func scare(p, from: Vector2, t := 5.0): # убегает
	if p.s in ["fall", "down", "up", "fight"]: return
	var q = Vector2(p.o.position.x, p.o.position.z); p.s = "flee"; p.t = t; var bs = -1e9; var C = near(q, 30)
	for k in 14:
		var i = C[randi() % C.size()] if C.size() else p.a
		var d = P[i].distance_to(q)
		if d > 8 and d < 40:
			var s = P[i].distance_to(from) - d * 0.3
			if s > bs and g.w.push(q.lerp(P[i], 0.4), 0.4)[1] == null:
				bs = s
				p.b = i
	p.a = p.b; anim(p, "Run", 1.0, 0.2)
func fall(p, dir: Vector2, v := 0.0):
	p.s = "fall"; p.t = 0.0; p.o.rotation.y = atan2(-dir.x, -dir.y); p.vel = dir * v; p.v = 0.0; anim(p, "Fall", 1.0, 0.06, true); g.play("softh0", -8)
func raise(n: Node3D) -> Array: # стык «лежит» и «встаёт»: таз остаётся на месте
	var a = MO.info("Fall"); var b = MO.info("GetUp"); var y = n.rotation.y; var y2 = y + a.lie - b.lie; var s = n.scale.x; var h = Vector3(a.hx, 0, a.hz).rotated(Vector3.UP, y) * s; var u = Vector3(b.hx, 0, b.hz).rotated(Vector3.UP, y2) * s; var q = n.position + h - u; return [Vector2(q.x, q.z), wrapf(y2, -PI, PI)]
func target(r) -> Variant: # кого бьём: ближайший перед героем
	var H = g.hero; var f = Vector2(sin(H.rotation.y), cos(H.rotation.y)); var b = null; var bs = 1e9
	for p in ps:
		if p.gone or p.s in ["fall", "down", "up"]: continue
		var d = Vector2(p.o.position.x - H.position.x, p.o.position.z - H.position.z)
		var l = d.length()
		if l > r or l < 0.05:
			continue
		var c = f.dot(d / l)
		if c < 0.1 and p.s != "fight":
			continue
		var s = l - c * 1.2 - (1.5 if p.s == "fight" else 0.0)
		if s < bs:
			bs = s
			b = p
	return b
func strike(at: Vector2, f: Vector2, r, k, n) -> bool:
	var ok = false
	for p in ps:
		if p.gone or p.s in ["fall", "down", "up"]: continue
		var d = Vector2(p.o.position.x, p.o.position.z) - at
		var l = d.length()
		if l > r + 0.2 or f.dot(d / maxf(l, 0.01)) < 0.55:
			continue
		for o in ps:
			if o != p and not o.gone and o.o.position.distance_to(p.o.position) < 16:
				scare(o, at, 7.0)
		if p.k > 0: scare(p, at, 9.0); continue # женщины и старики уворачиваются и убегают
		ok = true; p.hp -= k; p.o.rotation.y = atan2(-f.x, -f.y); p.vel = f * (0.8 + k * 0.5)
		if p.hp <= 0 or n == "Kick" and randf() < 0.45: fall(p, f, 2.2)
		else: p.hit = ["HitA", "HitB", "HitC"][2 if n == "Kick" else 0 if n in ["Jab", "Three", "Hook"] else 1]; p.s = "fight" if p.brave or p.s == "fight" else "hit"; p.cd = randf_range(0.7, 1.2); p.t = 0.45; anim(p, p.hit, 1.15, 0.05, true)
	return ok
func boom(at: Vector2): # выстрел: все рядом разбегаются
	for p in ps:
		if not p.gone and p.s in ["walk", "idle", "wait", "hit", "fight"] and Vector2(p.o.position.x, p.o.position.z).distance_to(at) < 45: p.s = "walk"; scare(p, at, randf_range(7, 12))
func push(p: Vector2, r) -> Variant:
	var o = null
	for q in ps:
		if q.gone or q.s in ["fall", "down"]: continue
		var d = p - Vector2(q.o.position.x, q.o.position.z)
		var l = d.length()
		if l < r + 0.26 and l > 1e-3:
			p += d / l * (r + 0.26 - l)
			o = p
	return o
func acts() -> Array:
	if g.mode != "foot" or g.w.room != null or talk > 0: return []
	for p in ps:
		if p.gone or not p.s in ["walk", "idle", "wait"]: continue
		var d = p.o.position.distance_to(g.hero.position)
		if d < 2.3:
			return [["Поздороваться", func(): var k = p; var q = g.hero.position - k.o.position; k.s = "idle"; k.t = 4.5; k.v = 0.0; k.face = atan2(q.x, q.z); anim(k, "Talk", 1.0, 0.3); g.hero.rotation.y = atan2(-q.x, -q.z); g.hero.shot("Wave", 2.4); talk = 5.0; g.hint(SAY[k.k][randi() % SAY[k.k].size()]), 0]]
	return []
func step(dt):
	T += dt; fr += 1; talk -= dt; var f = g.focus(); var c = Vector2(f.x, f.z); var out = g.w.room != null or not g.opt("ped", true); var want = 0 if out else int(ps.size() * (1.0 - 0.45 * g.night)); var K = g.cars[g.ci]; var kp = Vector2(K.o.position.x, K.o.position.z); var kh = Vector2(sin(K.o.rotation.y), cos(K.o.rotation.y)); tt -= dt
	for i in ps.size():
		var p = ps[i]
		if p.gone:
			if i < want and tt <= 0: spawn(p, c)
			continue
		var o = p.o; var q = Vector2(o.position.x, o.position.z); var dc = q.distance_to(c)
		if i >= want and dc > 40 or out or dc > 98: p.gone = true; o.visible = false; continue
		p.t -= dt; var tv = 0.0; var to = null
		# машина игрока
		if g.mode == "drive" and absf(K.vf) > 2.5 and dc < 26 and not p.s in ["fall", "down", "up"]:
			var hv = kh * signf(K.vf); var e = q - kp; var a = e.dot(hv); var b = e.dot(Vector2(-hv.y, hv.x))
			if a > -2 and a < 2.9 and absf(b) < 1.25: fall(p, (hv + Vector2(-hv.y, hv.x) * signf(b) * 0.7).normalized(), minf(absf(K.vf) * 0.45, 6.0)); g.play("soft1", 0); K.vf *= 0.86; continue
			elif a > 0 and a < 5 + absf(K.vf) * 0.9 and absf(b) < 2.4 and p.s != "flee": scare(p, kp + hv * a - Vector2(-hv.y, hv.x) * signf(b) * 3, 2.5)
		match p.s:
			"walk":
				var h = P[p.b] - P[p.a]; h = h.normalized() if h.length() > 0.01 else Vector2.DOWN; to = P[p.b] + Vector2(-h.y, h.x) * p.off; tv = p.v0
				if q.distance_to(to) < 0.7:
					next(p)
					if p.s == "walk" and randf() < 0.012:
						idle(p)
				if g.mode == "foot" and dc < 1.7 and dc > 0.01 and (c - q).normalized().dot(Vector2(sin(o.rotation.y), cos(o.rotation.y))) > 0.6: p.off = move_toward(p.off, 0.9 if p.off >= 0 else -0.9, dt * 1.5)
			"wait":
				if p.t < -0.3 and clear_(p): p.s = "walk"
				else:
					to = null
					if p.t < -0.3:
						anim(p, "Shift", 1.0, 0.35)
			"idle":
				if p.has("face"): o.rotation.y += wrapf(p.face - o.rotation.y, -PI, PI) * (1 - exp(-dt * 6))
				if p.t <= 0: p.s = "walk"; p.erase("face")
			"flee":
				to = P[p.b]; tv = 3.7
				if q.distance_to(to) < 1.0: next(p); p.s = "flee"
				if p.t <= 0: p.s = "walk"
			"hit":
				if p.t <= 0: p.s = "walk"; scare(p, c, 8.0)
			"fight":
				if p.t <= 0:
					var d = c - q; var l = d.length(); o.rotation.y += wrapf(atan2(d.x, d.y) - o.rotation.y, -PI, PI) * (1 - exp(-dt * 9)); p.cd -= dt
					if g.mode != "foot" or l > 14 or g.fig.down > 0: p.s = "walk"; scare(p, c, 5.0)
					elif p.hit != null and p.hit.begins_with("*"): # свой удар дошёл
						if l < 1.55 and g.fig.down <= 0: g.fig.hurt(d.normalized(), 1.0 if p.hit != "*Hook" else 1.7)
						p.hit = null; p.t = 0.32
					elif l > 1.25: to = c - d / maxf(l, 0.01) * 1.0; tv = clampf((l - 1.0) * 3, 0.8, 3.0)
					elif p.cd <= 0: var n = ["Jab", "Cross", "Hook"][randi() % 3]; p.cd = randf_range(0.8, 1.7); p.hit = "*" + n; p.t = MO.info(n).hit * MO.info(n).dur; anim(p, n, 1.0, 0.08, true)
					else: anim(p, "Fight", 1.0, 0.15)
			"fall":
				if p.t < -0.75: p.s = "down"; p.t = randf_range(1.6, 3.2)
			"down":
				if p.t <= 0: var r = raise(o); o.position.x = r[0].x; o.position.z = r[0].y; o.rotation.y = r[1]; p.s = "up"; p.t = 2.4; anim(p, "GetUp", 1.0, 0.0, true)
			"up":
				if p.t <= 0:
					p.hp = 5.0
					p.s = "walk"
					if dc < 14:
						scare(p, c, 9.0)
		if p.vel.length() > 0.05: var s = g.w.push(q + p.vel * dt, 0.3); q = s[0]; p.vel *= exp(-dt * 4.5)
		if to != null:
			var d = to - q; var l = d.length(); p.v = move_toward(p.v, tv, dt * (5.0 if tv > 2 else 2.4)); var a = atan2(d.x, d.y); var e = wrapf(a - o.rotation.y, -PI, PI); o.rotation.y += clampf(e * 5.0, -4.5, 4.5) * dt; var v = p.v * (1.0 if absf(e) < 1.0 else 0.35); var hd = Vector2(sin(o.rotation.y), cos(o.rotation.y)); q += hd * minf(v * dt, l + 0.01)
			if p.s == "flee" or p.s == "fight": q = g.w.push(q, 0.3)[0]
			for z in ps: # расходятся друг с другом
				if z == p or z.gone: continue
				var m = q - Vector2(z.o.position.x, z.o.position.z)
				var u = m.length()
				if u < 0.62 and u > 0.01:
					q += (m / u + Vector2(-m.y, m.x) / u * 0.6) * (0.62 - u) * 0.3
			if p.v > 2.3: anim(p, "Run", p.v / 3.75 / o.scale.x, 0.22)
			else: anim(p, "Walk", maxf(p.v, 0.35) / 1.40 / o.scale.x, 0.28)
		else: p.v = 0.0
		var y = g.w.floor_at(q.x, q.y); p.y = lerpf(p.y, y, 1 - exp(-dt * 11)); o.position = Vector3(q.x, p.y, q.y)
		p.acc += dt; var ev = 1 if dc < 30 else 2 if dc < 55 else 3
		if (fr + i) % ev == 0: p.ap.advance(p.acc); p.acc = 0.0
		p.me.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if dc < 30 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if tt <= 0: tt = 0.12
	if fr % 600 == 1 and g.mode == "foot" and not out: # ни одного рядом: ничего страшного, на трассе людей нет
		pass
func onroad() -> Array: # кого пропускают машины
	var a := []
	for p in ps:
		if not p.gone and (p.s in ["fall", "down", "up", "fight"] or g.w.road(p.o.position.x, p.o.position.z)):
			a.append(Vector2(p.o.position.x, p.o.position.z))
	return a
