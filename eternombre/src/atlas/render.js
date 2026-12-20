// Dessin de la grande carte dans un canvas, dans le style de l'Atlas : relief ombré, régions, frontières en
// tirets, fleuves, routes, forêts, montagnes, monuments, noms, cartouche, boussole, légende et échelle.
// Tout se calcule dans le navigateur à partir de world.js : rien à charger.
import { WORLD, REGIONS, RIVERS, ROADS, MARCHE, CORBEVAL, sample, fracToWorld } from './world.js';

const CELL = 10;                                   // m entre deux points du relief
const NX = WORLD.W / CELL + 1, NZ = WORLD.H / CELL + 1;
const X0 = -WORLD.W / 2, Z0 = -WORLD.H / 2;        // coin nord-ouest du royaume, en mètres
const DW = 3000, DH = 2000;                        // repère de dessin : 3000 px de large
const K = DW / WORLD.W;                            // px de dessin par mètre (0,5)
const SERIF = '"Palatino Linotype", "Book Antiqua", Palatino, Georgia, serif';
const GOTHIC = '"Old English Text MT", "Blackletter", "Times New Roman", Georgia, serif';
const ss = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const X = (x) => (x - X0) * K;                     // mètres -> px de dessin
const Y = (z) => (z - Z0) * K;

// ---- Relief échantillonné : une case tous les 10 m ----------------------------------------------------------
let GRID = null;
function grid() {
  if (GRID) return GRID;
  const n = NX * NZ, o = {};
  const G = {
    h: new Float32Array(n), r: new Float32Array(n), g: new Float32Array(n), b: new Float32Array(n),
    wet: new Float32Array(n), lava: new Float32Array(n), ridge: new Float32Array(n),
    reg: new Uint8Array(n), sea: new Uint8Array(n),
  };
  for (let j = 0; j < NZ; j++) {
    const z = Z0 + j * CELL;
    for (let i = 0; i < NX; i++) {
      sample(X0 + i * CELL, z, o);
      const k = j * NX + i;
      G.h[k] = o.h; G.r[k] = o.r; G.g[k] = o.g; G.b[k] = o.b;
      G.wet[k] = o.water; G.lava[k] = o.lava; G.ridge[k] = o.rd;
      G.reg[k] = o.reg; G.sea[k] = o.sea > 0.5 ? 1 : 0;
    }
  }
  GRID = G;
  return G;
}
// Case du relief la plus proche d'un point (en mètres), ou -1 hors du royaume
function cellAt(x, z) {
  const i = Math.round((x - X0) / CELL), j = Math.round((z - Z0) / CELL);
  return i < 0 || j < 0 || i >= NX || j >= NZ ? -1 : j * NX + i;
}

// ---- Pixels : couleur interpolée, relief ombré (lumière venue du nord-ouest), grain, bords assombris ----------
function terrain(W, H, G) {
  const cv = document.createElement('canvas');
  cv.width = W; cv.height = H;
  const ctx = cv.getContext('2d');
  const img = ctx.createImageData(W, H);
  const d = img.data;
  const hp = new Float32Array(W * H);
  const mpp = WORLD.W / W;                                // mètres par pixel
  const fx = mpp / CELL, fy = (WORLD.H / H) / CELL;       // pixels -> cases du relief
  const ci = new Int32Array(W), cx = new Float32Array(W), cj = new Int32Array(H), cy = new Float32Array(H);
  for (let px = 0; px < W; px++) { const q = (px + 0.5) * fx; ci[px] = Math.floor(q); cx[px] = q - ci[px]; }
  for (let py = 0; py < H; py++) { const q = (py + 0.5) * fy; cj[py] = Math.floor(q); cy[py] = q - cj[py]; }
  const { h: GH, r: GR, g: GG, b: GB } = G;
  for (let py = 0; py < H; py++) {
    const j0 = cj[py], ty = cy[py], uy = 1 - ty;
    for (let px = 0; px < W; px++) {
      const i0 = ci[px], tx = cx[px], ux = 1 - tx;
      const k00 = j0 * NX + i0, k01 = k00 + 1, k10 = k00 + NX, k11 = k10 + 1;
      const w00 = ux * uy, w01 = tx * uy, w10 = ux * ty, w11 = tx * ty;
      const p = py * W + px, q = p * 4;
      hp[p] = GH[k00] * w00 + GH[k01] * w01 + GH[k10] * w10 + GH[k11] * w11;
      d[q] = 255 * (GR[k00] * w00 + GR[k01] * w01 + GR[k10] * w10 + GR[k11] * w11);
      d[q + 1] = 255 * (GG[k00] * w00 + GG[k01] * w01 + GG[k10] * w10 + GG[k11] * w11);
      d[q + 2] = 255 * (GB[k00] * w00 + GB[k01] * w01 + GB[k10] * w10 + GB[k11] * w11);
      d[q + 3] = 255;
    }
  }
  // Ombrage : une pente tournée vers le nord-ouest est plus claire
  const sc = 1 / (2 * mpp);
  for (let py = 1; py < H - 1; py++) for (let px = 1; px < W - 1; px++) {
    const p = py * W + px, q = p * 4;
    const gx = (hp[p + 1] - hp[p - 1]) * sc, gz = (hp[p + W] - hp[p - W]) * sc;
    let sh = 1 + 0.75 * (gx + gz);
    sh = sh < 0.62 ? 0.62 : sh > 1.35 ? 1.35 : sh;
    const vg = 1 - 0.5 * ss(0.72, 1, Math.max(Math.abs((px / W) * 2 - 1), Math.abs((py / H) * 2 - 1)));
    const grain = ((((Math.imul(px >> 1, 73856093) ^ Math.imul(py >> 1, 19349663)) >>> 0) % 1000) / 1000 - 0.5) * 7;
    const f = sh * vg;
    d[q] = d[q] * f + grain;
    d[q + 1] = d[q + 1] * f + grain;
    d[q + 2] = d[q + 2] * f + grain;
  }
  ctx.putImageData(img, 0, 0);
  return ctx;
}

// ---- Dessin vectoriel, dans le repère de 3000 px -----------------------------------------------------------
// Générateur pseudo-aléatoire à graine : la carte est la même à chaque tracé
function prng(seed) {
  let s = seed >>> 0;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const poly = (ctx, pts) => {
  ctx.beginPath();
  pts.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)));
  ctx.closePath();
  ctx.fill();
  ctx.stroke();
};
const rect = (ctx, x, y, w, h) => poly(ctx, [[x, y], [x + w, y], [x + w, y + h], [x, y + h]]);

// Icônes de la légende de l'Atlas. (x, y) : centre du pied de l'icône ; s : hauteur de référence en px
function symbol(ctx, kind, x, y, s) {
  const u = s / 10;
  ctx.save();
  ctx.translate(x, y);
  ctx.fillStyle = '#16100c';
  ctx.strokeStyle = '#eadbb2';
  ctx.lineWidth = Math.max(0.8, u * 0.35);
  ctx.lineJoin = 'round';
  switch (kind) {
    case 'capitale':
      rect(ctx, -4.5 * u, -4 * u, 9 * u, 4 * u);
      rect(ctx, -5.6 * u, -7 * u, 2.4 * u, 7 * u);
      rect(ctx, 3.2 * u, -7 * u, 2.4 * u, 7 * u);
      rect(ctx, -2 * u, -10 * u, 4 * u, 10 * u);
      poly(ctx, [[-2.4 * u, -10 * u], [0, -14.5 * u], [2.4 * u, -10 * u]]);
      break;
    case 'cite':
      for (const [dx, hh, ww] of [[-5, 3, 3.4], [-1.4, 5, 3.8], [2.8, 3.2, 3]]) {
        rect(ctx, dx * u, -hh * u, ww * u, hh * u);
        poly(ctx, [[(dx - 0.4) * u, -hh * u], [(dx + ww / 2) * u, -(hh + 2.8) * u], [(dx + ww + 0.4) * u, -hh * u]]);
      }
      break;
    case 'ruines':
      rect(ctx, -6 * u, -0.8 * u, 12 * u, 0.8 * u);
      for (const [dx, hh] of [[-5, 7], [-2.2, 4.5], [0.6, 9], [3.4, 6]]) rect(ctx, dx * u, -hh * u, 1.6 * u, hh * u);
      break;
    case 'donjon':
      rect(ctx, -2.8 * u, -11 * u, 5.6 * u, 11 * u);
      for (const dx of [-2.8, -0.2, 2.4]) rect(ctx, dx * u, -12.6 * u, 1.1 * u, 1.6 * u);
      ctx.beginPath(); ctx.moveTo(0, -12.6 * u); ctx.lineTo(0, -17 * u); ctx.stroke();
      poly(ctx, [[0, -17 * u], [4.2 * u, -15.6 * u], [0, -14.2 * u]]);
      break;
    case 'tour':
      rect(ctx, -2.2 * u, -8 * u, 4.4 * u, 8 * u);
      poly(ctx, [[-3 * u, -8 * u], [0, -13 * u], [3 * u, -8 * u]]);
      break;
    case 'maudit':
      ctx.beginPath(); ctx.arc(0, -5 * u, 4.5 * u, 0, Math.PI * 2);
      ctx.strokeStyle = '#c4553c'; ctx.lineWidth = Math.max(1, u * 0.6); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(-2.6 * u, -7.6 * u); ctx.lineTo(2.6 * u, -2.4 * u);
      ctx.moveTo(2.6 * u, -7.6 * u); ctx.lineTo(-2.6 * u, -2.4 * u); ctx.stroke();
      break;
    case 'foret':
      for (const [dx, hh] of [[-3.6, 6], [0, 9.5], [3.6, 6.5]]) {
        rect(ctx, (dx - 0.3) * u, -1.8 * u, 0.6 * u, 1.8 * u);
        poly(ctx, [[dx * u, -hh * u], [(dx + 2.4) * u, -1.6 * u], [(dx - 2.4) * u, -1.6 * u]]);
      }
      break;
    case 'montagne':
      poly(ctx, [[-6 * u, 0], [-1.5 * u, -9 * u], [3 * u, 0]]);
      poly(ctx, [[-1 * u, 0], [4.5 * u, -11 * u], [9.5 * u, 0]]);
      ctx.fillStyle = '#eadbb2';
      poly(ctx, [[4.5 * u, -11 * u], [3.1 * u, -7.8 * u], [5.9 * u, -7.8 * u]]);
      break;
    case 'fleuve':
      ctx.beginPath(); ctx.moveTo(-6 * u, 0);
      ctx.quadraticCurveTo(-3 * u, -3 * u, 0, 0); ctx.quadraticCurveTo(3 * u, 3 * u, 6 * u, 0);
      ctx.strokeStyle = '#6fa6b5'; ctx.lineWidth = Math.max(1.2, u * 0.7); ctx.stroke();
      break;
    case 'frontiere':
      ctx.beginPath(); ctx.moveTo(-6 * u, 0); ctx.lineTo(6 * u, 0);
      ctx.setLineDash([u * 1.2, u * 0.9]); ctx.lineWidth = Math.max(1, u * 0.4);
      ctx.stroke(); ctx.setLineDash([]);
      break;
    default: break;
  }
  ctx.restore();
}

// Arbres : pin, feuillu, ou arbre mort (branches nues)
function tree(ctx, kind, x, y, s, col) {
  ctx.beginPath();
  if (kind === 'pin') {
    ctx.moveTo(x, y - 1.3 * s); ctx.lineTo(x + 0.42 * s, y); ctx.lineTo(x - 0.42 * s, y); ctx.closePath();
    ctx.fillStyle = col; ctx.fill();
  } else if (kind === 'feuillu') {
    ctx.arc(x, y - 0.5 * s, 0.5 * s, 0, Math.PI * 2);
    ctx.fillStyle = col; ctx.fill();
  } else {
    ctx.moveTo(x, y); ctx.lineTo(x, y - s);
    ctx.moveTo(x, y - 0.55 * s); ctx.lineTo(x - 0.45 * s, y - 0.9 * s);
    ctx.moveTo(x, y - 0.6 * s); ctx.lineTo(x + 0.4 * s, y - 0.95 * s);
    ctx.strokeStyle = col; ctx.lineWidth = Math.max(0.8, s * 0.09); ctx.stroke();
  }
}

// Montagne : face éclairée à gauche, face ombrée à droite, sommet enneigé si haut
function peak(ctx, x, y, s, snow) {
  ctx.fillStyle = '#211e27';
  ctx.beginPath(); ctx.moveTo(x, y - s); ctx.lineTo(x + 0.55 * s, y + 0.25 * s); ctx.lineTo(x, y + 0.25 * s); ctx.fill();
  ctx.fillStyle = '#5a5462';
  ctx.beginPath(); ctx.moveTo(x, y - s); ctx.lineTo(x - 0.55 * s, y + 0.25 * s); ctx.lineTo(x, y + 0.25 * s); ctx.fill();
  if (snow) {
    ctx.fillStyle = '#c9ced4';
    ctx.beginPath(); ctx.moveTo(x, y - s); ctx.lineTo(x + 0.18 * s, y - 0.6 * s); ctx.lineTo(x - 0.18 * s, y - 0.6 * s);
    ctx.fill();
  }
}

// Fleuves : liseré sombre, puis eau claire (la même largeur que le lit de world/sample)
function rivers(ctx) {
  ctx.lineCap = 'round'; ctx.lineJoin = 'round';
  for (const rv of RIVERS) {
    ctx.beginPath();
    rv.pts.forEach(([x, z], k) => (k ? ctx.lineTo(X(x), Y(z)) : ctx.moveTo(X(x), Y(z))));
    ctx.strokeStyle = 'rgba(6, 12, 16, .7)'; ctx.lineWidth = 14; ctx.stroke();
    ctx.strokeStyle = '#4f8291'; ctx.lineWidth = 10; ctx.stroke();
  }
}

// Routes : tirets clairs
function roads(ctx) {
  ctx.beginPath();
  for (const pts of ROADS) pts.forEach(([x, z], k) => (k ? ctx.lineTo(X(x), Y(z)) : ctx.moveTo(X(x), Y(z))));
  ctx.setLineDash([7, 6]);
  ctx.strokeStyle = 'rgba(214, 180, 120, .55)';
  ctx.lineWidth = 2;
  ctx.stroke();
  ctx.setLineDash([]);
}

// Frontières : tirets clairs sur chaque limite entre deux régions terrestres (pas sur la côte)
function borders(ctx, G) {
  ctx.beginPath();
  for (let j = 0; j < NZ - 1; j++) for (let i = 0; i < NX - 1; i++) {
    if ((i + j) & 1) continue;                            // une case sur deux : des tirets
    const k = j * NX + i;
    if (G.sea[k]) continue;
    if (G.reg[k] !== G.reg[k + 1] && !G.sea[k + 1]) {     // limite verticale
      const x = X(X0 + (i + 1) * CELL), y = Y(Z0 + j * CELL);
      ctx.moveTo(x, y); ctx.lineTo(x, y + CELL * K);
    }
    if (G.reg[k] !== G.reg[k + NX] && !G.sea[k + NX]) {   // limite horizontale
      const x = X(X0 + i * CELL), y = Y(Z0 + (j + 1) * CELL);
      ctx.moveTo(x, y); ctx.lineTo(x + CELL * K, y);
    }
  }
  ctx.strokeStyle = 'rgba(236, 220, 180, .8)';
  ctx.lineWidth = 1.8;
  ctx.stroke();
}

// Vagues sur la mer
function waves(ctx, G, rnd) {
  ctx.beginPath();
  for (let j = 2; j < NZ - 2; j += 3) for (let i = 2; i < NX - 2; i += 3) {
    const k = j * NX + i;
    if (!G.sea[k] || rnd() > 0.09) continue;
    const x = X(X0 + i * CELL), y = Y(Z0 + j * CELL), s = 4 + rnd() * 5;
    ctx.moveTo(x, y); ctx.quadraticCurveTo(x + s / 2, y - s / 2, x + s, y);
  }
  ctx.strokeStyle = 'rgba(170, 200, 210, .35)';
  ctx.lineWidth = 1.2;
  ctx.stroke();
}

// Forêts : un arbre par emplacement de 52 m, plus ou moins dense selon la région
function woods(ctx, G, rnd) {
  const step = 26;
  for (let py = step / 2; py < DH; py += step) for (let px = step / 2; px < DW; px += step) {
    const x = px / K + X0 + (rnd() - 0.5) * 40, z = py / K + Z0 + (rnd() - 0.5) * 40;
    const k = cellAt(x, z);
    if (k < 0 || G.sea[k] || G.wet[k] > 0.3 || G.lava[k] > 0.3 || G.h[k] > 300) continue;
    const R = REGIONS[G.reg[k]];
    if (!R.trees || rnd() > R.trees[1]) continue;
    tree(ctx, R.trees[0], X(x), Y(z), 9 + rnd() * 6, R.tree ?? '#1a2d20');
  }
}

// Montagnes : sur les crêtes et les hauts plateaux
function mountains(ctx, G, rnd) {
  const step = 36;
  for (let py = step / 2; py < DH; py += step) for (let px = step / 2; px < DW; px += step) {
    const x = px / K + X0 + (rnd() - 0.5) * 50, z = py / K + Z0 + (rnd() - 0.5) * 50;
    const k = cellAt(x, z);
    if (k < 0 || G.sea[k] || G.wet[k] > 0.3) continue;
    const hh = G.h[k];
    const p = ss(120, 260, hh) * (0.12 + 0.5 * G.ridge[k]) * (G.lava[k] > 0.5 ? 0.6 : 1);
    if (rnd() > p) continue;
    peak(ctx, X(x), Y(z), 5 + Math.min(hh, 600) * 0.02 + rnd() * 3, hh > 330);
  }
}

// Lucioles et champignons lumineux des bois
function glints(ctx, G, rnd) {
  ctx.beginPath();
  for (let j = 0; j < NZ; j += 3) for (let i = 0; i < NX; i += 3) {
    const k = j * NX + i;
    if (G.sea[k] || !REGIONS[G.reg[k]].glow || rnd() > 0.12) continue;
    const x = i * CELL * K, y = j * CELL * K;
    ctx.moveTo(x + 1.8, y); ctx.arc(x, y, 1.8, 0, Math.PI * 2);
  }
  ctx.fillStyle = 'rgba(140, 255, 190, .85)';
  ctx.fill();
}

// Texte : lettres claires et liseré sombre, lisibles sur toutes les couleurs
function label(ctx, text, x, y, size, color = '#eadbb2', style = '') {
  ctx.font = `${style}${size}px ${SERIF}`;
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.lineJoin = 'round';
  ctx.lineWidth = size / 5;
  ctx.strokeStyle = 'rgba(8, 6, 6, .9)';
  ctx.strokeText(text, x, y);
  ctx.fillStyle = color;
  ctx.fillText(text, x, y);
}
// Un nom long sur deux lignes, coupé à l'espace le plus proche du milieu
function splitName(name) {
  if (name.length < 15) return [name];
  const m = name.length / 2;
  let best = -1;
  for (let k = 0; k < name.length; k++) {
    if (name[k] === ' ' && (best < 0 || Math.abs(k - m) < Math.abs(best - m))) best = k;
  }
  return best < 0 ? [name] : [name.slice(0, best), name.slice(best + 1)];
}

// Noms des régions, avec leur symbole ; la mer a son propre nom
function regions(ctx) {
  for (const R of REGIONS) {
    const [x, z] = fracToWorld(R.x, R.y);
    const px = X(x), py = Y(z);
    if (R.sea) { label(ctx, R.name, px, py, 48, '#a9cad4', 'italic '); continue; }
    if (R.lm) symbol(ctx, R.lm, px, py + 14, 44);
    // Le Bois des Chuchotements : nom au-dessus, pour laisser la place au marché
    const lines = splitName(R.name), above = R.id === 'bois';
    lines.forEach((t, k) => label(ctx, t, px, above ? py - 62 - (lines.length - 1 - k) * 42 : py + 52 + k * 42, 38));
  }
}

// Le Marché des Chuchotements (étoile dorée, point de départ) et Corbeval
function places(ctx) {
  const [mx, mz] = MARCHE;
  const cx = X(mx), cy = Y(mz);
  ctx.beginPath();
  for (let k = 0; k < 10; k++) {
    const rad = k % 2 ? 6 : 14, a = -Math.PI / 2 + (k * Math.PI) / 5;
    const px = cx + Math.cos(a) * rad, py = cy + Math.sin(a) * rad;
    if (k) ctx.lineTo(px, py); else ctx.moveTo(px, py);
  }
  ctx.closePath();
  ctx.fillStyle = '#f2c86a'; ctx.fill();
  ctx.strokeStyle = '#2a1a08'; ctx.lineWidth = 2.5; ctx.stroke();
  label(ctx, 'Marché des Chuchotements', cx, cy + 36, 26, '#f2d58a', 'italic ');
  const [vx, vz] = CORBEVAL;
  symbol(ctx, 'cite', X(vx), Y(vz) + 8, 20);
  label(ctx, 'Corbeval', X(vx), Y(vz) + 32, 24, '#e7d7aa', 'italic ');
}

// Cartouche du titre, en haut à droite
function cartouche(ctx) {
  const w = 1000, h = 196, x = DW - w - 36, y = 36;
  ctx.fillStyle = 'rgba(10, 8, 7, .92)';
  ctx.fillRect(x, y, w, h);
  ctx.strokeStyle = '#b8924a'; ctx.lineWidth = 4; ctx.strokeRect(x, y, w, h);
  ctx.strokeStyle = '#6e5428'; ctx.lineWidth = 1.5; ctx.strokeRect(x + 12, y + 12, w - 24, h - 24);
  ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
  ctx.fillStyle = '#d8b56a'; ctx.font = `62px ${GOTHIC}`;
  ctx.fillText('Royaume d’Éternombre', x + w / 2, y + 76);
  ctx.fillStyle = '#b89a6a'; ctx.font = `italic 30px ${SERIF}`;
  ctx.fillText('Une terre de cendres, de sang et de mystères…', x + w / 2, y + 146);
}

// Boussole, en haut à gauche
function compass(ctx, cx, cy, r) {
  ctx.save();
  ctx.translate(cx, cy);
  for (let k = 0; k < 8; k++) {
    const a = (k * Math.PI) / 4 - Math.PI / 2;           // N en haut
    const long = k % 2 === 0 ? r : r * 0.6;
    const half = (k % 2 === 0 ? 0.16 : 0.12) * r;
    const tx = Math.cos(a) * long, ty = Math.sin(a) * long;
    const lx = Math.cos(a - Math.PI / 2) * half, ly = Math.sin(a - Math.PI / 2) * half;
    ctx.beginPath(); ctx.moveTo(tx, ty); ctx.lineTo(lx, ly); ctx.lineTo(-lx, -ly); ctx.closePath();
    ctx.fillStyle = k % 2 === 0 ? '#c9a85a' : '#7a5e2c';
    ctx.fill(); ctx.strokeStyle = '#1a1208'; ctx.lineWidth = 2; ctx.stroke();
  }
  ctx.beginPath(); ctx.arc(0, 0, r * 0.2, 0, Math.PI * 2);
  ctx.fillStyle = '#16100c'; ctx.fill(); ctx.strokeStyle = '#c9a85a'; ctx.lineWidth = 3; ctx.stroke();
  ctx.fillStyle = '#e8c774'; ctx.font = `bold 34px ${SERIF}`;
  ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
  ctx.fillStyle = '#d0503c'; ctx.fillText('N', 0, -r - 22);
  ctx.fillStyle = '#e8c774';
  ctx.fillText('S', 0, r + 22); ctx.fillText('E', r + 24, 0); ctx.fillText('O', -r - 24, 0);
  ctx.restore();
}

// Légende, en bas à gauche
function legend(ctx) {
  const w = 460, h = 660, x = 36, y = DH - h - 36;
  ctx.fillStyle = 'rgba(12, 9, 7, .92)';
  ctx.fillRect(x, y, w, h);
  ctx.strokeStyle = '#b8924a'; ctx.lineWidth = 3; ctx.strokeRect(x, y, w, h);
  ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
  ctx.fillStyle = '#d8b56a'; ctx.font = `38px ${GOTHIC}`;
  ctx.fillText('Légende', x + w / 2, y + 46);
  const items = [['capitale', 'Capitale'], ['cite', 'Cité'], ['ruines', 'Ruines'], ['donjon', 'Donjon'],
    ['tour', 'Tour'], ['maudit', 'Lieu Maudit'], ['foret', 'Forêt'], ['montagne', 'Montagne'],
    ['fleuve', 'Fleuve'], ['frontiere', 'Frontière']];
  items.forEach(([kind, text], i) => {
    const cy = y + 118 + i * 52;
    symbol(ctx, kind, x + 66, cy + 18, 30);
    ctx.textAlign = 'left';
    ctx.fillStyle = '#e0cfa6'; ctx.font = `30px ${SERIF}`;
    ctx.fillText(text, x + 122, cy + 16);
  });
}

// Échelle, en bas à droite : 1 km = 500 px
function scale(ctx) {
  const x0 = DW - 36 - 500, y0 = DH - 70;
  ctx.fillStyle = 'rgba(12, 9, 7, .92)';
  ctx.fillRect(x0 - 24, y0 - 50, 548, 96);
  ctx.textAlign = 'center'; ctx.textBaseline = 'alphabetic';
  ctx.fillStyle = '#d8b56a'; ctx.font = `italic 22px ${SERIF}`;
  ctx.fillText('Échelle', x0 + 250, y0 - 18);
  for (let k = 0; k < 4; k++) { ctx.fillStyle = k % 2 ? '#eadbb2' : '#16100c'; ctx.fillRect(x0 + k * 125, y0, 125, 14); }
  ctx.strokeStyle = '#eadbb2'; ctx.lineWidth = 2; ctx.strokeRect(x0, y0, 500, 14);
  ctx.fillStyle = '#e0cfa6'; ctx.font = `22px ${SERIF}`;
  ['0', '250 m', '500 m', '750 m', '1 km'].forEach((t, k) => ctx.fillText(t, x0 + k * 125, y0 + 40));
}

// Cadre, comme le bord d'un parchemin ancien
function frame(ctx) {
  ctx.strokeStyle = '#8a6a34'; ctx.lineWidth = 8; ctx.strokeRect(4, 4, DW - 8, DH - 8);
  ctx.strokeStyle = '#2a1e10'; ctx.lineWidth = 3; ctx.strokeRect(18, 18, DW - 36, DH - 36);
}

// La carte complète. W : largeur en pixels du canvas (3000 pour le jeu, plus pour une image nette).
// Le dessin vectoriel reste dans le repère de 3000 px : seule la netteté change.
export function renderAtlas(W = 3000) {
  const G = grid();
  const H = Math.round((W * WORLD.H) / WORLD.W);
  const ctx = terrain(W, H, G);
  const rnd = prng(7);
  ctx.setTransform(W / DW, 0, 0, W / DW, 0, 0);
  waves(ctx, G, rnd);
  rivers(ctx);
  roads(ctx);
  borders(ctx, G);
  woods(ctx, G, rnd);
  mountains(ctx, G, rnd);
  glints(ctx, G, rnd);
  regions(ctx);
  places(ctx);
  cartouche(ctx);
  compass(ctx, 190, 190, 110);
  legend(ctx);
  scale(ctx);
  frame(ctx);
  return ctx.canvas;
}
