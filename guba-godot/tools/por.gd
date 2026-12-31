extends SceneTree
# собирает res://scn/car7.scn из por.bin (сделан g63/conv.py)
const D := "/home/claude/por/"
var F: PackedFloat32Array; var I: PackedInt32Array; var SH := {}; var REF := {}
func a3(q):
	var o := PackedVector3Array()
	o.resize(q[1] / 3)
	for i in o.size():
		o[i] = Vector3(F[q[0] + i * 3], F[q[0] + i * 3 + 1], F[q[0] + i * 3 + 2])
	return o
func arr(m, tan) -> Array:
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = a3(m.p); A[Mesh.ARRAY_NORMAL] = a3(m.n)
	if m.has("u"):
		var u := PackedVector2Array()
		u.resize(m.u[1] / 2)
		for i in u.size():
			u[i] = Vector2(F[m.u[0] + i * 2], F[m.u[0] + i * 2 + 1])
		A[Mesh.ARRAY_TEX_UV] = u
	if m.has("c"):
		var c := PackedColorArray()
		c.resize(m.c[1] / 4)
		for i in c.size():
			c[i] = Color(F[m.c[0] + i * 4], F[m.c[0] + i * 4 + 1], F[m.c[0] + i * 4 + 2], F[m.c[0] + i * 4 + 3])
		A[Mesh.ARRAY_COLOR] = c
	A[Mesh.ARRAY_INDEX] = I.slice(m.i[0], m.i[0] + m.i[1])
	if tan: var st := SurfaceTool.new(); st.create_from_arrays(A); st.generate_tangents(); A = st.commit_to_arrays()
	return A
func shd(defs, md) -> Shader:
	var k = md + "|" + ",".join(defs)
	if SH.has(k): return SH[k]
	var s := Shader.new(); var t = "shader_type spatial;\nrender_mode " + md + ";\n"
	for d in defs: t += "#define " + d + "\n"
	s.code = t + "#include \"res://shd/uber.gdshaderinc\"\n"; var p = "res://shd/p%d.gdshader" % SH.size(); ResourceSaver.save(s, p); s = load(p); SH[k] = s; return s
# материал: цвет, металл, шероховатость, картинка, рельеф, обрезка по прозрачности, свет днём и ночью
const MT := {"plastic_mgl_060606FF.001": ["#1d1d1d", 0.00, 0.55, -1, -1], "carPaint.003": ["#d8d8d8", 0.00, 0.55, -1, -1], "headlight_1.001": ["#595959", 0.00, 0.55, -1, -1], "carbon_roof.001": ["#c4c4c4", 0.10, 0.30, "carb.png", -1], "metal_radiator.002": ["#333333", 0.60, 0.50, -1, -1], "headlight_1.001_0": ["#ffffff", 0.00, 0.55, "badge.png", -1], "glass.002": ["#e7e7e7", 0.00, 0.55, -1, -1], "symbols.004": ["#191919", 0.00, 0.55, -1, -1], "antichrome.001": ["#333333", 1.00, 0.28, -1, -1], "red.001": ["#a7a7a7", 0.00, 0.55, -1, -1], "headlight_1.001_1": ["#272727", 0.00, 0.80, -1, -1], "plastic_mgl.001": ["#4d4d4d", 0.00, 0.55, -1, -1], "carpet.001": ["#242424", 0.00, 0.95, -1, -1], "speakers.001": ["#2c2c2c", 0.00, 0.95, -1, -1], "ID04_plastic_textured_001_060606FF.001": ["#313131", 0.00, 0.55, -1, -1], "gauges_chrome.001": ["#ffffff", 1.00, 0.28, -1, -1], "blackGlass.001": ["#1f1f1f", 0.00, 0.12, -1, -1], "symbols_1.003": ["#303030", 0.00, 0.55, -1, -1], "symbols.004_0": ["#303030", 0.00, 0.55, -1, -1], "symbols.004_1": ["#ffffff", 0.00, 0.80, -1, -1], "ID08_fabric_002.001": ["#4c4c4c", 0.00, 0.95, -1, -1], "symbols.004_2": ["#6f6f6f", 0.00, 0.95, "alc.png", -1], "rivet_001_747474FF.001": ["#292929", 0.00, 0.55, -1, -1], "headlight_1.001_2": ["#6f6f6f", 0.00, 0.95, "alc.png", -1], "seatbelt.001": ["#3e3e3e", 0.00, 0.95, -1, -1], "plastic_1.001": ["#444444", 0.00, 0.55, -1, -1], "int_chrome.003": ["#d1d1d1", 1.00, 0.28, -1, -1], "GT3RS_black": ["#6f6f6f", 1.00, 0.28, -1, -1], "wheels_chrome_1": ["#6d6d6d", 1.00, 0.28, -1, -1], "TwiXeR_992.001": ["#4d4d4d", 0.60, 0.50, -1, -1], "exhausttip_antichrome.001": ["#777777", 1.00, 0.28, -1, -1], "ID08_fabric_002_FFFFFFFF.003": ["#e7e7e7", 0.00, 0.95, -1, -1], "engine.001": ["#2f2f2f", 0.60, 0.50, -1, -1], "rubbertrim.008": ["#616161", 0.00, 0.80, -1, -1], "int_chrome.005": ["#3f3f3f", 1.00, 0.28, -1, -1], "ID03_stitch_001vents_a.003": ["#3f3f3f", 0.00, 0.55, -1, -1], "rubbertrim.009": ["#5f5f5f", 0.00, 0.80, -1, -1], "Interior_D": ["#2d2d2d", 0.00, 0.55, -1, -1], "ID06_stitch_001": ["#ffffff", 0.00, 0.55, "badge.png", -1], "ID03_stitch_001_111111FF.005": ["#e71600", 0.00, 0.55, -1, -1], "carpet.002": ["#616161", 0.00, 0.95, "alc.png", -1], "ID01_plastic_lgl_010101FF": ["#585858", 0.00, 0.55, -1, -1], "symbols_6": ["#8a8d92", 0.00, 0.55, "g.png", -1], "symbols_1.003_0": ["#e7e7e7", 0.00, 0.55, -1, -1], "glass.004": ["#858585", 0.00, 0.55, -1, -1], "glass_int.001": ["#e7e7e7", 0.00, 0.55, -1, -1], "ID05_leather_coarse_mglshifterassy_a_2.002": ["#272727", 0.00, 0.62, -1, "nm.png"], "rubbertrim.011": ["#3d3d3d", 0.00, 0.80, -1, -1], "chrome.003": ["#171717", 1.00, 0.28, -1, -1], "ID03_stitch_001_111111FF.006": ["#e70015", 0.00, 0.55, -1, -1], "ID02_leather_MGL.003": ["#555555", 0.00, 0.62, -1, "nm.png"], "plastic.004": ["#1c1c1e", 0.00, 0.88, -1, -1], "ID03_stitch_001vents_a.004": ["#3f3f3f", 0.00, 0.55, -1, -1], "ID05_leather_coarse_mglvents_a.003": ["#1c1c1e", 0.00, 0.88, -1, "nm.png"], "seat_leather.004": ["#525252", 0.00, 0.62, -1, "nm.png"], "ID04_plastic_textured_001shifterassy_a.003": ["#707070", 0.00, 0.55, -1, -1], "ID08_fabric_002centerconsolestructure_a.003": ["#e7000e", 0.00, 0.95, -1, -1], "gps_screen.003": ["#333333", 0.00, 0.12, -1, -1], "upper_leather.004": ["#494949", 0.00, 0.62, -1, "nm.png"], "plastic_2.003": ["#5a5a5a", 0.00, 0.55, -1, -1], "gauges_1.003": ["#101012", 0.00, 0.70, -1, -1], "gauges_9000.001": ["#303030", 0.00, 0.12, -1, -1], "gauges_9000.001_0": ["#ffffff", 0.00, 0.12, "g.png", -1], "dash_clock_1.001": ["#e7e7e7", 0.00, 0.55, -1, -1], "gauges_chrome_2.001": ["#dadada", 1.00, 0.28, -1, -1], "int_chrome.007": ["#595959", 1.00, 0.28, -1, -1], "plastic_mgl_060606FF.002": ["#454545", 0.00, 0.55, -1, -1], "ID09_rubbertrim_FFFFFFFF.002": ["#3f3f3f", 0.00, 0.80, -1, -1], "ID04_plastic_textured_001_060606FF.002": ["#424242", 0.00, 0.55, -1, -1], "ID05_leather_coarse_mgl_171717FF.002": ["#3f3f3f", 0.00, 0.62, -1, "nm.png"], "speakers.002": ["#232323", 0.00, 0.95, -1, -1], "antichrome.002": ["#e7e7e7", 1.00, 0.28, -1, -1], "taillight_running.001": ["#e7e7e7", 0.00, 0.55, -1, -1], "brakelight_1.002": ["#990000", 0.00, 0.55, -1, -1], "plastic_smooth.001": ["#3b3b3b", 0.30, 0.20, -1, -1], "gauges_screen.001": ["#ffffff", 0.00, 0.12, -1, -1], "led_lights.001": ["#a0a0a0", 0.30, 0.20, -1, -1], "headlight_high.001": ["#e7e7e7", 0.30, 0.20, -1, -1], "plastic_mgl.002": ["#333333", 0.00, 0.55, -1, -1], "seat_leather_2.001": ["#a6000f", 0.00, 0.62, -1, "nm.png"], "ID05_leather_coarse_mgl_FFFFFFFF.001": ["#4f4f4f", 0.00, 0.62, -1, "nm.png"], "ID08_fabric_002_B60000FF.001": ["#7d0100", 0.00, 0.95, -1, -1], "symbols_3.001": ["#3d3d3d", 0.00, 0.55, -1, -1], "carPaint.008": ["#202020", 0.00, 0.95, -1, -1], "Scene_-_Root.002": ["#1d1d1d", 0.00, 0.80, -1, -1], "amdb11_brake.002": ["#a0a0a0", 0.90, 0.35, -1, -1], "amdb11_misc_chrome.002": ["#3e3e3e", 1.00, 0.28, -1, -1], "amdb11_caliper.002": ["#e13027", 0.10, 0.30, -1, -1]}
func mat(n):
	if REF.has(n): return REF[n]
	var q = MT[n]; var d := []; var m := ShaderMaterial.new(); var P := {}
	if typeof(q[3]) == TYPE_STRING: d.append("MAP"); P.t_map = load("res://tex/p_%s" % q[3])
	if typeof(q[4]) == TYPE_STRING: d.append("NM"); P.t_nm = load("res://tex/p_%s" % q[4]); P.nscale = 1.0
	d.append("CAR"); P.t_noise = load("res://tex/noise.png"); P.t_snow = load("res://tex/n_snow.webp"); P.isgl = 0.0; m.shader = shd(d, "cull_disabled"); m.resource_name = n; var c = Color(q[0]).srgb_to_linear(); P.col = Vector4(c.r, c.g, c.b, 1); P.metal = q[1]; P.rough = q[2]
	for k in P: m.set_shader_parameter(k, P[k])
	REF[n] = m; return m
func mesh(L) -> ArrayMesh:
	var M := ArrayMesh.new()
	for q in L: M.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q[0]); M.surface_set_material(M.get_surface_count() - 1, q[1])
	return M
func _init():
	var b = FileAccess.get_file_as_bytes(D + "por.bin"); F = b.to_float32_array(); I = b.to_int32_array(); var J = JSON.parse_string(FileAccess.get_file_as_string(D + "por.json"))
	var c5 = load("res://scn/car5.scn").instantiate(); var fm
	for o in c5.find_children("*", "MeshInstance3D", true, false):
		for i in o.mesh.get_surface_count():
			var m = o.mesh.surface_get_material(i)
			if o.name == "Far": fm = m
			if m.resource_name in ["CarPaint", "CarGlass", "CarGlassDark", "CarLens", "CarTailLight", "CarScreen", "CarCenter"] and not REF.has(m.resource_name): REF[m.resource_name] = m.duplicate() if m.resource_name == "CarPaint" else m
	var pc = Color("#d9dbde").srgb_to_linear(); REF.CarPaint.set_shader_parameter("col", Vector4(pc.r, pc.g, pc.b, 1)); REF.CarPaint.set_shader_parameter("rough", 0.24)
	var R := Node3D.new(); R.name = "Car7"; var T := Node3D.new(); T.name = "Root"; R.add_child(T); var cab := Node3D.new(); cab.name = "cab"; T.add_child(cab)
	var by := {}
	for p in J.parts:
		if not by.has(p.g): by[p.g] = []
		by[p.g].append([arr(p, MT.has(p.m) and typeof(MT[p.m][4]) == TYPE_STRING), mat(p.m)])
	for g in by:
		var o := MeshInstance3D.new(); o.name = g; o.mesh = mesh(by[g]); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var v = J.pv[g]; o.position = Vector3(v[0], v[1], v[2]); (T if g.begins_with("Wheel") or g.begins_with("Cal") else cab).add_child(o)
		if g == "Body": screens(o)
	var f := MeshInstance3D.new(); f.name = "Far"; f.mesh = mesh([[arr(J.far, false), fm]]); R.add_child(f)
	var h := MeshInstance3D.new(); h.name = "Shade"; h.mesh = mesh([[arr(J.shade, false), fm]]); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; R.add_child(h)
	own(R, R); var s := PackedScene.new(); s.pack(R); print(ResourceSaver.save(s, "res://scn/car7.scn", ResourceSaver.FLAG_COMPRESS)); quit()
const SC := [["CarScreen", Vector3(0.344, 0.906, 0.350), 0.30, 0.107], ["CarCenter", Vector3(-0.045, 0.852, 0.352), 0.32, 0.114]]
func screens(b): # два экрана на панели
	for q in SC:
		var A := []; A.resize(Mesh.ARRAY_MAX); var x = q[2] / 2; var y = q[3] / 2; var t = Vector3(0, cos(0.12), sin(0.12)) * y; var X = Vector3(x, 0, 0)
		A[Mesh.ARRAY_VERTEX] = PackedVector3Array([q[1] + X + t, q[1] - X + t, q[1] - X - t, q[1] + X - t]); var n = Vector3(0, 0.12, -1).normalized(); A[Mesh.ARRAY_NORMAL] = PackedVector3Array([n, n, n, n]); A[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]); A[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		b.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); b.mesh.surface_set_material(b.mesh.get_surface_count() - 1, REF[q[0]])
func own(n, r):
	for c in n.get_children(): c.owner = r; own(c, r)
