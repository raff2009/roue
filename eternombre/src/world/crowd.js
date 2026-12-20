// Foule des PNJ : marchands, passants, taverne et ville partagent quelques appels de dessin.
// Chaque PNJ est un « rig » : un squelette d'objets 3D (hanches, épaules, tête...) animé par pose(), sans
// maillage. Chaque pièce du modèle (canal, voir figures.js) devient un InstancedMesh dont les instances sont
// les pièces de tous les PNJ qui la portent. À chaque image, la transformée monde de chaque articulation est
// recopiée dans la matrice de son instance ; un PNJ caché ou hors de portée reçoit une matrice nulle.
import * as THREE from 'three';
import { archetype, kindOf, MATS } from './figures.js';
import { rng } from '../engine/noise.js';

const KNIGHT_TABARD = ['#5a1e1e', '#4a1c1c', '#6a2424', '#3e1c22', '#56281e'];
const GOB_CLOTH = ['#5a4330', '#6a5340', '#4a3a2a', '#5e4a36'];
const GOB_SKIN = ['#7d8f4a', '#708544', '#8a9a58', '#66793e', '#7f9050'];
const WHITE = new THREE.Color(1, 1, 1);
const _m = new THREE.Matrix4();
const _s = new THREE.Matrix4();

const pivot = (x, y, z) => { const g = new THREE.Group(); g.position.set(x, y, z); return g; };

// Accessoires demandés par les options d'apparence (les noms correspondent aux canaux de figures.js)
function accessoriesOf(o) {
  const a = new Set();
  if (o.prop) a.add(o.prop);
  if (o.carry) a.add('sack');
  if (o.quiver) a.add('quiver');
  if (o.cape) a.add('cape');
  if (o.apron) a.add('apron');
  if (o.hood) a.add('hood');
  if (o.tophat) a.add('tophat');
  if (o.teeth) a.add('teeth');
  if (o.glasses) a.add('glasses');
  return a;
}

// Teintes propres à un PNJ : les couleurs données dans les données du jeu l'emportent, sinon tirage
function tintsOf(kind, o, rand) {
  const pick = (list) => list[Math.floor(rand() * list.length)];
  const gob = kind === 'goblin';
  const k = 0.8 + rand() * 0.28;                    // éclat de l'acier, d'un PNJ à l'autre
  return {
    tunic: new THREE.Color(o.tunic ?? pick(gob ? GOB_CLOTH : KNIGHT_TABARD)),
    skin: new THREE.Color(o.skin ?? pick(GOB_SKIN)),
    plate: new THREE.Color(k, k, k),
    hair: new THREE.Color(o.hair ?? '#2a2418'),
    hood: new THREE.Color(typeof o.hood === 'string' ? o.hood : '#2a1c33'),
    cape: new THREE.Color(o.cape ?? '#5a1418'),
    sack: new THREE.Color('#8a7450'),
  };
}

// Squelette d'un PNJ : mêmes articulations que makeCharacter (pose() les anime sans changement)
function makeRig(A, o, tints) {
  const R = A.rig;
  const root = new THREE.Group();
  const bob = new THREE.Group();
  root.add(bob);
  const hipL = pivot(-R.hipX, R.legL, 0), hipR = pivot(R.hipX, R.legL, 0);
  bob.add(hipL, hipR);
  const lw = pivot(0, R.legL, 0);
  lw.rotation.x = R.lean;
  bob.add(lw);
  const head = pivot(0, R.torsoL + R.neck, 0);
  const eyeL = pivot(-R.eyeX, R.eyeY, R.eyeZ), eyeR = pivot(R.eyeX, R.eyeY, R.eyeZ);
  head.add(eyeL, eyeR);
  lw.add(head);
  const shL = pivot(-R.armX, R.torsoL - R.armDrop, 0), shR = pivot(R.armX, R.torsoL - R.armDrop, 0);
  lw.add(shL, shR);
  const cape = pivot(0, R.torsoL - 0.04, -0.16);
  lw.add(cape);
  // Proxy de clic : touché par le rayon de main.js, jamais tracé
  const hit = new THREE.Mesh(A.hitGeo, new THREE.MeshBasicMaterial());
  hit.visible = false;
  root.add(hit);
  return {
    root, bob, lean: lw, head, eyes: A.eyes ? [eyeL, eyeR] : [], hipL, hipR, shL, shR, cape, hit,
    pivots: { hipL, hipR, lw, head, shL, shR, cape, eyeL, eyeR },
    legL: R.legL, torsoL: R.torsoL, shoulderY: R.legL + R.torsoL,
    phase: Math.random() * 6.28, off: Math.random() * 10, seated: false,
    idle: o.idle ?? 'breathe', act: 0, wave: false, point: false, pocketT: 0,
    blinkT: 1 + Math.random() * 3, blinkDur: 0, blade: null, bladeGlow: null,
    mats: [], k: o.scale ?? 1, entries: [], spec: { o, tints },
  };
}

export class Crowd {
  constructor(seed = 4242) {
    this.group = new THREE.Group();
    this.group.name = 'crowd';
    this.rigs = [];
    this.chans = new Map();          // canal d'archétype -> { entries, mesh, live }
    this.rand = rng(seed);
    this.dirty = true;
  }

  // Ajoute un PNJ. o : options d'apparence (race, tunic, prop, scale, idle...).
  // opts : seatY (assis), feetY (debout sur un plan), tints (teintes imposées, pour les portraits).
  spawn(o = {}, x = 0, z = 0, yaw = 0, opts = {}) {
    const kind = kindOf(o.race);
    const A = archetype(kind);
    const tints = opts.tints ?? tintsOf(kind, o, this.rand);
    const ch = makeRig(A, o, tints);
    ch.root.position.set(x, 0, z);
    ch.root.rotation.y = yaw;
    if (opts.seatY !== undefined) {
      ch.seated = true;
      ch.root.position.y = opts.seatY - ch.legL;
      ch.hipL.rotation.x = -Math.PI / 2;
      ch.hipR.rotation.x = -Math.PI / 2;
    } else if (opts.feetY) {
      ch.root.position.y = opts.feetY;
    }
    ch.hit.scale.setScalar(ch.k);
    const acc = accessoriesOf(o);
    for (const c of A.channels) {
      if (c.acc && !acc.has(c.acc)) continue;
      let st = this.chans.get(c);
      if (!st) { st = { entries: [], mesh: null, live: 0 }; this.chans.set(c, st); }
      for (const pn of c.pivots) {
        const e = { st, idx: st.entries.length, pivot: ch.pivots[pn], color: c.tint ? tints[c.tint] : WHITE };
        st.entries.push(e);
        ch.entries.push(e);
      }
    }
    this.group.add(ch.root);
    this.rigs.push(ch);
    if (this.built) this.dirty = true;
    return ch;
  }

  // Crée les InstancedMesh à partir des instances connues (une fois, puis à chaque ajout tardif)
  build() {
    for (const st of this.chans.values()) {
      if (st.mesh) { this.group.remove(st.mesh); st.mesh.dispose(); st.mesh = null; }
    }
    for (const [c, st] of this.chans) {
      if (!st.entries.length) continue;
      const mesh = new THREE.InstancedMesh(c.geometry, MATS[c.mat], st.entries.length);
      mesh.name = `crowd:${c.id}`;
      mesh.frustumCulled = false;      // la boîte d'un InstancedMesh n'est pas recalculée : on ne le coupe pas
      st.entries.forEach((e, i) => mesh.setColorAt(i, e.color));
      st.mesh = mesh;
      this.group.add(mesh);
    }
    this.built = true;
    this.dirty = false;
  }

  // À chaque image, après pose() de tous les PNJ. Les instances visibles sont compactées au début de chaque
  // canal (count = nombre de pièces visibles) : un PNJ hors de portée ne coûte ni triangle ni appel.
  update() {
    if (this.dirty) this.build();
    for (const st of this.chans.values()) st.live = 0;
    for (const ch of this.rigs) {
      ch.root.updateMatrixWorld(true);          // reste à jour même hors de portée (clic, distance de parole)
      if (!ch.root.visible) continue;
      const k = ch.k, p = ch.root.position;
      // Échelle autour de la racine (les pieds restent sur le sol)
      _s.makeScale(k, k, k);
      _s.elements[12] = (1 - k) * p.x; _s.elements[13] = (1 - k) * p.y; _s.elements[14] = (1 - k) * p.z;
      for (const e of ch.entries) {
        const st = e.st, j = st.live++;
        _m.multiplyMatrices(_s, e.pivot.matrixWorld);
        st.mesh.setMatrixAt(j, _m);
        st.mesh.setColorAt(j, e.color);
      }
    }
    for (const st of this.chans.values()) {
      if (!st.mesh) continue;
      st.mesh.count = st.live;
      st.mesh.visible = st.live > 0;            // un canal sans pièce visible ne coûte aucun appel
      st.mesh.instanceMatrix.needsUpdate = true;
      if (st.mesh.instanceColor) st.mesh.instanceColor.needsUpdate = true;
    }
  }

  dispose() {
    for (const st of this.chans.values()) {
      if (st.mesh) { this.group.remove(st.mesh); st.mesh.dispose(); st.mesh = null; }
    }
    this.rigs.length = 0;
    this.chans.clear();
    this.dirty = true;
  }
}

// La foule de la partie : tous les PNJ du marché, de la taverne et de la ville
export const crowd = new Crowd();
