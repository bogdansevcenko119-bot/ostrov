shader_type spatial;
render_mode cull_disabled;
uniform sampler2D t_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 col : source_color = vec3(1.0); uniform float rough = 0.8; uniform float metal = 0.0; uniform float lit = 0.0; uniform float sgn = 0.0;
global uniform float night;
void fragment() { vec4 c = texture(t_map, UV); ALBEDO = c.rgb * col; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.45; ROUGHNESS = rough; METALLIC = metal; EMISSION = ALBEDO * sgn * night; }
