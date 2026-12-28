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
uniform sampler2D ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D tn : filter_linear_mipmap, repeat_enable;
const vec3 MA = vec3(0.277, 0.251, 0.201);
void fragment(){ vec2 u = UV / 2.6; vec3 t = texture(ta, u).rgb; t = mix(vec3(lu(t) / lu(MA)), t / MA, 0.55); vec3 n0 = NORMAL; vec3 c = mix(vec3(1.0), t, 0.75) * (0.84 + 0.30 * n2(vec2(UV.x * 1.3, UV.y * 0.16) + w.xz * 0.02)); c *= mix(vec3(0.80, 0.76, 0.70), vec3(1.0), smoothstep(0.30, 0.55, n2(vec2(UV.x * 2.1, UV.y * 0.10) + 7.0 + w.xz * 0.05))); ALBEDO = lin(COLOR.rgb) * c; ROUGHNESS = 0.9; vec3 p1 = dFdx(VERTEX); vec3 p2 = dFdy(VERTEX); vec2 d1 = dFdx(UV); vec2 d2 = dFdy(UV); float dt = d1.x * d2.y - d1.y * d2.x; if (abs(dt) > 1e-12) { vec3 T = normalize(p1 * d2.y - p2 * d1.y) * sign(dt); vec3 B = normalize(p2 * d1.x - p1 * d2.x) * sign(dt); vec2 m = nrm_(tn, u) * 0.9; NORMAL = normalize(n0 + T * m.x + B * m.y); } }