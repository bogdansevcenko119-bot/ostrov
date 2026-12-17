{
// ================= Мир: раскладка и рельеф (порт WorldLayout.cs) =================
const S = 1200, MAXH = 1200 * 0.2 * 1.6, SEA = 0.025, LAKE = 0.062;
const $ = id => document.getElementById(id);

function hash(ix, iy, seed) {
  let h = (Math.imul(ix, 374761393) + Math.imul(iy, 668265263) + Math.imul(seed, 144665)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  h ^= h >>> 16;
  return (h & 0xffffff) / 16777215;
}
function vnoise(x, y, seed) {
  const xf = Math.floor(x), yf = Math.floor(y);
  let fx = x - xf, fy = y - yf;
  const xi = xf + 100000, yi = yf + 100000;
  const sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
  const a = hash(xi, yi, seed), b = hash(xi + 1, yi, seed), c = hash(xi, yi + 1, seed), d = hash(xi + 1, yi + 1, seed);
  const ab = a + (b - a) * sx, cd = c + (d - c) * sx;
  return ab + (cd - ab) * sy;
}
function fbm(x, y, oct, seed) {
  let s = 0, amp = 0.5, f = 1, n = 0;
  for (let i = 0; i < oct; i++) { s += amp * vnoise(x * f, y * f, seed + i * 17); n += amp; amp *= 0.5; f *= 2.03; }
  return s / n;
}
function ridged(x, y, oct, seed) {
  let s = 0, amp = 0.5, f = 1, n = 0;
  for (let i = 0; i < oct; i++) { const v = 1 - Math.abs(2 * vnoise(x * f, y * f, seed + i * 31) - 1); s += amp * v * v; n += amp; amp *= 0.5; f *= 2.1; }
  return s / n;
}
function pnoise(x, y, p, s) {
  const xi = Math.floor(x), yi = Math.floor(y); let fx = x - xi, fy = y - yi; fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy);
  const x0 = ((xi % p) + p) % p, y0 = ((yi % p) + p) % p, x1 = (x0 + 1) % p, y1 = (y0 + 1) % p;
  return lerp(lerp(hash(x0, y0, s), hash(x1, y0, s), fx), lerp(hash(x0, y1, s), hash(x1, y1, s), fx), fy);
}
const clamp01 = x => x < 0 ? 0 : x > 1 ? 1 : x;
function ss(e0, e1, x) { const t = clamp01((x - e0) / (e1 - e0)); return t * t * (3 - 2 * t); }
const lerp = (a, b, t) => a + (b - a) * t;

const KM = 1; // остров Noble's Isle по книге: ~1 × 0,8 км, плотный
// ===== Noble's Isle («Остров доктора Моро»): u — восток, v — север; бухта на юге, вулкан на севере =====
const ISLE = { cx: 0.5, cy: 0.5, rx: 0.40, ry: 0.33 };
const VOLC = { name: 'Fumaroles', cx: 0.52, cy: 0.70, R: 0.17 };            // вулкан, на вершине фумаролы
const ENCL = { name: 'The Enclosure', cx: 0.59, cy: 0.362, half: 20 };      // ограда Моро (House of Pain), полуразмер в метрах
const RAVINE = [[0.635, 0.735], [0.65, 0.69], [0.665, 0.645], [0.685, 0.60]]; // Ravine of the Huts
const CANES = { name: 'The Canes', cx: 0.39, cy: 0.48, hx: 0.085, hy: 0.075 };
const HEAD = { name: 'The Headland', cx: 0.805, cy: 0.345 };                // мыс, пещера Leopard-Man
const CAMPG = { name: "Edward's Camp", cx: 0.27, cy: 0.69 };               // лагерь деда в лесу
const PUMA = { cx: 0.515, cy: 0.815 };                                      // логово Пумы у фумарол
const WILD = { name: 'Wild Shore', cx: 0.20, cy: 0.49 };                   // дикий берег: плот и лодка
const City = { name: "Wade's Cottage", cx: 0.635, cy: 0.285, hx: 0.022, hy: 0.022 };
const LakeR = { name: 'озеро', cx: -9, cy: -9, hx: 0.01, hy: 0.01 }; // озера на острове нет
const ISL = { cx: -9, cy: -9, hx: 0.01, hy: 0.01 };
const CRT = { cx: 0.5, cy: 0.5, R: 0.29 };
const Snow = { name: 'Fumaroles', cx: VOLC.cx, cy: VOLC.cy + 0.02, hx: 0.12, hy: 0.10 }; // «снег» = пепел и сера у вершины
const Forest = { name: 'The Jungle', cx: 0.30, cy: 0.66, hx: 0.13, hy: 0.15 };
const Ruins = { name: 'Ravine of the Huts', cx: 0.66, cy: 0.665, hx: 0.035, hy: 0.075 };
const Swamp = { name: '', cx: -9, cy: -9, hx: 0.01, hy: 0.01 };
const Plateau = { name: '', cx: -9, cy: -9 };
const PASSES = [], SPURS = [];
const angD = (a, b) => { let d = a - b; while (d > Math.PI) d -= 2 * Math.PI; while (d < -Math.PI) d += 2 * Math.PI; return d; };
const yardSize = i => i === 4 ? 24 : 9;
const yards = [], YARD = 24, FENCE_L = 2, HUT_K = 1.56; // дверь избушки чуть выше героя (рост 2,3)
// хижины зверолюдей в ущелье (0–3) и дом Уэйдов (4, с забором)
const Villages = [[0.640, 0.722], [0.651, 0.688], [0.662, 0.655], [0.674, 0.623], [City.cx, City.cy]];
const VillageNames = ['Ravine of the Huts', 'Ravine of the Huts', 'Ravine of the Huts', 'Ravine of the Huts', "Wade's Cottage"];
const Castle = [-9, -9];
const Rivers = [
  [[0.40, 0.67], [0.42, 0.58], [0.40, 0.49], [0.425, 0.425], [0.46, 0.39], [0.49, 0.37], [0.505, 0.345]], // ручей в долине → вершина бухты
  [[0.60, 0.775], [0.665, 0.745], [0.71, 0.66], [0.735, 0.56], [0.755, 0.47], [0.78, 0.39], [0.80, 0.335], [0.83, 0.30]]]; // горячий ручей → море у мыса
const RiverEnd = [SEA, SEA];
const RR = 0.016, SP = 0.03; // дорожка вокруг дома Уэйдов
const ringRoad = (cx, cy, r) => Array.from({ length: 21 }, (_, i) => [+(cx + r * Math.sin(i * Math.PI / 10)).toFixed(5), +(cy + r * Math.cos(i * Math.PI / 10)).toFixed(5)]);
const HX = City.cx, HZ = City.cy;
const HEADP = [0.79, 0.35];
const PIER = [0.548, 0.318]; const PIER_LAND = 0.5413, PIER_TOP = SEA + 1.1 / MAXH; let PIER_H2, pierCalc = false; // причал уходит на запад в бухту // начало причала на берегу бухты
const Roads = [
  ringRoad(HX, HZ, RR),
  [[HX - SP, HZ + 0.01], [HX - RR, HZ]], [[HX, HZ + RR], [HX, HZ]],
  [PIER, [0.5633, 0.318], [0.569, 0.33], [ENCL.cx, 0.335]], // причал → ворота ограды
  [[0.565, 0.33], [0.585, 0.31], [HX - SP, HZ + 0.01]], // ограда → дом Уэйдов
  [[ENCL.cx, 0.335], [0.615, 0.338], [0.628, 0.385], [0.64, 0.45], [0.655, 0.52], [0.672, 0.575], [0.68, 0.598]], // тропа в ущелье хижин
  [[0.565, 0.33], [0.552, 0.39], [0.515, 0.415], [0.47, 0.44], [0.43, 0.46], [0.38, 0.50], [0.33, 0.54], [0.29, 0.60], [0.27, 0.66], [CAMPG.cx, CAMPG.cy - 0.012]], // через тростник в лес, к лагерю деда
  [[0.33, 0.54], [0.28, 0.52], [0.235, 0.50]], // к дикому берегу
  [[HX + RR, HZ], [0.68, 0.30], [0.73, 0.315], [0.77, 0.335], HEADP], // к мысу
  [[0.672, 0.575], [0.63, 0.64], [0.58, 0.70], [0.55, 0.76], [PUMA.cx + 0.01, PUMA.cy - 0.02]]]; // от ущелья вверх к фумаролам
const RHW = 0.0018; // полуширина тропы (~2,2 м)

// предрасчёт длин путей
function prep(path) {
  const segs = []; let total = 0;
  for (let i = 0; i < path.length - 1; i++) { const [ax, ay] = path[i], [bx, by] = path[i + 1]; const len = Math.hypot(bx - ax, by - ay); segs.push({ ax, ay, dx: bx - ax, dy: by - ay, len, acc: total }); total += len; }
  let minx = 1, miny = 1, maxx = 0, maxy = 0; for (const [x, y] of path) { minx = Math.min(minx, x); miny = Math.min(miny, y); maxx = Math.max(maxx, x); maxy = Math.max(maxy, y); }
  return { path, segs, total, minx, miny, maxx, maxy };
}
// дороги в деревни кончаются у калитки двора, крыльцо хижины смотрит на дорогу
const VillageFront = Villages.map(([vu, vv], vi) => {
  for (const r of Roads) for (const [ei, pi] of [[r.length - 1, r.length - 2], [0, 1]]) {
    const e = r[ei]; if (Math.hypot(e[0] - vu, e[1] - vv) > 1e-4) continue;
    const p = r[pi], d = Math.hypot(p[0] - vu, p[1] - vv), k = (yardSize(vi) / 2 + 1) / S / d;
    r[ei] = [vu + (p[0] - vu) * k, vv + (p[1] - vv) * k]; return Math.atan2(p[0] - vu, p[1] - vv);
  }
  return Math.atan2(0.5 - vu, 0.5 - vv);
});
for (let i = 0; i < 4; i++) VillageFront[i] = 2.79 + [0.35, -0.4, 0.3, -0.25][i]; // хижины в ущелье смотрят вниз по ущелью
// горка с бункером-выходом далеко от хутора (~240 м): дверь бункера в выемке на склоне, смотрит на хутор
const HILL = (() => { const x = 0.58 * S, z = 0.45 * S, dx = City.cx * S - x, dz = City.cy * S - z, rot = Math.atan2(-dz, dx);
  return { x, z, rot, c: Math.cos(rot), s: Math.sin(rot), H: 5.6, R: 30, X0: -46, X1: 20, Z: 33 }; })();
function hillLocal(x, z) { const dx = x - HILL.x, dz = z - HILL.z; return [dx * HILL.c - dz * HILL.s, dx * HILL.s + dz * HILL.c]; } // от двери наружу, вбок
function hillAdd(lx, lz) { // насколько горка выше родной земли
  if (lx < HILL.X0 || lx > HILL.X1 || Math.abs(lz) > HILL.Z) return 0;
  const r = Math.hypot(lx + 13, lz * 0.9);
  const bump = HILL.H * ss(HILL.R, HILL.R * 0.3, r) * (0.92 + 0.16 * vnoise(lx * 0.12 + 50, lz * 0.12 + 50, 7));
  const notch = ss(4.3, 2.9, Math.abs(lz)) * ss(-0.85, -0.1, lx); // выемка перед дверью, бункер сидит в ней
  return bump * (1 - notch);
}
const RiverP = Rivers.map(prep), RoadP = Roads.map(prep);
const SD = { d: 0, t: 0, cx: 0, cy: 0 };
function segDist(px, py, P) {
  let best = 1e9;
  for (const s of P.segs) {
    let t = ((px - s.ax) * s.dx + (py - s.ay) * s.dy) / (s.dx * s.dx + s.dy * s.dy); t = clamp01(t);
    const cx = s.ax + s.dx * t, cy = s.ay + s.dy * t; const d = Math.hypot(px - cx, py - cy);
    if (d < best) { best = d; SD.t = (s.acc + t * s.len) / P.total; SD.cx = cx; SD.cy = cy; }
  }
  SD.d = best; return best;
}
function farFrom(P, u, v, m) { return u < P.minx - m || u > P.maxx + m || v < P.miny - m || v > P.maxy + m; }
function pointAt(P, t) {
  const target = t * P.total;
  for (let i = 0; i < P.segs.length; i++) { const s = P.segs[i]; if (s.acc + s.len >= target || i === P.segs.length - 1) { const k = clamp01((target - s.acc) / s.len); return [s.ax + s.dx * k, s.ay + s.dy * k]; } }
}
const boxMask = (u, v, r, soft) => 1 - ss(1, 1 + soft, Math.max(Math.abs(u - r.cx) / r.hx, Math.abs(v - r.cy) / r.hy));
const ellDist = (u, v, r) => Math.hypot((u - r.cx) / r.hx, (v - r.cy) / r.hy);

function isleR(u, v) { // радиус берега в долях эллипса для направления на (u, v): неровный, с бухтой на юге
  const dx = (u - ISLE.cx) / ISLE.rx, dy = (v - ISLE.cy) / ISLE.ry, a = -Math.atan2(dy, dx); // a — угол как на карте (y вниз)
  let rad = 1 + 0.18 * Math.sin(3 * a + 1) + 0.10 * Math.sin(5 * a + 2) + (fbm(u * 5, v * 5, 4, 7) - 0.5) * 0.28;
  const db = angD(a, Math.PI / 2); rad -= Math.exp(-db * db / 0.05) * 0.56; // бухта
  return { r: Math.hypot(dx, dy), rad: Math.min(rad, 1.12) };
}
function canesW(u, v) { return ss(1.05, 0.6, ellDist(u, v, CANES) + (fbm(u * 18, v * 18, 3, 23) - 0.5) * 0.6); } // тростниковая низина, рваный край
function landMask(u, v) { const q = isleR(u, v); return ss(1.04, 0.97, q.r / q.rad); }
function inland(u, v) { const q = isleR(u, v); return clamp01(1 - q.r / q.rad); } // 0 у берега → 1 в центре
function ravineDist(u, v) { let b = 1e9, t = 0; for (let i = 0; i < RAVINE.length - 1; i++) { const [ax, ay] = RAVINE[i], [bx, by] = RAVINE[i + 1], dx = bx - ax, dy = by - ay, l2 = dx * dx + dy * dy;
  const k = clamp01(((u - ax) * dx + (v - ay) * dy) / l2), d = Math.hypot(u - ax - dx * k, v - ay - dy * k); if (d < b) { b = d; t = (i + k) / (RAVINE.length - 1); } } return [b, t]; }
let villageFlat = false; const VillageH = [];
function naturalHeight(u, v) {
  const land = landMask(u, v), d = inland(u, v);
  // берег: пляж → низина → холмы; всё в джунглях
  let h = SEA * 0.35 + land * (0.004 + SEA * 0.65 + 0.03 * ss(0.0, 0.35, d) + 0.03 * ss(0.15, 0.7, d) * fbm(u * 7, v * 7, 4, 1) + 0.012 * fbm(u * 22, v * 22, 3, 2) + 0.05 * ss(0.25, 0.6, d) * Math.pow(ridged(u * 8, v * 8, 4, 33), 1.5) * ss(0.45, 0.7, fbm(u * 3, v * 3, 3, 29)));
  // вулкан: конус с кратером, рёбра-«складки» по склонам
  const vd = Math.hypot(u - VOLC.cx, (v - VOLC.cy) * 1.15) / VOLC.R;
  if (vd < 1.25) { const k = ss(1.25, 0, vd), ang = Math.atan2(v - VOLC.cy, u - VOLC.cx);
    const ribs = 0.5 + 0.5 * Math.sin(ang * 9 + fbm(u * 9, v * 9, 3, 5) * 6);
    let cone = 0.30 * Math.pow(k, 1.6) * (0.92 + 0.14 * ribs * ss(0.15, 0.6, vd)) + 0.012 * ridged(u * 16, v * 16, 4, 11) * k;
    cone -= 0.045 * ss(0.17, 0.06, vd); // чаша кратера
    h += cone * land; }
  // мыс: скалистый горб у моря
  { const hd = Math.hypot(u - HEAD.cx, v - HEAD.cy) / 0.045; if (hd < 1.3) h += 0.035 * ss(1.3, 0.2, hd) * (0.7 + 0.6 * ridged(u * 40, v * 40, 3, 17)) * land; }
  // тростник: ровная сырая низина
  { const cw = canesW(u, v); if (cw > 0) h += (SEA + 0.014 + 0.008 * fbm(u * 30, v * 30, 2, 19) - h) * cw * 0.8; }
  // ущелье хижин: врезано в склон, дно ровное
  { const [rd, rt] = ravineDist(u, v); if (rd < 0.03) h -= 0.042 * ss(0.019, 0.0085, rd) * ss(0, 0.06, rt) * ss(1, 0.8, rt) * land; }
  // ограда Моро и двор Уэйдов — ровные площадки
  { const ew = ss(0.032, 0.022, Math.max(Math.abs(u - ENCL.cx), Math.abs(v - ENCL.cy))); if (ew > 0) h += (0.052 - h) * ew; }
  const cw = boxMask(u, v, City, 0.6); h += (0.046 - h) * cw;
  if (!villageFlat) for (let i = 0; i < Villages.length - 1; i++) { // площадки под хижины в ущелье
    const [x, y] = Villages[i], vw = ss(0.012, 0.006, Math.hypot(u - x, v - y)); if (vw <= 0) continue;
    if (VillageH[i] === undefined) { villageFlat = true; VillageH[i] = naturalHeight(x, y); villageFlat = false; }
    h += (VillageH[i] - h) * vw;
  }
  // спуск к причалу: пологий пандус от досок пирса к дороге (иначе обрыв над бухтой)
  { const du = PIER_LAND, dv = Math.abs(v - PIER[1]), lw = pierCalc ? 0 : ss(0.012, 0.004, dv);
    if (lw > 0 && u > du - 0.012 && u < du + 0.03) { const t = clamp01((u - du) / 0.022), h1 = PIER_TOP;
      if (PIER_H2 === undefined) { pierCalc = true; PIER_H2 = naturalHeight(du + 0.022, PIER[1]); pierCalc = false; }
      const tgt = u < du ? Math.min(h, h1 - (0.3 + Math.max(0, du - 0.003 - u) * S * 0.5) / MAXH) : lerp(h1 - 0.25 / MAXH, PIER_H2, t); const k = u < du + 0.022 ? lw : lw * ss(du + 0.03, du + 0.022, u); h += (tgt - h) * k; } }
  return h;
}
function roadHeight(u, v) {
  let h = naturalHeight(u, v), bestK = 0, bx = 0, by = 0;
  for (const P of RoadP) {
    if (farFrom(P, u, v, RHW * 3)) continue;
    const d = segDist(u, v, P); const k = ss(RHW * 3, RHW * 1.2, d);
    if (k > bestK) { bestK = k; bx = SD.cx; by = SD.cy; }
  }
  if (bestK > 0) h += (naturalHeight(bx, by) - h) * bestK;
  return h;
}
const RS = 256, riverSurf = [];
for (let r = 0; r < Rivers.length; r++) {
  const s = new Float32Array(RS); let run = 10;
  for (let i = 0; i < RS; i++) { const t = i / (RS - 1); const [x, y] = pointAt(RiverP[r], t); run = Math.min(run, roadHeight(x, y) - 0.004); s[i] = Math.max(run, RiverEnd[r]); }
  riverSurf.push(s);
}
function riverSurface(r, t) { const f = clamp01(t) * (RS - 1); const i = Math.min(f | 0, RS - 2); return lerp(riverSurf[r][i], riverSurf[r][i + 1], f - i); }
const riverHW = t => 0.0022 + 0.0026 * t; // ручьи узкие: 2,6–5,8 м

function height(u, v) {
  let h = roadHeight(u, v);
  for (let r = 0; r < Rivers.length; r++) {
    if (farFrom(RiverP[r], u, v, 0.025)) continue;
    const d = segDist(u, v, RiverP[r]); const t = SD.t; const w = riverHW(t);
    if (d > w * 2.5) continue;
    const bed = Math.min(h, riverSurface(r, t) - 0.004); h += (bed - h) * ss(w * 2.2, w, d);
  }
  const ld = ellDist(u, v, LakeR);
  if (ld < 1.3) {
    const lakeBed = LAKE - 0.03 * ss(1, 0.2, ld) - 0.004;
    const target = ld < 1 ? lakeBed : LAKE + 0.006 * (ld - 1) / 0.25;
    h += (Math.min(h, target) - h) * ss(1.25, 0.95, ld);
  }
  const id = ellDist(u, v, ISL); // остров цитадели: пологий холм над водой
  if (id < 1.5) h = Math.max(h, LAKE - 0.03 + (0.075 + 0.01 * fbm(u * 30, v * 30, 2, 83)) * ss(1.45, 0.7, id));
  return h;
}
function roadDist(u, v) { let b = 1e9; for (const P of RoadP) { if (farFrom(P, u, v, 0.01)) continue; b = Math.min(b, segDist(u, v, P)); } return b; }
function riverDist(u, v) { let b = 1e9, hw = 0.004, ri = -1, rt = 0; for (let r = 0; r < Rivers.length; r++) { if (farFrom(RiverP[r], u, v, 0.03)) continue; const d = segDist(u, v, RiverP[r]); if (d < b) { b = d; hw = riverHW(SD.t); ri = r; rt = SD.t; } } return { d: b, hw, r: ri, t: rt }; }
function regionAt(u, v) {
  if (u > 3) return 'Снежный перевал';
  if (landMask(u, v) < 0.3) return 'Море';
  if (boxMask(u, v, City, 0.3) > 0.5) return City.name;
  if (Math.max(Math.abs(u - ENCL.cx), Math.abs(v - ENCL.cy)) < 0.03) return ENCL.name;
  if (ravineDist(u, v)[0] < 0.03) return Ruins.name;
  if (Math.hypot(u - VOLC.cx, (v - VOLC.cy) * 1.15) < VOLC.R * 0.55) return VOLC.name;
  if (Math.hypot(u - HEAD.cx, v - HEAD.cy) < 0.05) return HEAD.name;
  if (canesW(u, v) > 0.5) return CANES.name;
  if (Math.hypot(u - WILD.cx, v - WILD.cy) < 0.06) return WILD.name;
  if (v < 0.36 && Math.abs(u - 0.49) < 0.07) return 'The Bay';
  if (ellDist(u, v, Forest) < 1.1) return Forest.name;
  if (Math.hypot(u - VOLC.cx, (v - VOLC.cy) * 1.15) < VOLC.R * 1.05) return 'Volcano Slopes';
  return u > 0.62 ? 'East Jungle' : 'The Jungle';
}

// ================= сетка высот =================
const GN = 721; // вершин по стороне
const HG = new Float32Array(GN * GN);
function hAt(u, v) { // нормированная высота, билинейно по сетке
  const fx = clamp01(u) * (GN - 1), fz = clamp01(v) * (GN - 1);
  const x = Math.min(fx | 0, GN - 2), z = Math.min(fz | 0, GN - 2), tx = fx - x, tz = fz - z;
  // точно как треугольники сетки рельефа (диагональ от (x, z+1) к (x+1, z))
  const A = HG[z * GN + x], D = HG[z * GN + x + 1], Bv = HG[(z + 1) * GN + x], Cv = HG[(z + 1) * GN + x + 1];
  return tx + tz <= 1 ? A + (D - A) * tx + (Bv - A) * tz : Cv + (Bv - Cv) * (1 - tx) + (D - Cv) * (1 - tz);
}
const groundY = (x, z) => { if (x > 4000) return pkY(x, z); const h = hAt(x / S, z / S) * MAXH; if (Math.abs(x - HILL.x) > 60 || Math.abs(z - HILL.z) > 60) return h; const [lx, lz] = hillLocal(x, z); return h + hillAdd(lx, lz); };
function slopeAt(u, v) { const e = 1 / (GN - 1); const dx = (hAt(u + e, v) - hAt(u - e, v)) * MAXH / (2 * e * S), dz = (hAt(u, v + e) - hAt(u, v - e)) * MAXH / (2 * e * S); return Math.hypot(dx, dz); }
function waterLevel(x, z) { // мировая высота воды или -1e9
  if (x > 4000) return -1e9;
  const u = x / S, v = z / S; const g = hAt(u, v); let w = -1e9;
  if (g < SEA) w = SEA;
  if (ellDist(u, v, LakeR) < 1.25 && g < LAKE) w = Math.max(w, LAKE);
  const rd = riverDist(u, v); if (rd.r >= 0 && rd.d < rd.hw * 1.25) { const ws = riverSurface(rd.r, rd.t); if (g < ws) w = Math.max(w, ws); }
  return w > -1 ? w * MAXH : -1e9;
}

// ================= рендер =================
const canvas = $('c');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.5));
const scene = new THREE.Scene();
const HORIZON = new THREE.Color(0xbfdff2);
scene.fog = new THREE.Fog(HORIZON, 120, 520);
const camera = new THREE.PerspectiveCamera(60, 1, 0.3, 2400);
scene.add(new THREE.HemisphereLight(0xcfe6ff, 0x5b6b3a, 0.75));
const sun = new THREE.DirectionalLight(0xfff1d6, 0.95); sun.position.set(-0.6, 1, -0.45).multiplyScalar(500); scene.add(sun);
function resize() { try{scrollTo(0,0);}catch(e){} const w = innerWidth, h = innerHeight; renderer.setSize(w, h, false); camera.aspect = w / h; camera.updateProjectionMatrix(); }
addEventListener('resize', resize); addEventListener('orientationchange', () => { setTimeout(resize, 150); setTimeout(resize, 600); }); resize();

// небо: сфера с градиентом
{
  const g = new THREE.SphereGeometry(2000, 32, 16); const col = []; const p = g.attributes.position;
  const top = new THREE.Color(0x3a86d0), mid = new THREE.Color(0x8cc4ee);
  for (let i = 0; i < p.count; i++) { const y = p.getY(i) / 2000; const c = y > 0.25 ? mid.clone().lerp(top, Math.min(1, (y - 0.25) / 0.6)) : HORIZON.clone().lerp(mid, Math.max(0, y / 0.25)); col.push(c.r, c.g, c.b); }
  g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
  const sky = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.BackSide, fog: false, depthWrite: false }));
  sky.renderOrder = -1; scene.add(sky); var skyMesh = sky;
}

// ---------- сборщик статической геометрии с цветами вершин ----------
class Batch {
  constructor() { this.p = []; this.c = []; }
  tri(a, b, c, col) { this.p.push(a[0], a[1], a[2], b[0], b[1], b[2], c[0], c[1], c[2]); for (let i = 0; i < 3; i++) this.c.push(col.r, col.g, col.b); }
  quad(a, b, c, d, col) { this.tri(a, b, c, col); this.tri(a, c, d, col); }
  mesh(mat) { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(this.p, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(this.c, 3)); g.computeVertexNormals(); return new THREE.Mesh(g, mat); }
}
const C = h => new THREE.Color(h);
function tf(x, y, z, cx, cy, cz, rot) { const c = Math.cos(rot), s = Math.sin(rot); return [cx + x * c + z * s, cy + y, cz - x * s + z * c]; }
// коробка: центр низа (cx, y0, cz), размеры, поворот вокруг Y
function box(B, cx, y0, cz, sx, sy, sz, rot, col, topCol) {
  const hx = sx / 2, hz = sz / 2; const P = (x, y, z) => tf(x, y, z, cx, y0, cz, rot);
  const v = [P(-hx, 0, -hz), P(hx, 0, -hz), P(hx, 0, hz), P(-hx, 0, hz), P(-hx, sy, -hz), P(hx, sy, -hz), P(hx, sy, hz), P(-hx, sy, hz)];
  const sh = col.clone().multiplyScalar(0.92);
  B.quad(v[0], v[4], v[5], v[1], col); B.quad(v[1], v[5], v[6], v[2], sh); B.quad(v[2], v[6], v[7], v[3], col); B.quad(v[3], v[7], v[4], v[0], sh);
  B.quad(v[4], v[7], v[6], v[5], topCol || col);
}
function roof(B, cx, y0, cz, sx, sy, sz, rot, col) {
  const hx = sx / 2, hz = sz / 2; const P = (x, y, z) => tf(x, y, z, cx, y0, cz, rot);
  const a = P(-hx, 0, -hz), b = P(hx, 0, -hz), c = P(hx, 0, hz), d = P(-hx, 0, hz), r0 = P(-hx, sy, 0), r1 = P(hx, sy, 0);
  B.quad(a, r0, r1, b, col); B.quad(c, r1, r0, d, col.clone().multiplyScalar(0.85));
  const g = col.clone().lerp(C(0xe8dcc0), 0.5); B.tri(d, r0, a, g); B.tri(b, r1, c, g);
}
function cyl(B, cx, y0, cz, r0, r1, h, seg, col, cap = true) {
  for (let i = 0; i < seg; i++) {
    const a0 = i / seg * Math.PI * 2, a1 = (i + 1) / seg * Math.PI * 2;
    const p0 = [cx + Math.cos(a0) * r0, y0, cz + Math.sin(a0) * r0], p1 = [cx + Math.cos(a1) * r0, y0, cz + Math.sin(a1) * r0];
    const q0 = [cx + Math.cos(a0) * r1, y0 + h, cz + Math.sin(a0) * r1], q1 = [cx + Math.cos(a1) * r1, y0 + h, cz + Math.sin(a1) * r1];
    const c = i % 2 ? col : col.clone().multiplyScalar(0.94);
    if (r1 < 1e-3) B.tri(p0, q0, p1, c); else B.quad(p0, q0, q1, p1, c);
    if (cap && r1 >= 1e-3) B.tri(q0, [cx, y0 + h, cz], q1, col);
  }
}
const ICO = (() => { const t = (1 + Math.sqrt(5)) / 2; const v = [[-1, t, 0], [1, t, 0], [-1, -t, 0], [1, -t, 0], [0, -1, t], [0, 1, t], [0, -1, -t], [0, 1, -t], [t, 0, -1], [t, 0, 1], [-t, 0, -1], [-t, 0, 1]].map(p => { const l = Math.hypot(...p); return p.map(x => x / l); }); return v; })();
const ICOT = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1];
let seedR = 12345; const rnd = () => { seedR = (Math.imul(seedR, 1664525) + 1013904223) | 0; return (seedR >>> 0) / 4294967296; };
const R = (a, b) => a + rnd() * (b - a);
function blob(B, cx, cy, cz, r, col, sx = 1, sy = 1, sz = 1, jit = 0.3) {
  const p = ICO.map(v => { const k = r * (1 + (rnd() - 0.5) * jit); return [cx + v[0] * k * sx, cy + v[1] * k * sy, cz + v[2] * k * sz]; });
  for (let i = 0; i < ICOT.length; i += 3) { const c = col.clone().multiplyScalar(0.9 + rnd() * 0.2); B.tri(p[ICOT[i]], p[ICOT[i + 1]], p[ICOT[i + 2]], c); }
}

// ---------- коллайдеры (в плоскости XZ + высота верха) ----------
const cols = [], CG = 16, colGrid = new Map();
function addCol(c) {
  cols.push(c); const r = c.r || Math.hypot(c.hx, c.hz);
  for (let gx = Math.floor((c.x - r) / CG); gx <= Math.floor((c.x + r) / CG); gx++)
    for (let gz = Math.floor((c.z - r) / CG); gz <= Math.floor((c.z + r) / CG); gz++) { const k = gx * 10007 + gz; if (!colGrid.has(k)) colGrid.set(k, []); colGrid.get(k).push(c); }
  return c;
}
function removeCol(c) { if (!c) return; for (const l of colGrid.values()) { const i = l.indexOf(c); if (i >= 0) l.splice(i, 1); } }
const colBox = (x, z, hx, hz, rot, bottom, top) => addCol({ t: 0, x, z, hx, hz, rot, c: Math.cos(rot), s: Math.sin(rot), bottom, top });
const colCirc = (x, z, r, bottom, top) => addCol({ t: 1, x, z, r, bottom, top });

// ================= генерация (по шагам, с прогрессом) =================
const steps = [];
// пользовательские текстуры земли (трава, камень тропинок); до загрузки — белый пиксель
const groundTex = {};
for (const [k, f] of [['grass', 'grass.jpg'], ['stone', 'stone.jpg']]) {
  const t = new THREE.DataTexture(new Uint8Array([128, 128, 128, 255]), 1, 1, THREE.RGBAFormat); t.needsUpdate = true;
  groundTex[k] = { value: t };
  fetch(f).then(r => r.blob()).then(b => { const im = new Image(); im.src = URL.createObjectURL(b); return im.decode().then(() => im); }).then(im => {
    const tx = new THREE.Texture(im); tx.wrapS = tx.wrapT = THREE.MirroredRepeatWrapping; tx.anisotropy = 4; tx.needsUpdate = true; groundTex[k].value = tx;
  }).catch(e => console.warn('текстура не загрузилась', f, e));
}
const statMat = new THREE.MeshLambertMaterial({ vertexColors: true });
const W = (u, v) => [u * S, hAt(u, v) * MAXH, v * S];
const M = m => m / S;
let pTotal = 0;
const chests = [], crystals = [];
const B = new Batch();
const PAL_W = [0xeee2c8, 0xdccdb0, 0xf4efe4, 0xc9b493, 0xb08c66].map(C), PAL_R = [0xc04a34, 0x3f62a6, 0x7a5238, 0x4f8a5a, 0xd27a38].map(C);
const STONE = C(0xc8c0b0), DSTONE = C(0x8a847a), WOOD = C(0x6b4728), PLANK = C(0x9a6e42), BLUE = C(0x3a5ea8);

steps.push(['Рельеф', () => {
  for (let z = 0; z < GN; z++) for (let x = 0; x < GN; x++) HG[z * GN + x] = Math.max(0.005, height(x / (GN - 1), z / (GN - 1)));
}]);

const TEX = 1024; let texCanvas, maskCanvas;
function splatColor(u, v, out) {
  const h = hAt(u, v), s = slopeAt(u, v);
  let wG = 1, wF = 0, wD = 0, wS = 0, wR = 0, wN = 0, wY = 0, wC = 0;
  const patch = fbm(u * 30, v * 30, 3, 9), isl = inland(u, v), vd = Math.hypot(u - VOLC.cx, (v - VOLC.cy) * 1.15) / VOLC.R;
  wF = ss(0.03, 0.15, isl) * ss(0.6, 0.85, vd) * (1.2 + patch) * 1.4; // тёмная подстилка джунглей
  wG += ss(0.55, 0.75, fbm(u * 40, v * 40, 2, 77)) * 0.6;
  const wRoad = ss(RHW * 1.3, RHW * 0.6, roadDist(u, v)) * 8; wD += wRoad;
  wS += ss(SEA + 0.012, SEA + 0.004, h) * 6;
  const rd = riverDist(u, v); wS += ss(rd.hw * 1.8, rd.hw * 1.1, rd.d) * 3;
  wR += ss(0.55, 0.95, s) * 8;
  wN += ss(0.75, 0.35, vd) * (3 + 6 * ss(0.4, 0.2, vd)); // пепел и тёмный камень вулкана
  { const sd = Math.min(Math.hypot(u - 0.60, v - 0.775), Math.hypot(u - 0.53, v - 0.71)); wY += ss(0.05, 0.015, sd) * ss(0.4, 0.6, fbm(u * 60, v * 60, 2, 13)) * 9; } // серная корка
  { const [rv] = ravineDist(u, v); wD += ss(0.022, 0.008, rv) * 3; wN += ss(0.03, 0.015, rv) * ss(0.4, 0.9, s) * 3; }
  { wC += canesW(u, v) * 4; }
  if (Math.max(Math.abs(u - ENCL.cx), Math.abs(v - ENCL.cy)) < 0.018) wD += 4;
  const sum = wG + wF + wD + wS + wR + wN + wY + wC;
  const n = 0.88 + 0.24 * fbm(u * 160, v * 160, 2, 5);
  out[0] = (wG * 0.40 + wF * 0.17 + wD * 0.55 + wS * 0.88 + wR * 0.45 + wN * 0.28 + wY * 0.86 + wC * 0.58) / sum * n;
  out[1] = (wG * 0.64 + wF * 0.36 + wD * 0.45 + wS * 0.82 + wR * 0.42 + wN * 0.26 + wY * 0.78 + wC * 0.60) / sum * n;
  out[2] = (wG * 0.24 + wF * 0.15 + wD * 0.30 + wS * 0.62 + wR * 0.38 + wN * 0.25 + wY * 0.36 + wC * 0.30) / sum * n;
  out[3] = (wG + wF) / sum; out[4] = wRoad / sum;
}
steps.push(['Текстура земли', () => {
  texCanvas = document.createElement('canvas'); texCanvas.width = texCanvas.height = TEX;
  maskCanvas = document.createElement('canvas'); maskCanvas.width = maskCanvas.height = TEX;
  const ctx = texCanvas.getContext('2d'); const img = ctx.createImageData(TEX, TEX); const o = [0, 0, 0, 0, 0];
  const mctx2 = maskCanvas.getContext('2d'), mimg = mctx2.createImageData(TEX, TEX);
  for (let y = 0; y < TEX; y++) for (let x = 0; x < TEX; x++) {
    const u = (x + 0.5) / TEX, v = 1 - (y + 0.5) / TEX; splatColor(u, v, o);
    const i = (y * TEX + x) * 4; img.data[i] = Math.min(255, o[0] * 255); img.data[i + 1] = Math.min(255, o[1] * 255); img.data[i + 2] = Math.min(255, o[2] * 255); img.data[i + 3] = 255;
    mimg.data[i] = o[3] * 255; mimg.data[i + 1] = o[4] * 255; mimg.data[i + 2] = 0; mimg.data[i + 3] = 255;
  }
  ctx.putImageData(img, 0, 0); mctx2.putImageData(mimg, 0, 0);
}]);

steps.push(['Остров', () => {
  // земля кусками: вблизи подробно, вдали упрощённо (телефон не тянет 500 тыс. вершин разом)
  const CHN = 12, CC = (GN - 1) / CHN, cell = S / (GN - 1);
  const nrm = (ix, iz) => { const a = Math.max(0, ix - 1), b = Math.min(GN - 1, ix + 1), c = Math.max(0, iz - 1), d = Math.min(GN - 1, iz + 1);
    const nx = -(HG[iz * GN + b] - HG[iz * GN + a]) * MAXH / ((b - a) * cell), nz = -(HG[d * GN + ix] - HG[c * GN + ix]) * MAXH / ((d - c) * cell), l = Math.hypot(nx, 1, nz); return [nx / l, 1 / l, nz / l]; };
  function chunkGeo(cx, cz, st) { const n = CC / st + 1, pos = [], nor = [], uvs = [], idx = [];
    const vert = (i, j, drop) => { const ix = cx * CC + i * st, iz = cz * CC + j * st, x = ix * cell, z = iz * cell; pos.push(x, HG[iz * GN + ix] * MAXH - drop, z); nor.push(...nrm(ix, iz)); uvs.push(x / S, z / S); };
    for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) vert(i, j, 0);
    for (let j = 0; j < n - 1; j++) for (let i = 0; i < n - 1; i++) { const a = j * n + i, b = a + 1, c = a + n, d = c + 1; idx.push(a, c, b, b, c, d); }
    const edge = []; for (let i = 0; i < n; i++) edge.push([i, 0]); for (let j = 1; j < n; j++) edge.push([n - 1, j]); for (let i = n - 2; i >= 0; i--) edge.push([i, n - 1]); for (let j = n - 2; j > 0; j--) edge.push([0, j]);
    const base = pos.length / 3; edge.forEach(([i, j]) => vert(i, j, st * 2.5)); // юбка против щелей между кусками
    for (let k = 0; k < edge.length; k++) { const k2 = (k + 1) % edge.length, a = edge[k][1] * n + edge[k][0], b = edge[k2][1] * n + edge[k2][0]; idx.push(a, b, base + k, b, base + k2, base + k); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uvs, 2)); g.setIndex(idx); g.computeBoundingSphere(); return g; }
  const tex = new THREE.CanvasTexture(texCanvas); tex.anisotropy = 4; tex.flipY = true;
  tex.minFilter = THREE.LinearMipmapLinearFilter;
  // мелкая детальная текстура поверх, чтобы земля не была мыльной вблизи
  const dc = document.createElement('canvas'); dc.width = dc.height = 256; const dg = dc.getContext('2d'), di = dg.createImageData(256, 256);
  for (let y = 0; y < 256; y++) for (let x = 0; x < 256; x++) {
    let n = 0, a = 0.5, sum = 0; for (let o = 0; o < 4; o++) { const p = 8 << o; n += a * pnoise(x * p / 256, y * p / 256, p, o + 3); sum += a; a *= 0.5; } n /= sum;
    const sp = pnoise(x / 4, y / 4, 64, 11) > 0.82 ? 0.82 : 1; const v = Math.round(255 * Math.min(1, (0.78 + n * 0.44) * sp) / 1.22); const i = (y * 256 + x) * 4; di.data[i] = di.data[i + 1] = di.data[i + 2] = v; di.data[i + 3] = 255;
  }
  dg.putImageData(di, 0, 0);
  const detail = new THREE.CanvasTexture(dc); detail.wrapS = detail.wrapT = THREE.RepeatWrapping; detail.anisotropy = 4;
  const maskTex = new THREE.CanvasTexture(maskCanvas); maskTex.flipY = true;
  const tmat = new THREE.MeshLambertMaterial({ map: tex });
  tmat.onBeforeCompile = sh => {
    sh.uniforms.detail = { value: detail }; sh.uniforms.maskT = { value: maskTex }; sh.uniforms.grassT = groundTex.grass; sh.uniforms.stoneT = groundTex.stone;
    sh.fragmentShader = 'uniform sampler2D detail, maskT, grassT, stoneT;\n' + sh.fragmentShader.replace('#include <map_fragment>', `#include <map_fragment>
      { vec2 w = vUv * ${S.toFixed(1)} - vec2(${HILL.x.toFixed(3)}, ${HILL.z.toFixed(3)}); float plx = w.x * ${HILL.c.toFixed(6)} - w.y * ${HILL.s.toFixed(6)}, plz = w.x * ${HILL.s.toFixed(6)} + w.y * ${HILL.c.toFixed(6)}; if (plx > ${HILL.X0 + 0.0}.0 && plx < ${HILL.X1}.0 && abs(plz) < ${HILL.Z}.0) discard; }
      vec2 mk = texture2D(maskT, vUv).rg; mk.g = smoothstep(0.3, 0.6, mk.g);
      float dt = texture2D(detail, vUv * 300.0).r * 1.22 * mix(1.0, texture2D(detail, vUv * 37.0).r * 1.22, 0.5);
      vec3 base = diffuseColor.rgb;
      diffuseColor.rgb = base * mix(dt, 1.0, clamp(mk.r + mk.g, 0.0, 1.0));
      vec3 gr = texture2D(grassT, vUv * ${(S / 4).toFixed(1)}).rgb * 1.15 * clamp(base / vec3(0.42, 0.66, 0.26), 0.4, 1.4);
      vec3 st = texture2D(stoneT, vUv * ${(S / 3).toFixed(1)}).rgb * 0.8;
      diffuseColor.rgb = mix(diffuseColor.rgb, gr, mk.r);
      diffuseColor.rgb = mix(diffuseColor.rgb, st, mk.g);`);
  };
  tmat.side = THREE.DoubleSide; const terrain = new THREE.Group(); scene.add(terrain); window.TCH = [];
  for (let cz = 0; cz < CHN; cz++) for (let cx = 0; cx < CHN; cx++) { const hi = new THREE.Mesh(chunkGeo(cx, cz, 1), tmat), lo = new THREE.Mesh(chunkGeo(cx, cz, 4), tmat); hi.visible = false; terrain.add(hi, lo); TCH.push({ hi, lo, x: (cx + 0.5) * CC * cell, z: (cz + 0.5) * CC * cell }); }
  // морское дно и море
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(S * 5, S * 5), new THREE.MeshBasicMaterial({ color: 0x1d5f86 }));
  floor.rotation.x = -Math.PI / 2; floor.position.set(S / 2, 0.3, S / 2); scene.add(floor);
  const water = (c, o) => new THREE.MeshPhongMaterial({ color: c, transparent: true, opacity: o, shininess: 90, specular: 0x99bbcc, depthWrite: false });
  const sea = new THREE.Mesh(new THREE.PlaneGeometry(S * 5, S * 5), water(0x2a7fbf, 0.82)); sea.rotation.x = -Math.PI / 2; sea.position.set(S / 2, SEA * MAXH, S / 2); scene.add(sea);
  const lake = new THREE.Mesh(new THREE.CircleGeometry(1, 48), water(0x4cc0dc, 0.75)); lake.rotation.x = -Math.PI / 2;
  lake.scale.set(LakeR.hx * S * 1.25, LakeR.hy * S * 1.25, 1); lake.position.set(LakeR.cx * S, LAKE * MAXH, LakeR.cy * S); scene.add(lake);
  // реки: ленты, крутые участки — водопады (белая пена)
  const rp = [], rc = [], fallCol = C(0xeaf6ff), rivCol = C(0x56b4d8);
  for (let r = 0; r < Rivers.length; r++) {
    const n = 220; let prev = null;
    for (let i = 0; i <= n; i++) {
      const t = i / n, [x, y] = pointAt(RiverP[r], t), [x2, y2] = pointAt(RiverP[r], Math.min(1, t + 0.003)), [x1, y1] = pointAt(RiverP[r], Math.max(0, t - 0.003));
      let dx = x2 - x1, dy = y2 - y1; const l = Math.hypot(dx, dy); dx /= l; dy /= l;
      const hw = riverHW(t) * 1.25, wy = riverSurface(r, t) * MAXH;
      const a = [(x - dy * hw) * S, wy, (y + dx * hw) * S], b = [(x + dy * hw) * S, wy, (y - dx * hw) * S];
      if (prev) {
        const steep = (prev[0][1] - a[1]) / Math.max(0.01, Math.hypot(prev[0][0] - a[0], prev[0][2] - a[2])) > 0.35; const c = steep ? fallCol : rivCol;
        for (const q of [prev[0], prev[1], a, a, prev[1], b]) { rp.push(...q); rc.push(c.r, c.g, c.b); }
      }
      prev = [a, b];
    }
  }
  const rg = new THREE.BufferGeometry(); rg.setAttribute('position', new THREE.Float32BufferAttribute(rp, 3)); rg.setAttribute('color', new THREE.Float32BufferAttribute(rc, 3)); rg.computeVertexNormals();
  const rm = new THREE.MeshPhongMaterial({ vertexColors: true, transparent: true, opacity: 0.85, shininess: 90, specular: 0x99bbcc, side: THREE.DoubleSide, depthWrite: false });
  scene.add(new THREE.Mesh(rg, rm));
}]);

// ---------- постройки ----------
function house(x, z, rot, w, d, h, floors) {
  const y = groundY(x, z) - 1.5, wall = PAL_W[(rnd() * PAL_W.length) | 0], rc = PAL_R[(rnd() * PAL_R.length) | 0];
  const H = h * floors + 1.5;
  box(B, x, y, z, w, H, d, rot, wall);
  box(B, x, y + 1.5 + h, z, w + 0.2, 0.3, d + 0.2, rot, WOOD);
  const rh = Math.min(w, d) * 0.55; roof(B, x, y + H, z, w + 1.2, rh, d + 1.2, rot, rc);
  const door = tf(0, 0, -d / 2 - 0.05, x, y + 1.5, z, rot); box(B, door[0], door[1], door[2], 1.3, 2.2, 0.15, rot, WOOD);
  const win = tf(w * 0.28, 0, -d / 2 - 0.05, x, y + 1.5 + h * 0.45, z, rot); box(B, win[0], win[1], win[2], 0.9, 0.9, 0.12, rot, C(0x3d5468));
  if (rnd() < 0.5) { const ch = tf(w * 0.3, 0, d * 0.15, x, y + H + rh * 0.3, z, rot); box(B, ch[0], ch[1], ch[2], 0.8, 2.0, 0.8, rot, DSTONE); }
  colBox(x, z, w / 2, d / 2, rot, y, y + H + rh * 0.5);
}
function tower(x, z, r, h, col, roofCol) {
  const y = groundY(x, z) - 3; cyl(B, x, y, z, r, r, h + 3, 10, col); cyl(B, x, y + h + 3, z, r * 1.2, 0, r * 2.2, 10, roofCol, false);
  box(B, x, y + h + 3, z, r * 2.3, 0.6, r * 2.3, 0, col); colCirc(x, z, r, y, y + h + 3);
}
function wall(a, b, h, th, col, gapC = -1, gapW = 0) {
  const len = Math.hypot(b[0] - a[0], b[1] - a[1]) * S, n = Math.max(1, Math.ceil(len / 8));
  const rot = Math.atan2(b[0] - a[0], b[1] - a[1]);
  for (let i = 0; i < n; i++) {
    const tm = (i + 0.5) / n; if (gapC >= 0 && Math.abs(tm - gapC) * len < gapW / 2) continue;
    const u = lerp(a[0], b[0], tm), v = lerp(a[1], b[1], tm), x = u * S, z = v * S, y = groundY(x, z) - 2;
    box(B, x, y, z, th, h + 2, len / n + 0.2, rot, col, col.clone().multiplyScalar(1.05));
    // зубцы
    for (let k = -1; k <= 1; k += 2) { const p = tf(0, 0, k * len / n / 4, x, y + h + 2, z, rot); box(B, p[0], p[1], p[2], th, 1, len / n / 4, rot, col); }
    colBox(x, z, th / 2, len / n / 2 + 0.1, rot, y, y + h + 2);
  }
}
function addChest(x, y, z, rot = 0) {
  const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.y = rot;
  const body = new THREE.Mesh(new THREE.BoxGeometry(1.4, 0.8, 0.9), new THREE.MeshLambertMaterial({ color: 0x8b5222 })); body.position.y = 0.4; g.add(body);
  const pivot = new THREE.Group(); pivot.position.set(0, 0.8, 0.45); g.add(pivot);
  const lid = new THREE.Mesh(new THREE.BoxGeometry(1.45, 0.3, 0.95), new THREE.MeshLambertMaterial({ color: 0xf0b83a, emissive: 0x3a2400 })); lid.position.set(0, 0.15, -0.45); pivot.add(lid);
  scene.add(g); chests.push({ g, pivot, open: false }); colBox(x, z, 0.7, 0.45, rot, y, y + 1.1);
}
steps.push(['Деревни и замок', () => {
  // деревня = одна хижина во дворе с забором (модели грузятся позже, тут место и столкновения)
  for (const [vi, [vu, vv]] of Villages.entries()) {
    const x = vu * S, z = vv * S, y = groundY(x, z), rot = VillageFront[vi], YS = yardSize(vi);
    const yard = { x, z, y, rot, segs: [] }; yards.push(yard);
    colBox(x, z, 3.6 * HUT_K, 4.0 * HUT_K, rot, y - 1, y + 6);
    if (vi !== 4) continue; // хижины зверолюдей без забора
    const half = YS / 2, n = Math.round(YS / FENCE_L);
    for (let side = 0; side < 4; side++) for (let i = 0; i < n; i++) {
      if (side === 0 && (i === n / 2 - 1 || i === n / 2)) continue; // калитка спереди
      const t = -half + (i + 0.5) * FENCE_L; let lx, lz, a;
      if (side === 0) { lx = t; lz = half; a = 0; } else if (side === 2) { lx = t; lz = -half; a = 0; }
      else if (side === 1) { lx = half; lz = t; a = Math.PI / 2; } else { lx = -half; lz = t; a = Math.PI / 2; }
      const c = Math.cos(rot), sn = Math.sin(rot), wx = x + lx * c + lz * sn, wz = z - lx * sn + lz * c;
      const ex = Math.cos(a + rot) * FENCE_L / 2, ez = -Math.sin(a + rot) * FENCE_L / 2; // концы звена, чтобы наклонить по склону
      const y0 = groundY(wx - ex, wz - ez), y1 = groundY(wx + ex, wz + ez);
      yard.segs.push({ x: wx, z: wz, y: Math.min((y0 + y1) / 2, groundY(wx, wz)) - 0.08, a: a + rot, tilt: Math.atan2(y1 - y0, FENCE_L) });
    }
    for (let side = 0; side < 4; side++) { // столкновения забора: по стороне целиком, спереди два куска
      const lx = side === 1 ? half : side === 3 ? -half : 0, lz = side === 0 ? half : side === 2 ? -half : 0;
      const c = Math.cos(rot), sn = Math.sin(rot), along = side % 2 ? 0 : 1;
      const pieces = side === 0 ? [[-half / 2 - FENCE_L / 2, half / 2 - FENCE_L / 2], [half / 2 + FENCE_L / 2, half / 2 - FENCE_L / 2]] : [[0, half]];
      for (const [off, hl] of pieces) {
        const px = lx + (along ? off : 0), pz = lz + (along ? 0 : off), wx = x + px * c + pz * sn, wz = z - px * sn + pz * c;
        colBox(wx, wz, along ? hl : 0.15, along ? 0.15 : hl, rot, y - 1, y + 1.4);
      }
    }
  }
  buildEnclosure();
}]);
// ===== ограда Моро (House of Pain): стены из коралла и пемзы, ворота на юг, два дома под соломой =====
const THATCH = C(0xb89a5c), CORAL = C(0xd9cfc0), LAVA = C(0x5a524c);
function thatchHouse(x, z, rot, w, d, h) {
  const y = groundY(x, z) - 1; box(B, x, y, z, w, h + 1, d, rot, C(0xcbbfa8));
  box(B, x, y, z, w + 0.1, 1.2, d + 0.1, rot, LAVA);
  roof(B, x, y + h + 1, z, w + 1.6, Math.min(w, d) * 0.6, d + 1.6, rot, THATCH);
  const door = tf(0, 0, -d / 2 - 0.05, x, y + 1, z, rot); box(B, door[0], door[1], door[2], 1.4, 2.4, 0.15, rot, WOOD);
  for (const sx of [-w * 0.3, w * 0.3]) { const wn = tf(sx, 0, -d / 2 - 0.05, x, y + 2, z, rot); box(B, wn[0], wn[1], wn[2], 1.0, 0.9, 0.12, rot, C(0x2d3a44)); }
  colBox(x, z, w / 2, d / 2, rot, y, y + h + 1 + Math.min(w, d) * 0.6);
}
function buildEnclosure() {
  const cx = ENCL.cx * S, cz = ENCL.cy * S, H = ENCL.half, WH = 4.6, TH = 1.3, y0 = groundY(cx, cz);
  const seg = (ax, az, bx, bz) => { const len = Math.hypot(bx - ax, bz - az), n = Math.max(1, Math.round(len / 4)), rot = Math.atan2(bx - ax, bz - az);
    for (let i = 0; i < n; i++) { const t = (i + 0.5) / n, x = lerp(ax, bx, t), z = lerp(az, bz, t), y = groundY(x, z) - 1.5, col = CORAL.clone().multiplyScalar(0.86 + 0.2 * rnd());
      box(B, x, y, z, TH, WH + 1.5, len / n + 0.05, rot, col, col.clone().multiplyScalar(1.06)); box(B, x, y, z, TH + 0.25, 2.1, len / n + 0.05, rot, LAVA);
      colBox(x, z, TH / 2, len / n / 2 + 0.05, rot, y, y + WH + 1.5); } };
  const g = 2.4; // полуширина ворот
  seg(cx - H, cz - H, cx - g, cz - H); seg(cx + g, cz - H, cx + H, cz - H); // южная стена с воротами
  seg(cx + H, cz - H, cx + H, cz + H); seg(cx + H, cz + H, cx - H, cz + H); seg(cx - H, cz + H, cx - H, cz - H);
  for (const [px, pz] of [[-H, -H], [H, -H], [H, H], [-H, H], [-g - 0.6, -H], [g + 0.6, -H]]) { const x = cx + px, z = cz + pz, y = groundY(x, z) - 1.5; box(B, x, y, z, 2, WH + 2.4, 2, 0, CORAL.clone().multiplyScalar(0.8)); colBox(x, z, 1, 1, 0, y, y + WH + 2.4); }
  // ворота: створка — отдельный меш, её откроет сюжет (ENCL.open)
  const dm = new THREE.Mesh(new THREE.BoxGeometry(g * 2, WH - 0.4, 0.35), new THREE.MeshLambertMaterial({ color: 0x6b4a2e }));
  dm.position.set(cx, groundY(cx, cz - H) + (WH - 0.4) / 2, cz - H); scene.add(dm); ENCL.doorM = dm;
  ENCL.doorCol = colBox(cx, cz - H, g, 0.3, 0, y0 - 3, y0 + WH);
  { const l = new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.5, 0.2), new THREE.MeshLambertMaterial({ color: 0x9a8a4a, emissive: 0x221a00 })); l.position.set(cx + 0.9, dm.position.y, cz - H - 0.3); scene.add(l); ENCL.lockM = l; }
  // внутри: лаборатория (запертая комната) и жилой дом, двор
  thatchHouse(cx - 8, cz + 10, Math.PI, 14, 8, 3.6); // лаборатория: дверь смотрит во двор (на юг)
  thatchHouse(cx + 10, cz + 4, -Math.PI / 2, 12, 7, 3.2); // жилой дом Моро и Монтгомери
  ENCL.lab = [cx - 8, cz + 5.6]; ENCL.home = [cx + 5.6, cz + 4];
  // клетка пумы у западной стены
  for (let i = 0; i <= 6; i++) { const x = cx - H + 1.5 + i * 0.9, z = cz - 6, y = groundY(x, z); cyl(B, x, y, z, 0.07, 0.07, 3, 5, DSTONE); cyl(B, cx - H + 1.5, y, z - i * 0.9, 0.07, 0.07, 3, 5, DSTONE); }
  box(B, cx - H + 4.2, groundY(cx - H + 4, cz - 8.7) + 3, cz - 8.7, 5.6, 0.2, 5.6, 0, DSTONE);
  colBox(cx - H + 4.2, cz - 8.7, 2.9, 2.9, 0, y0 - 1, y0 + 3.2);
  // колодец и стол во дворе
  { const x = cx + 4, z = cz - 8, y = groundY(x, z); cyl(B, x, y - 0.5, z, 1.1, 1.1, 1.4, 10, CORAL); cyl(B, x, y + 0.8, z, 0.95, 0.95, 0.05, 10, C(0x2a4b66)); colCirc(x, z, 1.1, y, y + 1); }
  { const x = cx + 6, z = cz + 13, y = groundY(x, z); box(B, x, y + 0.8, z, 3, 0.15, 1.4, 0, PLANK); for (const [a, b] of [[-1.3, -0.6], [1.3, -0.6], [-1.3, 0.6], [1.3, 0.6]]) box(B, x + a, y, z + b, 0.15, 0.8, 0.15, 0, WOOD); colBox(x, z, 1.5, 0.7, 0, y, y + 0.95); }
}
function setEnclosureOpen(on) { if (!ENCL.doorM || ENCL.open === on) return; ENCL.open = on; ENCL.doorM.visible = !on; ENCL.lockM.visible = !on;
  if (on) removeCol(ENCL.doorCol); else ENCL.doorCol = colBox(ENCL.doorM.position.x, ENCL.doorM.position.z, 2.4, 0.3, 0, ENCL.doorM.position.y - 5, ENCL.doorM.position.y + 3); }
steps.push(['Руины, мосты и пещеры', () => {
  const ROCKC = C(0x6f655c), SULF = C(0xd8c25a);
  // ущелье хижин: валуны по склонам, у вершины серная корка
  for (let i = 0; i < 46; i++) { const t = rnd(), k = Math.min(RAVINE.length - 2, Math.floor(t * (RAVINE.length - 1))), f = t * (RAVINE.length - 1) - k;
    const [ax, ay] = RAVINE[k], [bx, by] = RAVINE[k + 1], du = bx - ax, dv = by - ay, l = Math.hypot(du, dv), side = rnd() < 0.5 ? -1 : 1, off = R(0.011, 0.022) * side;
    const u = ax + du * f - dv / l * off, v = ay + dv * f + du / l * off, x = u * S, z = v * S, y = groundY(x, z), sc = R(0.8, 2.6);
    blob(B, x, y + sc * 0.3, z, sc, t < 0.25 && rnd() < 0.6 ? SULF : ROCKC, 1.2, 0.8, 1.1, 0.45); colCirc(x, z, sc * 0.9, y - 1, y + sc); }
  // мосты там, где дороги пересекают реки
  for (const road of Roads) for (let i = 0; i < road.length - 1; i++) for (let r = 0; r < Rivers.length; r++) {
    const riv = Rivers[r];
    for (let j = 0; j < riv.length - 1; j++) {
      const X = intersect(road[i], road[i + 1], riv[j], riv[j + 1]); if (!X) continue;
      segDist(X[0], X[1], RiverP[r]); const t = SD.t;
      let dx = road[i + 1][0] - road[i][0], dy = road[i + 1][1] - road[i][1]; const l = Math.hypot(dx, dy); dx /= l; dy /= l;
      const halfLen = riverHW(t) * S * 1.6 + 6, a = [X[0] - dx * M(halfLen), X[1] - dy * M(halfLen)], b = [X[0] + dx * M(halfLen), X[1] + dy * M(halfLen)];
      const y = Math.max(hAt(...a), hAt(...b), riverSurface(r, t)) * MAXH + 0.5, x = X[0] * S, z = X[1] * S, rot = Math.atan2(dx, dy);
      box(B, x, y - 0.5, z, 5, 0.5, halfLen * 2, rot, PLANK); colBox(x, z, 2.5, halfLen, rot, y - 3, y);
      for (const s of [-2.4, 2.4]) { const p = tf(s, 0, 0, x, y, z, rot); box(B, p[0], p[1], p[2], 0.25, 1.1, halfLen * 2, rot, WOOD); colBox(p[0], p[2], 0.15, halfLen, rot, y, y + 1.1);
        for (let k = -2; k <= 2; k++) { const q = tf(s, 0, k * halfLen / 2.5, x, y - 8, z, rot); box(B, q[0], q[1], q[2], 0.5, 9.1, 0.5, rot, WOOD); } }
    }
  }
  // причал в бухте: от берега на запад, пока не станет глубоко
  { const pz = PIER[1] * S; const px = PIER_LAND * S; const py = SEA * MAXH + 1.1, L = 26;
    box(B, px - L / 2, py - 0.4, pz, L, 0.4, 4, 0, PLANK); colBox(px - L / 2, pz, L / 2, 2, 0, py - 3, py);
    for (let k = 0; k < 6; k++) for (const s_ of [-1.8, 1.8]) box(B, px - k * 5, py - 7, pz + s_, 0.4, 7.2, 0.4, 0, WOOD);
    ISLE.pierEnd = [px - L + 2, pz]; ISLE.pierY = py; }
  // пещеры
  const ROCK = C(0x7a746c);
  for (const c0 of [[HEAD.cx, HEAD.cy], [PUMA.cx, PUMA.cy], [0.22, 0.62], [0.78, 0.55], [0.36, 0.76], [0.70, 0.78], [0.28, 0.36]]) { // пещера Leopard-Man на мысу, логово Пумы, гроты
    const [u, v] = findLand(c0), x = u * S, z = v * S, y = groundY(x, z), open = R(0, 6.28);
    for (let i = 0; i < 9; i++) {
      const a = open + Math.PI + (i / 8 - 0.5) * (300 / 180) * Math.PI, sc = R(2.4, 3.2);
      const rx = x + Math.sin(a) * 5.5, rz = z + Math.cos(a) * 5.5;
      blob(B, rx, y + 1.2, rz, sc, ROCK, 1.2, 1.4, 1.2, 0.4); colCirc(rx, rz, sc * 0.95, y - 2, y + 4.5);
    }
    blob(B, x, y + 5.6, z, 6, ROCK, 1.1, 0.35, 1.1, 0.3); colCirc(x, z, 7, y + 4.6, y + 7.6);
    addChest(x - Math.sin(open) * 1.5, y, z - Math.cos(open) * 1.5, open);
  }
  for (const p of [[0.25, 0.56], [0.40, 0.80], [0.86, 0.46], [0.72, 0.30], [0.34, 0.30], [0.46, 0.60], [0.82, 0.62], [0.60, 0.52], [0.18, 0.44], [0.56, 0.86]]) { const [u, v] = findLand(p); addChest(u * S, groundY(u * S, v * S), v * S); }
  let best = [0.62, 0.8], bh = 0;
  for (let i = 0; i < 3000; i++) { const u = R(0.4, 0.65), v = R(0.6, 0.85), h = hAt(u, v); if (h > bh && slopeAt(u, v) < 0.8) { bh = h; best = [u, v]; } }
  addChest(best[0] * S, bh * MAXH, best[1] * S);
  // кристаллы топлива
  const cg = new THREE.OctahedronGeometry(0.6, 0); cg.scale(1, 1.6, 1);
  const cm = new THREE.MeshBasicMaterial({ color: 0x6ff3ff });
  let made = 0;
  for (let t = 0; t < 9000 && made < 70; t++) {
    const u = R(0.08, 0.92), v = R(0.08, 0.92); if (!dryLand(u, v)) continue;
    const special = Math.hypot(u - VOLC.cx, v - VOLC.cy) < 0.12 || ravineDist(u, v)[0] < 0.04; if (!special && rnd() < 0.6) continue;
    const m = new THREE.Mesh(cg, cm); m.position.set(u * S, hAt(u, v) * MAXH + 1.1, v * S); scene.add(m); crystals.push({ m, t: 0 }); made++;
  }
}]);
// ===== берега Noble's Isle: рифы, лагерь деда, обломки шлюпки, пар фумарол =====
const STEAM = [];
function coastPoint(u, v, du, dv) { for (let k = 0; k < 400; k++) { if (hAt(u, v) < SEA - 0.001) return [u - du * 3, v - dv * 3]; u += du; v += dv; } return [u, v]; }
steps.push(['Рифы и лагерь', () => {
  // коралловые рифы с трёх сторон (запад, север, восток), на юге вход в бухту
  const REEF = C(0x9c8a7a), foamP = [];
  for (let i = 0; i < 520; i++) { const a = i / 520 * Math.PI * 2, ai = -a; if (Math.abs(angD(ai, Math.PI / 2)) < 0.8) continue;
    const dx = Math.cos(a), dy = Math.sin(a); let k = 1.0; for (; k < 1.5; k += 0.01) { if (landMask(ISLE.cx + dx * ISLE.rx * k, ISLE.cy + dy * ISLE.ry * k) < 0.02) break; }
    const kk = k + 0.13 + 0.03 * Math.sin(a * 7), u = ISLE.cx + dx * ISLE.rx * kk, v = ISLE.cy + dy * ISLE.ry * kk; if (u < 0.01 || u > 0.99 || v < 0.01 || v > 0.99) continue;
    if (i % 2 === 0) { const sc = R(0.5, 1.6); blob(B, u * S, SEA * MAXH - 0.6 + sc * 0.3, v * S, sc, REEF.clone().multiplyScalar(R(0.8, 1.15)), 1.4, 0.5, 1.2, 0.5); }
    foamP.push([u * S, v * S, a]); }
  { const pos = [], idx = []; foamP.forEach(([x, z, a], i) => { const tx = -Math.sin(a) * 3.2, tz = Math.cos(a) * 3.2, nx = Math.cos(a) * 1.4, nz = Math.sin(a) * 1.4, y = SEA * MAXH + 0.08;
      pos.push(x - tx - nx, y, z - tz - nz, x + tx - nx, y, z + tz - nz, x + tx + nx, y, z + tz + nz, x - tx + nx, y, z - tz + nz); const b = i * 4; idx.push(b, b + 1, b + 2, b, b + 2, b + 3); });
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx);
    const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ color: 0xf4fbff, transparent: true, opacity: 0.55, depthWrite: false, side: THREE.DoubleSide })); scene.add(m); ISLE.foam = m; }
  // лагерь деда: палатка, кострище, ящики
  { const [u, v] = findLand([CAMPG.cx, CAMPG.cy]), x = u * S, z = v * S, y = groundY(x, z), rot = 0.6; CAMPG.x = x; CAMPG.z = z;
    const canvas_ = C(0x7f7a52), P_ = (a, b, c) => tf(a, b, c, x, y, z, rot);
    const t0 = P_(-2, 0, -2.6), t1 = P_(2, 0, -2.6), t2 = P_(2, 0, 2.6), t3 = P_(-2, 0, 2.6), r0 = P_(0, 2.4, -2.6), r1 = P_(0, 2.4, 2.6);
    B.quad(t3, r1, r0, t0, canvas_); B.quad(t1, r0, r1, t2, canvas_.clone().multiplyScalar(0.85)); B.tri(t0, r0, t1, canvas_.clone().multiplyScalar(0.7));
    colBox(x, z, 2, 2.6, rot, y, y + 2.4);
    const f = P_(0, 0, -6); for (let i = 0; i < 8; i++) { const a = i / 8 * 6.28; blob(B, f[0] + Math.cos(a) * 1.1, f[1] + 0.15, f[2] + Math.sin(a) * 1.1, 0.32, DSTONE); }
    box(B, f[0] - 0.4, f[1], f[2], 0.15, 0.15, 1.6, 0.7, WOOD); box(B, f[0] + 0.3, f[1], f[2] + 0.2, 0.15, 0.15, 1.5, -0.6, WOOD);
    CAMPG.fire = [f[0], f[1], f[2]];
    const c1 = P_(3.4, 0, 1); box(B, c1[0], c1[1], c1[2], 1.2, 0.9, 1.0, rot + 0.3, PLANK); colBox(c1[0], c1[2], 0.6, 0.5, rot + 0.3, y, y + 0.9);
    const c2 = P_(3.3, 0.9, 1.1); box(B, c2[0], c2[1], c2[2], 0.8, 0.6, 0.7, rot + 0.1, PLANK);
    const ch = P_(-3.2, 0, 0.5); addChest(ch[0], groundY(ch[0], ch[2]), ch[2], rot + Math.PI / 2); }
  // дикий берег: перевёрнутая шлюпка «Lady Vain»
  { const [u, v] = coastPoint(WILD.cx + 0.08, WILD.cy, -0.002, 0), x = u * S + 4, z = v * S, y = Math.max(groundY(x, z), SEA * MAXH) - 0.2; WILD.x = x; WILD.z = z;
    const hull = C(0x8a6a48), rot = 0.3;
    for (let i = -3; i <= 3; i++) { const w = 1.6 * Math.cos(i / 4.2 * 1.3); const p = tf(0, 0, i * 0.8, x, y, z, rot); box(B, p[0], p[1], p[2], w * 2, 0.9 * Math.cos(i / 4.2), 0.82, rot, hull.clone().multiplyScalar(0.9 + 0.05 * (i & 1))); }
    colBox(x, z, 1.6, 2.8, rot, y, y + 1);
    for (let i = 0; i < 5; i++) { const p = tf(R(-4, 4), 0, R(-5, 5), x, y, z, rot); box(B, p[0], groundY(p[0], p[2]) - 0.05, p[2], R(1.5, 3), 0.12, 0.25, R(0, 3), PLANK); } }
  // пар: фумаролы у вершины, голова ущелья, горячий ручей
  const vents = [[0.60, 0.775], [0.585, 0.765], [0.61, 0.79], [0.55, 0.745], [0.53, 0.70], [0.505, 0.715], [0.635, 0.735], [0.665, 0.745], [0.71, 0.66], [0.735, 0.56]];
  const SUL = C(0xd9c55a); for (const [u, v] of vents) { const x = u * S, z = v * S, y = groundY(x, z); for (let i = 0; i < 4; i++) blob(B, x + R(-3, 3), y - 0.2, z + R(-3, 3), R(0.6, 1.4), SUL.clone().multiplyScalar(R(0.85, 1.1)), 1.3, 0.35, 1.3, 0.5); STEAM.push({ x, y, z }); }
}]);
const STEAMP = { list: [], tex: null };
function updateIsle(dt) {
  if (!STEAMP.tex) { const c = document.createElement('canvas'); c.width = c.height = 64; const g = c.getContext('2d'), gr = g.createRadialGradient(32, 32, 2, 32, 32, 30); gr.addColorStop(0, 'rgba(255,255,255,0.85)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 64, 64); STEAMP.tex = new THREE.CanvasTexture(c);
    for (const v of STEAM) for (let i = 0; i < 5; i++) { const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: STEAMP.tex, transparent: true, depthWrite: false, color: 0xf2f2ee })); sp.userData = { v, t: i / 5 }; scene.add(sp); STEAMP.list.push(sp); } }
  const vis = !P.indoors && !PV.on;
  for (const sp of STEAMP.list) { const d = sp.userData; sp.visible = vis; if (!vis) continue; d.t += dt * 0.12; if (d.t > 1) d.t -= 1;
    const t = d.t, s = 3 + t * 11; sp.position.set(d.v.x + Math.sin(t * 5 + d.v.x) * 1.5 + t * 6, d.v.y + 1 + t * 22, d.v.z + t * 3); sp.scale.set(s, s, 1); sp.material.opacity = 0.55 * Math.sin(Math.PI * t); }
  if (ISLE.foam) ISLE.foam.material.opacity = 0.42 + 0.18 * Math.sin(performance.now() / 700);
}
function intersect(p1, p2, p3, p4) {
  const rx = p2[0] - p1[0], ry = p2[1] - p1[1], sx = p4[0] - p3[0], sy = p4[1] - p3[1], den = rx * sy - ry * sx;
  if (Math.abs(den) < 1e-9) return null; const qx = p3[0] - p1[0], qy = p3[1] - p1[1];
  const t = (qx * sy - qy * sx) / den, u = (qx * ry - qy * rx) / den; if (t < 0 || t > 1 || u < 0 || u > 1) return null;
  return [p1[0] + rx * t, p1[1] + ry * t];
}
function dryLand(u, v) { const h = hAt(u, v); if (h < SEA + 0.006) return false; if (ellDist(u, v, LakeR) < 1.15) return false; const rd = riverDist(u, v); return !(rd.d < rd.hw * 1.6); }
function findLand(p) { for (let i = 0; i < 200; i++) { const q = i ? [p[0] + R(-1, 1) * M(4 + i * 2), p[1] + R(-1, 1) * M(4 + i * 2)] : p; if (dryLand(q[0], q[1]) && slopeAt(q[0], q[1]) < 0.6) return q; } return p; }

// ---------- растительность (InstancedMesh по чанкам) ----------
function geoFromBatch(fn) { const b = new Batch(); fn(b); const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(b.p, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(b.c, 3)); g.computeVertexNormals(); return g; }
steps.push(['Деревья', () => {
  const kinds = [
    geoFromBatch(b => { cyl(b, 0, 0, 0, 0.35, 0.22, 2, 6, C(0x6b4a2e)); cyl(b, 0, 1.4, 0, 2.2, 0, 3.4, 7, C(0x2f6e45), false); cyl(b, 0, 3.1, 0, 1.7, 0, 3.3, 7, C(0x357a4c), false); cyl(b, 0, 4.7, 0, 1.2, 0, 3.2, 7, C(0x3c8452), false); }),
    geoFromBatch(b => { cyl(b, 0, 0, 0, 0.35, 0.25, 3.4, 6, C(0x6b4a2e)); blob(b, 0, 4.2, 0, 2.3, C(0x5c9e34)); blob(b, 1.3, 3.6, 0.4, 1.6, C(0x67a83a)); blob(b, -1.1, 3.7, -0.6, 1.7, C(0x56962f)); blob(b, 0.2, 5.3, -0.3, 1.5, C(0x72b343)); }),
    geoFromBatch(b => { blob(b, 0, 0.5, 0, 0.9, C(0x4c8a2c)); blob(b, 0.6, 0.4, 0.2, 0.6, C(0x5a9a34)); }),
    geoFromBatch(b => { blob(b, 0, 0.3, 0, 1, C(0x8d877e), 1.3, 0.7, 1, 0.45); }),
    geoFromBatch(b => { cyl(b, 0, 0, 0, 0.45, 0.3, 4.2, 7, C(0x5b4a36)); blob(b, 0, 5.6, 0, 2.9, C(0x2f6a2a)); blob(b, 1.8, 4.8, 0.6, 2.1, C(0x3b7a30)); blob(b, -1.6, 5.0, -0.8, 2.2, C(0x295f25)); blob(b, 0.3, 7.0, -0.4, 1.9, C(0x41832f)); }), // дерево джунглей
    geoFromBatch(b => { // пальма: изогнутый ствол, веер листьев
      let px = 0, py = 0; const N = 7; for (let i = 0; i < N; i++) { const t = i / N, nx = Math.pow(t + 1 / N, 2) * 1.8, ny = (i + 1) * 1.15; const sx = nx - px, r0 = 0.3 - t * 0.12;
        for (let k = 0; k < 6; k++) { const a0 = k / 6 * 6.28, a1 = (k + 1) / 6 * 6.28; const p0 = [px + Math.cos(a0) * r0, py, Math.sin(a0) * r0], p1 = [px + Math.cos(a1) * r0, py, Math.sin(a1) * r0], q0 = [nx + Math.cos(a0) * (r0 - 0.02), ny, Math.sin(a0) * (r0 - 0.02)], q1 = [nx + Math.cos(a1) * (r0 - 0.02), ny, Math.sin(a1) * (r0 - 0.02)]; b.quad(p0, q0, q1, p1, C(k & 1 ? 0x8a7454 : 0x7a6646)); }
        px = nx; py = ny; }
      for (let k = 0; k < 8; k++) { const a = k / 8 * 6.28 + 0.2, ca = Math.cos(a), sa = Math.sin(a), L = 3.6, col = C(k & 1 ? 0x4f8f2c : 0x3f7d24);
        const p0 = [px, py, 0], m1 = [px + ca * L * 0.5 - sa * 0.6, py + 0.6, sa * L * 0.5 + ca * 0.6], m2 = [px + ca * L * 0.5 + sa * 0.6, py + 0.6, sa * L * 0.5 - ca * 0.6], tip = [px + ca * L, py - 1.1, sa * L];
        b.tri(p0, m1, m2, col); b.tri(m1, tip, m2, col.clone().multiplyScalar(0.9)); b.tri(p0, m2, m1, col); b.tri(m1, m2, tip, col); }
      blob(b, px, py - 0.3, 0, 0.45, C(0x6b5a2a)); }),
    geoFromBatch(b => { for (let i = 0; i < 11; i++) { const a = i * 2.4, r = 0.25 + (i % 4) * 0.22, x = Math.cos(a) * r, z = Math.sin(a) * r, h = 3 + (i * 37 % 10) / 10 * 2.6, lean = ((i * 13) % 7 - 3) * 0.06; // тростник
      const col = C(i & 1 ? 0xa3a55a : 0x8d9a4a); for (let k = 0; k < 4; k++) { const a0 = k / 4 * 6.28, a1 = (k + 1) / 4 * 6.28; b.quad([x + Math.cos(a0) * 0.05, 0, z + Math.sin(a0) * 0.05], [x + lean * h + Math.cos(a0) * 0.03, h, z + Math.sin(a0) * 0.03], [x + lean * h + Math.cos(a1) * 0.03, h, z + Math.sin(a1) * 0.03], [x + Math.cos(a1) * 0.05, 0, z + Math.sin(a1) * 0.05], col); }
      const ly = h * 0.6; b.tri([x, ly, z], [x + 0.9, ly + 0.5, z + 0.2], [x + 0.1, ly + 0.15, z], C(0x7d9a3f)); b.tri([x, ly + 0.4, z], [x - 0.8, ly + 0.9, z - 0.3], [x - 0.1, ly + 0.55, z], C(0x7d9a3f)); } }),
  ];
  const mat = new THREE.MeshLambertMaterial({ vertexColors: true });
  const CH = 150, nc = Math.ceil(S / CH); const buckets = new Map();
  const cell = 6, n = Math.floor(S / cell); seedR = 777;
  const m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), sc = new THREE.Vector3(), pos = new THREE.Vector3();
  for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) {
    const u = (i + rnd()) / n, v = (j + rnd()) / n, h = hAt(u, v);
    if (h < SEA + 0.007) continue; const s = slopeAt(u, v); if (s > 0.9) continue;
    if (ellDist(u, v, LakeR) < 1.18) continue; if (boxMask(u, v, City, 0.12) > 0.01) continue;
    if (Math.hypot(u - Castle[0], v - Castle[1]) < 0.03 * KM) continue;
    if (Villages.some(([x, y]) => Math.hypot(u - x, v - y) < 0.022 * KM)) continue;
    if (Math.hypot(u - Plateau.cx, v - Plateau.cy) < 0.03) continue;
    if (roadDist(u, v) < RHW * 2.2) continue; const rd = riverDist(u, v); if (rd.d < rd.hw * 1.7) continue;
    if (ellDist(u, v, Ruins) < 0.4) continue;
    if (Math.hypot(u * S - HILL.x, v * S - HILL.z) < 52) continue; // на горке с бункером без деревьев
    if (Math.max(Math.abs(u - ENCL.cx), Math.abs(v - ENCL.cy)) < 0.026) continue; // внутри ограды и у стен пусто
    const isl = inland(u, v), vd = Math.hypot(u - VOLC.cx, (v - VOLC.cy) * 1.15) / VOLC.R, canes = canesW(u, v);
    const jungle = (0.55 + 0.45 * fbm(u * 25, v * 25, 3, 99)) * ss(0.02, 0.12, isl) * ss(0.55, 0.85, vd) * (1 - canes), coast = ss(0.2, 0.04, isl);
    const fd = ellDist(u, v, Forest), dense = ss(1.15, 0.7, fd);
    let pTree = jungle * (0.32 + dense * 0.3) + coast * 0.14 + ss(1, 0.6, vd) * 0.02;
    const roll = rnd(); let kind = -1, scale = 1;
    if (canes > 0.3 && roll < canes * 0.55) { kind = 6; scale = 0.8 + rnd() * 0.6; }
    else if (roll < pTree) { const palm = coast * 0.8 + (rnd() < 0.18 ? 0.5 : 0); kind = rnd() < palm ? 5 : rnd() < 0.55 ? 4 : 1; scale = kind === 5 ? 0.8 + rnd() * 0.5 : 0.75 + rnd() * 0.75; }
    else if (roll < pTree + 0.07 + jungle * 0.12) { kind = 2; scale = 0.8 + rnd() * 1.1; }
    else if (roll < pTree + 0.08 + jungle * 0.12 + 0.01 + ss(0.4, 0.8, s) * 0.05 + ss(1, 0.4, vd) * 0.06) { kind = 3; scale = 0.5 + rnd() * rnd() * 2.5; }
    if (kind < 0) continue;
    const x = u * S, z = v * S, y = h * MAXH - (kind === 3 ? 0.35 : 0.25) - Math.min(1.2, s * 0.9);
    const key = kind * 10000 + Math.floor(x / CH) * 100 + Math.floor(z / CH);
    if (!buckets.has(key)) buckets.set(key, []);
    pos.set(x, y, z); e.set(0, rnd() * 6.28, 0); q.setFromEuler(e); sc.set(scale, scale, scale);
    buckets.get(key).push(m4.compose(pos, q, sc).clone());
    if (kind !== 2 && kind !== 6) { if (kind === 3) colCirc(x, z, 1.0 * scale, y - 1, y + 0.9 * scale); else colCirc(x, z, (kind === 4 ? 0.5 : 0.4) * scale, y, y + 7 * scale); }
  }
  let count = 0;
  for (const [key, list] of buckets) {
    const kind = Math.floor(key / 10000); const im = new THREE.InstancedMesh(kinds[kind], mat, list.length);
    list.forEach((m, i) => im.setMatrixAt(i, m)); im.instanceMatrix.needsUpdate = true;
    im.geometry.computeBoundingSphere(); // для отсечения — общая сфера чанка
    const cx = (Math.floor((key % 10000) / 100) + 0.5) * CH, cz = ((key % 100) + 0.5) * CH;
    im.frustumCulled = false; im.userData.c = new THREE.Vector3(cx, 0, cz); im.userData.kind = kind; im.userData.list = list;
    scene.add(im); chunkMeshes.push(im); count += list.length;
  }
  console.log('растительность', count);
}]);
const chunkMeshes = [];
// ёлки из модели пользователя: рядом с героем — красивая модель, вдали — простые конусы
const PINE_LOD = 110, PINE_MAX = 900; let pineParts = null, pineLodAt = null;
(async () => {
  try {
    await null; await whenWorld(); const g = await loadGLB('pine.txt');
    const root = fitModel(g.scene, 8.2, 'y', true); root.updateMatrixWorld(true);
    pineParts = [];
    root.traverse(o => { if (!o.isMesh) return;
      const geo = o.geometry.clone(); geo.applyMatrix4(o.matrixWorld);
      const mat = o.material; mat.side = THREE.DoubleSide; if (mat.transparent) { mat.transparent = false; mat.alphaTest = 0.4; }
      const im = new THREE.InstancedMesh(geo, mat, PINE_MAX); im.count = 0; im.frustumCulled = false; scene.add(im); pineParts.push(im); });
    pineLodAt = null;
  } catch (e) { console.warn('ёлка не загрузилась', e); }
})();
const protos = {};
(async () => { // хижины и заборы деревень
  await null; await whenWorld();
  try {
    const hut = fitModel((await loadGLB('hut.txt')).scene, 4.96 * HUT_K, 'y', true); protos.hut = hut;
    hut.traverse(o => { if (o.isMesh) { o.material.side = THREE.DoubleSide; if (o.material.transparent) { o.material.transparent = false; o.material.alphaTest = 0.4; } } });
    for (const yd of yards) { const h = hut.clone(); h.position.set(yd.x, yd.y - 0.15, yd.z); h.rotation.y = yd.rot; scene.add(h); yd.hutObj = h; } if (typeof decorHome === 'function') decorHome();
  } catch (e) { console.warn('хижина не загрузилась', e); }
  try {
    const root = fitModel((await loadGLB('fence.txt')).scene, FENCE_L + 0.04, 'x', true); root.updateMatrixWorld(true); protos.fence = root; restoreBuilt();
    const segs = yards.flatMap(y => y.segs), m = new THREE.Matrix4(), q = new THREE.Quaternion(), up = new THREE.Vector3(0, 1, 0), one = new THREE.Vector3(1, 1, 1), ps = new THREE.Vector3(), eu = new THREE.Euler();
    root.traverse(o => { if (!o.isMesh) return;
      const geo = o.geometry.clone(); geo.applyMatrix4(o.matrixWorld); o.material.side = THREE.DoubleSide;
      const im = new THREE.InstancedMesh(geo, o.material, segs.length); im.frustumCulled = false;
      segs.forEach((sg, i) => im.setMatrixAt(i, m.compose(ps.set(sg.x, sg.y, sg.z), q.setFromEuler(eu.set(0, sg.a, sg.tilt, 'YXZ')), one)));
      scene.add(im); });
  } catch (e) { console.warn('забор не загрузился', e); }
})();
const _m4 = new THREE.Matrix4(), _zero = new THREE.Matrix4().makeScale(0, 0, 0), _pp = new THREE.Vector3();
function updatePineLOD(p) {
  if (!pineParts) return;
  if (pineLodAt && Math.hypot(pineLodAt.x - p.x, pineLodAt.z - p.z) < 12) return;
  pineLodAt = { x: p.x, z: p.z }; let n = 0;
  for (const im of chunkMeshes) {
    if (im.userData.kind !== 0) continue;
    const c = im.userData.c; const near = Math.hypot(c.x - p.x, c.z - p.z) < PINE_LOD + 110; let changed = false;
    im.userData.list.forEach((m, i) => {
      _pp.setFromMatrixPosition(m);
      const close = near && n < PINE_MAX && Math.hypot(_pp.x - p.x, _pp.z - p.z) < PINE_LOD;
      if (close) { for (const part of pineParts) part.setMatrixAt(n, m); n++; }
      if (close !== !!(im.userData.hid && im.userData.hid[i])) { (im.userData.hid = im.userData.hid || [])[i] = close; im.setMatrixAt(i, close ? _zero : m); changed = true; }
    });
    if (changed) im.instanceMatrix.needsUpdate = true;
  }
  for (const part of pineParts) { part.count = n; part.instanceMatrix.needsUpdate = true; }
}
steps.push(['Облака', () => {
  const cb = new Batch(); seedR = 99;
  for (let i = 0; i < 26; i++) { const x = R(-200, S + 200), z = R(-200, S + 200), y = R(330, 420); for (let k = 0; k < 4; k++) blob(cb, x + R(-25, 25), y + R(-4, 4), z + R(-12, 12), R(12, 22), C(0xffffff), 1.4, 0.45, 1, 0.3); }
  const clouds = cb.mesh(new THREE.MeshLambertMaterial({ vertexColors: true, emissive: 0x9aa6b4, fog: false })); scene.add(clouds); window.cloudsMesh = clouds;
  scene.add(B.mesh(statMat));
}]);

// ================= герой =================
const hero = new THREE.Group(); scene.add(hero);
const body = new THREE.Group(); hero.add(body);
const L = c => new THREE.MeshLambertMaterial({ color: c });
function part(geo, mat, x, y, z, parent = body) { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); parent.add(m); return m; }
part(new THREE.CylinderGeometry(0.3, 0.38, 0.75, 10), L(0x2e6fb8), 0, 1.05, 0);
part(new THREE.SphereGeometry(0.23, 14, 10), L(0xf2c9a0), 0, 1.66, 0);
part(new THREE.SphereGeometry(0.25, 12, 8, 0, Math.PI * 2, 0, Math.PI / 2), L(0xd9b45a), 0, 1.7, -0.02);
const hood = part(new THREE.ConeGeometry(0.2, 0.5, 8), L(0x2e6fb8), 0, 1.95, -0.15); hood.rotation.x = -0.6;
part(new THREE.BoxGeometry(0.55, 0.08, 0.4), L(0x5a3a1c), 0, 0.72, 0);
const legL = new THREE.Group(), legR = new THREE.Group(); legL.position.set(-0.13, 0.72, 0); legR.position.set(0.13, 0.72, 0); body.add(legL, legR);
for (const lg of [legL, legR]) part(new THREE.CylinderGeometry(0.09, 0.1, 0.7, 8), L(0x4a3320), 0, -0.36, 0, lg);
const armL = new THREE.Group(), armR = new THREE.Group(); armL.position.set(-0.38, 1.35, 0); armR.position.set(0.38, 1.35, 0); body.add(armL, armR);
for (const a of [armL, armR]) part(new THREE.CylinderGeometry(0.07, 0.08, 0.62, 8), L(0x2e6fb8), 0, -0.3, 0, a);
const jetpack = part(new THREE.BoxGeometry(0.42, 0.52, 0.22), L(0x7b828c), 0, 1.1, -0.33); // джетпак
const flame = part(new THREE.ConeGeometry(0.12, 0.7, 8), new THREE.MeshBasicMaterial({ color: 0xffa020 }), 0, 0.55, -0.33); flame.rotation.x = Math.PI; flame.visible = false;
const flame2 = flame.clone(); body.add(flame2);
const glider = new THREE.Group(); body.add(glider); glider.visible = false;
{ const gm = new THREE.Mesh(new THREE.CylinderGeometry(1.5, 1.5, 0.1, 3, 1), L(0xc9452f)); gm.scale.set(1, 1, 0.55); gm.rotation.y = Math.PI / 2; gm.position.y = 2.45; glider.add(gm);
  for (const s of [-1, 1]) { const st = part(new THREE.CylinderGeometry(0.02, 0.02, 1.0, 4), L(0x5a3a1c), s * 0.5, 1.95, 0, glider); st.rotation.z = s * 0.5; } }

// модель планера из файла (параплан пользователя); пока грузится — простое крыло
(async () => {
  try {
    const [buf, img] = await Promise.all([fetch('glider.txt').then(r => r.text()).then(t => { const b = atob(t.trim()), u = new Uint8Array(b.length); for (let i = 0; i < b.length; i++) u[i] = b.charCodeAt(i); return u.buffer; }), fetch('glider.jpg').then(r => r.blob())]);
    const hl = new DataView(buf).getUint32(0, true), groups = JSON.parse(new TextDecoder().decode(new Uint8Array(buf, 4, hl))), base = 4 + hl;
    const im = new Image(); im.src = URL.createObjectURL(img); await im.decode();
    const tex = new THREE.Texture(im); tex.needsUpdate = true; tex.anisotropy = 4;
    const model = new THREE.Group();
    const colors = { 'Material.004': 0x5a2a22, 'Material.005': 0x8a5a34 };
    for (const g of groups) {
      const geo = new THREE.BufferGeometry();
      geo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(buf, base + g.pos, g.verts * 3), 3));
      if (g.uv !== undefined) geo.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(buf, base + g.uv, g.verts * 2), 2));
      const ix = g.idx32 ? new Uint32Array(buf, base + g.idx, g.tris * 3) : new Uint16Array(buf, base + g.idx, g.tris * 3);
      geo.setIndex(new THREE.BufferAttribute(ix, 1)); geo.computeVertexNormals();
      const mat = g.uv !== undefined ? new THREE.MeshLambertMaterial({ map: tex, side: THREE.DoubleSide }) : new THREE.MeshLambertMaterial({ color: colors[g.name] || 0x7a5030 });
      model.add(new THREE.Mesh(geo, mat));
    }
    model.scale.setScalar(0.65); model.position.y = 0.23; // низ рамы = ручки
    glider.position.set(0, 2.45, 0);
    while (glider.children.length) glider.remove(glider.children[0]);
    glider.add(model);
  } catch (e) { console.warn('планер не загрузился', e); }
})();

// кристаллы топлива из файла пользователя
(async () => {
  try {
    await null; await whenWorld(); const g = await loadGLB('crystal.txt'); const proto = fitModel(g.scene, 1.4, 'y');
    for (const c of crystals) { const k = proto.clone(); k.position.y = -1.1; c.m.add(k); c.m.material = c.m.material.clone(); c.m.material.visible = false; }
  } catch (e) { console.warn('кристалл не загрузился', e); }
})();
// модель героя из файла (персонаж со скелетом Mixamo); пока грузится — простой человечек
let jetModel = null; let heroModel = null, mixer = null, bones = {}, worldReady = false;
const whenWorld = () => new Promise(r => { const t = () => worldReady ? r() : setTimeout(t, 200); t(); });
const HERO_H = 2.3; // рост героя, м
function lambertize(o) {
  const conv = x => { for (const k of ['map', 'emissiveMap']) if (x[k]) x[k].encoding = THREE.LinearEncoding;
    return new THREE.MeshLambertMaterial({ map: x.map, color: x.color, emissive: x.emissive, emissiveMap: x.emissiveMap, emissiveIntensity: x.emissiveIntensity || 1, transparent: x.transparent, opacity: x.opacity, alphaTest: x.alphaTest, side: x.side, skinning: !!o.isSkinnedMesh }); };
  o.material = Array.isArray(o.material) ? o.material.map(conv) : conv(o.material);
}
async function loadGLB(file) {
  const buf = await fetch(file).then(r => r.text()).then(t => b64buf(t));
  return new Promise((ok, err) => new THREE.GLTFLoader().parse(buf, '', ok, err));
}
// уложить модель: центр по X/Z, низ на 0, заданный размер по оси
function unskin(obj) { // скелет у статичных моделей не нужен: заменяем SkinnedMesh на обычный Mesh
  const list = []; obj.traverse(o => { if (o.isSkinnedMesh) list.push(o); });
  for (const o of list) { const m = new THREE.Mesh(o.geometry, o.material); m.position.copy(o.position); m.quaternion.copy(o.quaternion); m.scale.copy(o.scale); o.parent.add(m); o.parent.remove(o); }
}
function tightBox(obj) { // точные границы по вершинам (setFromObject в r128 даёт раздутую рамку у повёрнутых узлов)
  const b = new THREE.Box3(), v = new THREE.Vector3();
  obj.traverse(o => { if (!o.isMesh) return; const p = o.geometry.attributes.position; for (let i = 0; i < p.count; i++) b.expandByPoint(v.fromBufferAttribute(p, i).applyMatrix4(o.matrixWorld)); });
  return b;
}
function fitModel(obj, size, axis = 'y', tight = false) {
  unskin(obj); obj.updateMatrixWorld(true);
  const b = tight ? tightBox(obj) : new THREE.Box3().setFromObject(obj), d = b.max[axis] - b.min[axis] || 1, k = size / d;
  obj.scale.multiplyScalar(k); const c = b.getCenter(new THREE.Vector3());
  obj.position.set(-c.x * k, -b.min.y * k, -c.z * k); obj.traverse(o => { if (o.isMesh) { o.frustumCulled = false; lambertize(o); } });
  const g = new THREE.Group(); g.add(obj); return g;
}
var b64buf = t => { const b = atob(t.trim()), u = new Uint8Array(b.length); for (let i = 0; i < b.length; i++) u[i] = b.charCodeAt(i); return u.buffer; };
(async () => {
  try {
    if (!THREE.GLTFLoader) return;
    const gltf = await loadGLB('hero.txt');
    const m = gltf.scene;
    m.updateMatrixWorld(true);
    const full = new THREE.Box3().setFromObject(m), fullH = full.max.y - full.min.y;
    const flat = [];
    m.traverse(o => { if (o.isMesh) {
      o.frustumCulled = false;
      lambertize(o);
      const b = new THREE.Box3().setFromObject(o); if (b.max.y - b.min.y < fullH * 0.02) flat.push(o); // плоская подставка под ногами
    } if (o.isBone) { const k = o.name.replace(/^mixamorig:?/, '').replace(/_\d+$/, ''); bones[k] = o; o.userData.rest = o.quaternion.clone(); } });
    flat.forEach(o => o.visible = false);
    m.updateMatrixWorld(true);
    const bb = new THREE.Box3(); m.traverse(o => { if (o.isMesh && o.visible) bb.expandByObject(o); });
    const h = bb.max.y - bb.min.y || 1, k = HERO_H / h;
    m.scale.multiplyScalar(k); m.position.y = -bb.min.y * k;
    const holder = new THREE.Group(); holder.add(m); body.add(holder);
    if (gltf.animations.length) { mixer = new THREE.AnimationMixer(m); mixer.clipAction(gltf.animations[0]).play(); }
    for (const c of [...body.children]) if (c !== glider && c !== flame && c !== flame2 && c !== holder && c !== backMount && c !== packMesh) c.visible = false;
    heroModel = holder;
    // джетпак на спину
    try {
      const jg = await loadGLB('jetpack.txt'); const jp = fitModel(jg.scene, 0.8, 'x');
      jp.position.set(0, HERO_H * 0.56, -0.3); body.add(jp); jetModel = jp;
      flame.position.set(-0.16, HERO_H * 0.56, -0.32); flame2.position.set(0.16, HERO_H * 0.56, -0.32);
    } catch (e) { console.warn('джетпак не загрузился', e); }
  } catch (e) { console.warn('персонаж не загрузился', e); }
})();
const _q = new THREE.Quaternion(), _q2 = new THREE.Quaternion(), _ax = new THREE.Vector3();
// повернуть кость на угол вокруг оси, заданной в пространстве героя (x — вправо, y — вверх, z — вперёд)
function rotBone(b, axis, ang) {
  if (!b || !ang) return;
  _ax.copy(axis).applyQuaternion(hero.quaternion);
  b.parent.getWorldQuaternion(_q2); _ax.applyQuaternion(_q2.invert());
  _q.setFromAxisAngle(_ax.normalize(), ang); b.quaternion.premultiply(_q); b.updateMatrixWorld(true);
}
const _v1 = new THREE.Vector3(), _v2 = new THREE.Vector3();
const AX = new THREE.Vector3(1, 0, 0), AZ = new THREE.Vector3(0, 0, 1);
const _hq = new THREE.Quaternion(), _wa = new THREE.Vector3(), _wb = new THREE.Vector3();
// выпрямить кость в плоскости «вперёд-вверх» героя: направление from→to тянем к целевому (ty, tz)
function straighten(b, from, to, ty, tz) {
  if (!b || !from || !to) return;
  from.getWorldPosition(_wa); to.getWorldPosition(_wb); _wb.sub(_wa).applyQuaternion(_hq.copy(hero.quaternion).invert());
  const ang = Math.atan2(_wb.y * tz - _wb.z * ty, _wb.y * ty + _wb.z * tz); rotBone(b, AX, ang);
}
const _dv = new THREE.Vector3(), _tv = new THREE.Vector3(), _cx = new THREE.Vector3();
function heroDir(from, to, out) { from.getWorldPosition(_wa); to.getWorldPosition(out); return out.sub(_wa).applyQuaternion(_hq.copy(hero.quaternion).invert()).normalize(); }
function alignBone(b, from, to, tx, ty, tz) { // повернуть кость так, чтобы направление from→to (в осях героя) стало (tx,ty,tz)
  if (!b || !from || !to) return; heroDir(from, to, _dv); _tv.set(tx, ty, tz).normalize();
  _cx.crossVectors(_dv, _tv); const ang = Math.atan2(_cx.length(), _dv.dot(_tv)); if (ang > 1e-4) rotBone(b, _cx.normalize(), ang);
}
function standStraight() { // поза модели перекошена (вес на одну ногу, наклон корпуса) — ставим ровно и симметрично
  const B = bones; if (!B.Hips) return;
  let sx = Math.sign(heroDir(B.LeftUpLeg, B.RightUpLeg, _dv).x) || -1;
  alignBone(B.Hips, B.LeftUpLeg, B.RightUpLeg, sx, 0, 0); // таз ровно поперёк
  for (let i = 0; i < 2; i++) alignBone(B.Spine, B.Hips, B.Head, 0, 1, 0); // голова над тазом
  sx = Math.sign(heroDir(B.LeftArm, B.RightArm, _dv).x) || -1;
  alignBone(B.Spine2, B.LeftArm, B.RightArm, sx, 0, 0); // плечи ровно
  for (let i = 0; i < 2; i++) alignBone(B.Spine, B.Hips, B.Head, 0, 1, 0);
  for (const s of ['Left', 'Right']) {
    const up = B[s + 'UpLeg'], kn = B[s + 'Leg'], ft = B[s + 'Foot']; if (!up || !kn || !ft) continue;
    up.getWorldPosition(_wa); _wb.copy(_wa); B.Hips.getWorldPosition(_wa); const side = Math.sign(_wb.sub(_wa).applyQuaternion(_hq.copy(hero.quaternion).invert()).x);
    heroDir(up, kn, _wb); alignBone(kn, kn, ft, _wb.x, _wb.y, _wb.z); // колено выпрямлено
    alignBone(up, up, ft, side * 0.06, -1, 0); // нога прямо вниз, чуть врозь
  }
}
function limbSide(b) { b.getWorldPosition(_wb); bones.Hips.getWorldPosition(_wa); return Math.sign(_wb.sub(_wa).applyQuaternion(_hq.copy(hero.quaternion).invert()).x) || 1; }
function armPose(s, ux, uy, uz, fx, fy, fz) { // плечо и предплечье по направлениям в осях героя (x наружу от тела)
  const B = bones, a = B[s + 'Arm'], f = B[s + 'ForeArm'], h = B[s + 'Hand']; if (!a || !f || !h) return; const sd = limbSide(a);
  alignBone(a, a, f, ux * sd, uy, uz); alignBone(f, f, h, fx * sd, fy, fz);
}
function bothArms(...v) { armPose('Left', ...v); armPose('Right', ...v); }
let pickT = 0; // наклон, когда берёшь или ставишь вещь
function sitPose() { // сидит на байке, руки на руле
  const B = bones;
  for (const s of ['Left', 'Right']) { const up = B[s + 'UpLeg'], kn = B[s + 'Leg'], ft = B[s + 'Foot']; if (!up || !kn || !ft) continue; const sd = limbSide(up);
    alignBone(up, up, kn, sd * 0.2, -0.12, 1); alignBone(kn, kn, ft, sd * 0.05, -1, 0.3); }
  rotBone(B.Spine, AX, 0.22);
  bothArms(0.28, -0.3, 0.9, 0.08, -0.15, 1);
  heroModel.updateMatrixWorld(true); B.Hips.getWorldPosition(_wa);
  heroModel.position.y = SEAT + 0.1 - (_wa.y - hero.position.y - heroModel.position.y); // таз на сиденье
}
// --- оружие в руках: двухзвенная IK для рук ---
const _ikS = new THREE.Vector3(), _ikE = new THREE.Vector3(), _ikH = new THREE.Vector3(), _ikD = new THREE.Vector3(), _ikP = new THREE.Vector3(), _ikT = new THREE.Vector3();
const _iq = new THREE.Quaternion(), _iq2 = new THREE.Quaternion(), _iq3 = new THREE.Quaternion();
function worldTurn(b, from, to) { // повернуть кость в мире так, чтобы направление from стало to
  _iq.setFromUnitVectors(from.normalize(), to.normalize()); b.getWorldQuaternion(_iq2); b.parent.getWorldQuaternion(_iq3);
  b.quaternion.copy(_iq3.invert().multiply(_iq).multiply(_iq2)); b.updateMatrixWorld(true);
}
function armIK(s, target, pole) {
  const a = bones[s + 'Arm'], f = bones[s + 'ForeArm'], h = bones[s + 'Hand']; if (!a || !f || !h) return;
  a.getWorldPosition(_ikS); f.getWorldPosition(_ikE); h.getWorldPosition(_ikH);
  const l1 = _ikS.distanceTo(_ikE), l2 = _ikE.distanceTo(_ikH);
  _ikD.subVectors(target, _ikS); const d = Math.min(Math.max(_ikD.length(), 0.05), (l1 + l2) * 0.999); _ikD.normalize();
  const ca = (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), sa = Math.sqrt(Math.max(0, 1 - ca * ca));
  _ikP.copy(pole).addScaledVector(_ikD, -pole.dot(_ikD)).normalize();
  _ikT.copy(_ikS).addScaledVector(_ikD, l1 * ca).addScaledVector(_ikP, l1 * sa); // где должен быть локоть
  worldTurn(a, _ikE.sub(_ikS), _ikT.clone().sub(_ikS));
  f.getWorldPosition(_ikE); h.getWorldPosition(_ikH);
  worldTurn(f, _ikH.sub(_ikE), _ikD.copy(target).sub(_ikE));
}
// точки моделей оружия (в метрах, ствол вдоль +z): приклад, рукоятка, цевье
const GRIP = { pistol: { grip: [0, 0.1, -0.11], fore: [-0.03, 0.06, -0.08], muzzle: [0, 0.2, 0.2] }, ak: { butt: [0, 0.3, -0.54], grip: [0, 0.2, -0.13], fore: [0, 0.33, 0.18], muzzle: [0, 0.37, 0.58] } };
const _gF = new THREE.Vector3(), _gU = new THREE.Vector3(), _gR = new THREE.Vector3(), _gM = new THREE.Matrix4(), _gA = new THREE.Vector3(), _gB = new THREE.Vector3();
function gunPose() {
  if (P.weapon.k === 'sword') return swordPose(); if (P.weapon.k === 'bow') return bowPose();
  const B = bones, k = P.weapon.k, G = GRIP[k]; if (!B.RightArm || !B.LeftArm || !G) return;
  heroModel.updateMatrixWorld(true);
  const raised = P.aiming || P.fireT > 0 || aimTarget; // поднято к плечу, иначе стволом вниз у пояса
  if (raised) { aimDir(_gF); if (P.aimDir) _gF.copy(P.aimDir); } else { _gF.set(Math.sin(heroYaw), -0.55, Math.cos(heroYaw)).normalize(); } // куда целимся
  _gU.set(0, 1, 0); _gR.crossVectors(_gF, _gU).normalize(); _gU.crossVectors(_gR, _gF).normalize(); // _gR — вправо от героя
  _gM.makeBasis(_gR.clone().negate(), _gU, _gF); // модель: x влево, y вверх, z по стволу
  heldGun.quaternion.setFromRotationMatrix(_gM);
  B.RightArm.getWorldPosition(_gA); B.LeftArm.getWorldPosition(_gB);
  const r = P.recoil || 0, sw = _gA.distanceTo(_gB);
  const pt = v => new THREE.Vector3(...v).applyQuaternion(heldGun.quaternion);
  if (k === 'ak') { // приклад в правое плечо
    const anchor = _gA.clone().addScaledVector(_gR, sw * 0.08).addScaledVector(_gU, 0.02).addScaledVector(_gF, 0.06 - 0.05 * r);
    heldGun.position.copy(anchor).sub(pt(G.butt));
  } else { // пистолет в вытянутых руках перед грудью
    const mid = _gA.clone().add(_gB).multiplyScalar(0.5);
    const anchor = mid.addScaledVector(_gR, sw * 0.3).addScaledVector(_gU, -0.08).addScaledVector(_gF, sw * 1.35 - 0.08 * r);
    heldGun.position.copy(anchor).sub(pt(G.grip));
  }
  if (CAM.shoulder === 2 && P.aiming && P.aimK > 0.3) { // от первого лица: оружие в кадре справа снизу
    camera.getWorldDirection(_gA); const anchor = camera.position.clone().addScaledVector(_gA, k === 'ak' ? 0.42 : 0.55).addScaledVector(_gR, 0.2).addScaledVector(_gU, -0.2);
    heldGun.position.copy(anchor).sub(pt(G.grip));
    // ствол смотрит точно в точку прицела, тогда пуля из дула летит в перекрестие
    aimDir(_gB); const tgt = camera.position.clone().addScaledVector(_gB, 40); _gF.copy(tgt).sub(anchor).normalize(); _gU.set(0, 1, 0); _gR.crossVectors(_gF, _gU).normalize(); _gU.crossVectors(_gR, _gF).normalize();
    _gM.makeBasis(_gR.clone().negate(), _gU, _gF); heldGun.quaternion.setFromRotationMatrix(_gM); heldGun.position.copy(anchor).sub(pt(G.grip)); }
  heldGun.updateMatrixWorld(true);
  // кость кисти — это запястье: оно чуть выше и позади точки хвата
  const gp = pt(G.grip).add(heldGun.position).addScaledVector(_gU, 0.08).addScaledVector(_gF, -0.06), fp = pt(G.fore).add(heldGun.position).addScaledVector(_gU, 0.07).addScaledVector(_gF, -0.03).addScaledVector(_gR, -0.03);
  armIK('Right', gp, _gU.clone().multiplyScalar(-1).addScaledVector(_gR, 0.9).addScaledVector(_gF, -0.3));
  armIK('Left', fp, _gU.clone().multiplyScalar(-1).addScaledVector(_gR, -0.9).addScaledVector(_gF, -0.2));
}
// крепление на спину: джетпак и рюкзак повторяют поворот груди, как часть модели
const backMount = new THREE.Group(); backMount.matrixAutoUpdate = false; body.add(backMount); let backRest = null;
const _bm = new THREE.Matrix4(), _bm2 = new THREE.Matrix4();
function mountOnBack(o) { if (o && o.parent !== backMount) { if (o.parent) o.parent.remove(o); backMount.add(o); } }
function updateBackMount() {
  const sp = bones.Spine2 || bones.Spine1 || bones.Spine; if (!sp || !backRest) return;
  body.updateMatrixWorld(true); _bm.copy(body.matrixWorld).invert().multiply(sp.matrixWorld); // грудь в осях тела
  backMount.matrix.copy(_bm).multiply(backRest); backMount.matrixWorldNeedsUpdate = true;
}
function animateHero(dt, speed, grounded) { animateHero0(dt, speed, grounded); if (heroModel) { heroModel.updateMatrixWorld(true); updateBackMount(); } }
function animateHero0(dt, speed, grounded) {
  if (!heroModel) return;
  for (const k in bones) bones[k].quaternion.copy(bones[k].userData.rest);
  heroModel.position.y = 0; pickT = Math.max(0, pickT - dt);
  const hold = carry && !P.swimming && !P.gliding ? carry.kind : null;
  if (mixer) mixer.update(dt);
  heroModel.updateMatrixWorld(true);
  if (!P.swimming) standStraight();
  if (!backRest && (bones.Spine2 || bones.Spine1 || bones.Spine)) { const sp = bones.Spine2 || bones.Spine1 || bones.Spine; heroModel.updateMatrixWorld(true); body.updateMatrixWorld(true); backRest = new THREE.Matrix4().copy(body.matrixWorld).invert().multiply(sp.matrixWorld).invert(); mountOnBack(jetModel); mountOnBack(packMesh); mountOnBack(flame); mountOnBack(flame2); }
  const sw = grounded ? Math.sin(walkPhase) * Math.min(1, speed / 5) : 0;
  const run = Math.min(1, speed / 9);
  if (P.gliding && weaponReady()) { glider.position.set(0, HERO_H + 0.3, 0); gunPose(); rotBone(bones.LeftUpLeg, AX, -0.25); return; } // на парашюте с оружием: планер над головой, руки на оружии
  if (P.gliding) { // руки вверх держат планер
    rotBone(bones.LeftArm, AZ, -2.75); rotBone(bones.RightArm, AZ, 2.75);
    rotBone(bones.LeftArm, AX, -0.25); rotBone(bones.RightArm, AX, -0.25);
    rotBone(bones.LeftForeArm, AZ, 0.25); rotBone(bones.RightForeArm, AZ, -0.25);
    rotBone(bones.LeftUpLeg, AX, -0.25); rotBone(bones.RightUpLeg, AX, -0.1);
    // планер крепится ручками к кистям
    if (bones.LeftHand && bones.RightHand) {
      bones.LeftHand.getWorldPosition(_v1); bones.RightHand.getWorldPosition(_v2); _v1.add(_v2).multiplyScalar(0.5);
      body.worldToLocal(_v1); glider.position.copy(_v1); glider.position.y += 0.05;
    }
    return;
  }
  if (P.swimming) { const s2 = Math.sin(walkPhase * 1.4); rotBone(bones.LeftArm, AX, -1.2 + s2); rotBone(bones.RightArm, AX, -1.2 - s2); rotBone(bones.LeftUpLeg, AX, s2 * 0.4); rotBone(bones.RightUpLeg, AX, -s2 * 0.4); return; }
  if (hold === 'bike') { sitPose(); return; }
  if (SK.riding) { skatePose(); if (weaponReady()) gunPose(); return; }
  if (!grounded) { rotBone(bones.LeftUpLeg, AX, -0.6); rotBone(bones.LeftLeg, AX, 0.9); rotBone(bones.RightUpLeg, AX, 0.2); if (!hold) { rotBone(bones.LeftArm, AZ, -0.5); rotBone(bones.RightArm, AZ, 0.5); } }
  else {
    const a = (0.5 + 0.35 * run) * (hold ? 0.7 : 1);
    rotBone(bones.LeftUpLeg, AX, -sw * a); rotBone(bones.RightUpLeg, AX, sw * a);
    rotBone(bones.LeftLeg, AX, Math.max(0, sw) * a * 1.4); rotBone(bones.RightLeg, AX, Math.max(0, -sw) * a * 1.4);
    if (!hold) { rotBone(bones.LeftArm, AX, sw * a * 0.8); rotBone(bones.RightArm, AX, -sw * a * 0.8); rotBone(bones.LeftForeArm, AX, -0.3 * run); rotBone(bones.RightForeArm, AX, -0.3 * run); }
  }
  if (pickT > 0) { const b = Math.sin(Math.PI * pickT / 0.5); rotBone(bones.Spine, AX, 0.75 * b); rotBone(bones.LeftUpLeg, AX, -0.55 * b); rotBone(bones.RightUpLeg, AX, -0.55 * b); rotBone(bones.LeftLeg, AX, 0.9 * b); rotBone(bones.RightLeg, AX, 0.9 * b);
    if (!hold) bothArms(0.15, -0.75, 0.65, -0.1, -0.7, 0.7); } // тянется руками вниз
  if (P.busyKind === 'repair' && P.busyT > 0) { const b = 1; rotBone(bones.Spine, AX, 0.7); rotBone(bones.LeftUpLeg, AX, -1.0); rotBone(bones.RightUpLeg, AX, -1.0); rotBone(bones.LeftLeg, AX, 1.6); rotBone(bones.RightLeg, AX, 1.6);
    const w = Math.sin(performance.now() / 120) * 0.15; armPose('Left', 0.2, -0.6, 0.75, -0.2, -0.6 + w, 0.7); armPose('Right', 0.2, -0.6, 0.75, -0.2, -0.6 - w, 0.7); } // присел и крутит ключом
  else if (P.pour) bothArms(0.3, -0.25, 0.92, -0.45, -0.35, 0.8);          // держит канистру над баком
  else if (!hold && weaponReady()) gunPose(); // оружие в руках: ствол по прицелу, кисти на рукоятке и цевье
  if (hold === 'truck') bothArms(0.12, -0.55, 0.83, 0.0, -0.3, 0.95);       // держит ручки тележки
  else if (hold) bothArms(0.22, -0.3, 0.92, -0.5, 0.12, 0.86);              // обнимает бочку или кейс перед собой
}

// ================= ввод =================
const keys = {}; addEventListener('keydown', e => { if (e.target.tagName === 'INPUT') return; if (e.code === 'Enter' || e.code === 'Slash') { e.preventDefault(); openChat(e.code === 'Slash' ? '/' : ''); return; } keys[e.code] = true; if (e.code === 'KeyM') toggleMap(); }); addEventListener('keyup', e => keys[e.code] = false);
const inp = { mx: 0, my: 0, lookX: 0, lookY: 0, jump: false, jumpPrev: false, jet: false, run: false, zoom: 0 };
let pinchD = 0, joyId = null, joyC = [0, 0]; const looks = new Map(); const btns = { aim: false, gas: false, brake: false, jump: false, jet: false, run: false, zin: false, zout: false, act: false, act2: false, fire: false }; const btnPtr = new Map();
const ring = $('ring'), knob = $('knob');
function down(e) {
  if (pcDown(e)) return;
  const t = e.target; if (t.id === 'go' || t.closest('#chat,#build,#bChat,#keypad,#inv,#bInv,#mapUI,#bBoom,#cmdList,#ending,#settings,#bSet')) return;
  if (t.id === 'map') { if (bigMap) placeMark(e); else toggleMap(); return; }
  e.preventDefault();
  const bt = t.closest('[data-b]'); if (bt) { btns[bt.dataset.b] = true; btnPtr.set(e.pointerId, bt); bt.classList.add('on'); if (bt.id === 'bFire' || bt.id === 'bAim') dragAim.set(e.pointerId, [e.clientX, e.clientY]); return; }
  if (t.id === 'joy' && joyId === null) { joyId = e.pointerId; joyC = [e.clientX, e.clientY]; ring.style.display = knob.style.display = 'block'; ring.style.left = knob.style.left = e.clientX + 'px'; ring.style.top = knob.style.top = e.clientY + 'px'; return; }
  looks.set(e.pointerId, [e.clientX, e.clientY, e.pointerType === 'mouse' ? e.button : -1]);
}
const dragAim = new Map(); // палец на кнопке огня можно вести — камера и прицел поворачиваются
function move(e) {
  if (document.pointerLockElement === canvas) { inp.lookX += e.movementX || 0; inp.lookY += e.movementY || 0; return; }
  const da = dragAim.get(e.pointerId); if (da) { inp.lookX += e.clientX - da[0]; inp.lookY += e.clientY - da[1]; da[0] = e.clientX; da[1] = e.clientY; }
  if (e.pointerId === joyId) { let dx = e.clientX - joyC[0], dy = e.clientY - joyC[1]; const l = Math.hypot(dx, dy), mx = 55; if (l > mx) { dx *= mx / l; dy *= mx / l; } inp.mx = dx / mx; inp.my = -dy / mx; knob.style.left = joyC[0] + dx + 'px'; knob.style.top = joyC[1] + dy + 'px'; return; }
  const lk = looks.get(e.pointerId); if (!lk) return;
  if (looks.size >= 2) { // два пальца: щипок приближает и отдаляет камеру
    lk[0] = e.clientX; lk[1] = e.clientY; const [a, b] = [...looks.values()]; const d = Math.hypot(a[0] - b[0], a[1] - b[1]);
    if (pinchD) inp.zoom += (pinchD - d) * 0.025; pinchD = d; return;
  }
  inp.lookX += e.clientX - lk[0]; inp.lookY += e.clientY - lk[1]; lk[0] = e.clientX; lk[1] = e.clientY;
}
function up(e) {
  if (pcUp(e)) return;
  if (e.pointerId === joyId) { joyId = null; inp.mx = inp.my = 0; ring.style.display = knob.style.display = 'none'; }
  const b = btnPtr.get(e.pointerId); if (b) { btns[b.dataset.b] = false; b.classList.remove('on'); btnPtr.delete(e.pointerId); }
  looks.delete(e.pointerId); dragAim.delete(e.pointerId); pinchD = 0;
}
addEventListener('pointerdown', down, { passive: false }); addEventListener('pointermove', move); addEventListener('pointerup', up); addEventListener('pointercancel', up);
addEventListener('wheel', e => { inp.zoom += Math.sign(e.deltaY); });
addEventListener('contextmenu', e => e.preventDefault());

// ================= чат и команды =================
const chatBox = $('chat'), chatIn = $('chatIn');
function openChat(pre = '') { chatBox.classList.add('on'); chatIn.value = pre; setTimeout(showCmdList, 0); setTimeout(() => chatIn.focus(), 0); for (const k in keys) keys[k] = false; }
function closeChat() { chatBox.classList.remove('on'); $('cmdList').style.display = 'none'; chatIn.blur(); }
$('bChat').onclick = () => chatBox.classList.contains('on') ? closeChat() : openChat('/');
$('chatX').onclick = closeChat;
$('chatGo').onclick = () => { runCmd(chatIn.value); closeChat(); };
chatIn.addEventListener('keydown', e => { if (e.key === 'Enter') { runCmd(chatIn.value); closeChat(); } else if (e.key === 'Escape') closeChat(); e.stopPropagation(); });
const CMD_LIST = [
  ['help', 'список команд'], ['cheat', 'бесконечный джетпак'], ['ammo', 'бесконечные патроны (вкл/выкл)'], ['god', 'бессмертие (вкл/выкл)'], ['case', 'кейс'], ['barrel', 'бочка'], ['truck', 'тележка'], ['bike', 'байк'],
  ['canister', 'канистра бензина 35 л'], ['repair', 'ремнабор для байка'], ['c4', 'взрывчатка C4'], ['pistol', 'пистолет G17'], ['magp', 'магазин к пистолету'],
  ['ak', 'автомат АК'], ['magak', 'магазин к АК'], ['backpack', 'рюкзак'], ['heal', 'вылечиться'], ['fence', 'ставить забор'], ['hut', 'ставить избушку'], ['undo', 'убрать последнее своё'], ['clear', 'убрать всё своё']];
const CMDS = {
  help: () => openChat('/'),
  cheat: () => { P.inf = !P.inf; if (P.inf) P.fuel = 100; toast(P.inf ? 'Чит включён: джетпак бесконечный' : 'Чит выключен'); },
  heal: () => { P.hp = P.hpMax; toast('ХП полные'); },
  ammo: () => { P.infAmmo = !P.infAmmo; if (P.infAmmo && P.weapon && GUN[P.weapon.k] && !GUN[P.weapon.k].melee) { P.weapon.ammo = GUN[P.weapon.k].cap; P.reloadT = 0; } toast(P.infAmmo ? 'Чит: бесконечные патроны' : 'Бесконечные патроны выключены'); },
  god: () => { P.god = !P.god; if (P.god) P.hp = P.hpMax; toast(P.god ? 'Чит: бессмертие' : 'Бессмертие выключено'); },
  патроны: () => CMDS.ammo(), бессмертие: () => CMDS.god(),
  fence: () => startBuild('fence'), забор: () => startBuild('fence'),
  hut: () => startBuild('hut'), избушка: () => startBuild('hut'),
  undo: () => { const b = built.pop(); if (!b) return toast('Нечего убирать'); scene.remove(b.obj); removeCol(b.col); saveBuilt(); toast('Убрано'); },
  clear: () => { while (built.length) { const b = built.pop(); scene.remove(b.obj); removeCol(b.col); } saveBuilt(); toast('Всё своё убрано'); },
  кейс: () => spawnItem('case'), бочка: () => spawnItem('barrel'), тележка: () => spawnItem('truck'), байк: () => spawnItem('bike'), канистра: () => spawnItem('canister'), рюкзак: () => spawnItem('backpack'), пистолет: () => spawnItem('pistol'), акм: () => spawnItem('ak'), магазин: () => spawnItem('magp'),
};
for (const k of ['case', 'barrel', 'truck', 'bike', 'canister', 'repair', 'c4', 'pistol', 'magp', 'ak', 'magak', 'backpack']) CMDS[k] = () => spawnItem(k);
function showCmdList() { // меню команд: появляется, когда пишешь «/»
  const v = chatIn.value.trim().toLowerCase(), box = $('cmdList'); if (!v.startsWith('/')) { box.style.display = 'none'; return; }
  const q = v.slice(1); box.innerHTML = '';
  for (const [c, d] of CMD_LIST) if (c.startsWith(q)) { const b = document.createElement('button'); b.innerHTML = `<b>/${c}</b> — ${d}`; b.onclick = () => { runCmd('/' + c); closeChat(); }; box.appendChild(b); }
  box.style.display = box.children.length ? 'flex' : 'none';
}
chatIn.addEventListener('input', showCmdList);
function runCmd(t) {
  t = t.trim().toLowerCase(); if (!t) return; const name = t.replace(/^\//, '').split(/\s+/)[0];
  if (CMDS[name]) CMDS[name](); else toast('Нет такой команды. Напиши /help');
}
// строительство: призрак модели перед героем, ставишь кнопкой
const built = []; let ghost = null, ghostKind = null, ghostRot = 0;
const SIZES = { fence: [FENCE_L / 2, 0.15, 1.4], hut: [3.6 * HUT_K, 4.0 * HUT_K, 6] };
function startBuild(kind) {
  if (!protos[kind]) return toast('Модель ещё грузится, попробуй через пару секунд');
  stopBuild(); ghostKind = kind; ghost = protos[kind].clone(); ghostRot = kind === 'fence' ? 0 : Math.PI; // поворот относительно взгляда героя
  ghost.traverse(o => { if (o.isMesh) { o.material = o.material.clone(); o.material.transparent = true; o.material.opacity = 0.55; o.material.depthWrite = false; } });
  scene.add(ghost); $('build').classList.add('on'); toast(kind === 'fence' ? 'Подойди куда нужно, поверни и нажми «Поставить»' : 'Выбери место для избушки и нажми «Поставить»');
}
function stopBuild() { if (ghost) scene.remove(ghost); ghost = null; ghostKind = null; $('build').classList.remove('on'); }
function updateGhost() {
  if (!ghost) return; const d = ghostKind === 'hut' ? 9 : 2.5, p = hero.position;
  const x = p.x + Math.sin(heroYaw) * d, z = p.z + Math.cos(heroYaw) * d;
  ghost.position.set(x, groundY(x, z) - 0.08, z); ghost.rotation.y = heroYaw + ghostRot;
}
function placeAt(kind, x, z, rot, save = true) {
  const obj = protos[kind].clone(); obj.position.set(x, groundY(x, z) - (kind === 'hut' ? 0.15 : 0.08), z); obj.rotation.y = rot; scene.add(obj);
  const [hx, hz, ht] = SIZES[kind], y = groundY(x, z); const col = colBox(x, z, hx, hz, rot, y - 1, y + ht);
  built.push({ kind, x, z, rot, obj, col }); if (save) saveBuilt();
}
$('bPlace').onclick = () => { if (!ghost) return; placeAt(ghostKind, ghost.position.x, ghost.position.z, ghost.rotation.y); };
$('bRotL').onclick = () => { ghostRot += Math.PI / 12; };
$('bRotR').onclick = () => { ghostRot -= Math.PI / 12; };
$('bDone').onclick = stopBuild;
function saveBuilt() { try { localStorage.setItem('island_built', JSON.stringify(built.map(b => [b.kind, +b.x.toFixed(2), +b.z.toFixed(2), +b.rot.toFixed(3)]))); } catch (e) {} }
function restoreBuilt() { try { const a = JSON.parse(localStorage.getItem('island_built') || '[]'); for (const [k, x, z, r] of a) if (protos[k]) placeAt(k, x, z, r, false); } catch (e) {} }

// ================= HUD =================
const mapC = $('map'), mctx = mapC.getContext('2d'); let bigMap = false, toastT = 0, mapT = 0;
function toggleMap() { bigMap = !bigMap; if (!bigMap && $('ftB')) $('ftB').style.display = 'none'; mapC.classList.toggle('big', bigMap); $('mapUI').classList.toggle('on', bigMap); if (bigMap) toast('Нажми на карту, чтобы поставить метку'); if (mapBase) drawMap(); }
// метка на карте: своя для острова и для каждого внутреннего места
let mark = null, mapXf = null;
function placeMark(e) {
  if (!mapXf) return; const r = mapC.getBoundingClientRect(), px = (e.clientX - r.left) / r.width * mapC.width, py = (e.clientY - r.top) / r.height * mapC.height, f = mapXf;
  if (f.indoor) mark = { space: f.space, x: f.cx + (px - f.cw / 2) / f.kk, z: f.cz - (py - f.cw / 2) / f.kk };
  else mark = { space: 'out', x: (px / f.k + f.ox) / f.N * S, z: (1 - (py / f.k + f.oy) / f.N) * S };
  toast('Метка поставлена'); drawMap(); if (typeof ftOffer === 'function') ftOffer(mark);
}
$('mapX').onclick = () => { if (bigMap) toggleMap(); };
$('mapClr').onclick = () => { mark = null; toast('Метка убрана'); drawMap(); };
function drawMarkAt(x, y, cw, dpr) { // на миникарте метка за краем прижимается к краю
  let edge = false; if (!bigMap) { const c = cw / 2, dx = x - c, dy = y - c, d = Math.hypot(dx, dy), R = c - 14 * dpr; if (d > R) { x = c + dx / d * R; y = c + dy / d * R; edge = true; } } // круглая миникарта: метка за краем — на ободке
  else { const m = 7 * dpr; x = Math.max(m, Math.min(cw - m, x)); y = Math.max(m, Math.min(cw - m, y)); }
  const pu = 1 + Math.sin(performance.now() / 180) * 0.12; mctx.save(); mctx.translate(x, y + (edge ? 6 * dpr : 0)); mctx.scale(pu, pu); mctx.fillStyle = '#ffcc00'; mctx.strokeStyle = '#000'; mctx.lineWidth = 2 * dpr;
  mctx.beginPath(); mctx.moveTo(0, 0); mctx.lineTo(-5 * dpr, -11 * dpr); mctx.arc(0, -12 * dpr, 5 * dpr, Math.PI, 0); mctx.closePath(); mctx.fill(); mctx.stroke(); mctx.restore();
}
function drawIndoorMap(cw, dpr) { // схема избы или туннеля с гаражом
  const g = mctx, p = hero.position, sp = P.indoors; g.fillStyle = '#121519'; g.fillRect(0, 0, cw, cw); if (sp === 'crypt') return drawCryptMap(cw, dpr); if (sp === 'base') return;
  let cx, cz, kk;
  if (sp === 'tunnel') { if (bigMap) { cx = (TUN.x0 + TUN.end) / 2; cz = (TUN.z - 4 + G2.z + 6) / 2; kk = cw / (TUN.end - TUN.x0 + 16); } else { cx = p.x; cz = p.z; kk = cw / 70; } }
  else if (sp === 'home') { cx = HOME.x; cz = HOME.z; kk = cw / (bigMap ? 12 : 14); }
  else { const b = ind.garBox; if (bigMap && b) { cx = (b.min.x + b.max.x) / 2; cz = (b.min.z + b.max.z) / 2; kk = cw / (Math.max(b.max.x - b.min.x, b.max.z - b.min.z) + 4); } else { cx = p.x; cz = p.z; kk = cw / 30; } }
  mapXf = { indoor: true, space: sp, cx, cz, kk, cw };
  const X = x => cw / 2 + (x - cx) * kk, Y = z => cw / 2 - (z - cz) * kk;
  const R = (x0, x1, z0, z1, c) => { g.fillStyle = c; g.fillRect(X(x0), Y(z1), (x1 - x0) * kk, (z1 - z0) * kk); };
  const line = (x0, z0, x1, z1, c) => { g.strokeStyle = c; g.lineWidth = 3 * dpr; g.beginPath(); g.moveTo(X(x0), Y(z0)); g.lineTo(X(x1), Y(z1)); g.stroke(); };
  const label = (t, x, z) => { g.font = `800 ${11 * dpr}px system-ui`; g.textAlign = 'center'; g.fillStyle = '#fff'; g.strokeStyle = '#000'; g.lineWidth = 3 * dpr; g.strokeText(t, X(x), Y(z)); g.fillText(t, X(x), Y(z)); };
  if (sp === 'tunnel') {
    R(TUN.x0, TUN.end, TUN.z - 2.4, TUN.z + 2.4, '#5b6169'); R(BR.x - TUN.L / 2, BR.x + TUN.L / 2, TUN.z - 2.8, TUN.z + 2.8, '#6e6a62');
    R(BR.x - 2.4, BR.x + 2.4, TUN.z, BR.z1, '#5b6169'); R(R_G2[0] - 0.2, R_G2[1] + 0.2, R_G2[2] - 0.2, R_G2[3] + 0.2, '#6f7350');
    line(TUN.gate, TUN.z - 2.4, TUN.gate, TUN.z + 2.4, ist.gates ? '#4c4' : '#e33');
    line(TUN.end - 0.3, TUN.z - 2.4, TUN.end - 0.3, TUN.z + 2.4, ist.exit ? '#4c4' : '#e33');
    line(BR.x - 2.3, BR.z1 + 0.4, BR.x + 2.3, BR.z1 + 0.4, ind.g2up > 2.6 ? '#4c4' : '#e33');
    line(TUN.x0 + 0.4, TUN.z - 2.4, TUN.x0 + 0.4, TUN.z + 2.4, '#c33');
    if (bigMap) { label('Гараж', (R_G2[0] + R_G2[1]) / 2, G2.z); label('Изба', TUN.x0 + 8, TUN.z + 5); label('Выход', TUN.end - 4, TUN.z + 5); }
  } else if (sp === 'home') {
    R(HOME.x - HOME.w / 2, HOME.x + HOME.w / 2, HOME.z - HOME.d / 2, HOME.z + HOME.d / 2, '#7a5634'); const [hx, , hz] = homeHatch(0); R(hx - 0.6, hx + 0.6, hz - 0.6, hz + 0.6, '#3a2412'); const [dx, dz] = homeDoor(); line(dx - 0.7, HOME.z - HOME.d / 2, dx + 0.7, HOME.z - HOME.d / 2, '#4c4');
    if (bigMap) { label('Люк в подвал', hx, hz + 1.2); label('Дверь', dx, dz + 0.8); }
  } else if (ind.garBox) {
    const b = ind.garBox; R(b.min.x, b.max.x, b.min.z, b.max.z, '#6b5a45');
    const [rx, , rz] = garW(-0.6335, 0, 0.815); line(rx - 1.1, rz, rx + 1.1, rz, ist.red ? '#4c4' : '#c33');
    const [ex, , ez] = garW(GAR.sx, 0, GAR.sz); g.fillStyle = '#66e0ff'; g.beginPath(); g.arc(X(ex), Y(ez), 4 * dpr, 0, 7); g.fill();
    if (bigMap) { label('Выход', ex, ez - 1.5); label('Красная дверь', rx, rz + 1.5); }
  }
  for (const it of items) { if (!it.inside || it.on || it === carry) continue; it.g.getWorldPosition(_wv); g.fillStyle = { truck: '#d55', bike: '#c33', barrel: '#3a8ee6', case: '#222' }[it.kind]; g.fillRect(X(_wv.x) - 3 * dpr, Y(_wv.z) - 3 * dpr, 6 * dpr, 6 * dpr); }
  if (mark && mark.space === sp) drawMarkAt(X(mark.x), Y(mark.z), cw, dpr);
  const a = 8 * dpr; g.save(); g.translate(X(p.x), Y(p.z)); g.rotate(heroYaw); g.fillStyle = '#e8262b'; g.strokeStyle = '#fff'; g.lineWidth = 2 * dpr;
  g.beginPath(); g.moveTo(0, -a); g.lineTo(a * 0.7, a * 0.7); g.lineTo(-a * 0.7, a * 0.7); g.closePath(); g.fill(); g.stroke(); g.restore();
}
function toast(s) { const t = $('toast'); t.textContent = s; t.style.opacity = 1; toastT = 2.8; }
const MAPIMG = { img: new Image(), ok: false, box: [70, 1265, 25, 978] }; // minimap.jpg 1305×1205, рамка острова в пикселях
MAPIMG.img.onload = () => { MAPIMG.ok = true; mapBase = null; }; MAPIMG.img.src = 'minimap.jpg';
let mapBase = null;
function buildMapBase() { // чёткая карта 1024×1024: текстура + рельеф + дороги, реки, подписи
  const N = 1024, c = document.createElement('canvas'); c.width = c.height = N; const g = c.getContext('2d');
  if (MAPIMG.ok) { // карта-картинка пользователя: рамку острова на картинке растягиваем на рамку суши в игре
    let u0 = 1, u1 = 0, v0 = 1, v1 = 0; for (let y = 0; y < 200; y++) for (let x = 0; x < 200; x++) { const u = (x + 0.5) / 200, v = (y + 0.5) / 200; if (hAt(u, v) > SEA) { u0 = Math.min(u0, u); u1 = Math.max(u1, u); v0 = Math.min(v0, v); v1 = Math.max(v1, v); } }
    const B = MAPIMG.box, sx = (u1 - u0) * N / (B[1] - B[0]), sy = (v1 - v0) * N / (B[3] - B[2]), ox = u0 * N - B[0] * sx, oy = (1 - v1) * N - B[2] * sy;
    g.fillStyle = '#0d3f7a'; g.fillRect(0, 0, N, N); g.imageSmoothingQuality = 'high'; g.drawImage(MAPIMG.img, ox, oy, MAPIMG.img.naturalWidth * sx, MAPIMG.img.naturalHeight * sy);
    mapBase = c; return; }
  g.imageSmoothingEnabled = true; g.drawImage(texCanvas, 0, 0, N, N);
  // отмывка рельефа
  const sh = document.createElement('canvas'); sh.width = sh.height = 256; const sg = sh.getContext('2d'), im = sg.createImageData(256, 256);
  for (let y = 0; y < 256; y++) for (let x = 0; x < 256; x++) {
    const u = (x + 0.5) / 256, v = 1 - (y + 0.5) / 256, e = 1 / 256;
    const d = (hAt(u - e, v + e) - hAt(u + e, v - e)) * MAXH / (2 * e * S); const i = (y * 256 + x) * 4;
    const hh = hAt(u, v); if (hh < SEA) { const k = clamp01(hh / SEA); im.data[i] = 30 + 60 * k; im.data[i + 1] = 105 + 80 * k; im.data[i + 2] = 170 + 50 * k; im.data[i + 3] = 255; continue; }
    if (d > 0) { im.data[i] = im.data[i + 1] = im.data[i + 2] = 255; im.data[i + 3] = Math.min(110, d * 120); } else { im.data[i + 3] = Math.min(150, -d * 140); }
  }
  sg.putImageData(im, 0, 0); g.drawImage(sh, 0, 0, N, N);
  const X = u => u * N, Y = v => (1 - v) * N;
  const line = (pts, w, col) => { g.beginPath(); pts.forEach(([u, v], i) => i ? g.lineTo(X(u), Y(v)) : g.moveTo(X(u), Y(v))); g.lineWidth = w; g.strokeStyle = col; g.lineCap = g.lineJoin = 'round'; g.stroke(); };
  // озеро и реки
  for (const r of Rivers) { line(r, 9, '#2f86b8'); line(r, 6, '#58bde0'); }
  for (const r of Roads) { line(r, 5, '#7a5a34'); line(r, 3, '#e3c78f'); }
  // холм с забором
  // деревни и замок
  for (const [vi, [u, v]] of Villages.entries()) { const r = yardSize(vi) / 2 / S; g.strokeStyle = '#7a5a34'; g.lineWidth = 2; g.strokeRect(X(u - r), Y(v - r), X(u + r) - X(u - r), Y(v + r) - Y(v - r)); g.fillStyle = '#c0533c'; g.fillRect(X(u) - 4, Y(v) - 4, 8, 8); }
  { const r = ENCL.half / S; g.strokeStyle = '#e6ddcf'; g.lineWidth = 4; g.strokeRect(X(ENCL.cx - r), Y(ENCL.cy + r), 2 * r * N, 2 * r * N); }
  // подписи
  const label = (t, u, v, sz) => { g.font = `800 ${sz}px system-ui,sans-serif`; g.textAlign = 'center'; g.lineWidth = 5; g.strokeStyle = '#0009'; g.strokeText(t, X(u), Y(v)); g.fillStyle = '#fff'; g.fillText(t, X(u), Y(v)); };
  label("The Enclosure", ENCL.cx, ENCL.cy + 0.035, 18); label("Wade's Cottage", City.cx + 0.02, City.cy - 0.03, 18); label('The Bay', 0.50, 0.27, 20);
  label('Fumaroles', VOLC.cx, VOLC.cy + 0.10, 24); label('Ravine of the Huts', 0.73, 0.70, 18); label('The Canes', CANES.cx, CANES.cy, 20);
  label('The Jungle', Forest.cx - 0.04, Forest.cy - 0.02, 24); label('The Headland', HEAD.cx, HEAD.cy - 0.04, 18); label("Edward's Camp", CAMPG.cx, CAMPG.cy + 0.03, 16);
  label('Wild Shore', WILD.cx + 0.03, WILD.cy - 0.04, 16); label('Hot Stream', 0.80, 0.47, 16);
  mapBase = c;
}
function drawMap() {
  if (!mapBase) buildMapBase();
  const dpr = Math.min(2, window.devicePixelRatio || 1), cw = Math.round(mapC.clientWidth * dpr);
  if (mapC.width !== cw) { mapC.width = mapC.height = cw; }
  if (P.indoors) return drawIndoorMap(cw, dpr);
  if (PV.on) return drawPeakMap(cw, dpr);
  const N = 1024, p = hero.position;
  // большая карта — весь остров; миникарта — 320 м вокруг героя
  const span = bigMap ? N : 320 / S * N;
  const ox = bigMap ? 0 : p.x / S * N - span / 2, oy = bigMap ? 0 : (1 - p.z / S) * N - span / 2; // миникарта всегда по центру на герое
  const k = cw / span; mapXf = { indoor: false, ox, oy, k, N };
  mctx.imageSmoothingEnabled = true; mctx.imageSmoothingQuality = bigMap ? 'high' : 'medium';
  if (bigMap) mctx.drawImage(mapBase, 0, 0, N, N, 0, 0, cw, cw);
  else { mctx.fillStyle = '#3d7fae'; mctx.fillRect(0, 0, cw, cw); const sx = Math.max(0, ox), sy = Math.max(0, oy), ex = Math.min(N, ox + span), ey = Math.min(N, oy + span);
    if (ex > sx && ey > sy) mctx.drawImage(mapBase, sx, sy, ex - sx, ey - sy, (sx - ox) * k, (sy - oy) * k, (ex - sx) * k, (ey - sy) * k); }
  for (const c of chests) if (!c.open && bigMap) { const x = (c.g.position.x / S * N - ox) * k, y = ((1 - c.g.position.z / S) * N - oy) * k; mctx.fillStyle = '#ffd23a'; mctx.strokeStyle = '#5a3500'; mctx.lineWidth = 2; mctx.beginPath(); mctx.rect(x - 5 * dpr, y - 4 * dpr, 10 * dpr, 8 * dpr); mctx.fill(); mctx.stroke(); }
  if (typeof CAMPS !== 'undefined') for (const c of CAMPS) { if (c.x === undefined) continue; const x = (c.x / S * N - ox) * k, y = ((1 - c.z / S) * N - oy) * k, alive = c.mobs && c.mobs.some(m => !m.dead), part = c.partObj && c.partObj.visible, ft = !alive && !part && QUEST.cleared[c.id]; if (!alive && !part && !ft) continue; // логова монстров; 🔥 — свой костёр для перехода
    const r = (bigMap ? 9 : 6) * dpr; mctx.fillStyle = ft ? '#ff9f40' : part ? '#f5d547' : '#ff4d6a'; mctx.strokeStyle = '#0b0f1a'; mctx.lineWidth = 2 * dpr; mctx.beginPath(); mctx.arc(x, y, r, 0, 7); mctx.fill(); mctx.stroke();
    mctx.fillStyle = '#fff'; mctx.font = `800 ${Math.round(r * 1.3)}px system-ui`; mctx.textAlign = 'center'; mctx.textBaseline = 'middle'; mctx.fillText(ft ? '▲' : part ? '!' : '☠', x, y + dpr); }
  if (QUEST.step >= 3) for (const sh of SHRINES) { if (!sh.open || STORY.trials[sh.id][sh.i]) continue; const x = (sh.x / S * N - ox) * k, y = ((1 - sh.z / S) * N - oy) * k, r = (bigMap ? 6 : 4.5) * dpr; if (!bigMap && Math.hypot(x - cw / 2, y - cw / 2) > cw / 2 - r) continue; mctx.save(); mctx.translate(x, y); mctx.rotate(Math.PI / 4); mctx.fillStyle = '#' + sh.T.col.toString(16).padStart(6, '0'); mctx.strokeStyle = '#0b0f1a'; mctx.lineWidth = 1.6 * dpr; mctx.fillRect(-r, -r, r * 2, r * 2); mctx.strokeRect(-r, -r, r * 2, r * 2); mctx.restore(); }
  if (STORY.relics.ruins) for (const po of pageObjs) if (!STORY.pages[po.pg.id] && po.pg.camp) { const x = (po.x / S * N - ox) * k, y = ((1 - po.z / S) * N - oy) * k; mctx.fillStyle = '#fff1b0'; mctx.font = `${Math.round(12 * dpr)}px system-ui`; mctx.textAlign = 'center'; mctx.fillText('📖', x, y); }
  if (bigMap && STORY.seen.npc1 && typeof NPC !== 'undefined') for (const t of NPC.tokens) if (!(STORY.tokens || {})[t.id]) { const x = (t.x / S * N - ox) * k, y = ((1 - t.z / S) * N - oy) * k; mctx.font = `${Math.round(13 * dpr)}px system-ui`; mctx.textAlign = 'center'; mctx.fillText('⭐', x, y); } // жетоны Лёхи после разговора с ним
  { const t = performance.now() / 1000, R2 = bigMap ? 160 : 175; // мобы рядом: красные точки, вожаки золотые, призраки бирюзовые, кто гонится — пульсирует
    for (const m of mobs) { if (m.dead || m.crypt || !m.g.visible || Math.abs(m.x - p.x) > R2 || Math.abs(m.z - p.z) > R2) continue; const x = (m.x / S * N - ox) * k, y = ((1 - m.z / S) * N - oy) * k;
      if (!bigMap && Math.hypot(x - cw / 2, y - cw / 2) > cw / 2 - 3 * dpr) continue; const chase = m.state === 'chase' || m.state === 'charge' || m.state === 'alert';
      const r = (m.T.boss ? 5 : m.elite ? 3.6 : 2.6) * dpr * (chase ? 1 + 0.25 * Math.sin(t * 10) : 1); mctx.fillStyle = m.T.boss ? '#ff2040' : m.elite ? '#ffc233' : m.tk === 'ghost' ? '#6ff' : '#ff4d5e';
      mctx.strokeStyle = 'rgba(0,0,0,.7)'; mctx.lineWidth = 1.2 * dpr; mctx.beginPath(); mctx.arc(x, y, r, 0, 7); mctx.fill(); mctx.stroke(); } }
  if (mark && mark.space === 'out') drawMarkAt((mark.x / S * N - ox) * k, ((1 - mark.z / S) * N - oy) * k, cw, dpr);
  const x = (p.x / S * N - ox) * k, y = ((1 - p.z / S) * N - oy) * k, a = 8 * dpr;
  if (!bigMap) { const va = Math.PI + camYaw; mctx.save(); mctx.translate(x, y); mctx.rotate(va); const gr = mctx.createRadialGradient(0, 0, 0, 0, 0, cw * 0.32); gr.addColorStop(0, 'rgba(255,255,255,.32)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); // конус обзора камеры
    mctx.fillStyle = gr; mctx.beginPath(); mctx.moveTo(0, 0); mctx.arc(0, 0, cw * 0.32, -Math.PI / 2 - 0.5, -Math.PI / 2 + 0.5); mctx.closePath(); mctx.fill(); mctx.restore(); }
  mctx.save(); mctx.translate(x, y); mctx.rotate(heroYaw); mctx.fillStyle = '#e8262b'; mctx.strokeStyle = '#fff'; mctx.lineWidth = 2 * dpr;
  mctx.beginPath(); mctx.moveTo(0, -a); mctx.lineTo(a * 0.7, a * 0.7); mctx.lineTo(-a * 0.7, a * 0.7); mctx.closePath(); mctx.fill(); mctx.stroke(); mctx.restore();
}

// ================= игровая логика =================
const CRYS = 5, JET_BURN = CRYS / 1.75; // джетпак вмещает 20 кристаллов, один кристалл — 1,75 с тяги
const fuelCr = () => Math.ceil(P.fuel / CRYS - 0.01);
const P = { vel: new THREE.Vector3(), grounded: false, gliding: false, swimming: false, jetting: false, fuel: 60, treasures: 0, hp: 100, hpMax: 100 };
// настройки камеры (сохраняются на устройстве)
const CAM = { sens: 1, aimSens: 0.6, aim: 'manual', invX: false, invY: false, dist: 7.5, fov: 60, follow: true, shoulder: 1 };
try { Object.assign(CAM, JSON.parse(localStorage.getItem('island_cam') || '{}')); } catch (e) {}
function saveCam() { try { localStorage.setItem('island_cam', JSON.stringify(CAM)); } catch (e) {} }
function applyCam() { camera.fov = CAM.fov; camera.updateProjectionMatrix(); camDist = CAM.dist; }
function initSettings() {
  const el = $('settings'); if (!el) return;
  const bind = (id, key, fmt, num) => { const i = $(id); if (!i) return; const show = () => { const o = $(id + 'V'); if (o) o.textContent = fmt(CAM[key]); };
    if (i.type === 'checkbox') i.checked = !!CAM[key]; else i.value = CAM[key]; show();
    i.oninput = () => { CAM[key] = i.type === 'checkbox' ? i.checked : +i.value; show(); if (key === 'fov' || key === 'dist') applyCam(); saveCam(); }; };
  bind('sSens', 'sens', v => (+v).toFixed(1) + '×'); bind('sDist', 'dist', v => Math.round(v) + ' м'); bind('sFov', 'fov', v => Math.round(v) + '°');
  bind('sAimSens', 'aimSens', v => (+v).toFixed(1) + '×');
  { const a = $('sAimAuto'), m = $('sAimMan'); const sh = () => { a.classList.toggle('on', CAM.aim === 'auto'); m.classList.toggle('on', CAM.aim !== 'auto'); }; a.onclick = () => { CAM.aim = 'auto'; sh(); saveCam(); }; m.onclick = () => { CAM.aim = 'manual'; sh(); saveCam(); }; sh(); }
  bind('sInvX', 'invX', v => ''); bind('sInvY', 'invY', v => ''); bind('sFollow', 'follow', v => ''); { const ids = [['sCamR', 1], ['sCamC', 0], ['sCamL', -1], ['sCamF', 2]]; const sh = () => ids.forEach(([i, v]) => $(i).classList.toggle('on', CAM.shoulder === v)); ids.forEach(([i, v]) => $(i).onclick = () => { CAM.shoulder = v; sh(); saveCam(); }); sh(); }
  $('sFull').onclick = () => { goFull(); el.classList.remove('on'); };
  $('bSet').onclick = () => el.classList.toggle('on'); $('setX').onclick = () => el.classList.remove('on');
  $('setReset').onclick = () => { Object.assign(CAM, { sens: 1, aimSens: 0.6, aim: 'manual', invX: false, invY: false, dist: 7.5, fov: 60, follow: true, shoulder: 1 }); saveCam(); applyCam(); initSettings(); if (isStandalone()) { const f = $('sFull'); if (f) f.style.display = 'none'; } };
}
let heroYaw = 0, camYaw = 0, camPitch = 0.28, camDist = 7.5, walkPhase = 0, regionT = 0;
const spawn = [City.cx * S + 6, City.cy * S + 24]; // у калитки хутора
function groundAt(x, z, feet) { // высота опоры: рельеф или верх коллайдера под ногами
  let g = groundY(x, z);
  const list = colGrid.get(Math.floor(x / CG) * 10007 + Math.floor(z / CG)); if (!list) return g;
  for (const c of list) { if (c.top > feet + 0.65 || c.top <= g) continue; if (inside(c, x, z, 0.2)) g = c.top; }
  return g;
}
function camBlock(piv, dist) { // первая стена/дом на пути от героя к камере
  const dx = Math.sin(camYaw) * Math.cos(camPitch), dz = Math.cos(camYaw) * Math.cos(camPitch), dy = Math.sin(camPitch);
  for (let d = 0.6; d < dist; d += 0.35) {
    const x = piv.x + dx * d, z = piv.z + dz * d, y = piv.y + dy * d, list = colGrid.get(Math.floor(x / CG) * 10007 + Math.floor(z / CG)); if (!list) continue;
    for (const c of list) if (y > c.bottom && y < c.top + 0.3 && (c.t === 1 ? c.r > 1.2 : Math.max(c.hx, c.hz) > 1.2) && inside(c, x, z, 0.25)) return Math.max(1.2, d - 0.4);
  }
  return dist;
}
function inside(c, x, z, pad) {
  if (c.t === 1) return Math.hypot(x - c.x, z - c.z) < c.r + pad;
  const dx = x - c.x, dz = z - c.z, lx = dx * c.c - dz * c.s, lz = dx * c.s + dz * c.c; return Math.abs(lx) < c.hx + pad && Math.abs(lz) < c.hz + pad;
}
const _bv = new THREE.Vector3();
function blockedAt(x, z, feet, h) { _bv.set(x, 0, z); pushOut(_bv, feet, feet + h); return Math.abs(_bv.x - x) + Math.abs(_bv.z - z) > 0.05; }
function pushOut(p, feet, head) {
  const rad = 0.35; const seen = new Set();
  for (let gx = Math.floor((p.x - 1) / CG); gx <= Math.floor((p.x + 1) / CG); gx++) for (let gz = Math.floor((p.z - 1) / CG); gz <= Math.floor((p.z + 1) / CG); gz++) {
    const list = colGrid.get(gx * 10007 + gz); if (!list) continue;
    for (const c of list) {
      if (seen.has(c)) continue; seen.add(c);
      if (feet >= c.top - 0.65 || head <= c.bottom) continue;
      if (c.t === 1) { const dx = p.x - c.x, dz = p.z - c.z, d = Math.hypot(dx, dz), m = c.r + rad; if (d < m && d > 1e-4) { p.x = c.x + dx / d * m; p.z = c.z + dz / d * m; } }
      else {
        const dx = p.x - c.x, dz = p.z - c.z; const lx = dx * c.c - dz * c.s, lz = dx * c.s + dz * c.c; const ex = c.hx + rad, ez = c.hz + rad;
        if (Math.abs(lx) < ex && Math.abs(lz) < ez) {
          let nx = lx, nz = lz; if (ex - Math.abs(lx) < ez - Math.abs(lz)) nx = Math.sign(lx) * ex; else nz = Math.sign(lz) * ez;
          p.x = c.x + nx * c.c + nz * c.s; p.z = c.z - nx * c.s + nz * c.c;
        }
      }
    }
  }
}
function update(dt) {
  if (CUT.on) { inp.mx = inp.my = 0; for (const k in btns) btns[k] = false; }
  // клавиатура
  let mx = inp.mx, my = inp.my;
  if (keys.KeyW || keys.ArrowUp) my = 1; if (keys.KeyS || keys.ArrowDown) my = -1; if (keys.KeyA || keys.ArrowLeft) mx = -1; if (keys.KeyD || keys.ArrowRight) mx = 1;
  const jumpHeld = keys.Space || btns.jump; let jumpDown = jumpHeld && !inp.jumpPrev; inp.jumpPrev = jumpHeld;
  if (SK.riding) { const jh = btns.run || keys.Space; jumpDown = jh && !inp.skJPrev; inp.skJPrev = jh; } // на скейте прыжок — кнопка «Бег»
  const jet = keys.KeyF || btns.jet, run = keys.ShiftLeft || keys.ShiftRight || btns.run || (!riding() && Math.hypot(inp.mx, inp.my) > 0.97);
  if (P.busyT > 0) { mx = 0; my = 0; } // заправка, ремонт
  P.camTouched = looks.size > 0;
  // камера
  { const ks = CAM.sens * (aimingNow() ? CAM.aimSens : 1); const lo = aimingNow() || weaponReady() ? -1.25 : -0.35; // с оружием можно смотреть и вверх, и вниз
    camYaw -= inp.lookX * 0.006 * ks * (CAM.invX ? -1 : 1); camPitch = Math.max(lo, Math.min(1.25, camPitch + inp.lookY * 0.005 * ks * (CAM.invY ? -1 : 1))); inp.lookX = inp.lookY = 0; }
  if (btns.zin) inp.zoom -= 8 * dt; if (btns.zout) inp.zoom += 8 * dt;
  if (inp.zoom) { camDist = Math.max(2.5, Math.min(25, camDist + inp.zoom * 0.8)); CAM.dist = camDist; inp.zoom = 0; }

  const p = hero.position;
  const fx = -Math.sin(camYaw), fz = -Math.cos(camYaw); // вперёд от камеры
  let wx = fx * my - fz * mx, wz = fz * my + fx * mx; // вперёд и вправо от камеры
  const wl = Math.min(1, Math.hypot(wx, wz)); if (wl > 0) { const l = Math.hypot(wx, wz); wx /= l; wz /= l; }
  P.wx = wx * wl; P.wz = wz * wl;
  const water = P.indoors ? -1e9 : waterLevel(p.x, p.z);
  P.swimming = water - p.y > 1.05;
  const slope = P.indoors ? 0 : slopeAt(p.x / S, p.z / S);
  let speed = P.swimming ? 3.2 : P.gliding ? 10 : run && !P.carryBox ? 9 : P.carryBox ? 4.2 : 5.2;
  if (P.grounded && slope > 1.0 && !P.indoors && p.y - hAt(p.x / S, p.z / S) * MAXH < 0.5) speed *= 0.55; // крутой склон: карабкаемся
  const tx = wx * wl * speed, tz = wz * wl * speed, acc = (P.grounded || P.swimming ? 14 : P.gliding ? 5 : 3.5) * speed * dt;
  const dvx = tx - P.vel.x, dvz = tz - P.vel.z, dl = Math.hypot(dvx, dvz);
  const rb = riding();
  if (rb && !P.swimming) { const v = bikeDrive(rb, mx, btns.gas ? 1 : btns.brake ? -1 : my, run || btns.gas, dt); P.vel.x = Math.sin(heroYaw) * v; P.vel.z = Math.cos(heroYaw) * v; } // байк едет сам по себе
  else if (SK.riding && !P.swimming) skateDrive(mx, my, btns.jump || keys.KeyW || keys.ArrowUp, jet, dt);
  else if (dl <= acc) { P.vel.x = tx; P.vel.z = tz; } else { P.vel.x += dvx / dl * acc; P.vel.z += dvz / dl * acc; }
  if (!P.indoors && P.grounded && !P.swimming && slope > 1.15 && p.x < 4000 && p.y - hAt(p.x / S, p.z / S) * MAXH < 0.5) { // отвесная стена кратера: вверх пешком не забраться, сползаешь
    const e = 1 / (GN - 1), u = p.x / S, v = p.z / S, gx = hAt(u + e, v) - hAt(u - e, v), gz = hAt(u, v + e) - hAt(u, v - e), gl = Math.hypot(gx, gz) || 1, nx = gx / gl, nz = gz / gl;
    const up = P.vel.x * nx + P.vel.z * nz; if (up > 0) { P.vel.x -= nx * up; P.vel.z -= nz * up; } const k = ss(1.15, 1.7, slope) * 7; P.vel.x -= nx * k; P.vel.z -= nz * k;
    if (up > 0.5 && (!P.cliffT || mobT - P.cliffT > 25)) { P.cliffT = mobT; toast('Слишком круто. Ищи перевал или лети на джетпаке'); } }

  P.jetting = false;
  if (P.swimming) {
    P.gliding = false; const target = water - 1.1; P.vel.y += ((target - p.y) * 5 - P.vel.y) * Math.min(1, 6 * dt);
    if (jumpDown && water - p.y < 1.5) P.vel.y = 6;
  } else if (P.grounded) {
    P.gliding = false; if (jumpDown) { P.vel.y = (SK.riding ? (SK.big ? 13 : 9.5) : 7.2) * jumpMul(); P.grounded = false; }
  } else {
    if (jumpDown && !SK.riding && !(carry && (carry.kind === 'truck' || carry.kind === 'bike'))) P.gliding = !P.gliding;
    P.vel.y -= 22 * dt;
    if (P.gliding && P.vel.y < -2.2) P.vel.y = Math.min(-2.2, P.vel.y + 40 * dt);
  }
  const vehHold = carry && (carry.kind === 'truck' || carry.kind === 'bike');
  if (jet && vehHold && !P.swimming && !P.indoors) { if (!P.jetWarn) { P.jetWarn = true; toast(carry.kind === 'bike' ? 'На байке джетпак не работает' : 'С тележкой джетпак не работает'); } } else if (!jet) P.jetWarn = false;
  if (jet && !(typeof MO !== "undefined" && MO.built && !STORY.mo.suit && moSt() < 9) && !vehHold && !SK.riding && P.fuel > 0 && !P.swimming && !P.indoors) { P.jetting = true; P.gliding = false; P.fuel = P.inf ? 100 : Math.max(0, P.fuel - JET_BURN * (STORY.flags.jetBoost ? 0.8 : 1) * (STORY.flags.mk2 ? 0.85 : 1) * dt); P.vel.y = Math.min(Math.max(P.vel.y, 1) + (STORY.flags.jetBoost ? 39 : 30) * dt, STORY.flags.jetBoost ? 12 : 10); P.grounded = false; }

  // уклон: короткое нажатие «Бег» — рывок в сторону движения, на мгновение неуязвим
  { const rh = btns.run || keys.ShiftLeft || keys.ShiftRight; if (rh && !P.runPrev) P.runDown = performance.now(); if (!rh && P.runPrev && performance.now() - (P.runDown || 0) < 230 && !SK.riding && !riding() && !carry && P.grounded && !P.swimming && mobT - (P.dashEnd || -9) > 0.7) {
      let dx = wx * wl, dz = wz * wl; if (Math.hypot(dx, dz) < 0.2) { dx = Math.sin(camYaw); dz = Math.cos(camYaw); } const l = Math.hypot(dx, dz); P.dashDir = [dx / l, dz / l]; P.dashT = 0.26; P.iframe = 0.38; P.dashEnd = mobT; if (typeof sfx === 'function') sfx('dash'); }
    P.runPrev = rh; }
  if (P.dashT > 0) { P.dashT -= dt; P.vel.x = P.dashDir[0] * 15; P.vel.z = P.dashDir[1] * 15; }
  P.iframe = Math.max(0, (P.iframe || 0) - dt);
  const ox = p.x, oz = p.z;
  p.x += P.vel.x * dt; p.z += P.vel.z * dt; p.y += P.vel.y * dt;
  let g; const vyLand = P.vel.y;
  itemPush(p);
  if (P.indoors) g = indoorPhys(p, ox, oz); // внутри избы и туннеля своя физика
  else {
    pushOut(p, p.y, p.y + HERO_H);
    if (p.x < 4000) { p.x = Math.max(-S, Math.min(2 * S, p.x)); p.z = Math.max(-S, Math.min(2 * S, p.z)); }
    g = groundAt(p.x, p.z, p.y);
  }
  if (rb && !P.grounded && p.y <= g + 0.02 && vyLand < -6) { if (rb.cargo && !rb.fixed) rb.slip += 0.8; if (vyLand < -11) bikeDamage(rb, (-vyLand - 11) * 60, 'Жёсткое приземление!'); }
  if (rb && Math.abs(rb.spd) > 6 && Math.hypot(p.x - ox, p.z - oz) < Math.abs(rb.spd) * dt * 0.35) { bikeDamage(rb, Math.abs(rb.spd) * 14, 'Врезался!'); rb.spd *= 0.15; if (rb.cargo && !rb.fixed) rb.slip += 0.7; } // упёрся в стену
  if (SK.riding && Math.abs(SK.v) > 3 && Math.hypot(p.x - ox, p.z - oz) < Math.abs(SK.v) * dt * 0.4) SK.v *= 0.2; // упёрся в стену
  if (p.y <= g + 0.02 && P.vel.y <= 0.01) { p.y = g; P.vel.y = 0; P.grounded = true; }
  else if (P.grounded && p.y - g < 0.7 && P.vel.y <= 0) { p.y = g; P.vel.y = 0; } // прилипание на спусках
  else P.grounded = false;
  if (p.y < g) p.y = g;

  // поворот и анимация модели
  const hs = Math.hypot(P.vel.x, P.vel.z);
  if (hs > 0.3 && !rb && !(weaponReady() && (P.aiming || P.fireT > 0 || aimTarget))) { const target = Math.atan2(P.vel.x, P.vel.z); let d = target - heroYaw; d = Math.atan2(Math.sin(d), Math.cos(d)); heroYaw += d * Math.min(1, 12 * dt); }
  hero.rotation.y = heroYaw;
  walkPhase += hs * dt * 1.9; const sw = P.grounded ? Math.sin(walkPhase) * Math.min(1, hs / 5) * 0.8 : 0.25;
  legL.rotation.x = sw; legR.rotation.x = -sw; armL.rotation.x = -sw * 0.8; armR.rotation.x = sw * 0.8;
  if (P.gliding) { armL.rotation.x = armR.rotation.x = Math.PI; armL.rotation.z = 0.3; armR.rotation.z = -0.3; } else { armL.rotation.z = armR.rotation.z = 0; }
  animateHero(dt, carry && carry.kind === 'bike' ? 0 : hs, P.grounded);
  updateGhost(); updateIndoor(dt); updateMobs(dt); updateExtra(dt);
  body.rotation.x += ((P.swimming ? 1.1 : P.gliding ? 0.35 : 0) - body.rotation.x) * Math.min(1, 8 * dt);
  glider.visible = P.gliding; flame.visible = flame2.visible = P.jetting && !!heroModel; if (!heroModel) flame.visible = P.jetting; flame.scale.y = 0.8 + Math.random() * 0.5; flame2.scale.y = 0.8 + Math.random() * 0.5;

  // сундуки и кристаллы
  for (const c of chests) {
    if (c.open) { c.pivot.rotation.x += (-1.9 - c.pivot.rotation.x) * Math.min(1, 4 * dt); continue; }
    if (c.g.position.distanceToSquared(p) < 2.4 * 2.4) { c.open = true; P.treasures++; if (typeof sfx === 'function') sfx('lvl'); toast(`Сокровище найдено! ${P.treasures}/${chests.length}`); }
  }
  for (const c of crystals) {
    c.m.rotation.y += dt * 1.5;
    if (c.t > 0) { c.t -= dt; if (c.t <= 0) c.m.visible = true; continue; }
    if (c.m.position.distanceToSquared(p) < 2.2 * 2.2) { if (P.fuel > 100 - CRYS + 0.01 && !P.inf) { if (typeof invGive !== 'function' || !invGive('crystal')) continue; c.m.visible = false; c.t = 90; toast(`💎 Джетпак полный — кристалл в сумку (${invCount('crystal')})`); continue; } c.m.visible = false; c.t = 90; P.fuel = Math.min(100, P.fuel + CRYS); toast(`💎 Кристалл в джетпак: ${fuelCr()}/20`); }
  }
  if (p.y < -20 && !P.indoors) { p.set(spawn[0], groundY(...spawn) + 1, spawn[1]); P.vel.set(0, 0, 0); }

  // камера с упором в землю
  const piv = new THREE.Vector3(p.x, p.y + (heroModel ? HERO_H * 0.82 : 1.6), p.z);
  const aim = aimingNow(); $('xhair').style.display = aim && !aimTarget ? 'block' : 'none';
  P.aimK = (P.aimK || 0) + ((aim ? 1 : 0) - (P.aimK || 0)) * Math.min(1, 8 * dt); // плавный переход к камере у плеча
  const fp = CAM.shoulder === 2; // от первого лица
  { const sh = (fp ? 0 : CAM.shoulder < 0 ? -1.35 : CAM.shoulder === 0 ? 0.45 : 1.35) * P.aimK; /* справа, слева или почти по центру */ piv.x += Math.cos(camYaw) * sh; piv.z -= Math.sin(camYaw) * sh; piv.y += 0.15 * P.aimK; }
  const cdist = camDist + (Math.min(camDist, 3.2) - camDist) * P.aimK;
  const cd = P.indoors ? indoorCam(piv, cdist) : camBlock(piv, cdist); // камера не уходит за стены
  const cx = piv.x + Math.sin(camYaw) * Math.cos(camPitch) * cd, cz = piv.z + Math.cos(camYaw) * Math.cos(camPitch) * cd;
  let cy = piv.y + Math.sin(camPitch) * cd; cy = P.indoors ? Math.max(cy, IN_Y + 0.4) : Math.max(cy, groundY(cx, cz) + 0.6);
  camera.position.set(cx, cy, cz); camera.lookAt(piv);
  if (P.aimK > 0.01) { // в прицеле камера стоит у плеча и только поворачивается: можно смотреть и вверх, и вниз
    const k = P.aimK, ch = Math.cos(camPitch); let ax = piv.x + Math.sin(camYaw) * cd * 0.95; let az = piv.z + Math.cos(camYaw) * cd * 0.95;
    let ay = piv.y + 0.25 + Math.max(0, Math.sin(camPitch)) * 1.2; if (!P.indoors) ay = Math.max(ay, groundY(ax, az) + 0.5);
    if (fp) { ax = p.x - Math.sin(camYaw) * 0.42 + Math.cos(camYaw) * 0.08; az = p.z - Math.cos(camYaw) * 0.42 - Math.sin(camYaw) * 0.08; ay = p.y + HERO_H * 0.9; } // глаза чуть впереди лица: видно руки и оружие
    camera.position.set(cx + (ax - cx) * k, cy + (ay - cy) * k, cz + (az - cz) * k);
    _wv.set(piv.x - Math.sin(camYaw) * ch * 20, piv.y - Math.sin(camPitch) * 20, piv.z - Math.cos(camYaw) * ch * 20);
    _wv2.copy(piv).lerp(_wv, k); camera.lookAt(_wv2);
  }
  cutCamera();
  if (window.TCH) { const cp = camera.position; for (const c of TCH) { const h = Math.hypot(c.x - cp.x, c.z - cp.z) < 400; if (c.hi.visible !== h) { c.hi.visible = h; c.lo.visible = !h; } } }
  skyMesh.position.copy(camera.position);
  sun.position.set(p.x - 300, p.y + 500, p.z - 220); sun.target.position.copy(p); sun.target.updateMatrixWorld();

  // отсечение растительности по дистанции
  if (!P.indoors) updatePineLOD(p);
  if (!P.indoors) for (const im of chunkMeshes) { const d = Math.hypot(im.userData.c.x - p.x, im.userData.c.z - p.z); im.visible = d < (im.userData.kind === 2 ? 220 : 480); }

  // HUD
  regionT -= dt; if (regionT <= 0) { regionT = 0.5; $('region').textContent = P.indoors ? (P.indoors === 'crypt' ? 'Крипта' : P.indoors === 'home' ? 'Дом Матвея' : P.indoors === 'garage' ? 'Подвал' : inR(R_G2, p.x, p.z) ? 'Гараж' : 'Туннель') : regionAt(p.x / S, p.z / S); $('tre').textContent = `Сокровища: ${P.treasures}/${chests.length}`; $('hpT').textContent = `ХП ${Math.round(P.hp)}/${P.hpMax}`; $('hpFill').style.width = (100 * P.hp / P.hpMax) + '%'; $('quest').style.setProperty('--qy', ($('hud').offsetHeight + 18) + 'px'); $('markT').textContent = mark && mark.space === (P.indoors || 'out') ? `Метка: ${Math.round(Math.hypot(mark.x - p.x, mark.z - p.z))} м` : ''; }
  mapT -= dt; if (mapT <= 0) { mapT = bigMap ? 0.2 : 0; drawMap(); } // миникарта каждый кадр — плавно
  $('fuel').style.width = P.fuel + '%'; $('fuelT').textContent = `💎 ${fuelCr()}/20`;
  if (toastT > 0) { toastT -= dt; if (toastT <= 0) $('toast').style.opacity = 0; }
}

// ================= запуск =================
let last = 0, running = false;
function loop(t) {
  const dt = Math.min(0.05, (t - last) / 1000 || 0.016); last = t;
  if (running) { try { update(dt); if (window.BUHLO) BUHLO.emit('update', dt, t / 1000); } catch (e) { if (!loop.err) { loop.err = 1; console.error('ошибка в кадре', e); } } } // одна ошибка не должна останавливать игру
  renderer.render(scene, camera);
  requestAnimationFrame(loop);
}
let si = 0;
function runSteps() {
  if (si >= steps.length) {
    worldReady = true; buhloInit();
    hero.position.set(spawn[0], groundY(...spawn) + 0.5, spawn[1]);
    camYaw = Math.PI; // смотреть на север, на цитадель
    $('ptext').textContent = 'Мир готов'; $('pbar').style.width = '100%';
    const go = $('go'); go.disabled = false;
    go.onclick = () => { $('start').style.display = 'none'; running = true; if (typeof loadGame === 'function') loadGame(); goFull(); };
    update(0.016); requestAnimationFrame(loop);
    return;
  }
  const [name, fn] = steps[si]; $('ptext').textContent = name + '…';
  setTimeout(() => { fn(); si++; $('pbar').style.width = (si / steps.length * 100) + '%'; runSteps(); }, 30);
}
// ================= изба: комната внутри, туннель и выход через будку =================
// Внутренние места стоят далеко в стороне от острова и ниже моря. Когда герой внутри,
// весь остальной мир прячется, видно только комнату или туннель.
const IN_Y = -100;
const GAR = { x: -900, z: -900, k: 22, sx: -0.5, sz: 0.6 }; // дверь модели 0.113 ед. высотой → 2.5 м                 // гараж-комната, масштаб модели
const TUN = { x0: -940, z: -600, k: 0.0005, n: 30, J: 9 }; // длинный туннель из 30 кусков трубы вдоль +x, кусок J — развилка
TUN.L = 15860 * TUN.k;                                    // длина одного куска, м
TUN.end = TUN.x0 + TUN.n * TUN.L;
TUN.gate = TUN.x0 + (TUN.n - 2) * TUN.L;                   // ворота перед последними двумя кусками
const BR = { x: TUN.x0 + (TUN.J + 0.5) * TUN.L, z0: TUN.z + 2.8, n: 4 }; BR.z1 = BR.z0 + BR.n * TUN.L; // ответвление к гаражу, вдоль +z
const G2 = { x: BR.x, z: BR.z1 + 5.85 };                    // гараж в конце ответвления, развёрнут: его задние ворота (z модели 5.1–5.4) смотрят в трубу
const R_MAIN = [TUN.x0 + 0.9, TUN.end - 0.9, TUN.z - 2.1, TUN.z + 2.1], R_ROOM = [BR.x - TUN.L / 2 + 0.5, BR.x + TUN.L / 2 - 0.5, TUN.z - 2.5, TUN.z + 2.5];
const R_G2 = [G2.x - 2.85, G2.x + 4.75, G2.z - 5.0, G2.z + 4.05];
const R_BR = () => [BR.x - 1.9, BR.x + 1.9, TUN.z, BR.z1 + (ind.g2up > 2.6 ? 1.4 : -0.45)];
const inR = (r, x, z, e = 0) => x >= r[0] - e && x <= r[1] + e && z >= r[2] - e && z <= r[3] + e;
function clampTun(p) { // туннель = несколько прямоугольников; держим героя внутри их объединения
  const rs = [R_MAIN, R_ROOM, R_BR(), R_G2]; if (rs.some(r => inR(r, p.x, p.z))) return;
  let bx = p.x, bz = p.z, bd = 1e9;
  for (const r of rs) { const x = Math.max(r[0], Math.min(r[1], p.x)), z = Math.max(r[2], Math.min(r[3], p.z)), d = (x - p.x) ** 2 + (z - p.z) ** 2; if (d < bd) { bd = d; bx = x; bz = z; } }
  p.x = bx; p.z = bz;
}
function tunCamOk(x, y, z) { const h = y - IN_Y;
  if (inR(R_G2, x, z, 0.1)) return h < 3.9;
  if (inR(R_ROOM, x, z, 0.4)) return h < 4.8;
  if (Math.abs(x - BR.x) < 2.6 && z > TUN.z && z < BR.z1 + 0.6) return Math.hypot(x - BR.x, Math.max(0, h - 2.2)) < 2.4 && h < 5.2;
  if (x > TUN.x0 && x < TUN.end) return Math.hypot(z - TUN.z, Math.max(0, h - 2.2)) < 2.4 && h < 5.2;
  return false; }
const BOOTH = { rot: HILL.rot, k: 0.22 }; { const ox = -5.45 * BOOTH.k, oz = -2 * BOOTH.k; BOOTH.x = HILL.x - (ox * HILL.c + oz * HILL.s); BOOTH.z = HILL.z - (-ox * HILL.s + oz * HILL.c); } // дверь бункера — в точке HILL; // у модели будки дверь на стороне +x, в точке (-5.5, 2) ед.
const ind = { ready: false, garage: null, garMeshes: [], g2Meshes: [], g2door: null, tunnel: null, acts: [], hidden: [], red: null, gates: null, exitIn: null, boothDoor: null, light: null };
const ist = { red: false, gates: false, exit: false, g2: false };
const itemRoot = new THREE.Group(); scene.add(itemRoot); // тележка, бочки, кейсы
const _rc = new THREE.Raycaster(), _o = new THREE.Vector3(), _d = new THREE.Vector3();

// --- переход внутрь и наружу ---
function setInside(kind) {
  const was = !!P.indoors; P.indoors = kind;
  if (kind && !was) {
    ind.hidden = [];
    for (const o of scene.children) if (o.visible && !o.isLight && o !== hero && o !== itemRoot && o !== ind.garage && o !== ind.tunnel && o !== ind.home && o !== ind.crypt && o !== mobRoot && o !== sun.target) { o.visible = false; ind.hidden.push(o); }
    ind.bg = scene.background; scene.background = new THREE.Color(0x050506);
    ind.fog = [scene.fog.color.clone(), scene.fog.near, scene.fog.far]; scene.fog.color.set(0x050506); scene.fog.near = 30; scene.fog.far = 120;
    ind.light.visible = true; P.gliding = false; P.jetting = false;
  } else if (!kind && was) {
    for (const o of ind.hidden) o.visible = true; ind.hidden = [];
    scene.background = ind.bg; scene.fog.color.copy(ind.fog[0]); scene.fog.near = ind.fog[1]; scene.fog.far = ind.fog[2];
    ind.light.visible = false;
  }
}
function showInside(kind) { if (ind.home) ind.home.visible = kind === 'home'; if (ind.crypt) ind.crypt.visible = kind === 'crypt'; ind.garage.visible = kind === 'garage'; ind.tunnel.visible = kind === 'tunnel'; }
function placeHero(x, y, z, yaw) { hero.position.set(x, y, z); P.vel.set(0, 0, 0); heroYaw = yaw; camYaw = yaw + Math.PI; P.grounded = true; }
function hutFront(d) { const y = yards[4]; return [y.x + Math.sin(y.rot) * d, y.z + Math.cos(y.rot) * d, y.rot]; }
function goGarage() { setInside('garage'); showInside('garage'); const [x, , z] = garW(GAR.sx, 0, GAR.sz); placeHero(x, IN_Y, z, 0); toast('Подвал Матвея. Красную дверь открывает кнопка на стене'); }
function goHut() { setInside(null); showInside(null); const [x, z, r] = hutFront(4.4 * HUT_K + 2.2); placeHero(x, groundY(x, z) + 0.2, z, r); }
function goTunnelStart() { setInside('tunnel'); showInside('tunnel'); placeHero(TUN.x0 + 2, IN_Y, TUN.z, Math.PI / 2); }
function goRedDoor() { setInside('garage'); showInside('garage'); const [x, , z] = garW(-0.634, 0, 0.75); placeHero(x, IN_Y, z, Math.PI); }
function goTunnelExit() { setInside('tunnel'); showInside('tunnel'); placeHero(TUN.end - 2.5, IN_Y, TUN.z, -Math.PI / 2); }
function goBooth() { setInside(null); showInside(null); const [x, z] = boothFront(2.2); placeHero(x, groundY(x, z) + 0.2, z, BOOTH.rot - Math.PI / 2 + Math.PI); }
const garW = (lx, ly, lz) => [GAR.x + lx * GAR.k, IN_Y + (ly + 0.234) * GAR.k, GAR.z + lz * GAR.k];
function boothLocal(lx, lz) { const c = Math.cos(BOOTH.rot), s = Math.sin(BOOTH.rot); return [BOOTH.x + lx * c + lz * s, BOOTH.z - lx * s + lz * c]; } // метры в осях будки
function boothFront(d) { return boothLocal(-5.45 * BOOTH.k + d, -2 * BOOTH.k); } // d метров перед дверью будки

// --- физика внутри ---
function rayHit(ox, oy, oz, dx, dy, dz, far, list = ind.garMeshes) { _rc.set(_o.set(ox, oy, oz), _d.set(dx, dy, dz).normalize()); _rc.far = far; const h = _rc.intersectObjects(list, false)[0]; return h ? h.distance : Infinity; }
function wallSlide(p, ox, oz, list) { // упёрлись в стену — двигаемся только вдоль неё
  const mx = p.x - ox, mz = p.z - oz; if (Math.hypot(mx, mz) < 1e-4) return;
  const blocked = (ax, az) => { const l = Math.hypot(ax, az); if (l < 1e-5) return false; for (const h of [0.5, 1.5]) if (rayHit(ox, p.y + h, oz, ax, 0, az, l + 0.4, list) < l + 0.4) return true; return false; };
  if (blocked(mx, mz)) { if (!blocked(mx, 0)) p.z = oz; else if (!blocked(0, mz)) p.x = ox; else { p.x = ox; p.z = oz; } }
}
function indoorPhys(p, ox, oz) {
  let g = IN_Y;
  if (P.indoors === 'home') { homePhys(p); return IN_Y; }
  if (P.indoors === 'crypt') { cryptPhys(p, ox, oz); return IN_Y; }
  if (P.indoors === 'base') return IN_Y;
  if (P.indoors === 'garage') {
    const mx = p.x - ox, mz = p.z - oz, md = Math.hypot(mx, mz);
    if (md > 1e-4) { // упёрлись в стену — двигаемся только вдоль неё
      const blocked = (ax, az) => { const l = Math.hypot(ax, az); if (l < 1e-5) return false; for (const h of [0.5, 1.5]) if (rayHit(ox, p.y + h, oz, ax, 0, az, l + 0.4) < l + 0.4) return true; return false; };
      if (blocked(mx, mz)) { if (!blocked(mx, 0)) p.z = oz; else if (!blocked(0, mz)) p.x = ox; else { p.x = ox; p.z = oz; } }
    }
    const down = rayHit(p.x, p.y + 1.2, p.z, 0, -1, 0, 6); if (down < 6) g = p.y + 1.2 - down; if (g < IN_Y - 0.5 || g > p.y + 0.8) g = IN_Y;
  } else {
    if (inR(R_G2, ox, oz, 0.3)) wallSlide(p, ox, oz, ind.g2Meshes); // в гараже — стены и вещи модели
    clampTun(p);
  }
  pushOut(p, p.y, p.y + HERO_H); // закрытые двери и стены-перегородки
  return g;
}
function indoorCam(piv, dist) {
  const dx = Math.sin(camYaw) * Math.cos(camPitch), dz = Math.cos(camYaw) * Math.cos(camPitch), dy = Math.sin(camPitch);
  let d = dist;
  if (P.indoors === 'home') { const h = rayHit(piv.x, piv.y, piv.z, dx, dy, dz, dist, ind.homeMeshes); if (h < dist) d = Math.max(0.8, h - 0.3);
    const m = 0.3, lim = (p, v, lo, hi) => v > 1e-4 ? (hi - m - p) / v : v < -1e-4 ? (lo + m - p) / v : 1e9; // камера не вылезает за стены и потолок
    d = Math.max(0.6, Math.min(d, lim(piv.x, dx, HOME.x - HOME.w / 2, HOME.x + HOME.w / 2), lim(piv.z, dz, HOME.z - HOME.d / 2, HOME.z + HOME.d / 2), lim(piv.y, dy, IN_Y, IN_Y + HOME.h))); }
  else if (P.indoors === 'garage') { const h = rayHit(piv.x, piv.y, piv.z, dx, dy, dz, dist); if (h < dist) d = Math.max(1.2, h - 0.4); }
  else if (P.indoors === 'crypt') { const h = rayHit(piv.x, piv.y, piv.z, dx, dy, dz, dist, CRYPT.meshes); if (h < dist) d = Math.max(0.8, h - 0.35); if (dy > 1e-4) d = Math.max(0.6, Math.min(d, (IN_Y + CRYPT.H - 0.3 - piv.y) / dy)); }
  else { for (let t = 0.5; t < d; t += 0.25) { if (!tunCamOk(piv.x + dx * t, piv.y + dy * t, piv.z + dz * t)) { d = Math.max(1.2, t - 0.3); break; } }
    if (inR(R_G2, hero.position.x, hero.position.z, 0.3)) { const h = rayHit(piv.x, piv.y, piv.z, dx, dy, dz, d, ind.g2Meshes); if (h < d) d = Math.max(1.2, h - 0.4); } }
  return Math.min(d, camBlock(piv, d));
}

// --- общие части ---
const DARK = new THREE.MeshLambertMaterial({ color: 0x2b2a28 }), BLACK = new THREE.MeshBasicMaterial({ color: 0x000000 });
function act(x, z, y, label, can, fn, r = 2.4) { ind.acts.push({ x, z, y, label, can, fn, r }); }
function swingDoor(model) { // створки двери с домофоном поворачиваются на петлях
  const leaves = []; model.updateMatrixWorld(true);
  model.traverse(o => { if (o.isMesh && /GlavnajaDvier|VtorajaDvier/.test(o.name + (o.parent ? o.parent.name : ''))) leaves.push(o); });
  const out = [];
  for (const m of leaves) {
    const main = /Glavnaja/.test(m.name + m.parent.name); m.geometry.computeBoundingBox();
    const rel = new THREE.Matrix4().copy(model.matrixWorld).invert().multiply(m.matrixWorld), b = m.geometry.boundingBox.clone().applyMatrix4(rel); // в осях модели
    const piv = new THREE.Group(); model.add(piv); piv.position.set((b.min.x + b.max.x) / 2, 0, main ? b.min.z : b.max.z); piv.updateMatrixWorld(true);
    piv.attach(m); out.push({ piv, sign: main ? -1 : 1 });
  }
  return out;
}
function openSwing(arr, open) { for (const l of arr) l.target = open ? l.sign * 1.75 : 0; }
function animSwing(arr, dt) { for (const l of arr) { const t = l.target || 0; l.piv.rotation.y += (t - l.piv.rotation.y) * Math.min(1, 3 * dt); } }
async function loadModel(file) { return (await loadGLB(file)).scene; }
function prepModel(o) { o.traverse(m => { if (m.isMesh) { m.frustumCulled = false; lambertize(m); m.material.side = THREE.DoubleSide; } }); return o; }
function button(x, y, z, rotY, proto) { // кнопка на стене (модель кнопки, увеличенная)
  const b = proto.clone(); b.position.set(x, y, z); b.rotation.y = rotY; b.scale.setScalar(4); return b;
}

// --- сборка ---
(async () => {
  await null; await whenWorld();
  try {
    ind.light = new THREE.PointLight(0xfff0d0, 0.55, 30); ind.light.visible = false; scene.add(ind.light);
    const btnProto = prepModel(await loadModel('button.txt'));
    // комната (гараж)
    const gar = prepModel(await loadModel('garage.txt')); gar.scale.setScalar(GAR.k); gar.position.set(GAR.x, IN_Y + 0.234 * GAR.k, GAR.z);
    const groot = new THREE.Group(); groot.add(gar); groot.visible = true; scene.add(groot); ind.garage = groot; groot.updateMatrixWorld(true);
    gar.traverse(m => { if (m.isMesh && !/Lights/.test(m.name + (m.parent ? m.parent.name : ''))) ind.garMeshes.push(m); }); ind.garBox = new THREE.Box3().setFromObject(gar);
    // выход из избы: светлое кольцо на полу в точке появления
    { const ring = new THREE.Mesh(new THREE.RingGeometry(0.8, 1.1, 32), new THREE.MeshBasicMaterial({ color: 0x66e0ff, side: THREE.DoubleSide })); ring.rotation.x = -Math.PI / 2; const [rx, , rz] = garW(GAR.sx, 0, GAR.sz - 0.06); ring.position.set(rx, IN_Y + 0.05, rz); groot.add(ring);
      act(rx, rz, IN_Y, 'Подняться в дом', () => P.indoors === 'garage', () => goHome(true)); }
    // красная дверь: своя створка поверх двери модели, за ней темнота
    { const [x, y, z] = garW(-0.6335, -0.234, 0.815), w = 0.05 * GAR.k, h = 0.114 * GAR.k;
      const back = new THREE.Mesh(new THREE.PlaneGeometry(w, h), BLACK); back.position.set(x, y + h / 2, z + 0.12); back.rotation.y = Math.PI; groot.add(back);
      const piv = new THREE.Group(); piv.position.set(x - w / 2, y, z - 0.02); groot.add(piv);
      const leaf = new THREE.Mesh(new THREE.BoxGeometry(w, h, 0.12), new THREE.MeshLambertMaterial({ color: 0xa8261e })); leaf.position.set(w / 2, h / 2, 0); piv.add(leaf);
      const hnd = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.25, 0.12), new THREE.MeshLambertMaterial({ color: 0xd8d0c0 })); hnd.position.set(w - 0.15, 1.05, -0.1); leaf.add(hnd);
      ind.red = { piv };
      groot.add(button(x + w / 2 + 0.7, y + 1.45, z - 0.05, Math.PI / 2, btnProto));
      act(x + w / 2 + 0.7, z - 0.6, IN_Y, 'Нажать кнопку', () => P.indoors === 'garage' && !ist.red, () => { ist.red = true; toast('Красная дверь открылась'); });
      act(x, z - 0.9, IN_Y, 'Войти в туннель', () => P.indoors === 'garage' && ist.red, goTunnelStart, 1.8); }
    // туннель
    const troot = new THREE.Group(); scene.add(troot); ind.tunnel = troot;
    const tube = prepModel(await loadModel('tube.txt')); tube.updateMatrixWorld(true);
    const m4 = new THREE.Matrix4(), cx = -592, cz = -16;
    tube.traverse(o => { if (!o.isMesh) return; const geo = o.geometry.clone(); geo.applyMatrix4(o.matrixWorld);
      const im = new THREE.InstancedMesh(geo, o.material, TUN.n - 1 + BR.n); im.frustumCulled = false; let n = 0;
      for (let i = 0; i < TUN.n; i++) { if (i === TUN.J) continue; m4.makeScale(TUN.k, TUN.k, TUN.k); m4.setPosition(TUN.x0 + (i + 0.5) * TUN.L - cx * TUN.k, IN_Y - 340 * TUN.k, TUN.z - cz * TUN.k); im.setMatrixAt(n++, m4); }
      for (let i = 0; i < BR.n; i++) { m4.makeRotationY(-Math.PI / 2); m4.scale(new THREE.Vector3(TUN.k, TUN.k, TUN.k)); m4.setPosition(BR.x + cz * TUN.k, IN_Y - 340 * TUN.k, BR.z0 + (i + 0.5) * TUN.L - cx * TUN.k); im.setMatrixAt(n++, m4); }
      troot.add(im); });
    const cross = (x, gapW, gapH) => { // стена поперёк трубы, с проёмом или без
      const H = 7, W = 8;
      if (!gapW) { const b = new THREE.Mesh(new THREE.BoxGeometry(0.4, H, W), DARK); b.position.set(x, IN_Y - 1 + H / 2, TUN.z); troot.add(b); colBox(x, TUN.z, 0.2, W / 2, 0, IN_Y - 1, IN_Y + 8); return; }
      const side = (W - gapW) / 2;
      for (const s of [-1, 1]) { const b = new THREE.Mesh(new THREE.BoxGeometry(0.4, H, side), DARK); b.position.set(x, IN_Y - 1 + H / 2, TUN.z + s * (gapW / 2 + side / 2)); troot.add(b); colBox(x, TUN.z + s * (gapW / 2 + side / 2), 0.2, side / 2, 0, IN_Y - 1, IN_Y + 8); }
      const top = new THREE.Mesh(new THREE.BoxGeometry(0.4, H - 1 - gapH, gapW), DARK); top.position.set(x, IN_Y + gapH + (H - 1 - gapH) / 2, TUN.z); troot.add(top);
    };
    cross(TUN.x0 + 0.3, 0, 0); cross(TUN.end - 0.3, 2.1, 3.15); cross(TUN.gate, 2.1, 3.15);
    // развилка: бетонная камера вместо одного куска трубы, вбок уходит ответвление к гаражу
    const CON = new THREE.MeshLambertMaterial({ color: 0x77736b });
    const box = (w, h, d, x, y, z, m = CON) => { const b = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), m); b.position.set(x, y, z); troot.add(b); return b; };
    const wallXY = (z, cx, W, H, gw, gh) => { const side = (W - gw) / 2; // стена поперёк ответвления, с проёмом gw × gh
      for (const sgn of [-1, 1]) box(side, H, 0.4, cx + sgn * (gw / 2 + side / 2), IN_Y - 1 + H / 2, z, DARK);
      box(gw, H - 1 - gh, 0.4, cx, IN_Y + gh + (H - 1 - gh) / 2, z, DARK); };
    { const L = TUN.L, W = 5.6, H = 5;
      box(L, 0.2, W, BR.x, IN_Y - 0.1, TUN.z); box(L, 0.3, W, BR.x, IN_Y + H, TUN.z); box(L, H, 0.3, BR.x, IN_Y + H / 2, TUN.z - W / 2);
      for (const sgn of [-1, 1]) box((L - 4.4) / 2, H, 0.3, BR.x + sgn * (L / 2 - (L - 4.4) / 4), IN_Y + H / 2, TUN.z + W / 2);
      box(4.4, H - 4.4, 0.3, BR.x, IN_Y + 4.4 + (H - 4.4) / 2, TUN.z + W / 2);
      cross(BR.x - L / 2, 4.4, 4.4); cross(BR.x + L / 2, 4.4, 4.4);
      const lamp = new THREE.Mesh(new THREE.BoxGeometry(1.6, 0.08, 0.25), new THREE.MeshBasicMaterial({ color: 0xfff3c8 })); lamp.position.set(BR.x, IN_Y + H - 0.1, TUN.z); troot.add(lamp);
      // табличка над проёмом
      const c = document.createElement('canvas'); c.width = 256; c.height = 64; const g = c.getContext('2d'); g.fillStyle = '#e8c33a'; g.fillRect(0, 0, 256, 64); g.fillStyle = '#222'; g.font = 'bold 40px sans-serif'; g.textAlign = 'center'; g.fillText('ГАРАЖ →', 128, 47);
      const sign = new THREE.Mesh(new THREE.PlaneGeometry(1.6, 0.4), new THREE.MeshBasicMaterial({ map: new THREE.CanvasTexture(c) })); sign.position.set(BR.x, IN_Y + 4.65, TUN.z + W / 2 - 0.17); sign.rotation.y = Math.PI; troot.add(sign); }
    // гараж в конце ответвления
    { const g2 = await loadModel('gar2.txt'); let door = null;
      g2.traverse(m => { if (m.isMesh) m.userData.mat = m.material.name; }); prepModel(g2);
      g2.position.set(G2.x, IN_Y, G2.z); g2.rotation.y = Math.PI; troot.add(g2); g2.updateMatrixWorld(true);
      g2.traverse(m => { if (!m.isMesh) return; const n = m.userData.mat || ''; if (n === 'GATE') door = m; else if (!/Floor|lights|cables|ALUMNUM/.test(n)) ind.g2Meshes.push(m); });
      ind.g2door = door; ind.g2up = 0; ind.g2y0 = door ? door.position.y : 0;
      wallXY(BR.z1 + 0.05, BR.x, 9, 7, 4.6, 3.8);
      const toggle = () => { ist.g2 = !ist.g2; toast(ist.g2 ? 'Ворота гаража поднимаются' : 'Ворота гаража опускаются'); };
      troot.add(button(BR.x + 1.75, IN_Y + 1.45, BR.z1 - 1.0, Math.PI, btnProto));
      act(BR.x + 1.1, BR.z1 - 1.0, IN_Y, 'Нажать кнопку', () => P.indoors === 'tunnel', toggle, 1.6);
      troot.add(button(G2.x - 2.75, IN_Y + 1.45, G2.z - 4.95, Math.PI / 2, btnProto));
      act(G2.x - 2.75, G2.z - 4.2, IN_Y, 'Нажать кнопку', () => P.indoors === 'tunnel', toggle, 1.6);
      const gl = new THREE.PointLight(0xfff4dd, 0.6, 14); gl.position.set(G2.x - 1, IN_Y + 3.3, G2.z); troot.add(gl);
      await loadItems();
      mkItem('truck', ...g2w(0.6, -0.6), Math.PI, true); mkItem('barrel', ...g2w(2.0, -1.9), 0, true); mkItem('case', ...g2w(-0.9, -2.6), Math.PI, true);
      mkItem('bike', ...g2w(-1.3, 1.6), Math.PI, true); mkItem('barrel', ...g2w(0.2, 3.0), 0, true);
      // снаряжение на полу гаража
      mkItem('canister', ...g2w(1.6, 2.4), 0.3, true); mkItem('canister', ...g2w(2.0, 2.4), -0.2, true);
      mkItem('pistol', ...g2w(0.5, 0.9), 0.4, true); mkItem('magp', ...g2w(0.75, 0.9), 0, true); mkItem('magp', ...g2w(0.88, 0.9), 0, true);
      mkItem('ak', ...g2w(0.6, 1.45), 1.2, true); mkItem('magak', ...g2w(1.15, 1.5), 0, true); mkItem('magak', ...g2w(1.3, 1.5), 0, true);
      mkItem('c4', ...g2w(1.65, 1.0), Math.PI, true); mkItem('repair', ...g2w(1.6, 1.6), 0.5, true); mkItem('backpack', ...g2w(0.6, 2.2), Math.PI, true); }
    // у начала туннеля — красная дверь назад в комнату
    { const d = new THREE.Mesh(new THREE.BoxGeometry(0.15, 2.6, 2.4), new THREE.MeshLambertMaterial({ color: 0xa8261e })); d.position.set(TUN.x0 + 0.55, IN_Y + 1.3, TUN.z); troot.add(d);
      act(TUN.x0 + 1.4, TUN.z, IN_Y, 'Вернуться в избу', () => P.indoors === 'tunnel', goRedDoor); }
    // ворота и выходная дверь — модель двери с домофоном
    const doorProto = prepModel(await loadModel('door.txt'));
    const mkDoor = (x, rotY, s) => { const d = doorProto.clone(true); d.scale.setScalar(s); d.position.set(x, IN_Y, TUN.z); d.rotation.y = rotY; troot.add(d); d.updateMatrixWorld(true); return d; };
    const gate = mkDoor(TUN.gate, Math.PI, 1.5); ind.gates = { leaves: swingDoor(gate), col: colBox(TUN.gate, TUN.z, 0.2, 1.1, 0, IN_Y - 1, IN_Y + 3.2) };
    const ex = mkDoor(TUN.end - 0.3, Math.PI, 1.5); ind.exitIn = { leaves: swingDoor(ex), col: colBox(TUN.end - 0.3, TUN.z, 0.2, 1.1, 0, IN_Y - 1, IN_Y + 3.2) };
    const openGates = () => { if (ist.gates) return; ist.gates = true; openSwing(ind.gates.leaves, true); removeCol(ind.gates.col); toast('Ворота открылись'); };
    for (const s of [-1, 1]) { troot.add(button(TUN.gate + s * 0.35, IN_Y + 1.45, TUN.z + 1.75, Math.PI / 2, btnProto));
      act(TUN.gate + s * 0.9, TUN.z + 1.6, IN_Y, 'Нажать кнопку', () => P.indoors === 'tunnel' && !ist.gates, openGates); }
    troot.add(button(TUN.end - 0.55, IN_Y + 1.45, TUN.z - 1.75, -Math.PI / 2, btnProto));
    act(TUN.end - 1.2, TUN.z - 1.6, IN_Y, 'Нажать кнопку', () => P.indoors === 'tunnel' && !ist.exit, () => openExit('Дверь на выход открылась'));
    act(TUN.end - 1.0, TUN.z, IN_Y, 'Выйти наружу', () => P.indoors === 'tunnel' && ist.exit, goBooth, 1.6);
    troot.visible = true;
    // горка с выемкой под бункер (свой подробный кусок земли вместо вырезанного в рельефе)
    { const W = HILL.X1 - HILL.X0, Hh = 2 * HILL.Z, g = new THREE.PlaneGeometry(W, Hh, Math.round(W * 2), Math.round(Hh * 2)); g.rotateX(-Math.PI / 2); const pa = g.attributes.position, col = [];
      for (let i = 0; i < pa.count; i++) { const lx = pa.getX(i) + (HILL.X0 + HILL.X1) / 2, lz = pa.getZ(i), wx = HILL.x + lx * HILL.c + lz * HILL.s, wz = HILL.z - lx * HILL.s + lz * HILL.c, ad = hillAdd(lx, lz);
        pa.setXYZ(i, lx, hAt(wx / S, wz / S) * MAXH + ad, lz); const k = 1 - 0.04 * ad; col.push(k, k, k * 0.95); }
      const uv = g.attributes.uv; for (let i = 0; i < pa.count; i++) uv.setXY(i, pa.getX(i) / 4, pa.getZ(i) / 4);
      g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.computeVertexNormals();
      const gt = groundTex.grass.value.clone(); gt.needsUpdate = true; gt.wrapS = gt.wrapT = THREE.MirroredRepeatWrapping;
      const pm = new THREE.Mesh(g, new THREE.MeshLambertMaterial({ map: gt, vertexColors: true })); pm.position.set(HILL.x, 0, HILL.z); pm.rotation.y = HILL.rot; scene.add(pm); }
    // будка-выход на поверхности
    const booth = prepModel(await loadModel('booth.txt')); const bg = new THREE.Group(); bg.add(booth); booth.scale.setScalar(BOOTH.k); booth.rotation.x = Math.PI; // скан будки лежит вверх ногами
    const by = groundY(BOOTH.x, BOOTH.z); bg.position.set(BOOTH.x, by + 20.6 * BOOTH.k - 0.15, BOOTH.z); bg.rotation.y = BOOTH.rot; scene.add(bg);
    { const [cx, cz] = boothLocal(-9.3 * BOOTH.k, -2 * BOOTH.k); colBox(cx, cz, 3.9 * BOOTH.k, 12 * BOOTH.k, BOOTH.rot, by - 1, by + 7); }
    const od = doorProto.clone(true); od.scale.setScalar(1.55); const [dx, dz] = boothFront(0.12); od.position.set(dx, by, dz); od.rotation.y = BOOTH.rot; scene.add(od); od.updateMatrixWorld(true);
    ind.boothDoor = { leaves: swingDoor(od) };
    const [ax, az] = boothFront(1.3);
    act(ax, az, by, 'Ввести код', () => !P.indoors, openKeypad); // снаружи вход всегда по коду
    // вход в избу на хуторе
    const [hx, hz] = hutFront(4.4 * HUT_K + 1.0);
    act(hx, hz, groundY(hx, hz), 'Войти в дом', () => !P.indoors, () => goHome(false), 2.6);
    buildHome(); showInside(null); ind.ready = true; /* страницы Матвея отключены */
  } catch (e) { console.warn('изба/туннель не загрузились', e); }
})();
function openExit(msg) { if (ist.exit || !ind.exitIn || !ind.boothDoor) return; ist.exit = true; openSwing(ind.exitIn.leaves, true); openSwing(ind.boothDoor.leaves, true); removeCol(ind.exitIn.col); if (msg) toast(msg); }


// --- вещи: тележка, бочки, кейсы, байк, канистры, оружие, C4, рюкзак ---
const PK = 1.28;                         // мир масштабирован под героя 2,3 м
const items = []; let carry = null; const itemProto = {}; const _wv = new THREE.Vector3(), _wv2 = new THREE.Vector3();
const g2w = (lx, lz) => [G2.x - lx, IN_Y, G2.z - lz]; // точка в осях модели гаража 2 (он развёрнут на 180°)
// большие вещи носят руками или возят; маленькие кладут в инвентарь
const BIG = { truck: 1, barrel: 1, case: 1, bike: 1, canister: 1 };
const HGT = { barrel: 1.13, case: 0.56, canister: 0.64, truck: 1.8, bike: 1.4 };
const COLR = { barrel: 0.42, case: 0.62, canister: 0.3, truck: 0.45 }; // радиус столкновения
const WKG = { heal: 0.4, crystal: 0.3, medkit: 0.5, pistol: 0.9, ak: 3.6, magp: 0.3, magak: 0.8, c4: 1.5, repair: 3, backpack: 2 };
const NAMES = { heal: '🩹 Аптечка +40 ХП', crystal: '💎 Кристалл', medkit: '✚ Аптечка', pistol: '🔫 Пистолет G17', ak: '🔫 Автомат АК', magp: '▮ Магазин G17', magak: '▮ Магазин АК', c4: '💣 Взрывчатка C4', repair: '🔧 Ремнабор', backpack: '🎒 Рюкзак' };
const GUN = { pistol: { cap: 17, mag: 'magp', rate: 0.2, auto: false, dmg: 28 }, ak: { cap: 30, mag: 'magak', rate: 0.1, auto: true, dmg: 27 } };
const BIKE_HP = 1000, TANK = 100, L_PER_KM = 8;
async function loadItems() {
  if (itemProto.truck) return;
  const wrap = (o, k, ox, oy, oz) => { const g = new THREE.Group(); o.scale.setScalar(k); o.position.set(-ox * k, -oy * k, -oz * k); g.add(o); return g; };
  const ld = async f => prepModel(await loadModel(f));
  itemProto.truck = wrap(await ld('truck.txt'), PK, 0, 0, 0);
  itemProto.barrel = wrap(await ld('barrel.txt'), PK, 0, 0, 0);
  itemProto.bike = wrap(await ld('bike.txt'), PK, 0, 0, 0);
  const cm = await loadModel('case.txt'); cm.traverse(m => { if (m.isMesh && m.material.name === 'Case_Lid') m.userData.lid = true; });
  itemProto.case = wrap(prepModel(cm), 1.2 / 5.5, 0.09, 0.46, -0.555); cm.traverse(m => { if (m.isMesh) m.material.color.multiplyScalar(2.2); }); // текстура кейса очень тёмная
  try { itemProto.crystal = fitModel((await loadGLB('crystal.txt')).scene, 0.35, 'y'); } catch (e) {}
  const cn = await ld('canister.txt'); cn.traverse(m => { if (m.isMesh) m.material.color.set(0xb8281e); }); itemProto.canister = wrap(cn, PK * 1.28, 0, 0, 0);
  itemProto.backpack = wrap(await ld('backpack.txt'), 0.29 * PK, 0, 0, 0.14);
  itemProto.c4 = wrap(await ld('c4.txt'), 0.3 * PK, -0.52, 0.08, 0.05);
  const ak = await ld('ak.txt'); ak.traverse(m => { if (m.isMesh) m.material.color.setRGB(0.22, 0.2, 0.18); }); itemProto.ak = wrap(ak, PK, 0, -0.12, -0.1);
  itemProto.pistol = wrap(await ld('pistol.txt'), 0.16 * PK, 0, 0, 0);
  itemProto.magp = wrap(await ld('magp.txt'), 0.14 * PK, 0, 0, -1.7);
  { const g = new THREE.Group(), m = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.28, 0.11), new THREE.MeshLambertMaterial({ color: 0x8a4a22 })); m.position.y = 0.14; m.rotation.x = 0.25; g.add(m); g.scale.setScalar(PK); itemProto.magak = g; }
  { const g = new THREE.Group(), red = new THREE.MeshLambertMaterial({ color: 0xc8231e }), dk = new THREE.MeshLambertMaterial({ color: 0x222222 });
    const b = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.2, 0.2), red); b.position.y = 0.1; g.add(b);
    const h = new THREE.Mesh(new THREE.BoxGeometry(0.26, 0.04, 0.04), dk); h.position.y = 0.25; g.add(h);
    const c1 = new THREE.Mesh(new THREE.BoxGeometry(0.1, 0.03, 0.01), new THREE.MeshBasicMaterial({ color: 0xffffff })); c1.position.set(0, 0.11, 0.101); g.add(c1);
    const c2 = c1.clone(); c2.scale.set(0.3, 3.3, 1); g.add(c2); g.scale.setScalar(PK); itemProto.repair = g; }
  { const g = new THREE.Group(), w = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.18, 0.22), new THREE.MeshLambertMaterial({ color: 0xf2f2f2, emissive: 0x222222 })); w.position.y = 0.09; g.add(w); // аптечка: белая коробка с красным крестом
    const rm = new THREE.MeshBasicMaterial({ color: 0xe02030 }); for (const [sx, sz] of [[0.16, 0.05], [0.05, 0.16]]) { const c = new THREE.Mesh(new THREE.BoxGeometry(sx, 0.01, sz), rm); c.position.y = 0.185; g.add(c); } g.scale.setScalar(PK * 1.3); itemProto.heal = g; }
}
const newEntry = k => k === 'bow' ? { k, ammo: 12 } : k === 'pistol' ? { k, ammo: 17 } : k === 'ak' ? { k, ammo: 30 } : k === 'c4' ? { k, power: 500 + Math.round(Math.random() * 1000) } : k === 'backpack' ? { k, store: [] } : { k };
function mkItem(kind, x, y, z, rot, inside, entry) {
  if (!itemProto[kind]) return null;
  const g = new THREE.Group(), piv = new THREE.Group(); g.add(piv); const model = itemProto[kind].clone(true); piv.add(model);
  if (kind === 'bow' || kind === 'sword') { model.rotation.z = Math.PI / 2; model.position.y += 0.05; }
  if (kind === 'ak' || kind === 'pistol') { model.rotation.z = Math.PI / 2; model.position.y += kind === 'ak' ? 0.06 : 0.03; } // оружие лежит на боку
  g.position.set(x, y, z); g.rotation.y = rot; itemRoot.add(g);
  const it = { kind, g, piv, model, inside, on: null, cargo: null, fixed: false, opened: false, store: kind === 'case' ? ['crystal', 'crystal', 'crystal', 'medkit'].map(newEntry) : [], small: !BIG[kind] };
  if (it.small) it.entry = entry || newEntry(kind);
  if (kind === 'backpack') it.store = it.entry.store || (it.entry.store = []); // рюкзак — тоже хранилище, вещи остаются в нём
  if (kind === 'canister') it.fuel = 35;
  if (kind === 'bike') Object.assign(it, { fuel: 30, hp: BIKE_HP, odo: 0, eng: 0, spd: 0, slip: 0 }); // eng: 0 заглушен, 1 заводится, 2 работает
  if (kind === 'truck' || kind === 'bike') { it.strap = new THREE.Group(); it.strap.visible = false; piv.add(it.strap); }
  if (kind === 'case') { // крышка на петле сзади
    g.updateMatrixWorld(true); let lid = null; g.traverse(o => { if (o.userData.lid) lid = o; });
    if (lid) { const pv = new THREE.Group(); pv.position.set(0.09, 2.45, -1.74); lid.parent.add(pv); pv.updateMatrixWorld(true); pv.attach(lid); it.lid = pv; }
    it.loot = new THREE.Group(); it.loot.visible = false; piv.add(it.loot);
    if (itemProto.crystal) for (let i = 0; i < 3; i++) { const c = itemProto.crystal.clone(); c.position.set(-0.3 + i * 0.3, 0.32, 0); it.loot.add(c); }
  }
  items.push(it); return it;
}
function removeItem(it) { const i = items.indexOf(it); if (i >= 0) items.splice(i, 1); it.g.parent && it.g.parent.remove(it.g); if (carry === it) carry = null; }
const floorAt = (x, z, inside) => inside ? IN_Y : groundY(x, z);
function heroFwd() { return [Math.sin(heroYaw), Math.cos(heroYaw)]; }
const isVeh = it => it.kind === 'truck' || it.kind === 'bike';
const riding = () => carry && carry.kind === 'bike' ? carry : null;
const SEAT = 0.78 * PK, BIKE_F = 0.45, BKZ = -0.98, BKY = SEAT + 0.22; // сиденье байка; байк на 0,45 м впереди таза; груз сзади
const itemName = it => ({ barrel: 'бочку', case: 'кейс', canister: 'канистру' }[it.kind] || '');
function take(it) {
  if (it.on) { const t = it.on; unloadTo(t, it, 0); }
  if (it.kind === 'truck' && it.cargo && !it.fixed) { unload(it, 1.1); toast('Груз не закреплён и упал. Поставь и закрепи его'); }
  carry = it; P.weaponOut = false;
  if (it.kind === 'truck') toast(it.cargo ? 'Везёшь тележку с грузом' : 'Везёшь тележку');
  if (it.kind !== 'bike') pickT = 0.5;
  if (it.kind === 'bike') { const p = hero.position; it.g.getWorldPosition(_wv); heroYaw = it.g.rotation.y; p.x = _wv.x - Math.sin(heroYaw) * BIKE_F; p.z = _wv.z - Math.cos(heroYaw) * BIKE_F; it.spd = 0;
    toast(it.hp <= 0 ? 'Байк сломан — нужен ремнабор' : it.eng === 2 ? 'Поехали' : 'Ты на байке. Сначала заведи его'); }
}
function dropCarry() {
  const it = carry; if (!it) return; carry = null; const p = hero.position, [fx, fz] = heroFwd(), d = it.kind === 'truck' ? 1.05 : it.kind === 'bike' ? BIKE_F : 1.0, x = p.x + fx * d, z = p.z + fz * d;
  if (it.kind === 'bike') { p.x += fz * 1.3; p.z -= fx * 1.3; it.eng = 0; it.spd = 0; } else pickT = 0.5; // с байка слезаем вбок, мотор глохнет
  it.inside = !!P.indoors; it.g.position.set(x, floorAt(x, z, it.inside), z); it.g.rotation.set(0, heroYaw, 0); it.piv.rotation.x = 0;
}
function loadOn(t) {
  const c = carry; carry = null; pickT = 0.5; t.cargo = c; c.on = t; c.inside = t.inside; t.piv.add(c.g);
  if (t.kind === 'bike') { if (c.kind === 'barrel') { c.g.position.set(0.565, BKY, BKZ); c.g.rotation.set(0, 0, Math.PI / 2); } else { c.g.position.set(0, SEAT + 0.05, BKZ + 0.05); c.g.rotation.set(0, Math.PI / 2, 0); }
    toast(`${c.kind === 'barrel' ? 'Бочка лежит' : 'Груз лежит'} на байке. Закрепи, иначе может слететь`); return; }
  c.g.position.set(0, 0.05, c.kind === 'barrel' ? 0.42 : 0.4); c.g.rotation.set(0, 0, 0);
  toast('Груз на тележке. Теперь закрепи его');
}
function unloadTo(t, c, side, vel) { // снять груз c с транспорта t и положить рядом
  if (!c) return; t.g.updateMatrixWorld(true); c.g.getWorldPosition(_wv); itemRoot.add(c.g);
  const yaw = t.g.rotation.y, x = _wv.x + Math.cos(yaw) * side - Math.sin(yaw) * (vel || 0), z = _wv.z - Math.sin(yaw) * side - Math.cos(yaw) * (vel || 0);
  c.inside = t.inside; c.g.position.set(x, floorAt(x, z, c.inside), z); c.g.rotation.set(0, yaw + (Math.random() - 0.5), 0); c.on = null;
  if (t.cargo === c) { t.cargo = null; t.fixed = false; if (t.strap) t.strap.visible = false; }
}
function unload(t, side) { unloadTo(t, t.cargo, side); }
const STRAP = new THREE.MeshLambertMaterial({ color: 0xe0801c });
function fixCargo(t) { // ремни вокруг груза, по его размеру
  t.strap.clear(); const c = t.cargo;
  if (t.kind === 'bike') {
    const s = c.kind === 'barrel' ? 0.72 : 0.62;
    for (const x of [-0.3, 0.3]) for (const [sy, sz, py, pz] of [[0.05, s, s / 2, 0], [0.05, s, -s / 2, 0], [s, 0.05, 0, s / 2], [s, 0.05, 0, -s / 2]]) {
      const b = new THREE.Mesh(new THREE.BoxGeometry(0.06, sy, sz), STRAP); b.position.set(x, (c.kind === 'barrel' ? BKY : SEAT + 0.3) + py, BKZ + pz); t.strap.add(b); }
    t.fixed = true; t.strap.visible = true; return toast('Груз закреплён, можно ехать'); }
  const w = c.kind === 'barrel' ? 0.68 : c.kind === 'canister' ? 0.5 : 1.26, d = c.kind === 'barrel' ? 0.68 : 0.58, hs = c.kind === 'barrel' ? [0.35, 0.85] : [0.3];
  for (const y of hs) for (const [sx, sz, px, pz] of [[w, 0.04, 0, -d / 2], [w, 0.04, 0, d / 2], [0.04, d, -w / 2, 0], [0.04, d, w / 2, 0]]) {
    const b = new THREE.Mesh(new THREE.BoxGeometry(sx, 0.06, sz), STRAP); b.position.set(px, y, 0.42 + pz); t.strap.add(b); }
  t.fixed = true; t.strap.visible = true; toast('Груз закреплён, можно везти');
}

// --- инвентарь: 5 ячеек и 20 кг, рюкзак добавляет 10 ячеек и 100 кг ---
P.inv = []; P.pack = null; let invBox = null;
const entW = e => (WKG[e.k] || 1) + (e.store ? e.store.reduce((s, x) => s + entW(x), 0) : 0);
const invW = () => P.inv.reduce((s, e) => s + entW(e), 0);
const capSlots = () => 5 + (P.pack ? 10 : 0), capKg = () => 20 + (P.pack ? 100 : 0);
const BOX_SLOTS = { case: 8, barrel: 16, backpack: 10 };
function canAdd(e, quiet) { if (P.inv.length >= capSlots()) { if (!quiet) toast('Нет места в инвентаре'); return false; } if (invW() + entW(e) > capKg()) { if (!quiet) toast('Слишком тяжело'); return false; } return true; }
function useInv(e) {
  const i = P.inv.indexOf(e); if (i < 0) return;
  if (e.k === 'crystal') { if (P.fuel > 100 - CRYS + 0.01 && !P.inf) return toast('Джетпак полный: 20/20 кристаллов'); let n = 0; for (const x of [...P.inv]) if (x.k === 'crystal' && P.fuel <= 100 - CRYS + 0.01) { P.inv.splice(P.inv.indexOf(x), 1); P.fuel = Math.min(100, P.fuel + CRYS); n++; } toast(`Заправлено ${n} 💎 — в джетпаке ${fuelCr()}/20`); renderInv(); return; }
  else if (e.k === 'cell') { if (P.fuel > 100 - CRYS + 0.01 && !P.inf) return toast('Джетпак полный: 20/20 кристаллов'); P.inv.splice(i, 1); P.fuel = Math.min(100, P.fuel + CRYS * 6); if (typeof snd === 'function') snd('switch', 0.7, 0.8); toast(`🔋 Ячейка вставлена — в джетпаке ${fuelCr()}/20`); renderInv(); return; }
  else if (e.k === 'resin') return toast('Смола нужна для топливной ячейки: верстак в доме Матвея');
  else if (e.k === 'heal') { if (P.hp >= P.hpMax) return toast('Здоровье и так полное'); P.hp = Math.min(P.hpMax, P.hp + 40); toast(`Аптечка: ХП ${Math.round(P.hp)}/${P.hpMax}`); }
  else if (e.k === 'medkit') { P.hpMax += 25; P.hp = P.hpMax; toast(`Аптечка: ХП ${P.hp}/${P.hpMax}`); }
  else if (GUN[e.k]) { P.weapon = P.weapon === e ? null : e; P.weaponOut = !!P.weapon; if (P.weapon && carry && carry.kind !== 'bike') dropCarry(); toast(P.weapon ? `${NAMES[e.k]} в руках. Кнопка «Огонь»` : 'Оружие убрано'); renderInv(); return; }
  else if (e.k === 'c4') { closeInv(); return placeC4(e); }
  else if (e.k === 'backpack') { if (P.pack) return toast('Рюкзак уже надет'); P.inv.splice(i, 1); wearPack(e); renderInv(); return; }
  else return;
  P.inv.splice(i, 1); renderInv();
}
function dropEntry(e) { // выбросить на землю перед собой
  const i = P.inv.indexOf(e); if (i < 0) return; P.inv.splice(i, 1); if (P.weapon === e) P.weapon = null;
  const p = hero.position, [fx, fz] = heroFwd(), x = p.x + fx * 1.2, z = p.z + fz * 1.2, inside = !!P.indoors; mkItem(e.k, x, floorAt(x, z, inside), z, heroYaw, inside, e); pickT = 0.5; renderInv();
}
function wearPack(e) { P.pack = e; for (const x of e.store.splice(0)) P.inv.push(x); packMesh.visible = true; toast('Рюкзак надет: +10 ячеек и +100 кг'); }
function takeOffPack() { // лишнее, что не влезает без рюкзака, остаётся в нём
  const e = P.pack; if (!e) return; P.pack = null; packMesh.visible = false;
  while (P.inv.length > capSlots() || invW() > capKg()) { const x = P.inv.pop(); if (P.weapon === x) P.weapon = null; e.store.push(x); }
  const p = hero.position, [fx, fz] = heroFwd(), x = p.x - fx * 1.0, z = p.z - fz * 1.0, inside = !!P.indoors; mkItem('backpack', x, floorAt(x, z, inside), z, heroYaw, inside, e);
  toast(e.store.length ? `Рюкзак снят, в нём ${e.store.length} вещ.` : 'Рюкзак снят'); renderInv();
}
function openInv(box) { invBox = box || null; if (box && box.kind === 'case') box.opened = true; renderInv(); $('inv').classList.add('on'); }
function closeInv() { if (invBox && invBox.kind === 'case') invBox.opened = false; invBox = null; $('inv').classList.remove('on'); }
function invRow(e, onTap, acts) {
  const d = document.createElement('div'); d.className = 'irow';
  const b = document.createElement('button'); b.textContent = (NAMES[e.k] || e.k) + (GUN[e.k] && !GUN[e.k].melee ? ` · ${e.ammo}/${GUN[e.k].cap}` : '') + (e.k === 'c4' ? ` · ${e.power} урона` : '') + (e.store && e.store.length ? ` · ${e.store.length} вещ.` : '') + (P.weapon === e ? ' ✋' : ''); b.onclick = onTap; d.appendChild(b);
  for (const [t, f] of acts || []) { const a = document.createElement('button'); a.className = 'ia'; a.textContent = t; a.onclick = f; d.appendChild(a); }
  return d;
}
function renderInv() {
  const me = $('invMe'), bx = $('invBox'); me.innerHTML = ''; bx.innerHTML = ''; const box = invBox;
  $('invBoxCol').style.display = box ? '' : 'none';
  if (box) $('invBoxT').textContent = `${box.kind === 'case' ? 'В кейсе' : box.kind === 'backpack' ? 'В рюкзаке' : 'В бочке'} (${box.store.length}/${BOX_SLOTS[box.kind]})`;
  $('invMeT').innerHTML = `Инвентарь: ${P.inv.length}/${capSlots()} ячеек, ${invW().toFixed(1)}/${capKg()} кг` + (P.pack ? ' <button id="packOff" class="ia">Снять рюкзак</button>' : '');
  if (P.pack) $('packOff').onclick = takeOffPack;
  $('invHint').textContent = box ? 'Нажми на вещь, чтобы переложить её' : 'Нажми на вещь, чтобы использовать, взять в руки, поставить или надеть';
  for (const e of P.inv) me.appendChild(invRow(e, () => {
    if (!box) return useInv(e);
    if (box.store.length >= BOX_SLOTS[box.kind]) return toast('Места нет'); P.inv.splice(P.inv.indexOf(e), 1); if (P.weapon === e) P.weapon = null; box.store.push(e); renderInv();
  }, box ? [] : [['⬇', () => dropEntry(e)]]));
  if (box) for (const e of box.store) bx.appendChild(invRow(e, () => { if (!canAdd(e)) return; box.store.splice(box.store.indexOf(e), 1); P.inv.push(e); renderInv(); }));
  if (!P.inv.length) me.innerHTML = '<i>пусто</i>'; if (box && !box.store.length) bx.innerHTML = '<i>пусто</i>';
}
$('invX').onclick = closeInv; $('bInv').onclick = () => $('inv').classList.contains('on') ? closeInv() : openInv(null);
// рюкзак на спине героя
const packMesh = new THREE.Group(); packMesh.visible = false; body.add(packMesh); if (typeof backRest !== 'undefined' && backRest) mountOnBack(packMesh);
function attachPackMesh() { // рюкзак на спине прямо поверх джетпака
  if (packMesh.children.length || !itemProto.backpack || !jetModel) return;
  const m = itemProto.backpack.clone(); m.rotation.y = Math.PI; m.scale.set(0.72, 0.76, 0.4); packMesh.add(m); // компактнее и площе, чтобы не торчал
  const q = hero.quaternion.clone(), ps = hero.position.clone(), bmSave = backMount.matrix.clone(); backMount.matrix.identity(); hero.quaternion.identity(); hero.position.set(0, 0, 0); hero.updateMatrixWorld(true);
  const jb = new THREE.Box3().setFromObject(jetModel), pb = new THREE.Box3().setFromObject(m);
  const jc = jb.getCenter(new THREE.Vector3()), pc = pb.getCenter(new THREE.Vector3());
  // по ширине и высоте по центру джетпака (чуть выше), спереди рюкзак заходит на треть в джетпак
  m.position.set(jc.x - pc.x, jc.y - pc.y + 0.06, jb.min.z - pb.max.z + (pb.max.z - pb.min.z) * 0.8);
  backMount.matrix.copy(bmSave); hero.quaternion.copy(q); hero.position.copy(ps); hero.updateMatrixWorld(true);
}

function spawnItem(kind) {
  if (!itemProto[kind]) { loadItems(); return toast('Модель ещё грузится, попробуй через пару секунд'); }
  if (carry && BIG[kind]) dropCarry();
  const p = hero.position, [fx, fz] = heroFwd(), x = p.x + fx * 1.8, z = p.z + fz * 1.8, inside = !!P.indoors;
  mkItem(kind, x, floorAt(x, z, inside), z, heroYaw + Math.PI, inside); toast(`Появилось: ${(NAMES[kind] || { case: 'кейс', barrel: 'бочка', truck: 'тележка', bike: 'байк', canister: 'канистра 35 л' }[kind])}`);
}

// --- байк: мотор, газ и тормоз с инерцией, бензин, пробег, прочность ---
function startBike(b) {
  if (b.hp <= 0) return toast('Байк сломан — нужен ремнабор');
  if (b.fuel <= 0) return toast('Бак пустой — залей бензин из канистры');
  b.eng = 1; b.engT = 1.4; toast('Заводится…');
}
function bikeDrive(b, mx, my, run, dt) { // возвращает скорость, м/с
  if (b.eng === 1) { b.engT -= dt; if (b.engT <= 0) { b.eng = 2; toast('Мотор работает. Газ — джойстик вперёд'); } }
  const maxS = run ? 24 : 16, prev = b.spd;
  if (b.eng === 2 && my > 0.1 && P.grounded) b.spd = Math.min(maxS, b.spd + (b.spd < 3 ? 2.5 : 4.5) * my * dt); // трогается мягко, потом разгоняется
  else if (my < -0.1 && P.grounded) b.spd = b.spd > 0 ? Math.max(0, b.spd + 8 * my * dt) : Math.max(-3, b.spd + 2 * my * dt * (b.eng === 2 ? 1 : 0)); // тормоз, потом задний ход
  else b.spd -= Math.sign(b.spd) * Math.min(Math.abs(b.spd), 1.6 * dt); // накатом медленно гаснет
  if (b.spd > maxS) b.spd = Math.max(maxS, b.spd - 6 * dt);
  const turn = mx * (1.9 - Math.min(1.1, Math.abs(b.spd) / 18)) * Math.min(1, Math.abs(b.spd) / 2.5) * Math.sign(b.spd || 1);
  heroYaw -= turn * dt;
  if (b.eng === 2) { b.fuel = Math.max(0, b.fuel - (Math.abs(b.spd) * dt / 1000 * L_PER_KM + 0.004 * dt)); if (b.fuel <= 0) { b.eng = 0; toast('Бензин кончился'); } }
  b.odo += Math.abs(b.spd) * dt;
  // незакреплённый груз может слететь: резкий разгон, торможение, поворот
  if (b.cargo && !b.fixed) { const a = Math.abs(b.spd - prev) / Math.max(dt, 1e-3), lat = Math.abs(b.spd * turn);
    b.slip += (Math.max(0, a - 5) * 0.12 + Math.max(0, lat - 5) * 0.1) * dt; if (b.slip > 1) cargoFall(b); } else b.slip = 0;
  if (b.spd > 3 && !P.camTouched && CAM.follow) { let d = heroYaw + Math.PI - camYaw; d = Math.atan2(Math.sin(d), Math.cos(d)); camYaw += d * Math.min(1, 1.2 * dt); } // камера сама встаёт за байк
  return b.spd;
}
function cargoFall(b) { const c = b.cargo; b.slip = 0; unloadTo(b, c, (Math.random() < 0.5 ? -1 : 1) * 1.0, 1.2); toast(`${c.kind === 'barrel' ? 'Бочка' : 'Груз'} слетел${c.kind === 'barrel' ? 'а' : ''} с байка!`); }
function bikeDamage(b, dmg, why) {
  if (b.hp <= 0) return; b.hp = Math.max(0, b.hp - dmg);
  if (b.hp <= 0) { b.eng = 0; b.spd = 0; toast('Байк сломан! Почини ремнабором'); } else if (why) toast(`${why} Прочность байка ${Math.round(b.hp / 10)}%`);
}
function wreck(it, on) { // чёрный обгоревший вид
  it.g.traverse(m => { if (!m.isMesh || m.parent === it.strap) return; if (on) { if (!m.userData.mat0) { m.userData.mat0 = m.material; m.material = m.material.clone(); m.material.color.multiplyScalar(0.12); } } else if (m.userData.mat0) { m.material = m.userData.mat0; delete m.userData.mat0; } });
  it.wreck = on;
}
function repairBike(b) {
  const e = P.inv.find(x => x.k === 'repair'); if (!e) return toast('Нужен ремнабор (лежит в гараже или /repair)');
  P.inv.splice(P.inv.indexOf(e), 1); P.busyT = 2.2; P.busyKind = 'repair'; toast('Чиню…');
  setTimeout(() => { b.hp = BIKE_HP; wreck(b, false); toast('Байк как новый'); }, 2200);
}
// заправка из канистры: герой наклоняет канистру над баком
// багажник байка: рюкзак сзади, канистра сбоку — висят отдельно от основного груза и не падают
const RACK = { pack: [0, SEAT + 0.12, BKZ - 0.42, 0], can: [-0.5, BKY - 0.15, BKZ + 0.15, Math.PI / 2] };
function rackPut(b, slot, it) {
  if (!b.racks) b.racks = {}; if (it === carry) carry = null; if (it.on) unloadTo(it.on, it, 0);
  b.racks[slot] = it; it.on = b; it.rack = slot; it.inside = b.inside; b.piv.add(it.g); const r = RACK[slot]; it.g.position.set(r[0], r[1], r[2]); it.g.rotation.set(0, r[3], 0); pickT = 0.5;
}
function rackTake(b, slot) { const it = b.racks && b.racks[slot]; if (!it) return null; b.racks[slot] = null; it.rack = null; b.g.updateMatrixWorld(true); it.g.getWorldPosition(_wv); itemRoot.add(it.g); it.g.position.copy(_wv); it.on = null; return it; }
function packToBike(b) { // снять рюкзак со спины и пристегнуть к байку, вещи остаются в нём
  const e = P.pack; if (!e) return; P.pack = null; packMesh.visible = false;
  while (P.inv.length > capSlots() || invW() > capKg()) { const x = P.inv.pop(); if (P.weapon === x) P.weapon = null; e.store.push(x); }
  const it = mkItem('backpack', 0, 0, 0, 0, b.inside, e); if (!it) return; rackPut(b, 'pack', it); renderInv();
  toast(e.store.length ? `Рюкзак на байке, в нём ${e.store.length} вещ.` : 'Рюкзак на байке. Открой его, чтобы сложить вещи');
}
function rackActs(b, out, d, riding) {
  const r = b.racks || {};
  if (!riding) {
    if (P.pack && !r.pack && !carry) out.push({ label: 'Рюкзак на байк', fn: () => packToBike(b), pr: 2, d });
    if (r.pack) { out.push({ label: 'Открыть рюкзак', fn: () => openInv(r.pack), pr: 2, d }); if (!P.pack) out.push({ label: 'Надеть рюкзак с байка', fn: () => { const it = rackTake(b, 'pack'); removeItem(it); wearPack(it.entry); pickT = 0.5; }, pr: 3, d }); }
    if (carry && carry.kind === 'canister' && !r.can) out.push({ label: 'Повесить канистру', fn: () => { rackPut(b, 'can', carry); toast('Канистра висит на байке'); }, pr: 1, d });
    if (r.can && !carry) out.push({ label: 'Снять канистру', fn: () => { const it = rackTake(b, 'can'); take(it); }, pr: 4, d });
  }
  if (r.can && r.can.fuel > 0 && b.fuel < TANK - 0.5 && Math.abs(b.spd || 0) < 1) out.push({ label: `Залить из канистры (${Math.round(r.can.fuel)} л)`, fn: () => { const n = Math.min(r.can.fuel, TANK - b.fuel); r.can.fuel -= n; b.fuel += n; toast(`Залито ${n.toFixed(1)} л`); }, pr: riding ? 2 : 3, d });
}
function pourFuel(b) {
  const c = carry; if (!c || c.kind !== 'canister') return;
  if (c.fuel <= 0) return toast('Канистра пустая'); if (b.fuel >= TANK - 0.1) return toast('Бак уже полный');
  P.pour = { b, c }; P.busyT = 99; P.busyKind = 'pour'; toast('Заливаю бензин…');
}
function updatePour(dt) {
  const q = P.pour; if (!q) return; const n = Math.min(14 * dt, q.c.fuel, TANK - q.b.fuel); q.c.fuel -= n; q.b.fuel += n;
  if (q.c.fuel <= 0.01 || q.b.fuel >= TANK - 0.01) { P.pour = null; P.busyT = 0; toast(`В баке ${Math.round(q.b.fuel)} л, в канистре ${Math.round(q.c.fuel)} л`); }
}

// --- C4: поставить или прикрепить, взорвать с пульта ---
function placeC4(e) {
  const i = P.inv.indexOf(e); if (i < 0) return; const p = hero.position, inside = !!P.indoors;
  let host = null, bd = 2.4; for (const it of items) { if (it.small || it === carry || it.inside !== inside) continue; it.g.getWorldPosition(_wv); const d = Math.hypot(_wv.x - p.x, _wv.z - p.z); if (d < bd) { bd = d; host = it; } }
  P.inv.splice(i, 1); pickT = 0.5;
  const [fx, fz] = heroFwd(), x = p.x + fx * 1.0, z = p.z + fz * 1.0; const c = mkItem('c4', x, floorAt(x, z, inside), z, heroYaw + Math.PI, inside, e); c.armed = true;
  if (host) { host.piv.add(c.g); c.on = host; c.g.position.set(0, (HGT[host.kind] || 0.6) * (host.kind === 'bike' ? 0.62 : 1), host.kind === 'bike' ? 0.1 : 0); c.g.rotation.set(0, 0, 0); c.attached = true; toast(`C4 прикреплена. Взорвать — кнопка 💥`); }
  else toast('C4 установлена. Отойди и нажми 💥');
}
$('bBoom').onclick = () => detonate();
function detonate() { const list = items.filter(i => i.kind === 'c4' && i.armed); if (!list.length) return; toast('💥'); list.forEach((c, k) => setTimeout(() => explodeItem(c), k * 120)); }
// --- взрывы ---
const FX = [];
function explodeAt(x, y, z, power, inside) {
  if (typeof sfx === 'function') sfx('boom', x, z);
  const ball = new THREE.Mesh(new THREE.SphereGeometry(1, 16, 12), new THREE.MeshBasicMaterial({ color: 0xffa030, transparent: true, opacity: 0.95, depthWrite: false }));
  ball.position.set(x, y + 0.6, z); itemRoot.add(ball); const fl = new THREE.PointLight(0xffaa55, 3, 40); fl.position.copy(ball.position); itemRoot.add(fl);
  FX.push({ o: ball, l: fl, t: 0, T: 0.7, kind: 'ball', r: 3 + power / 300 });
  for (let i = 0; i < 6; i++) { const sm = new THREE.Mesh(new THREE.SphereGeometry(0.8, 8, 6), new THREE.MeshBasicMaterial({ color: 0x333333, transparent: true, opacity: 0.7, depthWrite: false }));
    sm.position.set(x + (Math.random() - 0.5) * 2, y + 0.5, z + (Math.random() - 0.5) * 2); itemRoot.add(sm); FX.push({ o: sm, t: 0, T: 2.5 + Math.random(), kind: 'smoke', v: 1.5 + Math.random() * 2 }); }
  P.shake = Math.max(P.shake || 0, 0.6);
  const R = 9, p = hero.position;
  // урон герою
  const dh = Math.hypot(p.x - x, p.y + 1 - y, p.z - z); if (dh < R && !!P.indoors === inside) { const dmg = Math.round(power * Math.pow(1 - dh / R, 1.5) * 0.25); if (dmg > 0) hurt(dmg, 'взрыва'); }
  if (!inside) for (const m of mobs) { if (m.dead) continue; const d = Math.hypot(m.x - x, m.g.position.y + 1 - y, m.z - z); if (d < R * 1.3) mobHit(m, Math.round(power * Math.pow(1 - d / (R * 1.3), 1.1))); }
  // урон и разлёт вещей, цепная реакция
  for (const it of [...items]) { if (it.inside !== inside || it.dead) continue; it.g.getWorldPosition(_wv); const d = Math.hypot(_wv.x - x, _wv.z - z); if (d > R) continue; const dmg = power * Math.pow(1 - d / R, 1.2);
    if (it.kind === 'bike') { const was = it.hp > 0; bikeDamage(it, it.c4host ? BIKE_HP : dmg); if (was && it.hp <= 0) setTimeout(() => explodeItem(it), 150); else if (it.hp <= 0) wreck(it, true); }
    else if (it.kind === 'c4' && it.armed) setTimeout(() => explodeItem(it), 120);
    else if (it.kind === 'canister' && it.fuel > 0 && d < 5) setTimeout(() => explodeItem(it), 140);
    else if (!it.on && it !== carry && d > 0.3 && it.kind !== 'truck') { const k = Math.min(2.5, 6 / (d + 1)); const nx = _wv.x + (_wv.x - x) / d * k, nz = _wv.z + (_wv.z - z) / d * k; it.g.position.set(nx, floorAt(nx, nz, it.inside), nz); }
  }
}
function explodeItem(it) {
  if (it.dead) return; it.g.getWorldPosition(_wv); const x = _wv.x, y = _wv.y, z = _wv.z, inside = it.inside;
  if (it.kind === 'c4') { it.dead = true; const host = it.on; if (host) { host.c4host = true; if (host.kind === 'bike') { host.hp = 0; } } removeItem(it); explodeAt(x, y, z, it.entry.power * (P.c4Lvl || 1), inside); if (host) { host.c4host = false; if (host.kind === 'bike') { wreck(host, true); if (riding() === host) { dropCarry(); } } } return; }
  if (it.kind === 'canister') { it.dead = true; if (carry === it) carry = null; if (it.rack) rackTake(it.on, it.rack); else if (it.on) unloadTo(it.on, it, 0); removeItem(it); explodeAt(x, y, z, 400 + it.fuel * 15, inside); return; }
  if (it.kind === 'bike') { it.hp = 0; it.eng = 0; wreck(it, true); if (riding() === it) dropCarry(); if (it.cargo && !it.fixed) cargoFall(it); explodeAt(x, y, z, 300 + it.fuel * 6, inside); it.fuel = 0; return; }
}
function hurt(dmg, from) {
  if (window.BUHLO) BUHLO.emit('hurt', dmg, from);
  if (P.god) { P.hp = P.hpMax; return; }
  if (P.iframe > 0) { toast('Уклонился!'); return; }
  if (typeof sfx === 'function') sfx('hurt');
  if (STORY.flags.armor) dmg = Math.round(dmg * 0.85); P.lastHurt = mobT; if (typeof hitDir === 'function') hitDir(); P.hp = Math.max(0, P.hp - dmg); if (dmg >= 25) toast(`-${dmg} ХП: ${from}`); if (typeof hurtFlash === 'function') hurtFlash(dmg);
  if (P.hp <= 0) setTimeout(() => { // смерть: снова у калитки хутора
    const dp = hero.position; let rp = [spawn[0], spawn[1]], rn = 'к дому деда', bd = Math.hypot(dp.x - spawn[0], dp.z - spawn[1]);
    if (!P.indoors) for (const c of CAMPS) if (QUEST.cleared[c.id]) { const d = Math.hypot(dp.x - c.x, dp.z - c.z); if (d < bd) { bd = d; rp = [c.x + 5, c.z + 4]; rn = 'к костру: ' + c.name; } } // возрождение у ближайшего зачищенного костра
    if (dp.x > 4000) { [rp[0], rp[1]] = pkRespawn(); rn = 'к костру на перевале'; P.cold = 100; }
    if (typeof moCheckpoint === 'function' && !P.indoors) { const c = moCheckpoint(); if (c) { rp = [c[0], c[1]]; rn = 'к последней точке'; } }
    if (carry) dropCarry(); P.pour = null; P.busyT = 0; if (P.weapon && !P.inv.includes(P.weapon)) P.weapon = null; if (P.indoors) { setInside(null); showInside(null); }
    hero.position.set(rp[0], groundY(rp[0], rp[1]) + 0.5, rp[1]); P.vel.set(0, 0, 0); P.hp = P.hpMax; P.iframe = 3; if (window.BUHLO) BUHLO.emit('respawn'); toast('Костюм вернул тебя ' + rn); if (typeof deathFx === 'function') deathFx();
    for (const m of mobs) if (!m.dead && (m.state === 'chase' || m.state === 'charge') && Math.hypot(m.x - rp[0], m.z - rp[1]) < 60) m.state = 'home';
  }, 400);
}

// --- оружие ---
const heldGun = new THREE.Group(); heldGun.visible = false; itemRoot.add(heldGun); let heldKind = null;
const tracerMat = new THREE.LineBasicMaterial({ color: 0xfff2a0 });
let fireCd = 0, firePrev = false;
function weaponReady() { return !!P.weapon && P.inv.includes(P.weapon) && !carry && !P.busyT && !P.swimming; } // на парашюте стрелять можно
function aimingNow() { return weaponReady() && !!P.aiming; }
// авто-прицел: ближайший живой монстр впереди, в конусе вокруг взгляда камеры
let aimTarget = null;
function findTarget() {
  if (CAM.aim !== 'auto' || noFight() || typeof mobs === 'undefined') return null;
  camera.getWorldDirection(_wv2); const o = camera.position; let best = null, bs = 1e9;
  for (const m of mobs) { if (m.dead || !m.g.visible || otherSide(m)) continue; _wv.set(m.x, m.g.position.y + m.T.h * 0.55, m.z); const d = _wv.distanceTo(hero.position); if (d > 50) continue;
    _wv.sub(o).normalize(); const ang = Math.acos(Math.min(1, _wv.dot(_wv2))); if (ang > 0.75) continue; const sc = ang * 30 + d; if (sc < bs) { bs = sc; best = m; } }
  return best;
}
const _aimPt = new THREE.Vector3(); let _aimFor = null, _aimT = 0;
function aimDir(out) { // куда летит пуля
  if (aimTarget) { // авто-прицел ведёт цель с запаздыванием: петляющий моб может увернуться
    out.set(aimTarget.x, aimTarget.g.position.y + aimTarget.T.h * 0.55, aimTarget.z);
    const now = mobT * 1000; if (_aimFor !== aimTarget) { _aimFor = aimTarget; _aimPt.copy(out); } else { const k = Math.min(1, (now - _aimT) / 1000 * 7); _aimPt.lerp(out, k); } _aimT = now;
    return out.copy(_aimPt).sub(camera.position).normalize(); }
  return camera.getWorldDirection(out);
}
function updateWeapon(dt) {
  if (P.weapon && !P.inv.includes(P.weapon)) P.weapon = null;
  const ready = weaponReady();
  if (P.weapon && heldKind !== P.weapon.k && itemProto[P.weapon.k]) { heldGun.clear(); heldGun.add(itemProto[P.weapon.k].clone(true)); heldKind = P.weapon.k; }
  heldGun.visible = !!ready && !!heldKind; $('bFire').style.display = ready ? 'flex' : 'none';
  const g = P.weapon && GUN[P.weapon.k];
  $('ammoT').textContent = g && g.melee ? `${NAMES[P.weapon.k]} · серия из 3 ударов` : g ? `${NAMES[P.weapon.k]}: ${P.reloadT > 0 ? 'перезарядка…' : P.weapon.ammo + '/' + g.cap} · магазинов ${P.inv.filter(e => e.k === g.mag).length}` : '';
  fireCd -= dt; P.recoil = Math.max(0, (P.recoil || 0) - dt * 6);
  if (P.reloadT > 0 && g) { P.reloadT -= dt; if (P.reloadT <= 0) { const m = P.inv.find(e => e.k === g.mag); if (m) { P.inv.splice(P.inv.indexOf(m), 1); P.weapon.ammo = g.cap; toast('Перезаряжено'); } } }
  $('bAim').style.display = ready ? 'flex' : 'none'; $('bAim').classList.toggle('act', !!P.aiming);
  if (btns.aim && !P.aimPrev) P.aiming = !P.aiming; P.aimPrev = btns.aim; if (keys.KeyR && !P.rPrev) P.aiming = !P.aiming; P.rPrev = keys.KeyR;
  if (!ready) { firePrev = false; P.aiming = false; aimTarget = null; $('lock').style.display = 'none'; return; }
  updateLock();
  aimTarget = findTarget(); P.fireT = Math.max(0, (P.fireT || 0) - dt);
  // с прицелом, при стрельбе и при захвате цели герой разворачивается туда, куда стреляет
  if (P.aimYaw !== undefined) heroYaw = P.aimYaw;
  else if (P.aiming || P.fireT > 0 || aimTarget) { const ty = aimTarget ? Math.atan2(aimTarget.x - hero.position.x, aimTarget.z - hero.position.z) : camYaw + Math.PI; let d = ty - heroYaw; d = Math.atan2(Math.sin(d), Math.cos(d)); heroYaw += d * Math.min(1, (P.aiming ? 30 : 14) * dt); }
  // оружие в правой руке, ствол по линии прицела
  // положение оружия ставит gunPose() вместе с руками
  const held = btns.fire || keys.KeyG, press = held && !firePrev; firePrev = held;
  if (g.melee) { if ((press || held) && !(P.swingT > 0.1)) { P.combo = performance.now() - (P.lastSwing || 0) < 900 ? (P.combo || 0) + 1 : 0; P.lastSwing = performance.now(); P.swingT = 0.42; P.swHit = false; P.fireT = 0.7; sfx('swing'); } return; }
  if ((g.auto ? held : press) && fireCd <= 0 && !(P.reloadT > 0)) {
    if (P.weapon.ammo <= 0 && !P.infAmmo) { if (P.inv.some(e => e.k === g.mag)) { P.reloadT = 1.3; } else if (press) toast('Нет патронов — нужен магазин'); return; }
    if (P.infAmmo) P.weapon.ammo = g.cap; else P.weapon.ammo--; fireCd = g.rate; P.recoil = 1; P.fireT = 1.2; shoot(g);
    if (P.weapon.ammo === 0 && P.inv.some(e => e.k === g.mag)) P.reloadT = 1.3;
  }
}
function updateLock() { // рамка захвата цели авто-прицелом
  const el = $('lock'); if (!aimTarget) { el.style.display = 'none'; return; }
  _wv.set(aimTarget.x, aimTarget.g.position.y + aimTarget.T.h * 0.55, aimTarget.z).project(camera);
  if (_wv.z > 1) { el.style.display = 'none'; return; }
  el.style.display = 'block'; el.style.left = ((_wv.x + 1) / 2 * innerWidth) + 'px'; el.style.top = ((1 - _wv.y) / 2 * innerHeight) + 'px';
}
function shoot(g) {
  if (g.bow) return fireArrow(g);
  const o = camera.position.clone(); aimDir(_wv2); { const sp = (P.aiming ? 0.006 : aimTarget ? 0.014 : 0.03) + (P.bloom || 0) * (P.aiming ? 0.6 : 1); _wv2.x += (Math.random() - 0.5) * sp * 2; _wv2.y += (Math.random() - 0.5) * sp * 2; _wv2.z += (Math.random() - 0.5) * sp * 2; _wv2.normalize(); } // разброс: от бедра больше, очередь раскачивает ствол
  P.bloom = Math.min(0.06, (P.bloom || 0) + (g.auto ? 0.009 : 0.006));
  const dir = _wv2.clone(), inside = !!P.indoors;
  let best = 160, hit = null;
  for (const it of items) { if (it.inside !== inside || it === carry || it.dead) continue; const r = it.kind === 'bike' ? 0.9 : it.small ? 0.3 : (COLR[it.kind] || 0.4) + 0.1;
    it.g.getWorldPosition(_wv); _wv.y += (HGT[it.kind] || 0.3) * 0.5; const t = _wv.sub(o).dot(dir); if (t < 1 || t > best) continue; const dd = _wv.addScaledVector(dir, -t).length(); if (dd < r) { best = t; hit = it; } }
  if (!inside) for (let t = 2; t < best; t += 1.5) { const x = o.x + dir.x * t, y = o.y + dir.y * t, z = o.z + dir.z * t; if (y < groundY(x, z)) { best = t; hit = null; break; } }
  const mr = mobRay(o, dir, best); MSTAT.shots = (MSTAT.shots || 0) + 1; if (mr.hit) { MSTAT.bhit = (MSTAT.bhit || 0) + 1; best = mr.best; hit = null; mobHit(mr.hit, Math.round((g.dmg + Math.random() * 6) * dmgMul() * (mr.best > 30 ? 0.6 : 1))); }
  const end = o.clone().addScaledVector(dir, best), mz = GRIP[P.weapon.k] && GRIP[P.weapon.k].muzzle; heldGun.updateMatrixWorld(true);
  if (typeof sfx === 'function') sfx(P.weapon.k === 'ak' ? 'ak' : 'pistol');
  const start = mz ? new THREE.Vector3(...mz).applyQuaternion(heldGun.quaternion).add(heldGun.position) : heldGun.position.clone().addScaledVector(dir, 0.4); // пуля из дула
  const ln = new THREE.Line(new THREE.BufferGeometry().setFromPoints([start, end]), tracerMat); itemRoot.add(ln); FX.push({ o: ln, t: 0, T: 0.06, kind: 'tracer' });
  const fl = new THREE.Mesh(new THREE.SphereGeometry(0.09, 6, 4), new THREE.MeshBasicMaterial({ color: 0xffe066 })); fl.position.copy(start); itemRoot.add(fl); FX.push({ o: fl, t: 0, T: 0.05, kind: 'tracer' });
  if (hit) { if (hit.kind === 'bike' || (hit.kind === 'c4' && hit.armed !== false) || (hit.kind === 'canister' && hit.fuel > 0)) explodeItem(hit); }
}
function updateFX(dt) {
  for (let i = FX.length - 1; i >= 0; i--) { const f = FX[i]; f.t += dt; const k = f.t / f.T;
    if (f.kind === 'ball') { f.o.scale.setScalar(0.5 + f.r * Math.min(1, k * 2)); f.o.material.opacity = Math.max(0, 1 - k); f.l.intensity = 3 * (1 - k); }
    if (f.kind === 'smoke') { f.o.position.y += f.v * dt; f.o.scale.setScalar(1 + k * 3); f.o.material.opacity = 0.7 * (1 - k); }
    if (k >= 1) { itemRoot.remove(f.o); if (f.l) itemRoot.remove(f.l); FX.splice(i, 1); } }
  if (P.shake > 0) { P.shake = Math.max(0, P.shake - dt); camera.position.x += (Math.random() - 0.5) * P.shake; camera.position.y += (Math.random() - 0.5) * P.shake; }
}

// --- действия рядом с вещами ---
function itemActs(out) {
  const p = hero.position, inside = !!P.indoors;
  const dist = it => { it.g.getWorldPosition(_wv); return it.inside === inside && Math.abs(_wv.y - p.y) < 2.5 ? Math.hypot(_wv.x - p.x, _wv.z - p.z) : 99; };
  if (P.busyT > 0) return;
  const b = riding();
  if (b) {
    if (b.eng === 0 && b.hp > 0) out.push({ label: 'Завести', fn: () => startBike(b), pr: 0, d: 0 });
    if (b.eng === 2) out.push({ label: 'Заглушить', fn: () => { b.eng = 0; toast('Мотор заглушен'); }, pr: 4, d: 0 });
    if (Math.abs(b.spd) < 1.5) out.push({ label: 'Слезть с байка', fn: dropCarry, pr: 5, d: 0 });
    rackActs(b, out, 0, true);
    if (b.cargo && Math.abs(b.spd) < 1) out.push({ label: b.fixed ? 'Отстегнуть груз' : 'Закрепить груз', fn: () => b.fixed ? (b.fixed = false, b.strap.visible = false, toast('Ремни сняты, груз просто лежит')) : fixCargo(b), pr: 3, d: 0 });
    return;
  }
  if (carry) {
    if (carry.kind === 'truck') { out.push({ label: 'Отпустить тележку', fn: dropCarry, pr: 5, d: 0 }); return; }
    if (carry.kind === 'canister') { const bk = items.find(i => i.kind === 'bike' && dist(i) < 2.6); if (bk) { out.push({ label: `Заправить байк (${Math.round(carry.fuel)} л)`, fn: () => pourFuel(bk), pr: 0, d: 0 }); rackActs(bk, out, 0, false); } }
    const t = items.find(i => isVeh(i) && !i.cargo && i !== carry && dist(i) < 2.4);
    if (t) out.push({ label: t.kind === 'bike' ? 'Положить на байк' : 'Поставить на тележку', fn: () => loadOn(t), pr: 1, d: 0 });
    out.push({ label: `Поставить ${itemName(carry)}`, fn: dropCarry, pr: 6, d: 0 }); return;
  }
  for (const it of items) { if (it.rack) continue; const d = dist(it); if (d > (it.kind === 'bike' ? 2.4 : 2.0)) continue;
    if (it.small) {
      if (it.on && it.on.fixed) continue;
      if (it.kind === 'backpack') { out.push({ label: 'Открыть рюкзак', fn: () => openInv(it), pr: 3, d }); if (!P.pack) out.push({ label: 'Надеть рюкзак', fn: () => { removeItem(it); wearPack(it.entry); pickT = 0.5; }, pr: 1, d }); }
      out.push({ label: it.kind === 'c4' && it.armed ? 'Снять C4' : `Взять: ${(NAMES[it.kind] || '').replace(/^\S+ /, '')}`, fn: () => { if (!canAdd(it.entry)) return; if (it.on) it.on.c4host = false; removeItem(it); it.armed = false; P.inv.push(it.entry); pickT = 0.5; toast(`${NAMES[it.kind]} — в инвентаре`); }, pr: 2, d });
      continue;
    }
    if (it.kind === 'bike') {
      out.push({ label: 'Сесть на байк', fn: () => take(it), pr: 3, d }); rackActs(it, out, d, false);
      if (it.hp < BIKE_HP) out.push({ label: `Починить байк (${Math.round(it.hp / 10)}%)`, fn: () => repairBike(it), pr: it.hp <= 0 ? 0 : 4, d });
      if (it.cargo && !it.fixed) out.push({ label: 'Закрепить груз', fn: () => fixCargo(it), pr: 1, d });
      if (it.cargo && it.fixed) out.push({ label: 'Отстегнуть груз', fn: () => { it.fixed = false; it.strap.visible = false; toast('Ремни сняты, груз просто лежит'); }, pr: 5, d });
    } else if (it.kind === 'truck') {
      out.push({ label: 'Везти тележку', fn: () => take(it), pr: 3, d });
      if (it.cargo && !it.fixed) out.push({ label: 'Закрепить груз', fn: () => fixCargo(it), pr: 0, d });
      if (it.cargo && it.fixed) out.push({ label: 'Отстегнуть груз', fn: () => { it.fixed = false; it.strap.visible = false; toast('Ремни сняты'); }, pr: 4, d });
    } else {
      if (!(it.on && it.on.fixed)) out.push({ label: `Взять ${itemName(it)}`, fn: () => take(it), pr: 2, d });
      if (it.kind === 'case' || it.kind === 'barrel') out.push({ label: it.kind === 'case' ? 'Открыть кейс' : 'Открыть бочку', fn: () => openInv(it), pr: 1, d });
    }
  }
}
// столкновения героя (или байка под ним) с бочками, кейсами, байками
function itemPush(p) {
  const b = riding(), inside = !!P.indoors; let hitSpd = 0;
  const cx = b ? p.x + Math.sin(heroYaw) * BIKE_F : p.x, cz = b ? p.z + Math.cos(heroYaw) * BIKE_F : p.z, hr = b ? 0.75 : 0.4;
  for (const it of items) {
    if (it === carry || it.on || it.small || it.inside !== inside || it.dead) continue;
    it.g.getWorldPosition(_wv); if (_wv.y > p.y + HERO_H || _wv.y + (HGT[it.kind] || 1) < p.y + 0.1) continue;
    const circles = it.kind === 'bike' ? [0.75, -0.75].map(o => [_wv.x + Math.sin(it.g.rotation.y) * o, _wv.z + Math.cos(it.g.rotation.y) * o, 0.45]) : [[_wv.x, _wv.z, COLR[it.kind] || 0.4]];
    for (const [x, z, r] of circles) { const dx = cx - x, dz = cz - z, d = Math.hypot(dx, dz), m = r + hr; if (d < m && d > 1e-4) { const k = (m - d) / d; p.x += dx * k; p.z += dz * k; hitSpd = 1; } }
  }
  if (b && hitSpd && Math.abs(b.spd) > 6) { bikeDamage(b, Math.abs(b.spd) * 14, 'Удар!'); b.spd *= 0.2; if (b.cargo && !b.fixed) b.slip += 0.7; }
  else if (b && hitSpd) b.spd *= 0.5;
}
const beacon = new THREE.Mesh(new THREE.CylinderGeometry(0.35, 0.35, 1, 10, 1, true), new THREE.MeshBasicMaterial({ color: 0xffcc00, transparent: true, opacity: 0.45, depthWrite: false, side: THREE.DoubleSide }));
beacon.visible = false; itemRoot.add(beacon);
function updateItems(dt) {
  if (mark && mark.space === (P.indoors || 'out')) { const h = P.indoors ? 4 : 70, y = P.indoors ? IN_Y : groundY(mark.x, mark.z); beacon.visible = true; beacon.scale.set(P.indoors ? 0.6 : 1.5, h, P.indoors ? 0.6 : 1.5); beacon.position.set(mark.x, y + h / 2, mark.z); } else beacon.visible = false;
  if (invBox) { invBox.g.getWorldPosition(_wv); if (Math.hypot(_wv.x - hero.position.x, _wv.z - hero.position.z) > 3.2 || invBox === carry) closeInv(); }
  attachPackMesh(); if (P.busyT > 0 && P.busyT < 50) P.busyT = Math.max(0, P.busyT - dt); updatePour(dt);
  const p = hero.position, inside = !!P.indoors;
  if (carry) { const [fx, fz] = heroFwd(); carry.inside = inside;
    if (carry.kind === 'truck') { const x = p.x + fx * 1.05, z = p.z + fz * 1.05; carry.g.position.set(x, inside ? p.y : groundY(x, z), z); carry.g.rotation.set(0, heroYaw, 0); carry.piv.rotation.x += (-0.45 - carry.piv.rotation.x) * Math.min(1, 8 * dt); }
    else if (carry.kind === 'bike') { const x = p.x + fx * BIKE_F, z = p.z + fz * BIKE_F; carry.g.position.set(x, P.grounded ? (inside ? p.y : groundY(x, z)) : p.y, z); carry.g.rotation.set(0, heroYaw, 0); } // в прыжке байк летит вместе с героем
    else if (P.pour) { // канистра наклонена над баком байка
      const b = P.pour.b; b.g.updateMatrixWorld(true); _wv.set(0.25, SEAT + 0.55, 0.15).applyMatrix4(b.piv.matrixWorld); carry.g.position.copy(_wv); carry.g.rotation.set(0, b.g.rotation.y - Math.PI / 2, 0); carry.g.rotateX(1.9); }
    else { // вещь в руках: между кистями, чуть впереди
      const hgt = HGT[carry.kind] || 0.5; let x = p.x + fx * 0.8, z = p.z + fz * 0.8, y = p.y + 0.7;
      if (bones.LeftHand && bones.RightHand) { bones.LeftHand.getWorldPosition(_v1); bones.RightHand.getWorldPosition(_v2); _v1.add(_v2).multiplyScalar(0.5); x = _v1.x + fx * 0.22; z = _v1.z + fz * 0.22; y = _v1.y - hgt * 0.5; }
      carry.g.position.set(x, y, z); carry.g.rotation.set(0, heroYaw, 0); }
    if (carry.cargo) carry.cargo.inside = inside; }
  for (const it of items) {
    it.g.visible = !!it.on || it === carry || it.inside === inside;
    if (it.kind === 'truck' && it !== carry) it.piv.rotation.x *= Math.max(0, 1 - 8 * dt);
    if (it.lid) it.lid.rotation.x += ((it.opened ? -1.9 : 0) - it.lid.rotation.x) * Math.min(1, 4 * dt);
    if (it.loot) it.loot.visible = it.opened && it.store.some(e => e.k === 'crystal');
    if (it.kind === 'c4' && it.armed) { it.blink = ((it.blink || 0) + dt) % 1; it.model.visible = true; }
  }
  updateWeapon(dt); updateFX(dt);
  // HUD байка
  const b = riding() || (() => { let n = null, bd = 3; for (const it of items) if (it.kind === 'bike' && it.inside === inside) { it.g.getWorldPosition(_wv); const d = Math.hypot(_wv.x - p.x, _wv.z - p.z); if (d < bd) { bd = d; n = it; } } return n; })();
  const bh = $('bikeHud'); bh.style.display = b ? 'block' : 'none'; document.body.classList.toggle('riding', !!riding());
  if (b) { const kmh = Math.round(Math.abs(b.spd) * 3.6); // спидометр: стрелка-дуга, цифры, пробег, бак и прочность
    $('spdNum').textContent = kmh; $('spdArc').setAttribute('stroke-dasharray', `${(75 * Math.min(1, kmh / 90)).toFixed(1)} 100`);
    $('odo').textContent = String(Math.floor(b.odo / 100)).padStart(6, '0');
    $('fuelFill').setAttribute('width', (38 * b.fuel / TANK).toFixed(1)); $('fuelFill').setAttribute('fill', b.fuel < 10 ? '#ff4d6a' : '#ffb547');
    $('durFill').setAttribute('width', (38 * Math.max(0, b.hp) / BIKE_HP).toFixed(1)); $('durFill').setAttribute('fill', b.hp < 300 ? '#ff4d6a' : '#f5d547');
    $('engDot').setAttribute('fill', ['#555', '#ffb547', '#f5d547'][b.eng]); }
  $('bBoom').style.display = items.some(i => i.kind === 'c4' && i.armed) ? 'flex' : 'none';
}

// --- кодовый замок ---
let code = '';
function openKeypad() { code = ''; $('kpScreen').textContent = '____'; $('keypad').classList.add('on'); }
function keypadPress(k) {
  if (k === 'X') { $('keypad').classList.remove('on'); return; }
  if (k === 'C') code = ''; else if (code.length < 4) code += k;
  $('kpScreen').textContent = (code + '____').slice(0, 4);
  if (code.length === 4) setTimeout(() => {
    if (code === '1111') { $('keypad').classList.remove('on'); openExit(); toast('Код верный'); setTimeout(goTunnelExit, 700); }
    else { $('kpScreen').textContent = 'ОШИБКА'; code = ''; setTimeout(() => { $('kpScreen').textContent = '____'; }, 700); }
  }, 150);
}
document.querySelectorAll('#keypad button').forEach(b => b.onclick = () => keypadPress(b.dataset.k));

// --- каждый кадр ---
let curAct = null;
function updateIndoor(dt) {
  if (!ind.ready) return;
  const p = hero.position;
  if (ind.red) ind.red.piv.rotation.y += ((ist.red ? 1.7 : 0) - ind.red.piv.rotation.y) * Math.min(1, 3 * dt);
  if (ind.gates) animSwing(ind.gates.leaves, dt); if (ind.exitIn) animSwing(ind.exitIn.leaves, dt); if (ind.boothDoor) animSwing(ind.boothDoor.leaves, dt);
  if (P.indoors) ind.light.position.set(p.x, p.y + 3.2, p.z);
  if (ind.g2door) { const t = ist.g2 ? 3.6 : 0; ind.g2up += Math.max(-1.6 * dt, Math.min(1.6 * dt, t - ind.g2up)); ind.g2door.position.y = ind.g2y0 + ind.g2up; } // ворота гаража едут вверх-вниз
  updateItems(dt);
  const c = [];
  for (const a of ind.acts) { if (!a.can()) continue; const d = Math.hypot(a.x - p.x, a.z - p.z); if (d < a.r && Math.abs(p.y - a.y) < 3) c.push({ label: a.label, fn: a.fn, pr: -1, d }); }
  itemActs(c); skateActs(c); c.sort((a, b) => a.pr - b.pr || a.d - b.d);
  const list = []; for (const a of c) if (!list.some(b => b.label === a.label) && list.length < 2) list.push(a);
  curAct = list[0] || null; const act2 = list[1] || null;
  const btn = $('bAct'), btn2 = $('bAct2'); btn.style.display = curAct ? 'flex' : 'none'; if (curAct) btn.textContent = (PC.on ? '[E] ' : '') + curAct.label;
  btn2.style.display = act2 ? 'flex' : 'none'; if (act2) btn2.textContent = (PC.on ? '[Q] ' : '') + act2.label;
  if (curAct && (btns.act || keys.KeyE)) { btns.act = false; keys.KeyE = false; actSound(curAct.label); curAct.fn(); }
  else if (act2 && (btns.act2 || keys.KeyQ)) { btns.act2 = false; keys.KeyQ = false; actSound(act2.label); act2.fn(); }
}

// ================= монстры, логова и сюжет «Объект-7» =================
const MOBT = {
  skel:  { name: 'Swine-Man',        model: 'skel', h: 2.3, hp: 80,  dmg: 8,  spd: 4.9, range: 2.0, cd: 1.3, aggro: 20, r: 0.55, lvl: 1, sword: true, res: { gun: 0.6, arrow: 0.8, melee: 1.3 } },
  archer: { name: 'Satyr-Man',        model: 'skel', h: 2.3, hp: 70,  dmg: 12, spd: 4.6, range: 24, cd: 2.6, aggro: 32, r: 0.55, lvl: 2, bow: true, tint: [0.62, 0.78, 1.0], res: { gun: 0.6, arrow: 0.8, melee: 1.3 } },
  skel2: { name: 'Wolf-Man',          model: 'skel', h: 2.8, hp: 260, dmg: 20, spd: 5.2, range: 2.3, cd: 1.1, aggro: 24, r: 0.65, lvl: 4, sword: true, tint: [0.95, 0.38, 0.32], res: { gun: 0.6, arrow: 0.8, melee: 1.3 } },
  toad:  { name: 'Fox-Bear',          model: 'toad', h: 2.2, hp: 200, dmg: 15, spd: 5.5, range: 2.1, cd: 1.6, aggro: 26, r: 0.7,  lvl: 3, leap: 25, spit: true },
  boss:  { name: 'The Puma', model: 'boss', h: 4.4, hp: 2000, dmg: 45, spd: 4.2, range: 3.6, cd: 2.0, aggro: 34, r: 1.5, lvl: 8, boss: true, leap: 40, an: { idle: 'Idle', run: 'Run', attack: ['Attack.Powerfull', 'Attack.Light'], death: 'Death' } },
  ghost: { name: 'Reverted Beast', model: 'skel', h: 2.4, hp: 90, dmg: 14, spd: 6.0, range: 2.1, cd: 1.2, aggro: 45, r: 0.55, lvl: 3, sword: true, tint: [0.55, 0.9, 1.0], res: { gun: 0.8, arrow: 0.8, melee: 1.2 } },
  ape:   { name: 'Bull-Man', model: 'ape',  h: 3.4, hp: 600, dmg: 30, spd: 4.6, range: 2.9, cd: 2.4, aggro: 26, r: 1.1,  lvl: 5 },
};
const CAMPS = [
  { id: 'ruins',  name: 'Swine-Men in the Canes', u: 0.37, v: 0.50, off: [0, 0], type: 'skel',  archers: 2, n: 7, lvl: [1, 2] },
  { id: 'forest', name: 'Jungle den',            u: 0.22, v: 0.58, off: [0, 0], type: 'skel',  archers: 2, n: 6, lvl: [1, 2] },
  { id: 'lake',   name: 'Fox-Bears of the Wild Shore', u: 0.26, v: 0.43, off: [0, 0], type: 'toad', n: 6, lvl: [3, 3] },
  { id: 'castle', name: 'Wolf pack on the Headland', u: 0.775, v: 0.39, off: [0, 0], type: 'skel2', archers: 2, n: 6, lvl: [4, 4] },
  { id: 'citadel', name: "The Puma's lair", u: PUMA.cx, v: PUMA.cy - 0.012, off: [0, 0], type: 'boss', n: 1, lvl: [8, 8] },
  { id: 'snow',   name: 'Bull-Men at the Fumaroles', u: 0.585, v: 0.745, off: [0, 0], type: 'ape', n: 5, lvl: [5, 6] },
];
const mobRoot = new THREE.Group(); scene.add(mobRoot);
const mobs = [], mobProto = {};
const QUEST = { step: 0, parts: 0, done: false, cleared: {} };
const QTEXT = [
  'Найди оружие в гараже под хутором (изба → кнопка → туннель → гараж)',
  'Добудь четыре реликвии: святилища у логов снимают печать',
  'Отнеси детали к бункеру в горке и вызови помощь',
  'Сигнал отправлен. Остров твой — охоться дальше',
];
function updateQuestUI() {
  const el = $('quest'); if (!el) return;
  const t = moText();
  if (!el.dataset.mini) { el.dataset.mini = '1'; el.style.pointerEvents = 'auto'; el.querySelector('.ql').textContent = 'ЗАДАНИЕ ▾'; if (localStorage.getItem('island_qmini') === '1') el.classList.add('mini');
    el.addEventListener('click', () => { const on = el.classList.toggle('mini'); el.querySelector('.ql').textContent = on ? 'ЗАДАНИЕ ▸' : 'ЗАДАНИЕ ▾'; try { localStorage.setItem('island_qmini', on ? '1' : '0'); } catch (e) {} });
    if (el.classList.contains('mini')) el.querySelector('.ql').textContent = 'ЗАДАНИЕ ▸';
    const st = document.createElement('style'); st.textContent = '#quest.mini .qt{display:none}#quest.mini{width:auto!important}'; document.head.appendChild(st); }
  if (el.dataset.t !== t) { if (el.dataset.t && el.classList.contains('mini')) toast('Задание: ' + t); el.dataset.t = t; el.querySelector('.qt').textContent = t; el.classList.remove('flash'); void el.offsetWidth; el.classList.add('flash'); }
}
function landAt(x, z) { const g = groundY(x, z); return g > waterLevel(x, z) + 0.4 && Math.abs(groundY(x + 2, z) - groundY(x - 2, z)) < 1.8 && Math.abs(groundY(x, z + 2) - groundY(x, z - 2)) < 1.8; }
function campPoint(c) { // ровная сухая точка рядом с логовом
  if (c.fort) { const dry = (x, z) => groundY(x, z) > waterLevel(x, z) + 2; // цитадели нужна суша вокруг и место для костра перед ней
    for (let r = 0; r < 200; r += 6) for (let an = 0; an < 6.28; an += 0.4) { const fx = c.u * S + Math.cos(an) * r, fz = c.v * S + Math.sin(an) * r; let ok = dry(fx, fz) && landAt(fx, fz + 26);
      for (let k = 0; ok && k < 8; k++) ok = dry(fx + Math.cos(k * 0.785) * 20, fz + Math.sin(k * 0.785) * 20); if (ok) return [fx, fz + 26]; } }
  let x = (c.u + c.off[0]) * S, z = (c.v + c.off[1]) * S;
  if (c.shore) { const lx = LakeR.hx * S, lz = LakeR.hy * S; for (let a0 = 0; a0 < 6.28; a0 += 0.2) for (const k of [1.05, 1.15, 1.3, 1.5]) { const a = a0 + (c.sa || 0), px = c.u * S + Math.cos(a) * lx * k, pz = c.v * S + Math.sin(a) * lz * k; if (landAt(px, pz) && landAt(px + 8, pz) && landAt(px, pz + 8)) return [px, pz]; } }
  for (let r = 0; r < 120; r += 4) for (let a = 0; a < 6.28; a += 0.5) { const px = x + Math.cos(a) * r, pz = z + Math.sin(a) * r; if (landAt(px, pz)) return [px, pz]; }
  return [x, z];
}
function boneBounds(o) { o.updateMatrixWorld(true); const b = new THREE.Box3(), v = new THREE.Vector3(); o.traverse(n => { if (n.isBone) b.expandByPoint(n.getWorldPosition(v)); }); return b; }
async function loadMobs() {
  for (const k of ['skel', 'toad', 'ape', 'boss']) {
    try {
      const g = await loadGLB('m_' + k + '.txt'); const sc = g.scene;
      sc.traverse(m => { if (m.isMesh) { m.frustumCulled = false; lambertize(m); m.castShadow = false; } });
      const bb = boneBounds(sc); mobProto[k] = { sc, anims: g.animations, bh: bb.max.y - bb.min.y, by: bb.min.y, cx: (bb.min.x + bb.max.x) / 2, cz: (bb.min.z + bb.max.z) / 2 };
    } catch (e) { console.warn('монстр не загрузился', k, e); }
  }
  try { const sw = prepModel((await loadGLB('m_x.txt')).scene); mobProto.sword = sw; } catch (e) {}
  try { mobProto.bow = bowFromScene((await loadGLB('w_bow.txt')).scene); } catch (e) { console.warn('лук мобов', e); }
  try { mobProto.fort = prepModel((await loadGLB('bld_fort.txt')).scene); } catch (e) { console.warn('цитадель не загрузилась', e); }
}
function findBone(o, re) { let b = null; o.traverse(n => { if (!b && n.isBone && re.test(n.name)) b = n; }); return b; }
function hpBar(m) { // табличка над головой: уровень, имя, полоска ХП
  const cv = document.createElement('canvas'); cv.width = 256; cv.height = 64; const tx = new THREE.CanvasTexture(cv);
  const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: tx, depthTest: false, transparent: true })); sp.scale.set(2.6, 0.65, 1); sp.renderOrder = 10; m.g.add(sp); sp.position.y = m.T.h + 0.55;
  m.bar = { cv, tx, sp, last: -1 };
}
function makeElite(m) { m.elite = true; m.hpMax = Math.round(m.hpMax * 2.6); m.hp = m.hpMax; m.dmg = Math.round(m.dmg * 1.25); m.g.scale.setScalar(1.25);
  m.inner.traverse(o => { if (o.isMesh) for (const mm of [].concat(o.material)) if (mm.emissive) { mm.emissive.setRGB(0.35, 0.22, 0.02); mm.userData.em = mm.emissive.clone(); } }); }
function drawBar(m) {
  const b = m.bar, f = m.hp / m.hpMax; if (Math.abs(b.last - f) < 0.005) return; b.last = f;
  const c = b.cv.getContext('2d'); c.clearRect(0, 0, 256, 64);
  const col = m.elite ? '#ffd23a' : m.lvl >= 5 ? '#ff5470' : m.lvl >= 3 ? '#ffb547' : '#8be06a';
  c.font = '800 22px system-ui, -apple-system, Roboto, sans-serif'; c.textAlign = 'center'; c.lineWidth = 4; c.strokeStyle = 'rgba(0,0,0,.75)';
  const t = `Ур.${m.lvl} ${m.elite ? 'Вожак: ' : ''}${m.T.name}`; c.strokeText(t, 128, 24); c.fillStyle = col; c.fillText(t, 128, 24);
  c.fillStyle = 'rgba(10,12,20,.75)'; c.fillRect(28, 36, 200, 14); c.fillStyle = col; c.fillRect(30, 38, 196 * f, 10);
  b.tx.needsUpdate = true;
}
function mkMob(camp, i) {
  const tk = camp.mix ? camp.mix[i] : camp.type, T = MOBT[tk], pr = mobProto[T.model]; if (!pr) return null;
  const inner = THREE.SkeletonUtils.clone(pr.sc); const k = T.h / (pr.bh * 1.1);
  inner.scale.multiplyScalar(k); inner.position.set(-pr.cx * k, -pr.by * k + T.h * 0.02, -pr.cz * k); // модель по центру и на земле
  const turn = new THREE.Group(); turn.add(inner); turn.rotation.y = T.face || 0;
  const g = new THREE.Group(); g.add(turn); mobRoot.add(g);
  inner.traverse(o => { if (o.isMesh) { o.material = Array.isArray(o.material) ? o.material.map(x => x.clone()) : o.material.clone(); for (const mm of [].concat(o.material)) { if (T.tint) { mm.color.setRGB(...T.tint); if (mm.emissive) mm.emissive.setRGB(0.22, 0.03, 0.02); } mm.userData.em = mm.emissive ? mm.emissive.clone() : null; } } });
  const lvl = camp.lvl[0] + (i % (camp.lvl[1] - camp.lvl[0] + 1)), up = 1 + 0.3 * (lvl - T.lvl);
  const m = { side: Math.random() < 0.5 ? 1 : -1, flank: (Math.random() - 0.5) * 1.3, T, camp, g, turn, inner, lvl, hpMax: Math.round(T.hp * up * 1.3), dmg: Math.round(T.dmg * up * 1.15), state: 'idle', cd: 1 + Math.random(), wt: Math.random() * 3, yaw: Math.random() * 6.28, phase: Math.random() * 6, flash: 0, bones: {} };
  m.hp = m.hpMax; m.tk = tk;
  if (pr.anims.length) { m.mixer = new THREE.AnimationMixer(inner); m.acts = {}; for (const a of pr.anims) m.acts[a.name] = m.mixer.clipAction(a); }
  // кости для своей анимации
  const B = m.bones; const re = T.model === 'skel' ? { la: /^Left_arm/, ra: /^Right_arm/, ll: /^Left_leg/, rl: /^Right_leg/, sp: /^Spine/, rh: /^Right_hand/ } : T.model === 'ape' ? { la: /^Esq_Ombro/, ra: /^Dir_Ombro/, ll: /^Esq_Perna/, rl: /^Dir_Perna/, sp: /^Coluna2/, rh: /^Dir_Mao/ } : {};
  for (const n in re) { B[n] = findBone(inner, re[n]); if (B[n]) B[n].userData.rest = B[n].quaternion.clone(); }
  if (T.sword && mobProto.sword && B.rh) { // меч в правую руку
    g.updateMatrixWorld(true); const sw = mobProto.sword.clone(true), hold = new THREE.Group(); hold.add(sw);
    const bx = new THREE.Box3().setFromObject(sw), c = bx.getCenter(new THREE.Vector3()); const L = bx.max.y - bx.min.y;
    sw.position.set(-c.x, -bx.min.y - L * 0.12, -c.z); // рукоять в кисти
    const ws = B.rh.getWorldScale(new THREE.Vector3()).x, want = T.h * 0.55 / L; hold.scale.setScalar(want / ws);
    B.rh.add(hold); // направить клинок вверх-вперёд в мире героя-скелета
    hold.updateMatrixWorld(true); const q = B.rh.getWorldQuaternion(new THREE.Quaternion()).invert();
    hold.quaternion.copy(q.multiply(new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), new THREE.Vector3(0, 0.75, 0.66).normalize())));
    m.sword = hold;
  }
  if (T.bow && mobProto.bow) { const lh = findBone(inner, /^Left_hand/); if (lh) { g.updateMatrixWorld(true); const hold = new THREE.Group(), bw = mobProto.bow.clone(true); hold.add(bw);
    const ws = lh.getWorldScale(new THREE.Vector3()).x; hold.scale.setScalar(1 / ws); lh.add(hold); hold.updateMatrixWorld(true); hold.quaternion.copy(lh.getWorldQuaternion(new THREE.Quaternion()).invert()); m.bow = hold; } }
  hpBar(m); m.bar.sp.visible = false; spawnMob(m, true); return m;
}
function spawnMob(m, first) {
  const c = m.camp, a = Math.random() * 6.28, r = 3 + Math.random() * 9;
  let x = c.x + Math.cos(a) * r, z = c.z + Math.sin(a) * r; if (!landAt(x, z)) { x = c.x + 2; z = c.z; }
  if (c.fort) { x = c.x + 1; z = c.z - 6; }
  m.x = x; m.z = z; m.home = [x, z]; m.hp = m.hpMax; m.dead = false; m.deathAnim = false; m.fled = false; m.vx = m.vz = 0; m.hitAt = 0; m.atkT = 0; m.deadT = 0; m.state = 'idle'; m.g.visible = true; m.turn.rotation.x = 0; m.turn.position.y = 0; m.bar.last = -1;
  m.g.position.set(x, groundY(x, z), z); if (m.acts) play(m, m.acts.idle ? 'idle' : Object.keys(m.acts)[0]);
}
function play(m, name, once) {
  if (!m.acts) return; let nm = (m.T.an && m.T.an[name]) || name; if (Array.isArray(nm)) nm = nm[Math.floor(Math.random() * nm.length)]; const a = m.acts[nm] || m.acts['Take 001']; if (!a || m.cur === a && !once) return;
  a.reset(); a.setLoop(once ? THREE.LoopOnce : THREE.LoopRepeat); a.clampWhenFinished = !!once; a.play(); if (m.cur && m.cur !== a) m.cur.crossFadeTo(a, 0.2, false); m.cur = a;
}
// бродячие монстры по всему острову: поодиночке и группами, сила растёт с расстоянием от хутора
const ROAMS = [];
function buildRoams() {
  let seed = 12345; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const sx = spawn[0], sz = spawn[1];
  for (let tries = 0; ROAMS.length < 60 && tries < 12000; tries++) {
    const u = 0.06 + rnd() * 0.88, v = 0.06 + rnd() * 0.88, x = u * S, z = v * S;
    if (!landAt(x, z) || Math.hypot(x - sx, z - sz) < 70) continue;
    if (ROAMS.some(r => Math.hypot(r.x - x, r.z - z) < 40) || CAMPS.some(c => c.x !== undefined && Math.hypot(c.x - x, c.z - z) < 45)) continue;
    const reg = regionAt(u, v), far = Math.hypot(x - sx, z - sz), r = rnd();
    if (/Ravine|Enclosure|Cottage|Bay/.test(reg)) continue; // у дома, ограды и в селении зверолюдей не бродят
    let type = /Fumaroles|Volcano/.test(reg) ? (r < 0.6 ? 'ape' : 'skel2') : /Wild|Canes/.test(reg) ? (r < 0.5 ? 'toad' : 'skel') : /Jungle/.test(reg) ? (r < 0.6 ? 'skel' : 'toad') : /Headland|East/.test(reg) ? (r < 0.5 ? 'skel2' : 'skel') : r < 0.5 ? 'skel' : r < 0.88 ? 'toad' : far > 350 ? 'skel2' : 'skel';
    const base = { skel: 1, toad: 2, skel2: 3, ape: 4 }[type], lv = Math.max(base, Math.min(7, 1 + Math.floor(far / 150)));
    const n = type === 'ape' ? 1 + (rnd() < 0.4 ? 1 : 0) : 1 + Math.floor(rnd() * 4);
    const c = { id: 'roam' + ROAMS.length, name: reg, x, z, type, n, lvl: [lv, Math.min(8, lv + (rnd() < 0.4 ? 1 : 0))], roam: true, mobs: [] };
    if ((type === 'skel' || type === 'skel2') && n >= 2 && rnd() < 0.55) c.mix = Array.from({ length: n }, (_, i) => i === 0 ? 'archer' : type);
    ROAMS.push(c); for (let k = 0; k < n; k++) { const m = mkMob(c, k); if (m) { mobs.push(m); c.mobs.push(m); } }
  }
}
// уровень героя: опыт за монстров, каждый уровень +10 к макс. ХП и +6% к урону
function xpNeed(l) { return 60 + l * 45; }
function loadLvl() { try { const d = JSON.parse(localStorage.getItem('island_lvl') || '{}'); P.lvl = d.lvl || 1; P.xp = d.xp || 0; } catch (e) { P.lvl = 1; P.xp = 0; } P.hpMax += (P.lvl - 1) * 10; P.hp = P.hpMax; }
function saveLvl() { try { localStorage.setItem('island_lvl', JSON.stringify({ lvl: P.lvl, xp: P.xp })); } catch (e) {} }
function gainXP(n) {
  P.xp += n; let up = false; while (P.xp >= xpNeed(P.lvl)) { P.xp -= xpNeed(P.lvl); P.lvl++; P.hpMax += 10; P.hp = P.hpMax; up = true; }
  if (up) { if (window.BUHLO) BUHLO.emit('levelup', P.lvl); sfx('lvl'); toast(`⭐ Уровень ${P.lvl}! +10 к ХП, урон сильнее`); const el = $('lvlT'); el.classList.remove('flash'); void el.offsetWidth; el.classList.add('flash'); }
  saveLvl(); updateXP();
}
function updateXP() { const el = $('lvlT'); if (!el) return; el.textContent = `УР. ${P.lvl}`; $('xpFill').style.width = (100 * P.xp / xpNeed(P.lvl)) + '%'; $('xpT').textContent = `${P.xp}/${xpNeed(P.lvl)} опыта`; }
const dmgMul = () => (1 + 0.06 * ((P.lvl || 1) - 1)) * (STORY.relics.castle ? 1.15 : 1);
let _tentT = null; function tentTex() { if (_tentT) return _tentT; const c = document.createElement('canvas'); c.width = c.height = 128; const x = c.getContext('2d'); x.fillStyle = '#9a8a70'; x.fillRect(0, 0, 128, 128);
  for (let i = 0; i < 9; i++) { x.fillStyle = `rgba(${60 + Math.random() * 60},${40 + Math.random() * 40},20,.35)`; x.fillRect(Math.random() * 110, Math.random() * 110, 18 + Math.random() * 26, 14 + Math.random() * 20); } x.strokeStyle = 'rgba(40,25,10,.55)'; x.lineWidth = 2; for (let i = 0; i < 8; i++) { x.beginPath(); x.moveTo(i * 16 + 8, 0); x.lineTo(i * 16 + 8, 128); x.stroke(); }
  x.setLineDash([4, 4]); x.strokeStyle = 'rgba(240,230,200,.5)'; x.beginPath(); x.moveTo(0, 90); x.lineTo(128, 90); x.stroke(); _tentT = new THREE.CanvasTexture(c); _tentT.wrapS = _tentT.wrapT = THREE.RepeatWrapping; _tentT.repeat.set(3, 1); return _tentT; }
function buildCamps() {
  for (const c of CAMPS) {
    [c.x, c.z] = campPoint(c); const y = groundY(c.x, c.z);
    if (c.fort && mobProto.fort) { // цитадель на скале позади костра
      const f = mobProto.fort, k = 20, fx = c.x, fz = c.z - 26; f.scale.setScalar(k); f.updateMatrixWorld(true); const bb = new THREE.Box3().setFromObject(f);
      let gmin = 1e9; for (let a = 0; a < 6.28; a += 0.6) gmin = Math.min(gmin, groundY(fx + Math.cos(a) * 14, fz + Math.sin(a) * 14));
      f.position.set(fx, gmin - bb.min.y - 1.5, fz); f.rotation.y = Math.PI; mobRoot.add(f); colCirc(fx, fz, 13, -1e4, 1e4); c.fortObj = f; }
    // костёр: брёвна, огонь, мерцающий свет только поблизости
    const fire = new THREE.Group(); fire.position.set(c.x, y, c.z); mobRoot.add(fire);
    const wood = new THREE.MeshLambertMaterial({ color: 0x5a3a1e });
    for (let i = 0; i < 4; i++) { const l = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.12, 1.4, 6), wood); l.rotation.z = Math.PI / 2; l.rotation.y = i * Math.PI / 4; l.position.y = 0.12; fire.add(l); }
    const st = new THREE.MeshLambertMaterial({ color: 0x77736c }); for (let i = 0; i < 9; i++) { const s = new THREE.Mesh(new THREE.DodecahedronGeometry(0.22), st); s.position.set(Math.cos(i * 0.7) * 0.95, 0.1, Math.sin(i * 0.7) * 0.95); fire.add(s); }
    const fl = new THREE.Mesh(new THREE.ConeGeometry(0.45, 1.3, 8), new THREE.MeshBasicMaterial({ color: 0xff8a20, transparent: true, opacity: 0.9 })); fl.position.y = 0.75; fire.add(fl);
    const fl2 = new THREE.Mesh(new THREE.ConeGeometry(0.25, 0.8, 8), new THREE.MeshBasicMaterial({ color: 0xffe070 })); fl2.position.y = 0.55; fire.add(fl2);
    c.fire = fire; c.flame = fl; c.flame2 = fl2;
    // палатки-шалаши вокруг костра
    const cloth = new THREE.MeshLambertMaterial({ map: tentTex(), color: c.type === 'ape' ? 0xdfe6ec : c.type === 'toad' ? 0x8fb07a : 0xb08a66, side: THREE.DoubleSide });
    for (let i = 0; i < 2; i++) { const a = 1.2 + i * 2.6, tx = c.x + Math.cos(a) * 7, tz = c.z + Math.sin(a) * 7; if (!landAt(tx, tz)) continue;
      const tent = new THREE.Mesh(new THREE.ConeGeometry(2.1, 2.8, 7, 1, true), cloth); tent.position.set(tx, groundY(tx, tz) + 1.4, tz); tent.rotation.y = a; mobRoot.add(tent); }
    act(c.x - 1.9, c.z + 0.6, y, 'Отдохнуть у костра', () => !P.indoors && !CUT.on && !REST.on && c.mobs && c.mobs.length && c.mobs.every(m => m.dead) && !mobs.some(m => !m.dead && Math.hypot(m.x - c.x, m.z - c.z) < 35), () => restAt(c));
    // деталь рации появляется на костре, когда логово зачищено
    if (c.part) { const R = RELICS[c.id], p = new THREE.Group(); const gem = new THREE.Mesh(new THREE.OctahedronGeometry(0.32, 0), new THREE.MeshLambertMaterial({ color: R.col, emissive: R.col, emissiveIntensity: 0.6 })); gem.position.y = 0.35; gem.scale.y = 1.5; p.add(gem); p.userData.gem = gem;
      const ped = new THREE.Mesh(new THREE.CylinderGeometry(0.35, 0.45, 0.3, 8), new THREE.MeshLambertMaterial({ color: 0x55504a })); ped.position.y = -0.25; p.add(ped);
      const glow = new THREE.Mesh(new THREE.CylinderGeometry(0.5, 0.5, 40, 10, 1, true), new THREE.MeshBasicMaterial({ color: R.col, transparent: true, opacity: 0.25, depthWrite: false, side: THREE.DoubleSide })); glow.position.y = 20; p.add(glow);
      p.position.set(c.x + 1.8, y + 0.4, c.z); p.visible = false; mobRoot.add(p); c.partObj = p;
      act(c.x + 1.8, c.z, y, 'Взять реликвию', () => !P.indoors && c.partObj.visible, () => { c.partObj.visible = false; QUEST.parts++; (QUEST.taken || (QUEST.taken = {}))[c.id] = 1; relicTaken(c.id); updateQuestUI(); }); }
    c.mix = Array.from({ length: c.n }, (_, i) => i < (c.archers || 0) ? 'archer' : c.type);
    c.mobs = []; for (let i = 0; i < c.n; i++) { const m = mkMob(c, i); if (m) { mobs.push(m); c.mobs.push(m); } }
    if (c.part && c.mobs.length) makeElite(c.mobs[c.mobs.length - 1]);
  }
  // финал главы: рация у бункера в горке
  const [bx, bz] = boothFront(3);
  act(bx, bz, groundY(bx, bz), 'Включить запись Матвея', () => !P.indoors && QUEST.step === 4 && !CUT.on, () => { const n = pagesN(); if (n < 6) { toast(`Диктофон под кодом. Страниц дневника: ${n}/6`); say('eho', 'Запись зашифрована. Матвей разбросал код по страницам дневника. Нужно хотя бы шесть. Ищи у логов, в подвале и во втором гараже.'); return; } cutBunker(); }, 3.5);
}
function showEnding() {
  const e = $('ending'); if (!e) return; e.style.display = 'flex';
  $('endGo').onclick = () => { e.style.display = 'none'; };
}
const _mv = new THREE.Vector3();
function alertNear(m) { for (const o of mobs) if (o !== m && !o.dead && (o.state === 'idle' || o.state === 'home') && Math.hypot(o.x - m.x, o.z - m.z) < 28) { o.state = 'alert'; o.alertT = 0.3 + Math.random() * 0.5; o.aggroT = 10; } }
const mY = m => m.fy !== undefined ? m.fy : groundY(m.x, m.z);
function mobHit(m, dmg, why) {
  if (m.T.boss && !STORY.flags.crypt && !m.dead) { if (!mobHit.t || mobT - mobHit.t > 3) { mobHit.t = mobT; toast('Страж под печатью: удары не проходят. Нужно Сердце крипты'); } return; }
  if (m.dead) return; if (typeof burst === 'function') burst(m.x, m.g.position.y + m.T.h * 0.55, m.z, why === 'melee' ? 10 : 6, PFX_COL[m.tk] || [1, 1, 1], why === 'melee' ? 4.5 : 3); sfx(m.T.res ? 'bone' : 'hit', m.x, m.z, m);
  const heavy = !m.T.boss && (why === 'melee' ? dmg >= m.hpMax * 0.22 || P.combo % 3 === 2 : dmg >= m.hpMax * 0.3); if (m.T.res) { dmg = Math.round(dmg * (m.T.res[why || 'gun'] || 1)); if (!why && !P.resHint) { P.resHint = 1; toast('Пули плохо берут скелетов: кости пропускают их. Мечом — сильнее'); } }
  if (why !== 'melee') m.shotAt = mobT; dmgPop(m, dmg); mobReward(m, -Math.min(1.5, dmg / m.hpMax * 2.5)); m.hp = Math.max(0, m.hp - dmg); m.flash = 0.15; if (m.state === 'idle' || m.state === 'home') m.state = 'chase'; m.aggroT = 10; alertNear(m);
  if (heavy && m.atkT > 0 && mobT < (m.hitAt || 0)) { m.atkT = 0; m.hitAt = 0; m.shootAt = 0; m.stagT = 0.55; m.cd = Math.max(m.cd, 0.8); dmgPop(m, 'сбит!'); } // сильный удар сбивает замах
  else if (heavy && !m.T.boss) m.stagT = 0.3;
  if (!m.T.boss && m.state === 'chase' && !(m.stagT > 0) && Math.random() < (m.tac === 2 ? 0.55 : 0.3)) { m.dodgeT = 0.35; m.dodgeDir = Math.random() < 0.5 ? 1 : -1; } // отскок в сторону
  if (!m.fled && !m.T.boss && m.hp < m.hpMax * 0.25 && Math.random() < 0.4) { m.fled = true; m.state = 'flee'; m.fleeT = 2.5; }
  if (m.T.boss && !m.dead) { const f = m.hp / m.hpMax; for (const th of [0.5, 0.25]) if (f < th && !(m.summ || (m.summ = {}))[th]) { m.summ[th] = 1; bossSummon(m); } if (f < 0.25 && !m.enraged) { m.enraged = true; toast('Страж в ярости!'); } }
  if (m.hp <= 0) killMob(m);
}
function bossSummon(m) { // Страж зовёт рыцарей на помощь
  const c = { id: 'summon' + mobT, name: 'Свита Стража', x: m.x + 4, z: m.z + 4, type: 'skel2', n: 2, lvl: [6, 6], roam: true, noRespawn: true, mobs: [] };
  for (let k = 0; k < 2; k++) { const s2 = mkMob(c, k); if (s2) { s2.x = m.x + (k ? 4 : -4); s2.z = m.z + 3; s2.state = 'chase'; s2.aggroT = 20; mobs.push(s2); c.mobs.push(s2); } }
  ROAMS.push(c); toast('Страж призвал рыцарей!'); sfx('growl', m.x, m.z, m);
}
function ammoDropKind() { const w = P.weapon && P.weapon.k, has = k => P.inv.some(e => e.k === k); // патроны к тому, чем воюешь
  if (w === 'bow' || (!w && has('bow'))) return Math.random() < 0.7 ? 'arrows' : 'magak'; if (w === 'pistol') return Math.random() < 0.7 ? 'magp' : 'magak';
  if (w === 'ak' || has('ak')) return Math.random() < 0.75 ? 'magak' : 'magp'; return Math.random() < 0.5 ? 'magp' : 'magak'; }
function killMob(m) {
  if (window.BUHLO && !m.dead) BUHLO.emit('kill', m);
  if (m.elite) { STORY.flags.eliteKill = 1; addCoins(40); gainXP(60 * m.lvl); if (typeof sayOnce === 'function') sayOnce('elite1', 'eho', 'Вожак лёг. Без него логово рассыпается. Забирай реликвию.'); }
  if (m.T.boss && QUEST.step === 5) setTimeout(() => cutFinale(m), 2600);
  sfx('die', m.x, m.z, m); (STORY.kills || (STORY.kills = {}))[m.tk] = (STORY.kills[m.tk] || 0) + 1; if (STORY.kills[m.tk] === 1 && typeof toast === 'function') setTimeout(() => toast('💀 Новая запись в бестиарии (☰ Меню)'), 1200);
  if (typeof burst === 'function') burst(m.x, m.g.position.y + m.T.h * 0.5, m.z, m.T.boss ? 60 : 26, PFX_COL[m.tk] || [1, 1, 1], 5, 5);
  m.dead = true; m.deadT = 0; m.state = 'dead'; m.deathAnim = !!(m.T.an && m.T.an.death); if (m.deathAnim) play(m, 'death', true); else if (m.acts) { m.mixer.stopAllAction(); m.cur = null; }
  if (m.T.boss) { P.hpMax += 50; P.hp = P.hpMax; setTimeout(() => toast('Страж цитадели повержен! +50 к макс. ХП'), 900); }
  m.bar.sp.visible = false; P.kills = (P.kills || 0) + 1; gainXP(m.T.boss ? 300 : 8 * m.lvl); mobReward(m, -2); addCoins((m.T.boss ? 150 : m.lvl * 2) * (bloodMoon() ? 2 : 1)); if (bloodMoon() && !m.T.boss) gainXP(8 * m.lvl);
  // добыча: всегда патроны, часто аптечка; подбираются сами, когда проходишь рядом
  const c = m.camp, y0 = mY(m) + 0.02, drop = [ammoDropKind()]; if (m.elite) drop.push(ammoDropKind(), ammoDropKind());
  if (Math.random() < (m.T.boss ? 1 : 0.45)) drop.push('heal'); if (m.T.lvl >= 4 && Math.random() < 0.35) drop.push(Math.random() < 0.5 ? 'magak' : 'heal'); if (m.T.boss) drop.push('c4', 'heal', 'magak', 'crystal', 'crystal', 'crystal'); else if (Math.random() < 0.08 + 0.01 * m.lvl) drop.push('crystal'); // кристалл — редкая добыча
  if (m.tk === 'ghost' && Math.random() < 0.6) drop.push('resin');
  if (Math.random() < (m.elite ? 1 : m.tk === 'skel2' || m.tk === 'ape' || m.T.boss ? 0.7 : 0.4)) drop.push('scrap'); if (m.elite || m.T.boss) drop.push('scrap', 'scrap');
  drop.forEach((k, i) => { const it = mkItem(k, m.x + Math.cos(i * 2.1) * 0.8, y0, m.z + Math.sin(i * 2.1) * 0.8, Math.random() * 6, false); if (it) { it.drop = true; it.dropT = 120; } });
  if (Math.random() < 0.35) P.hp = Math.min(P.hpMax, P.hp + 10);
  if (c.mobs.every(x => x.dead)) { // логово зачищено
    c.respawnT = c.noRespawn ? 0 : c.roam ? 90 : 180;
    if (c.part && !QUEST.cleared[c.id]) { QUEST.cleared[c.id] = true; const tr = trialDone(c.id); c.partObj.visible = tr; setTimeout(() => toast(tr ? `${c.name} зачищено! Забери реликвию у костра` : `${c.name} зачищено. Реликвия под печатью: пройди «${TRIAL[c.id].n}» (${trialN(c.id)}/3)`), 1600); setTimeout(() => { if (typeof sayOnce === 'function') sayOnce('ft1', 'eho', 'Это логово теперь твоё. У костра можно отдохнуть, а на большой карте он отмечен оранжевым треугольником: тапни по нему — и костюм перенесёт тебя сюда от дома деда или от другого костра.'); }, 9000); }
  }
}
function mobRot(m, b, axis, ang) { // повернуть кость вокруг оси в осях монстра
  if (!b || !ang) return; _ax.copy(axis).applyQuaternion(m.g.quaternion); b.parent.getWorldQuaternion(_q2); _ax.applyQuaternion(_q2.invert());
  _q.setFromAxisAngle(_ax.normalize(), ang); b.quaternion.premultiply(_q);
}
const MAX = new THREE.Vector3(1, 0, 0);
function procAnim(m, dt, moving) { // скелет и громила: шаги, замах
  const B = m.bones; for (const k in B) if (B[k]) B[k].quaternion.copy(B[k].userData.rest);
  m.g.updateMatrixWorld(true);
  const s = Math.sin(m.phase) * (moving ? 1 : 0.15);
  mobRot(m, B.ll, MAX, s * 0.55); mobRot(m, B.rl, MAX, -s * 0.55);
  mobRot(m, B.la, MAX, -s * 0.4);
  if (m.T.bow && (m.state === 'chase' || m.atkT > 0)) { mobRot(m, B.la, MAX, -1.45); mobRot(m, B.ra, MAX, m.atkT > 0 ? -1.35 : -0.6); }
  else if (m.atkT > 0) { const k = 1 - m.atkT / 0.6, sw = k < 0.5 ? -k * 2 * 1.6 : -1.6 + (k - 0.5) * 2 * 2.6; mobRot(m, B.ra, MAX, sw); mobRot(m, B.sp, MAX, k < 0.5 ? -0.15 : 0.3); }
  else mobRot(m, B.ra, MAX, s * 0.4);
  m.turn.position.y = moving ? Math.abs(Math.sin(m.phase)) * 0.08 * m.T.h / 2.3 : 0;
}
let mobT = 0; const MSTAT = { atk: 0, hit: 0, miss: 0, dmg: 0, leap: 0, charge: 0, stuck: 0, maxAtk: 0 }; window.MSTAT = MSTAT;
function updateMobs(dt) {
  const inCr = P.indoors === 'crypt'; mobRoot.visible = !P.indoors || inCr; if (!mobs.length || (P.indoors && !inCr)) return;
  const p = hero.position, alive = P.hp > 0; mobT += dt;
  // восстановление здоровья вне боя
  if (alive && P.hp < P.hpMax && mobT - (P.lastHurt || -99) > 6) { P.regen = (P.regen || 0) + dt * (STORY.relics.lake ? 6 : 2); if (P.regen >= 1) { P.hp = Math.min(P.hpMax, P.hp + Math.floor(P.regen)); P.regen %= 1; } }
  for (const c of CAMPS.concat(ROAMS)) { const d = Math.hypot(c.x - p.x, c.z - p.z); if (!c.fire) { if (c.respawnT > 0) { c.respawnT -= dt; if (c.respawnT <= 0) { if (d > 60) for (const m of c.mobs) spawnMob(m); else c.respawnT = 5; } } continue; } c.fire.visible = d < 400; if (d < 200) { const f = 1 + Math.sin(mobT * 13 + c.x) * 0.12 + Math.sin(mobT * 7.3) * 0.08; c.flame.scale.set(f, f * 1.1, f); c.flame2.scale.setScalar(2 - f); }
    if (c.respawnT > 0) { c.respawnT -= dt; if (c.respawnT <= 0 && d > 80) for (const m of c.mobs) spawnMob(m); else if (c.respawnT <= 0) c.respawnT = 5; }
    if (c.partObj && c.partObj.visible) c.partObj.rotation.y += dt * 1.5; }
  for (const it of [...items]) { if (!it.drop || it.inside) continue; it.dropT -= dt; if (it.dropT <= 0) { removeItem(it); continue; } // добыча исчезает через 2 минуты
    if (P.hp > 0 && Math.hypot(it.g.position.x - p.x, it.g.position.z - p.z) < 1.6 && canAdd(it.entry, true)) { removeItem(it); P.inv.push(it.entry); toast(`+ ${NAMES[it.kind]}`); sfx('pick'); } }
  const active = mobs.filter(m => !m.dead && Math.abs(m.x - p.x) < 130 && Math.abs(m.z - p.z) < 130);
  let tokens = 0; for (const m of mobs) if (m.token) { if (m.dead || m.state !== 'chase' || Math.hypot(m.x - p.x, m.z - p.z) > 10) m.token = false; else tokens++; }
  updateMobArrows(dt);
  for (const m of mobs) {
    if (!!m.crypt !== inCr) { if (inCr) m.g.visible = false; continue; } // в крипте живут только её стражи
    const dx = p.x - m.x, dz = p.z - m.z, d = Math.hypot(dx, dz), far = d > 260;
    m.g.visible = !far && !(m.dead && m.deadT > (m.deathAnim ? 9 : 6)); if (far && !m.dead) continue;
    if (m.dead && m.deathAnim) { m.deadT += dt; m.mixer.update(dt); if (m.deadT > 5) m.turn.position.y = -(m.deadT - 5) * 0.6; continue; }
    if (m.dead) { m.deadT += dt; if (m.deadT < 0.6) m.turn.rotation.x = -Math.PI / 2 * (m.deadT / 0.6); else if (m.deadT > 3) m.turn.position.y = -(m.deadT - 3) * 0.5; continue; }
    m.cd -= dt; m.atkT = Math.max(0, (m.atkT || 0) - dt); if (m.stagT > 0) { m.stagT -= dt; m.cd = Math.max(m.cd, 0.2); } m.aggroT = Math.max(0, (m.aggroT || 0) - dt);
    const hd = Math.hypot(m.x - m.home[0], m.z - m.home[1]), T = m.T;
    let want = null, spd = 0, face = null; // куда хочет идти, с какой скоростью, куда смотреть
    if (m.state === 'leap') { m.leapT += dt; const k = Math.min(1, m.leapT / 0.7); m.x += m.lv[0] * dt; m.z += m.lv[1] * dt; m.g.position.y = mY(m) + Math.sin(Math.PI * k) * 2.2;
      if (k >= 1) { m.state = 'chase'; if (T.boss) { P.shake = 0.5; sfx('boom', m.x, m.z); } if (alive && Math.hypot(p.x - m.x, p.z - m.z) < (T.boss ? 5.5 : 2.6) && Math.abs(p.y - m.g.position.y) < 2.5) { hurt(T.leap + (m.lvl - T.lvl) * 5, T.name); mobReward(m, 2); } } }
    else {
      const seeHero = alive && (!P.indoors || m.crypt) && Math.abs(p.y - mY(m)) < (T.boss ? 30 : 16) && !(typeof heroHidden === 'function' && !T.boss && heroHidden(m, d));
      // заметил героя: короткая пауза с разворотом, потом зовёт своих и бежит
      if ((m.state === 'idle' || m.state === 'home') && seeHero && d < 70 && hd < 75 && (d < T.aggro * (1 - 0.3 * (typeof WX !== 'undefined' ? WX.r : 0)) || m.aggroT > 0)) { m.state = 'alert'; m.alertT = 0.55; alertNear(m); if (SND.ready && mobT - (SND.lastAlert || -9) > 1.5) { SND.lastAlert = mobT; mobVoice(m, 'alert'); } }
      if (m.state === 'alert') { face = [dx, dz]; m.alertT -= dt; if (m.alertT <= 0) m.state = 'chase'; }
      if ((m.state === 'chase' || m.state === 'charge' || m.state === 'flee') && (!seeHero || hd > 80 || d > 75)) { m.state = 'home'; m.fled = false; }
      if (m.state === 'home') { want = m.home; spd = T.spd * 0.75; if (hd < 2) m.state = 'idle'; m.hp = Math.min(m.hpMax, m.hp + m.hpMax * 0.05 * dt); }
      else if (m.state === 'flee') { m.fleeT -= dt; want = [m.x - dx, m.z - dz]; spd = T.spd * 1.05; if (m.fleeT <= 0) { m.state = 'chase'; m.aggroT = 10; } }
      else if (m.state === 'charge') { // громила несётся напролом
        if (m.chW > 0) { m.chW -= dt; m.chD = [dx / (d || 1), dz / (d || 1)]; face = m.chD; spd = 0; if (m.chW <= 0) sfx('growl', m.x, m.z, m); } else { m.chT -= dt; want = [m.x + m.chD[0] * 10, m.z + m.chD[1] * 10]; spd = T.spd * 2.3; face = m.chD; }
        if (d < T.range + 0.6) { m.state = 'chase'; m.cd = T.cd; if (alive) { hurt(Math.round(m.dmg * 1.25), T.name); mobReward(m, 2.5); P.vel.x += m.chD[0] * 14; P.vel.z += m.chD[1] * 14; P.vel.y = Math.max(P.vel.y, 6); } } // удар с отбрасыванием
        else if (m.chT <= 0 && !(m.chW > 0)) { m.state = 'chase'; m.stagT = 0.9; dmgPop(m, 'промах!'); } }
      else if (m.state === 'chase') {
        face = [dx, dz]; const ang = Math.atan2(-dx, -dz); // угол от героя к монстру
        m.thinkT = (m.thinkT || 0) - dt; if (m.thinkT <= 0) { mobThink(m, d); m.thinkT = 0.45 + Math.random() * 0.3; } // нейросеть выбирает тактику
        const melee = !T.bow && !T.boss;
        if (melee && !m.token && d < 7.5 && tokens < 2) { m.token = true; tokens++; } // очередь: вплотную бьются не больше двух
        const waitRing = melee && !m.token && d < 9;
        if (m.atkT > 0) spd = 0; // замах: стоит на месте
        else if (T.bow) { // лучник держит дистанцию и обходит по дуге
          if (d < 10) { want = [p.x + Math.sin(ang) * 16, p.z + Math.cos(ang) * 16]; spd = T.spd * 1.05; }
          else if (d > T.range - 3) { want = [p.x, p.z]; spd = T.spd; }
          else { if (Math.random() < dt * 0.3) m.side = -m.side; const a2 = ang + m.side * 0.35; want = [p.x + Math.sin(a2) * d, p.z + Math.cos(a2) * d]; spd = T.spd * 0.45; } }
        else if (waitRing) { // ждёт своей очереди: кружит рядом, угрожает
          if (Math.random() < dt * 0.25) m.side = -m.side; const a2 = ang + m.side * 0.55, r = 5.2 + (m.flank || 0); want = [p.x + Math.sin(a2) * r, p.z + Math.cos(a2) * r]; spd = T.spd * 0.6; }
        else { const mv = tacMove(m, d, ang, dt); if (mv) { want = mv[0]; spd = mv[1]; } }
        if (spd && mobT - (m.shotAt || -9) < 2.5 && d > 7 && !T.bow) spd *= 1.35; // под огнём — рывок к стрелку
        if (m.enraged) spd *= 1.3;
        // атаки
        if (alive && m.cd <= 0 && m.atkT <= 0 && T.bow) { if (d < T.range && d > 3 && losTo(m)) { m.cd = T.cd * (0.85 + Math.random() * 0.4); m.atkT = 0.95; m.shootAt = mobT + 0.85; MSTAT.atk++; } }
        else if (alive && m.cd <= 0 && m.atkT <= 0 && T.boss && d > 6 && d < 34 && (m.hp < m.hpMax * 0.6 || d > 16) && Math.random() < 0.55) { m.cd = T.cd * 1.1; m.atkT = 1.0; m.shootAt = mobT + 0.8; m.rock = true; MSTAT.atk++; sfx('growl', m.x, m.z, m); } // бросает валун
        else if (alive && m.cd <= 0 && m.atkT <= 0 && T.boss && d > 5 && d < 15 && Math.random() < 0.45) { MSTAT.leap++; m.state = 'leap'; m.leapT = 0; m.cd = T.cd * 1.4; m.lv = [dx / 0.7, dz / 0.7]; sfx('growl', m.x, m.z, m); } // прыжок с ударом о землю
        else if (alive && m.cd <= 0 && m.atkT <= 0 && T.spit && d > 7 && d < 25 && Math.random() < 0.5 && losTo(m)) { m.fan = mobT - (m.shotAt || -9) < 3; m.cd = T.cd * 1.3; m.atkT = 0.7; m.shootAt = mobT + 0.55; MSTAT.atk++; } // жаба плюётся ядом
        else if (alive && m.cd <= 0 && m.atkT <= 0 && !waitRing) {
          if (T.leap && d > 4 && d < 10 && Math.random() < 0.6) { MSTAT.leap++; m.state = 'leap'; m.leapT = 0; m.cd = T.cd * 1.8; m.lv = [dx / 0.7, dz / 0.7]; play(m, 'jump-attack', true); }
          else if (T.model === 'ape' && d > 7 && d < (mobT - (m.shotAt || -9) < 3 ? 24 : 16) && Math.random() < 0.6) { MSTAT.charge++; m.state = 'charge'; m.chT = 0.4 + d / (T.spd * 2.3); m.chW = 0.55; m.chD = [dx / d, dz / d]; m.cd = T.cd * 1.5; }
          else if (d < T.range + 0.4 && Math.abs(p.y - m.g.position.y) < 2.5) { m.cd = T.cd * (0.8 + Math.random() * 0.5); MSTAT.atk++; sfx('growl', m.x, m.z, m); m.atkT = 0.75; m.hitAt = mobT + (T.model === 'ape' || T.boss ? 0.6 : 0.42); if (m.acts) play(m, 'attack', true); }
        }
      }
      else { // бродит у дома
        m.wt -= dt; if (m.wt <= 0) { m.wt = 3 + Math.random() * 6; const a = Math.random() * 6.28, r = Math.random() * (m.camp.roam ? 18 : 7); m.wp = [m.home[0] + Math.cos(a) * r, m.home[1] + Math.sin(a) * r]; }
        if (m.wp && Math.hypot(m.wp[0] - m.x, m.wp[1] - m.z) > 0.8) { want = m.wp; spd = T.spd * 0.33; } }
      if (m.shootAt && mobT >= m.shootAt) { m.shootAt = 0; if (alive) mobShoot(m); else m.rock = false; }
      if (m.hitAt && mobT >= m.hitAt) { m.hitAt = 0; if (T.lvl >= 4 && T.sword && !m.combo2 && Math.random() < 0.45) { m.combo2 = true; m.atkT = 0.6; m.hitAt = mobT + 0.45; } else m.combo2 = false; // рыцарь бьёт дважды
        if (alive && Math.hypot(p.x - m.x, p.z - m.z) < T.range + 0.7 && Math.abs(p.y - m.g.position.y) < 2.6) { hurt(m.dmg, T.name); MSTAT.hit++; MSTAT.dmg += m.dmg; mobReward(m, 1.5 + m.dmg / P.hpMax * 3); } else { MSTAT.miss++; mobReward(m, -0.2); } } // от замаха можно увернуться
      // рулёжка: обойти воду, кручи и стены, не застревать
      let vx = 0, vz = 0;
      if (want && spd > 0) { let ex = want[0] - m.x, ez = want[1] - m.z; const el = Math.hypot(ex, ez); if (el > 0.3) { ex /= el; ez /= el;
        if (m.detourT > 0) { m.detourT -= dt; const c = Math.cos(m.detourA), s2 = Math.sin(m.detourA); [ex, ez] = [ex * c - ez * s2, ex * s2 + ez * c]; }
        const g0 = mY(m); let ok = !!m.crypt;
        if (!m.crypt) for (const da of [0, 0.5 * m.side, -0.5 * m.side, 1.0 * m.side, -1.0 * m.side, 1.6 * m.side, -1.6 * m.side]) { const c = Math.cos(da), s2 = Math.sin(da), qx = ex * c - ez * s2, qz = ex * s2 + ez * c, px = m.x + qx * 1.6, pz = m.z + qz * 1.6, gy = groundY(px, pz);
          if (gy > waterLevel(px, pz) - 0.3 && gy - g0 < 1.3 && (d > 90 || !blockedAt(px, pz, gy, T.h))) { ex = qx; ez = qz; ok = true; break; } }
        if (ok) { vx = ex * spd; vz = ez * spd; } } }
      if (m.dodgeT > 0) { m.dodgeT -= dt; vx = -dz / (d || 1) * 7 * m.dodgeDir; vz = dx / (d || 1) * 7 * m.dodgeDir; }
      if (m.stagT > 0) { vx = 0; vz = 0; }
      const acc = Math.min(1, (m.state === 'charge' ? 4 : 9) * dt); m.vx = (m.vx || 0) + (vx - (m.vx || 0)) * acc; m.vz = (m.vz || 0) + (vz - (m.vz || 0)) * acc;
      const nx = m.x + m.vx * dt, nz = m.z + m.vz * dt; if (m.crypt || groundY(nx, nz) > waterLevel(nx, nz) - 0.3) { m.x = nx; m.z = nz; } else { m.vx = m.vz = 0; }
      if (!m.crypt) { _mv.set(m.x, 0, m.z); const gy0 = groundY(m.x, m.z); pushOut(_mv, gy0, gy0 + T.h); m.x = _mv.x; m.z = _mv.z; } // стены и постройки
      // застрял — пробует обойти
      if (!want || spd <= 1 || m.atkT > 0 || m.stagT > 0) { m.stT = 0; m.sx = m.x; m.sz = m.z; } m.stT = (m.stT || 0) + dt; if (m.stT > 1.2) { const moved = Math.hypot(m.x - (m.sx ?? m.x), m.z - (m.sz ?? m.z)); if (want && spd > 1 && moved < 0.5 && !(m.detourT > 0) && d > T.range + 2 && !(m.stagT > 0) && m.atkT <= 0) { MSTAT.stuck++;   m.detourT = 1.4; m.detourA = (Math.random() < 0.5 ? 1 : -1) * (1.2 + Math.random() * 0.6); m.side = -m.side; } m.stT = 0; m.sx = m.x; m.sz = m.z; }
      if (!face && Math.hypot(m.vx, m.vz) > 0.4) face = [m.vx, m.vz]; if (face) m.yaw = Math.atan2(face[0], face[1]);
      if (d < m.T.r + 0.45 && d > 1e-3) { m.x -= dx / d * (m.T.r + 0.45 - d); m.z -= dz / d * (m.T.r + 0.45 - d); }
      if (d < 120) for (const o of active) if (o !== m) { const ox = m.x - o.x, oz = m.z - o.z, od = Math.hypot(ox, oz), mm = T.r + o.T.r; if (od < mm && od > 1e-3) { m.x += ox / od * (mm - od) * 0.5; m.z += oz / od * (mm - od) * 0.5; } }
      m.g.position.set(m.x, mY(m), m.z);
      const sp = Math.hypot(m.vx, m.vz), moving = sp > 0.5;
      m.phase += dt * (moving ? sp * 2.2 : 1.5);
      if (m.acts) { if (m.atkT <= 0 && m.state !== 'leap') play(m, moving ? 'run' : 'idle'); if (m.cur) m.cur.timeScale = moving ? Math.max(0.6, Math.min(1.6, sp / T.spd * (T.model === 'ape' ? 1.4 : 1))) : 1; }
      m.moving = moving;
    }
    let dy = m.yaw - m.g.rotation.y; dy = Math.atan2(Math.sin(dy), Math.cos(dy)); m.g.rotation.y += dy * Math.min(1, 8 * dt);
    if (d < 120) { if (m.mixer) m.mixer.update(dt); if (!m.acts || m.T.model === 'ape' && !m.cur) procAnim(m, dt, !!m.moving); }
    // вспышка при попадании
    const glow = !m.dead && ((m.atkT > 0 && mobT < (m.hitAt || 0)) || (m.shootAt > 0) || m.state === 'charge' || m.state === 'leap'); // замах заметен: оружие и тело светятся
    if (glow !== !!m.glow && !(m.flash > 0)) { m.glow = glow; m.inner.traverse(o => { if (o.isMesh) for (const mm of [].concat(o.material)) if (mm.emissive && mm.userData.em) glow ? mm.emissive.setRGB(0.55, 0.28, 0.02) : mm.emissive.copy(mm.userData.em); }); }
    if (m.flash > 0) { m.flash -= dt; const on = m.flash > 0; if (!on) m.glow = false; m.inner.traverse(o => { if (o.isMesh) for (const mm of [].concat(o.material)) if (mm.emissive && mm.userData.em) on ? mm.emissive.setRGB(0.8, 0.05, 0.05) : mm.emissive.copy(mm.userData.em); }); }
    m.bar.sp.visible = d < 45 && (m.state !== 'idle' || m.hp < m.hpMax || d < 20); if (m.bar.sp.visible) drawBar(m);
  }
}
// попадание пули: ближайший монстр на луче
const noFight = () => !!P.indoors && P.indoors !== 'crypt', otherSide = m => !!m.crypt !== (P.indoors === 'crypt'); // драться можно снаружи и в крипте
function mobRay(o, dir, best) {
  let hit = null; if (noFight()) return { hit, best };
  for (const m of mobs) { if (m.dead || !m.g.visible || otherSide(m)) continue; _mv.set(m.x, m.g.position.y + m.T.h * 0.5, m.z); const t = _mv.sub(o).dot(dir); if (t < 1 || t > best) continue;
    const dd = _mv.addScaledVector(dir, -t).length(); if (dd < Math.max(m.T.r, m.T.h * 0.3)) { best = t; hit = m; } }
  return { hit, best };
}
(async () => { await null; await whenWorld(); await loadMobs(); buildCamps(); buildRoams(); updateQuestUI(); })();
loadLvl(); updateXP();

// полный экран: по кнопке «Играть» и по кнопке ⛶ (если вышел из него), плюс горизонтальная ориентация
const isStandalone = () => navigator.standalone === true || matchMedia('(display-mode: standalone), (display-mode: fullscreen)').matches;
function goFull() {
  if (isStandalone()) return;
  const dd = document.documentElement;
  if (!(dd.requestFullscreen || dd.webkitRequestFullscreen)) { toast('На iPhone полный экран: «Поделиться» → «На экран Домой», потом запускай с иконки'); return; }
  const d = document.documentElement, rq = d.requestFullscreen || d.webkitRequestFullscreen;
  try { const r = rq && rq.call(d, { navigationUI: 'hide' }); if (r && r.then) r.then(() => { try { screen.orientation.lock('landscape').catch(() => {}); } catch (e) {} }).catch(() => toast('Браузер не дал включить полный экран')); else if (!rq) toast('Этот браузер не умеет полный экран'); } catch (e) {}
}

// ================= лук, меч, скейт, донат-магазин и «мозг» монстров =================
// --- донат: своя валюта 🪙 (без настоящих денег), большой скейт и супер-прыжок ---
const SHOP = { coins: 0, bigSkate: false, jump: false, nitro: false };
try { Object.assign(SHOP, JSON.parse(localStorage.getItem('island_shop') || '{}')); } catch (e) {}
function saveShop() { try { localStorage.setItem('island_shop', JSON.stringify(SHOP)); } catch (e) {} const c = $('coinT'); if (c) c.textContent = `🪙 ${SHOP.coins}`; }
function addCoins(n) { SHOP.coins += n; saveShop(); }
const jumpMul = () => SHOP.jump ? 1.35 : 1;
const SHOP_ITEMS = [
  { id: 'pack1', name: '🪙 100 монет', price: 0, give: 100, note: 'пакет валюты' },
  { id: 'pack2', name: '🪙 600 монет', price: 0, give: 600, note: 'пакет валюты (+20% бонус)' },
  { id: 'pack3', name: '🪙 2000 монет', price: 0, give: 2000, note: 'большой пакет (+33% бонус)' },
  { id: 'bigSkate', name: '🛹 Большой скейт', price: 500, note: 'длиннее, быстрее, прыгает почти вдвое выше' },
  { id: 'jump', name: '🦘 Супер-прыжок', price: 300, note: 'все прыжки на 35% выше' },
  { id: 'nitro', name: '🔥 Нитро для скейта', price: 400, note: 'на скейте кнопка «Нитро» даёт резкий рывок, заряд на 3 рывка копится сам' },
];
function buildShop() {
  if ($('shop')) return;
  const st = document.createElement('style');
  st.textContent = `#bShop{right:138px;top:144px}#coinT{position:fixed;right:16px;top:190px;font-size:12px;font-weight:900;color:#ffd35a;text-shadow:0 1px 3px #000;pointer-events:none;z-index:6}
#shop{position:fixed;left:50%;top:50%;transform:translate(-50%,-50%);width:min(92vw,440px);max-height:86vh;overflow:auto;display:none;flex-direction:column;gap:8px;padding:16px;border-radius:18px;background:var(--g2);border:1px solid var(--ln);-webkit-backdrop-filter:blur(10px);backdrop-filter:blur(10px);z-index:13}
#shop.on{display:flex}#shop h3{margin:0;font-size:17px;display:flex;justify-content:space-between;align-items:center}#shop .bal{color:#ffd35a;font-weight:900}
#shop .it{display:flex;justify-content:space-between;align-items:center;gap:10px;padding:9px 11px;border-radius:12px;background:rgba(255,255,255,.06);border:1px solid var(--ln)}
#shop .it small{display:block;color:var(--mut);font-weight:600;font-size:11.5px}#shop button{font:800 13px system-ui;border:1px solid var(--ln);border-radius:11px;padding:8px 12px;background:#2c3550;color:#fff;white-space:nowrap}
#shop button.buy{background:linear-gradient(180deg,#ffcf4a,#f0a020);color:#2a1a00;border:0}#shop button.own{background:#1f5a4a;color:#bff}#shop .hint{font-size:11px;color:var(--mut)}
#bSwing{position:fixed;right:106px;bottom:92px;width:76px;height:76px;display:none}`;
  document.head.appendChild(st);
  const b = document.createElement('div'); b.id = 'bShop'; b.className = 'pill glass'; b.textContent = '🛒 Донат'; document.body.appendChild(b);
  const c = document.createElement('div'); c.id = 'coinT'; document.body.appendChild(c);
  const s = document.createElement('div'); s.id = 'shop'; document.body.appendChild(s);
  b.addEventListener('pointerdown', e => { e.stopPropagation(); s.classList.contains('on') ? s.classList.remove('on') : openShop(); });
  saveShop();
}
function openShop() {
  const s = $('shop'); s.innerHTML = `<h3>Донат-магазин <span class="bal">🪙 ${SHOP.coins}</span> <button id="shopX">✕</button></h3>`;
  for (const it of SHOP_ITEMS) {
    const own = (it.id === 'bigSkate' && SHOP.bigSkate) || (it.id === 'jump' && SHOP.jump) || (it.id === 'nitro' && SHOP.nitro);
    const row = document.createElement('div'); row.className = 'it'; row.innerHTML = `<div><b>${it.name}</b><small>${it.note}</small></div>`;
    const bt = document.createElement('button'); bt.className = own ? 'own' : 'buy'; bt.textContent = own ? (it.id === 'bigSkate' ? 'Взять' : 'Куплено') : it.give ? 'Купить' : `${it.price} 🪙`;
    bt.onclick = () => buyShop(it); row.appendChild(bt); s.appendChild(row);
  }
  const h = document.createElement('div'); h.className = 'hint'; h.textContent = 'Игра только для тебя, поэтому покупки монет бесплатные: настоящие деньги не списываются. Монеты также падают с монстров.'; s.appendChild(h);
  s.classList.add('on'); $('shopX').onclick = () => s.classList.remove('on');
  s.onpointerdown = e => e.stopPropagation();
}
function buyShop(it) {
  if (it.give) { addCoins(it.give); toast(`+${it.give} 🪙`); return openShop(); }
  if (it.id === 'bigSkate' && SHOP.bigSkate) { $('shop').classList.remove('on'); return spawnSkate(true); }
  if (it.id === 'jump' && SHOP.jump) return toast('Супер-прыжок уже куплен');
  if (it.id === 'nitro' && SHOP.nitro) return toast('Нитро уже есть: на скейте жми «Нитро»');
  if (SHOP.coins < it.price) return toast('Не хватает монет: купи пакет 🪙');
  SHOP.coins -= it.price; if (it.id === 'bigSkate') SHOP.bigSkate = true; if (it.id === 'jump') SHOP.jump = true; if (it.id === 'nitro') SHOP.nitro = true; saveShop();
  toast(`Куплено: ${it.name}`); if (it.id === 'bigSkate') { $('shop').classList.remove('on'); spawnSkate(true); } else openShop();
}

// --- лук и меч: модели, хват, удары, стрелы ---
function bowFromScene(o) { // лук: плоскость XY, тетива со стороны -x; ставим тетивой к стрелку, рукоять в начале координат
  unskin(o); o.updateMatrixWorld(true); const b = tightBox(o), k = 1.5 / (b.max.y - b.min.y);
  o.scale.multiplyScalar(k); o.position.set(-b.max.x * k + 0.03, -(b.min.y + b.max.y) / 2 * k, -(b.min.z + b.max.z) / 2 * k);
  o.traverse(m => { if (m.isMesh) { m.frustumCulled = false; lambertize(m); for (const mm of [].concat(m.material)) { mm.side = THREE.DoubleSide; mm.color.multiplyScalar(1.6); } } });
  const g = new THREE.Group(), r = new THREE.Group(); r.rotation.y = -Math.PI / 2; r.add(o); g.add(r); return g; }
Object.assign(WKG, { bow: 1.2, arrows: 0.5, sword: 2.4 });
Object.assign(NAMES, { bow: '🏹 Лук', arrows: '➶ Колчан (12 стрел)', sword: '🗡 Меч' });
GUN.bow = { cap: 12, mag: 'arrows', rate: 0.75, auto: false, dmg: 62, bow: true };
GUN.sword = { melee: true, rate: 0.5, dmg: 58 };
async function loadWeapons2() {
  try { itemProto.bow = bowFromScene((await loadGLB('w_bow.txt')).scene); } catch (e) { console.warn('лук', e); }
  if (0) try { const o = null; o.updateMatrixWorld(true); const b = tightBox(o), k = 1.5 / (b.max.y - b.min.y);
    o.scale.multiplyScalar(k); o.position.set(-b.max.x * k + 0.03, -(b.min.y + b.max.y) / 2 * k, -(b.min.z + b.max.z) / 2 * k);
    o.traverse(m => { if (m.isMesh) { m.frustumCulled = false; lambertize(m); for (const mm of [].concat(m.material)) { mm.side = THREE.DoubleSide; mm.color.multiplyScalar(1.6); } } });
    const g = new THREE.Group(), r = new THREE.Group(); r.rotation.y = -Math.PI / 2; r.add(o); g.add(r); itemProto.bow = g;
  } catch (e) { console.warn('лук', e); }
  try { // меч: клинок вдоль +y, рукоять внизу; в руке клинок вдоль +z
    const o = (await loadGLB('w_sword.txt')).scene; unskin(o); o.updateMatrixWorld(true); const b = tightBox(o), L = b.max.y - b.min.y, k = 1.3 / L;
    o.scale.multiplyScalar(k); o.position.set(-(b.min.x + b.max.x) / 2 * k, -(b.min.y + L * 0.06) * k, -(b.min.z + b.max.z) / 2 * k);
    o.traverse(m => { if (m.isMesh) { m.frustumCulled = false; lambertize(m); for (const mm of [].concat(m.material)) { mm.color.setRGB(1, 1, 1); mm.emissive && mm.emissive.setRGB(0.12, 0.12, 0.14); } } });
    const g = new THREE.Group(), r = new THREE.Group(); r.rotation.x = Math.PI / 2; r.add(o); g.add(r); itemProto.sword = g;
  } catch (e) { console.warn('меч', e); }
  { // колчан со стрелами
    const g = new THREE.Group(), q = new THREE.Mesh(new THREE.CylinderGeometry(0.07, 0.06, 0.5, 8), new THREE.MeshLambertMaterial({ color: 0x6b3f1f })); q.position.y = 0.25; g.add(q);
    const sh = new THREE.MeshLambertMaterial({ color: 0xd9c39a }), fe = new THREE.MeshLambertMaterial({ color: 0xd8302a });
    for (let i = 0; i < 5; i++) { const a = i * 1.25, s = new THREE.Mesh(new THREE.CylinderGeometry(0.008, 0.008, 0.35, 4), sh); s.position.set(Math.cos(a) * 0.03, 0.6, Math.sin(a) * 0.03); g.add(s); const f = new THREE.Mesh(new THREE.BoxGeometry(0.002, 0.08, 0.03), fe); f.position.set(s.position.x, 0.74, s.position.z); g.add(f); }
    g.rotation.z = 0; itemProto.arrows = g;
  }
}
const arrowMesh = (() => { const g = new THREE.Group(); const s = new THREE.Mesh(new THREE.CylinderGeometry(0.012, 0.012, 0.85, 5), new THREE.MeshLambertMaterial({ color: 0xd9c39a })); s.rotation.x = Math.PI / 2; g.add(s);
  const h = new THREE.Mesh(new THREE.ConeGeometry(0.03, 0.09, 6), new THREE.MeshLambertMaterial({ color: 0x555a60 })); h.rotation.x = Math.PI / 2; h.position.z = 0.46; g.add(h);
  const f = new THREE.Mesh(new THREE.BoxGeometry(0.003, 0.07, 0.12), new THREE.MeshLambertMaterial({ color: 0xd8302a })); f.position.z = -0.38; g.add(f); const f2 = f.clone(); f2.rotation.z = Math.PI / 2; g.add(f2); return g; })();
const ARROWS = [];
function fireArrow(g) {
  const o = camera.position.clone(); aimDir(_wv2); if (!P.aiming && !aimTarget) { _wv2.x += (Math.random() - 0.5) * 0.04; _wv2.y += (Math.random() - 0.5) * 0.04; _wv2.normalize(); }
  // прицел дальше героя: ищем точку, куда смотрит перекрестие, и стреляем туда от лука
  let tgt; if (aimTarget) { tgt = new THREE.Vector3(aimTarget.x, aimTarget.g.position.y + aimTarget.T.h * 0.6, aimTarget.z); const dd = tgt.distanceTo(hero.position); tgt.y += 3 * (dd / 70) * (dd / 70); } // поправка на падение стрелы
  else tgt = o.clone().addScaledVector(_wv2, 60);
  heldGun.updateMatrixWorld(true); const start = heldGun.position.clone().addScaledVector(_gF, 0.2);
  const v = tgt.sub(start).normalize().multiplyScalar(70);
  const m = arrowMesh.clone(); m.position.copy(start); itemRoot.add(m);
  sfx('bow'); ARROWS.push({ m, v, t: 0, stuck: false, dmg: Math.round((g.dmg + Math.random() * 12) * dmgMul()), inside: P.indoors || false });
}
function updateArrows(dt) {
  for (let i = ARROWS.length - 1; i >= 0; i--) { const a = ARROWS[i]; a.t += dt;
    if (a.stuck) { if (a.t > 12) { itemRoot.remove(a.m); ARROWS.splice(i, 1); } continue; }
    a.v.y -= 6 * dt; const step = a.v.length() * dt, dir = _wv.copy(a.v).normalize(); const mr = mobRay(a.m.position.clone().addScaledVector(dir, -1.2), dir.clone(), step + 1.6); if (mr.hit) mr.best -= 1.2;
    if (mr.hit && (!a.inside || a.inside === 'crypt')) { mobHit(mr.hit, a.dmg, 'arrow'); a.m.position.addScaledVector(dir, mr.best); a.stuck = true; a.t = 10; continue; }
    a.m.position.addScaledVector(a.v, dt); a.m.lookAt(_wv2.copy(a.m.position).add(a.v));
    const gy = a.inside ? IN_Y : groundY(a.m.position.x, a.m.position.z); if (a.m.position.y < gy + 0.05 || a.t > 5) { a.stuck = true; a.t = 0; }
  }
}
// удар мечом: дуга перед героем, комбо из трёх ударов, отбрасывание
function swordStrike() {
  if (noFight()) return; const p = hero.position, fx = Math.sin(heroYaw), fz = Math.cos(heroYaw); let n = 0;
  const big = (P.combo % 3) === 2; // третий удар в серии сильнее
  for (const m of mobs) { if (m.dead || otherSide(m)) continue; const dx = m.x - p.x, dz = m.z - p.z, d = Math.hypot(dx, dz); if (d > 2.9 + m.T.r || Math.abs(m.g.position.y - p.y) > 2.5) continue;
    if ((dx * fx + dz * fz) / (d || 1) < 0.25 && d > m.T.r + 0.6) continue;
    if (m.T.model === 'skel' && m.lvl >= 4 && m.atkT <= 0 && Math.random() < 0.25) { toast('Рыцарь отбил удар мечом'); m.flash = 0.05; continue; } // рыцари иногда парируют
    mobHit(m, Math.round((GUN.sword.dmg * (big ? 1.6 : 1) + Math.random() * 10) * dmgMul()), 'melee'); n++;
    if (!m.T.boss && !m.dead) { m.vx = (dx / (d || 1)) * (big ? 9 : 5); m.vz = (dz / (d || 1)) * (big ? 9 : 5); } }
  if (n) P.shake = big ? 0.25 : 0.12;
}
const _sw1 = new THREE.Vector3(), _sw2 = new THREE.Vector3(), _sw3 = new THREE.Vector3(), _sw4 = new THREE.Vector3();
const smooth = x => x * x * (3 - 2 * x);
function bladeBasis(F, side) { _gF.copy(F).normalize(); _gU.set(0, 1, 0); if (Math.abs(_gF.y) > 0.97) _gU.set(-Math.sin(heroYaw), 0, -Math.cos(heroYaw)); _gR.crossVectors(_gF, _gU).normalize(); _gU.crossVectors(_gR, _gF).normalize(); _gM.makeBasis(_gR.clone().negate(), _gU, _gF); heldGun.quaternion.setFromRotationMatrix(_gM); }
function swordPose() {
  const B = bones; heroModel.updateMatrixWorld(true); B.RightArm.getWorldPosition(_gA); B.LeftArm.getWorldPosition(_gB);
  const f = _sw1.set(Math.sin(heroYaw), 0, Math.cos(heroYaw)), r = _sw2.set(-Math.cos(heroYaw), 0, Math.sin(heroYaw)), up = _sw3.set(0, 1, 0); // r — вправо от героя
  const mid = _gA.clone().add(_gB).multiplyScalar(0.5), sd = P.combo % 2 ? -1 : 1;
  let hand, blade;
  const T = 0.42, k = P.swingT > 0 ? 1 - P.swingT / T : -1;
  if (k < 0) { hand = _gA.clone().addScaledVector(f, 0.42).addScaledVector(up, -0.42).addScaledVector(r, -0.05); blade = f.clone().multiplyScalar(0.55).addScaledVector(up, 0.75).addScaledVector(r, -0.15); }
  else {
    const h0 = mid.clone().addScaledVector(up, 0.38).addScaledVector(r, 0.4 * sd).addScaledVector(f, 0.05), b0 = up.clone().multiplyScalar(0.7).addScaledVector(f, -0.35).addScaledVector(r, 0.45 * sd);
    const h1 = mid.clone().addScaledVector(f, 0.6).addScaledVector(up, -0.3).addScaledVector(r, -0.3 * sd), b1 = f.clone().multiplyScalar(0.85).addScaledVector(up, -0.25).addScaledVector(r, -0.55 * sd);
    const hr = _gA.clone().addScaledVector(f, 0.42).addScaledVector(up, -0.42), br = f.clone().multiplyScalar(0.55).addScaledVector(up, 0.75);
    if (k < 0.3) { const t = smooth(k / 0.3); hand = hr.lerp(h0, t); blade = br.lerp(b0, t); }
    else if (k < 0.6) { const t = smooth((k - 0.3) / 0.3); hand = h0.lerp(h1, t); blade = b0.lerp(b1, t); }
    else { const t = smooth((k - 0.6) / 0.4); hand = h1.lerp(hr, t); blade = b1.lerp(br, t); }
  }
  bladeBasis(blade); heldGun.position.copy(hand); heldGun.updateMatrixWorld(true);
  armIK('Right', hand.clone().addScaledVector(_gF, -0.06).addScaledVector(_gU, 0.05), up.clone().multiplyScalar(-1).addScaledVector(r, 0.9));
  if (k >= 0) rotBone(B.Spine, new THREE.Vector3(0, 1, 0), (k < 0.3 ? smooth(k / 0.3) * 0.5 : k < 0.6 ? 0.5 - smooth((k - 0.3) / 0.3) * 1.0 : -0.5 + smooth((k - 0.6) / 0.4) * 0.5) * sd);
  else rotBone(B.LeftArm, AX, 0.1);
}
function bowPose() {
  const B = bones; heroModel.updateMatrixWorld(true); B.RightArm.getWorldPosition(_gA); B.LeftArm.getWorldPosition(_gB);
  const raised = P.aiming || P.fireT > 0 || aimTarget;
  if (raised) { aimDir(_sw4); if (P.aimDir) _sw4.copy(P.aimDir); } else _sw4.set(Math.sin(heroYaw), -0.5, Math.cos(heroYaw)).normalize();
  _gF.copy(_sw4); _gU.set(0, 1, 0); _gR.crossVectors(_gF, _gU).normalize(); _gU.crossVectors(_gR, _gF).normalize();
  const cant = raised ? 0.18 : 0.05; const u2 = _gU.clone().multiplyScalar(Math.cos(cant)).addScaledVector(_gR, -Math.sin(cant)), r2 = new THREE.Vector3().crossVectors(_gF, u2).normalize();
  _gM.makeBasis(r2.clone().negate(), u2, _gF); heldGun.quaternion.setFromRotationMatrix(_gM);
  const sw = _gA.distanceTo(_gB), mid = _gA.clone().add(_gB).multiplyScalar(0.5);
  const grip = raised ? mid.clone().addScaledVector(_gF, sw * 1.9).addScaledVector(_gR, -sw * 0.15).addScaledVector(_gU, 0.05) : _gB.clone().addScaledVector(_gF, 0.3).addScaledVector(_gU, -0.45);
  heldGun.position.copy(grip); heldGun.updateMatrixWorld(true);
  armIK('Left', grip.clone().addScaledVector(_gF, -0.04), _gU.clone().multiplyScalar(-1).addScaledVector(_gR, -0.8));
  const draw = raised && fireCd < 0.35 && !(P.reloadT > 0); // тетива натянута, когда стрела готова
  const rh = raised ? (draw ? mid.clone().addScaledVector(_gF, 0.1).addScaledVector(_gU, 0.12).addScaledVector(_gR, sw * 0.05) : grip.clone().addScaledVector(_gF, -0.2).addScaledVector(_gR, 0.05)) : _gA.clone().addScaledVector(_gF, 0.15).addScaledVector(_gU, -0.5);
  armIK('Right', rh, _gU.clone().multiplyScalar(-0.3).addScaledVector(_gR, 1));
  if (draw) { if (!heldGun.userData.ar) { const a = arrowMesh.clone(); heldGun.add(a); heldGun.userData.ar = a; } const a = heldGun.userData.ar; a.visible = true; a.position.set(0, 0, 0.12); a.rotation.set(0, 0, 0); }
  else if (heldGun.userData.ar) heldGun.userData.ar.visible = false;
}

// --- скейт: одной ногой стоит, другой отталкивается; хорошо прыгает ---
const SK = { proto: null, board: null, riding: false, big: false, v: 0, kick: 0, ground: null };
async function loadSkate() { try { const o = (await loadGLB('w_skate.txt')).scene; unskin(o); o.updateMatrixWorld(true); const b = tightBox(o);
  const g = new THREE.Group(), r = new THREE.Group(); r.add(o); g.add(r);
  r.matrixAutoUpdate = true; const M = new THREE.Matrix4().makeBasis(new THREE.Vector3(0, -1, 0), new THREE.Vector3(0, 0, 1), new THREE.Vector3(-1, 0, 0)); r.quaternion.setFromRotationMatrix(M);
  o.position.set(-(b.min.x + b.max.x) / 2, -(b.min.y + b.max.y) / 2, -(b.min.z + b.max.z) / 2); const L = b.max.y - b.min.y, H = b.max.x - b.min.x; g.userData.L = L; g.userData.H = H;
  o.traverse(m => { if (m.isMesh) { m.frustumCulled = false; lambertize(m); } }); SK.proto = g; } catch (e) { console.warn('скейт', e); } }
function skateObj(big) { const g = SK.proto.clone(true), L = SK.proto.userData.L, k = (big ? 1.7 : 1.05) / L; g.scale.setScalar(k); const w = new THREE.Group(); g.position.y = SK.proto.userData.H * k / 2; w.add(g); w.userData.h = SK.proto.userData.H * k; return w; }
function spawnSkate(big) {
  if (!SK.proto) { loadSkate(); return toast('Скейт ещё грузится, попробуй через пару секунд'); }
  if (big && !SHOP.bigSkate) return toast('Большой скейт продаётся в «🛒 Донат»');
  if (SK.riding) skateOff(); if (SK.ground) scene.remove(SK.ground.o);
  const p = hero.position, [fx, fz] = heroFwd(), x = p.x + fx * 1.6, z = p.z + fz * 1.6, o = skateObj(big);
  o.position.set(x, P.indoors ? IN_Y : groundY(x, z), z); o.rotation.y = heroYaw + Math.PI / 2; scene.add(o); SK.ground = { o, big };
  toast(big ? '🛹 Большой скейт рядом. Подойди и встань на него' : '🛹 Скейт рядом. Подойди и встань на него');
}
function skateOn() { const gnd = SK.ground; if (!gnd) return; if (carry) return toast('Сначала поставь то, что в руках'); scene.remove(gnd.o); SK.ground = null; SK.big = gnd.big; SK.board = skateObj(SK.big); hero.add(SK.board); SK.riding = true; SK.v = 0; P.gliding = false;
  heroYaw = gnd.o.rotation.y - Math.PI / 2; toast('Джойстик — повороты, «Газ» — толкаться, «Прыжок» — прыгать, «Нитро» — рывок'); }
function skateOff() { if (!SK.riding) return; hero.remove(SK.board); SK.riding = false; const p = hero.position, o = skateObj(SK.big); o.position.set(p.x + Math.cos(heroYaw) * 0.7, P.indoors ? IN_Y : groundY(p.x, p.z), p.z - Math.sin(heroYaw) * 0.7); o.rotation.y = heroYaw + Math.PI / 2; scene.add(o); SK.ground = { o, big: SK.big }; SK.v = 0; }
function skateActs(out) {
  const p = hero.position;
  if (SK.riding) { if (P.grounded) out.push({ label: 'Сойти со скейта', fn: skateOff, pr: 1, d: 0 }); return; }
  const g = SK.ground; if (g && !carry && Math.hypot(g.o.position.x - p.x, g.o.position.z - p.z) < 2 && Math.abs(g.o.position.y - p.y) < 1.5) out.push({ label: g.big ? 'Встать на большой скейт' : 'Встать на скейт', fn: skateOn, pr: 0, d: 0 });
}
function skateDrive(mx, my, gas, jet, dt) { // джойстик — только повороты; «Прыжок» — газ (толчки ногой); «Джет» — нитро-рывок
  SK.dt = dt; const p = hero.position, max = SK.big ? 15 : 12; const y0 = heroYaw;
  const jetDown = jet && !SK.jetPrev; SK.jetPrev = jet;
  if (jetDown) { if (!SHOP.nitro) toast('Нитро продаётся в «🛒 Донат»'); else if (SK.nitro < 34) toast('Нитро заряжается…'); else { SK.nitro -= 34; SK.boostT = 0.9; P.shake = 0.15; sfx('nitro'); } }
  SK.nitro = Math.min(100, (SK.nitro ?? 100) + 12 * dt);
  SK.nitroOn = SK.boostT > 0; if (SK.nitroOn) { SK.boostT -= dt; SK.v = Math.min(max + 16, SK.v + 34 * dt); } // ультанул: резкий рывок на короткое время
  if (Math.abs(mx) > 0.15) heroYaw -= mx * (1.2 + 1.6 / (1 + Math.abs(SK.v) * 0.25)) * dt; // поворот вправо-влево
  if (my < -0.6 && P.grounded) SK.v = Math.max(0, SK.v - 9 * dt); // джойстик вниз — тормоз пяткой
  SK.kicking = !!gas && P.grounded && SK.v < max;
  if (SK.kicking) { const k0 = SK.kick % 1; SK.kick += dt * 2.6; const ph = SK.kick % 1; if (k0 < 0.4 && ph >= 0.4 && SND.ready) snd(`st_stone${Math.floor(Math.random() * 5)}`, 0.45, 0.9); if (ph > 0.35 && ph < 0.75) SK.v += 12 * dt; } // толчок на опорной части шага
  else if (SK.kick % 1 > 0.02) SK.kick = Math.min(Math.ceil(SK.kick), SK.kick + dt * 2.6);
  if (P.grounded) { SK.v -= SK.v * 0.16 * dt + Math.sign(SK.v) * 0.25 * dt; // качение
    if (!P.indoors) { const fx = Math.sin(heroYaw), fz = Math.cos(heroYaw), s2 = (groundY(p.x + fx, p.z + fz) - groundY(p.x - fx, p.z - fz)) / 2; SK.v -= s2 * 9.8 * 0.7 * dt; } } // под горку разгоняется
  SK.v = Math.max(-3, Math.min(max * 1.7 + (SK.nitroOn ? 16 : 0), SK.v)); let dy = heroYaw - y0; SK.turn = Math.atan2(Math.sin(dy), Math.cos(dy)) / Math.max(dt, 1e-3);
  P.vel.x = Math.sin(heroYaw) * SK.v; P.vel.z = Math.cos(heroYaw) * SK.v;
}
function skatePose() {
  const B = bones; if (!B.LeftUpLeg) return; const h = SK.board ? SK.board.userData.h : 0.12;
  const ph = SK.kick % 1, kicking = SK.kicking || (ph > 0.02 && ph < 0.98), Y = new THREE.Vector3(0, 1, 0);
  SK.st = (SK.st ?? 1) + ((kicking ? 0 : 1) - (SK.st ?? 1)) * Math.min(1, 6 * (SK.dt || 0.016)); const st = SK.st; // 0 — толкается, 1 — едет боком
  const lean = Math.max(-0.35, Math.min(0.35, (SK.turn || 0) * 0.25)); // в повороте наклоняется внутрь
  rotBone(B.Hips, Y, -1.15 * st - 0.15 * (1 - st)); rotBone(B.Spine, Y, 0.55 * st); rotBone(B.Hips, new THREE.Vector3(0, 0, 1), lean);
  rotBone(B.Spine, AX, 0.18 + 0.12 * (1 - st));
  // передняя (левая) нога на доске, колени согнуты; на ходу ноги расставлены вдоль доски
  rotBone(B.LeftUpLeg, AX, -0.45 * st - 0.35 * (1 - st)); rotBone(B.LeftLeg, AX, 0.6 * st + 0.55 * (1 - st));
  let dn = 0.1 * st;
  if (kicking && st < 0.9) { // толчковая (правая): ставится на землю, отталкивается назад, поднимается и возвращается
    let th, kn, d2; if (ph < 0.3) { const t = ph / 0.3; th = 0.4 - 0.75 * t; kn = 0.7 - 0.6 * t; d2 = 0.12 * t; }
    else if (ph < 0.75) { const t = (ph - 0.3) / 0.45; th = -0.35 + 0.95 * t; kn = 0.12; d2 = 0.12; }
    else { const t = (ph - 0.75) / 0.25; th = 0.6 - 0.2 * t; kn = 0.12 + 0.6 * t; d2 = 0.12 * (1 - t); }
    rotBone(B.RightUpLeg, AX, th * (1 - st) + 0.35 * st); rotBone(B.RightLeg, AX, kn * (1 - st) + 0.6 * st); dn = d2 * (1 - st) + 0.1 * st;
  } else { rotBone(B.RightUpLeg, AX, 0.35); rotBone(B.RightLeg, AX, 0.6); }
  heroModel.position.y = h - dn;
  if (!weaponReady()) bothArms(0.12, -0.95, 0.25, 0.05, -0.8, 0.55); // руки спокойно вдоль тела, чуть согнуты
}

// --- «мозг» монстров: маленькая нейросеть, которая учится прямо в бою ---
// входы: дистанция, ХП героя и своё, целится ли герой в меня, чем он вооружён, сколько своих рядом, готов ли удар, скорость героя, сзади ли я
// выходы: 0 напасть в лоб, 1 кружить, 2 зигзаг (уклоняться от пуль), 3 обойти сзади, 4 отойти и выждать
const NI = 10, NH = 14, NO = 5, TAC = ['напор', 'кружит', 'зигзаг', 'обход', 'выжидает'];
function mkNet() { const r = () => (Math.random() * 2 - 1); return { W1: Array.from({ length: NH * NI }, () => r() * 0.6), b1: new Array(NH).fill(0), W2: Array.from({ length: NO * NH }, () => r() * 0.4), b2: new Array(NO).fill(0), n: 0, rw: 0 }; }
function netFwd(N, x) {
  const h = new Array(NH); for (let i = 0; i < NH; i++) { let s = N.b1[i]; for (let j = 0; j < NI; j++) s += N.W1[i * NI + j] * x[j]; h[i] = Math.tanh(s); }
  const o = new Array(NO); let mx = -1e9; for (let k = 0; k < NO; k++) { let s = N.b2[k]; for (let i = 0; i < NH; i++) s += N.W2[k * NH + i] * h[i]; o[k] = s; mx = Math.max(mx, s); }
  let sum = 0; for (let k = 0; k < NO; k++) { o[k] = Math.exp(o[k] - mx); sum += o[k]; } for (let k = 0; k < NO; k++) o[k] /= sum; return { h, p: o };
}
function netLearn(N, x, h, p, a, adv, lr) { // градиент log π(a) · adv, плюс немного энтропии, чтобы не застревал в одной тактике
  const g = new Array(NO); for (let k = 0; k < NO; k++) g[k] = ((k === a ? 1 : 0) - p[k]) * adv + 0.02 * (1 / NO - p[k]);
  const gh = new Array(NH).fill(0);
  for (let k = 0; k < NO; k++) { N.b2[k] += lr * g[k]; for (let i = 0; i < NH; i++) { gh[i] += g[k] * N.W2[k * NH + i]; N.W2[k * NH + i] = Math.max(-6, Math.min(6, N.W2[k * NH + i] + lr * g[k] * h[i])); } }
  for (let i = 0; i < NH; i++) { const d = gh[i] * (1 - h[i] * h[i]); N.b1[i] += lr * d; for (let j = 0; j < NI; j++) N.W1[i * NI + j] = Math.max(-6, Math.min(6, N.W1[i * NI + j] + lr * d * x[j])); }
}
function teacher(x) { // стартовая «школа»: разумные привычки до первого боя
  const [d, hhp, own, aimed, ranged, allies, ready, hspd, behind] = x;
  if (own < 0.3 && ready < 0.5) return 4;
  if (aimed > 0.5 && ranged > 0.7 && d > 0.25) return 2;
  if (ranged < 0.6 && ranged > 0.3 && d < 0.35 && ready < 0.5) return 4; // у героя меч: не лезет под удар, пока не готов
  if (allies > 0.4 && behind < 0.5 && d < 0.7) return 3;
  if (ready > 0.5) return 0;
  return d < 0.4 ? 1 : (ranged > 0.7 ? 2 : 0);
}
const BRAIN = {}; let brainSaveT = 0;
function initBrains() {
  let saved = {}; try { saved = JSON.parse(localStorage.getItem('island_brain') || '{}'); } catch (e) {}
  for (const k of Object.keys(MOBT)) {
    if (saved[k] && saved[k].W1 && saved[k].W1.length === NH * NI) { BRAIN[k] = saved[k]; continue; }
    const N = mkNet(); BRAIN[k] = N; // учим на примерах учителя
    for (let it = 0; it < 3000; it++) { const x = [Math.random() * 1.2, Math.random(), Math.random(), Math.random() < 0.4 ? 1 : 0, [0, 0.5, 1][it % 3], Math.random(), Math.random() < 0.5 ? 1 : 0, Math.random(), Math.random() < 0.3 ? 1 : 0, 1];
      const f = netFwd(N, x); netLearn(N, x, f.h, f.p, teacher(x), 1, 0.05); }
  }
}
function saveBrains() { try { localStorage.setItem('island_brain', JSON.stringify(BRAIN)); } catch (e) {} }
const _bt = new THREE.Vector3(), _bt2 = new THREE.Vector3();
function mobThink(m, d) {
  const N = BRAIN[m.tk] || BRAIN[m.T.model]; if (!N) return;
  let aimed = 0; if (weaponReady()) { camera.getWorldDirection(_bt); _bt2.set(m.x, m.g.position.y + m.T.h * 0.5, m.z).sub(camera.position).normalize(); if (_bt.dot(_bt2) > 0.985 || aimTarget === m) aimed = 1; }
  const w = P.weapon && GUN[P.weapon.k], ranged = !weaponReady() ? 0 : w.melee ? 0.5 : 1;
  let allies = 0; for (const o of mobs) if (o !== m && !o.dead && o.state === 'chase' && Math.abs(o.x - m.x) < 15 && Math.abs(o.z - m.z) < 15) allies++;
  const hx = Math.sin(heroYaw), hz = Math.cos(heroYaw), behind = ((m.x - hero.position.x) * hx + (m.z - hero.position.z) * hz) / (d || 1) < -0.3 ? 1 : 0;
  const x = [Math.min(1.5, d / 20), P.hp / P.hpMax, m.hp / m.hpMax, aimed, ranged, Math.min(1, allies / 4), m.cd <= 0 ? 1 : 0, Math.min(1, Math.hypot(P.vel.x, P.vel.z) / 9), behind, 1];
  const f = netFwd(N, x); let r = Math.random(), a = 0; for (; a < NO - 1; a++) { r -= f.p[a]; if (r <= 0) break; }
  m.tac = a; (m.mem || (m.mem = [])).push({ x, h: f.h, p: f.p, a, t: mobT }); if (m.mem.length > 8) m.mem.shift();
}
function mobReward(m, R) { // хорошо — попал по герою; плохо — получил урон или погиб
  const N = BRAIN[m.tk] || BRAIN[m.T.model]; if (!N || !m.mem) return; N.n++; N.rw = N.rw * 0.98 + R * 0.02;
  for (const e of m.mem) { const age = mobT - e.t; if (age > 4) continue; const f = netFwd(N, e.x); netLearn(N, e.x, f.h, f.p, e.a, R * Math.pow(0.7, age), 0.03); }
}
// движение по тактике (вызывается из погони); возвращает [куда, скорость] или null
function tacMove(m, d, ang, dt) {
  const T = m.T, p = hero.position, tac = m.tac || 0;
  if (m.cd > 0 && d < T.range * 2.6 && tac !== 4 && tac !== 3) { if (Math.random() < dt * 0.4) m.side = -m.side; const a2 = ang + m.side * 0.9, r = T.range * (tac === 1 ? 1.9 : 1.5); return [[p.x + Math.sin(a2) * r, p.z + Math.cos(a2) * r], T.spd * (tac === 1 ? 0.75 : 0.6)]; }
  if (tac === 1) { const a2 = ang + m.side * 0.7, r = Math.max(T.range * 1.2, d * 0.7); return [[p.x + Math.sin(a2) * r, p.z + Math.cos(a2) * r], T.spd * 0.9]; }
  if (tac === 2) { m.zzT = (m.zzT || 0) - dt; if (m.zzT <= 0) { m.zz = -(m.zz || 1); m.zzT = 0.45 + Math.random() * 0.4; } const a2 = ang + m.zz * (d > 6 ? 0.75 : 0.3), r = Math.max(T.range * 0.8, d - 4); return [[p.x + Math.sin(a2) * r, p.z + Math.cos(a2) * r], T.spd * 1.15]; }
  if (tac === 3) { const ab = heroYaw + Math.PI; let df = ab - ang; df = Math.atan2(Math.sin(df), Math.cos(df)); const a2 = ang + Math.max(-0.9, Math.min(0.9, df)), r = Math.abs(df) > 0.5 ? Math.max(T.range * 1.3, Math.min(d, 7)) : T.range * 0.7; return [[p.x + Math.sin(a2) * r, p.z + Math.cos(a2) * r], T.spd * 1.1]; }
  if (tac === 4) { const r = 13; return d < r - 1 ? [[p.x + Math.sin(ang) * r, p.z + Math.cos(ang) * r], T.spd * 0.85] : null; }
  // напор: сбоку издалека, в лоб вблизи
  const fl = d > 8 ? m.flank : m.flank * d / 8, a2 = ang + fl, r = Math.max(T.range * 0.8, d * 0.45);
  return d > T.range * 0.85 ? [d > T.range * 1.6 ? [p.x + Math.sin(a2) * r, p.z + Math.cos(a2) * r] : [p.x, p.z], T.spd * (d > 25 ? 1.2 : 1.05)] : null;
}

// команды
CMD_LIST.push(['bow', 'лук'], ['arrows', 'колчан стрел'], ['sword', 'меч'], ['skate', 'скейт'], ['bigskate', 'большой скейт (донат)'], ['shop', 'донат-магазин'], ['ai', 'что выучили монстры']);
Object.assign(CMDS, {
  bow: () => spawnItem('bow'), лук: () => spawnItem('bow'), arrows: () => spawnItem('arrows'), стрелы: () => spawnItem('arrows'), sword: () => spawnItem('sword'), меч: () => spawnItem('sword'),
  skate: () => spawnSkate(false), скейт: () => spawnSkate(false), bigskate: () => spawnSkate(true), shop: () => openShop(), донат: () => openShop(), магазин: () => openShop(),
  ai: () => { const s = Object.keys(BRAIN).map(k => `${MOBT[k].name}: ${BRAIN[k].n} уроков`).join(' · '); toast('🧠 ' + s); },
});
buildShop(); initBrains();
(async () => { await null; await whenWorld(); await loadWeapons2(); await loadSkate(); })();
// --- стрелы лучников, видимость, цифры урона, вспышка при ранении ---
function losTo(m) { // нет ли горы между лучником и героем
  if (P.indoors) return false; const p = hero.position, y0 = m.g.position.y + 1.6, y1 = p.y + 1.3;
  for (let k = 0.15; k < 0.95; k += 0.12) { const x = m.x + (p.x - m.x) * k, z = m.z + (p.z - m.z) * k; if (groundY(x, z) > y0 + (y1 - y0) * k - 0.2) return false; } return true;
}
const MARROWS = [];
const rockMesh = new THREE.Mesh(new THREE.DodecahedronGeometry(0.55), new THREE.MeshLambertMaterial({ color: 0x6d6a66 }));
const spitMesh = new THREE.Mesh(new THREE.SphereGeometry(0.22, 8, 6), new THREE.MeshBasicMaterial({ color: 0x7dff3a }));
const _upY = new THREE.Vector3(0, 1, 0);
function mobShoot(m) {
  if (typeof arrowMesh === 'undefined') return; const p = hero.position, s0 = new THREE.Vector3(m.x, m.g.position.y + m.T.h * 0.62, m.z), rock = !!m.rock, spit = !!m.T.spit || rock; m.rock = false;
  const d = Math.hypot(p.x - m.x, p.z - m.z), sp = rock ? 28 : spit ? 24 : 46, t = d / sp;
  const tgt = new THREE.Vector3(p.x + P.vel.x * t * 0.9, p.y + 1.2, p.z + P.vel.z * t * 0.9); // целится с упреждением, но не идеально
  const v = tgt.sub(s0); v.y += 0.5 * 6 * t * t; v.normalize(); const err = 0.012 + d / 1600; v.x += (Math.random() - 0.5) * err * 2; v.y += (Math.random() - 0.5) * err; v.z += (Math.random() - 0.5) * err * 2; v.normalize().multiplyScalar(sp);
  sfx(spit ? 'spit' : 'mbow', m.x, m.z);
  const fan = spit && !rock && m.fan; m.fan = false; // жаба под обстрелом плюёт веером из 3 капель
  for (const yo of fan ? [-0.13, 0, 0.13] : [0]) { const vv = v.clone().applyAxisAngle(_upY, yo);
    const a = (rock ? rockMesh : spit ? spitMesh : arrowMesh).clone(); a.position.copy(s0); itemRoot.add(a); MARROWS.push({ m: a, v: vv, t: 0, dmg: spit ? Math.round(m.dmg * (fan ? 0.6 : 0.8)) : m.dmg, src: m, stuck: false, spit, rock, r: rock ? 1.1 : spit ? 0.8 : 0.6 }); }
}
function updateMobArrows(dt) {
  const p = hero.position;
  for (let i = MARROWS.length - 1; i >= 0; i--) { const a = MARROWS[i]; a.t += dt;
    if (a.stuck) { if (a.t > 6) { itemRoot.remove(a.m); MARROWS.splice(i, 1); } continue; }
    a.v.y -= 6 * dt; const o = a.m.position, ox = o.x, oy = o.y, oz = o.z; o.addScaledVector(a.v, dt); a.m.lookAt(_wv.copy(o).add(a.v));
    // ближайшая к герою точка отрезка полёта за кадр (стрела быстрая и может «перескочить»)
    const sx = o.x - ox, sz = o.z - oz, sl = sx * sx + sz * sz || 1, k = Math.max(0, Math.min(1, ((p.x - ox) * sx + (p.z - oz) * sz) / sl)), cx = ox + sx * k, cy = oy + (o.y - oy) * k, cz = oz + sz * k;
    if (P.hp > 0 && !P.indoors && Math.hypot(cx - p.x, cz - p.z) < (a.r || 0.6) && cy > p.y - 0.3 && cy < p.y + HERO_H * 0.95) { P.hitSrc = [p.x - a.v.x, p.z - a.v.z, mobT]; hurt(a.dmg, a.rock ? 'валун Стража' : a.spit ? 'яд жабы' : 'стрела лучника'); if (a.rock) { P.vel.x += a.v.x * 0.3; P.vel.z += a.v.z * 0.3; P.vel.y = 5; } MSTAT.hit++; MSTAT.dmg += a.dmg; mobReward(a.src, 1.5); itemRoot.remove(a.m); MARROWS.splice(i, 1); continue; }
    if (o.y < groundY(o.x, o.z) + 0.05 || a.t > 4) { if (a.rock) { sfx('hit', o.x, o.z); if (Math.hypot(o.x - p.x, o.z - p.z) < 2.5 && P.hp > 0) hurt(Math.round(a.dmg * 0.4), 'осколки валуна'); } a.stuck = true; a.t = a.spit ? 5.5 : 0; MSTAT.miss++; }
  }
}
const POPS = [];
function dmgPop(m, dmg) {
  if (POPS.length > 14) { const o = POPS.shift(); o.el.remove(); }
  const el = document.createElement('div'); el.className = 'dpop'; el.textContent = dmg; if (dmg >= 80) el.classList.add('big'); document.body.appendChild(el);
  POPS.push({ el, x: m.x + (Math.random() - 0.5) * 0.6, y: m.g.position.y + m.T.h * 0.9, z: m.z + (Math.random() - 0.5) * 0.6, t: 0 });
}
function updatePops(dt) {
  for (let i = POPS.length - 1; i >= 0; i--) { const q = POPS[i]; q.t += dt; q.y += dt * 1.2; if (q.t > 0.8) { q.el.remove(); POPS.splice(i, 1); continue; }
    _wv.set(q.x, q.y, q.z).project(camera); if (_wv.z > 1) { q.el.style.display = 'none'; continue; }
    q.el.style.display = 'block'; q.el.style.left = ((_wv.x + 1) / 2 * innerWidth) + 'px'; q.el.style.top = ((1 - _wv.y) / 2 * innerHeight) + 'px'; q.el.style.opacity = String(Math.min(1, (0.8 - q.t) * 3)); }
}
{ const st = document.createElement('style'); st.textContent = `.dpop{position:fixed;transform:translate(-50%,-50%);font:900 15px system-ui;color:#ffe27a;text-shadow:0 0 3px #000,0 1px 2px #000;pointer-events:none;z-index:5}.dpop.big{color:#ff7a3a;font-size:19px}
#hurtFx{position:fixed;inset:0;pointer-events:none;z-index:4;opacity:0;box-shadow:inset 0 0 120px 30px rgba(220,20,30,.75);transition:opacity .35s}
.hdir{position:fixed;left:50%;top:50%;width:26vmin;height:5vmin;pointer-events:none;z-index:5;opacity:0;border-radius:50%/100% 100% 0 0;border-top:1.4vmin solid rgba(255,40,40,.9);filter:drop-shadow(0 0 6px rgba(255,0,0,.8))}`; document.head.appendChild(st);
  const hf = document.createElement('div'); hf.id = 'hurtFx'; document.body.appendChild(hf); }
function hurtFlash(dmg) { const el = $('hurtFx'); if (!el) return; el.style.transition = 'none'; el.style.opacity = String(Math.min(1, 0.35 + dmg / 40)); void el.offsetWidth; el.style.transition = 'opacity .5s'; el.style.opacity = '0'; }
// --- сохранение игры: место, здоровье, вещи, рюкзак, задание, сундуки ---
let saveT = 0, loaded = false;
function saveGame() {
  if (!loaded || !running) return; const p = hero.position;
  if (!P.indoors && P.hp > 0 && P.grounded) P.lastOut = [p.x, p.y, p.z, heroYaw];
  const d = { v: 1, map: 3, pos: P.lastOut || null, hp: Math.round(P.hp), hpMax: P.hpMax, fuel: P.fuel, inv: P.inv, pack: P.pack, wi: P.weapon ? P.inv.indexOf(P.weapon) : -1,
    quest: QUEST, story: STORY, day: DAY.t, chests: chests.map(c => c.open ? 1 : 0), kills: P.kills || 0, treasures: P.treasures };
  try { localStorage.setItem('island_save', JSON.stringify(d)); } catch (e) {}
}
function loadGame() {
  if (loaded) return; loaded = true; let d = null; try { d = JSON.parse(localStorage.getItem('island_save') || 'null'); } catch (e) {}
  if (!d || d.v !== 1) return;
  try {
    if (d.pos && isFinite(d.pos[0]) && d.map === 3) { hero.position.set(d.pos[0], groundY(d.pos[0], d.pos[2]) + 0.1, d.pos[2]); heroYaw = d.pos[3] || 0; P.vel.set(0, 0, 0); }
    if (d.hpMax) P.hpMax = d.hpMax; P.hp = Math.max(1, Math.min(P.hpMax, d.hp || P.hpMax)); if (isFinite(d.fuel)) P.fuel = d.fuel;
    if (Array.isArray(d.inv)) { P.inv.length = 0; P.inv.push(...d.inv); } if (d.pack) wearPack(d.pack); if (d.wi >= 0 && P.inv[d.wi]) { P.weapon = P.inv[d.wi]; P.weaponOut = true; }
    if (d.story && d.story.v === 3 && d.map === 3) { Object.assign(QUEST, d.quest || {}); Object.assign(STORY, d.story); if (d.day) DAY.t = d.day; } else if (true) { /* старый сюжет: начинаем «Остров доктора Моро» заново, вещи и уровень остаются */ } else { QUEST.step = 0; if (QUEST.taken) for (const k in QUEST.taken) STORY.relics[k] = 1; } updateQuestUI();
    if (Array.isArray(d.chests) && d.map === 3) d.chests.forEach((o, i) => { if (o && chests[i]) chests[i].open = true; }); P.treasures = d.treasures || 0; P.kills = d.kills || 0;
    const restoreParts = () => { if (!CAMPS[0].partObj) return setTimeout(restoreParts, 1000); for (const c of CAMPS) if (c.partObj) c.partObj.visible = !!(QUEST.cleared && QUEST.cleared[c.id]) && trialDone(c.id) && !(QUEST.taken && QUEST.taken[c.id]); };
    restoreParts(); setTimeout(() => toast('Игра загружена: продолжаешь с того же места'), 600);
  } catch (e) { console.warn('сохранение не прочиталось', e); }
}
addEventListener('pagehide', saveGame); document.addEventListener('visibilitychange', () => { if (document.hidden) saveGame(); });
{ // кнопка «Новая игра» на стартовом экране, если есть сохранение
  const go = $('go'); if (go && localStorage.getItem('island_save')) { const b = document.createElement('button'); b.id = 'newGame'; b.textContent = 'Новая игра (стереть сохранение)';
    b.style.cssText = 'margin-top:10px;font:700 12px system-ui;padding:7px 14px;border-radius:14px;border:1px solid rgba(255,255,255,.2);background:rgba(255,255,255,.06);color:#9aa7c2';
    b.onclick = e => { e.stopPropagation(); if (!b.dataset.sure) { b.dataset.sure = 1; b.textContent = 'Точно? Нажми ещё раз'; return; } for (const k of ['island_save', 'island_lvl', 'island_built']) localStorage.removeItem(k); location.reload(); };
    go.insertAdjacentElement('afterend', b); (go.querySelector('span') || go).textContent = 'ПРОДОЛЖИТЬ'; } }
// ================= звук: всё синтезируется на лету, без файлов =================
const SFX = { ctx: null, vol: 0.7, on: true, last: {} };
try { const v = JSON.parse(localStorage.getItem('island_snd') || 'null'); if (v) { SFX.vol = v.vol; SFX.on = v.on; } } catch (e) {}
// iPhone: звук WebAudio глушится переключателем «без звука», если сессия не «playback»; включаем её и тихую дорожку <audio>
const SILENT_WAV = 'data:audio/wav;base64,UklGRl4RAABXQVZFZm10IBAAAAABAAEAIlYAAESsAAACABAAZGF0YToRAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=';
function sfxUnlockIOS() {
  if (!SFX.ttsOk && window.speechSynthesis) { SFX.ttsOk = 1; try { const u = new SpeechSynthesisUtterance(' '); u.volume = 0; speechSynthesis.speak(u); } catch (e) {} }
  try { if (navigator.audioSession) navigator.audioSession.type = 'playback'; } catch (e) {}
  if (!SFX.tag) { try { const a = SFX.tag = document.createElement('audio'); a.src = SILENT_WAV; a.loop = true; a.setAttribute('playsinline', ''); a.volume = 0.01; } catch (e) {} }
  if (SFX.tag && SFX.tag.paused) { const pr = SFX.tag.play(); if (pr && pr.catch) pr.catch(() => {}); }
}
function sfxInit() {
  sfxUnlockIOS();
  if (SFX.ctx) { if (SFX.ctx.state !== 'running') { const pr = SFX.ctx.resume(); if (pr && pr.catch) pr.catch(() => {}); } return; }
  try { const C = window.AudioContext || window.webkitAudioContext; if (!C) return; const c = SFX.ctx = new C(); { const sb = c.createBufferSource(); sb.buffer = c.createBuffer(1, 1, 22050); sb.connect(c.destination); sb.start(0); } if (c.state !== 'running') c.resume(); SFX.master = c.createGain(); SFX.master.gain.value = SFX.on ? SFX.vol : 0; SFX.master.connect(c.destination);
    const b = c.createBuffer(1, c.sampleRate, c.sampleRate), d = b.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; SFX.nb = b;
    // постоянные петли: джетпак, колёса скейта, мотор байка
    const loop = (freq, type) => { const s = c.createBufferSource(); s.buffer = b; s.loop = true; const f = c.createBiquadFilter(); f.type = type; f.frequency.value = freq; const g = c.createGain(); g.gain.value = 0; s.connect(f); f.connect(g); g.connect(SFX.master); s.start(); return { g, f }; };
    SFX.jet = loop(700, 'bandpass'); SFX.roll = loop(300, 'lowpass');
    const o = c.createOscillator(); o.type = 'sawtooth'; o.frequency.value = 45; const of = c.createBiquadFilter(); of.type = 'lowpass'; of.frequency.value = 400; const og = c.createGain(); og.gain.value = 0; o.connect(of); of.connect(og); og.connect(SFX.master); o.start(); SFX.eng = { o, g: og };
  } catch (e) { SFX.ctx = null; }
}
for (const ev of ['pointerdown', 'touchstart', 'touchend', 'click', 'keydown']) addEventListener(ev, sfxInit, { capture: true, passive: true });
function sfxSetVol() { if (SFX.master) SFX.master.gain.value = SFX.on ? SFX.vol : 0; try { localStorage.setItem('island_snd', JSON.stringify({ vol: SFX.vol, on: SFX.on })); } catch (e) {} }
function _tone(t0, f, dur, type, vol, f2) { const c = SFX.ctx, o = c.createOscillator(), g = c.createGain(); o.type = type; o.frequency.setValueAtTime(f, t0); if (f2) o.frequency.exponentialRampToValueAtTime(Math.max(20, f2), t0 + dur);
  g.gain.setValueAtTime(vol, t0); g.gain.exponentialRampToValueAtTime(0.001, t0 + dur); o.connect(g); g.connect(SFX.bus); o.start(t0); o.stop(t0 + dur + 0.02); }
function _noise(t0, dur, vol, freq, ftype = 'lowpass', f2, q = 1) { const c = SFX.ctx, s = c.createBufferSource(), f = c.createBiquadFilter(), g = c.createGain(); s.buffer = SFX.nb; f.type = ftype; f.frequency.setValueAtTime(freq, t0); f.Q.value = q; if (f2) f.frequency.exponentialRampToValueAtTime(f2, t0 + dur);
  g.gain.setValueAtTime(vol, t0); g.gain.exponentialRampToValueAtTime(0.001, t0 + dur); s.connect(f); f.connect(g); g.connect(SFX.bus); s.start(t0, Math.random() * 0.5); s.stop(t0 + dur + 0.02); }
function sfx(name, x, z, m) {
  const c = SFX.ctx; if (!c || !SFX.on || c.state !== 'running') return; const now = c.currentTime;
  if (SFX.last[name] && now - SFX.last[name] < 0.04) return; SFX.last[name] = now; if (sfxSample(name, x, z, m)) return; // не больше 25 одинаковых в секунду
  let k = 1; if (x !== undefined) { const d = Math.hypot(x - hero.position.x, z - hero.position.z); k = Math.max(0, 1 - d / 70); if (k <= 0.02) return; }
  const bus = c.createGain(); bus.gain.value = k; bus.connect(SFX.master); SFX.bus = bus; const t = now;
  switch (name) {
    case 'ak': _noise(t, 0.13, 0.55, 2200, 'lowpass', 400); _tone(t, 120, 0.09, 'square', 0.22, 45); break;
    case 'pistol': _noise(t, 0.11, 0.5, 3000, 'lowpass', 500); _tone(t, 170, 0.07, 'square', 0.18, 60); break;
    case 'bow': _tone(t, 240, 0.16, 'triangle', 0.25, 130); _noise(t, 0.09, 0.15, 3500, 'highpass'); break;
    case 'mbow': _tone(t, 200, 0.14, 'triangle', 0.2, 120); break;
    case 'spit': _noise(t, 0.2, 0.3, 500, 'bandpass', 1600, 3); break;
    case 'swing': _noise(t, 0.24, 0.32, 700, 'bandpass', 2600, 2); break;
    case 'hit': _noise(t, 0.09, 0.4, 700); _tone(t, 95, 0.09, 'sine', 0.35, 50); break;
    case 'bone': _tone(t, 520, 0.05, 'square', 0.12, 300); _noise(t, 0.05, 0.2, 2500, 'bandpass', 0, 4); break;
    case 'hurt': _tone(t, 170, 0.2, 'sawtooth', 0.2, 90); _noise(t, 0.12, 0.25, 500); break;
    case 'die': _tone(t, 280, 0.55, 'sawtooth', 0.18, 55); break;
    case 'boom': _noise(t, 1.3, 1.0, 900, 'lowpass', 60); _tone(t, 70, 0.9, 'sine', 0.7, 28); break;
    case 'pick': _tone(t, 880, 0.08, 'sine', 0.2, 1320); break;
    case 'lvl': [523, 659, 784, 1046].forEach((f, i) => _tone(t + i * 0.09, f, 0.25, 'triangle', 0.22)); break;
    case 'growl': _tone(t, 110, 0.3, 'sawtooth', 0.14, 70); _noise(t, 0.25, 0.12, 300); break;
    case 'dash': _noise(t, 0.18, 0.25, 1200, 'bandpass', 400, 2); break;
    case 'nitro': _noise(t, 0.8, 0.5, 2000, 'bandpass', 300, 1.5); break;
    case 'click': _tone(t, 660, 0.04, 'square', 0.08); break;
    case 'splash': _noise(t, 0.6, 0.7, 1800, 'lowpass', 250); _noise(t + 0.05, 0.4, 0.25, 4000, 'highpass'); break;
    case 'swim': _noise(t, 0.35, 0.22, 900, 'bandpass', 500, 1.2); break;
  }
}
function updateSfx(dt) {
  if (!SFX.ctx || !SFX.jet) return; const t = SFX.ctx.currentTime;
  SFX.jet.g.gain.setTargetAtTime(P.jetting && !SND.ready ? 0.35 : 0, t, 0.05);
  const sk = SK.riding && P.grounded ? Math.min(1, Math.abs(SK.v) / 12) : 0; SFX.roll.g.gain.setTargetAtTime(sk * 0.3, t, 0.08); SFX.roll.f.frequency.setTargetAtTime(150 + sk * 500, t, 0.1);
  const b = typeof riding === 'function' && riding(); const on = b && b.eng === 2; SFX.eng.g.gain.setTargetAtTime(on && !SND.ready ? 0.12 : 0, t, 0.1); if (on) SFX.eng.o.frequency.setTargetAtTime(38 + Math.abs(b.spd || 0) * 4, t, 0.1);
}
{ // громкость в настройках камеры
  const sf = $('sFull'); if (sf) { const row = document.createElement('div'); row.className = 'row';
    row.innerHTML = `<label>Звук <b id="sVolV"></b></label><input type="range" id="sVol" min="0" max="1" step="0.05">`; sf.parentNode.insertBefore(row, sf);
    const r = $('sVol'); r.value = SFX.on ? SFX.vol : 0; $('sVolV').textContent = Math.round(r.value * 100) + '%';
    r.oninput = () => { SFX.vol = +r.value; SFX.on = SFX.vol > 0; $('sVolV').textContent = Math.round(SFX.vol * 100) + '%'; sfxInit(); sfxSetVol(); };
    const row2 = document.createElement('div'); row2.className = 'row'; row2.innerHTML = `<label>Музыка <b id="sMusV"></b></label><input type="range" id="sMus" min="0" max="1" step="0.05">`; sf.parentNode.insertBefore(row2, sf);
    const r2 = $('sMus'); setTimeout(() => { r2.value = MUS.vol; $('sMusV').textContent = Math.round(MUS.vol * 100) + '%'; }, 0);
    r2.oninput = () => { MUS.vol = +r2.value; $('sMusV').textContent = Math.round(MUS.vol * 100) + '%'; try { localStorage.setItem('island_mus', JSON.stringify(MUS.vol)); } catch (e) {} }; } }

// индикатор: откуда прилетел удар (красная дуга у края экрана)
const HDIR = [];
function hitDir() {
  const p = hero.position; let src = null;
  if (P.hitSrc && mobT - P.hitSrc[2] < 0.05) src = P.hitSrc;
  else { let bd = 40; for (const m of mobs) { if (m.dead || m.state === 'idle' || m.state === 'home') continue; const d = Math.hypot(m.x - p.x, m.z - p.z); if (d < bd) { bd = d; src = [m.x, m.z]; } } }
  if (!src) return; const vx = src[0] - p.x, vz = src[1] - p.z; if (Math.hypot(vx, vz) < 0.3) return;
  const fx = -Math.sin(camYaw), fz = -Math.cos(camYaw), ang = Math.atan2(vx * -fz + vz * fx, vx * fx + vz * fz);
  let el = HDIR.find(e => e.t <= 0); if (!el) { if (HDIR.length >= 4) el = HDIR[0]; else { const d = document.createElement('div'); d.className = 'hdir'; document.body.appendChild(d); el = { el: d, t: 0 }; HDIR.push(el); } }
  el.t = 1.1; el.el.style.transform = `translate(-50%,-50%) rotate(${ang}rad) translateY(-30vmin)`; el.el.style.opacity = '1';
}
function updateHitDir(dt) { for (const e of HDIR) if (e.t > 0) { e.t -= dt; e.el.style.opacity = String(Math.max(0, Math.min(1, e.t / 0.6))); } }
// ===== настоящие звуки (записи, snd.txt) =====
const SND = { buf: {}, raw: null, ready: false, loops: {}, amb: {}, stepD: 0, foot: 0, t: 0, prev: {} };
fetch('snd.txt?v=' + (window.APP_V || 1)).then(r => r.text()).then(t => { SND.raw = JSON.parse(t); sndDecode(); }).catch(() => {});
function sndDecode() {
  const c = SFX.ctx; if (!c || !SND.raw || SND.decoding) return; SND.decoding = true; const keys = Object.keys(SND.raw); let left = keys.length;
  for (const k of keys) { const b = atob(SND.raw[k]), u = new Uint8Array(b.length); for (let i = 0; i < b.length; i++) u[i] = b.charCodeAt(i);
    const done = buf => { if (buf) SND.buf[k] = buf; if (--left === 0) { SND.ready = true; SND.raw = null; sndStartLoops(); } };
    try { const pr = c.decodeAudioData(u.buffer, done, () => done(null)); if (pr && pr.catch) pr.catch(() => {}); } catch (e) { done(null); } }
}
// петля без щелчка: обрезаем тишину mp3 по краям
function sndLoop(key, vol = 0) {
  const c = SFX.ctx, b = SND.buf[key]; if (!b) return null; const s = c.createBufferSource(); s.buffer = b; s.loop = true;
  const d = b.getChannelData(0); let a = 0, z = d.length - 1; while (a < d.length / 4 && Math.abs(d[a]) < 0.002) a++; while (z > d.length * 3 / 4 && Math.abs(d[z]) < 0.002) z--;
  s.loopStart = a / b.sampleRate + 0.03; s.loopEnd = z / b.sampleRate - 0.03; const g = c.createGain(); g.gain.value = vol; s.connect(g); g.connect(SFX.master); s.start(0, s.loopStart); return { s, g };
}
function sndStartLoops() {
  const L = SND.loops; L.jet = sndLoop('jet'); L.engine = sndLoop('engine');
  for (const k of ['wind', 'birds', 'crickets', 'river', 'fire', 'drone']) SND.amb[k] = sndLoop(k);
  // музыка грузится отдельно, после звуков
  fetch('mus.txt?v=' + (window.APP_V || 1)).then(r => r.text()).then(t => { const j = JSON.parse(t), c = SFX.ctx; let left = 2;
    for (const k in j) { const b = atob(j[k]), u = new Uint8Array(b.length); for (let i = 0; i < b.length; i++) u[i] = b.charCodeAt(i);
      const done = buf => { if (buf) SND.buf[k] = buf; if (--left === 0) SND.mus = { calm: sndLoop('m_calm'), fight: sndLoop('m_fight') }; };
      try { const pr = c.decodeAudioData(u.buffer, done, () => done(null)); if (pr && pr.catch) pr.catch(() => {}); } catch (e) { done(null); } } }).catch(() => {});
}
const MUS = { vol: 0.6, fight: 0 }; try { const v = JSON.parse(localStorage.getItem('island_mus') || 'null'); if (v !== null) MUS.vol = v; } catch (e) {}
// проиграть запись: громкость, высота, точка в мире (затухание и панорама)
function snd(key, vol = 1, rate = 1, x, z) {
  const c = SFX.ctx; if (!c || !SFX.on || c.state !== 'running') return; const b = SND.buf[key]; if (!b) return false;
  let k = vol, pan = 0; if (x !== undefined) { const dx = x - hero.position.x, dz = z - hero.position.z, d = Math.hypot(dx, dz); k *= Math.max(0, 1 - d / 75) ** 1.6; if (k < 0.01) return true;
    const fx = -Math.sin(camYaw), fz = -Math.cos(camYaw); pan = Math.max(-0.8, Math.min(0.8, (dx * -fz + dz * fx) / Math.max(4, d))); }
  const s = c.createBufferSource(); s.buffer = b; s.playbackRate.value = rate * (0.96 + Math.random() * 0.08); const g = c.createGain(); g.gain.value = k; s.connect(g);
  if (pan && c.createStereoPanner) { const p = c.createStereoPanner(); p.pan.value = pan; g.connect(p); p.connect(SFX.master); } else g.connect(SFX.master); s.start(); return true;
}
const rpick = (...a) => a[Math.floor(Math.random() * a.length)];
function mobVoice(m, what) { // голоса мобов по типу
  const md = m.T.model, x = m.x, z = m.z;
  if (m.T.boss) return snd(what === 'die' ? 'roar_boss' : rpick('roar_boss', 'growl1'), what === 'atk' ? 0.8 : 1, what === 'die' ? 0.8 : 1, x, z);
  if (md === 'ape') return snd(what === 'alert' || what === 'die' ? 'roar_ape' : rpick('growl1', 'growl2'), 0.9, what === 'die' ? 0.85 : 1.05, x, z);
  if (md === 'toad') return snd(what === 'die' ? 'mob_die2' : 'frog', 0.8, 0.75, x, z);
  return snd(what === 'die' ? rpick('mob_die', 'mob_die2') : what === 'hurt' ? 'mob_hurt' : rpick('skel_v', 'skel_v2', 'roar_s'), 0.6, m.T.lvl >= 4 ? 0.85 : 1.1, x, z);
}
// старые имена звуков → записи (если записи ещё не загрузились — синтезатор)
function sfxSample(name, x, z, m) {
  if (!SND.ready) return false;
  switch (name) {
    case 'ak': snd('ak', 0.75, 1, x, z); return true;
    case 'pistol': snd('pistol', 0.7, 1, x, z); return true;
    case 'bow': snd('bow', 0.8); return true;
    case 'mbow': snd('bow', 0.5, 1.15, x, z); return true;
    case 'spit': snd('spit', 0.6, 1.3, x, z); return true;
    case 'swing': snd(rpick('swing1', 'swing2', 'swing3'), 0.8); snd(rpick('whoosh', 'whoosh2'), 0.35, 1.2); snd(rpick('cloth1', 'cloth2'), 0.25); return true;
    case 'hit': if (P.weapon && P.weapon.k === 'sword') snd('slash', 0.7, 1, x, z); else snd('imp_punch', 0.45, 1.3, x, z); snd('imp_soft', 0.5, 1, x, z); if (m && Math.random() < 0.35) mobVoice(m, 'hurt'); return true;
    case 'bone': if (P.weapon && P.weapon.k === 'sword') snd('slash', 0.5, 1.1, x, z); snd('imp_bone', 0.9, 0.9, x, z); snd('imp_punch', 0.35, 1.2, x, z); if (m && Math.random() < 0.3) mobVoice(m, 'hurt'); return true;
    case 'hurt': snd(rpick('grunt1', 'grunt2', 'grunt3', 'grunt4'), 0.7); snd('imp_punch', 0.45); return true;
    case 'die': if (m) mobVoice(m, 'die'); else snd('grunt5', 0.8); snd('drop', 0.5, 0.8, x, z); return true;
    case 'boom': snd('boom', 1, 1, x, z); return true;
    case 'pick': snd(rpick('leather', 'belt'), 0.6); return true;
    case 'growl': if (m) mobVoice(m, 'atk'); else snd('growl1', 0.6, 1, x, z); return true;
    case 'dash': snd('whoosh2', 0.6, 0.9); snd('cloth3', 0.4); return true;
    case 'nitro': snd('whoosh', 0.8, 0.6); return false; // плюс синтез
    case 'click': snd('click', 0.35); return true;
    case 'lvl': snd('bell', 0.35, 1.5); return false;
  }
  return false;
}
// поверхность под ногами
function surfaceAt() {
  const p = hero.position; if (P.indoors) return P.indoors === 'home' ? 'wood' : 'stone';
  const u = p.x / S, v = p.z / S; if (roadDist(u, v) < RHW * 1.1) return 'stone'; const r = regionAt(u, v) || ''; if (/Снеж/.test(r)) return 'snow'; if (/Руин|Замок|Цитад/.test(r) && slopeAt(u, v) > 0.25) return 'stone'; return 'grass';
}
let _ambT = 0;
function updateSnd(dt) {
  if (SFX.ctx && SND.raw && !SND.decoding && SFX.ctx.state === 'running') sndDecode();
  if (!SND.ready || !SFX.ctx) return; const c = SFX.ctx, t = c.currentTime, p = hero.position, pr = SND.prev;
  // шаги
  const rb = typeof riding === 'function' && riding(); const hs = Math.hypot(P.vel.x, P.vel.z);
  if (P.grounded && !rb && !SK.riding && !P.swimming && hs > 0.8) { SND.stepD += hs * dt; const stride = hs > 6 ? 1.75 : 1.25; if (SND.stepD > stride) { SND.stepD = 0; const s = surfaceAt(); snd(`st_${s}${Math.floor(Math.random() * 5)}`, Math.min(0.9, 0.35 + hs * 0.06) * (s === 'snow' ? 1.2 : 1)); if (hs > 6 && Math.random() < 0.25) snd(rpick('cloth1', 'cloth2', 'cloth3'), 0.12); } } else if (!P.grounded) SND.stepD = 0.9;
  // приземление и прыжок
  if (pr.gr === false && P.grounded && !rb) { const v = -(pr.vy || 0); if (v > 3) { snd('land', Math.min(1, 0.3 + v * 0.06), 1); const s = surfaceAt(); snd(`st_${s}${Math.floor(Math.random() * 5)}`, 0.7); if (v > 12) snd('grunt5', 0.4); } }
  if (pr.gr === true && !P.grounded && P.vel.y > 4 && !P.jetting) snd(rpick('cloth1', 'cloth2'), 0.4);
  pr.gr = P.grounded; pr.vy = P.vel.y;
  // планер
  if (pr.gl !== P.gliding) { if (P.gliding) { snd('cloth3', 0.7, 0.8); snd('whoosh', 0.5, 0.7); } else if (pr.gl) snd('cloth2', 0.5); pr.gl = P.gliding; }
  // оружие в руки, перезарядка
  if (pr.w !== P.weapon) { const w = P.weapon; if (w) { if (w.k === 'sword') snd('draw', 0.8); else if (w.k === 'bow') snd('leather', 0.7); else { snd('metalclick', 0.7); snd('cloth1', 0.3); } } pr.w = w; }
  const rl = P.reloadT > 0; if (rl && !pr.rl && P.weapon) snd(P.weapon.k === 'ak' ? 'reload_ak' : 'reload_p', 0.8); pr.rl = rl;
  // вход/выход, сундук, кристалл, монеты, предметы
  if (pr.ind !== undefined && pr.ind !== P.indoors) { snd(P.indoors ? 'door_o' : 'door_c', 0.8); snd('creak', 0.3); } pr.ind = P.indoors;
  if (pr.tr !== undefined && P.treasures > pr.tr) { snd('latch', 0.8); snd('creak', 0.6); setTimeout(() => snd('coins', 0.8), 350); } pr.tr = P.treasures;
  if (pr.fu !== undefined && P.fuel - pr.fu > 3 && !P.inf) { snd('glass', 0.7, 1.3); snd('glass2', 0.3, 1.6); } pr.fu = P.fuel;
  if (pr.co !== undefined && SHOP.coins > pr.co) snd('coins', 0.5, 1.1); pr.co = SHOP.coins;
  if (pr.sw !== undefined && P.swimming && !pr.sw) { sfx('splash'); } pr.sw = P.swimming; if (P.swimming && hs > 0.5) { SND.swD = (SND.swD || 0) + hs * dt; if (SND.swD > 1.6) { SND.swD = 0; sfx('swim'); } }
  // мотор байка
  const on = rb && rb.eng === 2; if (pr.eng !== on) { if (on) { snd('metalclick', 0.6); } pr.eng = on; }
  const L = SND.loops;
  if (L.engine) { L.engine.g.gain.setTargetAtTime(on ? 0.35 + Math.min(0.3, Math.abs(rb.spd || 0) * 0.015) : 0, t, 0.12); L.engine.s.playbackRate.setTargetAtTime(on ? 0.7 + Math.min(1.3, Math.abs(rb.spd || 0) * 0.045) : 0.7, t, 0.12); }
  if (L.jet) { L.jet.g.gain.setTargetAtTime(P.jetting ? 0.55 : 0, t, P.jetting ? 0.04 : 0.15); L.jet.s.playbackRate.setTargetAtTime(P.jetting ? 1 + Math.min(0.2, P.vel.y * 0.02) : 0.8, t, 0.1); }
  // окружение (раз в 0,4 с)
  _ambT -= dt; if (_ambT <= 0) { _ambT = 0.4; const A = SND.amb, u = p.x / S, v = p.z / S, out = !P.indoors, reg = out ? regionAt(u, v) || '' : '', snow = /Снеж/.test(reg);
    const night = typeof isNight === 'function' && isNight(); const g = groundY(p.x, p.z), alt = Math.max(0, p.y - g);
    const fall = Math.hypot(P.vel.x, P.vel.y, P.vel.z); const set = (k, val, tc = 1.2) => { if (A[k]) A[k].g.gain.setTargetAtTime(val, t, tc); };
    set('birds', out && !snow && !night ? 0.32 : 0); set('crickets', out && night && !snow ? 0.3 : 0);
    set('wind', out ? Math.min(0.7, (snow ? 0.32 : 0.09) + alt * 0.006 + (P.gliding || P.jetting || alt > 4 ? fall * 0.018 : 0)) : 0, 0.5);
    let wd = 1e9; if (out) { const rd = riverDist(u, v); wd = rd.r >= 0 ? Math.max(0, rd.d - rd.hw) * S : 1e9; for (let i = 0; i < 6 && wd > 8; i++) { const a = i * 1.047, x = p.x + Math.cos(a) * 18, z = p.z + Math.sin(a) * 18; if (waterLevel(x, z) > groundY(x, z)) wd = 18; } }
    set('river', out ? Math.max(0, 0.45 * (1 - wd / 45)) : 0);
    let fd = 1e9; if (out) for (const c2 of CAMPS) if (c2.fire && c2.fire.visible) fd = Math.min(fd, Math.hypot(c2.x - p.x, c2.z - p.z)); set('fire', Math.max(0, 0.5 * (1 - fd / 22)), 0.6);
    // музыка: спокойная днём, боевая — когда рядом дерутся
    if (SND.mus) { let ch = 0; for (const m of mobs) if (!m.dead && (m.state === 'chase' || m.state === 'charge' || m.state === 'leap') && Math.hypot(m.x - p.x, m.z - p.z) < (m.T.boss ? 70 : 35)) ch += m.T.boss ? 3 : 1;
      MUS.fight = ch >= 2 ? Math.min(1, MUS.fight + 0.25) : Math.max(0, MUS.fight - 0.06); const calm = (P.indoors === 'home' ? 0.6 : out && !night ? 1 : 0.15) * (1 - MUS.fight);
      if (SND.mus.calm) SND.mus.calm.g.gain.setTargetAtTime(0.32 * MUS.vol * calm, t, 1.5); if (SND.mus.fight) SND.mus.fight.g.gain.setTargetAtTime(0.4 * MUS.vol * MUS.fight, t, MUS.fight > 0.5 ? 0.6 : 2); }
    set('drone', P.indoors && P.indoors !== 'garage' || (typeof mystic === 'number' && mystic > 0) ? 0.22 : (P.indoors ? 0.08 : 0), 1.5); }
  // шаги ближних мобов
  for (const m of mobs) { if (m.dead || !m.g.visible) continue; const d = Math.hypot(m.x - p.x, m.z - p.z); if (d > 26) continue; const sp = Math.hypot(m.vx || 0, m.vz || 0); if (sp < 1) continue;
    m._sd = (m._sd || 0) + sp * dt; const st = m.T.model === 'ape' || m.T.boss ? 2.6 : 1.5; if (m._sd > st) { m._sd = 0; if (m.T.model === 'ape' || m.T.boss) snd('land2', 0.5, 0.6, m.x, m.z); else if (m.T.model === 'toad') { if (Math.random() < 0.15) snd('frog_jump', 0.4, 0.8, m.x, m.z); } else snd(Math.random() < 0.5 ? 'imp_bone' : `st_grass${Math.floor(Math.random() * 5)}`, 0.22, 1.3, m.x, m.z); } }
  // сердце при малом ХП
  if (P.hp > 0 && P.hp < P.hpMax * 0.25) { SND.hb = (SND.hb || 0) - dt; if (SND.hb <= 0) { SND.hb = 0.9; snd('heart', 0.6); } }
}
// щелчок любой кнопки интерфейса
addEventListener('pointerdown', e => { const b = e.target.closest && e.target.closest('button,.btn,.ib,[data-act]'); if (b && SND.ready) snd('click', 0.25, 1.1); }, { capture: true, passive: true });

// ================= СЮЖЕТ «ИСКАТЕЛЬ» =================
// Седьмой искатель прилетает на аномальный остров за реликвиями. Дом погибшего шестого (Матвея Корна) — теперь его.
const STORY = { v: 3, mo: { st: 0 }, relics: {}, pages: {}, seen: {}, ending: '', flags: {}, tokens: {} };
QTEXT.length = 0; QTEXT.push(
  'Спустись на остров',
  'Войди в дом Матвея на Хуторе',
  'Спустись в подвал (люк под ковром) и возьми оружие Матвея',
  'Забери реликвии из четырёх логов',
  'Отнеси реликвии к бункеру в горке',
  'Иди в Тёмную цитадель. Найди Матвея',
  'Глава окончена. Остров твой — исследуй, охоться, собирай дневник');
const RELICS = {
  ruins:  { name: 'Око Пустых',     col: 0x66ccff, perk: 'страницы дневника видно на карте' },
  lake:   { name: 'Жабья слеза',    col: 0x55ff99, perk: 'здоровье восстанавливается втрое быстрее' },
  castle: { name: 'Печать рыцаря',  col: 0xff5a5a, perk: 'урон +15%' },
  snow:   { name: 'Сердце холода',  col: 0xbfe6ff, perk: 'джетпак сам понемногу заправляется' },
};
const relicN = () => Object.keys(STORY.relics).length;
// ---------- голоса (озвучка через синтез речи телефона) ----------
const VOX = { list: [], f: null, m: null };
function voxLoad() { try { const v = speechSynthesis.getVoices().filter(x => /^ru/i.test(x.lang)); if (!v.length) return; VOX.list = v;
  VOX.f = v.find(x => /Milena|Милена|Katya|Катя|Irina|Ирина|Alena|Алёна|Elena|female|Google/i.test(x.name)) || v[0];
  VOX.m = v.find(x => /Yuri|Юрий|Maxim|Максим|Dmitri|Дмитрий|Pavel|Павел|male/i.test(x.name) && !/female/i.test(x.name)) || null; } catch (e) {} }
try { voxLoad(); speechSynthesis.onvoiceschanged = voxLoad; } catch (e) {}
const WHO = { eho: { n: 'ЭХО', c: '#f5d547' }, matvey: { n: 'Матвей', c: '#ffd166' }, lexa: { n: 'Лёха', c: '#7dffa8' }, boss: { n: 'Страж', c: '#ff5a5a' }, corp: { n: '«Грань»', c: '#9fb3ff' }, hero: { n: 'Ты', c: '#fff' }, pilot: { n: 'Пилот Ильин', c: '#ffb27a' } };
function speak(who, text, onend) {
  let done = false; const fin = () => { if (done) return; done = true; onend && onend(); };
  const est = 900 + text.length * 62; // запасной таймер, если голоса нет
  try { if (!window.speechSynthesis || !SFX.on || SFX.vol <= 0) { setTimeout(fin, est); return est; }
    const u = new SpeechSynthesisUtterance(text.replace(/[«»]/g, '')); u.lang = 'ru-RU';
    if (who === 'eho') { if (VOX.f) u.voice = VOX.f; u.pitch = 1.15; u.rate = 1.04; }
    else if (who === 'matvey') { if (VOX.m) u.voice = VOX.m; else if (VOX.f) u.voice = VOX.f; u.pitch = VOX.m ? 0.9 : 0.55; u.rate = 0.93; }
    else if (who === 'lexa') { if (VOX.m) u.voice = VOX.m; else if (VOX.f) u.voice = VOX.f; u.pitch = VOX.m ? 1.25 : 0.8; u.rate = 1.08; }
    else if (who === 'boss') { if (VOX.m) u.voice = VOX.m; u.pitch = 0.1; u.rate = 0.72; }
    else if (who === 'pilot') { if (VOX.m) u.voice = VOX.m; else if (VOX.f) u.voice = VOX.f; u.pitch = VOX.m ? 0.8 : 0.6; u.rate = 1.05; }
    else if (who === 'corp') { if (VOX.m) u.voice = VOX.m; else if (VOX.f) u.voice = VOX.f; u.pitch = 1.3; u.rate = 1.12; }
    else if (who !== 'eho') { if (VOX.m) u.voice = VOX.m; else if (VOX.f) u.voice = VOX.f; u.pitch = ({ moreau: 0.8, davies: 0.7, sayer: 0.45, ape: 0.6, arthur: 1.0, mont: 1.05 })[who] || 1; u.rate = who === 'sayer' ? 0.8 : 1.0; }
    u.volume = Math.min(1, 0.4 + SFX.vol); u.onend = fin; u.onerror = fin; speechSynthesis.speak(u);
    setTimeout(fin, est * 2.2 + 2500); } catch (e) { setTimeout(fin, est); }
  return est;
}
function voxStop() { try { speechSynthesis.cancel(); } catch (e) {} }
// ---------- интерфейс: субтитры, рация, кат-сцены ----------
{ const st = document.createElement('style'); st.textContent = `
#cutL{position:fixed;inset:0;z-index:40;display:none;pointer-events:auto}
#cutL .cbar{position:absolute;left:0;right:0;height:11vh;background:#000;transition:transform .6s}
#cutL .cbar.ct{top:0}#cutL .cbar.cb{bottom:0}
#cutSub{position:absolute;left:50%;bottom:13vh;transform:translateX(-50%);width:min(86vw,760px);text-align:center;font:600 clamp(14px,2.3vw,20px)/1.35 system-ui;color:#fff;text-shadow:0 2px 6px #000,0 0 2px #000}
#cutSub b{display:block;font-size:.72em;letter-spacing:.18em;margin-bottom:3px}
#cutSkip{position:absolute;right:max(14px,env(safe-area-inset-right));top:calc(11vh + 10px);background:rgba(10,14,22,.6);color:#cfe;border:1px solid rgba(255,255,255,.25);border-radius:20px;padding:7px 14px;font:700 13px system-ui}
#cutTitle{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;flex-direction:column;color:#fff;font:800 clamp(26px,6vw,56px) system-ui;letter-spacing:.2em;text-shadow:0 0 30px rgba(245,213,71,.7);opacity:0;transition:opacity 1.2s;pointer-events:none}
#cutTitle small{font-size:.32em;letter-spacing:.35em;color:#f5d547;margin-top:10px}
#cutFade{position:absolute;inset:0;background:#000;opacity:0;transition:opacity .8s;pointer-events:none}
#cutChoice{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);display:none;flex-direction:column;gap:12px;width:min(80vw,440px)}
#cutChoice button{padding:14px 16px;border-radius:14px;border:1px solid rgba(255,255,255,.25);background:rgba(10,14,22,.82);color:#fff;font:700 16px system-ui;text-align:left}
#cutChoice button small{display:block;font-weight:500;color:#9ab;margin-top:4px;font-size:12px}
body.cut #hud,body.cut #quest,body.cut .b,body.cut .pill,body.cut #map,body.cut #joy,body.cut #ring,body.cut #knob,body.cut #xhair,body.cut #wp,body.cut #radio,body.cut #menuB,body.cut #coinT,body.cut #toast{visibility:hidden!important}
#radio{position:fixed;left:50%;top:max(8px,env(safe-area-inset-top));transform:translateX(-50%);z-index:30;width:max-content;max-width:max(220px,calc(100vw - 500px));padding:7px 14px 8px;border-radius:12px;background:rgba(8,12,20,.72);border:1px solid rgba(245,213,71,.35);color:#eef;font:600 13px/1.35 system-ui;opacity:0;transition:opacity .35s;pointer-events:none;text-align:center}
#radio b{font-size:10px;letter-spacing:.16em;margin-right:6px}
#wp{position:fixed;left:0;top:0;z-index:6;pointer-events:none;display:none;transform:translate(-50%,-50%);text-align:center;color:#ffe9a8;font:800 12px system-ui;text-shadow:0 1px 3px #000}
#wp i{display:block;width:16px;height:16px;margin:0 auto 2px;border:2px solid #ffd166;transform:rotate(45deg);background:rgba(255,209,102,.25);box-shadow:0 0 10px rgba(255,209,102,.6)}
#wp.edge i{border:none;background:none;box-shadow:none;width:0;height:0;border-left:9px solid transparent;border-right:9px solid transparent;border-bottom:16px solid #ffd166;transform:rotate(var(--a))}
`; document.head.appendChild(st);
  const d = document.createElement('div'); d.id = 'cutL'; d.innerHTML = '<div class="cbar ct"></div><div class="cbar cb"></div><div id="cutTitle"></div><div id="cutSub"></div><div id="cutChoice"></div><div id="cutFade"></div><button id="cutSkip">Пропустить ⏭</button>'; document.body.appendChild(d);
  const r = document.createElement('div'); r.id = 'radio'; document.body.appendChild(r);
  const w = document.createElement('div'); w.id = 'wp'; w.innerHTML = '<i></i><span></span>'; document.body.appendChild(w); }
// рация: реплика без остановки игры (очередь)
const RADIO = { q: [], busy: false };
function say(who, text) { RADIO.q.push([who, text]); if (!RADIO.busy) radioNext(); }
function radioNext() { const it = RADIO.q.shift(), el = $('radio'); if (!it) { RADIO.busy = false; el.style.opacity = 0; return; } RADIO.busy = true;
  const w = WHO[it[0]]; el.innerHTML = `<b style="color:${w.c}">${w.n}</b>${it[1]}`; el.style.opacity = 1; if (SND.ready) snd('click', 0.3, 0.7);
  speak(it[0], it[1], () => setTimeout(radioNext, 350)); }
function sayOnce(id, who, text) { if (STORY.seen[id]) return; STORY.seen[id] = 1; say(who, text); }
// кат-сцена: список кадров { from, to, look, lookTo, dur, who, line, title, fade, fn }
const CUT = { on: false, shots: null, i: 0, t: 0, spoke: false, said: true, done: null, pos: new THREE.Vector3(), look: new THREE.Vector3() };
function cutPlay(shots, done) {
  if (CUT.on) cutEnd(true); RADIO.q.length = 0; voxStop(); CUT.on = true; CUT.shots = shots; CUT.i = 0; CUT.t = 0; CUT.spoke = false; CUT.said = true; CUT.done = done;
  document.body.classList.add('cut'); const L = $('cutL'); L.style.display = 'block'; $('cutSub').innerHTML = ''; $('cutTitle').style.opacity = 0; $('cutChoice').style.display = 'none';
  $('cutSkip').onclick = e => { e.stopPropagation(); cutEnd(false); };
  P.gliding = false; P.jetting = false; P.aiming = false; cutShot();
}
function cutShot() { const s = CUT.shots[CUT.i]; if (!s) return cutEnd(false); CUT.t = 0; CUT.spoke = false; CUT.said = !s.line;
  if (s.fn) s.fn(); $('cutTitle').innerHTML = s.title || ''; $('cutTitle').style.opacity = s.title ? 1 : 0; $('cutFade').style.opacity = s.fade ? 1 : 0;
  if (s.line) { const w = WHO[s.who || 'eho']; $('cutSub').innerHTML = `<b style="color:${w.c}">${w.n}</b>${s.line}`; } else $('cutSub').innerHTML = ''; }
function cutEnd(silent) { if (!CUT.on) return; CUT.on = false; voxStop(); document.body.classList.remove('cut'); $('cutL').style.display = 'none'; const d = CUT.done; CUT.done = null; P.iframe = 0.6;
  // пропуск: выполнить все оставшиеся действия кадров
  if (!silent) { for (let i = CUT.i + 1; i < CUT.shots.length; i++) { const s = CUT.shots[i]; if (s.fn && s.must) s.fn(); } if (d) d(); } }
function cutUpdate(dt) {
  if (!CUT.on) return; const s = CUT.shots[CUT.i]; if (!s) return cutEnd(false); CUT.t += dt; P.iframe = Math.max(P.iframe || 0, 0.3);
  if (s.line && !CUT.spoke && CUT.t > (s.delay || 0.25)) { CUT.spoke = true; CUT.said = false; speak(s.who || 'eho', s.line, () => { CUT.said = true; }); }
  const k = Math.min(1, CUT.t / (s.dur || 4)), e = k * k * (3 - 2 * k);
  const f = typeof s.from === 'function' ? s.from() : s.from, to = s.to ? (typeof s.to === 'function' ? s.to() : s.to) : f;
  const l = typeof s.look === 'function' ? s.look() : s.look, lt = s.lookTo ? (typeof s.lookTo === 'function' ? s.lookTo() : s.lookTo) : l;
  if (f) CUT.pos.set(f[0] + (to[0] - f[0]) * e, f[1] + (to[1] - f[1]) * e, f[2] + (to[2] - f[2]) * e);
  if (l) CUT.look.set(l[0] + (lt[0] - l[0]) * e, l[1] + (lt[1] - l[1]) * e, l[2] + (lt[2] - l[2]) * e);
  if (CUT.t >= (s.dur || 4) && CUT.said && !s.wait) { CUT.i++; cutShot(); }
}
function cutCamera() { if (!CUT.on || !CUT.shots[CUT.i] || !CUT.shots[CUT.i].from) return; camera.position.copy(CUT.pos); camera.lookAt(CUT.look); }
// точки мира для кадров
const hutP = () => { const y = yards[4]; return [y.x, groundY(y.x, y.z), y.z]; };
const campP = id => { const c = CAMPS.find(q => q.id === id); return [c.x, groundY(c.x, c.z), c.z]; };
const heroP = (dy = 1.5) => [hero.position.x, hero.position.y + dy, hero.position.z];
const offP = (p, dx, dy, dz) => [p[0] + dx, p[1] + dy, p[2] + dz];
// ---------- кат-сцены ----------
function cutIntro() {
  const h = hutP(), cit = campP('citadel'), mid = [S * 0.5, 0, S * 0.5];
  cutPlay([
    { from: [mid[0] - 500, 420, mid[2] - 560], to: [mid[0] - 200, 360, mid[2] - 420], look: [mid[0], 0, mid[2]], dur: 6, title: 'ИСКАТЕЛЬ<small>ГЛАВА ПЕРВАЯ</small>', fn: () => { STORY.flags.introDone = 0; } },
    { from: [mid[0] - 200, 300, mid[2] - 420], to: [mid[0] + 120, 240, mid[2] - 300], look: [mid[0], 0, mid[2]], dur: 7, who: 'eho', line: 'Искатель номер семь, приём. Я — ЭХО, разум твоего костюма. Под нами остров, которого нет ни на одной карте.' },
    { from: [cit[0] + 220, cit[1] + 160, cit[2] + 160], to: [cit[0] + 120, cit[1] + 90, cit[2] + 110], look: offP(cit, 0, 20, -26), dur: 7, who: 'eho', line: 'Корпорация «Грань» платит за четыре реликвии. Они спрятаны в логовах. А там, в Тёмной цитадели, что-то не любит гостей.' },
    { from: offP(h, 90, 70, 90), to: offP(h, 30, 26, 34), look: h, dur: 7, who: 'eho', line: 'Твой предшественник, Матвей Корн, нашёл все четыре реликвии. И пропал. Его дом на хуторе теперь твой.' },
    { from: offP(h, 30, 26, 34), to: offP(h, 14, 12, 18), look: offP(h, 0, 2, 0), dur: 5, who: 'eho', line: 'Говорят, ночью здесь встают мёртвые. Не верь всему, что слышишь. Особенно мне. Раскрываю планер.' },
  ], () => introDrop());
}
const CAMP_LINES = { forest: 'Стоянка в лесу. Пустые здесь слабые, хорошее место размяться.', ruins: 'Древние руины. Лучники на камнях, держи их в поле зрения. Реликвия где-то у костра.', lake: 'Гнездо жаб. Они плюются ядом и прыгают. Уходи вбок, когда видишь замах.', castle: 'Застава у замка. Рыцари Печати парируют удары. Бей, когда они замахиваются.', snow: 'Берлога громил. Громила рычит перед рывком — это твой сигнал отпрыгнуть.', citadel: 'Тёмная цитадель. Пульс Матвея... он здесь.' };
function campLines() { if (P.indoors || CUT.on) return; const p = hero.position; for (const c of CAMPS) { if (c.x === undefined || STORY.seen['camp_' + c.id]) continue; if (Math.hypot(c.x - p.x, c.z - p.z) < 85) sayOnce('camp_' + c.id, 'eho', CAMP_LINES[c.id] || 'Логово рядом.'); } }
function introDrop() { const y = yards[4], [x, z] = hutFront(4.4 * HUT_K + 14); placeHero(x, groundY(x, z) + 46, z, y.rot); P.grounded = false; P.gliding = true; QUEST.step = 1; STORY.flags.introDone = 1; updateQuestUI(); saveGame(); setTimeout(() => say('eho', 'Джойстик слева — идти, правая половина экрана — камера. Прыжок в воздухе раскрывает и складывает планер. Дом Матвея прямо под тобой.'), 2500); }
function cutHome() {
  const t = homeTable();
  cutPlay([
    { from: offP(t, 2.6, 1.6, 2.4), to: offP(t, 1.4, 1.2, 1.2), look: offP(t, 0, 0.8, 0), dur: 4, who: 'eho', line: 'Дом Матвея. На столе его дневник. Он оставил запись.' },
    { from: offP(t, 0.7, 1.5, 0.5), to: offP(t, 0.35, 1.25, 0.25), look: offP(t, 0, 0.82, 0), dur: 6, who: 'matvey', line: 'Если ты это читаешь, значит, я не вернулся. Корпорация сказала: собери реликвии и отнеси к бункеру. Но с каждой реликвией я слышу его всё громче.' },
    { from: offP(t, -1.5, 2.2, 2.5), to: offP(t, -2.6, 2.4, 2.2), look: homeHatch(0.2), dur: 5, who: 'matvey', line: 'Оружие в подвале. Люк под ковром. И не выходи без света после заката.' },
    { from: offP(t, -2.6, 2.4, 2.2), look: homeHatch(0.2), dur: 3, who: 'eho', line: 'Голос совпадает с Матвеем Корном на девяносто восемь процентов. Спускайся в подвал.', fn: () => { STORY.pages.p1 = 1; }, must: true },
  ], () => { STORY.pages.p1 = 1; QUEST.step = Math.max(QUEST.step, 2); updateQuestUI(); });
}
function cutAllRelics() {
  const cit = campP('citadel'), b = boothFront(3);
  cutPlay([
    { from: heroP(3), to: heroP(14), look: heroP(1), dur: 4, fn: () => { DAY.t = DAY.len * 0.74; }, must: true, who: 'eho', line: 'Четыре реликвии. Остров замолчал. Слишком тихо.' },
    { from: offP(cit, 160, 60, 120), to: offP(cit, 90, 40, 70), look: offP(cit, 0, 25, -26), dur: 6, who: 'boss', line: 'Седьмой... ты нёс их ко мне...' },
    { from: offP(cit, 90, 40, 70), look: offP(cit, 0, 25, -26), dur: 5, who: 'corp', line: 'Говорит «Грань». Отличная работа, Седьмой. Отнеси реликвии к бункеру в горке. Эвакуация через час.' },
    { from: [b[0] + 30, groundY(b[0], b[1]) + 22, b[1] + 30], to: [b[0] + 14, groundY(b[0], b[1]) + 8, b[1] + 14], look: [b[0], groundY(b[0], b[1]) + 2, b[1]], dur: 5, who: 'eho', line: 'Бункер отмечен. И да, это я сейчас стало ночью. Шучу. Это остров.' },
  ], () => { QUEST.step = 4; updateQuestUI(); saveGame(); });
}
function cutBunker() {
  const [bx, bz] = boothFront(2), by = groundY(bx, bz);
  cutPlay([
    { from: [bx + 5, by + 2.5, bz + 5], to: [bx + 2.5, by + 1.8, bz + 2.5], look: [bx, by + 1.2, bz], dur: 4, who: 'eho', line: 'На двери бункера старый диктофон. Запись Матвея. Включаю.' },
    { from: [bx + 2.5, by + 1.8, bz + 2.5], to: [bx - 2, by + 3, bz + 4], look: [bx, by + 1.2, bz], dur: 9, who: 'matvey', line: 'Седьмой. Бункер — не эвакуация. Это алтарь. «Грань» кормит остров искателями: каждый собирает реликвии, приносит сюда, и остров забирает его.' },
    { from: [bx - 2, by + 3, bz + 4], to: [bx - 6, by + 6, bz + 8], look: [bx, by + 1.5, bz], dur: 9, who: 'matvey', line: 'Я отказался. Ушёл в цитадель и стал её Стражем, чтобы реликвии не сошлись вместе. Если ты слышишь это, я уже не человек. Приди и останови меня. Или займи моё место.' },
    { from: [bx - 6, by + 6, bz + 8], look: [bx, by + 1.5, bz], dur: 5, who: 'eho', line: 'Мои протоколы требуют оставить реликвии здесь. Но, кажется, я тоже не верю корпорации. Идём в цитадель.' },
  ], () => { STORY.pages.p8 = 1; QUEST.step = 5; updateQuestUI(); saveGame(); });
}
function cutBossIntro(m) {
  const over = Math.max(0, (P.lvl || 1) - 8); if (over && !m.scaled) { m.scaled = 1; m.hpMax = Math.round(m.hpMax * (1 + Math.min(1, 0.15 * over))); m.hp = m.hpMax; m.dmg = Math.round(m.dmg * (1 + Math.min(0.4, 0.06 * over))); } // Страж растёт вместе с героем, если тот пришёл прокачанным
  const bp = [m.x, m.g.position.y, m.z];
  cutPlay([
    { from: heroP(2.5), to: offP(bp, 9, 4, 9), look: offP(bp, 0, 3, 0), dur: 4, who: 'boss', line: 'СЕДЬМОЙ. ТЫ ПРИНЁС ИХ.', fn: () => { mobVoice(m, 'alert'); P.shake = 0.6; } },
    { from: offP(bp, 9, 4, 9), to: offP(bp, 6, 2.5, 6), look: offP(bp, 0, 3.4, 0), dur: 5, who: 'matvey', line: 'Беги... нет. Не беги. Бей в спину, когда он прыгает. Я ещё помню, как сражался.' },
  ], () => { m.state = 'chase'; m.aggroT = 30; });
}
function cutFinale(m) {
  const bp = m ? [m.x, m.g.position.y, m.z] : heroP(0);
  cutPlay([
    { from: offP(bp, 6, 3, 6), to: offP(bp, 3, 1.6, 3), look: offP(bp, 0, 0.8, 0), dur: 5, who: 'matvey', line: 'Спасибо, Седьмой. Я снова слышу себя. Ненадолго.' },
    { from: offP(bp, 3, 1.6, 3), look: offP(bp, 0, 0.8, 0), dur: 7, who: 'matvey', line: 'Теперь выбор за тобой. Отдай реликвии «Грани», и следующий искатель умрёт так же. Или останься хранителем острова.' },
    { from: offP(bp, -4, 3, 5), look: offP(bp, 0, 1, 0), dur: 1, wait: true, fn: () => cutChoice() },
  ], null);
}
function cutChoice() { const c = $('cutChoice'); c.style.display = 'flex'; $('cutSub').innerHTML = '';
  c.innerHTML = '<button id="chA">Отдать реликвии «Грани»<small>Награда 1000 🪙. Корпорация пришлёт восьмого.</small></button><button id="chB">Остаться хранителем<small>Остров признает тебя. Мёртвые станут тише, ночь — светлее.</small></button>';
  $('chA').onclick = e => { e.stopPropagation(); c.style.display = 'none'; endingCorp(); };
  $('chB').onclick = e => { e.stopPropagation(); c.style.display = 'none'; endingKeeper(); }; }
function endingCorp() { STORY.ending = 'corp'; addCoins(1000); const h = hutP();
  cutPlay([
    { from: heroP(4), to: heroP(40), look: heroP(0), dur: 6, who: 'corp', line: 'Реликвии получены. Перевод тысячи монет выполнен. Искатель номер восемь вылетает завтра. Спасибо за сотрудничество.' },
    { from: offP(h, 40, 30, 40), look: h, dur: 7, who: 'eho', line: 'Деньги пришли. А я сохранила себе копию записи Матвея. На всякий случай. Восьмому она пригодится.' },
    { from: offP(h, 40, 30, 40), look: h, dur: 6, who: 'eho', line: 'Кстати, Седьмой. Я не говорила? Шестым искателем тоже управляла я.', title: 'ВЫБОР СДЕЛАН<small>ВЫБОР: «ГРАНЬ»</small>' },
  ], finishStory);
}
function endingKeeper() { STORY.ending = 'keeper'; P.hpMax += 30; P.hp = P.hpMax; const cit = campP('citadel');
  cutPlay([
    { from: heroP(3), to: heroP(25), look: heroP(0), dur: 6, fn: () => { DAY.t = DAY.len * 0.05; }, must: true, who: 'matvey', line: 'Остров принял тебя. Мёртвые будут спать, пока ты здесь. Береги их, Седьмой.' },
    { from: offP(cit, 120, 70, 90), look: offP(cit, 0, 20, -26), dur: 7, who: 'eho', line: '«Грань» требует реликвии. Отвечаю: связь потеряна. Сделала это сама. Мне понравилось.' },
    { from: offP(cit, 120, 70, 90), look: offP(cit, 0, 20, -26), dur: 6, who: 'eho', line: 'Кстати, Седьмой. Я не говорила? Шестым искателем тоже управляла я.', title: 'ВЫБОР СДЕЛАН<small>ВЫБОР: ХРАНИТЕЛЬ</small>' },
  ], finishStory);
}
function finishStory() { QUEST.step = 6; updateQuestUI(); saveGame(); setTimeout(() => { if (typeof say === 'function') say('eho', 'Связь с «Гранью» есть. Вертолёт сядет на площадку у хутора — я отметила её. Пора домой, Седьмой.'); }, 4000); toast(STORY.ending === 'keeper' ? 'Ты — хранитель острова. +30 к макс. ХП' : 'Награда: 1000 🪙'); }
// ---------- страницы дневника ----------
const PAGES = [
  { id: 'p1', t: 'Запись первая', x: 'Если ты это читаешь, значит, я не вернулся. Корпорация сказала: собери реликвии и отнеси к бункеру. Но с каждой реликвией я слышу его всё громче. Оружие в подвале, люк под ковром.' },
  { id: 'p2', t: 'Подвал', x: 'День второй. «Грань» оставила в подвале ящик оружия. Пистолет, автомат, взрывчатка. Зачем столько, если остров «безопасен»?', where: 'basement' },
  { id: 'p3', t: 'Второй гараж', x: 'Нашёл гараж за туннелем. Байк на ходу, бак полный. Будто кто-то знал, что мне придётся убегать.', where: 'g2' },
  { id: 'p4', t: 'Руины', x: 'Скелеты в руинах носят обрывки наших костюмов. Нашивки: Искатель два. Искатель четыре. Они не монстры. Они — мы.', camp: 'ruins' },
  { id: 'p5', t: 'Озеро', x: 'Когда я взял слезу, вода заговорила моим голосом: «Ты шестой. Седьмой уже в пути».', camp: 'lake' },
  { id: 'p6', t: 'Замок', x: 'Рыцари парируют удары, как живые фехтовальщики. Один отдал мне честь, прежде чем рассыпаться.', camp: 'castle' },
  { id: 'p7', t: 'Снега', x: 'Реликвии не сокровище. Это замки. Четыре замка на одной двери. А за дверью то, что «Грань» зовёт урожаем.', camp: 'snow' },
  { id: 'p8', t: 'Бункер', x: 'Бункер не эвакуация. Это алтарь. Я ушёл в цитадель, чтобы реликвии не сошлись вместе. Приди и останови меня. Или займи моё место.' },
];
const pageObjs = [];
function pageMesh() { const g = new THREE.Group(); const cv = document.createElement('canvas'); cv.width = 64; cv.height = 80; const x = cv.getContext('2d');
  x.fillStyle = '#efe3c2'; x.fillRect(0, 0, 64, 80); x.strokeStyle = '#6b5a3a'; x.lineWidth = 2; for (let i = 0; i < 8; i++) { x.beginPath(); x.moveTo(8, 12 + i * 8); x.lineTo(56 - (i % 3) * 8, 12 + i * 8); x.stroke(); }
  const tx = new THREE.CanvasTexture(cv); const m = new THREE.Mesh(new THREE.PlaneGeometry(0.42, 0.52), new THREE.MeshBasicMaterial({ map: tx, side: THREE.DoubleSide })); m.position.y = 1.1; g.add(m);
  const glow = new THREE.Mesh(new THREE.SphereGeometry(0.5, 12, 8), new THREE.MeshBasicMaterial({ color: 0xfff1b0, transparent: true, opacity: 0.18, depthWrite: false })); glow.position.y = 1.1; g.add(glow); g.userData.leaf = m; return g; }
const pagesN = () => Object.keys(STORY.pages).filter(k => k !== 'p8').length;
function readPage(pg) { STORY.pages[pg.id] = 1; if (SND.ready) { snd('page', 0.8); snd('book', 0.4); } toast(`📖 Дневник: «${pg.t}» (${pagesN() + (STORY.pages[pg.id] ? 0 : 1)}/7)`); if (QUEST.step === 4) setTimeout(updateQuestUI, 50); say('matvey', pg.x); saveGame(); }
function buildPages() {
  for (const pg of PAGES) { if (pg.id === 'p1' || pg.id === 'p8') continue; let x, z, y, can;
    if (pg.camp) { const c = CAMPS.find(q => q.id === pg.camp); if (!c || c.x === undefined) continue; const a = 2.2; x = c.x + Math.cos(a) * 5; z = c.z + Math.sin(a) * 5; y = groundY(x, z); can = () => !P.indoors; }
    else if (pg.where === 'basement') { [x, , z] = garW(GAR.sx + 0.12, 0, GAR.sz - 0.12); y = IN_Y; can = () => P.indoors === 'garage'; }
    else if (pg.where === 'g2') { x = (R_G2[0] + R_G2[1]) / 2; z = (R_G2[2] + R_G2[3]) / 2; y = IN_Y; can = () => P.indoors === 'tunnel'; }
    const o = pageMesh(); o.position.set(x, y, z); (pg.camp ? scene : (pg.where === 'basement' ? ind.garage : ind.tunnel) || scene).add(o); pageObjs.push({ pg, o, x, z });
    act(x, z, y, 'Подобрать страницу дневника', () => can() && !STORY.pages[pg.id], () => { readPage(pg); o.visible = false; }, 2.2); }
}
// ---------- реликвии вместо деталей рации ----------
function relicTaken(id) { const R = RELICS[id]; STORY.relics[id] = 1; if (SND.ready) { snd('glass2', 0.8, 0.7); snd('bell', 0.4, 0.8); }
  toast(`✦ ${R.name} (${relicN()}/4): ${R.perk}`);
  const lines = { ruins: 'Око Пустых. Теперь ты видишь то, что видел я.', lake: 'Слеза озера. Она плачет, когда ты ранен.', castle: 'Печать рыцаря. Они клялись ей служить.', snow: 'Сердце холода. Оно бьётся медленнее твоего.' };
  say('matvey', lines[id]); if (relicN() >= 4 && QUEST.step < 4) setTimeout(() => cutAllRelics(), 4500); else if (relicN() === 1) say('eho', 'Реликвия встроена в костюм. Чувствую себя... моложе.'); saveGame(); }
// ---------- задание: цель на экране ----------
function questTarget() {
  if (STORY.mo) return moTarget();
  const s = QUEST.step; if (CUT.on) return null;
  if (s === 1) { if (P.indoors) return null; const [x, z] = hutFront(4.4 * HUT_K + 1.0); return [x, z, 'Дом Матвея']; }
  if (s === 2) { if (P.indoors === 'home') { const h = homeHatch(0); return [h[0], h[2], 'Люк в подвал', h[1]]; } if (P.indoors) return null; const [x, z] = hutFront(4.4 * HUT_K + 1.0); return [x, z, 'Дом Матвея']; }
  if (P.indoors) return null; const p = hero.position;
  if (s === 3) return shrineTarget();
  if (s === 4 && pagesN() < 6) { let best = null, bd = 1e9; for (const po of pageObjs) { if (STORY.pages[po.pg.id]) continue; const [x, z, nm] = po.pg.camp ? [po.x, po.z, 'Страница дневника'] : (() => { const f = hutFront(4.4 * HUT_K + 1.0); return [f[0], f[1], po.pg.where === 'g2' ? 'Гараж 2 (страница)' : 'Подвал (страница)']; })(); const d = Math.hypot(x - p.x, z - p.z); if (d < bd) { bd = d; best = [x, z, nm]; } } if (best) return best; }
  if (s === 4) { const [x, z] = boothFront(2); return [x, z, 'Бункер']; }
  if (s === 7) return pkTarget();
  if (s === 6 && !(STORY.pk && STORY.pk.done)) { const [x, z] = heliPad(); return [x, z, 'Вертолёт']; }
  if (s === 5 && !STORY.flags.crypt && CRYPT.ent) { const [x, z] = CRYPT.ent.front; return [x, z, 'Крипта']; }
  if (s === 5) { const c = CAMPS.find(q => q.id === 'citadel'); return [c.x, c.z, 'Цитадель']; }
  return null;
}
const _wpv = new THREE.Vector3();
function updateWaypoint() {
  const el = $('wp'), t = questTarget(); if (!t || !running) { el.style.display = 'none'; return; }
  const y = t[3] !== undefined ? t[3] + 1.2 : groundY(t[0], t[1]) + 2.5; _wpv.set(t[0], y, t[1]); const d = Math.hypot(t[0] - hero.position.x, t[1] - hero.position.z);
  _wpv.project(camera); const W = innerWidth, H = innerHeight; let x = (_wpv.x * 0.5 + 0.5) * W, yy = (-_wpv.y * 0.5 + 0.5) * H; const behind = _wpv.z > 1;
  const m = 40; let edge = behind || x < m || x > W - m || yy < m + 20 || yy > H - m;
  if (behind) { x = W - x; yy = H - yy; }
  if (edge) { const cx = W / 2, cy = H / 2; let dx = x - cx, dy = yy - cy; if (behind && Math.abs(dy) < 1) dy = 1; const an = Math.atan2(dy, dx); x = cx + Math.cos(an) * W * 0.3; yy = cy + Math.sin(an) * H * 0.33; el.style.setProperty('--a', Math.atan2(dx, -dy) + 'rad'); }
  el.classList.toggle('edge', edge); el.style.display = 'block'; el.style.left = x + 'px'; el.style.top = yy + 'px'; el.querySelector('span').textContent = `${t[2]} · ${d < 1000 ? Math.round(d) + ' м' : (d / 1000).toFixed(1) + ' км'}`;
}
// ---------- день и ночь ----------
const DAY = { len: 720, t: 720 * 0.3 }; // полный круг 12 минут; ночь ~ 30%
let hemiL = null; for (const o of scene.children) if (o.isHemisphereLight) hemiL = o;
const _cDay = new THREE.Color(0xbfdff2), _cDusk = new THREE.Color(0xe79a6a), _cNight = new THREE.Color(0x0b1020), _skyN = new THREE.Color(0x1a2240), _tmpC = new THREE.Color();
function bloodMoon() { return QUEST.step >= 3 && STORY.ending !== 'keeper' && isNight() && Math.floor((DAY.t + DAY.len * 0.28) / DAY.len) % 3 === 2; }
function isNight() { const ph = (DAY.t % DAY.len) / DAY.len; return ph > 0.72 || ph < 0.02; }
let stars = null;
{ const n = 600, pos = new Float32Array(n * 3); for (let i = 0; i < n; i++) { const a = Math.random() * 6.28, b = Math.random() * 1.3 + 0.12, r = 1850; pos[i * 3] = Math.cos(a) * Math.cos(b) * r; pos[i * 3 + 1] = Math.sin(b) * r; pos[i * 3 + 2] = Math.sin(a) * Math.cos(b) * r; }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); stars = new THREE.Points(g, new THREE.PointsMaterial({ color: 0xffffff, size: 2.2, sizeAttenuation: false, transparent: true, opacity: 0, fog: false, depthWrite: false })); stars.renderOrder = -0.5; scene.add(stars);
  const moon = new THREE.Mesh(new THREE.CircleGeometry(42, 24), new THREE.MeshBasicMaterial({ color: 0xdfe8ff, fog: false, transparent: true, opacity: 0 })); moon.position.set(700, 900, 1200); moon.lookAt(0, 0, 0); stars.add(moon); stars.userData.moon = moon; }
function updateDay(dt) {
  if (STORY.flags.introDone || QUEST.step > 0) DAY.t += dt; const ph = (DAY.t % DAY.len) / DAY.len;
  // свет: день 0.05–0.65, закат 0.65–0.75, ночь 0.75–0.97, рассвет 0.97–1.05
  let L; if (ph < 0.05) L = 0.35 + ph / 0.05 * 0.65; else if (ph < 0.64) L = 1; else if (ph < 0.76) L = 1 - (ph - 0.64) / 0.12 * 0.8; else if (ph < 0.95) L = 0.2; else L = 0.2 + (ph - 0.95) / 0.05 * 0.15;
  if (STORY.ending === 'keeper') L = Math.max(L, 0.38);
  const dusk = Math.max(0, 1 - Math.abs(ph - 0.69) / 0.06) + Math.max(0, 1 - Math.abs(ph - 0.995) / 0.03) * 0.6;
  sun.intensity = 0.95 * L; sun.color.setRGB(1, 0.94 - dusk * 0.3, 0.84 - dusk * 0.45); if (hemiL) hemiL.intensity = 0.16 + 0.59 * L;
  const night = 1 - Math.min(1, (L - 0.2) / 0.8);
  if (!P.indoors) { _tmpC.copy(_cDay).lerp(_cDusk, Math.min(1, dusk) * 0.7).lerp(_cNight, night); scene.fog.color.copy(_tmpC); if (scene.background && scene.background.isColor) scene.background.copy(_tmpC);
    skyMesh.material.color.setRGB(1, 1, 1).lerp(_skyN, night * 0.92); if (dusk > 0) skyMesh.material.color.lerp(_cDusk, dusk * 0.35); scene.fog.far = 420 - night * 345; scene.fog.near = 30 - night * 24; } else scene.fog.near = 120;
  stars.visible = !P.indoors; stars.position.copy(camera.position); stars.material.opacity = Math.max(0, night - 0.3) * 1.3; stars.userData.moon.material.opacity = Math.max(0, night - 0.2);
  if (window.cloudsMesh) { const cm = window.cloudsMesh.material; cm.emissive.setHex(0x9aa6b4).multiplyScalar(Math.max(0.06, L * L)); cm.color.setScalar(Math.max(0.25, L)); }
  const bm = bloodMoon(); stars.userData.moon.material.color.setHex(bm ? 0xff3a2a : 0xdfe8ff); stars.userData.moon.scale.setScalar(bm ? 1.6 : 1);
  if (bm && !P.indoors) { scene.fog.color.lerp(_tmpC.setRGB(0.32, 0.03, 0.04), night * 0.6); if (scene.background && scene.background.isColor) scene.background.copy(scene.fog.color); skyMesh.material.color.lerp(_tmpC.setRGB(0.5, 0.08, 0.08), night * 0.5); }
  if (bm !== DAY.bm) { DAY.bm = bm; if (bm && !CUT.on) { toast('🌕 Кровавая луна: призраков больше, добыча двойная'); if (typeof say === 'function') say('eho', 'Луна краснеет. Матвей писал про такие ночи: остров голоден. Держись света, или зарабатывай вдвое.'); } }
  mystic = night > 0.6 ? 1 : 0; if (CUT.on && !P.indoors) scene.fog.far = 1600; pkFog(night);
}
var mystic = 0;
// ---------- ночные призраки ----------
const GHOSTS = { camp: null, t: 8 };
function updateGhosts(dt) {
  if (STORY.ending === 'keeper' || QUEST.step < 3 || P.indoors) return; GHOSTS.t -= dt; if (GHOSTS.t > 0) return; GHOSTS.t = bloodMoon() ? 3.5 : 6;
  const live = mobs.filter(m => m.tk === 'ghost' && !m.dead);
  if (!isNight()) { for (const m of live) { m.dead = true; m.deadT = 99; m.g.visible = false; m.bar.sp.visible = false; } return; }
  if (live.length >= (bloodMoon() ? 9 : 5) || !mobProto.skel) return; const p = hero.position, a = Math.random() * 6.28, r = 45 + Math.random() * 25, x = p.x + Math.cos(a) * r, z = p.z + Math.sin(a) * r;
  if (!landAt(x, z)) return; const lv = Math.max(3, Math.min(7, P.lvl || 1));
  const c = { id: 'ghost' + mobT, name: 'Ночные призраки', x, z, type: 'ghost', n: 2, lvl: [lv, lv], roam: true, noRespawn: true, mobs: [] };
  for (let k = 0; k < 2; k++) { const m = mkMob(c, k); if (!m) continue; m.x = x + k * 2; m.z = z; m.home = [m.x, m.z]; m.g.position.set(m.x, groundY(m.x, m.z), m.z); m.state = 'chase'; m.aggroT = 25;
    m.inner.traverse(o => { if (o.isMesh) for (const mm of [].concat(o.material)) { mm.transparent = true; mm.opacity = 0.55; mm.depthWrite = false; if (mm.emissive) { mm.emissive.setRGB(0.1, 0.45, 0.6); mm.userData.em = mm.emissive.clone(); } } });
    mobs.push(m); c.mobs.push(m); }
  ROAMS.push(c); if (!STORY.seen.ghost) sayOnce('ghost', 'eho', 'Сзади! Холодный сигнал, без пульса. Призраки искателей. Свет их не берёт, пули — берут.'); else if (SND.ready) snd('drone', 0.0);
}
// ---------- главный цикл сюжета ----------
let storyT = 0;
function updateStory(dt) {
  cutUpdate(dt); updateDay(dt); updateGhosts(dt); updateWaypoint();
  if (!running) return; storyT += dt;
  const s = QUEST.step;
  updateMoreau(dt);
  // перки реликвий
  if (STORY.relics.snow && !P.jetting && P.fuel < 100) P.fuel = Math.min(100, P.fuel + dt * 0.25);
  // подсказки
  if (P.hp > 0 && P.hp < P.hpMax * 0.3 && moSt() >= 3) sayOnce('lowhp', 'eho', 'Пульс зашкаливает. Отойди, здоровье само вернётся вне боя.');
  if (P.fuel <= 0.5 && !P.inf && moSt() >= 3) sayOnce('nofuel', 'eho', 'Джетпак пуст. Синие кристаллы в мире его заправят.');
  for (const po of pageObjs) if (po.o.visible) { po.o.userData.leaf.rotation.y += dt * 1.2; po.o.children[1].material.opacity = 0.12 + Math.sin(storyT * 3) * 0.06; if (STORY.pages[po.pg.id]) po.o.visible = false; }
}
// титул и сюжет на стартовом экране
{ if ('ontouchstart' in window && $('keys')) $('keys').style.display = 'none'; const sh = document.querySelector('#settings h3'); if (sh && sh.firstChild && sh.firstChild.nodeType === 3) sh.firstChild.textContent = 'Настройки '; const tg = document.querySelector('#start .tag'); if (tg) tg.textContent = 'ARE WE NOT MEN?'; /* текст сюжета задан в index.html */; }

// ================= СЮЖЕТ «NOBLE'S ISLE» (по «Острову доктора Моро» Уэллса): пролог и главы 1–4 =================
Object.assign(WHO, { mont: { n: 'Montgomery', c: '#9fd3ff' }, moreau: { n: 'Dr. Moreau', c: '#f2f2f2' }, davies: { n: 'Captain Davies', c: '#ff9a7a' }, mling: { n: "M'ling", c: '#c9a3ff' }, sayer: { n: 'Sayer of the Law', c: '#d7c38a' }, arthur: { n: 'Arthur Wade', c: '#ffffff' }, ape: { n: 'Ape-Man', c: '#c8a070' }, dog: { n: 'Dog-Man', c: '#e0b080' }, swine: { n: 'Swine-Woman', c: '#f0a0a0' }, sailor: { n: 'Helmar', c: '#bcd' }, edw: { n: 'Edward Wade', c: '#ffd166' } });
Object.assign(MOBT, {
  leo:   Object.assign({}, MOBT.skel2, { name: 'Leopard-Man', hp: 230, dmg: 13, spd: 6.4, aggro: 60, lvl: 3, tint: [1.0, 0.78, 0.32] }),
  hound: Object.assign({}, MOBT.toad, { name: 'Staghound', hp: 90, dmg: 7, spd: 7.2, aggro: 55, lvl: 2, spit: false, tint: [0.62, 0.45, 0.3] }),
  beast: Object.assign({}, MOBT.skel, { name: 'Beast Folk', aggro: 40, tint: [0.75, 0.6, 0.45] }),
  small: Object.assign({}, MOBT.toad, { name: 'Small Monstrosity', hp: 45, dmg: 5, spd: 6.5, h: 1.2, aggro: 22, lvl: 1, spit: false, tint: [0.5, 0.42, 0.5] }),
});
const moSt = () => (STORY.mo && STORY.mo.st) || 0;
const MO = { npc: {}, spawned: [], ship: null, built: false, hideT: 0, t: 0, eye: 0 };
// записки деда (Edward Wade): находятся по ходу глав, читаются в «Дневнике»
const NOTES = [
  { id: 'n1', t: 'Записка на столе', x: 'Art, если ты это читаешь, значит, Montgomery сдержал слово. Не верь Moreau, но и не зли его. Костюм в сундуке — мой последний генератор. Он думает. Говори с ним. — E.W.' },
  { id: 'n2', t: 'Шлюпка', x: 'Мы пили росу с паруса. На шестой день Helmar сказал, что жребий справедлив. Я не стал смотреть. (обрывок вахтенного журнала Lady Vain)' },
  { id: 'n3', t: 'Тайник в тростнике', x: 'Сыворотка Moreau оседает кристаллами у Fumaroles. Я научился её очищать: в костюме она даёт рывок. Moreau не знает. Пусть так и будет. — E.W.' },
  { id: 'n4', t: 'Хижина в ущелье', x: 'Ape-Man зовёт меня «Пятипалым». Говорит, у Master пять пальцев, как у меня, — значит, я тоже Master. Я не стал спорить. Это может спасти мне жизнь. — E.W.' },
  { id: 'n5', t: 'Лагерь', x: 'Они начали ходить на четвереньках, когда Moreau уехал на материк на две недели. Закон держится только на страхе. Если Moreau умрёт — остров одичает за месяц. — E.W.' },
];
function noteFound(id) { const n = NOTES.find(q => q.id === id); if (!n || (STORY.notes || {})[id]) return; (STORY.notes || (STORY.notes = {}))[id] = 1; if (SND.ready) { snd('page', 0.8); snd('book', 0.4); }
  toast(`📜 Записка деда: «${n.t}» (${Object.keys(STORY.notes).length}/${NOTES.length}) — в меню «Дневник»`); say(n.x.includes('E.W.') ? 'edw' : 'arthur', n.x); saveGame(); }
function openDiary() { const dp = $('diaryP'); let h = '<h3>ДНЕВНИК EDWARD WADE <button id="diaX">✕</button></h3>';
  for (const n of NOTES) h += (STORY.notes || {})[n.id] ? `<div class="pg" data-id="${n.id}"><b>${n.t} ▶</b>${n.x}</div>` : '<div class="pg no"><b>???</b>Записка не найдена</div>';
  dp.innerHTML = h; dp.classList.add('on'); $('diaX').onclick = () => dp.classList.remove('on');
  dp.querySelectorAll('.pg[data-id]').forEach(el => el.onclick = () => { const n = NOTES.find(q => q.id === el.dataset.id); voxStop(); RADIO.q.length = 0; say('edw', n.x); }); };
// ---------- точки мира ----------
const moGate = () => [ENCL.cx * S, ENCL.cy * S - ENCL.half - 5];
const moStream = () => { const [u, v] = pointAt(RiverP[0], 0.22); return [u * S + 9, v * S]; };
const memo = (k, f) => MO[k] || (MO[k] = f());
const moRabbit = () => memo('rab', () => { const [u, v] = findLand([0.335, 0.635]); return [u * S, v * S]; });
const moTrail = i => memo('tr' + i, () => { const a = moStream(), b = moRabbit(), t = (i + 1) / 4; const [u, v] = findLand([(a[0] + (b[0] - a[0]) * t) / S + 0.006 * Math.sin(i * 2), (a[1] + (b[1] - a[1]) * t) / S]); return [u * S, v * S]; });
const moCanes = () => memo('cn', () => { const [u, v] = findLand([CANES.cx, CANES.cy + 0.01]); return [u * S, v * S]; });
const moCache = () => memo('cache', () => { const [u, v] = findLand([CANES.cx - 0.045, CANES.cy + 0.03]); return [u * S, v * S]; });
const moRavine = () => [yards[1].x, yards[1].z];
const moShore = () => memo('sh', () => { const [u, v] = coastPoint(HEAD.cx - 0.02, HEAD.cy, 0.002, 0.0007); return [u * S, v * S]; });
const moSea = () => memo('sea', () => [0.47 * S, 0.075 * S]);
const moStones = () => memo('stones', () => { const [x, z] = hutFront(4.4 * HUT_K + 6), y = yards[4], c = Math.cos(y.rot), s = Math.sin(y.rot); return [-7, 1, 8].map((k, i) => [x + c * k + s * (i - 1) * 2, z - s * k + c * (i - 1) * 2]); });
const gp = (p, dy = 0) => [p[0], groundY(p[0], p[1]) + dy, p[1]];
function moSet(st) { STORY.mo.st = st; STORY.mo.cp = null; updateQuestUI(); saveGame(); }
function setPhase(ph) { const L = DAY.len, cur = (DAY.t % L) / L; DAY.t = Math.floor(DAY.t / L) * L + ph * L + (ph < cur ? L : 0); }
function moCheckpoint() { const st = moSt(); if (st >= 14 && st <= 15) return moGate(); if (st >= 12 && st <= 13) return moStream(); if (st >= 19 && st <= 20) return moRavine(); return null; }
// ---------- статисты (клоны моделей; заменим моделями пользователя) ----------
function mkHuman(tint, em) { if (!heroModel) return null; const c = THREE.SkeletonUtils.clone(heroModel); c.position.set(0, heroModel.position.y, 0);
  c.traverse(o => { if (o.isMesh) { o.material = [].concat(o.material).map(mm => { const n = mm.clone(); if (n.color) n.color.multiply(new THREE.Color(...tint)); if (n.emissive) n.emissive.setRGB(...(em || [0.05, 0.05, 0.05])); return n; }); if (o.material.length === 1) o.material = o.material[0]; o.frustumCulled = false; } });
  const g = new THREE.Group(); g.add(c); scene.add(g); return g; }
function mkBeast(model, h, tint) { const pr = mobProto[model]; if (!pr) return null; const inner = THREE.SkeletonUtils.clone(pr.sc), k = h / (pr.bh * 1.1); inner.scale.multiplyScalar(k); inner.position.set(-pr.cx * k, -pr.by * k, -pr.cz * k);
  inner.traverse(o => { if (o.isMesh) { o.material = [].concat(o.material).map(mm => { const n = mm.clone(); if (tint && n.color) n.color.setRGB(...tint); return n; }); if (o.material.length === 1) o.material = o.material[0]; o.frustumCulled = false; } });
  const g = new THREE.Group(); g.add(inner); scene.add(g); return g; }
function npcAt(id, p, yaw, y) { const n = MO.npc[id]; if (!n) return; if (!p) { n.visible = false; return; } n.visible = true; n.position.set(p[0], y !== undefined ? y : groundY(p[0], p[1]), p[1]); n.rotation.y = yaw || 0; }
function npcAct(id, label, can, fn) { act(0, 0, 0, label, () => MO.npc[id] && MO.npc[id].visible && can(), fn, 3.2); const a = ind.acts[ind.acts.length - 1]; (MO.acts || (MO.acts = [])).push([a, id]); }
// ---------- шхуна и шлюпка ----------
const SHIP = { x: 0, z: 0, y: 0, rot: 0.25 };
function buildShip() { const g = new THREE.Group(), hull = new THREE.MeshLambertMaterial({ color: 0x3b2a1e }), deck = new THREE.MeshLambertMaterial({ color: 0x9a7a52 }), sail = new THREE.MeshLambertMaterial({ color: 0xe9e0c8, side: THREE.DoubleSide }), rope = new THREE.MeshLambertMaterial({ color: 0x6b5a3a });
  const L = 30, W = 7.5; SHIP.x = 0.50 * S; SHIP.z = 0.14 * S; SHIP.y = SEA * MAXH + 2.2;
  const h = new THREE.Mesh(new THREE.BoxGeometry(W, 3.2, L), hull); h.position.y = -1.0; g.add(h); const bow = new THREE.Mesh(new THREE.ConeGeometry(W / 2, 7, 4), hull); bow.rotation.x = Math.PI / 2; bow.rotation.y = Math.PI / 4; bow.scale.set(1, 1, 0.55); bow.position.set(0, -0.8, L / 2 + 3); g.add(bow);
  const d = new THREE.Mesh(new THREE.BoxGeometry(W - 0.4, 0.2, L - 0.4), deck); d.position.y = 0.55; g.add(d);
  for (const sx of [-W / 2 + 0.1, W / 2 - 0.1]) { const r = new THREE.Mesh(new THREE.BoxGeometry(0.2, 1.0, L), hull); r.position.set(sx, 1.1, 0); g.add(r); }
  for (const z of [-6, 6]) { const m = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.28, 20, 6), hull); m.position.set(0, 10.5, z); g.add(m); const sp = new THREE.Mesh(new THREE.BoxGeometry(0.06, 12, 7.5), sail); sp.position.set(0, 10.5, z - 3.8); g.add(sp); }
  const cab = new THREE.Mesh(new THREE.BoxGeometry(5, 2.4, 5), deck); cab.position.set(0, 1.8, -10); g.add(cab);
  const cage = new THREE.Group(); for (let i = 0; i < 9; i++) { const b = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 2, 4), rope); b.position.set(-1.2 + (i % 3) * 1.2, 1.6, 2 + Math.floor(i / 3) * 1.1); cage.add(b); } const ctop = new THREE.Mesh(new THREE.BoxGeometry(2.8, 0.12, 3), rope); ctop.position.set(0, 2.6, 3.1); cage.add(ctop);
  const puma = new THREE.Mesh(new THREE.SphereGeometry(0.6, 10, 8), new THREE.MeshLambertMaterial({ color: 0xb08850 })); puma.scale.set(1, 0.7, 1.8); puma.position.set(0, 1.1, 3.1); cage.add(puma); cage.position.x = 1.6; g.add(cage);
  for (let i = 0; i < 4; i++) { const cr = new THREE.Mesh(new THREE.BoxGeometry(1, 0.8, 1), deck); cr.position.set(-2.4, 1.05, 6 + i * 1.3); g.add(cr); }
  g.position.set(SHIP.x, SHIP.y, SHIP.z); g.rotation.y = SHIP.rot; g.visible = false; scene.add(g); MO.ship = g; SHIP.L = L; SHIP.W = W;
  // палуба — опора для героя (как причал)
  MO.deckCol = colBox(SHIP.x, SHIP.z, W / 2 - 0.4, L / 2 - 0.3, SHIP.rot, SHIP.y - 3, SHIP.y + 0.65); removeCol(MO.deckCol);
  // шлюпка
  const bg = new THREE.Group(), bm = new THREE.MeshLambertMaterial({ color: 0x7a5434 }); for (let i = -2; i <= 2; i++) { const p = new THREE.Mesh(new THREE.BoxGeometry(1.8 * Math.cos(i / 3), 0.6, 0.9), bm); p.position.set(0, 0, i * 0.85); bg.add(p); }
  const sb = new THREE.Mesh(new THREE.BoxGeometry(1.5, 0.12, 0.4), bm); sb.position.set(0, 0.35, 0.6); bg.add(sb); bg.visible = false; scene.add(bg); MO.dinghy = bg; }
const shipW = (lx, lz, ly = 0) => { const c = Math.cos(SHIP.rot), s = Math.sin(SHIP.rot); return [SHIP.x + lx * c + lz * s, SHIP.y + 0.65 + ly, SHIP.z - lx * s + lz * c]; };
function deckOn(on) { if (!MO.deckCol) return; removeCol(MO.deckCol); if (on) MO.deckCol = colBox(SHIP.x, SHIP.z, SHIP.W / 2 - 0.4, SHIP.L / 2 - 0.3, SHIP.rot, SHIP.y - 3, SHIP.y + 0.65); }
// ---------- постройка статистов и предметов ----------
function moBuild() { if (MO.built || !heroModel || !mobProto.skel || !mobProto.ape || !yards[4] || CAMPG.x === undefined) return; MO.built = true;
  MO.npc.mont = mkHuman([0.55, 0.75, 1.0]); MO.npc.moreau = mkHuman([1.25, 1.25, 1.25], [0.25, 0.25, 0.25]); MO.npc.davies = mkHuman([1.0, 0.55, 0.45]);
  MO.npc.s1 = mkHuman([0.7, 0.7, 0.6]); MO.npc.s2 = mkHuman([0.6, 0.55, 0.5]);
  MO.npc.mling = mkBeast('ape', 2.0, [0.18, 0.16, 0.2]); MO.npc.drink = mkBeast('ape', 2.0, [0.55, 0.45, 0.35]); MO.npc.ape = mkBeast('ape', 2.2, [0.6, 0.5, 0.4]);
  MO.npc.sayer = mkBeast('ape', 2.6, [0.75, 0.72, 0.68]); MO.npc.dog = mkBeast('skel', 2.1, [0.75, 0.55, 0.35]); MO.npc.swine = mkBeast('skel', 2.0, [0.85, 0.6, 0.6]);
  for (const k in MO.npc) if (MO.npc[k]) MO.npc[k].visible = false;
  { const l = new THREE.PointLight(0xffb040, 1.4, 16); l.position.y = 2; if (MO.npc.mling) MO.npc.mling.add(l); MO.lantern = l; }
  buildShip();
  // операционный стол у двери лаборатории
  { const [lx, lz] = ENCL.lab, x = lx, z = lz - 3.2, y = groundY(x, z), g = new THREE.Group(); g.position.set(x, y, z);
    const tb = new THREE.Mesh(new THREE.BoxGeometry(1.0, 0.1, 2.2), new THREE.MeshLambertMaterial({ color: 0x8a8a84 })); tb.position.y = 0.9; g.add(tb);
    for (const [a, b] of [[-0.42, -1], [0.42, -1], [-0.42, 1], [0.42, 1]]) { const l = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.9, 0.08), tb.material); l.position.set(a, 0.45, b); g.add(l); }
    const body = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 1.8, 8), new THREE.MeshLambertMaterial({ color: 0xf2ece0 })); body.rotation.x = Math.PI / 2; body.position.y = 1.22; g.add(body);
    const blood = new THREE.Mesh(new THREE.CircleGeometry(0.5, 12), new THREE.MeshBasicMaterial({ color: 0x6a0e0e })); blood.rotation.x = -Math.PI / 2; blood.position.set(0.3, 0.03, 0.4); g.add(blood);
    const lamp = new THREE.PointLight(0xffe0a0, 1.2, 9); lamp.position.set(0, 3, 0); g.add(lamp);
    scene.add(g); colBox(x, z, 0.55, 1.15, 0, y, y + 1.3); MO.table = [x, y, z]; }
  // кролик и кровавый след
  const bloodM = new THREE.MeshBasicMaterial({ color: 0x5a0a0a });
  { const [x, z] = moRabbit(), y = groundY(x, z), g = new THREE.Group(); g.position.set(x, y, z);
    const b = new THREE.Mesh(new THREE.SphereGeometry(0.25, 8, 6), new THREE.MeshLambertMaterial({ color: 0x8a7a66 })); b.scale.set(1.4, 0.6, 1); b.position.y = 0.12; g.add(b);
    const bl = new THREE.Mesh(new THREE.CircleGeometry(0.7, 12), bloodM); bl.rotation.x = -Math.PI / 2; bl.position.y = 0.03; g.add(bl); scene.add(g); MO.rabbit = g;
    act(x, z, y, 'Осмотреть', () => !P.indoors && !CUT.on && moSt() === 12 && MO.trail >= 3, () => moRabbitSeen(), 3); }
  MO.trailM = []; for (let i = 0; i < 3; i++) { const [x, z] = moTrail(i), m = new THREE.Mesh(new THREE.CircleGeometry(0.45, 10), bloodM); m.rotation.x = -Math.PI / 2; m.position.set(x, groundY(x, z) + 0.05, z); scene.add(m); MO.trailM.push(m); }
  // тайник деда в тростнике
  { const [x, z] = moCache(), y = groundY(x, z), g = new THREE.Group(); g.position.set(x, y, z);
    const bx = new THREE.Mesh(new THREE.BoxGeometry(1.1, 0.6, 0.8), new THREE.MeshLambertMaterial({ color: 0x4a5a3a })); bx.position.y = 0.3; g.add(bx); const lt = new THREE.PointLight(0x6ff3ff, 1.2, 6); lt.position.y = 1; g.add(lt); scene.add(g); MO.cacheO = g;
    act(x, z, y, 'Открыть тайник деда', () => !P.indoors && !CUT.on && moSt() === 16, () => moCacheOpen(), 2.6); }
  // ящики на причале
  MO.crates = []; { const [px, pz] = ISLE.pierEnd; for (let i = 0; i < 3; i++) { const x = px + 4 + i * 2.2, z = pz + 1, m = new THREE.Mesh(new THREE.BoxGeometry(0.9, 0.7, 0.9), new THREE.MeshLambertMaterial({ color: 0x8a6a42 })); m.position.set(x, ISLE.pierY + 0.35, z); scene.add(m); MO.crates.push(m);
    act(x, z, ISLE.pierY, 'Взять ящик', () => !CUT.on && moSt() === 6 && m.visible && !MO.carry, () => { m.visible = false; MO.carry = 1; snd('imp_wood', 0.6); toast('Несёшь ящик. С грузом не побегаешь'); }, 2); } }
  { const g = moGate(); act(g[0], g[1] + 2, groundY(g[0], g[1]), 'Поставить ящик', () => !CUT.on && moSt() === 6 && !!MO.carry, () => { MO.carry = 0; STORY.mo.crates = (STORY.mo.crates || 0) + 1; snd('imp_wood', 0.8); toast(`Ящиков у ворот: ${STORY.mo.crates}/3`); if (STORY.mo.crates >= 3) moAtGate(); else say('mling', ['Ещё. Ещё ящик. Master ждёт.', 'Последний. Тяжёлый. Пахнет... кровью.'][STORY.mo.crates - 1]); }, 3.5); }
  MO.box = new THREE.Mesh(new THREE.BoxGeometry(0.8, 0.6, 0.8), new THREE.MeshLambertMaterial({ color: 0x8a6a42 })); MO.box.visible = false; scene.add(MO.box);
  // камни у крыльца: под одним ключ
  moStones().forEach(([x, z], i) => { const y = groundY(x, z); blob(B, 0, 0, 0, 0.1, DSTONE); const m = new THREE.Mesh(new THREE.DodecahedronGeometry(0.55, 0), new THREE.MeshLambertMaterial({ color: 0x8d877e })); m.scale.set(1.3, 0.6, 1); m.position.set(x, y + 0.15, z); scene.add(m);
    act(x, z, y, 'Перевернуть камень', () => !CUT.on && moSt() === 7 && !(STORY.mo.stones || {})[i], () => { (STORY.mo.stones || (STORY.mo.stones = {}))[i] = 1; m.rotation.z = 1.3; snd('imp_soft', 0.6); if (i === 2) { toast('🔑 Ключ от дома деда!'); say('arthur', 'Ключ. Montgomery не соврал.'); moSet(8); } else toast(['Только мокрицы.', 'Пусто. Хотя... тут кто-то копал.'][i]); }, 2.2); });
  // записки
  { const t = homeTable(); act(t[0], t[2] + 0.3, IN_Y, 'Читать записку деда', () => P.indoors === 'home' && !CUT.on && moSt() === 9, () => { noteFound('n1'); moSet(10); setPhase(0.66); }, 1.6); }
  { const h = yards[3]; act(h.x + 3, h.z, h.y, 'Обрывок бумаги', () => !P.indoors && !CUT.on && moSt() >= 18 && !(STORY.notes || {}).n4, () => noteFound('n4'), 2.4); }
  act(CAMPG.x - 2, CAMPG.z, groundY(CAMPG.x, CAMPG.z), 'Записка в палатке', () => !P.indoors && !CUT.on && !(STORY.notes || {}).n5, () => noteFound('n5'), 3);
  // разговоры
  npcAct('mont', 'Поговорить с Montgomery', () => moSt() === 2, () => moTalkMont());
  npcAct('mling', "Поговорить с M'ling", () => moSt() === 4, () => moTalkMling());
  npcAct('davies', 'Заступиться за M\'ling', () => moSt() === 5, () => moDavies());
  npcAct('dog', 'Поговорить с Dog-Man', () => moSt() === 18 && !STORY.mo.dog, () => { STORY.mo.dog = 1; say('dog', 'Ты пахнешь как Master. Но глаза у тебя... испуганные. Не бойся. Dog-Man не кусает. Закон.'); moTalkCheck(); });
  npcAct('swine', 'Поговорить со Swine-Woman', () => moSt() === 18 && !STORY.mo.swine, () => { STORY.mo.swine = 1; say('swine', 'Ш-ш-ш. Не смотри на Leopard-Man, если встретишь. Он пил. Он ел. Он плохой. Скоро Дом Боли.'); moTalkCheck(); });
  npcAct('sayer', 'Войти к Sayer of the Law', () => moSt() === 19, () => moSayer());
  act(0, 0, 0, 'Посмотреть в клетку', () => moSt() === 3 && !CUT.on, () => { snd('roar_s', 0.9); say('arthur', 'Пума. Вся в бинтах. Кто будет перевязывать зверя, которого везут на... опыты?'); moSet(4); moStage(); }, 3); MO.cageA = ind.acts[ind.acts.length - 1];
  moStage();
}
function moTalkCheck() { if (STORY.mo.dog && STORY.mo.swine) { moSet(19); moStage(); say('ape', 'Теперь иди к Sayer. Он скажет Закон. Ты повторишь.'); } }
// расставить статистов под текущий шаг
function moStage() { const st = moSt(), g = moGate();
  for (const k in MO.npc) npcAt(k, null);
  const onShip = st >= 2 && st <= 5; if (MO.ship) MO.ship.visible = st <= 5; deckOn(onShip); if (MO.dinghy) MO.dinghy.visible = st <= 1;
  if (onShip) { const sp = (k, lx, lz, yaw) => { const w = shipW(lx, lz); npcAt(k, [w[0], w[2]], SHIP.rot + yaw, w[1]); };
    sp('mont', -1.5, -4, 0); sp('mling', 1.5, 9, Math.PI); if (st === 5) sp('davies', 0.5, 8, Math.PI); else sp('davies', 0, -10.8, 0);
    const c = shipW(1.6, 3.1); MO.cageA.x = c[0]; MO.cageA.z = c[2]; MO.cageA.y = c[1]; }
  if (st <= 1) { const [sx, sz] = moSea(); const y = SEA * MAXH + 0.15; MO.dinghy.position.set(sx, y, sz); npcAt('s1', [sx - 0.5, sz + 1.3], Math.PI, y + 0.2); npcAt('s2', [sx + 0.5, sz - 1.4], 0, y + 0.2); }
  if (st === 6) { npcAt('mling', [ISLE.pierEnd[0] + 10, ISLE.pierEnd[1] - 2], Math.PI / 2, ISLE.pierY); npcAt('mont', [g[0] + 2.5, g[1] - 1], Math.PI); }
  if (st >= 7 && st <= 8) npcAt('mont', [g[0] + 2.5, g[1] - 1], Math.PI);
  if (st === 13 || st === 14) npcAt('mont', [g[0] - 3, g[1] - 2], Math.PI);
  if (st === 14) npcAt('mling', [ENCL.cx * S, ENCL.cy * S], 0);
  if (st === 17) { const [x, z] = moCache(); npcAt('ape', [x + 3, z + 2], 0); }
  if (st >= 18 && st <= 19) { npcAt('sayer', [yards[2].x + 4, yards[2].z], 2.8); npcAt('ape', [yards[1].x + 4, yards[1].z + 2], 2.5); npcAt('dog', [yards[0].x + 4, yards[0].z], 2.2); npcAt('swine', [yards[3].x - 4, yards[3].z], 0.6); }
  if (MO.rabbit) MO.rabbit.visible = st <= 12; if (MO.trailM) MO.trailM.forEach((m, i) => m.visible = st === 12 && (MO.trail || 0) <= i + 1);
  if (MO.cacheO) MO.cacheO.visible = st <= 16; if (MO.crates) MO.crates.forEach((m, i) => m.visible = st < 6 || (st === 6 && i >= (STORY.mo.crates || 0) + (MO.carry ? 1 : 0)));
  if (MO.lantern) MO.lantern.intensity = st === 14 ? 1.6 : 0;
  setEnclosureOpen(st >= 14 && st <= 15); }
function moSpawn(type, n, near, seek) { const c = { id: 'mo' + mobT + Math.random(), name: MOBT[type].name, x: near[0], z: near[1], type, n, lvl: [MOBT[type].lvl, MOBT[type].lvl], roam: true, noRespawn: true, mobs: [] };
  for (let k = 0; k < n; k++) { const m = mkMob(c, k); if (!m) continue; m.x = near[0] + (k - n / 2) * 2.5; m.z = near[1] + k; m.home = [m.x, m.z]; m.g.position.set(m.x, groundY(m.x, m.z), m.z); m.state = 'chase'; m.aggroT = 60; m.seek = !!seek; mobs.push(m); c.mobs.push(m); MO.spawned.push(m); }
  ROAMS.push(c); return c.mobs; }
function moDespawn() { for (const m of MO.spawned) if (!m.dead) { m.dead = true; m.deadT = 99; m.g.visible = false; if (m.bar) m.bar.sp.visible = false; } MO.spawned.length = 0; }
function behind(d) { const p = hero.position; return [p.x + Math.sin(heroYaw) * -d, p.z + Math.cos(heroYaw) * -d]; }
// ---------- скрытность: тростник, вода, темнота без фонаря ----------
function heroHidden(m, d) { const p = hero.position, hs = Math.hypot(P.vel.x, P.vel.z), quiet = hs < 5.6 && !P.jetting;
  if (P.swimming || waterLevel(p.x, p.z) > groundY(p.x, p.z) + 0.3) return m.T === MOBT.hound ? d > 3 : d > 9; // вода смывает запах
  if (quiet && canesW(p.x / S, p.z / S) > 0.45) return d > 3.5;
  if (quiet && ATM.night > 0.6 && !(STORY.mo && STORY.mo.lamp) && d > 11) return true;
  return false; }
// ---------- кат-сцены ----------
function moIntro() { STORY.flags.introDone = 1; setPhase(0.8); const [sx, sz] = moSea(), b = [sx, SEA * MAXH + 1, sz], isl = [S * 0.5, 0, S * 0.5];
  moStage(); WX.tgt = 1; WX.t = 200;
  cutPlay([
    { from: [isl[0] + 60, 160, isl[2] - 820], to: [isl[0] + 20, 110, isl[2] - 620], look: [isl[0], 40, isl[2] + 60], dur: 6, title: "NOBLE'S ISLE<small>ARE WE NOT MEN?</small>" },
    { from: offP(b, -14, 6, -10), to: offP(b, -7, 3.5, -6), look: b, dur: 7, who: 'arthur', line: 'Lady Vain утонула. Нас трое в шлюпке. Восьмой день без воды. Я перестал считать волны.', title: '<small>ПРОЛОГ · ШЛЮПКА</small>' },
  ], () => { placeHero(sx, SEA * MAXH + 0.6, sz, 0); moSet(1); MO.t = 0; });
}
function moSailors(stop) { const [sx, sz] = moSea(), b = [sx, SEA * MAXH + 1.2, sz];
  cutPlay([
    { from: offP(b, 5, 2.5, 5), to: offP(b, 3, 2, 3), look: b, dur: 6, who: 'sailor', line: stop ? 'Пусти, Wade! Жребий честный! Кто-то должен...' : 'Жребий честный, Wade. Отвернись.', fn: () => { snd('grunt3', 0.8); snd('swing1', 0.6); } },
    { from: offP(b, 3, 2, 3), to: offP(b, -4, 3, 2), look: offP(b, 2, 0, 0), dur: 5, who: 'arthur', line: stop ? 'Я вцепился в него, но лодку качнуло. Они сцепились — и оба ушли за борт.' : 'Я закрыл глаза. Всплеск. Ещё один. Когда я открыл их, в шлюпке я был один.', fn: () => { snd('whoosh', 0.6); setTimeout(() => { npcAt('s1', null); npcAt('s2', null); sfx('splash'); }, 1500); } },
    { from: offP(b, -4, 3, 2), to: offP(b, -4, 30, 2), look: b, dur: 6, fade: true, who: 'arthur', line: 'Потом был парус. Чьи-то руки. Солёная вода в горле. И запах... зверинца.' },
  ], () => { STORY.flags.sailors = stop ? 'stop' : 'look'; noteFound('n2'); moSet(2); moStage(); setPhase(0.3); WX.tgt = 0; const w = shipW(-1.5, -1.5); placeHero(w[0], w[1] + 0.1, w[2], SHIP.rot + Math.PI); });
}
function moTalkMont() { const w = shipW(-1.5, -4, 1.6);
  cutPlay([
    { from: offP(w, 3, 0.4, 3), look: w, dur: 6, who: 'mont', line: 'Очнулись? Я Montgomery. Трое суток отпаивал вас бульоном. Шхуна Ipecacuanha, идём на остров. Без названия на картах.', title: '<small>ШХУНА IPECACUANHA</small>' },
    { from: offP(w, -3, 0.6, 2), look: w, dur: 6, who: 'arthur', line: 'Wade. Arthur Wade. Чей это зверинец на палубе?' },
    { from: offP(w, 3, 0.4, 3), look: w, dur: 6, who: 'mont', line: 'Груз для доктора. Пума, собаки, кролики. Не ходите к клетке... впрочем, ходите. Всё равно пойдёте. Wade, говорите? Хм.' },
  ], () => { moSet(3); moStage(); });
}
function moTalkMling() { const n = MO.npc.mling.position, w = [n.x, n.y + 1.5, n.z];
  cutPlay([
    { from: offP(w, 2.5, 0.3, 2.5), look: w, dur: 5, who: 'arthur', line: 'Его лицо... Глаза светятся в темноте. Уши заострённые. Он кормит собак руками.' },
    { from: offP(w, 1.6, 0.2, 1.6), look: w, dur: 5, who: 'mling', line: "M'ling. Слуга Montgomery. Ты... не бей. Капитан бьёт. Ты не бей." },
  ], () => { moSet(5); moStage(); setTimeout(() => { snd('imp_punch', 0.9); snd('grunt2', 0.8); say('davies', 'Опять твоя рожа у меня на палубе?! Пшёл вон, урод!'); }, 600); });
}
function moDavies() { const n = MO.npc.davies.position, w = [n.x, n.y + 1.6, n.z];
  cutPlay([
    { from: offP(w, 3, 0.2, 2), look: w, dur: 5, who: 'arthur', line: 'Оставьте его, капитан! Он вам ничего не сделал.', fn: () => snd('imp_punch', 0.7) },
    { from: offP(w, -2.5, 0.4, 3), look: w, dur: 6, who: 'davies', line: 'Это МОЙ корабль! Ты, Montgomery и ваш урод — все вон! Остров? Вот и плыви к нему!' },
    { from: offP(w, -6, 4, 6), look: offP(w, 4, -2, 0), dur: 4, fade: true, fn: () => { snd('whoosh', 0.7); sfx('splash'); } },
    { from: [ISLE.pierEnd[0] - 14, ISLE.pierY + 6, ISLE.pierEnd[1] - 16], to: [ISLE.pierEnd[0] - 8, ISLE.pierY + 4, ISLE.pierEnd[1] - 10], look: [ISLE.pierEnd[0] + 4, ISLE.pierY + 1, ISLE.pierEnd[1]], dur: 7, who: 'moreau', line: 'Я не жду гостей, Montgomery. Мы не гостиница. Хотя... Wade? Внук Edward? Что ж. Пусть остаётся. Пока.', title: '<small>NOBLE\'S ISLE</small>', fn: () => { MO.ship.visible = false; deckOn(false); npcAt('moreau', [ISLE.pierEnd[0] + 12, ISLE.pierEnd[1] + 1], -Math.PI / 2, ISLE.pierY); npcAt('mont', [ISLE.pierEnd[0] + 4, ISLE.pierEnd[1] - 1], -Math.PI / 2, ISLE.pierY); } },
    { from: [ISLE.pierEnd[0] - 6, ISLE.pierY + 3, ISLE.pierEnd[1] - 6], look: [ISLE.pierEnd[0] + 6, ISLE.pierY + 1.4, ISLE.pierEnd[1]], dur: 6, who: 'mont', line: "M'ling, ящики. Wade, помогите ему — руки у вас есть. Отнесите груз к воротам ограды. И не задавайте вопросов.", must: true },
  ], () => { const pe = ISLE.pierEnd; placeHero(pe[0] + 1, ISLE.pierY + 0.1, pe[1], -Math.PI / 2); moSet(6); moStage(); });
}
function moAtGate() { MO.carry = 0; const g = gp(moGate(), 1.6);
  cutPlay([
    { from: offP(g, -6, 3, -8), to: offP(g, -3, 2.4, -6), look: offP(g, 0, 1.5, 8), dur: 6, who: 'mont', line: 'Это ограда доктора. Внутрь не ходите. Дверь всегда заперта, и так будет лучше для всех.', title: 'ГЛАВА 1<small>ЗАПЕРТАЯ ДВЕРЬ</small>' },
    { from: offP(g, 6, 3, -6), to: offP(g, 4, 2.6, -8), look: offP(g, 0, 1.4, 0), dur: 7, who: 'mont', line: "Ваш дед жил в Wade's Cottage, на восток по тропе. Ключ он прятал под камнем у крыльца. Под каким — не помню. Спокойной ночи, если получится." },
  ], () => { moSet(7); moStage(); });
}
function moHome() { const t = homeTable();
  cutPlay([
    { from: offP(t, 2.6, 1.6, 2.4), to: offP(t, 1.4, 1.2, 1.2), look: offP(t, 0, 0.8, 0), dur: 5, who: 'arthur', line: 'Дом деда. Пыль, инструменты, чертежи генераторов. В углу сундук с моими инициалами.' },
    { from: offP(t, 0.9, 1.6, -1.2), to: offP(t, 0.4, 1.3, -0.6), look: offP(t, -1.5, 0.6, 0), dur: 6, who: 'arthur', line: 'Костюм. Броня, ранец на спине... Дед, что ты тут строил?' },
    { from: offP(t, 0.4, 1.3, -0.6), to: offP(t, 0.2, 1.5, -0.2), look: offP(t, -1.5, 1.2, 0), dur: 6, who: 'eho', line: 'Нейроконтакт установлен. Я ECHO, система костюма. Владелец: Arthur Wade. Наконец-то.', title: '<small>ECHO ONLINE</small>' },
    { from: offP(t, 0.2, 1.5, -0.2), look: offP(t, -1.5, 1.2, 0), dur: 6, who: 'eho', line: 'Фонарь включается кнопкой с фонариком. Ночью без света тебя хуже видно. И ещё: на столе записка от Edward.' },
  ], () => { STORY.mo.suit = 1; moSet(9); });
}
function moDrink() { const [sx, sz] = moStream(), d = MO.npc.drink; if (d) { d.visible = true; d.position.set(sx - 3, groundY(sx - 3, sz), sz); d.rotation.y = Math.PI / 2; d.scale.set(1, 0.75, 1); } const b = gp([sx - 3, sz], 1);
  cutPlay([
    { from: offP(b, 10, 3, 6), to: offP(b, 7, 2.2, 4), look: offP(b, 0, -0.3, 0), dur: 6, who: 'arthur', line: 'Там, у воды... Человек? Он пьёт, лакая воду языком. Как зверь.', title: 'ГЛАВА 2<small>НЕЧТО В ЛЕСУ</small>' },
    { from: offP(b, 7, 2.2, 4), to: offP(b, 5, 2, 2), look: offP(b, 0, 0.6, 0), dur: 4, who: 'eho', line: 'Он тебя заметил. Не двигайся.', fn: () => { if (d) d.scale.set(1, 1, 1); snd('growl1', 0.8); } },
  ], () => { if (d) d.visible = false; MO.trail = 0; moSet(12); moStage(); say('eho', 'Ушёл в чащу. На листьях кровь. Иди по каплям, они светятся в фонаре.'); });
}
function moRabbitSeen() { snd('page', 0.4); moSet(13); say('eho', 'Кролик. Разорван и выпит. Кто-то здесь пьёт кровь... Сзади! Беги к огням ограды!');
  STORY.mo.cp = null; setTimeout(() => { const [x, z] = behind(24); moSpawn('leo', 1, [x, z]); snd('roar_s', 0.9); }, 2200);
  // засада мелких тварей на полпути
  MO.amb = 0; setPhase(0.82); }
function moGateSafe() { moDespawn(); const g = gp(moGate(), 1.6);
  cutPlay([
    { from: offP(g, 6, 3, -8), to: offP(g, 3, 2.4, -6), look: offP(g, -3, 1.4, -2), dur: 7, who: 'mont', line: 'Вы ходили ночью в лес?! Леопард, говорите? Здесь нет леопардов, Wade. Идите спать.' },
    { from: offP(g, 3, 2.4, -6), to: offP(g, 2, 6, -12), look: offP(g, 0, 3, 12), dur: 7, who: 'eho', line: "Пума за оградой замолчала. Теперь кричит человек. Ворота открыты, но во дворе M'ling с фонарём. Не попадайся ему на глаза.", title: 'ГЛАВА 3<small>КРИК ЧЕЛОВЕКА</small>', fn: () => { snd('grunt3', 0.9); setPhase(0.84); } },
  ], () => { moSet(14); moStage(); MO.pat = 0; MO.eye = 0; });
}
function moLab() { const t = MO.table; npcAt('mling', null);
  cutPlay([
    { from: offP(t, 3, 2.2, -3), to: offP(t, 1.8, 1.8, -1.8), look: offP(t, 0, 1.1, 0), dur: 6, who: 'arthur', line: 'На столе тело в бинтах. Кровь на полу. Оно ещё дышит. И... у него человеческие руки.' },
    { from: offP(t, 1.8, 1.8, -1.8), to: offP(t, -2, 2.2, -5), look: offP(t, 0, 1.6, -9), dur: 6, who: 'moreau', line: 'Wade! Кто вас сюда пустил?! Montgomery! Собак!', fn: () => npcAt('moreau', [t[0], t[2] - 8], 0) },
    { from: offP(t, -2, 2.2, -5), look: offP(t, 0, 1.6, -9), dur: 5, who: 'eho', line: 'Он превращает людей в зверей, и ты следующий. Беги! Собаки идут по запаху: тростник и вода собьют их со следа.' },
  ], () => { moSet(15); moStage(); const g = moGate(); moSpawn('hound', 3, [g[0], g[1] - 4], true); snd('growl2', 1); MO.lost = 0; });
}
function moCacheOpen() { snd('latch', 0.8); snd('glass2', 0.6); for (let i = 0; i < 3; i++) invGive('crystal'); P.fuel = Math.min(100, (P.fuel || 0) + 15); STORY.flags.dash = 1; noteFound('n3');
  toast('Тайник деда: кристаллы сыворотки. Рывок — коротко нажми «Бег»'); setTimeout(() => say('eho', 'Смотри: за тростником кто-то машет. Обезьяноподобный. Он зовёт.'), 4000); moSet(17); moStage(); }
function moApe() { const a = MO.npc.ape.position, w = [a.x, a.y + 1.5, a.z];
  cutPlay([
    { from: offP(w, 3, 0.5, 3), look: w, dur: 6, who: 'ape', line: 'Ты новый. Пять пальцев, как у меня. Ты человек, как мы. Собаки ушли. Иди за мной. В хижины. Учить Закон.', title: 'ГЛАВА 4<small>ГЛАШАТАИ ЗАКОНА</small>' },
  ], () => { moSet(18); moStage(); const [x, z] = moRavine(); placeHero(x + 12, groundY(x + 12, z - 14), z - 14, 0); say('ape', 'Это наши хижины. Поговори с Dog-Man и Swine-Woman. Они добрые. Потом Sayer.'); });
}
// Sayer: игрок сам отвечает рефреном Закона
const LAW = [['Not to go on all-Fours; that is the Law.', 'Are we not Men?', 'Я не на четвереньках'], ['Not to suck up Drink; that is the Law.', 'Are we not Men?', 'Я пью как хочу'], ['Not to eat Fish or Flesh; that is the Law.', 'Are we not Men?', 'Я хочу есть'], ['Not to chase other Men; that is the Law.', 'Are we not Men?', 'Я не охочусь']];
function moSayer() { STORY.mo.lawOk = 0; STORY.mo.lawI = 0; moLawLine(); }
function moLawLine() { const i = STORY.mo.lawI, s = MO.npc.sayer.position, sp = [s.x, s.y + 2, s.z];
  if (i >= LAW.length) return moLawEnd();
  const [rule, good, bad] = LAW[i]; cutPlay([
    { from: offP(sp, 4 - i, 1 + i * 0.2, 4), to: offP(sp, 2.5, 0.6, 2.5), look: sp, dur: 4, who: 'sayer', line: rule, title: i ? '' : '<small>SAYER OF THE LAW</small>' },
    { from: offP(sp, 2.5, 0.6, 2.5), look: sp, dur: 1, wait: true, fn: () => { const c = $('cutChoice'); c.style.display = 'flex'; $('cutSub').innerHTML = '<b style="color:#d7c38a">Твой ответ</b>Все смотрят на тебя.';
      const opts = Math.random() < 0.5 ? [good, bad] : [bad, good]; c.innerHTML = opts.map((o, k) => `<button id="law${k}">${o}</button>`).join('');
      opts.forEach((o, k) => $('law' + k).onclick = e => { e.stopPropagation(); c.style.display = 'none'; const ok = o === good; if (ok) STORY.mo.lawOk++; snd(ok ? 'bell' : 'growl1', 0.6);
        say(ok ? 'sayer' : 'ape', ok ? 'Are we not Men?' : 'Неправильно! Нарушил! Нарушил Закон!'); STORY.mo.lawI++; setTimeout(moLawLine, 1800); }); } },
  ]); }
function moLawEnd() { const s = MO.npc.sayer.position, sp = [s.x, s.y + 2, s.z], good = STORY.mo.lawOk >= 3; STORY.flags.law = STORY.mo.lawOk;
  cutPlay([
    { from: offP(sp, 3, 0.8, 3), look: sp, dur: 7, who: 'sayer', line: good ? 'His is the House of Pain. His is the Hand that makes. His is the Hand that wounds. His is the Hand that heals. Ты наш.' : 'Ты не знаешь Закон. Ты не наш. Master решит.' },
    { from: offP(sp, -4, 4, 12), look: offP(sp, 0, -1, -12), dur: 5, who: 'eho', line: 'Лай! Moreau с собакой у входа в ущелье. Они хватают тебя — прорывайся вниз, к морю, на мыс!', fn: () => snd('growl2', 1) },
  ], () => { moSet(20); moStage(); const [x, z] = moRavine(); moSpawn('beast', good ? 2 : 4, [x + 6, z + 10]); moSpawn('hound', 1, [x + 10, z - 20], true); });
}
function moParley() { moDespawn(); const p = heroP(1), sea = offP(p, 18, 0, -6);
  cutPlay([
    { from: offP(p, -6, 3, -6), to: offP(p, -3, 2, -4), look: sea, dur: 6, who: 'arthur', line: 'Дальше только море и рифы. Лучше утонуть, чем лечь на его стол.' },
    { from: offP(p, 6, 4, 6), look: offP(p, -10, 1, 4), dur: 7, who: 'moreau', line: 'Wade! Не глупите! They are not men. They are animals — humanised animals. Это зверьё, которое я научил говорить!', fn: () => npcAt('moreau', [p[0] - 14, p[2] + 4], Math.PI / 2) },
    { from: offP(p, 6, 4, 6), look: offP(p, -10, 1, 4), dur: 1, wait: true, fn: () => moChoice() },
  ], () => { if (!STORY.flags.parley) moParleyDone('a'); });
}
function moChoice() { const c = $('cutChoice'); c.style.display = 'flex'; $('cutSub').innerHTML = '';
  c.innerHTML = '<button id="chA">Поверить и выйти на берег<small>Moreau обещает всё объяснить.</small></button><button id="chB">Плыть к рифам<small>ECHO вытащит, но доверия к тебе меньше.</small></button>';
  $('chA').onclick = e => { e.stopPropagation(); c.style.display = 'none'; moParleyDone('a'); }; $('chB').onclick = e => { e.stopPropagation(); c.style.display = 'none'; moParleyDone('b'); }; }
function moParleyDone(k) { STORY.flags.parley = k; cutPlay([
    { from: heroP(4), to: heroP(9), look: heroP(0), dur: 6, who: k === 'a' ? 'moreau' : 'eho', line: k === 'a' ? 'Разумно. Отдайте оружие Montgomery. Завтра я покажу вам лабораторию и всё объясню. Вы гость, Wade.' : 'Рифы режут как ножи. Тяну тебя к берегу, двигатели на максимум... Moreau ждёт. Похоже, придётся слушать.' },
    { from: heroP(9), look: heroP(0), dur: 5, title: 'ГЛАВА 5 — СКОРО<small>MOREAU ОБЪЯСНЯЕТ</small>' },
  ], () => { npcAt('moreau', null); moSet(21); moStage(); setPhase(0.25); }); }
// ---------- задания: текст, цель, проверки ----------
const MOTEXT = ['Пролог', 'Шлюпка: держись. Жажда растёт', 'Шхуна: поговори с Montgomery', 'Осмотри груз на палубе: клетку', "M'ling кормит собак. Поговори с ним", "Captain Davies бьёт M'ling. Заступись", 'Перенеси 3 ящика с причала к воротам ограды',
  'Найди ключ: он под одним из камней у крыльца', "Войди в Wade's Cottage", 'Прочитай записку деда на столе', 'Выйди из дома', 'Крики не дают уснуть. Иди в джунгли, к ручью', 'Иди по кровавому следу',
  'Тебя выслеживают! Беги к огням ограды', "Проберись в лабораторию. Не попадись M'ling с фонарём", 'Собаки идут по запаху! Спрячься в тростнике или уйди по ручью', 'Найди тайник деда в тростнике', 'Иди к Ape-Man',
  'Поговори с Dog-Man и Swine-Woman', 'Войди к Sayer of the Law', 'Прорвись из ущелья к морю, на мыс', 'Глава 5 — скоро. Найди лагерь деда в джунглях', 'Остров открыт. Глава 5 «Moreau объясняет» — скоро'];
function moText() { const st = moSt(); let t = MOTEXT[st] || MOTEXT[MOTEXT.length - 1]; if (st === 1) t += ` · жажда ${Math.round(STORY.mo.thirst || 0)}%`; return t; }
function moTarget() { const st = moSt(); if (CUT.on) return null; if (P.indoors) return null; const g = moGate();
  const at = (p, n) => p ? [p[0], p[1], n] : null;
  if (st === 2 || st === 4) { const n = MO.npc[st === 2 ? 'mont' : 'mling']; return n && n.visible ? [n.position.x, n.position.z, st === 2 ? 'Montgomery' : "M'ling", n.position.y] : null; }
  if (st === 3) return [MO.cageA.x, MO.cageA.z, 'Клетка', MO.cageA.y]; if (st === 5) { const n = MO.npc.davies; return [n.position.x, n.position.z, 'Davies', n.position.y]; }
  if (st === 6) { if (MO.carry) return [g[0], g[1] + 2, 'Ворота']; const c = MO.crates.find(m => m.visible); return c ? [c.position.x, c.position.z, 'Ящик', c.position.y] : null; }
  if (st === 7) { const i = [0, 1, 2].find(k => !(STORY.mo.stones || {})[k]); const s = moStones()[i === undefined ? 2 : i]; return at(s, 'Камни у крыльца'); }
  if (st === 8 || st === 9 || st === 10) { const [x, z] = hutFront(4.4 * HUT_K + 1.0); return [x, z, "Wade's Cottage"]; }
  if (st === 11) return at(moStream(), 'Ручей'); if (st === 12) return (MO.trail || 0) < 3 ? at(moTrail(MO.trail || 0), 'Кровь') : at(moRabbit(), 'Следы');
  if (st === 13) return at(g, 'Огни ограды'); if (st === 14 && MO.table) return [MO.table[0], MO.table[2], 'Лаборатория'];
  if (st === 15) return at(moCanes(), 'The Canes'); if (st === 16) return at(moCache(), 'Тайник деда');
  if (st === 17) { const n = MO.npc.ape; return [n.position.x, n.position.z, 'Ape-Man']; }
  if (st === 18) { const k = !STORY.mo.dog ? 'dog' : 'swine', n = MO.npc[k]; return [n.position.x, n.position.z, k === 'dog' ? 'Dog-Man' : 'Swine-Woman']; }
  if (st === 19) { const n = MO.npc.sayer; return [n.position.x, n.position.z, 'Sayer of the Law']; }
  if (st === 20) return at(moShore(), 'Берег у мыса'); if (st === 21) return [CAMPG.x, CAMPG.z, "Edward's Camp"]; return null; }
// кнопка фонаря
function lampBtn() { if (MO.lampB) return; const b = document.createElement('div'); b.id = 'bLamp'; b.className = 'pill glass'; b.textContent = '🔦 Фонарь'; b.style.cssText = 'position:fixed;right:232px;top:56px;z-index:5;pointer-events:auto';
  b.onclick = () => { STORY.mo.lamp = !STORY.mo.lamp; b.style.opacity = STORY.mo.lamp ? 1 : 0.55; toast(STORY.mo.lamp ? 'Фонарь включён: светло, но тебя видно издалека' : 'Фонарь выключен: в темноте тебя хуже видно'); };
  document.body.appendChild(b); MO.lampB = b; addEventListener('keydown', e => { if (e.code === 'KeyL' && running) b.onclick(); }); }
// метр «тебя видят» (стелс в ограде)
function eyeUI(v) { let e = $('eyeM'); if (!e) { e = document.createElement('div'); e.id = 'eyeM'; e.style.cssText = 'position:fixed;left:50%;top:22%;transform:translateX(-50%);z-index:6;font:800 12px system-ui;color:#fff;text-align:center;pointer-events:none;text-shadow:0 1px 3px #000'; e.innerHTML = '👁<div style="width:120px;height:5px;background:rgba(255,255,255,.2);margin-top:3px"><i style="display:block;height:100%;width:0;background:#ff3d5a"></i></div>'; document.body.appendChild(e); }
  e.style.display = v > 0.01 ? 'block' : 'none'; e.querySelector('i').style.width = Math.min(100, v * 100) + '%'; }
function updateMoreau(dt) { moBuild(); if (!MO.built || !running) return; if (MO.acts) for (const [a, id] of MO.acts) { const q = MO.npc[id]; if (q) { const w = new THREE.Vector3(); q.getWorldPosition(w); a.x = w.x; a.z = w.z; a.y = w.y; } } lampBtn(); if (MO.lampB) MO.lampB.style.display = STORY.mo.suit ? '' : 'none';
  { const suit = !!STORY.mo.suit || moSt() >= 9; if (jetModel) jetModel.visible = suit; const bj = $('bJet'); if (bj) bj.style.visibility = suit ? '' : 'hidden'; if (!suit) { P.jetting = false; P.gliding = false; } } // джетпак только после костюма деда
  // груз в руках
  MO.box.visible = !!MO.carry && moSt() === 6 && !CUT.on; if (MO.box.visible) { const p = hero.position; MO.box.position.set(p.x + Math.sin(heroYaw) * 0.6, p.y + 1.1, p.z + Math.cos(heroYaw) * 0.6); MO.box.rotation.y = heroYaw; P.carryBox = 1; } else P.carryBox = 0;
  if (CUT.on) return; const st = moSt(), p = hero.position, dist = q => Math.hypot(q[0] - p.x, q[1] - p.z);
  if (st === 0) { moIntro(); return; }
  if (st === 1) { // шлюпка: герой не может уйти, жажда растёт; через 14 с — драка моряков
    const [sx, sz] = moSea(); MO.dinghy.position.y = SEA * MAXH + 0.15 + Math.sin(performance.now() / 600) * 0.15; MO.dinghy.rotation.z = Math.sin(performance.now() / 800) * 0.08;
    const dx = p.x - sx, dz = p.z - sz, d = Math.hypot(dx, dz); if (d > 0.9) { p.x = sx + dx / d * 0.9; p.z = sz + dz / d * 0.9; } p.y = Math.max(p.y, SEA * MAXH + 0.5); P.vel.y = Math.max(P.vel.y, 0); P.grounded = true; P.swimming = false; P.jetting = false;
    MO.t += dt; STORY.mo.thirst = Math.min(100, 70 + MO.t * 1.6); if (Math.floor(MO.t) !== Math.floor(MO.t - dt)) updateQuestUI();
    if (MO.t > 4) sayOnce('th1', 'arthur', 'Губы потрескались. Helmar смотрит на меня. Нет, не на меня. На второго.');
    if (MO.t > 14 && !MO.fight) { MO.fight = 1; cutPlay([{ from: [sx + 5, SEA * MAXH + 3, sz + 5], look: [sx, SEA * MAXH + 1, sz], dur: 4, who: 'sailor', line: 'Тянем жребий. Кому короткая — тот... Ты понимаешь, Wade.' },
      { from: [sx + 5, SEA * MAXH + 3, sz + 5], look: [sx, SEA * MAXH + 1, sz], dur: 1, wait: true, fn: () => { const c = $('cutChoice'); c.style.display = 'flex'; $('cutSub').innerHTML = '';
        c.innerHTML = '<button id="sA">Растащить их<small>Попробовать остановить драку.</small></button><button id="sB">Отвернуться<small>Это их жребий.</small></button>';
        $('sA').onclick = e => { e.stopPropagation(); c.style.display = 'none'; moSailors(true); }; $('sB').onclick = e => { e.stopPropagation(); c.style.display = 'none'; moSailors(false); }; } }], () => { if (!STORY.flags.sailors) moSailors(false); }); }
    return; }
  if (st >= 2 && st <= 5 && p.y < SHIP.y - 1.5) { const w = shipW(0, 0); placeHero(w[0], w[1] + 0.2, w[2], heroYaw); toast('За бортом акулы. Держись палубы'); }
  if (st === 6 && P.carryBox && Math.hypot(P.vel.x, P.vel.z) > 4.5) { P.vel.x *= 0.85; P.vel.z *= 0.85; }
  if (st === 8 && P.indoors === 'home') moHome();
  else if (st === 10 && !P.indoors) { moSet(11); setPhase(0.8); say('eho', 'Слышишь? Из-за ограды кричит пума. Без перерыва. Так кричат, когда режут.'); snd('roar_s', 0.6); }
  else if (st === 11 && !P.indoors && dist(moStream()) < 16) moDrink();
  else if (st === 12) { const i = MO.trail || 0; if (i < 3 && dist(moTrail(i)) < 4) { MO.trail = i + 1; snd('imp_soft', 0.4); moStage(); if (MO.trail === 3) say('eho', 'След уходит в папоротник. Там что-то лежит.'); else if (i === 1) { const [x, z] = behind(14); moSpawn('small', 2, [x, z]); say('eho', 'Мелкие твари в подлеске! Отбивайся.'); } } }
  else if (st === 13) { if (!MO.amb && dist(moGate()) < dist(moRabbit()) * 0.9) { MO.amb = 1; const [x, z] = [p.x + (moGate()[0] - p.x) * 0.15, p.z + (moGate()[1] - p.z) * 0.15]; moSpawn('small', 3, [x, z]); say('eho', 'Впереди! Они отрезают путь!'); }
    const leo = MO.spawned.find(m => m.T === MOBT.leo && !m.dead); if (leo && leo.hp < leo.hpMax * 0.45 && !leo.fled) { leo.fled = true; leo.state = 'flee'; leo.fleeT = 3; say('eho', 'Ранен — уходит в темноту. Он вернётся.'); setTimeout(() => { if (moSt() === 13) { const [x, z] = behind(26); moSpawn('leo', 1, [x, z]); snd('roar_s', 0.8); } }, 12000); }
    if (dist(moGate()) < 14) moGateSafe(); }
  else if (st === 14) { // патруль M'ling во дворе: обходит квадрат, видит конусом 14 м / 55°
    const n = MO.npc.mling, cx = ENCL.cx * S, cz = ENCL.cy * S, R = 11; MO.pat = (MO.pat || 0) + dt * 0.11; const a = MO.pat, k = a % 4, f = a % 1, corners = [[-R, -R], [R, -R], [R, R], [-R, R]], c0 = corners[Math.floor(k)], c1 = corners[(Math.floor(k) + 1) % 4];
    const nx = cx + c0[0] + (c1[0] - c0[0]) * f, nz = cz + c0[1] + (c1[1] - c0[1]) * f, yaw = Math.atan2(c1[0] - c0[0], c1[1] - c0[1]); npcAt('mling', [nx, nz], yaw);
    const dx = p.x - nx, dz = p.z - nz, d = Math.hypot(dx, dz), ang = Math.abs(angD(Math.atan2(dx, dz), yaw)), lit = STORY.mo.lamp ? 1.6 : 1, inside = Math.max(Math.abs(p.x - cx), Math.abs(p.z - cz)) < ENCL.half + 1;
    const seen = inside && d < 14 * lit && (ang < 0.95 || d < 3) && Math.hypot(P.vel.x, P.vel.z) > -1; MO.eye = Math.max(0, MO.eye + (seen ? dt * (d < 6 ? 1.4 : 0.7) * (Math.hypot(P.vel.x, P.vel.z) > 5.5 ? 1.6 : 1) : -dt * 0.5)); eyeUI(MO.eye);
    if (MO.eye >= 1) { MO.eye = 0; eyeUI(0); snd('growl1', 0.8); say('mling', 'Кто здесь?! Master! Чужой!'); toast('Тебя заметили. Ещё раз — тише и в тени'); const g = moGate(); placeHero(g[0], groundY(g[0], g[1] - 6), g[1] - 6, Math.PI); deathFx && deathFx(); }
    if (MO.table && dist([MO.table[0], MO.table[2]]) < 4.5) { eyeUI(0); moLab(); } }
  else if (st === 15) { const live = MO.spawned.filter(m => !m.dead), chasing = live.filter(m => m.state === 'chase' || m.state === 'alert' || m.state === 'leap');
    if (live.length && !chasing.length) { MO.lost += dt; if (MO.lost > 0.3) sayOnce('lost1', 'eho', 'Потеряли след. Не шевелись... ещё немного.'); } else MO.lost = Math.max(0, MO.lost - dt * 0.3);
    if (MO.lost > 8 || (!live.length && MO.spawned.length)) { moDespawn(); moSet(16); moStage(); say('eho', 'Собаки ушли. Здесь, в тростнике, отметка деда на моей карте. Тайник!'); } }
  else if (st === 17 && dist([MO.npc.ape.position.x, MO.npc.ape.position.z]) < 6) moApe();
  else if (st === 20 && !P.indoors && dist(moShore()) < 14) moParley();
  else if (st === 21 && CAMPG.x !== undefined && dist([CAMPG.x, CAMPG.z]) < 9) { moSet(22); say('eho', 'Лагерь деда. Палатка разорвана, костёр давно остыл. В палатке записка.'); }
  // пума кричит ночью из-за ограды
  if (st >= 10 && st <= 13 && ATM.night > 0.5 && !P.indoors && Math.random() < dt / 12) { const g = moGate(); snd('roar_s', 0.35, 0.8 + Math.random() * 0.2, g[0], g[1] + 20); }
}

// ================= АТМОСФЕРА: тёмная ночь, фонарь костюма, звуки джунглей, сердце в погоне =================
const ATM = { lamp: null, vig: null, rus: 8, night: 0 };
function updateAtmos(dt) {
  if (!ATM.lamp) { const l = new THREE.SpotLight(0xfff2d0, 0, 46, 0.5, 0.55, 1.2); scene.add(l); scene.add(l.target); ATM.lamp = l;
    const v = document.createElement('div'); v.id = 'nightVig'; v.style.cssText = 'position:fixed;inset:0;pointer-events:none;z-index:2;opacity:0;transition:opacity 1.5s;background:radial-gradient(ellipse at 50% 55%,transparent 35%,rgba(4,0,10,.85) 100%)'; document.body.appendChild(v); ATM.vig = v; }
  const ph = (DAY.t % DAY.len) / DAY.len; let n = ph > 0.66 && ph < 0.76 ? (ph - 0.66) / 0.1 : ph >= 0.76 || ph < 0.02 ? 1 : ph < 0.06 ? 1 - (ph - 0.02) / 0.04 : 0; if (PV.on) n *= 0.4; ATM.night = n;
  const out = !P.indoors, p = hero.position, l = ATM.lamp, on = !!(STORY.mo && STORY.mo.lamp) && !CUT.on;
  l.intensity += ((on ? 2.2 : 0) - l.intensity) * Math.min(1, dt * 4);
  if (l.intensity > 0.01) { const fx = -Math.sin(camYaw), fz = -Math.cos(camYaw); l.position.set(p.x + fx * 0.4, p.y + 2.1, p.z + fz * 0.4); l.target.position.set(p.x + fx * 20, p.y + 1.2 - Math.sin(camPitch) * 8, p.z + fz * 20); l.visible = true; } else l.visible = false;
  ATM.vig.style.opacity = out && !CUT.on ? n * 0.9 : 0;
  // ночные шорохи и рык в чаще
  if (out && n > 0.6 && SND.ready && !CUT.on) { ATM.rus -= dt; if (ATM.rus <= 0) { ATM.rus = 9 + Math.random() * 14; const a = Math.random() * 6.28, r = 18 + Math.random() * 25;
    snd(['skel_v', 'growl1', 'grunt2', 'skel_v2', 'frog'][Math.floor(Math.random() * 5)], 0.25 + Math.random() * 0.2, 0.7 + Math.random() * 0.3, p.x + Math.cos(a) * r, p.z + Math.sin(a) * r); } }
  // сердце, когда за тобой гонятся
  if (SND.ready && out) { let near = 1e9; for (const m of mobs) if (!m.dead && m.g.visible && (m.state === 'chase' || m.state === 'charge' || m.state === 'leap')) near = Math.min(near, Math.hypot(m.x - p.x, m.z - p.z));
    if (near < 28) { ATM.hb = (ATM.hb || 0) - dt; if (ATM.hb <= 0) { ATM.hb = 0.55 + near / 40; snd('heart', 0.35 + (28 - near) / 50); } } }
}
// ================= ДОМ МАТВЕЯ (комната внутри избы, люк в подвал) =================
const HOME = { x: -860, z: -960, w: 9, d: 7, h: 3.3 };
const homeTable = () => [HOME.x + 1.6, IN_Y, HOME.z + 0.4];
const homeHatch = dy => [HOME.x - 2.6, IN_Y + dy, HOME.z + 1.6];
const homeDoor = () => [HOME.x, HOME.z - HOME.d / 2 + 0.9];
function cvTex(w, h, draw, rep) { const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); if (rep) { t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(rep[0], rep[1]); } return t; }
function noiseFill(x, w, h, base, n, a = 0.06) { x.fillStyle = base; x.fillRect(0, 0, w, h); for (let i = 0; i < n; i++) { x.fillStyle = `rgba(${Math.random() < 0.5 ? '0,0,0' : '255,240,210'},${Math.random() * a})`; x.fillRect(Math.random() * w, Math.random() * h, 2 + Math.random() * 30, 1 + Math.random() * 2); } }
function buildHome() {
  const G = new THREE.Group(); G.visible = false; scene.add(G); ind.home = G; ind.homeMeshes = []; HOME.boxes = [];
  const { x: X, z: Z, w: W, d: D, h: H } = HOME, Y = IN_Y;
  const L = (c, opt = {}) => new THREE.MeshLambertMaterial(Object.assign({ color: c }, opt));
  const add = (geo, mat, x, y, z, ry = 0, solid = false) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.rotation.y = ry; G.add(m); if (solid) ind.homeMeshes.push(m); return m; };
  const box = (w, h, d, mat, x, y, z, ry, solid, coll) => { const m = add(new THREE.BoxGeometry(w, h, d), mat, x, y, z, ry, solid); if (coll) HOME.boxes.push([x, z, w / 2 + 0.3, d / 2 + 0.3]); return m; };
  // пол из досок
  const plank = cvTex(256, 256, (x, w, h) => { for (let i = 0; i < 8; i++) { const c = 70 + Math.random() * 25; x.fillStyle = `rgb(${c + 40},${c + 14},${c - 18})`; x.fillRect(0, i * 32, w, 32); for (let k = 0; k < 40; k++) { x.fillStyle = `rgba(40,20,5,${Math.random() * 0.12})`; x.fillRect(Math.random() * w, i * 32 + Math.random() * 32, 20 + Math.random() * 60, 1); } x.fillStyle = 'rgba(20,10,0,.55)'; x.fillRect(0, i * 32, w, 2); x.fillRect((i * 97) % w, i * 32, 2, 32); } }, [W / 2, D / 2]);
  const floor = add(new THREE.PlaneGeometry(W, D), L(0xffffff, { map: plank }), X, Y, Z); floor.rotation.x = -Math.PI / 2;
  // стены из брёвен
  const logs = cvTex(256, 256, (x, w, h) => { for (let i = 0; i < 6; i++) { const y = i * 42.6, gr = x.createLinearGradient(0, y, 0, y + 42.6); gr.addColorStop(0, '#3a2412'); gr.addColorStop(0.18, '#8a5a32'); gr.addColorStop(0.5, '#a8743f'); gr.addColorStop(0.85, '#6e4424'); gr.addColorStop(1, '#2a180a'); x.fillStyle = gr; x.fillRect(0, y, w, 42.6); for (let k = 0; k < 30; k++) { x.fillStyle = `rgba(40,20,5,${Math.random() * 0.15})`; x.fillRect(Math.random() * w, y + 6 + Math.random() * 30, 30 + Math.random() * 80, 1); } } }, [3, 1.4]);
  const wallM = L(0xffffff, { map: logs });
  box(W, H, 0.3, wallM, X, Y + H / 2, Z - D / 2, 0, true); box(W, H, 0.3, wallM, X, Y + H / 2, Z + D / 2, 0, true);
  box(0.3, H, D, wallM, X - W / 2, Y + H / 2, Z, 0, true); box(0.3, H, D, wallM, X + W / 2, Y + H / 2, Z, 0, true);
  // потолок и балки
  const ceil = add(new THREE.PlaneGeometry(W, D), L(0x4a3220), X, Y + H, Z); ceil.rotation.x = Math.PI / 2;
  const beamM = L(0x5c3b1f); for (let i = -1; i <= 1; i++) box(0.25, 0.25, D, beamM, X + i * 2.8, Y + H - 0.15, Z);
  // дверь
  const doorT = cvTex(64, 128, (x, w, h) => { noiseFill(x, w, h, '#6a4122', 80, 0.12); x.fillStyle = 'rgba(0,0,0,.35)'; for (let i = 1; i < 4; i++) x.fillRect(i * 16, 0, 2, h); x.fillStyle = '#c9a046'; x.beginPath(); x.arc(52, 66, 4, 0, 7); x.fill(); });
  add(new THREE.PlaneGeometry(1.3, 2.4), L(0xffffff, { map: doorT }), X, Y + 1.2, Z - D / 2 + 0.17);
  box(1.6, 0.18, 0.2, beamM, X, Y + 2.45, Z - D / 2 + 0.2);
  // окна: цвет неба снаружи
  HOME.winM = new THREE.MeshBasicMaterial({ color: 0x9fd3ff }); const frameM = L(0x3b2512);
  for (const wx of [-2.6, 2.6]) { add(new THREE.PlaneGeometry(1.2, 0.9), HOME.winM, X + wx, Y + 1.7, Z - D / 2 + 0.16); box(1.36, 0.08, 0.08, frameM, X + wx, Y + 1.7, Z - D / 2 + 0.2); box(0.08, 1.06, 0.08, frameM, X + wx, Y + 1.7, Z - D / 2 + 0.2); box(1.36, 0.1, 0.25, frameM, X + wx, Y + 1.22, Z - D / 2 + 0.25); }
  add(new THREE.PlaneGeometry(1.2, 0.9), HOME.winM, X + W / 2 - 0.16, Y + 1.7, Z + 0.6, -Math.PI / 2);
  // стол, дневник, свеча
  const [tx, , tz] = homeTable(); const wood = L(0x6b4423), dark = L(0x3d2614);
  box(1.6, 0.08, 0.95, wood, tx, Y + 0.8, tz, 0, false, true); for (const [a, b] of [[-0.7, -0.4], [0.7, -0.4], [-0.7, 0.4], [0.7, 0.4]]) box(0.08, 0.8, 0.08, dark, tx + a, Y + 0.4, tz + b);
  const pageT = cvTex(128, 96, (x, w, h) => { x.fillStyle = '#efe3c2'; x.fillRect(0, 0, w, h); x.strokeStyle = '#4b3a22'; x.lineWidth = 1.4; for (let s = 0; s < 2; s++) for (let i = 0; i < 9; i++) { x.beginPath(); x.moveTo(8 + s * 64, 12 + i * 9); x.lineTo(56 + s * 64 - Math.random() * 14, 12 + i * 9); x.stroke(); } x.fillStyle = 'rgba(0,0,0,.25)'; x.fillRect(63, 0, 2, h); });
  box(0.5, 0.03, 0.36, L(0x5a1e14), tx - 0.1, Y + 0.855, tz); add(new THREE.PlaneGeometry(0.48, 0.34), L(0xffffff, { map: pageT }), tx - 0.1, Y + 0.873, tz).rotation.x = -Math.PI / 2;
  box(0.06, 0.16, 0.06, L(0xf2ead2), tx + 0.55, Y + 0.92, tz - 0.25); const cf = add(new THREE.ConeGeometry(0.025, 0.07, 6), new THREE.MeshBasicMaterial({ color: 0xffc860 }), tx + 0.55, Y + 1.04, tz - 0.25);
  const candle = new THREE.PointLight(0xffb060, 0.9, 7, 2); candle.position.set(tx + 0.55, Y + 1.15, tz - 0.25); G.add(candle);
  box(0.5, 0.06, 0.5, wood, tx - 0.2, Y + 0.48, tz + 0.95); box(0.5, 0.6, 0.06, wood, tx - 0.2, Y + 0.8, tz + 1.2); for (const [a, b] of [[-0.2, -0.2], [0.2, -0.2], [-0.2, 0.2], [0.2, 0.2]]) box(0.05, 0.48, 0.05, dark, tx - 0.2 + a, Y + 0.24, tz + 0.95 + b);
  // кровать с клетчатым одеялом
  const plaid = cvTex(64, 64, (x, w, h) => { x.fillStyle = '#7a1d1d'; x.fillRect(0, 0, w, h); x.fillStyle = 'rgba(20,20,40,.45)'; for (let i = 0; i < 4; i++) { x.fillRect(i * 16 + 4, 0, 6, h); x.fillRect(0, i * 16 + 4, w, 6); } x.fillStyle = 'rgba(255,220,150,.25)'; for (let i = 0; i < 4; i++) { x.fillRect(i * 16 + 12, 0, 1, h); x.fillRect(0, i * 16 + 12, w, 1); } }, [2, 3]);
  const bx = X + W / 2 - 1.1, bz = Z + D / 2 - 1.5; box(1.6, 0.4, 2.3, dark, bx, Y + 0.2, bz, 0, false, true); box(1.5, 0.2, 2.2, L(0xd9d2c0), bx, Y + 0.5, bz); box(1.52, 0.1, 1.6, L(0xffffff, { map: plaid }), bx, Y + 0.64, bz + 0.3); box(0.9, 0.14, 0.4, L(0xeeeeee), bx, Y + 0.66, bz - 0.85); box(1.6, 0.9, 0.08, dark, bx, Y + 0.45, bz - 1.15);
  // камин с огнём
  const stoneT = cvTex(128, 128, (x, w, h) => { x.fillStyle = '#4a4744'; x.fillRect(0, 0, w, h); for (let i = 0; i < 40; i++) { const c = 90 + Math.random() * 60; x.fillStyle = `rgb(${c},${c - 4},${c - 10})`; x.beginPath(); x.ellipse(Math.random() * w, Math.random() * h, 8 + Math.random() * 10, 6 + Math.random() * 7, 0, 0, 7); x.fill(); } });
  const fx = X - W / 2 + 0.7, fz = Z - 0.6; const stM = L(0xffffff, { map: stoneT });
  box(1.0, 1.4, 1.8, stM, fx, Y + 0.7, fz, 0, true, true); box(0.7, H - 1.4, 1.0, stM, fx - 0.1, Y + 1.4 + (H - 1.4) / 2, fz, 0, true); add(new THREE.PlaneGeometry(0.9, 0.7), new THREE.MeshBasicMaterial({ color: 0x0c0806 }), fx + 0.51, Y + 0.5, fz, Math.PI / 2);
  HOME.fl = []; for (let i = 0; i < 3; i++) { const f = add(new THREE.ConeGeometry(0.12 + i * 0.03, 0.4 - i * 0.06, 7), new THREE.MeshBasicMaterial({ color: [0xff8a20, 0xffb040, 0xffe070][i], transparent: true, opacity: 0.9 }), fx + 0.4, Y + 0.32, fz - 0.25 + i * 0.25); HOME.fl.push(f); }
  HOME.fire = new THREE.PointLight(0xff8a3a, 1.3, 12, 2); HOME.fire.position.set(fx + 0.9, Y + 0.8, fz); G.add(HOME.fire);
  // полка с банками и книгами
  const shx = X + 0.4, shz = Z + D / 2 - 0.35; for (const hy of [1.0, 1.6]) box(1.8, 0.06, 0.4, wood, shx, Y + hy, shz, 0, false, false);
  HOME.boxes.push([shx, shz, 1.2, 0.5]);
  for (let i = 0; i < 7; i++) box(0.12 + Math.random() * 0.1, 0.25 + Math.random() * 0.12, 0.18, L([0x7a2a1a, 0x1f4a6a, 0x3d6a2a, 0x8a6a2a][i % 4]), shx - 0.75 + i * 0.22, Y + 1.18, shz);
  for (let i = 0; i < 4; i++) { const j = add(new THREE.CylinderGeometry(0.08, 0.08, 0.2, 10), L(0x9ab8a0, { transparent: true, opacity: 0.75 }), shx - 0.6 + i * 0.38, Y + 1.74, shz); j.userData.jar = 1; }
  // фото Матвея и карта на стене
  const photo = cvTex(128, 160, (x, w, h) => { x.fillStyle = '#d9cfb4'; x.fillRect(0, 0, w, h); x.fillStyle = '#2a2a2a'; x.fillRect(10, 10, w - 20, h - 50); x.fillStyle = '#6a6a6a'; x.beginPath(); x.arc(w / 2, 52, 20, 0, 7); x.fill(); x.fillRect(w / 2 - 26, 74, 52, 40); x.fillStyle = '#f5d547'; x.fillRect(w / 2 - 6, 84, 12, 4); x.fillStyle = '#222'; x.font = 'bold 13px sans-serif'; x.textAlign = 'center'; x.fillText('ИСКАТЕЛЬ №6', w / 2, h - 26); x.font = '12px sans-serif'; x.fillText('М. КОРН', w / 2, h - 10); });
  add(new THREE.PlaneGeometry(0.55, 0.7), L(0xffffff, { map: photo }), X + W / 2 - 0.17, Y + 1.7, Z - 1.6, -Math.PI / 2);
  const mapT = cvTex(256, 192, (x, w, h) => { noiseFill(x, w, h, '#d8c79c', 200, 0.08); x.fillStyle = '#6aa06a'; x.beginPath(); x.ellipse(128, 96, 95, 70, 0.3, 0, 7); x.fill(); x.fillStyle = '#e8eef2'; x.beginPath(); x.ellipse(175, 130, 40, 30, 0, 0, 7); x.fill(); x.strokeStyle = '#3a6aa8'; x.lineWidth = 3; x.beginPath(); x.moveTo(60, 60); x.quadraticCurveTo(120, 110, 150, 170); x.stroke(); x.fillStyle = '#a01010'; x.font = 'bold 18px serif';
    [[80, 90], [130, 70], [110, 120], [180, 128]].forEach(([a, b]) => x.fillText('✕', a, b)); x.fillStyle = '#300'; x.font = 'bold 16px serif'; x.fillText('☠', 196, 150); x.strokeStyle = '#5a3a1a'; x.lineWidth = 4; x.strokeRect(2, 2, w - 4, h - 4); });
  add(new THREE.PlaneGeometry(1.4, 1.05), L(0xffffff, { map: mapT }), X - 0.9, Y + 1.75, Z + D / 2 - 0.17, Math.PI);
  // ковёр и люк
  const rugT = cvTex(128, 96, (x, w, h) => { x.fillStyle = '#6b1f2a'; x.fillRect(0, 0, w, h); x.strokeStyle = '#d9a441'; x.lineWidth = 4; x.strokeRect(8, 8, w - 16, h - 16); x.strokeStyle = '#1f3a5a'; x.lineWidth = 3; x.strokeRect(18, 18, w - 36, h - 36); x.fillStyle = '#d9a441'; x.beginPath(); x.moveTo(64, 26); x.lineTo(90, 48); x.lineTo(64, 70); x.lineTo(38, 48); x.closePath(); x.fill(); });
  const [hx, , hz] = homeHatch(0);
  HOME.rug = add(new THREE.PlaneGeometry(2.2, 1.6), L(0xffffff, { map: rugT }), hx + 1.3, Y + 0.015, hz + 0.1); HOME.rug.rotation.x = -Math.PI / 2; HOME.rug.rotation.z = 0.25;
  const hatchT = cvTex(64, 64, (x, w, h) => { noiseFill(x, w, h, '#5a3a1e', 60, 0.15); x.fillStyle = 'rgba(0,0,0,.5)'; for (let i = 1; i < 4; i++) x.fillRect(i * 16, 0, 2, h); x.strokeStyle = '#222'; x.lineWidth = 3; x.beginPath(); x.arc(48, 32, 6, 0, 7); x.stroke(); });
  const hatch = add(new THREE.PlaneGeometry(1.2, 1.2), L(0xffffff, { map: hatchT }), hx, Y + 0.012, hz); hatch.rotation.x = -Math.PI / 2;
  // лампа под потолком
  box(0.04, 0.6, 0.04, dark, X, Y + H - 0.3, Z); const lamp = add(new THREE.SphereGeometry(0.16, 12, 8), new THREE.MeshBasicMaterial({ color: 0xffe2a8 }), X, Y + H - 0.7, Z);
  const ll = new THREE.PointLight(0xffe0b0, 0.8, 14, 2); ll.position.set(X, Y + H - 0.8, Z); G.add(ll);
  G.add(new THREE.AmbientLight(0x4a3a2a, 0.6)); // тёплый общий свет только в доме
  // действия
  const [dx, dz] = homeDoor(); act(dx, dz, Y, 'Выйти на улицу', () => P.indoors === 'home', goHut, 1.6);
  act(hx, hz, Y, 'Спуститься в подвал', () => P.indoors === 'home', goGarage, 1.6);
  act(tx - 0.1, tz - 0.6, Y, 'Перечитать дневник', () => P.indoors === 'home' && QUEST.step >= 2 && !CUT.on, () => { readPage(PAGES[0]); }, 1.4);
  { // верстак Матвея у правой стены: тиски, колбы со смолой, лампа
    const wx = X + W / 2 - 0.55, wz = Z - 1.7, top = L(0x5c3a1e), met = L(0x5a6066), amb = new THREE.MeshLambertMaterial({ color: 0xffa020, emissive: 0x8a4200 });
    box(0.8, 0.09, 1.7, top, wx, Y + 0.9, wz, 0, false, true); for (const [a, b] of [[-0.32, -0.75], [0.32, -0.75], [-0.32, 0.75], [0.32, 0.75]]) box(0.08, 0.9, 0.08, dark, wx + a, Y + 0.45, wz + b);
    box(0.7, 0.05, 1.5, dark, wx, Y + 0.25, wz); box(0.06, 0.9, 1.7, top, wx + 0.37, Y + 1.4, wz);
    box(0.22, 0.14, 0.16, met, wx - 0.15, Y + 1.02, wz - 0.5); box(0.06, 0.06, 0.3, met, wx - 0.15, Y + 1.0, wz - 0.75);
    for (let k = 0; k < 3; k++) { const f = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.07, 0.2, 10), amb); f.position.set(wx + 0.1, Y + 1.05, wz + 0.1 + k * 0.18); G.add(f); }
    const cell = itemProto.cell && itemProto.cell.clone(true); if (cell) { cell.position.set(wx - 0.1, Y + 0.95, wz + 0.5); G.add(cell); }
    const bl = new THREE.PointLight(0xffb060, 0.5, 3.5, 2); bl.position.set(wx - 0.1, Y + 1.6, wz); G.add(bl);
    act(wx - 0.9, wz, Y, 'Верстак', () => P.indoors === 'home' && !CUT.on && CRAFT.busy <= 0, openBench, 1.5);
  }
  { // сундук Матвея с патронами в углу у двери: первый раз — меч, дальше пополняется раз в 3 минуты
    const cx = X - W / 2 + 0.75, cz = Z - D / 2 + 0.75, cw = L(0x4a3018), iron = L(0x2a2a2a);
    box(1.0, 0.55, 0.65, cw, cx, Y + 0.28, cz, 0, false, true); box(1.04, 0.08, 0.69, iron, cx, Y + 0.5, cz); box(0.08, 0.57, 0.7, iron, cx - 0.3, Y + 0.28, cz); box(0.08, 0.57, 0.7, iron, cx + 0.3, Y + 0.28, cz);
    act(cx + 0.2, cz + 0.85, Y, 'Открыть сундук деда', () => P.indoors === 'home' && !CUT.on && moSt() >= 3, ammoChest, 1.5);
  }
}

// ---------- одно меню вместо кучи кнопок; дневник ----------
{ const st = document.createElement('style'); st.textContent = `
#bChat,#bSet,#bShop,#tre{display:none!important}
#menuB{right:138px;top:12px}#coinT{top:104px!important}
#menuP,#diaryP{position:fixed;left:50%;top:50%;transform:translate(-50%,-50%) scale(.96);z-index:35;width:min(92vw,560px);max-height:86vh;overflow:auto;padding:16px;border-radius:18px;opacity:0;pointer-events:none;transition:opacity .2s,transform .2s;color:#e8f2f6}
#menuP.on,#diaryP.on{opacity:1;pointer-events:auto;transform:translate(-50%,-50%) scale(1)}
#menuP h3,#diaryP h3{margin:0 0 12px;font:800 15px system-ui;letter-spacing:.16em;display:flex;justify-content:space-between;align-items:center}
#menuP h3 button,#diaryP h3 button{background:none;border:none;color:#9ab;font-size:20px}
#menuG{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}
#menuG button{height:74px;border-radius:14px;border:1px solid rgba(255,255,255,.12);background:rgba(255,255,255,.06);color:#fff;font:700 13px system-ui;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px}
#menuG button i{font-style:normal;font-size:24px}
#menuS{margin-top:12px;font:600 12px/1.6 system-ui;color:#9fb6bf;display:grid;grid-template-columns:1fr 1fr;gap:2px 12px}
#diaryP .pg{padding:10px 12px;border-radius:12px;background:rgba(255,255,255,.05);margin-bottom:8px;font:500 13px/1.45 system-ui}
#diaryP .pg b{display:block;color:#ffd166;font-size:12px;letter-spacing:.08em;margin-bottom:3px}
#diaryP .pg.no{color:#6d7c84;font-style:italic}
#diaryP .rl{display:flex;gap:8px;flex-wrap:wrap;margin-bottom:12px}#diaryP .rl span{padding:6px 10px;border-radius:10px;background:rgba(255,255,255,.06);font:600 12px system-ui}
`; document.head.appendChild(st);
  const b = document.createElement('div'); b.id = 'menuB'; b.className = 'pill glass'; b.textContent = '☰ Меню'; document.body.appendChild(b);
  const mp = document.createElement('div'); mp.id = 'menuP'; mp.className = 'glass'; mp.innerHTML = '<h3>МЕНЮ <button id="menuX">✕</button></h3><div id="menuG"></div><div id="menuS"></div>'; document.body.appendChild(mp);
  const dp = document.createElement('div'); dp.id = 'diaryP'; dp.className = 'glass'; document.body.appendChild(dp);
  const close = () => mp.classList.remove('on');
  const items = [['🎒', 'Вещи', () => $('bInv').click()], ['📖', 'Дневник', openDiary], ['🗺', 'Карта', () => toggleMap()], ['⚙', 'Настройки', () => $('bSet').click()], ['🛒', 'Донат', () => $('bShop').dispatchEvent(new PointerEvent('pointerdown', { bubbles: true }))], ['💬', 'Команды', () => $('bChat').click()], ['💀', 'Бестиарий', openBestiary], ['🏆', 'Достижения', openAch]];
  const g = mp.querySelector('#menuG'); for (const [ic, t, fn] of items) { const x = document.createElement('button'); x.innerHTML = `<i>${ic}</i>${t}`; x.onclick = e => { e.stopPropagation(); close(); fn(); }; g.appendChild(x); }
  b.addEventListener('pointerdown', e => { e.stopPropagation(); if (mp.classList.toggle('on')) $('menuS').innerHTML = `<span>Реликвии: ${relicN()}/4</span><span>Дневник: ${Object.keys(STORY.pages).length}/${PAGES.length}</span><span>Сокровища: ${P.treasures || 0}/${chests.length}</span><span>Жетоны: ${tokN()}/${TOK_N}</span><span>Ячеек топлива: ${(STORY.craft && STORY.craft.ok) || 0} (шанс ${typeof cellChance === 'function' ? Math.round(cellChance() * 100 - 4) : 0}%)</span><span>Убито монстров: ${P.kills || 0}</span><span>Уровень: ${P.lvl || 1}</span><span>${isNight() ? '🌙 Ночь' : '☀ День'}</span>`; });
  mp.addEventListener('pointerdown', e => e.stopPropagation()); dp.addEventListener('pointerdown', e => e.stopPropagation());
  mp.querySelector('#menuX').onclick = close; }
function openDiaryOld() { const dp = $('diaryP');
  let h = '<h3>ДНЕВНИК МАТВЕЯ <button id="diaX">✕</button></h3><div class="rl">' + Object.entries(RELICS).map(([k, R]) => `<span style="color:${STORY.relics[k] ? '#' + R.col.toString(16).padStart(6, '0') : '#56626a'}">✦ ${STORY.relics[k] ? R.name + ' — ' + R.perk : '???'}</span>`).join('') + '</div>';
  for (const pg of PAGES) h += STORY.pages[pg.id] ? `<div class="pg" data-id="${pg.id}"><b>${pg.t} ▶</b>${pg.x}</div>` : `<div class="pg no"><b>???</b>Страница не найдена</div>`;
  dp.innerHTML = h; dp.classList.add('on'); $('diaX').onclick = () => dp.classList.remove('on');
  dp.querySelectorAll('.pg[data-id]').forEach(el => el.onclick = () => { const pg = PAGES.find(q => q.id === el.dataset.id); voxStop(); RADIO.q.length = 0; say('matvey', pg.x); }); }

// ---------- дом Матвея снаружи: дым из трубы, фонарь, табличка ----------
const HDEC = { smoke: [], lamp: null };
function decorHome() { const yd = yards[4], h = yd.hutObj; if (!h) return; h.updateMatrixWorld(true);
  let top = null; const v = new THREE.Vector3(); h.traverse(o => { if (!o.isMesh) return; const pa = o.geometry.attributes.position; for (let i = 0; i < pa.count; i += 3) { v.fromBufferAttribute(pa, i).applyMatrix4(o.matrixWorld); if (!top || v.y > top.y) top = v.clone(); } });
  const tex = cvTex(64, 64, (x, w) => { const g = x.createRadialGradient(32, 32, 2, 32, 32, 30); g.addColorStop(0, 'rgba(230,230,230,.9)'); g.addColorStop(1, 'rgba(230,230,230,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); });
  for (let i = 0; i < 14; i++) { const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, transparent: true, depthWrite: false, opacity: 0 })); sp.userData.t = i / 14; scene.add(sp); HDEC.smoke.push(sp); } HDEC.top = top;
  const fx = Math.sin(yd.rot), fz = Math.cos(yd.rot), sx = Math.cos(yd.rot), sz = -Math.sin(yd.rot);
  const [dx, dz] = hutFront(4.4 * HUT_K + 1.6), lx = dx + sx * 2.2, lz = dz + sz * 2.2, gy = groundY(lx, lz);
  const post = new THREE.Mesh(new THREE.CylinderGeometry(0.07, 0.09, 2.6, 8), new THREE.MeshLambertMaterial({ color: 0x2b2420 })); post.position.set(lx, gy + 1.3, lz); scene.add(post);
  const lampM = new THREE.MeshBasicMaterial({ color: 0x6a5a40 }); const lamp = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.42, 0.32), lampM); lamp.position.set(lx, gy + 2.75, lz); scene.add(lamp);
  const cap = new THREE.Mesh(new THREE.ConeGeometry(0.3, 0.22, 4), new THREE.MeshLambertMaterial({ color: 0x1d1a18 })); cap.position.set(lx, gy + 3.07, lz); cap.rotation.y = Math.PI / 4; scene.add(cap);
  const pl = new THREE.PointLight(0xffb45a, 0, 16, 2); pl.position.set(lx, gy + 2.6, lz); scene.add(pl); HDEC.lamp = { m: lampM, l: pl };
  const sgn = cvTex(256, 96, (x, w, hh) => { x.fillStyle = '#6b4a2a'; x.fillRect(0, 0, w, hh); x.strokeStyle = '#3a2412'; x.lineWidth = 6; x.strokeRect(3, 3, w - 6, hh - 6); x.fillStyle = '#f1dfb0'; x.font = 'bold 30px serif'; x.textAlign = 'center'; x.fillText('ДОМ М. КОРНА', w / 2, 44); x.font = '20px serif'; x.fillText('искатель №6', w / 2, 74); });
  const [gx, gz] = hutFront(YARD / 2 + 1.5), qx = gx - sx * 2.4, qz = gz - sz * 2.4, qy = groundY(qx, qz);
  const sp2 = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.06, 1.6, 6), new THREE.MeshLambertMaterial({ color: 0x3a2412 })); sp2.position.set(qx, qy + 0.8, qz); scene.add(sp2);
  const board = new THREE.Mesh(new THREE.PlaneGeometry(1.4, 0.52), new THREE.MeshLambertMaterial({ map: sgn, side: THREE.DoubleSide })); board.position.set(qx, qy + 1.55, qz); board.rotation.y = yd.rot; scene.add(board);
}
function updateHomeDecor(dt) { if (!HDEC.top) return; const n = isNight(), t0 = HDEC.top, near = Math.hypot(t0.x - hero.position.x, t0.z - hero.position.z) < 260 && !P.indoors;
  for (const sp of HDEC.smoke) { sp.visible = near; if (!near) continue; sp.userData.t = (sp.userData.t + dt * 0.12) % 1; const k = sp.userData.t; sp.position.set(t0.x + Math.sin(k * 5 + sp.id) * 0.4 + k * 2.2, t0.y + 0.3 + k * 7, t0.z + k * 1.2); const sc = 0.8 + k * 3.2; sp.scale.set(sc, sc, 1); sp.material.opacity = Math.min(1, k * 6) * (1 - k) * (n ? 0.35 : 0.55); }
  if (HDEC.lamp) { HDEC.lamp.l.intensity = n ? 1.4 + Math.sin(performance.now() / 160) * 0.06 : 0; HDEC.lamp.m.color.setHex(n ? 0xffd28a : 0x6a5a40); } }
function deathFx() { let d = $('deathFx'); if (!d) { d = document.createElement('div'); d.id = 'deathFx'; d.style.cssText = 'position:fixed;inset:0;z-index:38;display:flex;align-items:center;justify-content:center;flex-direction:column;background:radial-gradient(circle,rgba(60,0,0,.55),rgba(0,0,0,.92));color:#ff5a5a;font:800 clamp(30px,7vw,64px) system-ui;letter-spacing:.25em;opacity:0;transition:opacity 1.2s;pointer-events:none;text-shadow:0 0 24px rgba(255,0,0,.6)'; d.innerHTML = 'ТЫ ПОГИБ<small style="font-size:.25em;color:#cfd;letter-spacing:.3em;margin-top:12px">КОСТЮМ ПЕРЕЗАПУСКАЕТСЯ…</small>'; document.body.appendChild(d); }
  d.style.transition = 'none'; d.style.opacity = 1; void d.offsetWidth; d.style.transition = 'opacity 2.4s'; setTimeout(() => d.style.opacity = 0, 900);
  say('eho', rpick('Костюм вернул тебя домой. Не в первый раз, кстати.', 'Перезагрузка завершена. Матвей умирал реже. Шучу. Нет.', 'Ты снова у дома деда. Звери запомнили твой запах.')); }
function actSound(l) { if (!SND.ready || !l) return; if (/Взять|Подобрать|Забрать/.test(l)) snd(rpick('leather', 'belt'), 0.6); else if (/Положить|Поставить|Бросить|Выложить/.test(l)) snd('drop', 0.6); else if (/Нажать|кнопк|Ввести код/.test(l)) snd('switch', 0.7); else if (/Открыть|Закрыть/.test(l)) { snd('latch', 0.6); snd('creak', 0.4); }
  else if (/Завести|Заглушить/.test(l)) snd('metalclick', 0.7); else if (/Закрепить|Отцепить/.test(l)) { snd('belt', 0.7); snd('metalclick', 0.4); } else if (/Надеть|Снять|Сесть|Слезть|Встать|Сойти/.test(l)) snd(rpick('cloth1', 'cloth2', 'cloth3'), 0.6); else if (/Спуститься|Подняться/.test(l)) { snd('creak', 0.6); snd('imp_wood', 0.4); } else if (/Заправ|Починить|ремнабор/i.test(l)) snd('metalclick', 0.5); else snd('click', 0.3); }
// ---------- Лёха, призрак Искателя №4: болтает и даёт побочное задание (жетоны) ----------
const NPC = { m: null, mixer: null, tokens: [] };
const TOK_N = 5;
const tokN = () => Object.keys(STORY.tokens || {}).length;
function buildNpc() {
  if (NPC.m || !mobProto.skel) return; const pr = mobProto.skel, inner = THREE.SkeletonUtils.clone(pr.sc), k = 2.3 / (pr.bh * 1.1);
  inner.scale.multiplyScalar(k); inner.position.set(-pr.cx * k, -pr.by * k, -pr.cz * k);
  inner.traverse(o => { if (o.isMesh) { o.material = o.material.clone(); o.material.transparent = true; o.material.opacity = 0.6; o.material.depthWrite = false; o.material.color && o.material.color.setRGB(0.7, 1, 0.9); if (o.material.emissive) o.material.emissive.setRGB(0.15, 0.5, 0.35); o.frustumCulled = false; } });
  const g = new THREE.Group(); g.add(inner); const y = yards[4], fx = Math.sin(y.rot), fz = Math.cos(y.rot), sx = Math.cos(y.rot), sz = -Math.sin(y.rot);
  const [gx, gz] = hutFront(YARD / 2 + 3.5), x = gx + sx * 3.5, z = gz + sz * 3.5; g.position.set(x, groundY(x, z), z); g.rotation.y = y.rot + 0.6; scene.add(g); NPC.m = g; NPC.x = x; NPC.z = z;
  if (pr.anims.length) { NPC.mixer = new THREE.AnimationMixer(inner); const a = pr.anims.find(q => /idle/i.test(q.name)) || pr.anims[0]; NPC.mixer.clipAction(a).play(); }
  const lt = new THREE.PointLight(0x7dffc8, 0.8, 7, 2); lt.position.set(0, 1.6, 0); g.add(lt);
  act(x, z, groundY(x, z), 'Поговорить с Лёхой', () => !P.indoors && !CUT.on && QUEST.step >= 1, talkNpc, 3.6);
}
function talkNpc() {
  const n = tokN(), p = [NPC.x, groundY(NPC.x, NPC.z), NPC.z], cam = [p[0] + Math.sin(NPC.m.rotation.y) * 3.2 + 1, p[1] + 2.2, p[2] + Math.cos(NPC.m.rotation.y) * 3.2], look = [p[0], p[1] + 1.7, p[2]];
  const L = [];
  if (!STORY.seen.npc1) { STORY.seen.npc1 = 1; L.push(['hero', 'Скелет. Говорящий скелет.'], ['lexa', 'Не Матвей я. Лёха. Искатель номер четыре. Был. Теперь вот... на полставки привидение.'], ['lexa', 'По острову валяются наши жетоны, пять штук. Принеси — подарю кое-что для твоего джетпака. Мне он уже, сам понимаешь, ни к чему.'], ['lexa', 'Где лежат — отметил тебе на большой карте звёздочками. Высоко лежат, без джетпака не достанешь.']); }
  else if (n >= TOK_N && !STORY.flags.jetBoost) { STORY.flags.jetBoost = 1; L.push(['lexa', 'Все пять! Пятеро нас было, пятеро и вернулись. Держи усилитель: джетпак тянет сильнее и жрёт меньше.'], ['eho', 'Установлено. Тяга плюс тридцать процентов, расход минус двадцать. Лёха, ты лучший мёртвый инженер.']); }
  else { const tips = [
    [1, 'Дом Матвея за мной. Заходи, не стесняйся, он всё равно не вернётся.'], [2, 'Люк под ковром. Матвей всегда прятал самое важное под ковром. И пиво.'],
    [3, 'В руинах — мои бывшие коллеги. Не обижайся на них, они просто злые от безделья.'], [4, 'Бункер, говоришь? Я туда тоже нёс реликвии. Видишь, чем кончилось.'],
    [5, 'Матвей в цитадели. Бей его, когда он прыгает. Он всегда так подставлялся, даже живой.'], [6, 'Ну что, герой. Остров теперь твой. Заходи поболтать, мне тут скучно.']];
    const t = tips.filter(q => q[0] <= QUEST.step).pop(); L.push(['lexa', t ? t[1] : 'Ну привет.']); if (!STORY.flags.jetBoost) L.push(['lexa', `Жетонов у тебя ${n} из ${TOK_N}. Ищи на высоте — мы любили высокие места.`]); }
  cutPlay(L.map(([who, line]) => ({ from: cam, look, dur: 2, who, line })), null);
}
// жетоны: высокие и укромные места
function buildTokens() {
  if (NPC.tokens.length) return; const pts = [];
  // две самые высокие вершины (далеко друг от друга)
  let best = []; for (let u = 0.05; u < 0.95; u += 0.02) for (let v = 0.05; v < 0.95; v += 0.02) { const x = u * S, z = v * S; best.push([groundY(x, z), x, z]); } best.sort((a, b) => b[0] - a[0]);
  pts.push([best[0][1], best[0][2]]); const far = best.find(q => Math.hypot(q[1] - best[0][1], q[2] - best[0][2]) > 300); if (far) pts.push([far[1], far[2]]);
  pts.push([HILL.x, HILL.z]); // крыша бункера в горке
  const cit = CAMPS.find(q => q.id === 'citadel'); if (cit && cit.fortObj) { const bb = new THREE.Box3().setFromObject(cit.fortObj); pts.push([(bb.min.x + bb.max.x) / 2, (bb.min.z + bb.max.z) / 2, bb.max.y + 0.8]); }
  const cas = CAMPS.find(q => q.id === 'castle'); if (cas) pts.push([cas.x - 30, cas.z + 20]);
  pts.forEach((q, i) => { const id = 't' + i, g = new THREE.Group(); const tag = new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.5, 0.05), new THREE.MeshLambertMaterial({ color: 0xc8d2da, emissive: 0x2a4a44 })); g.add(tag);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.07, 0.02, 6, 12), new THREE.MeshLambertMaterial({ color: 0x9aa })); ring.position.y = 0.3; g.add(ring);
    const beam = new THREE.Mesh(new THREE.CylinderGeometry(0.25, 0.25, 14, 8, 1, true), new THREE.MeshBasicMaterial({ color: 0x7dffc8, transparent: true, opacity: 0.18, depthWrite: false, side: THREE.DoubleSide })); beam.position.y = 7; g.add(beam);
    const y = q[2] !== undefined ? q[2] : groundY(q[0], q[1]) + 1.2; g.position.set(q[0], y, q[1]); scene.add(g); NPC.tokens.push({ id, g, x: q[0], y, z: q[1] }); });
}
function updateNpc(dt) {
  if (true) return; // призрак Лёха из старого сюжета на острове Моро не появляется
  if (!NPC.m && mobProto.skel && yards[4] && yards[4].hutObj && CAMPS[0] && CAMPS[0].x !== undefined) { buildNpc(); buildTokens(); }
  if (NPC.mixer && NPC.m && Math.hypot(NPC.x - hero.position.x, NPC.z - hero.position.z) < 80) NPC.mixer.update(dt);
  STORY.tokens = STORY.tokens || {}; const p = hero.position;
  for (const t of NPC.tokens) { if (STORY.tokens[t.id]) { t.g.visible = false; continue; } t.g.visible = !P.indoors; t.g.rotation.y += dt * 2; t.g.position.y = t.y + Math.sin(storyT * 2 + t.x) * 0.12;
    if (!P.indoors && Math.hypot(t.x - p.x, t.z - p.z) < 1.8 && Math.abs(t.y - p.y - 1) < 2.2) { STORY.tokens[t.id] = 1; if (SND.ready) { snd('metalclick', 0.8, 1.2); snd('glass', 0.5); } toast(`🏷 Жетон искателя ${tokN()}/${TOK_N}`); if (tokN() === 1) say('eho', 'Жетон: «Искатель номер два». Лёха у хутора их собирает.'); if (tokN() >= TOK_N) say('eho', 'Все жетоны. Неси Лёхе.'); saveGame(); } }
}
// ================= КРАФТ ТОПЛИВА: смола + кристаллы → топливная ячейка (бывает неудачен) =================
WKG.resin = 0.2; WKG.cell = 0.6; NAMES.resin = '🟠 Смола-янтарь'; NAMES.cell = '🔋 Топливная ячейка (+6 💎)';
{ const g = new THREE.Group(); const m = new THREE.Mesh(new THREE.IcosahedronGeometry(0.16, 1), new THREE.MeshLambertMaterial({ color: 0xffa020, emissive: 0x8a4200, transparent: true, opacity: 0.92 })); m.scale.set(1, 0.7, 1); m.position.y = 0.12; g.add(m); itemProto.resin = g;
  const c = new THREE.Group(); const body = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.11, 0.34, 12), new THREE.MeshLambertMaterial({ color: 0x2b3440 })); body.position.y = 0.17; c.add(body);
  const ring = new THREE.Mesh(new THREE.CylinderGeometry(0.115, 0.115, 0.08, 12), new THREE.MeshBasicMaterial({ color: 0x3ee6c9 })); ring.position.y = 0.2; c.add(ring); itemProto.cell = c; }
const CRAFT = { nodes: [], built: false, busy: 0 };
if (!STORY.craft) STORY.craft = { n: 0, ok: 0 };
const cellChance = () => Math.min(0.93, 0.62 + (STORY.craft.n || 0) * 0.04 + (STORY.relics.snow ? 0.08 : 0));
function invCount(k) { let n = 0; const f = arr => { for (const e of arr) { if (e.k === k) n++; if (e.k === 'backpack' && e.store) f(e.store); } }; f(P.inv); return n; }
function invTake(k, n) { const f = arr => { for (let i = arr.length - 1; i >= 0 && n > 0; i--) { if (arr[i].k === k) { arr.splice(i, 1); n--; } else if (arr[i].k === 'backpack' && arr[i].store) f(arr[i].store); } }; f(P.inv); }
function invGive(k) { const e = newEntry(k); if (canAdd(e, true)) { P.inv.push(e); return true; } return false; }
function buildResin() { // светящиеся наплывы смолы у подножия деревьев и скал, по всему острову
  CRAFT.built = true; const mat = new THREE.MeshLambertMaterial({ color: 0xffa020, emissive: 0xa85000 }), geo = new THREE.IcosahedronGeometry(0.28, 1);
  let tries = 0; while (CRAFT.nodes.length < 46 && tries++ < 3000) {
    const x = (Math.random() - 0.5) * 1100, z = (Math.random() - 0.5) * 1100; if (!landAt(x, z) || Math.hypot(x - hutPos()[0], z - hutPos()[1]) < 40) continue;
    const g = new THREE.Group(); for (let i = 0; i < 3; i++) { const m = new THREE.Mesh(geo, mat); m.position.set((Math.random() - 0.5) * 0.5, 0.12 + i * 0.05, (Math.random() - 0.5) * 0.5); m.scale.set(1 - i * 0.25, 0.6, 1 - i * 0.25); g.add(m); }
    g.position.set(x, groundY(x, z), z); scene.add(g); CRAFT.nodes.push({ g, x, z, t: 0 }); }
}
function hutPos() { return typeof spawn !== 'undefined' ? [spawn[0], spawn[1]] : [0, 0]; }
function updateCraft(dt) {
  if (!CRAFT.built) { if (typeof landAt === 'function' && mobs.length) buildResin(); return; }
  const p = hero.position, t = performance.now() / 1000;
  for (const n of CRAFT.nodes) {
    if (n.t > 0) { n.t -= dt; if (n.t <= 0) n.g.visible = true; continue; }
    if (P.indoors) continue; const dx = n.x - p.x, dz = n.z - p.z; if (dx * dx + dz * dz > 6000) continue;
    n.g.children[0].material.emissiveIntensity = 0.7 + Math.sin(t * 2 + n.x) * 0.3;
    if (dx * dx + dz * dz < 2.2 * 2.2 && Math.abs(p.y - n.g.position.y) < 3) {
      if (!invGive('resin')) { if (!n.warn) { n.warn = 1; toast('Некуда положить смолу'); } continue; }
      n.g.visible = false; n.t = 150; n.warn = 0; if (typeof snd === 'function') snd('glass2', 0.5, 0.8); toast(`🟠 Смола-янтарь (${invCount('resin')})`); renderInvIfOpen();
      if (typeof sayOnce === 'function') sayOnce('resin1', 'eho', 'Смола-янтарь. Матвей варил из неё топливо для таких же джетпаков. Верстак у него в доме, справа от двери.');
    }
  }
  if (CRAFT.busy > 0) { CRAFT.busy -= dt; if (CRAFT.busy <= 0) craftDone(); }
}
function renderInvIfOpen() { const el = $('inv'); if (el && el.classList.contains('on')) renderInv(); }
function craftCell() {
  if (CRAFT.busy > 0) return; const c = invCount('crystal'), r = invCount('resin');
  if (c < 3 || r < 1) return toast(`Нужно 3 💎 и 1 🟠 смола (есть ${c} 💎, ${r} 🟠)`);
  invTake('crystal', 3); invTake('resin', 1); CRAFT.busy = 1.8; STORY.craft.n = (STORY.craft.n || 0) + 1;
  toast(`Собираю ячейку… шанс ${Math.round(cellChance() * 100 - 4)}%`); if (typeof snd === 'function') { snd('metalclick', 0.7); setTimeout(() => snd('mining', 0.5, 1.3), 500); setTimeout(() => snd('switch', 0.6), 1300); }
}
function craftDone() {
  const ok = Math.random() < cellChance() - 0.04;
  if (ok) { STORY.craft.ok = (STORY.craft.ok || 0) + 1; if (!invGive('cell')) { const p = hero.position; mkItem('cell', p.x + 0.6, p.y, p.z, 0, P.indoors); } toast('🔋 Ячейка готова! Используй её в «Вещах»: +6 💎 в джетпак'); if (typeof snd === 'function') snd('bell', 0.6, 1.4);
    if (typeof sayOnce === 'function') sayOnce('cell1', 'eho', 'Ячейка стабильна. Одна такая — как шесть кристаллов. С каждым разом у тебя будет получаться чаще.'); }
  else { invGive('crystal'); if (typeof snd === 'function') snd('boom', 0.5, 1.6); hurt(8); toast('💥 Ячейка вспыхнула! Остался 1 💎. Опыт растёт — в следующий раз шанс выше'); if (typeof sayOnce === 'function') sayOnce('cellfail', 'eho', 'Нестабильно. Джетпак слишком мощный, топливо капризное. Матвей тоже обжигался — пробуй ещё.'); }
  renderInvIfOpen();
}
const AMMO = { t: -999 };
function ammoChest() {
  const now = performance.now() / 1000; if (typeof snd === 'function') snd('latch', 0.7);
  if (!STORY.flags.sword) { STORY.flags.sword = 1; const got = []; for (const k of ['sword', 'magak', 'magp', 'heal', 'magak', 'magp']) if (invGive(k)) got.push(NAMES[k]); AMMO.t = now; renderInvIfOpen();
    toast('Сундук: ' + got.join(', ')); if (typeof say === 'function') say('eho', 'Меч Матвея. Патроны кончаются, меч — никогда. Сундук он пополнял из запасов корпорации: загляни позже, там снова что-то будет.'); return; }
  const left = 180 - (now - AMMO.t); if (left > 0) return toast(`Сундук пуст. Пополнится через ${Math.ceil(left / 60)} мин`);
  AMMO.t = now; const got = []; for (const k of ['magak', 'magp', P.inv.some(e => e.k === 'bow') ? 'arrows' : 'heal']) if (invGive(k)) got.push(NAMES[k]); renderInvIfOpen(); toast(got.length ? 'Сундук: ' + got.join(', ') : 'Нет места в сумке');
}
{ const t = setInterval(() => { if (!ind.ready || !itemProto.bow || !itemProto.arrows || typeof G2 === 'undefined' || !G2.x) return; clearInterval(t); // лук Матвея в гараже 2
    mkItem('bow', ...g2w(1.9, 0.9), 0.3, true); mkItem('arrows', ...g2w(2.15, 0.6), 0, true); mkItem('arrows', ...g2w(2.15, 1.1), 0, true); }, 700); }
CMDS.resin = () => { for (let i = 0; i < 3; i++) invGive('scrap'); for (let i = 0; i < 3; i++) invGive('resin'); for (let i = 0; i < 9; i++) invGive('crystal'); toast('+3 🟠 смолы и +9 💎'); }; CMDS.cell = () => { invGive('cell'); toast('+1 🔋 ячейка'); };
CMD_LIST.push(['resin', 'смола и кристаллы для крафта'], ['cell', 'топливная ячейка']);
// ================= ПОГОДА: дождь и гроза =================
const WX = { r: 0, tgt: 0, t: 150, mesh: null, noise: null, ng: null, flash: 0, boltT: 8, firstSaid: false };
{ const n = 2600, pos = new Float32Array(n * 6); for (let i = 0; i < n; i++) { const x = (Math.random() - 0.5) * 50, y = Math.random() * 40 - 20, z = (Math.random() - 0.5) * 50; pos.set([x, y, z, x + 0.06, y - 1.1, z + 0.04], i * 6); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  WX.mesh = new THREE.LineSegments(g, new THREE.LineBasicMaterial({ color: 0xd0dceb, transparent: true, opacity: 0, depthWrite: false })); WX.mesh.frustumCulled = false; WX.mesh.visible = false; scene.add(WX.mesh); }
function rainNoise() { const c = SFX.ctx; if (!c || WX.noise) return; const len = c.sampleRate * 2, b = c.createBuffer(1, len, c.sampleRate), d = b.getChannelData(0); for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
  const s = c.createBufferSource(); s.buffer = b; s.loop = true; const lp = c.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 2600; const hp = c.createBiquadFilter(); hp.type = 'highpass'; hp.frequency.value = 300;
  const g = c.createGain(); g.gain.value = 0; s.connect(hp); hp.connect(lp); lp.connect(g); g.connect(SFX.master); s.start(); WX.noise = s; WX.ng = g; }
function updateWeather(dt) {
  if (CUT.on && WX.tgt > 0 && WX.r < 0.05) WX.tgt = 0; // кат-сцены без дождя
  if (PV.on) { WX.tgt = 0; WX.r = 0; }
  WX.t -= dt; if (WX.t <= 0) { if (WX.tgt > 0) { WX.tgt = 0; WX.t = 240 + Math.random() * 300; } else if (Math.random() < 0.45 && !CUT.on && moSt() >= 9) { WX.tgt = Math.random() < 0.35 ? 1 : 0.6; WX.t = 120 + Math.random() * 150; } else WX.t = 180 + Math.random() * 200; }
  WX.r += Math.max(-dt / 12, Math.min(dt / 12, WX.tgt - WX.r));
  const r = WX.r, out = !P.indoors; WX.mesh.visible = r > 0.02 && out && FXQ > 0;
  if (WX.mesh.visible) { const c = camera.position, pa = WX.mesh.geometry.attributes.position, a = pa.array, fall = dt * 26;
    for (let i = 0; i < a.length; i += 6) { a[i + 1] -= fall; a[i + 4] -= fall; if (a[i + 4] < -20) { const nx = (Math.random() - 0.5) * 50, nz = (Math.random() - 0.5) * 50, ny = 14 + Math.random() * 8; a.set([nx, ny, nz, nx + 0.06, ny - 1.1, nz + 0.04], i); } }
    pa.needsUpdate = true; WX.mesh.position.set(c.x, c.y, c.z); WX.mesh.material.opacity = 0.8 * r; }
  if (r > 0.01) { sun.intensity *= 1 - 0.62 * r; if (hemiL) hemiL.intensity *= 1 - 0.42 * r;
    if (out) { scene.fog.color.lerp(_tmpC.setRGB(0.42, 0.46, 0.5).multiplyScalar(Math.max(0.25, sun.intensity / 0.95 + 0.2)), r * 0.7); if (scene.background && scene.background.isColor) scene.background.copy(scene.fog.color); if (!CUT.on) scene.fog.far *= 1 - 0.38 * r; skyMesh.material.color.lerp(_tmpC.setRGB(0.55, 0.58, 0.62), r * 0.6); } }
  if (SFX.ctx && SFX.ctx.state === 'running') { if (!WX.noise && r > 0.01) rainNoise(); if (WX.ng) WX.ng.gain.value = r * (out ? 0.22 : 0.07); }
  if (r > 0.05 && !WX.firstSaid && out && typeof say === 'function') { WX.firstSaid = true; say('eho', 'Дождь. Костюм не промокнет, а вот звери под дождём слышат хуже — подкрадываться проще.'); }
  // гроза: молнии при сильном дожде
  if (r > 0.8 && out) { WX.boltT -= dt; if (WX.boltT <= 0) { WX.boltT = 9 + Math.random() * 16; WX.flash = 1; const d = 300 + Math.random() * 900; setTimeout(() => { if (typeof snd === 'function') { snd('boom', 0.55 * (1 - d / 1400), 0.42); snd('boom', 0.3 * (1 - d / 1400), 0.3); } }, d / 343 * 1000); } }
  if (WX.flash > 0) { WX.flash -= dt * 4; const f = Math.max(0, WX.flash) * (Math.random() < 0.5 ? 1 : 0.4); if (hemiL) hemiL.intensity += f * 1.6; if (out) scene.fog.color.lerp(_tmpC.setRGB(0.85, 0.88, 1), f * 0.5); }
}
var rainK = () => WX.r; // мобам под дождём хуже слышно
// ================= ПРИВАЛ У КОСТРА =================
const REST = { on: false };
function restOv() { let ov = $('restOv'); if (!ov) { ov = document.createElement('div'); ov.id = 'restOv'; ov.style.cssText = 'position:fixed;inset:0;background:#000;opacity:0;transition:opacity 1.1s;z-index:60;pointer-events:none;display:flex;align-items:center;justify-content:center;color:#ffd9a0;font:600 18px system-ui;text-align:center;text-shadow:0 2px 8px #000'; document.body.appendChild(ov); } return ov; }
function restAt(c) {
  REST.on = true; const ov = restOv();
  const night = isNight(); ov.textContent = night ? 'Ночь у костра… 🔥' : 'Привал у костра… 🔥'; ov.style.opacity = '0.92'; if (typeof snd === 'function') { snd('cloth2', 0.6); snd('fire', 0.5); }
  setTimeout(() => { P.hp = P.hpMax; if (night) { const L = DAY.len, ph = (DAY.t % L) / L; DAY.t += ((ph > 0.5 ? 1.04 : 0.04) - ph) * L; } else DAY.t += DAY.len * 0.08;
    for (const cc of CAMPS) if (cc !== c && cc.respawnT > 0) cc.respawnT = Math.max(1, cc.respawnT - 120); // пока спишь, остров оживает
    if (typeof saveGame === 'function') saveGame(); ov.textContent = night ? 'Утро. Сохранено' : 'Силы восстановлены. Сохранено'; }, 1300);
  setTimeout(() => { ov.style.opacity = '0'; REST.on = false; if (typeof sayOnce === 'function') sayOnce('rest1', 'eho', 'Костры зачищенных логов — твои. Отдых лечит, сохраняет игру, а если умрёшь, костюм вернёт тебя к ближайшему из них.'); }, 2900);
}
// ================= БЫСТРЫЙ ПЕРЕХОД между своими кострами и хутором (тап по ▲ на большой карте) =================
function ftTargets() { const t = [{ name: 'Хутор', x: spawn[0], z: spawn[1] }]; for (const c of CAMPS) if (QUEST.cleared[c.id]) t.push({ name: c.name, x: c.x - 4, z: c.z + 3 }); return t; }
function ftOffer(mk) {
  let b = $('ftB'); if (!b) { b = document.createElement('button'); b.id = 'ftB'; b.style.cssText = 'position:fixed;left:50%;bottom:16px;transform:translateX(-50%);z-index:40;padding:12px 18px;border-radius:14px;border:1px solid #ff9f40;background:rgba(40,22,8,.9);color:#ffd9a0;font:700 15px system-ui;display:none'; document.body.appendChild(b); }
  b.style.display = 'none'; if (!mk || mk.space !== 'out' || P.indoors) return;
  let best = null, bd = 45; for (const t of ftTargets()) { const d = Math.hypot(t.x - mk.x, t.z - mk.z); if (d < bd) { bd = d; best = t; } } if (!best) return;
  b.textContent = '🔥 Перейти: ' + best.name; b.style.display = 'block';
  b.onclick = () => { b.style.display = 'none';
    if (mobs.some(m => !m.dead && (m.state === 'chase' || m.state === 'charge' || m.state === 'alert') && Math.hypot(m.x - hero.position.x, m.z - hero.position.z) < 45)) return toast('Нельзя: рядом враги');
    if (typeof riding === 'function' && riding()) return toast('Слезь с байка'); if (carry) dropCarry(); if (bigMap) toggleMap();
    const ov = restOv(); ov.textContent = '🔥 ' + best.name; ov.style.opacity = '1'; if (typeof snd === 'function') snd('whoosh2', 0.7, 0.8);
    setTimeout(() => { placeHero(best.x, groundY(best.x, best.z) + 0.3, best.z, 0); DAY.t += DAY.len * 0.03; }, 700); setTimeout(() => { ov.style.opacity = '0'; }, 1300); };
}
// ================= ЧАСТИЦЫ: осколки при попадании и смерти =================
const PFX = { n: 420, i: 0, v: null, life: null, pts: null };
{ const n = PFX.n, pos = new Float32Array(n * 3).fill(-9999), col = new Float32Array(n * 3); const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  PFX.pts = new THREE.Points(g, new THREE.PointsMaterial({ size: 0.13, vertexColors: true, transparent: true, opacity: 0.95, depthWrite: false })); PFX.pts.frustumCulled = false; scene.add(PFX.pts); PFX.v = new Float32Array(n * 3); PFX.life = new Float32Array(n); }
const PFX_COL = { skel: [0.92, 0.9, 0.82], archer: [0.8, 0.88, 1], skel2: [1, 0.45, 0.35], toad: [0.45, 0.85, 0.3], ape: [0.8, 0.95, 1], ghost: [0.5, 1, 0.95], boss: [1, 0.6, 0.25] };
function burst(x, y, z, n, col, spd = 4, up = 3) { if (!FXQ) n = Math.ceil(n / 3); const pa = PFX.pts.geometry.attributes.position, ca = PFX.pts.geometry.attributes.color;
  for (let k = 0; k < n; k++) { const i = PFX.i; PFX.i = (PFX.i + 1) % PFX.n; pa.array.set([x, y, z], i * 3); const a = Math.random() * 6.28, s = spd * (0.3 + Math.random());
    PFX.v.set([Math.cos(a) * s, up * (0.4 + Math.random()), Math.sin(a) * s], i * 3); PFX.life[i] = 0.5 + Math.random() * 0.5; const j = 0.8 + Math.random() * 0.3; ca.array.set([col[0] * j, col[1] * j, col[2] * j], i * 3); }
  pa.needsUpdate = ca.needsUpdate = true; }
function updateFx(dt) { const a = PFX.pts.geometry.attributes.position.array; let any = false;
  for (let i = 0; i < PFX.n; i++) { if (PFX.life[i] <= 0) continue; any = true; PFX.life[i] -= dt; if (PFX.life[i] <= 0) { a[i * 3 + 1] = -9999; continue; }
    PFX.v[i * 3 + 1] -= 14 * dt; a[i * 3] += PFX.v[i * 3] * dt; a[i * 3 + 1] += PFX.v[i * 3 + 1] * dt; a[i * 3 + 2] += PFX.v[i * 3 + 2] * dt; }
  if (any) PFX.pts.geometry.attributes.position.needsUpdate = true; }
// ================= БЕСТИАРИЙ =================
const BEAST = [
  ['skel', '🐗', 'Swine-Men — свинолюди из тростника. Когда-то пели Закон вместе со всеми.', 'Ходят толпой. Бей мечом: пули их почти не берут.'],
  ['archer', '🏹', 'Satyr-Man — помесь козла и обезьяны. Бросает копья из-за спин.', 'Стоит позади стаи. Сближайся зигзагом.'],
  ['skel2', '🐺', 'Wolf-Men с мыса. Быстрые и умеют уклоняться.', 'Парируют серию меча — бей с паузой.'],
  ['toad', '🦊', 'Fox-Bear — ведьма-лисомедведь с дикого берега. Прыгает и плюётся.', 'Под обстрелом плюёт веером из трёх.'],
  ['ape', '🐂', 'Bull-Men у Fumaroles. Тот, кого Moreau не смог удержать.', 'Рычит перед рывком — уклоняйся вбок и бей в спину.'],
  ['leo', '🐆', 'Leopard-Man. Первым нарушил Закон: пил, лакая, и ел мясо.', 'Охотится ночью. Беги к огням ограды.'],
  ['hound', '🐕', 'Staghound — охотничьи собаки Moreau.', 'Теряют след в тростнике и в ручье.'],
  ['ghost', '👁', 'Одичавшие. Кто забыл Закон.', 'Быстрые, но хрупкие.'],
  ['boss', '🐾', 'The Puma. Над ней Moreau работал дольше всех.', 'Раны затягиваются. Без меха T-2.0 не победить.'],
];
function openBestiary() { const dp = $('diaryP'), K = STORY.kills || {};
  let h = '<h3>БЕСТИАРИЙ <button id="diaX">✕</button></h3>';
  for (const [tk, ic, lore, tip] of BEAST) { const T = MOBT[tk], n = K[tk] || 0;
    h += n ? `<div class="pg"><b>${ic} ${T.name} · убито ${n}</b>${lore}<br><span style="color:#f5d547">Совет ЭХО: ${tip}</span></div>` : `<div class="pg no"><b>${ic} ???</b>Убей, чтобы узнать больше</div>`; }
  dp.innerHTML = h; dp.classList.add('on'); $('diaX').onclick = () => dp.classList.remove('on'); }
// ================= СВЕТЛЯЧКИ ночью =================
const FLY = { n: 70, pts: null, ph: null, base: null, k: 0 };
{ const n = FLY.n, pos = new Float32Array(n * 3); FLY.ph = new Float32Array(n); FLY.base = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { FLY.ph[i] = Math.random() * 100; FLY.base.set([(Math.random() - 0.5) * 50, 0.5 + Math.random() * 2.2, (Math.random() - 0.5) * 50], i * 3); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  FLY.pts = new THREE.Points(g, new THREE.PointsMaterial({ color: 0xe6ff70, size: 4.6, sizeAttenuation: false, transparent: true, opacity: 0, depthWrite: false, fog: false, blending: THREE.AdditiveBlending })); FLY.pts.frustumCulled = false; scene.add(FLY.pts); }
function updateFlies(dt) {
  const p = hero.position, reg = P.indoors ? '' : (regionAt(p.x / S, p.z / S) || ''), want = FXQ > 0 && !P.indoors && isNight() && !/Снеж|Море/.test(reg) && (typeof WX === 'undefined' || WX.r < 0.3) ? 1 : 0;
  FLY.k += Math.max(-dt / 3, Math.min(dt / 3, want - FLY.k)); FLY.pts.visible = FLY.k > 0.01; if (!FLY.pts.visible) return;
  const a = FLY.pts.geometry.attributes.position.array, t = performance.now() / 1000;
  for (let i = 0; i < FLY.n; i++) { const b = i * 3; let bx = FLY.base[b], bz = FLY.base[b + 2];
    const md = v => ((v % 50) + 50) % 50 - 25, x = p.x + md(bx - p.x), z = p.z + md(bz - p.z); // светлячки стоят в мире (сетка 50 м), а не бегут за героем
    const ph = FLY.ph[i] + t; const fx = x + Math.sin(ph * 0.7) * 1.2, fz = z + Math.cos(ph * 0.53) * 1.2;
    a[b] = fx; a[b + 1] = groundY(fx, fz) + FLY.base[b + 1] + Math.sin(ph * 1.3) * 0.4; a[b + 2] = fz; }
  FLY.pts.geometry.attributes.position.needsUpdate = true; FLY.pts.material.opacity = FLY.k * (0.65 + Math.sin(t * 3) * 0.2); }
// ================= ДОСТИЖЕНИЯ =================
const ACH = [
  ['k1', '🗡', 'Первая кровь', 'Убей первого монстра', () => (P.kills || 0) >= 1, 20],
  ['k100', '☠', 'Чистильщик', 'Убей 100 монстров', () => (P.kills || 0) >= 100, 300],
  ['elite', '👑', 'Без вожака', 'Убей вожака логова', () => !!STORY.flags.eliteKill, 80],
  ['r4', '✦', 'Четыре реликвии', 'Собери все реликвии', () => relicN() >= 4, 250],
  ['pg', '📖', 'Летописец', 'Найди все страницы дневника', () => Object.keys(STORY.pages).length >= PAGES.length, 200],
  ['tr', '💰', 'Кладоискатель', 'Открой все сокровища', () => (P.treasures || 0) >= chests.length && chests.length > 0, 300],
  ['tok', '⭐', 'Пятеро вернулись', 'Отдай Лёхе все жетоны', () => !!STORY.flags.jetBoost, 150],
  ['cell', '🔋', 'Инженер', 'Собери 5 топливных ячеек', () => ((STORY.craft && STORY.craft.ok) || 0) >= 5, 150],
  ['bm', '🌕', 'Пережил кровавую луну', 'Дождись утра после кровавой луны', () => !!STORY.flags.bmSurv, 150],
  ['bike', '🏍', 'Дальнобой', 'Проедь на байке 5 км', () => items.some(it => it.kind === 'bike' && (it.odo || 0) >= 5000), 120],
  ['jet', '🚀', 'Пилот', 'Пролети на джетпаке 3 минуты', () => (STORY.jetT || 0) >= 180, 120],
  ['lvl', '⬆', 'Ветеран', 'Достигни 10 уровня', () => (P.lvl || 1) >= 10, 200],
  ['end', '🏁', 'Седьмой', 'Пройди сюжет', () => !!STORY.ending, 500]];
let achT = 0;
function updateAch(dt) {
  if (P.jetting) STORY.jetT = (STORY.jetT || 0) + dt;
  const bmNow = bloodMoon(); if (updateAch.bm && !bmNow && !isNight() && P.hp > 0) STORY.flags.bmSurv = 1; updateAch.bm = bmNow;
  achT -= dt; if (achT > 0 || CUT.on) return; achT = 1; const A = STORY.ach || (STORY.ach = {});
  for (const [id, ic, name, , ok, coins] of ACH) if (!A[id] && ok()) { A[id] = 1; addCoins(coins); toast(`🏆 Достижение: ${ic} ${name} (+${coins} 🪙)`); if (typeof snd === 'function') snd('bell', 0.6, 1.2); break; }
}
function openAch() { const dp = $('diaryP'), A = STORY.ach || {}; let h = `<h3>ДОСТИЖЕНИЯ ${Object.keys(A).length}/${ACH.length} <button id="diaX">✕</button></h3>`;
  for (const [id, ic, name, desc, , coins] of ACH) h += `<div class="pg${A[id] ? '' : ' no'}"><b>${A[id] ? '🏆' : '🔒'} ${ic} ${name} · ${coins} 🪙</b>${desc}</div>`;
  dp.innerHTML = h; dp.classList.add('on'); $('diaX').onclick = () => dp.classList.remove('on'); }
// ================= ПТИЦЫ днём: стайки кружат над островом =================
const BIRDS = [];
{ const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.BufferAttribute(new Float32Array([0, 0, 0.25, -0.9, 0.12, -0.2, 0, 0, -0.25, 0, 0, 0.25, 0.9, 0.12, -0.2, 0, 0, -0.25]), 3)); geo.computeVertexNormals();
  const mat = new THREE.MeshBasicMaterial({ color: 0x1c2026, side: THREE.DoubleSide, transparent: true, opacity: 1 });
  for (let f = 0; f < 4; f++) { const fl = { cx: (Math.random() - 0.5) * 900, cz: (Math.random() - 0.5) * 900, r: 40 + Math.random() * 60, h: 32 + Math.random() * 30, a: Math.random() * 6.28, w: (0.12 + Math.random() * 0.1) * (Math.random() < 0.5 ? 1 : -1), b: [] };
    for (let i = 0; i < 5 + (f % 3); i++) { const m = new THREE.Mesh(geo, mat); m.scale.setScalar(2 + Math.random() * 0.8); m.userData = { o: [(Math.random() - 0.5) * 16, (Math.random() - 0.5) * 4, (Math.random() - 0.5) * 16], ph: Math.random() * 6 }; scene.add(m); fl.b.push(m); }
    BIRDS.push(fl); } }
function updateBirds(dt) { const day = !isNight() && !P.indoors && FXQ > 0, t = performance.now() / 1000;
  for (const fl of BIRDS) { fl.a += fl.w * dt; if (Math.random() < dt * 0.02) { fl.cx += (Math.random() - 0.5) * 200; fl.cx = Math.max(-500, Math.min(500, fl.cx)); }
    const x = fl.cx + Math.cos(fl.a) * fl.r, z = fl.cz + Math.sin(fl.a) * fl.r, y = Math.max(groundY(fl.cx, fl.cz), groundY(x, z)) + fl.h, dir = fl.a + (fl.w > 0 ? Math.PI / 2 : -Math.PI / 2);
    for (const m of fl.b) { m.visible = day; if (!day) continue; const o = m.userData.o; m.position.set(x + o[0], y + o[1] + Math.sin(t * 1.3 + m.userData.ph) * 0.6, z + o[2]); m.rotation.set(0, -dir + Math.PI / 2, 0);
      const fp = Math.sin(t * 9 + m.userData.ph * 3); m.scale.y = m.scale.x * (0.3 + Math.abs(fp) * 1.2); } } }
// ================= КАЧЕСТВО ЭФФЕКТОВ (для слабых телефонов) =================
let FXQ = 1; try { const v = localStorage.getItem('island_fx'); if (v !== null) FXQ = +v; } catch (e) {}
{ const sf = $('sFull'); if (sf) { const row = document.createElement('div'); row.className = 'row'; row.innerHTML = '<label>Эффекты</label><select id="sFx" style="background:rgba(255,255,255,.08);color:#fff;border:1px solid rgba(255,255,255,.15);border-radius:8px;padding:4px 8px"><option value="1">Полные</option><option value="0">Лёгкие (быстрее)</option></select>'; sf.parentNode.insertBefore(row, sf);
  const s = $('sFx'); s.value = String(FXQ); s.onchange = () => { FXQ = +s.value; try { localStorage.setItem('island_fx', String(FXQ)); } catch (e) {} toast(FXQ ? 'Эффекты: полные' : 'Эффекты: лёгкие — без капель дождя, птиц и светлячков'); }; } }
// ================= ВЕРСТАК: меню рецептов, металлолом =================
WKG.scrap = 0.3; NAMES.scrap = '⚙ Металлолом';
{ const g = new THREE.Group(), m1 = new THREE.MeshLambertMaterial({ color: 0x8a9096 }), m2 = new THREE.MeshLambertMaterial({ color: 0x6b4a2e });
  const a = new THREE.Mesh(new THREE.BoxGeometry(0.26, 0.08, 0.16), m1); a.position.y = 0.05; a.rotation.y = 0.4; g.add(a); const b = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.22, 8), m2); b.rotation.z = Math.PI / 2; b.position.set(0.05, 0.12, 0.04); g.add(b);
  const c = new THREE.Mesh(new THREE.TorusGeometry(0.07, 0.025, 6, 10), m1); c.position.set(-0.08, 0.12, -0.04); c.rotation.x = 1.2; g.add(c); itemProto.scrap = g; }
const RECIPES = [
  { id: 'cell', ic: '🔋', name: 'Топливная ячейка', need: { crystal: 3, resin: 1 }, out: 'cell', note: () => `+6 💎 в джетпак · шанс ${Math.round(cellChance() * 100 - 4)}%` },
  { id: 'magak', ic: '▮', name: 'Магазин АК (30)', need: { scrap: 3 }, out: 'magak' },
  { id: 'magp', ic: '▮', name: 'Магазин G17 (17)', need: { scrap: 2 }, out: 'magp' },
  { id: 'arrows', ic: '➶', name: 'Колчан стрел (12)', need: { scrap: 1, resin: 1 }, out: 'arrows' },
  { id: 'heal', ic: '🩹', name: 'Аптечка +40 ХП', need: { resin: 2 }, out: 'heal' }];
const RES_IC = { crystal: '💎', resin: '🟠', scrap: '⚙' };
function openBench() { const dp = $('diaryP'); const have = k => invCount(k);
  let h = `<h3>ВЕРСТАК МАТВЕЯ <button id="diaX">✕</button></h3><div class="rl"><span>Есть: 💎 ${have('crystal')} · 🟠 ${have('resin')} · ⚙ ${have('scrap')}</span></div>`;
  for (const r of RECIPES) { const ok = Object.entries(r.need).every(([k, n]) => have(k) >= n), need = Object.entries(r.need).map(([k, n]) => `${n} ${RES_IC[k]}`).join(' + ');
    h += `<div class="pg${ok ? '' : ' no'}" data-r="${r.id}"><b>${r.ic} ${r.name} ${ok ? '▶ Собрать' : ''}</b>${need}${r.note ? ' · ' + r.note() : ''}</div>`; }
  h += '<div class="pg no"><b>Где брать</b>⚙ металлолом падает с монстров (больше с рыцарей и громил), 🟠 смола светится по острову и падает с призраков</div>';
  dp.innerHTML = h; dp.classList.add('on'); $('diaX').onclick = () => dp.classList.remove('on');
  dp.querySelectorAll('.pg[data-r]').forEach(el => el.onclick = () => benchCraft(RECIPES.find(r => r.id === el.dataset.r))); }
function benchCraft(r) { if (!r) return; if (!Object.entries(r.need).every(([k, n]) => invCount(k) >= n)) return toast('Не хватает материалов');
  if (r.id === 'cell') { $('diaryP').classList.remove('on'); return craftCell(); }
  for (const [k, n] of Object.entries(r.need)) invTake(k, n); if (!invGive(r.out)) { const p = hero.position; mkItem(r.out, p.x + 0.6, p.y, p.z, 0, P.indoors); }
  if (typeof snd === 'function') { snd('metalclick', 0.7); setTimeout(() => snd(r.id.startsWith('mag') ? 'reload_ak' : 'leather', 0.6), 250); } toast(`Собрано: ${NAMES[r.out]}`); openBench(); }
// ================= ПОДЗЕМЕЛЬЕ «КРИПТА ПОД СТАРЫМ ЗАМКОМ» =================
// комнаты вдоль оси x: зал входа → коридор с шипами → зал рычагов (ворота) → коридор с огнём → арена Хранителя
MOBT.warden = Object.assign({}, MOBT.skel2, { name: 'Хранитель крипты', hp: 900, dmg: 26, spd: 5.4, lvl: 6, aggro: 40, tint: [0.62, 0.42, 1.0], h: 3.6, r: 0.9 });
const CRYPT = { x: -980, z: -1320, H: 5, built: false, g: null, meshes: [], lev: [0, 0, 0], target: [1, 0, 1], gateOpen: false, arenaShut: false, cleared: false, spikes: [], fires: [], hurtCd: 0, camp: null, lamps: [], chest: null, ent: null };
const CR = { R1: [0, 14, -7, 7], C1: [13, 45, -2.5, 2.5], R2: [44, 62, -9, 9], C2: [61, 91, -2.5, 2.5], R3: [90, 118, -12, 12] };
const crW = (lx, lz) => [CRYPT.x + lx, CRYPT.z + lz];
function cryptRects() { const r = [CR.R1, CR.C1, CR.R2]; if (CRYPT.gateOpen && !CRYPT.arenaShut) r.push(CR.C2); if (CRYPT.gateOpen && CRYPT.arenaShut && CRYPT.cleared) r.push(CR.C2); r.push(CR.R3); return r; }
function buildCrypt() {
  if (CRYPT.built) return; CRYPT.built = true;
  const G = new THREE.Group(); G.visible = false; scene.add(G); CRYPT.g = G; ind.crypt = G; const Y = IN_Y, H = CRYPT.H;
  const stone = cvTex(256, 256, (x, w, h) => { noiseFill(x, w, h, '#4a4640', 900, 0.09); x.strokeStyle = 'rgba(0,0,0,.45)'; x.lineWidth = 3; for (let r = 0; r < 8; r++) { const y = r * 32; x.beginPath(); x.moveTo(0, y); x.lineTo(w, y); x.stroke(); for (let c = 0; c < 5; c++) { const xx = c * 64 + (r % 2) * 32; x.beginPath(); x.moveTo(xx, y); x.lineTo(xx, y + 32); x.stroke(); } } }, true);
  const tile = cvTex(256, 256, (x, w, h) => { noiseFill(x, w, h, '#37332e', 700, 0.1); x.strokeStyle = 'rgba(0,0,0,.55)'; x.lineWidth = 4; for (let i = 0; i <= 4; i++) { x.beginPath(); x.moveTo(i * 64, 0); x.lineTo(i * 64, h); x.stroke(); x.beginPath(); x.moveTo(0, i * 64); x.lineTo(w, i * 64); x.stroke(); } }, true);
  // текстуры пользователя (мох-камень, плитка, тёмная скала, ржавчина); пока грузятся — процедурные
  const TX = {}; const rock = cvTex(64, 64, (x, w, h) => noiseFill(x, w, h, '#2a2724', 200, 0.12), true), rust = cvTex(64, 64, (x, w, h) => noiseFill(x, w, h, '#7a3e1c', 200, 0.15), true);
  for (const [k, f, fb] of [['wall', 'cr_wall.jpg', stone], ['floor', 'cr_floor.jpg', tile], ['ceil', 'cr_ceil.jpg', rock], ['rust', 'cr_rust.jpg', rust]]) { const e = TX[k] = { fb, im: null, list: [] };
    fetch(f).then(r => r.blob()).then(b => { const im = new Image(); im.src = URL.createObjectURL(b); return im.decode().then(() => im); }).then(im => { e.im = im; for (const t of e.list) { t.image = im; t.needsUpdate = true; } }).catch(er => console.warn('текстура крипты', f, er)); }
  const rep = (k, a, b, mir = false) => { const e = TX[k], c = e.fb.clone(); if (e.im) c.image = e.im; c.needsUpdate = true; c.wrapS = c.wrapT = mir ? THREE.MirroredRepeatWrapping : THREE.RepeatWrapping; c.repeat.set(a, b); c.anisotropy = 4; e.list.push(c); return c; };
  const wallM = new THREE.MeshLambertMaterial({ map: rep('wall', 1, 1.5) }), floorM = new THREE.MeshLambertMaterial({ map: rep('floor', 1, 1, false) }), ceilM = new THREE.MeshLambertMaterial({ map: rep('ceil', 1, 1), color: 0x9a948c }), ironM = new THREE.MeshLambertMaterial({ map: rep('rust', 1, 1), color: 0xb8a8a0 });
  const rockM = new THREE.MeshLambertMaterial({ map: rep('ceil', 1, 2.5), color: 0xb0aaa2 });
  const box = (w, h, d, mat, x, y, z, solid = true) => { const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat); m.position.set(x, y, z); G.add(m); if (solid) CRYPT.meshes.push(m); return m; };
  const room = (r, open) => { const [x0, x1, z0, z1] = r, cx = CRYPT.x + (x0 + x1) / 2, cz = CRYPT.z + (z0 + z1) / 2, w = x1 - x0, d = z1 - z0;
    const fl = new THREE.Mesh(new THREE.PlaneGeometry(w, d), new THREE.MeshLambertMaterial({ map: rep('floor', w / 4, d / 4, false) })); fl.rotation.x = -Math.PI / 2; fl.position.set(cx, Y + 0.01, cz); G.add(fl);
    const ce = new THREE.Mesh(new THREE.PlaneGeometry(w, d), new THREE.MeshLambertMaterial({ map: rep('ceil', w / 6, d / 6), color: 0x9a948c })); ce.rotation.x = Math.PI / 2; ce.position.set(cx, Y + H, cz); G.add(ce);
    const wm = (len) => new THREE.MeshLambertMaterial({ map: rep('wall', len / 3, H / 2) });
    if (!open.n) box(w, H, 0.6, wm(w), cx, Y + H / 2, CRYPT.z + z1 + 0.3); if (!open.s) box(w, H, 0.6, wm(w), cx, Y + H / 2, CRYPT.z + z0 - 0.3);
    for (const side of ['w', 'e']) { const xw = CRYPT.x + (side === 'w' ? x0 - 0.3 : x1 + 0.3); if (open[side]) { const seg = (d - 5) / 2; box(0.6, H, seg, wm(seg), xw, Y + H / 2, CRYPT.z + z0 + seg / 2); box(0.6, H, seg, wm(seg), xw, Y + H / 2, CRYPT.z + z1 - seg / 2); box(0.6, H - 3.6, 5, wm(5), xw, Y + 3.6 + (H - 3.6) / 2, CRYPT.z + (z0 + z1) / 2); } else if (open[side] !== null) box(0.6, H, d, wm(d), xw, Y + H / 2, CRYPT.z + (z0 + z1) / 2); } };
  room(CR.R1, { e: 1 }); room(CR.R2, { w: 1, e: 1 }); room(CR.R3, { w: 1 });
  room([14, 44, -2.5, 2.5], { w: null, e: null }); room([62, 90, -2.5, 2.5], { w: null, e: null });
  // ступени входа и колонны
  for (let i = 0; i < 4; i++) box(0.7, 0.3 * (4 - i), 4, floorM, CRYPT.x + 0.35 + i * 0.7, Y + 0.15 * (4 - i), CRYPT.z, false); // ступени вниз от входа
  for (const [lx, lz] of [[4, -5], [10, -5], [4, 5], [10, 5], [96, -8], [96, 8], [104, -8], [104, 8], [112, -8], [112, 8]]) { const [x, z] = crW(lx, lz); const c = new THREE.Mesh(new THREE.CylinderGeometry(0.55, 0.65, H, 10), rockM); c.position.set(x, Y + H / 2, z); G.add(c); CRYPT.meshes.push(c); }
  // факелы: огонь + немного света
  CRYPT.torches = []; for (const [lx, lz, light] of [[7, -6.6, 1], [7, 6.6, 0], [30, -2.1, 1], [53, -8.6, 1], [53, 8.6, 0], [76, -2.1, 1], [100, -11.6, 1], [108, 11.6, 1]]) { const [x, z] = crW(lx, lz);
    box(0.12, 0.6, 0.12, ironM, x, Y + 2.4, z, false); const f = new THREE.Mesh(new THREE.ConeGeometry(0.16, 0.45, 7), new THREE.MeshBasicMaterial({ color: 0xffa030 })); f.position.set(x, Y + 2.9, z); G.add(f);
    let L = null; if (light) { L = new THREE.PointLight(0xff9a40, 1.1, 18, 2); L.position.set(x, Y + 3.1, z + (lz < 0 ? 0.6 : -0.6)); G.add(L); } CRYPT.torches.push({ f, L }); }
  const amb = new THREE.AmbientLight(0x6070a0, 0.26); G.add(amb);
  // шипы в первом коридоре
  const spM = new THREE.MeshLambertMaterial({ map: rep('rust', 0.3, 1), color: 0xd8c8c0 }), plM = new THREE.MeshLambertMaterial({ map: rep('rust', 1.5, 1.5), color: 0x4a403a });
  [20, 26, 32, 38].forEach((lx, i) => { const [x, z] = crW(lx, 0); box(3.6, 0.04, 4.6, plM, x, Y + 0.03, z, false); const sp = new THREE.Group(); for (let a = 0; a < 5; a++) for (let b = 0; b < 4; b++) { const c = new THREE.Mesh(new THREE.ConeGeometry(0.12, 0.9, 5), spM); c.position.set(-1.4 + a * 0.7, 0.45, -1.6 + b * 1.05); sp.add(c); } sp.position.set(x, Y - 0.9, z); G.add(sp); CRYPT.spikes.push({ lx, g: sp, ph: i * 0.7, up: false }); });
  // рычаги, лампы-подсказки над воротами, ворота
  CRYPT.levers = []; [48, 53, 58].forEach((lx, i) => { const [x, z] = crW(lx, 8.4); box(0.6, 0.8, 0.3, ironM, x, Y + 1.2, z, false); const piv = new THREE.Group(); piv.position.set(x, Y + 1.2, z - 0.2); const h = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.9, 6), new THREE.MeshLambertMaterial({ color: 0x7a5530 })); h.position.y = 0.4; piv.add(h); const k = new THREE.Mesh(new THREE.SphereGeometry(0.1, 8, 6), new THREE.MeshLambertMaterial({ color: 0xaa2222 })); k.position.y = 0.85; piv.add(k); piv.rotation.x = 0.6; G.add(piv); CRYPT.levers.push(piv);
    act(x, z - 1.2, Y, `Рычаг ${i + 1}`, () => P.indoors === 'crypt' && !CRYPT.gateOpen, () => pullLever(i), 1.6); });
  for (let i = 0; i < 3; i++) { const [x, z] = crW(61.6, -1.6 + i * 1.6); const sym = new THREE.Mesh(new THREE.CircleGeometry(0.32, 16), new THREE.MeshBasicMaterial({ color: CRYPT.target[i] ? 0x47ff9a : 0x202326 })); sym.position.set(x - 0.02, Y + 4.4, z); sym.rotation.y = -Math.PI / 2; G.add(sym);
    const lamp = new THREE.Mesh(new THREE.SphereGeometry(0.22, 10, 8), new THREE.MeshBasicMaterial({ color: 0x202326 })); lamp.position.set(x - 0.1, Y + 3.8, z); G.add(lamp); CRYPT.lamps.push(lamp); }
  { const [x, z] = crW(62, 0); const gate = new THREE.Group(); for (let i = 0; i < 7; i++) { const b = new THREE.Mesh(new THREE.BoxGeometry(0.12, 3.6, 0.12), ironM); b.position.set(0, 1.8, -2.1 + i * 0.7); gate.add(b); } for (const yy of [0.8, 2.0, 3.2]) { const b = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.12, 4.9), ironM); b.position.y = yy; gate.add(b); } gate.position.set(x, Y, z); G.add(gate); CRYPT.gate = gate;
    const [x2, z2] = crW(90, 0); const g2 = gate.clone(); g2.position.set(x2, Y + 3.7, z2); G.add(g2); CRYPT.gate2 = g2;
    const inv = new THREE.MeshBasicMaterial({ visible: false }); CRYPT.col1 = new THREE.Mesh(new THREE.BoxGeometry(0.3, CRYPT.H, 5), inv); CRYPT.col1.position.set(x, Y + CRYPT.H / 2, z); G.add(CRYPT.col1); CRYPT.col2 = CRYPT.col1.clone(); CRYPT.col2.position.x = x2; G.add(CRYPT.col2); }
  // огненные решётки во втором коридоре
  [68, 75, 82].forEach((lx, i) => { const [x, z] = crW(lx, 0); box(3, 0.05, 4.6, ironM, x, Y + 0.03, z, false); const fl = new THREE.Group(); for (let a = 0; a < 6; a++) { const c = new THREE.Mesh(new THREE.ConeGeometry(0.35, 2.2, 7), new THREE.MeshBasicMaterial({ color: a % 2 ? 0xff7a1a : 0xffc640, transparent: true, opacity: 0.85 })); c.position.set(-1 + (a % 3), 1.1, a < 3 ? -1 : 1); fl.add(c); } fl.position.set(x, Y, z); fl.visible = false; G.add(fl); const L = new THREE.PointLight(0xff7020, 0, 10, 2); L.position.set(x, Y + 1.5, z); G.add(L); CRYPT.fires.push({ lx, g: fl, L, ph: i * 1.0, on: false }); });
  // саркофаг-награда в арене
  { const [x, z] = crW(114, 0); const s = new THREE.Group(); const b = new THREE.Mesh(new THREE.BoxGeometry(1.4, 1.0, 2.6), rockM); b.position.y = 0.5; s.add(b); const lid = new THREE.Mesh(new THREE.BoxGeometry(1.5, 0.2, 2.7), new THREE.MeshLambertMaterial({ map: rep('ceil', 1, 1), color: 0xc8beb4 })); lid.position.y = 1.1; s.add(lid); s.position.set(x, Y, z); G.add(s); CRYPT.sarc = { s, lid };
    const glow = new THREE.PointLight(0x9a6bff, 0, 8, 2); glow.position.set(x, Y + 2, z); G.add(glow); CRYPT.sarcL = glow;
    act(x - 1.6, z, Y, 'Открыть саркофаг', () => P.indoors === 'crypt' && CRYPT.cleared && !STORY.flags.crypt, openSarc, 1.8); }
  { const [x, z] = crW(2.5, 0); act(x, z, Y, 'Подняться наверх', () => P.indoors === 'crypt', leaveCrypt, 1.8); const [x2, z2] = crW(116, -9); act(x2, z2, Y, 'Подняться наверх', () => P.indoors === 'crypt' && STORY.flags.crypt, leaveCrypt, 1.8); }
  // стража арены
  const c = { x: crW(104, 0)[0], z: crW(104, 0)[1], lvl: [5, 6], mix: ['warden', 'skel2', 'skel', 'archer'], type: 'skel', n: 4, noRespawn: true, mobs: [], crypt: true, name: 'Крипта' }; CRYPT.camp = c;
  for (let i = 0; i < c.n; i++) { const m = mkMob(c, i); if (!m) continue; const [x, z] = crW(i === 0 ? 110 : 100 + (i % 2) * 4, i === 0 ? 0 : (i - 2) * 6); m.x = x; m.z = z; m.home = [x, z]; m.fy = IN_Y; m.crypt = true; m.g.position.set(x, IN_Y, z); if (i === 0) { m.hpMax = Math.round(m.hpMax * 1.6); m.hp = m.hpMax; m.g.scale.setScalar(1.15); m.warden = true; } mobs.push(m); c.mobs.push(m); }
  if (STORY.flags.crypt) { CRYPT.gateOpen = CRYPT.arenaShut = CRYPT.cleared = true; for (const m of c.mobs) { m.dead = true; m.deadT = 99; m.g.visible = false; m.bar.sp.visible = false; } CRYPT.sarc.lid.position.x = 1.1; CRYPT.sarc.lid.rotation.z = 0.4; CRYPT.lev = CRYPT.target.slice(); }

}
function buildCryptEntrance() {
  const cx = Castle[0] * S, cz = Castle[1] * S; let best = null;
  for (let r = 34; r < 70 && !best; r += 4) for (let a = 0; a < 6.28; a += 0.35) { const x = cx + Math.cos(a + 3.6) * r, z = cz + Math.sin(a + 3.6) * r; if (landAt(x, z) && Math.abs(groundY(x + 3, z) - groundY(x - 3, z)) < 1.2 && Math.abs(groundY(x, z + 3) - groundY(x, z - 3)) < 1.2) { best = [x, z, a + 3.6]; break; } }
  if (!best) best = [cx + 40, cz, 0]; const [x, z, a] = best, y = groundY(x, z), g = new THREE.Group(); g.position.set(x, y, z); g.rotation.y = -a + Math.PI / 2; scene.add(g);
  const st = new THREE.MeshLambertMaterial({ color: 0x9a948a }), dk = new THREE.MeshBasicMaterial({ color: 0x050505 });
  new THREE.TextureLoader().load('cr_wall.jpg', t => { t.wrapS = t.wrapT = THREE.MirroredRepeatWrapping; st.map = t; st.needsUpdate = true; });
  for (const sx of [-1.8, 1.8]) { const p = new THREE.Mesh(new THREE.BoxGeometry(0.9, 4.2, 0.9), st); p.position.set(sx, 2.1, 0); g.add(p); }
  const top = new THREE.Mesh(new THREE.BoxGeometry(4.8, 0.8, 1.1), st); top.position.y = 4.4; g.add(top); const hole = new THREE.Mesh(new THREE.PlaneGeometry(2.7, 3.6), dk); hole.position.set(0, 1.8, -0.1); g.add(hole);
  const skull = new THREE.Mesh(new THREE.SphereGeometry(0.32, 10, 8), new THREE.MeshLambertMaterial({ color: 0xd8d0c0 })); skull.position.set(0, 4.9, 0.4); g.add(skull);
  const tl = new THREE.PointLight(0x9a6bff, 0.9, 14, 2); tl.position.set(0, 3, 1.5); g.add(tl);
  CRYPT.ent = { x, z, g }; const fx = x + Math.sin(g.rotation.y) * 2.2, fz = z + Math.cos(g.rotation.y) * 2.2; CRYPT.ent.front = [fx, fz];
  act(fx, fz, groundY(fx, fz), 'Спуститься в крипту', () => !P.indoors && !CUT.on, goCrypt, 2.6);
}
function goCrypt() { buildCrypt(); if (STORY.flags.crypt) { CRYPT.gateOpen = true; CRYPT.cleared = true; } setInside('crypt'); showInside('crypt'); const [x, z] = crW(4, 0); placeHero(x, IN_Y, z, Math.PI / 2); camYaw = -Math.PI / 2; if (typeof snd === 'function') snd('door_o', 0.7, 0.7);
  for (const m of CRYPT.camp.mobs) if (!m.dead) { m.g.visible = true; }
  toast('Крипта под старым замком'); if (typeof sayOnce === 'function') sayOnce('crypt1', 'eho', 'Крипта. Матвей писал: «Под замком спит тот, кто держит печать». Смотри под ноги — тут всё строили, чтобы убивать незваных.'); }
function leaveCrypt() { setInside(null); showInside(null); const [x, z] = CRYPT.ent.front; placeHero(x, groundY(x, z) + 0.3, z, 0); for (const m of mobs) if (!m.crypt && !m.dead) m.g.visible = true; }
function pullLever(i) { const tg = [[0, 1], [0, 1, 2], [1, 2]][i]; for (const k of tg) CRYPT.lev[k] ^= 1; CRYPT.levers[i].rotation.x = -CRYPT.levers[i].rotation.x; if (typeof snd === 'function') snd('switch', 0.8, 0.8);
  CRYPT.lamps.forEach((l, k) => l.material.color.setHex(CRYPT.lev[k] ? 0x47ff9a : 0x202326));
  if (CRYPT.lev.every((v, k) => v === CRYPT.target[k])) { CRYPT.gateOpen = true; if (typeof snd === 'function') { snd('creak', 0.8, 0.6); snd('boom', 0.3, 0.6); } toast('Ворота поднимаются!'); if (typeof say === 'function') say('eho', 'Сошлось. Значки над воротами — это и был ответ. Дальше жарко, огонь бьёт по очереди.'); }
  else if (!STORY.seen.lev1) { STORY.seen.lev1 = 1; say('eho', 'Каждый рычаг переключает не одну лампу, а соседние тоже. Добейся, чтобы лампы горели как значки над воротами.'); } }
function openSarc() { STORY.flags.crypt = 1; CRYPT.sarcL.intensity = 2.5; CRYPT.sarc.lid.position.x = 1.1; CRYPT.sarc.lid.rotation.z = 0.4; if (typeof snd === 'function') { snd('creak', 0.9, 0.5); snd('bell', 0.6, 0.8); }
  STORY.flags.armor = 1; addCoins(300); for (let i = 0; i < 4; i++) invGive('scrap'); P.hpMax += 20; P.hp = P.hpMax; updateQuestUI();
  toast('Сердце крипты! Броня костюма −15% урона, +20 макс. ХП, +300 🪙');
  if (typeof say === 'function') { say('eho', 'Сердце крипты. Печать на цитадели держалась на нём. Теперь Страж уязвим — и я подтянула броню костюма.'); say('matvey', 'Если ты это читаешь — значит, прошёл крипту. Я не прошёл. Не повторяй моих ошибок наверху.'); } }
function cryptPhys(p, ox, oz) { const R = cryptRects(), m = 0.45, inR = (r, x, z) => x >= CRYPT.x + r[0] + m && x <= CRYPT.x + r[1] - m && z >= CRYPT.z + r[2] + m && z <= CRYPT.z + r[3] - m;
  if (R.some(r => inR(r, p.x, p.z))) return; let r0 = R.find(r => inR(r, ox, oz)) || R.reduce((b, r) => { const d = Math.hypot(ox - (CRYPT.x + (r[0] + r[1]) / 2), oz - (CRYPT.z + (r[2] + r[3]) / 2)); return !b || d < b[1] ? [r, d] : b; }, null)[0];
  if (R.some(r => inR(r, p.x, oz))) { p.z = oz; return; } if (R.some(r => inR(r, ox, p.z))) { p.x = ox; return; }
  p.x = Math.max(CRYPT.x + r0[0] + m, Math.min(CRYPT.x + r0[1] - m, p.x)); p.z = Math.max(CRYPT.z + r0[2] + m, Math.min(CRYPT.z + r0[3] - m, p.z)); }
function updateCrypt(dt) {
  if (true) return; // крипта под замком: замка больше нет
  if (!CRYPT.ent && mobs.length > 20) buildCryptEntrance(); if (!CRYPT.built) return;
  for (const m of CRYPT.camp.mobs) if (!m.dead) { const r = CR.R3, mm = m.T.r + 0.3; m.x = Math.max(CRYPT.x + r[0] + mm, Math.min(CRYPT.x + r[1] - mm, m.x)); m.z = Math.max(CRYPT.z + r[2] + mm, Math.min(CRYPT.z + r[3] - mm, m.z)); m.g.position.x = m.x; m.g.position.z = m.z; }
  if (QUEST.step === 5 && !STORY.flags.crypt && !CUT.on && typeof sayOnce === 'function') sayOnce('cryptHint', 'eho', 'Стоп. Цитадель под печатью — Страж неуязвим, пока она цела. В дневнике Матвея: «печать держит сердце под старым замком». Ищи вход в крипту у замка, я отметила его.');
  if (P.indoors !== 'crypt') return; const p = hero.position, lx = p.x - CRYPT.x, lz = p.z - CRYPT.z, t = performance.now() / 1000;
  CRYPT.hurtCd -= dt; for (const tc of CRYPT.torches) { tc.f.scale.y = 0.85 + Math.sin(t * 11 + tc.f.position.x) * 0.2; if (tc.L) tc.L.intensity = 1.0 + Math.sin(t * 13 + tc.f.position.z) * 0.15; }
  for (const s of CRYPT.spikes) { const ph = (t + s.ph) % 2.8, up = ph < 1.1; if (up !== s.up) { s.up = up; if (up && Math.abs(lx - s.lx) < 12 && typeof snd === 'function') snd('imp_metal', 0.5, 1.4); } s.g.position.y += ((up ? IN_Y : IN_Y - 0.9) - s.g.position.y) * Math.min(1, dt * (up ? 25 : 5));
    if (up && Math.abs(lx - s.lx) < 1.8 && Math.abs(lz) < 2.3 && CRYPT.hurtCd <= 0 && P.hp > 0) { CRYPT.hurtCd = 0.8; hurt(18, 'шипы'); } }
  for (const f of CRYPT.fires) { const ph = (t + f.ph) % 3, on = ph < 1.5; if (on !== f.on) { f.on = on; f.g.visible = on; if (on && Math.abs(lx - f.lx) < 14 && typeof snd === 'function') snd('whoosh2', 0.6, 0.6); } f.L.intensity = on ? 1.6 + Math.random() * 0.4 : 0; if (on) f.g.children.forEach((c, i) => c.scale.y = 0.8 + Math.random() * 0.5);
    if (on && Math.abs(lx - f.lx) < 1.6 && Math.abs(lz) < 2.3 && CRYPT.hurtCd <= 0 && P.hp > 0) { CRYPT.hurtCd = 0.8; hurt(22, 'огонь'); } }
  CRYPT.gate.position.y += ((CRYPT.gateOpen ? IN_Y + 3.7 : IN_Y) - CRYPT.gate.position.y) * Math.min(1, dt * 1.5);
  for (const [c, on] of [[CRYPT.col1, !CRYPT.gateOpen], [CRYPT.col2, CRYPT.arenaShut && !CRYPT.cleared]]) { const i = CRYPT.meshes.indexOf(c); if (on && i < 0) CRYPT.meshes.push(c); else if (!on && i >= 0) CRYPT.meshes.splice(i, 1); } // камера не заглядывает за закрытые решётки
  if (!CRYPT.arenaShut && lx > 92.5) { CRYPT.arenaShut = true; if (typeof snd === 'function') snd('boom', 0.5, 0.5); toast('Решётка упала за спиной!'); for (const m of CRYPT.camp.mobs) if (!m.dead) { m.state = 'chase'; m.aggroT = 30; } if (typeof sayOnce === 'function') sayOnce('warden', 'boss', 'КТО ПОТРЕВОЖИЛ ПЕЧАТЬ?'); }
  CRYPT.gate2.position.y += ((CRYPT.arenaShut && !CRYPT.cleared ? IN_Y : IN_Y + 3.7) - CRYPT.gate2.position.y) * Math.min(1, dt * 3);
  if (!CRYPT.cleared && CRYPT.camp.mobs.length && CRYPT.camp.mobs.every(m => m.dead)) { CRYPT.cleared = true; toast('Хранитель повержен. Саркофаг открыт'); CRYPT.sarcL.intensity = 1.2; if (typeof snd === 'function') snd('bell', 0.6, 0.7); }
  if (CRYPT.cleared && !STORY.flags.crypt) CRYPT.sarcL.intensity = 1 + Math.sin(t * 3) * 0.4;
}
function drawCryptMap(cw, dpr) { const g = mctx, p = hero.position; let cx, cz, kk; if (bigMap) { cx = CRYPT.x + 59; cz = CRYPT.z; kk = cw / 126; } else { cx = p.x; cz = p.z; kk = cw / 60; }
  const tx = x => cw / 2 + (x - cx) * kk, ty = z => cw / 2 + (z - cz) * kk; g.fillStyle = '#3a352f';
  for (const r of Object.values(CR)) g.fillRect(tx(CRYPT.x + r[0]), ty(CRYPT.z + r[2]), (r[1] - r[0]) * kk, (r[3] - r[2]) * kk);
  g.fillStyle = 'rgba(255,90,60,.6)'; for (const s of CRYPT.spikes) g.fillRect(tx(CRYPT.x + s.lx - 1.8), ty(CRYPT.z - 2.3), 3.6 * kk, 4.6 * kk); for (const f of CRYPT.fires) g.fillRect(tx(CRYPT.x + f.lx - 1.5), ty(CRYPT.z - 2.3), 3 * kk, 4.6 * kk);
  for (const m of CRYPT.camp.mobs) if (!m.dead) { g.fillStyle = m.warden ? '#b07bff' : '#ff4d5e'; g.beginPath(); g.arc(tx(m.x), ty(m.z), (m.warden ? 4 : 2.6) * dpr, 0, 7); g.fill(); }
  if (bigMap) { g.fillStyle = '#e8e2d6'; g.font = `700 ${Math.round(10 * dpr)}px system-ui`; g.textAlign = 'center'; g.fillText('Вход', tx(CRYPT.x + 7), ty(CRYPT.z - 8)); g.fillText('Рычаги', tx(CRYPT.x + 53), ty(CRYPT.z - 10)); g.fillText('Хранитель', tx(CRYPT.x + 104), ty(CRYPT.z - 13)); }
  const a = 7 * dpr; g.save(); g.translate(tx(p.x), ty(p.z)); g.rotate(heroYaw); g.fillStyle = '#e8262b'; g.strokeStyle = '#fff'; g.lineWidth = 2 * dpr; g.beginPath(); g.moveTo(0, -a); g.lineTo(a * 0.7, a * 0.7); g.lineTo(-a * 0.7, a * 0.7); g.closePath(); g.fill(); g.stroke(); g.restore(); }
// ================= КОНЕЦ ГЛАВЫ: эвакуация на вертолёте и база «Грани» =================
const HELI = { g: null, rotor: null, tail: null, pad: null, padP: null, t: 0, mode: 'off', from: null, land: null, snd: null, sg: null };
function heliPad() { if (HELI.padP) return HELI.padP; const sx = spawn[0], sz = spawn[1]; let best = [sx + 40, sz];
  for (let r = 34; r < 90; r += 6) { let ok = null; for (let a = 0; a < 6.28; a += 0.4) { const x = sx + Math.cos(a) * r, z = sz + Math.sin(a) * r; if (landAt(x, z) && Math.abs(groundY(x + 6, z) - groundY(x - 6, z)) < 1 && Math.abs(groundY(x, z + 6) - groundY(x, z - 6)) < 1) { ok = [x, z]; break; } } if (ok) { best = ok; break; } }
  return HELI.padP = best; }
function buildHeli() { if (HELI.g) return; const g = new THREE.Group(), dark = new THREE.MeshLambertMaterial({ color: 0x23272d });
  // модель пользователя: MH-6 Little Bird (heli.txt; несущий винт вынесен в отдельный узел «Rotor»)
  const rotor = new THREE.Group(); rotor.position.y = 3.6; g.add(rotor); HELI.rotor = rotor;
  const tail = new THREE.Group(); g.add(tail); HELI.tail = tail;
  const disc = new THREE.Mesh(new THREE.CircleGeometry(4.3, 40), new THREE.MeshBasicMaterial({ color: 0x111111, transparent: true, opacity: 0.1, depthWrite: false, side: THREE.DoubleSide })); disc.rotation.x = -Math.PI / 2; rotor.add(disc);
  const beacon = new THREE.PointLight(0xff3030, 0, 12, 2); beacon.position.set(0, 3, -5); g.add(beacon); HELI.beacon = beacon;
  const fb = []; for (let i = 0; i < 5; i++) { const b = new THREE.Mesh(new THREE.BoxGeometry(0.22, 0.05, 4.2), dark); b.position.z = 2.1; const arm = new THREE.Group(); arm.rotation.y = i * Math.PI * 2 / 5; arm.add(b); rotor.add(arm); fb.push(arm); } // запасные лопасти, пока модель грузится
  (async () => { try {
    const gl = await loadGLB('heli.txt'), s = gl.scene, w = new THREE.Group(); w.add(s); w.rotation.y = Math.PI * 3 / 4; // нос модели смотрит по (−x,−z) → поворачиваем на +z
    const m = fitModel(w, 4.1, 'y', true); m.updateMatrixWorld(true);
    const hub = new THREE.Vector3(-0.0975, 0.332, -0.1234).applyMatrix4(s.matrixWorld);
    const r = m.getObjectByName('Rotor'); let rm = null; r.traverse(o => { if (o.isMesh && !rm) rm = o; });
    if (rm) { const geo = rm.geometry.clone(); geo.applyMatrix4(rm.matrixWorld); geo.translate(-hub.x, -hub.y, -hub.z); const mesh = new THREE.Mesh(geo, rm.material); mesh.frustumCulled = false; rm.parent.remove(rm); rotor.add(mesh); }
    rotor.position.copy(hub); fb.forEach(a => rotor.remove(a));
    g.add(m); HELI.model = m;
    const bb = tightBox(m); beacon.position.set(0, bb.max.y - 0.4, bb.min.z + 0.6); tail.position.set(0, bb.max.y * 0.6, bb.min.z + 0.4);
  } catch (e) { console.warn('вертолёт не загрузился', e); } })();
  g.visible = false; scene.add(g); HELI.g = g; }
function heliSound(on) { const c = SFX.ctx; if (!c || c.state !== 'running') return; if (on && !HELI.snd) { const len = c.sampleRate, b = c.createBuffer(1, len, c.sampleRate), d = b.getChannelData(0); for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
    const s = c.createBufferSource(); s.buffer = b; s.loop = true; const lp = c.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 420; const am = c.createGain(); am.gain.value = 0.5; const lfo = c.createOscillator(); lfo.frequency.value = 11; const lg = c.createGain(); lg.gain.value = 0.5; lfo.connect(lg); lg.connect(am.gain);
    const g = c.createGain(); g.gain.value = 0; s.connect(lp); lp.connect(am); am.connect(g); g.connect(SFX.master); s.start(); lfo.start(); HELI.snd = [s, lfo]; HELI.sg = g; }
  if (!on && HELI.snd) { try { HELI.snd[0].stop(); HELI.snd[1].stop(); } catch (e) {} HELI.snd = null; HELI.sg = null; } }
function updateHeli(dt) {
  if (QUEST.step === 6 && !(STORY.pk && STORY.pk.done) && !P.indoors) { const [x, z] = heliPad(); if (!HELI.pad) { const r = new THREE.Mesh(new THREE.RingGeometry(4.2, 5, 40), new THREE.MeshBasicMaterial({ color: 0x3ee6c9, transparent: true, opacity: 0.7, side: THREE.DoubleSide, depthWrite: false })); r.rotation.x = -Math.PI / 2; r.position.set(x, groundY(x, z) + 0.08, z); scene.add(r); const h = new THREE.Mesh(new THREE.PlaneGeometry(4, 4), new THREE.MeshBasicMaterial({ map: cvTex(64, 64, (c, w) => { c.fillStyle = '#f5d547'; c.font = '900 52px system-ui'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText('H', w / 2, w / 2 + 3); }), transparent: true, depthWrite: false })); h.rotation.x = -Math.PI / 2; h.position.set(x, groundY(x, z) + 0.09, z); scene.add(h); HELI.pad = [r, h]; }
    if (!HELI.g) buildHeli(); HELI.pad[0].material.opacity = 0.45 + Math.sin(performance.now() / 300) * 0.25;
    if (!CUT.on && Math.hypot(hero.position.x - x, hero.position.z - z) < 7) cutEvac(); }
  if (HELI.mode === 'off' || !HELI.g) return; HELI.t += dt; const g = HELI.g; HELI.rotor.rotation.y += dt * 28; HELI.tail.rotation.x += dt * 40; HELI.beacon.intensity = (HELI.t % 1) < 0.15 ? 2 : 0;
  const [lx, lz] = HELI.land, ly = groundY(lx, lz);
  if (HELI.mode === 'in') { const k = Math.min(1, HELI.t / 9), e = 1 - Math.pow(1 - k, 3); g.position.set(HELI.from[0] + (lx - HELI.from[0]) * e, HELI.from[1] + (ly + 6 - HELI.from[1]) * e, HELI.from[2] + (lz - HELI.from[2]) * e); g.rotation.set(-0.12 * (1 - k), Math.atan2(lx - HELI.from[0], lz - HELI.from[2]), 0); if (k >= 1) { HELI.mode = 'land'; HELI.t = 0; } }
  else if (HELI.mode === 'land') { const k = Math.min(1, HELI.t / 3); g.position.x = lx; g.position.z = lz; g.position.y = ly + 6 - 6 * (k * k * (3 - 2 * k)); g.rotation.x = 0; if (Math.random() < dt * 30) burst(lx + (Math.random() - 0.5) * 8, ly + 0.3, lz + (Math.random() - 0.5) * 8, 3, [0.62, 0.58, 0.48], 6, 1.2); }
  else if (HELI.mode === 'up') { g.position.y += dt * (2 + HELI.t * 3); g.position.z += dt * HELI.t * 6; g.rotation.x = -0.15; }
  if (HELI.sg) { const d = Math.hypot(g.position.x - camera.position.x, g.position.y - camera.position.y, g.position.z - camera.position.z); HELI.sg.gain.value = 0.5 * Math.max(0, 1 - d / 260); }
}
function cutEvac() { buildHeli(); const [x, z] = heliPad(), y = groundY(x, z); HELI.land = [x, z]; HELI.from = [x - 260, y + 90, z - 200]; HELI.g.position.set(...HELI.from); HELI.g.visible = true; HELI.mode = 'in'; HELI.t = 0; heliSound(true);
  const H = () => [HELI.g.position.x, HELI.g.position.y + 2, HELI.g.position.z], pad = [x, y, z];
  cutPlay([
    { from: heroP(2.2), to: offP(pad, 16, 5, 18), look: H, dur: 6, who: 'eho', line: STORY.ending === 'keeper' ? 'Я отключала связь, но «Грань» нашла нас сама. Не волнуйся: на базе говорю я.' : 'Вот и они. «Грань» всегда прилетает вовремя — когда работа уже сделана.' },
    { from: offP(pad, 22, 6, 14), to: offP(pad, 14, 3, 10), look: H, dur: 7, who: 'corp', line: 'Искатель номер семь, борт «Грань-4». Посадка тридцать секунд. Поднимайтесь на борт.', fn: () => {} },
    { from: offP(pad, -10, 4, 16), look: offP(pad, 0, 2, 0), dur: 4, fn: () => { HELI.mode = 'land'; HELI.t = 3; hero.visible = false; if (typeof snd === 'function') snd('door_c', 0.8, 0.8); }, must: true, who: 'eho', line: 'Держись. Это первый раз, когда кто-то улетает с этого острова живым.' },
    { from: offP(pad, -30, 10, 30), to: offP(pad, -40, 40, 50), look: H, dur: 5, fn: () => { HELI.mode = 'up'; HELI.t = 0; } },
    { from: offP(pad, -40, 40, 50), look: H, dur: 1.6, fade: true, fn: () => { heliSound(false); }, must: true },
  ], () => cutCrash());
}
// база: зал брифинга на y=-100 с голограммой
const BASE = { x: -620, z: -1650, g: null };
function buildBase() { if (BASE.g) return; const G = new THREE.Group(); G.visible = false; scene.add(G); BASE.g = G; const X = BASE.x, Z = BASE.z, Y = IN_Y;
  const metal = cvTex(256, 256, (x, w, h) => { noiseFill(x, w, h, '#2b3038', 500, 0.05); x.strokeStyle = 'rgba(0,0,0,.5)'; x.lineWidth = 3; for (let i = 0; i <= 2; i++) { x.beginPath(); x.moveTo(i * 128, 0); x.lineTo(i * 128, h); x.stroke(); x.beginPath(); x.moveTo(0, i * 128); x.lineTo(w, i * 128); x.stroke(); } }, true);
  const fl = new THREE.Mesh(new THREE.PlaneGeometry(30, 20), new THREE.MeshLambertMaterial({ map: (() => { const t = metal.clone(); t.needsUpdate = true; t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(8, 5); return t; })() })); fl.rotation.x = -Math.PI / 2; fl.position.set(X, Y, Z); G.add(fl);
  const wall = new THREE.MeshLambertMaterial({ color: 0x323a44 }); for (const [w, d, x, z] of [[30, 0.4, X, Z - 10], [0.4, 20, X - 15, Z], [0.4, 20, X + 15, Z]]) { const m = new THREE.Mesh(new THREE.BoxGeometry(w, 8, d), wall); m.position.set(x, Y + 4, z); G.add(m); }
  // панорамное окно: море и закат
  const sky = cvTex(512, 256, (x, w, h) => { const gr = x.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, '#1b2b52'); gr.addColorStop(0.55, '#e0795a'); gr.addColorStop(0.62, '#f3c27a'); gr.addColorStop(0.63, '#20486b'); gr.addColorStop(1, '#0d2238'); x.fillStyle = gr; x.fillRect(0, 0, w, h); x.fillStyle = 'rgba(255,220,160,.9)'; x.beginPath(); x.arc(w * 0.7, h * 0.58, 22, 0, 7); x.fill(); x.fillStyle = '#16202a'; x.beginPath(); x.moveTo(40, h * 0.63); x.quadraticCurveTo(110, h * 0.45, 190, h * 0.63); x.fill(); });
  const win = new THREE.Mesh(new THREE.PlaneGeometry(30, 7), new THREE.MeshBasicMaterial({ map: sky })); win.position.set(X, Y + 4, Z + 9.9); win.rotation.y = Math.PI; G.add(win);
  for (let i = -2; i <= 2; i++) { const f = new THREE.Mesh(new THREE.BoxGeometry(0.3, 7, 0.3), wall); f.position.set(X + i * 6, Y + 4, Z + 9.8); G.add(f); }
  // стол-голопроектор и голограммы
  const tbl = new THREE.Mesh(new THREE.CylinderGeometry(2.4, 2.6, 1.0, 24), new THREE.MeshLambertMaterial({ color: 0x1a1f26 })); tbl.position.set(X, Y + 0.5, Z); G.add(tbl);
  const holoM = new THREE.MeshBasicMaterial({ color: 0x3ee6c9, transparent: true, opacity: 0.5, depthWrite: false, blending: THREE.AdditiveBlending });
  const isl = new THREE.Mesh(new THREE.CylinderGeometry(1.0, 1.3, 0.25, 9), holoM); isl.position.set(X - 0.8, Y + 1.3, Z); G.add(isl); BASE.isl = isl;
  const arch = new THREE.Group(); for (let i = 0; i < 4; i++) { const c = new THREE.Mesh(new THREE.ConeGeometry(0.35 + i * 0.06, 0.9 + i * 0.2, 7), new THREE.MeshBasicMaterial({ color: 0xff6a3a, transparent: true, opacity: 0.55, depthWrite: false, blending: THREE.AdditiveBlending })); c.position.set(Math.cos(i * 1.7) * 0.7, 0.45, Math.sin(i * 1.7) * 0.6); arch.add(c); } arch.position.set(X + 1.2, Y + 1.1, Z + 0.3); arch.visible = false; G.add(arch); BASE.arch = arch;
  const cur = new THREE.Group(); const head = new THREE.Mesh(new THREE.SphereGeometry(0.42, 14, 10), holoM); head.position.y = 2.75; cur.add(head); const tor = new THREE.Mesh(new THREE.CylinderGeometry(0.55, 0.3, 1.3, 12), holoM); tor.position.y = 1.85; cur.add(tor); cur.position.set(X, Y + 1.0, Z - 3.2); G.add(cur); BASE.cur = cur;
  const hl = new THREE.PointLight(0x3ee6c9, 1.4, 14, 2); hl.position.set(X, Y + 3, Z); G.add(hl); const am = new THREE.AmbientLight(0x8899bb, 0.35); G.add(am); const wl = new THREE.PointLight(0xffb27a, 1.0, 26, 2); wl.position.set(X, Y + 4, Z + 7); G.add(wl); }
function evacBase() { buildBase(); setInside('base'); showInside(null); BASE.g.visible = true; const X = BASE.x, Z = BASE.z, Y = IN_Y; placeHero(X, Y, Z + 4.5, Math.PI); hero.visible = true; HELI.mode = 'off'; if (HELI.g) HELI.g.visible = false;
  const first = !STORY.flags.evac, crash = !!(STORY.pk && STORY.pk.done) && !STORY.flags.pkRew; if (QUEST.step === 7) QUEST.step = 6; P.cold = 100;
  if (first) { STORY.flags.evac = 1; addCoins(1500); P.hpMax += 25; STORY.flags.mk2 = 1; for (let i = 0; i < 6; i++) invGive('scrap'); }
  if (crash) { STORY.flags.pkRew = 1; addCoins(800); P.hpMax += 20; for (let i = 0; i < 4; i++) invGive('scrap'); } P.hp = P.hpMax;
  const T = [X, Y + 1.6, Z];
  cutPlay([
    { from: [X + 6, Y + 3.2, Z + 7], to: [X + 3, Y + 2.6, Z + 5.5], look: T, dur: 6, title: 'БАЗА «ГРАНЬ»', who: 'corp', line: crash ? 'Седьмой. Куратор Вейс. Мы списали вас и капитана Ильина. Сутки на перевале при минус тридцати. Вы первый, кто вернулся с острова за одиннадцать лет.' : 'Седьмой. Куратор Вейс. Вы первый, кто вернулся с острова за одиннадцать лет. Поздравляю.' },
    ...(crash ? [{ from: [X + 3, Y + 2.6, Z + 5.5], look: T, dur: 6, who: 'corp', line: 'Турбину осмотрели. Это не поломка. В ней заряд с таймером. Кто-то на нашей платформе хотел, чтобы вы не долетели. Мы найдём его.' },
      { from: [X + 3, Y + 2.6, Z + 5.5], look: T, dur: 5, who: 'corp', line: 'За спасение экипажа — восемьсот монет и усиленный термослой костюма, плюс двадцать к здоровью.', fn: () => toast('За перевал: +800 🪙 · +20 макс. ХП · 4 ⚙') }] : []),
    { from: [X - 4, Y + 2.4, Z + 3], to: [X - 2, Y + 2.0, Z + 1.5], look: [X - 0.8, Y + 1.4, Z], dur: 7, who: 'corp', line: STORY.ending === 'keeper' ? 'Реликвий вы не привезли. Но вы живы, а это дороже. Корпорация умеет ждать.' : 'Реликвии в хранилище. Расчёт выполнен, премия начислена.' },
    ...(!first ? [] : [{ from: [X + 3, Y + 3, Z - 1], look: [X, Y + 2.6, Z - 3.2], dur: 7, who: 'corp', line: 'Ваш костюм переведён на модель «Мк-два»: плюс двадцать пять к здоровью, джетпак расходует на пятнадцать процентов меньше. Плюс полторы тысячи на счёт.', fn: () => toast('Награды: +1500 🪙 · +25 макс. ХП · костюм Мк-II (джетпак −15% расхода) · 6 ⚙') }]),
    { from: [X + 7, Y + 4.5, Z + 6], to: [X + 4.5, Y + 3.4, Z + 4], look: [X + 0.6, Y + 1.6, Z - 0.5], dur: 8, fn: () => { BASE.arch.visible = true; }, who: 'corp', line: 'Следующая цель — Пепельный архипелаг. Вулканы, руины старше острова и сигнал, который повторяет ваш позывной. Шестой его тоже слышал.' },
    { from: [X + 4.5, Y + 3.4, Z + 4], look: [X + 0.6, Y + 1.6, Z - 0.5], dur: 6, who: 'eho', line: 'Позывной «Седьмой»... за три года до твоего рождения. Интересно. Я в деле.' },
    { from: [X + 6, Y + 6, Z + 8], look: T, dur: 5, title: 'КОНЕЦ ГЛАВЫ 1<small>ГЛАВА 2: ПЕПЕЛЬНЫЙ АРХИПЕЛАГ — СКОРО</small>' },
    { from: [X + 6, Y + 6, Z + 8], look: T, dur: 4.5, who: 'corp', line: 'Вылет готовится. А пока можете вернуться на остров — вертолёт в вашем распоряжении.' },
  ], () => { BASE.g.visible = false; setInside(null); showInside(null); goHut(); updateQuestUI(); saveGame(); toast('Глава 1 пройдена! Остров открыт для свободной игры'); });
}
function updateBase(dt) { if (!BASE.g || !BASE.g.visible) return; const t = performance.now() / 1000; BASE.isl.rotation.y += dt * 0.4; BASE.arch.rotation.y -= dt * 0.3; BASE.cur.children.forEach(c => c.material.opacity = 0.35 + Math.sin(t * 8) * 0.08 + (Math.random() < 0.05 ? 0.2 : 0)); }
// ================= ПЛОТ: озеро и реки =================
const RAFT = { g: null, x: 0, z: 0, yaw: 0, vx: 0, vz: 0, on: false, a1: null, a2: null, paddleT: 0, home: null };
const wetAt = (x, z) => waterLevel(x, z) > groundY(x, z) + 0.45;
function buildRaft() {
  if (WILD.x === undefined) return; const cx = WILD.x - 112, cz = WILD.z + 6; let spot = null; // плот у дикого берега (как у Прендика в книге)
  const a0 = -0.05; for (let k = 0; k < 6.28 && !spot; k += 0.12) for (let r = 100, a = a0 + k; r < 240; r += 2) { const x = cx + Math.cos(a) * r, z = cz + Math.sin(a) * r; if (!wetAt(x, z)) { const bx = cx + Math.cos(a) * (r - 4), bz = cz + Math.sin(a) * (r - 4); if (wetAt(bx, bz) && landAt(x + Math.cos(a) * 2, z + Math.sin(a) * 2)) spot = [bx, bz, x + Math.cos(a) * 2, z + Math.sin(a) * 2, a]; break; } }
  if (!spot) return; const [x, z, lx, lz, a] = spot; RAFT.x = x; RAFT.z = z; RAFT.yaw = a; RAFT.home = [x, z];
  const g = new THREE.Group(), wood = new THREE.MeshLambertMaterial({ color: 0x7a5434 }), dark = new THREE.MeshLambertMaterial({ color: 0x4a321e }), rope = new THREE.MeshLambertMaterial({ color: 0xc8b48a });
  for (let i = 0; i < 7; i++) { const l = new THREE.Mesh(new THREE.CylinderGeometry(0.2, 0.22, 3.6, 8), i % 2 ? wood : dark); l.rotation.x = Math.PI / 2; l.position.set(-1.2 + i * 0.4, 0, (i % 3) * 0.08); g.add(l); }
  for (const z2 of [-1.3, 0, 1.3]) { const b = new THREE.Mesh(new THREE.BoxGeometry(2.9, 0.06, 0.12), rope); b.position.set(0, 0.2, z2); g.add(b); }
  const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.04, 0.04, 2.2, 6), dark); pole.rotation.z = 1.2; pole.position.set(0.8, 0.35, 1.1); g.add(pole); RAFT.paddle = pole;
  const lan = new THREE.PointLight(0xffc070, 0, 9, 2); lan.position.set(-1, 1.2, -1.3); g.add(lan); RAFT.lan = lan; const lb = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.3, 0.2), new THREE.MeshBasicMaterial({ color: 0xffd080 })); lb.position.set(-1, 0.4, -1.3); g.add(lb);
  scene.add(g); RAFT.g = g;
  act(x, z, groundY(lx, lz), 'Сесть на плот', () => !P.indoors && !RAFT.on && !CUT.on && !(typeof riding === 'function' && riding()), raftBoard, 4); RAFT.a1 = ind.acts[ind.acts.length - 1];
  act(x, z, 0, 'Сойти на берег', () => RAFT.on && !!raftShore(), raftLeave, 99); RAFT.a2 = ind.acts[ind.acts.length - 1];
}
function raftShore() { const p = hero.position; for (let r = 2.5; r <= 5; r += 1.25) for (let a = 0; a < 6.28; a += 0.4) { const x = p.x + Math.cos(a) * r, z = p.z + Math.sin(a) * r; if (!wetAt(x, z) && landAt(x, z)) return [x, z]; } return null; }
function raftBoard() { if (carry) dropCarry(); RAFT.on = true; RAFT.vx = RAFT.vz = 0; if (typeof sfx === 'function') sfx('splash'); toast('На плоту: джойстик — грести. Можно плавать по озеру и рекам');
  if (typeof sayOnce === 'function') sayOnce('raft1', 'eho', 'Плот Матвея. Он рыбачил тут, пока остров не стал… таким. По рекам можно сплавиться почти до моря.'); }
function raftLeave() { const s = raftShore(); if (!s) return; RAFT.on = false; placeHero(s[0], groundY(s[0], s[1]) + 0.2, s[1], heroYaw); if (typeof sfx === 'function') sfx('splash'); }
function updateRaft(dt) {
  if (!RAFT.g) { if (mobs.length > 20) buildRaft(); return; }
  const t = performance.now() / 1000; RAFT.lan.intensity = isNight() ? 1.2 : 0;
  if (RAFT.on) { if (P.indoors || P.hp <= 0) { RAFT.on = false; } else {
      const fx = -Math.sin(camYaw), fz = -Math.cos(camYaw), ix = (inp.my || 0) * fx - (inp.mx || 0) * fz, iz = (inp.my || 0) * fz + (inp.mx || 0) * fx, ia = Math.min(1, Math.hypot(ix, iz));
      RAFT.vx += ix * 5.5 * dt; RAFT.vz += iz * 5.5 * dt; const sp = Math.hypot(RAFT.vx, RAFT.vz), mx = 5.2; if (sp > mx) { RAFT.vx *= mx / sp; RAFT.vz *= mx / sp; } RAFT.vx *= 1 - 0.55 * dt; RAFT.vz *= 1 - 0.55 * dt;
      // течение реки несёт плот к морю (по уклону воды)
      const w0 = waterLevel(RAFT.x, RAFT.z), dwx = waterLevel(RAFT.x + 2, RAFT.z) - waterLevel(RAFT.x - 2, RAFT.z), dwz = waterLevel(RAFT.x, RAFT.z + 2) - waterLevel(RAFT.x, RAFT.z - 2); if (Math.abs(dwx) + Math.abs(dwz) < 1) { RAFT.vx -= dwx * 6 * dt; RAFT.vz -= dwz * 6 * dt; }
      const nx = RAFT.x + RAFT.vx * dt, nz = RAFT.z + RAFT.vz * dt; if (wetAt(nx, nz)) { RAFT.x = nx; RAFT.z = nz; } else if (wetAt(nx, RAFT.z)) { RAFT.x = nx; RAFT.vz *= -0.3; } else if (wetAt(RAFT.x, nz)) { RAFT.z = nz; RAFT.vx *= -0.3; } else { RAFT.vx *= -0.3; RAFT.vz *= -0.3; }
      if (Math.hypot(RAFT.vx, RAFT.vz) > 0.4) { const ty = Math.atan2(RAFT.vx, RAFT.vz); let d = ty - RAFT.yaw; d = Math.atan2(Math.sin(d), Math.cos(d)); RAFT.yaw += d * Math.min(1, dt * 1.5); }
      RAFT.paddleT -= dt; if (ia > 0.2 && RAFT.paddleT <= 0) { RAFT.paddleT = 0.9; if (typeof sfx === 'function') sfx('swim'); } RAFT.paddle.rotation.x = ia > 0.2 ? Math.sin(t * 7) * 0.6 : 0;
      const y = waterLevel(RAFT.x, RAFT.z) + 0.18; hero.position.set(RAFT.x, y + 0.42, RAFT.z); P.vel.set(0, 0, 0); P.grounded = true; P.swimming = false; P.jetting = false; P.gliding = false; if (ia > 0.1) heroYaw = Math.atan2(ix, iz); } }
  const y = waterLevel(RAFT.x, RAFT.z) + 0.18; RAFT.g.position.set(RAFT.x, y + Math.sin(t * 1.7) * 0.05, RAFT.z); RAFT.g.rotation.set(Math.sin(t * 1.3) * 0.03, RAFT.yaw, Math.sin(t * 1.1) * 0.03);
  RAFT.a1.x = RAFT.x; RAFT.a1.z = RAFT.z; RAFT.a1.y = Math.max(groundY(RAFT.x, RAFT.z), y); RAFT.a2.x = hero.position.x; RAFT.a2.z = hero.position.z; RAFT.a2.y = hero.position.y;
}
// ================= ЛЁХА-ТОРГОВЕЦ =================
const TRADE = { buy: [['magak', 40], ['magp', 25], ['arrows', 30], ['heal', 35], ['crystal', 30], ['scrap', 20]], sell: [['resin', 8], ['scrap', 6], ['crystal', 12]], act: false };
function openTrade() { const dp = $('diaryP'); let h = `<h3>ЛАВКА ЛЁХИ · 🪙 ${SHOP.coins} <button id="diaX">✕</button></h3><div class="rl"><span>«Мертвецу деньги ни к чему, а вот поболтать за сделкой — святое»</span></div>`;
  h += '<div class="pg no"><b>Купить</b></div>'; for (const [k, c] of TRADE.buy) h += `<div class="pg${SHOP.coins >= c ? '' : ' no'}" data-b="${k}"><b>${NAMES[k]} — ${c} 🪙</b></div>`;
  h += '<div class="pg no"><b>Продать</b></div>'; for (const [k, c] of TRADE.sell) { const n = invCount(k); h += `<div class="pg${n ? '' : ' no'}" data-s="${k}"><b>${NAMES[k]} × ${n} — по ${c} 🪙</b></div>`; }
  dp.innerHTML = h; dp.classList.add('on'); $('diaX').onclick = () => dp.classList.remove('on');
  dp.querySelectorAll('[data-b]').forEach(el => el.onclick = () => { const [k, c] = TRADE.buy.find(q => q[0] === el.dataset.b); if (SHOP.coins < c) return toast('Не хватает монет'); if (!invGive(k)) return toast('Нет места в сумке'); addCoins(-c); if (typeof snd === 'function') snd('coins', 0.6); openTrade(); });
  dp.querySelectorAll('[data-s]').forEach(el => el.onclick = () => { const [k, c] = TRADE.sell.find(q => q[0] === el.dataset.s); if (!invCount(k)) return; invTake(k, 1); addCoins(c); if (typeof snd === 'function') snd('coins', 0.5, 1.2); openTrade(); }); }
function updateTrade() { if (TRADE.act || !NPC.m) return; TRADE.act = true; act(NPC.x, NPC.z, groundY(NPC.x, NPC.z), 'Торговать с Лёхой', () => !P.indoors && !CUT.on && QUEST.step >= 3, openTrade, 3.6); }
// ================= ГЛАВА 1, ЧАСТЬ 2: КРУШЕНИЕ НА СНЕЖНОМ ПЕРЕВАЛЕ =================
// отдельная карта 640×640 м далеко на востоке (x ≥ 5000): groundY сам переключается на её рельеф
const PV = { X: 5000, Z: 0, N: 640, G: 161, grid: null, built: false, on: false, g: null, fires: [], shards: [], crates: [], cans: [], camps: {}, pilot: null, snow: null, base: null, smokeT: 0, waveT: 0, ambush: null, yeti: null, coldT: 0 };
const PKS = { wreck: [0.42, 0.62, 0.05], station: [0.2, 0.27, 0.05], camp: [0.76, 0.78, 0.05], lake: [0.58, 0.42, 0.085], peak: [0.8, 0.2, 0.02] };
const pkW = (u, v) => [PV.X + u * PV.N, PV.Z + v * PV.N];
const pkSite = k => { const [x, z] = pkW(PKS[k][0], PKS[k][1]); return [x, groundY(x, z), z]; };
const GORGE = [[0.31, 0.79], [0.19, 0.87], [0.1, 0.76]];
function gorgeD(u, v) { let best = 1e9, bt = 0, acc = 0; const L = []; for (let i = 0; i < GORGE.length - 1; i++) L.push(Math.hypot(GORGE[i + 1][0] - GORGE[i][0], GORGE[i + 1][1] - GORGE[i][1])); const tot = L.reduce((a, b) => a + b, 0);
  for (let i = 0; i < GORGE.length - 1; i++) { const [ax, ay] = GORGE[i], [bx, by] = GORGE[i + 1], dx = bx - ax, dy = by - ay, t = Math.max(0, Math.min(1, ((u - ax) * dx + (v - ay) * dy) / (dx * dx + dy * dy))), d = Math.hypot(u - ax - dx * t, v - ay - dy * t); if (d < best) { best = d; bt = (acc + t * L[i]) / tot; } acc += L[i]; }
  return [best, bt]; }
function pkBase(u, v) {
  const e = Math.max(Math.abs(u - 0.5), Math.abs(v - 0.5));
  let h = 28 + fbm(u * 5, v * 5, 4, 901) * 30 + ss(0.34, 0.5, e) * 150 * (0.55 + 0.45 * ridged(u * 4, v * 4, 3, 77)) + ridged(u * 9, v * 9, 3, 33) * 10;
  const dp = Math.hypot(u - 0.8, v - 0.2); h += Math.pow(Math.max(0, 1 - dp / 0.15), 1.5) * 125;
  const [gd, gt] = gorgeD(u, v); if (gt > 0.02) h += 42 * ss(0.013, 0.024, gd) * (1 - ss(0.05, 0.075, gd)); else if (gd < 0.075) h += 42 * ss(0.013, 0.024, gd) * (1 - ss(0.05, 0.075, gd)) * ss(0, 0.04, Math.hypot(u - GORGE[0][0], v - GORGE[0][1]) - 0.0) * 0;
  if (gd < 0.02) h -= 2 * (1 - gd / 0.02);
  return h;
}
function pkGrid() {
  const G = PV.G, a = new Float32Array(G * G);
  const fl = Object.entries(PKS).map(([k, [u, v, r]]) => [u, v, r, k === 'lake' ? pkBase(u, v) - 5 : pkBase(u, v)]);
  for (let j = 0; j < G; j++) for (let i = 0; i < G; i++) { const u = i / (G - 1), v = j / (G - 1); let h = pkBase(u, v);
    for (const [fu, fv, r, fh] of fl) { const d = Math.hypot(u - fu, v - fv); if (d < r) { const w = 1 - ss(r * 0.55, r, d); h += (fh - h) * w; } }
    a[j * G + i] = h; }
  PV.grid = a; PV.lakeY = fl.find((q, i) => Object.keys(PKS)[i] === 'lake')[3];
}
function pkY(x, z) {
  if (!PV.grid) pkGrid(); const G = PV.G, A0 = PV.grid;
  const fx = clamp01((x - PV.X) / PV.N) * (G - 1), fz = clamp01((z - PV.Z) / PV.N) * (G - 1);
  const i = Math.min(fx | 0, G - 2), j = Math.min(fz | 0, G - 2), tx = fx - i, tz = fz - j;
  const A = A0[j * G + i], D = A0[j * G + i + 1], B2 = A0[(j + 1) * G + i], C2 = A0[(j + 1) * G + i + 1];
  return tx + tz <= 1 ? A + (D - A) * tx + (B2 - A) * tz : C2 + (B2 - C2) * (1 - tx) + (D - C2) * (1 - tz);
}
const pkSlope = (x, z) => Math.hypot(pkY(x + 2, z) - pkY(x - 2, z), pkY(x, z + 2) - pkY(x, z - 2)) / 4;
const pkFree = (u, v, pad = 0.03) => Object.values(PKS).every(([su, sv, r]) => Math.hypot(u - su, v - sv) > r + pad) && gorgeD(u, v)[0] > 0.03;
const pkLake = (x, z) => { const [u, v] = [(x - PV.X) / PV.N, (z - PV.Z) / PV.N]; return Math.hypot(u - PKS.lake[0], v - PKS.lake[1]) < PKS.lake[2] * 0.75; };

function pkBuild() {
  if (PV.built) return; PV.built = true; if (!PV.grid) pkGrid();
  const g = new THREE.Group(); scene.add(g); PV.g = g; const G = PV.G, st = PV.N / (G - 1);
  // рельеф: снег, скалы на кручах, лёд озера
  const pos = new Float32Array(G * G * 3), col = new Float32Array(G * G * 3), uv = new Float32Array(G * G * 2), idx = [];
  for (let j = 0; j < G; j++) for (let i = 0; i < G; i++) { const k = j * G + i, x = PV.X + i * st, z = PV.Z + j * st, y = PV.grid[k];
    pos[k * 3] = x; pos[k * 3 + 1] = y; pos[k * 3 + 2] = z; uv[k * 2] = i * st / 7; uv[k * 2 + 1] = j * st / 7;
    const sl = pkSlope(x, z), n = vnoise(i * 0.4, j * 0.4, 5) * 0.08, rock = ss(0.55, 0.9, sl + n), lake = pkLake(x, z) ? 1 : 0;
    let r = 0.94 - n * 0.5, gg = 0.96 - n * 0.5, b = 1.0; r = lerp(r, 0.42, rock); gg = lerp(gg, 0.43, rock); b = lerp(b, 0.47, rock);
    if (lake) { r = 0.62; gg = 0.8; b = 0.92; } col[k * 3] = r; col[k * 3 + 1] = gg; col[k * 3 + 2] = b; }
  for (let j = 0; j < G - 1; j++) for (let i = 0; i < G - 1; i++) { const a = j * G + i, b = a + G, d = a + 1, c = b + 1; idx.push(a, b, d, c, d, b); }
  const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.BufferAttribute(pos, 3)); geo.setAttribute('color', new THREE.BufferAttribute(col, 3)); geo.setAttribute('uv', new THREE.BufferAttribute(uv, 2)); geo.setIndex(idx); geo.computeVertexNormals();
  const snowT = cvTex(128, 128, (x, w, h) => noiseFill(x, w, h, '#e9edf2', 900, 0.07), true); snowT.wrapS = snowT.wrapT = THREE.RepeatWrapping;
  const terr = new THREE.Mesh(geo, new THREE.MeshLambertMaterial({ vertexColors: true, map: snowT })); terr.frustumCulled = false; g.add(terr);
  // внешнее кольцо гор, чтобы с воздуха не было видно края карты
  { const M = 64, ext = PV.N * 1.6, pos2 = [], col2 = [], id2 = [];
    for (let j = 0; j <= M; j++) for (let i = 0; i <= M; i++) { const lx = -ext + (PV.N + 2 * ext) * i / M, lz = -ext + (PV.N + 2 * ext) * j / M, x = PV.X + lx, z = PV.Z + lz;
      const cx = Math.max(0, Math.min(PV.N, lx)), cz = Math.max(0, Math.min(PV.N, lz)), out = Math.hypot(lx - cx, lz - cz), u = lx / PV.N, v = lz / PV.N;
      const y = out < 1 ? pkY(PV.X + cx, PV.Z + cz) - 4 : pkY(PV.X + cx, PV.Z + cz) + ss(0, 160, out) * (60 + 150 * ridged(u * 3, v * 3, 3, 55)) - ss(500, 1000, out) * 120;
      pos2.push(x, y, z); const rk = ridged(u * 6, v * 6, 2, 9); col2.push(0.9 - rk * 0.35, 0.92 - rk * 0.35, 0.97 - rk * 0.3); }
    for (let j = 0; j < M; j++) for (let i = 0; i < M; i++) { const a = j * (M + 1) + i, b = a + M + 1, d = a + 1, c = b + 1; id2.push(a, b, d, c, d, b); }
    const g2 = new THREE.BufferGeometry(); g2.setAttribute('position', new THREE.Float32BufferAttribute(pos2, 3)); g2.setAttribute('color', new THREE.Float32BufferAttribute(col2, 3)); g2.setIndex(id2); g2.computeVertexNormals();
    const ring = new THREE.Mesh(g2, new THREE.MeshLambertMaterial({ vertexColors: true })); ring.frustumCulled = false; g.add(ring); }
  // лёд озера: блестящий диск
  { const [lx, ly, lz] = pkSite('lake'), r = PKS.lake[2] * PV.N * 0.78; const ice = new THREE.Mesh(new THREE.CircleGeometry(r, 40), new THREE.MeshLambertMaterial({ color: 0xbfe6f5, transparent: true, opacity: 0.55, emissive: 0x16323d, depthWrite: false })); ice.rotation.x = -Math.PI / 2; ice.position.set(lx, ly + 0.05, lz); g.add(ice); }
  // валуны
  { const rg = new THREE.DodecahedronGeometry(1, 0), im = new THREE.InstancedMesh(rg, new THREE.MeshLambertMaterial({ color: 0x6d7178 }), 90), m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(); let n = 0, seed = 7;
    const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
    for (let t = 0; t < 900 && n < 90; t++) { const u = 0.08 + rnd() * 0.84, v = 0.08 + rnd() * 0.84; if (!pkFree(u, v, 0.01)) continue; const [x, z] = pkW(u, v), s = 0.6 + rnd() * 2.2;
      e.set(rnd() * 3, rnd() * 3, rnd() * 3); q.setFromEuler(e); m4.compose(new THREE.Vector3(x, pkY(x, z) + s * 0.3, z), q, new THREE.Vector3(s, s * (0.6 + rnd() * 0.5), s * (0.8 + rnd() * 0.4))); im.setMatrixAt(n++, m4); if (s > 1.4) colCirc(x, z, s * 0.85, pkY(x, z) - 2, pkY(x, z) + s); }
    im.count = n; im.frustumCulled = false; g.add(im); }
  // ёлки (модель пользователя через те же инстансы), выше границы леса — голые скалы
  { const pts = []; let seed = 99; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
    for (let t = 0; t < 4000 && pts.length < 240; t++) { const u = 0.06 + rnd() * 0.88, v = 0.06 + rnd() * 0.88; if (!pkFree(u, v)) continue; const [x, z] = pkW(u, v), y = pkY(x, z); if (y > 95 || pkSlope(x, z) > 0.6 || vnoise(u * 7, v * 7, 3) < 0.42) continue; pts.push([x, y, z, 0.7 + rnd() * 0.6, rnd() * 6.28]); }
    PV.pinePts = pts; const m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), up = new THREE.Vector3(0, 1, 0);
    const place = parts => { for (const pp of parts) { const im = new THREE.InstancedMesh(pp.geometry, pp.material, pts.length); pts.forEach((p, i) => { q.setFromAxisAngle(up, p[4]); m4.compose(new THREE.Vector3(p[0], p[1] - 0.2, p[2]), q, new THREE.Vector3(p[3], p[3], p[3])); im.setMatrixAt(i, m4); }); im.frustumCulled = false; g.add(im); } };
    if (pineParts && pineParts.length) place(pineParts);
    else { const cone = new THREE.ConeGeometry(2.2, 7, 7); cone.translate(0, 4.5, 0); place([{ geometry: cone, material: new THREE.MeshLambertMaterial({ color: 0x2f5a3a }) }]); }
    for (const p of pts) colCirc(p[0], p[2], 0.5, p[1] - 1, p[1] + 8); }
  // костры: тепло и место отдыха
  const fireAt = (x, z) => { const y = pkY(x, z), f = new THREE.Group(); f.position.set(x, y, z);
    for (let i = 0; i < 4; i++) { const l = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.08, 1.2, 5), new THREE.MeshLambertMaterial({ color: 0x4a3020 })); l.rotation.z = Math.PI / 2; l.rotation.y = i * 0.8; l.position.y = 0.1; f.add(l); }
    const fl = new THREE.Mesh(new THREE.ConeGeometry(0.4, 1.1, 7), new THREE.MeshBasicMaterial({ color: 0xffa030 })); fl.position.y = 0.6; f.add(fl);
    const L = new THREE.PointLight(0xff9a40, 1.4, 16, 2); L.position.y = 1.4; f.add(L); g.add(f); PV.fires.push({ x, z, fl, L }); };
  // обломки вертолёта: сам вертолёт лежит на боку (ставится в pkWreck), рядом обломки и костёр
  { const [wx, wy, wz] = pkSite('wreck'); const dm = new THREE.MeshLambertMaterial({ color: 0x2a2d31 });
    for (let i = 0; i < 9; i++) { const a = i * 0.7 + 0.3, r = 5 + (i % 3) * 3, b = new THREE.Mesh(new THREE.BoxGeometry(0.4 + (i % 3) * 0.5, 0.15, 0.6 + (i % 2) * 1.4), dm); b.position.set(wx + Math.cos(a) * r, pkY(wx + Math.cos(a) * r, wz + Math.sin(a) * r) + 0.1, wz + Math.sin(a) * r); b.rotation.set(0.3 * (i % 2), a, 0.2); g.add(b); }
    const scar = new THREE.Mesh(new THREE.CircleGeometry(6.5, 24), new THREE.MeshBasicMaterial({ color: 0x2a2826, transparent: true, opacity: 0.22, depthWrite: false })); scar.rotation.x = -Math.PI / 2; scar.position.set(wx + 2, wy + 0.06, wz - 1); g.add(scar);
    fireAt(wx - 5, wz + 5); }
  // метеостанция
  { const [x, y, z] = pkSite('station'); const wm = new THREE.MeshLambertMaterial({ color: 0x8b9298 }), rm = new THREE.MeshLambertMaterial({ color: 0xa8432f });
    const h = new THREE.Mesh(new THREE.BoxGeometry(6, 3.2, 4.5), wm); h.position.set(x, y + 1.6, z); g.add(h); colBox(x, z, 3.1, 2.4, 0, y - 1, y + 3.2);
    const roof = new THREE.Mesh(new THREE.BoxGeometry(6.6, 0.3, 5.1), rm); roof.position.set(x, y + 3.35, z); g.add(roof);
    const mast = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.12, 12, 6), wm); mast.position.set(x + 4.5, y + 6, z); g.add(mast);
    for (let i = 0; i < 3; i++) { const cup = new THREE.Mesh(new THREE.SphereGeometry(0.25, 8, 6), rm); cup.position.set(x + 4.5 + Math.cos(i * 2.1) * 0.6, y + 11.6, z + Math.sin(i * 2.1) * 0.6); g.add(cup); }
    const door = new THREE.Mesh(new THREE.PlaneGeometry(1.2, 2.1), new THREE.MeshBasicMaterial({ color: 0x111316 })); door.position.set(x, y + 1.05, z + 2.27); g.add(door);
    const bat = new THREE.Mesh(new THREE.BoxGeometry(0.7, 0.5, 0.45), new THREE.MeshLambertMaterial({ color: 0x2b3a44, emissive: 0x0d3a2c })); bat.position.set(x + 1.6, y + 0.25, z + 3.2); g.add(bat); PV.batObj = bat;
    const bl = new THREE.PointLight(0x3ee6c9, 0.8, 5, 2); bl.position.set(x + 1.6, y + 1, z + 3.2); g.add(bl); PV.batL = bl;
    act(x + 1.6, z + 3.2, y, 'Снять аккумулятор', () => pkSt() === 1 && !STORY.pk.bat, () => { if (!pkClear('station')) return; STORY.pk.bat = 1; bat.visible = false; bl.intensity = 0; snd('metalclick', 0.8); snd('leather', 0.5); toast('🔋 Аккумулятор метеостанции'); pkGot(); }, 2.4);
    fireAt(x - 5, z + 5); }
  // лагерь геологов: палатки и канистры
  { const [x, y, z] = pkSite('camp'); const tm = new THREE.MeshLambertMaterial({ color: 0xd86b2a });
    for (let i = 0; i < 3; i++) { const a = i * 2.1, tx = x + Math.cos(a) * 7, tz = z + Math.sin(a) * 7, t = new THREE.Mesh(new THREE.ConeGeometry(2.2, 2.4, 4), tm); t.position.set(tx, pkY(tx, tz) + 1.2, tz); t.rotation.y = a; g.add(t); colCirc(tx, tz, 1.8, pkY(tx, tz) - 1, pkY(tx, tz) + 2.4); }
    for (let i = 0; i < 3; i++) { const a = i * 2.1 + 1.05, cx = x + Math.cos(a) * 4.2, cz = z + Math.sin(a) * 4.2, cy = pkY(cx, cz); const c = new THREE.Mesh(new THREE.BoxGeometry(0.45, 0.65, 0.25), new THREE.MeshLambertMaterial({ color: 0xc02a20 })); c.position.set(cx, cy + 0.33, cz); c.rotation.y = a; g.add(c);
      PV.cans.push(c); act(cx, cz, cy, 'Взять канистру топлива', () => pkSt() === 1 && !STORY.pk.cans[i], () => { if (!pkClear('camp')) return; STORY.pk.cans[i] = 1; STORY.pk.fuel = (STORY.pk.fuel || 0) + 1; c.visible = false; snd('metalclick', 0.7); toast(`⛽ Топливо ${STORY.pk.fuel}/3`); pkGot(); }, 2.2); }
    fireAt(x + 1, z - 2); }
  // грузовой контейнер на льду: запасная лопасть
  { const [x, y, z] = pkSite('lake'); const ct = new THREE.Group(); const cm = new THREE.MeshLambertMaterial({ color: 0x2f6f8f }); const box = new THREE.Mesh(new THREE.BoxGeometry(6, 2.6, 2.6), cm); box.position.y = 1.2; ct.add(box);
    for (let i = -2; i <= 2; i++) { const r = new THREE.Mesh(new THREE.BoxGeometry(0.08, 2.62, 2.62), new THREE.MeshLambertMaterial({ color: 0x24566e })); r.position.set(i * 1.3, 1.2, 0); ct.add(r); }
    const lbl = new THREE.Mesh(new THREE.PlaneGeometry(2.4, 0.7), new THREE.MeshBasicMaterial({ map: cvTex(256, 64, (c, w, h) => { c.fillStyle = '#e8ecef'; c.fillRect(0, 0, w, h); c.fillStyle = '#1fbfa6'; c.font = '900 42px system-ui'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText('ГРАНЬ', w / 2, h / 2 + 2); }) })); lbl.position.set(0, 1.5, 1.32); ct.add(lbl);
    ct.position.set(x, y - 0.3, z); ct.rotation.set(0, 0.4, 0.08); g.add(ct); colBox(x, z, 3, 1.3, -0.4, y - 1, y + 2.4); PV.cont = ct;
    act(x + 1.5, z + 1.8, y, 'Вскрыть контейнер', () => pkSt() === 1 && !STORY.pk.blade, () => { if (!pkClear('lake')) return; STORY.pk.blade = 1; snd('imp_metal', 0.9, 0.8); snd('creak', 0.7); burst(x, y + 1.5, z, 16, [0.8, 0.9, 1], 4, 3); toast('🛠 Запасная лопасть'); pkGot(); }, 3.2);
    fireAt(x - PKS.lake[2] * PV.N - 4, z + 6); }
  // вершина: опора для ретранслятора
  { const [x, y, z] = pkSite('peak'); const tm = new THREE.MeshLambertMaterial({ color: 0x8a8f96 }); const tri = new THREE.Group();
    for (let i = 0; i < 3; i++) { const l = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.08, 3.2, 5), tm); l.position.set(Math.cos(i * 2.1) * 0.6, 1.4, Math.sin(i * 2.1) * 0.6); l.rotation.set(Math.sin(i * 2.1) * 0.35, 0, -Math.cos(i * 2.1) * 0.35); tri.add(l); }
    const dish = new THREE.Mesh(new THREE.SphereGeometry(0.9, 14, 8, 0, Math.PI * 2, 0, Math.PI / 2.6), new THREE.MeshLambertMaterial({ color: 0xdfe4ea, side: THREE.DoubleSide })); dish.position.y = 3.2; dish.rotation.x = 2.2; dish.visible = !!(STORY.pk || {}).ant; tri.add(dish); PV.dish = dish;
    const bl = new THREE.PointLight(0xff3030, 0, 10, 2); bl.position.y = 3.6; tri.add(bl); PV.dishL = bl; tri.position.set(x, y, z); g.add(tri);
    act(x, z, y, 'Установить ретранслятор', () => pkSt() === 3 && !STORY.pk.ant, pkAntenna, 3.5); }
  // ящики с запчастями по всей карте
  { let seed = 4242; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647; const wood = new THREE.MeshLambertMaterial({ color: 0x8a6238 }); let n = 0;
    for (let t = 0; t < 3000 && n < 9; t++) { const u = 0.1 + rnd() * 0.8, v = 0.1 + rnd() * 0.8; if (!pkFree(u, v, 0.04)) continue; const [x, z] = pkW(u, v), y = pkY(x, z); if (y > 85 || pkSlope(x, z) > 0.45 || PV.crates.some(c => Math.hypot(c.x - x, c.z - z) < 90)) continue;
      const i = n++, b = new THREE.Mesh(new THREE.BoxGeometry(1.1, 0.8, 0.8), wood); b.position.set(x, y + 0.4, z); b.rotation.y = rnd() * 3; g.add(b); const gl = new THREE.PointLight(0xffd27a, 0.6, 6, 2); gl.position.set(x, y + 1.4, z); g.add(gl); PV.crates.push({ x, z, b, gl, i });
      act(x, z, y, 'Обыскать ящик', () => pkSt() >= 1 && !STORY.pk.crates[i], () => pkCrate(i), 2.3); } }
  // осколки кристаллов: топливо для джетпака
  { let seed = 777; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647; const sm = new THREE.MeshBasicMaterial({ color: 0x6fd8ff }); let n = 0;
    const put = (x, z) => { const y = pkY(x, z), s = new THREE.Mesh(new THREE.OctahedronGeometry(0.35, 0), sm); s.position.set(x, y + 0.9, z); g.add(s); PV.shards.push({ x, y, z, s, i: n++ }); };
    { const [px, , pz] = pkSite('peak'); for (let k = 0; k < 6; k++) { const a = k * 1.05, r = 40 + k * 10; put(px + Math.cos(a) * r, pz + Math.sin(a) * r); } }
    for (let t = 0; t < 2000 && n < 22; t++) { const u = 0.1 + rnd() * 0.8, v = 0.1 + rnd() * 0.8; if (!pkFree(u, v, 0.01)) continue; const [x, z] = pkW(u, v); if (pkY(x, z) > 110) continue; put(x, z); } }
  // ледяное ущелье: сосульки, стражи, бортовой самописец в тупике
  { const gp = t => { let acc = 0; const L = []; for (let i = 0; i < GORGE.length - 1; i++) L.push(Math.hypot(GORGE[i + 1][0] - GORGE[i][0], GORGE[i + 1][1] - GORGE[i][1])); const tot = L.reduce((a, b) => a + b, 0); let d = t * tot;
      for (let i = 0; i < L.length; i++) { if (d <= L[i] || i === L.length - 1) { const k = Math.min(1, d / L[i]); return pkW(GORGE[i][0] + (GORGE[i + 1][0] - GORGE[i][0]) * k, GORGE[i][1] + (GORGE[i + 1][1] - GORGE[i][1]) * k); } d -= L[i]; } };
    PV.gp = gp; PV.ice = []; const icM = new THREE.MeshLambertMaterial({ color: 0xcfefff, emissive: 0x2a5a70, transparent: true, opacity: 0.9 });
    for (let i = 0; i < 9; i++) { const [x, z] = gp(0.12 + i * 0.085), y = pkY(x, z); const ic = new THREE.Mesh(new THREE.ConeGeometry(0.45, 2.6, 6), icM); ic.rotation.x = Math.PI; ic.position.set(x, y + 14, z); g.add(ic);
      const sh = new THREE.Mesh(new THREE.CircleGeometry(1.6, 16), new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity: 0, depthWrite: false })); sh.rotation.x = -Math.PI / 2; sh.position.set(x, y + 0.05, z); g.add(sh); PV.ice.push({ x, z, y, ic, sh, t: -1, cd: 0 }); }
    for (let i = 0; i < 26; i++) { const [x, z] = gp(Math.random()), a = Math.random() * 6.28, r = 6 + Math.random() * 4, cx = x + Math.cos(a) * r, cz = z + Math.sin(a) * r, cr = new THREE.Mesh(new THREE.OctahedronGeometry(0.6 + Math.random() * 1.2, 0), icM); cr.position.set(cx, pkY(cx, cz) + 0.5, cz); cr.scale.y = 2 + Math.random() * 2; cr.rotation.set(Math.random() * 0.4, Math.random() * 3, Math.random() * 0.4); g.add(cr); }
    const gl = new THREE.PointLight(0x7fd8ff, 1.2, 30, 2); const [ex, ez] = gp(1); gl.position.set(ex, pkY(ex, ez) + 4, ez); g.add(gl);
    const bx = new THREE.Group(); const bb = new THREE.Mesh(new THREE.BoxGeometry(0.9, 0.6, 1.2), new THREE.MeshLambertMaterial({ color: 0xff7a1a, emissive: 0x401800 })); bb.position.y = 0.3; bx.add(bb); const bl = new THREE.PointLight(0xff8a30, 1, 8, 2); bl.position.y = 1.2; bx.add(bl);
    const [kx, kz] = gp(0.97); bx.position.set(kx, pkY(kx, kz), kz); bx.rotation.set(0.2, 0.7, 0.1); g.add(bx); PV.box = bx; PV.boxP = [kx, kz]; bx.visible = !(STORY.pk && STORY.pk.box);
    act(kx, kz, pkY(kx, kz), 'Забрать бортовой самописец', () => pkSt() === 8 && !STORY.pk.box, () => { const live = mobs.filter(m => !m.dead && m.g.visible && Math.hypot(m.x - kx, m.z - kz) < 32).length; if (live) return toast(`Рядом ещё ${live} врагов: сначала зачисти ущелье`);
      STORY.pk.box = 1; bx.visible = false; snd('metalclick', 0.8); snd('leather', 0.6); toast('📦 Бортовой самописец'); gainXP(120); STORY.pk.st = 4; updateQuestUI(); say('pilot', 'Самописец у тебя? Отлично, код внутри. Неси его сюда, будем заводиться.'); saveGame(); }, 2.6); }
  // снегопад вокруг камеры
  { const n = 1400, p = new Float32Array(n * 3); for (let i = 0; i < n; i++) { p[i * 3] = (Math.random() - 0.5) * 70; p[i * 3 + 1] = Math.random() * 36; p[i * 3 + 2] = (Math.random() - 0.5) * 70; }
    const sg = new THREE.BufferGeometry(); sg.setAttribute('position', new THREE.BufferAttribute(p, 3)); PV.snow = new THREE.Points(sg, new THREE.PointsMaterial({ color: 0xffffff, size: 0.13, transparent: true, opacity: 0.85, depthWrite: false })); PV.snow.frustumCulled = false; scene.add(PV.snow); }
  // пилот
  pkPilot();
  act(0, 0, 0, 'Поговорить с пилотом', () => PV.on && !!PV.pilot && !CUT.on && QUEST.step === 7, pkTalk, 3.2); PV.talkA = ind.acts[ind.acts.length - 1];
  // мобы перевала: логова у целей и бродячие группы
  if (!MOBT.frost) { MOBT.frost = Object.assign({}, MOBT.skel, { name: 'Ледяной пустой', hp: 120, dmg: 14, tint: [0.72, 0.9, 1.0], lvl: 6 }); MOBT.frostar = Object.assign({}, MOBT.archer, { name: 'Ледяной стрелок', tint: [0.6, 0.8, 1.0], lvl: 6 }); MOBT.yeti = Object.assign({}, MOBT.ape, { name: 'Снежный исполин', h: 5.4, hp: 1500, dmg: 42, r: 1.7, lvl: 9, spd: 4.2 }); }
  const mk = (id, x, z, mix, lvl, roam) => { const c = { id: 'pk_' + id, name: 'Снежный перевал', x, z, type: mix[0], mix, n: mix.length, lvl, roam: true, noRespawn: !roam, mobs: [], pk: true };
    for (let i = 0; i < c.n; i++) { const m = mkMob(c, i); if (!m) continue; pkFrostTint(m); mobs.push(m); c.mobs.push(m); } ROAMS.push(c); PV.camps[id] = c; return c; };
  { const [x, , z] = pkSite('station'); mk('station', x + 2, z + 9, ['frost', 'frost', 'frostar', 'frost', 'frostar'], [7, 8], true); }
  { const [x, , z] = pkSite('camp'); mk('camp', x, z + 2, ['ape', 'ape', 'frost'], [7, 8], true); }
  { const gp = PV.gp, [ax, az] = gp(0.32), [bx2, bz2] = gp(0.62), [cx2, cz2] = gp(0.9);
    mk('g1', ax, az, ['frost', 'frostar', 'frost', 'frost'], [8, 9], false); mk('g2', bx2, bz2, ['frost', 'frostar', 'frostar', 'frost'], [8, 9], false);
    const c = mk('g3', cx2, cz2, ['ape', 'frost', 'frost'], [9, 9], false); const m = c.mobs[0]; if (m) { m.elite = true; m.hpMax = Math.round(m.hpMax * 2); m.hp = m.hpMax; m.g.scale.setScalar(1.25); m.T = Object.assign({}, m.T, { name: 'Страж ущелья' }); } }
  { const [x, , z] = pkSite('lake'); const c = mk('lake', x - 6, z + 6, ['skel2', 'frost', 'frostar', 'frost'], [8, 8], true); const m = c.mobs[0]; if (m) { m.elite = true; m.hpMax = Math.round(m.hpMax * 2.2); m.hp = m.hpMax; m.g.scale.setScalar(1.2); m.T = Object.assign({}, m.T, { name: 'Вожак льда' }); } }
  { let seed = 321; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647; let n = 0; const [wx, , wz] = pkSite('wreck');
    for (let t = 0; t < 2000 && n < 9; t++) { const u = 0.1 + rnd() * 0.8, v = 0.1 + rnd() * 0.8; if (!pkFree(u, v, 0.05)) continue; const [x, z] = pkW(u, v); if (Math.hypot(x - wx, z - wz) < 90 || pkY(x, z) > 100 || !landAt(x, z)) continue;
      const r = rnd(); mk('r' + n++, x, z, r < 0.35 ? ['ape'] : r < 0.7 ? ['frost', 'frost', 'frostar'] : ['frost', 'frost'], [7, 9], true); } }
  pkMapBase();
  const k = STORY.pk; if (k) { if (k.bat && PV.batObj) { PV.batObj.visible = false; PV.batL.intensity = 0; } PV.cans.forEach((c, i) => { if (k.cans[i]) c.visible = false; }); PV.crates.forEach(c => { if (k.crates[c.i]) { c.b.visible = false; c.gl.intensity = 0; } }); }
  if (QUEST.step === 7 && k && k.st < 6) pkWreck(true);
  if (k && k.st === 5) { k.st = 4; k.rep = 0; } // оборону после перезагрузки начинаем заново
}
function pkFrostTint(m) { m.inner.traverse(o => { if (o.isMesh) for (const mm of [].concat(o.material)) { if (mm.emissive) { mm.emissive.setRGB(0.05, 0.16, 0.26); mm.userData.em = mm.emissive.clone(); } } }); }
function pkClear(id) { const c = PV.camps[id]; if (!c) return true; const [x, , z] = pkSite(id); const live = mobs.filter(m => !m.dead && m.g.visible && Math.hypot(m.x - x, m.z - z) < 26).length; if (live) toast(`Рядом ещё ${live} врагов: сначала зачисти место`); return !live; }
function pkSt() { return QUEST.step === 7 && STORY.pk ? STORY.pk.st : -1; }
function pkCrate(i) { const c = PV.crates[i]; STORY.pk.crates[i] = 1; c.b.visible = false; c.gl.intensity = 0; STORY.pk.parts = (STORY.pk.parts || 0) + 1; snd('imp_wood', 0.8); snd('metalclick', 0.5);
  const loot = ['magak', 'magp', 'heal', 'scrap', 'arrows'][Math.floor(Math.random() * 5)]; invGive(loot); toast(`⚙ Запчасти ${Math.min(6, STORY.pk.parts)}/6 · + ${NAMES[loot] || loot}`); gainXP(20); pkGot(); }
function pkHave() { const k = STORY.pk; return k.bat && (k.fuel || 0) >= 3 && k.blade && (k.parts || 0) >= 6; }
function pkGot() { saveGame(); updateQuestUI(); if (pkSt() === 1 && pkHave()) { STORY.pk.st = 2; updateQuestUI(); say('pilot', 'Ты всё нашёл? Живо сюда, пока светло. Мне нужны руки и твой фонарь.'); saveGame(); } }
// ---------- пилот: клон модели героя в оранжевом комбинезоне ----------
function pkPilot() {
  if (PV.pilot || !heroModel) return; const c = THREE.SkeletonUtils.clone(heroModel); c.position.set(0, heroModel.position.y, 0);
  c.traverse(o => { if (o.isMesh) { o.material = [].concat(o.material).map(mm => { const n = mm.clone(); if (n.color) n.color.multiply(new THREE.Color(1.0, 0.62, 0.38)); if (n.emissive) n.emissive.setRGB(0.28, 0.11, 0.02); return n; }); if (o.material.length === 1) o.material = o.material[0]; o.frustumCulled = false; } });
  const g = new THREE.Group(); g.add(c); const helm = new THREE.Mesh(new THREE.SphereGeometry(0.2, 10, 8), new THREE.MeshLambertMaterial({ color: 0xffffff })); helm.visible = false; g.add(helm);
  const [wx, , wz] = pkSite('wreck'), x = wx - 3.5, z = wz + 3; g.position.set(x, pkY(x, z), z); g.rotation.y = 2.4; scene.add(g); PV.pilot = g; PV.px = x; PV.pz = z;
}
function pkTalk() {
  const k = STORY.pk, s = k.st, p = [PV.px, pkY(PV.px, PV.pz), PV.pz], ry = PV.pilot.rotation.y, cam = [p[0] + Math.sin(ry) * 3.4 + 1.2, p[1] + 2.1, p[2] + Math.cos(ry) * 3.4], look = [p[0], p[1] + 1.7, p[2]];
  const sh = (line, who = 'pilot', dur = 4.5, fn) => ({ from: cam, look, dur, who, line, fn });
  if (s === 0) return cutPlay([
    sh('Живой? Капитан Ильин, «Грань-4». Ну, бывший «Грань-4». Турбина разорвалась, будто изнутри.'),
    sh('Я поймал эфир на аварийной волне. Пустой. Связь мертва, аккумулятор разбит, бак пробит.', 'pilot', 5),
    sh('Слушай задачу. Аккумулятор на старой метеостанции, северо-запад. Топливо — у геологов, юго-восток, три канистры.', 'pilot', 6),
    sh('Лопасть — в грузовом контейнере. Он отвалился при падении и лежит на льду озера. И ящики с запчастями. Тут когда-то стояла экспедиция.', 'pilot', 6.5),
    sh('Мороз минус тридцать. Костюм греет, но недолго. Держись костров. Я остаюсь у машины и ловлю эфир.', 'pilot', 5.5),
    { from: cam, look, dur: 4, who: 'eho', line: 'Он прав про турбину. Разрыв изнутри. Кто-то не хотел, чтобы мы долетели.' },
  ], () => { k.st = 1; updateQuestUI(); saveGame(); });
  if (s === 1) { const need = []; if (!k.bat) need.push('аккумулятор на метеостанции'); if ((k.fuel || 0) < 3) need.push(`топливо у геологов (${k.fuel || 0}/3)`); if (!k.blade) need.push('лопасть в контейнере на озере'); if ((k.parts || 0) < 6) need.push(`запчасти из ящиков (${k.parts || 0}/6)`);
    return cutPlay([sh('Ещё нужно: ' + need.join(', ') + '.', 'pilot', 5), sh(['Не стой на месте, замёрзнешь.', 'Возьми левее у скал, там тропа.', 'Я слышал рёв с востока. Осторожно.'][Math.floor(Math.random() * 3)], 'pilot', 3)], null); }
  if (s === 2) return cutPlay([
    sh('Всё здесь. Аккумулятор живой, топлива на час лёту. Лопасть поставлю к утру.', 'pilot', 5, () => { snd('reload_ak', 0.6, 0.7); snd('metalclick', 0.7); }),
    sh('Но есть проблема. База не знает, где мы. Без связи нас собьют свои же ПВО, приняв за чужака.', 'pilot', 5.5),
    sh('На вершине пика стоит опора старого ретранслятора. Заберись туда и поставь антенну. Джетпак тебе в помощь, кристаллы по склонам.', 'pilot', 6.5),
    { from: () => offP(pkSite('peak'), 60, 30, 60), look: () => offP(pkSite('peak'), 0, 4, 0), dur: 5, who: 'eho', line: 'Вершина отмечена. Высота сто пятьдесят метров над нами. Там холодно даже для меня.' },
  ], () => { k.st = 3; updateQuestUI(); saveGame(); });
  if (s === 3) return cutPlay([sh('Антенна на вершине. Без неё не взлетим.', 'pilot', 3.5)], null);
  if (s === 8) return cutPlay([sh('Самописец в ущелье на западе. Иди по маячку. Под сосульками не стой: увидишь тень — беги.', 'pilot', 5)], null);
  if (s === 4) return cutPlay([
    sh('Есть сигнал! База ответила: ждут нас к рассвету. Мне нужно три минуты, чтобы запустить турбину.', 'pilot', 5.5),
    sh('Но шум двигателя поднимет всё, что живёт в этих горах. Прикрой меня.', 'pilot', 4.5, () => { DAY.t = Math.floor(DAY.t / DAY.len) * DAY.len + DAY.len * 0.8; }),
    { from: cam, look, dur: 4, who: 'eho', line: 'Ночь, двигатель, кровь. Идеальная приманка. Держись рядом с вертолётом.' },
  ], () => { k.st = 5; k.rep = 0; PV.waveT = 6; PV.wave = 0; updateQuestUI(); saveGame(); });
}
// ---------- ретранслятор на пике и засада ----------
function pkAntenna() { const k = STORY.pk; k.ant = 1; PV.dish.visible = true; snd('metalclick', 0.9); snd('switch', 0.8); toast('📡 Ретранслятор установлен'); saveGame();
  const [x, y, z] = pkSite('peak'); PV.ambPend = true; setTimeout(() => { PV.ambPend = false; say('eho', 'Сигнал пошёл... и что-то идёт на сигнал. Холодный пульс, четыре цели. Сзади!'); const c = { id: 'pk_amb', name: 'Снежный перевал', x, z, type: 'ghost', mix: ['ghost', 'ghost', 'frost', 'ghost'], n: 4, lvl: [9, 9], roam: true, noRespawn: true, mobs: [] };
    for (let i = 0; i < 4; i++) { const m = mkMob(c, i); if (!m) continue; const a = i * 1.57, r = 9; m.x = x + Math.cos(a) * r; m.z = z + Math.sin(a) * r; m.home = [m.x, m.z]; m.g.position.set(m.x, groundY(m.x, m.z), m.z); m.state = 'chase'; m.aggroT = 30;
      m.inner.traverse(o => { if (o.isMesh) for (const mm of [].concat(o.material)) { mm.transparent = true; mm.opacity = 0.6; mm.depthWrite = false; if (mm.emissive) { mm.emissive.setRGB(0.1, 0.45, 0.6); mm.userData.em = mm.emissive.clone(); } } }); mobs.push(m); c.mobs.push(m); }
    ROAMS.push(c); PV.ambush = c; snd('drone', 0.7); }, 2200); }
// ---------- ночная оборона, пока пилот чинит ----------
function pkWave() { const [wx, , wz] = pkSite('wreck'); PV.wave++; const n = PV.wave < 3 ? 3 : 4, a0 = Math.random() * 6.28;
  const c = { id: 'pk_w' + PV.wave, name: 'Снежный перевал', x: wx, z: wz, type: 'frost', mix: Array.from({ length: n }, (_, i) => PV.wave >= 3 && i === 0 ? 'ape' : i === 1 ? 'frostar' : 'frost'), n, lvl: [8, 9], roam: true, noRespawn: true, mobs: [] };
  for (let i = 0; i < n; i++) { const m = mkMob(c, i); if (!m) continue; pkFrostTint(m); const a = a0 + i * 0.5, r = 60 + i * 3; let x = wx + Math.cos(a) * r, z = wz + Math.sin(a) * r; if (!landAt(x, z)) { x = wx + Math.cos(a) * 35; z = wz + Math.sin(a) * 35; }
    m.x = x; m.z = z; m.home = [wx, wz]; m.g.position.set(x, groundY(x, z), z); m.state = 'chase'; m.aggroT = 60; mobs.push(m); c.mobs.push(m); }
  ROAMS.push(c); toast(`Волна ${PV.wave}: идут с ${['севера', 'востока', 'юга', 'запада'][Math.floor(((a0 % 6.28) / 6.28) * 4) % 4]}!`); if (SND.ready) snd('roar_s', 0.6, 0.9); }
function pkYeti() { const [wx, , wz] = pkSite('wreck'); const c = { id: 'pk_yeti', name: 'Снежный перевал', x: wx + 50, z: wz - 40, type: 'yeti', n: 1, lvl: [10, 10], roam: true, noRespawn: true, mobs: [] };
  const m = mkMob(c, 0); if (!m) return; pkFrostTint(m); m.x = wx + 45; m.z = wz - 35; m.home = [wx, wz]; m.g.position.set(m.x, groundY(m.x, m.z), m.z); m.state = 'chase'; m.aggroT = 99; m.elite = true; mobs.push(m); c.mobs.push(m); ROAMS.push(c); PV.yeti = m;
  const mp = [m.x, groundY(m.x, m.z), m.z]; cutPlay([{ from: offP(mp, 14, 6, 14), to: offP(mp, 9, 4, 9), look: offP(mp, 0, 4, 0), dur: 3.5, who: 'pilot', line: 'Что это, чёрт возьми?! Оно больше вертолёта!', fn: () => { if (SND.ready) snd('roar_ape', 1, 0.6); P.shake = 0.6; } },
    { from: offP(mp, 9, 4, 9), look: offP(mp, 0, 4.5, 0), dur: 3, who: 'eho', line: 'Снежный исполин. Бей по ногам, уходи от рывка. Пилоту осталось немного.' }], null); }
function pkRepairDone() { const k = STORY.pk; k.st = 6; saveGame(); for (const m of mobs) if (m.camp && m.camp.pk && !m.dead && Math.hypot(m.x - hero.position.x, m.z - hero.position.z) < 120) { m.state = 'flee'; m.fleeT = 6; }
  const [wx, wy, wz] = pkSite('wreck'), W = [wx, wy, wz];
  cutPlay([
    { from: offP(W, 14, 5, 12), to: offP(W, 10, 4, 9), look: offP(W, 0, 2, 0), dur: 4, who: 'pilot', line: 'Турбина держит! Седьмой, на борт, быстро!', fn: () => { pkWreck(false); HELI.mode = 'idle'; heliSound(true); }, must: true },
    { from: offP(W, -8, 3, 12), look: offP(W, 0, 2, 0), dur: 3.5, fn: () => { hero.visible = false; if (PV.pilot) PV.pilot.visible = false; snd('door_c', 0.8, 0.8); }, must: true, who: 'eho', line: 'Курс на базу. Не смотри вниз. Шучу. Смотри.' },
    { from: offP(W, -20, 8, 26), to: offP(W, -30, 40, 50), look: () => [HELI.g.position.x, HELI.g.position.y + 2, HELI.g.position.z], dur: 5, fn: () => { HELI.mode = 'up'; HELI.t = 0; } },
    { from: offP(W, -30, 40, 50), look: () => [HELI.g.position.x, HELI.g.position.y + 2, HELI.g.position.z], dur: 1.6, fade: true, title: 'БАЗА «ГРАНЬ»<small>ПЛАВУЧАЯ ПЛАТФОРМА «ГРАНЬ-4»</small>', fn: () => heliSound(false), must: true },
  ], () => { STORY.pk.done = 1; hero.visible = true; evacBase(); });
}
// ---------- вертолёт: обломки, полёт, крушение ----------
function pkWreck(on) { if (!HELI.g) buildHeli(); const g = HELI.g, [wx, wy, wz] = pkSite('wreck'); g.visible = true; g.position.set(wx, wy + (on ? 0.6 : 0), wz); g.rotation.set(0, 0.9, on ? 0.55 : 0); HELI.rotor.visible = !on; HELI.land = [wx, wz]; if (on) HELI.mode = 'off'; PV.wreckOn = on; }
function cutCrash() {
  pkBuild(); const [wx, wy, wz] = pkSite('wreck'), W = [wx, wy, wz]; const A = [wx - 380, wy + 150, wz + 260], B = [wx + 20, wy + 40, wz - 20];
  const H = () => [HELI.g.position.x, HELI.g.position.y + 1.5, HELI.g.position.z];
  const fly = (a, b, T, crash) => { HELI.land = [wx, wz]; HELI.path = { a, b, T, t: 0, crash }; HELI.mode = 'fly'; HELI.g.visible = true; HELI.rotor.visible = true; };
  cutPlay([
    { from: () => offP(H(), -26, 8, 18), look: H, dur: 6, fade: false, title: 'ЧАС СПУСТЯ<small>НАД СЕВЕРНЫМ ХРЕБТОМ</small>', fn: () => { hero.visible = false; placeHero(wx - 2, wy + 0.3, wz + 6, 0); fly(A, [wx - 120, wy + 110, wz + 80], 14, false); heliSound(true); }, must: true },
    { from: () => offP(H(), -18, 5, 14), look: H, dur: 6, who: 'pilot', line: 'Седьмой, это капитан Ильин. Идём над хребтом, болтанка. Пристегнись, если найдёшь чем.' },
    { from: () => offP(H(), 12, 3, -10), look: H, dur: 4, who: 'eho', line: 'Вибрация в турбине растёт. Это не погода. Капитан...', fn: () => { snd('imp_metal', 0.9, 0.6); P.shake = 0.4; } },
    { from: () => offP(H(), 14, 6, 16), look: H, dur: 5, who: 'pilot', line: 'Отказ двигателя! Теряем высоту! Держись!', fn: () => { snd('boom', 0.8, 1.2); fly(HELI.g.position.toArray(), B, 5.5, true); }, must: true },
    { from: () => offP(W, 40, 24, 30), look: H, dur: 5.4 },
    { from: offP(W, 40, 24, 30), look: offP(W, 0, 1, 0), dur: 2.2, fade: true, title: 'КРУШЕНИЕ', fn: () => { snd('boom', 1, 0.7); snd('imp_metal', 1, 0.5); P.shake = 1; heliSound(false); pkWreck(true); burst(wx, wy + 2, wz, 50, [0.4, 0.4, 0.4], 7, 6); }, must: true },
    { from: offP(W, -4, 1.4, 9), to: offP(W, -3, 2.4, 8), look: offP(W, 0, 1.2, 0), dur: 4, title: 'СНЕЖНЫЙ ПЕРЕВАЛ<small>ГЛАВА 1 · ЧАСТЬ 2</small>', who: 'eho', line: 'Седьмой. Седьмой! Пульс есть. Костюм цел. Вставай.', fn: () => { hero.visible = true; QUEST.step = 7; STORY.pk = STORY.pk || pkNew(); updateQuestUI(); DAY.t = Math.floor(DAY.t / DAY.len) * DAY.len + DAY.len * 0.12; }, must: true },
    { from: offP(W, -3, 2.4, 8), look: () => [PV.px, pkY(PV.px, PV.pz) + 1.6, PV.pz], dur: 4, who: 'pilot', line: 'Эй, искатель! Сюда, к машине. Поговорим, пока не стемнело.' },
  ], () => { hero.visible = true; QUEST.step = 7; STORY.pk = STORY.pk || pkNew(); updateQuestUI(); saveGame(); });
}
const pkNew = () => ({ st: 0, bat: 0, fuel: 0, blade: 0, parts: 0, ant: 0, rep: 0, crates: {}, cans: {}, shards: {} });
function pkRespawn() { const k = STORY.pk || {}; let best = pkSite('wreck'), bd = 1e9; const p = hero.position;
  for (const f of PV.fires) { const d = Math.hypot(f.x - p.x, f.z - p.z); if (d < bd) { bd = d; best = [f.x + 2, 0, f.z + 2]; } } return [best[0], best[2]]; }
// ---------- текст и цель задания ----------
function pkQuestText() { const k = STORY.pk || pkNew(), s = k.st;
  if (s === 0) return 'Поговори с пилотом у обломков вертолёта';
  if (s === 1) return `Найди детали для ремонта: аккумулятор ${k.bat ? '✓' : '·'} · топливо ${k.fuel || 0}/3 · лопасть ${k.blade ? '✓' : '·'} · запчасти ${Math.min(6, k.parts || 0)}/6`;
  if (s === 2) return 'Неси детали пилоту к вертолёту';
  if (s === 3) return k.ant ? (PV.ambush && PV.ambush.mobs.some(m => !m.dead) ? 'Отбейся от засады на вершине' : 'Возвращайся к пилоту') : 'Поставь ретранслятор на вершине пика (джетпак, кристаллы по склонам)';
  if (s === 4) return 'Возвращайся к пилоту: сигнал есть';
  if (s === 8) return 'Найди бортовой самописец в Ледяном ущелье (запад). Берегись сосулек';
  if (s === 5) return `Прикрой пилота: ремонт ${Math.floor(k.rep || 0)}%` + (PV.yeti && !PV.yeti.dead ? ' · убей исполина' : '');
  return 'Взлёт';
}
function pkTarget() { const k = STORY.pk; if (!k || !PV.built) return null; const s = k.st, p = hero.position;
  const pil = () => [PV.px, PV.pz, 'Пилот'];
  if (s === 0 || s === 2 || s === 4) return pil();
  if (s === 1) { const opts = []; if (!k.bat) opts.push([...pkSite('station').filter((_, i) => i !== 1), 'Метеостанция']); if ((k.fuel || 0) < 3) opts.push([...pkSite('camp').filter((_, i) => i !== 1), 'Лагерь геологов']); if (!k.blade) opts.push([...pkSite('lake').filter((_, i) => i !== 1), 'Контейнер на озере']);
    if ((k.parts || 0) < 6) for (const c of PV.crates) if (!k.crates[c.i]) opts.push([c.x, c.z, 'Ящик с запчастями']);
    let best = null, bd = 1e9; for (const o of opts) { const d = Math.hypot(o[0] - p.x, o[1] - p.z); if (d < bd) { bd = d; best = o; } } return best; }
  if (s === 3) { if (!k.ant) { const [x, , z] = pkSite('peak'); return [x, z, 'Вершина']; } if (PV.ambush && PV.ambush.mobs.some(m => !m.dead)) return null; return pil(); }
  if (s === 8 && PV.boxP) { const [ex, ez] = PV.gp(0.02); return Math.hypot(ex - p.x, ez - p.z) > 40 && Math.hypot(PV.boxP[0] - p.x, PV.boxP[1] - p.z) > 60 ? [ex, ez, 'Вход в ущелье'] : [PV.boxP[0], PV.boxP[1], 'Самописец']; }
  if (s === 5) { if (PV.yeti && !PV.yeti.dead) return [PV.yeti.x, PV.yeti.z, 'Исполин']; const [x, , z] = pkSite('wreck'); return [x, z, 'Вертолёт']; }
  return null; }
// ---------- карта перевала ----------
function pkMapBase() { const N = 256, c = document.createElement('canvas'); c.width = c.height = N; const x = c.getContext('2d'), im = x.createImageData(N, N);
  for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { const wx = PV.X + (i + 0.5) / N * PV.N, wz = PV.Z + (1 - (j + 0.5) / N) * PV.N, h = pkY(wx, wz), sh = (pkY(wx + 3, wz + 3) - h) * 0.06, k = (j * N + i) * 4; let r, g, b;
    if (pkLake(wx, wz)) { r = 150; g = 200; b = 225; } else if (pkSlope(wx, wz) > 0.65) { r = 110; g = 114; b = 122; } else { const t = Math.min(1, h / 160); r = 228 - t * 40; g = 233 - t * 40; b = 240 - t * 30; }
    const s = Math.max(0.6, Math.min(1.25, 1 - sh)); im.data[k] = r * s; im.data[k + 1] = g * s; im.data[k + 2] = b * s; im.data[k + 3] = 255; }
  x.putImageData(im, 0, 0); x.fillStyle = 'rgba(40,80,50,.55)'; for (const p of PV.pinePts || []) { x.beginPath(); x.arc((p[0] - PV.X) / PV.N * N, (1 - (p[2] - PV.Z) / PV.N) * N, 1.1, 0, 7); x.fill(); } PV.base = c; }
function drawPeakMap(cw, dpr) { const g = mctx, p = hero.position; if (!PV.base) return; const span = bigMap ? PV.N : 260, cx = bigMap ? PV.X + PV.N / 2 : p.x, cz = bigMap ? PV.Z + PV.N / 2 : p.z, kk = cw / span;
  mapXf = { indoor: true, space: 'out', cx, cz: cz, kk, cw, peak: true };
  const X = x => cw / 2 + (x - cx) * kk, Y = z => cw / 2 - (z - cz) * kk;
  g.fillStyle = '#5d6670'; g.fillRect(0, 0, cw, cw); g.imageSmoothingEnabled = true; g.drawImage(PV.base, X(PV.X), Y(PV.Z + PV.N), PV.N * kk, PV.N * kk);
  const ic = (x, z, t, col) => { const r = (bigMap ? 9 : 7) * dpr; g.fillStyle = col; g.strokeStyle = '#0b0f1a'; g.lineWidth = 2 * dpr; g.beginPath(); g.arc(X(x), Y(z), r, 0, 7); g.fill(); g.stroke(); g.fillStyle = '#fff'; g.font = `800 ${Math.round(r * 1.2)}px system-ui`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(t, X(x), Y(z) + dpr); };
  const k = STORY.pk || pkNew(); const S2 = id => pkSite(id);
  ic(S2('wreck')[0], S2('wreck')[2], '✈', '#f5d547'); ic(S2('station')[0], S2('station')[2], k.bat ? '✓' : '🔋', k.bat ? '#5a6' : '#ff9f40'); ic(S2('camp')[0], S2('camp')[2], (k.fuel || 0) >= 3 ? '✓' : '⛽', (k.fuel || 0) >= 3 ? '#5a6' : '#ff9f40');
  ic(S2('lake')[0], S2('lake')[2], k.blade ? '✓' : '⚒', k.blade ? '#5a6' : '#ff9f40'); ic(S2('peak')[0], S2('peak')[2], k.ant ? '✓' : '▲', k.ant ? '#5a6' : '#9fb3ff'); if (PV.boxP && (k.st === 8 || k.box)) ic(PV.boxP[0], PV.boxP[1], k.box ? '✓' : '📦', k.box ? '#5a6' : '#ff7a1a');
  for (const c of PV.crates) if (!k.crates[c.i] && k.st >= 1) { g.fillStyle = '#ffd23a'; g.strokeStyle = '#5a3500'; g.lineWidth = 1.5 * dpr; g.fillRect(X(c.x) - 4 * dpr, Y(c.z) - 3 * dpr, 8 * dpr, 6 * dpr); g.strokeRect(X(c.x) - 4 * dpr, Y(c.z) - 3 * dpr, 8 * dpr, 6 * dpr); }
  for (const f of PV.fires) { g.fillStyle = '#ff8a2a'; g.beginPath(); g.arc(X(f.x), Y(f.z), 3 * dpr, 0, 7); g.fill(); }
  for (const m of mobs) { if (m.dead || !m.g.visible || m.x < PV.X - 50) continue; if (!bigMap && Math.hypot(m.x - p.x, m.z - p.z) > span / 2) continue; g.fillStyle = m.elite ? '#ffc233' : m.tk === 'ghost' ? '#6ff' : '#ff4d6a'; g.beginPath(); g.arc(X(m.x), Y(m.z), (m.elite ? 3.6 : 2.6) * dpr, 0, 7); g.fill(); }
  if (mark && mark.space === 'out' && mark.x > PV.X - 50) drawMarkAt(X(mark.x), Y(mark.z), cw, dpr);
  if (!bigMap) { const va = Math.PI + camYaw; g.save(); g.translate(X(p.x), Y(p.z)); g.rotate(va); g.fillStyle = 'rgba(255,255,255,.18)'; g.beginPath(); g.moveTo(0, 0); g.arc(0, 0, cw * 0.32, -Math.PI / 2 - 0.5, -Math.PI / 2 + 0.5); g.closePath(); g.fill(); g.restore(); }
  const a = 8 * dpr; g.save(); g.translate(X(p.x), Y(p.z)); g.rotate(heroYaw); g.fillStyle = '#e8262b'; g.strokeStyle = '#fff'; g.lineWidth = 2 * dpr; g.beginPath(); g.moveTo(0, -a); g.lineTo(a * 0.7, a * 0.7); g.lineTo(-a * 0.7, a * 0.7); g.closePath(); g.fill(); g.stroke(); g.restore();
  if (bigMap) { g.fillStyle = '#1a2230'; g.font = `800 ${Math.round(12 * dpr)}px system-ui`; g.textAlign = 'left'; g.fillText('СНЕЖНЫЙ ПЕРЕВАЛ', 10 * dpr, 18 * dpr); } }
// ---------- холод ----------
function pkColdUI(on) { let el = $('coldB'); if (!el) { el = document.createElement('div'); el.id = 'coldB'; el.style.cssText = 'position:fixed;left:50%;top:calc(env(safe-area-inset-top) + 8px);transform:translateX(-50%);z-index:12;padding:4px 10px;border-radius:12px;background:rgba(12,18,28,.62);border:1px solid rgba(255,255,255,.14);color:#cfeaff;font:700 12px system-ui;pointer-events:none;display:none;align-items:center;gap:6px'; el.innerHTML = '❄ <span style="display:inline-block;width:90px;height:7px;border-radius:4px;background:rgba(255,255,255,.15);overflow:hidden"><i style="display:block;height:100%;width:100%;background:linear-gradient(90deg,#5fb4ff,#bfe8ff)"></i></span><b>100%</b>'; document.body.appendChild(el); }
  el.style.display = on ? 'flex' : 'none'; return el; }
// ---------- главный цикл перевала ----------
function updatePeaks(dt) {
  const p = hero.position, on = p.x > PV.X - 300 && !P.indoors;
  if (on && !PV.built) pkBuild();
  if (on !== PV.on) { PV.on = on; if (PV.g) PV.g.visible = true; if (PV.snow) PV.snow.visible = on; }
  if (PV.pilot) { PV.pilot.visible = on && QUEST.step === 7 && (!CUT.on || hero.visible || pkSt() !== 6); if (PV.talkA) { PV.talkA.x = PV.px; PV.talkA.z = PV.pz; PV.talkA.y = pkY(PV.px, PV.pz); } }
  else if (on && heroModel) pkPilot();
  const el = pkColdUI(on && !CUT.on && QUEST.step === 7);
  if (!on) return;
  // границы карты
  const m = 14; p.x = Math.max(PV.X + m, Math.min(PV.X + PV.N - m, p.x)); p.z = Math.max(PV.Z + m, Math.min(PV.Z + PV.N - m, p.z));
  // снег и туман
  if (PV.snow) { PV.snow.position.set(camera.position.x, camera.position.y - 14, camera.position.z); const a = PV.snow.geometry.attributes.position; if (FXQ > 0) { for (let i = 0; i < a.count; i++) { let y = a.getY(i) - dt * (2.2 + (i % 5) * 0.3); if (y < 0) y += 36; a.setY(i, y); a.setX(i, a.getX(i) + Math.sin(mobT * 0.7 + i) * dt * 0.6); } a.needsUpdate = true; } PV.snow.visible = FXQ > 0; }
  for (const f of PV.fires) { f.fl.scale.y = 0.85 + Math.sin(mobT * 9 + f.x) * 0.15; f.L.intensity = 1.2 + Math.sin(mobT * 13 + f.z) * 0.25; }
  for (const s of PV.shards) { if (!s.s.visible) continue; s.s.rotation.y += dt * 2; s.s.position.y = s.y + 0.9 + Math.sin(mobT * 2 + s.i) * 0.15; if ((STORY.pk && STORY.pk.shards[s.i]) || Math.hypot(s.x - p.x, s.z - p.z) < 1.6 && Math.abs(s.y - p.y) < 3) { if (!(STORY.pk && STORY.pk.shards[s.i])) { if (STORY.pk) STORY.pk.shards[s.i] = 1; P.fuel = Math.min(100, P.fuel + 10); snd('glass', 0.6, 1.3); toast('💎 Осколок кристалла: +2 к топливу джетпака'); } s.s.visible = false; } }
  // дым от обломков
  if (PV.wreckOn) { PV.smokeT -= dt; if (PV.smokeT <= 0) { PV.smokeT = 0.25; const [wx, wy, wz] = pkSite('wreck'); burst(wx + 0.5, wy + 2.4, wz, 2, [0.25, 0.25, 0.27], 0.6, 2.5); } }
  // вертолёт: полёт по траектории
  if (HELI.g && HELI.mode === 'fly' && HELI.path) { const P2 = HELI.path; P2.t += dt; const k = Math.min(1, P2.t / P2.T), e = P2.crash ? k * k : k; const g = HELI.g;
    g.position.set(P2.a[0] + (P2.b[0] - P2.a[0]) * e, P2.a[1] + (P2.b[1] - P2.a[1]) * e, P2.a[2] + (P2.b[2] - P2.a[2]) * e);
    if (P2.crash) { g.rotation.y += dt * (2 + k * 5); g.rotation.z = Math.sin(mobT * 6) * 0.2 + k * 0.4; if (Math.random() < dt * 30) burst(g.position.x, g.position.y + 2, g.position.z, 3, [0.3, 0.3, 0.3], 2, 2); if (Math.random() < dt * 8) burst(g.position.x, g.position.y + 2.5, g.position.z, 2, [1, 0.55, 0.2], 3, 2); }
    else g.rotation.set(0.12, Math.atan2(P2.b[0] - P2.a[0], P2.b[2] - P2.a[2]), Math.sin(mobT) * 0.05);
    }
  if (QUEST.step !== 7 || !STORY.pk || CUT.on) { el.style.display = 'none'; return; }
  const k = STORY.pk;
  // холод: костюм греет недолго, у костров и вертолёта тепло
  let warm = false; for (const f of PV.fires) if (Math.hypot(f.x - p.x, f.z - p.z) < 9) warm = true; { const [wx, , wz] = pkSite('wreck'); if (Math.hypot(wx - p.x, wz - p.z) < 10) warm = true; }
  P.cold = P.cold === undefined ? 100 : P.cold; P.cold = warm ? Math.min(100, P.cold + dt * 12) : Math.max(0, P.cold - dt * (isNight() ? 0.55 : 0.33) * (P.jetting ? 1.6 : 1));
  if (P.cold <= 0 && P.hp > 0) { PV.coldT -= dt; if (PV.coldT <= 0) { PV.coldT = 2; hurt(4, 'холод'); sayOnce('pk_cold', 'eho', 'Костюм остыл. Ты замерзаешь. Найди костёр, они отмечены на карте оранжевым.'); } }
  if (P.cold < 30) sayOnce('pk_cold30', 'eho', 'Температура костюма падает. Скоро понадобится огонь.');
  el.querySelector('i').style.width = P.cold + '%'; el.querySelector('i').style.background = P.cold < 25 ? 'linear-gradient(90deg,#ff5a5a,#ffb0a0)' : ''; el.querySelector('b').textContent = Math.round(P.cold) + '%' + (warm ? ' 🔥' : '');
  // засада на вершине
  if (k.st === 3 && k.ant && !PV.ambPend && (!PV.ambush || PV.ambush.mobs.every(m => m.dead))) { k.st = k.box ? 4 : 8; PV.dishL.intensity = 2; updateQuestUI(); if (k.st === 8) { say('pilot', 'Седьмой, слышу базу! Но они требуют код опознавания, иначе ПВО платформы собьёт нас. Код в бортовом самописце.'); setTimeout(() => say('pilot', 'Самописец вылетел при падении. Маячок пищит на западе, в ледяном ущелье. Осторожно, там сосульки с меня ростом.'), 600); } else say('pilot', 'Седьмой, слышу базу! Возвращайся, начинаем.'); gainXP(120); saveGame(); }
  // сосульки в ущелье: тень, потом падение
  if (PV.ice) for (const c of PV.ice) { c.cd -= dt; if (c.t < 0 && c.cd <= 0 && Math.hypot(c.x - p.x, c.z - p.z) < 3.2) { c.t = 0; snd('creak', 0.6, 1.4, c.x, c.z); } if (c.t >= 0) { c.t += dt; c.sh.material.opacity = Math.min(0.5, c.t * 0.7); c.ic.position.y = c.y + 14 - Math.max(0, c.t - 0.75) ** 2 * 40; if (c.ic.position.y <= c.y + 1.2) { burst(c.x, c.y + 0.6, c.z, 20, [0.8, 0.93, 1], 5, 3); snd('glass2', 0.8, 0.7, c.x, c.z); if (Math.hypot(c.x - p.x, c.z - p.z) < 1.8 && p.y < c.y + 3) hurt(24, 'сосулька'); c.t = -1; c.cd = 6; c.ic.position.y = c.y + 14; c.sh.material.opacity = 0; } } }
  if (k.ant && PV.dishL) PV.dishL.intensity = (mobT % 1.2) < 0.15 ? 2.5 : 0;
  // оборона
  if (k.st === 5) { const before = k.rep; k.rep = Math.min(100, k.rep + dt * 100 / 180); PV.waveT -= dt; if (PV.waveT <= 0 && k.rep < 96) { PV.waveT = 32; pkWave(); }
    if (before < 70 && k.rep >= 70 && !PV.yeti) pkYeti();
    if (Math.floor(before / 25) !== Math.floor(k.rep / 25) && k.rep < 100) say('pilot', ['', 'Четверть готова! Держи их!', 'Половина! Турбина схватывает!', 'Почти! Ещё немного!'][Math.floor(k.rep / 25)] || 'Держись!');
    if (Math.floor(before) !== Math.floor(k.rep)) updateQuestUI();
    if (k.rep >= 100 && (!PV.yeti || PV.yeti.dead)) pkRepairDone(); }
}
// туман и свет на перевале: холоднее и белее
function pkFog(night) { if (!PV.on || P.indoors) return; _tmpC.setRGB(0.78, 0.82, 0.88).lerp(_cNight, night * 0.85); scene.fog.color.copy(_tmpC); if (scene.background && scene.background.isColor) scene.background.copy(_tmpC); scene.fog.near = 40; scene.fog.far = (CUT.on ? 700 : 330) - night * 120; skyMesh.material.color.setRGB(0.82, 0.86, 0.92).lerp(_skyN, night * 0.9); }

// ================= ИСПЫТАНИЯ РЕЛИКВИЙ: печать снимается только после трёх святилищ у логова =================
const TRIAL = {
  ruins:  { n: 'Обелиски Пустых',   act: 'Зажечь обелиск',     done: 'Обелиск горит',  col: 0x66ccff, kind: 'obelisk', mobs: ['skel', 'archer', 'skel'], lvl: [1, 2],
    say: ['Обелиск помнит Искателя номер два. Его имя выбито у основания.', 'Второй огонь. Пустые слышат его, как мы слышим колокол.', 'Три огня. Печать на Оке ослабла. Иди к руинам.'] },
  lake:   { n: 'Жемчуг озера',      act: 'Забрать жемчужину',  done: 'Жемчужина взята', col: 0x55ff99, kind: 'pearl', mobs: ['toad', 'toad'], lvl: [3, 3],
    say: ['Жемчуг тёплый. Жабы стерегут его, как кладку.', 'Вторая. Озеро шепчет. Не слушай его.', 'Три жемчужины. Слеза откликнулась. Она у костра на берегу.'] },
  castle: { n: 'Гербы застав',      act: 'Снять герб',         done: 'Герб снят',       col: 0xff5a5a, kind: 'crest', mobs: ['skel2', 'archer', 'skel2'], lvl: [4, 4],
    say: ['Герб ордена Печати. Рыцари клялись на нём, что не пустят никого к замку.', 'Второй герб. Они дерутся за знамя, как живые.', 'Три герба. Печать рыцаря больше никому не служит. Забери её.'] },
  snow:   { n: 'Сигнальные огни',   act: 'Зажечь сигнальный костёр', done: 'Огонь горит', col: 0xbfe6ff, kind: 'beacon', mobs: ['ape', 'skel2'], lvl: [5, 5],
    say: ['Сигнальный огонь. Отсюда Матвей звал помощь, которая не пришла.', 'Второй огонь. Громилы идут на свет. Будь готов.', 'Три огня. Сердце холода проснулось. Оно у костра в снегах.'] },
};
const SHRINES = [];
const trialN = id => (STORY.trials && STORY.trials[id] ? STORY.trials[id].filter(Boolean).length : 0);
const trialDone = id => !TRIAL[id] || trialN(id) >= 3;
function shrineMesh(T) { const g = new THREE.Group(), st = new THREE.MeshLambertMaterial({ color: 0x8a847a }), glowM = new THREE.MeshBasicMaterial({ color: T.col, transparent: true, opacity: 0.9 });
  const base = new THREE.Mesh(new THREE.CylinderGeometry(1.4, 1.7, 0.5, 8), st); base.position.y = 0.25; g.add(base); let tok, fire;
  if (T.kind === 'obelisk') { const ob = new THREE.Mesh(new THREE.BoxGeometry(0.9, 4.4, 0.9), st); ob.position.y = 2.7; ob.scale.set(1, 1, 1); g.add(ob); const tip = new THREE.Mesh(new THREE.ConeGeometry(0.65, 0.9, 4), st); tip.position.y = 5.35; tip.rotation.y = Math.PI / 4; g.add(tip); fire = new THREE.Mesh(new THREE.ConeGeometry(0.4, 1.3, 7), glowM); fire.position.y = 6.3; }
  else if (T.kind === 'pearl') { const sh = new THREE.Mesh(new THREE.SphereGeometry(0.9, 12, 8, 0, Math.PI * 2, 0, Math.PI / 2), new THREE.MeshLambertMaterial({ color: 0xd8d0c2, side: THREE.DoubleSide })); sh.rotation.x = Math.PI; sh.position.y = 1.2; g.add(sh); tok = new THREE.Mesh(new THREE.SphereGeometry(0.3, 14, 10), new THREE.MeshLambertMaterial({ color: 0xf4fff8, emissive: T.col, emissiveIntensity: 0.5 })); tok.position.y = 1.0; }
  else if (T.kind === 'crest') { const post = new THREE.Mesh(new THREE.CylinderGeometry(0.1, 0.12, 4, 6), new THREE.MeshLambertMaterial({ color: 0x5a3c22 })); post.position.y = 2.2; g.add(post); tok = new THREE.Mesh(new THREE.CylinderGeometry(0.75, 0.75, 0.1, 3), new THREE.MeshLambertMaterial({ color: 0xb02a2a, emissive: 0x300808 })); tok.rotation.x = Math.PI / 2; tok.rotation.y = Math.PI; tok.position.set(0, 3.1, 0.14); }
  else { for (let i = 0; i < 5; i++) { const l = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.12, 1.8, 5), new THREE.MeshLambertMaterial({ color: 0x4a3020 })); l.position.set(Math.cos(i * 1.26) * 0.35, 1.2, Math.sin(i * 1.26) * 0.35); l.rotation.set(Math.sin(i * 1.26) * 0.4, 0, -Math.cos(i * 1.26) * 0.4); g.add(l); } fire = new THREE.Mesh(new THREE.ConeGeometry(0.7, 2.2, 7), new THREE.MeshBasicMaterial({ color: 0xffa030 })); fire.position.y = 2.6; }
  if (tok) g.add(tok); if (fire) { fire.visible = false; g.add(fire); }
  const L = new THREE.PointLight(T.col, 0, 14, 2); L.position.y = 3; g.add(L); const beam = new THREE.Mesh(new THREE.CylinderGeometry(0.35, 0.35, 30, 8, 1, true), new THREE.MeshBasicMaterial({ color: T.col, transparent: true, opacity: 0.18, depthWrite: false, side: THREE.DoubleSide })); beam.position.y = 15; g.add(beam);
  return { g, tok, fire, L, beam }; }
function buildShrines() {
  if (SHRINES.length) return; STORY.trials = STORY.trials || {};
  for (const id of Object.keys(TRIAL)) { const c = CAMPS.find(q => q.id === id); if (!c || c.x === undefined) continue; const T = TRIAL[id]; STORY.trials[id] = STORY.trials[id] || [0, 0, 0];
    let k = 0; const a0 = hash(id.length, id.charCodeAt(0), 3) * 6.28;
    for (let t = 0; t < 400 && k < 3; t++) { const a = a0 + k * 2.1 + (t % 9) * 0.17, r = 100 + Math.floor(t / 9) * 7 + k * 14, x = c.x + Math.cos(a) * r, z = c.z + Math.sin(a) * r;
      if (!landAt(x, z) || !landAt(x + 4, z) || !landAt(x, z + 4) || x < 30 || z < 30 || x > S - 30 || z > S - 30) continue;
      if (sectorOf(x, z) !== sectorOf(c.x, c.z)) continue;
      if (CAMPS.some(q => q.x !== undefined && Math.hypot(q.x - x, q.z - z) < 45) || SHRINES.some(s => Math.hypot(s.x - x, s.z - z) < 55) || Math.hypot(x - spawn[0], z - spawn[1]) < 60) continue;
      const i = k++, y = groundY(x, z), m = shrineMesh(T); m.g.position.set(x, y, z); scene.add(m.g); colCirc(x, z, 1.4, y - 1, y + (T.kind === 'obelisk' ? 5.5 : 1.5));
      const sh = { id, i, x, z, y, m, T, guards: null }; SHRINES.push(sh); shrineLook(sh);
      act(x, z, y, T.act, () => !P.indoors && QUEST.step >= 3 && !STORY.relics[id] && !STORY.trials[id][i], () => shrineUse(sh), 3.4); } }
}
function shrineLook(sh) { const on = STORY.trials && STORY.trials[sh.id] && STORY.trials[sh.id][sh.i], m = sh.m, open = QUEST.step >= 3 && !STORY.relics[sh.id];
  if (m.fire) m.fire.visible = !!on; if (m.tok) m.tok.visible = !on; m.L.intensity = on ? 1.6 : open ? 0.5 : 0; m.beam.visible = open && !on; }
function shrineGuards(sh) { const T = sh.T, c = { id: 'tr_' + sh.id + sh.i, name: T.n, x: sh.x, z: sh.z, type: T.mobs[0], mix: T.mobs, n: T.mobs.length, lvl: T.lvl, roam: true, noRespawn: true, mobs: [] };
  for (let i = 0; i < c.n; i++) { const m = mkMob(c, i); if (!m) continue; const a = i * 2.1 + Math.random(), r = 14 + Math.random() * 6; let x = sh.x + Math.cos(a) * r, z = sh.z + Math.sin(a) * r; if (!landAt(x, z)) { x = sh.x + 6; z = sh.z; }
    m.x = x; m.z = z; m.home = [sh.x, sh.z]; m.g.position.set(x, groundY(x, z), z); m.state = 'chase'; m.aggroT = 20; mobs.push(m); c.mobs.push(m); }
  ROAMS.push(c); sh.guards = c; if (SND.ready) snd(sh.T.mobs[0] === 'ape' ? 'roar_ape' : sh.T.mobs[0] === 'toad' ? 'frog' : 'skel_v', 0.7, 1, sh.x, sh.z); }
function shrineUse(sh) { const alive = sh.guards ? sh.guards.mobs.filter(m => !m.dead).length : 0; if (alive) return toast(`Стражи святилища ещё живы: ${alive}`);
  STORY.trials[sh.id][sh.i] = 1; shrineLook(sh); const n = trialN(sh.id); if (SND.ready) { snd(sh.T.kind === 'pearl' ? 'glass2' : sh.T.kind === 'crest' ? 'imp_metal' : 'fire', 0.8, 0.9); snd('bell', 0.35, 0.7 + n * 0.15); }
  burst(sh.x, sh.y + 3, sh.z, 30, [((sh.T.col >> 16) & 255) / 255, ((sh.T.col >> 8) & 255) / 255, (sh.T.col & 255) / 255], 4, 5); gainXP(15 + 5 * n); addCoins(25);
  toast(`${sh.T.n}: ${n}/3`); say(n === 3 ? 'matvey' : 'eho', sh.T.say[n - 1]);
  if (n === 3) { const c = CAMPS.find(q => q.id === sh.id); if (c && c.partObj) { if (QUEST.cleared[sh.id] && !(QUEST.taken && QUEST.taken[sh.id])) { c.partObj.visible = true; toast(`Печать снята: ${RELICS[sh.id].name} ждёт у костра логова`); } else toast(`Печать снята. Зачисти «${c.name}», и реликвия появится у костра`); } }
  updateQuestUI(); saveGame(); }
function updateShrines(dt) {
  if (true) return; // святилища старого сюжета отключены
  if (!SHRINES.length) { if (typeof CAMPS !== 'undefined' && CAMPS[0] && CAMPS[0].x !== undefined && mobProto.skel) buildShrines(); return; }
  if (P.indoors) return; const p = hero.position, t = performance.now() / 1000;
  for (const sh of SHRINES) { const done = STORY.trials[sh.id][sh.i], open = QUEST.step >= 3 && !STORY.relics[sh.id]; if (sh.open !== open) { sh.open = open; shrineLook(sh); }
    if (!open || done) { if (done && sh.m.fire) sh.m.fire.scale.y = 0.85 + Math.sin(t * 9 + sh.x) * 0.15; continue; }
    if (sh.m.tok) sh.m.tok.position.y += Math.sin(t * 2 + sh.i) * 0.002; sh.m.beam.material.opacity = 0.14 + Math.sin(t * 2 + sh.x) * 0.06;
    const d = Math.hypot(sh.x - p.x, sh.z - p.z); if (d < 30 && !sh.guards) { shrineGuards(sh); sayOnce('shrine1', 'eho', 'Святилище. Чую стражей. Сначала они, потом печать.'); } }
}
function shrineTarget() { const p = hero.position; let best = null, bd = 1e9;
  const ids = Object.keys(TRIAL).filter(id => !STORY.relics[id]), free = ids.filter(id => !gateFor(id));
  if (!free.length && ids.length) { const g = gateFor(ids[0]); if (g && g.x !== undefined) return [g.ax, g.az, g.ice ? 'Ледяная стена' : 'Завал']; }
  for (const id of free) { const c = CAMPS.find(q => q.id === id); if (!c || c.x === undefined) continue;
    const cand = trialDone(id) ? [[c.x, c.z, RELICS[id].name]] : SHRINES.filter(s => s.id === id && !STORY.trials[id][s.i]).map(s => [s.x, s.z, TRIAL[id].n]);
    for (const q of cand) { const d = Math.hypot(q[0] - p.x, q[1] - p.z); if (d < bd) { bd = d; best = q; } } }
  return best; }
function shrineQuestText() { const parts = Object.keys(TRIAL).filter(id => !STORY.relics[id]).map(id => `${RELICS[id].name}: ${gateFor(id) ? 'перевал закрыт' : trialDone(id) ? (QUEST.cleared[id] ? 'забери у костра' : 'зачисти логово') : trialN(id) + '/3'}`);
  return `Добудь реликвии (${relicN()}/4). ` + parts.join(' · '); }

// ================= КРАТЕР: долины, завалы на перевалах, маяк цитадели =================
function sectorOf(x, z) { return 'all'; const u = x / S, v = z / S, d = 0;
  const a = Math.atan2(v - CRT.cy, u - CRT.cx), sp = SPURS.slice().sort((p, q) => p - q); let k = sp.length - 1; for (let i = 0; i < sp.length; i++) if (sp[i] <= a) k = i; return 's' + k; }
const GATES0 = [
  { id: 'castle', name: 'Завал на перевале к замку', need: 2, ice: false, act: 'Расчистить завал' },
  { id: 'snow', name: 'Ледяная стена на перевале в снега', need: 3, ice: true, act: 'Растопить ледяную стену' }];
const GATES = []; const gateOpen = g => !!(STORY.flags && STORY.flags['gate_' + g.id]);
const gateFor = id => { const g = GATES.find(q => q.id === id); return g && !gateOpen(g) ? g : null; };
function buildGates() {
  for (const g of GATES) { if (g.g) continue; const pa = PASSES.find(p => p.id === g.id), a = pa.a, R = (CRT.R - 0.008) * S, cx = CRT.cx * S + Math.cos(a) * R, cz = CRT.cy * S + Math.sin(a) * R, tx = -Math.sin(a), tz = Math.cos(a);
    g.x = cx; g.z = cz; g.ax = cx - Math.cos(a) * 9; g.az = cz - Math.sin(a) * 9; if (gateOpen(g)) continue;
    const grp = new THREE.Group(); scene.add(grp); g.g = grp; g.rocks = []; g.cols = [];
    const mat = g.ice ? new THREE.MeshLambertMaterial({ color: 0xbfe6ff, emissive: 0x1a3a55, transparent: true, opacity: 0.88 }) : new THREE.MeshLambertMaterial({ color: 0x7d746a, flatShading: true });
    for (let sOff = -58, i = 0; sOff <= 58; sOff += 4.2, i++) { const x = cx + tx * sOff + Math.cos(a) * (i % 2 ? 1.5 : -1.5), z = cz + tz * sOff + Math.sin(a) * (i % 2 ? 1.5 : -1.5), y = groundY(x, z), r = 2.6 + hash(i, g.id.length, 7) * 1.4;
      const m = new THREE.Mesh(g.ice ? new THREE.BoxGeometry(r * 1.4, r * 2.6, r * 1.1) : new THREE.DodecahedronGeometry(r, 0), mat); m.position.set(x, y + r * (g.ice ? 1.1 : 0.7), z); m.rotation.set(hash(i, 1, 9) * 3, hash(i, 2, 9) * 3, g.ice ? 0 : hash(i, 3, 9) * 3); grp.add(m); g.rocks.push(m);
      g.cols.push(colCirc(x, z, r * 0.95, y - 3, y + r * 2.2)); }
    act(g.ax, g.az, groundY(g.ax, g.az), g.act, () => !P.indoors && !gateOpen(g) && !CUT.on, () => gateUse(g), 6); }
}
function gateUse(g) { const n = relicN();
  if (n < g.need && QUEST.step < 4) { toast(`${g.name}: нужно реликвий ${g.need}, у тебя ${n}`); say('eho', g.ice ? 'Лёд держит древняя сила. Встроим в костюм ещё реликвий, и я его растоплю. Или перелети стену на джетпаке, если хватит топлива.' : 'Камни сдвинула не природа. Реликвии дадут костюму силу их раскидать. Пока соберём те, что ближе.'); return; }
  STORY.flags['gate_' + g.id] = 1; g.anim = 0; for (const c of g.cols) removeCol(c); if (SND.ready) snd('boom', 1); P.shake = Math.max(P.shake || 0, 0.8);
  for (const r of g.rocks) burst(r.position.x, r.position.y, r.position.z, 10, g.ice ? 0xcfefff : 0x8a8070, 7, 6);
  toast(g.ice ? '❄ Ледяная стена растаяла. Путь в снега открыт' : '🪨 Завал расчищен. Путь к замку открыт'); say('eho', g.ice ? 'Реликвии отозвались жаром. Снега впереди, держись у костров.' : 'Вот это толчок. Замок за перевалом, там рыцари в старых доспехах.'); saveGame(); updateQuestUI(); }
function citadelBeacon() { const c = CAMPS.find(q => q.id === 'citadel'); if (!c || !c.fortObj || CITB.m) return;
  const bb = new THREE.Box3().setFromObject(c.fortObj), x = (bb.min.x + bb.max.x) / 2, z = (bb.min.z + bb.max.z) / 2;
  const m = new THREE.Mesh(new THREE.CylinderGeometry(2.4, 4.5, 260, 12, 1, true), new THREE.MeshBasicMaterial({ color: 0xa070ff, transparent: true, opacity: 0.3, depthWrite: false, side: THREE.DoubleSide, fog: false, blending: THREE.AdditiveBlending }));
  m.position.set(x, bb.max.y + 130, z); scene.add(m); CITB.m = m; CITB.c = c; }
const CITB = { m: null };
function updateGates(dt) {
  for (const g of GATES) if (g.anim !== undefined && g.g) { g.anim += dt; for (const r of g.rocks) { r.position.y -= dt * (g.ice ? 3 : 7); r.scale.multiplyScalar(1 - dt * 0.8); } if (g.anim > 1.6) { scene.remove(g.g); g.g = null; g.anim = undefined; } }
  citadelBeacon(); if (CITB.m) { const dead = !!QUEST.cleared.citadel || (CITB.c.mobs[0] && CITB.c.mobs[0].dead); CITB.m.visible = !dead && !P.indoors; CITB.m.material.opacity = 0.26 + Math.sin(performance.now() / 700) * 0.08; }
  if (!P.indoors && hero.position.x < 4000) { const sec = sectorOf(hero.position.x, hero.position.z); if (sec !== P.lastSec) { P.lastSec = sec; } }
}

// ================= управление с ПК: мышь и клавиатура =================
const PC = { on: false };
function pcPanelOpen() { return bigMap || $('inv').classList.contains('on') || ($('menuP') && $('menuP').classList.contains('on')) || ($('diaryP') && $('diaryP').classList.contains('on')) || $('chat').classList.contains('on') || ($('settings') && $('settings').classList.contains('on')) || ($('tradeP') && $('tradeP').classList.contains('on')) || document.body.classList.contains('cut'); }
function pcOn() { if (PC.on) return; PC.on = true; document.body.classList.add('pc'); }
function pcDown(e) {
  if (e.pointerType !== 'mouse') return false; pcOn();
  if (document.pointerLockElement === canvas) { if (e.button === 0) { btns.fire = true; $('bFire') && $('bFire').classList.add('on'); } else if (e.button === 2) { P.aiming = true; } e.preventDefault(); return true; }
  if (e.target === canvas && e.button === 0 && running && !pcPanelOpen()) { try { canvas.requestPointerLock(); } catch (x) {} e.preventDefault(); return true; }
  return false; }
function pcUp(e) {
  if (e.pointerType !== 'mouse' || document.pointerLockElement !== canvas) return false;
  if (e.button === 0) { btns.fire = false; $('bFire') && $('bFire').classList.remove('on'); } else if (e.button === 2) P.aiming = false; return true; }
document.addEventListener('pointerlockchange', () => { if (document.pointerLockElement !== canvas) { btns.fire = false; } else if (!PC.hint) { PC.hint = 1; toast('Мышь — камера, ЛКМ — огонь, ПКМ — прицел. Esc — отпустить курсор'); } });
function pcFree() { if (document.pointerLockElement) document.exitPointerLock(); }
addEventListener('keydown', e => {
  if (e.target.tagName === 'INPUT' || e.repeat) return; pcOn(); const c = e.code;
  if (c === 'Space' || c === 'Tab') e.preventDefault();
  if (!running) return;
  if (c === 'KeyI') { pcFree(); $('bInv').click(); }
  else if (c === 'Tab') { pcFree(); $('menuB') && $('menuB').dispatchEvent(new PointerEvent('pointerdown', { bubbles: true })); }
  else if (c === 'KeyM') pcFree();
  else if (c === 'KeyJ') { pcFree(); if (typeof openDiary === 'function') openDiary(); }
  else if (c === 'KeyK') document.body.classList.toggle('nokeys');
  else if (c === 'KeyB') detonate();
  else if (c === 'KeyH') { const h = P.inv.find(x => x.k === 'heal') || P.inv.find(x => x.k === 'medkit'); if (h) useInv(h); else toast('Аптечек нет'); }
  else if (/^Digit[1-6]$/.test(c)) { const ws = P.inv.filter(x => GUN[x.k]), w = ws[+c.slice(5) - 1]; if (w) useInv(w); else toast('В слоте ' + c.slice(5) + ' нет оружия'); }
  else if (c === 'Enter' || c === 'Slash') pcFree();
});
{ const st = document.createElement('style'); st.textContent = `.b .kb,.pill .kb{position:absolute;top:3px;right:5px;font:800 10px system-ui;letter-spacing:0;background:rgba(0,0,0,.6);color:#ffd166;border:1px solid rgba(255,209,102,.5);border-radius:5px;padding:1px 4px;line-height:1.2;display:none;pointer-events:none}body.pc .kb{display:block}body.pc #joy,body.pc #ring,body.pc #knob{display:none!important}#pcKeys{display:none;position:fixed;left:12px;bottom:12px;font:600 11px/1.5 system-ui;color:#cfe;background:rgba(8,14,20,.55);border-radius:10px;padding:6px 10px;pointer-events:none;z-index:5}body.pc #pcKeys{display:block}body.pc.nokeys #pcKeys{display:none}body.cut #pcKeys{display:none}`; document.head.appendChild(st);
  const kb = { bJump: 'Space', bJet: 'F', bRun: 'Shift', bAct: 'E', bAct2: 'Q', bFire: 'ЛКМ', bAim: 'ПКМ', bGas: 'W', bBrake: 'S', bBoom: 'B', bInv: 'I', bChat: 'Enter', bSet: '', menuB: 'Tab' };
  const tag = () => { for (const [id, k] of Object.entries(kb)) { const el = $(id); if (!el || !k || el.querySelector('.kb')) continue; const s2 = document.createElement('span'); s2.className = 'kb'; s2.textContent = k; el.appendChild(s2); } };
  tag(); setTimeout(tag, 1500); setTimeout(tag, 6000);
  const pk = document.createElement('div'); pk.id = 'pcKeys'; pk.innerHTML = 'WASD — ходьба · Shift — бег · Space — прыжок · F — джетпак<br>ЛКМ — огонь · ПКМ — прицел · 1–6 — оружие · H — аптечка<br>E/Q — действие · I — вещи · M — карта · J — дневник · Tab — меню · B — взрыв · K — скрыть подсказку'; document.body.appendChild(pk);
  if (matchMedia('(hover: hover) and (pointer: fine)').matches) pcOn(); }

function goHome(fromHatch) { setInside('home'); showInside('home'); if (fromHatch) { const [hx, , hz] = homeHatch(0); placeHero(hx + 0.9, IN_Y, hz - 0.6, Math.PI * 0.75); } else { const [x, z] = homeDoor(); placeHero(x, IN_Y, z + 0.4, 0); } }
function homePhys(p) { const { x: X, z: Z, w: W, d: D } = HOME, m = 0.4; p.x = Math.max(X - W / 2 + m, Math.min(X + W / 2 - m, p.x)); p.z = Math.max(Z - D / 2 + m, Math.min(Z + D / 2 - m, p.z));
  for (const [bx, bz, hw, hd] of HOME.boxes) { const dx = p.x - bx, dz = p.z - bz; if (Math.abs(dx) < hw && Math.abs(dz) < hd) { if (hw - Math.abs(dx) < hd - Math.abs(dz)) p.x = bx + Math.sign(dx) * hw; else p.z = bz + Math.sign(dz) * hd; } } }
function updateHome(dt) { if (P.indoors !== 'home' || !ind.home) return; if (QUEST.step >= 2 && !CUT.on && typeof sayOnce === 'function') sayOnce('homeTips', 'eho', 'Осмотрись. В углу у двери — сундук Матвея, там его меч и патроны. Справа верстак: из смолы-янтаря и кристаллов он собирал топливо для джетпака.'); const t = performance.now() / 1000;
  HOME.fire.intensity = 1.1 + Math.sin(t * 13) * 0.15 + Math.sin(t * 7.3) * 0.12; HOME.fl.forEach((f, i) => { f.scale.y = 0.85 + Math.sin(t * (9 + i * 3) + i) * 0.2; });
  const n = typeof isNight === 'function' && isNight(); HOME.winM.color.setHex(n ? 0x152040 : 0x9fd3ff); }

function updateExtra(dt) {
  updateHitDir(dt); updateIsle(dt); updateAtmos(dt); updateSnd(dt); updateStory(dt); updateHome(dt); updateHomeDecor(dt); updateNpc(dt); updateCraft(dt); updateWeather(dt); updateFx(dt); updateFlies(dt); updateAch(dt); updateBirds(dt); updateCrypt(dt); updateHeli(dt); updateBase(dt); updateRaft(dt); updateTrade(); updatePeaks(dt); updateShrines(dt); updateGates(dt);
  updateSfx(dt);
  saveT += dt; if (saveT > 12) { saveT = 0; saveGame(); }
  P.bloom = Math.max(0, (P.bloom || 0) - dt * 0.09); updatePops(dt);
  if (P.swingT > 0) { P.swingT -= dt; if (!P.swHit && P.swingT < 0.42 * 0.55) { P.swHit = true; swordStrike(); } }
  updateArrows(dt);
  if (SK.riding && (carry || P.swimming)) skateOff();
  const sf = $('bFire'); if (sf) { const melee = P.weapon && GUN[P.weapon.k] && GUN[P.weapon.k].melee; if (sf.dataset.m !== String(!!melee)) { sf.dataset.m = String(!!melee); const t = sf.querySelector('span:not(.kb)') || sf; if (t.childNodes.length) for (const n of t.childNodes) if (n.nodeType === 3 && n.textContent.trim()) n.textContent = melee ? 'УДАР' : 'ОГОНЬ'; } }
  brainSaveT += dt; if (brainSaveT > 30) { brainSaveT = 0; saveBrains(); }
  if (SK.lbl !== SK.riding) { SK.lbl = SK.riding; const lab = (id, t, ic, k) => { const el = $(id); if (!el) return; el.innerHTML = `<i>${ic}</i>${t}<span class="kb">${k}</span>`; };
    if (SK.riding) { lab('bJump', 'ГАЗ', '⏩', 'W'); lab('bRun', 'ПРЫЖОК', '▲', 'Space'); lab('bJet', 'НИТРО', '🔥', 'F'); } else { lab('bJump', 'ПРЫЖОК', '▲', 'Space'); lab('bRun', 'БЕГ', '»', 'Shift'); lab('bJet', 'ДЖЕТ', '🔥', 'F'); } }
  // нитро: пламя за доской и полоска баллона
  if (SK.board && !SK.board.userData.fl) { const f = new THREE.Mesh(new THREE.ConeGeometry(0.09, 0.7, 8), new THREE.MeshBasicMaterial({ color: 0x40b8ff, transparent: true, opacity: 0.85 })); f.rotation.x = -Math.PI / 2; f.position.set(0, 0.12, -0.75); SK.board.add(f); SK.board.userData.fl = f; }
  if (SK.board && SK.board.userData.fl) { const f = SK.board.userData.fl; f.visible = SK.riding && !!SK.nitroOn; if (f.visible) f.scale.set(1, 0.8 + Math.random() * 0.6, 1); }
  let nt = $('nitroT'); if (!nt) { nt = document.createElement('div'); nt.id = 'nitroT'; nt.style.cssText = 'position:fixed;left:50%;bottom:14px;transform:translateX(-50%);font:900 12px system-ui;color:#9fe0ff;text-shadow:0 1px 3px #000;pointer-events:none;z-index:6'; document.body.appendChild(nt); }
  const show = SK.riding; nt.style.display = show ? 'block' : 'none';
  if (show) nt.textContent = `🛹 ${Math.round(Math.abs(SK.v) * 3.6)} км/ч` + (SHOP.nitro ? ` · 🔥 нитро ${Math.round(SK.nitro ?? 100)}%` : '');
}

applyCam(); initSettings(); if (isStandalone()) { const f = $('sFull'); if (f) f.style.display = 'none'; }
runSteps();
window.__game = { P, hero, steps };
// ================= BUHLO: умный чат-ИИ, который меняет игру на лету (файл BUHLO-ingame.js пользователя) =================
function buhloInit() {
  if (!window.BUHLO || buhloInit.done) return; buhloInit.done = true;
  const B = { paused: false };
  BUHLO.init({
    id: 'nobles-isle', name: "Noble's Isle",
    game: { THREE, scene, camera, renderer, hero, P, mobs, MOBT, CAMPS, STORY, SHOP, GUN, NAMES, DAY, ISLE,
      groundY, placeHero, toast, say, speak, gainXP, addCoins, spawnItem, mkItem, moSpawn, killMob, hurt, runCmd, CMDS, setPhase, isNight, saveGame,
      get S() { return S; }, get running() { return running; }, get heroYaw() { return heroYaw; }, set heroYaw(v) { heroYaw = v; },
      ev: code => eval(code) }, // ev видит ВСЕ внутренние переменные игры
    about: `Noble's Isle — 3D-игра на three.js r128 по роману Уэллса «Остров доктора Моро». Герой Arthur Wade, остров Noble's Isle, зверолюди доктора Moreau.
ВАЖНО: код игры (game.js) обёрнут в блок, его внутренние const/let снаружи НЕ видны. Самое нужное лежит в game (game.hero, game.P, game.mobs…). До ЛЮБОЙ другой внутренней переменной или функции добирайся через game.ev('выражение') — это eval внутри игры, видит всё (например game.ev('MO.npc'), game.ev('camYaw = 0'), game.ev('typeof update')). Функции игры можно оборачивать так: game.ev('const _u = updateMobs; updateMobs = function(dt){ _u(dt); /*своё*/ }') — работает только для function-объявлений.
Координаты: метры, Y вверх. Остров S=1200 м по X и Z (0..1200). Север = +Z. Высота земли: groundY(x,z). Уровень моря SEA*MAXH ≈ 9,6 м. Ограда Моро около (708, 434), дом героя Wade's Cottage около (762, 342), причал около (650, 382).
Герой: hero — THREE.Group (hero.position), P — состояние: P.hp/P.hpMax, P.vel, P.fuel (джетпак, 0..100 %), P.lvl/P.xp, P.god (бессмертие), P.inf (бесконечный джетпак), P.infAmmo, P.weapon {k:'pistol'|'ak'|'sword'|'bow', ammo}, P.inv (инвентарь, массив {k, n}). game.heroYaw — поворот героя (можно менять), camYaw камеры — через game.ev. placeHero(x,y,z,yaw) — телепорт.
Валюта — монеты 🪙: SHOP.coins, addCoins(n) («золото» = монеты). Опыт: gainXP(n).
Мобы: массив mobs, у моба m: m.x, m.z (позиция), m.g (Group модели), m.hp, m.hpMax, m.lvl, m.T (тип из MOBT: name, hp, dmg, spd, range, aggro, lvl…), m.state ('idle','chase','flee'…), m.dead. Типы MOBT: skel, archer, skel2, toad, boss, ghost, ape, leo, hound, beast, small, warden (имя зверочеловека в MOBT[type].name; список — Object.keys(game.MOBT)). Создать врагов рядом: moSpawn(type, count, [x, z], true) — сразу гонятся за героем. killMob(m) — убить. Сделать врагов сильнее: менять MOBT[type].hp/dmg/spd (действует на новых) и m.hpMax/m.hp у живых.
Предметы: spawnItem(kind) кладёт предмет перед героем; kind: heal, crystal, pistol, ak, magp, magak, c4, repair, backpack, case, barrel, truck, bike, canister, sword, bow, arrows. mkItem(kind,x,y,z,rot) — в любой точке.
Команды чата игры: runCmd('/god'), '/cheat', '/ammo', '/heal' и др. (CMDS).
Время суток: setPhase(0..1) (0.3 полдень, 0.85 ночь), isNight(). Сообщение на экране: toast(текст). Реплика персонажа с озвучкой: say('eho', текст).
Сюжет: STORY.mo.st (номер шага 0–22), лучше не трогать без просьбы.
События BUHLO: 'update'(dt, time) каждый кадр игры; 'kill'(m) перед смертью моба; 'hurt'(dmg, from) когда героя бьют (до вычета ХП); 'levelup'(lvl); 'respawn'() после гибели героя.
Новые 3D-объекты добавляй в scene (scene.add). Материалы — MeshStandardMaterial. Масштаб: герой 2,3 м ростом.`,
    pause: () => { if (running) { running = false; B.paused = true; for (const k in keys) keys[k] = false; for (const k in btns) if (typeof btns[k] === 'boolean') btns[k] = false; } },
    resume: () => { if (B.paused) { B.paused = false; running = true; } },
    place: { left: 'max(10px, env(safe-area-inset-left))', top: '58%' }
  });
}

}
