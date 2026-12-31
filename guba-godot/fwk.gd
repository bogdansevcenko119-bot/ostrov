extends Node3D
# салют: ракета с искрами, шары разных видов с хвостами, вспышка и дым
const TY := {
	"peony": {"life": 2.8, "v0": 40.0, "drag": 1.5, "grav": 5.0, "tail": 0.30, "width": 0.20, "part": 0.85, "inner": 0.28},
	"willow": {"life": 5.2, "v0": 30.0, "drag": 1.0, "grav": 5.5, "tail": 1.35, "width": 0.13, "part": 0.60, "inner": 0.0, "g": true},
	"chrys": {"life": 3.4, "v0": 44.0, "drag": 1.35, "grav": 4.2, "tail": 0.75, "width": 0.15, "part": 1.0, "inner": 0.0},
	"ring": {"life": 2.7, "v0": 38.0, "drag": 1.3, "grav": 4.0, "tail": 0.35, "width": 0.24, "part": 0.45, "inner": 0.0, "flat_": 1.0},
	"crackle": {"life": 3.2, "v0": 36.0, "drag": 1.5, "grav": 4.6, "tail": 0.35, "width": 0.17, "part": 0.8, "inner": 0.0, "crack": 1.0, "g": true},
	"palm": {"life": 3.8, "v0": 42.0, "drag": 1.1, "grav": 6.0, "tail": 1.0, "width": 0.42, "part": 0.07, "inner": 0.0},
	"fan": {"life": 1.9, "v0": 27.0, "drag": 0.7, "grav": 9.0, "tail": 0.55, "width": 0.09, "part": 0.35, "inner": 0.0, "fan": 0.28}}
var pool := []; var rk := []; var boom: AudioStreamWAV; var bp := []; var lt: OmniLight3D; var fl := 0.0; var q_ := []; var cam: Callable; var lp := Vector3.ZERO
func mesh(n, seg) -> ArrayMesh:
	var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var C := PackedColorArray(); var X := PackedInt32Array(); var rn := RandomNumberGenerator.new(); rn.seed = 4
	for i in n:
		var y = 1.0 - 2.0 * (i + 0.5) / n; var a = i * 2.39996; var r = sqrt(1 - y * y); var d = (Vector3(cos(a) * r, y, sin(a) * r) + Vector3(rn.randf_range(-1, 1), rn.randf_range(-1, 1), rn.randf_range(-1, 1)) * 0.06).normalized(); var c = Color(rn.randf(), rn.randf(), rn.randf(), rn.randf()); var o = P.size()
		for j in seg + 1:
			for k in 2: P.append(Vector3.ZERO); N.append(d); U.append(Vector2(float(j) / seg, k)); C.append(c)
		for j in seg:
			for k in [0, 1, 2, 1, 3, 2]: X.append(o + j * 2 + k)
	var A := []; A.resize(Mesh.ARRAY_MAX); A[0] = P; A[1] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_INDEX] = X; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m
func glow(s, c) -> MeshInstance3D:
	var o := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(s, s); o.mesh = q; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.disable_fog = true; m.albedo_color = c
	var t := GradientTexture2D.new(); t.width = 64; t.height = 64; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0); var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0, 0.15, 0.45, 1]); gr.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)]); t.gradient = gr; m.albedo_texture = t; o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visible = false; add_child(o); return o
func setup(cam_, bm):
	cam = cam_; boom = bm; var me = mesh(300, 9); var sh = load("res://shd/firework.gdshader")
	for k in 14:
		var o := MeshInstance3D.new(); o.mesh = me; var m := ShaderMaterial.new(); m.shader = sh; o.material_override = m; o.custom_aabb = AABB(Vector3.ONE * -70, Vector3.ONE * 140); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visible = false; add_child(o); pool.append({"o": o, "m": m, "t": -1.0, "life": 1.0, "fl": glow(34.0, Color.WHITE), "sm": glow(46.0, Color.WHITE), "c": Color.WHITE, "k": 1.0})
	for k in 8:
		var o := MeshInstance3D.new(); o.mesh = me; var m := ShaderMaterial.new(); m.shader = sh; for q in [["life", 9.0], ["v0", 2.6], ["drag", 1.2], ["grav", 6.0], ["tail", 0.8], ["width", 0.055], ["part", 0.45], ["c1", Vector3(1.0, 0.62, 0.25)], ["c2", Vector3(1.0, 0.45, 0.1)]]: m.set_shader_parameter(q[0], q[1])
		o.material_override = m; o.custom_aabb = AABB(Vector3.ONE * -12, Vector3.ONE * 24); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visible = false; add_child(o); rk.append({"o": o, "m": m, "t": -1.0, "g": glow(2.6, Color(1.0, 0.8, 0.5)), "a": Vector3.ZERO, "h": 30.0, "ty": "peony", "c": Color.WHITE})
	lt = OmniLight3D.new(); lt.omni_range = 120; lt.omni_attenuation = 0.6; lt.light_energy = 0; add_child(lt)
	for k in 6: var p := AudioStreamPlayer.new(); p.stream = boom; p.bus = "Fx"; add_child(p); bp.append(p)
func fire(a: Vector3, h: float, ty: String, c: Color, dl := 0.0): q_.append([dl, a, h, ty, c])
func pop(p: Vector3, ty: String, c: Color, k := 1.0, snd := true):
	var e = pool.pop_front(); pool.append(e); var T = TY[ty]; var m = e.m
	for q in ["life", "v0", "drag", "grav", "tail", "width", "part", "inner", "flat_", "crack", "fan"]: m.set_shader_parameter(q, T.get(q, 0.0) * (k if q == "v0" else 1.0))
	var g_ = T.get("g", false); var a = Color(1.0, 0.66, 0.24) if g_ else c; var b = Color(1.0, 0.85, 0.5) if g_ else Color.from_hsv(fposmod(c.h + 0.42, 1.0), 0.9, 1.0); m.set_shader_parameter("c1", Vector3(a.r, a.g, a.b)); m.set_shader_parameter("c2", Vector3(b.r, b.g, b.b)); m.set_shader_parameter("rot", Basis.from_euler(Vector3(randf_range(-0.7, 0.7), randf() * TAU, randf_range(-0.7, 0.7)) if ty != "fan" else Vector3(0, randf() * TAU, 0)))
	e.o.position = p; e.t = 0.0; e.life = T.life; e.o.visible = true; e.c = a; e.k = k; e.fl.position = p; e.sm.position = p; e.fl.visible = ty != "fan"; e.sm.visible = ty != "fan"; m.set_shader_parameter("t", 0.0)
	if ty == "fan": return
	fl = 1.0; lp = p; lt.position = p; lt.light_color = a.lerp(Color.WHITE, 0.3)
	if snd: var s = bp.pop_front(); bp.append(s); var dd = to_global(p).distance_to(cam.call()); s.volume_db = clampf(-3 - dd * 0.055, -40, -4); s.pitch_scale = randf_range(0.75, 1.12) * (0.85 if ty == "willow" else 1.0); get_tree().create_timer(minf(dd / 340.0, 1.5)).timeout.connect(s.play)
func clear():
	q_.clear(); lt.light_energy = 0
	for e in pool: e.t = -1.0; e.o.visible = false; e.fl.visible = false; e.sm.visible = false
	for r in rk: r.t = -1.0; r.o.visible = false; r.g.visible = false
func step(dt):
	for i in range(q_.size() - 1, -1, -1):
		q_[i][0] -= dt
		if q_[i][0] <= 0:
			var q = q_[i]; q_.remove_at(i)
			if q[2] <= 0: pop(q[1], q[3], q[4]); continue
			for r in rk:
				if r.t < 0: r.t = 0.0; r.a = q[1]; r.h = q[2]; r.ty = q[3]; r.c = q[4]; r.o.visible = true; r.g.visible = true; break
	for r in rk:
		if r.t < 0: continue
		r.t += dt / 1.15; var u = minf(r.t, 1.0); r.o.position = r.a + Vector3(sin(u * 9.0 + r.h) * 0.25, r.h * (1.0 - pow(1.0 - u, 1.8)), 0); r.g.position = r.o.position; r.m.set_shader_parameter("t", 0.25 + fmod(r.t * 5.0, 0.9)); r.m.set_shader_parameter("rot", Basis(Vector3.RIGHT, PI)); 
		if r.t >= 1.0: r.t = -1.0; r.o.visible = false; r.g.visible = false; pop(r.o.position, r.ty, r.c)
	for e in pool:
		if e.t < 0: continue
		e.t += dt; e.m.set_shader_parameter("t", e.t)
		if e.fl.visible: var k = maxf(0.0, 1.0 - e.t * 5.0); e.fl.material_override.albedo_color = Color(1, 0.95, 0.85, k * 0.9); e.fl.scale = Vector3.ONE * (0.4 + e.t * 3.0); e.fl.visible = k > 0
		if e.sm.visible: var f = e.t / (e.life + 1.0); e.sm.scale = Vector3.ONE * (0.35 + f * 0.9); e.sm.position = e.o.position + Vector3(e.t * 0.8, -e.t * 0.7, 0); e.sm.material_override.albedo_color = Color(e.c.r, e.c.g, e.c.b, 0.10 * smoothstep(0.0, 0.1, f) * (1.0 - f))
		if e.t > e.life + 1.0: e.t = -1.0; e.o.visible = false; e.fl.visible = false; e.sm.visible = false
	fl = maxf(0.0, fl - dt * 1.7); lt.light_energy = fl * fl * 6.0
