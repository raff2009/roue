// Le Royaume d'Éternombre : géographie de la grande carte. Source : l'Atlas (style sombre, légende, boussole,
// échelle) et le tableau des 17 régions de GAME_DESIGN.md, section 2.
// Aucune dépendance à three.js : la carte 2D (render.js) et une future carte 3D lisent les mêmes fonctions,
// donc elles ne peuvent pas se contredire.
//
// Repère : fractions de la carte (fx de 0 à 1 d'ouest en est, fy de 0 à 1 du nord au sud), converties en mètres
// (x vers l'est, z vers le sud, origine au centre du royaume).

// 6 km × 4 km : assez grand pour que les 17 régions gardent de vraies distances. Ces deux nombres suffisent
// à changer la taille du royaume.
export const WORLD = { W: 6000, H: 4000 };
export const fracToWorld = (fx, fy) => [(fx - 0.5) * WORLD.W, (fy - 0.5) * WORLD.H];

// ---- Bruit déterministe : le même relief à chaque chargement -------------------------------------------------
function hash2(i, j, s) {
  let h = (Math.imul(i, 374761393) + Math.imul(j, 668265263) + Math.imul(s, 1442695041)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}
// Bruit de valeur lissé, entre 0 et 1
export function vnoise(x, z, s = 0) {
  const i = Math.floor(x), j = Math.floor(z), fx = x - i, fz = z - j;
  const u = fx * fx * (3 - 2 * fx), v = fz * fz * (3 - 2 * fz);
  const a = hash2(i, j, s), b = hash2(i + 1, j, s), c = hash2(i, j + 1, s), d = hash2(i + 1, j + 1, s);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}
// Quatre octaves, entre 0 et 1
export function fbm(x, z, s = 0) {
  let t = 0, amp = 0.5, f = 1, n = 0;
  for (let k = 0; k < 4; k++) { t += amp * vnoise(x * f, z * f, s + 13 * k); n += amp; amp *= 0.5; f *= 2.03; }
  return t / n;
}
const ss = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const hex = (c) => [1, 3, 5].map((k) => parseInt(c.slice(k, k + 2), 16) / 255);

// ---- Les 17 régions --------------------------------------------------------------------------------------------
// x, y : position de l'étiquette (fractions). col : couleur du sol de l'Atlas. base / amp : altitude moyenne et
// amplitude des collines (m). ridge : part de crêtes. snow : altitude de la neige (m). lava / glow : roche en
// fusion, lueurs vertes. trees : [type, densité] ; tree : couleur des arbres. lm : symbole de la légende.
export const REGIONS = [
  { id: 'terres', name: 'Terres Gelées', x: 0.17, y: 0.07, col: '#6f7f88', base: 150, amp: 120, ridge: 0.35, snow: 240, lm: 'foret', trees: ['pin', 0.3], tree: '#1c2e33' },
  { id: 'citadelle', name: 'Citadelle des Glaces', x: 0.22, y: 0.18, col: '#4f6c7a', base: 260, amp: 90, ridge: 0.3, snow: 260, lm: 'donjon' },
  { id: 'monts', name: 'Monts du Néant', x: 0.50, y: 0.04, col: '#2f2d35', base: 400, amp: 260, ridge: 0.9, snow: 430, lm: 'montagne' },
  { id: 'creteinf', name: 'Crête Infernale', x: 0.45, y: 0.14, col: '#2c1b18', base: 330, amp: 230, ridge: 0.85, snow: 900, lava: true, lm: 'montagne' },
  { id: 'desert', name: 'Désert Maudit', x: 0.70, y: 0.18, col: '#8a6f4f', base: 50, amp: 28, ridge: 0.05, feat: 'dunes', lm: 'ruines' },
  { id: 'chateau', name: 'Château des Ombres', x: 0.42, y: 0.35, col: '#2d2a37', base: 80, amp: 50, ridge: 0.15, lm: 'capitale' },
  { id: 'foret', name: 'Forêt Sombre', x: 0.20, y: 0.37, col: '#1c3224', base: 60, amp: 60, ridge: 0.15, glow: true, lm: 'tour', trees: ['feuillu', 0.8], tree: '#15291c' },
  { id: 'marais', name: 'Marais Funèbres', x: 0.66, y: 0.42, col: '#3c4a2c', base: 8, amp: 6, ridge: 0, feat: 'marais', lm: 'maudit', trees: ['mort', 0.1], tree: '#4a4236' },
  { id: 'ruinesanc', name: 'Ruines Ancestrales', x: 0.80, y: 0.36, col: '#5c564d', base: 45, amp: 40, ridge: 0.1, lm: 'ruines', trees: ['mort', 0.03], tree: '#4a4236' },
  { id: 'citeruines', name: 'Cité en Ruines', x: 0.20, y: 0.56, col: '#4e463f', base: 34, amp: 28, ridge: 0.05, lm: 'cite' },
  { id: 'lac', name: 'Lac Maudit', x: 0.42, y: 0.60, col: '#2a3c3f', base: 30, amp: 22, ridge: 0.05, lm: 'tour' },
  { id: 'ville', name: 'Ville Maudite', x: 0.70, y: 0.55, col: '#2e2a2b', base: 34, amp: 8, ridge: 0, feat: 'ville', lm: 'cite' },
  { id: 'demon', name: 'Royaume Démoniaque', x: 0.90, y: 0.60, col: '#3a1512', base: 160, amp: 180, ridge: 0.8, snow: 900, lava: true, lm: 'capitale' },
  { id: 'plaine', name: 'Plaine des Déchus', x: 0.25, y: 0.73, col: '#5a2b27', base: 28, amp: 22, ridge: 0.05, lm: 'maudit' },
  { id: 'bois', name: 'Bois des Chuchotements', x: 0.55, y: 0.72, col: '#1c3826', base: 38, amp: 45, ridge: 0.1, glow: true, lm: 'foret', trees: ['feuillu', 0.85], tree: '#122a1b' },
  { id: 'necropole', name: 'Nécropole Oubliée', x: 0.75, y: 0.77, col: '#4a4f59', base: 42, amp: 30, ridge: 0.1, lm: 'ruines', trees: ['mort', 0.04], tree: '#3f3a33' },
  { id: 'mer', name: 'Mer des Larmes', x: 0.40, y: 0.93, col: '#1a2a33', sea: true, lm: null },
];

// Régions terrestres (les mers ont leur propre côte, voir coastZ)
const LAND_IDX = REGIONS.map((_, i) => i).filter((i) => !REGIONS[i].sea);
const SEA_IDX = REGIONS.findIndex((r) => r.sea);
const LAND = LAND_IDX.map((i) => REGIONS[i]);
const NL = LAND.length;
const CENTRE = LAND.map((r) => fracToWorld(r.x, r.y));
const RGB = LAND.map((r) => hex(r.col));
const SIG = 380;                                   // largeur d'une région (m) : plus petit = frontières plus nettes
const W_ = new Float64Array(NL);

// Lieux précis
export const CAS = fracToWorld(0.42, 0.35);               // colline du Château des Ombres
export const VOLC = fracToWorld(0.46, 0.11);              // volcan de la Crête Infernale
export const LAKE = fracToWorld(0.42, 0.60);              // Lac Maudit : son île porte la tour
export const LAVA = [fracToWorld(0.92, 0.62), fracToWorld(0.87, 0.57)];   // mares de lave du Royaume Démoniaque
export const MARCHE = fracToWorld(0.555, 0.748);   // Marché des Chuchotements, au cœur du Bois (départ du jeu)
export const CORBEVAL = fracToWorld(0.555, 0.80);  // petite ville voisine, au sud du marché

// Couleurs de la neige, de la lave, des lueurs et de l'eau (0-1)
const SNOW = [0.7, 0.76, 0.8], LAVA_C = [0.92, 0.3, 0.08], GLOW_C = [0.35, 0.9, 0.6];
const WATER_S = [0.09, 0.17, 0.2], WATER_D = [0.02, 0.05, 0.07];

// ---- Côte sud : la mer (Mer des Larmes) ---------------------------------------------------------------------
// Fraction de la hauteur de la carte où commence la mer, pour chaque fraction d'ouest en est
const COAST = [[0, 0.8], [0.1, 0.82], [0.2, 0.84], [0.3, 0.855], [0.4, 0.87], [0.5, 0.875], [0.6, 0.89],
  [0.7, 0.925], [0.78, 0.95], [0.86, 0.93], [0.93, 0.955], [1, 0.97]];
function coastZ(x) {
  const fx = x / WORLD.W + 0.5;
  let i = 0;
  while (i < COAST.length - 2 && fx > COAST[i + 1][0]) i++;
  const [ax, ay] = COAST[i], [bx, by] = COAST[i + 1];
  const t = Math.min(1, Math.max(0, (fx - ax) / (bx - ax)));
  return (ay + (by - ay) * t - 0.5) * WORLD.H + 130 * (vnoise(x / 420, 3.3, 41) - 0.5) + 50 * (vnoise(x / 130, 7.1, 42) - 0.5);
}

// ---- Fleuves et routes ----------------------------------------------------------------------------------------
// Points de contrôle en fractions ; y0 / y1 : altitude de la source et de l'embouchure (m)
const RIVER_FR = [
  { fr: [[0.645, 0.22], [0.640, 0.30], [0.665, 0.38], [0.690, 0.45], [0.735, 0.52], [0.785, 0.58], [0.815, 0.66],
    [0.850, 0.74], [0.885, 0.82], [0.905, 0.88], [0.930, 0.97]], y0: 16, y1: -3 },
  { fr: [[0.470, 0.645], [0.500, 0.665], [0.520, 0.700], [0.500, 0.760], [0.480, 0.820], [0.470, 0.905]], y0: 9, y1: -3 },
];
const ROAD_FR = [
  [[0.42, 0.35], [0.50, 0.42], [0.56, 0.47], [0.70, 0.55]],     // Château -> Ville
  [[0.70, 0.55], [0.73, 0.64], [0.75, 0.77]],                    // Ville -> Nécropole
  [[0.25, 0.73], [0.40, 0.74], [0.55, 0.72]],                    // Plaine -> Bois (chemin des Chuchotements)
  [[0.20, 0.37], [0.19, 0.46], [0.20, 0.56]],                    // Forêt -> Cité
  [[0.66, 0.42], [0.73, 0.39], [0.80, 0.36]],                    // Marais -> Ruines
  [[0.70, 0.18], [0.76, 0.27], [0.80, 0.36]],                    // Désert -> Ruines
  [[0.42, 0.60], [0.48, 0.66], [0.55, 0.72]],                    // Lac -> Bois
  [[0.45, 0.14], [0.44, 0.25], [0.42, 0.35]],                    // Crête -> Château
  [[0.22, 0.18], [0.19, 0.12], [0.17, 0.07]],                    // Citadelle -> Terres Gelées
  [[0.70, 0.55], [0.80, 0.58], [0.90, 0.60]],                    // Ville -> Royaume Démoniaque
];

// Courbe de Catmull-Rom passant par les points de contrôle, en mètres
function spline(fr, per) {
  const P = fr.map(([fx, fy]) => fracToWorld(fx, fy));
  const out = [];
  for (let i = 0; i < P.length - 1; i++) {
    const p0 = P[Math.max(0, i - 1)], p1 = P[i], p2 = P[i + 1], p3 = P[Math.min(P.length - 1, i + 2)];
    for (let k = 0; k < per; k++) {
      const t = k / per, t2 = t * t, t3 = t2 * t;
      const f = (a, b, c, d) => 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (3 * b - a - 3 * c + d) * t3);
      out.push([f(p0[0], p1[0], p2[0], p3[0]), f(p0[1], p1[1], p2[1], p3[1])]);
    }
  }
  out.push(P[P.length - 1]);
  return out;
}
// Fleuves : [x, z, y] en mètres, l'altitude descend de la source à l'embouchure
export const RIVERS = RIVER_FR.map(({ fr, y0, y1 }) => {
  const pts = spline(fr, 16), n = pts.length;
  return { pts: pts.map(([x, z], k) => [x, z, y0 + (y1 - y0) * (k / (n - 1))]) };
});
// Routes : [x, z] en mètres
export const ROADS = ROAD_FR.map((fr) => spline(fr, 10));

// Point de fleuve le plus proche, par cases de 200 m (résultat dans RV_D : distance, RV_Y : altitude)
const BK = 200;
const BUCKETS = new Map();
const bkey = (ix, iz) => ix * 4096 + iz;
for (const rv of RIVERS) for (const p of rv.pts) {
  const k = bkey(Math.floor((p[0] + WORLD.W / 2) / BK), Math.floor((p[1] + WORLD.H / 2) / BK));
  if (!BUCKETS.has(k)) BUCKETS.set(k, []);
  BUCKETS.get(k).push(p);
}
let RV_D = Infinity, RV_Y = 0;
function riverNear(x, z) {
  const ix = Math.floor((x + WORLD.W / 2) / BK), iz = Math.floor((z + WORLD.H / 2) / BK);
  let d2 = Infinity, y = 0;
  for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) {
    const arr = BUCKETS.get(bkey(ix + a, iz + b));
    if (!arr) continue;
    for (const p of arr) {
      const dx = p[0] - x, dz = p[1] - z, q = dx * dx + dz * dz;
      if (q < d2) { d2 = q; y = p[2]; }
    }
  }
  RV_D = Math.sqrt(d2); RV_Y = y;
}

// ---- Le relief ------------------------------------------------------------------------------------------------
// Remplit out : h (altitude en m ; négatif = sous l'eau), r g b (couleur 0-1), reg (index dans REGIONS),
// lava (0-1), glow (0-1), water (0-1), sea (0-1), rd (part de crêtes).
export function sample(x, z, out) {
  // Déformation : les frontières ne sont pas des cercles
  const wx = x + 320 * (2 * vnoise(x / 900, z / 900, 11) - 1);
  const wz = z + 320 * (2 * vnoise(x / 900 + 31.7, z / 900 - 17.3, 12) - 1);

  // Poids des régions terrestres (gaussiennes normalisées)
  let sw = 0, bw = -1, best = 0;
  for (let i = 0; i < NL; i++) {
    const c = CENTRE[i], dx = wx - c[0], dz = wz - c[1];
    const w = Math.exp(-(dx * dx + dz * dz) / (2 * SIG * SIG));
    W_[i] = w; sw += w;
    if (w > bw) { bw = w; best = i; }
  }
  let hb = 0, am = 0, rd = 0, sl = 0, lf = 0, gf = 0, r = 0, g = 0, b = 0;
  for (let i = 0; i < NL; i++) {
    const R = LAND[i], p = W_[i] / sw, c = RGB[i];
    hb += p * R.base; am += p * R.amp; rd += p * (R.ridge || 0); sl += p * (R.snow ?? 300);
    r += p * c[0]; g += p * c[1]; b += p * c[2];
    lf += p * (R.lava ? 1 : 0); gf += p * (R.glow ? 1 : 0);
  }

  // Relief de base : bruit fractal, puis crêtes (bruit « ridged »)
  const n = fbm(x / 650, z / 650, 3) - 0.5;
  const rr = 1 - Math.abs(2 * vnoise(x / 360, z / 360, 4) - 1);
  let h = hb + am * 1.1 * n + rd * am * (rr - 0.45) * 1.7;

  // Particularités de certaines régions
  for (let i = 0; i < NL; i++) {
    const R = LAND[i], p = W_[i] / sw;
    if (p < 0.02 || !R.feat) continue;
    if (R.feat === 'dunes') h += p * (22 * Math.sin((x * 0.8 + z * 0.6) / 140) + 12 * Math.sin((z * 0.8 - x * 0.6) / 70));
    else if (R.feat === 'marais') {
      h = h * (1 - p) + p * 1.2;
      h -= p * ss(0.62, 0.7, vnoise(x / 260, z / 260, 5)) * (h + 1);      // mares
    } else if (R.feat === 'ville') h = h * (1 - 0.8 * p) + 0.8 * p * 30;  // plateau de la ville
  }

  // Monuments : colline du château, volcan
  const dc = Math.hypot(x - CAS[0], z - CAS[1]);
  h += 200 * Math.exp(-(dc * dc) / (2 * 260 * 260));
  const dv = Math.hypot(x - VOLC[0], z - VOLC[1]);
  h += 520 * Math.exp(-(dv * dv) / (2 * 380 * 380));

  // Lac Maudit et son île (la tour)
  const dl = Math.hypot(x - LAKE[0], z - LAKE[1]) * (1 + 0.3 * (vnoise(x / 260, z / 260, 51) - 0.5));   // rive irrégulière
  h += (-9 - h) * (1 - ss(300, 430, dl));
  const isl = -9 + 23 * (1 - ss(35, 80, dl));
  if (isl > h) h = isl;

  // Mares de lave
  let lava = 0;
  for (const L of LAVA) {
    const dd = Math.hypot(x - L[0], z - L[1]);
    if (dd < 120) {
      h += (2 - h) * (1 - ss(80, 120, dd));
      lava = Math.max(lava, 1 - ss(70, 120, dd));
    }
  }

  // Fleuves : le lit descend sous la surface, avec des berges douces
  riverNear(x, z);
  let riverWet = 0;
  if (RV_D < 90) {
    h += (Math.min(h, RV_Y - 2.5) - h) * (1 - ss(10, 90, RV_D));
    if (RV_D < 10) riverWet = 1;
  }

  // Fissures de lave dans les régions de roche chaude
  if (lf > 0.3) {
    const cr = Math.abs(2 * vnoise(x / 170, z / 170, 9) - 1);
    if (cr < 0.08) lava = Math.max(lava, (1 - cr / 0.08) * Math.min(1, lf));
  }

  // Mer : la côte descend vers -26 m
  const cz = coastZ(x);
  const sf = ss(cz - 22, cz + 22, z);
  if (sf > 0) h += (-26 - h) * sf;

  // Couleurs : neige au-dessus de la limite de chaque région, lave, lueurs des bois
  const snow = 0.85 * ss(sl, sl + 60, h) * (1 - lava) * (1 - sf);
  r += (SNOW[0] - r) * snow; g += (SNOW[1] - g) * snow; b += (SNOW[2] - b) * snow;
  if (lava > 0) { r += (LAVA_C[0] - r) * lava; g += (LAVA_C[1] - g) * lava; b += (LAVA_C[2] - b) * lava; }
  const gl = ss(0.78, 0.92, vnoise(x / 110, z / 110, 21)) * gf;
  r += (GLOW_C[0] - r) * gl * 0.5; g += (GLOW_C[1] - g) * gl * 0.5; b += (GLOW_C[2] - b) * gl * 0.5;

  // Eau : lacs, mares, fleuves et mer
  const wet = Math.max(riverWet, sf, 1 - ss(-1, 1, h));
  const deep = Math.max(ss(-2, -30, h), sf * ss(0, 420, z - cz));
  r += (WATER_S[0] + (WATER_D[0] - WATER_S[0]) * deep - r) * wet;
  g += (WATER_S[1] + (WATER_D[1] - WATER_S[1]) * deep - g) * wet;
  b += (WATER_S[2] + (WATER_D[2] - WATER_S[2]) * deep - b) * wet;

  out.h = h; out.r = r; out.g = g; out.b = b;
  out.reg = sf > 0.5 ? SEA_IDX : LAND_IDX[best];
  out.lava = lava; out.water = wet; out.rd = rd; out.sea = sf; out.glow = gl;
  return out;
}
