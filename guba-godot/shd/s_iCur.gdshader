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
void fragment(){ vec2 p = UV; float fl = floor(p.y / 4.4); float y = fract(p.y / 4.4); float x = fract(p.x / 1.5); vec2 fw = fwidth(p / vec2(1.5, 4.4)); float ma = smoothstep(0.045 + fw.x, 0.045, min(x, 1.0 - x)) * (1.0 - clamp(fw.x * 1.6, 0.0, 0.85)); float sl = smoothstep(0.07 + fw.y, 0.07, min(y, 1.0 - y)) * (1.0 - clamp(fw.y * 1.5, 0.0, 0.7)); float gd = step(2.5, mod(fl, 3.0)); float mb = step(8.5, mod(fl, 9.0)) * step(12.0, p.y); vec2 id = vec2(floor(p.x / 3.0), fl); float h = hs(id + floor(COLOR.r * 20.0 + 0.5)); vec3 g = mix(vec3(0.030, 0.062, 0.088), vec3(0.055, 0.10, 0.13), h); g = mix(g, vec3(0.030, 0.055, 0.032) * (0.6 + n2(p * 5.0)), gd * step(0.35, y) * step(y, 0.62) * 0.8); g = mix(g, vec3(0.24, 0.29, 0.33), max(ma * 0.45, sl * 0.6)); g = mix(g, vec3(0.16, 0.18, 0.20), mb * 0.8); ALBEDO = g; METALLIC = 0.55 * (1.0 - max(sl, mb)); ROUGHNESS = mix(0.06, 0.45, max(sl, mb)); SPECULAR = 0.8; EMISSION = vec3(1.0, 0.80, 0.52) * step(0.62, h) * night * (1.0 - max(ma, sl)) * (1.0 - mb) * 0.24; }