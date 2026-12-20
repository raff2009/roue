// Éclairage dynamique à budget fixe : un petit pool de PointLight suit les sources les plus proches
// de la caméra. Le nombre de lumières ne change jamais => pas de recompilation des shaders.
import * as THREE from 'three';
import { glowTexture } from './textures.js';

const POOL = 10;

export class LightSystem {
  constructor(scene) {
    this.scene = scene;
    this.anchors = [];
    this.flames = [];
    this.pool = [];
    for (let i = 0; i < POOL; i++) {
      const l = new THREE.PointLight(0xffffff, 0, 24, 1.6);
      l.name = 'pool' + i;
      scene.add(l);
      this.pool.push(l);
    }
    this.glow = glowTexture();
  }

  // Source lumineuse logique (la lampe du pool se placera dessus si elle est proche)
  anchor(x, y, z, color = '#ffb060', intensity = 1, range = 22) {
    const a = { x, y, z, c: new THREE.Color(color), I: intensity, range, ph: Math.random() * 6.28 };
    this.anchors.push(a);
    return a;
  }

  // Flamme visible : sprite additif qui vacille, + éventuellement une source de lumière
  flame(group, x, y, z, { size = 1.6, color = '#ff9a3a', light = true, intensity = 1.2, range = 22 } = {}) {
    const mat = new THREE.SpriteMaterial({
      map: this.glow, color: new THREE.Color(color), blending: THREE.AdditiveBlending,
      transparent: true, depthWrite: false,
    });
    const sp = new THREE.Sprite(mat);
    sp.position.set(x, y, z);
    sp.scale.setScalar(size);
    sp.renderOrder = 2;
    (group ?? this.scene).add(sp);
    const f = { sp, base: size, ph: Math.random() * 6.28, mat };
    this.flames.push(f);
    if (light) f.anchor = this.anchor(x, y, z, color, intensity, range);
    return f;
  }

  update(t, cam) {
    // Vacillement des flammes
    for (const f of this.flames) {
      const k = 1 + 0.13 * Math.sin(t * 9.1 + f.ph) + 0.07 * Math.sin(t * 23.7 + f.ph * 2.3);
      f.sp.scale.setScalar(f.base * k);
      f.mat.opacity = 0.8 + 0.2 * Math.sin(t * 13 + f.ph);
    }
    // Sélection des POOL sources les plus proches
    const best = [];
    for (const a of this.anchors) {
      const d2 = (a.x - cam.x) ** 2 + (a.y - cam.y) ** 2 + (a.z - cam.z) ** 2;
      if (d2 > 260 * 260) continue;
      if (best.length < POOL) { best.push({ a, d2 }); best.sort((p, q) => p.d2 - q.d2); }
      else if (d2 < best[POOL - 1].d2) { best[POOL - 1] = { a, d2 }; best.sort((p, q) => p.d2 - q.d2); }
    }
    for (let i = 0; i < POOL; i++) {
      const l = this.pool[i];
      if (i < best.length) {
        const { a } = best[i];
        const flick = 0.85 + 0.15 * Math.sin(t * 11 + a.ph) * Math.sin(t * 3.7 + a.ph * 0.5);
        l.position.set(a.x, a.y, a.z);
        l.color.copy(a.c);
        l.intensity = a.I * 26 * flick;
        l.distance = a.range;
      } else {
        l.intensity = 0;
      }
    }
  }
}
