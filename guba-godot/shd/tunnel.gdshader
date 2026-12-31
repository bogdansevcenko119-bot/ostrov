shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D con : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nz : repeat_enable, filter_linear_mipmap;
uniform float road = 0.0;
uniform float len = 21.0;
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
vec3 tone(float s) { // цвет арок плавно меняется по длине: бирюза, синий, фиолет, янтарь
	float k = fract(s / 900.0) * 4.0; vec3 a = vec3(0.05, 0.75, 0.85); vec3 b = vec3(0.08, 0.25, 1.0); vec3 c = vec3(0.65, 0.12, 1.0); vec3 d = vec3(1.0, 0.42, 0.06);
	return k < 1.0 ? mix(a, b, smoothstep(0.6, 1.0, k)) : k < 2.0 ? mix(b, c, smoothstep(0.6, 1.0, k - 1.0)) : k < 3.0 ? mix(c, d, smoothstep(0.6, 1.0, k - 2.0)) : mix(d, a, smoothstep(0.6, 1.0, k - 3.0));
}
void fragment() {
	float s = UV.y * (road > 0.5 ? 6.0 : 5.0); float P = 20.0; float ds = (fract(s / P) - 0.5) * P; vec3 tc = tone(s); float run = 0.55 + 0.45 * pow(0.5 + 0.5 * sin(s * 0.0157 * 2.0 - TIME * 3.0), 6.0);
	if (road > 0.5) {
		vec3 a = texture(con, UV).rgb; float w = texture(nz, UV * vec2(0.8, 0.25)).r; ALBEDO = a * 0.75; NORMAL_MAP = texture(cn, UV).rgb; ROUGHNESS = mix(0.35, 0.8, w); SPECULAR = 0.5;
		float x = abs(UV.x * 6.0 - 5.9); // отблески арок и ламп на мокром асфальте
		EMISSION = tc * run * (0.16 * exp(-abs(ds) * 0.42) + 0.05 * exp(-abs(x - 5.6) * 1.1)) * (0.4 + w) + a * vec3(1.0, 0.95, 0.86) * 0.30 * (0.6 + 0.4 * exp(-abs(x - 3.2) * 0.7));
	} else {
		float a = UV.x * 5.0; float m = min(a, len - a); float fs = fwidth(s) * 0.8; float fm = fwidth(a) * 0.8;
		vec3 k = texture(con, vec2(a, s) * 0.22).rgb; float n = texture(nz, vec2(a, s) * 0.05).r;
		float cur = 1.0 - smoothstep(1.10 - fm, 1.10 + fm, m); // бордюр
		float pan = smoothstep(1.12, 1.14, m) * (1.0 - smoothstep(4.62 - fm, 4.62 + fm, m)); // светлые панели
		vec2 g = vec2(fract((m - 1.12) / 1.17), fract(s / 2.0)); float jt = max(smoothstep(0.012 + fm, 0.006, min(g.x, 1.0 - g.x)), smoothstep(0.008 + fs * 0.5, 0.004, min(g.y, 1.0 - g.y)));
		float id = fract(sin(dot(floor(vec2((m - 1.12) / 1.17, s / 2.0)), vec2(12.99, 78.23))) * 43758.5);
		vec3 pc = mix(vec3(0.56, 0.60, 0.65), vec3(0.62, 0.66, 0.70), id) * (0.88 + 0.2 * n); float dirt = smoothstep(2.6, 1.1, m) * (0.25 + 0.4 * n); pc = mix(pc, vec3(0.16, 0.15, 0.14), dirt); pc = mix(pc, vec3(0.05), jt * 0.8);
		float dark = 1.0 - step(m, 4.62); vec3 up = k * vec3(0.20, 0.22, 0.26); float rib = smoothstep(0.44, 0.47, abs(fract(s / 5.0) - 0.5)); up *= 1.0 - 0.4 * rib;
		float zebra = step(0.5, fract(s / 2.4)); vec3 cc = mix(vec3(0.62, 0.60, 0.52), vec3(0.05), zebra) * (0.7 + 0.4 * k.g);
		ALBEDO = mix(mix(up, pc, pan), cc, cur); ROUGHNESS = mix(0.9, 0.16 + 0.35 * n + jt * 0.4, pan); SPECULAR = 0.5; METALLIC = 0.0;
		float led = smoothstep(4.62, 4.64, m) * (1.0 - smoothstep(4.76, 4.78, m)); float arch = (1.0 - smoothstep(0.16 - fs, 0.16 + fs, abs(ds))) * step(1.12, m);
		float lampg = exp(-abs(m - 8.2) * 0.35); vec3 lit = ALBEDO * (vec3(1.0, 0.94, 0.84) * (0.16 + 0.34 * lampg) + tc * run * 1.1 * exp(-abs(ds) * 0.30) + tc * 0.5 * exp(-abs(m - 4.7) * 1.4));
		EMISSION = lit + tc * (led * 2.6 + arch * 3.4 * run);
	}
}
