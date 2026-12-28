extends Control
# экран загрузки: грузим большие сцены в фоне
const L := ["res://scn/city.scn", "res://scn/nature.scn", "res://scn/buk.scn", "res://scn/car0.scn", "res://scn/car1.scn", "res://scn/car2.scn", "res://scn/car3.scn", "res://scn/car4.scn", "res://scn/car5.scn", "res://hero.glb", "res://tex/map.webp"]
var p := 0.0; var keep := []; var n := 0; var t := 0.0; var done := false
func _ready(): set_anchors_preset(PRESET_FULL_RECT); ResourceLoader.load_threaded_request(L[0])
func _process(dt):
	t += dt; queue_redraw()
	if done: return
	if n < L.size():
		var a := []; var s = ResourceLoader.load_threaded_get_status(L[n], a); p = lerpf(p, (n + (a[0] if a.size() else 0.0)) / L.size(), 0.2)
		if s == ResourceLoader.THREAD_LOAD_LOADED:
			keep.append(ResourceLoader.load_threaded_get(L[n])); n += 1
			if n < L.size(): ResourceLoader.load_threaded_request(L[n])
		elif s != ResourceLoader.THREAD_LOAD_IN_PROGRESS: n += 1
	else:
		done = true; p = 1.0; await get_tree().process_frame; await get_tree().process_frame; get_tree().change_scene_to_file("res://main.tscn")
func _draw():
	var f = load("res://data/Inter-SemiBold.otf"); draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.075, 0.11)); var c = size / 2; var w = f.get_string_size("ГУБА GEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x; draw_string(f, c + Vector2(-w / 2, -10), "ГУБА GEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Color.WHITE)
	draw_style_box(bar(Color(1, 1, 1, 0.14)), Rect2(c + Vector2(-170, 30), Vector2(340, 8))); draw_style_box(bar(Color(0.25, 0.58, 1)), Rect2(c + Vector2(-170, 30), Vector2(maxf(8, 340 * p), 8))); var s = "Измаил — Буковель"; w = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; draw_string(f, c + Vector2(-w / 2, 68), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.6))
func bar(c): var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(4); return s
