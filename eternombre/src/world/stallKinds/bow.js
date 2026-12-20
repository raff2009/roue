// Sylva — L'Arc de Sylva (arcs et flèches). Arcs accrochés au mur du fond (cordes tendues), carquois pleins de flèches
// (instances) sur le comptoir, cible de paille percée de flèches, bottes de foin et flèches au sol, fougère en pot de
// cuivre entourée de plumes, guirlande de feuilles sous une tringle.
import * as THREE from 'three';
import { SH } from '../stallShapes.js';
import { rnd } from '../stallKit.js';

// Arc : arc de cercle dans le plan de la façade (ventre vers +x), corde reliant les deux pointes
function bow(S, x, y, z) {
  const g = new THREE.TorusGeometry(0.6, 0.018, 6, 16, 1.9);
  g.rotateZ(-0.95);                       // ventre centré sur +x
  g.translate(x, y, z);
  S.add(g, 'wood');
  S.bar(x + 0.35, y + 0.49, z, x + 0.35, y - 0.49, z, 0.006, 'rope');
}

export function dress(S, ctx, r) {
  // 1. Arcs accrochés au mur du fond, à hauteurs variées
  bow(S, -1.3, 1.9, -1.04);
  bow(S, -0.7, 2.1, -1.04);
  bow(S, -0.1, 1.75, -1.04);
  bow(S, 0.5, 2.0, -1.04);

  // 2. Carquois sur le comptoir : flèches en instances, pointes et plumes dépassant
  for (const [x, z, tilt] of [[-1.05, 0.8, 0.06], [-0.6, 0.95, -0.05], [-0.2, 0.75, 0.05]]) {
    S.cyl(0.09, 0.1, 0.6, 8, x, 1.34, z, 'leather', tilt, 0, 0);
    for (let k = 0; k < 6; k++) {
      const ax = x + rnd(r, -0.04, 0.04), az = z + rnd(r, -0.04, 0.04);
      S.inst('arrow', SH.arrow, 'wood', ax, 1.6, az, rnd(r, -0.05, 0.05), 0, rnd(r, -0.05, 0.05));
      S.inst('feather', SH.feather, 'feather', ax, 1.94, az, 0, r() * 6.28, 0);
    }
  }

  // 3. Plumes semées sur le comptoir ; fougère en pot de cuivre
  for (let k = 0; k < 8; k++) S.inst('feather', SH.feather, 'feather', rnd(r, 0.3, 0.95), 1.045, rnd(r, 0.6, 1.1), 0, r() * 6.28, 0);
  S.lathe([[0.1, 0], [0.14, 0.12], [0.13, 0.2]], 10, 1.2, 1.04, 0.9, 'copper');
  S.sph(0.12, 1.2, 1.3, 0.9, 'leaf', 1, 0.7, 1, 8, 6);
  S.sph(0.1, 1.1, 1.25, 0.82, 'leafDark', 1, 0.7, 1, 8, 6);
  S.sph(0.1, 1.3, 1.24, 0.97, 'leafDark', 1, 0.7, 1, 8, 6);

  // 4. Bottes de foin au sol, à gauche (deux étages)
  S.box(0.8, 0.45, 0.5, -1.2, 0.225, -0.45, 'hay');
  S.box(0.78, 0.45, 0.5, -1.22, 0.675, -0.42, 'hay', 0, 0.1, 0);

  // 5. Flèches couchées au sol, à droite (deux rangs)
  for (let k = 0; k < 6; k++) S.inst('arrow', SH.arrow, 'wood', 1.2, k < 3 ? 0.02 : 0.045, -0.5 + (k % 3) * 0.025, 0, 0, Math.PI / 2);

  // 6. Cible de paille sur le mur du fond, à droite, flèches plantées (instances)
  const TX = 1.15, TY = 0.9, TZ = -1.05;
  S.cyl(0.42, 0.42, 0.06, 16, TX, TY, TZ, 'hay', Math.PI / 2, 0, 0);
  S.cyl(0.3, 0.3, 0.07, 16, TX, TY, TZ + 0.005, 'redCloth', Math.PI / 2, 0, 0);
  S.cyl(0.16, 0.16, 0.08, 16, TX, TY, TZ + 0.01, 'blueCloth', Math.PI / 2, 0, 0);
  S.cyl(0.05, 0.05, 0.09, 10, TX, TY, TZ + 0.012, 'gold', Math.PI / 2, 0, 0);
  for (let k = 0; k < 3; k++) {
    S.inst('arrow', SH.arrow, 'wood', TX + rnd(r, -0.2, 0.2), TY + rnd(r, -0.2, 0.2), TZ + 0.355, Math.PI / 2, 0, rnd(r, -0.3, 0.3));
  }

  // 7. Guirlande de feuilles sous une tringle fixée au mur (les feuilles pendent)
  S.bar(-1.5, 2.8, -1.04, 1.5, 2.8, -1.04, 0.012, 'rope');
  const leafGeo = () => new THREE.SphereGeometry(0.07, 6, 4);
  for (let k = 0; k < 14; k++) S.inst('leaf', leafGeo, 'leaf', -1.4 + k * 0.2, 2.74 - (k % 2) * 0.03, -1.0);

  // 8. Lumière verte et chaude au-dessus des arcs
  ctx.flame(0.2, 2.2, 0.9, { size: 0.7, color: '#c8ffb0', intensity: 0.35, range: 6 });
}
