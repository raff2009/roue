// Le Village de Cendrebois : maisons effondrées ou calcinées, église détruite, cloche au sol, puits,
// charrette renversée, lierre et herbe haute. Repère local : origine au centre du village, y = 0 au sol.
import * as THREE from 'three';
import { Builder, xf } from './geom.js';
import { VILLAGE } from './layout.js';
import { grassGeometry } from './wild.js';
import { rng } from './noise.js';

const W = 7, D = 6.5, T = 0.36, FULL = 6.2;

export function buildVillage(scene, ctx) {
  const B = new Builder('village');
  const F = B.with(VILLAGE.x, VILLAGE.Y, VILLAGE.z);
  const r = rng(777);

  // Place centrale en terre battue
  F.add(new THREE.CircleGeometry(15, 40).applyMatrix4(xf(0, 0.04, 0, -Math.PI / 2, 0, 0)), 'dirt');
  well(F, 0, 0);

  // Maisons : effondrée (ruin), calcinée (burnt), coque (shell)
  const houses = [
    [-30, -24, 0.4, 'ruin'], [22, -30, -0.3, 'burnt'], [-46, -6, -0.9, 'shell'],
    [-6, 32, 0.2, 'ruin'], [-40, 30, -0.9, 'burnt'], [14, 50, 0.7, 'ruin'],
    [-64, -46, 0.3, 'shell'], [58, -52, -0.6, 'ruin'], [-70, 46, 1.4, 'burnt'],
    [50, 24, -1.0, 'shell'], [70, 40, 0.5, 'ruin'], [-92, -18, 0.9, 'burnt'],
  ];
  for (const [u, v, ry, kind] of houses) {
    ruinHouse(F, u, v, ry, kind, r);
    if (r() < 0.7) ivyPatch(F, u, v, ry, 4 + r() * 2, 3 + r() * 2, r);
  }

  // Église détruite au nord
  church(F, 0, -72, r);

  // Charrettes renversées, planches et décombres
  cart(F, -18, -8, 0.4, 0);
  cart(F, 26, 4, 2.2, 0.5);
  for (let k = 0; k < 90; k++) {
    const a = r() * Math.PI * 2, d = 12 + r() * 150;
    const x = Math.cos(a) * d, z = Math.sin(a) * d;
    if (Math.abs(x) < 9 && Math.abs(z) < 9) continue;
    if (r() < 0.6) {
      F.box(0.14, 0.12, 1.2 + r() * 1.6, x, 0.06, z, r() < 0.5 ? 'woodBlack' : 'wood', 0, r() * 6, (r() - 0.5) * 0.1);
    } else {
      const s = 0.3 + r() * 0.7;
      F.box(s, s * 0.6, s * 0.8, x, s * 0.3, z, 'rockDark', r() * 0.6, r() * 6, r() * 0.4);
    }
  }
  // Cendres au sol (taches sombres)
  for (let k = 0; k < 26; k++) {
    const a = r() * Math.PI * 2, d = 20 + r() * 110;
    F.box(4 + r() * 6, 0.03, 4 + r() * 6, Math.cos(a) * d, 0.02, Math.sin(a) * d, 'ash', 0, r() * 3, 0);
  }

  // Herbe haute, touffes croisées
  const grass = grassGeometry();
  for (let k = 0; k < 1500; k++) {
    const a = r() * Math.PI * 2, d = Math.sqrt(r()) * 200;
    const x = Math.cos(a) * d, z = Math.sin(a) * d;
    const s = 0.7 + r() * 1.0;
    F.add(grass.clone().applyMatrix4(xf(x, 0, z, 0, r() * 6.28, 0, s, s * (0.8 + r() * 0.5), s)), 'grass');
  }

  B.build(scene);

  // Un seul foyer éteint : braises et lumière faible sous les décombres de l'église
  const e = new THREE.Vector3(-4, 0.6, -58).applyMatrix4(F.m);
  ctx.lights.flame(scene, e.x, e.y, e.z, { size: 2.0, color: '#ff5a1a', light: true, intensity: 0.6, range: 9 });
  return scene;
}

// Puits en pierre avec potence brisée et seau
function well(F, x, z) {
  const P = F.with(x, 0, z);
  P.cyl(2.2, 2.4, 1.6, 18, 0, 0.8, 0, 'stone');
  P.cyl(1.8, 1.8, 0.1, 16, 0, 1.4, 0, 'water');
  for (const sx of [-1.8, 1.8]) P.box(0.22, 3.4, 0.22, sx, 2.4, 0, 'woodBlack');
  P.box(4.0, 0.26, 0.4, 0, 4.2, 0, 'woodBlack', 0, 0, 0.12);                  // traverse brisée
  P.cyl(0.32, 0.24, 0.5, 8, 1.2, 1.8, 0.6, 'woodDark');                       // seau
  P.cyl(0.04, 0.04, 2.4, 4, 0.6, 3.2, 0.4, 'rope', 0, 0, -0.5);             // corde
  P.box(2.6, 0.9, 1.2, -0.3, 0.45, 2.8, 'rockDark', 0.1, 0.3, 0.1);           // pierres tombées
}

// Maison en ruine. Origine : centre du sol, façade vers +z (local).
function ruinHouse(F, cx, cz, ry, kind, r) {
  const P = F.with(cx, 0, cz, ry);
  const wall = kind === 'burnt' ? 'plasterStain' : 'plasterGrey';
  const frame = kind === 'burnt' ? 'woodBlack' : 'woodDark';
  const hfun = () => (kind === 'burnt' ? FULL * (0.5 + r() * 0.5) : kind === 'shell' ? FULL : 0.8 + r() * (FULL - 1.5));

  // Mur du fond : trois pans, hauteurs variables
  for (let k = 0; k < 3; k++) {
    const h = hfun() * (k === 1 ? 0.8 : 1);
    if (h > 0.6) P.box(W / 3 - 0.02, h, T, -W / 3 + k * (W / 3), h / 2, -D / 2, wall);
  }
  // Pignons latéraux (deux pans chacun)
  for (const sx of [-1, 1]) {
    for (let k = 0; k < 2; k++) {
      const h = hfun() * (k ? 0.9 : 1);
      if (h > 0.5 && r() < 0.85) P.box(T, h, D / 2 - 0.05, sx * W / 2, h / 2, -D / 4 + k * D / 2 - 0.02, wall);
    }
  }
  // Façade : seulement un morceau, le reste est tombé
  if (kind !== 'burnt') P.box(1.8, hfun() * 0.7 + 0.4, T, -W / 2 + 0.9, 1.1, D / 2, wall);
  if (r() < 0.5) P.box(1.3, 1.1, T, W / 2 - 0.8, 0.55, D / 2, wall);

  // Poutres calcinées du toit, restes de chevrons
  if (kind !== 'burnt') {
    for (let k = 0; k < 3; k++) {
      const tilt = (r() - 0.5) * 0.9;
      P.box(W * 0.95, 0.2, 0.22, 0, 4.6 + r() * 1.6, -D / 2 + 0.3 + k * 1.8, frame, tilt, 0, 0);
    }
  }
  P.box(W * 0.9, 0.18, D * 0.7, 0, 0.15, 0, 'woodBlack', 0.08, 0.2, 0.05);     // plancher calciné
  // Toit effondré au sol (kind === 'burnt')
  if (kind === 'burnt') {
    for (let k = 0; k < 4; k++) P.box(2.6 + r(), 0.16, 1.3 + r(), (r() - 0.5) * 6, 0.22, (r() - 0.5) * 5, 'roofBurnt', (r() - 0.5) * 0.2, r() * 6, (r() - 0.5) * 0.9);
  }
  // Cheminée qui tient encore debout
  P.box(0.9, 3.6 + r(), 0.9, W * 0.3, 2.2, -D * 0.25, 'brick', 0, 0, (r() - 0.5) * 0.1);
  // Poteaux calcinés du colombage
  for (const sx of [-W / 2 + 0.1, W / 2 - 0.1]) P.box(0.2, FULL * 0.9, 0.2, sx, FULL * 0.45, D / 2 - 0.05, frame);
  // Décombres
  for (let k = 0; k < 4; k++) P.box(0.7 + r(), 0.4 + r() * 0.4, 0.6 + r() * 0.5, (r() - 0.5) * 9, 0.25, (r() - 0.5) * 8, 'stoneDark', r(), r() * 6, r() * 0.4);
}

// Lierre sur un mur (plan à découpe alpha, décalé vers l'extérieur)
function ivyPatch(F, cx, cz, ry, w, h, r) {
  const P = F.with(cx, 0, cz, ry + (r() < 0.5 ? 0 : Math.PI));
  const x = (r() - 0.5) * 4.5;
  P.add(new THREE.PlaneGeometry(w, h).translate(x, h / 2 + 0.1, D / 2 + 0.25), 'ivy');
}

// Église : nef ruinée, façade avec porte et rosace, tour brisée, cloche au sol
function church(F, cx, cz, r) {
  const P = F.with(cx, 0, cz);
  const L = 30, Wd = 12;
  const zN = -L / 2, zS = L / 2;
  // Murs latéraux, percés de fenêtres en ogive (trous)
  for (const sx of [-1, 1]) {
    const segs = sx < 0 ? [[-zS, -zN * 0.2, 9.5], [-zN * 0.2 + 3, zS - 4, 7.2]] : [[-zS, 0, 6.2], [4, zS - 9, 4.2]];
    for (const [a, b, h] of segs) {
      const len = b - a;
      if (len <= 0) continue;
      P.box(0.8, h, len, sx * Wd / 2, h / 2, (a + b) / 2, 'stoneDark');
      for (let k = 0; k < 3; k++) if (sx < 0) P.box(0.7, 3.4, 0.95, sx * Wd / 2 + 0.05, 5.4 + (k % 2) * 0.4, a + len * (k + 0.5) / 3, 'stone');
    }
  }
  // Façade sud (entrée) avec porte et rosace
  const zf = zS;
  const doorW = 2.8, doorH = 5.5;
  P.with(0, 0, zf).extrude([[-Wd / 2, 0], [Wd / 2, 0], [Wd / 2, 9], [0, 13.5], [-Wd / 2, 9]], 0.8, 'stoneDark', {
    holes: [
      [[-doorW / 2, 0], [doorW / 2, 0], [doorW / 2, doorH], [0, doorH + 1.8], [-doorW / 2, doorH]],
    ],
  });
  // Mur du fond (chevet) partiellement effondré
  P.box(Wd, 5, 0.8, 0, 2.5, zN, 'stoneDark');
  P.box(3, 4.2, 0.8, -3.4, 3.1, zN, 'stone');
  // Tour brisée au coin nord-ouest
  P.box(6, 14, 6, -Wd / 2 - 0.4, 7, zN + 1, 'stoneDark');
  P.box(5.4, 1.3, 2.1, -Wd / 2 - 0.4, 14.6, zN + 2.6, 'stone', 0, 0.2, 0.08);
  P.box(2.4, 1.6, 2.4, -Wd / 2 + 1.0, 14.8, zN + 0.3, 'stone', 0.2, 0.7, -0.1);
  // Charpente effondrée et chevrons à terre
  for (let k = 0; k < 6; k++) P.box(0.25, 0.25, 6 + r() * 6, (r() - 0.5) * 9, 0.3 + r() * 0.8, zN + 4 + k * 4, 'woodBlack', 0, (r() - 0.5) * 0.6, (r() - 0.5) * 0.9);
  // Autel brisé
  P.box(3.0, 0.9, 1.4, 0, 0.45, zN + 3, 'stoneLight');
  P.box(1.2, 0.6, 1.0, 0.4, 1.15, zN + 3, 'stoneLight', 0, 0.3, 0.05);
  // Cloche tombée devant l'entrée, sur le côté
  const bell = [[0.02, 1.3], [0.2, 1.25], [0.32, 1.0], [0.5, 0.45], [0.66, 0.0]];
  P.lathe(bell, 16, 4.0, 0.6, zS + 4.2, 'bronze', Math.PI / 2 - 0.2, 0.4, 0);
  P.box(2.4, 0.18, 0.18, 3.2, 0.25, zS + 2.6, 'woodBlack', 0.2, 0.4, 0.5);     // potence de la cloche
  P.box(0.22, 1.1, 0.22, 2.2, 0.6, zS + 3.2, 'woodBlack');
  // Tombes renversées dans la nef
  for (let k = 0; k < 4; k++) P.box(1.0, 0.25, 0.4, (r() - 0.5) * 6, 0.15, zN + 10 + k * 4.5, 'tomb', 0, (r() - 0.5) * 0.6, 0.3);
}

// Charrette : caisse, roues, brancards (renversée si tilt > 0)
function cart(F, x, z, ry, tilt) {
  const P = F.with(x, 0, z, ry);
  P.box(2.6, 0.7, 1.4, 0, 1.2, 0, 'woodDark', 0, 0, tilt);
  P.box(2.6, 0.5, 0.1, 0, 1.7, 0.7, 'wood', 0, 0, tilt);
  P.box(2.6, 0.5, 0.1, 0, 1.7, -0.7, 'wood', 0, 0, tilt);
  for (const sz of [-0.95, 0.95]) P.cyl(0.9, 0.9, 0.16, 14, 0.2, 0.9, sz, 'woodDark', Math.PI / 2, 0, tilt);
  P.box(2.8, 0.12, 0.12, 2.6, 0.9, 0.3, 'woodDark', 0, 0.15, 0.2);
  P.box(2.8, 0.12, 0.12, 2.6, 0.7, -0.3, 'woodDark', 0, -0.12, 0.2);
}

export { FULL };
