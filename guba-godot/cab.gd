extends Node3D
# салон: руки в перчатках на руле, снег только снаружи, дворники на лобовом стекле
const GW := Vector3(0.22357387, 0.02283847, -0.07182562); const L1 := 0.24905; const L2 := 0.2547; const TL := 0.42; const TH0 := 3.06; const TH1 := 1.22; const TW := 1.5
var g; var hands: Node3D; var sl = []; var full: Mesh; var bare: Mesh; var hm: MeshInstance3D; var pane = {}; var wipe = {}; var on := false; var ph := 0.0; var auto := true; var wt := 0.0
func named(o, n) -> Material:
	for s in o.mesh.get_surface_count():
		var m = o.mesh.surface_get_material(s)
		if m != null and m.resource_name == n:
			return m
	return null
func setup(m):
	g = m; hm = g.hero.find_child("WinterHeroMesh", true, false); full = hm.mesh; bare = armless()
	var src = load("res://hands.glb").instantiate()
	var ho = src.find_child("Hand", true, false)
	var so = src.find_child("Slv", true, false)
	if ho is not MeshInstance3D:
		ho = ho.find_children("*", "MeshInstance3D")[0]
		so = so.find_children("*", "MeshInstance3D")[0]
	var mg = named(hm, "Glove").duplicate(); mg.albedo_color = Color("#5a524c"); mg.roughness = 0.55; var mt = StandardMaterial3D.new(); mt.albedo_color = Color("#d8d2c6"); mt.roughness = 0.8; var ma = named(hm, "Jacket").duplicate(); var mb = named(hm, "JacketDark").duplicate(); var by = {"GlvA": mg, "GlvT": mt, "SlvA": ma, "SlvB": mb}
	for k in by: by[k].vertex_color_use_as_albedo = true; by[k].cull_mode = BaseMaterial3D.CULL_DISABLED; by[k].texture_repeat = true
	hands = Node3D.new(); add_child(hands); hands.visible = false; var U = Vector3(0, cos(TL), sin(TL)); var N = Vector3(0, -sin(TL), cos(TL))
	for s in [1.0, -1.0]:
		var o = MeshInstance3D.new(); o.mesh = ho.mesh; o.transform = Transform3D(Basis(Vector3(s, 0, 0), U, N), Vector3.ZERO); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; hands.add_child(o)
		for i in ho.mesh.get_surface_count(): o.set_surface_override_material(i, by[ho.mesh.surface_get_material(i).resource_name])
		var am = ArrayMesh.new(); var ms = []
		for i in so.mesh.get_surface_count(): # рукав гнётся в локте: две кости
			var A = so.mesh.surface_get_arrays(i); var P = A[Mesh.ARRAY_VERTEX]; var J = PackedInt32Array(); var W = PackedFloat32Array(); J.resize(P.size() * 4); W.resize(P.size() * 4)
			for v in P.size(): var w = smoothstep(L1 - 0.055, L1 + 0.055, P[v].y); J[v * 4 + 1] = 1; W[v * 4] = 1 - w; W[v * 4 + 1] = w
			A[Mesh.ARRAY_BONES] = J; A[Mesh.ARRAY_WEIGHTS] = W; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); ms.append(by[so.mesh.surface_get_material(i).resource_name])
		var sk = Skeleton3D.new(); sk.add_bone("a"); sk.add_bone("b"); sk.set_bone_rest(1, Transform3D(Basis(), Vector3(0, L1, 0))); add_child(sk); var sn = Skin.new(); sn.add_bind(0, Transform3D()); sn.add_bind(1, Transform3D(Basis(), Vector3(0, -L1, 0)))
		var q = MeshInstance3D.new()
		q.mesh = am
		q.skin = sn
		q.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1500, 10000))
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sk.add_child(q)
		q.skeleton = NodePath("..")
		for i in ms.size():
			q.set_surface_override_material(i, ms[i])
		sk.visible = false; sl.append([sk, s])
	src.free()
	for i in g.cars.size(): old(i); glass(i)
func old(i): # прежние неподвижные дворники убраны (у части машин они висели сзади)
	var N = g.cars[i].N; var c = N.cab
	if c is MeshInstance3D and c.mesh != null and c.mesh.get_aabb().size.y < 0.4: g.cars[i].ms.erase(c); c.mesh = null
	elif i == 2 and c is MeshInstance3D: c.mesh = strip(c.mesh, func(v): return v.y > 1.305 and v.y < 1.356 and v.z > 0.775 and v.z < 0.83 and absf(v.x) < 0.56)
	var f = N.Far
	if f is MeshInstance3D and f.mesh != null and f.mesh.get_aabb().position.z < -3.6: f.mesh = strip(f.mesh, func(v): return v.z < -3.6)
static func strip(M, bad: Callable) -> ArrayMesh: # сетка без лишних треугольников
	var R := ArrayMesh.new()
	for s in M.get_surface_count():
		var A = M.surface_get_arrays(s); var V = A[0]; var I = A[Mesh.ARRAY_INDEX]; var F := PackedByteArray(); F.resize(V.size()); var n = 0
		for k in V.size():
			if bad.call(V[k]):
				F[k] = 1
				n += 1
		if n:
			var O := PackedInt32Array()
			for t in range(0, I.size(), 3):
				if not (F[I[t]] and F[I[t + 1]] and F[I[t + 2]]): O.append_array([I[t], I[t + 1], I[t + 2]])
			A[Mesh.ARRAY_INDEX] = O
		R.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); R.surface_set_material(s, M.surface_get_material(s))
	return R
func armless() -> Mesh: # тело без рук: руки рисуются отдельно
	var R = ArrayMesh.new(); var sk = g.hero.sk; var arm = {}
	for i in hm.skin.get_bind_count():
		var n = String(hm.skin.get_bind_name(i))
		if n == "":
			n = sk.get_bone_name(hm.skin.get_bind_bone(i))
		if n.begins_with("upperArm") or n.begins_with("foreArm") or n.begins_with("hand") or n.length() == 4 and n[0] == "f" and n[1] in "12345": arm[i] = true
	for s in full.get_surface_count():
		var A = full.surface_get_arrays(s); var J = A[Mesh.ARRAY_BONES]; var W = A[Mesh.ARRAY_WEIGHTS]; var I = A[Mesh.ARRAY_INDEX]; var n = A[Mesh.ARRAY_VERTEX].size(); var k = J.size() / n; var F = PackedByteArray(); F.resize(n)
		for v in n:
			var u = 0.0
			for b in k: u += W[v * k + b] if arm.has(J[v * k + b]) else 0.0
			F[v] = 1 if u > 0.5 else 0
		var O = PackedInt32Array()
		for t in range(0, I.size(), 3):
			if not (F[I[t]] and F[I[t + 1]] and F[I[t + 2]]):
				O.append_array([I[t], I[t + 1], I[t + 2]])
		if O.is_empty(): O = PackedInt32Array([0, 0, 0])
		A[Mesh.ARRAY_INDEX] = O; R.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if k == 8 else 0); R.surface_set_material(s, full.surface_get_material(s))
	return R
func glass(i): # где у машины лобовое стекло
	var c = g.cars[i]
	var cab = c.N.cab
	var T = []
	if cab == null:
		return
	for o in c.ms:
		if o.get_parent() != cab and o != cab and not String(o.name).begins_with("Body"): continue
		for s in o.mesh.get_surface_count():
			var mt = o.mesh.surface_get_material(s)
			if mt == null or mt.resource_name != "CarGlass":
				continue
			var A = o.mesh.surface_get_arrays(s); var P = A[0]; var I = A[Mesh.ARRAY_INDEX]
			for t in range(0, I.size(), 3):
				var a = P[I[t]] + o.position
				var b = P[I[t + 1]] + o.position
				var d = P[I[t + 2]] + o.position
				var n = (b - a).cross(d - a)
				if n.length() < 1e-9:
					continue
				n = n.normalized()
				if n.y < 0:
					n = -n
				if n.z < 0.22 or absf(n.x) > 0.75 or a.z + b.z + d.z < 0.45 or a.y + b.y + d.y < 2.4: continue
				T.append([a, b, d])
	if T.is_empty(): return
	var y0 = 9.0; var y1 = -9.0
	for t in T:
		for v in t:
			y0 = minf(y0, v.y)
			y1 = maxf(y1, v.y)
	for i2 in 40: # низ и верх стекла посередине
		if zat(T, 0, y0) > -8: break
		y0 += 0.006
	for i2 in 40:
		if maxf(zat(T, 0, y1), zat(T, -0.2, y1)) > -8: break
		y1 -= 0.006
	var za = zat(T, 0, y0); var zb = maxf(zat(T, 0, y1), zat(T, -0.2, y1)); var H = Vector2(y1 - y0, zb - za).length(); var hw = 0.0
	for t in T:
		for v in t:
			if v.y < y0 + 0.12:
				hw = maxf(hw, absf(v.x))
	var L = minf(0.70, H * 0.94); var x1 = clampf(hw * 0.66, 0.36, 0.56); var x2 = x1 - L - 0.05; pane[i] = Vector4(y0, za, L, x1); c.gw = 0.0; c.ga = 0.0
	var W = []
	var of = 0.045 if c.K.has("big") else 0.012 # у фуры стекло выгнуто сильнее
	for x in [x1, x2]:
		var p = Vector3(x, y0 + 0.012, zs(T, x, y0 + 0.012) + of); var q = Vector3(x, y0 + (y1 - y0) * 0.6, zs(T, x, y0 + (y1 - y0) * 0.6) + of); var ey = (q - p).normalized(); var zl = zs(T, x - 0.12, y0 + 0.02); var zr = zs(T, x + 0.12, y0 + 0.02); var ex = Vector3(0.24, 0, zr - zl).normalized(); var nn = ex.cross(ey).normalized(); ey = nn.cross(ex)
		var o = Node3D.new(); o.transform = Transform3D(Basis(ex, ey, nn), p); cab.add_child(o); var r = Node3D.new(); o.add_child(r); box(r, Vector3(L * 0.55, 0.014, 0.010), Vector3(L * 0.275, 0, 0.018)); box(r, Vector3(L * 0.9, 0.010, 0.012), Vector3(L * 0.55, 0, 0.004)); r.rotation.z = TH0; W.append(r)
	wipe[i] = W
	for o in c.ms: o.set_instance_shader_parameter("i_p", pane[i])
func zat(T, x, y) -> float:
	var z = -9.0
	for t in T:
		var u = t[0]
		var v = t[1]
		var w = t[2]
		var d = (v.y - w.y) * (u.x - w.x) + (w.x - v.x) * (u.y - w.y)
		if absf(d) < 1e-9:
			continue
		var k = ((v.y - w.y) * (x - w.x) + (w.x - v.x) * (y - w.y)) / d
		var l = ((w.y - u.y) * (x - w.x) + (u.x - w.x) * (y - w.y)) / d
		if k < -0.01 or l < -0.01 or 1 - k - l < -0.01:
			continue
		z = maxf(z, k * u.z + l * v.z + (1 - k - l) * w.z)
	return z
func zs(T, x, y) -> float: # край стекла у пола выше, ищем ближайшую точку
	for k in 30:
		var z = zat(T, x, y + k * 0.006)
		if z > -8: return z + k * 0.006 * 1.2
	return zat(T, 0, y)
func box(p, s, o): var m = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; m.mesh = b; m.position = o; var t = StandardMaterial3D.new(); t.albedo_color = Color("#0c0d0f"); t.roughness = 0.6; m.material_override = t; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(m)
func working() -> bool: return on or auto and (g.sm > 0.12 or g.cars[g.ci].ga > 0.26)
func toggle(): on = not working(); auto = on; g.play("ui", -10); g.hint("Дворники включены" if on else "Дворники выключены")
func step(dt):
	if g.mode != "drive" or not pane.has(g.ci): return
	var c = g.cars[g.ci]; var w = working(); var cy = TW + (0.15 if g.sm > 0.5 else 1.1); var o = ph
	c.gw = clampf(c.gw + dt * (g.sm / 16.0 if g.sm > 0.12 else (0.004 if g.flakes.visible and c.gw < 0.4 else 0.0) - absf(c.vf) * 0.0012), 0, 0.9); c.ga = clampf(c.ga + dt * (g.sm / 5.0 + (0.006 if g.flakes.visible else 0.0)), 0, 0.9)
	if w or ph > 0.0:
		ph += dt
		if ph >= cy:
			ph = fmod(ph, cy) if w else 0.0
		if ph < TW * 0.5 and o >= TW * 0.5 or o == 0.0 and ph > 0: g.play("soft1", -26, 1.5)
		if ph >= TW * 0.5 and ph < TW: c.ga = 0.0
	var k = 0.5 - 0.5 * cos(minf(ph, TW) / TW * TAU)
	for r in wipe[g.ci]:
		r.rotation.z = lerpf(TH0, TH1, k)
	wt -= dt; var up = w and ph > 0.0 and ph < TW * 0.5
	if wt < 0 or up or was_up:
		wt = 0.12; was_up = up; var ib = lerpf(TH0, TH1, k) if up else 0.0
		for q in c.ms:
			q.set_instance_shader_parameter("i_w", Vector2(c.gw, c.ga)); q.set_instance_shader_parameter("i_b", ib)
var was := false; var was_up := false
func inside(c, v): # в салоне снег остаётся только снаружи
	for o in c.ms: var n = String(o.name); o.set_instance_shader_parameter("i_in", 1.0 if v and not (n in ["Hood", "Trunk"] or n.begins_with("Wheel") or n.begins_with("Cal")) else 0.0)
var last = null
func pose():
	var v = g.mode == "drive" and g.view == 1; var c = g.cars[g.ci]
	if v != was:
		for q in g.hero.alt: q.visible = g.hero.ski == 1 and not v
	if v != was:
		was = v
		hm.mesh = bare if v else full
		hands.visible = v
		last = c
		inside(c, v)
		for q in sl:
			q[0].visible = v
	if g.hero.ski == 0: hm.visible = not (v and (g.vw.v("z") < -0.04 or g.vw.hood())) # далеко назад: чтобы не смотреть изнутри головы
	hands.visible = v and not g.vw.hood(); for q in sl: q[0].visible = hands.visible
	if not v: return
	var W = c.N.SteeringWheel
	if W == null:
		return
	var ax = Vector3(0, sin(TL), -cos(TL)); var U = Vector3(0, cos(TL), sin(TL)); var N = Vector3(0, -sin(TL), cos(TL)); var sk = g.hero.sk; var up = c.o.global_transform.basis.orthonormalized(); var B = c.N.cab.global_transform * Transform3D(Basis(), W.position); var spin = false; var gp_ = int(g.opt("grip", 0)); var ga_ = g.gbx.vis(c); var da = ga_ - la; la = ga_; var dt = g.dt_
	if absf(da) > 2.0: da = 0.0; hr = [0.0, 0.0]
	for i in 2: # рука едет с рулём, потом перехватывает
		var o = hands.get_child(i); var s = sl[i][1]; var r = rg[i]
		if not spin: # верхняя рука поднимается до 25°, нижняя до 45°, дальше обод скользит в ладони
			r = null; rg[i] = null; var hl_ = 0.42 if s * ga_ < 0 else 0.80; hr[i] = hl_ * tanh(ga_ / hl_); pl_ = lerpf(pl_, clampf(absf(da) / maxf(dt, 0.001) * (1.0 - 1.0 / pow(cosh(ga_ / hl_), 2)) / 5.0, 0, 1), 1 - exp(-dt * 7))
		if not spin: pass
		elif r != null:
			r.t += dt / 0.14; hr[i] = lerpf(r.a, r.b, smoothstep(0, 1, r.t))
			if r.t >= 1.0: hr[i] = r.b; rg[i] = null
		else:
			hr[i] = clampf(hr[i] + da, -1.35, 1.35)
			if absf(ga_) < 0.9: hr[i] = move_toward(hr[i], ga_, dt * 2.6)
			elif absf(hr[i]) > (0.80 if s * hr[i] > 0 else 0.45) and (rg[1 - i] == null or rg[1 - i].t > 0.7) and g.gbx.w < 0.05 and signf(da) == signf(hr[i]): rg[i] = {"a": hr[i], "b": -0.85 * signf(hr[i]), "t": 0.0}
		var li = sin(PI * clampf(r.t, 0, 1)) * 0.055 if r != null else pl_ * 0.012
		var T: Transform3D = B * Transform3D(Basis(ax, hr[i] + ([0.0, 0.88, 0.0][gp_] * s)), ax * li) * Transform3D(Basis(Vector3(s, 0, 0), U, N), Vector3.ZERO)
		if s < 0 and gp_ == 2 and g.gbx.w < 1.0: # правая лежит на рычаге
			if g.gbx.act == null: hold_(c, up)
			T = reach(T, c, 1.0, up)
		elif s < 0 and g.gbx.w > 0.0: T = reach(T, c, smoothstep(0, 1, g.gbx.w), up)
		o.global_transform = T; var q = sl[i]; var n = "L" if s > 0 else "R"; var P = func(b): return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b + n)).origin
		var A0 = P.call("upperArm"); var b0 = P.call("foreArm"); var h0 = P.call("hand"); var e = T * GW; var A = A0.distance_to(b0); var E = b0.distance_to(h0); var ac = e - A0; var d = ac.length(); var k = maxf(1, d / ((A + E) * 0.985)); A *= k; E *= k; ac = ac.normalized()
		var pl = -up.y + up.x * s * 0.55; pl = (pl - ac * pl.dot(ac)).normalized(); var ca = clampf((A * A + d * d - E * E) / (2 * A * d), -1, 1); var el = A0 + ac * A * ca + pl * A * sqrt(maxf(0, 1 - ca * ca)); var z = ac.cross(pl).normalized()
		q[0].set_bone_pose(0, seg(A0, el, z, A / L1)); q[0].set_bone_pose(1, seg(el, e, z, E / L2))
var pl_ := 0.0; var hr := [0.0, 0.0]; var rg := [null, null]; var la := 0.0; var rt_ := Transform3D()
func reach(T: Transform3D, c, w, up: Basis) -> Transform3D: # правая рука тянется к рычагу или ручке радио
	var G = g.gbx; var a = G.act
	if a != null:
		var kn = a.k == "knob"; var p = G.knob(g.ci) if not kn else a.n.global_position; var r = Basis.from_euler(HK if kn else HL)
		if kn: r = r * Basis(Vector3.BACK, a.tw * sin(clampf((a.t - 0.24) / 0.22, 0, 1) * PI) * 0.6)
		var b = r * Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)); rt_ = up_(up).affine_inverse() * Transform3D(up * b, p - up * (b * (GK if kn else GP)))
	var D := up_(up) * rt_; var q = T.basis * Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)); var q2 = D.basis * Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
	var m = Basis(q.orthonormalized().get_rotation_quaternion().slerp(q2.orthonormalized().get_rotation_quaternion(), w)) * Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)); var o0 = T * GP; var o1 = D * GP; var o2 = o0.lerp(o1, w) + up.y * sin(w * PI) * 0.035 - up.z * sin(w * PI) * 0.05
	return Transform3D(m, o2 - m * GP)
func hold_(_c, up: Basis):
	var r = Basis.from_euler(HL) * Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)); rt_ = up_(up).affine_inverse() * Transform3D(up * r, g.gbx.knob(g.ci) - up * (r * GP))
func up_(u: Basis) -> Transform3D: return Transform3D(u, g.cars[g.ci].N.cab.global_position)
var HL := Vector3(-0.35, 0.10, -1.15); var HK := Vector3(-0.2, 0.0, -0.9); var GP := Vector3(0.19, 0, 0); var GK := Vector3(0.18, 0, 0.055)
func seg(o, t, z, k) -> Transform3D: var y = (t - o).normalized(); var zz = (z - y * y.dot(z)).normalized(); return Transform3D(Basis(y.cross(zz), y * k, zz), o)
