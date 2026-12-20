// Formes répétées des étals (fioles, pièces, lames, flèches, viandes...). Elles sont instanciées :
// une seule géométrie par forme, un seul InstancedMesh par matériau pour tout le marché.
import * as THREE from 'three';

const lathe = (pts, seg = 8) => new THREE.LatheGeometry(pts.map(([r, h]) => new THREE.Vector2(r, h)), seg);

export const SH = {
  flask: () => lathe([[0.02, 0], [0.065, 0.02], [0.075, 0.09], [0.04, 0.14], [0.025, 0.16], [0.025, 0.2]]),
  tall: () => lathe([[0.02, 0], [0.05, 0.02], [0.05, 0.2], [0.03, 0.26], [0.03, 0.3]]),
  bottle: () => lathe([[0.02, 0], [0.06, 0.03], [0.06, 0.2], [0.025, 0.26], [0.025, 0.32]]),
  coin: () => new THREE.CylinderGeometry(0.075, 0.075, 0.018, 10),
  gem: () => new THREE.OctahedronGeometry(0.045, 0),
  blade: () => new THREE.BoxGeometry(0.035, 0.8, 0.012),
  hilt: () => new THREE.BoxGeometry(0.16, 0.035, 0.035),
  arrow: () => new THREE.CylinderGeometry(0.006, 0.006, 0.75, 4),
  arrowHead: () => new THREE.ConeGeometry(0.02, 0.06, 4),
  feather: () => new THREE.BoxGeometry(0.03, 0.012, 0.09),
  ingot: () => new THREE.BoxGeometry(0.18, 0.06, 0.09),
  bone: () => new THREE.CylinderGeometry(0.02, 0.02, 0.2, 5),
  bead: () => new THREE.SphereGeometry(0.025, 6, 4),
  sausage: () => new THREE.CylinderGeometry(0.035, 0.035, 0.36, 6),
  loaf: () => new THREE.SphereGeometry(0.15, 8, 6),
  apple: () => new THREE.SphereGeometry(0.07, 8, 6),
  ring: () => new THREE.TorusGeometry(0.03, 0.007, 4, 10),
  mushroom: () => new THREE.SphereGeometry(0.05, 8, 5),
  chainRing: () => new THREE.TorusGeometry(0.028, 0.006, 4, 8),
  bolt: () => new THREE.CylinderGeometry(0.1, 0.1, 0.3, 8),
  runeBar: () => new THREE.BoxGeometry(0.05, 0.12, 0.012),
  shard: () => new THREE.OctahedronGeometry(0.035, 0),
  bomb: () => new THREE.SphereGeometry(0.06, 8, 6),
  pin: () => new THREE.SphereGeometry(0.018, 6, 4),
};

// Couleurs de fioles, de gemmes et de pièces (teintes des instances)
export const VIAL = ['#e0303a', '#48e070', '#4aa8ff', '#b86bff', '#ffcc44', '#9be6d0', '#ff7a2a'];
export const GEMC = ['#c0184a', '#2a5ad0', '#20a050', '#7fb8ff', '#b050e0', '#e8c040'];
