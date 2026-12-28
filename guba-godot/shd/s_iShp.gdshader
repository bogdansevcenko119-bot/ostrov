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
void fragment(){ vec2 q = UV; float r0 = COLOR.r * 31.0; float sc = mix(1.6, 5.5, hs(vec2(r0, 1.0))); float rw = mix(1.3, 2.4, hs(vec2(r0, 2.0))); float ry = floor(q.y * rw); vec2 id = vec2(floor(q.x * sc + ry * 0.37), ry); vec2 f = fract(vec2(q.x * sc + ry * 0.37, q.y * rw)); float hh = 0.30 + 0.45 * hs(id + r0); float s = smoothstep(hh, hh - 0.05, f.y - 0.06) * step(0.06, f.y) * smoothstep(0.10, 0.16, f.x) * smoothstep(0.92, 0.86, f.x); vec3 it = mix(mix(vec3(0.42, 0.20, 0.12), vec3(0.62, 0.52, 0.34), hs(id + 3.0 + r0)), mix(vec3(0.16, 0.28, 0.30), vec3(0.70, 0.68, 0.62), hs(id + 5.0)), step(0.55, hs(id + 7.0 + r0))); float dp = smoothstep(2.6, 0.4, q.y); vec3 g = mix(vec3(0.055, 0.045, 0.036) * (0.5 + dp), it * 0.40, s * 0.85); g = mix(g, vec3(0.16, 0.11, 0.07), step(f.y, 0.06) * 0.7); vec3 rf = vec3(0.17, 0.22, 0.27) * smoothstep(0.45, 0.62, n2(vec2(q.x * 0.5 + q.y * 0.6, q.y * 0.4) + w.xz * 0.11)) * (1.0 - night); ALBEDO = g + rf; METALLIC = 0.1; ROUGHNESS = 0.08; EMISSION = g * mix(0.35, 2.4, night) + vec3(1.0, 0.62, 0.28) * night * 0.10; }