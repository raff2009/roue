// Personnages articulés : silhouettes en révolution (lathe) et membres effilés, tête avec nez, oreilles,
// yeux qui clignent, gestes et idle décalés. Chaque personnage a ses propres matériaux (invisibilité).
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';

const P = (g) => g.toNonIndexed();
const sph = (r, x, y, z, sx = 1, sy = 1, sz = 1) => P(new THREE.SphereGeometry(r, 12, 9).scale(sx, sy, sz).translate(x, y, z));
// Membre effilé qui pend depuis son pivot (sommet à y = 0)
const limb = (rt, rb, h, x = 0, y = 0, z = 0) => P(new THREE.CylinderGeometry(rt, rb, h, 8).translate(x, y - h / 2, z));
const cyl = (rt, rb, h, x, y, z, rx = 0, rz = 0) => {
  const g = new THREE.CylinderGeometry(rt, rb, h, 8);
  g.rotateX(rx); g.rotateZ(rz); g.translate(x, y, z);
  return P(g);
};
const cone = (r, h, x, y, z, rx = 0, rz = 0) => {
  const g = new THREE.ConeGeometry(r, h, 7);
  g.rotateX(rx); g.rotateZ(rz); g.translate(x, y, z);
  return P(g);
};
// Révolution : profil [[rayon, hauteur], ...], puis aplati en profondeur
const lathe = (pts, x, y, z, sz = 1) => {
  const g = new THREE.LatheGeometry(pts.map(([r, h]) => new THREE.Vector2(r, h)), 12);
  g.scale(1, 1, sz); g.translate(x, y, z);
  return P(g);
};

const bins = () => {
  const b = new Map();
  return { b, add(k, g) { if (!b.has(k)) b.set(k, []); b.get(k).push(g); return this; } };
};

function fill(pivot, bn, M) {
  for (const [key, list] of bn.b) {
    if (!list.length) continue;
    pivot.add(new THREE.Mesh(mergeGeometries(list, false), M[key]));
  }
  return pivot;
}

const pivot = (x, y, z) => { const g = new THREE.Group(); g.position.set(x, y, z); return g; };

// o : { race, scale, tunic, legs, skin, hair, hood, cape, scarf, apron, age, armor, robe, belt, eyes }
export function makeCharacter(o = {}) {
  const gob = o.race === 'goblin';
  const s = o.scale ?? 1;
  const legL = (gob ? 0.5 : 0.86) * s;                // hauteur de hanche
  const torsoL = (gob ? 0.4 : 0.62) * s;              // hanche -> épaule
  const shoulderY = legL + torsoL;
  const headR = (gob ? 0.2 : 0.155) * s;
  const lean = gob ? 0.22 : 0.03;                     // gobelins voûtés

  const M = {
    tunic: new THREE.MeshStandardMaterial({ color: o.tunic ?? '#4a3a2a', roughness: 0.92, transparent: true }),
    legs: new THREE.MeshStandardMaterial({ color: o.legs ?? '#2a221c', roughness: 0.92, transparent: true }),
    boots: new THREE.MeshStandardMaterial({ color: '#2a1a10', roughness: 0.75, transparent: true }),
    // Peau : matériau physique avec reflet doux ("sheen") pour un rendu moins plastique
    skin: new THREE.MeshPhysicalMaterial({
      color: o.skin ?? (gob ? '#6f8a4a' : '#c9a07a'), roughness: 0.6, sheen: 0.35,
      sheenColor: new THREE.Color(gob ? '#c8ff9a' : '#ffc8a8'), sheenRoughness: 0.5, transparent: true,
    }),
    hair: new THREE.MeshStandardMaterial({ color: o.age ? '#9a968e' : (o.hair ?? '#2a1c12'), roughness: 0.95, transparent: true }),
    hood: new THREE.MeshStandardMaterial({ color: o.hood ?? o.tunic ?? '#2a1c33', roughness: 0.95, side: THREE.DoubleSide, transparent: true }),
    scarf: new THREE.MeshStandardMaterial({ color: o.scarf ?? '#8a2a2a', roughness: 0.95, transparent: true }),
    apron: new THREE.MeshStandardMaterial({ color: '#cfc3a0', roughness: 0.95, side: THREE.DoubleSide, transparent: true }),
    leather: new THREE.MeshStandardMaterial({ color: '#4a2c18', roughness: 0.7, transparent: true }),
    cape: new THREE.MeshStandardMaterial({ color: o.cape ?? '#5a1418', roughness: 0.95, side: THREE.DoubleSide, transparent: true }),
    eye: new THREE.MeshStandardMaterial({ color: '#1a1a10', emissive: gob ? '#d8ff6a' : '#0a0a0a', emissiveIntensity: gob ? 0.9 : 0.2, transparent: true }),
    iron: new THREE.MeshStandardMaterial({ color: '#6a7078', metalness: 0.5, roughness: 0.5, transparent: true }),
    steel: new THREE.MeshStandardMaterial({ color: '#aab2bb', metalness: 1, roughness: 0.3, transparent: true }),
    black: new THREE.MeshStandardMaterial({ color: '#0c0a0a', roughness: 0.9, transparent: true }),
    sack: new THREE.MeshStandardMaterial({ color: '#8a7450', roughness: 1, transparent: true }),
  };

  const root = new THREE.Group();
  const bob = new THREE.Group();
  root.add(bob);

  // Hanches (pivots des jambes) et partie haute du corps inclinée
  const hipL = pivot(-0.11 * s, legL, 0), hipR = pivot(0.11 * s, legL, 0);
  bob.add(hipL, hipR);
  const lw = new THREE.Group();                       // dos et épaules, à la hauteur de la hanche
  lw.position.y = legL; lw.rotation.x = lean;
  bob.add(lw);

  // Jambes : tubes effilés, bottes arrondies
  fill(hipL, bins().add('legs', limb(0.095 * s, 0.068 * s, legL - 0.08 * s, 0, 0, 0))
    .add('boots', sph(0.09 * s, 0, -legL + 0.05 * s, 0.03 * s, 0.85, 0.55, 1.55)), M);
  fill(hipR, bins().add('legs', limb(0.095 * s, 0.068 * s, legL - 0.08 * s, 0, 0, 0))
    .add('boots', sph(0.09 * s, 0, -legL + 0.05 * s, 0.03 * s, 0.85, 0.55, 1.55)), M);

  // Tronc : révolution avec taille marquée, plus cuirasse ou robe selon le personnage
  const torso = bins();
  torso.add('tunic', lathe([[0.12 * s, 0], [0.19 * s, 0.1 * s], [0.2 * s, 0.24 * s], [0.155 * s, 0.36 * s],
    [0.18 * s, 0.5 * s], [0.19 * s, torsoL - 0.04 * s], [0.12 * s, torsoL]], 0, 0, 0, 0.66));
  torso.add('legs', lathe([[0.1 * s, -0.02], [0.13 * s, 0.1 * s]], 0, 0, 0, 0.7));
  torso.add('leather', sph(0.045 * s, 0.17 * s, 0.1 * s, 0.09 * s, 1, 0.9, 0.8));    // sacoche
  if (o.robe) torso.add('tunic', lathe([[0.19 * s, -0.02], [0.27 * s, 0.4 * s], [0.31 * s, legL * 0.62]], 0, 0, 0, 0.7));
  if (o.apron) torso.add('apron', lathe([[0.15 * s, 0.06], [0.2 * s, 0.45 * s]], 0, 0, 0.1 * s, 0.4));
  if (o.belt) torso.add('leather', cyl(0.205 * s, 0.205 * s, 0.05 * s, 0, 0.12 * s, 0));
  if (o.armor) {
    torso.add('iron', lathe([[0.15 * s, 0.1 * s], [0.22 * s, 0.3 * s], [0.21 * s, torsoL * 0.88]], 0, 0, 0, 0.62));
    torso.add('iron', sph(0.12 * s, -0.25 * s, torsoL - 0.04 * s, 0, 1, 0.7, 1));
    torso.add('iron', sph(0.12 * s, 0.25 * s, torsoL - 0.04 * s, 0, 1, 0.7, 1));
  }
  fill(lw, torso, M);

  // Cou et tête (le pivot tourne pour regarder)
  const head = pivot(0, torsoL + 0.07 * s, 0);
  lw.add(head);
  const hb = bins();
  hb.add('skin', cyl(0.05 * s, 0.06 * s, 0.12 * s, 0, -0.04 * s, 0));
  hb.add('skin', sph(headR, 0, headR * 0.98, 0, 0.9, 1.08, 0.95));
  hb.add('skin', sph(headR * 0.66, 0, headR * 0.32, headR * 0.3, 0.95, 0.7, 0.95));      // mâchoire
  if (gob) {
    hb.add('skin', cone(headR * 0.22, headR * 0.7, 0, headR * 0.92, headR * 0.92, Math.PI / 2 + 0.25, 0));   // nez crochu, vers l'avant et le bas
    hb.add('skin', cone(0.075 * s, 0.36 * s, headR * 0.92, headR * 1.02, -0.02, 0, Math.PI / 2 - 0.35));
    hb.add('skin', cone(0.075 * s, 0.36 * s, -headR * 0.92, headR * 1.02, -0.02, 0, -(Math.PI / 2 - 0.35)));
    hb.add('hair', cone(0.014, 0.28 * s, -0.07, headR * 0.7, -headR * 0.9, -0.4, 0.2));  // mèches
    hb.add('hair', cone(0.014, 0.26 * s, 0.07, headR * 0.7, -headR * 0.9, -0.4, -0.2));
  } else {
    hb.add('hair', sph(headR * 1.04, 0, headR * 1.12, -0.02 * s, 1, 0.74, 1.02));
    hb.add('skin', sph(0.03 * s, headR * 0.95, headR * 0.86, 0, 0.6, 1, 1));           // oreilles
    hb.add('skin', sph(0.03 * s, -headR * 0.95, headR * 0.86, 0, 0.6, 1, 1));
    if (o.age) hb.add('hair', sph(headR * 0.5, 0, headR * 0.3, headR * 0.6, 1, 1.1, 0.5));  // barbe
  }
  if (o.hood) hb.add('hood', sph(headR * 1.16, 0, headR * 1.02, -headR * 0.45, 1, 1.05, 1.05));
  if (o.scarf) hb.add('scarf', cyl(headR * 0.95, headR * 1.05, 0.12 * s, 0, -0.02 * s, 0));
  if (o.armor) hb.add('iron', sph(headR * 1.12, 0, headR * 1.05, 0, 1, 1.06, 1));
  fill(head, hb, M);
  if (o.armor) head.add(new THREE.Mesh(P(new THREE.BoxGeometry(0.16 * s, 0.03 * s, 0.05 * s).translate(0, headR * 1.05, headR * 0.95)), M.black));

  // Yeux : maillages à part, pour pouvoir les fermer (clignement)
  const eyes = [];
  if (o.eyes !== false) {
    for (const side of [-1, 1]) {
      const e = new THREE.Mesh(sph(headR * (gob ? 0.2 : 0.16), side * headR * 0.42, headR * 1.02, headR * (gob ? 0.8 : 0.84)), M.eye);
      head.add(e);
      eyes.push(e);
    }
  }

  // Bras : pivots aux épaules, manche et avant-bras, main à cinq doigts simplifiés
  const arm = (side) => {
    const p = pivot(side * 0.22 * s, torsoL - 0.03 * s, 0);
    lw.add(p);
    const ab = bins();
    ab.add(o.armor ? 'iron' : 'tunic', limb(0.07 * s, 0.056 * s, 0.34 * s, 0, 0, 0));
    ab.add('skin', limb(0.05 * s, 0.04 * s, 0.3 * s, 0, -0.34 * s, 0));
    ab.add('skin', sph(0.058 * s, 0, -0.67 * s, 0, 1, 1.2, 0.7));
    for (const f of [-0.02, 0, 0.02]) ab.add('skin', limb(0.012 * s, 0.008 * s, 0.1 * s, f * s, -0.7 * s, 0.02 * s));
    if (o.armor) ab.add('iron', sph(0.1 * s, 0, -0.02 * s, 0, 1, 0.8, 1));
    fill(p, ab, M);
    return p;
  };
  const shL = arm(-1), shR = arm(1);

  // Cape (pivot dans le dos, pendante)
  const cape = pivot(0, torsoL - 0.04 * s, -0.16 * s);
  lw.add(cape);
  if (o.cape || o.armor) {
    const cb = bins();
    cb.add('cape', P(new THREE.PlaneGeometry(0.5 * s, 0.98 * s, 3, 6).translate(0, -0.49 * s, -0.01)));
    fill(cape, cb, M);
  }

  // Épée du chevalier (main droite)
  if (o.armor) {
    const sw = bins();
    sw.add('steel', P(new THREE.BoxGeometry(0.045 * s, 0.82 * s, 0.02 * s).translate(0, -0.9 * s, 0.1 * s)));
    sw.add('leather', P(new THREE.BoxGeometry(0.06 * s, 0.16 * s, 0.06 * s).translate(0, -0.5 * s, 0.1 * s)));
    fill(shR, sw, M);
  }

  // Sac (porteurs de paniers) : posé sur la main gauche
  const sack = sph(0.11 * s, 0, -0.78 * s, 0.1 * s, 1, 1.1, 0.9);
  const sackMesh = new THREE.Mesh(sack, M.sack);
  sackMesh.visible = !!o.carry;
  shL.add(sackMesh);

  const ch = {
    root, bob, lean: lw, head, eyes, hipL, hipR, shL, shR, cape, mats: Object.values(M),
    phase: Math.random() * 6.28, off: Math.random() * 10, legL, torsoL, shoulderY, seated: false,
    idle: o.idle ?? 'breathe', act: 0, wave: false, point: false,
    blinkT: 1 + Math.random() * 3, blinkDur: 0,
  };
  root.userData.character = ch;
  return ch;
}

// Anime le personnage : vitesse 0..1 (marche), temps t, dt en secondes
export function pose(ch, t, speed = 0, dt = 0) {
  ch.phase += dt * speed * 7.5;
  const k = ch.off;
  // Clignement des yeux
  ch.blinkT -= dt;
  if (ch.blinkT <= 0) { ch.blinkDur = 0.14; ch.blinkT = 2 + Math.random() * 3.5; }
  if (ch.blinkDur > 0) ch.blinkDur -= dt;
  const closed = ch.blinkDur > 0 ? 0.1 : 1;
  for (const e of ch.eyes) e.scale.y = closed;

  if (!ch.seated) {
    const sw = Math.sin(ch.phase) * 0.7 * speed;
    ch.hipL.rotation.x = sw;
    ch.hipR.rotation.x = -sw;
    ch.bob.position.y = Math.abs(Math.cos(ch.phase)) * 0.04 * speed + Math.sin(t * 2.1 + k) * 0.01;
    // Bras : balancement en marchant, sinon petits gestes d'idle décalés dans le temps
    let lx = -sw * 0.75, rx = sw * 0.75, lz = 0.04, rz = -0.04;
    if (speed < 0.05) {
      if (ch.idle === 'wipe') { rx = -0.9 + Math.sin(t * 2.2 + k) * 0.3; rz = -0.08; }
      else if (ch.idle === 'count') { rx = -1.05; rz = -0.25 + Math.sin(t * 3 + k) * 0.05; }
      else if (ch.idle === 'stir') { rx = -1.0 + Math.sin(t * 2.4 + k) * 0.25; lx = -1.0 + Math.sin(t * 2.4 + k + 1.3) * 0.25; }
      else if (ch.idle === 'hammer') { rx = -1.3 + Math.max(0, Math.sin(t * 4.6 + k)) * 0.9; }
      else if (ch.idle === 'scratch') {
        const on = Math.sin(t * 0.37 + k) > 0.55;
        rx = on ? -2.4 + Math.sin(t * 9 + k) * 0.25 : 0.05;
      }
      else { lx = Math.sin(t * 1.3 + k) * 0.04; rx = Math.sin(t * 1.1 + k) * 0.04; }
    }
    if (ch.wave) { rx = -2.25; rz = 0.35 + Math.sin(t * 9 + k) * 0.35; }
    if (ch.point) { rx = -1.45; rz = 0.05; }
    ch.shL.rotation.x = lx; ch.shL.rotation.z = lz;
    ch.shR.rotation.x = rx; ch.shR.rotation.z = rz;
    if (ch.idle === 'look' && speed < 0.05) ch.head.rotation.y = Math.sin(t * 0.45 + k) * 0.55;
    else ch.head.rotation.y = Math.sin(t * 0.7 + k) * 0.08;
  } else {
    ch.bob.position.y = Math.sin(t * 2.1 + k) * 0.008;
    ch.head.rotation.y = Math.sin(t * 0.5 + k) * 0.35;
  }
  ch.cape.rotation.x = 0.1 + speed * 0.3 + Math.sin(t * 2.2 + ch.phase * 0.2) * 0.06;
}

// Opacité de tout le personnage (invisibilité)
export function setOpacity(ch, a) {
  for (const m of ch.mats) m.opacity = a;
}
