// Accessoires réutilisables. Chaque fonction reçoit un Builder dont l'origine est le point d'ancrage
// (utiliser B.with(x, y, z, ry) pour placer un accessoire). Les objets animés sont des Mesh à part.
import * as THREE from 'three';
import { signTexture, bannerTexture } from './textures.js';

export function barrel(b, x = 0, y = 0, z = 0, key = 'wood') {
  const p = b.with(x, y, z);
  p.lathe([[0.02, 0], [0.42, 0.05], [0.5, 0.45], [0.47, 0.9], [0.4, 1.0]], 14, 0, 0, 0, key);
  p.cyl(0.505, 0.505, 0.06, 14, 0, 0.18, 0, 'iron');
  p.cyl(0.49, 0.49, 0.06, 14, 0, 0.82, 0, 'iron');
  p.cyl(0.44, 0.44, 0.03, 14, 0, 1.0, 0, 'woodDark');
}

export function crate(b, x = 0, y = 0, z = 0, s = 1, ry = 0, key = 'wood') {
  const p = b.with(x, y, z, ry);
  p.box(s, s, s, 0, s / 2, 0, key);
  p.box(s * 1.02, 0.07 * s, s * 1.02, 0, s * 0.5, 0, 'woodDark');
  p.box(s * 1.02, 0.07 * s, s * 1.02, 0, s * 0.95, 0, 'woodDark');
}

export function table(b, x = 0, y = 0, z = 0, w = 1.6, d = 0.9, ry = 0, key = 'wood') {
  const p = b.with(x, y, z, ry);
  p.box(w, 0.09, d, 0, 0.92, 0, key);
  for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
    p.box(0.09, 0.9, 0.09, sx * (w / 2 - 0.1), 0.45, sz * (d / 2 - 0.1), 'woodDark');
  }
}

export function bench(b, x = 0, y = 0, z = 0, len = 1.8, ry = 0) {
  const p = b.with(x, y, z, ry);
  p.box(len, 0.08, 0.36, 0, 0.46, 0, 'wood');
  p.box(0.08, 0.45, 0.3, -len / 2 + 0.2, 0.22, 0, 'woodDark');
  p.box(0.08, 0.45, 0.3, len / 2 - 0.2, 0.22, 0, 'woodDark');
}

export function chair(b, x = 0, y = 0, z = 0, ry = 0) {
  const p = b.with(x, y, z, ry);
  p.box(0.46, 0.06, 0.46, 0, 0.46, 0, 'wood');
  p.box(0.46, 0.5, 0.06, 0, 0.72, -0.2, 'wood');
  for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) p.box(0.05, 0.46, 0.05, sx * 0.19, 0.23, sz * 0.19, 'woodDark');
}

export function bed(b, x = 0, y = 0, z = 0, ry = 0) {
  const p = b.with(x, y, z, ry);
  p.box(1.1, 0.28, 2.1, 0, 0.3, 0, 'woodDark');              // cadre
  p.box(1.02, 0.18, 1.95, 0, 0.5, 0.02, 'plasterWarm');       // matelas
  p.box(1.0, 0.09, 1.2, 0, 0.6, 0.45, 'redCloth');            // couverture
  p.box(0.7, 0.14, 0.35, 0, 0.66, -0.7, 'plasterWarm');       // oreiller
  p.box(0.07, 0.65, 0.07, -0.52, 0.62, -1.0, 'woodDark');     // montants de tête
  p.box(0.07, 0.65, 0.07, 0.52, 0.62, -1.0, 'woodDark');
  p.box(1.1, 0.5, 0.08, 0, 0.8, -1.0, 'woodDark');
}

export function shelf(b, x = 0, y = 0, z = 0, w = 1.4, ry = 0) {
  const p = b.with(x, y, z, ry);
  p.box(w, 1.9, 0.34, 0, 0.95, 0, 'woodDark');
  for (let k = 0; k < 4; k++) p.box(w - 0.1, 0.05, 0.3, 0, 0.35 + k * 0.45, 0.01, 'wood');
  for (let k = 0; k < 6; k++) {
    const xx = -w / 2 + 0.2 + k * (w - 0.4) / 5;
    p.cyl(0.07, 0.07, 0.28, 8, xx, 0.52 + (k % 2) * 0.45, 0.02, 'bronze');
  }
}

// Cheminée en pierre (ouverture noire et braises émissives). Origine : sol, face vers +z.
export function fireplace(b, x = 0, y = 0, z = 0, ry = 0, w = 1.8) {
  const p = b.with(x, y, z, ry);
  p.box(w + 0.5, 2.3, 0.7, 0, 1.15, 0.35, 'stoneDark');       // massif
  p.box(w + 0.8, 0.16, 0.85, 0, 2.3, 0.4, 'stoneLight');      // manteau
  p.box(w, 1.0, 0.5, 0, 0.5, 0.45, 'black');                  // âtre
  p.box(w * 0.9, 0.12, 0.3, 0, 0.12, 0.45, 'fire');            // braises
  p.box(w * 0.8, 0.5, 0.3, 0, 0.1, 0.36, 'stoneDark');
}

// Chandelle (bougie) posée
export function candle(b, x = 0, y = 0, z = 0) {
  const p = b.with(x, y, z);
  p.cyl(0.045, 0.05, 0.22, 6, 0, 0.11, 0, 'candle');
  p.cyl(0.07, 0.07, 0.03, 8, 0, 0.02, 0, 'iron');
}

// Support de torche (fer) : le feu est ajouté par LightSystem
export function torchHolder(b, x = 0, y = 0, z = 0, h = 2.4) {
  const p = b.with(x, y, z);
  p.cyl(0.05, 0.035, h, 6, 0, h / 2, 0, 'iron');
  p.cyl(0.22, 0.12, 0.2, 8, 0, h + 0.05, 0, 'iron');
  p.cyl(0.13, 0.11, 0.2, 8, 0, h + 0.2, 0, 'woodBlack');
}

// Lanterne de rue en fer avec vitre chaude
export function lantern(b, x = 0, y = 0, z = 0, ry = 0) {
  const p = b.with(x, y, z, ry);
  p.cyl(0.04, 0.05, 2.6, 6, 0, 1.3, 0, 'iron');
  p.box(0.42, 0.52, 0.42, 0, 2.7, 0, 'glass');
  p.box(0.3, 0.38, 0.3, 0, 2.7, 0, 'candle');
  p.cone(0.35, 0.3, 6, 0, 3.1, 0, 'iron');
  p.box(0.5, 0.06, 0.5, 0, 2.45, 0, 'iron');
}

// Clôture en planches ou en fer entre deux points (au sol, y = ysol)
export function fenceRun(b, x0, z0, x1, z1, ysol = 0, { h = 1.1, key = 'woodDark', posts = 2.4 } = {}) {
  const len = Math.hypot(x1 - x0, z1 - z0);
  const n = Math.max(1, Math.floor(len / posts));
  const ry = Math.atan2(x1 - x0, z1 - z0);
  for (let i = 0; i <= n; i++) {
    const t = i / n;
    b.cyl(0.07, 0.08, h + 0.2, 6, x0 + (x1 - x0) * t, ysol + (h + 0.2) / 2, z0 + (z1 - z0) * t, key);
  }
  const p = b.with(0, 0, 0, 0);
  for (const hy of [0.35, 0.75]) {
    if (hy > h) continue;
    const mx = (x0 + x1) / 2, mz = (z0 + z1) / 2;
    p.box(0.05, 0.08, len, mx, ysol + hy, mz, key, 0, ry, 0);
  }
}

// Panneau en bois sur deux poteaux, faces dans +z locale. Retourne le Mesh de la planche.
export function signBoard(parent, x, y, z, ry, lines, { w = 2.2, h = 1.1, title = '', bg = '#5a3b22', post = true } = {}) {
  const tex = signTexture(lines, { title, bg });
  const mat = new THREE.MeshStandardMaterial({ map: tex, roughness: 0.85, side: THREE.DoubleSide });
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(w, h), mat);
  mesh.position.set(x, y, z);
  mesh.rotation.y = ry;
  mesh.castShadow = true;
  mesh.name = 'signboard';
  parent.add(mesh);
  if (post) {
    const cos = Math.cos(ry), sin = Math.sin(ry);
    for (const s of [-1, 1]) {
      const px = x + cos * s * (w * 0.38), pz = z - sin * s * (w * 0.38);
      const geo = new THREE.CylinderGeometry(0.09, 0.11, y + 0.9, 8);
      geo.translate(0, (y + 0.9) / 2 - 0.9, 0);
      const pm = new THREE.Mesh(geo, new THREE.MeshStandardMaterial({ color: '#3a2716', roughness: 0.9 }));
      pm.position.set(px, 0, pz);
      pm.castShadow = true;
      parent.add(pm);
    }
  }
  return mesh;
}

// Bannière de tissu ondulée : retourne { mesh, update(t) } à appeler à chaque image
export function makeBanner(w = 1.5, h = 4.0) {
  const geo = new THREE.PlaneGeometry(w, h, 6, 18);
  geo.translate(w / 2, 0, 0);            // ancrée au mât à x = 0
  const base = Float32Array.from(geo.attributes.position.array);
  const mat = new THREE.MeshStandardMaterial({ map: bannerTexture(), roughness: 0.95, side: THREE.DoubleSide });
  const mesh = new THREE.Mesh(geo, mat);
  mesh.castShadow = true;
  const pos = geo.attributes.position;
  const update = (t, phase = 0) => {
    for (let i = 0; i < pos.count; i++) {
      const x = base[i * 3], y = base[i * 3 + 1];
      const k = x / w;
      const z = Math.sin(t * 2.1 + phase + k * 4.2) * 0.22 * k + Math.sin(t * 3.3 + phase + y * 0.8) * 0.05 * k;
      pos.setZ(i, z);
    }
    pos.needsUpdate = true;
    geo.computeVertexNormals();
  };
  update(0);
  return { mesh, update };
}

// Petit tas de cailloux, pour le décor de sol
export function pebblePile(b, x, y, z, s = 1) {
  const p = b.with(x, y, z);
  for (let i = 0; i < 4; i++) {
    const a = i * 1.7;
    p.sph(0.22 * s, Math.cos(a) * 0.3 * s, 0.1 * s, Math.sin(a) * 0.3 * s, 'rockDark', 1, 0.7, 1, 6, 5);
  }
}
