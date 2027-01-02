extends Control
# лаунчер ONYX: главный экран, обновления, сервер, донат, настройки, вход с именем
const SERVERS := [{"id": "alpha", "n": "ALPHA", "on": 0, "max": 1000, "note": "одиночка"}] # новый сервер добавляется одной строкой
const NEWS := [["2 января", "Курсы у главного входа", "Зелёный круг курсов теперь стоит у дверей Университета, между колоннами. Раньше он по ошибке был позади здания. Метка «Университет» на карте ведёт прямо к нему. Все круги стали ярче, над каждым висит стрелка."], ["2 января", "Фура, курсы и работа", "В Университете открылись платные курсы: три урока и тест из десяти вопросов. Сертификат капитана или категория CE, и можно идти на работу: зарплата приходит на карту, налоги сразу уходят на госсчёт. У порта построена база дальнобойщиков: садись в тягач, цепляй полуприцеп и вези груз в любое из одиннадцати мест, хоть в Буковель, хоть на Нюрбургринг. В «Стакане» можно открыть и транспортную компанию: тягачи с водителями ездят сами, а с правами CE ты возишь грузы сам."], ["2 января", "Мегабанк, своя СК и автосалон", "Готовых машин больше нет: они продаются в автосалоне ONYX AUTO у восточного кольца. Заезжай в круг у входа, внутри восемь машин с ценами, скоростью, разгоном, массой и приводом. В телефоне появился «Мегабанк»: карта, вклад, кредит и госсчёт, куда уходят все налоги. Онлайн-покупки оплачиваются только картой, наличные вноси в банкоматах. В «Стакане» можно открыть судоходную компанию: до одиннадцати судов пяти типов, прокачка отделов, рынок фрахта, налоги, хорошие дни и убыточные. Посылки из «Маркета» забирай на почте."], ["2 января", "Контейнеровоз можно купить", "Порт отдыхает: машины и краны стоят, но кранами можно управлять самому, а контейнеры открывать. Контейнеровоз у причала теперь продаётся: приложение «Маркет», 12 000 000 ₴ или лизинг. Дальше работает приложение «Флот»: контракты, топливо, зарплаты, ремонт, страховка и события в море. Рейсы идут по настоящим часам, даже когда игра закрыта. На борту можно проверить груз и двигатель, отдать якорь, спустить шлюпку и самому вывести судно в море."], ["1 января", "Морской порт", "К западу от города открылся порт: контейнеровоз, по которому можно ходить, краны под управлением, открытие контейнеров, шлюпки и грузовики. Дорога идёт от Малой мечети, есть метка на карте."], ["1 января", "Здания по твоим фото", "Супермаркет, торговый центр, горсовет, собор, морвокзал, «Стакан», ж/д вокзал и Малая мечеть сделаны заново по фотографиям. Новые места: Дворец спорта, университет, Привет Банк, Nenova Poshta, «Хлебный Дворик», ТЦ «Гривна», катер № 134 и знак на въезде."], ["1 января", "Новый Измаил", "Город стал компактнее и ближе к настоящей схеме улиц. «Таврия», «Дельта» и кинотеатр теперь в одном ряду у кольца на площади Мира. Появились девятиэтажки с аркой, отдельный выезд к Нюрбургрингу и новая карта."], ["31 декабря", "Измаил по-настоящему", "14 домов построены по фотографиям настоящего Измаила: Музей Суворова, Музей Придунавья, старая ратуша, отель «Бессарабия», школа № 2, лицей и другие. Остальные старые дома переделаны в том же стиле."], ["31 декабря", "Большая уборка багов", "Дорога до трека больше не засыпана снегом и не проваливается у трассы. Дома убраны с дорог. Машины не врезаются в пустоту на подъёмах, Порше не зависает в сугробах. Горная дорога в Стамбуле открыта."], ["31 декабря", "Новое управление", "Машины поворачивают точнее. В настройках режимы «Город», «Трек» и «Дрифт», руль крутится на 200°."], ["31 декабря", "Трасса и концерт", "Дорога до трека и сам трек без провалов, новый тоннель. Концерт в полутьме: новые прожекторы, лазеры, салюты и моменты на полной громкости. Стамбул на картах в машинах."], ["31 декабря", "Нюрбургринг и Порше", "Дорога за «ТАВРИЕЙ» ведёт через тоннель на трассу: круг на время, призрак и гонка. Порше GT3 RS, стейджи 1, 2, 3 и геймпад."], ["31 декабря", "Стадион и концерт", "Стадион Бешикташ на набережной Стамбула. Концерт под твои песни покупается в «Донате»."], ["31 декабря", "Буковель", "Ускорение до 250 км/ч, сальто и трамплины, новые лыжи, сноуборд, снегоход и тарзанка."], ["30 декабря", "Салон и резина", "Коробка передач, радио со своими песнями, парктроник, зимние шины и багажник на крышу."], ["28 декабря", "Новый Стамбул", "Галатская башня с подъёмом на балкон, улицы с лавками, набережная, трамвай, горы и пляж."], ["28 декабря", "Оружие и тир", "Автомат, пистолет и ружьё, прицел, присед и кувырки. Тир рядом с «ТАВРИЕЙ В»."], ["28 декабря", "Стамбул", "Новый берег за морем. Туда ходит паром «Измаил-Стамбул», билеты в кассе порта."], ["28 декабря", "Открыт сервер ALPHA", "Пока это одиночная игра: ты в мире один, прогресс хранится на твоём устройстве."], ["Зимний сезон", "Курорт Буковель", "Лыжи, сноуборд, снегоход, подъёмник до вершины и северное сияние."], ["Зимний сезон", "Живой город", "Прохожие, светофоры, знаки и навигатор с маршрутом."], ["Зимний сезон", "Зима на дорогах", "Метель, сугробы и проколы колёс. Колесо можно поменять самому."]]
const NAV := [["home", "Главная"], ["upd", "Обновления"], ["srv", "Серверы"], ["don", "Донат"], ["opt", "Настройки"]]
const DON := [["Кристаллы и деньги", "Бери бесплатно и сколько угодно раз"], ["Оружие и наборы", "Автомат, пистолет, ружьё, чемодан и домкрат"], ["Герои", "Зимний и Данубий уже открыты"]]
const PAN := Color(0.071, 0.039, 0.169, 0.93); const RIM := Color("#a98be0"); const HI := Color("#5a1fc4"); const PINK := Color("#c07bff"); const DIM := Color("#b9add8")
var S; var pg := "home"; var hit := []; var u := 1.0; var W := 956.0; var L := 10.0; var Rr := 14.0; var f: Font; var fb: Font; var fr: FontVariation; var ic := {}; var A1: Texture2D; var A2: Texture2D; var ent := false; var tab := 0; var ed: LineEdit; var err := ""; var T := 0.0; var fd := 0.0; var fl := []; var scr := 0.0; var smax := 0.0; var dn = null; var mv := 0.0; var toast := ""; var tt := 0.0; var go_ := false; var drag_v := false; var mus: AudioStreamPlayer; var nx := "Привет"; var out := 0.0; var LN
func _ready():
	set_anchors_preset(PRESET_FULL_RECT)
	S = load("res://state.gd").new()
	LN = S.d.get("ln", {})
	for q in [["vol", 0.6], ["mute", false], ["snow", true], ["place", "izmail"]]:
		if not LN.has(q[0]):
			LN[q[0]] = q[1]
	S.d.ln = LN; f = load("res://data/Inter-Medium.otf"); fb = load("res://data/Inter-SemiBold.otf"); fr = FontVariation.new(); fr.base_font = load("res://lau/ru.woff2"); fr.fallbacks = [load("res://lau/la.woff2"), fb]
	for k in ["home", "upd", "srv", "don", "opt", "server", "back", "check", "mus_on", "mus_off", "play", "user", "d0", "d1", "d2"]: ic[k] = load("res://lau/%s.svg" % k)
	A1 = load("res://lau/onyx-load.webp")
	A2 = load("res://lau/onyx-menu.webp")
	for i in 110:
		var z = pow(randf(), 2.4)
		fl.append([randf(), randf(), z, randf() * TAU, 0.5 + randf() * 0.8])
	ed = LineEdit.new()
	ed.max_length = 18
	ed.placeholder_text = "Введи имя"
	ed.text = String(S.d.get("nick", ""))
	ed.add_theme_font_override("font", fb)
	for q in ["normal", "focus"]:
		ed.add_theme_stylebox_override(q, StyleBoxEmpty.new())
	ed.add_theme_color_override("font_placeholder_color", Color("#9c8fc0")); ed.visible = false; ed.text_changed.connect(func(_t): err = ""); ed.text_submitted.connect(func(_t): ed.release_focus()); add_child(ed)
	var r = get_tree().root; mus = r.get_node_or_null("Mus_")
	if mus == null:
		mus = AudioStreamPlayer.new(); mus.name = "Mus_"; var m = load("res://lau/music.mp3"); m.loop = true; m.loop_offset = 0.25; mus.stream = m; r.add_child.call_deferred(mus); mus.ready.connect(func(): mus.play())
	lvl()
func lvl(): mus.volume_db = linear_to_db(maxf(0.0001, 0.0 if LN.mute else pow(LN.vol, 1.6)))
func _process(dt):
	T += dt; fd = minf(1, fd + dt * 2.2) if ent else maxf(0, fd - dt * 2.2); tt -= dt; var vs = get_viewport_rect().size.max(Vector2(200, 100)); u = vs.y / 440.0; W = vs.x / u; L = 10.0; Rr = 14.0
	if OS.get_name() == "iOS": var w = Vector2(DisplayServer.window_get_size()); var a = DisplayServer.get_display_safe_area(); var k = W / maxf(w.x, 1); L = maxf(L, a.position.x * k); Rr = maxf(Rr, (w.x - a.end.x) * k)
	if LN.snow:
		for q in fl:
			q[1] += dt * (0.028 + q[2] * 0.075); q[0] += dt * ((0.010 + 0.008 * sin(T / 5.2)) * (0.5 + q[2]) + 0.010 * sin(T * q[4] + q[3]))
			if q[1] > 1.03: q[1] = -0.03; q[0] = randf()
			if q[0] > 1.03: q[0] = -0.03
	if go_:
		out += dt * 2.4
		if out > 1.0: go_ = false; get_tree().change_scene_to_file("res://load.tscn")
	ed.visible = ent and tab == 0 and not go_
	if ed.visible:
		var p = pan()
		ed.position = (p.position + Vector2(56, 66)) * u
		ed.size = Vector2(p.size.x - 88, 48) * u
		ed.add_theme_font_size_override("font_size", int(17 * u))
	queue_redraw()
func pan() -> Rect2: var w = clampf(W * 0.36, 340, 420); return Rect2(W - Rr - 24 - w, 66, w, 308)
func bx(r: Rect2, c, rad := 14.0, b := 1.5, bc := RIM):
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(int(rad)); s.set_border_width_all(int(ceil(b)) if b > 0 else 0); s.border_color = bc; s.corner_detail = 10; draw_style_box(s, r)
func tx(t, p, z, c := Color.WHITE, ft = null, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT): draw_string(f if ft == null else ft, p, t, al, w, z, c)
func para(t, p, w, z, c) -> float: draw_multiline_string(f, p + Vector2(0, z), t, HORIZONTAL_ALIGNMENT_LEFT, w, z, -1, c); return f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, z).y + 4
func icn(k, r: Rect2, c := Color.WHITE): draw_texture_rect(ic[k], r, false, c)
func zone(r, fn): hit.append([r, fn])
func cover(t, foc: Vector2, a):
	var ts = t.get_size(); var k = maxf(W / ts.x, 440.0 / ts.y); var s = ts * k; draw_texture_rect(t, Rect2((Vector2(W, 440) - s) * foc, s), false, Color(1, 1, 1, a))
func big(r: Rect2, t, fn): # фиолетовая кнопка
	var g := PackedVector2Array(); bx(r.grow(5), Color(0.55, 0.24, 1.0, 0.20), 17, 0); bx(r, Color("#8433ff"), 12, 1.5, Color("#e0c4ff")); bx(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, r.size.y * 0.5)), Color(1, 1, 1, 0.10), 10, 0)
	var z = 24 if r.size.y > 56 else 20; var w = fr.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; var x = r.get_center().x - (w + 28) / 2; icn("play", Rect2(x, r.get_center().y - 10, 20, 20)); tx(t, Vector2(x + 28, r.get_center().y + z * 0.36), z, Color.WHITE, fr); zone(r, fn)
func seg(x, y, w, opts, cur, fn):
	var n = opts.size(); var k = (w - 6 * (n - 1)) / n
	for i in n: var r = Rect2(x + i * (k + 6), y, k, 44); var on = opts[i][0] == cur; bx(r, HI if on else Color("#080418"), 10, 2 if on else 1.5, PINK if on else Color("#6a55a0")); tx(opts[i][1], Vector2(r.position.x, y + 28), 15, Color.WHITE if on else DIM, fb, k, HORIZONTAL_ALIGNMENT_CENTER); zone(r, fn.bind(opts[i][0]))
func srv(x, y, w, h, _b):
	var s = SERVERS[0]; bx(Rect2(x, y, w, h), Color("#43199a"), 12, 2, PINK); icn("server", Rect2(x + 14, y + h / 2 - 15, 30, 30), Color("#dcb8ff")); tx(s.n, Vector2(x + 58, y + h / 2 - 3), 20, Color.WHITE, fr); tx("Мест %d/%d (%s)" % [s.on, s.max, s.note], Vector2(x + 58, y + h / 2 + 19), 15, Color("#e2d6ff")); draw_circle(Vector2(x + w - 24, y + h / 2), 12, Color.WHITE, true, -1, true); icn("check", Rect2(x + w - 32, y + h / 2 - 8, 16, 16), HI)
func _draw():
	hit.clear()
	draw_set_transform(Vector2.ZERO, 0, Vector2(u, u))
	draw_rect(Rect2(0, 0, W, 440), Color("#0a0618"))
	cover(A1, Vector2(0.5, 0.08), 1.0)
	if fd > 0:
		cover(A2, Vector2(0.6, 0.10), fd)
	if LN.snow:
		for q in fl:
			var r = 1.0 + q[2] * 4.2
			draw_circle(Vector2(q[0] * W, q[1] * 440), r, Color(1, 1, 1, 0.20 if q[2] > 0.6 else 0.62), true, -1, true)
	if ent: enter_()
	else: home_()
	if tt > 0: var w = fb.get_string_size(toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 36; bx(Rect2(W / 2 - w / 2, 12, w, 40), Color.WHITE, 12, 0); tx(toast, Vector2(W / 2 - w / 2, 37), 15, Color("#2a1260"), fb, w, HORIZONTAL_ALIGNMENT_CENTER)
	if go_: draw_rect(Rect2(0, 0, W, 440), Color(0.04, 0.02, 0.09, clampf(out, 0, 1)))
func home_():
	var x0 = L + 106.0; var sd = clampf(W * 0.27, 236, 300)
	if pg == "home":
		var r = Rect2(W - Rr - sd, 12, sd, 344); bx(r, PAN, 16); tx("Обновления", r.position + Vector2(16, 30), 18, Color.WHITE, fr); var y = r.position.y + 42
		for i in 2:
			var q = NEWS[i]
			tx(q[0], Vector2(r.position.x + 16, y + 13), 13, Color("#d29bff"), fb)
			tx(q[1], Vector2(r.position.x + 16, y + 32), 17, Color.WHITE, fb)
			var h = para(q[2], Vector2(r.position.x + 16, y + 37), sd - 32, 14, Color("#d3c8ee"))
			y += 34 + h + 8
			if i < 1:
				draw_line(Vector2(r.position.x + 16, y), Vector2(r.end.x - 16, y), Color(1, 1, 1, 0.14))
				y += 8
		var a = Rect2(r.position.x, r.end.y - 42, sd, 42); bx(a, Color(0.071, 0.039, 0.169, 1.0), 16, 0); tx("Все обновления", a.position + Vector2(16, 26), 15, Color("#d9b3ff"), fb); zone(a, func(): go("upd"))
	else:
		var P = Rect2(x0, 12, W - Rr - x0, 344); bx(P, PAN, 16)
		match pg:
			"upd":
				var y = [P.position.y + 48 - scr, P.position.y + 48 - scr]; var cw = (P.size.x - 60) / 2
				for i in NEWS.size():
					var c = i % 2; var X = P.position.x + 18 + c * (cw + 26); var q = NEWS[i]; var h = f.get_multiline_string_size(q[2], HORIZONTAL_ALIGNMENT_LEFT, cw, 15).y; var Y = y[c]
					if Y > P.position.y + 30 and Y + h + 40 < P.end.y: tx(q[0], Vector2(X, Y + 13), 13, Color("#d29bff"), fb); tx(q[1], Vector2(X, Y + 32), 17, Color.WHITE, fb); para(q[2], Vector2(X, Y + 35), cw, 15, Color("#d3c8ee"))
					y[c] = Y + h + 56
				smax = maxf(0, maxf(y[0], y[1]) + scr - P.end.y + 8); tx("Обновления", P.position + Vector2(18, 30), 18, Color.WHITE, fr)
			"srv": tx("Выбор сервера", P.position + Vector2(18, 30), 18, Color.WHITE, fr); srv(P.position.x + 20, P.position.y + 56, minf(520, P.size.x - 40), 76, true); tx("Новые серверы появятся здесь, когда игра станет онлайн.", P.position + Vector2(22, 162), 14, DIM)
			"don":
				tx("Донат", P.position + Vector2(18, 30), 18, Color.WHITE, fr); tx("Всё бесплатно. Настоящие деньги не списываются. Забрать можно в игре: планшет, раздел «Донат».", P.position + Vector2(18, 54), 14, DIM); var cw = (P.size.x - 60) / 3
				for i in 3: var r = Rect2(P.position.x + 18 + i * (cw + 12), P.position.y + 70, cw, 250); bx(r, Color("#2f1674"), 14, 1.5, Color("#8b67d6")); var t = ic["d%d" % i]; var iw = minf(cw * 0.75, 170); var ih = iw * t.get_height() / t.get_width(); draw_texture_rect(t, Rect2(r.get_center().x - iw / 2, r.position.y + 14, iw, ih), false); tx(DON[i][0], Vector2(r.position.x, r.position.y + 166), 17, Color.WHITE, fb, cw, HORIZONTAL_ALIGNMENT_CENTER); draw_multiline_string(f, Vector2(r.position.x + 12, r.position.y + 188), DON[i][1], HORIZONTAL_ALIGNMENT_CENTER, cw - 24, 14, -1, Color("#d3c8ee")); tx("Бесплатно", Vector2(r.position.x, r.end.y - 14), 15, Color("#ffd76a"), fb, cw, HORIZONTAL_ALIGNMENT_CENTER)
			"opt":
				tx("Настройки", P.position + Vector2(18, 30), 18, Color.WHITE, fr); var x = P.position.x + 20; var w = minf(620, P.size.x - 40); var y = P.position.y + 44; bx(Rect2(x, y, w, 46), Color("#080418"), 12, 1.5, Color("#6a55a0")); tx("Музыка", Vector2(x + 14, y + 29), 15, DIM); var a = x + 90; var b = x + w - 22; var v = 0.0 if LN.mute else float(LN.vol); draw_line(Vector2(a, y + 23), Vector2(b, y + 23), Color(1, 1, 1, 0.25), 6, true); draw_line(Vector2(a, y + 23), Vector2(lerpf(a, b, v), y + 23), Color("#b45cff"), 6, true); draw_circle(Vector2(lerpf(a, b, v), y + 23), 9, Color.WHITE, true, -1, true); sl = [Rect2(a - 14, y, b - a + 28, 46), a, b]
				tx("Графика в игре", Vector2(x + 2, y + 68), 14, DIM); seg(x, y + 76, w, [[0.65, "Плавно"], [0.85, "Авто"], [1.0, "Чётко"]], S.d.set.get("res", 0.85), func(k): S.d.set.res = k; S.save()); tx("Снег в лаунчере", Vector2(x + 2, y + 142), 14, DIM); seg(x, y + 150, w, [[true, "Идёт"], [false, "Выключен"]], LN.snow, func(k): LN.snow = k; S.save()); tx("Музыка: «Щедрик» Николая Леонтовича", Vector2(x + 2, y + 222), 13, Color(DIM, 0.8))
	# меню слева
	draw_rect(Rect2(0, 0, L + 92, 440), Color(0.051, 0.027, 0.141, 0.91)); draw_line(Vector2(L + 92, 0), Vector2(L + 92, 440), Color("#6a55a0"), 1.5)
	for i in 5:
		var r = Rect2(L, 60 + i * 65, 86, 58)
		var on = pg == NAV[i][0]
		if on:
			bx(r, HI, 12, 0)
		icn(NAV[i][0], Rect2(r.position.x + 31, r.position.y + 7, 24, 24), Color.WHITE if on else DIM)
		tx(NAV[i][1], Vector2(r.position.x, r.position.y + 47), 12, Color.WHITE if on else DIM, fb, 86, HORIZONTAL_ALIGNMENT_CENTER)
		zone(r, go.bind(NAV[i][0]))
		if i == 1 and S.d.ln.get("seen", "") != NEWS[0][1]:
			draw_circle(r.position + Vector2(62, 10), 5, Color("#ff4f7b"), true, -1, true)
	if pg == "home": music(Vector2(L + 106, 12))
	# внизу: сервер и «Играть»
	var pr = Rect2(W - Rr - sd, 368, sd, 60); big(pr, "Играть", enter); var ar = Rect2(pr.position.x - 214, 368, 202, 60); bx(ar, PAN, 12); icn("server", Rect2(ar.position.x + 14, 385, 26, 26), Color("#dcb8ff")); tx(SERVERS[0].n, ar.position + Vector2(52, 27), 18, Color.WHITE, fr); tx("Мест %d/%d" % [SERVERS[0].on, SERVERS[0].max], ar.position + Vector2(52, 47), 14, Color("#d6caf2")); zone(ar, go.bind("srv"))
var sl = null
func music(p): var r = Rect2(p, Vector2(48, 48)); bx(r, PAN, 14); icn("mus_off" if LN.mute else "mus_on", Rect2(p + Vector2(12, 12), Vector2(24, 24))); zone(r, func(): LN.mute = not LN.mute; S.save(); lvl())
func go(k):
	pg = k
	scr = 0.0
	smax = 0.0
	sl = null
	if k == "upd":
		LN.seen = NEWS[0][1]
		S.save()
func enter(): ent = true; tab = 0; err = ""
func enter_():
	var P = pan(); bx(P, Color(0.071, 0.039, 0.169, 0.95), 18); var nick = String(S.d.get("nick", "")); tx("С возвращением на ONYX RP!" if nick != "" else "Добро пожаловать на ONYX RP!", Vector2(P.position.x, P.position.y - 14), 20, Color.WHITE, fr, P.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	icn("back", Rect2(P.position + Vector2(16, 20), Vector2(24, 24))); var x = P.position.x + 20; var w = P.size.x - 40; var tw = (w - 60) / 2
	for i in 2: var r = Rect2(x + 34 + i * tw, P.position.y + 8, tw, 46); tx(["Игра", "Герой"][i], r.position + Vector2(0, 29), 15, Color.WHITE if tab == i else DIM, fb, tw, HORIZONTAL_ALIGNMENT_CENTER); draw_line(Vector2(r.position.x, r.end.y), r.end, PINK if tab == i else Color(1, 1, 1, 0.15), 3 if tab == i else 1); zone(r, func(): tab = i; ed.release_focus())
	zone(Rect2(P.position, Vector2(52, 58)), func(): ent = false; ed.release_focus()); var y = P.position.y + 66
	if tab == 0:
		bx(Rect2(x, y, w, 48), Color("#080418"), 12, 2 if err != "" else 1.5, Color("#ff5a7a") if err != "" else Color("#6a55a0")); icn("user", Rect2(x + 10, y + 14, 20, 20), Color("#cdb8ff")); tx(err if err != "" else "Сервер", Vector2(x + 2, y + 68), 14, Color("#ff9db1") if err != "" else DIM); srv(x, y + 78, w, 78, true); big(Rect2(x, y + 176, w, 54), "Войти в игру", start)
	else:
		tx("Персонаж", Vector2(x + 2, y + 12), 14, DIM); seg(x, y + 20, w, [[0, "Зимний"], [1, "Данубий"]], int(S.d.get("skin", 0)), func(k): S.d.skin = k; S.save()); tx("Где появиться", Vector2(x + 2, y + 92), 14, DIM); seg(x, y + 100, w, [["izmail", "Измаил"], ["bukovel", "Буковель"], ["ist", "Стамбул"]], LN.place, func(k): LN.place = k; S.save()); big(Rect2(x, y + 176, w, 54), "Войти в игру", start)
	music(Vector2(L + 4, 380))
func start():
	var n = ed.text.strip_edges()
	if n.length() < 2: tab = 0; err = "Введи имя, хотя бы 2 символа"; return
	ed.release_focus(); S.d.nick = n; S.save(); go_ = true; out = 0.0
func _input(e):
	if go_: return
	if e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == 1 and not DisplayServer.is_touchscreen_available():
		var p = e.position / u
		if e.pressed:
			dn = p
			mv = 0.0
			drag_v = sl != null and pg == "opt" and not ent and sl[0].has_point(p)
			if drag_v:
				slide(p.x)
		elif dn != null:
			if drag_v: S.save()
			elif mv < 14:
				if ed.visible and Rect2(ed.position, ed.size).has_point(e.position): ed.grab_focus(); dn = null; return
				for i in range(hit.size() - 1, -1, -1):
					if hit[i][0].has_point(p):
						hit[i][1].call()
						break
			dn = null; drag_v = false
	elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and dn != null:
		var d = e.relative / u
		mv += d.length()
		if drag_v:
			slide(e.position.x / u)
		elif pg == "upd" and not ent: scr = clampf(scr - d.y, 0, smax)
func slide(x): LN.vol = clampf((x - sl[1]) / (sl[2] - sl[1]), 0, 1); LN.mute = false; lvl()
