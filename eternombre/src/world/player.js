// Le chevalier : déplacements ZQSD relatifs à la caméra, saut, collisions, caméra à la troisième personne.
import * as THREE from 'three';
import { makeCharacter, pose, setOpacity } from './characters.js';
import { hasBuff, speedMul } from '../game/state.js';
import { BOUNDS } from '../config.js';

const GRAVITY = 16;
const JUMP = 5.6;
const RADIUS = 0.35;

// Repousse le joueur hors des cercles et des rectangles (x0, x1, z0, z1)
function resolve(p, colliders) {
  for (const c of colliders.circles) {
    const dx = p.x - c.x, dz = p.z - c.z;
    const d = Math.hypot(dx, dz), min = c.r + RADIUS;
    if (d < min && d > 1e-5) {
      p.x = c.x + (dx / d) * min;
      p.z = c.z + (dz / d) * min;
    }
  }
  for (const r of colliders.rects) {
    if (r.y0 !== undefined && p.y < r.y0) continue;   // cloison ou meuble de l'étage : sans effet au rez-de-chaussée
    const x0 = r.x0 - RADIUS, x1 = r.x1 + RADIUS, z0 = r.z0 - RADIUS, z1 = r.z1 + RADIUS;
    if (p.x > x0 && p.x < x1 && p.z > z0 && p.z < z1) {
      const push = [p.x - x0, x1 - p.x, p.z - z0, z1 - p.z];
      const m = Math.min(...push);
      if (m === push[0]) p.x = x0;
      else if (m === push[1]) p.x = x1;
      else if (m === push[2]) p.z = z0;
      else p.z = z1;
    }
  }
}

// Un point de la caméra est-il dans un mur ? Un rectangle avec y0 ne compte qu'à partir de cette hauteur.
function blockedAt(colliders, x, z, y) {
  for (const r of colliders.rects) {
    if (r.y0 !== undefined && y < r.y0) continue;
    if (x > r.x0 - 0.3 && x < r.x1 + 0.3 && z > r.z0 - 0.3 && z < r.z1 + 0.3) return true;
  }
  return false;
}

// Angles d'essai pour dégager la caméra d'un mur, autour du joueur (radians)
const SWING = [Math.PI / 2, -Math.PI / 2, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.5, -2.5, Math.PI];

// Fraction de la distance cible→caméra qui reste libre (1 : rien ne bloque)
function freeFraction(colliders, target, desired, y) {
  for (let s = 0.05; s <= 1; s += 0.05) {
    if (blockedAt(colliders, target.x + (desired.x - target.x) * s, target.z + (desired.z - target.z) * s, y)) {
      return Math.max(0, s - 0.1);
    }
  }
  return 1;
}

export function createPlayer(scene, { spawn, heightAt, colliders }) {
  const ch = makeCharacter({
    race: 'human', armor: true, cape: '#5a1418', tunic: '#3a3a40', legs: '#2a2a30',
    boots: '#1a1410', hair: '#3a2a1a', scale: 1,
  });
  scene.add(ch.root);

  const p = {
    x: spawn.x, y: heightAt(spawn.x, spawn.z), z: spawn.z,
    vy: 0, yaw: spawn.yaw, grounded: true, moving: false, running: false, ch,
  };
  // Caméra en orbite autour du joueur
  const cam = { yaw: spawn.yaw + Math.PI, pitch: 0.32, dist: 5.6, idle: 0 };

  const target = new THREE.Vector3();
  const desired = new THREE.Vector3();

  function update(dt, t, input, camera) {
    // Caméra : souris (pendant que le pointeur est verrouillé), molette, retour automatique derrière le personnage
    cam.yaw -= input.mx * 0.0036;
    cam.pitch = THREE.MathUtils.clamp(cam.pitch + input.my * 0.0026, 0.08, 0.95);
    cam.dist = THREE.MathUtils.clamp(cam.dist + input.wheel * 0.004, 2.4, 9);
    input.mx = 0; input.my = 0; input.wheel = 0;
    if (input.lookingMouse) cam.idle = 0;
    else cam.idle += dt;
    if (cam.idle > 0.9 && p.moving) {
      const want = p.yaw + Math.PI;
      const diff = Math.atan2(Math.sin(want - cam.yaw), Math.cos(want - cam.yaw));
      cam.yaw += diff * Math.min(1, dt * 2.2);
    }

    // Déplacement : avant = direction où regarde la caméra
    const fz = -Math.cos(cam.yaw), fx = -Math.sin(cam.yaw);
    const fw = (input.forward ? 1 : 0) - (input.back ? 1 : 0);
    const st = (input.right ? 1 : 0) - (input.left ? 1 : 0);
    let mx = fx * fw + (-fz) * st;
    let mz = fz * fw + fx * st;
    const len = Math.hypot(mx, mz);
    p.moving = len > 0.01;
    p.running = !!input.run && p.moving;
    if (p.moving) {
      mx /= len; mz /= len;
      const base = p.running ? 7.2 : 4.2;
      const speed = base * speedMul();
      p.x += mx * speed * dt;
      p.z += mz * speed * dt;
      const want = Math.atan2(mx, mz);
      const diff = Math.atan2(Math.sin(want - p.yaw), Math.cos(want - p.yaw));
      p.yaw += diff * Math.min(1, dt * 12);
    }

    // Saut et gravité
    if (input.jump && p.grounded) { p.vy = JUMP; p.grounded = false; input.jump = false; }
    p.vy -= GRAVITY * dt;
    p.y += p.vy * dt;
    const ground = heightAt(p.x, p.z);
    if (p.y <= ground) { p.y = ground; p.vy = 0; p.grounded = true; }

    // Collisions et limites
    resolve(p, colliders);
    p.x = THREE.MathUtils.clamp(p.x, -BOUNDS.x, BOUNDS.x);
    p.z = THREE.MathUtils.clamp(p.z, BOUNDS.zMin, BOUNDS.zMax);

    // Animation et placement du modèle
    pose(ch, t, p.moving ? (p.running ? 1 : 0.6) : 0, dt);
    ch.root.position.set(p.x, p.y, p.z);
    ch.root.rotation.y = p.yaw;
    setOpacity(ch, hasBuff('invis') ? 0.35 : 1);

    // Caméra
    target.set(p.x, p.y + 1.35, p.z);
    const cp = Math.cos(cam.pitch);
    desired.set(
      target.x + Math.sin(cam.yaw) * cp * cam.dist,
      target.y + Math.sin(cam.pitch) * cam.dist,
      target.z + Math.cos(cam.yaw) * cp * cam.dist,
    );
    desired.y = Math.max(desired.y, heightAt(desired.x, desired.z) + 0.5);
    // La caméra ne traverse pas les murs : on la rapproche jusqu'au premier obstacle
    let k = freeFraction(colliders, target, desired, p.y);
    if (k < 0.3) {
      // Collée à un mur (le joueur tourne le dos à une cloison) : l'orbite pivote vers le côté libre
      const dx = desired.x - target.x, dz = desired.z - target.z;
      for (const a of SWING) {
        const ca = Math.cos(a), sa = Math.sin(a);
        const x = target.x + dx * ca + dz * sa, z = target.z - dx * sa + dz * ca;
        const kc = freeFraction(colliders, target, { x, y: desired.y, z }, p.y);
        if (kc > k) { k = kc; desired.x = x; desired.z = z; }
        if (k >= 0.9) break;
      }
    }
    // Plafonds (salle sous les poutres, étage sous le grenier) : appliqués à la position retenue
    for (const c of colliders.ceilings ?? []) {
      if (p.y < c.lo || p.y > c.hi) continue;
      if (desired.x > c.x0 && desired.x < c.x1 && desired.z > c.z0 && desired.z < c.z1) desired.y = Math.min(desired.y, c.y);
    }
    k = Math.max(0.12, k);
    if (k < 1) {
      desired.x = target.x + (desired.x - target.x) * k;
      desired.y = target.y + (desired.y - target.y) * k;
      desired.z = target.z + (desired.z - target.z) * k;
    }
    camera.position.lerp(desired, 1 - Math.exp(-dt * (k < 1 ? 30 : 14)));
    camera.lookAt(target);
  }

  // Lame selon la forge : plus claire dès +3, lueur orange à +5, couleur de la rune quand elle est gravée
  const RUNE_COLOR = { feu: '#ff6a20', glace: '#8fd8ff', foudre: '#ffe066' };
  function setBlade(lv = 1, rune = null) {
    const m = ch.blade;
    m.color.set(lv >= 3 ? '#e4eaf2' : '#aab2bb');
    const glow = rune ? RUNE_COLOR[rune] : lv >= 5 ? '#ff8a2a' : null;
    m.emissive.set(glow ?? '#000000');
    m.emissiveIntensity = glow ? (rune ? 0.5 : 0.22) : 0;
    const g = ch.bladeGlow;
    if (g) {
      g.visible = lv >= 3 || !!rune;
      g.material.color.set(glow ?? '#ff8a2a');
      g.material.emissive.set(glow ?? '#ff8a2a');
      g.material.emissiveIntensity = rune ? 1.2 : 0.8;
    }
  }

  return {
    p, ch, cam, update, setBlade,
    get pos() { return p; },
    // Téléportation (point de sauvegarde, réapparition)
    teleport(x, z, yaw) {
      p.x = x; p.z = z; p.y = heightAt(x, z); p.vy = 0; p.yaw = yaw ?? p.yaw;
      cam.yaw = p.yaw + Math.PI;
    },
  };
}
