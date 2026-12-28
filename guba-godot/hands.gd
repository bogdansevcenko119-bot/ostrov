extends RefCounted
# руки делают то, что видно: ручка двери, капот, багажник, чемодан, ремонт, еда
var g; var S; var job = null; var L := []; var case_: Node3D; var item: Node3D; var pend := []
func setup(m):
	g = m
	S = g.S
	case_ = Node3D.new()
	g.add_child(case_)
	box(case_, Vector3(0.40, 0.27, 0.13), Vector3(0, -0.20, 0), "#17191c")
	box(case_, Vector3(0.41, 0.03, 0.135), Vector3(0, -0.15, 0), "#f07a12")
	box(case_, Vector3(0.13, 0.022, 0.024), Vector3(0, -0.015, 0), "#f07a12")
	for x in [-0.06, 0.06]:
		box(case_, Vector3(0.02, 0.06, 0.02), Vector3(x, -0.04, 0), "#f07a12")
	for x in [-0.13, 0.13]: box(case_, Vector3(0.04, 0.05, 0.14), Vector3(x, -0.12, 0), "#9aa0a6")
	if typeof(S.d.get("kst", "car")) == TYPE_STRING and S.d.get("kst", "car") == "hand": S.d.kst = "car"
	item = Node3D.new(); g.add_child(item); item.visible = false
func box(p, s, o, c): var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; m.mesh = b; m.position = o; var t := StandardMaterial3D.new(); t.albedo_color = Color(c); t.roughness = 0.5; m.material_override = t; p.add_child(m)
func st() -> Variant: return S.d.get("kst", "car")
func own() -> bool: return S.d.get("tl", {}).get("kit", 0) > 0
func inhand() -> bool: return own() and typeof(st()) == TYPE_STRING and st() == "hand"
# ---------- подойти к месту
func walk(dt, l) -> bool:
	if job == null: return false
	if l > 0.35 or job.T > 7: job = null; return false
	job.T += dt
	var H = g.hero
	if job.w.size() and Vector2(H.position.x, H.position.z).distance_to(job.w[0]) < 0.35:
		job.w.pop_front()
		job.T = 0.0
	if job.w.size():
		var e = job.w[0] - Vector2(H.position.x, H.position.z)
		g.sp += (2.9 - g.sp) * (1 - exp(-dt * 7))
		g.face(atan2(e.x, e.y), dt, 9)
		var m = e.normalized() * g.sp * dt
		H.position.x += m.x
		H.position.z += m.y
		g.solve()
		H.position.y += (g.w.floor_at(H.position.x, H.position.z) - H.position.y) * (1 - exp(-dt * 18))
		if job.T > 4:
			job.w.clear()
		return true
	var d = job.p - Vector2(H.position.x, H.position.z); var r = d.length()
	if r > 0.07 and job.T < 4.5 and not job.at:
		var v = minf(3.0 if r > 2.2 else 1.5, r * 4 + 0.35); g.sp += (v - g.sp) * (1 - exp(-dt * 8)); g.face(atan2(d.x, d.y), dt, 10); var s = minf(r, g.sp * dt); H.position.x += d.x / r * s; H.position.z += d.y / r * s; var q = H.position; g.solve()
		if Vector2(H.position.x - q.x, H.position.z - q.z).length() > s * 0.7 and r < 0.6: job.at = true
	else:
		job.at = true; g.sp = maxf(0, g.sp - dt * 9); g.face(job.a, dt, 14)
		if absf(wrapf(job.a - H.rotation.y, -PI, PI)) < 0.12: H.rotation.y = job.a; g.sp = 0; var f = job.f; job = null; f.call()
	H.position.y += (g.w.floor_at(H.position.x, H.position.z) - H.position.y) * (1 - exp(-dt * 18)); return true
func go(p: Vector2, a, f):
	job = {"p": p, "a": a, "f": f, "T": 0.0, "at": false, "w": []}
	if g.gun.eq != "":
		g.gun.equip("")
# ---------- держать точку: s рука, n узел, p точка в узле, a вход, h держать, z выход
func grab(s, n, p, a := 0.3, h := 0.5, z := 0.25, c := 1.0): L = L.filter(func(q): return q.s != s); L.append({"s": s, "n": n, "p": p, "a": a, "h": h, "z": z, "t": 0.0, "c": c, "j": 0.0})
func later(t, f): pend.append([t, f])
func step(dt):
	for q in L: q.t += dt
	L = L.filter(func(q): return q.t < q.a + q.h + q.z and is_instance_valid(q.n))
	for q in pend: q[0] -= dt
	var D = pend.filter(func(q): return q[0] <= 0); pend = pend.filter(func(q): return q[0] > 0)
	for q in D: q[1].call()
	if g.mode != "foot": job = null
	case_.visible = own() and (inhand() and g.mode == "foot" and g.w.room == null or st() is Array)
	if st() is Array and own(): var k = st(); case_.position = Vector3(k[0], g.w.floor_at(k[0], k[1]) + 0.34, k[1]); case_.rotation = Vector3(0, k[2], 0)
func pose():
	var H = g.hero
	if inhand() and g.mode == "foot" and not (H.one != null and H.one.n in ["Pick", "Fall", "GetUp", "Roll"]): # чемодан висит в левой руке
		var sw = sin(H.ph * TAU) * 0.05 * clampf(g.sp / 2, 0, 1); H.ik("upperArmL", "foreArmL", "handL", Vector3(0.29, 0.86 - H.drop, 0.02 + sw), Vector3(0.4, -0.2, -1)); g.gun.grip("L", 1.5)
	if inhand(): var b = H.pos("handL"); case_.global_transform = H.global_transform * Transform3D(Basis(Vector3.UP, PI / 2), b + Vector3(0.0, -0.085, 0.01))
	for q in L:
		var w = smoothstep(0, 1, q.t / q.a) if q.t < q.a else 1.0 if q.t < q.a + q.h else 1 - smoothstep(0, 1, (q.t - q.a - q.h) / q.z); var t = q.n.global_transform * q.p
		if q.j > 0: t += Vector3(sin(q.t * 9.0 + q.j) * 0.035, sin(q.t * 13.0) * 0.03, cos(q.t * 7.0 + q.j) * 0.035)
		var s = q.s; var sg = 1.0 if s == "L" else -1.0; var v = H.global_transform.affine_inverse() * t; var sh = H.pos("upperArm" + s); var d = v.distance_to(sh); var lean = (clampf((1.12 - v.y) * 0.55, 0, 0.75) + clampf(d - 0.62, 0, 0.35) * 0.9) * w * (0.6 if L.size() > 1 else 1.0)
		if g.mode == "foot" and lean > 0.01: H.bend("spine", Vector3.RIGHT, lean * 0.6); H.bend("chest", Vector3.RIGHT, lean * 0.4); H.bend("head", Vector3.RIGHT, -lean * 0.3); sh = H.pos("upperArm" + s)
		var fw = (v - sh).normalized(); var w0 = H.pos("hand" + s); var r0 = H.rot("hand" + s); g.gun.hand(s, w0.lerp(v - fw * 0.085, w), fw, Vector3(0, 1, 0) if absf(fw.y) < 0.8 else Vector3(0, 0, 1), q.c * w + 0.3); var r1 = H.rot("hand" + s); H.keep("hand" + s, r0.slerp(r1, w))
	if item.visible: var b = H.sk.global_transform * H.sk.get_bone_global_pose(H.bn("handR")); item.global_position = b.origin + (b.basis.orthonormalized() * g.gun.axs.R[0]) * 0.09; item.global_rotation = Vector3(0, H.rotation.y, 0)
# ---------- детали машины
func handle(c, i, k) -> Vector3: # ручка в координатах детали
	var b = g.touch.box[i][k]; var e = b.end; var p = b.position
	if k.begins_with("Door"): var left = c.N[k].position.x > 0; return Vector3((e.x if left else p.x) * 0.86 + b.get_center().x * 0.14, p.y + b.size.y * 0.55, p.z + 0.12)
	if k == "Hood": return Vector3(0, b.get_center().y - 0.02, e.z - 0.03)
	if c.K.side: return Vector3(p.x + 0.12 if absf(p.x) > absf(e.x) else e.x - 0.12, b.get_center().y - 0.10, p.z)
	return Vector3(0, p.y + 0.06, p.z + 0.05)
func part(i, k): # подойти, взяться, открыть или закрыть
	var c = g.cars[i]; var N = c.N[k]; var h = handle(c, i, k); var o = c.op.get(k, Vector2.ZERO); var open = o.y < 0.5; var I = c.o.global_transform.affine_inverse(); var P = I * (N.global_transform * h); var a = c.o.rotation.y; var p: Vector2; var f = 0.0
	if k.begins_with("Door"):
		var s = 1.0 if N.position.x > 0 else -1.0
		if open: p = Vector2(P.x + s * 0.56, P.z - 0.16); f = a - s * PI / 2
		else: p = Vector2(P.x + s * 0.10, P.z - 0.58); f = a
		p.x = s * maxf(absf(p.x), 1.40)
	elif k == "Hood": p = Vector2(0.0, maxf(P.z, 1.9) + (0.42 if open else 0.70)); p.y = maxf(p.y, 2.84); f = a + PI
	else: p = Vector2(P.x * 0.6 if c.K.side else 0.0, P.z - 0.45); p.y = minf(p.y, -2.84); f = a
	var W = around(c, p); var w = c.o.global_transform * Vector3(p.x, 0, p.y); go(Vector2(w.x, w.z), wrapf(f, -PI, PI), func(): use(i, k, h, open)); job.w = W
func hits(a: Vector2, b: Vector2) -> bool: # прямая задевает кузов
	for i in 25:
		var q = a.lerp(b, i / 24.0)
		if absf(q.x) < 1.30 and absf(q.y) < 2.75:
			return true
	return false
func around(c, p: Vector2) -> Array: # обойти машину по углам
	var l = (g.hero.position - c.o.position).rotated(Vector3.UP, -c.o.rotation.y)
	var a = Vector2(l.x, l.z)
	if not hits(a, p):
		return []
	var C = [Vector2(1.72, 3.15), Vector2(1.72, -3.15), Vector2(-1.72, -3.15), Vector2(-1.72, 3.15)]; var best = []; var bl = 1e9
	for i in 4:
		if hits(a, C[i]): continue
		for d in [1, 3]:
			var L2 = [C[i]]; var s = a.distance_to(C[i]); var k = i
			for n in 3:
				if not hits(C[k], p): break
				var z = (k + d) % 4; s += C[k].distance_to(C[z]); k = z; L2.append(C[z])
			s += C[k].distance_to(p)
			if s < bl and not hits(C[k], p):
				bl = s
				best = L2
	return best.map(func(q): var w = c.o.global_transform * Vector3(q.x, 0, q.y); return Vector2(w.x, w.z))
func use(i, k, h, open):
	var c = g.cars[i]; var N = c.N[k]
	if k.begins_with("Door"): grab("L" if N.position.x > 0 else "R", N, h, 0.30, 0.62 if open else 0.45, 0.22)
	elif k == "Trunk" and c.K.side: grab("R", N, h, 0.30, 0.75, 0.22)
	else: # двумя руками
		for s in [["L", 1.0], ["R", -1.0]]: var q = h + Vector3((0.27 if k == "Hood" else -0.27) * -s[1], 0, 0); grab(s[0], N, q, 0.36, 0.80, 0.28, 0.6)
	later(0.30, func(): c.op[k] = Vector2(c.op[k].x, 1.0 if open else 0.0); g.play("latch" if open else "softh1", -6))
	if k == "Trunk" and open and not g.touch.told: g.touch.told = true; g.hint("В багажник можно положить украшения и чемодан")
# ---------- чемодан
func lift(): # с земли
	var k = st(); go(Vector2(k[0], k[1]) + (Vector2(g.hero.position.x, g.hero.position.z) - Vector2(k[0], k[1])).normalized() * 0.42, atan2(k[0] - g.hero.position.x, k[1] - g.hero.position.z), func(): g.hero.shot("Pick"); g.hero.one.q = 1; later(0.44, func(): S.d.kst = "hand"; S.save(); g.play("met1", -10)))
func lay():
	g.hero.shot("Pick"); g.hero.one.q = 1; later(0.44, func(): var H = g.hero; var a = H.rotation.y; S.d.kst = [H.position.x + sin(a + 0.5) * 0.48, H.position.z + cos(a + 0.5) * 0.48, a + PI / 2]; S.save(); g.play("met0", -8))
func trunk(i, out): # из багажника или в него
	var t = g.touch.tk[i]
	grab("L", t, Vector3(0.35, 0.2, -0.2), 0.35, 0.18, 0.30)
	if out and g.gun.eq != "":
		g.gun.equip("")
	later(0.42, moved.bind(i, out))
func moved(i, out):
	S.d.kst = "hand" if out else "car"
	if not out: S.d.ktc = i
	for q in g.cars.size(): g.touch.load_(q)
	S.save(); g.play("met1", -8)
func acts() -> Array:
	var a := []
	if not own() or g.mode != "foot" or g.w.room != null:
		return a
	if st() is Array:
		if Vector2(st()[0] - g.hero.position.x, st()[1] - g.hero.position.z).length() < 1.9: a.append(["Взять чемодан", lift, 1])
	elif inhand(): a.append(["Поставить чемодан", lay, 0])
	return a
# ---------- ремонт и еда
func work(dur, n, p: Vector3):
	for s in [["L", 0.12, 1.0], ["R", -0.12, 2.6]]: grab(s[0], n, p + Vector3(s[1], 0, 0), 0.4, maxf(0.2, dur - 0.7), 0.3, 1.0); L[-1].j = s[2]
func eat(k): # поднести ко рту несколько раз
	for q in item.get_children(): q.queue_free()
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.038 if k != 1 else 0.032; c.bottom_radius = 0.030; c.height = 0.10 if k != 1 else 0.17; m.mesh = c; var t := StandardMaterial3D.new(); t.albedo_color = Color(["#efe7d8", "#c99a5b", "#7a3f22"][k]); m.material_override = t; item.add_child(m); item.visible = true
	for i in 3: later(0.2 + i * 1.3, func(): if g.mode == "foot": grab("R", g.hero, Vector3(-0.03, 1.50, 0.17), 0.45, 0.35, 0.40, 1.3); g.play("cloth", -14))
	later(4.3, func(): item.visible = false)
