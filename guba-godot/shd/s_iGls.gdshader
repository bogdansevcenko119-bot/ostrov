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
void fragment(){ float h = hs(floor(COLOR.rg * 97.0 + 0.5) + 0.37); float gl = 0.75 + 0.25 * n2(vec2(hz(), w.y) * 2.0); vec3 rf = vec3(0.20, 0.27, 0.34) * smoothstep(0.42, 0.62, n2(vec2(hz() * 0.35 + w.y * 0.5, w.y * 0.35 - hz() * 0.1))) * (1.0 - night); ALBEDO = mix(vec3(0.022, 0.032, 0.042), vec3(0.26, 0.24, 0.21), step(0.72, COLOR.g) * 0.6) + rf; METALLIC = 0.35; ROUGHNESS = 0.07; SPECULAR = 0.8; EMISSION = mix(vec3(1.0, 0.50, 0.17), vec3(1.0, 0.70, 0.36), h * 2.0 - 1.0) * step(0.55, h) * night * (0.16 + 0.34 * h) * gl; }