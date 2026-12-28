extends Node3D
# герой: движения смешиваются по скорости, шаги идут в одной фазе
var sk: Skeleton3D; var A := {}; var W := {}; var U := {}; var one = null; var ph := 0.0; var at := 0.0; var stepped := false
var np: int; var P := []; var Q := []
const MO = preload("res://mo.gd")
var acc := 0.0; var lean := 0.0; var guard := 0.0; var pre := 0.0; var jn := "JumpS"; var land := 0.0; var T0 := 0.63; var g = null; var fy := [0.0, 0.0]; var hd := 0.0
func put(n, a):
	var L := []
	for t in a.get_track_count():
		var b = sk.find_bone(String(a.track_get_path(t)).get_slice(":", 1)); var ty = a.track_get_type(t)
		if b < 0 or ty == Animation.TYPE_SCALE_3D: continue
		if ty == Animation.TYPE_POSITION_3D and n == "Leap": continue
		L.append([t, b, ty == Animation.TYPE_ROTATION_3D])
	A[n] = {"a": a, "L": L, "t": 0.0, "len": a.length}; U[n] = 0.0
func setup():
	var m = preload("res://hero.glb").instantiate(); add_child(m); sk = m.find_children("*", "Skeleton3D")[0]; var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer")[0]; ap.active = false
	for o in m.find_children("*", "MeshInstance3D"): o.extra_cull_margin = 2.0
	for n in ap.get_animation_list():
		if not n in ["PunchR", "PunchL", "JumpUp", "Jump", "Land", "Walk", "Run", "Sprint"]: put(n, ap.get_animation(n))
	for n in ["Walk", "Run", "Sprint", "JumpF", "JumpS", "Fight", "Jab", "Cross", "Three", "Hook", "Kick", "HitA", "HitB", "HitC", "Fall", "GetUp", "Roll", "Pick"]: put(n, MO.anim(n, sk))
	np = sk.get_bone_count(); P.resize(np); Q.resize(np)
func shot(n, dur := 0.0, back := false, hold := false): one = {"n": n, "t": 0.0, "dur": dur if dur > 0 else A[n].len, "back": back, "hold": hold}
var legs := 0.0; var rev := false; var drop := 0.0; var isair := false
func air_() -> bool: return isair
func snap(n): for k in U: U[k] = 1.0 if k == n else 0.0
func tick(dt, mode, sp, air, leap, wheel):
	for n in U: W[n] = 0.0
	stepped = false; isair = air and mode == "foot"
	if mode == "drive":
		var k = clampf(wheel, -1, 1); W["Drive"] = 1 - absf(k); W["DriveR" if k > 0 else "DriveL"] = absf(k)
	elif air and mode == "foot":
		at += dt; var n = "Leap" if leap else jn; var c = clampf(at / T0, 0, 1)
		if leap: A[n].t = clampf(c, 0, 0.98) * A[n].len
		else: var m = MO.info(jn); A[n].t = lerpf(m.off, m.land, c) * A[n].len
		W[n] = 1.0
	elif pre > 0 and mode == "foot": # присел перед прыжком
		var m = MO.info(jn); A[jn].t = lerpf(maxf(0, m.off - 0.07), m.off, 1 - pre / 0.11) * A[jn].len; W[jn] = 1.0
	elif one:
		one.t += dt; var k = clampf(one.t / one.dur, 0, 0.999); A[one.n].t = (0.999 - k if one.back else k) * A[one.n].len; W[one.n] = 1.0
		if one.t >= one.dur and not one.hold: one = null
	elif land > 0 and sp < 1.6 and mode == "foot": # приземление гасится ногами
		land -= dt; var m = MO.info(jn); A[jn].t = lerpf(m.land, 0.98, 1 - land / 0.42) * A[jn].len; W[jn] = 1.0
	else:
		var w = clampf(sp / 1.25, 0, 1); var q = smoothstep(1.7, 3.3, sp); var z = smoothstep(4.0, 5.9, sp); var o = ph; land = 0.0
		var i = "Fight" if guard > 0 and mode == "foot" and (g == null or g.gun.eq == "" and drop < 0.02) else "Idle"; W[i] = 1 - w; W["Walk"] = w * (1 - q); W["Run"] = w * q * (1 - z); W["Sprint"] = w * q * z
		ph = fposmod(ph + (-dt if rev else dt) * sp / lerpf(lerpf(1.52 * lerpf(0.62, 1.0, w), 2.70, q), 3.56, z), 1.0)
		for n in ["Walk", "Run", "Sprint"]: A[n].t = ph * A[n].len
		stepped = sp > 0.6 and (absf(ph - o) > 0.5 or (o < 0.5) != (ph < 0.5))
	for n in ["Idle", "Drive", "Fight"]: A[n].t = fmod(A[n].t + dt, A[n].len)
	var r = 1 - exp(-dt * ((24.0 if air or one and one.get("q", 0) or pre > 0 else 11.0) if mode == "foot" else 16.0)); var S = 0.0; var first := true
	for n in U:
		U[n] += (W[n] - U[n]) * r
		if U[n] < 0.004: U[n] = 0.0
	for n in U:
		var u = U[n]
		if u <= 0: continue
		S += u; var k = u / S; var e = A[n]; var a: Animation = e.a; var t = e.t
		for q in e.L:
			var b = q[1]
			if q[2]:
				var v = a.rotation_track_interpolate(q[0], t); Q[b] = v if first or Q[b] == null else (Q[b] as Quaternion).slerp(v, k)
			else:
				var v = a.position_track_interpolate(q[0], t); P[b] = v if first or P[b] == null else (P[b] as Vector3).lerp(v, k)
		first = false
	for b in np:
		if Q[b] != null: sk.set_bone_pose_rotation(b, Q[b])
		if P[b] != null: sk.set_bone_pose_position(b, P[b])
	if mode == "foot" and not air and g != null: body_(dt, sp)
# наклон при разгоне и повороте головы, ступни ложатся на склон и бордюр
func body_(dt, sp):
	drop = g.gun.cr * 0.36
	if absf(legs) > 0.01: # ноги идут вбок, корпус смотрит в прицел
		bend("hips", Vector3.UP, legs); bend("spine", Vector3.UP, -legs * 0.6); bend("chest", Vector3.UP, -legs * 0.4)
	if one != null and one.n in ["Roll", "Pick"]: return
	lean += (clampf(acc * 0.022, -0.13, 0.17) - lean) * (1 - exp(-dt * 7)); hd += (clampf(wrapf(g.yaw + PI - rotation.y, -PI, PI), -0.9, 0.9) * (0.45 if one == null and guard <= 0 else 0.0) - hd) * (1 - exp(-dt * 4))
	if absf(lean) > 0.004: bend("spine", Vector3.RIGHT, lean)
	if absf(hd) > 0.01: bend("neck", Vector3.UP, hd * 0.5); bend("head", Vector3.UP, hd * 0.5)
	if g.w.room != null and drop < 0.01 or one != null and one.n in ["Fall", "GetUp"] or g.fun.on != "": return
	var F := []; var lo := 0.0
	for i in 2:
		var s = "L" if i == 0 else "R"; var p = pos("foot" + s); var t = pos("toe" + s); var q = global_transform * ((p + t) / 2); var d = clampf(g.w.floor_at(q.x, q.z) - global_position.y, -0.34, 0.34); fy[i] += (d - fy[i]) * (1 - exp(-dt * 20)); F.append(p); lo = minf(lo, fy[i])
	if absf(fy[0]) < 0.012 and absf(fy[1]) < 0.012 and drop < 0.004: return
	var R := [rot("footL"), rot("footR")]; low(-lo + drop, drop * 0.25)
	if drop > 0.004: bend("spine", Vector3.RIGHT, drop * 0.75); bend("chest", Vector3.RIGHT, drop * 0.35); bend("neck", Vector3.RIGHT, -drop * 0.6); bend("head", Vector3.RIGHT, -drop * 0.4)
	for i in 2: var s = "L" if i == 0 else "R"; ik("thigh" + s, "shin" + s, "foot" + s, F[i] + Vector3(0, fy[i], 0), Vector3(0, 0.1, 1)); keep("foot" + s, R[i])
# руки и ноги тянутся к точке (координаты героя)
func bn(n): return sk.find_bone(n)
func xf() -> Transform3D: return global_transform.affine_inverse() * sk.global_transform
func at_(b: int, tr: Transform3D, r: Basis):
	var p = sk.get_bone_parent(b); var pg = sk.get_bone_global_pose(p).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(b, pg.inverse() * r.get_rotation_quaternion())
func ik(U: String, F: String, E: String, t: Vector3, pole: Vector3):
	var X := xf(); var I := X.affine_inverse(); var q := I * t; var pl := (I.basis * pole).normalized(); var u = bn(U); var f = bn(F); var e = bn(E)
	var gu := sk.get_bone_global_pose(u); var a := gu.origin; var b := sk.get_bone_global_pose(f).origin; var c := sk.get_bone_global_pose(e).origin; var l1 := a.distance_to(b); var l2 := b.distance_to(c); var v := q - a; var d := clampf(v.length(), absf(l1 - l2) * 1.02, (l1 + l2) * 0.999); var n := v.normalized()
	var ca := clampf((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1); var pp := (pl - n * pl.dot(n)).normalized(); var k := a + n * l1 * ca + pp * l1 * sqrt(1 - ca * ca)
	at_(u, gu, Basis(Quaternion((b - a).normalized(), (k - a).normalized())) * gu.basis.orthonormalized())
	var gf := sk.get_bone_global_pose(f); c = sk.get_bone_global_pose(e).origin; at_(f, gf, Basis(Quaternion((c - gf.origin).normalized(), (a + n * d - gf.origin).normalized())) * gf.basis.orthonormalized())
func bend(B: String, ax: Vector3, a: float):
	var b = bn(B); var g := sk.get_bone_global_pose(b); at_(b, g, Basis((xf().basis.inverse() * ax).normalized(), a) * g.basis.orthonormalized())
func keep(B: String, q: Quaternion): # стопа держит заданный поворот
	var b = bn(B); at_(b, Transform3D(), Basis(xf().basis.get_rotation_quaternion().inverse() * q))
func rot(B: String) -> Quaternion: return xf().basis.get_rotation_quaternion() * sk.get_bone_global_pose(bn(B)).basis.get_rotation_quaternion()
func pos(B: String) -> Vector3: return xf() * sk.get_bone_global_pose(bn(B)).origin
func low(c, back := 0.0): var b = bn("hips"); var s = sk.global_transform.basis.get_scale().x; sk.set_bone_pose_position(b, sk.get_bone_pose_position(b) + (sk.get_bone_global_pose(sk.get_bone_parent(b)).affine_inverse().basis if sk.get_bone_parent(b) >= 0 else Basis()) * (xf().basis.inverse() * Vector3(0, -c, -back)))

# второй персонаж: другая внешность на тех же костях
var ski := 0; var alt := []
func skin(i):
	ski = i; var base = find_child("WinterHeroMesh", true, false)
	if i == 1 and alt.is_empty():
		var s = load("res://danubiy.glb").instantiate()
		for o in s.find_children("*", "MeshInstance3D", true, false): var q := MeshInstance3D.new(); q.mesh = o.mesh; q.skin = o.skin; q.extra_cull_margin = 2.0; sk.add_child(q); q.skeleton = NodePath(".."); alt.append(q)
		s.free()
	base.visible = i == 0
	for q in alt: q.visible = i == 1
