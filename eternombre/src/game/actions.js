// Règles du jeu : achats, reventes, échanges, effets des objets, amélioration des armes, runes et coffres.
// Chaque action renvoie { ok, msg, ... } pour que l'interface affiche le résultat.
import { ITEMS, HIDDEN_CHEST, priceOf, basePrice, RESALE, QUEST_FANGS } from './data.js';
import { state, addItem, removeItem, count, spend, gain, addBuff, heal, ping, upgradeCost, addIvresse } from './state.js';

const ok = (msg, extra = {}) => ({ ok: true, msg, ...extra });
const fail = (msg) => ({ ok: false, msg });

// ---- Achats et reventes ---------------------------------------------------
// shopId : la boutique où l'on achète (son prix l'emporte sur le prix de référence)
export function buy(id, n = 1, shopId = null) {
  const unit = priceOf(shopId, id) ?? basePrice(id);
  const total = unit * n;
  if (!spend(total)) return fail('Pas assez d’or.');
  addItem(id, n);
  return ok(`Acheté : ${n > 1 ? n + ' × ' : ''}${ITEMS[id].name}.`);
}

// Prix de revente : Grubnik paie les trésors à leur valeur ; les autres rachètent à moitié prix
export function sellPrice(id, merchant) {
  const it = ITEMS[id];
  if (merchant.id === 'grubnik') return it.sell ?? 0;
  return Math.max(1, Math.round(basePrice(id) * RESALE));
}

export function sell(id, n, unit) {
  if (count(id) < n) return fail('Vous n’en avez pas assez.');
  removeItem(id, n);
  gain(unit * n);
  return ok(`Vendu : ${n > 1 ? n + ' × ' : ''}${ITEMS[id].name} pour ${unit * n} or.`);
}

export function trade(deal) {
  for (const [id, n] of Object.entries(deal.give)) if (count(id) < n) return fail('Il vous manque des trésors pour cet échange.');
  for (const [id, n] of Object.entries(deal.give)) removeItem(id, n);
  for (const [id, n] of Object.entries(deal.get)) addItem(id, n);
  return ok(`Échange fait : ${deal.label}.`);
}

// ---- Effets des objets --------------------------------------------------------
const MYSTERY = [
  () => { heal(30); return 'Vous guérissez. Étrange, pour un poison.'; },
  () => { addBuff('force', 'Force', 60); return 'Une chaleur de forge vous gagne : force.'; },
  () => { addBuff('speed', 'Vitesse', 45); return 'Vos jambes ne vous appartiennent plus : vitesse.'; },
  () => { addBuff('invis', 'Invisible', 30); return 'Vous devenez transparent. Les PNJ ne vous voient plus.'; },
  () => { addBuff('malade', 'Malade', 40); return 'Mauvais. Très mauvais. Vous êtes malade.'; },
  () => { addBuff('flou', 'Vision floue', 40); return 'Le monde se brouille autour de vous.'; },
];

// env.nearFire : vrai près du feu de camp (la viande y est cuite, donc saine)
export function useItem(id, env = {}) {
  const it = ITEMS[id];
  if (!it?.use || !count(id)) return fail('Rien à utiliser.');
  const u = it.use;

  if (u.reveal) {
    if (state.revealed[HIDDEN_CHEST.id]) return fail('Vous connaissez déjà cet endroit.');
    removeItem(id, 1);
    state.revealed[HIDDEN_CHEST.id] = true;
    ping();
    return ok('Une croix apparaît dans la forêt. Un coffre vous attend là-bas.', { reveal: true });
  }

  removeItem(id, 1);
  if (u.raw) {
    if (env.nearFire) { heal(20); return ok('Cuite au feu de camp. Délicieuse : +20 de vie.'); }
    addBuff('malade', 'Malade', 60);
    return ok('Crue, loin du feu. Vous êtes malade pour une minute.');
  }
  if (u.mystery) {
    const msg = MYSTERY[Math.floor(Math.random() * MYSTERY.length)]();
    return ok(msg);
  }
  if (u.ivresseSet !== undefined) { state.ivresse = u.ivresseSet; ping(); }
  if (u.ivresse) addIvresse(u.ivresse);
  if (u.pct) heal(state.maxHp * u.pct / 100);
  if (u.heal) heal(u.heal);
  if (u.buff) addBuff(...u.buff);
  if (u.buffs) for (const b of u.buffs) addBuff(...b);
  return ok(`${it.name} : effet appliqué.`);
}

// ---- Amélioration et runes ---------------------------------------------------------
// slot : 'melee' ou 'off' (bouclier)
export function upgrade(slot) {
  const id = state.gear[slot];
  if (!id) return fail('Rien à améliorer : équipez d’abord une arme ou un bouclier.');
  const lv = state.lv[id] ?? 1;
  if (lv >= 5) return fail(`${ITEMS[id].name} est déjà au maximum (+5).`);
  const c = upgradeCost(lv);
  if (state.gold < c.gold) return fail('Pas assez d’or.');
  if (count('mat_ingot') < c.ingots) return fail(`Il faut ${c.ingots} lingot(s) de fer.`);
  if (count('mat_stone') < c.stones) return fail(`Il faut ${c.stones} pierre(s) de forge.`);
  spend(c.gold);
  if (c.ingots) removeItem('mat_ingot', c.ingots);
  if (c.stones) removeItem('mat_stone', c.stones);
  state.lv[id] = lv + 1;
  ping();
  return ok(`${ITEMS[id].name} passe à +${lv + 1}.`, { lv: lv + 1 });
}

const RUNE_ITEM = { feu: 'rune_fire', glace: 'rune_ice', foudre: 'rune_thunder' };
export function applyRune(runeItemId) {
  const it = ITEMS[runeItemId];
  const id = state.gear.melee;
  if (!it?.rune) return fail('Ce n’est pas une rune.');
  if (!id) return fail('Aucune arme de mêlée équipée.');
  if (!count(runeItemId)) return fail('Vous n’avez pas cette rune.');
  const old = state.runes[id];
  removeItem(runeItemId, 1);
  if (old) addItem(RUNE_ITEM[old], 1);
  state.runes[id] = it.rune;
  ping();
  return ok(`${ITEMS[id].name} porte maintenant la rune de ${it.rune}.`);
}

// ---- Coffres ----------------------------------------------------------------------
export function isLocked(c) {
  return !!c.locked && !state.unlocked[c.id];
}

// method : 'key' (clé de coffre) ou 'pick' (crochet, une fois sur deux)
export function unlock(c, method) {
  if (state.chests[c.id]) return fail('Ce coffre a déjà été fouillé.');
  if (!isLocked(c)) return ok('Le coffre n’est pas fermé.');
  if (method === 'key') {
    if (!removeItem('rare_key', 1)) return fail('Vous n’avez pas de clé.');
  } else {
    if (!removeItem('rare_lockpick', 1)) return fail('Vous n’avez pas de crochet.');
    if (Math.random() < 0.5) return fail('Le crochet casse dans la serrure.');
  }
  state.unlocked[c.id] = true;
  ping();
  return ok('Le coffre s’ouvre.');
}

export function loot(c) {
  if (state.chests[c.id]) return fail('Ce coffre est vide.');
  if (isLocked(c)) return fail('Le coffre est fermé.');
  const gold = Math.round(c.gold * (hasBuff('chance') ? 1.5 : 1));
  state.chests[c.id] = true;
  state.gold += gold;
  for (const [id, n] of Object.entries(c.items)) state.inv[id] = (state.inv[id] || 0) + n;
  ping();
  return ok('Coffre fouillé.', { gold, items: c.items });
}

// ---- Quête secrète de Corbeval (la silhouette encapuchonnée du Sanglier Noir) ----------
export function fangQuest() {
  return state.quests[QUEST_FANGS.id] ?? 'ouverte';
}
export function turnInFangs() {
  if (fangQuest() === 'finie') return fail('Vous avez déjà rendu ce service.');
  for (const [id, n] of Object.entries(QUEST_FANGS.need)) if (count(id) < n) return fail(`Il vous faut ${n} crocs de loup.`);
  for (const [id, n] of Object.entries(QUEST_FANGS.need)) removeItem(id, n);
  for (const [id, n] of Object.entries(QUEST_FANGS.reward)) addItem(id, n);
  state.quests[QUEST_FANGS.id] = 'finie';
  ping();
  return ok('Il prend les crocs sans un mot et vous tend une amulette tiède. « Elle saigne un peu, la nuit. Normal. »');
}

