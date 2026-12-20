// Vashka — L'Étoffe de Vashka (armures et capes). Deux mannequins (plate d'acier, cuir clouté) devant la paroi,
// cotte de mailles en anneaux (instances) sur le mur droit, casques alignés sur l'étagère du haut, cuirs et rouleaux
// sur l'étagère du milieu, plastrons et gantelets sur le comptoir, bottes au sol, fourrures étalées, cape au mur.
import * as THREE from 'three';
import { Builder } from '../../engine/geom.js';
import { SH } from '../stallShapes.js';
import { shelf } from '../stallKit.js';

export function dress(S, ctx, r) {
  // 1. Deux mannequins devant la paroi : plate d'acier à gauche, cuir à droite
  const z = -0.1;
  for (const [x, plate] of [[-0.95, true], [0.5, false]]) {
    const mat = plate ? 'steel' : 'leather';
    S.cyl(0.03, 0.03, 2.5, 6, x, 1.25, z, 'woodDark');
    S.box(0.5, 0.04, 0.04, x, 2.35, z, 'woodDark');
    S.lathe([[0.16, 0], [0.22, 0.25], [0.23, 0.5], [0.2, 0.72], [0.17, 0.84]], 12, x, 0.95, z, mat);
    S.cyl(0.2, 0.2, 0.05, 12, x, 0.98, z, 'bronze');
    S.sph(0.085, x - 0.26, 1.72, z, mat);
    S.sph(0.085, x + 0.26, 1.72, z, mat);
    S.cyl(0.05, 0.05, 0.12, 8, x, 1.82, z, 'bone');
    S.sph(0.135, x, 1.98, z, plate ? 'iron' : 'leatherDark', 1, 1.05, 1.05, 10, 8);
    S.box(0.16, 0.03, 0.03, x, 1.95, z + 0.13, 'black');
  }

  // 2. Cotte de mailles pendue au mur droit, sous une tringle fixée au mur (anneaux en instances, rangées décalées)
  S.bar(1.0, 2.2, -1.04, 1.44, 2.2, -1.04, 0.02, 'rope');
  for (let j = 0; j < 9; j++) for (let i = 0; i < 5; i++) {
    S.inst('ring', SH.chainRing, 'steel', 1.02 + i * 0.1 + (j % 2) * 0.05, 1.45 + j * 0.085, -1.0);
  }

  // 3. Étagère du haut : casques alignés
  shelf(S, 2.44, { w: 2.0 });
  for (let k = 0; k < 4; k++) {
    const x = -0.8 + k * 0.36;
    S.sph(0.12, x, 2.58, -0.72, 'iron', 1, 0.9, 1.05, 10, 8);
    S.box(0.14, 0.03, 0.03, x, 2.56, -0.6, 'black');
    S.cyl(0.13, 0.13, 0.02, 10, x, 2.47, -0.72, 'steel');
  }

  // 4. Étagère du milieu : cuirs pliés et rouleaux de tissu
  shelf(S, 1.92, { w: 2.0 });
  S.box(0.5, 0.1, 0.3, -0.75, 1.995, -0.7, 'leather');
  S.box(0.46, 0.09, 0.28, -0.75, 2.085, -0.7, 'leatherDark');
  S.cyl(0.07, 0.07, 0.6, 8, 0.35, 2.015, -0.8, 'redCloth', 0, 0, Math.PI / 2);
  S.cyl(0.07, 0.07, 0.5, 8, 0.45, 2.015, -0.62, 'violetCloth', 0, 0, Math.PI / 2);

  // 5. Comptoir : plastron, épaulières, gantelets, jambières
  S.lathe([[0.15, 0], [0.22, 0.2], [0.18, 0.34], [0.09, 0.4]], 12, -0.2, 1.04, 0.6, 'steel');
  S.sph(0.16, 0.45, 1.17, 0.6, 'steel', 1, 0.8, 1, 10, 6);
  S.sph(0.16, 0.8, 1.17, 0.6, 'iron', 1, 0.8, 1, 10, 6);
  S.box(0.2, 0.1, 0.16, -0.6, 1.1, 0.8, 'leather');
  S.box(0.2, 0.1, 0.16, -0.36, 1.1, 0.8, 'leather');
  S.box(0.16, 0.2, 0.1, 1.2, 1.14, 0.5, 'leather');
  S.cyl(0.07, 0.08, 0.4, 8, 0.65, 1.12, 0.92, 'steel', 0, 0, Math.PI / 2);
  S.cyl(0.07, 0.08, 0.4, 8, 0.65, 1.12, 1.1, 'iron', 0, 0, Math.PI / 2);

  // 6. Bottes alignées au sol, devant le mur, derrière le comptoir
  for (let k = 0; k < 6; k++) {
    const x = -1.3 + k * 0.27;
    S.box(0.14, 0.3, 0.2, x, 0.15, 0.25, 'leather');
    S.box(0.14, 0.06, 0.26, x, 0.03, 0.31, 'leatherDark');
  }

  // 7. Fourrures étalées au sol
  S.box(0.5, 0.02, 0.4, -1.25, 0.012, -0.45, 'sack', 0, 0.3, 0);
  S.box(0.42, 0.02, 0.36, 1.2, 0.012, -0.55, 'sack', 0, -0.2, 0);

  // 8. Une cape rouge au mur, suspendue à une tringle fixée au mur, qui flotte (animée)
  S.bar(-1.5, 2.5, -1.05, -1.04, 2.5, -1.05, 0.02, 'woodDark');
  const piv = new THREE.Group();
  piv.position.set(-1.27, 2.5, -1.05);
  ctx.grp.add(piv);
  const cape = new Builder('cape');
  cape.box(0.5, 1.2, 0.02, 0, -0.6, 0, 'redCloth');
  cape.build(piv);
  ctx.anims.push((t) => { piv.rotation.x = 0.08 + Math.sin(t * 1.4) * 0.06; piv.rotation.z = Math.sin(t * 0.9) * 0.05; });

  // 9. Lumière de la lanterne sur les armures
  ctx.flame(-1.05, 2.0, 0.2, { size: 0.9, color: '#ffc080', intensity: 0.45, range: 7 });
}
