shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cn : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cc : filter_linear_mipmap, repeat_enable;
instance uniform vec3 c1 = vec3(0.10, 0.12, 0.16);
instance uniform vec3 c2 = vec3(0.04, 0.045, 0.06);
instance uniform vec3 c3 = vec3(0.3, 0.05, 0.05);
instance uniform vec3 c4 = vec3(0.2, 0.2, 0.2);
varying flat float k;
void vertex() { k = COLOR.a; }
void fragment() {
	vec3 b = COLOR.rgb;
	vec3 t = k < 0.12 ? vec3(1.0) : k < 0.37 ? c1 : k < 0.62 ? c2 : k < 0.87 ? c3 : c4;
	float f = texture(cc, UV * 1.4).g;
	ALBEDO = b * t * (0.72 + 0.56 * f);
	ROUGHNESS = k < 0.12 ? 0.62 : 0.93;
	SPECULAR = 0.3;
	NORMAL_MAP = texture(cn, UV * 1.4).rgb;
	NORMAL_MAP_DEPTH = k < 0.12 ? 0.3 : 0.9;
}
