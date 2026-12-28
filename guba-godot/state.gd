extends RefCounted
# деньги, вещи и сохранение
var d := {"m": 3000, "ski": 0, "board": 0, "sled": 0, "pass": 0, "tk": 0, "best": {}, "runs": 0, "jk": 0, "hat": 0, "inv": {}, "set": {}, "done": {}}
const P := "user://save.json"
func _init():
	if FileAccess.file_exists(P):
		var q = JSON.parse_string(FileAccess.get_file_as_string(P))
		if q is Dictionary: d.merge(q, true)
func save():
	var f = FileAccess.open(P, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d))
static func money(v) -> String:
	var s = str(absi(roundi(v))); var o = ""
	while s.length() > 3: o = " " + s.right(3) + o; s = s.left(s.length() - 3)
	return ("−" if v < 0 else "") + s + o + " ₴"
