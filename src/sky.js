// Ciel provisoire (gris sombre), brouillard et lumière de la lune.
// (Le ciel détaillé est prévu pour l'étape 2.)
import * as THREE from 'three';

export const SKY_COLOR = '#1b1e24';

export function setupSky(scene) {
  const sky = new THREE.Color(SKY_COLOR);
  scene.background = sky.clone();
  scene.fog = new THREE.FogExp2(sky.clone(), 0.00095);

  const hemi = new THREE.HemisphereLight('#9fb0cc', '#2b2620', 1.5);
  scene.add(hemi);

  const moon = new THREE.DirectionalLight('#bfd0ea', 2.1);
  moon.castShadow = true;
  moon.shadow.mapSize.set(2048, 2048);
  const s = 150;
  Object.assign(moon.shadow.camera, { left: -s, right: s, top: s, bottom: -s, near: 10, far: 1100 });
  moon.shadow.bias = -0.0006;
  moon.shadow.normalBias = 0.5;
  moon.shadow.radius = 2;
  moon.target.name = 'moonTarget';
  scene.add(moon, moon.target);
  const offset = new THREE.Vector3(-260, 420, 170);

  return {
    hemi,
    moon,
    // Le soleil d'ombre suit la caméra : les ombres restent nettes autour du joueur
    follow(cam) {
      moon.target.position.set(cam.x, 0, cam.z);
      moon.position.copy(moon.target.position).add(offset);
    },
  };
}
