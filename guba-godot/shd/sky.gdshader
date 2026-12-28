shader_type sky;
global uniform float night;
uniform sampler2D s_day : source_color, filter_linear, repeat_enable;
uniform sampler2D s_night : source_color, filter_linear, repeat_enable;
uniform sampler2D s_env : filter_linear, repeat_enable;
uniform sampler2D s_day2 : source_color, filter_linear, repeat_enable;
uniform sampler2D s_night2 : source_color, filter_linear, repeat_enable;
uniform float mixb = 0.0;
uniform float g_day = 1.6;
uniform float g_night = 1.15;
uniform float g_env = 1.0;
uniform float g_envn = 3.1;
void sky() {
	vec2 uv = SKY_COORDS;
	if (AT_CUBEMAP_PASS) {
		vec3 e = texture(s_env, uv).rgb;
		vec3 d = e * e * e * 16.0;
		float y = EYEDIR.y;
		float h = exp(-(y * y) / 0.04);
		vec3 n = y > 0.0 ? vec3(0.045 + 0.10 * h, 0.055 + 0.085 * h, 0.11 + 0.09 * h) : vec3(0.06, 0.055, 0.06);
		COLOR = mix(d * g_env, n * g_envn, night);
	} else {
		COLOR = mix(mix(texture(s_day, uv).rgb, texture(s_day2, uv).rgb, mixb) * g_day, mix(texture(s_night, uv).rgb, texture(s_night2, uv).rgb, mixb) * g_night, night);
	}
}
