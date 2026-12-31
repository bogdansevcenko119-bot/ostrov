extends RefCounted
# вид из салона: положение глаз, наклон, поворот и угол обзора под себя
const R := [["z", "Ближе / дальше", -0.32, 0.30, 0.0], ["y", "Ниже / выше", -0.14, 0.14, 0.0], ["x", "Левее / правее", -0.30, 0.30, 0.0], ["p", "Наклон", -0.35, 0.35, 0.0], ["a", "Поворот", -0.6, 0.6, 0.0], ["f", "Угол обзора", 45.0, 95.0, 62.0]]
const PR := [["Обычный", {}], ["Ближе к рулю", {"z": 0.14, "f": 70.0}], ["Весь салон", {"z": -0.26, "y": 0.05, "f": 82.0, "p": 0.06}], ["С капота", {"z": 1.55, "y": 0.02, "x": -0.38, "f": 66.0}]]
var g; var on := false; var drag := -1; var row := -1
func setup(m): g = m
func key() -> String: return "vw"
func d() -> Dictionary: var q = g.S.d.get("vw", {}); return q.get(str(g.ci), {})
func v(k) -> float: return float(d().get(k, R.filter(func(q): return q[0] == k)[0][4]))
func setv(k, x):
	if not g.S.d.has("vw"): g.S.d.vw = {}
	if not g.S.d.vw.has(str(g.ci)): g.S.d.vw[str(g.ci)] = {}
	g.S.d.vw[str(g.ci)][k] = x
func hood() -> bool: return v("z") > 1.0
func start(): on = true; g.view = 1; g.first = true; g.pit = 0.04
func panel() -> Rect2: var A = g.ui.safe(); return Rect2(maxf(A.position.x, 14), 12, 356, 372)
func bar(i) -> Rect2: var p = panel(); return Rect2(p.position.x + 150, p.position.y + 74 + i * 42, 182, 6)
func pre(i) -> Rect2: var p = panel(); return Rect2(p.position.x + 10 + (i % 4) * 85, p.position.y + 12, 81, 36)
func fin(i) -> Rect2: var p = panel(); return Rect2(p.position.x + 10 + i * 170, p.position.y + 324, 164, 38)
func draw(u):
	if not on: return
	var C = u.R; C.draw_style_box(u.sb.h, panel())
	for i in 4: C.draw_style_box(u.sb.d, pre(i)); C.draw_string(u.f, pre(i).position + Vector2(0, 23), PR[i][0], HORIZONTAL_ALIGNMENT_CENTER, 81, 11, Color.WHITE)
	for i in R.size():
		var q = R[i]; var b = bar(i); C.draw_string(u.f, Vector2(panel().position.x + 16, b.position.y + 8), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE); C.draw_style_box(u.style(Color(1, 1, 1, 0.22), 3, 0), b); var k = clampf((v(q[0]) - q[2]) / (q[3] - q[2]), 0, 1); C.draw_circle(b.position + Vector2(b.size.x * k, 3), 10, u.AM, true, -1, true)
	for i in 2: C.draw_style_box(u.sb.a if i else u.sb.d, fin(i)); C.draw_string(u.f, fin(i).position + Vector2(0, 25), ["Сбросить", "Готово"][i], HORIZONTAL_ALIGNMENT_CENTER, 164, 15, u.INK if i else Color.WHITE)
func press(e) -> bool:
	if not on: return false
	if g.mode != "drive": on = false; return false
	if e is InputEventScreenDrag and e.index == drag: slide(e.position.x); return true
	if e is InputEventScreenTouch:
		if not e.pressed and e.index == drag: drag = -1; return true
		if e.pressed and panel().has_point(e.position):
			for i in 4:
				if pre(i).has_point(e.position):
					if not g.S.d.has("vw"): g.S.d.vw = {}
					g.S.d.vw[str(g.ci)] = PR[i][1].duplicate(); g.play("ui", -10); return true
			if fin(0).has_point(e.position): g.S.d.get("vw", {}).erase(str(g.ci)); g.play("ui", -10); return true
			if fin(1).has_point(e.position): on = false; g.S.save(); g.play("done", -10); g.hint("Вид сохранён для этой машины"); return true
			for i in R.size(): if absf(bar(i).position.y - e.position.y) < 20 and e.position.x > bar(i).position.x - 16: drag = e.index; row = i; slide(e.position.x)
			return true
	return false
func slide(x): var b = bar(row); setv(R[row][0], lerpf(R[row][2], R[row][3], clampf((x - b.position.x) / b.size.x, 0, 1)))
