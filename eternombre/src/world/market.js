// Le Marché des Chuchotements : vingt étals serrés, la taverne « Le Gobelin Ivre » autour d'un tronc,
// la tente du réveil, le feu de camp, l'arbre à runes (sauvegarde), les charrettes, la barrière au sud,
// et quatre coffres. Chaque étal est construit par stalls.js selon son marchand ou son vendeur anonyme.
import * as THREE from 'three';
import { Builder } from '../engine/geom.js';
import { rng } from '../engine/noise.js';
import { makeBanner, fenceRun, signBoard, barrel, crate, bench, table, chair, candle, fireplace, bed, lantern } from '../engine/props.js';
import { TAVERN, TENT, CAMPFIRE, RUNE_TREE, BARRIER_Z, stallSlots } from '../config.js';
import { MERCHANTS, FILLER_STALLS, STALL_SIGNS, CHESTS } from '../game/data.js';
import { SH } from './stallShapes.js';
import { buildStall } from './stalls.js';
import { buildChest } from './chests.js';

export function buildMarket(scene, ctx) {
  const r = rng(77031);
  const B = new Builder('market');
  const rects = [];      // obstacles rectangulaires (x0,x1,z0,z1)
  const circles = [];    // obstacles circulaires (x,z,r)
  const flames = [];     // sources de lumière à allumer
  const slots = stallSlots();

  // Qui tient quel étal : marchands nommés (leur enseigne) et vendeurs anonymes
  const info = new Map();
  for (const m of MERCHANTS) if (m.side) info.set(`${m.side}${m.k}`, { stall: m.stall, sign: m.sign, merchant: true });
  for (const f of FILLER_STALLS) info.set(`${f.side}${f.k}`, { stall: f.stall, sign: STALL_SIGNS[f.stall] ?? ['', ''], merchant: false });
  // Près d'un coffre, ni tonneau ni sac : le coffre doit rester accessible
  const nearChest = (x, z) => CHESTS.some((c) => Math.hypot(c.x - x, c.z - z) < 1.6);

  // 1. Étals : contenu, enseigne et auvent. Le coup de marteau vient de l'étal de Brakkar.
  let strike = null;
  for (const slot of slots) {
    const d = info.get(`${slot.side}${slot.k}`) ?? { stall: 'cloth', sign: STALL_SIGNS.cloth, merchant: false };
    const st = buildStall(B, scene, slot, d.stall, r, d.sign);
    flames.push(...st.flames);
    for (const fn of st.anims) ctx.animate(fn);
    if (d.merchant && st.strike) strike = st.strike;
    const sx = slot.side === 'W' ? -1 : 1;
    rects.push({ x0: Math.min(sx * 4.7, sx * 7.3), x1: Math.max(sx * 4.7, sx * 7.3), z0: slot.z - 1.25, z1: slot.z + 1.25 });

    // Entre deux étals : tonneaux, caisses et sacs
    const gz = slot.z + 2.9;
    if (gz < 40 && gz > -50 && r() < 0.75 && !nearChest(sx * 8.6, gz)) {
      const gx = sx * 8.6;
      if (r() < 0.5) barrel(B, gx, 0, gz, 'wood');
      else crate(B, gx, 0, gz, 0.9, r() * 0.5, 'wood');
      circles.push({ x: gx, z: gz, r: 0.6 });
    }
    const bx = sx * 8.2, bz = slot.z - 2.5;
    if (r() < 0.4 && !nearChest(bx, bz)) {
      B.sph(0.42, bx, 0.36, bz, 'sack', 1, 0.8, 1, 8, 6);
      circles.push({ x: bx, z: bz, r: 0.45 });
    }
  }

  // 2. Lampadaires de l'allée
  for (const z of [30.6, 6.0, -18.5]) {
    for (const sx of [-1, 1]) {
      const x = sx * 9.6;
      lantern(B, x, 0, z, sx > 0 ? -Math.PI / 2 : Math.PI / 2);
      circles.push({ x, z, r: 0.35 });
      flames.push({ x: x + sx * 0.3, y: 2.7, z, size: 1.6, intensity: 0.7, range: 14 });
    }
  }

  // 3. Taverne « Le Gobelin Ivre »
  const T = TAVERN;
  const cx = (T.x0 + T.x1) / 2, cz = (T.z0 + T.z1) / 2, W = T.x1 - T.x0, D = T.z1 - T.z0;
  B.box(W, 0.15, D, cx, 0.08, cz, 'plank');
  const H = 3.8, wt = 0.3, doorHalf = 1.5;
  B.box(wt, H, (T.doorZ - doorHalf) - T.z0, T.x0, H / 2, (T.z0 + T.doorZ - doorHalf) / 2, 'plaster');
  B.box(wt, H, T.z1 - (T.doorZ + doorHalf), T.x0, H / 2, (T.z1 + T.doorZ + doorHalf) / 2, 'plaster');
  B.box(wt, 0.9, doorHalf * 2, T.x0, 3.35, T.doorZ, 'woodDark');
  B.box(W, H, wt, cx, H / 2, T.z0, 'plaster');
  B.box(W, H, wt, cx, H / 2, T.z1, 'plaster');
  B.box(wt, H, D, T.x1, H / 2, cz, 'plaster');
  for (const x of [15.0, 19.5, 24.0]) {
    B.box(1.0, 0.9, 0.2, x, 2.0, T.z0 - 0.06, 'window');
    B.box(1.0, 0.9, 0.2, x, 2.0, T.z1 + 0.06, 'window');
    B.box(0.16, H, 0.12, x + 1.6, H / 2, T.z0 - 0.05, 'woodDark');
    B.box(0.16, H, 0.12, x + 1.6, H / 2, T.z1 + 0.05, 'woodDark');
  }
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
  // Chopes pleines sur le comptoir : bois et bière ambrée
  for (const [mx, mz] of [[17.2, -26.2], [17.6, -25.6], [17.2, -25.0], [17.6, -24.4], [17.2, -23.8]]) {
    B.lathe([[0.001, 0], [0.07, 0], [0.075, 0.13], [0.078, 0.14]], 10, mx, 1.18, mz, 'woodDark');
    B.cyl(0.065, 0.065, 0.02, 10, mx, 1.3, mz, 'glassAmber');
  }
  // Étagères de bouteilles le long du mur nord, entre les fenêtres (planches collées au mur)
  const zShelf = T.z0 + 0.3;
  for (const [a, b] of [[12.7, 14.2], [15.7, 18.8], [20.2, 23.2]]) {
    for (const y of [1.5, 2.1]) {
      B.box(b - a, 0.04, 0.3, (a + b) / 2, y, zShelf, 'woodDark');
      const n = Math.floor((b - a) / 0.3);
      for (let k = 0; k < n; k++) {
        const x = a + 0.15 + k * ((b - a - 0.3) / Math.max(1, n - 1));
        B.inst('bottle', SH.bottle, ['glassBrown', 'glassGreen', 'glassAmber'][(k + Math.round(y * 10)) % 3], x, y + 0.02, zShelf);
      }
    }
  }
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
  // Murs (la porte à l'ouest reste ouverte)
  rects.push({ x0: T.x0 - 0.2, x1: T.x0 + 0.2, z0: T.z0 - 0.2, z1: T.doorZ - 1.5 });
  rects.push({ x0: T.x0 - 0.2, x1: T.x0 + 0.2, z0: T.doorZ + 1.5, z1: T.z1 + 0.2 });
  rects.push({ x0: T.x0, x1: T.x1, z0: T.z0 - 0.2, z1: T.z0 + 0.2 });
  rects.push({ x0: T.x0, x1: T.x1, z0: T.z1 - 0.2, z1: T.z1 + 0.2 });
  rects.push({ x0: T.x1 - 0.2, x1: T.x1 + 0.2, z0: T.z0, z1: T.z1 });

  signBoard(scene, 12.05, 3.25, T.doorZ, -Math.PI / 2, [['', 'LE GOBELIN IVRE', '']], { w: 2.6, h: 0.7, title: 'Taverne', post: false });
  flames.push({ x: 17.0, y: 1.6, z: -24.0, size: 1.8, intensity: 0.9, range: 14 });
  flames.push({ x: 25.1, y: 0.9, z: -25.0, size: 2.6, intensity: 1.4, range: 15 });
  flames.push({ x: 21.0, y: 1.2, z: -27.0, size: 0.9, intensity: 0.4, range: 6 });

  // 4. Coffres du marché : couvercle qui se lève, verrou à runes quand ils sont fermés à clé
  const chestMeshes = new Map();
  for (const c of CHESTS) {
    chestMeshes.set(c.id, buildChest(scene, ctx, c));
    circles.push({ x: c.x, z: c.z, r: 0.5 });
  }

  // 5. Tente du réveil (ouverte vers l'allée)
  const tent = B.with(TENT.x, 0, TENT.z);
  tent.add(new THREE.ConeGeometry(2.6, 3.2, 12, 1, true, (3 * Math.PI) / 4, (3 * Math.PI) / 2).translate(0, 1.6, 0), 'awnRed');
  tent.cyl(0.05, 0.05, 3.3, 5, 0, 1.65, 0, 'iron');
  bed(tent, -0.2, 0, 0.1, Math.PI / 2);
  tent.box(0.7, 0.5, 0.5, 0.9, 0.25, -0.2, 'woodDark', 0, 0.3, 0);
  flames.push({ x: TENT.x + 0.9, y: 1.1, z: TENT.z - 0.2, size: 0.9, intensity: 0.45, range: 7 });
  circles.push({ x: TENT.x + 0.9, z: TENT.z - 0.2, r: 0.4 });

  // 6. Feu de camp au pied de l'arbre à runes
  const C = CAMPFIRE;
  for (let i = 0; i < 7; i++) {
    const a = (i / 7) * Math.PI * 2;
    B.sph(0.22, C.x + Math.cos(a) * 0.62, 0.12, C.z + Math.sin(a) * 0.62, 'rock', 1, 0.7, 1, 6, 4);
  }
  for (let i = 0; i < 4; i++) B.cyl(0.08, 0.1, 0.9, 6, C.x, 0.1, C.z, 'woodBlack', Math.PI / 2 * 0.3, i * 1.3, Math.PI / 2 * 0.7);
  circles.push({ x: C.x, z: C.z, r: 0.9 });
  flames.push({ x: C.x, y: 0.9, z: C.z, size: 2.6, intensity: 1.5, range: 16, color: '#ff8a2a' });

  // 7. Arbre à runes : tronc massif, racines, runes luminescentes, feuillage sombre
  const R = RUNE_TREE;
  const RT = B.with(R.x, 0, R.z);
  RT.cyl(1.1, 1.5, 11, 14, 0, 5.5, 0, 'bark');
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + 0.3;
    RT.bar(Math.cos(a) * 1.0, 0.4, Math.sin(a) * 1.0, Math.cos(a) * 3.2, 0.02, Math.sin(a) * 3.2, 0.5, 'bark', 0.4);
  }
  for (let i = 0; i < 9; i++) {
    const a = r() * Math.PI * 2, y = 2.2 + r() * 5;
    const rad = 1.5 - 0.4 * (y / 11) + 0.035; // juste au-dessus de l'écorce (rayon du tronc à cette hauteur)
    RT.box(0.05, 0.28, 0.02, Math.cos(a) * rad, y, Math.sin(a) * rad, 'crystal', 0, Math.PI / 2 - a, 0);
  }
  RT.sph(3.6, 0, 12.4, 0, 'leaf', 1, 0.75, 1, 12, 8);
  RT.sph(2.8, 2.2, 11.0, 1.0, 'leafDark', 1, 0.7, 1, 10, 7);
  RT.sph(2.6, -2.1, 10.6, -0.8, 'leaf', 1, 0.7, 1, 10, 7);
  circles.push({ x: R.x, z: R.z, r: 1.6 });
  flames.push({ x: R.x, y: 2.2, z: R.z, size: 2.2, intensity: 0.8, range: 14, color: '#6fe6ff' });

  // 8. Charrettes et barrière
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
  fenceRun(B, -5.4, BARRIER_Z, 5.4, BARRIER_Z, 0, { h: 1.2, key: 'woodDark', posts: 2.2 });
  rects.push({ x0: -5.4, x1: 5.4, z0: BARRIER_Z - 0.6, z1: BARRIER_Z + 0.6 });
  signBoard(scene, 0, 1.75, BARRIER_Z + 0.2, 0, [['', 'CHEMIN BARRÉ', 'Impasse pour le moment']], { w: 2.4, h: 0.8, title: 'Attention', post: true });

  B.build(scene);

  // Bannières rouges à l'emblème d'arbre, sur des mâts le long de l'allée
  const banners = [];
  const poleMat = new THREE.MeshStandardMaterial({ color: '#3a2716', roughness: 0.9 });
  for (const [x, z, ry] of [[-9.8, 26.5, 0], [9.8, 26.5, Math.PI], [-9.8, -11.0, 0], [9.8, 2.0, Math.PI], [-9.8, 14.5, 0]]) {
    const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.08, 7.2, 6), poleMat);
    pole.position.set(x, 3.6, z);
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
    ctx.lights.flame(null, f.x, f.y, f.z, { size: f.size, color: f.color ?? '#ffb060', intensity: f.intensity, range: f.range });
  }
  ctx.lights.anchor(RUNE_TREE.x, 6, RUNE_TREE.z, '#6fe6ff', 0.35, 20);
  ctx.lights.anchor(TAVERN.x0 + 4, 1.8, TAVERN.doorZ, '#ffb060', 0.5, 14);

  return {
    rects,
    circles,
    slots,
    chests: chestMeshes,
    // Hooks de l'interface : le marteau de la forge frappe quand Brakkar améliore une arme
    hooks: { forge: () => strike?.() },
  };
}
