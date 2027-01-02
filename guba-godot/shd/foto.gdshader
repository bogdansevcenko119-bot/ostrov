shader_type spatial;
// здания по фото: снимок, рельеф, ночью светятся окна и вывески
uniform sampler2D t_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D t_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 col : source_color = vec3(1.0); uniform float rough = 0.8; uniform float metal = 0.0; uniform float nk = 0.0; uniform float lit = 0.0; uniform float sgn = 0.0;
global uniform float night;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(t_map, UV).rgb * col; ALBEDO = c; ROUGHNESS = rough; METALLIC = metal; SPECULAR = 0.4;
	if (nk > 0.5) { NORMAL_MAP = texture(t_nrm, UV).rgb; NORMAL_MAP_DEPTH = 0.8; }
	if (night > 0.01) {
		vec3 b = floor(wp / vec3(3.2, 3.1, 3.2)); float h = fract(sin(dot(b, vec3(12.9, 78.2, 37.7))) * 43758.5);
		EMISSION = (c * sgn + lit * step(0.45, h) * (0.35 + 0.65 * h) * (c * 0.9 + vec3(0.30, 0.20, 0.09))) * night;
	}
}
