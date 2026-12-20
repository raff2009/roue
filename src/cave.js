// Les Profondeurs de Morrhane : entrée taillée dans l'entaille orientale, galerie qui plonge dans le massif,
// grande salle bruitée, lac souterrain, cristaux, champignons luminescents, stalactites et stalagmites.
// Repère monde (pas de repère local) : la grotte est dans le massif, invisible depuis le dessus.
import * as THREE from 'three';
import { Builder, sweepTube, xf } from './geom.js';
import { torchHolder } from './props.js';
import { rng, N } from './noise.js';
import { getMat, makeWaterMaterial } from './materials.js';
import { glowTexture } from './textures.js';

const HC = { x: 790, y: 0, z: -40 };     // centre de la grande salle
const HR = 34, HY = 0.55;                // rayon horizontal et aplatissement vertical
const LAKE_Y = -13.5, LAKE_R = 16;
// Arche d'entrée : posée dans l'air de l'entaille (sol à y = 9), juste devant la paroi qui remonte vers x ≈ 647
const PX = 645.4, PZ = -30;

// Surface de la salle : direction unitaire -> point monde, déformée par le bruit
function hallAt(d) {
  const bx = d[0] * HR, by = d[1] * HR * HY, bz = d[2] * HR;
  const k = 1 + 0.12 * N.fbm(bx * 0.05 + by * 0.03 + 17, bz * 0.05 + 3, 4)
              + 0.035 * Math.sin(bx * 0.4) * Math.cos(bz * 0.37);
  return [HC.x + bx * k, HC.y + by * k, HC.z + bz * k];
}

// Rayon de la galerie principale (large à l'entrée, s'évase près de la salle)
function mainRadius(t, r0) {
  return 4.0 + 1.6 * (1 - t) * (1 - t) + 2.5 * Math.pow(t, 10) + 0.5 * Math.sin(t * 14) ** 2 + (r0 ?? 0);
}

function branchRadius(t) {
  return 3.4 - 1.2 * t + 0.4 * Math.sin(t * 11) ** 2;
}

const MAIN_PATH = [
  [646, 8.4, -30], [662, 6.6, -31.5], [688, 3.6, -34], [716, 0.4, -37.5], [744, -1.4, -40], [772, -2.2, -40.5],
];
const BRANCH_PATH = [
  [806, -5, -66], [830, -7.5, -78], [856, -7.5, -92], [878, -5, -106], [896, -3.5, -118],
];

// Géométrie de la salle : sphère dont chaque sommet est déplacé sur la surface bruitée
function hallGeometry() {
  const g = new THREE.SphereGeometry(1, 60, 40);
  const pos = g.attributes.position;
  const v = new THREE.Vector3();
  for (let i = 0; i < pos.count; i++) {
    v.fromBufferAttribute(pos, i).normalize();
    const p = hallAt([v.x, v.y, v.z]);
    pos.setXYZ(i, p[0], p[1], p[2]);
  }
  g.computeVertexNormals();
  // UV sphériques répétées (pas de projection planaire : évite les rayures sur la grande surface)
  const uv = g.attributes.uv;
  for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * 10, uv.getY(i) * 6);
  return g;
}

// Direction unitaire uniforme sur sphère, dy compris entre yMin et yMax
function dirY(r, yMin, yMax) {
  const u = yMin + (yMax - yMin) * r();
  const a = r() * Math.PI * 2, s = Math.sqrt(Math.max(0, 1 - u * u));
  return [s * Math.cos(a), u, s * Math.sin(a)];
}

// Direction voisine (petite perturbation autour de d)
function near(r, d, eps) {
  const x = d[0] + (r() - 0.5) * eps, y = d[1] + (r() - 0.5) * eps, z = d[2] + (r() - 0.5) * eps;
  const l = Math.hypot(x, y, z) || 1;
  return [x / l, y / l, z / l];
}

// Normale rentrante (vers le centre de la salle ou l'axe du tunnel)
function inward(p, c = HC) {
  const dx = c.x - p[0], dy = c.y - p[1], dz = c.z - p[2];
  const l = Math.hypot(dx, dy, dz) || 1;
  return [dx / l, dy / l, dz / l];
}

const UP = new THREE.Vector3(0, 1, 0);

// Instances : un InstancedMesh par matériau (un seul appel de dessin par famille)
// it = { x, y, z, sx, sy, sz, n?: [nx,ny,nz] (axe +Y aligné sur n), ry? }
function instanced(geo, mat, list) {
  const im = new THREE.InstancedMesh(geo, mat, Math.max(1, list.length));
  const m = new THREE.Matrix4(), q = new THREE.Quaternion(), s = new THREE.Vector3(), p = new THREE.Vector3();
  const spin = new THREE.Quaternion(), align = new THREE.Quaternion();
  list.forEach((it, i) => {
    align.identity();
    if (it.n) align.setFromUnitVectors(UP, new THREE.Vector3(it.n[0], it.n[1], it.n[2]));
    spin.setFromAxisAngle(UP, it.ry ?? 0);
    q.copy(align).multiply(spin);
    m.compose(p.set(it.x, it.y, it.z), q, s.set(it.sx, it.sy, it.sz));
    im.setMatrixAt(i, m);
  });
  im.count = list.length;
  im.instanceMatrix.needsUpdate = true;
  im.computeBoundingSphere();
  im.receiveShadow = true;
  return im;
}

export function buildCave(scene, ctx) {
  const r = rng(5051);
  const B = new Builder('cave');

  // ---- Entrée : arche taillée, pilastres et vide noir ------------------------------------------
  B.add(new THREE.TorusGeometry(7, 1.3, 8, 28, Math.PI).applyMatrix4(xf(PX, 13, PZ, 0, Math.PI / 2, 0)), 'rock');
  B.box(2.6, 4.5, 2.6, PX, 11, PZ - 7, 'rock');
  B.box(2.6, 4.5, 2.6, PX, 11, PZ + 7, 'rock');
  // Deux torches au sol de l'entaille, de part et d'autre de l'arche
  torchHolder(B, PX - 3.4, 9, PZ - 7, 2.6);
  torchHolder(B, PX - 3.4, 9, PZ + 7, 2.6);
  // Plan noir devant la paroi : l'ouverture paraît profonde depuis l'entaille
  B.add(new THREE.PlaneGeometry(14, 20).applyMatrix4(xf(PX, 11, PZ, 0, Math.PI / 2, 0)), 'black');

  // ---- Roche : salle, galerie principale, branche latérale ------------------------------------
  B.add(hallGeometry(), 'cavern');
  const mainGeo = sweepTube(MAIN_PATH, (t) => mainRadius(t), 14, r);
  B.add(mainGeo, 'rockDark');
  const branchGeo = sweepTube(BRANCH_PATH, (t) => branchRadius(t), 10, r);
  B.add(branchGeo, 'rockDark');

  const root = B.build(scene);
  root.name = 'cave';

  // ---- Lac souterrain ---------------------------------------------------------------------------
  const lake = new THREE.Mesh(
    new THREE.CircleGeometry(LAKE_R, 48).rotateX(-Math.PI / 2).translate(HC.x + 1, LAKE_Y, HC.z + 2),
    makeWaterMaterial('#173f4a'),
  );
  lake.name = 'lake';
  lake.renderOrder = 1;
  root.add(lake);

  // ---- Stalagmites et stalactites ----------------------------------------------------------------
  const stalagm = [], stalact = [];
  for (let i = 0; i < 150; i++) {
    const p = hallAt(dirY(r, -1, -0.55));
    const n = inward(p);
    const w = 0.5 + r() * 1.3;
    stalagm.push({ x: p[0] - n[0] * 0.4, y: p[1] - n[1] * 0.4, z: p[2] - n[2] * 0.4, n, sx: w, sy: 1.5 + r() * 4.5, sz: w });
  }
  for (let i = 0; i < 110; i++) {
    const p = hallAt(dirY(r, 0.55, 1));
    const n = inward(p);
    const w = 0.4 + r() * 0.9;
    stalact.push({ x: p[0] - n[0] * 0.4, y: p[1] - n[1] * 0.4, z: p[2] - n[2] * 0.4, n, sx: w, sy: 1.8 + r() * 4.5, sz: w });
  }
  const coneGeo = new THREE.ConeGeometry(1, 1, 7, 1).translate(0, 0.5, 0);
  root.add(instanced(coneGeo, getMat('rockDark'), stalagm));
  root.add(instanced(coneGeo, getMat('rock'), stalact));

  // ---- Cristaux : grappes cyan au sol et sur les parois, violets ailleurs -----------------------
  const cyan = [], violet = [];
  for (let c = 0; c < 26; c++) {
    const isViolet = c % 3 === 2;
    const d0 = c < 12 ? dirY(r, -1, -0.45) : dirY(r, -0.35, 0.35);
    const n = 3 + Math.floor(r() * 5);
    for (let k = 0; k < n; k++) {
      const p = hallAt(near(r, d0, 0.12));
      const nn = inward(p);
      const s = 0.4 + r() * 0.35;
      (isViolet ? violet : cyan).push({
        x: p[0] - nn[0] * 0.3, y: p[1] - nn[1] * 0.3, z: p[2] - nn[2] * 0.3,
        n: nn, ry: r() * 6.28, sx: s, sy: 1.8 + r() * 2.6, sz: s,
      });
    }
  }
  // Cristaux le long de la galerie principale
  const mainCurve = mainGeo.userData.curve;
  for (let i = 0; i < 14; i++) {
    const u = 0.25 + r() * 0.7;
    const c = mainCurve.getPointAt(u);
    const rad = mainRadius(u);
    const d = dirY(r, -0.9, 0.9);
    const p = [c.x + d[0] * rad * 0.85, c.y + d[1] * rad * 0.85, c.z + d[2] * rad * 0.85];
    const nn = inward(p, c);
    const s = 0.25 + r() * 0.2;
    cyan.push({ x: p[0], y: p[1], z: p[2], n: nn, ry: r() * 6.28, sx: s, sy: 0.9 + r() * 0.9, sz: s });
  }
  const crystalGeo = new THREE.OctahedronGeometry(0.5, 0).translate(0, 0.5, 0);
  const cMat = getMat('crystal').clone();
  const vMat = getMat('crystalViolet').clone();
  root.add(instanced(crystalGeo, cMat, cyan));
  root.add(instanced(crystalGeo, vMat, violet));

  // ---- Champignons luminescents : pied + chapeau ------------------------------------------------
  const stems = [], caps = [];
  for (let i = 0; i < 130; i++) {
    const p = hallAt(dirY(r, -1, -0.62));
    const s = 0.5 + r() * 0.7;
    stems.push({ x: p[0], y: p[1] - 0.1, z: p[2], sx: 0.24 * s, sy: 1.1 * s, sz: 0.24 * s });
    caps.push({ x: p[0], y: p[1] + 1.0 * s, z: p[2], sx: 1.2 * s, sy: 0.7 * s, sz: 1.2 * s });
  }
  for (let i = 0; i < 40; i++) {
    const u = 0.1 + r() * 0.85;
    const c = mainCurve.getPointAt(u);
    const rad = mainRadius(u);
    const s = 0.45 + r() * 0.5;
    const x = c.x + (r() - 0.5) * rad, z = c.z + (r() - 0.5) * rad, y = c.y - rad * 0.78;
    stems.push({ x, y: y - 0.1, z, sx: 0.24 * s, sy: 1.1 * s, sz: 0.24 * s });
    caps.push({ x, y: y + 1.0 * s, z, sx: 1.2 * s, sy: 0.7 * s, sz: 1.2 * s });
  }
  const stemGeo = new THREE.CylinderGeometry(0.5, 0.7, 1, 7).translate(0, 0.5, 0);
  const capGeo = new THREE.SphereGeometry(0.5, 10, 6, 0, Math.PI * 2, 0, Math.PI / 2);
  root.add(instanced(stemGeo, getMat('mushroom'), stems));
  root.add(instanced(capGeo, getMat('mushroomCap'), caps));

  // ---- Spores lumineuses (particules additives, un seul appel de dessin) ------------------------
  const SPORES = 260;
  const sp = new Float32Array(SPORES * 3);
  for (let i = 0; i < SPORES; i++) {
    let x, y, z;
    if (i % 3 === 0) {
      const c = mainCurve.getPointAt(r());
      x = c.x + (r() - 0.5) * 6; y = c.y + (r() - 0.5) * 4; z = c.z + (r() - 0.5) * 6;
    } else {
      const p = hallAt(dirY(r, -1, 1));
      const f = 0.35 + 0.6 * r();
      x = HC.x + (p[0] - HC.x) * f; y = HC.y + (p[1] - HC.y) * f; z = HC.z + (p[2] - HC.z) * f;
    }
    sp[i * 3] = x; sp[i * 3 + 1] = y; sp[i * 3 + 2] = z;
  }
  const spGeo = new THREE.BufferGeometry();
  spGeo.setAttribute('position', new THREE.BufferAttribute(sp, 3));
  const spMat = new THREE.PointsMaterial({
    map: glowTexture(), color: '#7ff5ff', size: 1.4, sizeAttenuation: true,
    transparent: true, opacity: 0.7, depthWrite: false, blending: THREE.AdditiveBlending,
  });
  const spores = new THREE.Points(spGeo, spMat);
  spores.name = 'spores';
  root.add(spores);

  // ---- Lumières : lac, grappes violettes, sortie de la galerie, champignons ----------------------
  ctx.lights.flame(null, PX - 3.4, 9 + 2.9, PZ - 7, { size: 1.7, color: '#ff9a3a', intensity: 0.9, range: 20 });
  ctx.lights.flame(null, PX - 3.4, 9 + 2.9, PZ + 7, { size: 1.7, color: '#ff9a3a', intensity: 0.9, range: 20 });
  ctx.lights.anchor(PX - 3, 12, PZ, '#5ad0ff', 0.45, 26);            // entrée visible de loin
  ctx.lights.anchor(HC.x + 1, LAKE_Y + 3, HC.z + 2, '#5fe8ff', 0.45, 30);
  ctx.lights.anchor(HC.x - 16, -6, HC.z + 12, '#a66bff', 0.4, 24);
  ctx.lights.anchor(HC.x + 16, -8, HC.z - 14, '#3af0c8', 0.3, 18);
  // Halo bleuté au plafond et sur les côtés de la salle
  ctx.lights.anchor(HC.x, 10, HC.z, '#6fd8ff', 0.3, 30);
  ctx.lights.anchor(HC.x - 22, -6, HC.z - 16, '#7fe6ff', 0.3, 24);
  ctx.lights.anchor(HC.x + 20, -4, HC.z + 18, '#b06bff', 0.3, 24);
  ctx.lights.anchor(728, -1, -38, '#5ad0ff', 0.14, 16);
  ctx.lights.anchor(846, -7.5, -84, '#a66bff', 0.3, 16);

  // Pulsation douce des cristaux
  ctx.animate((t) => {
    cMat.emissiveIntensity = 1.3 + 0.35 * Math.sin(t * 1.1);
    vMat.emissiveIntensity = 1.3 + 0.35 * Math.sin(t * 0.9 + 2);
    spMat.opacity = 0.6 + 0.12 * Math.sin(t * 0.7);
  });

  return root;
}
