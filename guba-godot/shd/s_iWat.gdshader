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
void fragment(){ vec2 p = w.xz; float a = n2(p * 6.0 + TIME * 1.1) - n2(p * 6.7 - TIME * 0.9 + 9.0); vec2 q = fract(p * 2.0) - 0.5; float t = smoothstep(0.44, 0.49, max(abs(q.x + a * 0.25), abs(q.y + a * 0.25))); float k = pow(1.0 - abs(a), 9.0); vec3 c = lin(COLOR.rgb) * (0.80 + 0.20 * t) + vec3(0.10, 0.16, 0.16) * k; ALBEDO = c; ROUGHNESS = 0.05; SPECULAR = 0.6; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(a * 0.22, 1.0, a * 0.17)), 0.0)).xyz); EMISSION = c * night * 0.9; }