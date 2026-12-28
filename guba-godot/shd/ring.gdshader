shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
global uniform float night;
uniform sampler2D t_noise : filter_linear_mipmap, repeat_enable;
uniform float amt = 1.0;
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX; n = NORMAL; }
float vn(vec2 q) { return texture(t_noise, q / 64.0).r; }
void fragment() {
	float a = vn(p.xz * 0.012) * 0.5 + vn(p.xz * 0.045 + 7.0) * 0.3 + vn(p.xz * 0.13) * 0.2;
	float f = vn(p.xz * 0.10 + 3.0) * 0.45 + vn(vec2(p.x + p.z, p.y * 2.4) * 0.21) * 0.55;
	float h = p.y * 0.0035 + a * 0.85;
	float l = clamp(dot(normalize(n) * (n.y < 0.0 ? -1.0 : 1.0), normalize(vec3(-0.52, 0.52, 0.62))) * 0.6 + 0.5, 0.2, 1.0);
	vec3 snow = mix(vec3(0.42, 0.52, 0.68), vec3(0.80, 0.84, 0.90), l);
	vec3 wood = mix(vec3(0.10, 0.15, 0.17), vec3(0.22, 0.28, 0.28), l);
	vec3 c = mix(wood, snow, smoothstep(0.55, 0.95, h + (f - 0.5) * 0.7));
	vec3 fog = vec3(0.62, 0.71, 0.81);
	c = mix(c, fog, clamp(0.45 + 0.4 * smoothstep(260.0, 0.0, p.y), 0.0, 1.0));
	c = mix(c * 1.15, c * vec3(0.045, 0.06, 0.11), night);
	ALBEDO = c;
	// над трассой дальних гор нет, иначе они накрывают дорогу и заправку белой плёнкой
	float w = max(max(p.x + 400.0, -2380.0 - p.x), abs(p.z) - 540.0);
	if (w < 0.0) { discard; }
	ALPHA = amt;
}
