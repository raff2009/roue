// Corbeval : petite ville au sud du marché. Une route pavée passe sous une porte (z 51), des maisons à colombages
// se succèdent de chaque côté, avec un puits, des lanternes et quatre villageois qui flânent.
import * as THREE from 'three';
import { Builder } from '../engine/geom.js';
import { rng } from '../engine/noise.js';
import { lantern, signBoard } from '../engine/props.js';
import { makeCharacter, pose } from './characters.js';
import { ROAD, TOWN } from '../config.js';
import { RUMOURS } from '../game/data.js';

const WELL = { x: 8.9, z: 80 };
const WEST = { x: -7.4, ry: Math.PI / 2, zs: [60, 72, 84, 96] };    // façades tournées vers la route
const EAST = { x: 7.4, ry: -Math.PI / 2, zs: [74, 86, 98] };
const LANTERNS = [[-4.2, 66], [4.2, 80], [-4.2, 90], [4.2, 98]];
const TUNICS = ['#4a3a2a', '#2e3a48', '#5a2a2a', '#3a4a30', '#5a4a28', '#3a3a46', '#6a4a2a'];
const HOUSE = { w: 5, d: 5.5, h: 3.6 };

// Pan de toit : de (zA, yA) à (zB, yB), faîte le long de x
function slope(p, zA, yA, zB, yB, width) {
  const dz = zB - zA, dy = yB - yA, L = Math.hypot(dz, dy);
  p.box(width, 0.22, L + 0.3, 0, (yA + yB) / 2 + 0.11, (zA + zB) / 2, 'roof', -Math.atan2(dy, dz), 0, 0);
}

// Maison à colombages, façade (+z locale) tournée par ry. Retourne son encombrement au sol.
function house(b, x, z, ry, { w = HOUSE.w, d = HOUSE.d, h = HOUSE.h, plaster = 'plasterWarm' } = {}) {
  const p = b.with(x, 0, z, ry);
  const over = 0.5, ridge = h + 1.8;
  p.box(w, 1.2, d, 0, 0.6, 0, 'stone');                                    // soubassement de pierre
  p.box(w, h - 1.2, d, 0, (1.2 + h) / 2, 0, plaster);                      // étage en torchis
  for (const sx of [-1, 1]) p.box(0.14, h - 1.2, 0.12, sx * (w / 2 - 0.12), (1.2 + h) / 2, d / 2 + 0.03, 'woodBlack');
  p.box(w, 0.14, 0.12, 0, h - 0.15, d / 2 + 0.03, 'woodBlack');            // lisses de colombage
  p.box(w, 0.14, 0.12, 0, 1.25, d / 2 + 0.03, 'woodBlack');
  p.box(0.9, 1.9, 0.1, 0, 0.95, d / 2 + 0.04, 'woodDark');                 // porte
  for (const sx of [-1, 1]) p.box(0.8, 0.8, 0.08, sx * w / 3, 2.3, d / 2 + 0.05, 'window');
  for (const sx of [-1, 1]) p.with(sx * w / 2, 0, 0).extrudeZY([[-d / 2 - over, h], [d / 2 + over, h], [0, ridge]], 0.25, plaster);
  slope(p, 0, ridge, d / 2 + over, h, w + 0.6);
  slope(p, -d / 2 - over, h, 0, ridge, w + 0.6);
  p.box(0.5, 1.2, 0.5, -w / 4, ridge + 0.3, -d / 5, 'stoneDark');           // cheminée
  const c = Math.abs(Math.cos(ry)), s = Math.abs(Math.sin(ry));
  const ex = (c * w + s * d) / 2 + 0.15, ez = (s * w + c * d) / 2 + 0.15;
  return { x0: x - ex, x1: x + ex, z0: z - ez, z1: z + ez };
}

export function buildTown(scene, ctx) {
  const r = rng(7733);
  const pick = (a) => a[Math.floor(r() * a.length)];
  const group = new THREE.Group();
  group.name = 'town';
  scene.add(group);
  const sh = new Builder('town');
  const rects = [], circles = [];
  const list = [];

  // Route pavée
  const zm = (ROAD.z0 + ROAD.z1) / 2;
  sh.box(ROAD.halfW * 2, 0.04, ROAD.z1 - ROAD.z0, 0, 0.03, zm, 'cobble');

  // Porte de la ville : deux piliers de pierre, un linteau, et l'enseigne (face au nord)
  const gz = TOWN.gateZ;
  sh.box(0.9, 4.6, 0.9, -3.7, 2.3, gz, 'stone');
  sh.box(0.9, 4.6, 0.9, 3.7, 2.3, gz, 'stone');
  sh.box(8.3, 0.5, 0.9, 0, 4.45, gz, 'stone');
  rects.push({ x0: -4.15, x1: -3.25, z0: gz - 0.45, z1: gz + 0.45 }, { x0: 3.25, x1: 4.15, z0: gz - 0.45, z1: gz + 0.45 });
  signBoard(group, 0, 3.55, gz - 0.42, Math.PI, ['CORBEVAL'], { w: 3.0, h: 0.9, title: '', bg: '#2e2118', post: false });

  // Maisons : une rangée à l'ouest, une à l'est, toutes tournées vers la route
  for (const z of WEST.zs) rects.push(house(sh, WEST.x, z, WEST.ry));
  for (const z of EAST.zs) rects.push(house(sh, EAST.x, z, EAST.ry));

  // Puits au milieu de la rue, dans l'espace entre deux maisons de l'est
  sh.cyl(0.8, 0.85, 0.9, 12, WELL.x, 0.45, WELL.z, 'stone');
  sh.cyl(0.6, 0.6, 0.02, 12, WELL.x, 0.86, WELL.z, 'water');
  sh.box(0.12, 1.7, 0.12, WELL.x - 0.8, 1.2, WELL.z, 'woodDark');
  sh.box(0.12, 1.7, 0.12, WELL.x + 0.8, 1.2, WELL.z, 'woodDark');
  sh.cone(1.2, 0.7, 6, WELL.x, 2.9, WELL.z, 'roof');
  circles.push({ x: WELL.x, z: WELL.z, r: 0.95 });

  // Lanternes de rue : poteau de fer, vitre chaude, lumière douce
  for (const [x, z] of LANTERNS) {
    lantern(sh, x, 0, z, 0);
    circles.push({ x, z, r: 0.25 });
    ctx.lights.anchor(x, 2.7, z, '#ffb060', 0.9, 14);
    ctx.lights.flame(group, x, 2.7, z, { size: 0.7, light: false, intensity: 0 });
  }

  sh.build(group, { cast: true, receive: true });

  // Villageois qui flânent sur la route, entre la porte et le puits
  const walkers = [];
  for (let i = 0; i < 4; i++) {
    const o = {
      race: r() < 0.3 ? 'goblin' : 'human', tunic: pick(TUNICS), hood: r() < 0.3 ? '#2a1c33' : null,
      cape: r() < 0.2 ? '#2a3a5a' : null, carry: r() < 0.3, apron: r() < 0.15,
    };
    const ch = makeCharacter(o);
    const x = (r() - 0.5) * 4, z = 56 + r() * 40;
    ch.root.position.set(x, 0, z);
    group.add(ch.root);
    const w = {
      kind: 'townsfolk', name: 'Villageois', title: 'Habitant de Corbeval', services: ['talk'],
      lines: [pick(RUMOURS), pick(RUMOURS)], x, z, ch, tx: x, tz: z, wait: r() * 3, speed: 0.8 + r() * 0.5,
    };
    walkers.push(w);
    list.push(w);
  }

  function update(t, dt, player) {
    for (const w of walkers) {
      w.ch.root.visible = Math.hypot(w.x - player.x, w.z - player.z) < 48;
      let speed = 0;
      if (w.wait > 0) {
        w.wait -= dt;
      } else {
        const dx = w.tx - w.x, dz = w.tz - w.z, d = Math.hypot(dx, dz);
        if (d < 0.2) {
          w.tx = (r() - 0.5) * 4;
          w.tz = 54 + r() * 44;
          w.wait = 2 + r() * 3;
        } else {
          speed = w.speed;
          const step = Math.min(d, speed * dt);
          w.x += (dx / d) * step; w.z += (dz / d) * step;
          w.ch.root.rotation.y = Math.atan2(dx, dz);
        }
      }
      w.ch.root.position.set(w.x, 0, w.z);
      pose(w.ch, t, speed / 2.2, dt);
    }
  }

  return { group, rects, circles, list, update };
}
