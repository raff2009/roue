// État du joueur : or, inventaire, équipement, vie, endurance, effets actifs, coffres et sauvegarde locale.
import { ITEMS } from './data.js';

const KEY = 'eternombre.save.v2';
const OLD_KEY = 'eternombre.save.v1';
const listeners = new Set();

// Équipement de départ : le chevalier porte son épée, rouillée mais fidèle
const START_GEAR = { melee: 'weapon_rusty', off: null, ranged: null, quiver: null, body: null, cape: null, boots: null, amulet: null };

export const state = {
  gold: 100,
  inv: {},          // id -> quantité (objets non équipés)
  hp: 100,
  maxHp: 100,       // dérivé des effets (ragoût, jambon)
  end: 100,
  maxEnd: 100,      // dérivé (endu)
  buffs: [],        // { id, label, until }  (until = temps de jeu en secondes)
  time: 0,
  saved: null,      // position du dernier point de sauvegarde
  gear: { ...START_GEAR },
  lv: {},           // id d'arme -> niveau de forge (1 à 5)
  runes: {},        // id d'arme -> rune gravée (feu, glace, foudre)
  chests: {},       // id de coffre -> true si déjà fouillé
  unlocked: {},     // id de coffre -> true si déverrouillé
  revealed: {},     // id de coffre caché -> true si révélé par une carte
  ivresse: 0,       // 0 à 10 : se dissipe d'un point toutes les 30 s (voir game/drunk.js)
  ivresseT: 0,      // temps écoulé depuis le dernier point dissipé
  quests: {},       // id de quête -> 'ouverte' | 'finie' (quête secrète de Corbeval)
};

export function onChange(fn) { listeners.add(fn); }
function emit() { for (const fn of listeners) fn(state); }
export function ping() { derive(); emit(); }

// Statistiques dérivées : la vie maximale et l'endurance dépendent des effets actifs
function derive() {
  let hp = 100, en = 100;
  if (hasBuff('ragout')) hp += 10;
  if (hasBuff('jambon')) hp += 20;
  if (hasBuff('endu')) en = Math.round(en * 1.2);
  if (hasBuff('gueule')) en = Math.round(en * 0.8);       // gueule de bois : moins d'endurance
  state.maxHp = hp;
  state.maxEnd = en;
  state.hp = Math.min(state.hp, hp);
  state.end = Math.min(state.end, en);
}

export function addItem(id, n = 1) {
  state.inv[id] = (state.inv[id] || 0) + n;
  derive(); emit();
}

export function removeItem(id, n = 1) {
  if (!state.inv[id]) return false;
  state.inv[id] -= n;
  if (state.inv[id] <= 0) delete state.inv[id];
  emit();
  return true;
}

export function count(id) { return state.inv[id] || 0; }

export function spend(amount) {
  if (state.gold < amount) return false;
  state.gold -= amount;
  emit();
  return true;
}

export function gain(amount) {
  state.gold += amount;
  emit();
}

export function consumables() {
  return Object.keys(state.inv).filter((id) => ITEMS[id] && ITEMS[id].use && (ITEMS[id].cat === 'potion' || ITEMS[id].cat === 'food'));
}

export function hasBuff(id) {
  return state.buffs.some((b) => b.id === id && b.until > state.time);
}

export function addBuff(id, label, dur) {
  state.buffs = state.buffs.filter((b) => b.id !== id);
  state.buffs.push({ id, label, until: state.time + dur });
  derive(); emit();
}

export function heal(amount) {
  state.hp = Math.min(state.maxHp, state.hp + amount);
  emit();
}

// Équipement : un objet équipable quitte le sac ; l'ancien retourne dans le sac
export function equip(id) {
  const it = ITEMS[id];
  if (!it || !it.slot || !removeItem(id, 1)) return false;
  const prev = state.gear[it.slot];
  state.gear[it.slot] = id;
  if (prev) addItem(prev, 1);
  emit();
  return true;
}

export function unequip(slot) {
  const id = state.gear[slot];
  if (!id) return false;
  state.gear[slot] = null;
  addItem(id, 1);
  return true;
}

// Dégâts au corps à corps : base de l'arme × niveau de forge, multiplié par la force
export function weaponDamage() {
  const id = state.gear.melee;
  if (!id) return 0;
  const base = ITEMS[id].stats.dmg;
  const lv = state.lv[id] ?? 1;
  return base * (1 + 0.15 * (lv - 1));
}

export function dmgMul() {
  return (hasBuff('force') ? 1.5 : 1) * (hasBuff('force20') ? 1.2 : 1) * (hasBuff('force15') ? 1.15 : 1);
}

// Ivresse : de 0 à 10, bornée
export function addIvresse(n) {
  state.ivresse = Math.max(0, Math.min(10, state.ivresse + n));
  emit();
}

// Défense totale de l'équipement (boucliers, armure)
export function defense() {
  let d = 0;
  for (const slot of ['off', 'body', 'boots']) {
    const id = state.gear[slot];
    if (id && ITEMS[id].stats?.def) d += ITEMS[id].stats.def;
  }
  return d;
}

// Part des dégâts reçus : peau de pierre et défense
export function damageTakenMul() {
  return (hasBuff('stone') ? 0.6 : 1) * (1 - Math.min(0.6, defense() / 200));
}

// Vitesse de course : potion, amulette du loup, bottes, armure de plaques
export function speedMul() {
  let m = hasBuff('speed') ? 1.45 : 1;
  if (state.gear.amulet === 'rare_amulet_wolf') m *= 1.12;
  if (state.gear.boots) m *= 1 + (ITEMS[state.gear.boots].stats?.spd ?? 0) / 100;
  if (state.gear.body === 'armor_plate') m *= 0.95;
  return m;
}

// Coût d'une amélioration de +lv à +lv+1
export function upgradeCost(lv) {
  return {
    gold: 40 + 35 * lv,
    ingots: lv,
    stones: lv >= 4 ? lv - 2 : lv >= 3 ? 1 : 0,
  };
}

// Appelé à chaque image : fin des effets, régénération de l'amulette de sang, mal du crudités
export function tick(t, dt = 0) {
  state.time = t;
  if (state.buffs.length && state.buffs.some((b) => b.until <= t)) {
    state.buffs = state.buffs.filter((b) => b.until > t);
    derive(); emit();
  }
  if (hasBuff('malade') && state.hp > 1) state.hp = Math.max(1, state.hp - 1.5 * dt);
  if (state.gear.amulet === 'rare_amulet_blood' && state.hp < state.maxHp) state.hp = Math.min(state.maxHp, state.hp + dt);
}

export function save(pos) {
  state.saved = pos;
  const data = {
    gold: state.gold, inv: state.inv, hp: state.hp, end: state.end, saved: pos,
    gear: state.gear, lv: state.lv, runes: state.runes, chests: state.chests,
    unlocked: state.unlocked, revealed: state.revealed, quests: state.quests,
  };
  try { localStorage.setItem(KEY, JSON.stringify(data)); } catch (e) { /* stockage indisponible */ }
  state.hp = state.maxHp;
  emit();
}

// Retourne true si une sauvegarde a été chargée (version 2, ou ancienne version 1 sans équipement)
export function load() {
  try {
    const raw = localStorage.getItem(KEY) ?? localStorage.getItem(OLD_KEY);
    if (!raw) return false;
    const d = JSON.parse(raw);
    state.gold = d.gold ?? state.gold;
    state.inv = d.inv ?? {};
    state.saved = d.saved ?? null;
    state.gear = { ...START_GEAR, ...(d.gear ?? {}) };
    state.lv = d.lv ?? {};
    state.runes = d.runes ?? {};
    state.chests = d.chests ?? {};
    state.unlocked = d.unlocked ?? {};
    state.revealed = d.revealed ?? {};
    state.quests = d.quests ?? {};
    derive();
    state.hp = Math.min(d.hp ?? state.maxHp, state.maxHp);
    state.end = Math.min(d.end ?? state.maxEnd, state.maxEnd);
    emit();
    return !!state.saved;
  } catch (e) {
    return false;
  }
}
