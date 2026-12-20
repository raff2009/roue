// Disposition du monde : zones, rivière, routes, panneaux.
// Repère : x vers l'est, z vers le sud (le nord est en -z). Unités : mètres.

export const MAP_HALF = 1000;          // monde jouable : [-1000, 1000]
export const WATER_Y = 5.0;            // niveau de l'eau de la rivière

export const CASTLE = {
  id: 'castle', name: 'Le Château de Valmorne',
  x: 0, z: -640, Y: 105,               // plateau
  half: 88,                            // demi-côté de l'enceinte
  moatIn: 94, moatOut: 106,            // fossé (distance carrée au centre)
  r: 250,
};

export const MARKET = {
  id: 'market', name: 'Le Grand Marché',
  x: 0, z: 0, Y: 14, half: 120, plazaR: 30, r: 205,
};

export const VILLAGE = {
  id: 'village', name: 'Le Village de Cendrebois',
  x: -640, z: -60, Y: 18, r: 245,
};

export const CAVE = {
  id: 'cave', name: 'Les Profondeurs de Morrhane',
  x: 712, z: -34, r: 130,
  mouth: { x: 650, z: -30 },           // paroi du fond de l'entaille
  notch: { x0: 588, x1: 648, z0: -40, z1: -20, floor: 9 },
  chamber: { x: 790, y: 0, z: -40 },   // grande salle souterraine
};

export const GRAVEYARD = {
  id: 'graveyard', name: 'Le Cimetière des Oubliés',
  x: 380, z: 300, r: 105,
};

export const STONE_CIRCLE = { x: -120, z: 430 };

export const BRIDGE = { x: -292, z: 0, Y: 8.6, width: 5.6, length: 30 };

// Points de contrôle de la rivière (monotone en z : elle traverse la carte du nord au sud)
const RIVER_CTRL = [
  [-360, -1000], [-336, -820], [-300, -640], [-268, -430], [-298, -230], [-296, -40],
  [-282, 120], [-240, 300], [-262, 500], [-318, 700], [-300, 880], [-330, 1000],
];

// Routes : points de contrôle (Catmull-Rom) + type de revêtement
export const ROADS = [
  { id: 'north', kind: 'flag', pts: [[0, -116], [0, -170], [0, -260], [2, -340], [0, -420], [0, -480], [0, -526]] },
  { id: 'west', kind: 'flag', pts: [[-116, 0], [-200, 4], [-260, 3], [-292, 0], [-330, -6], [-400, -30], [-470, -48], [-540, -62], [-604, -64]] },
  { id: 'east', kind: 'dirt', pts: [[116, 0], [200, 4], [300, -8], [400, -20], [500, -24], [560, -28], [590, -30]] },
  { id: 'south', kind: 'dirt', pts: [[0, 116], [40, 190], [120, 250], [200, 280], [282, 296]] },
  { id: 'crest', kind: 'dirt', pts: [[-600, -80], [-500, -150], [-400, -240], [-300, -330], [-200, -380], [-90, -402], [0, -408]] },
  { id: 'menhirs', kind: 'dirt', pts: [[0, 116], [-30, 220], [-80, 330], [-120, 430]] },
];

// Panneaux de bois aux carrefours : position, orientation (ry, face avant) et lignes
export const SIGNS = [
  { x: 9, z: -131, ry: 0, lines: [['↑', 'Le Château de Valmorne', '0,5 km'], ['←', 'Le Village de Cendrebois', '0,8 km']] },
  { x: -131, z: 9, ry: -Math.PI / 2, lines: [['←', 'Pont de Brumeval', '0,3 km'], ['←', 'Le Village de Cendrebois', '0,6 km']] },
  { x: 131, z: -9, ry: Math.PI / 2, lines: [['→', 'Les Profondeurs de Morrhane', '0,5 km']] },
  { x: -9, z: 131, ry: 0, lines: [['↓', 'Le Cimetière des Oubliés', '0,4 km'], ['↙', 'Les Menhirs', '0,6 km']] },
  { x: 9, z: -412, ry: 0, lines: [['↑', 'Le Château de Valmorne', '0,2 km'], ['←', 'Le Village de Cendrebois', '0,7 km']] },
];

export const ZONES = [CASTLE, MARKET, VILLAGE, CAVE, GRAVEYARD];

// Distance point -> rivière (les points de contrôle sont triés par z)
let DENSE = null;
export function riverPoints() {
  if (DENSE) return DENSE;
  const P = RIVER_CTRL;
  const out = [];
  const seg = 14;
  for (let i = 0; i < P.length - 1; i++) {
    const p0 = P[Math.max(0, i - 1)], p1 = P[i], p2 = P[i + 1], p3 = P[Math.min(P.length - 1, i + 2)];
    for (let k = 0; k < seg; k++) {
      const t = k / seg, t2 = t * t, t3 = t2 * t;
      const f = (a, b, c, d) => 0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3);
      out.push({ x: f(p0[0], p1[0], p2[0], p3[0]), z: f(p0[1], p1[1], p2[1], p3[1]) });
    }
  }
  const last = P[P.length - 1];
  out.push({ x: last[0], z: last[1] });
  DENSE = out;
  return out;
}

// Distance horizontale à la rivière (recherche dichotomique sur z)
export function riverDist(x, z) {
  const pts = riverPoints();
  let lo = 0, hi = pts.length - 1;
  while (hi - lo > 1) {
    const mid = (lo + hi) >> 1;
    if (pts[mid].z <= z) lo = mid; else hi = mid;
  }
  let best = Infinity;
  for (let k = Math.max(0, lo - 2); k <= Math.min(pts.length - 2, lo + 2); k++) {
    const a = pts[k], b = pts[k + 1];
    const dx = b.x - a.x, dz = b.z - a.z;
    const l2 = dx * dx + dz * dz || 1;
    const t = Math.max(0, Math.min(1, ((x - a.x) * dx + (z - a.z) * dz) / l2));
    const px = a.x + dx * t - x, pz = a.z + dz * t - z;
    const d = Math.sqrt(px * px + pz * pz);
    if (d < best) best = d;
  }
  return best;
}

// Points d'une route (Catmull-Rom échantillonnée tous les `step` mètres)
export function sampleRoad(pts, step = 1.2) {
  const out = [];
  const P = pts;
  for (let i = 0; i < P.length - 1; i++) {
    const p0 = P[Math.max(0, i - 1)], p1 = P[i], p2 = P[i + 1], p3 = P[Math.min(P.length - 1, i + 2)];
    const len = Math.hypot(p2[0] - p1[0], p2[1] - p1[1]);
    const n = Math.max(2, Math.ceil(len / step));
    for (let k = 0; k < n; k++) {
      const t = k / n, t2 = t * t, t3 = t2 * t;
      const f = (a, b, c, d) => 0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3);
      out.push({ x: f(p0[0], p1[0], p2[0], p3[0]), z: f(p0[1], p1[1], p2[1], p3[1]) });
    }
  }
  const e = P[P.length - 1];
  out.push({ x: e[0], z: e[1] });
  return out;
}

export function zoneAt(x, z) {
  let best = null, bestD = Infinity;
  for (const zone of ZONES) {
    const d = Math.hypot(x - zone.x, z - zone.z) / zone.r;
    if (d < 1 && d < bestD) { best = zone; bestD = d; }
  }
  return best;
}
