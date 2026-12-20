// Personnages articulés (provisoires) : pivots pour les hanches, les épaules, la tête et la cape.
// Chaque personnage a ses propres matériaux, pour pouvoir le rendre translucide (invisibilité).
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';

const bx = (w, h, d, x, y, z) => new THREE.BoxGeometry(w, h, d).translate(x, y, z).toNonIndexed();
const sp = (r, x, y, z, sx = 1, sy = 1, sz = 1) =>
  new THREE.SphereGeometry(r, 10, 8).scale(sx, sy, sz).translate(x, y, z).toNonIndexed();
const cn = (r, h, x, y, z, rx = 0, rz = 0) => {
  const g = new THREE.CylinderGeometry(0, r, h, 7);
  g.rotateX(rx); g.rotateZ(rz); g.translate(x, y, z);
  return g.toNonIndexed();
};

// Regroupe des pièces par matériau, puis crée un Mesh par matériau dans le pivot
function fill(pivot, bins, M) {
  for (const [key, list] of bins) {
    if (!list.length) continue;
    const m = new THREE.Mesh(mergeGeometries(list, false), M[key]);
    pivot.add(m);
  }
  return pivot;
}

const newBins = () => {
  const bins = new Map();
  return {
    bins,
    add(key, g) { if (!bins.has(key)) bins.set(key, []); bins.get(key).push(g); return this; },
  };
};

const pivotAt = (x, y, z) => { const g = new THREE.Group(); g.position.set(x, y, z); return g; };

// o : { race: 'human'|'goblin', armor, scale, tunic, legs, skin, hair, hood, cape, scarf, apron, age }
export function makeCharacter(o = {}) {
  const gob = o.race === 'goblin';
  const s = o.scale ?? 1;
  const legL = (gob ? 0.52 : 0.86) * s;          // hauteur de hanche
  const torsoL = (gob ? 0.42 : 0.62) * s;
  const shoulderY = legL + torsoL;
  const headR = (gob ? 0.2 : 0.16) * s;

  const M = {
    tunic: new THREE.MeshStandardMaterial({ color: o.tunic ?? '#4a3a2a', roughness: 0.9, transparent: true }),
    legs: new THREE.MeshStandardMaterial({ color: o.legs ?? '#2a221c', roughness: 0.9, transparent: true }),
    boots: new THREE.MeshStandardMaterial({ color: '#2a1a10', roughness: 0.8, transparent: true }),
    skin: new THREE.MeshStandardMaterial({ color: o.skin ?? (gob ? '#5f7a3a' : '#c9a07a'), roughness: 0.7, transparent: true }),
    hair: new THREE.MeshStandardMaterial({ color: o.age ? '#8a8680' : (o.hair ?? '#2a1c12'), roughness: 0.9, transparent: true }),
    hood: new THREE.MeshStandardMaterial({ color: o.hood ?? o.tunic ?? '#2a1c33', roughness: 0.95, side: THREE.DoubleSide, transparent: true }),
    scarf: new THREE.MeshStandardMaterial({ color: o.scarf ?? '#8a2a2a', roughness: 0.95, transparent: true }),
    apron: new THREE.MeshStandardMaterial({ color: '#cfc3a0', roughness: 0.95, transparent: true }),
    leather: new THREE.MeshStandardMaterial({ color: '#4a2c18', roughness: 0.7, transparent: true }),
    cape: new THREE.MeshStandardMaterial({ color: o.cape ?? '#5a1418', roughness: 0.95, side: THREE.DoubleSide, transparent: true }),
    eye: new THREE.MeshStandardMaterial({ color: '#1a1a10', emissive: gob ? '#d8ff6a' : '#000000', emissiveIntensity: gob ? 0.9 : 0, transparent: true }),
    iron: new THREE.MeshStandardMaterial({ color: '#6a7078', metalness: 0.5, roughness: 0.5, transparent: true }),
    steel: new THREE.MeshStandardMaterial({ color: '#aab2bb', metalness: 1, roughness: 0.3, transparent: true }),
    black: new THREE.MeshStandardMaterial({ color: '#0c0a0a', roughness: 0.9, transparent: true }),
  };

  const root = new THREE.Group();
  const bob = new THREE.Group();
  root.add(bob);

  // Tronc et hanches (suivent le rebond)
  const torso = newBins();
  torso.add('legs', bx(0.4 * s, 0.18 * s, 0.24 * s, 0, legL + 0.02 * s, 0));
  torso.add('tunic', bx(0.46 * s, torsoL, 0.27 * s, 0, legL + torsoL / 2, 0));
  torso.add('leather', bx(0.48 * s, 0.06 * s, 0.29 * s, 0, legL + 0.06 * s, 0));
  if (o.apron) torso.add('apron', bx(0.3 * s, 0.5 * s, 0.03 * s, 0, legL + 0.25 * s, 0.15 * s));
  if (o.armor) {
    torso.add('iron', bx(0.5 * s, torsoL * 0.88, 0.31 * s, 0, legL + torsoL * 0.5, 0));
    torso.add('iron', bx(0.56 * s, 0.1 * s, 0.34 * s, 0, shoulderY - 0.03 * s, 0));
  }
  fill(bob, torso.bins, M);

  // Tête (pivot au cou : tourne pour regarder)
  const head = pivotAt(0, shoulderY + 0.06 * s, 0);
  bob.add(head);
  const hb = newBins();
  hb.add('skin', sp(headR, 0, headR + 0.02 * s, 0));
  hb.add('eye', sp(0.025 * s, 0.06 * s, headR + 0.03 * s, headR * 0.84));
  hb.add('eye', sp(0.025 * s, -0.06 * s, headR + 0.03 * s, headR * 0.84));
  if (gob) {
    hb.add('skin', cn(0.09 * s, 0.32 * s, headR * 1.08, headR * 0.7, 0, 0, Math.PI / 2 * -1));
    hb.add('skin', cn(0.09 * s, 0.32 * s, -headR * 1.08, headR * 0.7, 0, 0, Math.PI / 2));
  } else {
    hb.add('hair', sp(headR * 1.04, 0, headR + 0.05 * s, -0.015 * s, 1, 0.72, 1));
  }
  if (o.hood) {
    hb.add('hood', sp(headR * 1.18, 0, headR + 0.02 * s, -0.03 * s, 1, 1, 1.02));
  }
  if (o.scarf) hb.add('scarf', bx(0.3 * s, 0.1 * s, 0.3 * s, 0, headR * 0.1, 0));
  if (o.armor) {
    hb.add('iron', sp(headR * 1.12, 0, headR + 0.02 * s, 0, 1, 1.05, 1));
    hb.add('black', bx(0.2 * s, 0.035 * s, 0.05 * s, 0, headR + 0.005 * s, headR * 0.95));
  }
  fill(head, hb.bins, M);

  // Bras (pivots aux épaules, pendent vers le bas)
  const arm = (side) => {
    const p = pivotAt(side * 0.31 * s, shoulderY - 0.02 * s, 0);
    bob.add(p);
    const ab = newBins();
    ab.add(o.armor ? 'iron' : 'tunic', bx(0.15 * s, 0.6 * s, 0.16 * s, 0, -0.3 * s, 0));
    ab.add('skin', sp(0.08 * s, 0, -0.66 * s, 0));
    if (o.armor) ab.add('iron', sp(0.1 * s, 0, -0.02 * s, 0));
    fill(p, ab.bins, M);
    return p;
  };
  const shL = arm(-1), shR = arm(1);

  // Jambes (pivots aux hanches)
  const leg = (side) => {
    const p = pivotAt(side * 0.12 * s, legL, 0);
    bob.add(p);
    const lb = newBins();
    lb.add('legs', bx(0.17 * s, legL - 0.06 * s, 0.18 * s, 0, -(legL - 0.06 * s) / 2 - 0.02, 0));
    lb.add('boots', bx(0.19 * s, 0.14 * s, 0.25 * s, 0, -legL + 0.07 * s, 0.03 * s));
    fill(p, lb.bins, M);
    return p;
  };
  const hipL = leg(-1), hipR = leg(1);

  // Cape (pivot aux épaules, dans le dos)
  const cape = pivotAt(0, shoulderY - 0.02 * s, -0.16 * s);
  bob.add(cape);
  if (o.cape || o.armor) {
    const cb = newBins();
    cb.add('cape', bx(0.5 * s, 0.98 * s, 0.02 * s, 0, -0.5 * s, -0.01));
    fill(cape, cb.bins, M);
  }

  // Épée du chevalier (dans la main droite)
  if (o.armor) {
    const sw = newBins();
    sw.add('steel', bx(0.045 * s, 0.82 * s, 0.02 * s, 0, -0.84 * s, 0.1 * s));
    sw.add('leather', bx(0.06 * s, 0.16 * s, 0.06 * s, 0, -0.5 * s, 0.1 * s));
    sw.add('iron', bx(0.2 * s, 0.03 * s, 0.05 * s, 0, -0.44 * s, 0.1 * s));
    fill(shR, sw.bins, M);
  }

  const ch = {
    root, bob, head, hipL, hipR, shL, shR, cape, mats: Object.values(M),
    phase: Math.random() * 6.28, legL, shoulderY, seated: false,
  };
  root.userData.character = ch;
  return ch;
}

// Anime le personnage : vitesse 0..1 (marche), temps global t en secondes
export function pose(ch, t, speed = 0, dt = 0) {
  ch.phase += dt * speed * 7.5;
  const sw = Math.sin(ch.phase) * 0.75 * speed;
  if (!ch.seated) {
    ch.hipL.rotation.x = sw;
    ch.hipR.rotation.x = -sw;
    ch.shL.rotation.x = -sw * 0.8 + Math.sin(t * 1.3 + ch.phase) * 0.03;
    ch.shR.rotation.x = sw * 0.8 + Math.sin(t * 1.1) * 0.03;
    ch.bob.position.y = Math.abs(Math.cos(ch.phase)) * 0.045 * speed + Math.sin(t * 2.1) * 0.012;
  } else {
    ch.bob.position.y = Math.sin(t * 2.1) * 0.01;
  }
  ch.cape.rotation.x = 0.1 + speed * 0.3 + Math.sin(t * 2.2 + ch.phase * 0.2) * 0.06;
  ch.head.rotation.y = Math.sin(t * 0.7 + ch.phase * 0.1) * 0.12;
}

// Opacité de tout le personnage (invisibilité, fondu d'apparition)
export function setOpacity(ch, a) {
  for (const m of ch.mats) { m.opacity = a; }
}
