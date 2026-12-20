// Portrait de dialogue : la tête du personnage est rendue dans une cible hors écran, puis convertie en image PNG
// mise en cache. Le médaillon du dialogue l'affiche. Le rendu est fait à la demande (ouverture d'un dialogue).
// Pas de clone du personnage : Object3D.clone recopie les userData en JSON, qui sont circulaires ici.
// Un PNJ de la foule n'a pas de maillage dans sa racine : on fabrique une figure à part, avec les mêmes options
// et les mêmes teintes. Les autres personnages (joueur, Mère Odda) sont déplacés dans la scène de portrait.
import * as THREE from 'three';
import { Crowd } from './crowd.js';

const W = 192, H = 192;
const cache = new WeakMap();
let rt = null, pScene = null, pCam = null;

function setup() {
  if (rt) return;
  rt = new THREE.WebGLRenderTarget(W, H);
  pScene = new THREE.Scene();
  pScene.add(new THREE.HemisphereLight('#f4e6c8', '#2a1e14', 2.6));
  const key = new THREE.DirectionalLight('#ffd9a0', 3.2);
  key.position.set(1.4, 2.0, 2.2);
  pScene.add(key);
  const rim = new THREE.DirectionalLight('#8fb0ff', 1.0);
  rim.position.set(-2.0, 1.2, -1.6);
  pScene.add(rim);
  pCam = new THREE.PerspectiveCamera(20, 1, 0.05, 20);
}

// Figure temporaire d'un PNJ de la foule : mêmes options, mêmes teintes, tête orientée comme dans la scène
function crowdFigure(npc) {
  const fig = new Crowd();
  const { o, tints } = npc.ch.spec;
  const rig = fig.spawn(o, 0, 0, 0, { tints });
  rig.head.rotation.copy(npc.ch.head.rotation);
  fig.update();                                   // construit les pièces et place les articulations
  return { fig, group: fig.group, root: rig.root, head: rig.head };
}

// Renvoie une URL d'image du visage (ou '' si le personnage n'a pas de modèle)
export function portraitURL(renderer, npc) {
  if (!renderer || !npc?.ch?.root) return '';
  if (cache.has(npc)) return cache.get(npc);
  setup();
  const fig = npc.ch.spec ? crowdFigure(npc) : null;
  const root = fig ? fig.root : npc.ch.root;
  const head = fig ? fig.head : (npc.ch.head ?? root);
  root.updateMatrixWorld(true);
  const hp = new THREE.Vector3();
  const bp = new THREE.Vector3();
  head.getWorldPosition(hp);
  root.getWorldPosition(bp);
  const hy = hp.y - bp.y;                       // hauteur de la tête au-dessus des pieds

  // Le personnage est posé à l'origine le temps du rendu (il regarde vers +z, la caméra est devant lui)
  const parent = fig ? null : root.parent;
  const pos = root.position.clone();
  const quat = root.quaternion.clone();
  if (fig) {
    pScene.add(fig.group);
  } else {
    if (parent) parent.remove(root);
    pScene.add(root);
  }
  root.position.set(0, 0, 0);
  root.quaternion.identity();
  pCam.position.set(0, hy + 0.02, 1.15);
  pCam.lookAt(0, hy - 0.02, 0);

  const prevTarget = renderer.getRenderTarget();
  const prevColor = renderer.getClearColor(new THREE.Color());
  const prevAlpha = renderer.getClearAlpha();
  const buf = new Uint8Array(W * H * 4);
  try {
    renderer.setRenderTarget(rt);
    renderer.setClearColor(0x000000, 0);
    renderer.clear(true, true, true);
    renderer.render(pScene, pCam);
    renderer.readRenderTargetPixels(rt, 0, 0, W, H, buf);
  } finally {
    renderer.setRenderTarget(prevTarget);
    renderer.setClearColor(prevColor, prevAlpha);
    if (fig) {
      pScene.remove(fig.group);
      fig.fig.dispose();
    } else {
      pScene.remove(root);
      if (parent) parent.add(root);
      root.position.copy(pos);
      root.quaternion.copy(quat);
      root.updateMatrixWorld(true);
    }
  }

  // Lecture : la première ligne lue est en bas de la cible ; sortie en sRGB (la cible est linéaire)
  const cv = document.createElement('canvas');
  cv.width = W;
  cv.height = H;
  const g = cv.getContext('2d');
  const img = g.createImageData(W, H);
  for (let y = 0; y < H; y++) {
    for (let x = 0; x < W; x++) {
      const s = ((H - 1 - y) * W + x) * 4, d = (y * W + x) * 4;
      img.data[d] = 255 * Math.pow(buf[s] / 255, 1 / 2.2);
      img.data[d + 1] = 255 * Math.pow(buf[s + 1] / 255, 1 / 2.2);
      img.data[d + 2] = 255 * Math.pow(buf[s + 2] / 255, 1 / 2.2);
      img.data[d + 3] = buf[s + 3];
    }
  }
  g.putImageData(img, 0, 0);
  const url = cv.toDataURL('image/png');
  cache.set(npc, url);
  return url;
}
