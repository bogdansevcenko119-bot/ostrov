extends Node3D
# герой: движения смешиваются по скорости, шаги идут в одной фазе
var sk: Skeleton3D; var A := {}; var W := {}; var U := {}; var one = null; var ph := 0.0; var at := 0.0; var stepped := false
var np: int; var P := []; var Q := []
func setup():
	var m = preload("res://hero.glb").instantiate(); add_child(m); sk = m.find_children("*", "Skeleton3D")[0]; var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer")[0]; ap.active = false
	for o in m.find_children("*", "MeshInstance3D"): o.extra_cull_margin = 2.0
	for n in ap.get_animation_list():
		var a := ap.get_animation(n); var L := []
		for t in a.get_track_count():
			var b = sk.find_bone(String(a.track_get_path(t)).get_slice(":", 1)); var ty = a.track_get_type(t)
			if b < 0 or ty == Animation.TYPE_SCALE_3D: continue
			if ty == Animation.TYPE_POSITION_3D and n in ["Jump", "JumpUp", "Leap"]: continue
			L.append([t, b, ty == Animation.TYPE_ROTATION_3D])
		A[n] = {"a": a, "L": L, "t": 0.0, "len": a.length}; U[n] = 0.0
	np = sk.get_bone_count(); P.resize(np); Q.resize(np)
func shot(n, dur := 0.0, back := false, hold := false): one = {"n": n, "t": 0.0, "dur": dur if dur > 0 else A[n].len, "back": back, "hold": hold}
func tick(dt, mode, sp, air, leap, wheel):
	for n in U: W[n] = 0.0
	stepped = false
	if mode == "drive":
		var k = clampf(wheel, -1, 1); W["Drive"] = 1 - absf(k); W["DriveR" if k > 0 else "DriveL"] = absf(k)
	elif air and mode == "foot":
		at += dt; var n = "Leap" if leap else "JumpUp"; A[n].t = clampf(at / 0.70, 0, 0.98) * A[n].len; W[n] = 1.0
	elif one:
		one.t += dt; var k = clampf(one.t / one.dur, 0, 0.999); A[one.n].t = (0.999 - k if one.back else k) * A[one.n].len; W[one.n] = 1.0
		if one.t >= one.dur and not one.hold: one = null
	else:
		var w = clampf(sp / 1.6, 0, 1); var q = clampf((sp - 1.6) / 2.4, 0, 1); var z = clampf((sp - 4) / 2.4, 0, 1); var o = ph
		W["Idle"] = 1 - w; W["Walk"] = w * (1 - q); W["Run"] = w * q * (1 - z); W["Sprint"] = w * q * z
		ph = fmod(ph + dt * sp / ((1.56 + 1.24 * q + 0.61 * z) * maxf(0.55, w)), 1.0)
		for n in ["Walk", "Run", "Sprint"]: A[n].t = ph * A[n].len
		stepped = sp > 0.8 and (ph < o or (o < 0.5 and ph >= 0.5))
	for n in ["Idle", "Drive"]: A[n].t = fmod(A[n].t + dt, A[n].len)
	var r = 1 - exp(-dt * ((20.0 if air else 13.0) if mode == "foot" else 16.0)); var S = 0.0; var first := true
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
