shader_type canvas_item;
// круглая карта: вращается вместе с камерой, по краю кольца здоровья и сытости
uniform sampler2D map : filter_linear_mipmap;
uniform sampler2D dark : filter_linear_mipmap;
uniform float nt = 0.0;
uniform vec2 c = vec2(0.5);
uniform vec2 sc = vec2(0.02);
uniform float a = 0.0;
uniform float hp = 1.0;
uniform float fd = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = fwidth(r);
	vec2 q = vec2(cos(a) * p.x + sin(a) * p.y, -sin(a) * p.x + cos(a) * p.y) / 0.86;
	vec3 m = mix(texture(map, c + q * sc).rgb, texture(dark, c + q * sc).rgb, step(0.5, nt));
	vec2 u = c + q * sc;
	m = mix(mix(vec3(0.953, 0.945, 0.918), vec3(0.08, 0.09, 0.11), step(0.5, nt)), m, step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0));
	m = mix(m, vec3(0.04, 0.06, 0.10), smoothstep(0.70, 0.90, r) * 0.22);
	float in_ = 1.0 - smoothstep(0.86 - w, 0.86 + w, r);
	float ring = smoothstep(0.90 - w, 0.90 + w, r) * (1.0 - smoothstep(0.985 - w, 0.985 + w, r));
	float an = atan(p.x, -p.y) / 3.14159;
	float s = abs(an);
	float g = step(0.06, s) * step(s, 0.94);
	float k = (0.94 - s) / 0.88;
	float v = an < 0.0 ? hp : fd;
	vec3 rc = mix(vec3(1.0), an < 0.0 ? vec3(0.36, 0.85, 0.52) : vec3(1.0, 0.70, 0.24), step(k, v));
	float ra = mix(0.18, 1.0, step(k, v));
	COLOR = vec4(mix(rc, m, in_), max(in_, ring * g * ra));
}
