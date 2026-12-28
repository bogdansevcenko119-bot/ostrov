shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform float k = 0.0;
uniform sampler2D n : repeat_enable, filter_linear_mipmap;
varying vec3 d;
void vertex() { d = VERTEX; }
float fold(vec2 p, float t) {
	vec2 w = vec2(textureLod(n, p * 0.021 + vec2(t * 0.0016, 0.0), 0.0).r, textureLod(n, p * 0.021 + vec2(0.37, -t * 0.0013), 0.0).r) - 0.5;
	p += w * 9.0;
	float a = textureLod(n, p * vec2(0.011, 0.030) + vec2(0.0, t * 0.0011), 0.0).r;
	return a;
}
void fragment() {
	vec3 v = normalize(d);
	float y = max(v.y, 0.0);
	vec3 c = vec3(0.0);
	float j = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec2 b = v.xz / (y + 0.16);
	for (int i = 0; i < 24; i++) {
		float h = (float(i) + j) / 24.0;
		vec2 p = b * (3.4 + h * 1.9);
		float a = fold(p, TIME);
		float r = exp(-pow((a - 0.50) * 26.0, 2.0)) + 0.7 * exp(-pow((a - 0.62) * 34.0, 2.0));
		float ray = 0.45 + 1.1 * textureLod(n, p * 0.11 + vec2(TIME * 0.004, 0.0), 0.0).r;
		float e = smoothstep(0.0, 0.07, h) * exp(-h * 2.6);
		vec3 q = mix(vec3(0.10, 1.0, 0.42), vec3(0.16, 0.62, 0.85), smoothstep(0.10, 0.45, h));
		q = mix(q, vec3(0.72, 0.16, 0.78), smoothstep(0.38, 0.95, h));
		c += q * r * ray * e;
	}
	float big = smoothstep(0.40, 0.62, textureLod(n, b * 0.022 + vec2(TIME * 0.0009, 0.2), 0.0).r);
	c *= (0.10 + 1.10 * big) * 0.21;
	c += vec3(0.02, 0.10, 0.06) * exp(-y * 3.0) * smoothstep(0.02, 0.12, y);
	ALBEDO = c * k * smoothstep(0.03, 0.20, y);
}
