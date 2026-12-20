// Le Grand Marché : enceinte avec quatre portes, place pavée et fontaine, étals couverts,
// forge, taverne « Le Cerf Noir » et maisons à colombages le long des ruelles.
import * as THREE from 'three';
import { Builder, xf } from './geom.js';
import { MARKET } from './layout.js';
import { buildHouse } from './houses.js';
import { barrel, crate, table, chair, candle, bench, lantern, fireplace, signBoard, torchHolder } from './props.js';

const H = 120;        // demi-côté de l'enceinte
const T = 3;          // épaisseur du mur
const TOP = 9;        // sommet du mur
const GATE = 8;       // demi-largeur des portes
const PLAZA = 30;     // rayon de la place
const STALL_R = 37;   // distance des étals au centre

// Éléments d'un étal : [type, enseigne, couleur de l'auvent]
const STALLS = [
  ['potion', 'Potions & Élixirs', 'awnRed'], ['weapon', 'Armes & Lames', 'awnBlue'],
  ['armor', 'Armures de Fer', 'awnGreen'], ['food', 'Victuailles', 'awnRed'],
  ['weird', 'Curiosités', 'awnPurple'], ['potion', 'Fioles de Brume', 'awnPurple'],
  ['weapon', 'Forge Noire', 'awnGreen'], ['food', 'Pain & Fromage', 'awnRed'],
  ['armor', 'Heaumes Usés', 'awnBlue'], ['potion', 'Remèdes', 'awnGreen'],
  ['weird', 'Os & Reliques', 'awnRed'], ['food', 'Pommes d\'Hiver', 'awnBlue'],
  ['weapon', 'Haches', 'awnPurple'], ['potion', 'Poisons (Sur Ordonnance)', 'awnRed'],
  ['armor', 'Cuirs Bouillis', 'awnGreen'], ['weird', 'Yeux de Verre', 'awnBlue'],
];

const VIAL_KEYS = ['vialRed', 'vialGreen', 'vialBlue', 'vialViolet', 'vialGold'];

export function buildMarket(scene, ctx) {
  const B = new Builder('market');
  const F = B.with(MARKET.x, MARKET.Y, MARKET.z);
  const { lights } = ctx;

  // ---- Place et rues pavées -------------------------------------------
  F.add(new THREE.CircleGeometry(PLAZA, 56).applyMatrix4(xf(0, 0.05, 0, -Math.PI / 2, 0, 0)), 'cobble');
  F.box(8, 0.1, 2 * H - 6, 0, 0.05, 0, 'cobble');
  F.box(2 * H - 6, 0.1, 8, 0, 0.05, 0, 'cobble');

  // ---- Enceinte : quatre portes, tours d'angle, créneaux ---------------
  const wy = (TOP - (-4)) / 2 + -4;   // centre vertical des pans de mur
  const wh = TOP + 4;
  for (const side of [-1, 1]) {
    // nord (v = -H) et sud (v = +H)
    const v = side * H;
    F.box(H - GATE, wh, T, -(H + GATE) / 2, wy, v, 'stoneDark');
    F.box(H - GATE, wh, T, (H + GATE) / 2, wy, v, 'stoneDark');
    F.box(2 * GATE, 3, T, 0, TOP - 1.5, v, 'stoneDark');
    // est (u = +H) et ouest (u = -H)
    const u = side * H;
    F.box(T, wh, H - GATE, u, wy, -(H + GATE) / 2, 'stoneDark');
    F.box(T, wh, H - GATE, u, wy, (H + GATE) / 2, 'stoneDark');
    F.box(T, 3, 2 * GATE, u, TOP - 1.5, 0, 'stoneDark');
  }
  // Piliers et toits des portes
  for (const [u, v] of [[-GATE - 2, -H], [GATE + 2, -H], [-GATE - 2, H], [GATE + 2, H], [-H, -GATE - 2], [-H, GATE + 2], [H, -GATE - 2], [H, GATE + 2]]) {
    F.box(4.2, 12, 4.2, u, 4, v, 'stone');
    F.cone(3.4, 4.5, 4, u, 14.2, v, 'slate', 0, Math.PI / 4, 0);
  }
  // Créneaux
  for (let k = -H; k <= H; k += 3) {
    if (Math.abs(k) > GATE + 3) {
      F.box(1.4, 2, T + 0.2, k, TOP + 1, -H, 'stoneDark');
      F.box(1.4, 2, T + 0.2, k, TOP + 1, H, 'stoneDark');
    }
    F.box(T + 0.2, 2, 1.4, -H, TOP + 1, k, 'stoneDark');
    F.box(T + 0.2, 2, 1.4, H, TOP + 1, k, 'stoneDark');
  }
  // Tours d'angle
  for (const [u, v] of [[-H, -H], [H, -H], [-H, H], [H, H]]) {
    F.cyl(5, 5.2, 18, 14, u, 5, v, 'stoneDark');
    F.cone(6.1, 5.5, 14, u, 15.7, v, 'roof', 0, 0, 0);
    F.cyl(0.06, 0.06, 4, 5, u, 19.5, v, 'iron');
  }

  // ---- Fontaine au centre ---------------------------------------------
  F.cyl(6.3, 6.5, 1.2, 24, 0, 0.6, 0, 'stoneLight');
  F.cyl(5.6, 5.6, 0.1, 24, 0, 1.12, 0, 'water');
  F.cyl(0.9, 1.1, 2.0, 12, 0, 1.6, 0, 'stoneLight');
  F.cyl(2.6, 1.6, 0.4, 16, 0, 2.9, 0, 'stoneLight');
  F.cyl(2.2, 2.2, 0.05, 16, 0, 3.05, 0, 'water');
  F.cyl(0.4, 0.5, 1.2, 10, 0, 3.7, 0, 'stoneLight');
  F.cone(0.5, 0.6, 8, 0, 4.7, 0, 'stoneLight');
  for (let k = 0; k < 4; k++) {
    const a = (k / 4) * Math.PI * 2 + Math.PI / 4;
    F.box(0.6, 0.5, 0.6, Math.cos(a) * 3.0, 1.9, Math.sin(a) * 3.0, 'stoneLight');
  }

  // ---- Étals autour de la place ----------------------------------------
  const stallLights = [];
  STALLS.forEach(([type, title, awn], k) => {
    const a = (11.25 + k * 22.5) * Math.PI / 180;
    const sx = Math.cos(a) * STALL_R, sz = Math.sin(a) * STALL_R;
    const ry = Math.atan2(-Math.cos(a), -Math.sin(a));
    const S = F.with(sx, 0, sz, ry);
    buildStall(S, type, awn);
    // Enseigne et lumière
    const p = new THREE.Vector3(0, 3.0, 1.9).applyMatrix4(S.m);
    const board = new THREE.Vector3(0, 2.7, 2.15).applyMatrix4(S.m);
    signBoard(scene, board.x, board.y, board.z, ry, [['', title]], { w: 2.2, h: 0.6, bg: '#3e2814', post: false });
    stallLights.push(p);
  });
  // Lumière chaude sous chaque auvent
  for (const p of stallLights) {
    lights.flame(scene, p.x, p.y - 0.3, p.z, { size: 1.6, color: '#ffb868', light: true, intensity: 0.55, range: 15 });
  }

  // ---- Forge (ouverte sur la rue) ---------------------------------------
  buildForge(F, lights, scene);

  // ---- Maisons le long des ruelles ----------------------------------------
  const houseSpecs = [];
  for (const v of [-100, -84, -68, -52, 52, 68, 84, 100]) {
    houseSpecs.push([8.25, v, -Math.PI / 2]);
    houseSpecs.push([-8.25, v, Math.PI / 2]);
  }
  for (const u of [46, 62, 78, 94]) { houseSpecs.push([u, -8.5, 0]); houseSpecs.push([u, 8.5, Math.PI]); }
  for (const u of [-62, -78, -94]) houseSpecs.push([u, -8.5, 0]);
  for (const u of [-46, -62, -78, -94]) houseSpecs.push([u, 8.5, Math.PI]);
  const plasters = ['plasterWarm', 'plasterGrey', 'plasterStain', 'plasterWarm'];
  houseSpecs.forEach(([x, z, ry], i) => {
    const rnd = (Math.sin(i * 91.7) + 1) / 2;
    buildHouse(F, lights, {
      x, z, ry, y: 0,
      w: 7 + (i % 3 === 0 ? 1 : 0), d: 6.5,
      floors: i % 4 === 3 ? 1 : 2,
      plaster: plasters[i % plasters.length],
      lit: rnd > 0.35,
      interior: true,
      doorX: 0,
    });
  });
  // Coins de rue : caisses et tonneaux entre les maisons
  for (const [x, z, ry] of [[11.6, -26, 0.2], [-11.6, 26, -0.4], [10.5, 40, 1.2], [-10.5, -44, 0.7]]) {
    barrel(F.with(x, 0, z));
    crate(F.with(x + 0.9, 0, z + 1.0), 0, 0, 0, 1.0, ry);
  }

  // ---- Taverne « Le Cerf Noir » (deux étages) ----------------------------
  const TX = -44, TZ = -18;
  const tavern = buildHouse(F, lights, {
    x: TX, z: TZ, ry: 0, y: 0, w: 16, d: 12, floors: 2,
    plaster: 'plasterStain', lit: true, interior: false, doorX: 0,
  });
  furnishTavern(tavern, lights);
  signBoard(scene, ...worldOf(F, TX + 4.2, 4.6, TZ + 6.7), 0, [['', 'Bière · Vin · Chambres']], { w: 2.4, h: 0.9, title: 'LE CERF NOIR', bg: '#2e1d10', post: false });
  // Potence du panneau
  F.box(1.5, 0.12, 0.12, TX + 4.2, 4.4, TZ + 6.85, 'iron');

  // ---- Lanternes de rue -------------------------------------------------
  for (const [x, z] of [[-5.6, -24], [5.6, -24], [-5.6, 24], [5.6, 24], [-24, -5.6], [-24, 5.6], [24, -5.6], [24, 5.6]]) {
    lantern(F.with(x, 0, z), 0, 0, 0, 0);
    const p = worldOf(F, x, 3.0, z);
    lights.flame(scene, ...p, { size: 3.2, color: '#ffb35a', light: true, intensity: 1.0, range: 20 });
  }
  // Torches murales de l'enceinte, côté intérieur
  for (const [x, z] of [[-60, -116], [60, -116], [-60, 116], [60, 116], [-116, -60], [-116, 60], [116, -60], [116, 60]]) {
    torchHolder(F.with(x, 0, z), 0, 0, 0, 3.0);
    const p = worldOf(F, x, 4.0, z);
    lights.flame(scene, ...p, { size: 2.4, color: '#ffa24a', light: true, intensity: 0.8, range: 16 });
  }

  // ---- Coins isolés : bancs, tables, caisses ------------------------------
  bench(F.with(-22, 0, 14, 0.3), 0, 0, 0, 2.0);
  bench(F.with(22, 0, -14, -0.1), 0, 0, 0, 2.0);
  table(F.with(-18, 0, 42, 0.2), 0, 0, 0, 1.3, 0.8);
  candle(F.with(-18, 0, 42), 0.1, 0.92, 0.1);
  crate(F.with(19, 0, 46), 0, 0, 0, 1.1, 0.5);
  crate(F.with(19, 1.1, 46), 0, 0, 0, 0.8, 0.1);
  barrel(F.with(-26, 0, -40));
  barrel(F.with(-27.2, 0, -38));

  // Grand bassin : zone centrale plus claire (pas de lumière supplémentaire)
  B.build(scene);
  return scene;
}

// Monde : point local -> [x, y, z] (tableau pour les appels avec décomposition)
function worldOf(F, x, y, z) {
  const v = new THREE.Vector3(x, y, z).applyMatrix4(F.m);
  return [v.x, v.y, v.z];
}

// Étal couvert : poteaux, comptoir, auvent, marchandises selon le type
function buildStall(S, type, awn) {
  for (const sx of [-1.9, 1.9]) {
    S.box(0.14, 3.3, 0.14, sx, 1.65, -1.4, 'woodDark');
    S.box(0.14, 3.3, 0.14, sx, 1.65, 1.6, 'woodDark');
  }
  S.box(3.8, 0.1, 1.0, 0, 1.0, 0.9, 'woodDark');             // comptoir
  S.box(3.8, 0.9, 0.08, 0, 0.5, 1.45, 'wood');               // face
  S.box(3.8, 2.0, 0.1, 0, 2.0, -1.3, 'woodDark');            // panneau du fond
  S.box(4.4, 0.08, 3.5, 0, 3.55, 0.25, awn, 0.17, 0, 0);     // auvent incliné
  S.box(4.4, 0.5, 0.06, 0, 3.0, 2.0, awn);                   // frise

  const onC = 1.06;   // hauteur du dessus du comptoir
  if (type === 'potion') {
    for (let k = 0; k < 8; k++) {
      const x = -1.5 + k * 0.43, key = VIAL_KEYS[k % VIAL_KEYS.length];
      S.cyl(0.08, 0.08, 0.3, 8, x, onC + 0.15, 0.6, key);
      S.cyl(0.03, 0.03, 0.1, 6, x, onC + 0.35, 0.6, 'glass');
      S.cyl(0.035, 0.035, 0.05, 6, x, onC + 0.42, 0.6, 'leather');
    }
    for (let k = 0; k < 4; k++) S.cyl(0.04, 0.04, 0.9, 6, -1.5 + k * 0.2, 2.3 + k * 0.05, -1.2, 'vialGreen');
    S.box(0.7, 0.05, 0.25, 1.1, 2.2, -1.2, 'woodDark');
    S.sph(0.12, 1.1, 2.4, -1.2, 'vialBlue', 1, 1, 1, 8, 6);
  } else if (type === 'weapon') {
    for (let k = 0; k < 3; k++) {
      const x = -1.3 + k * 0.6;
      S.box(0.07, 1.5, 0.025, x, 2.5, -1.15, 'steel', 0, 0, 0.05 * (k - 1));  // lame en vertical
      S.box(0.36, 0.07, 0.08, x, 1.8, -1.15, 'iron');                          // garde
      S.box(0.07, 0.35, 0.07, x, 1.6, -1.15, 'leather');                       // poignée
    }
    S.cyl(0.42, 0.42, 0.05, 14, 0.05, 1.6, 1.0, 'redCloth', Math.PI / 2, 0, 0);
    S.sph(0.08, 0.05, 1.6, 1.07, 'gold');
    S.cyl(0.42, 0.42, 0.05, 14, -0.9, 1.6, 1.0, 'blueCloth', Math.PI / 2, 0, 0);
    for (let k = 0; k < 2; k++) {
      const x = -0.5 + k * 1.1;
      S.box(0.07, 0.8, 0.07, x, onC + 0.4, 0.8, 'woodDark', 0, 0, 0.5);
      S.box(0.32, 0.26, 0.06, x + 0.12, onC + 0.8, 0.8, 'steel', 0, 0, 0.5);
    }
  } else if (type === 'armor') {
    for (const x of [-1.0, 0.9]) {
      S.lathe([[0.001, 0], [0.22, 0.25], [0.3, 0.6], [0.26, 1.0], [0.18, 1.25]], 12, x, onC, 0.7, 'steel');
      S.sph(0.2, x, onC + 1.42, 0.7, 'steel', 1, 1.1, 1, 10, 8);
      S.box(0.14, 0.2, 0.16, x - 0.28, onC + 1.22, 0.7, 'steel');
      S.box(0.14, 0.2, 0.16, x + 0.28, onC + 1.22, 0.7, 'steel');
      S.cyl(0.05, 0.05, 0.6, 6, x, onC - 0.02, 0.7, 'iron');
    }
    S.box(3.0, 0.5, 0.06, 0, 2.5, -1.25, 'iron');            // cotte de mailles pendue
    S.box(1.2, 0.8, 0.06, 1.1, 2.1, -1.2, 'leather');
  } else if (type === 'food') {
    for (let k = 0; k < 4; k++) S.sph(0.22, -1.2 + k * 0.5, onC + 0.16, 0.6, 'bread', 1.5, 0.75, 1, 10, 6);
    for (let k = 0; k < 2; k++) S.cyl(0.26, 0.26, 0.12, 12, -0.5 + k * 0.85, onC + 0.06, 0.2, 'cheese');
    for (let k = 0; k < 5; k++) S.sph(0.09, -1.2 + k * 0.27, onC + 0.1, -0.1, 'apple');
    S.box(3.2, 0.04, 0.04, 0, 2.4, -1.15, 'woodDark');
    for (let k = 0; k < 3; k++) {
      S.cyl(0.03, 0.03, 0.4, 5, -1.1 + k * 1.1, 2.2, -1.15, 'rope');
      S.sph(0.2, -1.1 + k * 1.1, 1.85, -1.1, 'meat', 0.8, 1.6, 0.6, 8, 6);
    }
    for (let k = 0; k < 4; k++) S.cyl(0.02, 0.02, 0.3, 4, 1.2 + (k % 2) * 0.12, 2.3 - k * 0.06, -1.1, 'herb');
  } else {
    // curiosités : crânes, livres, cristaux, bocal d'yeux
    for (let k = 0; k < 2; k++) {
      S.sph(0.15, -0.9 + k * 0.85, onC + 0.16, 0.45, 'bone', 1, 1.05, 1, 10, 8);
      S.box(0.14, 0.06, 0.12, -0.9 + k * 0.85, onC + 0.02, 0.6, 'bone');
    }
    S.box(0.42, 0.08, 0.3, 0.8, onC + 0.04, 0.45, 'leather');
    S.box(0.4, 0.06, 0.28, 0.8, onC + 0.11, 0.45, 'parchment');
    S.box(0.38, 0.1, 0.26, 0.8, onC + 0.2, 0.45, 'leather', 0, 0.2, 0);
    S.add(new THREE.OctahedronGeometry(0.16).applyMatrix4(xf(-1.5, onC + 0.2, 0.6, 0, 0.5, 0, 1, 1.6, 1)), 'crystalViolet');
    S.add(new THREE.OctahedronGeometry(0.12).applyMatrix4(xf(-1.2, onC + 0.15, 0.9, 0.2, 0.3, 0, 1, 1.5, 1)), 'crystal');
    S.cyl(0.14, 0.14, 0.34, 10, 1.5, onC + 0.17, 0.5, 'glass');
    S.sph(0.07, 1.5, onC + 0.12, 0.5, 'vialGreen', 1, 1, 1, 6, 5);
    S.cyl(0.16, 0.16, 0.06, 10, 1.5, onC + 0.36, 0.5, 'iron');
  }
}

// Forge : toiture sur poteaux, enclume, foyer, tonneau d'eau, râtelier d'outils
function buildForge(F, lights, scene) {
  const x0 = 44, z0 = 40, ry = -Math.PI / 2;
  const P = F.with(x0, 0, z0, ry);
  for (const [u, v] of [[-4.2, -3.2], [4.2, -3.2], [-4.2, 3.2], [4.2, 3.2]]) P.box(0.4, 4.4, 0.4, u, 2.2, v, 'woodBlack');
  P.box(9.6, 0.25, 8.4, 0, 4.6, 0, 'roofBurnt');
  P.box(9.2, 0.2, 7.2, 0, 4.8, 0, 'roof');
  P.box(9.6, 0.3, 0.3, 0, 4.4, 3.8, 'woodBlack');
  // Mur et foyer (fond de la forge)
  P.box(6.0, 3.2, 1.0, 0, 1.6, -3.5, 'stoneDark');
  P.box(2.6, 1.4, 0.6, -1.4, 0.7, -2.9, 'black');
  P.box(2.2, 0.2, 0.4, -1.4, 0.3, -2.7, 'fire');
  P.box(2.0, 1.2, 0.5, 1.6, 0.6, -3.2, 'stoneDark');
  P.box(1.2, 0.5, 0.8, 1.6, 1.3, -3.2, 'brick');
  // Cheminée
  P.box(1.0, 4.4, 1.0, 1.6, 3.5, -3.3, 'brick');
  // Enclume
  P.box(0.9, 0.7, 0.5, 2.6, 0.45, 0.8, 'iron');
  P.box(1.5, 0.3, 0.7, 2.6, 0.95, 0.8, 'steel');
  P.cone(0.2, 0.7, 6, 2.6, 1.2, 0.8, 'steel', 0, 0, Math.PI / 2);
  // Tonneau d'eau et charbon
  barrel(P.with(-2.9, 0, 1.8));
  for (let k = 0; k < 6; k++) P.box(0.7, 0.4, 0.6, -0.6 + (k % 3) * 0.6, 0.2, 1.8 + Math.floor(k / 3) * 0.6, 'black');
  // Râtelier d'outils au mur du fond
  P.box(3.2, 0.1, 0.15, 3.1, 2.6, -3.2, 'woodDark');
  for (let k = 0; k < 4; k++) P.box(0.1, 0.8, 0.08, 2.0 + k * 0.5, 2.2, -3.2, 'steel');
  // Table de travail
  P.box(1.8, 0.1, 0.8, -3.0, 1.0, -0.4, 'woodDark');
  P.box(1.8, 0.8, 0.8, -3.0, 0.5, -0.4, 'woodDark');
  // Lumière du foyer
  const fp = new THREE.Vector3(-1.4, 0.9, -2.5).applyMatrix4(P.m);
  lights.flame(scene, fp.x, fp.y, fp.z, { size: 4.2, color: '#ff7a20', light: true, intensity: 2.2, range: 22 });
  const fp2 = new THREE.Vector3(2.2, 2.2, 1.0).applyMatrix4(P.m);
  lights.anchor(fp2.x, fp2.y, fp2.z, '#ff9a40', 0.6, 12);
}

// Mobilier de la taverne (rez-de-chaussée). `tavern` est le Builder retourné par buildHouse.
function furnishTavern(P, lights) {
  // Comptoir le long du mur ouest et tonneaux derrière
  P.box(9.5, 1.08, 1.2, -2.8, 0.54, -3.4, 'woodDark');
  P.box(9.8, 0.1, 1.5, -2.8, 1.12, -3.4, 'wood');
  for (const x of [-6.6, -5.3, -4.0, -2.7]) barrel(P.with(x, 0, -5.3));
  for (let k = 0; k < 6; k++) P.cyl(0.05, 0.05, 0.35, 6, -5.2 + k * 0.5, 1.45, -3.6, ['vialGold', 'vialRed', 'vialGreen'][k % 3]);
  // Tables et bancs
  const spots = [[-1.2, -1.2], [3.2, -1.2], [-1.2, 3.1], [3.2, 3.1], [6.2, 0.9]];
  for (const [x, z] of spots) {
    table(P, x, 0.08, z, 1.6, 0.9, 0);
    bench(P, x, 0.08, z - 0.75, 1.5, 0);
    bench(P, x, 0.08, z + 0.75, 1.5, Math.PI);
    candle(P, x - 0.25, 1.0, z + 0.1);
    const f = new THREE.Vector3(x + 0.25, 1.2, z - 0.05).applyMatrix4(P.m);
    lights.flame(null, f.x, f.y, f.z, { size: 1.1, color: '#ffc070', light: true, intensity: 0.8, range: 12 });
  }
  // Cheminée contre le mur ouest, face à la salle
  fireplace(P, -8 + 0.4, 0.08, 1.2 + 0.0, Math.PI / 2, 2.0);
  const fpos = new THREE.Vector3(-7.2, 0.7, 1.2).applyMatrix4(P.m);
  lights.flame(null, fpos.x, fpos.y, fpos.z, { size: 4.0, color: '#ff8a3a', light: true, intensity: 2.0, range: 20 });
  // Lustres de la salle
  for (const [x, z] of [[-1.2, -1.2], [3.2, 3.1]]) {
    const q = new THREE.Vector3(x, 3.0, z).applyMatrix4(P.m);
    lights.anchor(q.x, q.y, q.z, '#ffbb66', 0.8, 14);
  }
  // Escalier droit vers l'étage, le long du mur est
  for (let k = 0; k < 9; k++) P.box(1.8, 0.3, 0.7, 6.6, 0.2 + k * 0.33, -5.2 + k * 0.42, 'woodDark');
}
