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
void fragment(){ vec2 p = w.xz; float a = n2(p * 5.0 + TIME * 0.4) - n2(p * 5.6 - TIME * 0.35); ALBEDO = vec3(0.004, 0.005, 0.006); ROUGHNESS = 0.6; SPECULAR = 0.0; EMISSION = vec3(0.030, 0.020, 0.012) + vec3(1.0, 0.6, 0.28) * pow(max(0.0, 1.0 - abs(a) * 5.0), 5.0) * 0.10; }