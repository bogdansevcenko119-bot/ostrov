extends Control
# экран загрузки: сначала графика по одному шейдеру (первый запуск на айфоне), потом сцены в фоне
const L := ["res://scn/city.scn", "res://scn/nature.scn", "res://scn/buk.scn", "res://scn/car0.scn", "res://scn/car1.scn", "res://scn/car2.scn", "res://scn/car3.scn", "res://scn/car4.scn", "res://scn/car5.scn", "res://hero.glb", "res://tex/gmap.png", "res://tex/gmapd.png", "res://tex/urb.png", "res://ped/ped0.glb", "res://ped/ped1.glb", "res://ped/ped2.glb", "res://ped/ped3.glb", "res://shd/ped.gdshader", "res://shd/aurora.gdshader"]
var p := 0.0; var keep := []; var n := 0; var done := false; var ms := []; var mi := 0; var W := []; var wi := 0; var fr := 0; var st := "Запуск"; var f; var vp: SubViewport; var qm: MeshInstance3D; var seen := {}; var told := false
func _ready():
	set_anchors_preset(PRESET_FULL_RECT); f = load("res://data/Inter-SemiBold.otf")
	for q in ResourceLoader.list_directory("res://gen/m"): ms.append("res://gen/m/" + q)
	vp = SubViewport.new(); vp.size = Vector2i(32, 32); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); var c := Camera3D.new(); c.position.z = 2; vp.add_child(c); var l := DirectionalLight3D.new(); l.shadow_enabled = true; vp.add_child(l)
	var st2 := SurfaceTool.new(); st2.create_from(QuadMesh.new(), 0); st2.generate_tangents(); var A = st2.commit_to_arrays(); var col := PackedColorArray(); for i in A[0].size(): col.append(Color.WHITE)
	A[Mesh.ARRAY_COLOR] = col; A[Mesh.ARRAY_TEX_UV2] = A[Mesh.ARRAY_TEX_UV]; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); qm = MeshInstance3D.new(); qm.mesh = am; vp.add_child(qm)
func _process(_dt):
	fr += 1; queue_redraw()
	if done or fr < 6: return # сначала экран должен нарисоваться
	if mi < ms.size(): # материалы и текстуры понемногу
		var t0 = Time.get_ticks_msec()
		while mi < ms.size() and Time.get_ticks_msec() - t0 < 25:
			var m = load(ms[mi]); mi += 1; keep.append(m)
			if m is ShaderMaterial and not seen.has(m.shader.resource_path): seen[m.shader.resource_path] = 1; W.append(m)
		st = "Текстуры %d из %d" % [mi, ms.size()]; p = 0.25 * mi / ms.size()
	elif wi < W.size(): # каждый эффект собираем отдельным кадром
		if fr % 2: st = "Подготовка графики %d из %d" % [wi + 1, W.size()]
		else: qm.material_override = W[wi]; wi += 1; p = 0.25 + 0.4 * wi / W.size()
	elif n < L.size():
		if not told: st = "Загрузка мира %d из %d" % [n + 1, L.size()]; told = true; fr = 6
		elif fr > 8: keep.append(load(L[n])); n += 1; told = false; p = 0.65 + 0.3 * n / L.size()
	else:
		done = true; p = 0.97; st = "Собираю мир, ещё немного"; vp.queue_free(); for i in 4: await get_tree().process_frame
		get_tree().change_scene_to_file("res://main.tscn")
func mid(s, y, z, c): var w = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; draw_string(f, get_viewport_rect().size / 2 + Vector2(-w / 2, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
func _draw():
	var v = get_viewport_rect().size; var c = v / 2; draw_rect(Rect2(Vector2.ZERO, v), Color(0.055, 0.075, 0.11)); mid("ГУБА GEN", -10, 58, Color.WHITE)
	draw_style_box(bar(Color(1, 1, 1, 0.14)), Rect2(c + Vector2(-170, 30), Vector2(340, 8))); draw_style_box(bar(Color(0.25, 0.58, 1)), Rect2(c + Vector2(-170, 30), Vector2(maxf(8, 340 * p), 8)))
	mid(st, 70, 15, Color(1, 1, 1, 0.75)); mid("Первый запуск может занять несколько минут. Не закрывай игру", 98, 13, Color(1, 1, 1, 0.5))
func bar(c): var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(4); return s
