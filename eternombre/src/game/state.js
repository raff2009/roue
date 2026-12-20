// État du joueur : or, inventaire, vie, endurance, effets actifs et sauvegarde locale.
import { ITEMS } from './data.js';

const KEY = 'eternombre.save.v1';
const listeners = new Set();

export const state = {
  gold: 100,
  inv: {},          // id -> quantité
  hp: 100,
  maxHp: 100,
  end: 100,
  maxEnd: 100,
  buffs: [],        // { id, label, until }  (until = temps de jeu en secondes)
  time: 0,
  saved: null,      // position du dernier point de sauvegarde
};

export function onChange(fn) { listeners.add(fn); }
function emit() { for (const fn of listeners) fn(state); }

export function addItem(id, n = 1) {
  state.inv[id] = (state.inv[id] || 0) + n;
  emit();
}

export function removeItem(id, n = 1) {
  if (!state.inv[id]) return false;
  state.inv[id] -= n;
  if (state.inv[id] <= 0) delete state.inv[id];
  emit();
  return true;
}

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
  return Object.keys(state.inv).filter((id) => ITEMS[id] && (ITEMS[id].cat === 'potion' || ITEMS[id].cat === 'food'));
}

export function hasBuff(id) {
  return state.buffs.some((b) => b.id === id && b.until > state.time);
}

export function addBuff(id, label, dur) {
  state.buffs = state.buffs.filter((b) => b.id !== id);
  state.buffs.push({ id, label, until: state.time + dur });
  emit();
}

export function heal(amount) {
  const cap = state.maxHp + (hasBuff('vigor') ? 10 : 0);
  state.hp = Math.min(cap, state.hp + amount);
  emit();
}

export function save(pos) {
  state.saved = pos;
  const data = { gold: state.gold, inv: state.inv, hp: state.hp, saved: pos };
  try { localStorage.setItem(KEY, JSON.stringify(data)); } catch (e) { /* stockage indisponible */ }
  state.hp = state.maxHp;
  emit();
}

// Retourne true si une sauvegarde a été chargée.
export function load() {
  try {
    const raw = localStorage.getItem(KEY);
    if (!raw) return false;
    const d = JSON.parse(raw);
    state.gold = d.gold ?? state.gold;
    state.inv = d.inv ?? {};
    state.hp = d.hp ?? state.maxHp;
    state.saved = d.saved ?? null;
    emit();
    return !!state.saved;
  } catch (e) {
    return false;
  }
}

export function ping() { emit(); }
