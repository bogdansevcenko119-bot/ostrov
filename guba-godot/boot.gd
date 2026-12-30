extends Control
# запуск: сначала обновление из папки ONYX RP в «Файлах» (onyx-0.11.1.pck), потом лаунчер
const BASE := "0.11"
func _ready():
	var v := BASE; var best := 0; var file := ""; var n := 0
	for q in DirAccess.get_files_at("user://"): # берём самое новое для этой версии приложения
		var s = q.to_lower()
		if s.begins_with("onyx-" + BASE + ".") and s.ends_with(".pck"):
			var k = s.trim_prefix("onyx-" + BASE + ".").to_int() if not " " in s else s.trim_prefix("onyx-" + BASE + ".").get_slice(" ", 0).to_int()
			if k > best: best = k; file = q
	if file != "":
		var f = FileAccess.open("user://boot.txt", FileAccess.READ); var L = f.get_as_text().split("|") if f else PackedStringArray()
		if L.size() == 2 and L[0] == file: n = L[1].to_int()
		if n >= 3: v += " (обновление %d не запустилось)" % best # три вылета подряд: играем без него
		else:
			f = FileAccess.open("user://boot.txt", FileAccess.WRITE); f.store_string("%s|%d" % [file, n + 1]); f.close()
			if ProjectSettings.load_resource_pack("user://" + file, true): v = "%s.%d" % [BASE, best]
			else: v += " (файл обновления повреждён)"
	Engine.set_meta("ver", v); print("ONYX RP ", v)
	if v == "%s.%d" % [BASE, best]:
		var t := Timer.new(); t.wait_time = 10.0; t.one_shot = true; t.autostart = true; get_tree().root.add_child.call_deferred(t); t.timeout.connect(ok_)
	get_tree().change_scene_to_file.call_deferred("res://lau.tscn")
static func ok_(): DirAccess.remove_absolute("user://boot.txt") # запустилось нормально
