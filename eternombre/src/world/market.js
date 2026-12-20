// Le Marché des Chuchotements : vingt étals serrés sous des toiles, la taverne « Le Gobelin Ivre »
// autour d'un tronc, la tente du réveil, le feu de camp, l'arbre à runes et la barrière au sud.
import * as THREE from 'three';
import { Builder } from '../engine/geom.js';
import { rng } from '../engine/noise.js';
import { makeBanner, fenceRun, signBoard, barrel, crate, bench, table, chair, candle, fireplace, bed, lantern } from '../engine/props.js';
import { TAVERN, TENT, CAMPFIRE, RUNE_TREE, BARRIER_Z, stallSlots, stallToWorld } from '../config.js';
import { MERCHANTS, FILLER_STALLS } from '../game/data.js';

// Toiles de la palette de référence : rouge, crème et bleu nuit
const AWN = ['awnRed', 'awnNavy', 'awnRed', 'awnNavy'];
const VIALS = ['vialRed', 'vialGreen', 'vialBlue', 'vialViolet', 'vialGold'];

// Marchandises posées sur l'étal (coordonnées locales : comptoir à y = 1,04, avant à z ≈ 0,8)
function goods(S, type, r) {
  switch (type) {
    case 'potion':
      for (let i = 0; i < 5; i++) {
        const x = -1.2 + i * 0.6;
        S.cyl(0.05, 0.065, 0.2, 8, x, 1.14, 0.7, VIALS[i]);
        S.cyl(0.02, 0.025, 0.08, 6, x, 1.28, 0.7, 'glass');
      }
      for (let i = 0; i < 6; i++) S.cyl(0.05, 0.06, 0.22, 8, -1.2 + i * 0.5, 1.7, -0.95, VIALS[(i + 2) % 5]);
      S.lathe([[0.2, 0], [0.26, 0.12], [0.28, 0.24], [0.24, 0.28]], 10, 0.9, 1.04, 0.3, 'iron');
      break;
    case 'weapon':
      for (let i = 0; i < 4; i++) S.box(0.05, 1.1, 0.02, -1.0 + i * 0.65, 1.75, -1.02, 'steel', 0, 0, 0.18);
      S.cyl(0.26, 0.26, 0.05, 12, 0.9, 1.45, -1.02, 'plank', Math.PI / 2);
      S.cyl(0.26, 0.26, 0.05, 12, -0.4, 1.35, -1.02, 'woodDark', Math.PI / 2);
      S.box(0.1, 0.1, 0.42, 0.5, 1.12, 0.8, 'iron');
      S.box(0.5, 0.06, 0.5, -0.6, 1.1, 0.7, 'steel');
      break;
    case 'food':
      for (let i = 0; i < 3; i++) S.sph(0.13, -1.0 + i * 0.5, 1.2, 0.7, 'bread', 1, 0.6, 1.2, 8, 6);
      S.sph(0.16, 0.3, 1.16, 0.6, 'meat', 1, 0.6, 1, 8, 6);
      S.box(0.4, 0.12, 0.3, 0.9, 1.14, 0.95, 'cheese');
      for (let i = 0; i < 4; i++) S.sph(0.07, -0.4 + i * 0.22, 1.12, 1.0, 'apple');
      S.lathe([[0.2, 0], [0.26, 0.12], [0.28, 0.24], [0.24, 0.28]], 10, 1.5, 1.04, 0.1, 'iron');
      break;
    case 'armor':
      S.box(0.8, 0.3, 0.5, -0.7, 1.2, 0.7, 'leather');
      S.box(0.8, 0.3, 0.5, 0.2, 1.2, 0.5, 'leather');
      S.sph(0.18, 0.6, 1.25, 0.2, 'iron', 1, 0.8, 1, 8, 6);
      S.box(0.9, 0.06, 0.6, 0.1, 1.09, 0.85, 'violetCloth');
      S.cyl(0.25, 0.25, 0.12, 16, -1.0, 1.7, -1.0, 'iron', Math.PI / 2);
      S.box(1.0, 0.04, 0.02, -0.5, 1.02, 0.25, 'iron');
      break;
    case 'weird':
      for (let i = 0; i < 4; i++) S.box(0.38, 0.01, 0.3, -1.0 + i * 0.5, 1.07 + i * 0.005, 0.7, 'parchment', 0, r() * 0.6 - 0.3);
      S.sph(0.12, 0.7, 1.18, 0.5, 'crystal', 1, 1.5, 1, 6, 4);
      S.box(0.14, 0.03, 0.05, -0.3, 1.07, 1.0, 'iron');
      S.sph(0.11, 0.9, 1.12, 1.0, 'bone', 1, 0.9, 1, 8, 6);
      break;
    case 'gold':
      for (let i = 0; i < 9; i++) S.cyl(0.09, 0.09, 0.025, 10, -1.1 + (i % 5) * 0.2, 1.06 + Math.floor(i / 5) * 0.03, 0.6, 'gold');
      S.sph(0.1, 0.8, 1.14, 0.8, 'crystalViolet', 1, 1, 1, 6, 4);
      S.sph(0.1, 1.1, 1.14, 0.5, 'crystal', 1, 1, 1, 6, 4);
      S.cyl(0.03, 0.03, 0.5, 6, 0.2, 1.3, 0.7, 'bronze');
      S.box(0.5, 0.03, 0.04, 0.2, 1.55, 0.7, 'bronze');
      break;
    case 'cloth':
      ['redCloth', 'blueCloth', 'greenCloth', 'violetCloth'].forEach((k, i) => {
        S.cyl(0.12, 0.12, 0.9, 8, -1.0 + i * 0.3, 1.16, 0.7, k, 0, 0, Math.PI / 2);
      });
      S.box(1.0, 0.04, 0.02, 0.5, 1.02, 0.25, 'cloth');
      break;
    default:
      S.box(0.6, 0.3, 0.5, -0.6, 1.2, 0.7, 'sack');
      break;
  }
}

// Un étal : poteaux, dossier en planches, comptoir, toile tendue et lanterne sous l'auvent
function buildStall(B, slot, type, awnKey, r) {
  const S = B.with(slot.x, 0, slot.z, slot.ry);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) S.box(0.14, 3.0, 0.14, sx * 1.6, 1.5, sz * 1.1, 'woodDark');
  S.box(3.2, 2.2, 0.08, 0, 1.1, -1.15, 'plank');
  for (const sx of [-1, 1]) S.box(0.08, 2.1, 1.2, sx * 1.6, 1.05, -0.6, 'plank');
  S.box(3.2, 1.0, 0.7, 0, 0.5, 0.85, 'woodDark');
  S.box(3.3, 0.05, 0.85, 0, 1.02, 0.85, 'plank');
  S.box(3.0, 0.06, 0.4, 0, 1.5, -0.95, 'woodDark');
  S.box(3.0, 0.06, 0.4, 0, 2.0, -0.95, 'woodDark');
  S.box(3.7, 0.04, 2.8, 0, 2.95, 0.75, awnKey, 0.2);
  S.box(3.7, 0.34, 0.03, 0, 2.46, 2.14, awnKey);
  S.sph(0.11, 1.45, 2.2, 1.85, 'candle', 1, 1.1, 1, 8, 6);
  S.cone(0.14, 0.1, 6, 1.45, 2.36, 1.85, 'iron');
  goods(S, type, r);
  const lp = stallToWorld(slot, 1.45, 1.85);
  return { x: lp.x, y: 2.2, z: lp.z };
}

export function buildMarket(scene, ctx) {
  const r = rng(77031);
  const B = new Builder('market');
  const rects = [];      // obstacles rectangulaires (x0,x1,z0,z1)
  const circles = [];    // obstacles circulaires (x,z,r)
  const flames = [];     // positions des flammes à allumer
  const slots = stallSlots();

  // 1. Étals : nommés (avec un marchand) et anonymes
  const occupied = new Map();
  for (const m of MERCHANTS) occupied.set(`${m.side}${m.k}`, { type: m.stall, awn: m.id });
  for (const f of FILLER_STALLS) occupied.set(`${f.side}${f.k}`, { type: f.stall, awn: 'f' });
  for (const slot of slots) {
    const info = occupied.get(`${slot.side}${slot.k}`) || { type: 'cloth', awn: 'f' };
    const awnKey = AWN[(slot.k + (slot.side === 'E' ? 2 : 0)) % AWN.length];
    const lp = buildStall(B, slot, info.type, awnKey, r);
    if (slot.k % 2 === 0 || slot.side === 'E') flames.push({ x: lp.x, y: lp.y, z: lp.z, size: 1.3, intensity: 0.55, range: 13 });
    const sx = slot.side === 'W' ? -1 : 1;
    rects.push({ x0: Math.min(sx * 4.7, sx * 7.3), x1: Math.max(sx * 4.7, sx * 7.3), z0: slot.z - 1.25, z1: slot.z + 1.25 });
    // Espace entre deux étals : tonneaux, caisses et sacs
    const gz = slot.z + 2.9;
    if (gz < 40 && gz > -50 && r() < 0.75) {
      const gx = sx * 8.6;
      if (r() < 0.5) { barrel(B, gx, 0, gz, 'wood'); } else { crate(B, gx, 0, gz, 0.9, r() * 0.5, 'wood'); }
      circles.push({ x: gx, z: gz, r: 0.6 });
    }
    if (r() < 0.4) {
      const bx = sx * 8.2, bz = slot.z - 2.5;
      B.sph(0.42, bx, 0.36, bz, 'sack', 1, 0.8, 1, 8, 6);
      circles.push({ x: bx, z: bz, r: 0.45 });
    }
  }

  // 2. Lampadaires de l'allée (entre les étals, côté bord de l'allée)
  for (const z of [30.6, 6.0, -18.5]) {
    for (const sx of [-1, 1]) {
      const x = sx * 9.6;
      lantern(B, x, 0, z, sx > 0 ? -Math.PI / 2 : Math.PI / 2);
      circles.push({ x, z, r: 0.35 });
      flames.push({ x: x + sx * 0.3, y: 2.7, z, size: 1.6, intensity: 0.7, range: 14 });
    }
  }

  // 3. Taverne « Le Gobelin Ivre » : murs avec porte à l'ouest, toit à pignon, tronc géant intérieur
  const T = TAVERN;
  const cx = (T.x0 + T.x1) / 2, cz = (T.z0 + T.z1) / 2, W = T.x1 - T.x0, D = T.z1 - T.z0;
  B.box(W, 0.15, D, cx, 0.08, cz, 'plank');
  const H = 3.8, wt = 0.3;
  const doorHalf = 1.5;
  // Mur ouest : deux pans, avec une ouverture pour la porte
  B.box(wt, H, (T.doorZ - doorHalf) - T.z0, T.x0, H / 2, (T.z0 + T.doorZ - doorHalf) / 2, 'plaster');
  B.box(wt, H, T.z1 - (T.doorZ + doorHalf), T.x0, H / 2, (T.z1 + T.doorZ + doorHalf) / 2, 'plaster');
  B.box(wt, 0.9, doorHalf * 2, T.x0, 3.35, T.doorZ, 'woodDark');
  B.box(W, H, wt, cx, H / 2, T.z0, 'plaster');
  B.box(W, H, wt, cx, H / 2, T.z1, 'plaster');
  B.box(wt, H, D, T.x1, H / 2, cz, 'plaster');
  // Colombages et fenêtres éclairées sur les murs nord et sud
  for (const x of [15.0, 19.5, 24.0]) {
    B.box(1.0, 0.9, 0.2, x, 2.0, T.z0 - 0.06, 'window');
    B.box(1.0, 0.9, 0.2, x, 2.0, T.z1 + 0.06, 'window');
    B.box(0.16, H, 0.12, x + 1.6, H / 2, T.z0 - 0.05, 'woodDark');
    B.box(0.16, H, 0.12, x + 1.6, H / 2, T.z1 + 0.05, 'woodDark');
  }
  // Toit : prisme à deux pentes, étendu sur les côtés
  B.with(cx, 0, 0).extrudeZY([[T.z0 - 1, H], [T.z1 + 1, H], [cz, H + 3.3]], W + 1.2, 'roof');
  // Tronc géant qui traverse le toit, au coin nord-est
  B.cyl(1.8, 2.3, 13, 12, 24.0, 6.5, -22.6, 'bark');
  for (let i = 0; i < 4; i++) {
    const a = i * 1.57 + 0.4;
    B.bar(24.0, 2.4, -22.6, 24.0 + Math.cos(a) * 1.6, 0.1, -22.6 + Math.sin(a) * 1.6, 0.6, 'bark');
  }
  circles.push({ x: 24.0, z: -22.6, r: 2.2 });
  // Comptoir, tonneaux, tables, bancs et cheminée
  B.box(1.0, 1.1, 5.5, 17.4, 0.55, -25, 'woodDark');
  B.box(1.2, 0.08, 5.8, 17.4, 1.14, -25, 'plank');
  rects.push({ x0: 16.8, x1: 18.0, z0: -27.75, z1: -22.25 });
  for (const [bx, bz] of [[13.4, -21.4], [13.4, -22.6]]) { barrel(B, bx, 0, bz, 'wood'); circles.push({ x: bx, z: bz, r: 0.55 }); }
  for (const [tx, tz] of [[21.0, -27.0], [14.6, -27.0]]) {
    table(B, tx, 0, tz, 1.6, 0.9, 0, 'wood');
    candle(B, tx, 0.95, tz);
    bench(B, tx, 0, tz - 0.9, 1.8, 0);
    chair(B, tx + 0.9, 0, tz + 0.3, Math.PI / 2);
    circles.push({ x: tx, z: tz, r: 0.9 });
  }
  table(B, 21.2, 0, -21.4, 1.6, 0.9, Math.PI / 2, 'wood');
  candle(B, 21.2, 0.95, -21.4);
  chair(B, 20.1, 0, -21.4, -Math.PI / 2);
  fireplace(B, 25.6, 0, -25.0, -Math.PI / 2, 1.8);
  rects.push({ x0: 25.0, x1: 26.4, z0: -26.0, z1: -24.0 });

  // Collisions des murs (la porte à l'ouest reste ouverte)
  rects.push({ x0: T.x0 - 0.2, x1: T.x0 + 0.2, z0: T.z0 - 0.2, z1: T.doorZ - 1.5 });
  rects.push({ x0: T.x0 - 0.2, x1: T.x0 + 0.2, z0: T.doorZ + 1.5, z1: T.z1 + 0.2 });
  rects.push({ x0: T.x0, x1: T.x1, z0: T.z0 - 0.2, z1: T.z0 + 0.2 });
  rects.push({ x0: T.x0, x1: T.x1, z0: T.z1 - 0.2, z1: T.z1 + 0.2 });
  rects.push({ x0: T.x1 - 0.2, x1: T.x1 + 0.2, z0: T.z0, z1: T.z1 });

  // Enseigne au-dessus de la porte
  signBoard(scene, 12.05, 3.25, T.doorZ, -Math.PI / 2, [['', 'LE GOBELIN IVRE', '']], { w: 2.6, h: 0.7, title: 'Taverne', post: false });
  flames.push({ x: 17.0, y: 1.6, z: -24.0, size: 1.8, intensity: 0.9, range: 14 });
  flames.push({ x: 25.1, y: 0.9, z: -25.0, size: 2.6, intensity: 1.4, range: 15 });
  flames.push({ x: 21.0, y: 1.2, z: -27.0, size: 0.9, intensity: 0.4, range: 6 });

  // 4. Tente du réveil : cône ouvert vers l'allée, lit et coffre
  const tent = B.with(TENT.x, 0, TENT.z);
  tent.add(new THREE.ConeGeometry(2.6, 3.2, 12, 1, true, (3 * Math.PI) / 4, (3 * Math.PI) / 2).translate(0, 1.6, 0), 'awnRed');
  tent.cyl(0.05, 0.05, 3.3, 5, 0, 1.65, 0, 'iron');
  bed(tent, -0.2, 0, 0.1, Math.PI / 2);
  B.box(0.7, 0.5, 0.5, 0.9, 0.25, -0.2, 'woodDark', 0, 0.3, 0);
  flames.push({ x: TENT.x + 0.9, y: 1.1, z: TENT.z - 0.2, size: 0.9, intensity: 0.45, range: 7 });
  circles.push({ x: TENT.x + 0.9, z: TENT.z - 0.2, r: 0.4 });

  // 5. Feu de camp au pied de l'arbre à runes
  const C = CAMPFIRE;
  for (let i = 0; i < 7; i++) {
    const a = (i / 7) * Math.PI * 2;
    B.sph(0.22, C.x + Math.cos(a) * 0.62, 0.12, C.z + Math.sin(a) * 0.62, 'rock', 1, 0.7, 1, 6, 4);
  }
  for (let i = 0; i < 4; i++) {
    B.cyl(0.08, 0.1, 0.9, 6, C.x, 0.1, C.z, 'woodBlack', Math.PI / 2 * 0.3, i * 1.3, Math.PI / 2 * 0.7);
  }
  circles.push({ x: C.x, z: C.z, r: 0.9 });
  flames.push({ x: C.x, y: 0.9, z: C.z, size: 2.6, intensity: 1.5, range: 16, color: '#ff8a2a' });

  // 6. Arbre à runes : tronc massif, racines, runes luminescentes, bannière
  const R = RUNE_TREE;
  const RT = B.with(R.x, 0, R.z);
  RT.cyl(1.1, 1.5, 11, 14, 0, 5.5, 0, 'bark');
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + 0.3;
    RT.bar(Math.cos(a) * 1.0, 0.4, Math.sin(a) * 1.0, Math.cos(a) * 3.2, 0.02, Math.sin(a) * 3.2, 0.5, 'bark', 0.4);
  }
  for (let i = 0; i < 9; i++) {
    const a = r() * Math.PI * 2, y = 2.2 + r() * 5;
    RT.box(0.05, 0.28, 0.02, Math.cos(a) * 1.22, y, Math.sin(a) * 1.22, 'crystal', 0, -a, 0);
  }
  RT.sph(3.6, 0, 12.4, 0, 'leaf', 1, 0.75, 1, 12, 8);
  RT.sph(2.8, 2.2, 11.0, 1.0, 'leafDark', 1, 0.7, 1, 10, 7);
  RT.sph(2.6, -2.1, 10.6, -0.8, 'leaf', 1, 0.7, 1, 10, 7);
  circles.push({ x: R.x, z: R.z, r: 1.6 });
  flames.push({ x: R.x, y: 2.2, z: R.z, size: 2.2, intensity: 0.8, range: 14, color: '#6fe6ff' });

  // 7. Charrettes, bannières et barrière
  const cartBuild = (x, z, ry) => {
    const K = B.with(x, 0, z, ry);
    K.box(1.7, 0.16, 2.8, 0, 0.82, 0, 'plank');
    K.box(1.7, 0.42, 0.08, 0, 1.1, 1.36, 'plank');
    K.box(1.7, 0.42, 0.08, 0, 1.1, -1.36, 'plank');
    K.box(0.08, 0.42, 2.8, 0.82, 1.1, 0, 'plank');
    K.box(0.08, 0.42, 2.8, -0.82, 1.1, 0, 'plank');
    K.cyl(0.62, 0.62, 0.14, 12, 1.05, 0.62, 0.2, 'woodDark', 0, 0, Math.PI / 2);
    K.cyl(0.62, 0.62, 0.14, 12, -1.05, 0.62, 0.2, 'woodDark', 0, 0, Math.PI / 2);
    K.box(0.12, 0.12, 3.6, 0, 0.6, 2.5, 'woodDark');
    rects.push({ x0: x - 1.1, x1: x + 1.1, z0: z - 1.5, z1: z + 1.5 });
  };
  cartBuild(10.2, -4.6, 0.0);
  cartBuild(-10.4, 20.0, Math.PI);
  // Sacs et caisses à l'entrée sud
  fenceRun(B, -5.4, BARRIER_Z, 5.4, BARRIER_Z, 0, { h: 1.2, key: 'woodDark', posts: 2.2 });
  rects.push({ x0: -5.4, x1: 5.4, z0: BARRIER_Z - 0.6, z1: BARRIER_Z + 0.6 });
  signBoard(scene, 0, 1.75, BARRIER_Z + 0.2, 0, [['', 'CHEMIN BARRÉ', 'Impasse pour le moment']], { w: 2.4, h: 0.8, title: 'Attention', post: true });

  B.build(scene);

  // Bannières rouges à l'emblème d'arbre, sur des mâts le long de l'allée
  const banners = [];
  for (const [x, z, ry] of [[-9.8, 26.5, 0], [9.8, 26.5, Math.PI], [-9.8, -11.0, 0], [9.8, 2.0, Math.PI], [-9.8, 14.5, 0]]) {
    const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.08, 7.2, 6), getPoleMat());
    pole.position.set(x, 3.6, z);
    pole.castShadow = true;
    scene.add(pole);
    const b = makeBanner(1.25, 3.1);
    b.mesh.position.set(x, 6.0, z);
    b.mesh.rotation.y = ry;
    scene.add(b.mesh);
    banners.push(b);
  }
  ctx.animate((t) => { for (const b of banners) b.update(t, 0); });

  // Lumières du marché
  for (const f of flames) {
    ctx.lights.flame(null, f.x, f.y, f.z, {
      size: f.size, color: f.color ?? '#ffb060', intensity: f.intensity, range: f.range,
    });
  }
  ctx.lights.anchor(RUNE_TREE.x, 6, RUNE_TREE.z, '#6fe6ff', 0.35, 20);
  ctx.lights.anchor(TAVERN.x0 + 4, 1.8, TAVERN.doorZ, '#ffb060', 0.5, 14);

  return { rects, circles, slots };
}

let poleMat = null;
function getPoleMat() {
  if (!poleMat) poleMat = new THREE.MeshStandardMaterial({ color: '#3a2716', roughness: 0.9 });
  return poleMat;
}
