// La forêt autour du marché et de Corbeval : sol vallonné (plat sous la ville et l'auberge), quatre espèces d'arbres
// en instances (feuillage en deux niveaux de détail selon la distance), sous-bois en blocs de 32 m dont chaque brin
// s'efface au-delà de sa portée, rochers couverts de mousse, menhir runique, cercle de pierres, ruisseau et petite cascade, chariot
// abandonné, faune discrète (oiseaux, corbeaux et lapins qui fuient, cerf au loin), rayons de lumière, brume, lucioles
// et pluie. Tout est instancié ou fusionné : quelques dizaines d'appels de dessin pour toute la forêt, sans collision inutile.
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { Builder, xf } from '../engine/geom.js';
import { N, rng, ss, clamp } from '../engine/noise.js';
import { proceduralTexture, glowTexture, alphaSprite } from '../engine/textures.js';
import { getMat, makeWaterMaterial } from '../engine/materials.js';
import { CLEARING, TENT, ALLEY, TOWN } from '../config.js';

const TAU = Math.PI * 2;
const sm = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };

// Force du terrain : 0 dans Corbeval et sous l'auberge (plat), 1 en pleine forêt
function wildness(x, z) {
  const inX = 1 - sm(TOWN.x1 - 2, TOWN.x1 + 4, Math.abs(x));
  const inZ = sm(TOWN.z0 - 4, TOWN.z0 + 2, z) * (1 - sm(TOWN.z1 - 2, TOWN.z1 + 4, z));
  return 1 - inX * inZ;
}

// Hauteur du sol : plat dans le cœur du marché et dans la ville, vallonné autour.
export function groundHeight(x, z) {
  const base = 1.7 * N.fbm(x * 0.022 + 3, z * 0.022 - 5, 4) + 0.45 * N.n2(x * 0.09, z * 0.09);
  const kx = ss(15, 30, Math.abs(x));
  const kz = Math.max(ss(40, 52, z), ss(-80, -92, z));
  return base * Math.max(kx, kz) * wildness(x, z) * calm(x, z);
}

// Sentiers de terre battue qui partent du marché (ouest et est) : pas d'arbres dessus
const trailW = (z) => -22 + 3.5 * Math.sin(z * 0.05);
const trailE = (z) => 22 + 3 * Math.sin(z * 0.06 + 1);
const onTrail = (x, z) => z > -80 && z < 44 && (Math.abs(x - trailW(z)) < 2.2 || Math.abs(x - trailE(z)) < 2.2);
// Le sol s'aplanit près des sentiers pour qu'on puisse les suivre
const calm = (x, z) => (z > -80 && z < 44 ? 0.3 + 0.7 * sm(1.5, 6, Math.min(Math.abs(x - trailW(z)), Math.abs(x - trailE(z)))) : 1);

// Ruisseau qui descend de l'ouest, de la pierre au nord jusqu'au sud de la forêt
const STREAM_CURVE = new THREE.CatmullRomCurve3([[-62, -80], [-58, -62], [-53, -46], [-49, -30], [-52, -14], [-50, 2], [-46, 18], [-44, 30]]
  .map(([x, z]) => new THREE.Vector3(x, 0, z)));
const STREAM_PTS = STREAM_CURVE.getSpacedPoints(120);
function distStream(x, z) {
  let best = 1e9;
  for (let i = 0; i < STREAM_PTS.length; i += 2) {
    const p = STREAM_PTS[i];
    const d = (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z);
    if (d < best) best = d;
  }
  return Math.sqrt(best);
}

// Zones où l'on ne place ni arbre ni sous-bois
function reserved(x, z) {
  if (Math.abs(x) < 17 && z > -84 && z < 52) return true;              // allée et étals du marché
  if (x > 9 && x < 31 && z > -35 && z < -15) return true;              // taverne du marché (Le Gobelin Ivre)
  if (Math.abs(x) < 27 && z > 40 && z < 106) return true;              // Corbeval et sa route
  if (Math.hypot(x - TENT.x, z - TENT.z) < 7) return true;             // tente du réveil
  if (Math.hypot(x - CLEARING.x, z - CLEARING.z) < 17) return true;    // clairière et feu de camp
  return false;
}

// Texture de toile d'araignée (canevas), utilisée en sprite transparent
function webTex() {
  const c = document.createElement('canvas');
  c.width = c.height = 128;
  const g = c.getContext('2d');
  g.strokeStyle = 'rgba(225,225,225,0.8)';
  g.lineWidth = 1.6;
  for (let k = 0; k < 10; k++) {
    const a = (k / 10) * TAU;
    g.beginPath(); g.moveTo(64, 64); g.lineTo(64 + Math.cos(a) * 62, 64 + Math.sin(a) * 62); g.stroke();
  }
  for (let ring = 1; ring <= 5; ring++) {
    g.beginPath(); g.arc(64, 64, ring * 11, 0, TAU); g.stroke();
  }
  return new THREE.CanvasTexture(c);
}

// Rayons de lumière : dégradé vertical, doux sur les bords
function rayTex() {
  const c = document.createElement('canvas');
  c.width = 32; c.height = 256;
  const g = c.getContext('2d');
  const grd = g.createLinearGradient(0, 0, 0, 256);
  grd.addColorStop(0, 'rgba(255,240,190,0.9)');
  grd.addColorStop(1, 'rgba(255,240,190,0)');
  g.fillStyle = grd;
  g.fillRect(0, 0, 32, 256);
  const side = g.createLinearGradient(0, 0, 32, 0);
  side.addColorStop(0, 'rgba(0,0,0,1)'); side.addColorStop(0.5, 'rgba(0,0,0,0)'); side.addColorStop(1, 'rgba(0,0,0,1)');
  g.globalCompositeOperation = 'destination-out';
  g.fillStyle = side;
  g.fillRect(0, 0, 32, 256);
  return new THREE.CanvasTexture(c);
}

// Pierre runique : traits en zigzag, émissifs pour que les runes se détachent dans la nuit
function runesTex() {
  const c = document.createElement('canvas');
  c.width = 128; c.height = 256;
  const g = c.getContext('2d');
  g.fillStyle = '#3a3e3a';
  g.fillRect(0, 0, 128, 256);
  g.strokeStyle = '#9ff4ff';
  g.lineWidth = 6;
  g.lineCap = 'round';
  for (let row = 0; row < 7; row++) {
    for (let k = 0; k < 2; k++) {
      const x = 30 + k * 40, y = 26 + row * 32;
      g.beginPath();
      g.moveTo(x, y); g.lineTo(x + 14, y - 16); g.lineTo(x + 28, y);
      if ((row + k) % 2) { g.moveTo(x + 14, y - 16); g.lineTo(x + 14, y + 6); }
      g.stroke();
    }
  }
  return new THREE.CanvasTexture(c);
}

export function buildForest(scene, ctx) {
  const r = rng(20240611);
  const pick = (a) => a[Math.floor(r() * a.length)];
  const root = new THREE.Group();
  root.name = 'forest';
  scene.add(root);
  const obstacles = [];
  const layers = [];       // blocs de sous-bois : { obj, x0, x1, z0, z1, reach }
  const canopies = [];     // feuillage en deux niveaux de détail : { grp, near, far, cx, cz }
  const dyn = [];          // fonctions animées (oiseaux, bêtes, rayons)

  // ---- Sol : maillage vallonné, couleurs par bruit, sentiers clairs, ville plate et pavée --
  const ground = (() => {
    const g = new THREE.PlaneGeometry(260, 260, 170, 170).rotateX(-Math.PI / 2);
    const pos = g.attributes.position, col = new Float32Array(pos.count * 3);
    const c1 = new THREE.Color('#2e3a22'), c2 = new THREE.Color('#3a2f22'), c3 = new THREE.Color('#1f2a24'), c4 = new THREE.Color('#4a4a3a');
    const cTrail = new THREE.Color('#5e4c32'), cTown = new THREE.Color('#4a4438');
    const tmp = new THREE.Color();
    for (let i = 0; i < pos.count; i++) {
      const x = pos.getX(i), z = pos.getZ(i);
      pos.setY(i, groundHeight(x, z));
      const m = 0.5 + 0.5 * N.n2(x * 0.05 + 11, z * 0.05 - 4);
      tmp.copy(c1).lerp(c2, Math.max(0, N.n2(x * 0.13, z * 0.13 + 7)) * 0.8).lerp(c3, m * 0.5);
      if (Math.abs(x) < 12) tmp.lerp(c4, 0.25);
      if (onTrail(x, z)) tmp.lerp(cTrail, 0.7);
      if (Math.abs(x) < 27 && z > 40 && z < 106) tmp.lerp(cTown, 0.6);
      col[i * 3] = tmp.r; col[i * 3 + 1] = tmp.g; col[i * 3 + 2] = tmp.b;
    }
    g.setAttribute('color', new THREE.BufferAttribute(col, 3));
    g.computeVertexNormals();
    const dirt = proceduralTexture('dirt');
    const uv = g.attributes.uv;
    for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * 60, uv.getY(i) * 60);
    const mesh = new THREE.Mesh(g, new THREE.MeshStandardMaterial({
      vertexColors: true, map: dirt.map, normalMap: dirt.normalMap, roughness: 0.92,
    }));
    mesh.receiveShadow = true;
    mesh.name = 'ground';
    root.add(mesh);
    return mesh;
  })();

  // Pavés mouillés de l'allée et disque de la clairière
  const P = new Builder('paths');
  P.add(new THREE.PlaneGeometry(9.2, 102).rotateX(-Math.PI / 2).translate(0, 0.035, -4.0), 'cobbleWet');
  P.add(new THREE.CircleGeometry(CLEARING.r, 40).rotateX(-Math.PI / 2).translate(CLEARING.x, 0.04, CLEARING.z), 'dirt');
  P.build(root);

  // ---- Arbres : emplacements, puis instances par espèce ---------------------------------
  // Trois chênes-rois aux racines apparentes, comme sur l'image de référence
  const trees = [
    { kind: 'oak', x: 33, z: -60, s: 2.3, ry: 0.4, t: 0.5, big: true },
    { kind: 'oak', x: -34, z: 20, s: 2.1, ry: 2.0, t: 0.3, big: true },
    { kind: 'oak', x: 38, z: 30, s: 2.0, ry: 4.1, t: 0.7, big: true },
  ];
  const RB = new Builder('roots');
  for (let tries = 0; trees.length < 250 && tries < 2600; tries++) {
    const x = (r() * 2 - 1) * 72, z = -80 + r() * 186;
    if (reserved(x, z) || onTrail(x, z) || distStream(x, z) < 3.2) continue;
    const s = 0.8 + r() * 0.6;
    if (trees.some((t) => Math.hypot(t.x - x, t.z - z) < t.s * 2.2 + s * 2.2)) continue;
    const u = r();
    const kind = u < 0.38 ? 'oak' : u < 0.68 ? 'pine' : u < 0.82 ? 'birch' : u < 0.88 ? 'dead' : u < 0.94 ? 'hollow' : u < 0.97 ? 'fallen' : 'stump';
    trees.push({ kind, x, z, s, ry: r() * TAU, t: r() });
  }

  const trunks = [], cones = [], ivies = [];
  const chunks = new Map();
  const chunkOf = (x, z) => {
    const kx = Math.floor((x + 80) / 40), kz = Math.floor((z + 80) / 40), k = kx * 100 + kz;
    if (!chunks.has(k)) chunks.set(k, { cx: kx * 40 - 60, cz: kz * 40 - 60, round: [] });
    return chunks.get(k);
  };
  const addTrunk = (m, c) => trunks.push({ m, c });
  const addRound = (x, z, cx, cy, cz, rad, c) => chunkOf(x, z).round.push({ m: xf(cx, cy, cz, 0, 0, 0, rad * 1.15, rad * 0.85, rad * 1.15), c });
  const dark = ['#24381f', '#2c4226', '#1d2e1b', '#33471f'];
  const olive = ['#4a5a28', '#55662c', '#3f4f25'];
  const obsTree = (x, z, rr) => obstacles.push({ x, z, r: rr });

  for (const t of trees) {
    const y0 = groundHeight(t.x, t.z), s = t.s;
    if (t.kind === 'oak' || t.kind === 'hollow') {
      // Chêne tordu : tronc évasé, puis un tronc supérieur incliné qui se tord ; trou dans le tronc pour les creux
      const h = (9 + t.t * 4) * s, rt = (t.kind === 'hollow' ? 0.65 : 0.45) * s;
      const tilt = 0.22;
      addTrunk(xf(t.x, y0 + h * 0.28, t.z, 0, 0, 0, rt, h * 0.56, rt), '#ffffff');
      addTrunk(xf(t.x, y0 + h * 0.06, t.z, 0, 0, 0, rt * 1.6, 0.45 * s, rt * 1.6), '#ffffff');
      addTrunk(xf(t.x + Math.cos(t.ry) * 0.5 * s, y0 + h * 0.66, t.z + Math.sin(t.ry) * 0.5 * s,
        tilt * Math.sin(t.ry + 1), 0, -tilt * Math.cos(t.ry + 1), rt * 0.7, h * 0.5, rt * 0.7), '#ffffff');
      if (t.kind === 'hollow') addTrunk(xf(t.x, y0 + h * 0.12, t.z + rt * 0.97, Math.PI / 2, 0, 0, rt * 0.55, 0.12 * s, rt * 0.55), '#050405');
      const top = y0 + h;
      addRound(t.x, t.z, t.x, top + 1.6 * s, t.z, 2.8 * s, pick(dark));
      addRound(t.x, t.z, t.x + Math.cos(t.ry + 2) * 2.4 * s, top - 0.6 * s, t.z + Math.sin(t.ry + 2) * 2.4 * s, 2.1 * s, pick(olive));
      addRound(t.x, t.z, t.x + Math.cos(t.ry - 1.2) * 2.0 * s, top + 0.4 * s, t.z + Math.sin(t.ry - 1.2) * 2.0 * s, 2.0 * s, pick(dark));
      obsTree(t.x, t.z, rt + 0.45);
      if (t.big) {                                       // racines apparentes autour du tronc
        for (let k = 0; k < 6; k++) {
          const a = (k / 6) * TAU + t.ry * 0.7, L = 2.4 * s;
          RB.bar(t.x + Math.cos(a) * 0.5 * s, y0 + 0.5 * s, t.z + Math.sin(a) * 0.5 * s,
            t.x + Math.cos(a) * L, y0 + 0.05, t.z + Math.sin(a) * L, 0.22 * s, 'bark');
        }
      }
      if (r() < 0.5) {                                                  // lierre le long du tronc
        for (let k = 0; k < 3; k++) {
          const a = r() * TAU, py = y0 + h * (0.4 + r() * 0.4);
          ivies.push({ m: xf(t.x + Math.cos(a) * (rt + 0.03), py, t.z + Math.sin(a) * (rt + 0.03), 0, Math.PI / 2 - a, 0, 1.4, (3 + r() * 2) * s, 1) });
        }
      }
    } else if (t.kind === 'pine') {
      const h = (11 + t.t * 4) * s, rt = 0.2 * s;
      addTrunk(xf(t.x, y0 + h / 2, t.z, 0, 0, 0, rt, h, rt), '#4a3524');
      for (let i = 0; i < 4; i++) {
        const yb = y0 + h * (0.3 + i * 0.17), rr = (2.6 - i * 0.5) * s, hh = 2.6 * s;
        cones.push({ m: xf(t.x, yb + hh / 2, t.z, 0, 0, 0, rr, hh, rr), c: pick(dark) });
      }
      obsTree(t.x, t.z, 0.6);
    } else if (t.kind === 'birch') {
      const h = (7 + t.t * 2) * s, rt = 0.2 * s;
      addTrunk(xf(t.x, y0 + h / 2, t.z, 0, 0, 0, rt, h, rt), '#e6e0cc');
      addRound(t.x, t.z, t.x, y0 + h + 0.8 * s, t.z, 1.9 * s, pick(['#6f8a3a', '#8a9a48', '#5f7a34']));
      addRound(t.x, t.z, t.x + 1.0 * s, y0 + h - 0.4 * s, t.z - 0.6 * s, 1.4 * s, pick(['#6f8a3a', '#8a9a48']));
      obsTree(t.x, t.z, 0.5);
    } else if (t.kind === 'dead') {
      const h = 7 * s, rt = 0.24 * s;
      addTrunk(xf(t.x, y0 + h / 2, t.z, 0, 0, 0, rt, h, rt), '#8a8478');
      addTrunk(xf(t.x + 0.5 * s, y0 + h * 0.8, t.z, 0, 0, 1.0, 0.08 * s, 2.4 * s, 0.08 * s), '#7a7468');
      addTrunk(xf(t.x - 0.4 * s, y0 + h * 0.6, t.z + 0.3 * s, 0.7, 0, 0, 0.07 * s, 2.0 * s, 0.07 * s), '#7a7468');
      obsTree(t.x, t.z, 0.5);
    } else if (t.kind === 'fallen') {
      const L = 9 * s, rt = 0.4 * s;
      addTrunk(xf(t.x, y0 + rt * 0.9, t.z, 0, t.ry, Math.PI / 2, rt, L, rt), '#5a4632');
    } else {
      addTrunk(xf(t.x, y0 + 0.4 * s, t.z, 0, 0, 0, 0.5 * s, 0.8 * s, 0.5 * s), '#6a5038');
      addTrunk(xf(t.x, y0 + 0.81 * s, t.z, 0, 0, 0, 0.48 * s, 0.02, 0.48 * s), '#b89a6a');
      obsTree(t.x, t.z, 0.7 * s);
    }
  }

  RB.build(root);
  // Troncs : un seul appel de dessin pour toute la forêt
  const trunkM = new THREE.InstancedMesh(new THREE.CylinderGeometry(1, 1, 1, 7),
    new THREE.MeshStandardMaterial({ map: proceduralTexture('bark').map, roughness: 0.95 }), trunks.length);
  const C = new THREE.Color();
  trunks.forEach((e, i) => { trunkM.setMatrixAt(i, e.m); trunkM.setColorAt(i, C.set(e.c)); });
  trunkM.instanceMatrix.needsUpdate = true;
  trunkM.instanceColor.needsUpdate = true;
  trunkM.castShadow = true;
  root.add(trunkM);

  // Pins : cônes de feuillage, un seul appel
  const coneM = new THREE.InstancedMesh(new THREE.ConeGeometry(1, 1, 7),
    new THREE.MeshStandardMaterial({ color: '#ffffff', roughness: 0.9 }), cones.length);
  cones.forEach((e, i) => { coneM.setMatrixAt(i, e.m); coneM.setColorAt(i, C.set(e.c)); });
  coneM.instanceMatrix.needsUpdate = true;
  if (coneM.instanceColor) coneM.instanceColor.needsUpdate = true;
  root.add(coneM);

  // Feuillage des chênes et bouleaux : deux niveaux de détail par cellule (proche / lointain)
  const icoNear = new THREE.IcosahedronGeometry(1, 2), icoFar = new THREE.IcosahedronGeometry(1, 0);
  const leafMat = new THREE.MeshStandardMaterial({ color: '#ffffff', roughness: 0.9 });
  for (const c of chunks.values()) {
    const n = c.round.length;
    if (!n) continue;
    const near = new THREE.InstancedMesh(icoNear, leafMat, n), far = new THREE.InstancedMesh(icoFar, leafMat, n);
    c.round.forEach((e, i) => {
      near.setMatrixAt(i, e.m); far.setMatrixAt(i, e.m);
      near.setColorAt(i, C.set(e.c)); far.setColorAt(i, C.set(e.c));
    });
    for (const m of [near, far]) {
      m.instanceMatrix.needsUpdate = true;
      m.instanceColor.needsUpdate = true;
      m.computeBoundingSphere();
    }
    const grp = new THREE.Group();
    grp.add(near, far);
    root.add(grp);
    canopies.push({ grp, near, far, cx: c.cx, cz: c.cz });
  }

  // Lierre : plans à motif alpha, accrochés aux troncs
  const ivyM = new THREE.InstancedMesh(new THREE.PlaneGeometry(1, 1).translate(0, -0.5, 0),
    new THREE.MeshStandardMaterial({ map: alphaSprite('ivy', 4), alphaTest: 0.4, side: THREE.DoubleSide, roughness: 1 }), Math.max(1, ivies.length));
  ivies.forEach((e, i) => ivyM.setMatrixAt(i, e.m));
  ivyM.instanceMatrix.needsUpdate = true;
  if (ivies.length) root.add(ivyM);

  // ---- Sous-bois : herbe qui ondule, fougères, ronces, mousse, cailloux, champignons, fleurs ---
  const sample = (n, fn) => {
    for (let i = 0; i < n; i++) {
      const x = (r() * 2 - 1) * 70, z = -78 + r() * 182;
      if (reserved(x, z) || onTrail(x, z) || distStream(x, z) < 1.6) continue;
      fn(x, z);
    }
  };
  // Sous-bois : un InstancedMesh par bloc de 32 m et par type ; un bloc n'est dessiné que s'il a un brin à portée et dans le champ.
  // La portée de chaque type (rayon + 10 m) est appliquée brin par brin dans le shader : au-delà, le brin est réduit à zéro.
  const BLOCK = 32;
  const playerXZ = { value: new THREE.Vector2() };
  const _pv = new THREE.Matrix4(), _frustum = new THREE.Frustum();
  const grassU = { value: 0 };
  const WIND_GLSL = `
      float gust = sin(uTime * 1.7 + instanceMatrix[3].x * 0.35 + instanceMatrix[3].z * 0.27) + 0.5 * sin(uTime * 3.1 + instanceMatrix[3].z * 0.5);
      float bend = position.y * 0.16 * gust;
      transformed.x += bend;
      transformed.z += bend * 0.4;`;
  const FADE_GLSL = `
      float fadeD = distance(instanceMatrix[3].xz, uPlayer);
      transformed *= 1.0 - smoothstep(uReach - 1.0, uReach, fadeD);`;
  const subMat = (base, radius, wind) => {
    const m = base.clone();
    m.customProgramCacheKey = () => (wind ? 'forest-sub-wind' : 'forest-sub');
    m.onBeforeCompile = (sh) => {
      sh.uniforms.uPlayer = playerXZ;
      sh.uniforms.uReach = { value: radius + 10 };
      if (wind) sh.uniforms.uTime = grassU;
      sh.vertexShader = `uniform vec2 uPlayer;\nuniform float uReach;\n${wind ? 'uniform float uTime;\n' : ''}`
        + sh.vertexShader.replace('#include <begin_vertex>', `#include <begin_vertex>${wind ? WIND_GLSL : ''}${FADE_GLSL}`);
    };
    return m;
  };
  const layer = (items, geo, mat, radius, wind = false) => {
    const cells = new Map();
    for (const it of items) {
      const kx = Math.floor((it.x + 80) / BLOCK), kz = Math.floor((it.z + 80) / BLOCK), k = kx * 1000 + kz;
      if (!cells.has(k)) cells.set(k, { cx: kx * BLOCK - 80 + BLOCK / 2, cz: kz * BLOCK - 80 + BLOCK / 2, list: [] });
      cells.get(k).list.push(it);
    }
    const m = subMat(mat, radius, wind);
    for (const c of cells.values()) {
      const im = new THREE.InstancedMesh(geo, m, c.list.length);
      c.list.forEach((it, i) => {
        const y = it.y ?? groundHeight(it.x, it.z);
        im.setMatrixAt(i, xf(it.x, y + (it.dy ?? 0), it.z, it.rx ?? 0, it.ry ?? 0, it.rz ?? 0, it.sx ?? 1, it.sy ?? 1, it.sz ?? 1));
        if (it.c) im.setColorAt(i, C.set(it.c));
      });
      im.instanceMatrix.needsUpdate = true;
      if (im.instanceColor) im.instanceColor.needsUpdate = true;
      im.computeBoundingSphere();
      // Boîte serrée autour des brins du bloc : un bloc clairsemé n'est affiché que si un de ses brins est à portée,
      // et seulement s'il est dans le champ de la caméra (test fait ici, plus large avec la sphère englobante de three)
      let x0 = Infinity, x1 = -Infinity, z0 = Infinity, z1 = -Infinity, y0 = Infinity, y1 = -Infinity;
      for (const it of c.list) {
        const y = (it.y ?? groundHeight(it.x, it.z)) + (it.dy ?? 0);
        x0 = Math.min(x0, it.x); x1 = Math.max(x1, it.x); z0 = Math.min(z0, it.z); z1 = Math.max(z1, it.z);
        y0 = Math.min(y0, y); y1 = Math.max(y1, y);
      }
      const box = new THREE.Box3(new THREE.Vector3(x0 - 2.5, y0 - 0.5, z0 - 2.5), new THREE.Vector3(x1 + 2.5, y1 + 2.5, z1 + 2.5));
      im.frustumCulled = false;
      root.add(im);
      layers.push({ obj: im, x0, x1, z0, z1, reach: radius + 10, box });
    }
  };

  // Herbe : lames à motif alpha, qui ondulent au vent (le décalage est dans subMat, côté shader)
  const grassMat = new THREE.MeshStandardMaterial({ map: alphaSprite('grass', 3), alphaTest: 0.45, side: THREE.DoubleSide, roughness: 1 });
  const grassC = ['#4d6a2c', '#5d7a34', '#3f5a26', '#6b7f3a', '#56703a'];
  const grass = [], ferns = [], bushes = [], moss = [], rocks = [], pebbles = [], mush = [], glowMush = [], flowers = [], leaves = [], branches = [], bones = [], burrows = [];
  sample(26000, (x, z) => grass.push({ x, z, ry: r() * TAU, sx: 0.8 + r() * 0.6, sy: 0.7 + r() * 0.9, c: pick(grassC) }));
  sample(1600, (x, z) => ferns.push({ x, z, ry: r() * TAU, sx: 1.6 + r() * 0.8, sy: 1.4 + r() * 0.6, c: pick(['#2e4a22', '#3a5a2a', '#264020']) }));
  sample(220, (x, z) => bushes.push({ x, z, ry: r() * TAU, sx: 0.9 + r() * 0.9, sy: 0.6 + r() * 0.3, c: pick(['#2a3d1e', '#33471f', '#223318']) }));
  sample(500, (x, z) => moss.push({ x, z, ry: r() * TAU, sx: 0.8 + r() * 1.2, c: pick(['#3f5a2a', '#4a6a30', '#35502a']) }));
  sample(260, (x, z) => rocks.push({ x, z, ry: r() * TAU, sx: 0.5 + r() * 1.1, sy: 0.35 + r() * 0.55, c: pick(['#9aa08a', '#8a9080', '#a4a890']) }));
  // Bordure de roches moussues le long de l'allée du marché, comme sur l'image de référence
  for (let z = -82; z < 52; z += 2.6) {
    for (const side of [-1, 1]) {
      if (r() < 0.45) continue;
      const x = side * (17.4 + r() * 3.6), zz = z + (r() - 0.5) * 2;
      if (x > 9 && x < 31 && zz > -36 && zz < -14) continue;      // taverne du marché
      if (Math.hypot(x - TENT.x, zz - TENT.z) < 8) continue;     // tente du réveil
      rocks.push({ x, z: zz, ry: r() * TAU, sx: 0.7 + r() * 0.9, sy: 0.5 + r() * 0.6, c: pick(['#8a9080', '#7c8476', '#9aa08a']) });
    }
  }
  sample(700, (x, z) => pebbles.push({ x, z, ry: r() * TAU, sx: 0.8 + r() * 0.8, c: pick(['#8a8a80', '#7a7c74', '#9a9a90']) }));
  sample(220, (x, z) => mush.push({ x, z, sx: 0.5 + r() * 0.6, sy: 0.5 + r() * 0.6, ry: r() * TAU }));
  sample(60, (x, z) => glowMush.push({ x, z, sx: 0.6 + r() * 0.5, sy: 0.6 + r() * 0.5, ry: r() * TAU }));
  sample(1400, (x, z) => flowers.push({ x, z, dy: 0.18 + r() * 0.12, sx: 1, ry: r() * TAU, c: pick(['#e8d24a', '#c86ad6', '#f0f0f0', '#e0604a', '#8ab8e8']) }));
  sample(1100, (x, z) => leaves.push({ x, z, dy: 0.02, ry: r() * TAU, c: pick(['#a4641e', '#8a4a1a', '#c08a2a', '#6a4a1e', '#b04a1e']) }));
  sample(120, (x, z) => branches.push({ x, z, ry: r() * TAU, sx: 0.8 + r() * 1.0, dy: 0.03 }));
  sample(80, (x, z) => bones.push({ x, z, ry: r() * TAU, dy: 0.02 }));
  sample(40, (x, z) => burrows.push({ x, z, ry: r() * TAU, dy: 0.01 }));
  // Mousse à la base des arbres
  for (const t of trees) if (t.kind === 'oak' || t.kind === 'hollow') moss.push({ x: t.x + 0.3, z: t.z - 0.2, ry: r() * TAU, sx: 1.6 * t.s, c: '#3f5a2a' });

  const mossMat = new THREE.MeshStandardMaterial({ color: '#ffffff', roughness: 1 });
  const flowerMat = new THREE.MeshStandardMaterial({ color: '#ffffff', roughness: 0.6 });
  const leafMat2 = new THREE.MeshStandardMaterial({ color: '#ffffff', roughness: 0.9, side: THREE.DoubleSide });
  const capMat = getMat('mushroomCap');
  const glowCapMat = new THREE.MeshStandardMaterial({ color: '#7ff0ff', emissive: '#48e6ff', emissiveIntensity: 1.2, roughness: 0.6 });
  const rockMat = getMat('mossStone');

  layer(grass, new THREE.PlaneGeometry(0.5, 0.6).translate(0, 0.3, 0), grassMat, 22, true);
  layer(ferns, new THREE.PlaneGeometry(1.1, 0.9).translate(0, 0.45, 0), grassMat, 26, true);
  layer(bushes, new THREE.IcosahedronGeometry(1, 0), getMat('leafDark'), 40);
  layer(moss, new THREE.CircleGeometry(0.6, 8).rotateX(-Math.PI / 2), mossMat, 40);
  layer(rocks, new THREE.IcosahedronGeometry(1, 1), rockMat, 60);
  layer(pebbles, new THREE.IcosahedronGeometry(0.22, 0), getMat('rockDark'), 26);
  layer(mush, new THREE.CylinderGeometry(0.07, 0.1, 0.4, 6).translate(0, 0.2, 0), getMat('mushroom'), 28);
  layer(mush, new THREE.SphereGeometry(0.22, 8, 5, 0, TAU, 0, Math.PI / 2).translate(0, 0.42, 0), capMat, 28);
  layer(glowMush, new THREE.CylinderGeometry(0.07, 0.1, 0.4, 6).translate(0, 0.2, 0), getMat('mushroom'), 28);
  layer(glowMush, new THREE.SphereGeometry(0.22, 8, 5, 0, TAU, 0, Math.PI / 2).translate(0, 0.42, 0), glowCapMat, 28);
  layer(flowers, new THREE.IcosahedronGeometry(0.09, 0), flowerMat, 22);
  layer(leaves, new THREE.PlaneGeometry(0.32, 0.24).rotateX(-Math.PI / 2), leafMat2, 18);
  layer(branches, new THREE.CylinderGeometry(0.035, 0.045, 1, 5).rotateZ(Math.PI / 2), getMat('woodDark'), 22);
  layer(bones, new THREE.BoxGeometry(0.5, 0.06, 0.08), getMat('bone'), 18);
  layer(burrows, new THREE.CircleGeometry(0.22, 10).rotateX(-Math.PI / 2), getMat('black'), 22);

  // ---- Pierres : menhir runique, cercle de pierres, chariot abandonné, épée dans la souche ----
  const SB = new Builder('stones');
  const menhirAt = { x: -40, z: -46 };
  const mY = groundHeight(menhirAt.x, menhirAt.z);
  SB.with(menhirAt.x, mY, menhirAt.z, 0.2).cyl(0.5, 0.62, 3.2, 8, 0, 1.6, 0, 'mossStone');
  obstacles.push({ x: menhirAt.x, z: menhirAt.z, r: 0.6 });
  const runeMat = new THREE.MeshStandardMaterial({ map: runesTex(), emissive: '#6fdcff', emissiveMap: runesTex(), emissiveIntensity: 0.7, roughness: 0.9 });
  const rune = new THREE.Mesh(new THREE.PlaneGeometry(0.7, 1.9), runeMat);
  rune.position.set(menhirAt.x + Math.sin(0.2) * 0.66, mY + 1.6, menhirAt.z + Math.cos(0.2) * 0.66);
  rune.rotation.y = 0.2;
  root.add(rune);

  const circleAt = { x: -46, z: -72 };
  for (let i = 0; i < 7; i++) {
    const a = (i / 7) * TAU + 0.2, rr = 4.2 + (i % 2) * 0.3, x = circleAt.x + Math.cos(a) * rr, z = circleAt.z + Math.sin(a) * rr;
    const h = 1.5 + ((i * 37) % 7) / 10;
    SB.with(x, groundHeight(x, z), z, a).cyl(0.32, 0.42, h, 7, 0, h / 2, 0, 'mossStone');
    obstacles.push({ x, z, r: 0.45 });
  }

  const WB = new Builder('wagon');
  const wp = WB.with(-40, groundHeight(-40, -20), -20, 0.6);
  wp.box(2.2, 0.25, 1.2, 0, 0.9, 0, 'wood');
  wp.box(2.2, 0.45, 0.08, 0, 1.2, 0.6, 'woodDark');
  wp.box(2.2, 0.45, 0.08, 0, 1.2, -0.6, 'woodDark');
  wp.box(0.08, 0.45, 1.2, 1.1, 1.2, 0, 'woodDark');
  wp.box(0.08, 0.45, 1.2, -1.1, 1.2, 0, 'woodDark');
  wp.box(2.8, 0.07, 0.07, 1.9, 0.75, 0, 'woodDark', 0, 0, 0.1);      // brancards cassés
  wp.cyl(0.55, 0.55, 0.12, 10, -0.2, 0.55, 0.7, 'woodDark', Math.PI / 2);
  wp.cyl(0.55, 0.55, 0.12, 10, -0.2, 0.55, -0.7, 'woodDark', Math.PI / 2, 0, 0.5);
  wp.sph(0.25, 0.2, 1.1, 0.1, 'sack', 1, 0.8, 1, 8, 6);
  obstacles.push({ x: -40, z: -20, r: 1.4 });

  const swordAt = { x: 30, z: -48 };
  const sy0 = groundHeight(swordAt.x, swordAt.z);
  SB.with(swordAt.x, sy0, swordAt.z, 0.3).cyl(0.42, 0.45, 0.7, 8, 0, 0.35, 0, 'wood');
  SB.with(swordAt.x, sy0, swordAt.z, 0.3).box(0.09, 1.1, 0.025, 0.05, 1.25, 0, 'bronze', 0, 0, 0.25);
  SB.with(swordAt.x, sy0, swordAt.z, 0.3).box(0.36, 0.06, 0.08, 0.02, 0.73, 0, 'iron');
  obstacles.push({ x: swordAt.x, z: swordAt.z, r: 0.5 });

  // Nids au pied des pins (une coupelle de brindilles et quelques œufs)
  const pines = trees.filter((t) => t.kind === 'pine').slice(0, 6);
  for (const t of pines) {
    const y = groundHeight(t.x + 1.4, t.z + 0.8);
    SB.with(t.x + 1.4, y, t.z + 0.8, 0).cyl(0.24, 0.2, 0.1, 10, 0, 0.05, 0, 'woodDark');
    SB.with(t.x + 1.4, y, t.z + 0.8, 0).sph(0.05, 0.08, 0.13, 0.03, 'bone');
    SB.with(t.x + 1.4, y, t.z + 0.8, 0).sph(0.05, -0.07, 0.13, -0.04, 'bone');
  }
  SB.build(root);
  WB.build(root);

  // Ruisseau : ruban d'eau qui suit la courbe, cailloux à gué, petite cascade au milieu
  const sp = STREAM_PTS;
  const wp2 = [], wi = [];
  for (let i = 0; i < sp.length; i++) {
    const p = sp[i], q = sp[Math.min(i + 1, sp.length - 1)], o = sp[Math.max(i - 1, 0)];
    let tx = q.x - o.x, tz = q.z - o.z;
    const L = Math.hypot(tx, tz) || 1;
    tx /= L; tz /= L;
    const nx = -tz, nz = tx, w = 1.3;
    wp2.push(p.x + nx * w, groundHeight(p.x + nx * w, p.z + nz * w) + 0.05, p.z + nz * w,
      p.x - nx * w, groundHeight(p.x - nx * w, p.z - nz * w) + 0.05, p.z - nz * w);
    if (i < sp.length - 1) { const a = i * 2; wi.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); }
  }
  const sg = new THREE.BufferGeometry();
  sg.setAttribute('position', new THREE.Float32BufferAttribute(wp2, 3));
  sg.setIndex(wi);
  sg.computeVertexNormals();
  const wmat = makeWaterMaterial('#2c4a52');
  wmat.side = THREE.DoubleSide;
  root.add(new THREE.Mesh(sg, wmat));
  const stones = [];
  for (let i = 8; i < sp.length - 8; i += 14) {
    const p = sp[i], side = (i / 14) % 2 ? 0.8 : -0.8;
    stones.push({ x: p.x + side * 0.4, z: p.z, dy: 0.08, ry: r() * TAU, c: '#8a8a80' });
  }
  layer(stones, new THREE.CylinderGeometry(0.45, 0.5, 0.18, 7), getMat('rockDark'), 30);
  const fallAt = sp[Math.floor(sp.length * 0.45)];
  const fb = new Builder('falls');
  const fp = fb.with(fallAt.x, groundHeight(fallAt.x, fallAt.z), fallAt.z, 0);
  fp.box(3.2, 0.9, 1.8, 0, 0.45, 0, 'mossStone');
  fb.build(root);
  const waterfall = new THREE.Mesh(new THREE.PlaneGeometry(2.6, 0.9), makeWaterMaterial('#5f8a94'));
  // La cascade tombe sur la face aval du rocher : le plan regarde dans le sens du courant
  const fnx = sp[Math.min(sp.length - 1, Math.floor(sp.length * 0.45) + 1)];
  const fdx = fnx.x - fallAt.x, fdz = fnx.z - fallAt.z, fl = Math.hypot(fdx, fdz) || 1;
  waterfall.position.set(fallAt.x + (fdx / fl) * 0.95, groundHeight(fallAt.x, fallAt.z) + 0.45, fallAt.z + (fdz / fl) * 0.95);
  waterfall.rotation.y = Math.atan2(fdx, fdz);
  waterfall.material.side = THREE.DoubleSide;
  root.add(waterfall);

  // Toiles d'araignée entre les arbres, nids et terriers déjà posés : une seule géométrie, un seul appel de dessin
  const wm = new THREE.MeshBasicMaterial({ map: webTex(), transparent: true, depthWrite: false, side: THREE.DoubleSide, opacity: 0.8 });
  const webGeos = [];
  for (const t of trees.filter((q) => q.kind === 'oak').slice(0, 8)) {
    const pos = new THREE.Vector3(t.x + Math.cos(t.ry) * 2.2, groundHeight(t.x, t.z) + 2.0 + t.t, t.z + Math.sin(t.ry) * 2.2);
    const quat = new THREE.Quaternion().setFromEuler(new THREE.Euler(0, t.ry + 0.5, 0));
    webGeos.push(new THREE.PlaneGeometry(1.6, 1.6).applyMatrix4(new THREE.Matrix4().compose(pos, quat, new THREE.Vector3(1, 1, 1))));
  }
  if (webGeos.length) root.add(new THREE.Mesh(mergeGeometries(webGeos), wm));

  // ---- Faune : oiseaux, corbeaux et lapins qui fuient, cerf au loin, mites autour de la porte ----
  const birdG = new THREE.BufferGeometry();
  birdG.setAttribute('position', new THREE.Float32BufferAttribute([0, 0, 0.6, -0.6, 0, -0.3, 0.6, 0, -0.3], 3));
  birdG.computeVertexNormals();
  const birdM = new THREE.InstancedMesh(birdG, new THREE.MeshBasicMaterial({ color: '#1d1d22', side: THREE.DoubleSide }), 16);
  const birds = [];
  for (let i = 0; i < 16; i++) birds.push({ cx: (r() * 2 - 1) * 40, cz: -60 + r() * 100, rad: 25 + r() * 40, ang: r() * TAU, spd: (0.12 + r() * 0.12) * (r() < 0.5 ? -1 : 1), y: 13 + r() * 9, fear: 0 });
  root.add(birdM);

  const crowM = new THREE.InstancedMesh(new THREE.SphereGeometry(0.3, 6, 4), getMat('black'), 7);
  const rabbitM = new THREE.InstancedMesh(new THREE.SphereGeometry(0.2, 6, 4), getMat('wood'), 6);
  root.add(crowM, rabbitM);
  const critters = [];
  for (let i = 0; i < 7; i++) {
    const rk = rocks[Math.floor(r() * rocks.length)] ?? { x: 20, z: -20 };
    critters.push({ kind: 'crow', idx: i, mesh: crowM, x: rk.x + 1.2, z: rk.z, react: 6, speed: 4, fleeMax: 3, flee: 0, lift: 0.3, ph: r() * 6, yaw: 0, hop: false });
  }
  for (let i = 0; i < 6; i++) {
    const rk = pebbles[Math.floor(r() * pebbles.length)] ?? { x: 30, z: 30 };
    critters.push({ kind: 'rabbit', idx: i, mesh: rabbitM, x: rk.x, z: rk.z, react: 7, speed: 3.6, fleeMax: 3.5, flee: 0, lift: 0.18, ph: r() * 6, yaw: 0, hop: true });
  }
  const dummy = new THREE.Object3D();

  // Cerf au loin, sur une crête, tourné vers la route
  const stagAt = { x: -66, z: -68 };
  const stB = new Builder('stag');
  const stp = stB.with(stagAt.x, groundHeight(stagAt.x, stagAt.z), stagAt.z, 0.6);
  stp.box(1.8, 0.8, 0.6, 0, 1.4, 0, 'wood');
  for (const [x, z] of [[0.7, 0.2], [0.7, -0.2], [-0.7, 0.2], [-0.7, -0.2]]) stp.cyl(0.06, 0.05, 1.3, 5, x, 0.65, z, 'woodDark');
  stp.box(0.25, 0.8, 0.22, 1.0, 2.0, 0, 'wood', 0, 0, -0.45);
  stp.box(0.34, 0.3, 0.26, 1.2, 2.45, 0, 'wood');
  for (const s of [-1, 1]) stp.bar(1.25, 2.6, s * 0.1, 1.45, 3.2, s * 0.4, 0.04, 'bone');
  stB.build(root);

  // Mites qui tournent autour des lanternes de la porte de Corbeval
  const mothN = 30, mothPos = new Float32Array(mothN * 3), mothPh = new Float32Array(mothN);
  for (let i = 0; i < mothN; i++) {
    mothPos[i * 3] = (r() * 2 - 1) * 5; mothPos[i * 3 + 1] = 2 + r() * 2.5; mothPos[i * 3 + 2] = 52 + r() * 46; mothPh[i] = r() * TAU;
  }
  const mothG = new THREE.BufferGeometry();
  mothG.setAttribute('position', new THREE.BufferAttribute(mothPos, 3));
  const moths = new THREE.Points(mothG, new THREE.PointsMaterial({
    map: glowTexture(), color: '#ffe6a0', size: 0.22, transparent: true, opacity: 0.8, depthWrite: false, blending: THREE.AdditiveBlending,
  }));
  root.add(moths);

  // ---- Lumière : rayons à travers la canopée, taches de soleil au sol -----------------------
  const rayM = new THREE.MeshBasicMaterial({ map: rayTex(), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide, opacity: 0.3 });
  const rayGeos = [];
  for (let i = 0, k = 0; k < 12 && i < 400; i++) {
    const x = (r() * 2 - 1) * 55, z = -70 + r() * 150;
    if (reserved(x, z)) continue;
    k++;
    const quat = new THREE.Quaternion().setFromEuler(new THREE.Euler(0.12, r() * TAU, 0.22));
    rayGeos.push(new THREE.PlaneGeometry(1.8, 22).applyMatrix4(new THREE.Matrix4().compose(new THREE.Vector3(x, 11, z), quat, new THREE.Vector3(1, 1, 1))));
  }
  if (rayGeos.length) root.add(new THREE.Mesh(mergeGeometries(rayGeos), rayM));
  // Taches de soleil : une seule géométrie ; chaque sommet porte la couleur et l'alpha de sa tache, qui respire
  const patchCol = new THREE.Color('#ffe9b0');
  const patchGeos = [], patches = [];
  let patchVerts = 0;
  for (let i = 0, k = 0; k < 24 && i < 400; i++) {
    const x = (r() * 2 - 1) * 60, z = -72 + r() * 150;
    if (reserved(x, z) || distStream(x, z) < 2) continue;
    k++;
    const base = 0.2 + r() * 0.2;
    const g = new THREE.CircleGeometry(2.5 + r() * 2, 14).rotateX(-Math.PI / 2).translate(x, groundHeight(x, z) + 0.05, z);
    const n = g.attributes.position.count;
    const col = new Float32Array(n * 4);
    for (let v = 0; v < n; v++) col.set([patchCol.r, patchCol.g, patchCol.b, base], v * 4);
    g.setAttribute('color', new THREE.BufferAttribute(col, 4));
    patchGeos.push(g);
    patches.push({ base, ph: r() * TAU, start: patchVerts, n });
    patchVerts += n;
  }
  const patchGeo = patchGeos.length ? mergeGeometries(patchGeos) : null;
  if (patchGeo) {
    root.add(new THREE.Mesh(patchGeo, new THREE.MeshBasicMaterial({
      map: glowTexture(), vertexColors: true, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false,
    })));
  }

  // Brume basse, lucioles et pluie (comme avant). La brume est un seul maillage de nappes qui font face à la caméra
  const glow = glowTexture();
  const mist = [];
  for (let i = 0; i < 26; i++) {
    const x = (r() * 2 - 1) * 50, y = 1.2 + r() * 1.5, z = -70 + r() * 110, s = 16 + r() * 10;
    mist.push({ x, y, z, s, ph: r() * 6.28 });
  }
  const mistPos = new Float32Array(mist.length * 12);
  const mistUv = new Float32Array(mist.length * 8);
  const mistIdx = [];
  mist.forEach((_, i) => {
    mistUv.set([0, 0, 1, 0, 0, 1, 1, 1], i * 8);
    mistIdx.push(i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 1, i * 4 + 3, i * 4 + 2);
  });
  const mistGeo = new THREE.BufferGeometry();
  mistGeo.setAttribute('position', new THREE.BufferAttribute(mistPos, 3));
  mistGeo.setAttribute('uv', new THREE.BufferAttribute(mistUv, 2));
  mistGeo.setIndex(mistIdx);
  const mistMesh = new THREE.Mesh(mistGeo, new THREE.MeshBasicMaterial({
    map: glow, color: '#7f9a92', transparent: true, opacity: 0.1, depthWrite: false, side: THREE.DoubleSide,
  }));
  mistMesh.frustumCulled = false;
  root.add(mistMesh);
  const FL = 150;
  const fPos = new Float32Array(FL * 3), fPh = new Float32Array(FL);
  for (let i = 0; i < FL; i++) {
    fPos[i * 3] = (r() * 2 - 1) * 60; fPos[i * 3 + 1] = 0.8 + r() * 4; fPos[i * 3 + 2] = -70 + r() * 105;
    fPh[i] = r() * 6.28;
  }
  const fGeo = new THREE.BufferGeometry();
  fGeo.setAttribute('position', new THREE.BufferAttribute(fPos, 3));
  const fly = new THREE.Points(fGeo, new THREE.PointsMaterial({
    map: glow, color: '#b8ff9a', size: 0.55, sizeAttenuation: true,
    transparent: true, opacity: 0.85, depthWrite: false, blending: THREE.AdditiveBlending,
  }));
  scene.add(fly);
  const RN = 900;
  const rPos = new Float32Array(RN * 6);
  const rSeed = new Float32Array(RN * 3);
  for (let i = 0; i < RN; i++) {
    rSeed[i * 3] = (r() * 2 - 1) * 35; rSeed[i * 3 + 1] = r() * 30; rSeed[i * 3 + 2] = (r() * 2 - 1) * 35;
  }
  const rGeo = new THREE.BufferGeometry();
  rGeo.setAttribute('position', new THREE.BufferAttribute(rPos, 3));
  const rain = new THREE.LineSegments(rGeo, new THREE.LineBasicMaterial({ color: '#aebfc4', transparent: true, opacity: 0.22, depthWrite: false }));
  rain.frustumCulled = false;
  scene.add(rain);

  ctx.animate((t, dt) => {
    const cam = ctx.camPos;
    for (let i = 0; i < FL; i++) {
      const ph = fPh[i] + t;
      fPos[i * 3] += Math.sin(ph * 0.7) * 0.004;
      fPos[i * 3 + 1] += Math.sin(ph * 1.3) * 0.003;
      fPos[i * 3 + 2] += Math.cos(ph * 0.6) * 0.004;
    }
    fGeo.attributes.position.needsUpdate = true;
    fly.material.opacity = 0.6 + 0.3 * Math.sin(t * 2.1);
    const fall = 16 * dt;
    for (let i = 0; i < RN; i++) {
      rSeed[i * 3 + 1] -= fall;
      if (rSeed[i * 3 + 1] < 0) rSeed[i * 3 + 1] += 30;
      const x = rSeed[i * 3] + cam.x, y = rSeed[i * 3 + 1], z = rSeed[i * 3 + 2] + cam.z;
      rPos[i * 6] = x; rPos[i * 6 + 1] = y + 0.9; rPos[i * 6 + 2] = z;
      rPos[i * 6 + 3] = x - 0.12; rPos[i * 6 + 4] = y + 1.9; rPos[i * 6 + 5] = z - 0.04;
    }
    rGeo.attributes.position.needsUpdate = true;
    // Brume : chaque nappe est recalée face à la caméra, comme un sprite, et dérive doucement
    ctx.camera.updateMatrixWorld();
    const ce = ctx.camera.matrixWorld.elements;
    const rx = ce[0], ry = ce[1], rz = ce[2], ux = ce[4], uy = ce[5], uz = ce[6];
    for (let i = 0; i < mist.length; i++) {
      const m = mist[i], cx = m.x + Math.sin(t * 0.05 + m.ph) * 4, h = m.s / 2;
      for (let k = 0; k < 4; k++) {
        const a = (k & 1 ? 1 : -1) * h, b = (k & 2 ? 1 : -1) * h, o = i * 12 + k * 3;
        mistPos[o] = cx + rx * a + ux * b;
        mistPos[o + 1] = m.y + ry * a + uy * b;
        mistPos[o + 2] = m.z + rz * a + uz * b;
      }
    }
    mistGeo.attributes.position.needsUpdate = true;
  });

  // Mise à jour à chaque image : visibilité des cellules, niveaux de détail, animaux, lumière
  function update(t, dt, player) {
    const px = player.x, pz = player.z;
    grassU.value = t;
    playerXZ.value.set(px, pz);
    ctx.camera.updateMatrixWorld();
    _frustum.setFromProjectionMatrix(_pv.multiplyMatrices(ctx.camera.projectionMatrix, ctx.camera.matrixWorldInverse));
    for (const L of layers) {
      const dx = Math.max(0, L.x0 - px, px - L.x1), dz = Math.max(0, L.z0 - pz, pz - L.z1);
      L.obj.visible = dx * dx + dz * dz < L.reach * L.reach && _frustum.intersectsBox(L.box);
    }
    for (const c of canopies) {
      const d = Math.hypot(c.cx - px, c.cz - pz);
      c.grp.visible = d < 190;
      c.near.visible = d < 60;
      c.far.visible = d >= 60;
    }
    // Oiseaux : ils tournent au-dessus de la forêt et s'envolent quand on approche
    birds.forEach((b, i) => {
      const bx = b.cx + Math.cos(b.ang) * b.rad, bz = b.cz + Math.sin(b.ang) * b.rad;
      const near = Math.hypot(bx - px, bz - pz) < 14;
      b.fear = near ? Math.min(1, b.fear + dt * 2) : Math.max(0, b.fear - dt * 0.3);
      b.ang += b.spd * dt * (1 + b.fear * 3);
      dummy.position.set(bx, b.y + b.fear * 12 + Math.sin(t * 1.7 + i) * 0.4, bz);
      dummy.rotation.set(0, -b.ang + (b.spd > 0 ? Math.PI / 2 : -Math.PI / 2), 0);
      dummy.scale.set(1, 0.6 + 0.4 * Math.sin(t * 12 + i), 1);
      dummy.updateMatrix();
      birdM.setMatrixAt(i, dummy.matrix);
    });
    birdM.instanceMatrix.needsUpdate = true;
    // Corbeaux et lapins : immobiles, ils détalent quand le joueur est trop près
    for (const c of critters) {
      const d = Math.hypot(c.x - px, c.z - pz);
      if (c.flee <= 0 && d < c.react) {
        c.flee = c.fleeMax;
        c.dirX = (c.x - px) / Math.max(d, 0.01);
        c.dirZ = (c.z - pz) / Math.max(d, 0.01);
      }
      if (c.flee > 0) {
        c.flee -= dt;
        c.x += c.dirX * c.speed * dt;
        c.z += c.dirZ * c.speed * dt;
        c.yaw = Math.atan2(c.dirX, c.dirZ);
      }
      const hop = c.hop && c.flee > 0 ? Math.abs(Math.sin(t * 9 + c.ph)) * 0.12 : 0;
      dummy.position.set(c.x, groundHeight(c.x, c.z) + c.lift + hop, c.z);
      dummy.rotation.set(0, c.yaw, 0);
      dummy.scale.set(1, c.hop ? 0.8 : 0.9, c.hop ? 1.5 : 1.3);
      dummy.updateMatrix();
      c.mesh.setMatrixAt(c.idx, dummy.matrix);
    }
    crowM.instanceMatrix.needsUpdate = true;
    rabbitM.instanceMatrix.needsUpdate = true;
    // Rayons et taches de soleil qui respirent doucement
    rayM.opacity = 0.22 + 0.1 * Math.sin(t * 0.4);
    if (patchGeo) {
      const ca = patchGeo.attributes.color.array;
      for (const p of patches) {
        const a = p.base * (0.7 + 0.3 * Math.sin(t * 0.6 + p.ph));
        for (let v = p.start; v < p.start + p.n; v++) ca[v * 4 + 3] = a;
      }
      patchGeo.attributes.color.needsUpdate = true;
    }
    // Mites : elles tournent autour de la lumière de la porte
    for (let i = 0; i < mothN; i++) {
      mothPos[i * 3] += Math.sin(t * 0.8 + mothPh[i]) * dt * 0.6;
      mothPos[i * 3 + 2] += Math.cos(t * 0.7 + mothPh[i]) * dt * 0.6;
    }
    mothG.attributes.position.needsUpdate = true;
    // Le cerf reste immobile, la tête tournée vers la route : rien à animer
  }

  return { group: ground, obstacles, heightAt: groundHeight, update };
}
