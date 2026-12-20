// Disposition du Marché des Chuchotements (mètres). L'allée court selon l'axe z : le nord est en -z.
export const ALLEY = { halfW: 4.6, zSouth: 42, zNorth: -50 };
export const STALL_X = 6.0;                              // origine des étals : ouest -6, est +6
export const STALL_Z = [38.5, 32.7, 26.9, 21.1, 15.3, 9.5, 3.7, -2.1, -7.9, -13.7];

export const TAVERN = { x0: 12.5, x1: 26.5, z0: -30, z1: -20, doorZ: -25 };
export const TENT = { x: -14, z: -47 };
export const CLEARING = { x: 0, z: -63, r: 12 };
export const CAMPFIRE = { x: -2.4, z: -62.5 };
export const RUNE_TREE = { x: 2.5, z: -69 };
export const BARRIER_Z = 42;                              // fin sud de l'allée (la barrière est ôtée : la route mène à Corbeval)

// Route du sud : elle quitte l'allée et descend jusqu'à la ville voisine
export const ROAD = { halfW: 3.2, z0: 40, z1: 104 };
// Corbeval : petite ville à l'entrée sud de la forêt, ses maisons bordent la route
export const TOWN = { x0: -26, x1: 26, z0: 46, z1: 102, gateZ: 51 };
// Taverne du Sanglier Noir : deux niveaux, porte à l'ouest face à la route.
// Le rez-de-chaussée est la salle ; l'étage ne couvre que l'angle nord-est (chambre avec lit).
export const INN = {
  x0: 4.0, x1: 20.0, z0: 53.0, z1: 67.0, doorZ: 61.0,
  up: { x0: 15.2, x1: 20.0, z0: 53.0, z1: 59.5, y: 3.4 },   // plancher de la chambre
  stair: { x0: 16.0, x1: 18.4, zTop: 59.5, zBot: 66.0 },    // escalier droit, monte vers le nord
  bed: { x: 17.6, z: 56.2, yaw: -Math.PI / 2 },             // lit : sauvegarde (E)
};

// Le joueur se réveille devant la tente, face à elle ; la caméra donne sur l'allée
export const SPAWN_NEW = { x: TENT.x + 4.0, z: TENT.z + 0.5, yaw: -Math.PI / 2 };
export const SPAWN_CAMP = { x: CAMPFIRE.x + 2.6, z: CAMPFIRE.z + 0.6, yaw: 0 };
export const BOUNDS = { x: 70, zMin: -78, zMax: TOWN.z1 - 2 };

export const ZONE = {
  name: 'Le Marché des Chuchotements',
  sub: 'Au cœur du Bois des Chuchotements',
};

// Étals : chaque côté a 10 emplacements, face à l'allée. Ouest : front vers +x ; est : front vers -x.
export function stallSlots() {
  const out = [];
  STALL_Z.forEach((z, k) => {
    out.push({ side: 'W', k, x: -STALL_X, z, ry: Math.PI / 2 });
    out.push({ side: 'E', k, x: STALL_X, z, ry: -Math.PI / 2 });
  });
  return out;
}

// Point local d'un étal (lx, lz) -> monde. Le repère local a son +z vers l'avant de l'étal.
export function stallToWorld(slot, lx, lz) {
  const c = Math.cos(slot.ry), s = Math.sin(slot.ry);
  return { x: slot.x + lx * c + lz * s, z: slot.z - lx * s + lz * c };
}
