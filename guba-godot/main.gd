extends Node3D
const SEAT := Vector2(0.38, -0.20)
const IN := Vector2(1.22, -0.06)
const STA := Vector2(-1325, 16.5)
const PAINT := {1: Color("#0f1113")}
var w; var hero; var cars := []; var ci := 5; var cam: Camera3D; var sun: DirectionalLight3D; var env: Environment; var spots := []; var ui
var mode := "foot"; var sp := 0.0; var vy := 0.0; var air := false; var leap := false; var jq := 0.0; var turn := 0.0; var run := false
var yaw := 0.35; var pit := 0.13; var drag := 0.0; var dist := 4.4; var cd := 7.0; var view := 0; var first := true; var shake := 0.0; var look := Vector3.ZERO; var lp = null; var L := Vector3.ZERO
var S; var outs := []; var izm; var cab; var urb; var touch; var life; var ext; var scr; var fun; var fix; var izm_in := Vector2.ZERO; var menu; var sm := 0.0; var smt := 0.0; var fx := []; var trk: MultiMesh; var tri := 0; var trl := []; var buk; var fadeq = null; var inp := Vector2.ZERO; var gas := 0.0; var brake := 0.0; var hb := false; var seq = null; var night := 0.0; var nt := 0.0; var T := 0.0; var lt := 0.0; var bk := 0.0; var skym: ShaderMaterial; var ring: MeshInstance3D; var beam: SpotLight3D
var aur_ := 0.0; var pools: MultiMeshInstance3D; var aud; var ist; var gun; var hd; var fig; var peds; var nav; var flakes: GPUParticles3D; var gbx; var rad; var tyr; var pad; var vw; var nur; var std; var port; var prt; var ckp; var sal; var rig; var nk := 0.0
func _ready():
	S = load("res://state.gd").new(); w = load("res://world.gd").new(); for q in ["city", "nature", "buk", "izd", "izn", "foto"]: var o = load("res://scn/%s.scn" % q).instantiate(); add_child(o); outs.append(o)
	for i in w.C.cars.size():
		var K = w.C.cars[i]; var c = {"K": K, "o": load("res://scn/car%d.scn" % i).instantiate(), "vf": 0.0, "vl": 0.0, "wheel": 0.0, "spin": 0.0, "roll": 0.0, "pitch": 0.0, "yaw": 0.0, "gy": 0.0, "gp": 0.0, "gr": 0.0, "op": {}, "N": {}, "sel": "P", "sang": 0.0}
		add_child(c.o); c.o.position = Vector3(K.x, 0, K.z); c.o.rotation.y = K.h
		for n in ["Root", "cab", "DoorFL", "DoorFR", "DoorRL", "DoorRR", "Hood", "Trunk", "SteeringWheel", "WheelFL", "WheelFR", "WheelRL", "WheelRR", "CalFL", "CalFR", "CalRL", "CalRR", "Far", "Shade"]: c.N[n] = c.o.find_child(n, true, false)
		c.N.Far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.sw = c.N.SteeringWheel.transform.basis if c.N.SteeringWheel else Basis(); c.op.DoorFL = Vector2.ZERO; cars.append(c); gy(c, -1.0)
	hero = load("res://hero.gd").new(); add_child(hero); hero.setup(); var h0 = w.mv(-10, 33.6); hero.position = Vector3(h0.x, w.floor_at(h0.x, h0.y), h0.y); hero.rotation.y = w.mvh(-10, 33.6, 2.9)
	ring = MeshInstance3D.new(); ring.mesh = load("res://scn/p_Ring.res"); ring.position = Vector3(2742, 0, 39.5); var rm := ShaderMaterial.new(); rm.shader = load("res://shd/ring.gdshader"); rm.set_shader_parameter("t_noise", load("res://tex/noise.png")); rm.render_priority = -10; ring.material_override = rm; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ring)
	light(); sounds(); cam = Camera3D.new(); cam.near = 0.1; cam.far = 7000; cam.keep_aspect = Camera3D.KEEP_HEIGHT; add_child(cam); cam.make_current()
	pad = load("res://pad.gd").new(); pad.setup(self); vw = load("res://view.gd").new(); vw.setup(self); ui = load("res://ui.gd").new(); ui.g = self; add_child(ui); buk = load("res://buk.gd").new(); add_child(buk); buk.setup(self); izm = load("res://izm.gd").new(); add_child(izm); izm.setup(self); menu = load("res://menu.gd").new(); menu.g = self; add_child(menu); menu.bank = load("res://bank.gd").new(S); menu.flt = load("res://fleet.gd").new(); menu.flt.setup(self, menu); menu.tk = load("res://tku.gd").new(); menu.tk.setup(self, menu, menu.flt); menu.jobs = load("res://jobs.gd").new(); menu.jobs.setup(self, menu, menu.flt); ist = load("res://ist.gd").new(); add_child(ist); ist.setup(self); w.ist = ist; port = load("res://port.gd").new(); add_child(port); port.setup(self); lamps(); ext = load("res://ext.gd").new(); add_child(ext); ext.setup(self); w.ext = ext; fun = load("res://fun.gd").new(); add_child(fun); fun.setup(self); fix = load("res://fix.gd").new(); add_child(fix); fix.setup(self); scr = load("res://scr.gd").new(); add_child(scr); scr.setup(self); carfx(); cab = load("res://cab.gd").new(); add_child(cab); cab.setup(self); life = load("res://life.gd").new(); add_child(life); life.setup(self); touch = load("res://touch.gd").new(); add_child(touch); touch.setup(self); urb = load("res://urb.gd").new(); add_child(urb); urb.setup(self); aud.setup(self); arrive.call_deferred(); hero.g = self; fig = load("res://fight.gd").new(); add_child(fig); fig.setup(self); gun = load("res://gun.gd").new(); add_child(gun); hd = load("res://hands.gd").new(); peds = load("res://peds.gd").new(); add_child(peds); peds.setup(self); nav = load("res://nav.gd").new(); nav.setup(self); port.late(); prt = load("res://prt.gd").new(); add_child(prt); prt.setup(self); ckp = load("res://ckp.gd").new(); add_child(ckp); ckp.setup(self); sal = load("res://sal.gd").new(); add_child(sal); sal.setup(self); rig = load("res://trk.gd").new(); add_child(rig); rig.setup(self); gun.setup(self); hd.setup(self); nur = load("res://nur.gd").new(); add_child(nur); nur.setup(self); std = load("res://std.gd").new(); add_child(std); std.setup(self); tyr = load("res://tyre.gd").new(); add_child(tyr); tyr.setup(self); gbx = load("res://gear.gd").new(); add_child(gbx); gbx.setup(self); rad = load("res://radio.gd").new(); add_child(rad); rad.setup(self); rig.back_(); apply(); mood(0.0)
func light():
	sun = DirectionalLight3D.new(); add_child(sun); sun.look_at_from_position(Vector3(-0.55, 0.50, 0.72) * 10, Vector3.ZERO); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 95.0; sun.directional_shadow_split_1 = 0.22; sun.directional_shadow_blend_splits = false; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.2; sun.directional_shadow_fade_start = 0.85; sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	env = Environment.new(); var s := Sky.new(); var m := ShaderMaterial.new(); m.shader = load("res://shd/sky.gdshader"); m.set_shader_parameter("s_day", load("res://tex/sky.png")); m.set_shader_parameter("s_night", load("res://tex/skyn.png")); m.set_shader_parameter("s_env", load("res://tex/env.png")); m.set_shader_parameter("s_day2", load("res://tex/skyb.png")); m.set_shader_parameter("s_night2", load("res://tex/skybn.png")); skym = m; s.sky_material = m; s.radiance_size = Sky.RADIANCE_SIZE_128; s.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY; env.sky = s; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 6.0
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_sky_affect = 0.0; env.fog_depth_curve = 1.0; env.fog_density = 1.0; env.fog_light_energy = 1.0; env.fog_sun_scatter = 0.0
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	for i in 6:
		var l := OmniLight3D.new(); l.omni_range = 23.0; l.light_color = Color("#ffe3b8"); l.light_energy = 0.0; l.omni_attenuation = 1.1; l.shadow_enabled = false; add_child(l); spots.append(l)
	beam = SpotLight3D.new(); beam.spot_range = 42.0; beam.spot_angle = 32.0; beam.spot_attenuation = 0.8; beam.light_color = Color("#eaf2ff"); beam.visible = false; add_child(beam)
	flakes = GPUParticles3D.new(); flakes.amount = 700; flakes.lifetime = 7.0; flakes.preprocess = 7.0; flakes.visibility_aabb = AABB(Vector3(-20, -12, -20), Vector3(40, 24, 40)); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(14, 6, 14); pm.direction = Vector3(0.3, -1, 0.1); pm.spread = 20.0; pm.initial_velocity_min = 0.6; pm.initial_velocity_max = 1.2; pm.gravity = Vector3.ZERO; pm.turbulence_enabled = false; flakes.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.03, 0.03); var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; fm.albedo_color = Color(1, 1, 1, 0.85); fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1, 0.5); var gr := Gradient.new(); gr.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)]); gt.gradient = gr; gt.width = 32; gt.height = 32; fm.albedo_texture = gt; q.material = fm; flakes.draw_pass_1 = q; add_child(flakes); blizzard()
func lamps(): # пятна света под каждым фонарём и ореол у лампы: видно и вдали
	var s := Shader.new(); s.code = "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled; global uniform float night; varying float d; varying flat float h; void vertex(){ h = INSTANCE_CUSTOM.x; if (h > 0.5) { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); } d = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; } void fragment(){ float r = length(UV - 0.5) * 2.0; float a = max(0.0, 1.0 - r); float p = h > 0.5 ? pow(a, 4.0) * 0.85 : a * a * (3.0 - 2.0 * a) * 0.42 * smoothstep(8.0, 40.0, d); ALBEDO = vec3(1.0, 0.78, 0.50) * p * night * (1.0 - smoothstep(420.0, 640.0, d)); FOG = vec4(0.0); }"
	var mt := ShaderMaterial.new(); mt.shader = s; mt.render_priority = 1; var q := QuadMesh.new(); q.material = mt; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = w.C.lamps.size() * 2
	for i in w.C.lamps.size():
		var p = w.C.lamps[i]; var y = w.floor_at(p[0], p[1]); var ax = w.floor_at(p[0] + 3, p[1]) - w.floor_at(p[0] - 3, p[1]); var az = w.floor_at(p[0], p[1] + 3) - w.floor_at(p[0], p[1] - 3); var n = Vector3(-ax / 6, 1, -az / 6).normalized(); var x = Vector3(1, 0, 0); x = (x - n * x.dot(n)).normalized(); var z = x.cross(n)
		var cr = p.size() > 3; mm.set_instance_transform(i * 2, Transform3D(Basis(x * 20, z * 20, n * 20) if not cr else Basis().scaled(Vector3.ONE * 0.001), Vector3(p[0], y + 0.09, p[1]))); mm.set_instance_custom_data(i * 2, Color(0, 0, 0)); mm.set_instance_transform(i * 2 + 1, Transform3D(Basis().scaled(Vector3.ONE * 2.6), Vector3(p[0], p[2] if p.size() > 2 else y + 6.6, p[1]))); mm.set_instance_custom_data(i * 2 + 1, Color(1, 0, 0))
	pools = MultiMeshInstance3D.new(); pools.multimesh = mm; pools.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(pools)
func arrive(): # имя, место старта, музыка лаунчера стихает
	var r = get_tree().root.get_node_or_null("Mus_"); if r != null: var tw = create_tween(); tw.tween_property(r, "volume_db", -60.0, 3.0); tw.tween_callback(r.queue_free)
	var P = {"bukovel": Vector3(2742, 0, 118), "ist": Vector3(-980, 0, 1142)}.get(S.d.get("ln", {}).get("place", "izmail"))
	if P != null: hero.position = Vector3(P.x, w.floor_at(P.x, P.z), P.z); first = true
	tag = Label3D.new(); tag.text = String(S.d.get("nick", "")); tag.font = ui.f; tag.font_size = 64; tag.pixel_size = 0.0024; tag.outline_size = 14; tag.modulate = Color(1, 1, 1, 0.92); tag.outline_modulate = Color(0.10, 0.03, 0.22, 0.85); tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.position = Vector3(0, 2.02, 0); tag.visibility_range_end = 40; hero.add_child(tag)
var tag = null
var dark_ := 0.0; var amb0 := 1.0
func std_dark(k): # полутьма на концерте
	var d = move_toward(dark_, k, dt_ * 0.8 if k > 0 else 1.0)
	if d != dark_: dark_ = d; std.lamps(d); amb()
func mood(k):
	night = k; RenderingServer.global_shader_parameter_set("night", k); amb()
func amb():
	var k = night; var g = bk; sun.light_energy = lerpf(lerpf(1.25, 1.12, g), 0.44, k); sun.light_color = Color("#ffe6c4").lerp(Color("#9db4e8"), k); env.tonemap_exposure = lerpf(0.86, 1.62, k)
	var c = Color("#c9d7e6").lerp(Color("#cfdce9"), g).lerp(Color("#39435f").lerp(Color("#2c3a60"), g), k); env.fog_light_color = c; env.fog_light_energy = lerpf(1.35, 0.42, k); env.fog_depth_begin = lerpf(lerpf(110, 260, g), lerpf(80, 180, g), k); env.fog_depth_end = lerpf(lerpf(360, 2600, g), lerpf(230, 1500, g), k); 
	if isb > 0: env.fog_depth_begin = lerpf(env.fog_depth_begin, lerpf(260, 150, k), isb); env.fog_depth_end = lerpf(env.fog_depth_end, lerpf(1050, 620, k), isb); env.fog_light_color = c.lerp(Color("#c4dcec").lerp(Color("#33405e"), k), isb); sun.light_energy *= 1.0 + 0.22 * isb * (1 - k); sun.light_color = sun.light_color.lerp(Color("#ffe9c8"), isb * 0.5 * (1 - k))
	if sm > 0: env.fog_depth_begin = lerpf(env.fog_depth_begin, 14, sqrt(sm)); env.fog_depth_end = env.fog_depth_end * pow((130.0 if k > 0.5 else 190.0) / env.fog_depth_end, sm); sun.light_energy *= 1 - 0.75 * sm
	if w and w.room != null: env.tonemap_exposure = 1.0; env.fog_depth_begin = 500; env.fog_depth_end = 900
	if dark_ > 0.0: sun.light_energy = lerpf(sun.light_energy, 0.05, dark_); env.tonemap_exposure = lerpf(env.tonemap_exposure, 1.25, dark_); env.fog_light_energy *= 1.0 - 0.75 * dark_
	env.ambient_light_energy = amb0 * (1.0 - 0.22 * dark_); env.background_energy_multiplier = 1.0 - 0.62 * dark_
	env.fog_sky_affect = sm; skym.set_shader_parameter("mixb", g); ring.visible = g > 0.01; ring.material_override.set_shader_parameter("amt", g)
func sounds(): aud = load("res://audio.gd").new(); add_child(aud)
func play(n, db := 0.0, p := 1.0): aud.play(n, db, p)
static func ease_(k): k = clampf(k, 0, 1); return k * k * (3 - 2 * k)
func face(a, dt, k): var d = wrapf(a - hero.rotation.y, -PI, PI); var m = d * (1 - exp(-dt * k)); hero.rotation.y += m; turn += (m / maxf(dt, 1e-4) - turn) * (1 - exp(-dt * 8))
func key(a, b): return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)
func axis():
	var x = inp.x + (1.0 if key(KEY_D, KEY_RIGHT) else 0.0) - (1.0 if key(KEY_A, KEY_LEFT) else 0.0); var y = inp.y + (1.0 if key(KEY_S, KEY_DOWN) else 0.0) - (1.0 if key(KEY_W, KEY_UP) else 0.0); return Vector2(x, y)
func near() -> int:
	var b := -1; var bd := 4.2
	for i in cars.size():
		if not cars[i].get("own", true): continue
		var d = Vector2(cars[i].o.position.x - hero.position.x, cars[i].o.position.z - hero.position.z).length()
		if d < bd: bd = d; b = i
	return b
func hint(t): ui.toast(t)
func focus() -> Vector3: return cars[ci].o.position if mode == "drive" else hero.global_position
func heading() -> float: return cars[ci].o.rotation.y if mode == "drive" else buk.hd if mode in ["ski", "tube", "sled"] else hero.rotation.y
func outside(v): for o in outs: o.visible = v
func opt(k, d): return S.d.set.get(k, d)
const DRV := [["Город", {"sr": 1.0, "sc": 1.35, "sa": 1.0, "ss": 1.0}], ["Трек", {"sr": 1.2, "sc": 1.55, "sa": 1.0, "ss": 0.9}], ["Дрифт", {"sr": 1.3, "sc": 1.2, "sa": 1.15, "ss": 0.8}]]
func drv(i): # готовый режим управления
	S.d.set.drv = i; S.d.set.merge(DRV[i][1], true); S.save()
func apply():
	if not S.d.set.has("drv"): drv(0) # новое управление: старые ползунки рассчитаны на другую формулу
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, opt("vol", 0.8)))); get_viewport().scaling_3d_scale = opt("res", 0.85); sun.shadow_enabled = opt("shad", true); Engine.max_fps = 60 if opt("f60", false) else 0
func carfx():
	for i in 2: var p = buk.spray.duplicate(); p.amount = 90; add_child(p); fx.append(p)
	trk = MultiMesh.new(); trk.transform_format = MultiMesh.TRANSFORM_3D; var q := PlaneMesh.new(); q.size = Vector2(0.24, 0.62); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.42, 0.47, 0.56, 0.55); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.roughness = 1.0; mt.render_priority = 2; q.material = mt; trk.mesh = q; trk.instance_count = 800
	for i in 800: trk.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	var o := MultiMeshInstance3D.new(); o.multimesh = trk; o.custom_aabb = AABB(Vector3(-1000, -50, -1200), Vector3(5000, 600, 2500)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
	for c in cars:
		c.gs = 0.12; c.low = S.d.get("clo", {}).get(str(cars.find(c)), 0.0); c.gw = 0.0; c.ga = 0.0; c.snow = S.d.get("csn", {}).get(str(cars.find(c)), 0.0); c.dirt = S.d.get("cdt", {}).get(str(cars.find(c)), 0.12); c.ms = c.N.Root.find_children("*", "MeshInstance3D"); if c.N.Root is MeshInstance3D: c.ms.append(c.N.Root)
		paint_(c)
func paint_(c): for o in c.ms: o.set_instance_shader_parameter("i_snow", c.snow); o.set_instance_shader_parameter("i_dirt", c.dirt); o.set_instance_shader_parameter("i_low", c.low); o.set_instance_shader_parameter("i_y", c.o.position.y)
var isb := 0.0; var bliz: MultiMeshInstance3D; var drift: MultiMeshInstance3D; var gt_ := 0.0; var lp_ := Vector3.ZERO; var rv_ := Vector3.ZERO
const WIND := Vector3(11.5, -3.4, 4.2)
func blizzard(): # метель: косые полосы снега и позёмка, всё считает видеочип
	var sh := Shader.new(); sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 wind; uniform vec3 rv; uniform float k = 0.0; uniform float low = 0.0; uniform float gy = 0.0; uniform vec3 box; uniform vec4 col : source_color; global uniform float night;
varying float al;
void vertex() {
	vec4 r = INSTANCE_CUSTOM; vec3 cam = INV_VIEW_MATRIX[3].xyz; vec3 v = wind * (0.75 + 0.5 * r.w);
	vec3 p = r.xyz * box + v * TIME + vec3(0.0, sin(TIME * 1.3 + r.w * 40.0) * 0.25, 0.0);
	p = mod(p - cam + box * 0.5, box) - box * 0.5 + cam;
	if (low > 0.5) { p.y = gy + 0.25 + r.y * 1.1; }
	vec3 d = p - cam; float l = length(d); vec3 q;
	if (low > 0.5) { q = p + INV_VIEW_MATRIX[0].xyz * VERTEX.x * 8.0 + vec3(0.0, VERTEX.y * 2.2, 0.0); }
	else { vec3 a = v - rv; float al2 = length(a); a /= max(al2, 0.01); vec3 s = normalize(cross(a, d)); q = p + a * VERTEX.y * clamp(al2 * 0.030, 0.10, 0.9) + s * VERTEX.x * (0.022 + 0.0022 * l); }
	al = step(r.x * 0.37 + r.z * 0.63, k) * (low > 0.5 ? smoothstep(3.0, 9.0, l) : smoothstep(1.4, 3.2, l)) * (1.0 - smoothstep(box.x * 0.36, box.x * 0.5, max(abs(d.x), abs(d.z)))) * min(k * 1.6, 1.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(q, 1.0);
}
void fragment() {
	vec2 u = UV * 2.0 - 1.0; float a = low > 0.5 ? pow(max(0.0, 1.0 - length(u)), 1.5) : (1.0 - abs(u.x)) * (1.0 - u.y * u.y);
	ALBEDO = col.rgb * mix(1.0, 0.42, night); ALPHA = a * al * col.a;
}"""
	for i in 2:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); var m := ShaderMaterial.new(); m.shader = sh; q.material = m; mm.mesh = q; mm.instance_count = 2200 if i == 0 else 40
		for j in mm.instance_count: mm.set_instance_transform(j, Transform3D()); mm.set_instance_custom_data(j, Color(randf(), randf(), randf(), randf()))
		m.set_shader_parameter("wind", WIND if i == 0 else WIND * Vector3(0.7, 0, 0.7)); m.set_shader_parameter("box", Vector3(34, 15, 34) if i == 0 else Vector3(56, 4, 56)); m.set_shader_parameter("low", float(i)); m.set_shader_parameter("col", Color(1, 1, 1, 0.80) if i == 0 else Color(0.94, 0.96, 1.0, 0.30))
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.custom_aabb = AABB(Vector3(-9000, -900, -9000), Vector3(18000, 2500, 18000)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visible = false; add_child(o)
		if i == 0: bliz = o
		else: drift = o
func weather(dt):
	var fo = focus(); var ist = fo.z > 900 and fo.x < 440; var wx = int(opt("wx", 0)); smt = fmod(smt + dt, 290.0); var c = smt
	var k = 0.0 if c < 120 else (c - 120) / 25 if c < 145 else 1.0 if c < 265 else 1 - (c - 265) / 25
	if wx > 0: k = float(wx - 1)
	if w.room != null or ist or w.nz(fo.x, fo.z): k = 0.0
	elif fo.x < 1250: k *= 0.85
	if absf(k - sm) > 0.001:
		var o = sm; sm = move_toward(sm, k, dt * (0.25 if wx > 0 or k < sm else 0.08)); amb()
		if o < 0.1 and sm >= 0.1: hint("Начинается метель")
	flakes.amount_ratio = 0.35 + 0.65 * sm; flakes.process_material.initial_velocity_max = 1.2 + 9 * sm
	var see = sm > 0.04 and flakes.visible; var gust = sm * (0.72 + 0.28 * sin(T * 0.9) * sin(T * 0.37 + 1.0)); bliz.visible = see; drift.visible = see and mode != "drone"
	var cp = cam.position; rv_ = rv_.lerp((cp - lp_) / maxf(dt, 0.001), 0.2) if cp.distance_to(lp_) < 4 else Vector3.ZERO; lp_ = cp
	if see:
		var a = bliz.multimesh.mesh.material; a.set_shader_parameter("k", gust); a.set_shader_parameter("rv", rv_); a = drift.multimesh.mesh.material; a.set_shader_parameter("k", gust); a.set_shader_parameter("gy", w.floor_at(fo.x, fo.z))
	gt_ -= dt
	if gt_ < 0: # снег ложится на все стёкла, и у стоящих машин тоже
		gt_ = 0.4
		for i in cars.size():
			var q = cars[i]; var d = mode == "drive" and i == ci
			if not q.get("own", true) or q.o.position.distance_to(fo) > 90: continue
			var h = q.o.position; var t = 0.0 if h.z > 900 and h.x < 440 or w.nz(h.x, h.z) else clampf((0.24 + 0.36 * sm - absf(q.vf) * lerpf(0.014, 0.004, sm)) * (0.62 if d else 1.0), 0.04, 0.60)
			q.gs = move_toward(q.gs, t, 0.4 * (0.006 + 0.016 * sm + (absf(q.vf) * 0.002 if t < q.gs else 0.0)))
			q.snow = move_toward(q.snow, maxf(0.22, sm * 0.7), 0.4 * (0.0016 + 0.007 * sm)) if t > 0 and q.snow < maxf(0.22, sm * 0.7) else maxf(0, q.snow - 0.4 * (0.004 if t == 0 else 0.0004 * maxf(0, absf(q.vf) - 12)))
			if not d: q.gw = move_toward(q.gw, t, 0.4 * (0.006 + 0.016 * sm)); q.ga = move_toward(q.ga, t, 0.4 * (0.006 + 0.016 * sm))
			for o in q.ms: o.set_instance_shader_parameter("i_g", q.gs); o.set_instance_shader_parameter("i_w", Vector2(q.gw, q.ga)); o.set_instance_shader_parameter("i_snow", q.snow)
	if mode != "drive":
		for p in fx: p.emitting = false
		return
	var K = cars[ci]; var q = K.o.position; var v = absf(K.vf); var on_snow = not w.road(q.x, q.z) and not (q.z > 900 and q.x < 440) and not w.nz(q.x, q.z)
	var vk = clampf(v / 14, 0, 1); K.low = minf(1, K.low + dt * vk * 0.013) if on_snow else maxf(0, K.low - dt * vk * 0.005)
	K.dirt = minf(1, K.dirt + dt * vk * (0.0022 if on_snow else 0.0040)); if Engine.get_process_frames() % 8 == 0: paint_(K)
	for i in 2: var p = fx[i]; p.emitting = v > 3 and (on_snow or q.x > 1600 and not w.nz(q.x, q.z)); p.global_position = K.o.global_transform * Vector3(0.78 * (1 - 2 * i), 0.12, -1.55); p.global_rotation = Vector3(0, K.o.rotation.y + (0.0 if K.vf > 0 else PI), 0); p.amount_ratio = clampf(v / 18 + absf(K.vl) * 0.15, 0.1, 1)
	if on_snow and (trl.is_empty() or trl[0].distance_to(q) > 0.55):
		trl = [q]
		for i in 2:
			var P = K.o.global_transform * Vector3(0.78 * (1 - 2 * i), 0, -1.45); var y = w.floor_at(P.x, P.z); var f = K.o.basis.z; var y2 = w.floor_at(P.x + f.x * 0.5, P.z + f.z * 0.5); var z = Vector3(f.x, (y2 - y) * 2, f.z).normalized(); var x = Vector3.UP.cross(z).normalized(); trk.set_instance_transform(tri, Transform3D(Basis(x, z.cross(x), z), Vector3(P.x, y + 0.035, P.z))); tri = (tri + 1) % 800
func save_cars():
	var a = {}; var b = {}; var l = {}
	for i in cars.size(): a[str(i)] = cars[i].snow; b[str(i)] = cars[i].dirt; l[str(i)] = cars[i].low
	S.d.clo = l
	S.d.csn = a; S.d.cdt = b; S.save()
func car_acts() -> Array:
	var a := []; var AX = 2742.0 + STA.x; var AZ = 39.5 + STA.y
	if mode == "foot" and w.room == null and near() >= 0:
		var c = cars[near()]; if c.snow > 0.06 or c.gs > 0.15 or c.low > 0.15: a.append(["Смести снег щёткой", func(): hero.shot("Reach"); play("soft0", -8); c.snow = maxf(0, c.snow - 0.34); c.low = maxf(0, c.low - 0.4); c.gs = maxf(0, c.gs - 0.5); c.gw = c.gs; c.ga = c.gs; gt_ = 0.0; paint_(c); save_cars(), 0])
	if mode == "drive" and absf(cars[ci].vf) < 1.5 and Vector2(focus().x - AX, focus().z - AZ).length() < 34 and cars[ci].dirt + cars[ci].snow + cars[ci].low > 0.05: a.append(["Помыть машину, 120 ₴", func(): if buk.pay(120, "Машина чистая"): cars[ci].dirt = 0.0; cars[ci].snow = 0.0; cars[ci].low = 0.0; cars[ci].gs = 0.0; cars[ci].gw = 0.0; cars[ci].ga = 0.0; paint_(cars[ci]); save_cars(), 1])
	return a
func fade(f): fadeq = {"t": 0.0, "f": f}
func acts() -> Array:
	if mode == "drone" or ext.V["in"]: return ext.acts()
	if mode == "crane": return port.acts()
	if mode == "helm": return prt.acts()
	if sal.inn: return sal.acts()
	if fun.on != "": return fun.acts()
	var a = buk.acts(); if not buk.room: a.append_array(izm.acts())
	if izm.room: a.append_array(tyr.acts()); return a
	a.append_array(rig.acts()); a.append_array(car_acts())
	if mode == "foot" and w.room == null and near() >= 0: a.push_front(["Сесть: " + cars[near()].K.n, enter, 1])
	if mode == "drive" and absf(cars[ci].vf) < 2.5: a.append(["Выйти", leave, 1])
	if not buk.room: a.append_array(ext.acts())
	a.append_array(fun.acts()); a.append_array(fix.acts()); a.append_array(touch.acts()); a.append_array(hd.acts()); a.append_array(peds.acts()); a.append_array(ist.acts()); a.append_array(std.acts()); a.append_array(tyr.acts()); a.append_array(gbx.acts()); a.append_array(nur.acts()); a.append_array(port.acts()); a.append_array(prt.acts())
	return a
func jump():
	if mode in ["ski", "tube"]: buk.hop(); return
	if mode != "foot": return
	if air: jq = 0.16; return
	if hero.pre > 0 or fig.busy() or gun.roll > 0 or hd.job != null: return
	if gun.crouch: gun.crouch = false; return
	if w.low(Vector2(hero.position.x, hero.position.z), hero.rotation.y): sp = maxf(sp, 4.8)
	jq = 0; fun.jumps += 1; hero.one = null; leap = sp > 2.4; hero.jn = "JumpF" if sp > 0.7 else "JumpS"; hero.pre = 0.04 if leap else 0.11
func launch():
	hero.pre = 0.0; air = true; hero.at = 0.0; vy = 5.2 if leap else 5.0; hero.T0 = 2 * vy / 18.0; play("cloth", -16)
	if leap: sp = minf(sp + 0.4, 6.6)
func car_pt(c, x, z): return c.o.position + Vector3(x, 0, z).rotated(Vector3.UP, c.o.rotation.y)
func enter():
	if mode != "foot" or air: return
	var i = near(); if i < 0: return
	if gun.eq != "": gun.equip("")
	if hd.inhand(): hd.lay(); return
	if not tyr.ready_(cars[i]): hint("Сначала поставь все колёса"); return
	if cars[i].K.has("big"): climb(i); return
	ci = i; mode = "seq"; var c = cars[i]; var l = (hero.position - c.o.position).rotated(Vector3.UP, -c.o.rotation.y); var W := []
	if l.x < 0.4: W.append(Vector2(-1.9 if l.x < 0 else 1.7, 3.3 if l.z > -0.5 else -3.3)); W.append(Vector2(1.9, 3.3 if l.z > -0.5 else -3.3))
	W.append(Vector2(1.55, -0.1)); seq = {"s": "go", "t": 0.0, "w": W, "a": 0, "b": 0}
func c_(): return cars[ci]
func leave():
	if mode != "drive" or absf(cars[ci].vf) > 2.5: return
	if cars[ci].K.has("big"): climb(-1); return
	save_cars(); gbx.out(cars[ci]); rad.keep()
	mode = "seq"; cars[ci].op.DoorFL.y = 1.0; play("latch", -8); seq = {"s": "out0", "t": 0.0}; hd.grab("L", c_().N.DoorFL, hd.handle(c_(), ci, "DoorFL") * Vector3(0.75, 1, 1) + Vector3(0, 0, 0.25), 0.25, 0.25, 0.2); gas = 0; brake = 0; hb = false; view = 0
func climb(i): # в кабину тягача поднимаются по ступенькам
	if fadeq: return
	var c = cars[i if i >= 0 else ci]; c.op.DoorFL.y = 1.0; play("latch", -8)
	if i >= 0: fade(func(): ci = i; gun.equip("") if gun.eq != "" else null; reparent_(hero, c.N.cab); hero.one = null; hero.position = Vector3(0.62, c.K.sy, SEAT.y + c.K.sz); hero.rotation = Vector3.ZERO; sp = 0.0; mode = "drive"; seq = null; yaw = c.o.rotation.y + PI; pit = 0.3; first = true; c.op.DoorFL.y = 0.0; play("softh0", -6))
	else: gas = 0; brake = 0; hb = false; fade(func(): save_cars(); gbx.out(c); rad.keep(); view = 0; hero.one = null; reparent_(hero, self); var p = car_pt(c, 2.25, 2.6); hero.scale = Vector3.ONE; hero.position = Vector3(p.x, w.floor_at(p.x, p.z), p.z); hero.rotation = Vector3(0, c.o.rotation.y, 0); mode = "foot"; seq = null; yaw = c.o.rotation.y + PI; first = true; solve(); c.op.DoorFL.y = 0.0; play("softh1", -6))
func reparent_(n, p): var g = n.global_transform; n.get_parent().remove_child(n); p.add_child(n); n.global_transform = g
func sequence(dt):
	var q = seq; q.t += dt; var c = cars[ci]; var K = c.K; var sy = K.sy; var sz = K.sz
	match q.s:
		"go":
			var p = car_pt(c, q.w[0].x, q.w[0].y); var d := Vector2(p.x - hero.position.x, p.z - hero.position.z); var l = d.length()
			if l < 0.12 or q.t > 9:
				q.w.pop_front()
				if q.w.is_empty(): hero.position.x = p.x; hero.position.z = p.z; q.s = "door"; q.t = 0.0; sp = 0
				return
			var v = minf(2.3 if q.w.size() > 1 or l > 1.4 else 1.32, l * 4 + 0.3); sp += (v - sp) * (1 - exp(-dt * 7)); face(atan2(d.x, d.y), dt, 9); d = d / l * minf(l, sp * dt); hero.position.x += d.x; hero.position.z += d.y; hero.position.y = w.floor_at(hero.position.x, hero.position.z)
		"door":
			sp = 0; face(c.o.rotation.y - PI / 2, dt, 12)
			if not q.a and q.t > 0.05: q.a = 1; hd.grab("L", c.N.DoorFL, hd.handle(c, ci, "DoorFL"), 0.34, 0.45, 0.2)
			if not q.b and q.t > 0.42: q.b = 1; c.op.DoorFL.y = 1.0; play("latch", -8)
			if q.t > 1.0: reparent_(hero, c.N.cab); q.p = hero.position; q.r = wrapf(hero.rotation.y, -PI, PI); hero.one = null; q.s = "step"; q.t = 0.0
		"step":
			var k = ease_(q.t / 0.45); hero.position = Vector3(lerpf(q.p.x, IN.x, k), q.p.y * (1 - k), lerpf(q.p.z, IN.y, k)); hero.rotation = Vector3(0, q.r * (1 - k), 0); sp = 1.1 * (1 - k)
			if q.t >= 0.45: sp = 0; hero.shot("EnterCar", 1.5, false, true); q.s = "sit"; q.t = 0.0
		"sit":
			var k = ease_((q.t - 0.35) / 0.8); hero.position = Vector3(lerpf(IN.x, SEAT.x, k), sy * k, lerpf(IN.y, SEAT.y + sz, k)); hero.rotation = Vector3.ZERO
			if q.t > 1.5: c.op.DoorFL.y = 0.0; q.s = "shut"; q.t = 0.0
		"shut":
			if q.t > 0.55: hero.one = null; mode = "drive"; seq = null; play("softh0", -6); yaw = c.o.rotation.y + PI
		"out0":
			if q.t > 0.55: hero.shot("EnterCar", 1.4, true, true); q.s = "out"; q.t = 0.0
		"out":
			var k = ease_((q.t - 0.35) / 0.8); hero.position = Vector3(lerpf(SEAT.x, 1.5, k), sy * (1 - k), lerpf(SEAT.y + sz, IN.y, k))
			if q.t > 1.4:
				hero.one = null; reparent_(hero, self); hero.rotation = Vector3(0, c.o.rotation.y, 0); hero.scale = Vector3.ONE; solve(); hero.position.y = w.floor_at(hero.position.x, hero.position.z); c.op.DoorFL.y = 0.0; mode = "foot"; seq = null; yaw = c.o.rotation.y + PI; play("softh1", -6); hd.grab("L", c.N.DoorFL, hd.handle(c, ci, "DoorFL"), 0.2, 0.25, 0.25)
func solve():
	var p := Vector2(hero.position.x, hero.position.z)
	if w.room == null:
		var q = ext.van_push(p, 0.24 if ext.V["in"] else 0.32)
		if q != null: p = q
		q = rig.push(p, 0.32)
		if q != null: p = q
		q = life.push(p, 0.32)
		if q != null: p = q[0]
		q = peds.push(p, 0.30)
		if q != null: p = q
		q = urb.push(p, 0.30, -1.0)
		if q != null: p = q[0]
		if ext.V["in"]: hero.position.x = p.x; hero.position.z = p.y; return
		q = ext.deck_walk(p, hero.position.y)
		if q != null: hero.position.x = q.x; hero.position.z = q.y; return
	p = p; p = w.push(p, 0.34, air and hero.position.y > w.floor_at(p.x, p.y) + 0.42)[0]; p = w.shore(p, 0.5)[0]; p = port.edge(p)
	for c in cars:
		var l = Vector3(p.x - c.o.position.x, 0, p.y - c.o.position.z).rotated(Vector3.UP, -c.o.rotation.y); var bg = c.K.has("big"); var X = 1.62 if bg else 1.36; var Z = 3.5 if bg else 2.8
		if absf(l.x) < X and absf(l.z) < Z and hero.position.y - c.o.position.y < 2.2:
			if X - absf(l.x) < Z - absf(l.z): l.x = X * (1.0 if l.x >= 0 else -1.0)
			else: l.z = Z * (1.0 if l.z >= 0 else -1.0)
			l = l.rotated(Vector3.UP, c.o.rotation.y) + c.o.position; p = Vector2(l.x, l.z)
	p = w.bound(p.x, p.y); hero.position.x = p.x; hero.position.z = p.y
var mdir := 0.0
func foot(dt):
	if fun.skt: fun.skate(dt); return
	var a = axis(); var l = minf(1.0, a.length()); var p = hero.position; var fast = run or Input.is_physical_key_pressed(KEY_SHIFT)
	var want = 0.0; if l > 0.12: want = 6.1 * life.tired() if fast else 3.3 + 0.7 * l if l > 0.66 else 0.8 + 1.1 * l
	if gun.crouch: want = minf(want, 1.5)
	if fig.busy() or gun.roll > 0: want = 0.0
	elif hero.guard > 0 and fig.block: want = minf(want, 1.2)
	if hd.walk(dt, l): return
	var ga = gun.act() # прицел: лицом вперёд, шаг в любую сторону
	if l > 0.12 and drag < 0: yaw -= a.x * clampf(sp / 4, 0, 1) * dt * 1.15
	var to = atan2(a.x, a.y) + yaw; var off = absf(wrapf(to - hero.rotation.y, -PI, PI)) if l > 0.12 else 0.0
	if ga: want = minf(want, 1.3 if gun.crouch else 2.4); off = 0.0
	if off > 1.9 and sp > 2.2: want = 1.0 # резкий разворот: сначала затормозить
	var s0 = sp; sp += clampf(want - sp, -dt * (2.0 if air else 11.0), dt * (2.0 if air else 7.5 if sp < 3 else 4.6)); if sp < 0.03: sp = 0
	hero.acc += ((sp - s0) / maxf(dt, 1e-4) - hero.acc) * (1 - exp(-dt * 10))
	if ga and gun.roll <= 0:
		hero.rotation.y += wrapf(yaw + PI - hero.rotation.y, -PI, PI) * (1 - exp(-dt * 16)); var mv = wrapf(to - hero.rotation.y, -PI, PI) if l > 0.12 else 0.0; var bk_ = absf(mv) > 1.75; if l > 0.12: hero.rev = bk_
		var lg = wrapf(mv + PI, -PI, PI) if bk_ else mv; hero.legs += (clampf(lg, -1.1, 1.1) * clampf(sp, 0, 1) - hero.legs) * (1 - exp(-dt * 9)); mdir = to if l > 0.12 else mdir
	else: hero.legs *= exp(-dt * 9); hero.rev = false
	if l > 0.12 and not ga and gun.roll <= 0 and not fig.busy() and hero.pre <= 0: # поворот с пределом скорости: на бегу дуга, на месте быстрее
		var d = wrapf(to - hero.rotation.y, -PI, PI); var lim = 2.0 if air else lerpf(11.0, 5.2, clampf(sp / 6, 0, 1)); var r = clampf(d * (9.0 if sp > 4 else 12.0), -lim, lim); hero.rotation.y += r * dt; turn += (r - turn) * (1 - exp(-dt * 8))
	if hero.pre > 0:
		hero.pre -= dt
		if hero.pre <= 0: launch()
	if sp > 0:
		var ma = mdir if ga else hero.rotation.y; hero.position.x += sin(ma) * sp * dt; hero.position.z += cos(ma) * sp * dt; var q = hero.position; solve()
		if Vector2(hero.position.x - q.x, hero.position.z - q.z).length() > sp * dt * 0.8: sp *= 0.85
	p = hero.position; var f = w.floor_at(p.x, p.z)
	if air:
		vy -= 18 * dt; hero.position.y += vy * dt; jq -= dt
		if hero.position.y <= f and vy < 0:
			hero.position.y = f; air = false; hero.ph = 0.02; step_snd(-4); shake = maxf(shake, 0.02); hero.land = 0.42
			if jq > 0: jump()
	else: hero.position.y += (f - hero.position.y) * (1 - exp(-dt * 18))
func step_snd(db): var k = "st_wood%d" if w.room != null or ext.V["in"] else "st_conc%d" if w.road(hero.position.x, hero.position.z) else "st_conc%d" if hero.position.z > 900 and hero.position.x < 440 and ist.hard(hero.position.x, hero.position.z) else "st_gras%d" if hero.position.z > 900 and hero.position.x < 440 else "st_snow%d"; play(k % (randi() % 5), db, randf_range(0.94, 1.07))
func gy(c, dt):
	var q = c.o.position; var n = sin(c.o.rotation.y); var k = cos(c.o.rotation.y); var a = w.floor_at(q.x + n * 1.45, q.z + k * 1.45); var b = w.floor_at(q.x - n * 1.45, q.z - k * 1.45); var l = w.floor_at(q.x + k * 0.8, q.z - n * 0.8); var r = w.floor_at(q.x - k * 0.8, q.z + n * 0.8); var e = 1.0 if dt < 0 else 1 - exp(-dt * 13)
	if dt > 0: c.gy += clampf((a - b) / 2.9, -0.6, 0.6) * c.vf * dt
	c.gy += ((a + b + l + r) / 4 - c.gy) * e; c.gp += (-atan(clampf((a - b) / 2.9, -0.7, 0.7)) - c.gp) * e; c.gr += (atan(clampf((l - r) / 1.6, -0.5, 0.5)) - c.gr) * e; c.o.position.y = c.gy; c.N.cab.rotation = Vector3(c.pitch + c.gp, 0, c.roll + c.gr)
func push_car(p: Vector2, R, me):
	var kk = ext.deck_car(p, R)
	if kk != null: return kk
	if ext.V.hi != cars.find(me):
		var vq = ext.van_push(p, R)
		if vq != null: var e = vq - p; return [vq, Vector3(e.normalized().x, e.normalized().y, e.length())]
	if me != rig.c or not rig.V.on:
		var tq = rig.push(p, R)
		if tq != null and me != rig.c: var e = tq - p; return [tq, Vector3(e.normalized().x, e.normalized().y, e.length())]
	var r = w.push(p, R); p = r[0]; var hit = r[1]
	var nq = life.push(p, R)
	if nq != null: p = nq[0]; hit = nq[1]
	nq = urb.push(p, R, maxf(absf(me.vf), 3.0), true) if me == rig.c else urb.push(p, R, absf(me.vf))
	if nq != null: p = nq[0]; hit = nq[1]
	for c in cars:
		if c == me: continue
		for o in [1.55, 0.0, -1.55]:
			var d = p - Vector2(c.o.position.x + sin(c.o.rotation.y) * o, c.o.position.z + cos(c.o.rotation.y) * o); var l = d.length()
			if l < R + 0.93 and l > 1e-4: d /= l; p += d * (R + 0.93 - l); hit = Vector3(d.x, d.y, R + 0.93 - l)
	nq = nur.bump(p, R)
	if nq != null: p = nq[0]; hit = nq[1]
	r = w.shore(p, R + 0.75); p = r[0]; if r[1] != null: hit = r[1]
	var U := Vector2.ZERO; var y = w.floor_at(p.x, p.y); var in_ = y - me.gy > 0.95 # середина уже на уступе
	if in_: y = me.gy
	for i in 8:
		var d := Vector2(cos(i * PI / 4), sin(i * PI / 4)); var h1 = w.floor_at(p.x + d.x * R, p.y + d.y * R)
		if in_ and h1 - y > 0.36 or not in_ and h1 - y > 0.30 and h1 - w.floor_at(p.x + d.x * (R - 0.7), p.y + d.y * (R - 0.7)) > 0.36: U -= d # стена — это резкий уступ, а не склон
	if U.length() > 0.01: U = U.normalized(); p += U * 0.12; hit = Vector3(U.x, U.y, 0.12)
	return [p, hit]
func drive(c, dt):
	var on = mode == "drive" and c == cars[ci]; var K = c.K; var g = 0.0; var b = 0.0; var h = false; var x = 0.0
	if on:
		g = maxf(gas, 1.0 if key(KEY_W, KEY_UP) else 0.0); b = maxf(brake, 1.0 if key(KEY_S, KEY_DOWN) else 0.0); h = hb or Input.is_physical_key_pressed(KEY_SPACE); x = clampf(-inp.x + (1.0 if key(KEY_A, KEY_LEFT) else 0.0) - (1.0 if key(KEY_D, KEY_RIGHT) else 0.0), -1, 1)
		if not tyr.ready_(c):
			if g > 0 or b > 0: hint("Не хватает колеса. Поставь его и поезжай")
			g = 0.0; b = 0.0
		if nur.hold: g = 0.0; b = 0.0; c.vf = 0.0; c.sel = "D"
		if gbx.want(c, g, b): g = 0.0; b = 0.0
	elif absf(c.vf) < 0.01 and absf(c.vl) < 0.01: return
	var TK = tyr.k(c); var gp = K.grip * TK[1]
	var vf = c.vf; var vl = c.vl; var av = absf(vf); var md = int(opt("drv", 0)) if on else 0 # 0 город, 1 трек, 2 дрифт
	# стик: у центра мягко, к краю быстрее; к середине руль возвращается сам и быстрее
	var t = signf(x) * pow(absf(x), opt("sc", 1.35)); var back = absf(t) < absf(c.wheel) or t * c.wheel < 0
	c.wheel += (t - c.wheel) * (1 - exp(-dt * opt("sr", 1.0) * (11.0 if back else 7.0 / (1.0 + av * 0.012))))
	# полный стик это ровно предел шин на этой скорости: весь ход стика работает, машина не дёргается
	var sl_ = move_toward(c.get("sl", 0.0), 1.0 if av > 5.0 and (h and absf(c.wheel) > 0.15 or md == 2 and g > 0.45 and absf(c.wheel) > 0.35) else 0.0, dt * (3.0 if h or md == 2 else 1.6))
	if K.get("drv", "a") == "r" and g > 0.7 and av > 6.0 and absf(c.wheel) > 0.45 and md != 1: sl_ = maxf(sl_, minf(c.get("sl", 0.0) + dt * 0.9, 0.30)) # задний привод под газом в повороте слегка сносит корму
	c.sl = sl_
	var lim = atan(2.95 * gp * (1.22 + 0.9 * sl_) * opt("sa", 1.0) / maxf(vf * vf, 1.0)) / lerpf(1.0, opt("ss", 1.0), clampf(av / 25.0, 0, 1)) + 0.006
	var want = c.wheel * minf(0.62 * minf(opt("sa", 1.0), 1.15), lim); c.sang += (want * gbx.RATIO - c.sang) * (1 - exp(-dt * 22.0)); var steer = c.sang / gbx.RATIO
	var a = 0.0
	var dr = K.get("drv", "a"); var slip_ = clampf(1.0 - TK[0], 0.0, 0.6) + (0.25 if c.off else 0.0) if c.has("off") else 0.0 # привод: полному снег почти не мешает, задний буксует и скользит, передний тянет наружу
	var tr_ = 1.0 - slip_ * {"a": 0.0, "r": 0.75, "f": 0.5}[dr] * (1.0 - clampf(av / 22.0, 0, 1))
	if g > 0: a += g * tr_ * (12.0 if vf < -0.2 else K.acc * opt("acc", 1.0) * fix.acc(c) * TK[0] * gbx.pull(c) * (1 - clampf(vf / (K.top * fix.top(c)), 0, 1)))
	if b > 0: a -= b * (11.5 * TK[2] * K.get("bk", 1.0) if vf > 0.3 else 4.2 * (1 - clampf(-vf / 9, 0, 1)))
	if h: a -= signf(vf) * 3.6
	a -= vf * 0.045 + signf(vf) * (0.1 if g > 0 or b > 0 else 0.55); if not on: a -= vf * 3
	a += 6.5 * sin(c.gp)
	if c.o.position.x > 440 and not w.road(c.o.position.x, c.o.position.z): a -= vf * 0.16 + signf(vf) * 0.8; c.off = true
	else: c.off = false
	if ext.V.hi == ci and on: a = a * 0.62 if a > 0 else a
	if rig.V.on and c == rig.c: a = a * (0.55 if rig.V.box else 0.78) if a > 0 else a * 0.86
	var o = vf; vf += a * dt; vf = ext.slow(c, vf, dt); if g == 0 and b == 0 and absf(vf) < 0.06: vf = 0.0
	# вес на передке при торможении помогает войти в поворот, полный газ в повороте выносит наружу
	var ld = 1.0 + (0.10 * b if vf > 3 else 0.0) - (0.07 * g * clampf(av / 30.0, 0, 1) if md != 2 else 0.0) - (0.06 * g * clampf(av / 18.0, 0, 1) if K.get("drv", "a") == "f" else 0.0)
	steer += fix.pull(c); var om = vf * tan(steer) / K.get("wb", 2.95); var m = gp * ld * lerpf(1.04, 1.6, sl_) / maxf(av, 3.0); c.yaw += (clampf(om, -m, m) - c.yaw) * (1 - exp(-dt * K.get("yr", 1.0) * (13.0 if absf(om) < absf(c.yaw) or om * c.yaw < 0 else 9.0))); if av < 0.05: c.yaw = 0.0
	var ds = [0.42, 0.42, 0.60][md] * sl_; om = c.yaw; vl += (-om * vf * maxf(0.10, ds) - vl) * (1 - exp(-dt * lerpf(gp, 2.2, sl_))); vf -= signf(vf) * minf(av, (absf(om * vf) * 0.035 + absf(vl) * 0.10) * dt); c.o.rotation.y += om * dt; var cs = cos(c.o.rotation.y); var n = sin(c.o.rotation.y); c.o.position.x += (n * vf + cs * vl) * dt; c.o.position.z += (cs * vf - n * vl) * dt
	for s in K.get("cc", [1.55, 0.0, -1.55]):
		var q := Vector2(c.o.position.x + n * s, c.o.position.z + cs * s); var r = push_car(q, K.r, c)
		if r[1] != null:
			var e = r[0] - q; c.o.position.x += e.x; c.o.position.z += e.y; var Hx = r[1].x; var Hz = r[1].y; var I = (n * vf + cs * vl) * Hx + (cs * vf - n * vl) * Hz
			if I < 0:
				if I < -5 and on: fix.crash(c, -I)
				if I < -2.5 and on and c == rig.c: rig.dmg(-I)
				if I < -1.2: play("meth0", linear_to_db(clampf(-I * 0.05, 0.05, 0.6))); shake = clampf(-I * 0.02, 0, 0.25)
				vf -= I * (n * Hx + cs * Hz) * 1.25; vl -= I * (cs * Hx - n * Hz); c.o.rotation.y += clampf(-I * s * 0.012 * (n * Hz - cs * Hx), -0.05, 0.05)
	var bo = w.bound(c.o.position.x, c.o.position.z); c.o.position.x = bo.x; c.o.position.z = bo.y; var acc = (vf - o) / maxf(dt, 0.001)
	c.roll += (clampf(om * vf * 0.0052, -0.06, 0.06) - c.roll) * (1 - exp(-dt * 6)); c.pitch += (clampf(-acc * 0.0032, -0.035, 0.035) - c.pitch) * (1 - exp(-dt * 7)); gy(c, dt); c.N.cab.position.y = -absf(c.roll) * 0.12; c.spin = fmod(c.spin + vf / K.rad * dt, TAU); c.vf = vf; c.vl = vl
	for k in ["FL", "FR", "RL", "RR"]:
		var f = steer if k[0] == "F" else 0.0; c.N["Wheel" + k].basis = Basis(Vector3.UP, f) * Basis(Vector3.RIGHT, c.spin); if c.N["Cal" + k]: c.N["Cal" + k].rotation = Vector3(0, f, 0)
	if c.N.SteeringWheel: c.N.SteeringWheel.basis = Basis(Vector3(0, sin(0.42), -cos(0.42)), gbx.vis(c)) * c.sw
var dt_ := 0.016
func step(dt):
	dt_ = dt; T += dt; turn *= exp(-dt * 4); port.ry = hero.global_position.y; port.car = mode == "drive"
	if fadeq:
		fadeq.t += dt
		if fadeq.t > 0.35 and fadeq.f: fadeq.f.call(); fadeq.f = null
		if fadeq.t > 0.9: fadeq = null
	fig.step(dt); gun.step(dt); hd.step(dt)
	if mode == "foot": foot(dt)
	elif mode == "seq": sequence(dt)
	if mode == "foot" or mode == "seq": hero.rotation.z += (clampf(-turn * sp * 0.016, -0.13, 0.13) - hero.rotation.z) * (1 - exp(-dt * 8))
	for c in cars:
		var ns = clampi(ceili(absf(c.vf) * dt / 0.7), 1, 5) # на скорости считаем мелкими шагами: забор не проскочить
		port.ry = c.gy; port.car = true
		for z in ns: drive(c, dt / ns)
		for k in c.op:
			var o = c.op[k]
			if o.x == o.y: continue
			o.x = move_toward(o.x, o.y, dt * 1.7); c.op[k] = o
			if c.N.get(k) == null: continue
			var an = c.K.open[k] * ease_(o.x)
			if k == "Hood" or k == "Trunk" and not c.K.side: c.N[k].rotation.x = an
			else: c.N[k].rotation.y = an
	port.ry = focus().y; port.car = mode == "drive"; port.step(dt)
	rig.step(dt); buk.step(dt); izm.step(dt); ext.step(dt); ist.step(dt); fun.step(dt); fix.step(dt); scr.step(dt); weather(dt); cab.step(dt); life.step(dt); urb.step(dt); peds.step(dt); nav.step(dt); aud.step(dt); nur.step(dt); std.step(dt); menu.flt.step(dt); prt.step(dt); ckp.step(dt); sal.step(dt); gbx.step(dt); rad.step(dt); var hm = {"ski": "foot", "tube": "drive", "sled": "drive", "busy": "foot", "drone": "foot", "crane": "foot", "helm": "foot"}.get(mode, mode)
	if fun.on != "": hm = "drive"
	if mode == "busy" and buk.busy and buk.busy.t in ["lift", "slide"]: hm = "drive"
	hero.tick(dt, hm, sp if mode in ["foot", "seq"] else 0.0, air and mode == "foot", leap, cars[ci].wheel if mode == "drive" else 0.0); buk.pose(); ext.pose(); fun.pose(); izm.pose(); hd.pose(); gun.pose(); cab.pose(); std.late(dt); if hero.stepped and mode in ["foot", "seq"]: step_snd(-13)
	shake *= exp(-dt * 7); drag -= dt; camera(dt)
	if nt != night: mood(move_toward(night, nt, dt * 0.8))
	if randf() < dt * 0.05: play(["crow0", "dog0", "bird0", "bird1"][randi() % 4], randf_range(-30, -20))
func camera(dt):
	if mode == "drone": ext.drone_cam(); return
	if mode == "crane": port.cam_(); return
	if mode == "helm": prt.cam_(dt); return
	var dv = mode == "drive" or hero.get_parent() != self; var K = cars[ci]; var c = K.o.position if dv else hero.position; var eye: Vector3; var inside = mode == "drive" and view == 1; var vf = K.vf
	if inside:
		var h = K.o.rotation.y + PI; yaw = h + clampf(wrapf(yaw - h, -PI, PI), -1.45, 1.45)
		if drag < 0: yaw += wrapf(h + K.wheel * 0.20 * clampf(absf(vf) / 6, 0, 1) - yaw, -PI, PI) * (1 - exp(-dt * 5.5)); pit += (0.04 - pit) * (1 - exp(-dt * 4))
		var vy_ = yaw - vw.v("a"); var vp_ = pit + vw.v("p"); eye = K.N.cab.global_transform * (v3(K.K.eye) + Vector3(-vw.v("x"), vw.v("y"), vw.v("z"))); look = eye + Vector3(-sin(vy_) * cos(vp_), -sin(vp_) - 0.05, -cos(vy_) * cos(vp_)) * 5
	else:
		if mode == "drive" and drag < 0:
			if absf(vf) > 1: yaw += wrapf(K.o.rotation.y + (0.0 if vf < -1.5 else PI + K.wheel * 0.09 * clampf(vf / 12.0, 0, 1) + clampf(atan2(K.vl, maxf(vf, 4.0)) * 0.6, -0.35, 0.35)) - yaw, -PI, PI) * (1 - exp(-dt * clampf(absf(vf) * 0.35, 0, 3.2)))
			pit += ((0.32 if K.K.has("big") else 0.17) - pit) * (1 - exp(-dt * 1.5))
		if mode in ["ski", "tube", "sled"] and drag < 0 and sp > 1.0:
			yaw += wrapf(buk.hd + PI - yaw, -PI, PI) * (1 - exp(-dt * clampf(sp * 0.35, 0, 3.0))); pit += (0.20 - pit) * (1 - exp(-dt * 1.5))
		if w.room != null: dist = minf(dist, 3.4)
		if w.van != null: dist = minf(dist, 2.4)
		var ak = 0.0 if dv or mode != "foot" else gun.k * (1.0 if gun.aim else 0.35); var bg = dv and K.K.has("big"); var far = cd + absf(vf) * 0.03 + ((16.0 if rig.V.on else 4.5) if bg else 0.0) if dv else lerpf(dist, 1.35, ak) + (clampf((sp - 12) / 50, 0, 1) * 1.6 if mode in ["ski", "sled"] else 0.0); var ty = c.y + (2.6 if bg else 1.15) if dv else (lerpf(w.floor_at(c.x, c.z), c.y, 0.6) if air and mode == "foot" else c.y) + 1.45; var X = sin(yaw) * cos(pit); var Z = cos(yaw) * cos(pit); var sh = 0.0 if dv else lerpf(0.35, 0.50, ak); if not dv and mode == "foot": ty += 0.12 * ak - 0.36 * gun.cr
		look = Vector3(c.x + cos(yaw) * sh, ty, c.z - sin(yaw) * sh); var d = far; var k = 0.6
		while k <= far:
			if fun.on == "" and w.solid(look.x + X * k, ty + sin(pit) * k, look.z + Z * k): d = maxf(0.8, k - 0.3); break
			k += 0.2
		if port.on: d = port.cam_d(look, look + Vector3(X, sin(pit), Z), d)
		eye = Vector3(look.x + X * d, 0, look.z + Z * d); eye.y = maxf(maxf(w.floor_at(c.x, c.z) + 0.3 if c.x < 440 and w.room == null else -9999.0, w.floor_at(eye.x, eye.z) + 0.35), ty + sin(pit) * d)
	if w.van != null and not dv: var vq = ext.vl(eye.x, eye.z); vq = ext.vw(clampf(vq.x, -0.92, 0.92), clampf(vq.y, -3.0, 3.3)); eye = Vector3(vq.x, minf(eye.y, w.van.y + 2.25), vq.y)
	var k = 1.0 if first or inside else 1 - exp(-dt * (7.0 if mode == "drive" else 11.0))
	if lp != null and k < 1 and lp.distance_squared_to(look) < 16: var m = look - lp; m.y = 0; cam.position += m; L += m
	lp = look; first = false; cam.position = cam.position.lerp(eye, k); L = L.lerp(look, k); if shake > 0.002: cam.position.y += (randf() - 0.5) * shake
	var fv = vw.v("f") if inside else 50.0 + (clampf(absf(vf) * 0.3, 0, 10) if mode == "drive" else clampf((sp - 4) / 2.6, 0, 1) * 8 + (clampf((sp - 14) / 50, 0, 1) * 22 if mode in ["ski", "sled"] else 0.0)); if gun.aim and mode == "foot": fv = 36.0
	cam.fov += (fv - cam.fov) * (1.0 if inside else 0.12); cam.near = 0.03 if inside else 0.1
	if cam.position.distance_squared_to(L) > 1e-4: cam.look_at(L)
	var g3 = smoothstep(900.0, 1060.0, cam.position.z) * (1.0 - smoothstep(300.0, 440.0, cam.position.x))
	nk = 1.0 if w.nz(cam.position.x, cam.position.z) else 0.0; g3 = maxf(g3, nk)
	if absf(g3 - isb) > 0.01 or g3 != isb and (g3 == 0.0 or g3 == 1.0): isb = g3; amb()
	var g2 = smoothstep(842.0, 1792.0, cam.position.x) * (1.0 - nk)
	if absf(g2 - bk) > 0.004 or g2 != bk and (g2 == 0.0 or g2 == 1.0): bk = g2; amb()
	flakes.position = cam.position + Vector3(0, 1, 0); flakes.visible = not inside and nk < 0.5 and not (cam.position.z > 900 and cam.position.x < 440)
	for q in cars:
		var d = cam.position.distance_to(q.o.position); var f = d > 24 and q != K
		if q.get("isf") != f:
			q.isf = f; q.N.Root.visible = not f; q.N.Far.visible = f
	lt -= dt
	if night > 0.01 and lt <= 0:
		lt = 0.2
		var A := []
		for q in w.C.lamps:
			var d = absf(q[0] - c.x) + absf(q[1] - c.z); if d < 85: A.append([d, q])
		A.sort_custom(func(a, b): return a[0] < b[0])
		for i in 6: spots[i].visible = i < A.size(); if i < A.size(): spots[i].set_meta("c", A[i][1].size() > 3); spots[i].position = Vector3(A[i][1][0], A[i][1][2] if A[i][1].size() > 2 else 6.6, A[i][1][1])
	if life.aul > 0.0 or aur_ > 0.0: # сияние подсвечивает снег
		aur_ = life.aul; sun.light_color = Color("#9db4e8").lerp(Color("#7fe0b4"), 0.55 * aur_)
	pools.visible = night > 0.02
	var ov = not (cam.position.z < -1000.0 or nur.tun(cam.position.x, cam.position.z) and cam.position.z < -400.0) and w.room == null
	if w.room == null and outs[0].visible != ov: outside(ov)
	if tag != null: tag.visible = opt("tag", true) and mode == "foot" and gun.k < 0.3 and w.room == null
	for s in spots: s.light_energy = night * (0.9 if s.has_meta("c") and s.get_meta("c") else 8.5)
	beam.visible = mode == "drive" and night > 0.3
	if beam.visible:
		var t = K.N.cab.global_transform; var bz = 0.9 if K.K.has("big") else 0.0; beam.global_position = t * Vector3(0, 0.75 + bz * 0.1, 2.6 + bz); beam.look_at(t * Vector3(0, 0.1, 14 + bz * 3)); beam.light_energy = 9.0
func v3(a): return Vector3(a[0], a[1], a[2])
func zoom():
	if mode == "helm": prt.hv = 1 - prt.hv; first = true; return
	if mode == "crane": port.cab = not port.cab; port.ct = null; return
	if mode == "drive":
		if view: view = 0; cd = 4.8; first = true; return
		var A = [4.8, 7.0, 12.0]; var i = A.find_custom(func(q): return q > cd + 0.3); if i < 0: view = 1; first = true
		else: cd = A[i]
	else: var A = [2.5, 4.4, 8.0]; var i = A.find_custom(func(q): return q > dist + 0.3); dist = A[maxi(i, 0)]
func _process(dt): step(minf(dt, 0.05))
func _unhandled_key_input(e):
	if not e.pressed or e.echo: return
	match e.physical_keycode:
		KEY_SPACE: jump()
		KEY_E:
			var a = acts(); if a.size(): a[0][1].call()
		KEY_C: zoom()
		KEY_N: nt = 1.0 - nt
