extends Node
# бой: стойка, серия ударов, блок, получить и дать сдачи
const D := {"Jab": [0.0, 1.0, 1.40], "Cross": [0.0, 1.2, 1.45], "Three": [0.0, 1.2, 1.45], "Hook": [0.0, 1.8, 1.45], "Kick": [0.0, 2.2, 1.75]} # запас, сила, дальность
const S := [["Jab", "Cross", "Three", "Hook"], ["Jab", "Cross", "Kick"], ["Cross", "Three", "Hook"]]
var g; var cur = null; var nx := false; var i := 0; var set_ := 0; var last := 9.0; var block := false; var held := 0.0; var down := 0.0; var tgt = null; var stop := 0.0; var up := false; var MO = preload("res://mo.gd")
func setup(m): g = m
func busy() -> bool: return cur != null or down > 0
func attack():
	if g.mode != "foot" or g.air or g.hero.pre > 0 or down > 0 or g.fun.on != "" or g.w.room != null and g.w.van != null: return
	if cur != null: nx = true; return
	go()
func go():
	if last > 1.1 or i >= S[set_].size(): i = 0; set_ = randi() % S.size()
	var n = S[set_][i]; i += 1; last = 0.0; nx = false; tgt = g.peds.target(3.0); g.hero.guard = 4.0; var h = MO.info(n).hit; var L = g.hero.A[n].len; g.hero.shot(n, L / 1.12); g.hero.one.q = 1; cur = {"n": n, "t": 0.0, "h": h * L / 1.12, "len": L / 1.12, "ok": false}
	if n == "Jab": g.hero.one.t = L * 0.22; cur.t = L * 0.22 # быстрый первый удар
	g.play("cloth", -12, randf_range(0.9, 1.15)); g.S.d.xp += 0.4
func hurt(dir: Vector2, k): # герой получил удар
	if down > 0: return
	if block: g.play("soft1", -6); g.S.d.hp = maxf(1, g.S.d.hp - k * 1.0); g.hero.rotation.y = atan2(-dir.x, -dir.y); return
	g.S.d.hp = maxf(0, g.S.d.hp - k * 5.0); cur = null; g.play(["punch0", "punch1"][randi() % 2], -3, randf_range(0.85, 1.0)); g.shake = 0.10; g.hero.guard = 4.0
	if g.S.d.hp <= 0: down = 4.6; up = false; g.hero.rotation.y = atan2(-dir.x, -dir.y); g.hero.shot("Fall", 0.62, false, true); g.play("softh0", -4); g.hint("Нокаут. Сейчас встанешь"); return
	g.hero.shot(["HitA", "HitB"][randi() % 2], 0.5); g.hero.one.q = 1
func step(dt):
	last += dt; var H = g.hero; H.guard = maxf(0, H.guard - dt)
	if H.guard > 0 and g.sp > 3.0: H.guard = maxf(0, H.guard - dt * 3)
	held = held + dt if g.mode == "foot" and g.ui.B.fist.on >= 0 else 0.0; block = held > 0.32 and cur == null and down <= 0; if block: H.guard = maxf(H.guard, 1.5)
	if down > 0:
		down -= dt; g.sp = 0
		if down < 2.5 and not up: up = true; var q = g.peds.raise(H); H.position = Vector3(q[0].x, g.w.floor_at(q[0].x, q[0].y), q[0].y); H.rotation.y = q[1]; H.snap("GetUp"); H.shot("GetUp", 2.4)
		if down <= 0: down = 0.0; H.one = null; g.S.d.hp = 35.0
		return
	if cur == null: return
	if g.mode != "foot": cur = null; return
	cur.t += dt; var r = D[cur.n]
	if tgt != null and not tgt.gone and cur.t < cur.h: # довернуться и подшагнуть
		var d = Vector2(tgt.o.position.x - H.position.x, tgt.o.position.z - H.position.z); var l = d.length(); g.face(atan2(d.x, d.y), dt, 16); var want = r[2] - 0.42
		if l > want and l < 3.2: var s = minf(l - want, dt * 4.5); H.position.x += d.x / l * s; H.position.z += d.y / l * s; g.solve()
	if not cur.ok and cur.t >= cur.h:
		cur.ok = true; var f = Vector2(sin(H.rotation.y), cos(H.rotation.y)); var q = g.peds.strike(Vector2(H.position.x, H.position.z), f, r[2], r[1], cur.n)
		if q: g.play(["punch0", "punch1"][randi() % 2], 0.0 if r[1] > 1.5 else -4.0, randf_range(0.9, 1.08)); g.shake = 0.03 * r[1]
	if nx and cur.ok and cur.t > cur.h + 0.13: cur = null; go(); return
	if cur.t >= cur.len - 0.05: cur = null
