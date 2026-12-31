extends RefCounted
# геймпад: 8BitDo и любой другой, который видит айфон. Каждую кнопку можно назначить самому
const ACT := [["gas", "Газ, стрельба", 105], ["brake", "Тормоз и назад, прицел", 104], ["act", "Главное действие (сесть, выйти, купить)", 2], ["act2", "Второе действие", 14], ["jump", "Прыжок, ручник", 0], ["run", "Бег, ускорение на лыжах", 1], ["up", "Передача выше", 10], ["dn", "Передача ниже", 9], ["view", "Сменить вид", 3], ["horn", "Сигнал, удар рукой", 8], ["radio", "Радио вкл/выкл", 11], ["next", "Следующая песня", 13], ["wip", "Дворники, перезарядка", 12], ["cr", "Присесть", 7], ["phone", "Телефон", 6]]
const BN := {0: "A (низ)", 1: "B (право)", 2: "X (лево)", 3: "Y (верх)", 4: "Select", 5: "Home", 6: "Start", 7: "Левый стик", 8: "Правый стик", 9: "L1", 10: "R1", 11: "Крест вверх", 12: "Крест вниз", 13: "Крест влево", 14: "Крест вправо", 15: "Доп. кнопка", 16: "P1", 17: "P2", 18: "P3", 19: "P4", 104: "L2", 105: "R2"}
var fake := false; var g; var S; var wait := ""; var was := {}; var had := false; var id := -1; var free := 0.0; var used := false; var btn := {}; var menu_up := false
func setup(m):
	g = m; S = g.S; Input.joy_connection_changed.connect(func(i, on): g.hint(("Геймпад подключён: " + Input.get_joy_name(i)) if on else "Геймпад отключён"))
func code(k) -> int: return int(S.d.get("pad", {}).get(k, ACT.filter(func(q): return q[0] == k)[0][2]))
func nm(c) -> String: return BN.get(c, "Кнопка %d" % c)
func val(k) -> float:
	var c = code(k)
	if c >= 100: var v = Input.get_joy_axis(id, c - 100); return clampf((v - 0.08) / 0.9, 0, 1)
	return 1.0 if Input.is_joy_button_pressed(id, c) else 0.0
func hit(k) -> bool: return btn.get(k, false)
func learn(): # ждём кнопку для назначения
	for c in 20:
		if Input.is_joy_button_pressed(id, c): return setk(c)
	for a in [4, 5]:
		if Input.get_joy_axis(id, a) > 0.6: return setk(100 + a)
func setk(c):
	if free > 0: return
	if not S.d.has("pad"): S.d.pad = {}
	var o = code(wait)
	for q in ACT: if q[0] != wait and code(q[0]) == c: S.d.pad[q[0]] = o # меняем местами, чтобы не было двойных
	S.d.pad[wait] = c; S.save(); g.play("done", -10); wait = ""; free = 0.4; g.menu.build()
func mix(dt): # вызывается сразу после кнопок на экране
	free = maxf(0, free - dt); var L = Input.get_connected_joypads(); id = L[0] if L.size() else (0 if fake else -1)
	if id < 0:
		if used:
			g.inp = Vector2.ZERO
			used = false
		return
	if wait != "": learn(); return
	btn = {}
	for q in ACT: var p = val(q[0]) > 0.5; btn[q[0]] = p and not was.get(q[0], false) and free <= 0; was[q[0]] = p
	if hit("phone"):
		if g.menu.root.visible: g.menu.close()
		else: g.menu.open("home")
		return
	if g.menu.root.visible or g.ui.ed or g.vw.on: return
	var dz = float(g.opt("pdz", 0.12)); var s := Vector2(Input.get_joy_axis(id, 0), Input.get_joy_axis(id, 1)); var l = s.length(); s = s / l * clampf((l - dz) / (0.97 - dz), 0, 1) if l > dz else Vector2.ZERO
	if g.ui.joy < 0:
		if s != Vector2.ZERO: g.inp = s; used = true
		elif used:
			g.inp = Vector2.ZERO
			used = false
	var c := Vector2(Input.get_joy_axis(id, 2), Input.get_joy_axis(id, 3))
	if c.length() > 0.14:
		var k = float(g.opt("pcs", 1.0)) * dt * (1.4 if g.gun.aim else 2.7)
		if g.mode == "drone": g.ext.D.ty -= c.x * k; g.ext.D.tp = clampf(g.ext.D.tp - c.y * k * 0.7, -1.5, 0.35)
		else: g.yaw -= c.x * absf(c.x) * k; g.pit = clampf(g.pit + c.y * absf(c.y) * k * 0.6, -0.25, 1.1); g.drag = 0.9
	var m = g.mode; var veh = m in ["drive", "drone", "sled"]; var gu = g.gun.ok() and m == "foot"
	if veh: g.gas = maxf(g.gas, val("gas")); g.brake = maxf(g.brake, val("brake"))
	if m in ["ski", "tube"]: g.brake = maxf(g.brake, val("brake"))
	if m == "drive": g.hb = g.hb or val("jump") > 0.5
	if m == "foot": g.run = g.run or val("run") > 0.5
	if gu: g.gun.fire = g.gun.fire or val("gas") > 0.5; g.gun.aim = val("brake") > 0.5 or g.gun.aim and g.ui.B.aim.on >= 0
	if hit("jump") and m in ["foot", "ski", "tube"]: g.jump()
	if hit("view"): g.play("ui", -10); g.zoom()
	if hit("up") and m == "drive": g.gbx.paddle(1)
	if hit("dn") and m == "drive": g.gbx.paddle(-1)
	if hit("horn"):
		if m == "foot": g.touch.punch()
		else: g.play("horn", -8)
	if hit("radio") and m == "drive": g.rad.power()
	if hit("next") and m == "drive": g.rad.next(1)
	if hit("wip"):
		if m == "drive": g.cab.toggle()
		elif gu: g.gun.reload()
	if hit("cr") and m == "foot": g.gun.toggle_crouch()
	for i in 2:
		if hit(["act", "act2"][i]):
			var P = g.ui.pills
			if P.size() > i: g.play("ui", -10); P[i][1][1].call(); g.ui.at = 0
func boost() -> bool: return id >= 0 and val("run") > 0.5
func page(v): # страница в телефоне
	var L = Input.get_connected_joypads(); g.menu.row(v, "Геймпад: " + (Input.get_joy_name(L[0]) if L.size() else "не подключён"), "Нажми «Изменить», потом кнопку на геймпаде" if L.size() else "Настройки айфона → Bluetooth. На 8BitDo включи режим Apple или Switch и зажми кнопку пары", [["По умолчанию", func(): S.d.pad = {}; S.save(); g.menu.build()]])
	for q in ACT: g.menu.row(v, q[1], nm(code(q[0])) if wait != q[0] else "Жду кнопку на геймпаде…", [["Отмена" if wait == q[0] else "Изменить", func(): wait = "" if wait == q[0] else q[0]; free = 0.3; g.menu.build(), wait == q[0]]])
	g.menu.slider(v, "Мёртвая зона стика", "pdz", 0.0, 0.4, 0.12); g.menu.slider(v, "Скорость камеры", "pcs", 0.4, 2.0, 1.0)
