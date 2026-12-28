shader_type spatial;
render_mode cull_back;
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
const vec3 MA = vec3(0.651, 0.368, 0.181);
void fragment(){ vec3 n = normalize(wn); vec3 b = pow(abs(n), vec3(4.0)); b /= b.x + b.y + b.z; vec3 q = w / 5.0; vec3 t = texture(ta, q.zy).rgb * b.x + texture(ta, q.xz).rgb * b.y + texture(ta, q.xy).rgb * b.z; vec2 m = nrm_(tn, q.zy) * b.x + nrm_(tn, q.xz) * b.y + nrm_(tn, q.xy) * b.z; vec3 c = mix(vec3(lu(t) / lu(MA)), t / MA, 0.35) * vec3(0.25, 0.215, 0.175) * (0.6 + 0.8 * n2(w.xz * 0.6 + w.y * 0.8)); float wet = smoothstep(0.50, 0.68, n2(w.zx * 0.35 + w.y * 0.15 + 4.0)); c *= mix(1.0, 0.55, wet); ALBEDO = c * COLOR.g; AO = COLOR.g; AO_LIGHT_AFFECT = 1.0; ROUGHNESS = mix(0.9, 0.22, wet); EMISSION = c * vec3(1.0, 0.62, 0.30) * COLOR.r * 3.2 + c * vec3(0.55, 0.75, 1.0) * COLOR.b * 0.9; vec3 N = normalize(n + vec3(m.x, m.y, m.x * 0.7) * 0.8); NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); }