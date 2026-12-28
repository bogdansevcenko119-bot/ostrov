global uniform float night;
uniform sampler2D nz : filter_linear_mipmap, repeat_enable;
uniform sampler2D st : filter_linear_mipmap, repeat_enable;
#ifdef ARR
uniform sampler2DArray ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 PA[32]; uniform vec4 PB[32]; uniform vec4 PC[32]; uniform vec4 PM[32]; varying flat int id_;
#else
uniform sampler2D ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tn : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform float proto = 0.0;
uniform sampler2D rm : source_color, filter_linear_mipmap, repeat_enable;
#ifndef ARR
uniform vec3 MA = vec3(1.0); uniform vec4 pa = vec4(0.0); uniform vec4 pb = vec4(0.0); uniform vec4 pc = vec4(0.0);
#endif
uniform vec3 sg = vec3(0.0); // pa: вид краски, доля фото, шероховатость, металл; pb: рельеф, метры, подтёки, камень; pc: образец, тень в цвет, мокрое, внутри
varying vec3 lp; varying vec3 ln; varying float h0; varying vec3 vd;
vec3 lin(vec3 c){ return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
float n2(vec2 p){ return texture(nz, p / 64.0).r; }
void vertex(){
	lp = VERTEX; ln = NORMAL;
#ifdef ARR
	id_ = int(UV2.y + 0.5);
#endif
	if (proto > 0.5) { h0 = VERTEX.y; lp += MODEL_MATRIX[3].xyz * vec3(1.0, 0.0, 1.0); }
	else { h0 = VERTEX.z > 106.0 ? VERTEX.y + 9.4 : VERTEX.y + 0.035 * max(0.0, length(VERTEX.xz) - 28.0); }
#ifdef GLASS
	vd = transpose(mat3(MODEL_MATRIX)) * ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD);
#endif
}
#ifdef TOWER
vec3 glow(vec3 w, vec3 n){ // прожекторы снизу, в нишах арок, на карнизе и на крыше
	float R = length(w.xz); float y = w.y; vec3 o = vec3(1.0, 0.74, 0.44); float up = 0.55 + 0.45 * clamp(-n.y, 0.0, 1.0) + 0.25 * clamp(n.y, 0.0, 1.0);
	float g = (0.62 + exp(-y / 10.0)) * step(y, 34.2) * step(0.2, y) * mix(1.0, 0.28, smoothstep(9.5, 16.0, R));
	float az = atan(w.x, w.z) * 14.0 / 6.2831853; float lamp = abs(fract(az) - 0.5);
	if (y > 34.2 && y <= 35.9) g = 0.30 + 0.5 * clamp(-n.y, 0.0, 1.0);
	if (y > 35.9 && y < 40.95) g = R < 7.9 ? 2.1 * exp(-(y - 35.9) / 2.6) + 0.55 : 0.42 + 0.35 * exp(-abs(y - 36.0));
	if (y > 40.8 && y <= 42.05) g = 0.38 + 0.6 * clamp(-n.y, 0.0, 1.0);
	if (y > 42.05 && y < 46.2) g = R < 7.9 ? 0.35 + 2.6 * exp(-(y - 42.0) / 1.5) * smoothstep(0.0, 0.5, lamp) : 0.25;
	if (y >= 46.2) { g = 0.95 * exp(-(y - 46.2) / 8.0) + 0.16; o = mix(o, vec3(1.0, 0.84, 0.64), 0.5); }
	if (y > 62.0) g = 1.0;
	if (y < 0.2) g = 0.8 * exp(-abs(R - 13.0) / 8.0);
	return o * g * (y < 0.2 ? 1.0 : up);
}
#endif
void fragment(){
	vec2 Pt = UV; vec3 N0 = NORMAL;
#ifdef ARR
	vec4 pa = PA[id_]; vec4 pb = PB[id_]; vec4 pc = PC[id_]; vec3 MA = PM[id_].rgb;
#endif
#ifdef GLASS
	bool shp = pa.x > 1.5; vec4 cu = pa.x > 0.5 && pa.x < 1.5 ? texture(ta, UV) : vec4(0.0);
	vec2 ce = floor(UV * 4.0); float id = shp ? floor(COLOR.r * 8.0) : ce.x + ce.y * 4.0; vec2 lc = (shp ? UV : fract(UV * 4.0)) - 0.5;
	vec3 dd = normalize(vd); vec3 nn = normalize(ln); vec3 tt = normalize(cross(vec3(0.0, 1.0, 0.0), nn)); vec3 q = vec3(dot(dd, tt), dd.y, max(0.05, -dot(dd, nn)));
	q = normalize(vec3(q.xy / q.z * 0.62 + lc * (shp ? vec2(1.7, -0.7) : vec2(0.9, -0.5)), 1.0));
	float rw = mod(id, 3.0) < 1.5 ? 0.0 : 1.0;
	vec3 ro = textureLod(rm, vec2(atan(q.x, q.z) / 6.2832 + fract(id * 0.382) + 0.13, (rw + clamp(0.5 - asin(clamp(q.y, -1.0, 1.0)) / 3.1416, 0.03, 0.97)) * 0.5), 1.0).rgb * mix(0.6, 1.0, fract(id * 0.71 + 0.3));
	float lit = 1.0; float kd = 0.60; float kn = 2.0;
	if (pa.x > 0.5 && pa.x < 1.5) { lit = step(0.45, COLOR.r); kd = 0.40; kn = 1.5; }
	else { ro = mix(vec3(dot(ro, vec3(0.3, 0.59, 0.11))), ro, 0.55) * vec3(1.05, 0.98, 0.88); }
	ALBEDO = cu.rgb * cu.a * 0.95 + 0.01; METALLIC = 0.1; ROUGHNESS = 0.05; SPECULAR = 0.6;
	vec3 inn = mix(ro * kd, ro * vec3(1.40, 0.98, 0.58) * kn * lit * mix(0.6, 1.25, fract(COLOR.r * 7.3)) * 0.55 + 0.004, night);
	EMISSION = inn * (1.0 - cu.a) + cu.rgb * cu.a * vec3(1.0, 0.70, 0.40) * night * lit * 0.35;
	vec2 wq = vec2(n2(lp.xy * 9.0 + lp.z * 7.0), n2(lp.yz * 9.0 + lp.x * 7.0)) - 0.5; NORMAL = normalize(N0 + vec3(wq * 0.05, 0.0));
#elif defined(CLEAR)
	ALBEDO = vec3(0.55, 0.62, 0.66); ALPHA = 0.13; ROUGHNESS = 0.04; SPECULAR = 0.8;
#elif defined(LEAF)
	vec4 q = texture(ta, UV); ALBEDO = q.rgb * COLOR.rgb * vec3(1.42, 1.40, 1.18); ALPHA = q.a; ALPHA_SCISSOR_THRESHOLD = 0.42; ROUGHNESS = 0.85; SPECULAR = 0.15; if (!FRONT_FACING) { NORMAL = -NORMAL; }
	EMISSION = ALBEDO * vec3(1.0, 0.75, 0.45) * (0.02 + UV2.x * 0.5) * night;
#elif defined(LAMP)
	ALBEDO = lin(COLOR.rgb) * 0.8; EMISSION = lin(COLOR.rgb) * mix(pa.x * 0.25, pa.x * 2.4, night); ROUGHNESS = 0.4;
#else
	float ao = clamp(COLOR.a * 1.05 + 0.10, 0.0, 1.0); float lt = UV2.x * 1.05; vec3 b;
#ifdef ARR
	vec3 t = texture(ta, vec3(Pt, float(id_))).rgb; vec3 nm = texture(tn, vec3(Pt, float(id_))).rgb;
#else
	vec3 t = texture(ta, Pt).rgb; vec3 nm = texture(tn, Pt).rgb;
#endif
	if (pa.x < 1.5) { b = COLOR.rgb * 1.4 * t; }
	else if (pa.x < 2.5) { b = lin(COLOR.rgb) * mix(vec3(1.0), t / MA, pa.y); }
	else { b = mix(t, lin(COLOR.rgb) * t / MA, nm.b); }
#ifdef TOWER
	if (pb.w > 0.5) { float an = atan(lp.x, lp.z) * 8.0; float big = n2(vec2(an * 1.7, lp.y * 1.7)) * 0.6 + n2(vec2(an * 0.45 + 9.0, lp.y * 0.45)) * 0.4; b *= mix(0.84, 1.14, smoothstep(0.25, 0.75, big));
	float s = textureLod(st, vec2(an / 3.6, lp.y / 9.0), 0.0).r; float run = 0.0; float y = lp.y;
	if (pb.w < 1.5) { run = exp(-max(0.0, 33.3 - y) / 3.2) * smoothstep(0.35, 0.95, s) + exp(-max(0.0, 28.0 - y) / 2.4) * step(y, 28.0) * smoothstep(0.55, 1.0, s) * 0.8 + exp(-max(0.0, 14.1 - y) / 2.0) * step(y, 14.1) * smoothstep(0.5, 1.0, s) * 0.7 + exp(-max(0.0, y) / 0.9) * (0.35 + 0.6 * s); }
	else if (pb.w < 2.5) { run = smoothstep(0.3, 0.95, s) * 0.55 * step(34.0, y); }
	else if (pb.w < 3.5) { run = exp(-abs(y - 40.8) / 1.1) * smoothstep(0.35, 0.95, s) + smoothstep(0.62, 1.0, s) * 0.45; }
	b *= mix(vec3(1.0), vec3(0.40, 0.36, 0.32), clamp(run, 0.0, 1.0) * 0.62); }
#endif
#ifdef WALL
	{ vec2 m = Pt * pb.y; float s = texture(st, m * vec2(1.0 / 3.3, 1.0 / 9.0)).r; float big = n2(m * 1.3) * 0.6 + n2(m * 0.37 + 7.0) * 0.4; b *= mix(0.88, 1.09, smoothstep(0.25, 0.75, big));
	b *= mix(vec3(1.0), vec3(0.50, 0.45, 0.39), clamp(smoothstep(0.62, 1.0, s) * pb.z + exp(-max(0.0, h0 - 0.1) / 0.5) * (0.25 + 0.6 * s) * step(h0, 3.5), 0.0, 0.8)); }
#endif
#ifdef GROUND
	{ float big = n2(lp.xz * 1.1) * 0.6 + n2(lp.xz * 0.31 + 3.0) * 0.4; b *= mix(0.70, 1.16, smoothstep(0.25, 0.75, big)); }
#endif
	b *= mix(vec3(1.0), mix(vec3(0.55, 0.50, 0.45), vec3(1.0), smoothstep(0.0, 0.75, ao)), pc.y);
	float r = pa.x > 2.5 ? mix(0.97, pa.z, nm.b) : clamp(pa.z * mix(0.62, 1.30, nm.b), 0.05, 1.0); float pud = 0.0; float rf = 0.0;
#ifdef GROUND
	r = max(r, 0.62); // сухая брусчатка, без луж
#endif
	ALBEDO = b; ROUGHNESS = r; METALLIC = pa.w; SPECULAR = 0.35; AO = mix(0.26, 1.0, ao);
	{ vec3 p1 = dFdx(VERTEX); vec3 p2 = dFdy(VERTEX); vec2 d1 = dFdx(Pt); vec2 d2 = dFdy(Pt); float dt = d1.x * d2.y - d1.y * d2.x; if (abs(dt) > 1e-14) { vec3 T = normalize(p1 * d2.y - p2 * d1.y) * sign(dt); vec3 B = normalize(p2 * d1.x - p1 * d2.x) * sign(dt); vec2 m = nm.rg * 2.0 - 1.0; NORMAL = normalize(N0 + (T * m.x - B * m.y) * pb.x * (1.0 - pud * 0.96)); } }
#ifdef TOWER
	EMISSION = b * vec3(1.0, 0.70, 0.38) * lt * night * 0.35 + b * glow(lp, normalize(ln)) * mix(0.35, 1.0, smoothstep(0.0, 0.8, COLOR.a)) * night * 0.55;
#else
	float nn = max(night * mix(1.0, 0.85, pc.w), 0.55 * pc.w); EMISSION = b * (vec3(1.0, 0.70, 0.38) * lt * mix(0.3, 1.0, smoothstep(0.0, 0.8, COLOR.a)) + vec3(0.010, 0.013, 0.022) + sg) * nn * 0.34;
#endif
#endif
}
