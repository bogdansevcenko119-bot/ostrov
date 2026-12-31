extends RefCounted
# руки, корпус и ноги любого персонажа тянутся к точкам (координаты персонажа): танец на концерте
var o: Node3D; var sk: Skeleton3D
func setup(a, b): o = a; sk = b
func bn(n): return sk.find_bone(n)
func xf() -> Transform3D: return o.global_transform.affine_inverse() * sk.global_transform
func at_(b: int, r: Basis):
	var p = sk.get_bone_parent(b); var pg = sk.get_bone_global_pose(p).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(b, pg.inverse() * r.get_rotation_quaternion())
func ik(U: String, F: String, E: String, t: Vector3, pole: Vector3):
	var X := xf(); var I := X.affine_inverse(); var q := I * t; var pl := (I.basis * pole).normalized(); var u = bn(U); var f = bn(F); var e = bn(E)
	var gu := sk.get_bone_global_pose(u); var a := gu.origin; var b := sk.get_bone_global_pose(f).origin; var c := sk.get_bone_global_pose(e).origin; var l1 := a.distance_to(b); var l2 := b.distance_to(c); var v := q - a; var d := clampf(v.length(), absf(l1 - l2) * 1.02, (l1 + l2) * 0.999); var n := v.normalized()
	var ca := clampf((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1); var pp := (pl - n * pl.dot(n)).normalized(); var k := a + n * l1 * ca + pp * l1 * sqrt(1 - ca * ca)
	at_(u, Basis(Quaternion((b - a).normalized(), (k - a).normalized())) * gu.basis.orthonormalized())
	var gf := sk.get_bone_global_pose(f); c = sk.get_bone_global_pose(e).origin; at_(f, Basis(Quaternion((c - gf.origin).normalized(), (a + n * d - gf.origin).normalized())) * gf.basis.orthonormalized())
func arm(s: String, t: Vector3): ik("upperArm" + s, "foreArm" + s, "hand" + s, t, Vector3(0.7 if s == "L" else -0.7, -0.6, -0.4))
func leg(s: String, t: Vector3): ik("thigh" + s, "shin" + s, "foot" + s, t, Vector3(0.12 if s == "L" else -0.12, 0, 1))
func pos(B: String) -> Vector3: return xf() * sk.get_bone_global_pose(bn(B)).origin
func bend(B: String, ax: Vector3, a: float):
	var b = bn(B); at_(b, Basis((xf().basis.inverse() * ax).normalized(), a) * sk.get_bone_global_pose(b).basis.orthonormalized())
func move(d: Vector3): # сдвиг таза
	var b = bn("hips"); var p = sk.get_bone_parent(b); var B0 = sk.get_bone_global_pose(p).affine_inverse().basis if p >= 0 else Basis(); sk.set_bone_pose_position(b, sk.get_bone_pose_position(b) + B0 * (xf().basis.inverse() * d))
