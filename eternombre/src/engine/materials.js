// Catalogue des matériaux partagés (PBR). Chaque clé est créée une seule fois.
import * as THREE from 'three';
import { proceduralTexture, alphaSprite, awningTexture, bannerTexture } from './textures.js';

// tile : longueur en mètres couverte par une répétition de la texture (UV planaires)
const SPEC = {
  stone: { tex: 'stone', tile: 3.0, color: '#ffffff' },
  stoneDark: { tex: 'stone', tile: 3.0, color: '#5f5b55', rough: 0.95 },
  stoneLight: { tex: 'stone', tile: 3.0, color: '#c9c2b2' },
  cobble: { tex: 'cobble', tile: 2.4, color: '#ffffff' },
  flag: { tex: 'flag', tile: 2.6, color: '#ffffff' },
  plaster: { tex: 'plaster', tile: 4.0, color: '#ffffff' },
  plasterWarm: { tex: 'plaster', tile: 4.0, color: '#e8d3ad' },
  plasterGrey: { tex: 'plaster', tile: 4.0, color: '#9a968c' },
  plasterStain: { tex: 'plaster', tile: 4.0, color: '#6d6358' },
  wood: { tex: 'wood', tile: 1.6, color: '#ffffff' },
  woodDark: { tex: 'wood', tile: 1.6, color: '#3a2a1c' },
  woodBlack: { tex: 'wood', tile: 1.6, color: '#16120f', rough: 0.95 },
  bark: { tex: 'bark', tile: 2.5, color: '#ffffff', rough: 0.95 },
  roof: { tex: 'roof', tile: 1.8, color: '#8f8178' },
  cavern: { tex: 'rock', tile: 0, color: '#c4beb4', rough: 0.9 },   // UV sphériques (salle de la grotte)
  roofBurnt: { tex: 'roof', tile: 1.8, color: '#2e2622' },
  brick: { tex: 'brick', tile: 1.0, color: '#ffffff' },
  rock: { tex: 'rock', tile: 6.0, color: '#ffffff' },
  rockDark: { tex: 'rock', tile: 6.0, color: '#6d6a62' },
  dirt: { tex: 'dirt', tile: 3.0, color: '#ffffff' },
  cloth: { tex: 'cloth', tile: 1.0, color: '#ffffff', rough: 0.95 },

  // Matériaux unis
  carpet: { color: '#6a0c12', rough: 0.95 },
  iron: { color: '#2d2d32', metal: 0.85, rough: 0.5 },
  steel: { color: '#aab2bb', metal: 1, rough: 0.3 },
  gold: { color: '#c9a24a', metal: 1, rough: 0.3 },
  bronze: { color: '#7a5a2e', metal: 0.9, rough: 0.4 },
  copper: { color: '#8f5a3c', metal: 0.8, rough: 0.5 },
  leather: { color: '#4a2c18', rough: 0.7 },
  parchment: { color: '#cdb98e', rough: 0.9 },
  rope: { color: '#7d6a4a', rough: 1 },
  bone: { color: '#d6ccb4', rough: 0.8 },
  black: { color: '#0c0a0a', rough: 0.9 },
  sack: { color: '#8a7450', rough: 1 },
  meat: { color: '#7a2f2a', rough: 0.6 },
  bread: { color: '#b57c3e', rough: 0.9 },
  cheese: { color: '#e0b84a', rough: 0.7 },
  apple: { color: '#8a1e1a', rough: 0.35 },
  herb: { color: '#3f6b2a', rough: 0.9 },
  redCloth: { color: '#7a1620', rough: 0.95 },
  blueCloth: { color: '#1f3a6a', rough: 0.95 },
  greenCloth: { color: '#2d4a2a', rough: 0.95 },
  violetCloth: { color: '#4a2a6a', rough: 0.95 },
  ash: { color: '#4a4744', rough: 1 },
  slate: { tex: 'roof', tile: 2.2, color: '#4e525b', rough: 0.8 },
  moat: { color: '#1a2a30', rough: 0.08, metal: 0.25, transparent: true, opacity: 0.86 },
  water: { color: '#2b4c5a', rough: 0.08, metal: 0.2, transparent: true, opacity: 0.8 },
  tomb: { tex: 'stone', tile: 2.0, color: '#7c7870' },
  tombDark: { tex: 'stone', tile: 2.0, color: '#4e4c48' },
  mossStone: { tex: 'stone', tile: 2.0, color: '#6f7d5c' },

  // Auvents
  awnRed: { map: () => awningTexture('#7a1c1c', '#d8c9a3'), color: '#ffffff', rough: 0.95 },
  awnGreen: { map: () => awningTexture('#2f4a2c', '#cfc29a'), color: '#ffffff', rough: 0.95 },
  awnBlue: { map: () => awningTexture('#243a66', '#d6cba6'), color: '#ffffff', rough: 0.95 },
  awnPurple: { map: () => awningTexture('#4a2a5e', '#cfc29a'), color: '#ffffff', rough: 0.95 },
  banner: { map: () => bannerTexture(), color: '#ffffff', rough: 0.95 },

  // Matériaux lumineux (émissifs)
  fire: { color: '#ff7a1a', emissive: '#ff6a10', ei: 3.0, rough: 0.5 },
  window: { color: '#2a1606', emissive: '#ff9a3c', ei: 1.9, rough: 0.6 },
  candle: { color: '#e9dcc0', emissive: '#ffb44a', ei: 1.6, rough: 0.6 },
  crystal: { color: '#1b5f6b', emissive: '#48e6ff', ei: 1.6, rough: 0.25, metal: 0.1 },
  crystalViolet: { color: '#3d1d62', emissive: '#b06bff', ei: 1.6, rough: 0.25, metal: 0.1 },
  mushroom: { color: '#1a3b35', emissive: '#3af0c8', ei: 1.1, rough: 0.7 },
  mushroomCap: { color: '#24504a', emissive: '#2ee6c0', ei: 0.7, rough: 0.6 },
  vialRed: { color: '#ffffff', emissive: '#e0303a', ei: 0.9, rough: 0.15, transparent: true, opacity: 0.85 },
  vialGreen: { color: '#ffffff', emissive: '#48e070', ei: 0.9, rough: 0.15, transparent: true, opacity: 0.85 },
  vialBlue: { color: '#ffffff', emissive: '#4aa8ff', ei: 0.9, rough: 0.15, transparent: true, opacity: 0.85 },
  vialViolet: { color: '#ffffff', emissive: '#b86bff', ei: 0.9, rough: 0.15, transparent: true, opacity: 0.85 },
  vialGold: { color: '#ffffff', emissive: '#ffcc44', ei: 0.9, rough: 0.15, transparent: true, opacity: 0.85 },
  glass: { color: '#9fb4bf', rough: 0.05, metal: 0, transparent: true, opacity: 0.45 },

  // Matériaux à découpe (feuillage)
  ivy: { alpha: 'ivy', alphaTest: 0.45, color: '#ffffff', rough: 0.9 },
  grass: { alpha: 'grass', alphaTest: 0.4, color: '#ffffff', rough: 1 },

  // Éternombre : pavés mouillés, toiles de marché, feuillage
  cobbleWet: { tex: 'cobble', tile: 2.4, color: '#a6aca8', rough: 0.4, metal: 0.04 },
  awnNavy: { map: () => awningTexture('#243a4a', '#cfc7b0'), color: '#ffffff', rough: 0.9 },
  leaf: { color: '#22361f', rough: 0.9 },
  leafDark: { color: '#13200f', rough: 0.95 },
  plank: { tex: 'wood', tile: 1.2, color: '#8a6446', rough: 0.85 },
  hay: { color: '#b8964e', rough: 1 },
  ember: { color: '#2a0a06', emissive: '#ff5a1a', ei: 2.2, rough: 0.6 },

  // Étals (formes instanciées : la couleur de chaque instance teinte le matériau)
  vialGlass: { color: '#ffffff', rough: 0.08, metal: 0, transparent: true, opacity: 0.6 },
  gemShine: { color: '#ffffff', rough: 0.12, metal: 0.15 },
  glassGreen: { color: '#2f5a34', rough: 0.12, transparent: true, opacity: 0.85 },
  glassBrown: { color: '#6a3a14', rough: 0.2, transparent: true, opacity: 0.9 },
  glassAmber: { color: '#c98a2a', rough: 0.15, transparent: true, opacity: 0.8 },
  blade: { color: '#c8ced6', metal: 1, rough: 0.22 },
  bladeDark: { color: '#6a7078', metal: 0.9, rough: 0.4 },
  leatherDark: { color: '#2a1a10', rough: 0.8 },
  feather: { color: '#d8d0c0', rough: 1 },
  crystalWhite: { color: '#e8f4ff', emissive: '#9fe0ff', ei: 0.6, rough: 0.2, metal: 0.1 },
  flesh: { color: '#b04a3a', rough: 0.55 },
  fat: { color: '#e8c8a0', rough: 0.5 },
  brass: { color: '#b08a3a', metal: 0.9, rough: 0.4 },
};

const cache = {};

export function getMat(key) {
  if (cache[key]) return cache[key];
  const s = SPEC[key];
  if (!s) throw new Error('matériau inconnu : ' + key);
  const p = {
    color: s.color ?? '#ffffff',
    roughness: s.rough ?? 0.86,
    metalness: s.metal ?? 0,
    side: THREE.DoubleSide,
  };
  if (s.tex) {
    const t = proceduralTexture(s.tex);
    p.map = t.map;
    p.normalMap = t.normalMap;
    p.normalScale = new THREE.Vector2(0.9, 0.9);
  }
  if (s.map) p.map = s.map();
  if (s.alpha) {
    p.map = alphaSprite(s.alpha, s.alpha === 'ivy' ? 4 : 9);
    p.alphaTest = s.alphaTest;
    p.transparent = false;
  }
  if (s.emissive) {
    p.emissive = new THREE.Color(s.emissive);
    p.emissiveIntensity = s.ei ?? 1;
  }
  if (s.transparent) {
    p.transparent = true;
    p.opacity = s.opacity ?? 1;
    p.depthWrite = false;
  }
  cache[key] = new THREE.MeshStandardMaterial(p);
  cache[key].userData.tile = s.tile ?? 0;
  return cache[key];
}

// Mètres par répétition (0 = pas de projection planaire, UV d'origine conservées)
export function tileOf(key) {
  const s = SPEC[key];
  return s ? s.tile ?? 0 : 0;
}

export function hasMat(key) {
  return key in SPEC;
}

// Matériau de la surface de l'eau (dégradé d'anneau, réflexion légère)
export function makeWaterMaterial(color = '#1d3038') {
  return new THREE.MeshStandardMaterial({
    color, roughness: 0.08, metalness: 0.25, transparent: true, opacity: 0.86,
    side: THREE.DoubleSide, depthWrite: false,
  });
}
