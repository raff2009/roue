// Point d'entrée : rendu, éclairage, monde (marché, forêt, auberge, ville), boucle de jeu, dialogues et entrées.
import * as THREE from 'three';
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js';
import { LightSystem } from './engine/lights.js';
import { createFxPass, applyFx } from './engine/fx.js';
import { buildForest } from './world/forest.js';
import { buildMarket } from './world/market.js';
import { buildAmbient } from './world/ambient.js';
import { buildNpcs } from './world/npcs.js';
import { buildTavern } from './world/tavern.js';
import { buildTown } from './world/town.js';
import { crowd } from './world/crowd.js';
import { initAtlas } from './atlas/overlay.js';
import { createPlayer } from './world/player.js';
import { buildChest, setChestOpen, setChestLocked } from './world/chests.js';
import { portraitURL } from './world/portrait.js';
import { setSpeech } from './world/bubbles.js';
import { createEffects } from './game/effects.js';
import { createUI } from './ui/ui.js';
import { createDrunk } from './game/drunk.js';
import * as audio from './game/audio.js';
import * as actions from './game/actions.js';
import { state, load, save, ping, onChange, tick, addBuff, hasBuff } from './game/state.js';
import { CHESTS, HIDDEN_CHEST } from './game/data.js';
import { SPAWN_NEW, SPAWN_CAMP, RUNE_TREE, CAMPFIRE, ZONE, TOWN, INN } from './config.js';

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
  camera,
  animate(fn) { animators.push(fn); },
};

// Post-traitement : bloom léger, mise au point et effets d'ivresse, puis sortie en sRGB
const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
const bloom = new UnrealBloomPass(new THREE.Vector2(window.innerWidth, window.innerHeight), 0.32, 0.55, 0.9);
composer.addPass(bloom);
const fx = createFxPass();
composer.addPass(fx);
composer.addPass(new OutputPass());

// Monde
const forest = buildForest(scene, ctx);
const market = buildMarket(scene, ctx);
buildAmbient(scene, ctx);
const npcs = buildNpcs(scene);
scene.add(crowd.group);
const tavern = buildTavern(scene, ctx);
const town = buildTown(scene, ctx);

// Sol : l'auberge a ses deux étages ; le reste suit la forêt (aplanie sous Corbeval)
const heightAt = (x, z) => tavern.heightAt(x, z) ?? forest.heightAt(x, z);

// Coffre caché de la forêt : posé sur une place libre, près de son emplacement de départ
const HIDDEN = {
  ...HIDDEN_CHEST,
  ...clearSpot(HIDDEN_CHEST.x, HIDDEN_CHEST.z, [...forest.obstacles, ...market.circles, ...npcs.obstacles]),
};
const colliders = {
  circles: [...forest.obstacles, ...market.circles, ...npcs.obstacles, ...tavern.circles, ...town.circles,
    { x: HIDDEN.x, z: HIDDEN.z, r: 0.5 }],
  rects: [...market.rects, ...tavern.rects, ...town.rects],
  ceilings: tavern.ceilings,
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
const player = createPlayer(scene, { spawn, heightAt, colliders });
player.teleport(spawn.x, spawn.z, spawn.yaw);
const effects = createEffects(scene);

// Ivresse : effets, contrôles et perte de connaissance (dehors, sur le pavé, avec la gueule de bois)
const drunk = createDrunk({
  onPassOut: passOut,
  onHiccup: () => { if (audio.isOn()) audio.hiccup(); },
});

// Mise au point sur le PNJ à qui l'on parle (l'arrière-plan se floute)
const focus = { npc: null, on: false, k: 0 };
const _wp = new THREE.Vector3();
const _fp = new THREE.Vector3();
const _ft = new THREE.Vector3();
const _look = new THREE.Vector3();

const ui = createUI({
  hooks: {
    forge: () => market.hooks.forge(),
    chestOpen: (id) => openChestMesh(id, false),
    nearFire: () => Math.hypot(player.p.x - CAMPFIRE.x, player.p.z - CAMPFIRE.z) < 7,
    focus: (npc) => { focus.npc = npc; focus.on = true; },
    unfocus: () => { focus.on = false; },
    portrait: (npc) => portraitURL(renderer, npc),
    react: (npc, line) => {
      if (npc.ch) npc.ch.pocketT = 1.2;               // le marchand range une pièce dans sa poche
      if (npc.bubble && line) setSpeech(npc.bubble, line);
    },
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
  audio.unlock();                                     // le son démarre à la première touche
  if (['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'].includes(e.code)) e.preventDefault();
  if (e.repeat) return;
  const letter = e.key.toLowerCase();                 // M se lit à la lettre, comme ZQSD (AZERTY)
  if (atlas.isOpen()) { if (letter === 'm' || e.key === 'Escape') atlas.close(); return; }   // carte ouverte : seules M et Échap comptent
  if (letter === 'm' && !ui.blocking() && !drunk.busy) { atlas.open(); return; }             // carte du Royaume
  held.add(letter);
  syncMoveInput();
  if (e.code === 'Space' && !ui.blocking() && !drunk.busy) input.jump = true;
  if (e.code === 'KeyE' && !ui.blocking() && !drunk.busy) interact();
  else ui.key(e.code);
});
window.addEventListener('keyup', (e) => {
  held.delete(e.key.toLowerCase());
  syncMoveInput();
});
window.addEventListener('blur', () => { held.clear(); syncMoveInput(); });

// Carte du Royaume (touche M) : pendant qu'elle est ouverte, le joueur ne bouge pas
const atlas = initAtlas({
  onOpen: () => { held.clear(); syncMoveInput(); input.jump = false; document.exitPointerLock?.(); },
});

// Clic : sur un PNJ, on lui parle (souris libre seulement) ; ailleurs, la souris se verrouille pour regarder
canvas.addEventListener('click', (e) => {
  audio.unlock();
  if (document.pointerLockElement === canvas) return;  // souris verrouillée : pas de clic de dialogue
  if (ui.blocking() || drunk.busy) return;
  const npc = pickTalker(e.clientX, e.clientY);
  if (npc) {
    const w = worldXZ(npc);
    if (!w || Math.hypot(w.x - player.p.x, w.z - player.p.z) > 6) ui.toast('Approchez-vous : il ne crie pas si fort.');
    else talkTo(npc);
    return;
  }
  canvas.requestPointerLock?.();
});
document.addEventListener('mousemove', (e) => {
  if (document.pointerLockElement !== canvas) return;
  input.mx += e.movementX;
  input.my += e.movementY;
  input.lookingMouse = true;
});
canvas.addEventListener('wheel', (e) => { input.wheel += e.deltaY; }, { passive: true });

// Position d'un PNJ au sol (ou null s'il n'en a pas)
function worldXZ(n) {
  if (n.ch?.root) return n.ch.root.getWorldPosition(_wp);
  if (typeof n.x === 'number') return _wp.set(n.x, 0, n.z);
  return null;
}

// Tous les personnages qui se parlent : marché, auberge, ville
function talkers() {
  return [...npcs.list, ...tavern.list, ...town.list].filter((n) => n.services?.length);
}

// Le PNJ le plus proche à moins de 3 m (rien pendant l'invisibilité : on ne vous voit plus)
function nearestTalk(p, maxD = 3.0) {
  if (hasBuff('invis')) return null;
  let best = null, bestD = maxD;
  for (const n of talkers()) {
    const w = worldXZ(n);
    if (!w) continue;
    const d = Math.hypot(w.x - p.x, w.z - p.z);
    if (d < bestD) { best = n; bestD = d; }
  }
  return best;
}

// Clic sur un personnage : le premier objet touché par le rayon qui appartient à un PNJ
const raycaster = new THREE.Raycaster();
const _ndc = new THREE.Vector2();
function pickTalker(cx, cy) {
  if (hasBuff('invis')) return null;
  const list = talkers().filter((n) => n.ch?.root);
  if (!list.length) return null;
  const byRoot = new Map(list.map((n) => [n.ch.root, n]));
  _ndc.set((cx / window.innerWidth) * 2 - 1, -(cy / window.innerHeight) * 2 + 1);
  raycaster.setFromCamera(_ndc, camera);
  const hit = raycaster.intersectObjects(list.map((n) => n.ch.root), true)[0];
  if (!hit) return null;
  for (let o = hit.object; o; o = o.parent) if (byRoot.has(o)) return byRoot.get(o);
  return null;
}

function talkTo(npc) {
  if (!npc || hasBuff('invis')) return;
  ui.openDialog(npc);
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
function nearSave() {
  const p = player.p;
  return Math.hypot(p.x - RUNE_TREE.x, p.z - RUNE_TREE.z) < 4.6;
}
// Le lit de l'étage : à l'étage (y > 2,5 m) et à moins de 2,4 m
function nearBed() {
  const b = INN.bed, p = player.p;
  return p.y > 2.5 && Math.hypot(p.x - b.x, p.z - b.z) < 2.4;
}

// Dormir : la partie est sauvegardée à côté du lit, et l'on récupère sa vie et son souffle
function sleep() {
  const b = INN.bed;
  save({ x: b.x - 1.2, z: b.z, yaw: Math.PI / 2 });
  state.end = state.maxEnd;
  ping();
  ui.toast('Vous dormez jusqu’à l’aube. Partie sauvegardée.');
}

// E : parler (le plus proche), dormir au lit, ouvrir un coffre, ou sauvegarder au pied de l'arbre à runes
function interact() {
  const npc = nearestTalk(player.p);
  if (npc) { ui.openDialog(npc); return; }
  if (nearBed()) { sleep(); return; }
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

// Séquence de perte de connaissance : fondu, réveil dehors devant la porte, quelques pièces perdues
const fadeEl = document.getElementById('fade');
function fadeTo(v, secs) {
  fadeEl.style.transition = `opacity ${secs}s ease`;
  fadeEl.style.opacity = String(v);
}
function passOut() {
  ui.closeAll();
  fadeTo(1, 1.4);
  setTimeout(() => {
    player.teleport(2.2, INN.doorZ, Math.PI / 2);      // dehors, sur le pavé, devant la porte
    const lost = Math.min(state.gold, Math.round(state.gold * 0.1) + 5);
    state.gold -= lost;
    addBuff('gueule', 'Gueule de bois', 120);           // émet déjà l'état
    drunk.finish();                                      // ivresse remise à zéro
    ping();
    ui.toast(lost > 0 ? `Au réveil, ${lost} or ont disparu de votre bourse.` : 'Au réveil, la tête pèse une tonne.');
    fadeTo(0, 2.2);
  }, 1600);
}

// Zone : bannière à l'entrée de l'auberge et de Corbeval
let zoneNow = 'autre';
function checkZone() {
  const p = player.p;
  const where = tavern.inside(p.x, p.z) ? 'taverne'
    : (p.z > TOWN.z0 && p.z < TOWN.z1 && Math.abs(p.x) < TOWN.x1) ? 'ville' : 'autre';
  if (where === zoneNow) return;
  zoneNow = where;
  if (where === 'taverne') ui.zone('Le Sanglier Noir', 'Taverne de Corbeval');
  else if (where === 'ville') ui.zone('Corbeval', 'Petite ville voisine');
  else ui.zone(ZONE.name, ZONE.sub);                      // retour dans la forêt du marché
}

// Caméra : gros plan sur le PNJ pendant le dialogue, puis retour derrière le joueur
function updateFocus(dt) {
  focus.k += ((focus.on ? 1 : 0) - focus.k) * Math.min(1, dt * 5);
  if (focus.k < 0.002) { focus.k = 0; return; }
  const w = focus.npc && worldXZ(focus.npc);
  if (!w) return;
  const hx = w.x, hz = w.z;
  let dx = player.p.x - hx, dz = player.p.z - hz;
  const L = Math.hypot(dx, dz) || 1;
  dx /= L; dz /= L;
  const gy = heightAt(hx, hz);
  _fp.set(hx + dx * 2.5, gy + 1.7, hz + dz * 2.5);
  _ft.set(hx, gy + 1.35, hz);
  _look.set(player.p.x, player.p.y + 1.3, player.p.z).lerp(_ft, focus.k);
  camera.position.lerp(_fp, focus.k);
  camera.lookAt(_look);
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

  // Ivresse : effets d'écran, contrôles (inversés, dérive) et perte de connaissance
  const df = drunk.update(dt);
  const blocked = ui.blocking() || drunk.busy;
  if (blocked) {
    input.forward = input.back = input.left = input.right = input.run = false;
  } else {
    syncMoveInput();
    if (df.inverted) {
      [input.forward, input.back] = [input.back, input.forward];
      [input.left, input.right] = [input.right, input.left];
    }
    if (df.drift > 0.05 && (input.forward || input.back)) {
      const s = Math.sin(t * 1.4) * df.drift;
      if (s > 0.7) input.right = true;
      else if (s < -0.7) input.left = true;
    }
  }
  input.lookingMouse = input.lookingMouse && document.pointerLockElement === canvas;
  player.update(dt, t, input, camera);
  input.lookingMouse = false;

  updateFocus(dt);
  if (df.sway > 0.02) camera.rotateZ(Math.sin(t * 0.6) * 0.035 * df.sway);
  checkZone();

  ctx.camPos.copy(camera.position);
  for (const fn of animators) fn(t, dt);
  npcs.update(t, dt, player.p);
  forest.update(t, dt, player.p);
  const tm = tavern.update(t, dt, player.p);
  town.update(t, dt, player.p);
  crowd.update();
  audio.setMix({ tavern: tm.tavern, fire: tm.fire, wind: 0.6 * (1 - 0.5 * tm.tavern), lute: tm.lute });
  audio.updateFire(dt, tm.fire);
  audio.luteUpdate(dt, tm.lute > 0.3);
  effects.update(dt, t, player);
  lights.update(t, camera.position);

  // Coffre caché : absent tant que la carte n'a pas été utilisée
  const revealed = !!state.revealed[HIDDEN.id];
  hiddenMesh.root.visible = revealed;
  beam.visible = revealed;
  if (revealed) beam.material.opacity = 0.16 + 0.06 * Math.sin(2.2 * t);

  // Invite affichée près d'un PNJ, du lit, d'un coffre ou du point de sauvegarde
  if (!ui.blocking() && !drunk.busy) {
    const near = nearestTalk(player.p);
    if (near) ui.prompt(`E — Parler à ${near.name}`);
    else if (nearBed()) ui.prompt('E — Dormir jusqu’à l’aube (sauvegarde)');
    else if (nearChest()) ui.prompt('E — Ouvrir le coffre');
    else if (nearSave()) ui.prompt('E — Sauvegarder au pied de l’arbre à runes');
    else ui.prompt('');
  }

  // Écran : mise au point pendant le dialogue, effets d'ivresse, gueule de bois
  applyFx(fx, {
    time: t,
    focus: focus.k * 0.9,
    edge: df.edge,
    blur: Math.max(df.blur, hasBuff('gueule') ? 0.1 : 0),
    wobble: df.wobble,
    double: df.double,
    sat: df.sat,
    warm: df.warm,
    fade: 0,
  });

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
setTimeout(() => { if (zoneNow === 'autre') ui.zone(ZONE.name, ZONE.sub); }, 1800);
ping();
frame();

// Accès de test (console) : état, personnage, coffres, auberge, ville et ivresse
window.__eternombre = {
  state, player, npcs, ui, camera, scene, renderer, SPAWN_CAMP, market, actions, chestMeshes, CHESTS, HIDDEN,
  tavern, town, forest, drunk, audio, fx, atlas,
  talkTo, nearestTalk: () => nearestTalk(player.p), portrait: (n) => portraitURL(renderer, n),
  focusInfo: () => ({ on: focus.on, k: focus.k, name: focus.npc?.name ?? null }),
};
