// Terrain : fonction de hauteur, coloration par altitude/pente, chunks avec LOD, rivière.
import * as THREE from 'three';
import { N, ss, lerp } from './noise.js';
import {
  MAP_HALF, WATER_Y, CASTLE, MARKET, VILLAGE, BRIDGE, CAVE, riverDist, riverPoints,
} from './layout.js';

export const CHUNK = 100;          // taille d'un chunk en mètres
const NEAR_N = 40;                 // subdivisions LOD proche (≈ 2,5 m)
const FAR_N = 12;                  // subdivisions LOD lointain (≈ 8,3 m)
const NEAR_DIST = 430;             // distance de bascule vers le LOD proche
const SKIRT = 9;                   // jupes sous les bords pour masquer les fissures LOD

// Hauteur du monde en (x, z)
export function heightAt(x, z) {
  const d = riverDist(x, z);
  const near = 1 - ss(40, 150, d);                     // 1 près de la rivière
  const edge = Math.max(Math.abs(x), Math.abs(z));

  // Collines et vallons
  let h = 22
    + 40 * N.fbm(x * 0.0008 + 11.3, z * 0.0008 - 4.1, 3)
    + 13 * N.fbm(x * 0.0042, z * 0.0042, 4)
    + 2.2 * N.ridged(x * 0.011, z * 0.011, 3);

  // Montagnes qui ferment le monde (bords), creusées par la rivière
  const m = ss(790, 975, edge) * (1 - 0.95 * near);
  if (m > 0) h += m * (110 + 340 * N.ridged(x * 0.0029, z * 0.0029, 5) + 50 * N.fbm(x * 0.009, z * 0.009, 3));

  // Massif oriental : paroi de la grotte
  const e = ss(592, 652, x) * (1 - 0.95 * near);
  if (e > 0) h += e * (135 + 35 * N.fbm(x * 0.007, z * 0.007, 3) + 30 * N.ridged(x * 0.004, z * 0.004, 3));

  // Plateau du marché (plat, bassin urbain)
  const dm = Math.hypot(x - MARKET.x, z - MARKET.z);
  h = lerp(h, MARKET.Y, 1 - ss(150, 245, dm));

  // Plateau du village
  const dv = Math.hypot(x - VILLAGE.x, z - VILLAGE.z);
  h = lerp(h, VILLAGE.Y, 1 - ss(150, 255, dv));

  // Plateau du château : falaise à l'ouest/est/nord, rampe douce au sud
  const dx = x - CASTLE.x, dz = z - CASTLE.z;
  const dc = Math.hypot(dx, dz) || 1e-3;
  const sf = Math.pow(Math.max(0, dz / dc), 2);
  const blend = lerp(18, 190, sf);
  h = lerp(h, CASTLE.Y, 1 - ss(150, 150 + blend, dc));

  // Fossé carré autour de l'enceinte
  const sq = Math.max(Math.abs(dx), Math.abs(dz));
  const moat = ss(CASTLE.moatIn - 1.5, CASTLE.moatIn + 0.5, sq) * (1 - ss(CASTLE.moatOut - 0.5, CASTLE.moatOut + 1.5, sq));
  h = lerp(h, CASTLE.Y - 3.2, moat);

  // Plateforme du pont de pierre (causée au niveau de la route)
  const bxd = Math.abs(x - BRIDGE.x), bzd = Math.abs(z - BRIDGE.z);
  const causeway = (1 - ss(40, 58, bxd)) * (1 - ss(7, 14, bzd));
  h = lerp(h, BRIDGE.Y, causeway);

  // Entaille d'entrée de la grotte : sol plat qui s'arrête à une paroi verticale
  const nc = CAVE.notch;
  const wx = ss(nc.x0 - 6, nc.x0, x) * (1 - ss(nc.x1 - 2, nc.x1, x));
  const wz = ss(nc.z0 - 6, nc.z0, z) * (1 - ss(nc.z1, nc.z1 + 6, z));
  h = lerp(h, nc.floor, wx * wz);

  // Lit de la rivière : chenal, berges qui remontent doucement
  if (d < 40) {
    const hn = Math.max(h, WATER_Y + 0.5);
    const t = ss(6, 12, d);
    h = lerp(WATER_Y - 2.6, hn, t);
  }
  return h;
}

// Pente (0 = plat, 1 = vertical) estimée par différences finies
export function slopeAt(x, z) {
  const e = 1.5;
  const dx = (heightAt(x + e, z) - heightAt(x - e, z)) / (2 * e);
  const dz = (heightAt(x, z + e) - heightAt(x, z - e)) / (2 * e);
  return 1 - 1 / Math.sqrt(1 + dx * dx + dz * dz);
}

// ---- Coloration -------------------------------------------------------------
const C = {
  grassDry: new THREE.Color('#4d4a2b'),
  grassMoss: new THREE.Color('#2c3a20'),
  soil: new THREE.Color('#3a2e21'),
  rockDark: new THREE.Color('#383632'),
  rockLight: new THREE.Color('#6d6962'),
  snow: new THREE.Color('#cdd5de'),
  pebble: new THREE.Color('#67604f'),
  wet: new THREE.Color('#2a3125'),
};
const tmp = new THREE.Color();
const tmpRock = new THREE.Color();

function colorAt(x, z, h, slope, d) {
  const nA = N.fbm(x * 0.006 + 3, z * 0.006 - 7, 3);
  const nB = N.fbm(x * 0.03, z * 0.03 + 5, 2);
  tmp.copy(C.grassDry).lerp(C.grassMoss, ss(-0.25, 0.45, nA));
  tmp.lerp(C.soil, ss(0.22, 0.7, nB) * 0.8);
  tmpRock.copy(C.rockDark).lerp(C.rockLight, 0.5 + 0.5 * N.n2(x * 0.05, z * 0.05));
  tmp.lerp(tmpRock, ss(0.4, 0.68, slope));
  const snowT = ss(185, 225, h + nA * 14) * ss(0.6, 0.32, slope);
  tmp.lerp(C.snow, snowT);
  tmp.lerp(C.pebble, (1 - ss(9, 26, d)) * 0.85);
  tmp.lerp(C.wet, 1 - ss(5, 11, d));
  return tmp;
}

// ---- Géométrie d'un chunk ---------------------------------------------------
function buildChunkGeometry(cx, cz, n) {
  const step = CHUNK / n;
  const W = n + 1;
  const x0 = cx * CHUNK, z0 = cz * CHUNK;
  const H = new Float32Array(W * W);
  for (let j = 0; j < W; j++) for (let i = 0; i < W; i++) H[j * W + i] = heightAt(x0 + i * step, z0 + j * step);

  const vCount = W * W;
  const border = [];
  for (let i = 0; i < W; i++) border.push(i);                       // haut (j=0)
  for (let j = 1; j < W; j++) border.push(j * W + n);               // droite
  for (let i = n - 1; i >= 0; i--) border.push(n * W + i);          // bas
  for (let j = n - 1; j >= 1; j--) border.push(j * W);              // gauche

  const total = vCount + border.length;
  const pos = new Float32Array(total * 3);
  const nor = new Float32Array(total * 3);
  const col = new Float32Array(total * 3);

  for (let j = 0; j < W; j++) {
    for (let i = 0; i < W; i++) {
      const k = j * W + i;
      const x = x0 + i * step, z = z0 + j * step;
      const h = H[k];
      const il = Math.max(0, i - 1), ir = Math.min(n, i + 1);
      const jt = Math.max(0, j - 1), jb = Math.min(n, j + 1);
      const dhx = (H[j * W + ir] - H[j * W + il]) / ((ir - il) * step || 1);
      const dhz = (H[jb * W + i] - H[jt * W + i]) / ((jb - jt) * step || 1);
      const inv = 1 / Math.sqrt(dhx * dhx + 1 + dhz * dhz);
      const nx = -dhx * inv, ny = inv, nz = -dhz * inv;
      pos[k * 3] = x; pos[k * 3 + 1] = h; pos[k * 3 + 2] = z;
      nor[k * 3] = nx; nor[k * 3 + 1] = ny; nor[k * 3 + 2] = nz;
      const c = colorAt(x, z, h, 1 - ny, riverDist(x, z));
      col[k * 3] = c.r; col[k * 3 + 1] = c.g; col[k * 3 + 2] = c.b;
    }
  }
  // Jupes
  for (let b = 0; b < border.length; b++) {
    const k = vCount + b, src = border[b];
    pos[k * 3] = pos[src * 3]; pos[k * 3 + 1] = pos[src * 3 + 1] - SKIRT; pos[k * 3 + 2] = pos[src * 3 + 2];
    nor[k * 3] = nor[src * 3]; nor[k * 3 + 1] = nor[src * 3 + 1]; nor[k * 3 + 2] = nor[src * 3 + 2];
    col[k * 3] = col[src * 3] * 0.6; col[k * 3 + 1] = col[src * 3 + 1] * 0.6; col[k * 3 + 2] = col[src * 3 + 2] * 0.6;
  }

  const idx = [];
  for (let j = 0; j < n; j++) {
    for (let i = 0; i < n; i++) {
      const a = j * W + i, b = a + 1, c = a + W, d = c + 1;
      idx.push(a, c, b, b, c, d);
    }
  }
  for (let b = 0; b < border.length; b++) {
    const b2 = (b + 1) % border.length;
    const a = border[b], a2 = border[b2];
    const sa = vCount + b, sa2 = vCount + b2;
    idx.push(a, sa, a2, a2, sa, sa2);
  }

  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  g.setAttribute('normal', new THREE.BufferAttribute(nor, 3));
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.setIndex(idx);
  g.computeBoundingSphere();
  g.computeBoundingBox();
  return g;
}

// Matériau du terrain : couleurs de sommet + détail procédural en fragment
const TERRAIN_GLSL = /* glsl */`
varying vec3 vWPos;
float th2(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p){
  vec2 i = floor(p), f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(mix(th2(i), th2(i + vec2(1.0, 0.0)), u.x), mix(th2(i + vec2(0.0, 1.0)), th2(i + vec2(1.0, 1.0)), u.x), u.y);
}
`;

function makeTerrainMaterial() {
  const m = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.93, metalness: 0, side: THREE.DoubleSide });
  m.onBeforeCompile = (shader) => {
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', '#include <common>\nvarying vec3 vWPos;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvWPos = (modelMatrix * vec4(transformed, 1.0)).xyz;');
    shader.fragmentShader = shader.fragmentShader
      .replace('#include <common>', '#include <common>\n' + TERRAIN_GLSL)
      .replace('#include <color_fragment>', `#include <color_fragment>
        float dn = vnoise(vWPos.xz * 0.45) * 0.55 + vnoise(vWPos.xz * 1.7 + 9.0) * 0.3 + vnoise(vWPos.xz * 6.5) * 0.15;
        diffuseColor.rgb *= 0.8 + 0.4 * dn;`);
  };
  return m;
}

// ---- Système de terrain -----------------------------------------------------
export async function buildTerrain(scene, { onProgress, frame } = {}) {
  const material = makeTerrainMaterial();
  const chunks = [];
  for (let cz = -13; cz <= 12; cz++) {
    for (let cx = -13; cx <= 12; cx++) {
      const x0 = cx * CHUNK, z0 = cz * CHUNK;
      const playable = x0 >= -MAP_HALF && x0 + CHUNK <= MAP_HALF && z0 >= -MAP_HALF && z0 + CHUNK <= MAP_HALF;
      const inner = x0 >= -MAP_HALF - CHUNK && x0 <= MAP_HALF && z0 >= -MAP_HALF - CHUNK && z0 <= MAP_HALF;
      chunks.push({ cx, cz, cxw: x0 + CHUNK / 2, czw: z0 + CHUNK / 2, playable, inner });
    }
  }
  // Construit d'abord les chunks proches du marché pour un premier rendu rapide
  chunks.sort((a, b) => Math.hypot(a.cxw, a.czw) - Math.hypot(b.cxw, b.czw));

  const root = new THREE.Group();
  root.name = 'terrain';
  scene.add(root);

  const total = chunks.length;
  for (let k = 0; k < total; k++) {
    const c = chunks[k];
    c.far = buildChunkGeometry(c.cx, c.cz, FAR_N);
    c.near = c.playable || c.inner ? buildChunkGeometry(c.cx, c.cz, NEAR_N) : null;
    c.mesh = new THREE.Mesh(c.far, material);
    c.mesh.receiveShadow = true;
    c.mesh.matrixAutoUpdate = false;
    c.mesh.updateMatrix();
    c.mesh.userData.chunk = `${c.cx},${c.cz}`;
    c.lod = 'far';
    root.add(c.mesh);
    if (onProgress) onProgress((k + 1) / total);
    if (k % 6 === 5 && frame) await frame();
  }

  return {
    root,
    material,
    chunks,
    update(camPos) {
      for (const c of chunks) {
        const want = c.near && Math.hypot(c.cxw - camPos.x, c.czw - camPos.z) < NEAR_DIST ? 'near' : 'far';
        if (want !== c.lod) {
          c.lod = want;
          c.mesh.geometry = want === 'near' ? c.near : c.far;
        }
      }
    },
    stats() {
      let nearCount = 0;
      for (const c of chunks) if (c.lod === 'near') nearCount++;
      return { nearCount, total };
    },
  };
}

// ---- Rivière (surface d'eau) ------------------------------------------------
export function buildWater(scene) {
  const pts = riverPoints();
  const hw = 11.5;
  const pos = [], idx = [];
  for (let i = 0; i < pts.length; i++) {
    const a = pts[Math.max(0, i - 1)], b = pts[Math.min(pts.length - 1, i + 1)];
    let tx = b.x - a.x, tz = b.z - a.z;
    const l = Math.hypot(tx, tz) || 1;
    tx /= l; tz /= l;
    const nx = -tz, nz = tx;
    const p = pts[i];
    pos.push(p.x + nx * hw, WATER_Y, p.z + nz * hw, p.x - nx * hw, WATER_Y, p.z - nz * hw);
    if (i < pts.length - 1) {
      const v = i * 2;
      idx.push(v, v + 2, v + 1, v + 1, v + 2, v + 3);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(idx);
  g.computeVertexNormals();
  const mat = new THREE.MeshStandardMaterial({
    color: '#1d3038', roughness: 0.08, metalness: 0.25,
    transparent: true, opacity: 0.86, side: THREE.DoubleSide, depthWrite: false,
  });
  const mesh = new THREE.Mesh(g, mat);
  mesh.name = 'river';
  mesh.renderOrder = 1;
  scene.add(mesh);
  return mesh;
}
