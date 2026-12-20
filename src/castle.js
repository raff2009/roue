// Le Château de Valmorne : sur la falaise au nord. Repère local : origine au centre du plateau, y = 0 au sol.
import * as THREE from 'three';
import { Builder } from './geom.js';
import { CASTLE } from './layout.js';
import { makeBanner, torchHolder, bench, barrel, crate, lantern } from './props.js';

const S = 88;      // demi-côté de l'enceinte (axe central des murs)
const T = 5;       // épaisseur des murs d'enceinte
const WT = 15;     // hauteur du chemin de ronde
const GATE = 7;    // demi-largeur du passage sud

export function buildCastle(scene, ctx) {
  const B = new Builder('castle');
  const F = B.with(CASTLE.x, CASTLE.Y, CASTLE.z);
  const { lights } = ctx;
  const banners = [];
  const addBanner = (u, hg, v, phase, w, h, ry = 0) => {
    const b = makeBanner(w, h);
    b.mesh.position.set(CASTLE.x + u, CASTLE.Y + hg, CASTLE.z + v);
    b.mesh.rotation.y = ry;
    scene.add(b.mesh);
    banners.push({ b, phase });
  };

  // ---- Cour pavée ------------------------------------------------------
  F.box(2 * S - 4, 0.1, 2 * S - 4, 0, 0, 0, 'flag');

  // ---- Enceinte (de -4 à WT, la base est enterrée pour masquer la pente) --
  const wallBase = -4, wallH = WT - wallBase, wallC = (WT + wallBase) / 2;
  F.box(2 * S + T, wallH, T, 0, wallC, -S, 'stone');                          // nord
  F.box(T, wallH, 2 * S + T, S, wallC, 0, 'stone');                           // est
  F.box(T, wallH, 2 * S + T, -S, wallC, 0, 'stone');                          // ouest
  F.box(S - GATE, wallH, T, -(S + GATE) / 2, wallC, S, 'stone');              // sud, gauche
  F.box(S - GATE, wallH, T, (S + GATE) / 2, wallC, S, 'stone');               // sud, droite
  F.box(2 * GATE, 4, T, 0, 13, S, 'stoneDark');                               // linteau du passage

  // Créneaux du chemin de ronde
  for (let u = -S; u <= S; u += 2.8) {
    if (Math.abs(u) > GATE + 3.5) F.box(1.4, 2, T, u, WT + 1, S, 'stone');
    F.box(1.4, 2, T, u, WT + 1, -S, 'stone');
  }
  for (let v = -S; v <= S; v += 2.8) {
    F.box(T, 2, 1.4, S, WT + 1, v, 'stone');
    F.box(T, 2, 1.4, -S, WT + 1, v, 'stone');
  }

  // Fossé en eau, enveloppant l'enceinte (le terrain y est creusé à -3.2)
  const { moatIn, moatOut } = CASTLE;
  const mid = (moatIn + moatOut) / 2, wid = moatOut - moatIn, moatY = -2.2;
  F.box(2 * moatOut, 0.3, wid, 0, moatY, -mid, 'moat');
  F.box(2 * moatOut, 0.3, wid, 0, moatY, mid, 'moat');
  F.box(wid, 0.3, 2 * moatIn, -mid, moatY, 0, 'moat');
  F.box(wid, 0.3, 2 * moatIn, mid, moatY, 0, 'moat');

  // Pont-levis abaissé sur le fossé, chaînes vers la porte
  F.box(9.6, 0.5, 20, 0, 0.1, S + 9.5, 'wood');
  for (let k = 0; k < 5; k++) F.box(9.8, 0.1, 0.35, 0, 0.36, S + 1.5 + k * 4, 'woodDark');
  for (const sx of [-4.6, 4.6]) F.cyl(0.07, 0.07, 9, 6, sx, 4.2, S + 1.2, 'iron', -0.42, 0, 0);   // chaînes (fixées au bord du pont)

  // ---- Tours de la porte ----------------------------------------------
  for (const sx of [-12, 12]) {
    F.box(10, 30, 12, sx, 11, S, 'stone');
    F.cone(6.2, 9, 8, sx, 34.5, S, 'slate');
    for (const hg of [12, 22]) F.box(0.45, 1.8, 0.12, sx, hg, S + 6.1, 'window');
  }
  F.box(34, 11, 12, 0, 20.5, S, 'stone');                                     // corps au-dessus du passage
  F.box(34, 1.6, 12.6, 0, 26.8, S, 'stoneDark');
  for (let k = -3; k <= 3; k++) F.box(1.4, 1.6, 12.6, k * 4.6, 28, S, 'stoneDark');

  // ---- Tours d'angle --------------------------------------------------
  for (const [u, v] of [[-84, -84], [84, -84], [-84, 84], [84, 84]]) {
    F.cyl(9, 9.2, 38, 18, u, 15, v, 'stone');
    F.cyl(9.5, 9.5, 0.9, 18, u, 34.3, v, 'stoneDark');
    F.cone(10.6, 15, 18, u, 41.5, v, 'slate');
    for (const hg of [18, 28]) {
      F.box(0.55, 2.2, 0.16, u + 9.1, hg, v, 'window');
      F.box(0.55, 2.2, 0.16, u - 9.1, hg, v, 'window');
      F.box(0.16, 2.2, 0.55, u, hg, v + 9.1, 'window');
      F.box(0.16, 2.2, 0.55, u, hg, v - 9.1, 'window');
    }
    addBanner(u, 44, v, Math.abs(u) + Math.abs(v), 1.4, 3.6, 0);
  }

  // ---- Donjon central (le plus haut point : visible de partout) --------
  F.cyl(14, 14.6, 76, 24, 0, 34, 0, 'stone');
  F.cyl(14.8, 14.8, 1.2, 24, 0, 72.5, 0, 'stoneDark');
  F.cone(16.5, 30, 24, 0, 87, 0, 'slate');
  F.cyl(0.12, 0.12, 7, 6, 0, 105.5, 0, 'iron');                              // mât au sommet
  for (let k = 0; k < 4; k++) {
    const a = (k * Math.PI) / 2;
    F.box(3, 22, 3, Math.cos(a + Math.PI / 4) * 16, 8, Math.sin(a + Math.PI / 4) * 16, 'stoneDark', 0, -(a + Math.PI / 4), 0);
    for (const hg of [18, 34, 52]) {
      // fenêtres orientées vers l'extérieur : normale radiale = (cos a, sin a)
      F.box(0.7, 3.2, 0.18, Math.cos(a) * 14.6, hg, Math.sin(a) * 14.6, 'window', 0, Math.PI / 2 - a, 0);
    }
  }
  addBanner(0.2, 99, 0, 0.4, 1.7, 5, 0);
  addBanner(0.2, 94, 0, 2.2, 1.7, 5, Math.PI / 2);

  // ---- Grande salle du trône (axe nord-sud) ---------------------------
  const hallZ = -52, hallLen = 40, hallW = 22;
  const hallN = hallZ - hallLen / 2, hallS = hallZ + hallLen / 2;
  F.box(hallW + 1.5, 15, 1.5, 0, 7.5, hallN, 'stone');                        // mur nord
  F.box(1.5, 15, hallLen, -hallW / 2, 7.5, hallZ, 'stone');                   // mur ouest
  F.box(1.5, 15, hallLen, hallW / 2, 7.5, hallZ, 'stone');                    // mur est
  F.box(8.8, 15, 1.5, -6.6, 7.5, hallS, 'stone');                             // mur sud, gauche
  F.box(8.8, 15, 1.5, 6.6, 7.5, hallS, 'stone');                              // mur sud, droite
  F.box(4.6, 8, 1.5, 0, 11, hallS, 'stone');                                  // linteau de la porte
  F.with(0, 0, hallZ).extrude([[-hallW / 2 - 0.9, 15], [hallW / 2 + 0.9, 15], [0, 22.5]], hallLen + 1.5, 'slate');
  // Vitraux éclairés sur les murs latéraux
  for (const v of [-64, -56, -48, -40]) {
    F.box(0.12, 4.6, 1.5, -hallW / 2 - 0.6, 8.5, v, 'window');
    F.box(0.12, 4.6, 1.5, hallW / 2 + 0.6, 8.5, v, 'window');
    F.box(0.3, 5.2, 2.2, -hallW / 2 - 0.12, 8.5, v, 'stoneLight');
    F.box(0.3, 5.2, 2.2, hallW / 2 + 0.12, 8.5, v, 'stoneLight');
  }
  // Tapis rouge : de la porte jusqu'à l'estrade
  F.box(4.2, 0.06, hallLen - 4, 0, 0.1, hallZ + 1.5, 'carpet');
  // Estrade, trône
  F.box(10, 0.35, 6, 0, 0.18, -68.0, 'stoneLight');
  F.box(7, 0.35, 4, 0, 0.53, -69.2, 'stoneLight');
  F.box(4.2, 0.06, 4.2, 0, 0.72, -68.4, 'carpet');
  F.box(2.4, 0.5, 1.7, 0, 0.98, -68.2, 'leather');       // assise
  F.box(2.8, 4.3, 0.45, 0, 2.9, -70.5, 'woodDark');      // dossier
  F.box(0.4, 1.1, 1.6, -1.3, 1.6, -68.2, 'gold');        // accoudoirs
  F.box(0.4, 1.1, 1.6, 1.3, 1.6, -68.2, 'gold');
  F.box(1.1, 0.9, 0.3, 0, 5.2, -70.3, 'gold');           // ornement
  F.cone(0.55, 1.1, 6, 0, 5.9, -70.3, 'gold');
  // Piliers (deux rangées)
  for (const u of [-6.6, 6.6]) {
    for (let v = -66; v <= -38; v += 7) {
      F.cyl(0.9, 1.0, 14, 12, u, 7, v, 'stoneLight');
      F.box(2.6, 0.9, 2.6, u, 14.4, v, 'stoneLight');
      F.box(2.6, 0.5, 2.6, u, 0.25, v, 'stoneDark');
    }
  }
  // Lustres de la salle
  for (const v of [-62, -48, -38]) {
    F.cyl(1.5, 1.5, 0.12, 14, 0, 11.6, v, 'iron');
    F.cyl(0.04, 0.04, 2.2, 6, 0, 12.6, v, 'iron');
    for (let k = 0; k < 6; k++) {
      const a = (k / 6) * Math.PI * 2;
      F.cyl(0.05, 0.05, 0.4, 6, Math.cos(a) * 1.1, 11.9, v + Math.sin(a) * 1.1, 'candle');
    }
  }
  // Bannières de part et d'autre du trône
  addBanner(-8.2, 9.5, -70.5, 0, 1.7, 4.8, 0);
  addBanner(6.5, 9.5, -70.5, 2, 1.7, 4.8, 0);

  // ---- Cour : puits, tonneaux, râtelier, braseros, bancs --------------
  F.cyl(2.3, 2.4, 1.6, 16, -44, 0.8, 40, 'stone');
  F.cyl(1.8, 1.8, 0.1, 16, -44, 1.3, 40, 'water');
  for (const sx of [-1.8, 1.8]) F.box(0.25, 3.4, 0.25, -44 + sx, 2.4, 40, 'woodDark');
  F.box(4.4, 0.3, 0.6, -44, 4.2, 40, 'woodDark');
  F.cone(2.8, 1.8, 4, -44, 5.5, 40, 'slate', 0, Math.PI / 4, 0);

  const yard = B.with(CASTLE.x, CASTLE.Y, CASTLE.z);
  barrel(yard.with(-64, 0, 60));
  barrel(yard.with(-62.5, 0, 55));
  barrel(yard.with(-64.5, 0, 50.5));
  crate(yard.with(-58, 0, 64), 0, 0, 0, 1.3, 0.3);
  crate(yard.with(-58, 0, 64), 0, 1.3, 0, 1.1, 0.7);
  barrel(yard.with(60, 0, 60));
  crate(yard.with(63, 0, 52), 0, 0, 0, 1.4, -0.4);
  bench(yard.with(-24, 0, 62, 0.4), 0, 0, 0, 2.4);
  bench(yard.with(24, 0, 62, -0.2), 0, 0, 0, 2.4);

  // Râtelier d'armes contre le mur ouest
  F.box(0.25, 1.9, 22, -79.5, 1.0, 22, 'woodDark');
  F.box(0.25, 0.25, 22, -79.5, 2.0, 22, 'woodDark');
  for (let k = 0; k < 6; k++) {
    const v = 12 + k * 3.2;
    F.box(0.08, 1.4, 0.25, -79.3, 1.9, v, 'steel');
    F.box(0.5, 0.08, 0.1, -79.3, 1.2, v, 'iron');
  }

  // Braseros éclairés
  for (const [u, v] of [[-14, 46], [14, 46]]) {
    F.cyl(0.9, 0.5, 1.1, 10, u, 0.6, v, 'iron');
    F.cyl(0.9, 0.9, 0.15, 10, u, 1.2, v, 'black');
    const p = toWorldF(F, u, 1.6, v);
    lights.flame(scene, p.x, p.y, p.z, { size: 3.6, color: '#ff8a2a', light: true, intensity: 1.5, range: 20 });
  }

  // Torches sur pied, plantées à 2,2 m de l'enceinte, côté cour (flamme + lumière)
  const torchPoles = [
    [-60, -82.8], [-30, -82.8], [30, -82.8], [60, -82.8],      // mur nord
    [82.8, -40], [82.8, 0], [82.8, 40],                         // mur est
    [-82.8, -40], [-82.8, 40],                                  // mur ouest
  ];
  for (const [u, v] of torchPoles) {
    torchHolder(F.with(u, 0, v), 0, 0, 0, 3.4);
    const p = toWorldF(F, u, 4.1, v);
    lights.flame(scene, p.x, p.y, p.z, { size: 2.6, color: '#ffa04a', light: true, intensity: 0.9, range: 17 });
  }

  // Lanternes à l'intérieur du passage de la porte
  for (const u of [-4.5, 4.5]) {
    lantern(F.with(u, 0, S - 2.5), 0, 0, 0, 0);
    const p = toWorldF(F, u, 3.2, S - 2.5);
    lights.flame(scene, p.x, p.y, p.z, { size: 2.8, color: '#ffb35a', light: true, intensity: 1.2, range: 18 });
  }

  // Lumière intérieure de la salle et de l'estrade
  for (const v of [-62, -48, -38]) {
    const p = toWorldF(F, 0, 10.4, v);
    lights.anchor(p.x, p.y, p.z, '#ffc56a', 1.2, 26);
  }
  const throne = toWorldF(F, 0, 4.8, -68.2);
  lights.anchor(throne.x, throne.y, throne.z, '#ffb870', 0.8, 14);

  // Compile la géométrie statique (un Mesh par matériau)
  const group = B.build(scene);

  // Animation des bannières
  ctx.animate((t) => {
    for (const { b, phase } of banners) b.update(t, phase);
  });

  return group;
}

// Point local du château -> monde
function toWorldF(F, u, hg, v) {
  return new THREE.Vector3(u, hg, v).applyMatrix4(F.m);
}
