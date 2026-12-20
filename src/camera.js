// Caméra de vol libre : ZQSD (AZERTY) ou WASD, souris pour regarder, Shift pour accélérer.
// Espace / E : monter, Ctrl / C : descendre. Échap libère la souris.
import * as THREE from 'three';

const BOUND = 1160;

export class FlyControls {
  constructor(camera, dom) {
    this.camera = camera;
    this.dom = dom;
    this.yaw = 0;
    this.pitch = -0.12;
    this.speed = 26;
    this.keys = new Set();
    this.locked = false;
    this.onLockChange = null;
    camera.rotation.order = 'YXZ';

    dom.addEventListener('click', () => {
      if (!this.locked) dom.requestPointerLock?.();
    });
    document.addEventListener('pointerlockchange', () => {
      this.locked = document.pointerLockElement === dom;
      if (this.onLockChange) this.onLockChange(this.locked);
    });
    document.addEventListener('mousemove', (e) => {
      if (!this.locked) return;
      this.yaw -= e.movementX * 0.0021;
      this.pitch = THREE.MathUtils.clamp(this.pitch - e.movementY * 0.0021, -1.5, 1.5);
    });
    window.addEventListener('keydown', (e) => {
      this.keys.add(e.code);
      if (e.code === 'Space' || e.code === 'Tab') e.preventDefault();
    });
    window.addEventListener('keyup', (e) => this.keys.delete(e.code));
    window.addEventListener('blur', () => this.keys.clear());
  }

  has(...codes) { return codes.some((c) => this.keys.has(c)); }

  setPose(x, y, z, yaw = 0, pitch = -0.12) {
    this.camera.position.set(x, y, z);
    this.yaw = yaw;
    this.pitch = pitch;
  }

  update(dt) {
    const cam = this.camera;
    const fast = this.has('ShiftLeft', 'ShiftRight') ? 3.6 : 1;
    const fwd = (this.has('KeyW', 'KeyZ') ? 1 : 0) - (this.has('KeyS') ? 1 : 0);
    const side = (this.has('KeyD') ? 1 : 0) - (this.has('KeyA', 'KeyQ') ? 1 : 0);
    const vert = (this.has('Space', 'KeyE') ? 1 : 0) - (this.has('ControlLeft', 'ControlRight', 'KeyC') ? 1 : 0);

    const cp = Math.cos(this.pitch), sp = Math.sin(this.pitch);
    const sy = Math.sin(this.yaw), cy = Math.cos(this.yaw);
    // Direction de regard et vecteur droit (repère du joueur)
    const fx = -sy * cp, fy = sp, fz = -cy * cp;
    const rx = cy, rz = -sy;

    const step = this.speed * fast * dt;
    cam.position.x += (fx * fwd + rx * side) * step;
    cam.position.y += (fy * fwd + vert) * step;
    cam.position.z += (fz * fwd + rz * side) * step;
    cam.position.x = THREE.MathUtils.clamp(cam.position.x, -BOUND, BOUND);
    cam.position.z = THREE.MathUtils.clamp(cam.position.z, -BOUND, BOUND);
    cam.position.y = THREE.MathUtils.clamp(cam.position.y, 1.5, 900);

    cam.rotation.set(this.pitch, this.yaw, 0, 'YXZ');
  }

  // Direction de regard horizontale (pour la mini-carte)
  forward() {
    return new THREE.Vector3(-Math.sin(this.yaw), 0, -Math.cos(this.yaw));
  }
}
