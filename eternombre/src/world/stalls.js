// Étals du marché : chacun a sa structure (poteaux et planches irréguliers), son auvent qui flotte,
// son enseigne qui se balance et son contenu propre (fioles, forge, cuisine, curiosités, armures, or, tissus).
import * as THREE from 'three';
import { Builder } from '../engine/geom.js';
import { getMat } from '../engine/materials.js';
import { signTexture, glowTexture } from '../engine/textures.js';
import { crate } from '../engine/props.js';
import { stallToWorld } from '../config.js';

const KIND = {
  potion: { title: 'Potions', bg: '#2a1a2e', awn: 'awnNavy' },
  weapon: { title: 'Forge', bg: '#3a2a22', awn: 'awnRed' },
  food: { title: 'Cuisine', bg: '#4a2e18', awn: 'awnRed' },
  weird: { title: 'Curiosités', bg: '#1c1b24', awn: 'awnNavy' },
  armor: { title: 'Armures', bg: '#243044', awn: 'awnRed' },
  gold: { title: 'Change', bg: '#4a3a18', awn: 'awnNavy' },
  cloth: { title: 'Tissus', bg: '#3a2a3a', awn: 'awnRed' },
};
const VIALS = ['vialRed', 'vialGreen', 'vialBlue', 'vialViolet', 'vialGold'];

// Outils de hasard déterministe propres à chaque étal
const mk = (r) => ({ f: (a, b) => a + (b - a) * r(), pick: (arr) => arr[Math.floor(r() * arr.length)] });

// Planches irrégulières d'un dossier : largeurs, teintes et clous variés
function backBoard(S, r, { x0, x1, y0, y1, z }) {
  let y = y0;
  const m = mk(r);
  while (y < y1) {
    const h = m.f(0.22, 0.36);
    const w = x1 - x0;
    const key = r() < 0.6 ? 'plank' : 'woodDark';
    S.box(w, Math.min(h, y1 - y) - 0.02, 0.06, (x0 + x1) / 2 + m.f(-0.02, 0.02), y + h / 2 - 0.01, z + m.f(-0.01, 0.01), key, 0, m.f(-0.01, 0.01), 0);
    S.sph(0.022, x0 + 0.08, y + h / 2, z + 0.04, 'iron', 1, 1, 0.6, 6, 4);
    S.sph(0.022, x1 - 0.08, y + h / 2, z + 0.04, 'iron', 1, 1, 0.6, 6, 4);
    y += h;
  }
}

// Poteaux en bois : légèrement penchés, avec des nœuds
function posts(S, r) {
  const m = mk(r);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
    const h = m.f(2.9, 3.1);
    const x = sx * 1.6 + m.f(-0.03, 0.03), z = sz * 1.1 + m.f(-0.02, 0.02);
    S.box(0.14, h, 0.14, x, h / 2, z, 'woodDark', m.f(-0.03, 0.03), 0, m.f(-0.04, 0.04));
    S.sph(0.03, x + 0.07, m.f(0.6, 2.2), z, 'woodBlack', 0.6, 1.3, 0.6, 6, 4);
  }
}

// Comptoir en planches de largeurs différentes, bords usés
function counter(S, r) {
  const m = mk(r);
  let x = -1.6;
  while (x < 1.6) {
    const w = m.f(0.4, 0.62);
    const ww = Math.min(w, 1.6 - x);
    S.box(ww - 0.02, 0.08, 0.7, x + ww / 2, 1.0, 0.85, r() < 0.5 ? 'plank' : 'wood');
    S.box(ww - 0.02, 0.04, 0.04, x + ww / 2, 0.92, 1.21, 'woodBlack');        // bord usé
    S.sph(0.02, x + ww / 2, 1.05, 1.2, 'iron', 1, 0.4, 1, 6, 4);            // clou
    x += w;
  }
  S.box(3.2, 0.9, 0.66, 0, 0.5, 0.85, 'woodDark');
  for (let k = 0; k < 4; k++) S.box(0.5, 0.05, 0.02, m.f(-1.2, 1.2), m.f(0.2, 0.85), 1.19, 'woodBlack');   // taches
}

// Auvent : toile qui flotte (géométrie animée) et pièces de rapiéçage
function awning(group, S, r, key, anims) {
  const W = 3.8, D = 2.7, NX = 10, NZ = 6;
  const pos = [], uv = [], idx = [];
  for (let j = 0; j <= NZ; j++) for (let i = 0; i <= NX; i++) {
    const u = i / NX, v = j / NZ;
    pos.push((u - 0.5) * W, 0, -0.6 + v * D);
    uv.push(u, v);
  }
  for (let j = 0; j < NZ; j++) for (let i = 0; i < NX; i++) {
    const a = j * (NX + 1) + i, b = a + 1, c = a + NX + 1, d = c + 1;
    idx.push(a, c, b, b, c, d);
  }
  // Repère de la toile : tout (toile + rapiéçages) suit la même déformation
  const frame = new THREE.Group();
  frame.position.set(0, 2.98, 0.6);
  frame.rotation.x = 0.2;
  group.add(frame);

  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(idx);
  g.computeVertexNormals();
  const mat = getMat(key).clone();
  mat.side = THREE.DoubleSide;
  frame.add(new THREE.Mesh(g, mat));

  const ph = r() * 6.28;
  const clothY = (x, z, t) => {
    const v = (z + 0.6) / D;
    const sag = -0.14 * v * v;                                           // bord avant qui tombe
    const flutter = Math.sin(t * 1.7 + ph + x * 1.6) * 0.035 * v + Math.sin(t * 2.9 + x * 3 + ph) * 0.01;
    return sag + flutter;
  };
  const base = Float32Array.from(pos);
  const sets = [];
  // Rapiéçages d'une autre teinte, cousus sur la toile : maillages suivant la toile
  for (let k = 0; k < 2; k++) {
    const w = 0.5 + r() * 0.4, d = 0.4 + r() * 0.3;
    const x0 = (r() - 0.5) * 2.2, z0 = 0.1 + r() * 1.2;
    const pg = new THREE.PlaneGeometry(w, d, 4, 3);
    pg.rotateX(-Math.PI / 2);
    pg.translate(x0, 0, z0);
    const pm = new THREE.MeshStandardMaterial({ color: r() < 0.5 ? '#7a2a22' : '#c9b48a', roughness: 0.95, side: THREE.DoubleSide });
    const mesh = new THREE.Mesh(pg, pm);
    frame.add(mesh);
    sets.push({ p: pg.attributes.position, b: Float32Array.from(pg.attributes.position.array) });
  }
  anims.push((t) => {
    const p = g.attributes.position;
    for (let k = 0; k < p.count; k++) {
      p.setY(k, clothY(base[k * 3], base[k * 3 + 2], t));
    }
    p.needsUpdate = true;
    g.computeVertexNormals();
    for (const s of sets) {
      for (let k = 0; k < s.p.count; k++) {
        const x = s.b[k * 3], z = s.b[k * 3 + 2];
        s.p.setXYZ(k, x, clothY(x, z, t) + 0.012, z);
      }
      s.p.needsUpdate = true;
    }
  });
}

// Enseigne en bois suspendue par des chaînes, qui se balance
function sign(group, kind, r, anims) {
  const K = KIND[kind];
  const tex = signTexture([], { title: K.title, bg: K.bg, w: 512, h: 192 });
  const mat = new THREE.MeshStandardMaterial({ map: tex, roughness: 0.85, side: THREE.DoubleSide });
  const piv = new THREE.Group();
  piv.position.set(0, 2.82, 1.95);
  group.add(piv);
  const board = new THREE.Mesh(new THREE.PlaneGeometry(1.5, 0.56), mat);
  board.position.set(0, -0.35, 0);
  piv.add(board);
  const frame = new Builder('signframe');
  frame.box(1.56, 0.05, 0.05, 0, -0.07, 0, 'woodDark');
  frame.box(1.56, 0.05, 0.05, 0, -0.63, 0, 'woodDark');
  frame.box(0.05, 0.6, 0.05, -0.75, -0.35, 0, 'woodDark');
  frame.box(0.05, 0.6, 0.05, 0.75, -0.35, 0, 'woodDark');
  frame.add(new THREE.CylinderGeometry(0.012, 0.012, 0.42, 4).translate(-0.6, -0.15, 0), 'iron');
  frame.add(new THREE.CylinderGeometry(0.012, 0.012, 0.42, 4).translate(0.6, -0.15, 0), 'iron');
  frame.build(piv);
  const ph = r() * 6.28;
  anims.push((t) => { piv.rotation.z = Math.sin(t * 0.9 + ph) * 0.045; piv.rotation.x = Math.sin(t * 0.6 + ph * 0.5) * 0.015; });
}

// Lueur qui vacille et vapeur qui monte (cuisine, chaudron, forge)
function steamPlume(scene, world, color, anims, n = 4) {
  const tex = glowTexture();
  const puffs = [];
  for (let i = 0; i < n; i++) {
    const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, color, transparent: true, depthWrite: false, opacity: 0 }));
    scene.add(sp);
    puffs.push({ sp, t0: i / n });
  }
  anims.push((t) => {
    for (const p of puffs) {
      const k = (t * 0.22 + p.t0) % 1;
      p.sp.position.set(world.x + Math.sin(t + p.t0 * 9) * 0.05 * k, world.y + k * 0.9, world.z);
      p.sp.scale.setScalar(0.15 + k * 0.45);
      p.sp.material.opacity = Math.sin(k * Math.PI) * 0.22;
    }
  });
}

// Chaque kind dessine le contenu de l'étal. S : Builder (repère de l'étal), G : groupe animé du même repère.
const CONTENT = {
  potion(S, G, r, ctx) {
    // Trois étagères en escalier, pleines de fioles de formes variées
    const forms = [
      (k) => ({ prof: [[0.02, 0], [0.085, 0.02], [0.095, 0.07], [0.07, 0.13], [0.025, 0.165], [0.025, 0.2]], h: 0.2, cork: 0.02 }),
      (k) => ({ prof: [[0.02, 0], [0.05, 0.02], [0.05, 0.2], [0.03, 0.26], [0.03, 0.3]], h: 0.3, cork: 0.02 }),
      (k) => ({ prof: null, h: 0.16, cork: 0.02, box: true }),
      (k) => ({ prof: [[0.02, 0], [0.06, 0.05], [0.02, 0.1], [0.06, 0.16], [0.02, 0.22], [0.02, 0.26]], h: 0.26, cork: 0.02 }),
    ];
    for (const [i, y] of [[0, 1.4], [1, 1.92], [2, 2.44]]) {
      S.box(2.9, 0.05, 0.3, 0, y, -0.7, 'woodDark');
      for (let k = 0; k < 9; k++) {
        const x = -1.25 + k * 0.31 + (r() - 0.5) * 0.04;
        const f = forms[Math.floor(r() * forms.length)](k);
        const key = VIALS[Math.floor(r() * VIALS.length)];
        const z = -0.7 + (r() - 0.5) * 0.08;
        if (f.box) S.box(0.13, f.h, 0.13, x, y + 0.025 + f.h / 2, z, key);
        else S.lathe(f.prof, 8, x, y + 0.025, z, key);
        S.cyl(0.03, 0.03, 0.04, 6, x, y + 0.025 + f.h + 0.02, z, 'plank');
        S.box(0.08, 0.06, 0.005, x, y + 0.1, z + 0.1, 'parchment', 0, 0, 0);
      }
    }
    // Fioles posées sur le comptoir
    for (let k = 0; k < 7; k++) {
      const x = -1.3 + k * 0.42 + (r() - 0.5) * 0.06;
      S.lathe([[0.02, 0], [0.065, 0.02], [0.07, 0.1], [0.025, 0.18], [0.025, 0.2]], 8, x, 1.04, 0.55 + (r() - 0.5) * 0.2, VIALS[k % 5]);
    }
    // Chaudron qui bouillonne, au fond à droite
    S.lathe([[0.2, 0], [0.26, 0.12], [0.28, 0.24], [0.24, 0.28]], 10, 0.95, 1.04, 0.1, 'iron');
    S.cyl(0.25, 0.25, 0.02, 10, 0.95, 1.27, 0.1, 'vialGreen');
    const c = stallToWorld(ctx.slot, 0.95, 0.1);
    steamPlume(ctx.scene, { x: c.x, y: 1.4, z: c.z }, '#b8f0c8', ctx.anims, 4);
    ctx.flame(0.95, 1.5, 0.1, { size: 0.9, color: '#8aff9a', intensity: 0.5, range: 8 });
    // Herbes et champignons suspendus, alambic en cuivre
    S.box(2.6, 0.03, 0.03, 0, 2.5, -0.7, 'woodDark');
    for (let k = 0; k < 6; k++) {
      const x = -1.2 + k * 0.45;
      S.cyl(0.012, 0.012, 0.2, 4, x, 2.4, -0.7, 'rope');
      S.cone(0.09, 0.22, 6, x, 2.28, -0.7, 'herb');
    }
    S.sph(0.08, -1.0, 1.2, 0.4, 'mushroomCap', 1, 0.6, 1, 8, 6);
    S.lathe([[0.1, 0], [0.16, 0.1], [0.12, 0.2], [0.06, 0.26]], 10, -0.2, 1.04, 0.1, 'copper');
    S.cyl(0.02, 0.02, 0.24, 4, 0.0, 1.26, 0.1, 'copper', 0, 0, Math.PI / 2 * 0.5);
  },

  weapon(S, G, r, ctx) {
    // Râtelier d'armes : épées, haches, dagues et masse
    S.box(3.0, 0.08, 0.08, 0, 2.2, -0.9, 'woodDark');
    const hooks = [-1.2, -0.6, 0, 0.6, 1.2];
    hooks.forEach((x, k) => {
      if (k === 2) {                        // épée
        S.box(0.06, 0.95, 0.018, x, 1.85, -0.85, 'steel', 0, 0, 0);
        S.box(0.2, 0.04, 0.04, x, 1.37, -0.85, 'iron');
        S.box(0.04, 0.2, 0.04, x, 1.25, -0.85, 'leather');
        S.sph(0.035, x, 1.14, -0.85, 'iron');
      } else if (k === 1 || k === 3) {        // haches
        S.cyl(0.02, 0.022, 0.9, 6, x, 1.8, -0.85, 'woodDark');
        S.box(0.26, 0.2, 0.03, x + (k === 1 ? 0.08 : -0.08), 2.2, -0.85, 'iron', 0, 0, 0.3);
      } else if (k === 0) {                   // dague
        S.box(0.04, 0.42, 0.012, x, 1.95, -0.85, 'steel');
        S.box(0.12, 0.03, 0.03, x, 1.73, -0.85, 'bronze');
      } else {                                // masse
        S.cyl(0.02, 0.02, 0.6, 6, x, 1.8, -0.85, 'woodDark');
        S.sph(0.09, x, 2.15, -0.85, 'iron');
      }
    });
    // Boucliers peints, au centre du mur
    for (const [x, y] of [[-0.45, 1.35], [0.45, 1.35]]) {
      S.cyl(0.36, 0.36, 0.05, 14, x, y, -0.82, 'redCloth', Math.PI / 2, 0, 0);
      S.box(0.08, 0.5, 0.02, x, y, -0.78, 'gold');
      S.box(0.36, 0.08, 0.02, x, y, -0.78, 'gold');
      S.sph(0.07, x, y, -0.76, 'bronze');
    }
    // Enclume, forge et soufflet sur le comptoir
    // (sur le côté du comptoir, pour ne pas masquer le forgeron derrière)
    S.box(0.5, 0.2, 0.3, -1.2, 1.14, 0.7, 'iron');
    S.box(0.36, 0.14, 0.2, -1.2, 1.31, 0.7, 'iron');
    S.cone(0.09, 0.34, 6, -0.9, 1.25, 0.7, 'iron');
    S.box(0.4, 0.18, 0.28, -1.2, 0.9, 0.7, 'woodDark');
    S.box(0.56, 0.22, 0.44, 0.9, 1.15, 0.6, 'stoneDark');             // foyer
    S.box(0.46, 0.04, 0.34, 0.9, 1.28, 0.6, 'ember');                 // braises
    S.box(0.32, 0.28, 0.12, 0.5, 1.2, 0.4, 'leather');                // soufflet
    S.cyl(0.04, 0.05, 0.22, 6, 0.5, 1.36, 0.7, 'iron');
    // Seau d'eau qui fume
    S.cyl(0.2, 0.18, 0.36, 8, 1.4, 1.22, 0.2, 'woodDark');
    S.cyl(0.18, 0.18, 0.02, 8, 1.4, 1.41, 0.2, 'water');
    // Étincelles : petites lueurs qui scintillent près de l'enclume
    const e = stallToWorld(ctx.slot, -1.2, 0.7);
    const sparks = [];
    for (let k = 0; k < 5; k++) {
      const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: glowTexture(), color: '#ffb050', transparent: true, depthWrite: false, opacity: 0 }));
      sp.scale.setScalar(0.12);
      ctx.scene.add(sp);
      sparks.push(sp);
    }
    ctx.anims.push((t) => {
      sparks.forEach((sp, k) => {
        const u = (t * 2.3 + k * 0.41) % 1;
        const hit = Math.sin(t * 5.1 + k) > 0.92;
        sp.position.set(e.x + Math.sin(k * 3) * 0.1, 1.3 + u * 0.4, e.z + Math.cos(k * 3) * 0.1);
        sp.material.opacity = hit ? (1 - u) * 0.9 : 0;
      });
    });
    ctx.flame(0.9, 1.55, 0.6, { size: 1.2, color: '#ff7a2a', intensity: 1.1, range: 9 });
    ctx.flame(-0.7, 1.4, 0.7, { size: 0.5, color: '#ffa060', intensity: 0.4, range: 5 });
    const w = stallToWorld(ctx.slot, 1.4, 0.2);
    steamPlume(ctx.scene, { x: w.x, y: 1.5, z: w.z }, '#d8d8d8', ctx.anims, 3);
  },

  food(S, G, r, ctx) {
    // Marmite au-dessus d'un petit feu de braises
    S.lathe([[0.22, 0], [0.3, 0.12], [0.33, 0.3], [0.3, 0.36], [0.26, 0.4]], 12, -0.8, 1.02, 0.6, 'iron');
    S.cyl(0.3, 0.3, 0.03, 12, -0.8, 1.42, 0.6, 'iron');
    S.cyl(0.28, 0.28, 0.03, 12, -0.8, 1.32, 0.6, 'meat');
    ctx.flame(-0.8, 1.18, 0.6, { size: 0.9, color: '#ffaa50', intensity: 0.7, range: 7 });
    const c = stallToWorld(ctx.slot, -0.8, 0.6);
    steamPlume(ctx.scene, { x: c.x, y: 1.6, z: c.z }, '#e6e0d0', ctx.anims, 5);
    // Saucisses et jambons suspendus
    S.cyl(0.02, 0.02, 2.0, 4, 0, 2.5, -0.8, 'rope', 0, 0, Math.PI / 2);
    for (let k = 0; k < 7; k++) {
      const x = -1.2 + k * 0.4;
      S.cyl(0.035, 0.035, 0.4, 6, x, 2.2, -0.8, 'meat', 0, 0, Math.PI / 2 * 0.1);
      S.sph(0.15, x + 0.1, 2.0, -0.8, 'meat', 0.8, 1.2, 0.7, 8, 6);
    }
    // Pains ronds en pile, fromages, légumes dans un panier
    for (let k = 0; k < 3; k++) S.sph(0.17, 1.1, 1.13 + k * 0.1, 0.5 + (r() - 0.5) * 0.1, 'bread', 1, 0.55, 1.2, 10, 6);
    S.cyl(0.2, 0.2, 0.1, 12, 0.1, 1.12, 0.9, 'cheese');
    S.cyl(0.2, 0.2, 0.1, 12, -0.05, 1.12, 0.6, 'cheese');
    S.lathe([[0.1, 0], [0.22, 0.1], [0.25, 0.25]], 10, 0.55, 1.04, 1.0, 'sack');
    for (let k = 0; k < 5; k++) S.sph(0.07, 0.4 + (r() - 0.5) * 0.25, 1.22 + (r() * 0.05), 0.9 + (r() - 0.5) * 0.2, k % 2 ? 'apple' : 'herb', 1, 0.9, 1, 8, 6);
    // Broche au-dessus des braises, la viande tourne
    // La broche tourne autour de son axe (x), dans un sous-groupe orienté comme l'étal
    const spit = new THREE.Group();
    const sp0 = stallToWorld(ctx.slot, 1.3, 0.6);
    spit.position.set(sp0.x, 1.5, sp0.z);
    spit.rotation.y = ctx.slot.ry;
    ctx.scene.add(spit);
    const spinner = new THREE.Group();
    spit.add(spinner);
    const b = new Builder('spit');
    b.cyl(0.02, 0.02, 0.9, 6, 0, 0, 0, 'iron', 0, 0, Math.PI / 2);
    b.sph(0.14, 0.15, 0, 0, 'meat', 1.2, 1, 0.9, 10, 8);
    b.sph(0.14, -0.2, 0, 0, 'meat', 1.1, 1, 0.9, 10, 8);
    b.build(spinner);
    ctx.anims.push((t) => { spinner.rotation.x = t * 1.4; });
    ctx.flame(1.3, 1.3, 0.6, { size: 0.7, color: '#ff8a3a', intensity: 0.8, range: 6 });
    S.box(0.8, 0.1, 0.14, 1.3, 1.1, 0.6, 'iron');
    for (let k = 0; k < 3; k++) S.box(0.18, 0.2, 0.05, 1.3 + (k - 1) * 0.5, 1.22, 0.6, 'black');
    // Bols et cruches
    S.lathe([[0.04, 0], [0.11, 0.05], [0.12, 0.1], [0.07, 0.14]], 8, -1.45, 1.04, 0.5, 'woodDark');
    S.lathe([[0.04, 0], [0.09, 0.08], [0.11, 0.2], [0.05, 0.3]], 8, -1.3, 1.04, 0.9, 'copper');
    crate(S, -1.6, 0, 1.1, 0.7, 0.2, 'wood');
  },

  weird(S, G, r, ctx) {
    // Rideau de perles, cartes épinglées, clés, crânes, coffre entrouvert, cage
    for (let k = 0; k < 6; k++) {
      const x = -1.25 + k * 0.5;
      S.cyl(0.005, 0.005, 1.1, 3, x, 2.4, -0.45, 'rope');
      for (let j = 0; j < 7; j++) S.sph(0.035, x, 1.85 + j * 0.09, -0.45, j % 2 ? 'crystal' : 'bronze', 1, 1.2, 1, 6, 4);
    }
    S.box(3.0, 0.02, 0.02, 0, 2.4, -0.45, 'iron');
    for (let k = 0; k < 3; k++) {
      const x = -0.9 + k * 0.9;
      S.box(0.52, 0.7, 0.012, x, 1.7, -0.9, 'parchment', 0, 0, (r() - 0.5) * 0.2);
      S.sph(0.02, x, 1.95, -0.88, 'apple');
    }
    for (let k = 0; k < 6; k++) {
      const x = -1.2 + k * 0.23;
      S.box(0.02, 0.16, 0.02, x, 2.7, -0.9, 'iron');
      S.box(0.05, 0.04, 0.03, x, 2.66, -0.9, 'iron');
      S.cyl(0.03, 0.03, 0.01, 8, x, 2.6, -0.9, 'iron', Math.PI / 2, 0, 0);
    }
    // Crânes sur l'étagère
    S.box(2.2, 0.05, 0.3, 0.05, 1.5, -0.75, 'woodDark');
    for (const x of [-0.8, -0.2, 0.5]) {
      S.sph(0.13, x, 1.7, -0.75, 'bone', 1, 0.95, 1.1, 10, 8);
      S.sph(0.03, x - 0.05, 1.72, -0.6, 'black');
      S.sph(0.03, x + 0.05, 1.72, -0.6, 'black');
    }
    // Boîte à musique et cage avec une créature lumineuse
    S.box(0.36, 0.22, 0.26, -0.9, 1.16, 0.5, 'woodDark');
    S.cyl(0.07, 0.07, 0.06, 8, -0.9, 1.31, 0.5, 'bronze');
    const cage = new THREE.Group();
    const cw = stallToWorld(ctx.slot, 0.95, 0.2);
    cage.position.set(cw.x, 1.04, cw.z);
    cage.rotation.y = ctx.slot.ry;
    ctx.scene.add(cage);
    const cb = new Builder('cage');
    for (let k = 0; k < 8; k++) {
      const a = (k / 8) * Math.PI * 2;
      cb.cyl(0.008, 0.008, 0.42, 4, Math.cos(a) * 0.14, 0.21, Math.sin(a) * 0.14, 'iron');
    }
    cb.cyl(0.15, 0.15, 0.02, 10, 0, 0.42, 0, 'iron');
    cb.cyl(0.15, 0.15, 0.02, 10, 0, 0.0, 0, 'iron');
    cb.build(cage);
    const blob = new THREE.Mesh(new THREE.SphereGeometry(0.06, 10, 8), getMat('crystalViolet'));
    cage.add(blob);
    ctx.anims.push((t) => { blob.position.set(Math.sin(t * 1.3) * 0.05, 0.22 + Math.sin(t * 2.2) * 0.03, Math.cos(t * 0.9) * 0.05); });
    // Coffre entrouvert qui brille
    S.box(0.6, 0.32, 0.4, 0.5, 1.2, 0.6, 'woodDark');
    S.box(0.6, 0.08, 0.04, 0.5, 1.3, 0.8, 'iron');
    S.box(0.56, 0.1, 0.3, 0.5, 1.3, 0.6, 'gold');
    S.sph(0.05, 0.42, 1.38, 0.6, 'crystal', 1, 1, 1, 6, 4);
    ctx.flame(-1.3, 1.9, 0.5, { size: 0.9, color: '#ffd070', intensity: 0.35, range: 6 });
    S.box(0.24, 0.02, 0.32, -0.35, 1.06, 0.9, 'parchment', 0, 0.3, 0);
    S.cyl(0.012, 0.012, 0.18, 4, -0.2, 1.13, 0.9, 'black', 0, 0, Math.PI / 2 * 0.8);
  },

  armor(S, G, r, ctx) {
    // Mannequins avec armures, capes qui flottent, bottes alignées
    for (const x of [-0.9, 0.9]) {
      S.cyl(0.03, 0.03, 2.5, 6, x, 1.25, -0.5, 'woodDark');
      S.box(0.9, 0.04, 0.04, x, 2.35, -0.5, 'woodDark');
      S.lathe([[0.16, 0.2], [0.22, 0.45], [0.2, 0.7], [0.17, 0.82]], 12, x, 0.95, -0.5, 'parchment', 0, 0, 0);
      S.sph(0.13, x, 1.9, -0.5, 'parchment', 1, 1.1, 1, 10, 8);
      S.sph(0.07, x - 0.3, 2.22, -0.5, 'iron');
      S.sph(0.07, x + 0.3, 2.22, -0.5, 'iron');
      S.cyl(0.11, 0.09, 0.14, 10, x, 2.0, -0.5, 'iron');
    }
    // Plastrons, casques et gantelets posés sur le comptoir
    S.lathe([[0.15, 0], [0.22, 0.2], [0.18, 0.34], [0.09, 0.4]], 12, -0.2, 1.04, 0.6, 'iron', 0, 0, 0);
    S.sph(0.16, 0.45, 1.12, 0.6, 'iron', 1, 0.8, 1, 10, 6);
    S.sph(0.16, 0.8, 1.12, 0.6, 'steel', 1, 0.8, 1, 10, 6);
    S.box(0.2, 0.1, 0.16, -0.6, 1.1, 0.8, 'leather');
    S.box(0.2, 0.1, 0.16, -0.36, 1.1, 0.8, 'leather');
    S.box(0.16, 0.2, 0.1, 1.2, 1.14, 0.5, 'leather');
    // Bottes et fourrures
    for (let k = 0; k < 3; k++) {
      S.box(0.22, 0.32, 0.12, -1.2 + k * 0.28, 1.2, 0.55, 'leather', 0, 0, 0);
      S.box(0.22, 0.06, 0.26, -1.2 + k * 0.28, 1.04, 0.66, 'leather');
    }
    S.sph(0.25, 1.2, 1.07, 0.9, 'sack', 1.4, 0.2, 1.1, 10, 6);
    // Capes au mur, qui flottent
    const capes = [];
    for (const [x, col] of [[-1.3, 'redCloth'], [1.0, 'violetCloth']]) {
      const piv = new THREE.Group();
      piv.position.set(x, 2.5, -0.95);
      ctx.grp.add(piv);
      const b = new Builder('cape');
      b.box(0.5, 1.2, 0.02, 0, -0.6, 0, col);
      b.build(piv);
      capes.push(piv);
    }
    ctx.anims.push((t) => { capes.forEach((p, k) => { p.rotation.x = 0.08 + Math.sin(t * 1.4 + k * 2) * 0.06; p.rotation.z = Math.sin(t * 0.9 + k) * 0.05; }); });
    ctx.flame(-1.05, 2.0, 0.2, { size: 0.9, color: '#ffc080', intensity: 0.45, range: 7 });
  },

  gold(S, G, r, ctx) {
    // Balance en laiton, tas de pièces, velours avec gemmes, coffre cerclé, grand registre
    const BX = -1.3;                                                  // balance sur le côté
    S.cyl(0.02, 0.02, 0.9, 6, BX, 1.5, -0.1, 'bronze');
    S.box(0.8, 0.03, 0.03, BX, 1.95, -0.1, 'bronze');
    S.lathe([[0.02, 0], [0.12, 0.02], [0.1, 0.05]], 10, BX - 0.4, 1.55, -0.1, 'bronze');
    S.lathe([[0.02, 0], [0.12, 0.02], [0.1, 0.05]], 10, BX + 0.4, 1.55, -0.1, 'bronze');
    S.cyl(0.003, 0.003, 0.2, 3, BX - 0.4, 1.8, -0.1, 'iron');
    S.cyl(0.003, 0.003, 0.2, 3, BX + 0.4, 1.8, -0.1, 'iron');
    S.lathe([[0.18, 0], [0.2, 0.03], [0.2, 0.05]], 12, BX, 1.04, -0.1, 'bronze');
    // Piles de pièces
    for (const [x, z, n] of [[-1.0, 0.7, 6], [-0.5, 0.45, 9], [0.2, 0.75, 4]]) {
      for (let k = 0; k < n; k++) S.cyl(0.09, 0.09, 0.025, 10, x + (r() - 0.5) * 0.04, 1.06 + k * 0.026, z + (r() - 0.5) * 0.04, 'gold', 0, r() * 3, 0);
    }
    // Pièces éparpillées
    for (let k = 0; k < 18; k++) S.cyl(0.07, 0.07, 0.02, 8, -1.2 + r() * 2.2, 1.06, 0.2 + r() * 0.9, 'gold', (r() - 0.5) * 0.3, r() * 3, 0);
    // Velours et gemmes
    S.box(1.2, 0.02, 0.6, 0.9, 1.07, 0.7, 'violetCloth');
    for (let k = 0; k < 8; k++) S.sph(0.04 + r() * 0.02, 0.5 + r() * 0.8, 1.12, 0.45 + r() * 0.5, k % 2 ? 'crystal' : 'crystalViolet', 1, 1.2, 1, 8, 6);
    // Coffre cerclé de fer
    S.box(0.6, 0.36, 0.44, 1.3, 1.2, -0.2, 'woodDark');
    for (const x of [1.0, 1.3, 1.6]) S.box(0.04, 0.38, 0.46, x, 1.2, -0.2, 'iron');
    S.box(0.06, 0.08, 0.04, 1.3, 1.25, 0.03, 'gold');
    // Grand registre ouvert et plume
    S.box(0.5, 0.03, 0.36, -0.3, 1.06, 0.95, 'parchment', 0, 0.2, 0);
    S.box(0.5, 0.03, 0.36, 0.2, 1.06, 0.95, 'parchment', 0, -0.2, 0);
    S.cyl(0.006, 0.006, 0.3, 4, 0.5, 1.12, 0.9, 'black', 0, 0, Math.PI / 2 * 0.6);
    ctx.flame(0.1, 2.15, 0.95, { size: 0.7, color: '#ffd070', intensity: 0.7, range: 8 });   // au-dessus du visage
    ctx.flame(1.3, 1.45, 0.1, { size: 0.7, color: '#ffd070', intensity: 0.4, range: 5 });
  },

  cloth(S, G, r, ctx) {
    // Étoffes pendues au mur, bouts de tissus empilés, bobines
    const cols = ['redCloth', 'blueCloth', 'greenCloth', 'violetCloth', 'cloth'];
    const drapes = [];
    for (let k = 0; k < 4; k++) {
      const x = -1.3 + k * 0.85;
      const piv = new THREE.Group();
      piv.position.set(x, 2.5, -0.9);
      ctx.grp.add(piv);
      const b = new Builder('drape');
      b.box(0.62, 1.3, 0.02, 0, -0.65, 0, cols[k % cols.length]);
      b.build(piv);
      drapes.push(piv);
    }
    ctx.anims.push((t) => drapes.forEach((p, k) => { p.rotation.x = 0.05 + Math.sin(t * 1.1 + k * 1.7) * 0.05; }));
    for (let k = 0; k < 4; k++) S.cyl(0.16, 0.16, 0.7, 10, -1.1 + k * 0.7, 1.2, 0.7, cols[(k + 2) % cols.length], 0, 0, Math.PI / 2);
    for (let k = 0; k < 5; k++) S.cyl(0.02, 0.02, 0.24, 6, -1.2 + k * 0.25, 1.2, 0.2, 'iron', 0, 0, Math.PI / 2);
    S.box(0.6, 0.3, 0.6, 1.0, 1.2, 0.5, 'sack');
    ctx.flame(0.0, 2.0, 0.2, { size: 0.9, color: '#ffc080', intensity: 0.4, range: 6 });
  },
};

// Construit un étal complet. Retourne les flammes, les animations et l'empreinte.
export function buildStall(B, scene, slot, kind, r) {
  const K = KIND[kind] ?? KIND.cloth;
  const S = B.with(slot.x, 0, slot.z, slot.ry);
  const grp = new THREE.Group();
  grp.position.set(slot.x, 0, slot.z);
  grp.rotation.y = slot.ry;
  scene.add(grp);
  const anims = [];
  const flames = [];
  const ctx = {
    slot, scene, grp, anims,
    flame: (lx, ly, lz, o) => {
      const w = stallToWorld(slot, lx, lz);
      flames.push({ x: w.x, y: ly, z: w.z, ...o });
    },
  };

  // Structure : poteaux penchés, planches du fond, comptoir
  posts(S, r);
  backBoard(S, r, { x0: -1.5, x1: 1.5, y0: 0.05, y1: 2.9, z: -1.1 });
  counter(S, r);
  // Clôture latérale partielle (paravent)
  for (const sx of [-1, 1]) S.box(0.06, 1.3, 2.0, sx * 1.6, 0.7, -0.15, 'plank');

  // Auvent, enseigne, contenu
  awning(grp, S, r, K.awn, anims);
  sign(grp, kind, r, anims);
  // Cordes qui tendent l'auvent
  for (const sx of [-1, 1]) {
    S.bar(sx * 1.85, 2.5, -1.3, sx * 1.8, 2.98, 1.7, 0.02, 'rope');
  }
  CONTENT[kind]?.(S, grp, r, ctx);
  // Lanterne suspendue sous l'auvent, à l'angle de l'allée
  S.cyl(0.005, 0.005, 0.5, 3, 1.45, 2.6, 1.85, 'iron');
  S.box(0.2, 0.24, 0.2, 1.45, 2.3, 1.85, 'glass');
  S.box(0.13, 0.17, 0.13, 1.45, 2.3, 1.85, 'candle');
  S.cone(0.14, 0.1, 6, 1.45, 2.5, 1.85, 'iron');
  ctx.flame(1.45, 2.3, 1.85, { size: 1.0, color: '#ffb060', intensity: 0.5, range: 11 });

  // Ballots au sol, à l'écart de l'allée
  for (const sx of [-1, 1]) {
    const k = r();
    if (k < 0.5) S.sph(0.2, sx * 1.95, 0.2, 0.6, 'sack', 1, 0.8, 1, 8, 6);
    else crate(S, sx * 2.0, 0, 0.1, 0.7, r() * 0.5, 'wood');
  }
  S.sph(0.13, 1.25, 0.12, 2.0, 'sack', 1.2, 0.8, 1.1, 8, 6);

  return { flames, anims, ctx };
}

export { KIND };
