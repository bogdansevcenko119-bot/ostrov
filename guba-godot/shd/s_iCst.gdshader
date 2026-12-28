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
const vec3 MA = vec3(0.272, 0.241, 0.163);
void fragment(){ vec2 p = UV; float fh = 3.6; float fl = floor(p.y / fh); float y = fract(p.y / fh); float bw = COLOR.b * 6.0; float bx = floor(p.x / bw); float x = fract(p.x / bw); vec2 fw = fwidth(p / vec2(bw, fh)); float far = clamp(max(fw.x, fw.y) * 1.7, 0.0, 1.0); float h = hs(vec2(bx, fl) + floor(COLOR.r * 20.0 + 0.5)); vec3 ph = texture(ta, UV / 3.2).rgb; ph = vec3(lu(ph) / lu(MA)); vec3 wl = mix(vec3(0.62, 0.58, 0.51), vec3(0.34, 0.33, 0.33), COLOR.g) * mix(vec3(1.0), ph, 0.8) * (0.86 + 0.24 * n2(vec2(p.x, p.y * 0.1))); float wi = smoothstep(0.13 - fw.x, 0.13 + fw.x, x) * smoothstep(0.87 + fw.x, 0.87 - fw.x, x) * smoothstep(0.24 - fw.y, 0.24 + fw.y, y) * smoothstep(0.86 + fw.y, 0.86 - fw.y, y); float fr = max(smoothstep(0.02, 0.012, abs(x - 0.5)), smoothstep(0.02, 0.012, abs(y - 0.42))); float ao = smoothstep(0.0, 0.10, y - 0.24) * 0.5 + 0.5; vec3 gl = mix(vec3(0.026, 0.045, 0.060), vec3(0.070, 0.092, 0.105), h); gl = mix(gl, vec3(0.30, 0.28, 0.25) * (0.7 + 0.3 * h), step(0.62, h) * step(1.0 - fract(h * 7.0) * 0.7, y) * 0.55); gl = mix(gl, vec3(0.12, 0.125, 0.13), fr * (1.0 - far)); float k = wi * (1.0 - far * 0.25); ALBEDO = mix(wl, gl, k); METALLIC = 0.45 * k * (1.0 - fr); ROUGHNESS = mix(0.88, 0.09, k); SPECULAR = 0.6; EMISSION = vec3(1.0, 0.72, 0.42) * step(0.56, hs(vec2(bx + 3.0, fl))) * night * wi * (1.0 - fr) * 0.32 * (0.5 + 0.7 * h); }