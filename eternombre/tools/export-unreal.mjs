// Exporte la géographie du Royaume pour Unreal Engine et pour la mini-carte.
// Usage, depuis le dossier eternombre : node tools/export-unreal.mjs
// Écrit dans unreal/ : relief et couleurs (PNG), mini-carte, régions, lieux, routes et réglages (JSON).
// Aucune dépendance : Node seul. Relance-le après toute modification de src/atlas/world.js.

import { writeFileSync, mkdirSync } from 'node:fs';
import { deflateSync } from 'node:zlib';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  WORLD, REGIONS, MARCHE, CORBEVAL, CAS, VOLC, LAKE, LAVA, RIVERS, ROADS, fracToWorld, sample,
} from '../src/atlas/world.js';

const OUT = join(dirname(fileURLToPath(import.meta.url)), '..', 'unreal');
mkdirSync(OUT, { recursive: true });

// ---- Réglages ----------------------------------------------------------------------------------------------------
const PAS = 6;                        // 1 quad du paysage = 6 m
const N = 1324;                       // côté de l'image : 21 composantes × 63 quads + 1 (taille valide dans Unreal)
const ETENDUE = (N - 1) * PAS;        // 7938 m : le royaume (6000 × 4000 m) avec environ 1 km de mer autour
const DEMI = ETENDUE / 2;
const ECHELLE_Z = 500;                // échelle verticale Unreal (cm) : la plage va de -1280 m à +1280 m
const MER = -26;                      // fond de la mer, comme dans sample()
const KW = WORLD.W / 2, KH = WORLD.H / 2;
const EAU = [0.02, 0.05, 0.07];       // eau profonde, vers laquelle le bord du royaume descend
const FONDU = 700;                    // distance (m) entre le bord du royaume et la mer plate

const smooth = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const to8 = (c) => Math.round(Math.min(1, Math.max(0, c)) * 255);
const arrondi = (v) => Math.round(v * 10) / 10;

// Échantillon d'un point. Hors du royaume, on reprend le bord puis on descend doucement vers la mer.
const o = {};
function echantillon(x, z) {
  if (Math.abs(x) <= KW && Math.abs(z) <= KH) return sample(x, z, o);
  const xc = Math.max(-KW, Math.min(KW, x)), zc = Math.max(-KH, Math.min(KH, z));
  sample(xc, zc, o);
  const t = smooth(0, FONDU, Math.hypot(x - xc, z - zc));
  o.h += (MER - o.h) * t;
  o.r += (EAU[0] - o.r) * t;
  o.g += (EAU[1] - o.g) * t;
  o.b += (EAU[2] - o.b) * t;
  return o;
}

// ---- Relief et couleurs : ligne 0 de l'image = nord, colonne 0 = ouest ----------------------------------------------
const LIGNE_R = 1 + 2 * N;            // octet de filtre + 2 octets par pixel (16 bits)
const LIGNE_C = 1 + 3 * N;            // octet de filtre + 3 octets par pixel (RVB)
const brutR = Buffer.alloc(N * LIGNE_R);
const brutC = Buffer.alloc(N * LIGNE_C);
const brutR16 = Buffer.alloc(N * N * 2);   // même relief au format brut .r16 (16 bits, little-endian)
let hMin = Infinity, hMax = -Infinity;
for (let j = 0; j < N; j++) {
  const z = -DEMI + j * PAS;
  for (let i = 0; i < N; i++) {
    const s = echantillon(-DEMI + i * PAS, z);
    // Unreal : altitude = (valeur - 32768) × échelle Z / 128, en cm
    const v = Math.min(65535, Math.max(0, Math.round(32768 + (s.h * 100) * 128 / ECHELLE_Z)));
    const pr = j * LIGNE_R + 1 + 2 * i;
    brutR[pr] = v >> 8;
    brutR[pr + 1] = v & 255;
    brutR16.writeUInt16LE(v, 2 * (j * N + i));
    const pc = j * LIGNE_C + 1 + 3 * i;
    brutC[pc] = to8(s.r);
    brutC[pc + 1] = to8(s.g);
    brutC[pc + 2] = to8(s.b);
    if (s.h < hMin) hMin = s.h;
    if (s.h > hMax) hMax = s.h;
  }
}
if (hMax * (12800 / ECHELLE_Z) + 32768 > 65535 || hMin * (12800 / ECHELLE_Z) + 32768 < 0) console.warn('Attention : altitude hors de la plage Unreal');

// ---- Mini-carte : le royaume seul, 10 m par pixel -------------------------------------------------------------------
const MW = 600, MH = 400, PAS_M = 10;
const LIGNE_M = 1 + 3 * MW;
const brutM = Buffer.alloc(MH * LIGNE_M);
for (let j = 0; j < MH; j++) {
  for (let i = 0; i < MW; i++) {
    const s = sample(-KW + (i + 0.5) * PAS_M, -KH + (j + 0.5) * PAS_M, o);
    const p = j * LIGNE_M + 1 + 3 * i;
    brutM[p] = to8(s.r);
    brutM[p + 1] = to8(s.g);
    brutM[p + 2] = to8(s.b);
  }
}

// ---- PNG, écrit à la main ---------------------------------------------------------------------------------------
const TABLE = new Uint32Array(256);
for (let n = 0; n < 256; n++) {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  TABLE[n] = c >>> 0;
}
function crc32(octets) {
  let c = 0xffffffff;
  for (let i = 0; i < octets.length; i++) c = TABLE[(c ^ octets[i]) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}
function morceau(type, donnees) {
  const longueur = Buffer.alloc(4);
  longueur.writeUInt32BE(donnees.length);
  const bloc = Buffer.concat([Buffer.from(type, 'ascii'), donnees]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(bloc));
  return Buffer.concat([longueur, bloc, crc]);
}
function png(largeur, hauteur, profondeur, typeCouleur, lignes) {
  const entete = Buffer.alloc(13);
  entete.writeUInt32BE(largeur, 0);
  entete.writeUInt32BE(hauteur, 4);
  entete[8] = profondeur;
  entete[9] = typeCouleur;            // 0 = niveaux de gris, 2 = RVB
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    morceau('IHDR', entete),
    morceau('IDAT', deflateSync(lignes, { level: 9 })),
    morceau('IEND', Buffer.alloc(0)),
  ]);
}

const ecrire = (nom, contenu) => writeFileSync(join(OUT, nom), contenu);
ecrire(`relief_${N}.png`, png(N, N, 16, 0, brutR));
ecrire(`relief_${N}.r16`, brutR16);
ecrire(`couleur_${N}.png`, png(N, N, 8, 2, brutC));
ecrire('mini-carte_600x400.png', png(MW, MH, 8, 2, brutM));

// ---- Données -------------------------------------------------------------------------------------------------------
const json = (nom, donnees) => ecrire(nom, JSON.stringify(donnees, null, 2) + '\n');

json('regions.json', REGIONS.map((r) => {
  const [x, z] = fracToWorld(r.x, r.y);
  return { id: r.id, nom: r.name, x_m: arrondi(x), z_m: arrondi(z), couleur: r.col, symbole: r.lm ?? null, altitude_base_m: r.base ?? null, mer: !!r.sea };
}));

json('lieux.json', [
  ['Marché des Chuchotements', 'marche', MARCHE],
  ['Corbeval', 'village', CORBEVAL],
  ['Colline du Château des Ombres', 'colline', CAS],
  ['Volcan de la Crête Infernale', 'volcan', VOLC],
  ['Lac Maudit (île de la tour)', 'lac', LAKE],
  ['Mare de lave', 'lave', LAVA[0]],
  ['Mare de lave', 'lave', LAVA[1]],
].map(([nom, type, [x, z]]) => ({ nom, type, x_m: arrondi(x), z_m: arrondi(z) })));

const NOMS_FLEUVES = ['Fleuve de l’est', 'Affluent du sud'];
const NOMS_ROUTES = [
  'Château vers Ville', 'Ville vers Nécropole', 'Plaine vers Bois (chemin des Chuchotements)',
  'Forêt vers Cité', 'Marais vers Ruines', 'Désert vers Ruines', 'Lac vers Bois',
  'Crête vers Château', 'Citadelle vers Terres Gelées', 'Ville vers Royaume Démoniaque',
];
json('routes.json', {
  fleuves: RIVERS.map((rv, k) => ({ nom: NOMS_FLEUVES[k], points: rv.pts.map(([x, z, y]) => [arrondi(x), arrondi(z), arrondi(y)]) })),
  routes: ROADS.map((pts, k) => ({ nom: NOMS_ROUTES[k], points: pts.map(([x, z]) => [arrondi(x), arrondi(z)]) })),
});

json('meta.json', {
  relief: {
    fichier: `relief_${N}.png`, pixels: N, format: 'PNG 16 bits, niveaux de gris',
    pas_m: PAS, etendue_m: ETENDUE,
    echelle_unreal: { X: PAS * 100, Y: PAS * 100, Z: ECHELLE_Z },
    altitude_min_m: arrondi(hMin), altitude_max_m: arrondi(hMax), altitude_mer_m: MER,
  },
  couleur: { fichier: `couleur_${N}.png`, pixels: N, format: 'PNG 8 bits RVB' },
  mini_carte: { fichier: 'mini-carte_600x400.png', pixels: [MW, MH], pas_m: PAS_M, format: 'PNG 8 bits RVB' },
  royaume_m: { largeur: WORLD.W, hauteur: WORLD.H },
  repere: 'x vers l’est, z vers le sud, en mètres ; origine au centre du royaume ; ligne 0 de l’image = nord',
  position_unreal_cm: `X = (x + ${DEMI}) × 100 ; Y = (z + ${DEMI}) × 100 ; Z = altitude × 100 (paysage sans rotation, échelle ${PAS * 100} / ${PAS * 100} / ${ECHELLE_Z})`,
});

console.log(`relief ${N}×${N} : altitudes de ${arrondi(hMin)} à ${arrondi(hMax)} m ; fichiers écrits dans ${OUT}`);
