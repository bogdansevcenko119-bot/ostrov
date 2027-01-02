extends Node3D
## Логистика порта для port.glb (Godot 4.x).
##
## КАК ПОДКЛЮЧИТЬ
## 1. Положи в проект port.glb, port_data.json и этот файл (рядом, в одну папку).
## 2. Создай Node3D, повесь на него этот скрипт и сделай port.glb его дочерним узлом.
## 3. Корабль: добавь container_ship.glb и вызови place_ship(узел_корабля).
## 4. Передай игрока: player = $Player. Машины будут тормозить перед ним.
##
## ЧТО УМЕЕТ
##   open_case(0..5)              открыть контейнер, вернёт {name, rarity, rarity_name}
##   close_case(0..5)             закрыть и отправить в ангар досмотра за новым грузом
##   near_case(pos)               номер контейнера рядом с точкой или -1
##   take_crane("STS_1")          взять кран под управление (false = кран ещё занят)
##   move_crane(имя, x, z, y, dt) двигать кран: x вдоль причала, z тележка, y захват (-1..1)
##   grab_crane(имя)              взять или поставить контейнер, вернёт текст
##   release_crane(имя)           вернуть кран диспетчеру
##   running = false              машины закончат рейсы и встанут

signal case_opened(index: int, loot: Dictionary)
signal message(text: String)
signal status_changed(text: String)

@export_file("*.json") var data_path := "port_data.json"
@export var running := false
@export var afk := true # порт отдыхает: машины и краны стоят, работает только то, что делает игрок
@export var player: Node3D
var parked := [] # машины игрока на площадке: x, z порта
var guest = null # кто стоит у ворот: x, z порта

const H := 2.59
const SHIP_TOP := 9.43
const RARITY := [["Обычный", 74.0], ["Редкий", 16.0], ["Эпический", 8.0], ["Легендарный", 2.0]]
const LOOT := [["Деревянные ящики", 0], ["Бочки с маслом", 0], ["Автомобиль под чехлом", 2], ["Золото и сейфы", 3], ["Бытовая техника", 1], ["Колёса и запчасти", 0]]
const SECTORS := {"STS_1": [0, 1], "STS_2": [3, 4]}

var info: Dictionary
var root: Node3D
var boxes: Array[Node3D] = []
var cranes := {}
var vehicles: Array[Dictionary] = []
var cases: Array[Dictionary] = []
var routes := {}
var reserved := {}
var mode := "load"
var stat := {"ship": 0, "gate": 0, "silo": 120.0, "barge": 300.0, "cases": 0, "grain": 0.0}
var anims := {}
var idle_steps := 0
var straddle := {}
var bulk := {"st": "work", "t": 0.0, "run": false}
var weigh_s := 0.0
var grain_s := 0.0
var bar_state := {}
var _status_t := 0.0
var ship_in := true # судно у причала
var deck := Callable() # высота груза, который уже стоит на палубе
var home := {}

func _ready() -> void:
	var p: String = data_path if data_path.begins_with("res://") or data_path.begins_with("user://") else get_script().resource_path.get_base_dir().path_join(data_path)
	info = JSON.parse_string(FileAccess.get_file_as_string(p))
	root = find_child("Port", true, false)
	assert(root != null, "port.glb должен быть дочерним узлом")
	_split_animations()
	for i in range(1, int(info.nCont) + 1): boxes.append(nd("Container_%02d" % i))
	for k in info.routes:
		var pts: Array = info.routes[k]
		var l := [0.0]
		for j in pts.size():
			var a: Array = pts[j]
			var b: Array = pts[(j + 1) % pts.size()]
			l.append(l[j] + Vector2(a[0] - b[0], a[1] - b[1]).length())
		routes[k] = {"p": pts, "l": l, "len": l[-1]}
	for d in [["STS_1", 0.0, info.GY], ["STS_2", 0.0, info.GY], ["RTG_1", 45.0, info.RY], ["RTG_2", 72.0, info.RY]]:
		var n := nd(d[0])
		var sts: bool = d[1] == 0.0
		cranes[d[0]] = {"name": d[0], "node": n, "trolley": nd(d[0] + "_Trolley"), "spreader": nd(d[0] + "_Spreader"), "rope": nd(d[0] + "_Rope"), "bz": d[1], "top": float(d[2]), "x": n.position.x, "z": nd(d[0] + "_Trolley").position.z + d[1], "y": nd(d[0] + "_Spreader").position.y + float(d[2]), "load": null, "task": {}, "manual": false, "safe": 22.5 if sts else 15.5, "max": 29.3 if sts else 18.2, "xr": [12.7, 92.0] if sts else [5.0, 122.0], "zr": [-27.0, 34.0] if sts else [d[1] - 9.0, d[1] + 9.0]}
	for v in info.veh:
		vehicles.append({"n": v[0], "rt": v[1], "s": float(v[2]), "v": 0.0, "node": nd(v[0]), "box": null, "goal": -1.0, "wait": 0.0, "job": {}, "st": 0, "max": 6.5 if v[1] == "terminal" else 7.5, "stuck": 0.0, "blk": {}, "asked": false, "at": false, "past": null})
	for v in vehicles: _pose(v)
	weigh_s = _near_s("gate", 49, 105)
	grain_s = _near_s("grain", info.grainStop[0] - _dfc(), info.grainStop[1])
	for i in info.cx.size():
		var parts: Array = []
		for s in ["", "_Door_L", "_Door_R"]:
			var q := nd("Case_%d%s" % [i + 1, s])
			parts.append([q, q.position])
		cases.append({"k": i, "x": float(info.cx[i]), "st": "sealed", "t": 0.0, "loot": i, "parts": parts, "moving": false, "view": null})
		nd("Loot_%d" % (i + 1)).visible = false
	nd("Grain_Truck_1_Load").visible = false
	straddle = {"node": nd("Straddle_1"), "x": 127.0, "z": float(info.crabZ), "y": 9.4, "q": [], "k": -1, "w": 0.0, "has": false}
	_apply_straddle()
	for b in boxes: home[b] = b.position
	if afk: # фура стояла у ворот на проезде, в тихом порту ждёт внутри
		for v in vehicles:
			if v.n == "Road_Truck_1": v.p = Vector2(112, 90); v.d = Vector2(1, 0); v.f = v.p + v.d * float(info.front); v.r = v.p + v.d * float(info.rear); v.node.position = Vector3(112, info.G, 90); v.node.rotation = Vector3.ZERO
	bulk.x0 = nd("Barge_1").position.x
	bulk.z0 = nd("Barge_1").position.z

func _physics_process(dt: float) -> void:
	step(dt)

func step(dt: float) -> void:
	_barriers()
	if afk:
		_rest(dt)
		return
	for v in vehicles:
		match v.rt:
			"terminal": _terminal(v, dt)
			"gate": _road(v, dt)
			_: _grain(v, dt)
	for k in cranes: _crane(cranes[k], dt)
	_bulk(dt)
	_straddle(dt)
	_status_t += dt
	if _status_t > 0.5:
		_status_t = 0.0
		status_changed.emit(status())

## Порт отдыхает: закрытый контейнер сам получает новый груз, когда игрок отошёл.
func _rest(dt: float) -> void:
	var pl = _player_local()
	for c in cases:
		if c.st == "sealed": continue
		c.t += dt
		var far: bool = pl == null or Vector2(pl.x - c.x, pl.z - 112).length() > 13
		if c.st == "open":
			if c.t > 20 and far: close_case(c.k); c.t = 0.0
		elif c.t > 45 and far and anim_shut("Case_%d_Open" % (c.k + 1)):
			if c.view != null: c.view.queue_free(); c.view = null
			c.loot = roll_loot(); c.st = "sealed"; c.t = 0.0

## Контейнеры, которые игрок поставил на судно краном: уходят с ним, на площадке появляются новые.
func take_deck() -> int:
	var n := 0
	for b in boxes:
		if b.position.z > -2 or moving(b): continue
		var busy := false
		for o in boxes: if o != b and o.position.distance_to(home[b]) < 1.5: busy = true
		if busy:
			var t := _free_slot(info.yard1, 3)
			if t.is_empty(): continue
			b.position = t.p
		else: b.position = home[b]
		n += 1
	return n

func status() -> String:
	return "%s судна: на борту %d. Силосы %d т, через КПП %d" % ["Погрузка" if mode == "load" else "Выгрузка", on_ship(), int(stat.silo), stat.gate]

## Ставит container_ship.glb к причалу контейнерного терминала.
func place_ship(ship: Node3D) -> void:
	ship.global_transform = root.global_transform * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(info.ship[0], 0, info.ship[1]))

func nd(n: String) -> Node3D:
	return root.find_child(n, true, false) as Node3D

# ---------------------------------------------------------------- анимации
# У импортированной сцены один AnimationPlayer, а двигаться должно многое сразу:
# делаем отдельный проигрыватель на каждую анимацию.
func _split_animations() -> void:
	var src: AnimationPlayer = find_child("AnimationPlayer", true, false)
	for n in src.get_animation_list():
		var p := AnimationPlayer.new()
		src.get_parent().add_child(p)
		p.root_node = p.get_path_to(src.get_node(src.root_node))
		var lib := AnimationLibrary.new()
		lib.add_animation(n, own_tracks(src.get_animation(n)))
		p.add_animation_library("", lib)
		p.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		anims[String(n)] = {"p": p, "open": false}
	src.stop()

## Импортёр кладёт в каждую анимацию неподвижные дорожки всех остальных деталей.
## Без чистки проигрыватели мешают друг другу: грейфер держит двери закрытыми.
static func own_tracks(a: Animation) -> Animation:
	for t in range(a.get_track_count() - 1, -1, -1):
		var same := true
		var first = a.track_get_key_value(t, 0) if a.track_get_key_count(t) else null
		for k in a.track_get_key_count(t):
			var v = a.track_get_key_value(t, k)
			if not v.is_equal_approx(first): same = false
		if same: a.remove_track(t)
	return a

func play_anim(n: String, forward := true) -> void:
	var a: Dictionary = anims[n]
	if a.open == forward and not a.p.is_playing(): return
	a.open = forward
	if forward: a.p.play(n)
	else: a.p.play_backwards(n)

func anim_open(n: String) -> bool: return anims[n].open and not anims[n].p.is_playing()
func anim_shut(n: String) -> bool: return not anims[n].open and not anims[n].p.is_playing()

# ---------------------------------------------------------------- маршруты и машины
func _dfc() -> float: return float(info.front) - float(info.cdx)

func _at(rt: String, s: float) -> Vector2:
	var r: Dictionary = routes[rt]
	s = fposmod(s, r.len)
	var i: int = clampi((r.l as Array).bsearch(s, false) - 1, 0, r.p.size() - 1)
	var a: Array = r.p[i]
	var b: Array = r.p[(i + 1) % r.p.size()]
	var f: float = (s - r.l[i]) / maxf(1e-6, r.l[i + 1] - r.l[i])
	return Vector2(a[0], a[1]).lerp(Vector2(b[0], b[1]), f)

func _near_s(rt: String, x: float, z: float) -> float:
	var r: Dictionary = routes[rt]
	var best := 0.0
	var bd := 1e9
	for j in r.p.size():
		var a := Vector2(r.p[j][0], r.p[j][1])
		var b := Vector2(r.p[(j + 1) % r.p.size()][0], r.p[(j + 1) % r.p.size()][1])
		var q := Geometry2D.get_closest_point_to_segment(Vector2(x, z), a, b)
		var d := q.distance_to(Vector2(x, z))
		if d < bd - 1e-6:
			bd = d
			best = r.l[j] + a.distance_to(q)
	return best

func _stop_quay(x: float) -> float: return _near_s("terminal", x + _dfc(), info.quayTruckZ)
func _stop_yard(x: float) -> float: return _near_s("terminal", x - _dfc(), info.lanes[0])
func _stop_yard2(x: float) -> float: return _near_s("gate", x - _dfc(), info.lanes[1])

func _pose(v: Dictionary) -> void:
	var f := _at(v.rt, v.s)
	var r := _at(v.rt, v.s - (float(info.front) - float(info.rear)))
	var d := (f - r).normalized()
	v.f = f
	v.r = r
	v.d = d
	v.p = f - d * float(info.front)
	v.a = atan2(-d.y, d.x)
	v.node.position = Vector3(v.p.x, info.G, v.p.y)
	v.node.rotation = Vector3(0, v.a, 0)
	if v.box != null:
		var c: Vector2 = v.p + d * float(info.cdx)
		v.box.position = Vector3(c.x, info.trailerY, c.y)
		v.box.rotation = Vector3(0, v.a, 0)

func _player_local() -> Variant:
	return root.to_local(player.global_position) if player != null else null

func _near(v: Dictionary) -> float:
	return 1e9 if v.goal < 0 else fposmod(v.goal - v.s, routes[v.rt].len)

## Кран обслуживает только первого в очереди.
func _first(v: Dictionary) -> bool:
	var n := _near(v)
	for o in vehicles:
		if o.n != v.n and o.rt == v.rt:
			var d := fposmod(o.s - v.s, routes[v.rt].len)
			if d > 0 and d < n + 14: return false
	return true

func _in_merge(q: Vector2) -> bool: return q.x > -24 and q.x < 3 and q.y > 85 and q.y < 92.5
func _veh_in_merge(o: Dictionary) -> bool:
	for k in [1.2, 4.8, -3.0, -8.4]:
		if _in_merge(o.p + o.d * k): return true
	return false

func _drive(v: Dictionary, dt: float) -> bool:
	var length: float = routes[v.rt].len
	var free := 1e9
	var ahead := 1e9
	v.blk = {}
	if v.goal >= 0:
		var d := fposmod(v.goal - v.s, length)
		if d > length - 1.5: d = 0.0
		free = d
		if d < 0.03:
			v.v = 0.0
			return true
	var p1 := _at(v.rt, v.s + 6)
	var p2 := _at(v.rt, v.s + 11)
	for o in vehicles:
		if o.n == v.n: continue
		for k in [1.2, -2.45, -6.0, -8.4]:
			var q: Vector2 = o.p + o.d * k
			var e: Vector2 = q - v.f
			var a: float = e.dot(v.d)
			var side: float = absf(e.cross(v.d))
			var h := 1e9
			if a > -0.5 and a < 22 and side < 2.5: h = a
			if q.distance_to(p1) < 2.6: h = minf(h, 5)
			if q.distance_to(p2) < 2.6: h = minf(h, 9)
			if h < ahead:
				ahead = h
				v.blk = o
	var pl = _player_local()
	if pl != null and pl.y < info.G + 2.5:
		var e := Vector2(pl.x, pl.z) - (v.f as Vector2)
		var a: float = e.dot(v.d)
		if a > -0.5 and a < 22 and absf(e.cross(v.d)) < 2.1: ahead = minf(ahead, a)
	for q in parked:
		var e: Vector2 = q - (v.f as Vector2)
		var a: float = e.dot(v.d)
		if a > -1.0 and a < 24 and absf(e.cross(v.d)) < 3.2: ahead = minf(ahead, maxf(0.0, a - 2.4))
	if v.rt != "terminal":
		for b in [["Barrier_2", 49.0, -1.0], ["Barrier_1", 39.0, 1.0]]:
			if absf(v.f.x - b[1]) < 2:
				var a: float = (123.0 - v.f.y) * b[2]
				if a > 0 and a < 16 and not anim_open(b[0] + "_Open"): ahead = minf(ahead, maxf(0, a - 1.5) + 4)
		if not _veh_in_merge(v):
			var soon := false
			for k in [1, 4, 7, 10]: soon = soon or _in_merge(_at(v.rt, v.s + k))
			if soon:
				for o in vehicles:
					if o.n != v.n and o.rt != v.rt and o.rt != "terminal" and _veh_in_merge(o): ahead = minf(ahead, 5)
	var lim := minf(v.max, minf(sqrt(3.0 * maxf(0, free)), sqrt(4.4 * maxf(0, ahead - 5))))
	if lim < 0.15 and not v.blk.is_empty() and v.blk.get("blk", {}).get("n", "") == v.n and String(v.n) < String(v.blk.n):
		v.stuck += dt
		if v.stuck > 2: lim = 2.0
	else: v.stuck = 0.0
	v.v = move_toward(v.v, lim, (1.4 if lim > v.v else 5.0) * dt)
	var ds: float = minf(v.v * dt, free)
	if free < 0.25: ds = minf(free, 0.4 * dt + 0.002)
	v.s = fposmod(v.s + ds, length)
	_pose(v)
	return false

func _barriers() -> void:
	for b in [["Barrier_2", 49.0], ["Barrier_1", 39.0]]:
		var near: bool = guest != null and absf(guest.x - b[1]) < 4.5
		for v in vehicles:
			if v.rt == "terminal": continue
			if absf(v.f.x - b[1]) < 2.5 and absf(v.f.y - 123) < 13: near = true
			for q in [v.r, v.p - v.d * 8.4]:
				if absf(q.x - b[1]) < 2.5 and absf(q.y - 123) < 3.5: near = true
		if near != bar_state.get(b[0], false):
			bar_state[b[0]] = near
			play_anim(b[0] + "_Open", near)

# ---------------------------------------------------------------- краны
func _set_crane(c: Dictionary) -> void:
	c.node.position.x = c.x
	c.trolley.position.z = c.z - c.bz
	c.spreader.position.y = c.y - c.top
	c.rope.scale.y = maxf(0.05, c.top - 0.6 - c.y - 1.62)
	if c.load != null: c.load.position = Vector3(c.x, c.y - H, c.z)

func _task(c: Dictionary, box: Node3D, src: Callable, dst: Callable, ok_src: Callable, ok_dst: Callable, done: Callable) -> void:
	c.task = {"box": box, "src": src, "dst": dst, "ok_src": ok_src, "ok_dst": ok_dst, "done": done, "st": 0, "w": 0.0}

func _crane_go(c: Dictionary, p: Vector3, dt: float) -> bool:
	var nx: float = move_toward(c.x, p.x, 3.2 * dt)
	var ok := true
	for k in cranes:
		var o: Dictionary = cranes[k]
		if o.name != c.name and o.bz == c.bz and absf(o.x - nx) < 24 and absf(o.x - nx) < absf(o.x - c.x): ok = false
	if ok: c.x = nx
	c.z = move_toward(c.z, p.z, (5.5 if c.bz == 0.0 else 3.2) * dt)
	return absf(c.x - p.x) < 0.01 and absf(c.z - p.z) < 0.01

func _crane(c: Dictionary, dt: float) -> void:
	if c.task.is_empty(): return
	var k: Dictionary = c.task
	var p: Vector3 = k.src.call() if k.st < 4 else k.dst.call()
	var up := func(y: float) -> bool:
		c.y = move_toward(c.y, y, (6.0 if c.bz == 0.0 else 3.6) * dt)
		return absf(c.y - y) < 0.01
	match k.st:
		0: if c.y >= c.safe - 0.01 or up.call(c.safe): k.st = 1
		1: if _crane_go(c, p, dt) and k.ok_src.call(): k.st = 2
		2:
			if up.call(p.y + H):
				k.st = 3
				k.w = 0.6
		3:
			k.w -= dt
			if k.w < 0:
				for v in vehicles:
					if v.box == k.box: v.box = null
				c.load = k.box
				k.st = 4
		4: if up.call(c.safe): k.st = 5
		5: if _crane_go(c, p, dt) and k.ok_dst.call(): k.st = 6
		6:
			if up.call(p.y + H):
				k.st = 7
				k.w = 0.6
		7:
			k.w -= dt
			if k.w < 0:
				var b: Node3D = c.load
				c.load = null
				b.position = p
				k.done.call()
				k.st = 8
		8: if up.call(c.safe): c.task = {}
	_set_crane(c)

# ---------------------------------------------------------------- склад и судно
func bays() -> Array:
	var r := []
	for i in 6: r.append(float(info.ship[0]) - 71.6 + 34.4 + 13.3 * i)
	return r
func rows() -> Array:
	var r := []
	for k in range(-3, 4): r.append(float(info.ship[1]) + k * 2.728)
	return r
func moving(b: Node3D) -> bool:
	for v in vehicles: if v.box == b: return true
	for k in cranes: if cranes[k].load == b: return true
	return false
func top_at(x: float, z: float) -> Node3D:
	var h: Node3D = null
	for b in boxes:
		if absf(b.position.x - x) < 1 and absf(b.position.z - z) < 1 and not moving(b) and (h == null or b.position.y > h.position.y): h = b
	return h
func on_ship() -> int:
	var n := 0
	for b in boxes: if b.position.z < -2 and not moving(b): n += 1
	return n
func _key(x: float, z: float) -> String: return "%.1f,%.1f" % [x, z]

func _free_slot(list: Array, tiers: int) -> Dictionary:
	var best := {}
	for q in list:
		var k := _key(q[0], q[1])
		if reserved.has(k): continue
		var t := top_at(q[0], q[1])
		if t != null and reserved.has(t): continue
		var y: float = t.position.y + H if t != null else float(info.G) + 0.05
		if y < float(info.G) + 0.11 + (tiers - 1) * H and (best.is_empty() or y < best.p.y - 0.01): best = {"p": Vector3(q[0], y, q[1]), "k": k}
	return best
func _pick(list: Array, max_x := 1e9) -> Node3D:
	var best: Node3D = null
	for q in list:
		var t := top_at(q[0], q[1])
		if t == null or reserved.has(t) or reserved.has(_key(q[0], q[1])) or t.position.x >= max_x: continue
		if best == null or t.position.y > best.position.y + 0.01: best = t
	return best
func _ship_slot(sts: String) -> Dictionary:
	var rz := rows()
	rz.reverse()
	for tier in 2:
		for b in SECTORS[sts]:
			for z in rz:
				var x: float = bays()[b]
				if reserved.has(_key(x, z)): continue
				var t := top_at(x, z)
				if t != null and reserved.has(t): continue
				var y: float = t.position.y + H if t != null else SHIP_TOP
				if y < SHIP_TOP + tier * H + 0.1: return {"p": Vector3(x, y, z), "k": _key(x, z)}
	return {}
func _ship_box(sts: String) -> Node3D:
	var best: Node3D = null
	for b in SECTORS[sts]:
		for z in rows():
			var t := top_at(bays()[b], z)
			if t == null or reserved.has(t) or reserved.has(_key(bays()[b], z)): continue
			if best == null or t.position.y > best.position.y + 0.01: best = t
	return best

func _truck_pos(v: Dictionary) -> Vector3:
	var c: Vector2 = v.p + v.d * float(info.cdx)
	return Vector3(c.x, info.trailerY, c.y)

# ---------------------------------------------------------------- тягачи: судно <-> блоки A, B
func _terminal(v: Dictionary, dt: float) -> void:
	if v.job.is_empty():
		if running: _dispatch(v)
		if v.job.is_empty():
			if v.goal < 0: v.goal = _near_s("terminal", -10.2, 30)
			_drive(v, dt)
			return
	v.at = _drive(v, dt)
	var j: Dictionary = v.job
	var yard: Dictionary = cranes.RTG_1
	var quay: Dictionary = cranes[j.sts]
	var yes := func() -> bool: return true
	var here := func() -> bool: return v.at
	var slot := func() -> Vector3: return j.slot.p
	var box := func() -> Vector3: return j.box.position
	var on_quay := func(x: float) -> Vector3: return _truck_pos(v) if v.at else Vector3(x, info.trailerY, info.quayTruckZ)
	var on_yard := func(x: float) -> Vector3: return _truck_pos(v) if v.at else Vector3(x, info.trailerY, info.lanes[0])
	var finish := func() -> void:
		reserved.erase(j.box)
		reserved.erase(j.slot.k)
		v.job = {}
		v.goal = -1.0
		v.at = false
		v.asked = false
		if j.load: stat.ship += 1
	var c: Dictionary = (yard if v.st == 1 else quay) if j.load else (quay if v.st == 1 else yard)
	if not v.asked and v.st < 3 and c.task.is_empty() and not c.manual and _near(v) < 65 and _first(v):
		v.asked = true
		if v.st == 1:
			var x: float = j.box.position.x
			var to: Callable = on_yard.bind(x) if j.load else on_quay.bind(x)
			_task(c, j.box, box, to, yes, here, func() -> void:
				v.box = j.box
				v.st = 2
				v.goal = _stop_quay(j.slot.p.x) if j.load else _stop_yard(j.slot.p.x)
				v.at = false
				v.asked = false)
		else:
			var from: Callable = on_quay.bind(j.slot.p.x) if j.load else on_yard.bind(j.slot.p.x)
			_task(c, j.box, from, slot, here, yes, finish)
	if v.st == 2 and v.asked and v.box == null and v.at:
		v.st = 3
		v.goal = -1.0

func _dispatch(v: Dictionary) -> void:
	var names := []
	for s in ["STS_1", "STS_2"]: if not cranes[s].manual: names.append(s)
	var busy := func(s: String) -> int:
		var n := 0
		for o in vehicles: if o.job.get("sts", "") == s: n += 1
		return n
	names.sort_custom(func(a, b): return busy.call(a) < busy.call(b))
	for s in names:
		var loading := mode == "load"
		var b: Node3D = _pick(info.yard1) if loading else _ship_box(s)
		if b == null: continue
		var t: Dictionary = _ship_slot(s) if loading else _free_slot(info.yard1, int(info.yardTier[0]))
		if t.is_empty(): continue
		v.job = {"load": loading, "sts": s, "box": b, "slot": t}
		reserved[b] = true
		reserved[t.k] = true
		v.goal = _stop_yard(b.position.x) if loading else _stop_quay(b.position.x)
		v.st = 1
		return
	for o in vehicles: if o.rt == "terminal" and not o.job.is_empty(): return
	idle_steps += 1
	var more: bool = _pick(info.yard1) != null if mode == "load" else on_ship() > 0
	if not more or idle_steps > 600:
		mode = "unload" if mode == "load" else "load"
		idle_steps = 0
		message.emit("Новая партия: грузим судно" if mode == "load" else "Судно загружено: начинаем выгрузку")

# ---------------------------------------------------------------- фуры: КПП -> весы -> блоки C, D -> выезд
func _road(v: Dictionary, dt: float) -> void:
	if v.job.is_empty():
		var inside: bool = v.f.y < 100
		v.job = {"p": "yard" if inside else "in"}
		v.goal = -1.0 if inside else weigh_s
	v.at = _drive(v, dt)
	var j: Dictionary = v.job
	var c: Dictionary = cranes.RTG_2
	var yes := func() -> bool: return true
	var here := func() -> bool: return v.at
	var can: bool = not v.asked and c.task.is_empty() and not c.manual and _near(v) < 55 and _first(v)
	match j.p:
		"in":
			if v.at:
				v.wait += dt
				if v.wait > 2.5:
					v.wait = 0.0
					v.goal = -1.0
					v.at = false
					j.p = "yard"
		"yard":
			if v.box != null:
				var t := _free_slot(info.yard2, int(info.yardTier[1]))
				if not t.is_empty():
					j.slot = t
					reserved[t.k] = true
					reserved[v.box] = true
					v.goal = _stop_yard2(t.p.x)
					j.p = "drop"
			else:
				var b := _pick(info.yard2, v.past - 5.0 if v.past != null else 1e9)
				if b != null:
					j.box = b
					reserved[b] = true
					v.goal = _stop_yard2(b.position.x)
					j.p = "take"
				else: j.p = "out"
		"drop":
			if v.asked and v.box == null:
				v.past = j.slot.p.x
				v.goal = -1.0
				v.at = false
				j.p = "wait"
			elif can:
				v.asked = true
				var b: Node3D = v.box
				_task(c, b, func() -> Vector3: return _truck_pos(v) if v.at else Vector3(j.slot.p.x, info.trailerY, info.lanes[1]), func() -> Vector3: return j.slot.p, here, yes, func() -> void:
					reserved.erase(b)
					reserved.erase(j.slot.k)
					v.asked = false)
		"wait": if not v.asked: j.p = "yard"
		"take":
			if can:
				v.asked = true
				var b: Node3D = j.box
				var x := b.position.x
				_task(c, b, func() -> Vector3: return b.position, func() -> Vector3: return _truck_pos(v) if v.at else Vector3(x, info.trailerY, info.lanes[1]), yes, here, func() -> void:
					v.box = b
					reserved.erase(b)
					v.goal = -1.0
					v.asked = false
					j.p = "out")
		"out":
			if v.f.y > 160:
				stat.gate += 1
				v.past = null
				v.job = {"p": "in"}
				v.goal = weigh_s

# ---------------------------------------------------------------- зерновоз, баржа, грейфер
func _grain(v: Dictionary, dt: float) -> void:
	var l := nd(v.n + "_Load")
	if v.job.is_empty():
		v.job = {"p": 1}
		v.goal = grain_s
	v.at = _drive(v, dt)
	match v.job.p:
		1:
			if v.at and stat.silo >= 28:
				v.wait += dt
				if v.wait > 3:
					l.visible = true
					l.scale.y = minf(1, (v.wait - 3) / 5 + 0.05)
				if v.wait > 9:
					stat.silo -= 28
					stat.grain += 28
					v.wait = 0.0
					v.goal = -1.0
					v.job.p = 2
		2:
			if v.f.y > 168:
				l.visible = false
				v.job.p = 3
		3:
			if v.f.y < 160 and v.f.x > 45:
				v.job.p = 1
				v.goal = grain_s

func _bulk(dt: float) -> void:
	var n := nd("Barge_1")
	var cargo := nd("Barge_1_Cargo")
	if bulk.st == "work":
		var p: AnimationPlayer = anims["BulkCrane_Work"].p
		if not p.is_playing():
			if bulk.run:
				bulk.run = false
				stat.barge = maxf(0, stat.barge - 12)
				stat.silo += 12
			if stat.barge < 12:
				bulk.st = "away"
				bulk.t = 0.0
			elif stat.silo < 600 and running:
				bulk.run = true
				p.play("BulkCrane_Work")
		cargo.scale.y = 0.12 + 0.88 * stat.barge / 300.0
		return
	bulk.t += dt
	var u: float = minf(1, bulk.t / 40)
	var e := u * u * (3 - 2 * u)
	nd("Mooring_Barge").visible = false
	if bulk.st == "away":
		n.position.x = bulk.x0 - e * 230
		n.position.z = bulk.z0 - minf(1, u * 3) * 26
		if u >= 1:
			bulk.st = "back"
			bulk.t = 0.0
			stat.barge = 300.0
			cargo.scale.y = 1
	else:
		n.position.x = bulk.x0 - (1 - e) * 230
		n.position.z = bulk.z0 - minf(1, (1 - u) * 3) * 26
		if u >= 1:
			bulk.st = "work"
			nd("Mooring_Barge").visible = true
			message.emit("Пришла новая баржа с зерном")

# ---------------------------------------------------------------- зона открытия и ангар досмотра
func roll_loot() -> int:
	var x := randf() * 100
	var r := 0
	while r < 3 and x >= RARITY[r][1]:
		x -= RARITY[r][1]
		r += 1
	var l := []
	for i in LOOT.size(): if LOOT[i][1] == r: l.append(i)
	return l.pick_random()

func near_case(global_pos: Vector3) -> int:
	var p := root.to_local(global_pos)
	for c in cases:
		if Vector2(p.x - c.x, p.z - (info.doorz - 1)).length() < 4.2 and not c.moving: return c.k
	return -1

func open_case(i: int) -> Dictionary:
	var c: Dictionary = cases[i]
	if c.st != "sealed" or c.moving: return {}
	c.st = "open"
	c.t = 0.0
	if c.view != null: c.view.queue_free()
	c.view = nd("Loot_%d" % (c.loot + 1)).duplicate()
	root.add_child(c.view)
	c.view.position.x += c.x - float(info.cx[c.loot])
	c.view.visible = true
	play_anim("Case_%d_Open" % (i + 1))
	var l := {"name": LOOT[c.loot][0], "rarity": LOOT[c.loot][1], "rarity_name": RARITY[LOOT[c.loot][1]][0]}
	case_opened.emit(i, l)
	return l

func close_case(i: int) -> void:
	if cases[i].st == "open":
		cases[i].st = "due"
		play_anim("Case_%d_Open" % (i + 1), false)

func _straddle(dt: float) -> void:
	var d := straddle
	var rest: float = float(info.G) + 0.05
	var pl = _player_local()
	for c in cases:
		if c.st == "open":
			c.t += dt
			if c.t > 20 and (pl == null or Vector2(pl.x - c.x, pl.z - 112).length() > 13): close_case(c.k)
	if d.q.is_empty():
		if not running: return
		for c in cases:
			if c.st == "due" and anim_shut("Case_%d_Open" % (c.k + 1)):
				d.k = c.k
				if c.view != null:
					c.view.queue_free()
					c.view = null
				var hi: float = float(info.G) + 6.4
				var car := rest + 3.3 + H
				d.q = [["y", hi], ["x", c.x], ["z", info.caseZ], ["y", rest + H], ["grab", 0], ["y", car], ["z", info.crabZ], ["x", info.hangar[0]], ["z", info.hangar[1]], ["y", rest + H], ["wait", 5], ["roll", 0], ["y", car], ["z", info.crabZ], ["x", c.x], ["z", info.caseZ], ["y", rest + H], ["drop", 0], ["y", hi], ["z", info.crabZ], ["x", 127.0]]
				break
		if d.q.is_empty(): return
	var a: String = d.q[0][0]
	var t: float = d.q[0][1]
	var c: Dictionary = cases[d.k]
	var ok := false
	match a:
		"x", "z":
			if pl != null and pl.y < info.G + 3 and absf(pl.x - d.x) < 4.6 and absf(pl.z - d.z) < 8.5: return
			d[a] = move_toward(d[a], t, (4.2 if a == "x" else 3.0) * dt)
			ok = absf(d[a] - t) < 0.005
		"y":
			d.y = move_toward(d.y, t, 2.2 * dt)
			ok = absf(d.y - t) < 0.005
		"wait":
			d.w += dt
			ok = d.w > t
			if ok: d.w = 0.0
		"grab":
			d.has = true
			c.moving = true
			ok = true
		"roll":
			c.loot = roll_loot()
			stat.cases += 1
			ok = true
		"drop":
			d.has = false
			c.moving = false
			c.st = "sealed"
			for q in c.parts: q[0].position = q[1]
			ok = true
	if d.has:
		var off := Vector3(d.x - c.x, d.y - H - rest, d.z - float(info.caseZ))
		for q in c.parts: q[0].position = q[1] + off
	if ok: d.q.pop_front()
	_apply_straddle()

func _apply_straddle() -> void:
	straddle.node.position = Vector3(straddle.x, 0, straddle.z)
	nd("Straddle_1_Spreader").position.y = straddle.y
	nd("Straddle_1_Rope").scale.y = maxf(0.05, float(info.straddleTop) - 0.5 - straddle.y - 1.6)

# ---------------------------------------------------------------- ручное управление краном
func take_crane(n: String) -> bool:
	var c: Dictionary = cranes[n]
	c.manual = true
	return c.task.is_empty()

func release_crane(n: String) -> void:
	if cranes[n].load == null: cranes[n].manual = false

func _over(a: float, b: float, x: float, z: float) -> bool: return absf(a - x) < 12.1 and absf(b - z) < 2.3

func support(x: float, z: float, me: Node3D = null) -> float:
	var h: float = float(info.G) + 0.05 if z > 1.4 else -6.0
	var sz: float = info.ship[1]
	if ship_in and absf(z - sz) < 12.6 and absf(x - info.ship[0]) < 78:
		var a: float = x - info.ship[0] + 71.6
		h = SHIP_TOP if absf(z - sz) < 9.7 and a > 34 and a < 101.2 else 44.0 if a < 34.2 else 22.0
	if ship_in and deck.is_valid() and z < -2: h = maxf(h, deck.call(x, z))
	for s in info.stacks: if _over(s[0], s[1], x, z): h = maxf(h, s[2])
	for b in boxes: if b != me and _over(b.position.x, b.position.z, x, z): h = maxf(h, b.position.y + H)
	return h

func move_crane(n: String, dx: float, dz: float, dy: float, dt: float) -> void:
	var c: Dictionary = cranes[n]
	if not c.task.is_empty(): return
	var bottom: float = c.y - (H if c.load != null else 0.0)
	var x := clampf(c.x + dx * 7 * dt, c.xr[0], c.xr[1])
	var ok := support(x, c.z, c.load) <= bottom + 0.06
	for k in cranes:
		var o: Dictionary = cranes[k]
		if o.name != n and o.bz == c.bz and absf(o.x - x) < 24 and absf(o.x - x) < absf(o.x - c.x): ok = false
	if ok: c.x = x
	var z := clampf(c.z + dz * 9 * dt, c.zr[0], c.zr[1])
	if support(c.x, z, c.load) <= bottom + 0.06: c.z = z
	var low := support(c.x, c.z, c.load) + (H if c.load != null else 0.0)
	c.y = clampf(c.y + dy * 8 * dt, minf(c.y, low), c.max)
	_set_crane(c)

func grab_crane(n: String) -> String:
	var c: Dictionary = cranes[n]
	if not c.task.is_empty(): return "Кран занят"
	if c.load == null:
		for b in boxes:
			if moving(b) or reserved.has(b) or top_at(b.position.x, b.position.z) != b: continue
			if absf(b.position.x - c.x) < 1.3 and absf(b.position.z - c.z) < 0.9 and absf(c.y - b.position.y - H) < 1.2:
				c.x = b.position.x
				c.z = b.position.z
				c.y = b.position.y + H
				c.load = b
				_set_crane(c)
				return "Контейнер взят"
		return "Наведи захват на контейнер и опусти его на крышу"
	var p := Vector2(c.x, c.z)
	if c.z < -2 and not ship_in: return "Судно в рейсе, ставить некуда"
	if absf(c.z - info.ship[1]) < 12.6:
		var bx := 1e9
		var bz := 1e9
		for q in bays(): if absf(q - c.x) < absf(bx - c.x): bx = q
		for q in rows(): if absf(q - c.z) < absf(bz - c.z): bz = q
		if absf(bx - c.x) > 2.2: return "Сюда ставить нельзя"
		p = Vector2(bx, bz)
	else:
		for b in boxes: if b != c.load and absf(b.position.x - c.x) < 2 and absf(b.position.z - c.z) < 1.3: p = Vector2(b.position.x, b.position.z)
		for s in info.stacks: if absf(s[0] - c.x) < 2 and absf(s[1] - c.z) < 1.3: p = Vector2(s[0], s[1])
	var y := support(p.x, p.y, c.load)
	if y < 0 or y > 20: return "Сюда ставить нельзя"
	if absf(c.y - H - y) > 1.3: return "Опусти ниже, до опоры"
	c.load.position = Vector3(p.x, y, p.y)
	c.x = p.x
	c.z = p.y
	c.y = y + H
	c.load = null
	_set_crane(c)
	return "Контейнер поставлен"
