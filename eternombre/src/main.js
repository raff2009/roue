// Point d'entrée : rendu, éclairage, construction du marché, boucle de jeu et entrées.
import * as THREE from 'three';
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js';
import { LightSystem } from './engine/lights.js';
import { buildForest } from './world/forest.js';
import { buildMarket } from './world/market.js';
import { buildAmbient } from './world/ambient.js';
import { buildNpcs } from './world/npcs.js';
import { createPlayer } from './world/player.js';
import { createEffects } from './game/effects.js';
import { createUI } from './ui/ui.js';
import { state, load, save, ping } from './game/state.js';
import { SPAWN_NEW, SPAWN_CAMP, RUNE_TREE, ZONE } from './config.js';

const canvas = document.getElementById('scene');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.75));
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.05;

const scene = new THREE.Scene();
scene.background = new THREE.Color('#0a0e14');
scene.fog = new THREE.FogExp2('#0f151c', 0.011);

const camera = new THREE.PerspectiveCamera(55, window.innerWidth / window.innerHeight, 0.1, 400);

// Lumière de nuit : ciel bleu froid et sol sombre, plus une lune faible
scene.add(new THREE.HemisphereLight('#4a5e7a', '#1a140e', 0.9));
const moon = new THREE.DirectionalLight('#9fb8ff', 1.0);
moon.position.set(-60, 120, 40);
scene.add(moon);

// Contexte partagé par les modules du monde
const animators = [];
const lights = new LightSystem(scene);
const ctx = {
  scene,
  lights,
  camPos: camera.position,
  animate(fn) { animators.push(fn); },
};

// Post-traitement : bloom léger (lueurs des flammes, runes) puis sortie en sRGB
const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
const bloom = new UnrealBloomPass(new THREE.Vector2(window.innerWidth, window.innerHeight), 0.32, 0.55, 0.9);
composer.addPass(bloom);
composer.addPass(new OutputPass());

// Monde
const forest = buildForest(scene, ctx);
const market = buildMarket(scene, ctx);
buildAmbient(scene, ctx);
const npcs = buildNpcs(scene);
const colliders = {
  circles: [...forest.obstacles, ...market.circles, ...npcs.obstacles],
  rects: market.rects,
};

// Sauvegarde ou nouvelle partie : la tente du réveil pour commencer
const hasSave = load();
const spawn = hasSave && state.saved ? state.saved : SPAWN_NEW;
const player = createPlayer(scene, { spawn, heightAt: forest.heightAt, colliders });
player.teleport(spawn.x, spawn.z, spawn.yaw);
const effects = createEffects(scene);
const ui = createUI();
const SAVE_PT = { x: RUNE_TREE.x + 2.6, z: RUNE_TREE.z + 1.4, yaw: Math.PI };

// Entrées : ZQSD (on lit la lettre, pour que l'AZERTY marche), flèches, souris verrouillée, molette
const held = new Set();
const input = { forward: false, back: false, left: false, right: false, run: false, jump: false,
  mx: 0, my: 0, wheel: 0, lookingMouse: false };

function syncMoveInput() {
  const h = (...ks) => ks.some((k) => held.has(k));
  input.forward = h('z', 'w', 'arrowup');
  input.back = h('s', 'arrowdown');
  input.left = h('q', 'a', 'arrowleft');
  input.right = h('d', 'arrowright');
  input.run = h('shift');
}

window.addEventListener('keydown', (e) => {
  if (['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'].includes(e.code)) e.preventDefault();
  if (e.repeat) return;
  held.add(e.key.toLowerCase());
  syncMoveInput();
  if (e.code === 'Space' && !ui.blocking()) input.jump = true;
  if (e.code === 'KeyE' && !ui.blocking()) interact();
  else ui.key(e.code);
});
window.addEventListener('keyup', (e) => {
  held.delete(e.key.toLowerCase());
  syncMoveInput();
});
window.addEventListener('blur', () => { held.clear(); syncMoveInput(); });

canvas.addEventListener('click', () => {
  if (!ui.blocking() && !document.pointerLockElement) canvas.requestPointerLock?.();
});
document.addEventListener('mousemove', (e) => {
  if (document.pointerLockElement !== canvas) return;
  input.mx += e.movementX;
  input.my += e.movementY;
  input.lookingMouse = true;
});
canvas.addEventListener('wheel', (e) => { input.wheel += e.deltaY; }, { passive: true });

// Interaction (E) : parler à quelqu'un, ou sauvegarder au pied de l'arbre à runes
function nearSave() {
  const p = player.p;
  return Math.hypot(p.x - RUNE_TREE.x, p.z - RUNE_TREE.z) < 4.6;
}
function interact() {
  const npc = npcs.nearest(player.p);
  if (npc) {
    if (npc.kind === 'merchant') { ui.openDialog(npc); return; }
    ui.openDialog(npc);
    return;
  }
  if (nearSave()) {
    save({ x: SAVE_PT.x, z: SAVE_PT.z, yaw: SAVE_PT.yaw });
    ui.saved();
  }
}

// Redimensionnement
window.addEventListener('resize', () => {
  const w = window.innerWidth, h = window.innerHeight;
  camera.aspect = w / h;
  camera.updateProjectionMatrix();
  renderer.setSize(w, h);
  composer.setSize(w, h);
  bloom.setSize(w, h);
});

// Boucle
let last = performance.now();
let t = 0, uiT = 0;
function frame() {
  const now = performance.now();
  const dt = Math.min(0.05, (now - last) / 1000);
  last = now;
  t += dt;
  state.time = t;

  if (ui.blocking()) { input.forward = input.back = input.left = input.right = input.run = false; }
  else syncMoveInput();
  input.lookingMouse = input.lookingMouse && document.pointerLockElement === canvas;
  player.update(dt, t, input, camera);
  input.lookingMouse = false;

  ctx.camPos.copy(camera.position);
  for (const fn of animators) fn(t, dt);
  npcs.update(t, dt, player.p);
  effects.update(dt, t, player);
  lights.update(t, camera.position);

  // Invite affichée près d'un personnage ou du point de sauvegarde
  if (!ui.blocking()) {
    const near = npcs.nearest(player.p);
    if (near) ui.prompt(`E — Parler à ${near.name}`);
    else if (nearSave()) ui.prompt('E — Sauvegarder au pied de l’arbre à runes');
    else ui.prompt('');
  }
  ui.update(dt);
  uiT += dt;
  if (uiT > 0.25) { uiT = 0; ui.render(); }

  composer.render();
  requestAnimationFrame(frame);
}

// Démarrage : le fondu d'entrée puis le nom de la zone
setTimeout(() => document.body.classList.add('ready'), 400);
setTimeout(() => ui.zone(ZONE.name, ZONE.sub), 1800);
ping();
frame();

// Accès de test (console) : état et personnage
window.__eternombre = { state, player, npcs, ui, camera, scene, renderer, SPAWN_CAMP };
