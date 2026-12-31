shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform float night;
uniform float t = 0.0; // время музыки
uniform float e = 0.0; // громкость сейчас
uniform float led = 0.0;
uniform vec3 lc = vec3(0.4, 0.3, 1.0);
varying vec3 cl;
void vertex() {
	vec4 I = INSTANCE_CUSTOM; float f = fract(I.a * 7.13); float j = max(0.0, sin(t * 6.2832 * (0.94 + 0.12 * step(0.8, f)) + f * 1.3));
	float up = smoothstep(0.15, 0.6, VERTEX.y); VERTEX.y += j * (0.05 + 0.20 * e) * (0.35 + 0.65 * f); VERTEX.x += sin(t * 3.1416 + f * 6.28) * 0.055 * VERTEX.y; VERTEX.z += sin(t * 6.2832 + f * 4.0) * 0.03 * VERTEX.y;
	if (VERTEX.y > 1.5) { VERTEX.x += sin(t * 3.1416 + f * 6.0) * 0.10 * (VERTEX.y - 1.5) * 2.0; }
	float k = COLOR.a; vec3 c1 = I.rgb * 0.62; vec3 c2 = vec3(0.03, 0.034, 0.05) * (0.7 + f);
	cl = COLOR.rgb * (k < 0.12 ? vec3(1.0) : k < 0.37 ? c1 : k < 0.62 ? c2 : mix(vec3(0.02), vec3(0.45, 0.42, 0.38), step(0.6, f)));
}
void fragment() { ALBEDO = cl; ROUGHNESS = 0.9; EMISSION = cl * lc * led * 0.55; }
