extends RefCounted
# движения с настоящего захвата: шаг, бег, прыжки, бой, прохожие
static var I := {}; static var B: PackedByteArray
static func info(n) -> Dictionary:
	if I.is_empty(): I = JSON.parse_string(FileAccess.get_file_as_string("res://data/mo.json")); B = FileAccess.get_file_as_bytes("res://data/mo.bin")
	return I[n]
static func anim(n, sk: Skeleton3D, pre := "", hy := 1.0, arm := 0.0) -> Animation:
	var c = info(n); var a := Animation.new(); a.length = c.dur; a.loop_mode = Animation.LOOP_LINEAR if c.loop else Animation.LOOP_NONE; var N = int(c.n); var o = int(c.o)
	for i in c.b.size():
		var k = 1 if c.s[i] else N
		if sk.find_bone(c.b[i]) < 0: o += k * 8; continue
		var t = a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(t, "%s:%s" % [pre, c.b[i]])
		var fix := Quaternion(Vector3.BACK, deg_to_rad(-arm if c.b[i] == "upperArmL" else arm)) if arm != 0 and c.b[i].begins_with("upperArm") else Quaternion.IDENTITY
		for f in k: a.rotation_track_insert_key(t, c.dur * f / (N - 1), fix * Quaternion(B.decode_s16(o), B.decode_s16(o + 2), B.decode_s16(o + 4), B.decode_s16(o + 6)).normalized()); o += 8
	var t = a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(t, "%s:hips" % pre); o = int(c.po)
	for f in N: a.position_track_insert_key(t, c.dur * f / (N - 1), Vector3(B.decode_s16(o), B.decode_s16(o + 2), B.decode_s16(o + 4)) / 8000.0 * hy); o += 6
	return a
