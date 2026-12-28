shader_type spatial;
render_mode cull_disabled;
global uniform float night;
uniform sampler2D nz : filter_linear_mipmap, repeat_enable;
varying vec3 w;
varying vec3 wn;
vec3 lin(vec3 c){ return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
float n2(vec2 p){ return texture(nz, p / 64.0).r; }
float hs(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; }
float hz(){ vec2 t = vec2(-wn.z, wn.x) + vec2(0.001, 0.0); return dot(w.xz, normalize(t)); }
vec2 nrm_(sampler2D t, vec2 u){ return texture(t, u).rg * 2.0 - 1.0; }
float lu(vec3 c){ return dot(c, vec3(0.3, 0.59, 0.11)); }
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment(){ vec4 c = texture(t, UV); ALBEDO = c.rgb * COLOR.rgb * 1.35; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.42; ROUGHNESS = 0.9; SPECULAR = 0.2; BACKLIGHT = c.rgb * 0.40; if (!FRONT_FACING) { NORMAL = -NORMAL; } }