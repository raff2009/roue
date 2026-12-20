// Outils communs aux étals : tirages déterministes, étagères, tas et rangées d'objets,
// vapeur qui monte, gerbe d'étincelles. Tout ce qui est répété passe par S.inst (instances).
import * as THREE from 'three';
import { glowTexture } from '../engine/textures.js';

export const rnd = (r, a, b) => a + (b - a) * r();
export const pick = (r, arr) => arr[Math.floor(r() * arr.length)];

// Planche d'étagère en bois sombre (centrée sur x = 0). Elle va du mur du fond (z -1.07) au bord avant (z -0.55) :
// fixée au mur, et les objets posés dessus restent dans sa profondeur.
export function shelf(S, y, { z = -0.81, w = 2.9, d = 0.52 } = {}) {
  S.box(w, 0.05, d, 0, y, z, 'woodDark');
}

// Rangée régulière d'instances le long de x, entre x0 et x1, à hauteur y
export function row(S, name, make, key, n, r, { x0, x1, y, z, rx = 0, rz = 0, colors = null, yaw = true, jit = 0.012 }) {
  for (let i = 0; i < n; i++) {
    const x = n === 1 ? (x0 + x1) / 2 : x0 + ((x1 - x0) * i) / (n - 1);
    S.inst(name, make, key, x + rnd(r, -jit, jit), y, z + rnd(r, -jit, jit), rx, yaw ? r() * Math.PI * 2 : 0, rz, 1,
      colors ? pick(r, colors) : null);
  }
}

// Tas ou éparpillement : n instances tirées dans une boîte ; tilt = inclinaison maximale (radians)
export function heap(S, name, make, key, n, r, box, { colors = null, tilt = 0 } = {}) {
  for (let i = 0; i < n; i++) {
    const x = rnd(r, box.x0, box.x1), y = rnd(r, box.y0, box.y1), z = rnd(r, box.z0, box.z1);
    const rx = tilt ? rnd(r, -tilt, tilt) : 0, rz = tilt ? rnd(r, -tilt, tilt) : 0;
    S.inst(name, make, key, x, y, z, rx, r() * Math.PI * 2, rz, 1, colors ? pick(r, colors) : null);
  }
}

// Objet suspendu par une corde : la corde part de yTop et descend de len
export function hang(S, x, yTop, z, len) {
  S.cyl(0.005, 0.005, len, 3, x, yTop - len / 2, z, 'rope');
}

// Panache de vapeur qui monte depuis (x, y, z) dans le repère de l'étal (sprites animés)
export function steam(ctx, x, y, z, color, n = 3, rise = 0.9) {
  const tex = glowTexture();
  const puffs = [];
  for (let i = 0; i < n; i++) {
    const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, color, transparent: true, depthWrite: false, opacity: 0 }));
    ctx.grp.add(sp);
    puffs.push({ sp, t0: i / n });
  }
  ctx.anims.push((t) => {
    for (const p of puffs) {
      const k = (t * 0.22 + p.t0) % 1;
      p.sp.position.set(x + Math.sin(t + p.t0 * 9) * 0.05 * k, y + k * rise, z);
      p.sp.scale.setScalar(0.15 + k * 0.45);
      p.sp.material.opacity = Math.sin(k * Math.PI) * 0.22;
    }
  });
}

// Gerbe d'étincelles déclenchée à la demande (coup de marteau). Renvoie la fonction de déclenchement.
export function sparkBurst(ctx, x, y, z, n = 12, color = '#ffc070') {
  const tex = glowTexture();
  const sps = [];
  for (let i = 0; i < n; i++) {
    const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, color, transparent: true, depthWrite: false, opacity: 0 }));
    sp.scale.setScalar(0.09);
    ctx.grp.add(sp);
    sps.push(sp);
  }
  let t0 = -99, now = 0;
  ctx.anims.push((t) => {
    now = t;
    const u = (t - t0) / 0.7;
    sps.forEach((sp, k) => {
      if (u < 0 || u > 1) { sp.material.opacity = 0; return; }
      const a = (k / n) * Math.PI * 2 + k * 0.7;
      const d = u * (0.25 + 0.1 * (k % 3));
      sp.position.set(x + Math.cos(a) * d, y + u * 0.35 - u * u * 0.25, z + Math.sin(a) * d * 0.5);
      sp.material.opacity = (1 - u) * 0.95;
    });
  });
  return () => { t0 = now; };
}
