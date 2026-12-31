shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D gr : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nz : repeat_enable, filter_linear_mipmap;
varying vec3 p;
float ln(float d, float w) { float f = fwidth(d) * 0.7; return 1.0 - smoothstep(w - f, w + f, abs(d)); }
float bx(vec2 q, vec2 c, vec2 h, float w) { vec2 d = abs(q - c) - h; float e = max(d.x, d.y); return ln(e, w); }
void vertex() { p = VERTEX; }
void fragment() {
	vec2 q = p.xz;
	float n = texture(nz, q * 0.021).r; float n2 = texture(nz, q * 0.0053 + 0.3).r; float n3 = texture(nz, q * 0.19).r;
	vec2 r = mat2(vec2(0.79, 0.61), vec2(-0.61, 0.79)) * q;
	vec3 a = texture(gr, q * 0.42).rgb; vec3 b = texture(gr, r * 0.137 + 0.37).rgb;
	vec3 c = mix(a, b, 0.42);
	// полосы от газонокосилки: травинки лежат в разные стороны
	float inn = step(abs(q.x), 47.6) * step(abs(q.y), 31.4);
	float s = smoothstep(-0.03, 0.03, sin(q.x * 3.14159 / 5.17)); float dv = dot(normalize(VIEW), vec3(0.0, 1.0, 0.0));
	c *= mix(1.0, mix(0.80, 1.20, s), 0.75 * inn);
	c *= mix(0.86, 1.12, n) * mix(0.90, 1.08, n2);
	// вытоптано у ворот и в центре
	float w = max(1.0 - smoothstep(1.2, 5.5, length((vec2(abs(q.x) - 44.6, q.y)) * vec2(1.0, 0.62))), 0.6 - smoothstep(0.0, 3.0, length(q)) * 0.6);
	w *= smoothstep(0.32, 0.72, n3 * 0.6 + n * 0.5); c = mix(c, vec3(0.115, 0.082, 0.045) * (0.6 + a.g * 3.0), w * 0.62);
	// разметка краской по траве
	float h = 0.055; vec2 m = vec2(abs(q.x), q.y); float L = bx(q, vec2(0.0), vec2(46.5, 30.0), h);
	L = max(L, ln(q.x, h) * step(abs(q.y), 30.0)); L = max(L, ln(length(q) - 8.1, h)); L = max(L, 1.0 - smoothstep(0.14, 0.18, length(q)));
	L = max(L, bx(m, vec2(39.2, 0.0), vec2(7.3, 17.8), h) * step(m.x, 46.6)); L = max(L, bx(m, vec2(44.06, 0.0), vec2(2.44, 8.1), h) * step(m.x, 46.6));
	L = max(L, 1.0 - smoothstep(0.12, 0.16, length(m - vec2(36.8, 0.0)))); L = max(L, ln(length(m - vec2(36.8, 0.0)) - 8.1, h) * step(m.x, 31.9)); L = max(L, ln(length(vec2(m.x - 46.5, abs(q.y) - 30.0)) - 0.9, h) * step(m.x, 46.5) * step(abs(q.y), 30.0));
	c = mix(c, vec3(0.66, 0.70, 0.64) * (0.62 + a.g * 1.9), L * (0.80 - 0.35 * n3));
	ALBEDO = c * 0.92; ROUGHNESS = 0.92; SPECULAR = 0.22; NORMAL_MAP = mix(texture(gn, q * 0.42).rgb, vec3(0.5, 0.5, 1.0), 0.15); NORMAL_MAP_DEPTH = 0.7;
}
