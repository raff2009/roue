// Snik — Le Repaire de Snik (objets rares et cartes). Cartes épinglées au mur du fond, rideau de perles en
// instances, étagère de crânes et de rouleaux, clés clouées, bombes fumigènes en tas, amulettes sur une tringle,
// boîte à musique, fruit rare sous cloche, coffre ouvert qui brille, cage à créature lumineuse, coffre cadenassé au sol.
import * as THREE from 'three';
import { Builder } from '../../engine/geom.js';
import { getMat } from '../../engine/materials.js';
import { SH, GEMC } from '../stallShapes.js';
import { rnd, shelf, hang } from '../stallKit.js';

export function dress(S, ctx, r) {
  // 1. Cartes épinglées au mur du fond (les pointes traversent le parchemin)
  for (const x of [-0.62, 0.25, 1.0]) {
    S.box(0.5, 0.62, 0.012, x, 1.95, -1.06, 'parchment', 0, 0, (r() - 0.5) * 0.08);
    S.inst('pin', SH.pin, 'apple', x - 0.2, 2.2, -1.04);
    S.inst('pin', SH.pin, 'apple', x + 0.2, 1.7, -1.04);
  }

  // 2. Rideau de perles : tringle fixée au mur, quatre cordes de dix perles (instances)
  S.box(0.6, 0.025, 0.025, -1.15, 2.4, -1.055, 'iron');
  for (let k = 0; k < 4; k++) {
    const x = -1.38 + k * 0.12;
    S.cyl(0.004, 0.004, 1.1, 3, x, 1.85, -0.98, 'rope');
    for (let j = 0; j < 10; j++) S.inst('bead', SH.bead, j % 2 ? 'crystal' : 'bronze', x, 2.36 - j * 0.115, -0.98);
  }

  // 3. Étagère de crânes et de rouleaux de cartes
  shelf(S, 1.5, { w: 1.9 });
  for (const x of [-0.55, -0.15]) {
    S.sph(0.13, x, 1.655, -0.79, 'bone', 1, 0.95, 1.1, 10, 8);
    S.sph(0.03, x - 0.05, 1.675, -0.65, 'black');
    S.sph(0.03, x + 0.05, 1.675, -0.65, 'black');
  }
  for (const x of [0.18, 0.48, 0.76]) S.cyl(0.03, 0.03, 0.26, 6, x, 1.555, -0.79, 'parchment', 0, 0, Math.PI / 2);

  // 4. Boîte à musique sur le comptoir, cloche en laiton dessus
  S.box(0.36, 0.22, 0.26, -0.3, 1.15, 0.6, 'woodDark');
  S.cyl(0.07, 0.07, 0.06, 8, -0.3, 1.29, 0.6, 'bronze');

  // 5. Clés clouées au mur du fond, têtes de clous visibles
  for (let k = 0; k < 5; k++) {
    const x = -0.85 + k * 0.13;
    S.box(0.024, 0.11, 0.012, x, 2.6, -1.06, 'iron', 0, 0, (r() - 0.5) * 0.2);
    S.sph(0.012, x, 2.67, -1.05, 'iron');
  }

  // 6. Bombes fumigènes en tas, mèches (instances)
  for (let k = 0; k < 7; k++) {
    const x = -0.92 + (k % 4) * 0.12, z = 0.75 + Math.floor(k / 4) * 0.14;
    S.inst('bomb', SH.bomb, 'black', x, 1.1, z);
    S.cyl(0.004, 0.004, 0.06, 3, x, 1.17, z, 'rope', 0, 0, 0.6);
  }

  // 7. Crochets de crochetage éparpillés sur le comptoir, devant la boîte
  for (let k = 0; k < 5; k++) S.box(0.2, 0.008, 0.02, rnd(r, -0.25, 0.1), 1.044, rnd(r, 0.95, 1.1), 'iron', 0, rnd(r, -0.5, 0.5), 0);

  // 8. Amulettes : anneau d'or et gemme colorée, pendues à une tringle fixée au mur (instances)
  S.bar(0.2, 2.4, -1.055, 1.4, 2.4, -1.055, 0.02, 'woodDark');
  for (let k = 0; k < 4; k++) {
    const x = 0.35 + k * 0.33;
    hang(S, x, 2.4, -1.045, 0.12);
    S.inst('ring', SH.ring, 'gold', x, 2.23, -1.03, 0, 0, 0, 1.8);
    S.inst('gem', SH.gem, 'gemShine', x, 2.23, -1.03, 0, 0, 0, 1.1, GEMC[k % GEMC.length]);
  }

  // 9. Fruit rare sous cloche de verre, sur le comptoir gauche
  S.lathe([[0.001, 0], [0.12, 0], [0.12, 0.02], [0.1, 0.12], [0.04, 0.17]], 12, -1.2, 1.04, 0.85, 'glass');
  S.sph(0.05, -1.2, 1.12, 0.85, 'crystalViolet');

  // 10. Coffre ouvert qui brille sur le comptoir : couvercle levé au fond, or et cristaux
  S.box(0.6, 0.32, 0.4, 0.35, 1.2, 0.6, 'woodDark');
  S.box(0.6, 0.06, 0.04, 0.35, 1.3, 0.8, 'iron');
  S.box(0.6, 0.3, 0.04, 0.35, 1.51, 0.4, 'woodDark');
  S.box(0.56, 0.06, 0.3, 0.35, 1.39, 0.6, 'gold');
  S.sph(0.05, 0.2, 1.45, 0.6, 'crystal', 1, 1, 1, 6, 4);
  S.sph(0.05, 0.5, 1.45, 0.55, 'crystal', 1, 1, 1, 6, 4);
  ctx.flame(0.35, 1.6, 0.6, { size: 0.9, color: '#ffd070', intensity: 0.4, range: 6 });

  // 11. Cage avec une créature lumineuse, sur le comptoir droit (la créature bouge à l'intérieur)
  const cage = new THREE.Group();
  cage.position.set(1.0, 1.04, 0.85);
  ctx.grp.add(cage);
  const cb = new Builder('cage');
  for (let k = 0; k < 8; k++) {
    const a = (k / 8) * Math.PI * 2;
    cb.cyl(0.008, 0.008, 0.42, 4, Math.cos(a) * 0.14, 0.21, Math.sin(a) * 0.14, 'iron');
  }
  cb.cyl(0.15, 0.15, 0.02, 10, 0, 0.01, 0, 'iron');
  cb.cyl(0.15, 0.15, 0.02, 10, 0, 0.42, 0, 'iron');
  cb.build(cage);
  const blob = new THREE.Mesh(new THREE.SphereGeometry(0.06, 10, 8), getMat('crystalViolet'));
  cage.add(blob);
  ctx.anims.push((t) => { blob.position.set(Math.sin(t * 1.3) * 0.05, 0.22 + Math.sin(t * 2.2) * 0.03, Math.cos(t * 0.9) * 0.05); });

  // 12. Coffre cadenassé au sol, à l'arrière droit : bandes de fer et verrou à runes violettes
  S.box(0.6, 0.36, 0.46, 1.0, 0.18, -0.5, 'woodBlack');
  S.box(0.62, 0.05, 0.48, 1.0, 0.385, -0.5, 'woodBlack');
  for (const x of [0.78, 1.0, 1.22]) S.box(0.04, 0.37, 0.03, x, 0.18, -0.255, 'iron');
  S.box(0.1, 0.1, 0.03, 1.0, 0.22, -0.255, 'brass');
  for (const x of [0.93, 1.07]) S.box(0.05, 0.05, 0.01, x, 0.22, -0.232, 'crystalViolet');

  // 13. Sac de butin au sol, à gauche ; lueur violette au-dessus de l'étagère
  S.sph(0.2, -1.3, 0.2, -0.55, 'sack', 1, 1.1, 1, 8, 6);
  ctx.flame(0.0, 1.9, -0.5, { size: 0.8, color: '#b8a0ff', intensity: 0.4, range: 6 });
}
