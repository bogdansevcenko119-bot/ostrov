shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// каждая звезда салюта летит по баллистике, за ней тянется искрящийся хвост
uniform float t = 0.0; uniform float life = 3.0; uniform float v0 = 34.0; uniform float drag = 1.5; uniform float grav = 4.0; uniform float tail = 0.45; uniform float width = 0.16;
uniform vec3 c1 = vec3(1.0, 0.3, 0.2); uniform vec3 c2 = vec3(1.0, 0.8, 0.4); uniform float inner = 0.0; uniform float flat_ = 0.0; uniform float part = 1.0; uniform float crack = 0.0; uniform float fan = 0.0; uniform mat3 rot = mat3(1.0);
varying vec3 col; varying float al; varying float side;
vec3 pos(vec3 d, float v, float s) { float k = max(drag, 0.01); vec3 p = d * v * (1.0 - exp(-k * s)) / k; p.y -= grav * (s - (1.0 - exp(-k * s)) / k) / k; return p; }
void vertex() {
	vec3 d = NORMAL; vec4 r = COLOR; float u = UV.x; side = UV.y * 2.0 - 1.0;
	if (flat_ > 0.5) { d = normalize(vec3(d.x, d.y * 0.04, d.z)); }
	if (fan > 0.0) { d = normalize(vec3(d.x * fan, abs(d.y) + 1.0, d.z * fan)); }
	d = rot * d; float in_ = step(r.r, inner); float v = v0 * mix(0.93 + 0.14 * r.g, 0.45 + 0.1 * r.g, in_); if (fan > 0.0) { v = v0 * (0.75 + 0.35 * r.g); }
	float lf = life * (0.82 + 0.18 * r.b); float s = max(0.0, t - u * tail * min(1.0, t * 2.5)); vec3 p = pos(d, v, s); vec3 q = pos(d, v, s + 0.02);
	// хвост дрожит, искры отстают
	p += (vec3(fract(r.g * 71.0 + u * 13.0), fract(r.b * 37.0 + u * 29.0), fract(r.r * 53.0 + u * 17.0)) - 0.5) * u * tail * 0.55;
	vec4 a = MODELVIEW_MATRIX * vec4(p, 1.0); vec4 b = MODELVIEW_MATRIX * vec4(q, 1.0); vec3 e = b.xyz - a.xyz; vec3 n = cross(length(e) > 1e-5 ? normalize(e) : vec3(0.0, 1.0, 0.0), normalize(a.xyz)); n = length(n) > 1e-4 ? normalize(n) : vec3(1.0, 0.0, 0.0);
	float dist = length(a.xyz); float w = width * 1.7 * (1.0 + dist * 0.006) * mix(1.0, 0.25, u) * step(r.a, part);
	POSITION = PROJECTION_MATRIX * vec4(a.xyz + n * side * w, 1.0);
	float f = t / lf; float fade = smoothstep(1.0, 0.62, f) * step(0.0, t); float tw = mix(1.0, step(0.45, fract(r.b * 91.0 + floor(t * 17.0) * 0.618)), smoothstep(0.45, 0.7, f) * 0.85);
	vec3 base = mix(c1, c2, max(in_, smoothstep(0.5, 0.9, f) * 0.5)); float hot = smoothstep(0.09, 0.0, f);
	col = mix(base, vec3(1.0, 0.96, 0.88), hot * 0.7 + 0.05 * pow(1.0 - u, 6.0)); float cr = crack * smoothstep(0.55, 0.6, f) * step(0.72, fract(r.g * 47.0 + floor(t * 26.0) * 0.377)); col += vec3(3.0, 2.8, 2.3) * cr * step(u, 0.12);
	al = fade * tw * pow(1.0 - u, 1.6) * (0.95 + hot * 1.6);
}
void fragment() { float k = 1.0 - abs(side); ALBEDO = col * 0.95; ALPHA = clamp(al * k * k * 1.3, 0.0, 1.0); }
