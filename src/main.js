// Point d'entrée : rendu, chargement progressif, boucle d'animation, détection des zones.
// Paramètres d'URL utiles : ?debug (statistiques), ?pos=x,y,z ?yaw=rad ?pitch=rad (point de vue de départ).
import * as THREE from 'three';
import { buildTerrain, buildWater } from './terrain.js';
import { buildPaths } from './paths.js';
import { buildCastle } from './castle.js';
import { buildMarket } from './market.js';
import { buildVillage } from './village.js';
import { buildCave } from './cave.js';
import { buildWild } from './wild.js';
import { LightSystem } from './lights.js';
import { setupSky } from './sky.js';
import { FlyControls } from './camera.js';
import { UI } from './ui.js';
import { zoneAt, MARKET } from './layout.js';

const yieldFrame = () => new Promise((resolve) => requestAnimationFrame(() => resolve()));

async function main() {
  // Rendu
  const renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'high-performance' });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.5));
  renderer.setSize(window.innerWidth, window.innerHeight);
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.05;
  document.body.prepend(renderer.domElement);
  renderer.domElement.id = 'scene';

  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(62, window.innerWidth / window.innerHeight, 0.5, 3000);

  const ui = new UI();
  const sky = setupSky(scene);
  const lights = new LightSystem(scene);
  const controls = new FlyControls(camera, renderer.domElement);
  controls.onLockChange = (locked) => ui.setLocked(locked);
  ui.setLocked(false);

  // Points d'accès aux systèmes de construction
  const animators = [];
  const ctx = {
    lights,
    animate: (fn) => animators.push(fn),
    renderer,
    scene,
  };

  // Pose de départ (près du Grand Marché, face au nord) ou paramètres d'URL
  const q = new URLSearchParams(location.search);
  const start = { x: 0, y: 22, z: 60, yaw: 0, pitch: -0.12 };
  if (q.has('pos')) {
    const [x, y, z] = q.get('pos').split(',').map(Number);
    Object.assign(start, { x, y, z });
  }
  if (q.has('yaw')) start.yaw = Number(q.get('yaw'));
  if (q.has('pitch')) start.pitch = Number(q.get('pitch'));
  controls.setPose(start.x, start.y, start.z, start.yaw, start.pitch);

  // Chargement progressif (le navigateur reste réactif entre les étapes)
  ui.setProgress(0, 'Relief du monde…');
  const terrain = await buildTerrain(scene, {
    onProgress: (p) => ui.setProgress(p * 0.5, 'Relief du monde…'),
    frame: yieldFrame,
  });
  ui.setProgress(0.52, 'Rivière et chemins…');
  buildWater(scene);
  await yieldFrame();
  buildPaths(scene, ctx);
  await yieldFrame();

  ui.setProgress(0.6, 'Le château de Valmorne…');
  buildCastle(scene, ctx);
  await yieldFrame();
  ui.setProgress(0.7, 'Le Grand Marché…');
  buildMarket(scene, ctx);
  await yieldFrame();
  ui.setProgress(0.8, 'Le village de Cendrebois…');
  buildVillage(scene, ctx);
  await yieldFrame();
  ui.setProgress(0.88, 'Les profondeurs de Morrhane…');
  buildCave(scene, ctx);
  await yieldFrame();
  ui.setProgress(0.94, 'Les landes et le cimetière…');
  buildWild(scene, ctx);
  await yieldFrame();
  ui.setProgress(1, 'Prêt');

  // Boucle d'animation
  let last = performance.now();
  let time = 0;
  const loop = (now) => {
    requestAnimationFrame(loop);
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    time += dt;

    controls.update(dt);
    terrain.update(camera.position);
    lights.update(time, camera.position);
    sky.follow(camera.position);
    for (const fn of animators) fn(time, dt);

    const zone = zoneAt(camera.position.x, camera.position.z);
    ui.updateZone(zone, dt);
    ui.drawMinimap(camera.position, controls.yaw);
    const p = camera.position;
    ui.updateStats(dt, renderer, `Zone ${zone ? zone.id : '—'}  Pos ${p.x.toFixed(0)}, ${p.y.toFixed(0)}, ${p.z.toFixed(0)}`);

    renderer.render(scene, camera);
  };
  requestAnimationFrame((now) => {
    last = now;
    loop(now);
  });

  window.addEventListener('resize', () => {
    camera.aspect = window.innerWidth / window.innerHeight;
    camera.updateProjectionMatrix();
    renderer.setSize(window.innerWidth, window.innerHeight);
  });

  // Accès pour les tests (console du navigateur)
  window.__world = { scene, camera, renderer, controls, ui, lights, terrain, sky, market: MARKET };
  ui.hideLoader();
}

main().catch((err) => {
  console.error(err);
  const el = document.getElementById('loader-status');
  if (el) el.textContent = 'Erreur : ' + (err && err.message ? err.message : err);
});
