// Maisons à colombages. Origine : centre du sol. La façade principale regarde vers +z (local).
import * as THREE from 'three';
import { bed, table, chair, shelf, fireplace, candle, barrel, crate } from './props.js';

// opts : { x, y, z, ry, w, d, floors, plaster, lit, interior, doorX }
export function buildHouse(B, lights, o) {
  const { x, y = 0, z, ry = 0, w = 7, d = 6.5, floors = 2, plaster = 'plasterWarm', lit = true, interior = true, doorX = 0 } = o;
  const P = B.with(x, y, z, ry);
  const t = 0.36;
  const h1 = 3.3;
  const h2 = floors >= 2 ? 3.0 : 0;
  const H = h1 + h2;
  const roofH = w * 0.42;
  const fz = d / 2;                      // plan de la façade

  // Trous de la façade : porte, fenêtres du rez-de-chaussée et de l'étage
  const doorW = 1.1, doorH = 2.35;
  const holes = [[[doorX - doorW / 2, 0.02], [doorX + doorW / 2, 0.02], [doorX + doorW / 2, doorH], [doorX - doorW / 2, doorH]]];
  const winW = 1.0, winH = 1.15;
  const winRects = [];
  const gx = Math.min(w / 2 - 1.1, Math.abs(doorX) + 2.3);
  winRects.push([-gx, 1.45]);
  if (w > 6.5) winRects.push([gx, 1.45]);
  if (floors >= 2) {
    winRects.push([-w / 4, h1 + 1.15]);
    winRects.push([w / 4, h1 + 1.15]);
  }
  for (const [cx, cy] of winRects) {
    holes.push([[cx - winW / 2, cy - winH / 2], [cx + winW / 2, cy - winH / 2], [cx + winW / 2, cy + winH / 2], [cx - winW / 2, cy + winH / 2]]);
  }

  // Façade et murs
  P.with(0, 0, fz).extrude([[-w / 2, 0], [w / 2, 0], [w / 2, H], [-w / 2, H]], t, plaster, { holes });
  P.box(w, H, t, 0, H / 2, -fz, plaster);
  const side = [[-d / 2, 0], [d / 2, 0], [d / 2, H], [0, H + roofH], [-d / 2, H]];
  P.with(w / 2, 0, 0).extrudeZY(side, t, plaster);
  P.with(-w / 2, 0, 0).extrudeZY(side, t, plaster);

  // Colombages (poutres apparentes) sur la façade
  const bz = fz + t / 2 + 0.07;
  for (const sx of [-w / 2 + 0.12, w / 2 - 0.12]) P.box(0.2, H, 0.16, sx, H / 2, bz, 'wood');
  P.box(w, 0.2, 0.16, 0, h1, bz, 'wood');
  P.box(w, 0.22, 0.16, 0, H - 0.1, bz, 'wood');
  P.box(w, 0.16, 0.16, 0, 0.12, bz, 'woodDark');
  if (floors >= 2) {
    P.box(0.16, H - h1, 0.16, -w / 4 + winW / 2 + 0.25, h1 + (H - h1) / 2, bz, 'wood');
    P.box(0.16, H - h1, 0.16, w / 4 - winW / 2 - 0.25, h1 + (H - h1) / 2, bz, 'wood');
    P.box(0.16, H - h1, 0.16, 0, h1 + (H - h1) / 2, bz, 'wood');
  }
  // Contreventements en diagonale sous l'étage
  if (floors >= 2) {
    P.bar(-w / 2 + 0.25, h1 + 0.2, bz, -w / 2 + 1.5, H - 0.25, bz, 0.14, 'wood');
    P.bar(w / 2 - 0.25, h1 + 0.2, bz, w / 2 - 1.5, H - 0.25, bz, 0.14, 'wood');
  }

  // Encadrements des fenêtres
  for (const [cx, cy] of winRects) {
    P.box(winW + 0.22, 0.12, 0.16, cx, cy + winH / 2 + 0.06, bz, 'wood');
    P.box(winW + 0.22, 0.12, 0.16, cx, cy - winH / 2 - 0.06, bz, 'wood');
    P.box(0.12, winH, 0.16, cx - winW / 2 - 0.06, cy, bz, 'wood');
    P.box(0.12, winH, 0.16, cx + winW / 2 + 0.06, cy, bz, 'wood');
    // Vitre : éclairée (chaude) ou sombre
    P.box(winW, winH, 0.04, cx, cy, fz - 0.05, lit ? 'window' : 'glass');
  }
  // Porte entrouverte
  P.box(doorW * 0.95, doorH * 0.97, 0.1, doorX - 0.07, doorH / 2, fz - 0.05, 'woodDark', 0, 0.55, 0);
  P.box(doorW + 0.24, 0.14, 0.18, doorX, doorH + 0.08, bz, 'wood');
  P.box(0.14, doorH, 0.18, doorX - doorW / 2 - 0.1, doorH / 2, bz, 'wood');
  P.box(0.14, doorH, 0.18, doorX + doorW / 2 + 0.1, doorH / 2, bz, 'wood');

  // Plancher de l'étage (plafond du rez-de-chaussée) et sol intérieur
  P.box(w - t * 2, 0.2, d - t * 2, 0, h1, 0, 'wood');
  P.box(w - t * 2, 0.08, d - t * 2, 0, 0.04, 0, 'woodDark');

  // Toit à deux pans, faîtage parallèle à la façade
  P.with(0, 0, 0).extrudeZY([[-(d / 2 + 0.55), H - 0.05], [d / 2 + 0.55, H - 0.05], [0, H + roofH]], w + 0.5, 'roof');
  // Cheminée en brique
  P.box(0.95, 2.4, 0.95, w * 0.22, H + roofH * 0.55, -d * 0.2, 'brick');
  P.box(1.15, 0.16, 1.15, w * 0.22, H + roofH * 0.55 + 1.2, -d * 0.2, 'stoneDark');

  if (interior) {
    const ix = -w / 2 + 0.4;
    bed(P, -w / 2 + 1.05, 0.08, -fz + 1.25, 0);
    table(P, w / 2 - 2.0, 0.08, 0.5, 1.4, 0.9, 0);
    candle(P, w / 2 - 2.0 - 0.4, 1.0, 0.5);
    candle(P, w / 2 - 2.0 + 0.45, 1.0, 0.3);
    chair(P, w / 2 - 2.0 - 0.95, 0.08, 0.5, Math.PI / 2);
    chair(P, w / 2 - 2.0 + 0.95, 0.08, 0.5, -Math.PI / 2);
    fireplace(P, w / 2 - 1.1, 0.08, -fz + 0.25, 0, 1.6);
    shelf(P, ix, 0.08, 1.2, 1.5, Math.PI / 2);
    barrel(P, w / 2 - 0.5, 0.08, fz - 1.0);
    crate(P, -w / 2 + 0.6, 0.08, fz - 0.8, 0.8, 0.4);
    // Lumières : foyer (flamme + lampe) et lampe au plafond, en coordonnées monde
    if (lights) {
      const f = toWorld(P, w / 2 - 1.1, 0.62, -fz + 0.7);
      lights.flame(null, f.x, f.y, f.z, { size: 2.2, color: '#ff8a3a', light: true, intensity: 1.6, range: 13 });
      const l = toWorld(P, -w / 2 + 1.0, 2.6, 0.3);
      lights.anchor(l.x, l.y, l.z, '#ffc27a', 0.5, 9);
    }
  }
  return P;
}

// Point local -> monde pour un Builder transformé
export function toWorld(P, x, y, z) {
  return new THREE.Vector3(x, y, z).applyMatrix4(P.m);
}
