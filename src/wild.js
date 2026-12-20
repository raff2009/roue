// Le monde entre les zones : forêt d'arbres morts, rochers, herbes, cimetière, statues géantes brisées,
// ruines isolées et cercle de menhirs. Les éléments répétés sont des InstancedMesh par cellule.
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { Builder } from './geom.js';
import { getMat } from './materials.js';
import { rng, N } from './noise.js';
import {
  MAP_HALF, GRAVEYARD, STONE_CIRCLE, ROADS, sampleRoad, riverDist, ZONES,
} from './layout.js';
import { heightAt } from './terrain.js';
import { fenceRun } from './props.js';

const CELL = 200;

// ---- Géométries de base -------------------------------------------------------
// Arbre mort (hauteur ≈ 1) : tronc effilé, branches nues, cime parfois brisée
export function deadTreeGeometry(seed = 1) {
  const r = rng(seed);
  const b = new Builder('tree');
  b.cyl(0.07, 0.2, 1.0, 7, 0, 0.5, 0, 'bark');
  const nb = 3 + Math.floor(r() * 4);
  for (let k = 0; k < nb; k++) {
    const h = 0.4 + r() * 0.45;
    const a = r() * Math.PI * 2;
    const len = 0.22 + r() * 0.2;
    const tx = Math.cos(a) * 0.1, tz = Math.sin(a) * 0.1;
    b.cyl(0.012, 0.045, len, 5, tx + Math.cos(a) * len * 0.5, h, tz + Math.sin(a) * len * 0.5, 'bark', 0, -a, Math.PI / 2 - 0.5 - r() * 0.4);
  }
  if (r() < 0.6) b.cyl(0.04, 0.09, 0.3, 5, 0, 0.92, 0, 'bark');
  return mergeBins(b);
}

// Rocher : icosaèdre déformé et aplati
export function rockGeometry(seed = 1) {
  const r = rng(seed);
  const g = new THREE.IcosahedronGeometry(1, 2);
  const p = g.attributes.position;
  const v = new THREE.Vector3();
  for (let i = 0; i < p.count; i++) {
    v.fromBufferAttribute(p, i);
    const n = 0.82 + 0.3 * N.n2(v.x * 1.7 + seed * 3.1, v.z * 1.7 + v.y * 1.3) + 0.06 * (r() - 0.5);
    v.multiplyScalar(n);
    v.y *= 0.62 + 0.2 * r();
    p.setXYZ(i, v.x, v.y, v.z);
  }
  g.computeVertexNormals();
  g.translate(0, -0.2, 0);
  g.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(p.count * 2), 2));
  planarize(g, 3);
  return g;
}

// Touffe d'herbe sèche : deux plans croisés avec découpe alpha
export function grassGeometry() {
  const a = new THREE.PlaneGeometry(1.2, 1.1);
  a.translate(0, 0.55, 0);
  const b = a.clone();
  b.rotateY(Math.PI / 2);
  const g = mergeGeometries([a, b], false);
  return g;
}

function mergeBins(b) {
  const list = [];
  for (const arr of b.bins.values()) list.push(...arr);
  b.bins.clear();
  const nonIdx = list.map((g) => (g.index ? g.toNonIndexed() : g));
  const m = mergeGeometries(nonIdx, false);
  m.computeVertexNormals();
  return m;
}

// UV planaires simples (pour des géométries non passées par le Builder)
function planarize(g, tile) {
  const pos = g.attributes.position, nor = g.attributes.normal, uv = g.attributes.uv;
  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i), y = pos.getY(i), z = pos.getZ(i);
    const ax = Math.abs(nor.getX(i)), ay = Math.abs(nor.getY(i)), az = Math.abs(nor.getZ(i));
    let u = x, v = y;
    if (ay >= ax && ay >= az) { u = x; v = z; } else if (ax >= az) { u = z; v = y; }
    uv.setXY(i, u / tile, v / tile);
  }
  uv.needsUpdate = true;
}

// Matrice d'une instance
const _m = new THREE.Matrix4(), _q = new THREE.Quaternion(), _e = new THREE.Euler(), _p = new THREE.Vector3(), _s = new THREE.Vector3();
function instMatrix(x, y, z, ry, sx, sy, sz, rx = 0, rz = 0) {
  _e.set(rx, ry, rz);
  _q.setFromEuler(_e);
  _p.set(x, y, z);
  _s.set(sx, sy, sz);
  return _m.compose(_p, _q, _s).clone();
}

// Regroupe des instances en InstancedMesh par cellule (culling par cellule)
function placeInstanced(parent, geo, mat, items, castShadow = true) {
  const cells = new Map();
  for (const it of items) {
    const cx = Math.floor((it.x + MAP_HALF + 1500) / CELL), cz = Math.floor((it.z + MAP_HALF + 1500) / CELL);
    const k = cx * 1000 + cz;
    if (!cells.has(k)) cells.set(k, []);
    cells.get(k).push(it);
  }
  const out = [];
  for (const list of cells.values()) {
    const im = new THREE.InstancedMesh(geo, mat, list.length);
    list.forEach((it, i) => im.setMatrixAt(i, instMatrix(it.x, it.y, it.z, it.ry, it.sx, it.sy, it.sz, it.rx || 0, it.rz || 0)));
    im.instanceMatrix.needsUpdate = true;
    im.computeBoundingSphere();
    im.castShadow = castShadow;
    im.receiveShadow = true;
    parent.add(im);
    out.push(im);
  }
  return out;
}

// Distance au réseau de routes (points densifiés)
let ROAD_DENSE = null;
function roadDist(x, z) {
  if (!ROAD_DENSE) {
    ROAD_DENSE = [];
    for (const road of ROADS) for (const p of sampleRoad(road.pts, 8)) ROAD_DENSE.push(p);
  }
  let best = Infinity;
  for (const p of ROAD_DENSE) {
    const dx = p.x - x, dz = p.z - z;
    const d2 = dx * dx + dz * dz;
    if (d2 < best) best = d2;
  }
  return Math.sqrt(best);
}

// Zones aménagées : distance à leur bord (négatif à l'intérieur)
function zoneMargin(x, z) {
  let m = Infinity;
  for (const zone of ZONES) m = Math.min(m, Math.hypot(x - zone.x, z - zone.z) - zone.r);
  return m;
}

// Forêt : clusters bruités (plus dense à l'ouest, clairières à l'est)
function forestAt(x, z) {
  return N.fbm(x * 0.0016 + 40, z * 0.0016 - 20, 3);
}

// ---- Construction du monde sauvage ----------------------------------------
export function buildWild(scene, ctx) {
  const r = rng(4242);
  const treeGeos = [deadTreeGeometry(11), deadTreeGeometry(23), deadTreeGeometry(37)];
  const rockGeos = [rockGeometry(3), rockGeometry(9), rockGeometry(17)];
  const grassGeo = grassGeometry();
  const barkMat = getMat('bark');
  const rockMat = getMat('rock');
  const rockMat2 = getMat('rockDark');
  const grassMat = getMat('grass');

  // Forêt d'arbres morts
  const trees = [[], [], []];
  for (let x = -MAP_HALF + 6; x < MAP_HALF; x += 22) {
    for (let z = -MAP_HALF + 6; z < MAP_HALF; z += 22) {
      const px = x + (r() - 0.5) * 16, pz = z + (r() - 0.5) * 16;
      if (forestAt(px, pz) < -0.08) continue;
      const h = heightAt(px, pz);
      if (h > 150 || h < WATER_CLEAR) continue;
      if (zoneMargin(px, pz) < 18 || roadDist(px, pz) < 9 || riverDist(px, pz) < 16) continue;
      const s = 0.8 + r() * 0.8;
      trees[Math.floor(r() * 3)].push({ x: px, y: h - 0.2, z: pz, ry: r() * 6.28, sx: s * (0.8 + r() * 0.4), sy: 6 + r() * 7, sz: s, rx: (r() - 0.5) * 0.08, rz: (r() - 0.5) * 0.08 });
    }
  }
  trees.forEach((list, i) => placeInstanced(scene, treeGeos[i], barkMat, list));

  // Rochers
  const rocks = [[], [], []];
  for (let x = -MAP_HALF; x < MAP_HALF; x += 38) {
    for (let z = -MAP_HALF; z < MAP_HALF; z += 38) {
      if (r() < 0.45) continue;
      const px = x + r() * 38, pz = z + r() * 38;
      const h = heightAt(px, pz);
      if (riverDist(px, pz) < 12 || zoneMargin(px, pz) < 10 || roadDist(px, pz) < 6) continue;
      const big = r() < 0.12;
      const s = big ? 3 + r() * 3 : 0.6 + r() * 1.6;
      rocks[Math.floor(r() * 3)].push({ x: px, y: h, z: pz, ry: r() * 6.28, sx: s * (0.9 + r() * 0.3), sy: s * (0.6 + r() * 0.5), sz: s * (0.9 + r() * 0.3), rx: (r() - 0.5) * 0.2, rz: (r() - 0.5) * 0.2 });
    }
  }
  rocks.forEach((list, i) => placeInstanced(scene, rockGeos[i], i === 1 ? rockMat2 : rockMat, list));

  // Herbes sèches (touffes alpha)
  const tufts = [];
  for (let x = -MAP_HALF; x < MAP_HALF; x += 9) {
    for (let z = -MAP_HALF; z < MAP_HALF; z += 9) {
      const px = x + r() * 9, pz = z + r() * 9;
      const dens = 0.5 + 0.5 * N.fbm(px * 0.004 + 7, pz * 0.004 + 3, 2);
      if (r() > dens * 0.9) continue;
      const h = heightAt(px, pz);
      if (h > 120 || riverDist(px, pz) < 9 || roadDist(px, pz) < 3.5 || zoneMargin(px, pz) < -6) continue;
      const s = 0.8 + r() * 0.9;
      tufts.push({ x: px, y: h - 0.05, z: pz, ry: r() * 6.28, sx: s, sy: s, sz: s });
    }
  }
  placeInstanced(scene, grassGeo, grassMat, tufts, false);

  // Ensembles uniques : cimetière, statues, ruines, menhirs
  const B = new Builder('wild');
  buildGraveyard(B);
  buildStatues(B);
  buildRuins(B);
  buildStoneCircle(B, r);
  B.build(scene);

  return scene;
}

const WATER_CLEAR = 6;

// ---- Cimetière ------------------------------------------------------------
function buildGraveyard(B) {
  const { x: gx, z: gz, r: gr } = GRAVEYARD;
  const tomb = [];
  const r2 = rng(99);
  for (let v = -gr + 6; v <= gr - 8; v += 4.2) {
    for (let u = -gr + 6; u <= gr - 6; u += 3.2) {
      const px = gx + u + (r2() - 0.5) * 0.9, pz = gz + v + (r2() - 0.5) * 0.9;
      if (Math.hypot(px - gx, pz - gz) > gr - 5) continue;
      if (r2() < 0.2) continue;
      tomb.push({ x: px, z: pz, kind: Math.floor(r2() * 3), tilt: (r2() - 0.5) * 0.35, face: (r2() - 0.5) * 0.4 });
    }
  }
  for (const t of tomb) {
    const y = heightAt(t.x, t.z) - 0.2;
    const P = B.with(t.x, y, t.z, t.face);
    if (t.kind === 0) {
      P.box(0.95, 1.2, 0.22, 0, 0.6, 0, 'tomb', 0, 0, t.tilt * 0.2);
      P.cyl(0.475, 0.475, 0.22, 10, 0, 1.2, 0, 'tomb', Math.PI / 2, 0, 0);
    } else if (t.kind === 1) {
      P.box(0.22, 1.35, 0.2, 0, 0.7, 0, 'tombDark', 0, 0, t.tilt);
      P.box(0.8, 0.22, 0.2, 0, 1.15, 0, 'tombDark', 0, 0, t.tilt);
    } else {
      P.box(1.1, 0.5, 0.5, 0, 0.3, 0, 'tomb', 0, 0, t.tilt * 0.4);
      P.box(0.8, 0.5, 0.3, 0, 0.8, -0.05, 'tombDark', 0, 0, t.tilt * 0.4);
    }
  }
  // Crypte
  const cry = heightAt(gx - 40, gz - 46) - 0.2;
  const C = B.with(gx - 40, cry, gz - 46, 0.3);
  C.box(8, 4.8, 6, 0, 2.4, 0, 'stoneDark');
  C.box(9, 0.6, 7, 0, 5.1, 0, 'stoneLight');
  C.with(0, 0, 3.05).box(2.2, 2.6, 0.2, 0, 1.3, 0, 'black');                 // porte
  C.cone(4.5, 3.4, 4, 0, 6.8, 0, 'slate', 0, Math.PI / 4, 0);
  // Mur d'enceinte en fer autour du cimetière (entrée ouest)
  const ring = 24;
  const fenceB = B.with(gx, 0, gz);
  for (let k = 0; k < ring; k++) {
    const a0 = (k / ring) * Math.PI * 2, a1 = ((k + 1) / ring) * Math.PI * 2;
    if (k === ring - 1 || k === 0) continue;       // ouverture à l'ouest
    const x0 = Math.cos(a0) * gr, z0 = Math.sin(a0) * gr;
    const x1 = Math.cos(a1) * gr, z1 = Math.sin(a1) * gr;
    fenceRun(fenceB, x0, z0, x1, z1, heightAt(gx + x0, gz + z0) - 0.1, { h: 1.6, key: 'iron', posts: 2.8 });
  }
  // Arbres morts du cimetière
  for (let k = 0; k < 6; k++) {
    const a = k * 1.1;
    const px = gx + Math.cos(a) * (gr - 16), pz = gz + Math.sin(a) * (gr - 16);
    const T = B.with(px, heightAt(px, pz) - 0.2, pz, a);
    T.cyl(0.3, 0.55, 9, 7, 0, 4.5, 0, 'bark');
    T.cyl(0.05, 0.16, 3, 5, 0.6, 6.2, 0.2, 'bark', 0.6, 0.3, 0.5);
    T.cyl(0.05, 0.14, 2.6, 5, -0.5, 5.4, -0.3, 'bark', -0.7, 0.2, 0.3);
  }
}

// ---- Statues géantes brisées ---------------------------------------------
function buildStatues(B) {
  // 1. Titan agenouillé, la tête tombée au sol (sur une butte)
  giantStatue(B.with(200, heightAt(200, -400) + 1, -400, 0.4), { pose: 'kneel' });
  // 2. Titan debout, brisé, bras levé (au sud-ouest)
  giantStatue(B.with(-430, heightAt(-430, 430) + 0.5, 430, -0.9), { pose: 'standing' });
  // 3. Tête colossale couchée (à l'est, près de la falaise)
  giantStatue(B.with(520, heightAt(520, -420) + 0.5, -420, 1.3), { pose: 'head' });
}

function giantStatue(P, { pose }) {
  if (pose === 'standing') {
    P.box(12, 4, 12, 0, 2, 0, 'stoneDark');                            // socle
    P.box(10.2, 0.6, 10.2, 0, 4.3, 0, 'stoneLight');
    P.cyl(2.3, 2.6, 8.2, 12, -2.6, 8.4, 0, 'stoneLight');              // jambe gauche (brisée)
    P.cyl(2.3, 2.7, 6.0, 12, 2.6, 7.0, 0.6, 'stoneLight', 0.12, 0, 0.1);   // jambe droite, tombée en partie
    P.lathe([[3.8, 0], [4.4, 3.0], [3.4, 7.0], [3.0, 9.6], [2.6, 10.6]], 16, 0, 8.4, 0, 'stoneLight');  // torse
    P.cyl(1.2, 1.3, 5.0, 10, 4.6, 14.5, 0, 'stoneLight', 0, 0, 0.55);   // bras levé, cassé
    P.cyl(1.2, 1.1, 4.0, 10, -4.4, 9.2, 0.4, 'stoneLight', 0, 0, -0.35); // bras baissé, brisé
    P.box(3.2, 1.4, 0.4, 0, 9.8, 2.6, 'stoneDark');                    // éclats de la poitrine
    for (let k = 0; k < 8; k++) P.box(1.6 + (k % 3), 0.8, 1.2, -10 + k * 3, 0.3, 10 + (k % 2) * 3, 'rockDark', 0.2 * k, k, 0);
  } else if (pose === 'kneel') {
    P.box(14, 2.4, 14, 0, 1.2, 0, 'stoneDark');
    P.lathe([[4.6, 0], [5.6, 2.5], [4.6, 6], [3.8, 9.5], [3.2, 11.2]], 16, 0, 2.4, 0, 'stoneLight');  // tronc incliné
    P.cyl(2.2, 2.4, 6.6, 12, 0, 2.5, 4.8, 'stoneLight', Math.PI / 2 - 0.2, 0, 0);       // cuisse, repliée
    P.cyl(1.4, 1.6, 6.0, 10, 4.4, 9.0, -2.5, 'stoneLight', 0.2, 0, 1.0);                 // bras
    P.cyl(1.4, 1.4, 5.0, 10, -4.6, 8.0, 3.0, 'stoneLight', -0.3, 0, -0.7);               // bras brisé
    P.box(4, 0.8, 4, 0, 14.4, 0, 'stoneDark');
  } else {
    // Tête colossale couchée, cassée en plusieurs morceaux
    P.sph(5.2, 0, 5.2, 0, 'stoneLight', 1.05, 1.15, 0.98, 16, 12);
    P.sph(2.4, 6.5, 1.4, -4.6, 'stoneDark', 1, 1, 1, 8, 6);
    P.cyl(2.1, 2.8, 6, 12, -6, 3.2, 5, 'stoneLight', 0, 0, Math.PI / 2 + 0.4);       // cou brisé
    P.box(5, 0.6, 3, 2, 0.3, 9, 'rockDark', 0.1, 0.5, 0.1);
    P.box(6, 1.4, 1.2, 10, 0.7, 4, 'stoneLight', 0.1, 0.2, 0.3);
    P.box(2.4, 2.2, 2.4, -5, 0.5, -6, 'stoneDark', 0, 0.7, 0);
  }
}

// ---- Ruines isolées ------------------------------------------------------
function buildRuins(B) {
  // Tour en ruine dans la forêt, escalier à l'intérieur
  const T = B.with(-380, heightAt(-380, -300) - 0.2, -300, 0.2);
  T.cyl(4.6, 4.8, 10.5, 16, 0, 5.2, 0, 'stone');
  T.cyl(4.2, 4.4, 1.2, 16, 0, 11.3, 0, 'stoneDark');            // sommet brisé
  for (let k = 0; k < 5; k++) T.box(1.4, 1.0, 1.4, Math.cos(k * 1.3) * 4.4, 11.9, Math.sin(k * 1.3) * 4.4, 'stone');
  T.box(3.4, 1.6, 3.2, -4.2, 0.8, 4.8, 'stoneDark', 0.1, 0.4, 0.2);     // pierres tombées
  T.box(2.6, 1.2, 2.6, 5.3, 0.6, 2.5, 'stoneDark', 0.4, 0.1, 0.3);
  for (let k = 0; k < 9; k++) T.box(1.8, 0.3, 1.0, 0.8 + k * 0.06, 0.25 + k * 0.45, -1.8 + k * 0.42, 'stoneLight');  // escalier

  // Arche brisée (ruines de monastère) à l'est
  const A = B.with(520, heightAt(520, -200) - 0.2, -200, 0.5);
  A.box(1.8, 9, 1.8, -3.5, 4.5, 0, 'stoneLight');
  A.box(1.8, 5.5, 1.8, 3.5, 2.75, 0, 'stoneLight');
  A.box(1.2, 1.2, 1.2, 3.5, 6.2, 0, 'stoneLight', 0.2, 0.1, 0.5);
  A.box(3.2, 1.4, 1.8, 0, 9.3, 0, 'stoneLight', 0, 0, 0.25);
  A.box(1.6, 1.0, 1.6, -4, 0.5, 4.2, 'rockDark');
}

// ---- Cercle de menhirs --------------------------------------------------
function buildStoneCircle(B, r) {
  const { x: cx, z: cz } = STONE_CIRCLE;
  for (let k = 0; k < 9; k++) {
    const a = (k / 9) * Math.PI * 2;
    const x = cx + Math.cos(a) * 18, z = cz + Math.sin(a) * 18;
    const h = heightAt(x, z);
    const fall = k === 4 || k === 7;
    if (fall) {
      const P = B.with(x, h + 0.7, z, a);
      P.cyl(0.9, 1.1, 6.0, 8, 0, 0.8, 0, 'stoneDark', 0, 0, Math.PI / 2);
    } else {
      const P = B.with(x, h - 0.3, z, a);
      P.cyl(0.9, 1.25, 5 + r() * 2.5, 8, 0, 3, 0, 'stoneDark', (r() - 0.5) * 0.1, 0, (r() - 0.5) * 0.08);
    }
  }
  // Autel central et dalle
  const h = heightAt(cx, cz);
  const A = B.with(cx, h - 0.2, cz);
  A.box(4.2, 0.8, 2.4, 0, 0.4, 0, 'stoneLight');
  A.box(3.4, 0.4, 2.0, 0, 1.0, 0, 'stone', 0.03, 0.1, 0);
}
