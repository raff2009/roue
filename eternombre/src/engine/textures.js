// Textures procédurales (albedo + normal map), générées au démarrage : aucun asset à charger.
// Les motifs sont périodiques pour se répéter sans couture.
import * as THREE from 'three';

const TAU = Math.PI * 2;

function hash2(i, j, s) {
  let h = Math.imul(i | 0, 374761393) + Math.imul(j | 0, 668265263) + Math.imul(s | 0, 1442695041);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  h ^= h >>> 16;
  return (h >>> 0) / 4294967295;
}

// Bruit de valeur périodique (Px, Py en cases)
function vn(x, y, Px, Py, s = 0) {
  const xi = Math.floor(x), yi = Math.floor(y);
  const fx = x - xi, fy = y - yi;
  const u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy);
  const x0 = ((xi % Px) + Px) % Px, x1 = (x0 + 1) % Px;
  const y0 = ((yi % Py) + Py) % Py, y1 = (y0 + 1) % Py;
  const a = hash2(x0, y0, s), b = hash2(x1, y0, s), c = hash2(x0, y1, s), d = hash2(x1, y1, s);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}

// Fractal périodique ; u, v dans [0, 1)
function pf(u, v, fx, fy, oct = 3, s = 0) {
  let sum = 0, amp = 0.5, norm = 0;
  let ax = fx, ay = fy;
  for (let o = 0; o < oct; o++) {
    sum += amp * vn(u * ax, v * ay, ax, ay, s + o * 17);
    norm += amp;
    amp *= 0.5;
    ax *= 2; ay *= 2;
  }
  return sum / norm;
}

// Voronoï périodique : distances aux deux points les plus proches + identifiant de cellule
function voronoi(u, v, n, s = 0) {
  const x = u * n, y = v * n;
  const xi = Math.floor(x), yi = Math.floor(y);
  let f1 = 9, f2 = 9, id = 0;
  for (let dj = -1; dj <= 1; dj++) {
    for (let di = -1; di <= 1; di++) {
      const cx = xi + di, cy = yi + dj;
      const wx = ((cx % n) + n) % n, wy = ((cy % n) + n) % n;
      const px = cx + 0.12 + 0.76 * hash2(wx, wy, s) - x;
      const py = cy + 0.12 + 0.76 * hash2(wx, wy, s + 1) - y;
      const d = Math.hypot(px, py);
      if (d < f1) { f2 = f1; f1 = d; id = hash2(wx, wy, s + 2); }
      else if (d < f2) f2 = d;
    }
  }
  return { f1, f2, id };
}

// Couleur hexadécimale -> [r, g, b] dans [0, 1] (valeurs sRGB, décodées par la texture)
const srgb = (hex) => {
  const n = parseInt(hex.slice(1), 16);
  return [((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255];
};

// Génère albedo + normal à partir d'une fonction hauteur h(u,v) et d'une fonction couleur c(u,v,h,out)
function bake(size, height, albedo, strength = 2.2) {
  const H = new Float32Array(size * size);
  const A = new Float32Array(size * size * 3);
  const out = [0, 0, 0];
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const u = x / size, v = y / size;
      const h = height(u, v);
      H[y * size + x] = h;
      albedo(u, v, h, out);
      const k = (y * size + x) * 3;
      A[k] = out[0]; A[k + 1] = out[1]; A[k + 2] = out[2];
    }
  }
  const data = new Uint8Array(size * size * 4);
  const nd = new Uint8Array(size * size * 4);
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const i = y * size + x, k = i * 4;
      data[k] = clamp255(A[i * 3]); data[k + 1] = clamp255(A[i * 3 + 1]); data[k + 2] = clamp255(A[i * 3 + 2]); data[k + 3] = 255;
      const xl = (x - 1 + size) % size, xr = (x + 1) % size, yt = (y - 1 + size) % size, yb = (y + 1) % size;
      const dx = (H[y * size + xr] - H[y * size + xl]) * strength;
      const dy = (H[yb * size + x] - H[yt * size + x]) * strength;
      const inv = 1 / Math.sqrt(dx * dx + dy * dy + 1);
      nd[k] = clamp255((-dx * inv) * 0.5 + 0.5);
      nd[k + 1] = clamp255((-dy * inv) * 0.5 + 0.5);
      nd[k + 2] = clamp255(inv * 0.5 + 0.5);
      nd[k + 3] = 255;
    }
  }
  return { data, nd };
}
const clamp255 = (x) => (x <= 0 ? 0 : x >= 1 ? 255 : Math.round(x * 255));

function toTextures(size, { data, nd }, repeat = 1) {
  const map = new THREE.DataTexture(data, size, size, THREE.RGBAFormat);
  map.colorSpace = THREE.SRGBColorSpace;
  const normalMap = new THREE.DataTexture(nd, size, size, THREE.RGBAFormat);
  normalMap.colorSpace = THREE.NoColorSpace;
  for (const t of [map, normalMap]) {
    t.wrapS = t.wrapT = THREE.RepeatWrapping;
    t.magFilter = THREE.LinearFilter;
    t.minFilter = THREE.LinearMipmapLinearFilter;
    t.generateMipmaps = true;
    t.anisotropy = 8;
    t.needsUpdate = true;
  }
  return { map, normalMap, repeat };
}

const cache = {};

function mix3(a, b, t, out) { out[0] = a[0] + (b[0] - a[0]) * t; out[1] = a[1] + (b[1] - a[1]) * t; out[2] = a[2] + (b[2] - a[2]) * t; }

// ---- Générateurs ------------------------------------------------------------
const GEN = {
  // Pierre de taille en appareil régulier (enceintes, donjon)
  stone() {
    const base = srgb('#8d877c'), mortar = srgb('#3b3833');
    return bake(512, (u, v) => {
      const rows = 4, r = Math.floor(v * rows), off = (r & 1) * 0.5;
      const fu = (u * 2 + off) % 1, fv = (v * rows) % 1;
      const eu = Math.min(fu, 1 - fu), ev = Math.min(fv, 1 - fv);
      const mort = eu < 0.025 || ev < 0.035;
      const id = hash2(Math.floor(u * 2 + off) % 2, r, 3);
      const grain = pf(u, v, 8, 8, 3, 5);
      return mort ? 0.12 : 0.6 + 0.25 * id + 0.12 * grain - 0.1 * Math.min(eu, ev) * 0;
    }, (u, v, h, o) => {
      const rows = 4, r = Math.floor(v * rows), off = (r & 1) * 0.5;
      const fu = (u * 2 + off) % 1, fv = (v * rows) % 1;
      const eu = Math.min(fu, 1 - fu), ev = Math.min(fv, 1 - fv);
      const mort = eu < 0.025 || ev < 0.035;
      const id = hash2(Math.floor(u * 2 + off) % 2, r, 3);
      const n = pf(u, v, 16, 16, 4, 9);
      if (mort) mix3(mortar, mortar, 0, o); else mix3(base, base, 0, o);
      const k = mort ? 0.75 : 0.85 + 0.3 * id;
      o[0] = clampf(o[0] * k * (0.8 + 0.4 * n)); o[1] = clampf(o[1] * k * (0.8 + 0.4 * n)); o[2] = clampf(o[2] * k * (0.8 + 0.4 * n));
    });
  },

  // Pavés irréguliers (marché, rues)
  cobble() {
    const base = srgb('#6f6a60');
    return bake(512, (u, v) => {
      const { f1, f2 } = voronoi(u, v, 9, 11);
      return 0.3 + 0.7 * smooth(0.0, 0.22, f2 - f1) * (0.7 + 0.3 * (1 - f1));
    }, (u, v, h, o) => {
      const { f2, f1, id } = voronoi(u, v, 9, 11);
      const mort = f2 - f1 < 0.07;
      const n = pf(u, v, 12, 12, 3, 21);
      const k = mort ? 0.45 : 0.75 + 0.4 * id;
      o[0] = clampf(base[0] * k * (0.8 + 0.4 * n)); o[1] = clampf(base[1] * k * (0.78 + 0.4 * n)); o[2] = clampf(base[2] * k * (0.75 + 0.4 * n));
    });
  },

  // Dalles de chemin (pierre plus claire)
  flag() {
    const base = srgb('#7d776b');
    return bake(512, (u, v) => {
      const { f1, f2 } = voronoi(u, v, 5, 41);
      return 0.25 + 0.75 * smooth(0.0, 0.3, f2 - f1);
    }, (u, v, h, o) => {
      const { f2, f1, id } = voronoi(u, v, 5, 41);
      const edge = f2 - f1 < 0.09;
      const n = pf(u, v, 14, 14, 3, 31);
      const k = edge ? 0.5 : 0.8 + 0.35 * id;
      o[0] = clampf(base[0] * k * (0.8 + 0.35 * n)); o[1] = clampf(base[1] * k * (0.8 + 0.35 * n)); o[2] = clampf(base[2] * k * (0.8 + 0.35 * n));
    });
  },

  // Enduit de plâtre usé
  plaster() {
    const base = srgb('#d6cbb2');
    return bake(256, (u, v) => 0.5 + 0.12 * pf(u, v, 6, 6, 4, 51), (u, v, h, o) => {
      const n = pf(u, v, 8, 8, 4, 52);
      const stain = smooth(0.55, 0.8, pf(u, v, 3, 3, 3, 53));
      const crack = Math.abs(pf(u, v, 10, 10, 2, 54) - 0.5) < 0.012 ? 0.7 : 1;
      const k = (0.84 + 0.25 * n) * (1 - 0.22 * stain) * crack;
      o[0] = clampf(base[0] * k); o[1] = clampf(base[1] * k); o[2] = clampf(base[2] * k);
    }, 1.2);
  },

  // Planches de bois
  wood() {
    const base = srgb('#6b4426');
    return bake(256, (u, v) => {
      const r = Math.floor(v * 6), fv = (v * 6) % 1;
      const seam = Math.min(fv, 1 - fv) < 0.04;
      return seam ? 0.1 : 0.55 + 0.1 * hash2(r, 0, 7) + 0.1 * pf(u, v, 3, 36, 2, 61);
    }, (u, v, h, o) => {
      const r = Math.floor(v * 6), fv = (v * 6) % 1;
      const seam = Math.min(fv, 1 - fv) < 0.04;
      const g = pf(u, v, 3, 36, 3, 62);
      const k = seam ? 0.35 : (0.75 + 0.5 * hash2(r, 1, 7)) * (0.7 + 0.6 * g);
      o[0] = clampf(base[0] * k); o[1] = clampf(base[1] * k); o[2] = clampf(base[2] * k);
    });
  },

  // Écorce d'arbre mort
  bark() {
    const base = srgb('#4a4037');
    return bake(256, (u, v) => {
      const ridge = pf(u, v, 10, 2, 3, 71);
      return 0.3 + 0.7 * (1 - Math.abs(ridge - 0.5) * 2);
    }, (u, v, h, o) => {
      const n = pf(u, v, 12, 3, 3, 72);
      const k = 0.6 + 0.7 * n;
      o[0] = clampf(base[0] * k * 1.05); o[1] = clampf(base[1] * k); o[2] = clampf(base[2] * k * 0.95);
    }, 2.5);
  },

  // Tuiles rondes en rangs décalés
  roof() {
    const base = srgb('#7a3a25');
    return bake(256, (u, v) => {
      const rows = 8, r = Math.floor(v * rows), fv = (v * rows) % 1;
      const fu = (u * 6 + (r & 1) * 0.5) % 1;
      return 0.2 + 0.8 * Math.sqrt(Math.max(0, 1 - Math.pow(fu * 2 - 1, 2))) * (0.6 + 0.4 * Math.sin(fv * Math.PI));
    }, (u, v, h, o) => {
      const n = pf(u, v, 8, 8, 3, 81);
      const k = (0.7 + 0.5 * h) * (0.8 + 0.4 * n);
      o[0] = clampf(base[0] * k); o[1] = clampf(base[1] * k); o[2] = clampf(base[2] * k);
    }, 2.0);
  },

  // Roche de falaise (strates et fissures)
  rock() {
    const base = srgb('#5d5950');
    return bake(256, (u, v) => {
      const s = Math.sin((v * 7 + 0.6 * pf(u, v, 4, 4, 3, 91)) * Math.PI * 2);
      return 0.5 + 0.25 * s + 0.25 * pf(u, v, 8, 8, 4, 92);
    }, (u, v, h, o) => {
      const sp = pf(u, v, 16, 16, 2, 93);
      const k = (0.6 + 0.6 * h) * (0.85 + 0.3 * sp);
      o[0] = clampf(base[0] * k); o[1] = clampf(base[1] * k); o[2] = clampf(base[2] * k * 0.98);
    }, 3.0);
  },

  // Terre battue et cailloux
  dirt() {
    const base = srgb('#5c4a35');
    return bake(256, (u, v) => {
      const { f1 } = voronoi(u, v, 18, 101);
      return 0.45 + 0.4 * (f1 < 0.3 ? 1 : 0) + 0.15 * pf(u, v, 8, 8, 3, 102);
    }, (u, v, h, o) => {
      const { f1, id } = voronoi(u, v, 18, 101);
      const stone = f1 < 0.2;
      const n = pf(u, v, 10, 10, 3, 103);
      const k = stone ? 0.8 + 0.5 * id : 0.7 + 0.6 * n;
      o[0] = clampf(base[0] * k * (stone ? 1.2 : 1)); o[1] = clampf(base[1] * k * (stone ? 1.2 : 1)); o[2] = clampf(base[2] * k * (stone ? 1.15 : 1));
    }, 1.6);
  },

  // Brique rouge (cheminées, four)
  brick() {
    const base = srgb('#7b3b2a'), mortar = srgb('#8e8576');
    return bake(256, (u, v) => {
      const rows = 6, r = Math.floor(v * rows), off = (r & 1) * 0.5;
      const fu = (u * 3 + off) % 1, fv = (v * rows) % 1;
      return Math.min(fu, 1 - fu) < 0.04 || Math.min(fv, 1 - fv) < 0.07 ? 0.15 : 0.8 + 0.1 * pf(u, v, 6, 6, 2, 111);
    }, (u, v, h, o) => {
      const rows = 6, r = Math.floor(v * rows), off = (r & 1) * 0.5;
      const fu = (u * 3 + off) % 1, fv = (v * rows) % 1;
      const mort = Math.min(fu, 1 - fu) < 0.04 || Math.min(fv, 1 - fv) < 0.07;
      const n = pf(u, v, 8, 8, 3, 112);
      if (mort) { o[0] = mortar[0]; o[1] = mortar[1]; o[2] = mortar[2]; return; }
      const k = (0.75 + 0.5 * hash2(Math.floor(u * 3 + off), r, 113)) * (0.85 + 0.3 * n);
      o[0] = clampf(base[0] * k); o[1] = clampf(base[1] * k); o[2] = clampf(base[2] * k);
    });
  },

  // Tissu tissé (bannières, tapisseries)
  cloth() {
    return bake(128, (u, v) => 0.5 + 0.06 * Math.sin(u * TAU * 40) * Math.sin(v * TAU * 40), (u, v, h, o) => {
      const n = pf(u, v, 6, 6, 2, 121);
      const k = 0.85 + 0.2 * h + 0.1 * n;
      o[0] = clampf(k); o[1] = clampf(k); o[2] = clampf(k);
    }, 1.0);
  },
};

function smooth(a, b, x) { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); }
function clampf(x) { return x < 0 ? 0 : x > 1 ? 1 : x; }

const REPEAT = {
  stone: 1, cobble: 1, flag: 1, plaster: 1, wood: 1, bark: 1, roof: 1, rock: 1, dirt: 1, brick: 1, cloth: 1,
};

// Renvoie { map, normalMap } pour une matière procédurale (mise en cache)
export function proceduralTexture(name) {
  if (!cache[name]) {
    const gen = GEN[name];
    if (!gen) throw new Error('texture inconnue : ' + name);
    const { data, nd, size } = gen();
    cache[name] = toTextures(data.length ? Math.sqrt(data.length / 4) : 256, { data, nd }, REPEAT[name]);
  }
  return cache[name];
}

// ---- Canvas : alpha (lierre, herbe), dégradé lumineux, enseignes -------------
function canvas(w, h) {
  const c = document.createElement('canvas');
  c.width = w; c.height = h;
  return [c, c.getContext('2d')];
}

export function alphaSprite(kind, seed = 1) {
  const key = 'alpha:' + kind + seed;
  if (cache[key]) return cache[key];
  const [c, g] = canvas(256, 256);
  const r = mulberry(seed);
  g.clearRect(0, 0, 256, 256);
  if (kind === 'ivy') {
    for (let i = 0; i < 90; i++) {
      const x = 20 + r() * 216, y = 20 + r() * 216, s = 10 + r() * 16;
      g.save();
      g.translate(x, y); g.rotate(r() * Math.PI * 2);
      const light = 0.45 + r() * 0.35;
      g.fillStyle = `rgba(${Math.round(40 * light)},${Math.round(84 * light)},${Math.round(36 * light)},0.95)`;
      g.beginPath(); g.ellipse(0, 0, s * 0.45, s, 0, 0, Math.PI * 2); g.fill();
      g.strokeStyle = 'rgba(20,30,18,0.8)'; g.lineWidth = 1.5;
      g.beginPath(); g.moveTo(0, -s); g.lineTo(0, s); g.stroke();
      g.restore();
    }
  } else if (kind === 'grass') {
    for (let i = 0; i < 46; i++) {
      const x = 40 + r() * 176, h = 90 + r() * 150, lean = (r() - 0.5) * 60;
      const shade = 0.5 + r() * 0.5;
      g.strokeStyle = `rgba(${Math.round(120 * shade)},${Math.round(104 * shade)},${Math.round(58 * shade)},1)`;
      g.lineWidth = 2 + r() * 3;
      g.beginPath(); g.moveTo(x, 256); g.quadraticCurveTo(x + lean * 0.2, 256 - h * 0.6, x + lean, 256 - h); g.stroke();
    }
  }
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 4;
  cache[key] = t;
  return t;
}

export function glowTexture() {
  if (cache.glow) return cache.glow;
  const [c, g] = canvas(128, 128);
  const grd = g.createRadialGradient(64, 64, 0, 64, 64, 64);
  grd.addColorStop(0, 'rgba(255,255,255,1)');
  grd.addColorStop(0.25, 'rgba(255,255,255,0.45)');
  grd.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = grd; g.fillRect(0, 0, 128, 128);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  cache.glow = t;
  return t;
}

// Texte gravé : ombre creuse décalée sous la lettre claire
function carved(g, text, x, y, alpha = 1) {
  const fill = g.fillStyle;
  g.globalAlpha = alpha;
  g.fillStyle = 'rgba(14,7,2,0.9)';
  g.fillText(text, x + 3, y + 3);
  g.fillStyle = fill;
  g.fillText(text, x, y);
  g.globalAlpha = 1;
}

// Enseigne en bois peinte et gravée : titre, sous-titre optionnel, puis lignes [[icône, texte, détail?], ...]
export function signTexture(lines, { title = '', subtitle = '', bg = '#5a3b22', fg = '#e8d2a0', w = 512, h = 256, border = '#2a1a0e' } = {}) {
  const [c, g] = canvas(w, h);
  g.fillStyle = bg; g.fillRect(0, 0, w, h);
  for (let i = 0; i < 180; i++) {                              // grain du bois
    g.fillStyle = `rgba(0,0,0,${Math.random() * 0.08})`;
    g.fillRect(Math.random() * w, Math.random() * h, 40 + Math.random() * 120, 1 + Math.random() * 2);
  }
  g.strokeStyle = border; g.lineWidth = 14; g.strokeRect(7, 7, w - 14, h - 14);
  g.fillStyle = fg;
  g.textAlign = 'left'; g.textBaseline = 'middle';
  let y = title ? (subtitle ? h * 0.36 : h * 0.24) : h * 0.22;
  if (title) {
    // Titre aussi grand que possible sans déborder de l'enseigne : il doit se lire de loin
    let px = Math.round(h * (subtitle ? 0.27 : 0.16));
    g.font = `bold ${px}px Georgia, "Times New Roman", serif`;
    while (g.measureText(title).width > w * 0.86 && px > 18) {
      px -= 2;
      g.font = `bold ${px}px Georgia, "Times New Roman", serif`;
    }
    g.textAlign = 'center';
    carved(g, title, w / 2, y);
    y = h * 0.52;
  }
  if (subtitle) {
    g.font = `italic ${Math.round(h * 0.125)}px Georgia, "Times New Roman", serif`;
    g.textAlign = 'center';
    carved(g, subtitle, w / 2, h * 0.74, 0.92);
  }
  const step = title ? h * 0.26 : (h * 0.7) / Math.max(1, lines.length);
  for (const line of lines) {
    const [icon, text, dist] = Array.isArray(line) ? line : ['', line, ''];
    g.textAlign = 'left';
    g.font = `bold ${Math.round(h * 0.1)}px Georgia, "Times New Roman", serif`;
    g.fillText(icon, 34, y);
    g.font = `${Math.round(h * 0.1)}px Georgia, "Times New Roman", serif`;
    g.fillText(text, 90, y);
    if (dist) { g.textAlign = 'right'; g.font = `italic ${Math.round(h * 0.075)}px Georgia, serif`; g.fillText(dist, w - 34, y); }
    y += step;
  }
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 8;
  return t;
}

// Tissu à rayures (auvents de marché)
export function awningTexture(c1 = '#7a1c1c', c2 = '#d8c9a3') {
  const key = 'awning' + c1 + c2;
  if (cache[key]) return cache[key];
  const [c, g] = canvas(256, 256);
  const n = 8, sw = 256 / n;
  for (let i = 0; i < n; i++) { g.fillStyle = i % 2 ? c2 : c1; g.fillRect(i * sw, 0, sw, 256); }
  g.fillStyle = 'rgba(0,0,0,0.12)';
  for (let y = 0; y < 256; y += 4) g.fillRect(0, y, 256, 1);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  cache[key] = t;
  return t;
}

// Bannière : fond sombre et emblème doré (couronne)
export function bannerTexture() {
  if (cache.banner) return cache.banner;
  const [c, g] = canvas(256, 512);
  g.fillStyle = '#4a0d12'; g.fillRect(0, 0, 256, 512);
  g.fillStyle = '#2a070a';
  for (let y = 0; y < 512; y += 32) g.fillRect(0, y, 256, 12);
  g.strokeStyle = '#c9a85a'; g.lineWidth = 10;
  g.strokeRect(16, 16, 224, 480);
  g.fillStyle = '#c9a85a';
  g.beginPath();
  g.moveTo(70, 210); g.lineTo(90, 160); g.lineTo(110, 195); g.lineTo(128, 150); g.lineTo(146, 195); g.lineTo(166, 160); g.lineTo(186, 210);
  g.closePath(); g.fill();
  g.fillRect(70, 210, 116, 22);
  g.beginPath(); g.moveTo(128, 260); g.lineTo(160, 340); g.lineTo(128, 420); g.lineTo(96, 340); g.closePath(); g.fill();
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  cache.banner = t;
  return t;
}

// Petite fonction pseudo-aléatoire seedée pour les canvas
function mulberry(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
