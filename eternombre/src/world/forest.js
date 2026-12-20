// La forêt : sol, arbres tordus, voûte de feuillage, lierre, champignons, brume, pluie et lucioles.
import * as THREE from 'three';
import { Builder, xf } from '../engine/geom.js';
import { N, rng, ss } from '../engine/noise.js';
import { proceduralTexture, glowTexture } from '../engine/textures.js';
import { CLEARING, TENT, TAVERN, BARRIER_Z, ALLEY } from '../config.js';

// Hauteur du sol : plat dans le cœur du marché (allée, étals, taverne, clairière), vallonné autour.
export function groundHeight(x, z) {
  const base = 1.7 * N.fbm(x * 0.022 + 3, z * 0.022 - 5, 4) + 0.45 * N.n2(x * 0.09, z * 0.09);
  const kx = ss(15, 30, Math.abs(x));
  const kz = Math.max(ss(40, 52, z), ss(-80, -92, z));
  return base * Math.max(kx, kz);
}

// Zones où l'on ne place pas d'arbres
function reserved(x, z) {
  if (Math.abs(x) < 17 && z > -84 && z < 52) return true;
  if (x > 9 && x < 31 && z > -35 && z < -15) return true;             // taverne
  if (Math.hypot(x - TENT.x, z - TENT.z) < 7) return true;
  if (Math.hypot(x - CLEARING.x, z - CLEARING.z) < 17) return true;
  return false;
}

// Tronc, racines, branches, feuillage et lierre d'un arbre
function addTree(B, x, z, s, r) {
  const y = groundHeight(x, z);
  const T = B.with(x, y, z);
  const h = (10 + r() * 5) * s;
  T.cyl(0.42 * s, 0.85 * s, h, 9, 0, h / 2, 0, 'bark');
  const roots = 4 + Math.floor(r() * 2);
  for (let i = 0; i < roots; i++) {
    const a = (i / roots) * Math.PI * 2 + r() * 0.6;
    const L = (1.8 + r()) * s;
    T.bar(Math.cos(a) * 0.5 * s, 0.25, Math.sin(a) * 0.5 * s, Math.cos(a) * L, 0.02, Math.sin(a) * L, 0.34 * s, 'bark', 0.32 * s);
  }
  const limbs = 3;
  const tops = [];
  for (let i = 0; i < limbs; i++) {
    const a = r() * Math.PI * 2;
    const bx = Math.cos(a) * (3 + r() * 2) * s, bz = Math.sin(a) * (3 + r() * 2) * s, by = h + (1 + r() * 2) * s;
    T.bar(0, h * 0.72, 0, bx, by, bz, 0.42 * s, 'bark');
    tops.push([bx, by, bz]);
  }
  // Feuillage : amas de sphères sombres au sommet et sur les branches
  const clusters = [[0, h + 2.2 * s, 0, 3.6]].concat(tops.map(([bx, by, bz]) => [bx, by + 0.6, bz, 2.7]));
  for (const [cx, cy, cz, rad] of clusters) {
    T.sph(rad * s, cx, cy, cz, 'leaf', 1, 0.7, 1, 10, 7);
    T.sph(rad * 0.78 * s, cx + 0.4, cy - 0.5, cz - 0.3, 'leafDark', 1, 0.65, 1, 8, 6);
  }
  // Lierre pendant sous les branches
  const hang = 3 + Math.floor(r() * 3);
  for (let i = 0; i < hang; i++) {
    const a = r() * Math.PI * 2, d = (3 + r() * 2.5) * s;
    const w = 0.9 + r() * 0.8, hh = (2.5 + r() * 3) * s;
    const px = Math.cos(a) * d, pz = Math.sin(a) * d, py = h + 1.4 * s;
    const g = new THREE.PlaneGeometry(w, hh).translate(0, -hh / 2, 0);
    g.applyMatrix4(xf(px, py, pz, 0, -a + Math.PI / 2 + (r() - 0.5) * 0.6, 0));
    B.add(g, 'ivy');
  }
  return { x, z, r: 0.9 * s + 0.4 };
}

export function buildForest(scene, ctx) {
  const r = rng(20240611);
  const B = new Builder('forest');
  const obstacles = [];

  // 1. Arbres périphériques (ligne de fond et sous-bois)
  for (let i = 0; i < 260 && obstacles.length < 130; i++) {
    const x = (r() * 2 - 1) * 74, z = -84 + r() * 124;
    if (reserved(x, z)) continue;
    if (Math.abs(x) > 70 || z < -78 || z > BARRIER_Z) continue;
    obstacles.push(addTree(B, x, z, 0.8 + r() * 0.7, r));
  }

  // 2. Voûte au-dessus de l'allée : grands amas de feuillage, sans obstacle au sol
  for (let z = -54; z <= 40; z += 9) {
    for (const sx of [-1, 1]) {
      const T = B.with(sx * (9 + r() * 3), 0, z + r() * 3);
      T.sph(4.4, 0, 14 + r() * 3, 0, 'leaf', 1, 0.5, 1, 12, 8);
      T.sph(3.4, 1.2, 15.6, 0.6, 'leafDark', 1, 0.45, 1, 10, 6);
    }
  }

  // 3. Champignons luminescents au pied des arbres et le long des bords de l'allée
  for (let i = 0; i < 60; i++) {
    const side = r() < 0.5 ? -1 : 1;
    const x = side * (ALLEY.halfW + 0.7 + r() * 11), z = -50 + r() * 88;
    if (Math.hypot(x - TENT.x, z - TENT.z) < 4) continue;
    const y = groundHeight(x, z), s = 0.5 + r() * 0.6;
    const M = B.with(x, y, z);
    M.cyl(0.07 * s, 0.1 * s, 0.4 * s, 6, 0, 0.2 * s, 0, 'mushroom');
    M.sph(0.22 * s, 0, 0.42 * s, 0, 'mushroomCap', 1, 0.55, 1, 8, 5);
  }

  B.build(scene);

  // Sol : maillage vallonné, couleurs par bruit (mousse, terre, feuilles humides)
  const g = new THREE.PlaneGeometry(200, 200, 140, 140).rotateX(-Math.PI / 2);
  const pos = g.attributes.position, col = new Float32Array(pos.count * 3);
  const c1 = new THREE.Color('#2e3a22'), c2 = new THREE.Color('#3a2f22'), c3 = new THREE.Color('#1f2a24'), c4 = new THREE.Color('#4a4a3a');
  const tmp = new THREE.Color();
  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i), z = pos.getZ(i);
    const y = groundHeight(x, z);
    pos.setY(i, y);
    const m = 0.5 + 0.5 * N.n2(x * 0.05 + 11, z * 0.05 - 4);
    tmp.copy(c1).lerp(c2, Math.max(0, N.n2(x * 0.13, z * 0.13 + 7)) * 0.8).lerp(c3, m * 0.5);
    if (Math.abs(x) < 12) tmp.lerp(c4, 0.25);            // allée plus claire, terre battue
    col[i * 3] = tmp.r; col[i * 3 + 1] = tmp.g; col[i * 3 + 2] = tmp.b;
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.computeVertexNormals();
  const dirt = proceduralTexture('dirt');
  const uv = g.attributes.uv;
  for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * 60, uv.getY(i) * 60);
  const ground = new THREE.Mesh(g, new THREE.MeshStandardMaterial({
    vertexColors: true, map: dirt.map, normalMap: dirt.normalMap, roughness: 0.92,
  }));
  ground.receiveShadow = true;
  ground.name = 'ground';
  scene.add(ground);

  // Pavés mouillés de l'allée et disque de la clairière
  const P = new Builder('paths');
  P.add(new THREE.PlaneGeometry(9.2, 102).rotateX(-Math.PI / 2).translate(0, 0.035, -4.0), 'cobbleWet');
  P.add(new THREE.CircleGeometry(CLEARING.r, 40).rotateX(-Math.PI / 2).translate(CLEARING.x, 0.04, CLEARING.z), 'dirt');
  P.build(scene);

  // Brume basse : sprites doux qui flottent au ras du sol
  const glow = glowTexture();
  const mist = [];
  for (let i = 0; i < 26; i++) {
    const m = new THREE.SpriteMaterial({ map: glow, color: '#7f9a92', transparent: true, opacity: 0.1, depthWrite: false });
    const sp = new THREE.Sprite(m);
    sp.position.set((r() * 2 - 1) * 50, 1.2 + r() * 1.5, -70 + r() * 110);
    sp.scale.setScalar(16 + r() * 10);
    scene.add(sp);
    mist.push({ sp, base: sp.position.x, ph: r() * 6.28 });
  }

  // Lucioles : petits points lumineux qui dérivent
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

  // Pluie : traits fins autour de la caméra
  const RN = 1400;
  const rPos = new Float32Array(RN * 6);
  const rSeed = new Float32Array(RN * 3);
  for (let i = 0; i < RN; i++) {
    rSeed[i * 3] = (r() * 2 - 1) * 35; rSeed[i * 3 + 1] = r() * 30; rSeed[i * 3 + 2] = (r() * 2 - 1) * 35;
  }
  const rGeo = new THREE.BufferGeometry();
  rGeo.setAttribute('position', new THREE.BufferAttribute(rPos, 3));
  const rain = new THREE.LineSegments(rGeo, new THREE.LineBasicMaterial({
    color: '#aebfc4', transparent: true, opacity: 0.22, depthWrite: false,
  }));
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
    for (const m of mist) m.sp.position.x = m.base + Math.sin(t * 0.05 + m.ph) * 4;
  });

  return { group: ground, obstacles, heightAt: groundHeight };
}
