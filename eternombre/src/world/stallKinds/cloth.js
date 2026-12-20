// Tissus — étal anonyme : étoffes pendues à une tringle au mur du fond (animées), bobines de fil et rouleaux de toile
// sur le comptoir, tissu plié, caisse et sac de laine au sol. Décor uniquement.
import * as THREE from 'three';
import { Builder } from '../../engine/geom.js';
import { crate } from '../../engine/props.js';

export function dress(S, ctx, r) {
  const cols = ['redCloth', 'blueCloth', 'greenCloth', 'violetCloth', 'cloth'];

  // 1. Tringle au mur du fond, et cinq étoffes qui y pendent (animées)
  S.bar(-1.5, 2.5, -1.05, 1.5, 2.5, -1.05, 0.02, 'woodDark');
  const drapes = [];
  for (let k = 0; k < 5; k++) {
    const piv = new THREE.Group();
    piv.position.set(-1.2 + k * 0.6, 2.5, -1.05);
    ctx.grp.add(piv);
    const b = new Builder('drape');
    b.box(0.55, 1.3, 0.02, 0, -0.65, 0, cols[k % cols.length]);
    b.build(piv);
    drapes.push(piv);
  }
  ctx.anims.push((t) => drapes.forEach((p, k) => { p.rotation.x = 0.05 + Math.sin(t * 1.1 + k * 1.7) * 0.05; }));

  // 2. Comptoir : rouleaux de toile en rang à l'avant, bobines de fil au milieu, tissu plié à droite
  for (let k = 0; k < 4; k++) S.cyl(0.16, 0.16, 0.7, 10, -1.1 + k * 0.7, 1.2, 0.92, cols[(k + 2) % cols.length], 0, 0, Math.PI / 2);
  for (let k = 0; k < 6; k++) S.cyl(0.07, 0.07, 0.12, 8, -1.2 + k * 0.22, 1.1, 0.6, cols[(k + 1) % cols.length]);
  S.box(0.5, 0.06, 0.4, 0.95, 1.07, 0.55, 'violetCloth');
  S.box(0.48, 0.05, 0.38, 0.95, 1.125, 0.55, 'redCloth', 0, 0.1, 0);

  // 3. Caisse pleine au sol à gauche (deux étages), sac de laine à côté
  crate(S, -1.15, 0, -0.35, 0.6, 0.2, 'wood');
  crate(S, -1.15, 0.6, -0.35, 0.4, 0.5, 'woodDark');
  S.sph(0.18, 1.1, 0.19, -0.45, 'sack', 1, 1.1, 1, 8, 6);

  // 4. Lumière de la lanterne
  ctx.flame(0.0, 2.0, 0.2, { size: 0.9, color: '#ffc080', intensity: 0.4, range: 6 });
}
