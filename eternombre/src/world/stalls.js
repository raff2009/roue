// Étals du marché : chacun a sa structure (poteaux et planches irréguliers), son auvent qui flotte, son enseigne
// (titre et sous-titre sculptés) qui se balance, et son contenu propre, dessiné par un module de world/stallKinds/.
import * as THREE from 'three';
import { Builder } from '../engine/geom.js';
import { getMat } from '../engine/materials.js';
import { signTexture } from '../engine/textures.js';
import { crate } from '../engine/props.js';
import { stallToWorld } from '../config.js';
import * as potion from './stallKinds/potion.js';
import * as weapon from './stallKinds/weapon.js';
import * as food from './stallKinds/food.js';
import * as weird from './stallKinds/weird.js';
import * as armor from './stallKinds/armor.js';
import * as gold from './stallKinds/gold.js';
import * as cloth from './stallKinds/cloth.js';
import * as meat from './stallKinds/meat.js';
import * as bow from './stallKinds/bow.js';
import * as rune from './stallKinds/rune.js';

// Fond de l'enseigne et teinte de l'auvent, par type d'étal
const KIND = {
  potion: { bg: '#2a1a2e', awn: 'awnNavy' },
  weapon: { bg: '#3a2a22', awn: 'awnRed' },
  food: { bg: '#4a2e18', awn: 'awnRed' },
  weird: { bg: '#1c1b24', awn: 'awnNavy' },
  armor: { bg: '#243044', awn: 'awnRed' },
  gold: { bg: '#4a3a18', awn: 'awnNavy' },
  cloth: { bg: '#3a2a3a', awn: 'awnRed' },
  meat: { bg: '#4a1e1a', awn: 'awnRed' },
  bow: { bg: '#2e3a22', awn: 'awnGreen' },
  rune: { bg: '#1e1838', awn: 'awnPurple' },
};

// Contenu de chaque type d'étal : fonction dress(S, ctx, r), S = repère de l'étal, ctx = lumières et animations
const CONTENT = {
  potion: potion.dress,
  weapon: weapon.dress,
  food: food.dress,
  weird: weird.dress,
  armor: armor.dress,
  gold: gold.dress,
  cloth: cloth.dress,
  meat: meat.dress,
  bow: bow.dress,
  rune: rune.dress,
};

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

// Auvent : toile qui flotte (géométrie animée) et pièces de rapiéçage, cousues sur la même déformation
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

// Enseigne en bois : titre et sous-titre sculptés, cadre clouté, suspendue par deux chaînes, qui se balance
function hangSign(group, [title, subtitle], K, r, anims) {
  const tex = signTexture([], { title, subtitle, bg: K.bg, fg: '#efdca8', w: 768, h: 256, border: '#1e1008' });
  // Enseigne éclairée de l'intérieur : la lanterne est derrière le plan, la face avant resterait sombre
  const mat = new THREE.MeshStandardMaterial({
    map: tex, emissiveMap: tex, emissive: '#ffffff', emissiveIntensity: 0.3, roughness: 0.85, side: THREE.DoubleSide,
  });
  const piv = new THREE.Group();
  piv.position.set(0, 2.62, 1.95); // sous le bord de l'auvent (qui descend à environ 2,71 m à cet endroit)
  group.add(piv);
  const board = new THREE.Mesh(new THREE.PlaneGeometry(1.9, 0.63), mat);
  board.position.set(0, -0.32, 0);
  piv.add(board);
  const frame = new Builder('signframe');
  frame.box(1.98, 0.05, 0.05, 0, 0.012, 0, 'woodDark');
  frame.box(1.98, 0.05, 0.05, 0, -0.645, 0, 'woodDark');
  frame.box(0.05, 0.68, 0.05, -0.975, -0.33, 0, 'woodDark');
  frame.box(0.05, 0.68, 0.05, 0.975, -0.33, 0, 'woodDark');
  for (const x of [-0.7, 0.7]) frame.add(new THREE.CylinderGeometry(0.01, 0.01, 0.14, 4).translate(x, 0.07, 0), 'iron');
  frame.build(piv);
  const ph = r() * 6.28;
  anims.push((t) => { piv.rotation.z = Math.sin(t * 0.9 + ph) * 0.045; piv.rotation.x = Math.sin(t * 0.6 + ph * 0.5) * 0.015; });
}

// Construit un étal complet : structure, auvent, enseigne et contenu.
// sign = [titre, sous-titre] de l'enseigne. Retourne les flammes, les animations, le contexte,
// et le coup de marteau (forge) quand le contenu en fournit un.
export function buildStall(B, scene, slot, kind, r, sign = ['', '']) {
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

  // Structure : poteaux penchés, planches du fond, comptoir, paravents latéraux
  posts(S, r);
  backBoard(S, r, { x0: -1.5, x1: 1.5, y0: 0.05, y1: 2.9, z: -1.1 });
  counter(S, r);
  for (const sx of [-1, 1]) S.box(0.06, 1.3, 2.0, sx * 1.6, 0.7, -0.15, 'plank');

  // Auvent, enseigne, cordes qui tendent l'auvent
  awning(grp, S, r, K.awn, anims);
  hangSign(grp, sign, K, r, anims);
  for (const sx of [-1, 1]) S.bar(sx * 1.85, 2.5, -1.3, sx * 1.8, 2.98, 1.7, 0.02, 'rope');

  // Contenu propre à l'étal
  const out = CONTENT[kind]?.(S, ctx, r) ?? {};

  // Lanterne suspendue sous l'auvent, à l'angle de l'allée
  S.cyl(0.005, 0.005, 0.5, 3, 1.45, 2.6, 1.85, 'iron');
  S.box(0.2, 0.24, 0.2, 1.45, 2.3, 1.85, 'glass');
  S.box(0.13, 0.17, 0.13, 1.45, 2.3, 1.85, 'candle');
  S.cone(0.14, 0.1, 6, 1.45, 2.5, 1.85, 'iron');
  ctx.flame(1.45, 2.3, 1.85, { size: 1.0, color: '#ffb060', intensity: 0.5, range: 11 });

  // Ballots et caisses au sol, à l'écart de l'allée
  for (const sx of [-1, 1]) {
    if (r() < 0.5) S.sph(0.2, sx * 1.95, 0.2, 0.6, 'sack', 1, 0.8, 1, 8, 6);
    else crate(S, sx * 2.0, 0, 0.1, 0.7, r() * 0.5, 'wood');
  }
  S.sph(0.13, 1.25, 0.12, 2.0, 'sack', 1.2, 0.8, 1.1, 8, 6);

  return { flames, anims, ctx, strike: out.strike ?? null };
}

export { KIND };
