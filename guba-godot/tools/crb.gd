extends SceneTree
# толпа для концерта: позы людей запекаются в обычные сетки
const MO = preload("res://mo.gd")
func _init(): go.call_deferred()
func go():
	var rig = load("res://rig.gd"); var J := []; var f := FileAccess.open("/home/claude/crowd/c.bin", FileAccess.WRITE)
	for k in 4:
		var o := Node3D.new(); root.add_child(o); var b = load("res://ped/ped%d.glb" % k).instantiate(); o.add_child(b); var sk = b.find_children("*", "Skeleton3D", true, false)[0]; var me = b.find_children("*", "MeshInstance3D", true, false)[0]
		var ap := AnimationPlayer.new(); sk.get_parent().add_child(ap); ap.root_node = NodePath(".."); var l := AnimationLibrary.new(); l.add_animation("S", MO.anim("Shift", sk, String(sk.name), 1.0, 7.0)); ap.add_animation_library("", l)
		for v in 3:
			ap.play("S"); ap.seek(0.4 + v * 0.7, true); ap.advance(0.0); await process_frame
			var r = rig.new(); r.setup(o, sk)
			if v == 0: r.arm("R", Vector3(-0.30, 2.02, 0.16)); r.arm("L", Vector3(0.30, 1.98, 0.20))
			elif v == 1: r.arm("R", Vector3(-0.24, 2.06, 0.22)); r.arm("L", Vector3(0.20, 1.18, 0.30))
			else: r.arm("R", Vector3(-0.05, 1.62, 0.36)); r.arm("L", Vector3(0.05, 1.60, 0.36))
			for s in me.mesh.get_surface_count():
				var A = me.mesh.surface_get_arrays(s); var V = A[0]; var N = A[1]; var C = A[Mesh.ARRAY_COLOR]; var U = A[Mesh.ARRAY_TEX_UV]; var B = A[Mesh.ARRAY_BONES]; var W = A[Mesh.ARRAY_WEIGHTS]; var n = V.size(); var w = B.size() / n; var X := []
				for i in me.skin.get_bind_count():
					var bi = me.skin.get_bind_bone(i)
					if bi < 0: bi = sk.find_bone(me.skin.get_bind_name(i))
					X.append(o.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(bi) * me.skin.get_bind_pose(i))
				var P := PackedVector3Array(); var Q := PackedVector3Array()
				for i in n:
					var p := Vector3.ZERO; var q := Vector3.ZERO
					for j in w:
						var g = W[i * w + j]
						if g > 0: p += X[B[i * w + j]] * V[i] * g; q += X[B[i * w + j]].basis * N[i] * g
					P.append(p); Q.append(q.normalized())
				J.append({"k": k, "v": v, "s": s, "n": n, "ni": A[Mesh.ARRAY_INDEX].size(), "o": f.get_position()}); f.store_buffer(P.to_byte_array()); f.store_buffer(Q.to_byte_array()); f.store_buffer(U.to_byte_array()); f.store_buffer(C.to_byte_array()); f.store_buffer(A[Mesh.ARRAY_INDEX].to_byte_array())
	f.close(); var h := FileAccess.open("/home/claude/crowd/c.json", FileAccess.WRITE); h.store_string(JSON.stringify(J)); h.close(); print("ok ", J.size()); quit()
