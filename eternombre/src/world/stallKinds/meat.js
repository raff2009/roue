// Gorga — La Boucherie de Gorga (viandes et grillades). Quartiers, côtes et jambons sur crochets, guirlande
// de saucisses, broche qui tourne au-dessus des braises (la graisse goutte), billot et couperet planté,
// viande crue et brochettes, os au sol, mouches qui tournent, tête de sanglier sur sa plaque.
import * as THREE from 'three';
import { Builder } from '../../engine/geom.js';
import { barrel } from '../../engine/props.js';
import { SH } from '../stallShapes.js';
import { rnd, hang, steam } from '../stallKit.js';

export function dress(S, ctx, r) {
  // 1. Poutre de crochets : quartiers, côtes, jambons
  S.bar(-1.4, 2.56, -0.62, 1.4, 2.56, -0.62, 0.03, 'woodDark');
  const cuts = [[-0.95, 'quarter'], [-0.35, 'ribs'], [0.25, 'ham'], [0.85, 'quarter'], [1.3, 'ribs']];
  for (const [x, kind] of cuts) {
    hang(S, x, 2.56, -0.62, 0.12);
    if (kind === 'quarter') {
      S.sph(0.2, x, 2.12, -0.62, 'flesh', 0.9, 1.6, 0.7, 10, 8);
      S.box(0.3, 0.04, 0.22, x, 2.34, -0.62, 'fat');
    } else if (kind === 'ham') {
      S.sph(0.17, x, 2.2, -0.62, 'meat', 1, 1.4, 0.75, 10, 8);
      S.cyl(0.02, 0.02, 0.12, 5, x, 2.0, -0.62, 'bone');
    } else {
      S.box(0.36, 0.5, 0.06, x, 2.1, -0.62, 'flesh');
      for (let k = 0; k < 4; k++) S.cyl(0.012, 0.012, 0.46, 4, x - 0.12 + k * 0.08, 2.1, -0.58, 'bone');
    }
  }

  // 2. Guirlande de saucisses, pendues en rang derrière les quartiers (instances)
  S.bar(-1.35, 2.72, -0.9, 1.35, 2.72, -0.9, 0.012, 'rope');
  for (let k = 0; k < 12; k++) {
    S.inst('sausage', SH.sausage, 'meat', -1.3 + k * 0.245, 2.54, -0.9, 0, 0, 0.05 * (r() - 0.5));
  }

  // 3. Foyer et broche : la broche tourne au-dessus des braises
  S.box(0.7, 0.14, 0.42, 0.25, 1.11, 0.85, 'stoneDark');
  S.box(0.62, 0.04, 0.34, 0.25, 1.2, 0.85, 'ember');
  for (const x of [-0.23, 0.73]) S.box(0.04, 0.3, 0.04, x, 1.37, 0.85, 'iron');
  const spit = new THREE.Group();
  spit.position.set(0.25, 1.5, 0.85);
  ctx.grp.add(spit);
  const spinner = new THREE.Group();
  spit.add(spinner);
  const sb = new Builder('spit');
  sb.cyl(0.018, 0.018, 0.95, 6, 0, 0, 0, 'iron', 0, 0, Math.PI / 2);
  for (const [x, rr] of [[-0.12, 0.13], [0.12, 0.12], [0.36, 0.14]]) sb.sph(rr, x, 0, 0, 'meat', 1.2, 1, 1, 10, 8);
  sb.build(spinner);
  ctx.anims.push((t) => { spinner.rotation.x = t * 1.4; });
  ctx.flame(0.25, 1.3, 0.85, { size: 1.0, color: '#ff8a3a', intensity: 0.9, range: 7 });
  steam(ctx, 0.25, 1.75, 0.85, '#b9a48c', 3, 1.0);

  // 4. Gouttes de graisse qui tombent sur les braises
  const dropG = new THREE.BufferGeometry();
  const dp = new Float32Array(15);
  dropG.setAttribute('position', new THREE.BufferAttribute(dp, 3));
  const drops = new THREE.Points(dropG, new THREE.PointsMaterial({ color: '#e8c060', size: 0.035 }));
  drops.frustumCulled = false;
  ctx.grp.add(drops);
  ctx.anims.push((t) => {
    for (let i = 0; i < 5; i++) {
      const k = (t * 0.9 + i * 0.2) % 1;
      dp[i * 3] = 0.25 + (i - 2) * 0.12;
      dp[i * 3 + 1] = 1.42 - k * 0.3;
      dp[i * 3 + 2] = 0.85;
    }
    dropG.attributes.position.needsUpdate = true;
  });

  // 5. Billot de bois avec couperet planté
  S.cyl(0.32, 0.34, 0.3, 12, -0.85, 1.19, 0.85, 'woodDark');
  S.box(0.24, 0.26, 0.02, -0.85, 1.46, 0.85, 'steel', 0, 0, 0.08);
  S.box(0.05, 0.16, 0.035, -0.85, 1.66, 0.85, 'woodDark');

  // 6. Viande crue à gauche du billot, brochettes prêtes à droite
  for (let k = 0; k < 6; k++) {
    const x = rnd(r, -1.5, -1.25), z = rnd(r, 0.6, 1.05);
    S.sph(0.085, x, 1.1, z, 'flesh', 1.2, 0.8, 1, 8, 6);
    if (k % 2) S.box(0.1, 0.025, 0.08, x, 1.065, z, 'fat');
  }
  for (let k = 0; k < 3; k++) {
    const z = 0.7 + k * 0.15;
    S.cyl(0.008, 0.008, 0.36, 4, 1.35, 1.1, z, 'woodDark', 0, 0, Math.PI / 2);
    for (let j = 0; j < 3; j++) S.sph(0.05, 1.2 + j * 0.1, 1.1, z, 'meat');
  }

  // 7. Os au sol, près du billot ; barils de saumure et sac de sel
  for (let k = 0; k < 14; k++) S.inst('bone', SH.bone, 'bone', rnd(r, -1.3, -0.45), 0.02, rnd(r, -0.9, 0.2), 0, r() * 6.28, Math.PI / 2);
  barrel(S, -1.5, 0, -0.5, 'wood');
  barrel(S, 1.45, 0, -0.55, 'woodDark');
  S.sph(0.2, 1.2, 0.2, 0.3, 'sack', 1, 0.9, 1, 8, 6);

  // 8. Plaque de bois et tête de sanglier
  S.box(0.5, 0.45, 0.05, -1.25, 1.75, -1.07, 'woodDark');
  S.sph(0.17, -1.25, 1.72, -0.98, 'leatherDark', 1.3, 1, 1.1, 10, 8);
  S.cyl(0.08, 0.09, 0.2, 8, -1.25, 1.66, -0.8, 'leatherDark', Math.PI / 2, 0, 0);
  S.cone(0.02, 0.1, 4, -1.32, 1.6, -0.8, 'bone', Math.PI, 0, 0.2);
  S.cone(0.02, 0.1, 4, -1.18, 1.6, -0.8, 'bone', Math.PI, 0, -0.2);
  S.sph(0.02, -1.31, 1.8, -0.84, 'black');
  S.sph(0.02, -1.19, 1.8, -0.84, 'black');

  // 9. Mouches qui tournent autour de la viande (points animés)
  const N = 9;
  const fp = new Float32Array(N * 3);
  const fg = new THREE.BufferGeometry();
  fg.setAttribute('position', new THREE.BufferAttribute(fp, 3));
  const flies = new THREE.Points(fg, new THREE.PointsMaterial({ color: '#14100c', size: 0.035 }));
  flies.frustumCulled = false;
  ctx.grp.add(flies);
  ctx.anims.push((t) => {
    for (let i = 0; i < N; i++) {
      fp[i * 3] = Math.sin(t * 1.7 + i * 2.1);
      fp[i * 3 + 1] = 2.1 + Math.sin(t * 2.9 + i * 1.3) * 0.35;
      fp[i * 3 + 2] = -0.2 + Math.cos(t * 2.2 + i * 0.7) * 0.4;
    }
    fg.attributes.position.needsUpdate = true;
  });
}
