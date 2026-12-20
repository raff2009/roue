// Personnages articulés : silhouettes en révolution (lathe) et membres effilés, tête avec nez, oreilles,
// yeux qui clignent, gestes et idle décalés, accessoires des marchands (chapeau, lunettes, bâton, arc...).
// Chaque personnage a ses propres matériaux (invisibilité, lame du chevalier qui change avec la forge).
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
const box = (w, h, d, x, y, z) => P(new THREE.BoxGeometry(w, h, d).translate(x, y, z));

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

// o : { race, scale, tunic, legs, skin, hair, hood, cape, scarf, apron, age, armor, robe, belt, eyes, carry, idle,
//       hat, glasses, prop ('staff'|'cleaver'|'hammer'|'bow'), quiver, beard ('short'|'long'), blind, elf,
//       tophat, teeth, vest, belly }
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
    hair: new THREE.MeshStandardMaterial({ color: o.hair ?? (o.age ? '#9a968e' : '#2a1c12'), roughness: 0.95, transparent: true }),
    hood: new THREE.MeshStandardMaterial({ color: o.hood ?? o.tunic ?? '#2a1c33', roughness: 0.95, side: THREE.DoubleSide, transparent: true }),
    scarf: new THREE.MeshStandardMaterial({ color: o.scarf ?? '#8a2a2a', roughness: 0.95, transparent: true }),
    apron: new THREE.MeshStandardMaterial({ color: '#cfc3a0', roughness: 0.95, side: THREE.DoubleSide, transparent: true }),
    leather: new THREE.MeshStandardMaterial({ color: '#4a2c18', roughness: 0.7, transparent: true }),
    cape: new THREE.MeshStandardMaterial({ color: o.cape ?? '#5a1418', roughness: 0.95, side: THREE.DoubleSide, transparent: true }),
    eye: new THREE.MeshStandardMaterial({
      color: o.blind ? '#d8d8e0' : '#1a1a10', emissive: o.blind ? '#000000' : gob ? '#d8ff6a' : '#0a0a0a',
      emissiveIntensity: gob ? 0.9 : 0.2, transparent: true,
    }),
    iron: new THREE.MeshStandardMaterial({ color: '#6a7078', metalness: 0.5, roughness: 0.5, transparent: true }),
    blade: new THREE.MeshStandardMaterial({ color: '#aab2bb', metalness: 1, roughness: 0.3, transparent: true }),
    bladeDark: new THREE.MeshStandardMaterial({ color: '#6a7078', metalness: 0.9, roughness: 0.4, transparent: true }),
    black: new THREE.MeshStandardMaterial({ color: '#0c0a0a', roughness: 0.9, transparent: true }),
    sack: new THREE.MeshStandardMaterial({ color: '#8a7450', roughness: 1, transparent: true }),
    hat: new THREE.MeshStandardMaterial({ color: o.hat ?? '#2a2238', roughness: 0.9, side: THREE.DoubleSide, transparent: true }),
    gold: new THREE.MeshStandardMaterial({ color: '#c9a24a', metalness: 1, roughness: 0.3, transparent: true }),
    wood: new THREE.MeshStandardMaterial({ color: '#5a3a22', roughness: 0.85, transparent: true }),
    glow: new THREE.MeshStandardMaterial({ color: '#48e6ff', emissive: '#48e6ff', emissiveIntensity: 1.4, transparent: true }),
    foam: new THREE.MeshStandardMaterial({ color: '#efe6c8', roughness: 0.9, transparent: true }),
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

  // Tronc : révolution avec taille marquée, plus cuirasse, robe, ventre ou gilet selon le personnage
  const torso = bins();
  torso.add('tunic', lathe([[0.12 * s, 0], [0.19 * s, 0.1 * s], [0.2 * s, 0.24 * s], [0.155 * s, 0.36 * s],
    [0.18 * s, 0.5 * s], [0.19 * s, torsoL - 0.04 * s], [0.12 * s, torsoL]], 0, 0, 0, 0.66));
  torso.add('legs', lathe([[0.1 * s, -0.02], [0.13 * s, 0.1 * s]], 0, 0, 0, 0.7));
  torso.add('leather', sph(0.045 * s, 0.17 * s, 0.1 * s, 0.09 * s, 1, 0.9, 0.8));    // sacoche
  if (o.robe) torso.add('tunic', lathe([[0.19 * s, -0.02], [0.27 * s, 0.4 * s], [0.31 * s, legL * 0.62]], 0, 0, 0, 0.7));
  if (o.apron) torso.add('apron', lathe([[0.15 * s, 0.06], [0.2 * s, 0.45 * s]], 0, 0, 0.1 * s, 0.4));
  if (o.belt) torso.add('leather', cyl(0.205 * s, 0.205 * s, 0.05 * s, 0, 0.12 * s, 0));
  if (o.belly) torso.add('tunic', sph(0.21 * s, 0, torsoL * 0.42, 0.07 * s, 1, 1.05, 0.85));
  if (o.vest) {                                                                       // gilet à poches
    torso.add('leather', box(0.05 * s, 0.05 * s, 0.02 * s, -0.1 * s, torsoL * 0.5, 0.2 * s));
    torso.add('leather', box(0.05 * s, 0.05 * s, 0.02 * s, 0.1 * s, torsoL * 0.5, 0.2 * s));
    torso.add('gold', cyl(0.004 * s, 0.004 * s, 0.14 * s, 0, torsoL * 0.62, 0.21 * s, 0, Math.PI / 2));   // chaîne de montre
  }
  if (o.quiver) {                                                                     // carquois dans le dos
    torso.add('leather', cyl(0.045 * s, 0.05 * s, 0.42 * s, 0, torsoL * 0.62, -0.22 * s, 0.35, 0));
    for (const dx of [-0.02, 0, 0.02]) torso.add('wood', cyl(0.007 * s, 0.007 * s, 0.34 * s, dx * s, torsoL * 0.95, -0.3 * s + dx * s * 2, 0.35, 0));
  }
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
    if (o.elf) {                                                                        // oreilles pointues d'elfe
      hb.add('skin', cone(0.035 * s, 0.2 * s, headR * 1.05, headR * 1.0, 0, 0, -Math.PI / 2));
      hb.add('skin', cone(0.035 * s, 0.2 * s, -headR * 1.05, headR * 1.0, 0, 0, Math.PI / 2));
    }
    if (o.age) hb.add('hair', sph(headR * 0.5, 0, headR * 0.3, headR * 0.6, 1, 1.1, 0.5));  // barbe courte
  }
  if (o.beard === 'short') hb.add('hair', sph(headR * 0.5, 0, headR * 0.3, headR * 0.6, 1, 1.1, 0.5));
  if (o.moustache) hb.add('hair', sph(headR * 0.36, 0, headR * 0.6, headR * 0.92, 1.6, 0.32, 0.5));   // moustache épaisse
  if (o.beard === 'long') hb.add('hair', cone(headR * 0.42, headR * 1.5, 0, -headR * 0.72, headR * 0.3, Math.PI));
  if (o.hood) hb.add('hood', sph(headR * 1.16, 0, headR * 1.02, -headR * 0.45, 1, 1.05, 1.05));
  if (o.scarf) hb.add('scarf', cyl(headR * 0.95, headR * 1.05, 0.12 * s, 0, -0.02 * s, 0));
  if (o.armor) hb.add('iron', sph(headR * 1.12, 0, headR * 1.05, 0, 1, 1.06, 1));
  if (o.hat) {                                                                          // chapeau pointu d'alchimiste
    hb.add('hat', cyl(0.25 * s, 0.25 * s, 0.025 * s, 0, headR * 1.92, 0));
    hb.add('hat', cone(0.22 * s, 0.62 * s, 0.02 * s, headR * 1.92 + 0.31 * s, 0, 0, 0.12));
  }
  if (o.tophat) {                                                                        // haut-de-forme, trop grand
    hb.add('black', cyl(0.16 * s, 0.16 * s, 0.3 * s, 0, headR * 1.95 + 0.15 * s, 0));
    hb.add('black', cyl(0.25 * s, 0.25 * s, 0.025 * s, 0, headR * 1.95 + 0.02 * s, 0));
  }
  fill(head, hb, M);
  if (o.armor) head.add(new THREE.Mesh(P(new THREE.BoxGeometry(0.16 * s, 0.03 * s, 0.05 * s).translate(0, headR * 1.05, headR * 0.95)), M.black));
  if (o.glasses) {                                                                       // lunettes rondes, cerclées d'or
    const ring = (x) => P(new THREE.TorusGeometry(0.045 * s, 0.008 * s, 4, 10).translate(x, headR * 1.02, headR * 0.96));
    fill(head, bins().add('gold', ring(-0.075 * s)).add('gold', ring(0.075 * s)), M);
  }
  if (o.teeth) {                                                                         // dents en or
    fill(head, bins().add('gold', box(0.03 * s, 0.025 * s, 0.012 * s, -0.025 * s, headR * 0.36, headR * 0.98))
      .add('gold', box(0.03 * s, 0.025 * s, 0.012 * s, 0.025 * s, headR * 0.36, headR * 0.98)), M);
  }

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

  // Accessoires tenus en main : bâton, couperet, marteau, arc
  if (o.prop === 'staff') {
    const pb = bins();
    pb.add('wood', cyl(0.02 * s, 0.025 * s, 2.0 * s, 0, -0.6 * s, 0.03 * s));
    pb.add('glow', sph(0.07 * s, 0, 0.45 * s, 0.03 * s));
    fill(shR, pb, M);
  }
  if (o.prop === 'cleaver') {
    const pb = bins();
    pb.add('bladeDark', box(0.04 * s, 0.22 * s, 0.02 * s, 0, -0.84 * s, 0.03 * s));
    pb.add('wood', box(0.04 * s, 0.12 * s, 0.04 * s, 0, -0.68 * s, 0));
    fill(shR, pb, M);
  }
  if (o.prop === 'hammer') {
    const pb = bins();
    pb.add('iron', box(0.14 * s, 0.08 * s, 0.08 * s, 0, -0.8 * s, 0));
    pb.add('wood', cyl(0.018 * s, 0.018 * s, 0.32 * s, 0, -0.6 * s, 0));
    fill(shR, pb, M);
  }
  if (o.prop === 'bow') {
    const pb = bins();
    pb.add('wood', P(new THREE.TorusGeometry(0.42 * s, 0.014 * s, 4, 14, Math.PI).rotateZ(-Math.PI / 2).rotateY(-Math.PI / 2).translate(0, -0.75 * s, 0.05 * s)));
    pb.add('gold', box(0.006 * s, 0.84 * s, 0.006 * s, 0, -0.75 * s, 0));
    fill(shL, pb, M);
  }

  if (o.prop === 'mug') {                                                              // chope de bière, en main droite
    const pb = bins();
    pb.add('wood', cyl(0.045 * s, 0.04 * s, 0.11 * s, 0, -0.74 * s, 0.04 * s));
    pb.add('foam', sph(0.042 * s, 0, -0.68 * s, 0.04 * s, 1, 0.5, 1));
    fill(shR, pb, M);
  }
  if (o.prop === 'lute') {                                                             // luth, en main gauche
    const pb = bins();
    pb.add('wood', sph(0.13 * s, 0, -0.36 * s, 0.05 * s, 1, 1.2, 0.35));
    pb.add('wood', box(0.03 * s, 0.5 * s, 0.025 * s, 0, -0.8 * s, 0.05 * s));
    pb.add('gold', box(0.02 * s, 0.02 * s, 0.03 * s, 0, -1.05 * s, 0.05 * s));
    fill(shL, pb, M);
  }
  if (o.prop === 'tray') {                                                             // plateau de service, chopes dessus
    const pb = bins();
    pb.add('wood', box(0.38 * s, 0.025 * s, 0.28 * s, 0, -0.78 * s, 0.12 * s));
    for (const dx of [-0.1, 0.07]) pb.add('foam', cyl(0.04 * s, 0.04 * s, 0.1 * s, dx * s, -0.7 * s, 0.12 * s));
    fill(shL, pb, M);
  }

  // Sac (porteurs de paniers) : posé sur la main gauche
  const sack = sph(0.11 * s, 0, -0.78 * s, 0.1 * s, 1, 1.1, 0.9);
  const sackMesh = new THREE.Mesh(sack, M.sack);
  sackMesh.visible = !!o.carry;
  shL.add(sackMesh);

  // Cape (pivot dans le dos, pendante)
  const cape = pivot(0, torsoL - 0.04 * s, -0.16 * s);
  lw.add(cape);
  if (o.cape || o.armor) {
    const cb = bins();
    cb.add('cape', P(new THREE.PlaneGeometry(0.5 * s, 0.98 * s, 3, 6).translate(0, -0.49 * s, -0.01)));
    fill(cape, cb, M);
  }

  // Épée du chevalier (main droite) : sa lame change avec la forge (voir player.setBlade)
  let bladeGlow = null;
  if (o.armor) {
    const sw = bins();
    sw.add('blade', P(new THREE.BoxGeometry(0.045 * s, 0.82 * s, 0.02 * s).translate(0, -0.9 * s, 0.1 * s)));
    sw.add('leather', P(new THREE.BoxGeometry(0.06 * s, 0.16 * s, 0.06 * s).translate(0, -0.5 * s, 0.1 * s)));
    fill(shR, sw, M);
    // Gravure : fine bande lumineuse sur la lame, visible à partir du niveau +3 ou avec une rune
    bladeGlow = new THREE.Mesh(P(new THREE.BoxGeometry(0.012 * s, 0.7 * s, 0.006 * s).translate(0, -0.92 * s, 0.112 * s)),
      new THREE.MeshStandardMaterial({ color: '#ff8a2a', emissive: '#ff8a2a', emissiveIntensity: 0, transparent: true }));
    bladeGlow.visible = false;
    shR.add(bladeGlow);
  }

  // Animation et regard : les marchands gardent les yeux ouverts
  const ch = {
    root, bob, lean: lw, head, eyes, hipL, hipR, shL, shR, cape, mats: Object.values(M),
    phase: Math.random() * 6.28, off: Math.random() * 10, legL, torsoL, shoulderY, seated: false,
    idle: o.idle ?? 'breathe', act: 0, wave: false, point: false, pocketT: 0,
    blinkT: 1 + Math.random() * 3, blinkDur: 0,
    blade: M.blade, bladeGlow,
  };
  root.userData.character = ch;
  return ch;
}

// Gestes à l'arrêt : a = { lx, rx, lz, rz } (rotations des bras), modifié en place.
// Debout comme assis ; les gestes d'auberge (trinquer, rire, bras de fer, dés, chant, luth, sommeil) sont ici.
const ARM_IDLE = {
  wipe: (a, t, k) => { a.rx = -0.9 + Math.sin(t * 2.2 + k) * 0.3; a.rz = -0.08; },
  count: (a, t, k) => { a.rx = -1.05; a.rz = -0.25 + Math.sin(t * 3 + k) * 0.05; },
  stir: (a, t, k) => { a.rx = -1.0 + Math.sin(t * 2.4 + k) * 0.25; a.lx = -1.0 + Math.sin(t * 2.4 + k + 1.3) * 0.25; },
  hammer: (a, t, k) => { a.rx = -1.3 + Math.max(0, Math.sin(t * 4.6 + k)) * 0.9; },
  scratch: (a, t, k) => { const on = Math.sin(t * 0.37 + k) > 0.55; a.rx = on ? -2.4 + Math.sin(t * 9 + k) * 0.25 : 0.05; },
  brew: (a, t, k) => { a.rx = -0.9 + Math.sin(t * 1.6 + k) * 0.25; a.lx = -0.3; },
  chop: (a, t, k) => { a.rx = -1.9 + Math.max(0, Math.sin(t * 3.2 + k)) * 1.5; a.lx = -0.2; },
  string: (a, t, k) => { a.rx = -0.9 + Math.sin(t * 0.9 + k) * 0.2; a.lx = -1.2 + Math.sin(t * 0.5 + k) * 0.05; },
  rune: (a, t) => { a.lx = -1.4 + Math.sin(t * 0.8) * 0.15; a.rx = -1.4 + Math.sin(t * 0.8 + 1.5) * 0.15; },
  pour: (a, t, k) => { a.rx = -0.9 + Math.sin(t * 0.7 + k) * 0.15; a.rz = -0.1; a.lx = -0.5 + Math.sin(t * 2.4 + k) * 0.3; },
  toast: (a, t, k) => { const up = Math.max(0, Math.sin(t * 1.3 + k)); a.rx = -0.8 - up * 1.9; a.rz = -0.1; a.lx = -0.5; },
  cheer: (a, t, k) => { const w = Math.sin(t * 5 + k) * 0.15; a.rx = -2.7 + w; a.lx = -2.7 - w; a.rz = -0.3; a.lz = 0.3; },
  laugh: (a, t, k) => { a.rx = -0.4 + Math.sin(t * 9 + k) * 0.2; a.lx = -0.4; },
  sing: (a, t, k) => { a.rx = -1.9 + Math.sin(t * 2.6 + k) * 0.5; a.lx = -0.3; a.rz = -0.3; },
  dice: (a, t, k) => { a.rx = -1.2 - Math.max(0, Math.sin(t * 5.5 + k)) * 1.1; a.lx = -0.4; },
  lute: (a, t, k) => { a.rx = -1.2 + Math.sin(t * 9 + k) * 0.2; a.lx = -0.9; },
  arm: (a, t, k) => { a.rx = -1.4 + Math.sin(t * 5 + k) * 0.25; a.lx = -1.4 - Math.sin(t * 5 + k) * 0.25; },
  sleep: (a) => { a.rx = 0.25; a.lx = 0.2; },
  drink: (a, t, k) => { const up = Math.max(0, Math.sin(t * 0.9 + k)); a.rx = -0.9 - up * 1.4; a.rz = -0.1; },
  talk: (a, t, k) => { a.rx = -0.9 + Math.sin(t * 3.1 + k) * 0.3; a.lx = -0.6 + Math.sin(t * 2.3 + k + 1) * 0.25; a.rz = -0.1; },
  breathe: (a, t, k) => { a.rx = Math.sin(t * 1.1 + k) * 0.04; a.lx = Math.sin(t * 1.3 + k) * 0.04; },
};

// Anime le personnage : vitesse 0..1 (marche), temps t, dt en secondes.
// ch.pocketT > 0 : le marchand range une pièce dans sa poche (achat).
export function pose(ch, t, speed = 0, dt = 0) {
  ch.phase += dt * speed * 7.5;
  const k = ch.off;
  // Clignement des yeux
  ch.blinkT -= dt;
  if (ch.blinkT <= 0) { ch.blinkDur = 0.14; ch.blinkT = 2 + Math.random() * 3.5; }
  if (ch.blinkDur > 0) ch.blinkDur -= dt;
  const closed = ch.blinkDur > 0 ? 0.1 : 1;
  for (const e of ch.eyes) e.scale.y = closed;
  const still = speed < 0.05;
  const idle = ch.idle;

  // Remise à zéro des mouvements de tête et de corps (chaque geste les reprend)
  ch.head.rotation.x = 0;
  ch.head.rotation.z = 0;
  ch.bob.position.x = 0;

  if (!ch.seated) {
    const sw = Math.sin(ch.phase) * 0.7 * speed;
    ch.hipL.rotation.x = sw;
    ch.hipR.rotation.x = -sw;
    ch.bob.position.y = Math.abs(Math.cos(ch.phase)) * 0.04 * speed + Math.sin(t * 2.1 + k) * 0.01;
    // Bras : balancement en marchant, sinon petits gestes d'idle décalés dans le temps
    const a = { lx: -sw * 0.75, rx: sw * 0.75, lz: 0.04, rz: -0.04 };
    if (still) {
      const f = ARM_IDLE[idle];
      if (f) f(a, t, k); else { a.lx = Math.sin(t * 1.3 + k) * 0.04; a.rx = Math.sin(t * 1.1 + k) * 0.04; }
    }
    if (ch.wave) { a.rx = -2.25; a.rz = 0.35 + Math.sin(t * 9 + k) * 0.35; }
    if (ch.point) { a.rx = -1.45; a.rz = 0.05; }
    if (ch.pocketT > 0) { ch.pocketT -= dt; a.rx = -0.6; a.rz = 0.45; ch.head.rotation.x = 0.12; }
    ch.shL.rotation.x = a.lx; ch.shL.rotation.z = a.lz;
    ch.shR.rotation.x = a.rx; ch.shR.rotation.z = a.rz;
    if (idle === 'laugh' && still) { ch.bob.position.x = Math.sin(t * 14 + k) * 0.012; ch.head.rotation.x = Math.sin(t * 10 + k) * 0.08; }
    if (idle === 'look' && still) ch.head.rotation.y = Math.sin(t * 0.45 + k) * 0.55;
    else if (idle === 'brew' && still) ch.head.rotation.y = -0.45 + Math.sin(t * 0.7 + k) * 0.12;
    else if (idle === 'rune' && still) ch.head.rotation.y = Math.sin(t * 0.4 + k) * 0.2;
    else if (idle === 'sing' && still) { ch.head.rotation.y = Math.sin(t * 0.8 + k) * 0.3; ch.head.rotation.z = Math.sin(t * 1.6 + k) * 0.12; }
    else ch.head.rotation.y = Math.sin(t * 0.7 + k) * 0.08;
  } else {
    // Assis : coudes sur la table, gestes de la tablée
    ch.bob.position.y = Math.sin(t * 2.1 + k) * 0.008;
    const a = { lx: -1.15, rx: -1.15, lz: 0.08, rz: -0.08 };
    if (still) {
      const f = ARM_IDLE[idle];
      if (f) f(a, t, k); else a.rx += Math.sin(t * 1.1 + k) * 0.03;
    }
    if (ch.pocketT > 0) { ch.pocketT -= dt; a.rx = -0.6; a.rz = 0.45; ch.head.rotation.x = 0.12; }
    ch.shL.rotation.x = a.lx; ch.shL.rotation.z = a.lz;
    ch.shR.rotation.x = a.rx; ch.shR.rotation.z = a.rz;
    if (idle === 'sleep') ch.head.rotation.x = 0.95 + Math.sin(t * 1.1 + k) * 0.02;   // tête sur les bras
    if (idle === 'laugh') { ch.bob.position.x = Math.sin(t * 14 + k) * 0.012; ch.head.rotation.x = Math.sin(t * 10 + k) * 0.08; }
    if (idle === 'sing') ch.head.rotation.z = Math.sin(t * 1.6 + k) * 0.12;
    ch.head.rotation.y = idle === 'sleep' ? 0.2 : Math.sin(t * 0.5 + k) * 0.35;
  }
  ch.cape.rotation.x = 0.1 + speed * 0.3 + Math.sin(t * 2.2 + ch.phase * 0.2) * 0.06;
}

// Opacité de tout le personnage (invisibilité)
export function setOpacity(ch, a) {
  for (const m of ch.mats) m.opacity = a;
}
