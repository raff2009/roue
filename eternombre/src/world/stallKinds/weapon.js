// Brakkar — La Forge de Brakkar (armes et améliorations). Enclume, foyer et soufflet sur le comptoir, râtelier d'armes
// au fond, seau d'épées plantées (instances), boucliers peints, lingots empilés au sol, meule qui tourne.
// Renvoie la gerbe d'étincelles (appelée à chaque amélioration) ; des étincelles partent aussi à chaque coup de marteau.
import * as THREE from 'three';
import { Builder } from '../../engine/geom.js';
import { SH } from '../stallShapes.js';
import { rnd, pick, steam, sparkBurst } from '../stallKit.js';

const TINTS = ['#d0d6de', '#b8c0ca', '#c9b8a0', '#a8b0bc', '#dfe4ea'];

export function dress(S, ctx, r) {
  // 1. Râtelier du fond : épée, haches, dague, masse
  S.box(3.0, 0.08, 0.08, 0, 2.2, -0.9, 'woodDark');
  [-1.2, -0.6, 0, 0.6, 1.2].forEach((x, k) => {
    if (k === 2) {
      S.box(0.06, 0.95, 0.018, x, 1.85, -0.85, 'steel');
      S.box(0.2, 0.04, 0.04, x, 1.37, -0.85, 'iron');
      S.box(0.04, 0.2, 0.04, x, 1.25, -0.85, 'leather');
      S.sph(0.035, x, 1.14, -0.85, 'iron');
    } else if (k === 1 || k === 3) {
      S.cyl(0.02, 0.022, 0.9, 6, x, 1.8, -0.85, 'woodDark');
      S.box(0.26, 0.2, 0.03, x + (k === 1 ? 0.08 : -0.08), 2.2, -0.85, 'iron', 0, 0, 0.3);
    } else if (k === 0) {
      S.box(0.04, 0.42, 0.012, x, 1.95, -0.85, 'steel');
      S.box(0.12, 0.03, 0.03, x, 1.73, -0.85, 'bronze');
    } else {
      S.cyl(0.02, 0.02, 0.6, 6, x, 1.8, -0.85, 'woodDark');
      S.sph(0.09, x, 2.15, -0.85, 'iron');
    }
  });

  // 2. Boucliers peints accrochés au mur
  for (const [x, y] of [[-0.45, 1.35], [0.45, 1.35]]) {
    S.cyl(0.36, 0.36, 0.05, 14, x, y, -0.82, 'redCloth', Math.PI / 2, 0, 0);
    S.box(0.08, 0.5, 0.02, x, y, -0.78, 'gold');
    S.box(0.36, 0.08, 0.02, x, y, -0.78, 'gold');
    S.sph(0.07, x, y, -0.76, 'bronze');
  }

  // 3. Seau d'épées plantées (instances) : lames teintées, pommeaux hors du seau
  S.cyl(0.2, 0.18, 0.5, 10, -1.25, 0.25, -0.45, 'woodDark');
  for (let k = 0; k < 9; k++) {
    S.inst('blade', SH.blade, 'blade', -1.25 + rnd(r, -0.12, 0.12), 0.85, -0.45 + rnd(r, -0.12, 0.12),
      rnd(r, -0.08, 0.08), 0, rnd(r, -0.08, 0.08), 1, pick(r, TINTS));
  }

  // 4. Bouclier bleu appuyé au fond ; lance contre le mur droit
  S.cyl(0.36, 0.36, 0.05, 14, -0.15, 0.42, -0.95, 'blueCloth', Math.PI / 2 - 0.12, 0, 0);
  S.sph(0.07, -0.15, 0.42, -0.9, 'bronze');
  S.box(0.08, 0.5, 0.02, -0.15, 0.42, -0.9, 'gold');
  S.cyl(0.018, 0.018, 2.4, 5, 1.52, 1.2, -0.95, 'woodDark', 0, 0, -0.04);
  S.cone(0.04, 0.22, 4, 1.46, 2.5, -0.95, 'steel', 0, 0, -0.04);

  // 5. Enclume sur son billot, corne vers la gauche
  S.box(0.5, 0.2, 0.3, -1.15, 1.14, 0.75, 'iron');
  S.box(0.36, 0.14, 0.2, -1.15, 1.31, 0.75, 'iron');
  S.cone(0.09, 0.34, 6, -0.85, 1.25, 0.75, 'iron', 0, 0, Math.PI / 2);
  S.box(0.4, 0.18, 0.28, -1.15, 0.9, 0.75, 'woodDark');

  // 6. Foyer, braises et soufflet au centre du comptoir
  S.box(0.5, 0.22, 0.44, -0.25, 1.15, 0.8, 'stoneDark');
  S.box(0.42, 0.04, 0.34, -0.25, 1.27, 0.8, 'ember');
  S.box(0.32, 0.26, 0.12, 0.2, 1.17, 0.5, 'leather');
  S.cyl(0.04, 0.05, 0.22, 6, 0.2, 1.33, 0.66, 'iron', Math.PI / 3);

  // 7. Seau d'eau qui fume, à droite du foyer
  S.cyl(0.2, 0.18, 0.36, 8, 0.75, 1.22, 0.92, 'woodDark');
  S.cyl(0.18, 0.18, 0.02, 8, 0.75, 1.41, 0.92, 'water');

  // 8. Lingots de fer en pile au sol ; lames non finies sur le comptoir de droite
  for (const [y, xs, z] of [[0.03, [-0.55, -0.37, -0.19], -0.42], [0.09, [-0.46, -0.28], -0.3], [0.15, [-0.37], -0.36]]) {
    for (const x of xs) S.inst('ingot', SH.ingot, 'iron', x, y, z, 0, rnd(r, -0.15, 0.15), 0);
  }
  S.inst('blade', SH.blade, 'bladeDark', 1.2, 1.058, 0.8, 0, rnd(r, -0.2, 0.2), Math.PI / 2);
  S.inst('blade', SH.blade, 'bladeDark', 1.18, 1.06, 1.02, 0, rnd(r, -0.2, 0.2), Math.PI / 2);

  // 9. Meule : la roue tourne sur son axe, entre deux montants
  S.box(0.06, 1.3, 0.06, 0.8, 0.65, -0.45, 'woodDark');
  S.box(0.06, 1.3, 0.06, 1.6, 0.65, -0.45, 'woodDark');
  S.box(0.86, 0.05, 0.1, 1.2, 1.3, -0.45, 'woodDark');
  const wheel = new THREE.Group();
  wheel.position.set(1.2, 0.95, -0.45);
  ctx.grp.add(wheel);
  const wb = new Builder('wheel');
  wb.cyl(0.28, 0.28, 0.07, 16, 0, 0, 0, 'stoneDark', Math.PI / 2, 0, 0);
  wb.cyl(0.05, 0.05, 0.1, 6, 0, 0, 0, 'iron', Math.PI / 2, 0, 0);
  wb.build(wheel);
  ctx.anims.push((t) => { wheel.rotation.z = t * 2.6; });

  // 10. Forge : foyer qui brûle, vapeur de l'eau, étincelles à chaque coup de marteau
  const strike = sparkBurst(ctx, -1.15, 1.42, 0.75, 14, '#ffc070');
  let lastHit = -9;
  ctx.anims.push((t) => { if (t - lastHit > 1.8) { lastHit = t; strike(); } });
  ctx.flame(-0.25, 1.5, 0.8, { size: 1.2, color: '#ff7a2a', intensity: 1.1, range: 9 });
  steam(ctx, 0.75, 1.45, 0.92, '#d8d8d8', 3, 0.9);
  return { strike };
}
