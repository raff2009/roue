// Coffres : ceux du marché et le coffre caché de la forêt. Caisse creuse en planches cerclées de fer, couvercle à
// charnière qui se lève, tas de pièces visible à l'intérieur, verrou à runes quand le coffre est fermé à clé.
import * as THREE from 'three';
import { Builder } from '../engine/geom.js';
import { getMat } from '../engine/materials.js';

const N_COINS = 22;
const LID_OPEN = -2.1;                       // angle d'ouverture du couvercle (rad), vers l'arrière

// Construit un coffre à la position (c.x, c.z) orienté par c.ry. Renvoie l'objet 3D piloté par setChestOpen / setChestLocked.
export function buildChest(scene, ctx, c) {
  const root = new THREE.Group();
  root.position.set(c.x, 0, c.z);
  root.rotation.y = c.ry ?? 0;
  scene.add(root);

  // Caisse creuse : fond, quatre parois, cerclages de fer sur la façade
  const body = new Builder('chest');
  body.box(0.8, 0.04, 0.52, 0, 0.02, 0, 'woodDark');
  body.box(0.8, 0.4, 0.04, 0, 0.2, 0.24, 'woodDark');
  body.box(0.8, 0.4, 0.04, 0, 0.2, -0.24, 'woodDark');
  body.box(0.04, 0.4, 0.44, -0.38, 0.2, 0, 'woodDark');
  body.box(0.04, 0.4, 0.44, 0.38, 0.2, 0, 'woodDark');
  for (const x of [-0.32, 0, 0.32]) body.box(0.05, 0.44, 0.03, x, 0.22, 0.265, 'iron');
  body.build(root);

  // Couvercle : pivot sur l'arête arrière, posé sur les parois (y = 0.4)
  const hinge = new THREE.Group();
  hinge.position.set(0, 0.4, -0.26);
  root.add(hinge);
  const lid = new Builder('lid');
  lid.box(0.82, 0.06, 0.52, 0, 0.03, 0.26, 'woodDark');
  for (const x of [-0.32, 0, 0.32]) lid.box(0.05, 0.08, 0.54, x, 0.02, 0.26, 'iron');
  lid.build(hinge);

  // Tas de pièces dans la caisse (visible quand le couvercle est levé)
  const gold = new THREE.InstancedMesh(new THREE.CylinderGeometry(0.07, 0.07, 0.02, 8), getMat('gold'), N_COINS);
  const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), P = new THREE.Vector3(), E = new THREE.Euler();
  const One = new THREE.Vector3(1, 1, 1);
  for (let k = 0; k < N_COINS; k++) {
    const u = (k * 0.618) % 1, v = (k * 0.382 + 0.2) % 1;
    P.set(-0.26 + u * 0.52, 0.05 + (k % 3) * 0.025 + (0.5 - Math.abs(u - 0.5)) * 0.03, -0.16 + v * 0.32);
    E.set((k % 2) * 0.2, k * 1.7, (k % 3) * 0.1);
    Q.setFromEuler(E);
    M.compose(P, Q, One);
    gold.setMatrixAt(k, M);
  }
  gold.instanceMatrix.needsUpdate = true;
  root.add(gold);

  // Verrou à runes sur la façade : visible seulement tant que le coffre est fermé à clé
  const lockG = new THREE.Group();
  lockG.position.set(0, 0.25, 0.26);
  root.add(lockG);
  const lock = new Builder('lock');
  lock.box(0.1, 0.1, 0.03, 0, 0, 0.005, 'brass');
  lock.box(0.05, 0.05, 0.014, 0, 0, 0.02, 'crystalViolet');
  lock.build(lockG);

  const obj = { id: c.id, root, hinge, gold, lock: lockG, open: 0, target: 0, locked: false };
  setChestLocked(obj, c.locked);

  // Le couvercle se lève ou se referme en douceur
  ctx.animate((t, dt) => {
    obj.open += (obj.target - obj.open) * Math.min(1, dt * 4);
    hinge.rotation.x = LID_OPEN * obj.open;
  });
  return obj;
}

// Ouvre (on = true) ou referme le couvercle. instant : sans animation, pour restaurer une sauvegarde.
export function setChestOpen(obj, on, instant = false) {
  obj.target = on ? 1 : 0;
  if (instant) {
    obj.open = obj.target;
    obj.hinge.rotation.x = LID_OPEN * obj.open;
  }
}

// Verrou visible tant que le coffre est fermé à clé
export function setChestLocked(obj, locked) {
  obj.locked = !!locked;
  obj.lock.visible = obj.locked;
}
