// Morvax — L'Alambic de Morvax (potions et élixirs). Fioles sur trois étagères jusqu'au plafond,
// en tas sur le comptoir, suspendues aux fils ; caisse ouverte qui brille, caisse fermée au cadenas runique,
// grand chaudron qui fume, alambic de cuivre, grimoire dont une page se tourne seule, crânes, bocaux d'yeux, chouette.
import * as THREE from 'three';
import { Builder } from '../../engine/geom.js';
import { crate } from '../../engine/props.js';
import { SH } from '../stallShapes.js';
import { pick, rnd, shelf, hang, steam } from '../stallKit.js';

const LIQ = ['vialRed', 'vialGreen', 'vialBlue', 'vialViolet', 'vialGold'];
const SHAPES = [['vf', SH.flask], ['vt', SH.tall], ['vb', SH.bottle]];

// Une fiole au hasard : forme et liquide tirés ; lying = couchée sur le côté
function vial(S, r, x, y, z, lying = false) {
  const [name, make] = pick(r, SHAPES);
  S.inst(name, make, pick(r, LIQ), x, y, z, 0, r() * 6.28, lying ? Math.PI / 2 : 0);
}

export function dress(S, ctx, r) {
  // 1. Trois étagères jusqu'au plafond, deux rangs de fioles en profondeur
  for (const y of [1.4, 1.92, 2.44]) {
    shelf(S, y);
    for (let k = 0; k < 14; k++) for (const z of [-0.8, -0.6]) {
      if (r() < 0.12) continue;
      vial(S, r, -1.38 + k * 0.21 + rnd(r, -0.02, 0.02), y + 0.025, z + rnd(r, -0.015, 0.015));
    }
  }

  // 2. Fils tendus sous la poutre : fioles suspendues par le col
  for (const z of [-0.45, -0.25]) {
    S.bar(-1.5, 2.5, z, 1.5, 2.5, z, 0.012, 'rope');
    for (let k = 0; k < 8; k++) {
      const x = -1.3 + k * 0.37;
      hang(S, x, 2.5, z, 0.25);
      vial(S, r, x, 2.02, z);
    }
  }

  // 3. Comptoir : tas de fioles, couchées et debout (côté gauche)
  for (let k = 0; k < 16; k++) {
    const lying = r() < 0.45;
    vial(S, r, rnd(r, -1.4, -0.6), lying ? 1.11 : 1.04, rnd(r, 0.6, 1.05), lying);
  }

  // 4. Alambic de cuivre, tube de verre vers un flacon vert
  S.lathe([[0.1, 0], [0.2, 0.1], [0.23, 0.22], [0.12, 0.34], [0.05, 0.38]], 12, 0.5, 1.04, 0.85, 'copper');
  S.bar(0.5, 1.42, 0.85, 0.95, 1.22, 0.85, 0.03, 'copper');
  S.lathe([[0.0, 0], [0.08, 0.02], [0.1, 0.14], [0.06, 0.2]], 10, 0.95, 1.04, 0.85, 'glassGreen');

  // 5. Grimoire ouvert : une page se tourne toute seule
  S.box(0.34, 0.03, 0.26, -0.25, 1.06, 0.86, 'leatherDark');
  S.box(0.3, 0.035, 0.24, -0.25, 1.075, 0.86, 'parchment');
  const pageP = new THREE.Group();
  pageP.position.set(-0.25, 1.09, 0.86);
  ctx.grp.add(pageP);
  const pb = new Builder('page');
  pb.box(0.15, 0.006, 0.24, 0.075, 0, 0, 'parchment');
  pb.build(pageP);
  ctx.anims.push((t) => { pageP.rotation.z = (0.5 + 0.5 * Math.sin(t * 0.8)) * Math.PI * 0.95; });

  // 6. Grand chaudron qui bouillonne sur un billot, vapeur verte
  S.cyl(0.26, 0.3, 0.98, 10, 0.95, 0.49, 0.1, 'woodDark');
  S.lathe([[0.36, 0], [0.4, 0.2], [0.42, 0.36], [0.4, 0.4]], 14, 0.95, 0.98, 0.1, 'iron');
  S.cyl(0.39, 0.39, 0.02, 14, 0.95, 1.31, 0.1, 'vialGreen');
  steam(ctx, 0.95, 1.42, 0.1, '#a8ffb8', 4, 1.0);
  ctx.flame(0.95, 1.3, 0.1, { size: 0.9, color: '#8aff9a', intensity: 0.5, range: 7 });

  // 7. Caisse ouverte pleine de fioles lumineuses (couvercle relevé vers l'arrière)
  S.box(0.7, 0.36, 0.5, -1.1, 0.18, -0.35, 'woodDark');
  for (const x of [-1.3, -1.1, -0.9]) S.box(0.05, 0.37, 0.52, x, 0.18, -0.35, 'iron');
  const lidP = new THREE.Group();
  lidP.position.set(-1.1, 0.36, -0.61);
  lidP.rotation.x = -2.2;
  ctx.grp.add(lidP);
  const lb = new Builder('lid');
  lb.box(0.7, 0.04, 0.5, 0, 0, 0.25, 'woodDark');
  lb.build(lidP);
  for (const [x, z] of [[-1.2, -0.45], [-1.0, -0.3], [-1.12, -0.22]]) vial(S, r, x, 0.36, z);
  ctx.flame(-1.1, 0.55, -0.35, { size: 0.5, color: '#8affb0', intensity: 0.3, range: 4 });

  // 8. Caisse fermée au cadenas, runes violettes sur le devant
  S.box(0.7, 0.36, 0.5, 0.1, 0.18, -0.35, 'woodDark');
  S.box(0.74, 0.07, 0.54, 0.1, 0.395, -0.35, 'woodDark');
  for (const x of [-0.15, 0.1, 0.35]) S.box(0.05, 0.37, 0.52, x, 0.18, -0.35, 'iron');
  S.box(0.12, 0.13, 0.03, 0.1, 0.24, -0.095, 'brass');
  for (const x of [-0.06, 0.26]) S.box(0.06, 0.06, 0.012, x, 0.2, -0.094, 'crystalViolet');

  // 9. Crânes et bocaux d'yeux sur l'étagère du haut
  for (const x of [-1.0, -0.55]) {
    S.sph(0.11, x, 2.58, -0.72, 'bone', 1, 0.95, 1.05, 10, 8);
    S.sph(0.03, x - 0.04, 2.6, -0.61, 'black');
    S.sph(0.03, x + 0.04, 2.6, -0.61, 'black');
  }
  for (const x of [0.3, 0.6]) {
    S.lathe([[0.075, 0], [0.095, 0.03], [0.1, 0.18], [0.08, 0.22], [0.06, 0.23]], 10, x, 2.465, -0.72, 'glass');
    S.sph(0.03, x - 0.02, 2.52, -0.72, 'bone');
    S.sph(0.03, x + 0.03, 2.55, -0.72, 'bone');
    S.sph(0.012, x - 0.02, 2.52, -0.69, 'black');
  }

  // 10. Chouette de nuit posée sur l'étagère, yeux brillants ; la tête tourne
  const owl = new THREE.Group();
  owl.position.set(1.15, 2.465, -0.7);
  ctx.grp.add(owl);
  const ob = new Builder('owl');
  ob.sph(0.13, 0, 0.13, 0, 'leatherDark', 1, 1.2, 0.95, 10, 8);
  ob.cone(0.03, 0.07, 4, -0.06, 0.3, 0, 'leatherDark');
  ob.cone(0.03, 0.07, 4, 0.06, 0.3, 0, 'leatherDark');
  ob.build(owl);
  const head = new THREE.Group();
  head.position.set(0, 0.26, 0);
  owl.add(head);
  const hb = new Builder('owlhead');
  hb.sph(0.1, 0, 0.04, 0, 'leatherDark', 1, 0.95, 0.9, 10, 8);
  hb.sph(0.03, -0.04, 0.05, 0.09, 'crystalWhite');
  hb.sph(0.03, 0.04, 0.05, 0.09, 'crystalWhite');
  hb.build(head);
  ctx.anims.push((t) => { head.rotation.y = Math.sin(t * 0.5) * 0.9; });

  // 11. Herbes séchées et champignons pendus sous la poutre du fond
  S.bar(-1.5, 2.5, -0.95, 1.5, 2.5, -0.95, 0.02, 'woodDark');
  for (let k = 0; k < 7; k++) {
    const x = -1.3 + k * 0.43;
    hang(S, x, 2.5, -0.95, 0.22);
    S.cone(0.07, 0.2, 6, x, 2.17, -0.95, 'herb');
    if (k % 2) S.sph(0.045, x + 0.02, 2.2, -0.95, 'mushroomCap', 1, 0.7, 1, 6, 4);
  }

  // 12. Caisses pleines au sol, sur les côtés (à l'écart de l'allée)
  crate(S, -1.95, 0, -0.45, 0.8, 0.25, 'wood');
  crate(S, -1.95, 0.8, -0.45, 0.5, 0, 'woodDark');
  crate(S, 1.95, 0, 0.1, 0.7, -0.2, 'woodDark');
  crate(S, 1.95, 0.7, 0.1, 0.45, 0.4, 'wood');
  S.sph(0.2, 1.5, 0.2, -0.6, 'sack', 1, 1.1, 1, 10, 8);

  // 13. Lueur violette sur les fioles
  ctx.flame(0.2, 2.2, -0.6, { size: 0.9, color: '#b8a0ff', intensity: 0.35, range: 7 });
}
