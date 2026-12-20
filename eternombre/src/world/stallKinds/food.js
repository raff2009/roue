// Mère Odda — Cuisine : marmite sur le comptoir, saucisses et jambons suspendus, pains et miches,
// fromages, pommes et oignons en caisses, brochettes de champignons, broche qui tourne, bols et cruches au sol.
import * as THREE from 'three';
import { Builder } from '../../engine/geom.js';
import { crate } from '../../engine/props.js';
import { SH } from '../stallShapes.js';
import { rnd, hang, steam } from '../stallKit.js';

export function dress(S, ctx, r) {
  // 1. Marmite en fonte sur le comptoir, ragoût fumant
  S.lathe([[0.22, 0], [0.3, 0.12], [0.33, 0.3], [0.3, 0.36], [0.26, 0.4]], 12, -0.8, 1.04, 0.6, 'iron');
  S.cyl(0.28, 0.28, 0.03, 12, -0.8, 1.36, 0.6, 'meat');
  ctx.flame(-0.8, 1.2, 0.6, { size: 0.9, color: '#ffaa50', intensity: 0.7, range: 7 });
  steam(ctx, -0.8, 1.5, 0.6, '#e6e0d0', 4, 1.0);

  // 2. Saucisses et jambons suspendus sous une corde (instances)
  S.bar(-1.3, 2.5, -0.8, 1.3, 2.5, -0.8, 0.02, 'rope');
  for (let k = 0; k < 7; k++) {
    const x = -1.2 + k * 0.4;
    hang(S, x, 2.5, -0.8, 0.1);
    S.inst('sausage', SH.sausage, 'meat', x, 2.22, -0.8);
    S.sph(0.15, x + 0.1, 2.0, -0.8, 'meat', 0.8, 1.2, 0.7, 8, 6);
  }

  // 3. Pains et miches en pile à gauche (instances), fromages au centre
  for (const [x, z] of [[-1.5, 0.72], [-1.32, 0.72], [-1.41, 0.95]]) S.inst('loaf', SH.loaf, 'bread', x, 1.19, z);
  S.inst('loaf', SH.loaf, 'bread', -1.41, 1.42, 0.84);
  S.cyl(0.2, 0.2, 0.1, 12, 0.1, 1.09, 0.9, 'cheese');
  S.cyl(0.2, 0.2, 0.1, 12, -0.05, 1.09, 0.62, 'cheese');
  S.cyl(0.2, 0.2, 0.1, 12, 0.1, 1.19, 0.9, 'cheese');

  // 4. Pommes, oignons et herbes ; sac de légumes
  for (let k = 0; k < 6; k++) S.sph(0.07, 0.4 + rnd(r, -0.12, 0.12), 1.12 + (k % 2) * 0.02, 0.85 + rnd(r, -0.1, 0.1), k % 2 ? 'apple' : 'herb', 1, 0.9, 1, 8, 6);
  S.lathe([[0.1, 0], [0.22, 0.1], [0.25, 0.25]], 10, 0.55, 1.04, 1.0, 'sack');

  // 5. Brochettes de champignons, en rang sur le comptoir (instances)
  for (let k = 0; k < 4; k++) {
    const z = 0.62 + k * 0.14;
    S.cyl(0.006, 0.006, 0.32, 4, -0.3, 1.08, z, 'woodDark', 0, 0, Math.PI / 2);
    for (let j = 0; j < 3; j++) S.inst('mush', SH.mushroom, 'sack', -0.42 + j * 0.12, 1.08, z);
  }

  // 6. Broche : la viande tourne au-dessus de braises
  const spit = new THREE.Group();
  spit.position.set(1.3, 1.5, 0.6);
  ctx.grp.add(spit);
  const spinner = new THREE.Group();
  spit.add(spinner);
  const b = new Builder('spit');
  b.cyl(0.02, 0.02, 0.9, 6, 0, 0, 0, 'iron', 0, 0, Math.PI / 2);
  b.sph(0.14, 0.15, 0, 0, 'meat', 1.2, 1, 0.9, 10, 8);
  b.sph(0.14, -0.2, 0, 0, 'meat', 1.1, 1, 0.9, 10, 8);
  b.build(spinner);
  ctx.anims.push((t) => { spinner.rotation.x = t * 1.4; });
  S.box(0.8, 0.1, 0.14, 1.3, 1.02, 0.6, 'iron');
  for (const x of [0.85, 1.75]) S.box(0.04, 0.4, 0.04, x, 1.3, 0.6, 'iron');
  ctx.flame(1.3, 1.3, 0.6, { size: 0.7, color: '#ff8a3a', intensity: 0.8, range: 6 });
  steam(ctx, 1.3, 1.7, 0.6, '#d8c8a0', 2, 0.9);

  // 7. Caisses de pommes à l'extérieur, bols et cruche au sol derrière le comptoir
  crate(S, -1.95, 0, -0.4, 0.8, 0.3, 'wood');
  crate(S, -1.95, 0.8, -0.4, 0.5, 0, 'woodDark');
  crate(S, 1.95, 0, 0.1, 0.7, -0.2, 'woodDark');
  for (let k = 0; k < 4; k++) S.sph(0.07, 1.85 + (k % 2) * 0.2, 0.77, Math.floor(k / 2) * 0.2 - 0.02, 'apple');
  S.lathe([[0.04, 0], [0.12, 0.05], [0.14, 0.12], [0.08, 0.15]], 8, 1.2, 0, -0.45, 'woodDark');
  S.lathe([[0.04, 0], [0.09, 0.08], [0.11, 0.2], [0.05, 0.3]], 8, 1.0, 0, -0.75, 'copper');
}
