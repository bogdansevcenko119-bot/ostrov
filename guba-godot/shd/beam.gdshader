shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 c : source_color = vec4(1.0);
uniform float p = 0.0;
uniform sampler2D nz : repeat_enable, filter_linear_mipmap;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = abs(dot(normalize(NORMAL), normalize(VIEW))); float s = texture(nz, w.xz * 0.03 + vec2(TIME * 0.02, w.y * 0.03)).r; // дым в луче
	ALBEDO = c.rgb; ALPHA = pow(r, 2.2) * pow(1.0 - UV.y, 1.6) * p * (0.45 + 0.9 * s);
}
