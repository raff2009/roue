// Point d'entrée : rendu, éclairage, construction du monde, boucle de jeu et entrées.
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
import { buildChest, setChestOpen, setChestLocked } from './world/chests.js';
import { createEffects } from './game/effects.js';
import { createUI } from './ui/ui.js';
import * as actions from './game/actions.js';
import { state, load, save, ping, onChange, tick } from './game/state.js';
import { CHESTS, HIDDEN_CHEST } from './game/data.js';
import { SPAWN_NEW, SPAWN_CAMP, RUNE_TREE, CAMPFIRE, ZONE } from './config.js';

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

// Coffre caché de la forêt : posé sur une place libre, près de son emplacement de départ
const HIDDEN = {
  ...HIDDEN_CHEST,
  ...clearSpot(HIDDEN_CHEST.x, HIDDEN_CHEST.z, [...forest.obstacles, ...market.circles, ...npcs.obstacles]),
};
const colliders = {
  circles: [...forest.obstacles, ...market.circles, ...npcs.obstacles, { x: HIDDEN.x, z: HIDDEN.z, r: 0.5 }],
  rects: market.rects,
};

// Coffres : ceux du marché, puis le coffre caché (visible et lumineux seulement une fois la carte utilisée)
const hiddenMesh = buildChest(scene, ctx, HIDDEN);
hiddenMesh.root.position.y = forest.heightAt(HIDDEN.x, HIDDEN.z);
hiddenMesh.root.visible = false;
const beam = new THREE.Mesh(
  new THREE.CylinderGeometry(0.35, 0.5, 14, 10, 1, true),
  new THREE.MeshBasicMaterial({
    color: '#ffd27a', transparent: true, opacity: 0.2, blending: THREE.AdditiveBlending,
    depthWrite: false, side: THREE.DoubleSide,
  }),
);
beam.position.set(HIDDEN.x, hiddenMesh.root.position.y + 7, HIDDEN.z);
beam.visible = false;
scene.add(beam);
const chestMeshes = new Map([...market.chests, [HIDDEN.id, hiddenMesh]]);
// Coffres avec lesquels on peut interagir en ce moment
const usableChests = () => (state.revealed[HIDDEN.id] ? [...CHESTS, HIDDEN] : CHESTS);

// Sauvegarde ou nouvelle partie : la tente du réveil pour commencer
const hasSave = load();
const spawn = hasSave && state.saved ? state.saved : SPAWN_NEW;
const player = createPlayer(scene, { spawn, heightAt: forest.heightAt, colliders });
player.teleport(spawn.x, spawn.z, spawn.yaw);
const effects = createEffects(scene);
const ui = createUI({
  hooks: {
    forge: () => market.hooks.forge(),
    chestOpen: (id) => openChestMesh(id, false),
    nearFire: () => Math.hypot(player.p.x - CAMPFIRE.x, player.p.z - CAMPFIRE.z) < 7,
  },
});
const SAVE_PT = { x: RUNE_TREE.x + 2.6, z: RUNE_TREE.z + 1.4, yaw: Math.PI };

// Coffres déjà ouverts dans la sauvegarde : couvercle levé tout de suite
for (const id of Object.keys(state.chests)) if (state.chests[id]) openChestMesh(id, true);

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

// Interaction (E) : parler à quelqu'un, ouvrir un coffre, ou sauvegarder au pied de l'arbre à runes
function nearSave() {
  const p = player.p;
  return Math.hypot(p.x - RUNE_TREE.x, p.z - RUNE_TREE.z) < 4.6;
}
// Coffre le plus proche à portée (2,2 m)
function nearChest() {
  const p = player.p;
  let best = null, bestD = 2.2;
  for (const c of usableChests()) {
    const d = Math.hypot(p.x - c.x, p.z - c.z);
    if (d < bestD) { best = c; bestD = d; }
  }
  return best;
}
function interact() {
  const npc = npcs.nearest(player.p);
  if (npc) { ui.openDialog(npc); return; }
  const chest = nearChest();
  if (chest) { ui.openChest(chest); return; }
  if (nearSave()) {
    save({ x: SAVE_PT.x, z: SAVE_PT.z, yaw: SAVE_PT.yaw });
    ui.saved();
  }
}

// Ouvre le couvercle d'un coffre (animé, ou instantané pour une sauvegarde)
function openChestMesh(id, instant) {
  const o = chestMeshes.get(id);
  if (o) setChestOpen(o, true, instant);
}

// Lame selon la forge et la rune de l'arme, verrous des coffres selon l'état du jeu
let bladeKey = '';
function syncWorld() {
  const m = state.gear.melee;
  if (m) {
    const lv = state.lv[m] ?? 1, rune = state.runes[m] ?? null;
    const key = `${m}|${lv}|${rune}`;
    if (key !== bladeKey) { bladeKey = key; player.setBlade(lv, rune); }
  }
  for (const c of [...CHESTS, HIDDEN]) setChestLocked(chestMeshes.get(c.id), actions.isLocked(c));
}

// Place libre autour de (x0, z0) : ni arbre, ni étal, ni PNJ dans un rayon de 0,9 m
function clearSpot(x0, z0, circles) {
  for (let ring = 0; ring < 40; ring++) {
    const n = Math.max(1, ring * 8);
    for (let i = 0; i < n; i++) {
      const a = (i / n) * Math.PI * 2;
      const x = x0 + Math.cos(a) * ring * 0.8, z = z0 + Math.sin(a) * ring * 0.8;
      if (circles.every((c) => Math.hypot(c.x - x, c.z - z) > c.r + 0.9)) return { x, z };
    }
  }
  return { x: x0, z: z0 };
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
  tick(t, dt); // temps, durée des effets, maladie, régénération de l'amulette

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

  // Coffre caché : absent tant que la carte n'a pas été utilisée
  const revealed = !!state.revealed[HIDDEN.id];
  hiddenMesh.root.visible = revealed;
  beam.visible = revealed;
  if (revealed) beam.material.opacity = 0.16 + 0.06 * Math.sin(2.2 * t);

  // Invite affichée près d'un personnage, d'un coffre ou du point de sauvegarde
  if (!ui.blocking()) {
    const near = npcs.nearest(player.p);
    if (near) ui.prompt(`E — Parler à ${near.name}`);
    else if (nearChest()) ui.prompt('E — Ouvrir le coffre');
    else if (nearSave()) ui.prompt('E — Sauvegarder au pied de l’arbre à runes');
    else ui.prompt('');
  }
  ui.update(dt);
  uiT += dt;
  if (uiT > 0.25) { uiT = 0; ui.render(); }

  composer.render();
  requestAnimationFrame(frame);
}

// Démarrage : le monde suit l'état à chaque changement, puis le fondu d'entrée et le nom de la zone
onChange(syncWorld);
syncWorld();
setTimeout(() => document.body.classList.add('ready'), 400);
setTimeout(() => ui.zone(ZONE.name, ZONE.sub), 1800);
ping();
frame();

// Accès de test (console) : état, personnage et coffres
window.__eternombre = { state, player, npcs, ui, camera, scene, renderer, SPAWN_CAMP, market, actions, chestMeshes, CHESTS, HIDDEN };
