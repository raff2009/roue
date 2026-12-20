// La taverne du Sanglier Noir, à l'entrée de Corbeval : deux niveaux (salle au rez-de-chaussée, chambre à l'étage
// dont le lit sert de point de sauvegarde), comptoir, dix tables, cheminée, lustres en bois de cerf, escalier droit.
// Vingt-sept clients par groupes autour des tables, un barde près du feu, un chanteur, un bras de fer, une table de
// dés, un ivrogne endormi, une silhouette encapuchonnée (quête) et une serveuse qui circule.
import * as THREE from 'three';
import { Builder } from '../engine/geom.js';
import { rng } from '../engine/noise.js';
import { table, chair, bench, barrel, shelf, fireplace, candle, bed } from '../engine/props.js';
import { makeCharacter, pose } from './characters.js';
import { speechSprite, setSpeech } from './bubbles.js';
import { INN } from '../config.js';
import { TAVERN_TALK } from '../game/data.js';
import * as sfx from '../game/audio.js';

const { x0: X0, x1: X1, z0: Z0, z1: Z1, doorZ } = INN;
const UP = INN.up, ST = INN.stair;
const H_WALL = 3.2, H_FLOOR2 = UP.y, H_EAVE = 6.6, H_RIDGE = 9.1;
const FLOOR_Y = 0.03;                          // dessus du plancher de la salle (le sol extérieur est à 0)
const CX = (X0 + X1) / 2, CZ = (Z0 + Z1) / 2;
const FIRE = { x: 8.2, z: 66.55, y: 0.35 };    // âtre : ouverture de la cheminée, face au nord
const BARD = { x: 11.6, z: 65.5 };
const FREE_IDLE = ['talk', 'toast', 'laugh', 'drink', 'breathe'];
const NAMES = ['Hallen', 'Doria', 'Mauk', 'Ysolde', 'Varn', 'Tobbi', 'Krell', 'Mirra', 'Sorn', 'Pell', 'Ugrin', 'Lise',
  'Brann', 'Oddin', 'Nelle', 'Rook', 'Fenna', 'Garrow', 'Ilse', 'Torvin', 'Mabel', 'Grokk', 'Hesper', 'Dunn', 'Sable', 'Ketil'];

// Tables et tablées : seats = [angle autour de la table, geste]
const SEAT_GROUPS = [
  { table: [7.6, 58.8], r: 0.7, w: 1.1, seats: [[0, 'arm'], [Math.PI, 'arm']], bub: 'Pousse ! Pousse, bon sang !' },
  { table: [10.6, 58.8], r: 0.7, w: 1.4, seats: [[0, 'toast'], [Math.PI / 2, 'laugh'], [Math.PI, 'toast'], [-Math.PI / 2, 'drink']] },
  { table: [13.3, 58.2], r: 0.5, w: 1.0, seats: [[Math.PI / 2, 'laugh'], [-Math.PI / 2, 'drink']] },
  { table: [6.1, 62.4], r: 0.7, w: 1.1, seats: [[0, 'laugh'], [2.1, 'toast'], [4.2, 'breathe']] },
  { table: [9.6, 62.4], r: 0.7, w: 1.6, seats: [[Math.PI / 2, 'dice'], [-Math.PI / 2, 'dice'], [Math.PI, 'dice']], bub: 'Dix ! Sept ! Triche pas, Mauk !' },
  { table: [12.8, 62.4], r: 0.55, w: 1.0, seats: [[Math.PI, 'sleep'], [0, 'drink']], bub: 'Zzz... ce n’est pas la table... Zzz...' },
  { table: [6.9, 64.6], r: 0.7, w: 1.1, seats: [[0, 'laugh'], [2.1, 'toast'], [4.2, 'breathe']] },
  { table: [13.3, 65.0], r: 0.5, w: 1.0, seats: [[Math.PI / 2, 'laugh'], [-Math.PI / 2, 'drink']] },
  { table: [5.6, 57.0], r: 0.45, w: 0.8, seats: [[Math.PI, 'breathe'], [-Math.PI / 2, 'drink']] },
];

// Hauteur du sol : salle (plancher), rampe de l'escalier, chambre à l'étage. null dehors.
export function heightAt(x, z) {
  if (x > UP.x0 && x < UP.x1 && z > UP.z0 && z < UP.z1) return UP.y;
  if (x > ST.x0 && x < ST.x1 && z > ST.zTop && z < ST.zBot) return UP.y * (ST.zBot - z) / (ST.zBot - ST.zTop);
  if (x > X0 && x < X1 && z > Z0 && z < Z1) return FLOOR_Y;
  return null;
}
// Le joueur est-il dans la taverne ? (le toit se cache alors, pour voir la salle)
export function inside(x, z) { return x > X0 - 0.4 && x < X1 + 0.4 && z > Z0 - 0.4 && z < Z1 + 0.4; }
// Hauteur maximale de la caméra dans la taverne, selon la hauteur du joueur (lo..hi) : au rez-de-chaussée elle reste
// sous les poutres (2,9 m), à l'étage elle reste sous le plafond du grenier (6,4 m).
const CEILINGS = [
  { x0: X0, x1: X1, z0: Z0, z1: Z1, y: 2.75, lo: -1, hi: 1.2 },
  { x0: X0, x1: X1, z0: Z0, z1: Z1, y: 5.9, lo: 1.2, hi: 99 },
];

// Enseigne : tête de sanglier noir sur un rond de fer
function boarTexture() {
  const c = document.createElement('canvas');
  c.width = c.height = 256;
  const g = c.getContext('2d');
  g.fillStyle = '#4a4c52'; g.beginPath(); g.arc(128, 128, 126, 0, Math.PI * 2); g.fill();
  g.fillStyle = '#1e1e22'; g.beginPath(); g.arc(128, 128, 106, 0, Math.PI * 2); g.fill();
  g.fillStyle = '#050505';
  g.beginPath(); g.ellipse(128, 118, 56, 60, 0, 0, Math.PI * 2); g.fill();
  g.beginPath(); g.ellipse(128, 176, 40, 26, 0, 0, Math.PI * 2); g.fill();
  g.beginPath(); g.moveTo(84, 74); g.lineTo(68, 38); g.lineTo(106, 66); g.fill();
  g.beginPath(); g.moveTo(172, 74); g.lineTo(188, 38); g.lineTo(150, 66); g.fill();
  g.fillStyle = '#e8dcc0';
  g.beginPath(); g.moveTo(104, 182); g.quadraticCurveTo(90, 204, 112, 212); g.quadraticCurveTo(108, 198, 118, 186); g.fill();
  g.beginPath(); g.moveTo(152, 182); g.quadraticCurveTo(166, 204, 144, 212); g.quadraticCurveTo(148, 198, 138, 186); g.fill();
  g.fillStyle = '#c9a24a';
  g.beginPath(); g.arc(104, 108, 5, 0, 7); g.fill();
  g.beginPath(); g.arc(152, 108, 5, 0, 7); g.fill();
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

// Halo doux de fumée (texture dessinée une seule fois)
function makeSmokeTex() {
  const c = document.createElement('canvas');
  c.width = c.height = 128;
  const g = c.getContext('2d');
  const grd = g.createRadialGradient(64, 64, 4, 64, 64, 62);
  grd.addColorStop(0, 'rgba(255,255,255,0.9)');
  grd.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = grd;
  g.fillRect(0, 0, 128, 128);
  return new THREE.CanvasTexture(c);
}

// Bois de cerf fixé au mur : crâne plat et merrains qui s'avancent dans la salle (+z local)
function antlers(b, x, y, z, ry) {
  const p = b.with(x, y, z, ry);
  p.sph(0.08, 0, 0, 0, 'bone', 1, 0.7, 1.1, 8, 6);
  for (const s of [-1, 1]) {
    p.bar(s * 0.05, 0.05, 0, s * 0.3, 0.45, 0.3, 0.035, 'bone');
    p.bar(s * 0.12, 0.25, 0.14, s * 0.42, 0.3, 0.12, 0.025, 'bone');
    p.bar(s * 0.2, 0.36, 0.22, s * 0.36, 0.62, 0.22, 0.025, 'bone');
  }
}

export function buildTavern(scene, ctx) {
  const r = rng(5150);
  const pick = (a) => a[Math.floor(r() * a.length)];
  const group = new THREE.Group();
  group.name = 'tavern';
  scene.add(group);
  const sh = new Builder('inn');         // murs, planchers, décor : toujours visibles
  const rf = new Builder('inn-roof');    // toit : caché quand le joueur est dans la taverne
  const rects = [], circles = [];
  const list = [];                       // personnes : { name, title, services, lines, x, z, ch, ... }
  const groups = [];                     // tablées : une bulle partagée, des sons
  const ambientFns = [];

  // ---- Murs ----------------------------------------------------------------------------
  const wallX = (x, za, zb, ya, yb, key) => sh.box(0.5, yb - ya, zb - za, x, (ya + yb) / 2, (za + zb) / 2, key);
  const wallZ = (z, xa, xb, ya, yb, key) => sh.box(xb - xa, yb - ya, 0.5, (xa + xb) / 2, (ya + yb) / 2, z, key);
  // Rez-de-chaussée en pierre, porte ouverte à l'ouest (z 60,1 à 61,9)
  wallZ(Z0, X0, X1, 0, H_WALL, 'stone');
  wallX(X1, Z0, Z1, 0, H_WALL, 'stone');
  wallZ(Z1, X0, X1, 0, H_WALL, 'stone');
  wallX(X0, Z0, doorZ - 0.9, 0, H_WALL, 'stone');
  wallX(X0, doorZ + 0.9, Z1, 0, H_WALL, 'stone');
  wallX(X0, doorZ - 0.9, doorZ + 0.9, 2.5, H_WALL, 'stone');        // linteau
  // Étage en torchis clair
  wallZ(Z0, X0, X1, H_WALL, H_EAVE, 'plasterWarm');
  wallX(X1, Z0, Z1, H_WALL, H_EAVE, 'plasterWarm');
  wallZ(Z1, X0, X1, H_WALL, H_EAVE, 'plasterWarm');
  wallX(X0, Z0, Z1, H_WALL, H_EAVE, 'plasterWarm');
  // Cloisons de la chambre : mur ouest, et deux pans au sud qui laissent passer l'escalier
  wallX(UP.x0, Z0, UP.z1, H_FLOOR2, H_EAVE, 'plasterWarm');
  wallZ(UP.z1, UP.x0, ST.x0, H_FLOOR2, H_EAVE, 'plasterWarm');
  wallZ(UP.z1, ST.x1, X1, H_FLOOR2, H_EAVE, 'plasterWarm');
  // Collisions des murs (joueur et caméra) : le rez-de-chaussée est fermé, seule la porte ouest reste libre
  rects.push({ x0: X0 - 0.25, x1: X1 + 0.25, z0: Z0 - 0.25, z1: Z0 + 0.25 });   // nord
  rects.push({ x0: X1 - 0.25, x1: X1 + 0.25, z0: Z0, z1: Z1 });                   // est
  rects.push({ x0: X0 - 0.25, x1: X1 + 0.25, z0: Z1 - 0.25, z1: Z1 + 0.25 });     // sud
  rects.push({ x0: X0 - 0.25, x1: X0 + 0.25, z0: Z0, z1: doorZ - 0.9 });          // ouest, au nord de la porte
  rects.push({ x0: X0 - 0.25, x1: X0 + 0.25, z0: doorZ + 0.9, z1: Z1 });          // ouest, au sud de la porte
  // Cloisons de l'étage : elles ne bloquent qu'à partir de la hauteur du plancher de l'étage
  const UP_Y0 = H_FLOOR2 - 0.3;
  rects.push({ x0: UP.x0 - 0.25, x1: UP.x0 + 0.25, z0: Z0, z1: UP.z1, y0: UP_Y0 });
  rects.push({ x0: UP.x0 - 0.25, x1: ST.x0 + 0.25, z0: UP.z1 - 0.25, z1: UP.z1 + 0.25, y0: UP_Y0 });
  rects.push({ x0: ST.x1 - 0.25, x1: X1 + 0.25, z0: UP.z1 - 0.25, z1: UP.z1 + 0.25, y0: UP_Y0 });

  // Colombages : lisses et poteaux, placés devant le mur
  const frame = (axis, pos, a, b) => {
    for (const y of [H_WALL + 0.12, H_EAVE - 0.2]) {
      if (axis === 'z') sh.box(0.22, 0.24, b - a, pos, y, (a + b) / 2, 'woodBlack');
      else sh.box(b - a, 0.24, 0.22, (a + b) / 2, y, pos, 'woodBlack');
    }
    for (let s = a; s <= b + 0.01; s += 3.2) {
      if (axis === 'z') sh.box(0.22, H_EAVE - H_WALL, 0.22, pos, (H_WALL + H_EAVE) / 2, s, 'woodBlack');
      else sh.box(0.22, H_EAVE - H_WALL, 0.22, s, (H_WALL + H_EAVE) / 2, pos, 'woodBlack');
    }
  };
  frame('x', Z0 - 0.34, X0, X1);
  frame('x', Z1 + 0.34, X0, X1);
  frame('z', X0 - 0.34, Z0, Z1);
  frame('z', X1 + 0.34, Z0, Z1);

  // Fenêtres éclairées (rez-de-chaussée et étage)
  const win = (x, y, z, w, h, axis) => {
    if (axis === 'z') sh.box(0.08, h, w, x, y, z, 'window');
    else sh.box(w, h, 0.08, x, y, z, 'window');
  };
  win(X0 - 0.27, 1.6, 55.8, 0.9, 1.0, 'z');  win(X0 - 0.27, 1.6, 65.2, 0.9, 1.0, 'z');
  win(9.0, 1.6, Z0 - 0.27, 1.0, 1.0, 'x');   win(12.0, 1.6, Z0 - 0.27, 1.0, 1.0, 'x');
  win(6.5, 1.6, Z1 + 0.27, 1.0, 1.0, 'x');   win(13.5, 1.6, Z1 + 0.27, 1.0, 1.0, 'x');
  win(X0 - 0.27, 4.9, 56.0, 0.9, 1.0, 'z');  win(X0 - 0.27, 4.9, 64.0, 0.9, 1.0, 'z');
  win(7.0, 4.9, Z0 - 0.27, 1.0, 1.0, 'x');   win(17.6, 4.9, Z0 - 0.27, 0.9, 1.0, 'x');
  win(X1 + 0.27, 4.9, 56.2, 0.9, 1.0, 'z');

  // Cadre de la porte
  sh.box(0.2, 2.5, 0.12, X0, 1.25, doorZ - 0.96, 'woodBlack');
  sh.box(0.2, 2.5, 0.12, X0, 1.25, doorZ + 0.96, 'woodBlack');

  // ---- Planchers et plafonds -----------------------------------------------------------
  sh.box(X1 - X0, 0.06, Z1 - Z0, CX, 0, CZ, 'plank');                // sol de la salle (dessus à FLOOR_Y)
  // Plancher de l'étage (y 3,2 à 3,4) : pièce pleine, sauf la cage d'escalier
  const slab = (xa, xb, za, zb) => sh.box(xb - xa, 0.2, zb - za, (xa + xb) / 2, H_WALL + 0.1, (za + zb) / 2, 'plank');
  slab(X0, X1, Z0, ST.zTop);
  slab(X0, ST.x0, ST.zTop, Z1);
  slab(ST.x1, X1, ST.zTop, Z1);
  slab(ST.x0, ST.x1, ST.zBot, Z1);
  // Plafond du grenier (inaccessible) au-dessus de l'étage
  sh.box(X1 - X0, 0.2, Z1 - Z0, CX, H_EAVE - 0.1, CZ, 'plasterWarm');
  // Poutres sous le plancher, coupées là où passe l'escalier
  for (const z of [54.2, 56.3, 58.4, 60.5, 62.6, 64.7]) {
    if (z < ST.zTop) {
      sh.box(X1 - X0 - 0.4, 0.3, 0.3, CX, H_WALL - 0.15, z, 'woodBlack');
    } else {
      sh.box(ST.x0 - X0 - 0.4, 0.3, 0.3, (X0 + ST.x0) / 2, H_WALL - 0.15, z, 'woodBlack');
      sh.box(X1 - ST.x1 - 0.4, 0.3, 0.3, (ST.x1 + X1) / 2, H_WALL - 0.15, z, 'woodBlack');
    }
  }

  // ---- Toit : deux pans, faîtière, pignons, cheminée ---------------------------------------
  const slope = (zA, yA, zB, yB) => {
    const dz = zB - zA, dy = yB - yA, L = Math.hypot(dz, dy);
    rf.box(X1 - X0 + 1.0, 0.22, L + 0.3, CX, (yA + yB) / 2 + 0.11, (zA + zB) / 2, 'roof', -Math.atan2(dy, dz), 0, 0);
  };
  slope(Z0 - 0.6, H_EAVE, CZ, H_RIDGE);
  slope(CZ, H_RIDGE, Z1 + 0.6, H_EAVE);
  rf.box(X1 - X0 + 0.8, 0.26, 0.26, CX, H_RIDGE + 0.05, CZ, 'woodBlack');
  for (const gx of [X0, X1]) sh.with(gx, 0, 0).extrudeZY([[Z0, H_EAVE], [Z1, H_EAVE], [CZ, H_RIDGE]], 0.4, 'plasterWarm');
  // Cheminée sur le mur sud, au-dessus de l'âtre
  sh.box(0.9, 3.8, 0.9, FIRE.x, 7.9, Z1 + 0.35, 'stoneDark');
  sh.box(1.1, 0.16, 1.1, FIRE.x, 9.9, Z1 + 0.35, 'stoneLight');

  // ---- Escalier : marches pleines, dont le dessus suit la rampe ----------------------------
  const NS = 12;
  for (let i = 0; i < NS; i++) {
    const zc = ST.zBot - (i + 0.5) * (ST.zBot - ST.zTop) / NS;
    const h = UP.y * (ST.zBot - zc) / (ST.zBot - ST.zTop);
    sh.box(ST.x1 - ST.x0, h, (ST.zBot - ST.zTop) / NS, (ST.x0 + ST.x1) / 2, h / 2, zc, 'plank');
  }

  // ---- Chambre : lit (point de sauvegarde), coffre, chandelle --------------------------------
  bed(sh, INN.bed.x, H_FLOOR2, INN.bed.z, INN.bed.yaw);
  rects.push({ x0: 16.5, x1: 18.7, z0: 55.6, z1: 56.8, y0: UP_Y0 });
  sh.box(0.9, 0.5, 0.5, 19.1, H_FLOOR2 + 0.25, 54.2, 'woodDark');
  rects.push({ x0: 18.65, x1: 19.55, z0: 53.95, z1: 54.45, y0: UP_Y0 });
  candle(sh, 15.6, H_FLOOR2, 54.3);
  ctx.lights.flame(group, 15.6, H_FLOOR2 + 0.26, 54.3, { size: 0.5, light: false, intensity: 0 });

  // ---- Salle : comptoir, étagères, tonneaux, bouteilles, chopes -----------------------------
  sh.box(7.5, 1.1, 0.8, 9.75, 0.55, 55.6, 'wood');
  sh.box(7.7, 0.08, 0.95, 9.75, 1.12, 55.6, 'woodDark');
  rects.push({ x0: 6.0, x1: 13.5, z0: 55.15, z1: 56.05 });
  shelf(sh, 9.75, 0, 53.45, 6.0, 0);
  rects.push({ x0: 6.7, x1: 12.8, z0: 53.25, z1: 53.65 });
  barrel(sh, 6.6, 0, 54.5);
  barrel(sh, 12.9, 0, 54.5);
  circles.push({ x: 6.6, z: 54.5, r: 0.5 }, { x: 12.9, z: 54.5, r: 0.5 });
  for (let k = 0; k < 3; k++) {
    for (let j = 0; j < 7; j++) {
      sh.inst('bottle', () => new THREE.CylinderGeometry(0.035, 0.045, 0.3, 7), 'glassBrown', 6.9 + j * 0.95, 0.525 + k * 0.45, 53.45);
    }
  }
  // Rail de chopes suspendues
  sh.box(2.8, 0.05, 0.05, 9.75, 1.95, 55.3, 'woodDark');
  for (let j = 0; j < 5; j++) {
    sh.inst('mugC', () => new THREE.CylinderGeometry(0.05, 0.045, 0.11, 8), 'bronze', 8.6 + j * 0.5, 1.86, 55.3);
  }
  // Tête de sanglier au-dessus de l'étagère
  sh.box(0.9, 0.9, 0.06, 9.75, 2.6, 53.28, 'woodDark');
  sh.sph(0.3, 9.75, 2.6, 53.55, 'black', 1.2, 1.1, 0.9, 12, 8);
  sh.bar(9.55, 2.45, 53.8, 9.45, 2.25, 53.95, 0.03, 'bone');
  sh.bar(9.95, 2.45, 53.8, 10.05, 2.25, 53.95, 0.03, 'bone');
  // Bois de cerf sur le mur est
  antlers(sh, X1 - 0.25, 2.4, 63.6, -Math.PI / 2);

  // ---- Cheminée et feu -----------------------------------------------------------------
  fireplace(sh, FIRE.x, 0, Z1, Math.PI, 3.2);
  rects.push({ x0: 6.3, x1: 10.1, z0: 66.25, z1: 67.2 });
  ctx.lights.flame(group, FIRE.x, 0.7, FIRE.z, { size: 2.3, color: '#ff9a3a', intensity: 1.7, range: 16 });
  ctx.lights.flame(group, FIRE.x + 0.4, FIRE.y, FIRE.z + 0.05, { size: 1.3, color: '#ffb050', light: false, intensity: 0 });
  ctx.lights.flame(group, FIRE.x - 0.5, FIRE.y, FIRE.z + 0.05, { size: 1.0, color: '#ffcc66', light: false, intensity: 0 });

  // ---- Lustres en bois de cerf, bougies sur six bras ---------------------------------------
  const chandelier = (x, z) => {
    const y = 2.45;
    sh.cyl(0.012, 0.012, 0.5, 5, x, y + 0.25, z, 'iron');
    sh.sph(0.07, x, y, z, 'bone', 1, 0.7, 1, 8, 6);
    for (let k = 0; k < 6; k++) {
      const a = (k / 6) * Math.PI * 2 + 0.3;
      const px = x + Math.cos(a) * 0.5, pz = z + Math.sin(a) * 0.5;
      sh.bar(x, y, z, px, y + 0.1, pz, 0.03, 'bone');
      candle(sh, px, y + 0.09, pz);
      ctx.lights.flame(group, px, y + 0.33, pz, { size: 0.3, light: false, intensity: 0 });
    }
    ctx.lights.flame(group, x, y + 0.45, z, { size: 0.7, color: '#ffb060', intensity: 0.7, range: 9 });
  };
  chandelier(9.2, 58.4);
  chandelier(13.4, 62.9);
  chandelier(5.9, 64.6);

  // ---- Tables et couvert (chopes, assiettes, os, cartes, bougies) --------------------------
  const dress = (tx, tz, w) => {
    const n = 2 + Math.floor(r() * 3);
    for (let i = 0; i < n; i++) {
      sh.inst('mugT', () => new THREE.CylinderGeometry(0.045, 0.04, 0.11, 8), 'wood', tx + (r() - 0.5) * w * 0.6, 1.02, tz + (r() - 0.5) * w * 0.4);
    }
    sh.inst('plateT', () => new THREE.CylinderGeometry(0.12, 0.12, 0.02, 10), 'plasterWarm', tx - 0.15, 0.975, tz + 0.12);
    sh.inst('bone', () => new THREE.BoxGeometry(0.12, 0.03, 0.03), 'bone', tx + 0.2, 0.98, tz - 0.1, 0, r() * 3, 0);
    for (let i = 0; i < 2; i++) {
      sh.inst('card', () => new THREE.BoxGeometry(0.06, 0.005, 0.09), 'parchment', tx + (r() - 0.5) * 0.5, 0.9675, tz + (r() - 0.5) * 0.4, 0, r() * 3, 0);
    }
    const cx = tx + (r() - 0.5) * 0.25;
    candle(sh, cx, 0.965, tz - 0.05);
    ctx.lights.flame(group, cx, 1.19, tz - 0.05, { size: 0.36, light: false, intensity: 0 });
  };
  for (const g of SEAT_GROUPS) {
    const [tx, tz] = g.table;
    table(sh, tx, 0, tz, g.w, g.w * 0.8, 0, 'wood');
    circles.push({ x: tx, z: tz, r: g.w * 0.5 + 0.15 });
    dress(tx, tz, g.w);
  }
  // Table des dés : deux dés et un gobelet
  sh.inst('dice', () => new THREE.BoxGeometry(0.05, 0.05, 0.05), 'bone', 9.2, 0.99, 62.5, 0, 0.4, 0);
  sh.inst('dice', () => new THREE.BoxGeometry(0.05, 0.05, 0.05), 'bone', 9.5, 0.99, 62.3, 0, 1.1, 0);
  sh.cyl(0.05, 0.06, 0.12, 8, 9.9, 1.025, 62.6, 'leather');
  // Petite table du coin, avec la bougie de la silhouette encapuchonnée
  table(sh, 5.6, 0, 54.6, 0.6, 0.6, 0, 'wood');
  circles.push({ x: 5.6, z: 54.6, r: 0.35 });
  candle(sh, 5.6, 0.965, 54.6);
  ctx.lights.flame(group, 5.6, 1.19, 54.6, { size: 0.4, light: false, intensity: 0 });

  // ---- Enseigne du Sanglier Noir : fer forgé, qui grince au vent ---------------------------
  sh.box(1.15, 0.06, 0.06, 3.175, 3.1, 61.0, 'iron');
  const signPivot = new THREE.Group();
  signPivot.position.set(2.6, 3.0, 61.0);
  group.add(signPivot);
  const disc = new THREE.Mesh(new THREE.CircleGeometry(0.46, 28).rotateY(-Math.PI / 2),
    new THREE.MeshStandardMaterial({ map: boarTexture(), roughness: 0.8, metalness: 0.4, side: THREE.DoubleSide }));
  disc.position.set(0, -0.5, 0);
  signPivot.add(disc);
  const rim = new THREE.Mesh(new THREE.TorusGeometry(0.46, 0.025, 6, 28).rotateY(Math.PI / 2),
    new THREE.MeshStandardMaterial({ color: '#2a2c30', metalness: 0.6, roughness: 0.5 }));
  rim.position.set(0, -0.5, 0);
  signPivot.add(rim);
  ambientFns.push((t) => { signPivot.rotation.y = Math.sin(t * 1.7) * 0.16 + Math.sin(t * 4.1) * 0.03; });

  // ---- Fumée de la cheminée ----------------------------------------------------------------
  const smokeTex = makeSmokeTex();
  const smoke = [];
  for (let i = 0; i < 6; i++) {
    const m = new THREE.SpriteMaterial({ map: smokeTex, color: '#5a5a5e', transparent: true, opacity: 0, depthWrite: false });
    const s = new THREE.Sprite(m);
    group.add(s);
    smoke.push({ s, ph: i / 6 });
  }
  ambientFns.push((t) => {
    for (const p of smoke) {
      const k = (t * 0.12 + p.ph) % 1;
      p.s.position.set(FIRE.x + Math.sin(k * 6 + p.ph * 9) * 0.2 * k, 10.1 + k * 3.2, Z1 + 0.35 - k * 0.5);
      p.s.scale.setScalar(0.7 + k * 1.9);
      p.s.material.opacity = Math.sin(k * Math.PI) * 0.34;
    }
  });

  const roof = rf.build(group, { cast: true, receive: true });
  sh.build(group, { cast: true, receive: true });

  // ---- Personnes ------------------------------------------------------------------------
  const look = (o = {}) => ({
    race: r() < 0.3 ? 'goblin' : 'human',
    tunic: pick(['#4a3a2a', '#2e3a48', '#5a2a2a', '#3a4a30', '#5a4a28', '#3a3a46', '#6a4a2a', '#4a2e5a']),
    hood: r() < 0.25 ? '#2a1c33' : null,
    cape: r() < 0.15 ? '#2a3a5a' : null,
    scarf: r() < 0.2 ? '#8a2a2a' : null,
    apron: r() < 0.1,
    age: r() < 0.2,
    beard: r() < 0.3 ? 'short' : null,
    ...o,
  });
  // Pose le personnage : assis (hanches sur l'assise, à 0,58 m) ou debout
  const spawn = (o, x, z, yaw, { seat = false, feetY = 0, idle = 'breathe' } = {}) => {
    const ch = makeCharacter({ ...o, idle });
    ch.root.position.set(x, 0, z);
    ch.root.rotation.y = yaw;
    if (seat) {
      ch.seated = true;
      ch.root.position.y = 0.58 - ch.legL;
      ch.hipL.rotation.x = -Math.PI / 2;
      ch.hipR.rotation.x = -Math.PI / 2;
    } else {
      ch.root.position.y = feetY;
    }
    group.add(ch.root);
    return ch;
  };
  const nameOf = () => pick(NAMES);
  const talkLines = () => [pick(TAVERN_TALK), pick(TAVERN_TALK)];
  const faceYaw = (sx, sz, tx, tz) => Math.atan2(tx - sx, tz - sz);
  const addPerson = (o, x, z, yaw, p) => {
    const ch = spawn(o, x, z, yaw, p);
    const person = {
      kind: 'patron', name: p.name ?? nameOf(), title: p.title ?? 'Client du Sanglier', services: ['talk'],
      lines: p.lines ?? talkLines(), x, z, ch, group: p.group ?? null, free: !!p.free, mood: r() * 4, idle: p.idle,
    };
    list.push(person);
    return person;
  };

  // Tablées : une chaise par client, une bulle par table
  for (const g of SEAT_GROUPS) {
    const [tx, tz] = g.table;
    const bub = speechSprite(g.bub ?? pick(TAVERN_TALK), 2.1);
    bub.position.set(tx, 2.05, tz);
    group.add(bub);
    const grp = { x: tx, z: tz, bub, text: g.bub ?? null, until: 0, cool: 0, sfxT: 2 + r() * 4 };
    groups.push(grp);
    for (const [a, idle] of g.seats) {
      const sx = tx + Math.cos(a) * g.r, sz = tz + Math.sin(a) * g.r;
      const yaw = faceYaw(sx, sz, tx, tz);
      chair(sh, sx, 0, sz, yaw);
      addPerson(look(), sx, sz, yaw, { seat: true, idle, free: FREE_IDLE.includes(idle), group: grp });
    }
  }
  // Spectateurs debout autour du bras de fer
  for (const [sx, sz] of [[6.3, 58.1], [8.9, 59.6]]) {
    addPerson(look(), sx, sz, faceYaw(sx, sz, 7.6, 58.8), { idle: 'cheer', group: groups[0], title: 'Spectateur du bras de fer' });
  }
  // Chanteur debout sur un banc, qui chante faux
  bench(sh, 13.0, 0, 57.4, 1.4, 0);
  addPerson(look({ tunic: '#7a2a2a', hat: '#2a2238' }), 13.0, 57.4, faceYaw(13.0, 57.4, 10.6, 58.8), {
    feetY: 0.5, idle: 'sing', name: 'Le chanteur', title: 'Chanteur faux',
    lines: ['La la-la, le sanglier est noir ! Ou bleu, je ne sais plus. Ça rime quand même.'],
  });
  // Barde près du feu : luth, air joué en boucle
  chair(sh, BARD.x, 0, BARD.z, faceYaw(BARD.x, BARD.z, FIRE.x, FIRE.z));
  const bard = addPerson(look({ tunic: '#3a2a4a', hat: '#2a2238', beard: 'short', age: true, prop: 'lute' }), BARD.x, BARD.z,
    faceYaw(BARD.x, BARD.z, FIRE.x, FIRE.z), {
      seat: true, idle: 'lute', name: 'Le barde', title: 'Luthiste du Sanglier',
      lines: ['Un air pour le feu ? Le même depuis trois ans, mais il réchauffe. Vous avez entendu la fausse note ?'],
    });
  // Silhouette encapuchonnée dans le coin nord-ouest : quête secrète
  chair(sh, 4.95, 0, 54.05, Math.PI / 4);
  const hooded = addPerson(look({ tunic: '#18181c', hood: '#18181c', cape: '#18181c', beard: null, age: false }), 4.95, 54.05, Math.PI / 4, {
    seat: true, idle: 'breathe', name: 'Silhouette encapuchonnée', title: 'Dans l’ombre du coin',
    lines: ['Vous avez de bonnes mains. Des crocs de loup, par exemple. Trois crocs, et je vous donne une chose qui saigne un peu.'],
  });
  hooded.services = ['quest', 'talk'];
  hooded.kind = 'quest';
  const hoodedBub = speechSprite('Vous cherchez quelqu’un, ou quelque chose ?', 1.9);
  hoodedBub.position.set(4.95, 2.4, 54.05);
  group.add(hoodedBub);
  // Serveuse : elle circule entre les tables avec un plateau
  const maid = addPerson(look({ tunic: '#7a3a4a', apron: true, prop: 'tray', hair: '#8a5a2a', age: false, beard: null, hood: null, cape: null }),
    12, 60, 0, {
      idle: 'breathe', name: 'Serveuse', title: 'Serveuse du Sanglier',
      lines: ['Une chope de plus, et je vous mets à la porte. Non, c’est une blague. Vous payez d’abord.'],
    });
  maid.maid = true;
  maid.wait = 1;
  maid.tx = 12; maid.tz = 60;
  maid.targets = [...SEAT_GROUPS.map((g) => [g.table[0], g.table[1] + 0.95]), [CX, 56.6]];

  // ---- Mise à jour à chaque image ---------------------------------------------------------
  function update(t, dt, player) {
    const px = player.x, pz = player.z;
    const inRoom = inside(px, pz);
    roof.visible = !inRoom;
    for (const f of ambientFns) f(t, dt);

    // Personnes : animation, humeurs des tablées (toast, rire, boire), sons près d'elles
    for (const p of list) {
      const d = Math.hypot(p.x - px, p.z - pz);
      p.ch.root.visible = d < 34;
      if (p.maid) continue;
      if (p.free) {
        p.mood -= dt;
        if (p.mood <= 0) {
          p.ch.idle = pick(FREE_IDLE);
          p.mood = 3 + r() * 4;
          if (d < 9 && p.ch.idle === 'toast') sfx.clink();
          if (d < 9 && p.ch.idle === 'laugh') sfx.laugh();
        }
      }
      if (p.ch.root.visible) pose(p.ch, t, 0, dt);
    }
    // La silhouette ne parle que si l'on s'approche
    hoodedBub.visible = Math.hypot(4.95 - px, 54.05 - pz) < 3.0;

    // Tablées : une phrase s'affiche quand on passe près de la table, puis disparaît
    for (const g of groups) {
      const d = Math.hypot(g.x - px, g.z - pz);
      if (g.bub.visible) {
        if (t > g.until || d > 3.2) { g.bub.visible = false; g.cool = t + 4; }
      } else if (d < 2.6 && t > g.cool) {
        setSpeech(g.bub, g.text ?? pick(TAVERN_TALK));
        g.bub.visible = true;
        g.until = t + 4.2;
      }
      g.sfxT -= dt;
      if (g.sfxT <= 0) {
        g.sfxT = 3 + r() * 5;
        if (d < 9) {
          const k = r();
          if (k < 0.4) sfx.clink(); else if (k < 0.75) sfx.laugh(); else sfx.slam();
        }
      }
    }

    // Serveuse : elle va d'une table à l'autre et s'arrête pour servir
    const m = maid;
    if (m.wait > 0) {
      m.wait -= dt;
      pose(m.ch, t, 0, dt);
    } else {
      const dx = m.tx - m.x, dz = m.tz - m.z, dd = Math.hypot(dx, dz);
      if (dd < 0.12) {
        const [nx, nz] = pick(m.targets);
        m.tx = nx; m.tz = nz; m.wait = 1.5 + r() * 2;
      } else {
        const s = Math.min(dd, 1.2 * dt);
        m.x += (dx / dd) * s; m.z += (dz / dd) * s;
        m.ch.root.rotation.y = Math.atan2(dx, dz);
        pose(m.ch, t, 0.55, dt);
      }
    }
    m.ch.root.position.set(m.x, 0, m.z);

    // Volumes sonores : barde (proche), feu, ambiance de la salle
    const dB = Math.hypot(BARD.x - px, BARD.z - pz);
    const dF = Math.hypot(FIRE.x - px, FIRE.z - pz);
    const dC = Math.hypot(CX - px, CZ - pz);
    return {
      lute: Math.max(0, 1 - dB / 13),
      fire: Math.max(0, 1 - dF / 14),
      tavern: inRoom ? 1 : Math.max(0, 1 - dC / 16),
    };
  }

  return {
    group, roof, rects, circles, ceilings: CEILINGS, heightAt, inside, list, update,
    fire: FIRE, bard: { x: BARD.x, z: BARD.z, ch: bard.ch }, hooded,
    bed: { x: INN.bed.x, z: INN.bed.z, yaw: INN.bed.yaw },
    tables: SEAT_GROUPS.map((g) => ({ x: g.table[0], z: g.table[1] })),
  };
}
