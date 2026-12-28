extends RefCounted
# навигатор: дорога до метки по улицам, повороты и прибытие
var g; var A := AStar2D.new(); var way := PackedVector2Array(); var tgt = null; var L := 0.0; var txt := ""; var turn := 0; var td := 0.0; var t := 0.0; var beam: MeshInstance3D; var bm: StandardMaterial3D; var name := ""
func setup(m):
	g = m; var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/nav.json"))
	for i in d.p.size(): A.add_point(i, Vector2(d.p[i][0], d.p[i][1]))
	for e in d.e: A.connect_points(int(e[0]), int(e[1]))
	beam = MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 1.5; c.bottom_radius = 1.5; c.height = 1.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 28; c.rings = 1; beam.mesh = c
	var s := Shader.new(); s.code = "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled; void fragment(){ ALBEDO = vec3(0.10, 0.42, 1.0) * pow(UV.y * 2.0, 2.0) * (0.75 + 0.25 * sin(TIME * 3.0)); }"
	var mt := ShaderMaterial.new(); mt.shader = s; beam.material_override = mt; beam.scale = Vector3(1, 7, 1); beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; beam.visible = false; m.add_child(beam)
func snap(p: Vector2) -> int: return A.get_closest_point(p)
func build(a: Vector2, b: Vector2) -> PackedVector2Array:
	var o := PackedVector2Array()
	o.append(a)
	if a.distance_to(b) > 28:
		var P = A.get_point_path(snap(a), snap(b)); var i0 = 0
		if P.size() > 1 and (P[1] - P[0]).dot(a - P[0]) > 0: i0 = 1
		var n = P.size()
		if n > 2 and (P[n - 2] - P[n - 1]).dot(b - P[n - 1]) > 0:
			n -= 1
		for i in range(i0, n): o.append(P[i])
	o.append(b); return o
func go(p, nm := ""): tgt = p; name = nm; t = 0.0; way = PackedVector2Array() # выбрать место
func step(dt):
	var w = g.menu.way
	if w != tgt:
		go(w, g.menu.pick[0] if g.menu.pick != null else "Метка")
	if tgt == null: beam.visible = false; txt = ""; return
	var f = g.focus()
	var p = Vector2(f.x, f.z)
	beam.visible = g.w.room == null and p.distance_to(tgt) < 320
	if beam.visible:
		beam.position = Vector3(tgt.x, g.w.floor_at(tgt.x, tgt.y) + 3.5, tgt.y)
	if p.distance_to(tgt) < (13.0 if g.mode == "drive" else 6.0) and g.w.room == null: g.hint("Приехали: " + name if name != "Метка" else "Приехали"); g.play("done", -8); g.menu.way = null; g.menu.pick = null; tgt = null; way = PackedVector2Array(); return
	t -= dt
	if t > 0 or g.w.room != null:
		return
	t = 0.3; var bi = 0; var bd = 1e9 # где мы на линии
	for i in way.size() - 1:
		var q = Geometry2D.get_closest_point_to_segment(p, way[i], way[i + 1])
		var d = q.distance_to(p)
		if d < bd - 0.5:
			bd = d
			bi = i
	if way.size() < 2 or bd > 24: way = build(p, tgt)
	else: way = way.slice(bi); way[0] = Geometry2D.get_closest_point_to_segment(p, way[0], way[1])
	L = 0.0; turn = 0; td = 0.0; var a0 = null
	for i in way.size() - 1:
		var s = way[i + 1] - way[i]
		var l = s.length()
		if l < 0.5:
			continue
		if turn == 0 and L < 600: # направление через 14 м после точки
			var far = way[mini(i + 3, way.size() - 1)] - way[i]
			if a0 == null:
				a0 = s.angle()
			var da = wrapf(far.angle() - a0, -PI, PI)
			if absf(da) > 0.75 and L > 4:
				turn = 1 if da > 0 else -1
				td = L
			else: a0 = lerp_angle(a0, s.angle(), 0.5)
		L += l
	txt = "%s, %s" % [name, dist(L)]
func dist(l) -> String: return "%d м" % (roundi(l / 10) * 10) if l < 950 else ("%.1f км" % (l / 1000)).replace(".", ",")
