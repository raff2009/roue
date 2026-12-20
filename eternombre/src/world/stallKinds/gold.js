// Grubnik — Le Coffre de Grubnik (change et or). Pièces en tas sur le comptoir et dans les plateaux de la balance,
// gemmes sur velours, boulier, registre, coffre cerclé de fer, sacs d'or renversés, couronne sur coussin,
// cornes et crocs de chasse au fond.
import { SH, GEMC } from '../stallShapes.js';
import { rnd, heap, shelf, hang } from '../stallKit.js';

// Pile de n pièces au point (x, y, z), légèrement de travers
function pile(S, r, x, y, z, n) {
  for (let k = 0; k < n; k++) {
    S.inst('coin', SH.coin, 'gold', x + rnd(r, -0.012, 0.012), y + 0.009 + k * 0.018, z + rnd(r, -0.012, 0.012),
      rnd(r, -0.06, 0.06), r() * 6.28, rnd(r, -0.06, 0.06));
  }
}

export function dress(S, ctx, r) {
  // 1. Comptoir gauche : balance en laiton, plateaux garnis de pièces
  S.lathe([[0.01, 0], [0.15, 0.02], [0.16, 0.04]], 10, -1.2, 1.04, 0.8, 'brass');
  S.cyl(0.018, 0.018, 0.86, 6, -1.2, 1.47, 0.8, 'brass');
  S.bar(-1.6, 1.9, 0.8, -0.8, 1.9, 0.8, 0.025, 'brass');
  for (const x of [-1.6, -0.8]) {
    S.cyl(0.004, 0.004, 0.32, 3, x, 1.74, 0.8, 'iron');
    S.cyl(0.11, 0.11, 0.012, 12, x, 1.55, 0.8, 'brass');
    heap(S, 'coin', SH.coin, 'gold', 6, r, { x0: x - 0.06, x1: x + 0.06, y0: 1.565, y1: 1.6, z0: 0.74, z1: 0.86 });
  }

  // 2. Registre ouvert, plume et encrier
  S.box(0.34, 0.025, 0.3, -0.4, 1.06, 0.88, 'parchment', 0, 0.05, 0);
  S.box(0.34, 0.03, 0.02, -0.4, 1.07, 0.72, 'leather');
  S.cyl(0.004, 0.004, 0.26, 4, -0.18, 1.2, 0.8, 'black', 0.6, 0, 0.2);
  S.lathe([[0.03, 0], [0.05, 0.02], [0.05, 0.06], [0.03, 0.07]], 8, -0.2, 1.04, 1.0, 'black');

  // 3. Velours et gemmes teintées (instances), pièces en tas dessus
  S.box(0.95, 0.02, 0.6, 0.45, 1.05, 0.85, 'violetCloth');
  heap(S, 'gem', SH.gem, 'gemShine', 18, r, { x0: 0.0, x1: 0.9, y0: 1.1, y1: 1.1, z0: 0.6, z1: 1.08 }, { colors: GEMC, tilt: 0.5 });
  heap(S, 'coin', SH.coin, 'gold', 14, r, { x0: -0.6, x1: 0.9, y0: 1.07, y1: 1.072, z0: 0.6, z1: 1.1 }, { tilt: 0.15 });
  pile(S, r, 0.2, 1.07, 0.95, 9);
  pile(S, r, 0.7, 1.07, 0.75, 6);

  // 4. Boulier en bois, perles de bronze
  S.box(0.46, 0.04, 0.22, 1.25, 1.07, 0.85, 'woodDark');
  for (const z of [0.76, 0.85, 0.94]) {
    S.cyl(0.005, 0.005, 0.42, 4, 1.25, 1.1, z, 'iron', 0, 0, Math.PI / 2);
    for (let k = 0; k < 5; k++) S.inst('bead', SH.bead, 'bronze', 1.07 + k * 0.09, 1.1, z);
  }

  // 5. Étagères : piles de pièces, coussin avec couronne, petit coffre plein d'or
  shelf(S, 1.4);
  shelf(S, 1.92);
  for (const x of [-1.2, -0.5, 0.2, 0.9]) pile(S, r, x, 1.425, -0.75, 10 + Math.floor(r() * 5));
  S.box(0.3, 0.06, 0.26, -0.8, 1.975, -0.7, 'violetCloth');
  S.lathe([[0.1, 0], [0.11, 0.05], [0.1, 0.1], [0.085, 0.12]], 12, -0.8, 2.0, -0.7, 'gold');
  for (let k = 0; k < 5; k++) {
    const a = (k / 5) * Math.PI * 2;
    S.cone(0.022, 0.07, 4, -0.8 + Math.cos(a) * 0.085, 2.14, -0.7 + Math.sin(a) * 0.085, 'gold');
  }
  for (let k = 0; k < 5; k++) {
    const a = (k / 5) * Math.PI * 2 + 0.3;
    S.inst('gem', SH.gem, 'gemShine', -0.8 + Math.cos(a) * 0.1, 2.06, -0.7 + Math.sin(a) * 0.1, 0, 0, 0, 0.8, GEMC[k % GEMC.length]);
  }
  S.box(0.42, 0.2, 0.3, 0.55, 2.045, -0.72, 'woodDark');
  for (const x of [0.4, 0.55, 0.7]) S.box(0.04, 0.21, 0.32, x, 2.045, -0.72, 'iron');
  heap(S, 'coin', SH.coin, 'gold', 16, r, { x0: 0.4, x1: 0.7, y0: 2.15, y1: 2.18, z0: -0.82, z1: -0.62 }, { tilt: 0.4 });

  // 6. Haut : crocs enfilés sous la poutre
  S.bar(-1.5, 2.5, -0.95, 1.5, 2.5, -0.95, 0.02, 'woodDark');
  for (let k = 0; k < 5; k++) {
    const x = -1.2 + k * 0.6;
    hang(S, x, 2.5, -0.95, 0.1);
    S.cone(0.02, 0.08, 4, x, 2.36, -0.95, 'bone', Math.PI, 0, 0);
  }

  // 7. Fond : cornes de chasse et peau de bête
  for (const [x, rz] of [[-0.9, -0.35], [0.9, 0.35]]) S.cone(0.075, 0.5, 7, x, 2.05, -0.86, 'bone', Math.PI / 2, 0, rz);
  S.box(0.5, 0.7, 0.02, 0.1, 1.7, -1.07, 'leather');

  // 8. Au sol : coffre cerclé de fer, sacs renversés, pièces éparpillées
  S.box(0.62, 0.42, 0.46, 1.25, 0.21, -0.55, 'woodDark');
  for (const x of [1.08, 1.25, 1.42]) S.box(0.04, 0.43, 0.48, x, 0.215, -0.55, 'iron');
  S.box(0.1, 0.1, 0.03, 1.25, 0.3, -0.3, 'brass');
  heap(S, 'coin', SH.coin, 'gold', 8, r, { x0: 1.05, x1: 1.45, y0: 0.43, y1: 0.45, z0: -0.7, z1: -0.4 }, { tilt: 0.3 });
  S.sph(0.22, -1.25, 0.22, -0.55, 'sack', 1, 1.15, 1, 10, 8);
  S.sph(0.2, -0.72, 0.2, -0.85, 'sack', 1, 1.1, 1, 10, 8);
  heap(S, 'coin', SH.coin, 'gold', 22, r, { x0: -1.6, x1: -0.5, y0: 0.006, y1: 0.012, z0: -1.0, z1: -0.3 }, { tilt: 0.2 });

  // 9. Lumière dorée sur le visage du changeur
  ctx.flame(0.5, 2.15, 0.9, { size: 0.7, color: '#ffd070', intensity: 0.7, range: 8 });
  ctx.flame(1.2, 1.6, 0.2, { size: 0.6, color: '#ffd070', intensity: 0.35, range: 5 });
}
