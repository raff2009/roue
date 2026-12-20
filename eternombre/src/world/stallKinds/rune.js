// Orvel — La Rune d'Orvel (runes et enchantements). Tablettes de pierre gravées de runes lumineuses sous la tringle
// du fond, livres et rouleaux sur deux étagères, orbes de cristal sur leurs socles, cercle de pierres au sol avec un
// cristal, fioles et rouleaux sur le comptoir, et des runes qui tournent au-dessus du comptoir (instances animées).
import * as THREE from 'three';
import { getMat } from '../../engine/materials.js';
import { SH } from '../stallShapes.js';
import { shelf } from '../stallKit.js';

export function dress(S, ctx) {
  // 1. Tablettes de pierre gravées sur le mur du fond, au-dessus de l'étagère du haut ; runes en instances
  for (const x of [-0.95, 0.0, 0.95]) {
    S.box(0.42, 0.44, 0.1, x, 2.22, -1.02, 'stoneDark');
    for (let k = 0; k < 4; k++) {
      S.inst('runeBar', SH.runeBar, k % 2 ? 'crystal' : 'crystalViolet', x - 0.09 + (k % 2) * 0.18, 2.12 + Math.floor(k / 2) * 0.2, -0.966);
    }
  }

  // 2. Étagères : livres, rouleaux à droite, bougies ; deux socles et des orbes en haut
  shelf(S, 1.4);
  shelf(S, 1.92);
  for (let k = 0; k < 4; k++) S.box(0.16, 0.22, 0.24, -1.2 + k * 0.2, 1.535, -0.72, k % 2 ? 'leather' : 'leatherDark');
  for (let k = 0; k < 3; k++) S.cyl(0.035, 0.035, 0.42, 8, 0.2, 1.46, -0.8 + k * 0.08, 'parchment', 0, 0, Math.PI / 2);
  for (let k = 0; k < 3; k++) S.cyl(0.035, 0.035, 0.2, 6, 1.0 + k * 0.12, 1.525, -0.72, 'candle');
  for (const x of [-0.7, 0.2]) {
    S.cyl(0.07, 0.09, 0.12, 8, x, 2.005, -0.72, 'stoneDark');
    S.sph(0.1, x, 2.165, -0.72, 'crystalViolet');
  }
  S.sph(0.08, 0.9, 2.025, -0.72, 'crystal');

  // 3. Comptoir : rouleaux à rubans, orbes sur socles, livres empilés, éclats de cristal
  for (let k = 0; k < 4; k++) {
    const x = -1.3 + k * 0.25, z = 0.7 + (k % 2) * 0.22;
    S.cyl(0.04, 0.04, 0.3, 8, x, 1.08, z, 'parchment', 0, 0, Math.PI / 2);
    S.box(0.02, 0.09, 0.1, x, 1.13, z, 'redCloth');
  }
  S.cyl(0.07, 0.08, 0.1, 8, 0.35, 1.09, 0.85, 'stoneDark');
  S.sph(0.11, 0.35, 1.25, 0.85, 'crystalViolet');
  S.cyl(0.05, 0.06, 0.08, 8, 0.8, 1.08, 0.78, 'stoneDark');
  S.sph(0.09, 0.8, 1.21, 0.78, 'crystal');
  S.box(0.3, 0.05, 0.22, 1.2, 1.065, 1.0, 'leatherDark', 0, 0.1, 0);
  S.box(0.28, 0.05, 0.2, 1.2, 1.115, 1.0, 'leather', 0, -0.15, 0);
  S.box(0.28, 0.04, 0.2, 1.2, 1.16, 1.0, 'parchment', 0, 0.05, 0);
  S.inst('shard', SH.shard, 'ember', -0.25, 1.075, 0.95);
  S.inst('shard', SH.shard, 'crystalWhite', 0.0, 1.075, 0.95);
  S.inst('shard', SH.shard, 'crystal', 0.25, 1.075, 0.95);

  // 4. Cercle de pierres au sol, avec un cristal au centre
  for (let k = 0; k < 7; k++) {
    const a = (k / 7) * Math.PI * 2;
    S.sph(0.14, 0.35 + Math.cos(a) * 0.5, 0.07, -0.45 + Math.sin(a) * 0.5, 'rock', 1, 0.55, 1, 8, 6);
  }
  S.sph(0.1, 0.35, 0.05, -0.45, 'crystalViolet', 1, 0.5, 1, 8, 6);

  // 5. Runes qui tournent au-dessus du comptoir (instances mises à jour à chaque image)
  const N = 6;
  const runeIM = new THREE.InstancedMesh(new THREE.BoxGeometry(0.06, 0.09, 0.01), getMat('crystal'), N);
  runeIM.frustumCulled = false;
  ctx.grp.add(runeIM);
  const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), P = new THREE.Vector3(), E = new THREE.Euler();
  const One = new THREE.Vector3(1, 1, 1);
  ctx.anims.push((t) => {
    for (let k = 0; k < N; k++) {
      const a = t * 0.6 + (k / N) * Math.PI * 2;
      P.set(Math.cos(a) * 0.45, 1.8 + Math.sin(t * 1.3 + k) * 0.06, 0.85 + Math.sin(a) * 0.3);
      E.set(0, a + Math.PI / 2, 0.2 * Math.sin(t + k));
      Q.setFromEuler(E);
      M.compose(P, Q, One);
      runeIM.setMatrixAt(k, M);
    }
    runeIM.instanceMatrix.needsUpdate = true;
  });

  // 6. Lumières : cristal bleu au-dessus du comptoir, bougies chaudes sur l'étagère
  ctx.flame(0.0, 2.1, 0.7, { size: 0.8, color: '#9ad8ff', intensity: 0.5, range: 8 });
  ctx.flame(1.1, 1.3, 0.6, { size: 0.5, color: '#ffd090', intensity: 0.3, range: 5 });
}
