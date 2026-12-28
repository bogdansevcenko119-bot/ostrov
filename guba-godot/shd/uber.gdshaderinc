// общие материалы ГУБА GEN: стены, снег, асфальт, стекло, деревья
global uniform float night;
uniform vec4 col = vec4(1.0);
uniform vec3 em_d = vec3(0.0);
uniform vec3 em_n = vec3(0.0);
uniform float rough = 1.0;
uniform float metal = 0.0;
uniform float spec = 0.5;
uniform float nscale = 1.0;
uniform float dirt = 1.0;
#ifdef MAP
uniform sampler2D t_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
#ifdef NM
uniform sampler2D t_nm : hint_normal, filter_linear_mipmap, repeat_enable;
#endif
#ifdef EM
uniform sampler2D t_em : source_color, filter_linear_mipmap, repeat_enable;
#endif
#ifdef CUT
uniform float cut = 0.3;
#endif
#if defined(WALL) || defined(GSNOW) || defined(GASPH)
#define WORLD
#endif
#if defined(WORLD) || defined(LMAP)
varying vec3 nW;
#endif
#ifdef LMAP
uniform sampler2D t_lm : filter_linear, repeat_disable;
#endif
#ifdef WORLD
uniform sampler2D t_snow : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D t_cit : filter_linear, repeat_disable;
varying vec3 nN;
float vn(vec2 p) { return texture(t_noise, p / 64.0).r; }
float cI(vec2 p) { return step(-697.0, p.x) * step(p.x, 440.0) * step(-297.0, p.y) * step(p.y, 757.0); }
vec3 cS(vec2 p) { return mix(vec3(1.0), texture(t_cit, (p - vec2(-700.0, -300.0)) / vec2(1180.0, 1060.0)).rgb, cI(p)); }
#endif
#if defined(GSNOW) || defined(GASPH)
uniform sampler2D t_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_an : hint_normal, filter_linear_mipmap, repeat_enable;
#endif
#ifdef GSNOW
uniform sampler2D t_e : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_l : source_color, filter_linear_mipmap, repeat_enable;
#endif

#ifdef CAR
uniform sampler2D t_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D t_snow : source_color, filter_linear_mipmap, repeat_enable;
uniform float isgl = 0.0;
instance uniform float i_snow = 0.0;
instance uniform float i_dirt = 0.0;
instance uniform float i_y = 0.0;
instance uniform float i_in = 0.0;
instance uniform vec4 i_p = vec4(0.0);
instance uniform vec2 i_w = vec2(0.0);
varying vec3 lP;
varying vec3 wN;
varying float hY;
#endif

void vertex() {
#ifdef CAR
	lP = VERTEX;
	wN = normalize(mat3(MODEL_MATRIX) * NORMAL);
	hY = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - i_y;
#endif
#if defined(WORLD) || defined(LMAP)
	nW = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
#ifdef WORLD
	nN = normalize(mat3(MODEL_MATRIX) * NORMAL);
#endif
#ifdef GRASS
	vec3 b = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.7 + b.x * 0.7 + b.z) * 0.10 * VERTEX.y;
#endif
#ifdef LEAF
	vec3 b2 = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX.x += sin(TIME * 0.9 + b2.x) * 0.0035 * VERTEX.y * VERTEX.y * 0.15;
#endif
}

void fragment() {
	vec4 c = col;
	float ro = rough;
	float me = metal;
#if defined(VC) && !defined(PISTE)
	c.rgb *= COLOR.rgb;
#endif
#ifdef FAR
	ro = COLOR.a;
#endif
#ifdef MAP
	vec4 tx = texture(t_map, UV);
	c *= tx;
#endif
#ifdef WORLD
	vec3 n = normalize(nN);
	float dc = length(VERTEX);
#endif
#ifdef GSNOW
	vec2 w = nW.xz;
	float a2 = texture(t_snow, w / 19.0 + 0.3).r;
	vec3 sn = mix(texture(t_a, w / 3.7).rgb, texture(t_a, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * w / 13.0).rgb, 0.5) * (0.90 + 0.14 * a2);
	float g0 = vn(w * 0.11) * 0.5 + vn(w * 0.47 + 5.0) * 0.3 + vn(w * 1.7) * 0.2;
	sn *= mix(vec3(0.60, 0.66, 0.76), vec3(0.84, 0.86, 0.90), smoothstep(0.2, 0.8, g0));
	vec3 cm = cS(w);
	float dR = (cm.g - 0.5) * 24.0;
	float g1 = vn(w * 0.19) * 0.55 + vn(w * 0.83 + 4.0) * 0.28 + vn(w * 3.1) * 0.17;
	float nM = smoothstep(0.60, 0.74, g1 + (1.0 - cm.r) * 0.42 + (0.62 - a2) * 0.25) * 0.92;
	float dt = smoothstep(3.2, 0.2, dR + (vn(w * 1.1) - 0.5) * 3.0);
	sn *= mix(vec3(1.0), vec3(0.66, 0.62, 0.58), dt * (0.45 + 0.4 * vn(w * 2.7)));
	vec3 ea = mix(texture(t_e, w / 3.1).rgb * 1.05, texture(t_l, w / 2.6).rgb * vec3(0.50, 0.43, 0.36), smoothstep(0.35, 0.65, vn(w * 0.6 + 3.0)));
#ifdef PISTE
	{
		float vg = COLOR.r;
		nM *= 1.0 - min(1.0, vg * 1.4);
		float pw = clamp(COLOR.g, 0.0, 1.0) * vg;
		if (pw > 0.02) {
			float l = UV.x;
			float q = UV.y;
			float fl = max(fwidth(l), 0.0005);
			float worn = smoothstep(0.38, 0.72, vn(vec2(l * 0.33 + 2.0, q * 0.045)) * 0.65 + vn(vec2(l * 0.9, q * 0.13)) * 0.35);
			float seam = smoothstep(0.95, 1.0, abs(fract(l / 5.2) - 0.5) * 2.0) * smoothstep(1.2, 0.2, fl);
			sn = mix(sn, vec3(0.86, 0.89, 0.94) * (0.92 + 0.12 * a2), 0.6 * pw);
			sn *= 1.0 - 0.10 * seam * pw;
			float co = mix(0.5, sin(l * 44.0) * 0.5 + 0.5, smoothstep(0.09, 0.025, fl));
			sn *= 1.0 - 0.17 * (1.0 - worn) * (1.0 - co) * pw;
			sn *= 1.0 - 0.035 * step(0.5, fract(l / 10.4)) * pw;
			sn = mix(sn, sn * vec3(0.86, 0.92, 1.0), worn * 0.55 * pw);
			float tr = 0.0;
			float wl = max(0.035, fl * 1.1);
			float am = min(1.0, 0.05 / wl);
			for (int i = 0; i < 6; i++) {
				float f = float(i);
				float c0 = sin(q * (0.050 + 0.0065 * mod(f * 3.0, 8.0)) + f * 2.1) * (1.6 + f * 0.95) + sin(q * 0.017 + f) * 2.0;
				tr = max(tr, smoothstep(wl * 1.8, wl * 0.5, abs(l - c0)) * am);
			}
			sn *= mix(vec3(1.0), vec3(0.66, 0.75, 0.87), tr * pw);
		}
	}
#endif
	c.rgb = mix(sn, ea * 1.15, nM) * mix(0.45, 1.0, cm.r);
	ro = mix(0.86, 0.97, nM);
	if (dc < 45.0) {
		vec2 e = (texture(t_an, w / 3.7).xy * 2.0 - 1.0) * smoothstep(45.0, 12.0, dc);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + vec3(e.x, 0.0, -e.y)), 0.0)).xyz);
	}
#endif
#ifdef GASPH
	vec2 w = nW.xz;
	float a2 = texture(t_snow, w / 31.0).r;
	float a3 = texture(t_snow, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * w / 7.0).r;
	vec3 as_ = mix(texture(t_a, w / 4.0).rgb, texture(t_a, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * w / 9.7).rgb, 0.42) * (0.80 + 0.42 * a2);
	float nM = smoothstep(0.985, 1.12, a2 * 0.62 + a3 * 0.5) * 0.28;
	float nI = smoothstep(0.50, 0.30, a2 * 0.55 + a3 * 0.35 - 0.12);
	vec3 cm = cS(w);
	float dR = (0.5 - cm.g) * 24.0;
	float ins = cI(w);
	float n1 = vn(w * 1.3);
	float n2 = vn(w * 0.31 + 2.0);
	float n3 = vn(w * 4.7);
	float la = ins * (smoothstep(0.75, 0.2, abs(dR - 1.35)) + smoothstep(0.75, 0.2, abs(dR - 3.05)));
	as_ *= 1.0 - 0.20 * la * (0.6 + 0.4 * n2);
	nI = max(nI, la * 0.45 * n2);
	as_ = mix(as_, as_ * vec3(1.22, 1.14, 1.02) + 0.012, smoothstep(0.45, 0.8, n2) * 0.6);
	float sl = ins * smoothstep(1.0, 0.0, dR + (n1 - 0.5) * 1.5 + (n3 - 0.5) * 0.5) * smoothstep(-1.6, -0.5, dR) * 0.85;
	vec3 s3 = texture(t_snow, w / 3.0).rgb;
	vec3 sc = mix(vec3(0.30, 0.27, 0.24), s3 * vec3(0.52, 0.50, 0.475), smoothstep(0.25, 0.75, n1 * 0.5 + n3 * 0.5));
	c.rgb = mix(as_ * (1.0 - 0.32 * nI), s3 * 0.78, nM);
	c.rgb = mix(c.rgb, sc, sl) * mix(0.5, 1.0, cm.r);
	nI *= 1.0 - sl;
	ro = mix(0.93, 0.38, nI * (1.0 - nM));
	if (dc < 40.0) {
		vec2 e = (texture(t_an, w / 4.0).xy * 2.0 - 1.0) * (1.0 - nI * 0.7) * smoothstep(40.0, 4.0, dc) * 0.45;
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + vec3(e.x, 0.0, -e.y)), 0.0)).xyz);
	}
#endif
#ifdef WALL
	vec2 uw = abs(n.x) > abs(n.z) ? nW.zy : nW.xy;
	vec2 xz = nW.xz;
	float up = n.y;
	float wl = step(abs(up), 0.45);
	float wS = 0.0;
	vec3 cm = cS(xz + n.xz * 1.3);
	float st = vn(vec2(uw.x * 2.6, uw.y * 0.17));
	c.rgb *= mix(1.0, (0.975 + 0.05 * vn(uw * 0.34 + 7.0)) * (1.0 - 0.07 * smoothstep(0.55, 0.95, st)), wl * dirt);
	float b = smoothstep(1.35, 0.05, nW.y - 0.2 + (vn(vec2(uw.x * 1.4, 3.0)) - 0.5) * 1.1);
	c.rgb *= mix(vec3(1.0), vec3(0.60, 0.55, 0.49), b * wl * 0.55 * dirt);
	c.rgb *= mix(1.0, mix(0.55, 1.0, cm.r), exp(-max(0.0, nW.y - 0.2) / 4.0));
#ifdef WSNOW
	float c1 = vn(xz * 0.24) * 0.5 + vn(xz * 0.95 + 3.0) * 0.32 + vn(xz * 4.1) * 0.18;
	float lu = dot(c.rgb, vec3(0.33));
#ifdef PAVE
	wS = smoothstep(0.57, 0.70, c1 + (1.0 - cm.r) * 0.45 + (0.3 - lu) * 0.16) * 0.9 * smoothstep(0.4, 0.85, up);
	c.rgb *= 1.0 - 0.22 * smoothstep(1.6, 0.1, (cm.g - 0.5) * 24.0 + (c1 - 0.5) * 2.0);
	c.rgb *= 0.86 + 0.28 * vn(xz * 0.5 + 1.0);
#else
	float rf = step(up, 0.97);
	wS = smoothstep(0.38, 0.62, up) * mix(1.0, smoothstep(0.27, 0.40, c1 + (0.12 - lu) * 0.35 + (up - 0.8) * 0.35), rf) * step(0.02, nW.y);
#endif
	if (wS > 0.01) {
		vec3 sc = mix(texture(t_snow, xz / 3.7).rgb, texture(t_snow, xz.yx / 11.0).rgb, 0.5) * vec3(0.86, 0.865, 0.875);
		c.rgb = mix(c.rgb * (1.0 - 1.4 * wS * (1.0 - wS)), sc, wS);
		ro = mix(ro, 0.9, wS);
	}
#endif
#endif
#ifdef CAR
	if (i_snow + i_dirt + i_w.x + i_w.y > 0.002) {
		float q1 = texture(t_noise, lP.xz * 1.9 / 64.0 + lP.y * 0.02).r * 0.55 + texture(t_noise, (lP.xz + lP.yx) * 6.3 / 64.0).r * 0.45;
		float q2 = texture(t_noise, vec2(lP.z, lP.y) * 3.1 / 64.0).r * 0.6 + texture(t_noise, vec2(lP.z + lP.x, lP.y) * 13.0 / 64.0).r * 0.4;
		float dk = i_dirt * smoothstep(1.05, 0.10, hY + (q2 - 0.5) * 0.7) * smoothstep(0.9, 0.2, wN.y) * (0.55 + 0.6 * q2);
		dk = clamp(dk, 0.0, 0.92) * (1.0 - isgl * 0.6);
		c.rgb = mix(c.rgb, vec3(0.115, 0.095, 0.075) * (0.7 + 0.6 * q2), dk);
		float up = smoothstep(0.25, 0.75, wN.y + (q1 - 0.5) * 0.35);
		float sd = smoothstep(0.55, 0.95, q2 + i_snow * 0.25) * 0.55 * step(-0.3, wN.y);
		float sw = clamp(max(up, sd) * smoothstep(1.02 - i_snow * 1.05, 1.18 - i_snow * 1.05, q1 + 0.12), 0.0, 1.0) * step(0.002, i_snow);
		sw *= mix(1.0, 0.72, isgl);
		// в салоне снега нет, он только на стекле и капоте
		sw *= 1.0 - i_in * (1.0 - isgl);
		dk *= 1.0 - i_in * (1.0 - isgl);
		if (isgl > 0.5 && i_p.z > 0.0 && lP.z > 0.2 && lP.y > i_p.x - 0.03 && abs(lP.x) < 0.95) {
			float sl = length(lP.yz - i_p.xy);
			float inw = 0.0;
			for (int i = 0; i < 2; i++) {
				vec2 d = vec2(lP.x - (i == 0 ? i_p.w : i_p.w - i_p.z - 0.05), sl - 0.02);
				float r = length(d);
				float a = atan(d.y, d.x);
				inw = max(inw, step(1.22, a) * step(a, 3.12) * smoothstep(i_p.z, i_p.z - 0.012, r));
			}
			float cv = mix(i_w.x, i_w.y, inw);
			float q3 = texture(t_noise, (lP.xy + vec2(lP.z, 0.0)) * 21.0 / 64.0).r * 0.5 + texture(t_noise, lP.xy * 67.0 / 64.0 + 0.3).r * 0.5;
			sw = smoothstep(1.0 - cv * 1.05, 1.16 - cv * 1.05, q3 + 0.10) * step(0.004, cv) * 0.94;
			dk *= 1.0 - inw;
		}
		vec3 sc = texture(t_snow, lP.xz * 1.6 + lP.y).rgb * vec3(0.86, 0.875, 0.90);
		c.rgb = mix(c.rgb, sc, sw);
		c.a = mix(c.a, 1.0, max(sw, dk * 0.7));
		ro = mix(ro, 0.95, max(sw, dk));
		me *= 1.0 - max(sw, dk);
	}
#endif
#ifdef NM
	NORMAL_MAP = texture(t_nm, UV).xyz;
	NORMAL_MAP_DEPTH = nscale;
#endif
	vec3 em = mix(em_d, em_n, night);
#ifdef EM
	em *= texture(t_em, UV).rgb;
#endif
#ifdef MAPEM
	em *= tx.rgb;
#endif
#ifdef VCEM
	em *= COLOR.rgb;
#endif
#ifdef BASIC
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	EMISSION = c.rgb + em;
#else
	ALBEDO = c.rgb;
	ROUGHNESS = ro;
	METALLIC = me;
	SPECULAR = spec;
	EMISSION = em;
#ifdef LMAP
	if (night > 0.01) {
		vec2 l2 = texture(t_lm, (nW.xz - vec2(2342.0, -890.5)) / vec2(800.0, 1550.0)).rg;
		EMISSION += c.rgb * (vec3(1.0, 0.60, 0.28) * l2.r * 1.1 + vec3(0.66, 0.80, 1.0) * l2.g * 0.8) * night;
	}
#endif
#endif
#if defined(LEAF) || defined(GRASS)
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
#endif
#ifdef CUT
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
#endif
#ifdef BLEND
	ALPHA = c.a;
#endif
}
