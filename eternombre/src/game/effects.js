// Effets visuels des potions : aura de force, traînée de vitesse, vision nocturne (filtre à l'écran).
import * as THREE from 'three';
import { glowTexture } from '../engine/textures.js';
import { hasBuff, state } from './state.js';

export function createEffects(scene) {
  // Aura de force : anneau orange au sol autour du personnage
  const aura = new THREE.Mesh(
    new THREE.TorusGeometry(0.75, 0.06, 8, 32),
    new THREE.MeshBasicMaterial({ color: '#ff8a2a', transparent: true, opacity: 0.8, blending: THREE.AdditiveBlending, depthWrite: false }),
  );
  aura.rotation.x = Math.PI / 2;
  aura.visible = false;
  scene.add(aura);

  // Traînée de vitesse : petites lueurs vertes qui restent derrière le personnage
  const tex = glowTexture();
  const trail = [];
  for (let i = 0; i < 26; i++) {
    const s = new THREE.Sprite(new THREE.SpriteMaterial({
      map: tex, color: '#48d070', transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, opacity: 0,
    }));
    s.scale.setScalar(0.5);
    scene.add(s);
    trail.push({ s, life: 0 });
  }
  let next = 0, emitT = 0;

  // Vision nocturne : on le met sur le document, le CSS fait le reste
  let night = false;
  const screen = {};     // classes d'écran : stone (peau de pierre), flou, malade

  function update(dt, t, player) {
    const p = player.p;
    aura.visible = hasBuff('force');
    if (aura.visible) {
      aura.position.set(p.x, p.y + 0.05, p.z);
      aura.rotation.z = t * 1.6;
      aura.material.opacity = 0.55 + 0.25 * Math.sin(t * 6);
    }

    if (hasBuff('speed') && p.moving) {
      emitT += dt;
      if (emitT > 0.04) {
        emitT = 0;
        const q = trail[next]; next = (next + 1) % trail.length;
        q.life = 0.6;
        q.s.position.set(p.x - Math.sin(p.yaw) * 0.6 + (Math.random() - 0.5) * 0.3, p.y + 0.4 + Math.random() * 0.8, p.z - Math.cos(p.yaw) * 0.6);
      }
    }
    for (const q of trail) {
      if (q.life > 0) {
        q.life -= dt;
        q.s.material.opacity = Math.max(0, q.life / 0.6) * 0.8;
        q.s.position.y += dt * 0.3;
      } else {
        q.s.material.opacity = 0;
      }
    }

    const wantNight = hasBuff('night');
    if (wantNight !== night) {
      night = wantNight;
      document.body.classList.toggle('night', night);
    }
    state.nightOn = night;
    for (const id of ['stone', 'flou', 'malade']) {
      const on = hasBuff(id);
      if (screen[id] !== on) { screen[id] = on; document.body.classList.toggle(id, on); }
    }
  }

  return { update };
}
