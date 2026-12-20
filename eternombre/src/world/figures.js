// Modèles des PNJ, d'après le document de référence : un chevalier en plate sombre au tabard déchiré,
// et un gobelin vert, maigre, aux grandes oreilles, au pagne de cuir et aux pieds nus.
// Pas de fichier 3D : chaque pièce est une primitive, placée dans l'espace de son articulation (hanche,
// épaule, tête...) pour que crowd.js puisse la poser avec pose(). Un canal = une géométrie fusionnée, un
// matériau, une ou deux articulations. `acc` : canal optionnel, présent seulement chez les PNJ qui portent
// l'accessoire. `tint` : couleur propre à chaque PNJ (voir tintsOf dans crowd.js).
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { rng } from '../engine/noise.js';

const P = (g) => g.toNonIndexed();
const sph = (r, x, y, z, sx = 1, sy = 1, sz = 1, seg = 8) =>
  P(new THREE.SphereGeometry(r, seg, Math.max(5, seg - 2)).scale(sx, sy, sz).translate(x, y, z));
const cyl = (rt, rb, h, x, y, z, rx = 0, rz = 0) => {
  const g = new THREE.CylinderGeometry(rt, rb, h, 8);
  g.rotateX(rx); g.rotateZ(rz); g.translate(x, y, z);
  return P(g);
};
const cone = (r, h, x, y, z, rx = 0, rz = 0) => {
  const g = new THREE.ConeGeometry(r, h, 6);
  g.rotateX(rx); g.rotateZ(rz); g.translate(x, y, z);
  return P(g);
};
const box = (w, h, d, x, y, z) => P(new THREE.BoxGeometry(w, h, d).translate(x, y, z));
const ring = (r, tube, x, y, z) => P(new THREE.TorusGeometry(r, tube, 4, 10).translate(x, y, z));
// Révolution : profil [[rayon, hauteur], ...] du bas vers le haut, aplatie en profondeur
const lathe = (pts, x, y, z, sz = 1) => {
  const g = new THREE.LatheGeometry(pts.map(([r, h]) => new THREE.Vector2(r, h)), 10);
  g.scale(1, 1, sz); g.translate(x, y, z);
  return P(g);
};
// Étoffe déchirée : panneau plat dont le bord bas est découpé en lambeaux (coupes fixes, par colonne)
function tatter(w, h, z, y0, seed, nx = 10, ny = 6) {
  const g = new THREE.PlaneGeometry(w, h, nx, ny);
  const pos = g.attributes.position;
  const r = rng(seed);
  const cut = Array.from({ length: nx + 1 }, () => r() * 0.12 + (r() < 0.35 ? 0.1 : 0));
  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i), y = pos.getY(i);
    const col = Math.round((x + w / 2) / (w / nx));
    const row = Math.round((h / 2 - y) / (h / ny));
    const yy = row === ny ? y - cut[col] : y;
    pos.setXYZ(i, x, yy + y0, z + Math.sin(x * 13 + seed) * 0.01);
  }
  g.computeVertexNormals();
  return P(g);
}

// Matériaux partagés par tous les PNJ. Une teinte d'instance se multiplie par la couleur du matériau.
export const MATS = {
  plate: new THREE.MeshStandardMaterial({ color: '#6a7079', metalness: 0.35, roughness: 0.5 }),
  plateDark: new THREE.MeshStandardMaterial({ color: '#363940', metalness: 0.5, roughness: 0.55 }),
  cloth: new THREE.MeshStandardMaterial({ color: '#ffffff', roughness: 0.95, side: THREE.DoubleSide }),
  leather: new THREE.MeshStandardMaterial({ color: '#4a2c18', roughness: 0.75 }),
  brass: new THREE.MeshStandardMaterial({ color: '#9a8650', metalness: 0.7, roughness: 0.35 }),
  black: new THREE.MeshStandardMaterial({ color: '#080808', roughness: 0.9 }),
  wood: new THREE.MeshStandardMaterial({ color: '#5a3a22', roughness: 0.85 }),
  iron: new THREE.MeshStandardMaterial({ color: '#6a7078', metalness: 0.5, roughness: 0.5 }),
  bladeDark: new THREE.MeshStandardMaterial({ color: '#6a7078', metalness: 0.9, roughness: 0.4 }),
  foam: new THREE.MeshStandardMaterial({ color: '#efe6c8', roughness: 0.9 }),
  gold: new THREE.MeshStandardMaterial({ color: '#c9a24a', metalness: 1, roughness: 0.3 }),
  glow: new THREE.MeshStandardMaterial({ color: '#48e6ff', emissive: '#48e6ff', emissiveIntensity: 1.4 }),
  sack: new THREE.MeshStandardMaterial({ color: '#ffffff', roughness: 1 }),
  skin: new THREE.MeshPhysicalMaterial({
    color: '#ffffff', roughness: 0.6, sheen: 0.35, sheenColor: new THREE.Color('#c8ff9a'), sheenRoughness: 0.5,
  }),
  skinDark: new THREE.MeshStandardMaterial({ color: '#a4a594', roughness: 0.7 }),
  eye: new THREE.MeshStandardMaterial({ color: '#1a1a10', emissive: '#c8ff70', emissiveIntensity: 0.3, roughness: 0.4 }),
  tooth: new THREE.MeshStandardMaterial({ color: '#d8cfa0', roughness: 0.6 }),
  hair: new THREE.MeshStandardMaterial({ color: '#ffffff', roughness: 0.95 }),
};

// Accessoires tenus en main ou portés. hy : prise de la main (sous l'épaule), torsoL : hauteur du torse,
// capeW / capeH : taille de la cape. Chacun est un canal optionnel (acc = nom de l'accessoire).
function accessories(hy, torsoL, capeW, capeH) {
  const ch = (id, mat, pivots, acc, geo, tint) => ({ id, mat, pivots, acc, geo, tint });
  return [
    ch('staffWood', 'wood', ['shR'], 'staff', [cyl(0.02, 0.025, 1.6, 0, hy + 0.1, 0.03)]),
    ch('staffGlow', 'glow', ['shR'], 'staff', [sph(0.065, 0, hy + 0.95, 0.03)]),
    ch('cleaverBlade', 'bladeDark', ['shR'], 'cleaver', [box(0.04, 0.22, 0.02, 0, hy - 0.13, 0.03)]),
    ch('cleaverGrip', 'wood', ['shR'], 'cleaver', [box(0.04, 0.12, 0.04, 0, hy + 0.02, 0)]),
    ch('hammerHead', 'iron', ['shR'], 'hammer', [box(0.14, 0.08, 0.08, 0, hy - 0.13, 0)]),
    ch('hammerGrip', 'wood', ['shR'], 'hammer', [cyl(0.018, 0.018, 0.32, 0, hy + 0.07, 0)]),
    ch('mugWood', 'wood', ['shR'], 'mug', [cyl(0.045, 0.04, 0.11, 0, hy - 0.07, 0.04)]),
    ch('mugFoam', 'foam', ['shR'], 'mug', [sph(0.042, 0, hy - 0.01, 0.04, 1, 0.5, 1)]),
    ch('trayWood', 'wood', ['shL'], 'tray', [box(0.38, 0.025, 0.28, 0, hy - 0.11, 0.12)]),
    ch('trayFoam', 'foam', ['shL'], 'tray', [cyl(0.04, 0.04, 0.1, -0.1, hy - 0.03, 0.12), cyl(0.04, 0.04, 0.1, 0.07, hy - 0.03, 0.12)]),
    ch('luteBody', 'wood', ['shL'], 'lute', [sph(0.13, 0, hy + 0.31, 0.05, 1, 1.2, 0.35)]),
    ch('luteNeck', 'wood', ['shL'], 'lute', [box(0.03, 0.5, 0.025, 0, hy - 0.13, 0.05)]),
    ch('luteGold', 'gold', ['shL'], 'lute', [box(0.02, 0.02, 0.03, 0, hy - 0.38, 0.05)]),
    ch('bowWood', 'wood', ['shL'], 'bow', [P(new THREE.TorusGeometry(0.42, 0.014, 4, 14, Math.PI)
      .rotateZ(-Math.PI / 2).rotateY(-Math.PI / 2).translate(0, hy - 0.08, 0.05))]),
    ch('bowString', 'gold', ['shL'], 'bow', [box(0.006, 0.84, 0.006, 0, hy - 0.08, 0)]),
    ch('sack', 'sack', ['shL'], 'sack', [sph(0.11, 0, hy - 0.11, 0.1, 1, 1.1, 0.9)], 'sack'),
    ch('quiverCase', 'leather', ['lw'], 'quiver', [cyl(0.045, 0.05, 0.42, 0, torsoL * 0.62, -0.22, 0.35, 0)]),
    ch('quiverArrows', 'wood', ['lw'], 'quiver', [-0.02, 0, 0.02].map((dx) => cyl(0.007, 0.007, 0.34, dx, torsoL * 0.95, -0.3 + dx * 2, 0.35, 0))),
    ch('capeCloth', 'cloth', ['cape'], 'cape', [P(new THREE.PlaneGeometry(capeW, capeH, 3, 6).translate(0, -capeH / 2, -0.01))], 'cape'),
    ch('apronLeather', 'leather', ['lw'], 'apron', [box(0.22, 0.36, 0.02, 0, 0, 0.15)]),
  ];
}

// Chevalier : plate, heaume fermé à fente de visière, tabard déchiré. Pas d'yeux visibles.
function knightDef() {
  return {
    name: 'knight',
    rig: { legL: 0.86, torsoL: 0.62, hipX: 0.11, armX: 0.22, armDrop: 0.03, neck: 0.07, lean: 0.03, eyeX: 0.06, eyeY: 0.18, eyeZ: 0.13 },
    hit: { h: 1.9, r: 0.36 },
    eyes: false,
    channels: [
      { id: 'legPlate', mat: 'plate', tint: 'plate', pivots: ['hipL', 'hipR'], geo: [
        cyl(0.105, 0.09, 0.4, 0, -0.2, 0), sph(0.102, 0, -0.42, 0.03, 1, 0.9, 0.85), cyl(0.088, 0.072, 0.36, 0, -0.62, 0)] },
      { id: 'sabaton', mat: 'plateDark', pivots: ['hipL', 'hipR'], geo: [sph(0.1, 0, -0.82, 0.04, 0.95, 0.5, 1.5)] },
      { id: 'cuirass', mat: 'plate', tint: 'plate', pivots: ['lw'], geo: [
        lathe([[0.1, 0.04], [0.18, 0.14], [0.215, 0.3], [0.205, 0.44], [0.19, 0.56], [0.17, 0.62], [0.125, 0.66]], 0, 0, 0, 0.62),
        box(0.022, 0.4, 0.03, 0, 0.33, 0.14),
        cyl(0.11, 0.12, 0.08, 0, 0.66, 0),
        sph(0.12, -0.27, 0.63, 0, 1, 0.62, 1), sph(0.12, 0.27, 0.63, 0, 1, 0.62, 1),
        box(0.07, 0.16, 0.13, -0.2, 0.06, 0), box(0.07, 0.16, 0.13, 0.2, 0.06, 0)] },
      { id: 'belt', mat: 'leather', pivots: ['lw'], geo: [lathe([[0.19, 0.12], [0.205, 0.16], [0.19, 0.2]], 0, 0, 0, 0.62)] },
      { id: 'buckle', mat: 'brass', pivots: ['lw'], geo: [box(0.05, 0.045, 0.02, 0, 0.16, 0.13)] },
      { id: 'tabard', mat: 'cloth', tint: 'tunic', pivots: ['lw'], geo: [
        tatter(0.34, 0.44, 0.14, -0.02, 11), tatter(0.34, 0.44, -0.14, -0.02, 12)] },
      { id: 'arm', mat: 'plate', tint: 'plate', pivots: ['shL', 'shR'], geo: [
        cyl(0.085, 0.07, 0.3, 0, -0.15, 0), sph(0.075, 0, -0.32, 0.01, 1, 0.9, 1), cyl(0.068, 0.055, 0.28, 0, -0.44, 0)] },
      { id: 'gauntlet', mat: 'plateDark', pivots: ['shL', 'shR'], geo: [
        box(0.1, 0.12, 0.085, 0, -0.64, 0),
        cyl(0.014, 0.011, 0.08, -0.03, -0.74, 0), cyl(0.014, 0.011, 0.08, 0, -0.75, 0), cyl(0.014, 0.011, 0.08, 0.03, -0.74, 0)] },
      { id: 'helm', mat: 'plate', tint: 'plate', pivots: ['head'], geo: [
        lathe([[0.15, -0.04], [0.165, 0.06], [0.17, 0.18], [0.155, 0.3], [0.09, 0.36], [0, 0.38]], 0, 0, 0, 0.98),
        box(0.2, 0.2, 0.1, 0, 0.08, 0.15), box(0.04, 0.12, 0.035, 0, 0.14, 0.215),
        cyl(0.1, 0.11, 0.12, 0, -0.1, 0)] },
      { id: 'visor', mat: 'black', pivots: ['head'], geo: [
        box(0.16, 0.022, 0.03, 0, 0.13, 0.2), box(0.02, 0.02, 0.012, -0.04, 0.05, 0.2), box(0.02, 0.02, 0.012, 0.04, 0.05, 0.2)] },
      ...accessories(-0.66, 0.62, 0.5, 0.98),
    ],
  };
}

// Gobelin : maigre, voûté, bras longs, tête chauve aux oreilles en éventail, nez crochu, sourire à dents.
function goblinDef() {
  return {
    name: 'goblin',
    rig: { legL: 0.7, torsoL: 0.34, hipX: 0.08, armX: 0.15, armDrop: 0.02, neck: 0.05, lean: 0.22, eyeX: 0.06, eyeY: 0.18, eyeZ: 0.135 },
    hit: { h: 1.35, r: 0.3 },
    eyes: true,
    channels: [
      { id: 'legSkin', mat: 'skin', tint: 'skin', pivots: ['hipL', 'hipR'], geo: [
        cyl(0.062, 0.05, 0.34, 0, -0.17, 0), sph(0.055, 0, -0.36, 0.02),
        cyl(0.05, 0.034, 0.3, 0, -0.51, 0), sph(0.07, 0, -0.68, 0.05, 0.85, 0.42, 1.6)] },
      { id: 'torso', mat: 'skin', tint: 'skin', pivots: ['lw'], geo: [
        lathe([[0.085, -0.06], [0.1, 0], [0.11, 0.1], [0.125, 0.2], [0.12, 0.27], [0.105, 0.34]], 0, 0, 0, 0.6),
        sph(0.04, -0.13, 0.31, 0, 1, 0.8, 0.9), sph(0.04, 0.13, 0.31, 0, 1, 0.8, 0.9)] },
      { id: 'ribs', mat: 'skinDark', pivots: ['lw'], geo: [
        box(0.15, 0.012, 0.02, 0, 0.17, 0.082), box(0.15, 0.012, 0.02, 0, 0.215, 0.085), box(0.15, 0.012, 0.02, 0, 0.26, 0.082)] },
      { id: 'belt', mat: 'leather', pivots: ['lw'], geo: [lathe([[0.11, 0.08], [0.125, 0.1], [0.11, 0.12]], 0, 0, 0, 0.6)] },
      { id: 'loin', mat: 'cloth', tint: 'tunic', pivots: ['lw'], geo: [
        tatter(0.17, 0.2, 0.09, -0.02, 21), tatter(0.17, 0.2, -0.09, -0.02, 22)] },
      { id: 'arm', mat: 'skin', tint: 'skin', pivots: ['shL', 'shR'], geo: [
        cyl(0.045, 0.034, 0.18, 0, -0.09, 0), sph(0.036, 0, -0.18, 0.01), cyl(0.034, 0.024, 0.16, 0, -0.26, 0)] },
      { id: 'hand', mat: 'skin', tint: 'skin', pivots: ['shL', 'shR'], geo: [
        sph(0.042, 0, -0.38, 0.01, 0.75, 1.1, 0.5),
        cyl(0.011, 0.006, 0.09, -0.025, -0.46, 0), cyl(0.011, 0.006, 0.09, -0.008, -0.465, 0),
        cyl(0.011, 0.006, 0.09, 0.008, -0.465, 0), cyl(0.011, 0.006, 0.09, 0.025, -0.46, 0)] },
      { id: 'skull', mat: 'skin', tint: 'skin', pivots: ['head'], geo: [
        sph(0.14, 0, 0.14, 0, 0.92, 0.98, 0.95, 10), sph(0.075, 0, 0.04, 0.035, 1, 0.8, 0.95),
        cone(0.03, 0.06, 0, 0.03, 0.14, Math.PI / 2, 0),                        // menton
        cone(0.03, 0.13, 0, 0.1, 0.16, Math.PI / 2 + 0.45, 0),                  // nez crochu, vers l'avant et le bas
        cone(0.035, 0.26, 0.247, 0.191, -0.02, 0, 0.2 - Math.PI / 2),           // oreille droite, vers l'extérieur
        cone(0.035, 0.26, -0.247, 0.191, -0.02, 0, Math.PI / 2 - 0.2),          // oreille gauche
        cyl(0.055, 0.07, 0.14, 0, -0.07, 0)] },                                 // cou
      { id: 'socket', mat: 'skinDark', pivots: ['head'], geo: [
        sph(0.032, -0.06, 0.185, 0.115, 1, 0.7, 0.6), sph(0.032, 0.06, 0.185, 0.115, 1, 0.7, 0.6),
        box(0.17, 0.022, 0.05, 0, 0.22, 0.12)] },
      { id: 'eyes', mat: 'eye', pivots: ['eyeL', 'eyeR'], geo: [sph(0.02, 0, 0, 0)] },
      { id: 'mouth', mat: 'black', pivots: ['head'], geo: [box(0.11, 0.012, 0.02, 0, 0.068, 0.13)] },
      { id: 'teeth', mat: 'tooth', pivots: ['head'], geo: [box(0.07, 0.016, 0.012, 0, 0.082, 0.13)] },
      // Accessoires propres à la tête
      { id: 'hood', mat: 'cloth', tint: 'hood', pivots: ['head'], acc: 'hood', geo: [sph(0.152, 0, 0.16, -0.03, 1, 0.9, 1.08)] },
      { id: 'tophatBrim', mat: 'black', pivots: ['head'], acc: 'tophat', geo: [cyl(0.2, 0.2, 0.02, 0, 0.27, 0)] },
      { id: 'tophatCrown', mat: 'black', pivots: ['head'], acc: 'tophat', geo: [cyl(0.13, 0.13, 0.24, 0, 0.39, 0)] },
      { id: 'teethGold', mat: 'gold', pivots: ['head'], acc: 'teeth', geo: [
        box(0.028, 0.022, 0.012, -0.025, 0.09, 0.135), box(0.028, 0.022, 0.012, 0.025, 0.09, 0.135)] },
      { id: 'glasses', mat: 'gold', pivots: ['head'], acc: 'glasses', geo: [ring(0.03, 0.006, -0.06, 0.18, 0.15), ring(0.03, 0.006, 0.06, 0.18, 0.15)] },
      ...accessories(-0.42, 0.34, 0.46, 0.6),
    ],
  };
}

const CACHE = new Map();

// Archétype prêt à l'emploi : géométries fusionnées par canal, proxy de clic.
export function archetype(kind) {
  if (!CACHE.has(kind)) {
    const def = kind === 'goblin' ? goblinDef() : knightDef();
    const channels = def.channels.map((c) => {
      const geometry = mergeGeometries(c.geo, false);
      if (!geometry) throw new Error(`figures : canal « ${c.id} » aux attributs incompatibles`);
      return { id: c.id, mat: c.mat, tint: c.tint, pivots: c.pivots, acc: c.acc, geometry };
    });
    const hitGeo = new THREE.CylinderGeometry(def.hit.r, def.hit.r, def.hit.h, 6).translate(0, def.hit.h / 2, 0);
    CACHE.set(kind, { name: def.name, rig: def.rig, eyes: def.eyes, channels, hitGeo });
  }
  return CACHE.get(kind);
}

// Race → archétype : les gobelins ont leur modèle, tous les autres (humains, elfes) le chevalier
export function kindOf(race) {
  return race === 'goblin' ? 'goblin' : 'knight';
}
