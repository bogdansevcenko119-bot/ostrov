extends Node3D
# касания: дверь, капот и багажник открываются пальцем; багажник возит вещи
const RU := {"Hood": "капот", "Trunk": "багажник", "DoorFL": "дверь", "DoorFR": "дверь", "DoorRL": "дверь", "DoorRR": "дверь"}
var g; var S; var box := {}; var pn := 0; var tk := {}; var told := false
func setup(m):
	g = m; S = g.S
	for i in g.cars.size():
		var c = g.cars[i]; var D := {}
		for k in c.K.open:
			if c.N.get(k) == null: continue
			var a = null
			for o in [c.N[k]] + c.N[k].find_children("*", "MeshInstance3D", true, false):
				if o is MeshInstance3D and o.mesh != null: var b = (c.N[k].global_transform.affine_inverse() * o.global_transform) * o.mesh.get_aabb(); a = b if a == null else a.merge(b)
			if a != null: D[k] = a
			if not c.op.has(k): c.op[k] = Vector2.ZERO
		box[i] = D; var t := Node3D.new(); c.N.cab.add_child(t); t.position = Vector3(0, 0.88 if i == 2 else 0.92 if i == 6 else 0.69, -1.45 if i in [2, 6] else -1.95); tk[i] = t; load_(i)
func ray(p) -> Array: return [g.cam.project_ray_origin(p), g.cam.project_ray_normal(p)]
func find(p) -> Variant: # какая деталь под пальцем
	if g.mode != "foot" or g.w.room != null: return null
	var r = ray(p); var b = null; var bd := 1e9
	for i in g.cars.size():
		var c = g.cars[i]; if c.o.position.distance_to(g.hero.position) > 5.0: continue
		for k in box[i]:
			var I = c.N[k].global_transform.affine_inverse(); var h = box[i][k].grow(0.04).intersects_ray(I * r[0], (I.basis * r[1]).normalized())
			if h != null: var d = (c.N[k].global_transform * h).distance_to(r[0]); if d < bd: bd = d; b = [i, k]
	return b
func tap(p):
	if g.mode == "drive" and g.view == 1:
		if not g.rad.tap(ray(p)): g.scr.tap(ray(p))
		return
	if g.mode != "foot": return
	var b = find(p)
	if b != null: toggle(b[0], b[1]); return
	var r = ray(p); var V = g.ext.V # дверь дома на колёсах
	if V["in"] == 0 and g.w.room == null and Vector2(V.x - g.hero.position.x, V.z - g.hero.position.z).length() < 5.5:
		var I = g.ext.vo.global_transform.affine_inverse(); if AABB(Vector3(-1.35, 0.4, 0.55), Vector3(0.35, 2.0, 1.0)).intersects_ray(I * r[0], (I.basis * r[1]).normalized()) != null: g.ext.van_go(1)
func toggle(i, k): g.hd.part(i, k)
func punch(): g.fig.attack()
# ---------- багажник
func load_(i):
	for q in tk[i].get_children(): q.queue_free()
	if not S.d.has("tr"): S.d.tr = {}
	if not S.d.tr.has(str(i)): S.d.tr[str(i)] = []
	var L = S.d.tr[str(i)]
	for n in mini(L.size(), 6):
		var t = g.izm.D.KT[L[n]]; var o := MeshInstance3D.new(); o.mesh = g.izm.mesh("K_" + t.m) if t.has("m") else g.izm.mesh("K_Gift"); var b = o.mesh.get_aabb(); var k = 0.34 / maxf(b.size.x, maxf(b.size.y, b.size.z)); o.scale = Vector3.ONE * k; o.position = Vector3(-0.42 + 0.40 * (n % 3), -b.position.y * k, 0.14 - 0.32 * (n / 3)); o.rotation.y = n * 1.7; tk[i].add_child(o)
		if L[n] in ["tw", "ts"]: o.scale = Vector3.ONE * 0.62; o.rotation.y = 0.0; o.position = Vector3(0.24 - 0.48 * (n % 2), 0.145 * (n / 2), 0.0)
	if S.d.get("tl", {}).get("kit", 0) and int(S.d.get("ktc", 0)) == i and typeof(S.d.get("kst", "car")) == TYPE_STRING and S.d.get("kst", "car") == "car": # чемодан с инструментами
		for q in [[Vector3(0.46, 0.15, 0.32), Vector3(0, 0.08, 0), "#17191c"], [Vector3(0.47, 0.03, 0.33), Vector3(0, 0.10, 0), "#f07a12"], [Vector3(0.16, 0.03, 0.03), Vector3(0, 0.17, 0), "#f07a12"]]: var o := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = q[0]; o.mesh = m; o.position = q[1] + Vector3(0.40, 0, -0.18); var t := StandardMaterial3D.new(); t.albedo_color = Color(q[2]); t.roughness = 0.5; o.material_override = t; tk[i].add_child(o)
func acts() -> Array:
	var a := []; if g.mode != "foot" or g.w.room != null: return a
	for i in g.cars.size():
		var c = g.cars[i]; if c.op.get("Trunk", Vector2.ZERO).x < 0.7: continue
		var l = (g.hero.position - c.o.position).rotated(Vector3.UP, -c.o.rotation.y); if Vector2(l.x, l.z + 2.9).length() > 1.7: continue
		var L = S.d.tr[str(i)]; var K = g.izm.D.KT
		var nn := 0
		for k in S.d.inv: if K.has(k) and k != "rack" and L.size() < 6 and nn < 3: nn += 1; a.append(["В багажник: " + K[k].n, func(): g.izm.inv(k, -1); L.append(k); load_(i); S.save(); g.hd.grab("R", tk[i], Vector3(0, 0.1, 0), 0.35, 0.2, 0.3); g.play("soft0", -6), 1])
		if L.size(): a.append(["Достать: " + K[L[-1]].n, func(): g.izm.inv(L.pop_back(), 1); load_(i); S.save(); g.hd.grab("R", tk[i], Vector3(0, 0.1, 0), 0.35, 0.2, 0.3); g.play("soft0", -6), 0])
		if g.hd.own() and g.hd.inhand(): a.append(["Положить чемодан в багажник", func(): g.hd.trunk(i, false), 1])
		elif g.hd.own() and typeof(g.hd.st()) == TYPE_STRING and int(S.d.get("ktc", 0)) == i: a.append(["Взять чемодан", func(): g.hd.trunk(i, true), 1])
		break
	return a
