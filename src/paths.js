// Chemins (dalles et terre battue qui suivent le relief), pont de pierre sur la rivière,
// torches du pont et panneaux de bois aux carrefours.
import * as THREE from 'three';
import { Builder } from './geom.js';
import { ROADS, SIGNS, BRIDGE, sampleRoad } from './layout.js';
import { heightAt } from './terrain.js';
import { getMat } from './materials.js';
import { signBoard, torchHolder } from './props.js';

const ROAD = {
  flag: { width: 5.6, tile: 2.6, key: 'flag' },
  dirt: { width: 4.4, tile: 3.0, key: 'dirt' },
};
const DECK_TOP = BRIDGE.Y + 0.02;      // dessus du tablier (≈ 8,62 m)

// Hauteur du ruban : suit le terrain, s'aligne sur le tablier du pont
function roadY(x, z) {
  if (Math.abs(x - BRIDGE.x) < BRIDGE.length / 2 + 0.5 && Math.abs(z - BRIDGE.z) < BRIDGE.width / 2 + 1.2) {
    return DECK_TOP + 0.05;
  }
  return heightAt(x, z) + 0.12;
}

// Ruban de route : deux bords par échantillon, UV le long du chemin en mètres / tuile
function ribbon(road) {
  const spec = ROAD[road.kind];
  const pts = sampleRoad(road.pts, 1.2);
  const hw = spec.width / 2;
  const pos = [], uv = [], idx = [];
  let dist = 0;
  for (let i = 0; i < pts.length; i++) {
    const a = pts[Math.max(0, i - 1)], b = pts[Math.min(pts.length - 1, i + 1)];
    let tx = b.x - a.x, tz = b.z - a.z;
    const l = Math.hypot(tx, tz) || 1;
    tx /= l; tz /= l;
    const nx = -tz, nz = tx;
    const p = pts[i];
    if (i > 0) dist += Math.hypot(p.x - pts[i - 1].x, p.z - pts[i - 1].z);
    for (const side of [-1, 1]) {
      const x = p.x + nx * hw * side, z = p.z + nz * hw * side;
      pos.push(x, roadY(x, z), z);
      uv.push(side > 0 ? 1 : 0, dist / spec.tile);
    }
    if (i < pts.length - 1) {
      const v = i * 2;
      idx.push(v, v + 1, v + 2, v + 1, v + 3, v + 2);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(idx);
  g.computeVertexNormals();
  const mesh = new THREE.Mesh(g, getMat(spec.key));
  mesh.name = 'road:' + road.id;
  mesh.receiveShadow = true;
  return mesh;
}

// Pont en pierre : tablier, parapets, culées, piles dans l'eau et torches
function buildBridge(scene, ctx) {
  const B = new Builder('bridge');
  const { x, z, length, width } = BRIDGE;
  const top = DECK_TOP;

  // Tablier (dalles) et parapets
  B.box(length, 0.5, width, x, top - 0.25, z, 'stone');
  for (const s of [-1, 1]) {
    B.box(length, 0.85, 0.45, x, top + 0.42, z + s * (width / 2 - 0.22), 'stone');
    // Chapiteau décoratif, légèrement plus large que le parapet
    B.box(length, 0.1, 0.62, x, top + 0.9, z + s * (width / 2 - 0.22), 'stoneLight');
  }
  // Piliers d'angle, plus hauts, avec un capuchon
  for (const ex of [-1, 1]) {
    for (const s of [-1, 1]) {
      const px = x + ex * (length / 2 - 0.5), pz = z + s * (width / 2 - 0.3);
      B.box(0.9, 1.3, 0.9, px, top + 0.65, pz, 'stoneLight');
      B.box(1.1, 0.22, 1.1, px, top + 1.41, pz, 'stoneDark');
    }
  }
  // Piles : deux par appui, depuis le lit de la rivière jusqu'au tablier
  for (const px of [x - 7, x, x + 7]) {
    for (const s of [-1, 1]) {
      B.cyl(0.95, 1.1, top - 2.4, 12, px, 2.4 + (top - 2.4) / 2, z + s * 1.9, 'stoneDark');
    }
  }

  const root = B.build(scene);
  root.name = 'bridge';

  // Torches sur les piliers d'entrée
  const T = new Builder('bridgeTorch');
  for (const ex of [-1, 1]) {
    const tx = x + ex * (length / 2 - 0.5), tz = z - (width / 2 - 0.3);
    torchHolder(T, tx, top + 1.5, tz, 1.6);
    ctx.lights.flame(null, tx, top + 3.4, tz, { size: 1.5, color: '#ff9a3a', intensity: 0.9, range: 18 });
  }
  T.build(scene);
  return root;
}

export function buildPaths(scene, ctx) {
  const root = new THREE.Group();
  root.name = 'paths';
  scene.add(root);

  for (const road of ROADS) root.add(ribbon(road));
  root.add(buildBridge(root, ctx));

  // Panneaux de bois aux carrefours (noms des zones et distances)
  for (const s of SIGNS) {
    signBoard(root, s.x, heightAt(s.x, s.z) + 1.7, s.z, s.ry, s.lines, { w: 2.4, h: 1.2, title: '' });
  }
  return root;
}
