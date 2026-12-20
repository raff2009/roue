// Habitants du marché : marchands derrière leurs étals (ou à la taverne), vendeurs anonymes, passants qui flânent
// dans l'allée (ils s'écartent du joueur) et groupes assis avec leurs rumeurs.
import * as THREE from 'three';
import { Builder } from '../engine/geom.js';
import { rng } from '../engine/noise.js';
import { table, bench } from '../engine/props.js';
import { stallToWorld, stallSlots, CAMPFIRE } from '../config.js';
import { MERCHANTS, FILLER_STALLS, RUMOURS, GROUP_DIALOGUE } from '../game/data.js';
import { hasBuff } from '../game/state.js';
import { makeCharacter, pose } from './characters.js';

const TUNICS = ['#4a3a2a', '#2e3a48', '#5a2a2a', '#3a4a30', '#5a4a28', '#3a3a46', '#6a4a2a'];
const FILLER_IDLE = ['breathe', 'wipe', 'count', 'scratch', 'look', 'breathe'];

// Bulle de dialogue : parchemin rond avec texte, dessinée sur un canevas
function bubbleSprite(text) {
  const c = document.createElement('canvas');
  const g = c.getContext('2d');
  const W = 512;
  g.font = '26px Georgia, "Times New Roman", serif';
  const words = text.split(' ');
  const lines = [];
  let cur = '';
  for (const w of words) {
    const test = cur ? cur + ' ' + w : w;
    if (g.measureText(test).width > W - 60 && cur) { lines.push(cur); cur = w; } else cur = test;
  }
  if (cur) lines.push(cur);
  const H = 36 + lines.length * 34 + 28;
  c.width = W; c.height = H;
  const r = 26;
  g.fillStyle = '#f0e2b8';
  g.strokeStyle = '#3a2716';
  g.lineWidth = 6;
  g.beginPath();
  g.moveTo(r, 4); g.lineTo(W - r, 4); g.quadraticCurveTo(W - 4, 4, W - 4, r);
  g.lineTo(W - 4, H - 36 - r); g.quadraticCurveTo(W - 4, H - 36, W - r, H - 36);
  g.lineTo(W / 2 + 14, H - 36); g.lineTo(W / 2, H - 4); g.lineTo(W / 2 - 14, H - 36);
  g.lineTo(r, H - 36); g.quadraticCurveTo(4, H - 36, 4, H - 36 - r);
  g.lineTo(4, r); g.quadraticCurveTo(4, 4, r, 4);
  g.closePath(); g.fill(); g.stroke();
  g.fillStyle = '#2a1a0e';
  g.font = '26px Georgia, "Times New Roman", serif';
  g.textBaseline = 'middle';
  lines.forEach((l, i) => g.fillText(l, 30, 30 + i * 34 + 14));
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  const mat = new THREE.SpriteMaterial({ map: tex, transparent: true, depthWrite: false });
  const sp = new THREE.Sprite(mat);
  const worldW = 1.9;
  sp.scale.set(worldW, worldW * H / W, 1);
  sp.visible = false;
  sp.renderOrder = 5;
  return sp;
}

// Options d'apparence d'un marchand (données du fichier data.js)
function lookOpts(m) {
  const L = m.look ?? {};
  return {
    race: m.race, idle: m.idle, scale: L.scale ?? 1,
    tunic: L.tunic, hood: L.hood ? (L.hoodColor ?? L.tunic) : null, cape: L.cape,
    scarf: L.headscarf, apron: L.apron, age: L.age, hair: L.hair, robe: L.robe,
    hat: L.hat, glasses: L.glasses, prop: L.prop, beard: L.beard, blind: L.blind,
    tophat: L.tophat, teeth: L.teeth, vest: L.vest, belly: L.belly, quiver: L.quiver, elf: L.elf,
  };
}

function spawnHuman(parent, o, x, z, yaw, opts = {}) {
  const ch = makeCharacter(o);
  ch.root.position.set(x, 0, z);
  ch.root.rotation.y = yaw;
  if (opts.seatY !== undefined) {
    ch.seated = true;
    ch.root.position.y = opts.seatY - ch.legL;
    ch.hipL.rotation.x = -Math.PI / 2;
    ch.hipR.rotation.x = -Math.PI / 2;
  }
  parent.add(ch.root);
  return ch;
}

export function buildNpcs(scene) {
  const r = rng(90211);
  const group = new THREE.Group();
  group.name = 'npcs';
  scene.add(group);
  const list = [];
  const obstacles = [];
  const slots = stallSlots();
  const findSlot = (side, k) => slots.find((s) => s.side === side && s.k === k);

  // 1. Marchands nommés : derrière le comptoir de leur étal, ou à leur place à la taverne (pos)
  for (const m of MERCHANTS) {
    let x, z, ry;
    if (m.pos) {
      ({ x, z, ry } = m.pos);
    } else {
      const slot = findSlot(m.side, m.k);
      const p = stallToWorld(slot, 0, -0.35);
      x = p.x; z = p.z; ry = slot.ry;
    }
    const ch = spawnHuman(group, lookOpts(m), x, z, ry);
    const sp = bubbleSprite(m.hail);
    sp.position.set(0, ch.shoulderY + 1.05, 0);
    ch.root.add(sp);
    list.push({
      kind: 'merchant', id: m.id, name: m.name, title: m.title, shop: m.shop, services: m.services,
      sign: m.sign, lines: m.talk, hail: m.hail, x, z, ch, bubble: sp, bubbleRange: 4.2,
    });
  }

  // 2. Vendeurs anonymes : ils n'ont pas de boutique, mais ils bavardent
  for (const f of FILLER_STALLS) {
    const slot = findSlot(f.side, f.k);
    const p = stallToWorld(slot, (r() - 0.5) * 0.8, -0.35);
    const o = {
      race: f.race, tunic: TUNICS[Math.floor(r() * TUNICS.length)], apron: r() < 0.4, hood: r() < 0.3 ? '#2a1c33' : null,
      idle: FILLER_IDLE[Math.floor(r() * FILLER_IDLE.length)], scarf: r() < 0.25 ? '#8a2a2a' : null,
    };
    const ch = spawnHuman(group, o, p.x, p.z, slot.ry);
    const rumour = RUMOURS[Math.floor(r() * RUMOURS.length)];
    list.push({
      kind: 'filler', name: f.race === 'goblin' ? 'Gobelin marchand' : 'Vendeur', title: 'Vendeur',
      services: ['talk'], shop: null, lines: ['Rien à vendre aujourd’hui, ou presque.', rumour], x: p.x, z: p.z, ch,
    });
  }

  // 3. Passants : ils flânent dans l'allée et s'écartent du joueur
  const walkers = [];
  for (let i = 0; i < 9; i++) {
    const o = { race: r() < 0.4 ? 'goblin' : 'human', tunic: TUNICS[Math.floor(r() * TUNICS.length)],
      hood: r() < 0.35 ? '#2a1c33' : null, cape: r() < 0.25 ? '#2a3a5a' : null, carry: r() < 0.3 };
    const x = (r() - 0.5) * 5.2, z = -40 + r() * 70;
    const ch = spawnHuman(group, o, x, z, 0);
    const w = { kind: 'wander', name: 'Passant', title: 'Passant', shop: null, services: [], lines: [RUMOURS[Math.floor(r() * RUMOURS.length)]],
      x, z, ch, speed: 0.9 + r() * 0.5, tx: x, tz: z, wait: r() * 3, bubble: null };
    walkers.push(w);
    list.push(w);
  }

  // 4. Groupes assis : jeu de dés (ouest), murmures (près de la taverne), vieil homme (près du feu)
  const seat = (x, z, yaw, o) => spawnHuman(group, o, x, z, yaw, { seatY: 0.5 });
  const props = new Builder('npc-props');
  const diceC = { x: -11.4, z: -28 };
  table(props, diceC.x, 0, diceC.z, 1.6, 0.9, 0, 'wood');
  obstacles.push({ x: diceC.x, z: diceC.z, r: 1.0 });
  const diceSeats = [
    [diceC.x - 1.1, diceC.z, Math.PI / 2], [diceC.x + 1.1, diceC.z, -Math.PI / 2], [diceC.x, diceC.z + 1.0, Math.PI],
  ];
  const diceOpts = [
    { race: 'human', tunic: '#5a2a2a', hood: null }, { race: 'goblin', tunic: '#3a3a36', hood: '#2a1c33' }, { race: 'human', tunic: '#2e3a48', scarf: '#243044' },
  ];
  const diceChars = diceSeats.map(([x, z, yaw], i) => {
    props.with(x, 0, z).cyl(0.3, 0.32, 0.45, 8, 0, 0.22, 0, 'wood');
    return seat(x, z, yaw, diceOpts[i]);
  });
  list.push({ kind: 'seated', name: 'Joueurs de dés', title: 'Joueurs de dés', shop: null, services: [], lines: [GROUP_DIALOGUE.dice],
    x: diceC.x, z: diceC.z, ch: diceChars[0], extras: diceChars, bubble: null, bubbleRange: 5.5 });

  const bench0 = { x: 9.8, z: -36 };
  bench(props, bench0.x, 0, bench0.z, 1.8, Math.PI / 2);
  obstacles.push({ x: bench0.x, z: bench0.z, r: 1.0 });
  const whisperChars = [
    seat(bench0.x, bench0.z - 0.45, Math.PI / 2, { race: 'human', tunic: '#4a2e5a', hood: '#2a1c33' }),
    seat(bench0.x, bench0.z + 0.45, Math.PI / 2, { race: 'goblin', tunic: '#2a2a30', hood: '#18181c' }),
  ];
  list.push({ kind: 'seated', name: 'Chuchoteurs', title: 'Chuchoteurs', shop: null, services: [], lines: [GROUP_DIALOGUE.whisper],
    x: bench0.x, z: bench0.z, ch: whisperChars[0], extras: whisperChars, bubble: null, bubbleRange: 5.0 });

  const stump = { x: 4.7, z: -61.2 };
  props.with(stump.x, 0, stump.z).cyl(0.34, 0.36, 0.45, 8, 0, 0.22, 0, 'wood');
  obstacles.push({ x: stump.x, z: stump.z, r: 0.45 });
  const oldMan = seat(stump.x, stump.z, -Math.PI / 2, { race: 'human', age: true, tunic: '#5a4a3a', hood: '#3a3028', scale: 1 });
  list.push({ kind: 'seated', name: 'Vieil homme', title: 'Vieil homme', shop: null, services: [], lines: [GROUP_DIALOGUE.stump],
    x: stump.x, z: stump.z, ch: oldMan, extras: [oldMan], bubble: null, bubbleRange: 5.0 });

  props.build(scene);

  // Bulles de dialogue des groupes assis (une par groupe)
  for (const g of list.filter((n) => n.kind === 'seated')) {
    const sp = bubbleSprite(g.lines[0]);
    sp.position.set(g.x, 2.6, g.z);
    scene.add(sp);
    g.bubble = sp;
  }

  const tmp = new THREE.Vector3();
  function update(t, dt, player) {
    // Sous la potion d'invisibilité, les PNJ ne vous voient plus : ni salut, ni regard, ni bulle
    const seen = !hasBuff('invis');
    for (const n of list) {
      // Hors de portée de la vue : on ne dessine plus le personnage (économie d'appels de dessin)
      n.ch.root.visible = Math.hypot(n.x - player.x, n.z - player.z) < 48;
      if (n.kind === 'wander') {
        const dxp = n.x - player.x, dzp = n.z - player.z;
        const dp = Math.hypot(dxp, dzp);
        let speed = n.speed;
        if (dp < 2.4 && seen) {                                // s'écarte du joueur
          const k = 2.4 / Math.max(dp, 0.01);
          n.tx = THREE.MathUtils.clamp(n.x + dxp * k * 0.9, -3.3, 3.3);
          n.tz = n.z + dzp * k * 0.9;
          speed = 2.0;
          n.wait = 0;
        } else if (n.wait > 0) {
          n.wait -= dt;
          speed = 0;
        } else if (Math.hypot(n.tx - n.x, n.tz - n.z) < 0.4) {
          n.tx = (r() - 0.5) * 5.6;
          n.tz = -42 + r() * 74;
          n.wait = r() * 4;
        }
        const dx = n.tx - n.x, dz = n.tz - n.z, d = Math.hypot(dx, dz);
        if (speed > 0 && d > 0.05) {
          const step = Math.min(d, speed * dt);
          n.x += (dx / d) * step; n.z += (dz / d) * step;
          const yaw = Math.atan2(dx, dz);
          n.ch.root.rotation.y += Math.atan2(Math.sin(yaw - n.ch.root.rotation.y), Math.cos(yaw - n.ch.root.rotation.y)) * Math.min(1, dt * 8);
        }
        n.ch.root.position.x = n.x;
        n.ch.root.position.z = n.z;
        pose(n.ch, t, speed > 0 ? speed / 2.2 : 0, dt);
        continue;
      }
      // Personnages à l'arrêt : idle propre, salut du marchand quand on approche, regard vers le joueur
      const dx = player.x - n.x, dz = player.z - n.z;
      const dist0 = Math.hypot(dx, dz);
      if (n.kind === 'merchant') n.ch.wave = seen && dist0 < 4.2;
      pose(n.ch, t, 0, dt);
      if (seen && dist0 < 6 && n.kind !== 'seated') {
        const ang = Math.atan2(dx, dz) - n.ch.root.rotation.y;
        n.ch.head.rotation.y = THREE.MathUtils.clamp(Math.atan2(Math.sin(ang), Math.cos(ang)), -0.8, 0.8);
      }
      if (n.bubble) n.bubble.visible = seen && dist0 < n.bubbleRange;
    }
  }

  // Personnage le plus proche qu'on peut aborder (E)
  function nearest(pos, maxD = 2.6) {
    let best = null, bd = maxD;
    for (const n of list) {
      if (n.kind === 'wander') continue;
      tmp.set(n.x - pos.x, 0, n.z - pos.z);
      const d = tmp.length();
      if (d < bd) { bd = d; best = n; }
    }
    return best;
  }

  return { list, obstacles, update, nearest, walkers, campfire: CAMPFIRE };
}
