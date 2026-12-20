// Interface : barre de vie et d'ivresse, dialogues sur parchemin (médaillon, choix, machine à écrire),
// grimoire de boutique (achat, revente, amélioration, échanges de Grubnik), coffres, sac et runes.
// Répliques et prix viennent de data/shops.json, lus par game/data.js.
import { ITEMS, SHOPS, SHOP_TEXT, GRUB_DEALS, RUMOURS, priceOf, basePrice, rarityOf } from '../game/data.js';
import { state, onChange, count, consumables, equip, unequip, hasBuff, upgradeCost } from '../game/state.js';
import * as A from '../game/actions.js';
import * as audio from '../game/audio.js';
import { tierName } from '../game/drunk.js';
import { iconURL } from './icons.js';

const $ = (id) => document.getElementById(id);
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const ICON = (id) => iconURL(ITEMS[id].icon, ITEMS[id].color);
const pick = (x, i = 0) => (Array.isArray(x) ? x[((i % x.length) + x.length) % x.length] : x);
const rnd = (n) => Math.floor(Math.random() * n);
const sfx = (fn) => { if (audio.isOn()) fn(); };
const round1 = (n) => Math.round(n * 10) / 10;
const duree = (s) => (s >= 60 && s % 60 === 0 ? `${s / 60} min` : `${s} s`);

const CAT_LABEL = {
  potion: 'Potions', food: 'Nourriture & boissons', weapon: 'Armes & boucliers', armor: 'Armures',
  bow: 'Arcs & carquois', ammo: 'Flèches', rune: 'Runes', rare: 'Objets rares', loot: 'Trésors', material: 'Matériaux',
};
const WHERE = { ammo: 'Réservé au combat', rune: 'Chez Orvel', loot: 'Chez Grubnik', material: 'Chez Brakkar', rare: 'Pour un coffre' };
const SLOT_LABEL = { melee: 'Arme', off: 'Bouclier', ranged: 'Arc', quiver: 'Carquois', body: 'Armure', cape: 'Cape', boots: 'Bottes', amulet: 'Amulette' };
const RARITY_LABEL = { commun: 'Commun', peu_commun: 'Peu commun', rare: 'Rare', epique: 'Épique', legendaire: 'Légendaire' };
const STAT_LABEL = { dmg: 'Dégâts', spd: 'Vitesse', wt: 'Poids', def: 'Défense' };
const LOWER_BETTER = new Set(['wt']);
const SELL_SKIP = new Set(['rare', 'ammo', 'rune']);
const ODD = [
  'Hic… Pardon. Le sol vient de bouger.',
  'Vous êtes un dragon ? Non ? Dommage, ça aurait été drôle.',
  'Hic ! Répétez, je suis trop bien pour répéter.',
];

// Effets listés dans la fiche d'un objet, d'après son bloc « use » (data.js)
function effectLines(id) {
  const u = ITEMS[id].use ?? {};
  const out = [];
  if (u.pct) out.push(`+${u.pct} % de vie`);
  if (u.heal) out.push(`+${u.heal} de vie`);
  if (u.buff) out.push(`${u.buff[1]} pendant ${duree(u.buff[2])}`);
  for (const [, label, secs] of u.buffs ?? []) out.push(`${label} pendant ${duree(secs)}`);
  if (u.ivresse) out.push(u.ivresse > 0 ? `Ivresse +${u.ivresse}` : `Dégrise : ivresse ${u.ivresse}`);
  if (u.ivresseSet !== undefined) out.push(`Remet l’ivresse à ${u.ivresseSet}`);
  if (u.mystery) out.push('Effet au hasard, bon ou mauvais');
  if (u.reveal) out.push('Révèle un coffre caché');
  if (u.raw) out.push('Mangée crue : risque de maladie');
  return out;
}

// Caractéristiques comparées à l'objet équipé du même emplacement (vert si mieux, rouge si moins bien)
function compareHTML(id) {
  const it = ITEMS[id];
  if (!it.stats) return '';
  const cur = it.slot ? state.gear[it.slot] : null;
  const other = cur && cur !== id ? (ITEMS[cur].stats ?? {}) : null;
  const rows = Object.entries(it.stats).map(([k, v]) => {
    let cls = '', d = '';
    if (other) {
      const o = other[k] ?? 0;
      if (v !== o) {
        cls = (LOWER_BETTER.has(k) ? v < o : v > o) ? 'good' : 'bad';
        d = ` <small>${v > o ? '+' : ''}${round1(v - o)} vs ${esc(ITEMS[cur].name)}</small>`;
      }
    }
    return `<div class="st ${cls}"><span>${STAT_LABEL[k] ?? k}</span><b>${v}</b>${d}</div>`;
  }).join('');
  return `<div class="cmp">${rows}</div>`;
}

// hooks : forge() après une amélioration, chestOpen(id), nearFire() -> bool, reveal(),
// focus(npc) / unfocus() pour le gros plan de dialogue, portrait(npc) -> URL, react(npc, texte) pour un achat
export function createUI({ hooks = {} } = {}) {
  let mode = null;                 // null | 'dialog' | 'shop' | 'inv'
  let who = null;                  // PNJ, marchand ou coffre courant
  let tab = null;                  // buy | sell | runes | upgrade | chest
  let lines = [], li = 0, typed = 0, typing = false, choicesShown = false;
  let choiceFns = [];
  let promptText = '';
  let foot = '';                   // message de la boutique
  let selId = null;                // objet sélectionné ou survolé
  let qtyN = 1;                    // quantité pour l'objet sélectionné
  const visits = new WeakMap();    // visites par PNJ : les salutations tournent
  const nego = {};                 // négociation de Grubnik pendant la visite

  // ---- Affichage permanent ----
  function renderHud(s = state) {
    $('gold').textContent = s.gold;
    $('hpf').style.width = `${Math.max(0, (s.hp / s.maxHp) * 100)}%`;
    $('endf').style.width = `${Math.max(0, (s.end / s.maxEnd) * 100)}%`;
    $('hpt').textContent = `${Math.ceil(s.hp)} / ${s.maxHp}`;
    $('endt').textContent = `${Math.ceil(s.end)} / ${s.maxEnd}`;
    $('buffs').innerHTML = s.buffs
      .filter((b) => b.until > s.time)
      .map((b) => `<span class="buff">${esc(b.label)} · ${Math.ceil(b.until - s.time)} s</span>`).join('');
    const v = s.ivresse ?? 0;
    $('ivf').style.height = `${v * 10}%`;
    $('ivtier').textContent = tierName(v);
    $('ivn').textContent = `${v} / 10`;
    $('ivresse').classList.toggle('on', v > 0);
    const cons = consumables().slice(0, 4);
    $('quick').innerHTML = [0, 1, 2, 3].map((i) => {
      const id = cons[i];
      if (!id) return `<div class="slot empty"><kbd>${i + 1}</kbd></div>`;
      return `<div class="slot" style="--c:${ITEMS[id].color}"><kbd>${i + 1}</kbd><span>${esc(ITEMS[id].name)}</span><b>${s.inv[id]}</b></div>`;
    }).join('');
  }
  // Les listes ouvertes suivent l'état ; le reste se rafraîchit à intervalles
  onChange((s) => {
    renderHud(s);
    if (mode === 'inv') renderInv();
    if (mode === 'shop') renderShop();
  });

  function render() { renderHud(); }

  function toast(text) {
    const el = document.createElement('div');
    el.className = 'toast';
    el.textContent = text;
    $('toasts').appendChild(el);
    setTimeout(() => el.classList.add('out'), 2600);
    setTimeout(() => el.remove(), 3200);
  }

  function zone(name, sub) {
    $('zone-name').textContent = name;
    $('zone-sub').textContent = sub;
    $('zone').classList.add('show');
    clearTimeout(zone.t);
    zone.t = setTimeout(() => $('zone').classList.remove('show'), 4200);
  }

  function prompt(text) {
    if (text !== promptText) { promptText = text; $('prompt').textContent = text; }
    $('prompt').classList.toggle('show', !!text && mode === null);
  }

  // ---- Dialogue ----
  function openDialog(npc) {
    closeAll(false);
    who = npc;
    mode = 'dialog';
    const n = visits.get(npc) ?? 0;
    visits.set(npc, n + 1);
    lines = [greeting(npc, n)];
    li = 0;
    $('dn').textContent = npc.name;
    $('dtitle').textContent = npc.title ?? '';
    let url = '';
    try { url = hooks.portrait?.(npc) ?? ''; } catch (e) { console.warn('Portrait indisponible :', e); }
    if (url) $('dpor').src = url; else $('dpor').removeAttribute('src');
    $('dpor').style.display = url ? '' : 'none';
    $('dini').textContent = (npc.name ?? '?').charAt(0);
    $('dini').style.display = url ? 'none' : '';
    $('dialog').classList.add('show');
    $('prompt').classList.remove('show');
    hooks.focus?.(npc);
    startLine();
  }

  // Salutation : une par visite (elles tournent), sauf si l'or manque ou si l'on a bu
  function greeting(npc, n) {
    const T = SHOP_TEXT[npc.shop];
    if (state.ivresse >= 5 && T?.ivre) return pick(T.ivre, n);
    if (state.ivresse >= 3 && state.ivresse < 5) return 'T’as l’air de bonne humeur, toi !';
    if (npc.shop && state.gold < 5 && SHOP_TEXT._commun?.pauvre) return SHOP_TEXT._commun.pauvre;
    if (T?.accueil) return pick(T.accueil, n);
    return npc.hail ?? npc.lines?.[0] ?? '…';
  }

  function startLine() {
    typed = 0; typing = true; choicesShown = false;
    $('dc').innerHTML = '';
    $('dhint').textContent = '';
    $('dt').textContent = '';
    $('dt').dataset.full = lines[li] ?? '';
  }

  function finishLine() {
    typing = false;
    $('dt').textContent = $('dt').dataset.full || '';
    if (li < lines.length - 1) $('dhint').textContent = 'E / clic : continuer';
    else showChoices();
  }

  // Choix : selon les services du PNJ, les réponses de la boutique et les états du joueur
  function showChoices() {
    choicesShown = true;
    $('dhint').textContent = '';
    const opts = choicesFor(who);
    choiceFns = opts.map((o) => o[1]);
    $('dc').innerHTML = opts.map(([label], i) => `<button data-i="${i}"><kbd>${i + 1}</kbd> ${esc(label)}</button>`).join('');
    $('dc').querySelectorAll('button').forEach((b) => {
      b.onclick = (e) => { e.stopPropagation(); choiceFns[Number(b.dataset.i)](); };
    });
  }

  function choicesFor(npc) {
    const s = npc.services ?? [];
    const o = [];
    if (SHOPS[npc.shop]?.length) o.push(['Montre-moi ta marchandise', () => openShop('buy')]);
    if (s.includes('sell') || npc.id === 'grubnik' || SHOPS[npc.shop]?.length) o.push(['Je veux vendre', () => openShop('sell')]);
    if (s.includes('upgrade')) o.push(['Améliorer mon arme', () => openShop('upgrade')]);
    if (s.includes('runes')) o.push(['Appliquer une rune', () => openShop('runes')]);
    if (s.includes('quest')) {
      if (A.fangQuest() !== 'finie' && count('fang_wolf') >= 3) o.push(['Voici les trois crocs', turnIn]);
      o.push(['As-tu une affaire ?', questLine]);
    }
    if (npc.kind === 'merchant' || s.includes('talk') || s.includes('quest')) {
      o.push(['Des rumeurs ?', rumourLine]);
      o.push(['Qui es-tu ?', introLine]);
    }
    if (state.ivresse >= 7) o.push(['Hic… répète ça ?', oddLine]);
    o.push(['Adieu', () => closeAll()]);
    return o;
  }

  function say(text) { lines = [text]; li = 0; startLine(); }
  function rumourLine() { say(`« ${RUMOURS[rnd(RUMOURS.length)]} »`); }
  function introLine() {
    const T = SHOP_TEXT[who.shop];
    say(T?.intro ? pick(T.intro, 0) : (who.lines?.[0] ?? '…'));
  }
  function oddLine() { say(pick(ODD, rnd(ODD.length))); }
  function questLine() {
    say(A.fangQuest() === 'finie'
      ? 'Les crocs sont payés, l’étranger. Ne revenez pas pour la même histoire.'
      : 'Trois crocs de loup, pris sur une bête encore vivante. Apportez-les-moi, et je vous donnerai ce qui fait saigner la nuit.');
  }
  function turnIn() {
    const r = A.turnInFangs();
    toast(r.msg);
    say(r.ok ? 'Bien. Prenez ceci, et ne parlez de moi à personne.' : 'Il m’en manque encore. Je ne suis pas un saint.');
  }

  function advance() {
    if (mode !== 'dialog') return;
    if (typing) { finishLine(); return; }
    if (choicesShown) return;
    if (li < lines.length - 1) { li++; startLine(); }
  }

  // ---- Boutiques : grimoire (achat, revente), listes (runes, améliorations), coffres ----
  function tabsFor(m) {
    const s = m.services ?? [];
    const t = [];
    if (SHOPS[m.shop]?.length) t.push(['buy', 'Acheter']);
    if (s.includes('sell') || m.id === 'grubnik' || SHOPS[m.shop]?.length) t.push(['sell', m.id === 'grubnik' ? 'Vendre / Échanger' : 'Vendre']);
    if (s.includes('runes')) t.push(['runes', 'Appliquer une rune']);
    if (s.includes('upgrade')) t.push(['upgrade', 'Améliorer']);
    return t;
  }

  function openShop(t) {
    typing = false;
    $('dialog').classList.remove('show');
    $('inv').classList.remove('show');
    mode = 'shop';
    tab = t;
    for (const k of Object.keys(nego)) delete nego[k];
    foot = '';
    selId = null;
    qtyN = 1;
    $('shop').classList.add('show');
    renderShop();
  }

  // Coffre : la même fenêtre que les boutiques
  function openChest(c) {
    closeAll(false);
    who = c;
    mode = 'shop';
    tab = 'chest';
    foot = '';
    $('shop').classList.add('show');
    renderShop();
  }

  function renderShop() {
    if (mode !== 'shop' || !who) return;
    $('shopGold').textContent = `Or : ${state.gold}`;
    if (tab === 'chest') {
      $('shopTitle').textContent = who.hidden ? 'Coffre caché' : 'Coffre';
      $('shopTabs').innerHTML = '';
      $('shopList').innerHTML = chestHTML();
      $('shopDetail').innerHTML = '';
      $('shopDetail').classList.add('none');
      $('shopBody').classList.add('solo');
      $('shopFoot').innerHTML = msgHTML();
      bind();
      return;
    }
    const tabs = tabsFor(who);
    if (!tabs.some(([k]) => k === tab)) tab = tabs[0]?.[0] ?? null;
    $('shopTitle').textContent = `${who.name}${who.title ? ` · ${who.title}` : ''}`;
    $('shopTabs').innerHTML = tabs.map(([k, label]) => `<button class="tab ${k === tab ? 'on' : ''}" data-tab="${k}">${esc(label)}</button>`).join('');
    const grid = tab === 'buy' || tab === 'sell';
    const ids = grid ? gridIds() : [];
    if (grid && !ids.includes(selId)) { selId = ids[0] ?? null; qtyN = 1; }
    $('shopDetail').classList.toggle('none', !grid);
    $('shopBody').classList.toggle('solo', !grid);
    $('shopList').innerHTML = grid ? gridHTML(ids) : listHTML();
    $('shopDetail').innerHTML = grid ? detailHTML() : '';
    $('shopFoot').innerHTML = grid ? footHTML() : msgHTML();
    bind();
  }

  function gridIds() {
    if (tab === 'buy') return SHOPS[who.shop] ?? [];
    const owned = Object.keys(state.inv);
    if (who.id === 'grubnik') return owned.filter((id) => ITEMS[id].cat === 'loot');
    return owned.filter((id) => basePrice(id) > 0 && !SELL_SKIP.has(ITEMS[id].cat));
  }

  // Grille de cases en bois sombre ; chaque case porte l'auréole de sa rareté
  function gridHTML(ids) {
    let h = ids.length
      ? `<div class="grid">${ids.map((id) => {
        const tag = tab === 'sell' ? `×${count(id)}` : `${priceOf(who.shop, id)} or`;
        return `<button class="cell r-${rarityOf(id)} ${id === selId ? 'on' : ''}" data-id="${id}" style="--c:${ITEMS[id].color}">
          <img src="${ICON(id)}" alt=""><span class="nb">${tag}</span></button>`;
      }).join('')}</div>`
      : `<p class="empty-note">${tab === 'buy' ? 'Rien en vente pour le moment.' : 'Rien de ce que je rachète ne traîne dans votre sac.'}</p>`;
    if (who.id === 'grubnik' && tab === 'sell') h += dealsHTML();
    return h;
  }

  function dealsHTML() {
    return '<div class="sec">Échanges</div>' + GRUB_DEALS.map((d, i) => {
      const ok = Object.entries(d.give).every(([id, n]) => count(id) >= n);
      return `<div class="deal"><div><b>${esc(d.label)}</b><small>Il vous donne ce qu’il a dans son coffre, pas un centime de plus.</small></div>
        <button class="act" data-act="trade" data-i="${i}" ${ok ? '' : 'disabled'}>Échanger</button></div>`;
    }).join('');
  }

  // Fiche de l'objet sélectionné : grande icône qui tourne, rareté, effets précis, comparaison
  function detailHTML() {
    if (!selId || !ITEMS[selId]) return '<p class="empty-note">Survolez un objet pour voir ce qu’il sait faire.</p>';
    const it = ITEMS[selId], r = rarityOf(selId);
    const fx = effectLines(selId).map((e) => `<li>${esc(e)}</li>`).join('');
    const owned = count(selId);
    return `<div class="det" style="--c:${it.color}; --h:var(--rh)">
      <div class="det-ico"><img src="${ICON(selId)}" alt=""></div>
      <h4>${esc(it.name)}</h4>
      <div class="rar r-${r}">${RARITY_LABEL[r]}</div>
      <p class="ital">${esc(it.desc)}</p>
      ${fx ? `<ul class="fx">${fx}</ul>` : ''}
      ${compareHTML(selId)}
      ${owned ? `<p class="own">Dans votre sac : ×${owned}</p>` : ''}
    </div>`;
  }

  function unitPrice() {
    if (!selId) return 0;
    return tab === 'buy' ? (priceOf(who.shop, selId) ?? 0) : unitSell(selId);
  }

  // Barre du bas : or, quantité −/+, bouton (rouge et grisé si l'or manque), négociation
  function footHTML() {
    const total = unitPrice() * qtyN;
    const max = tab === 'sell' && selId ? Math.max(1, count(selId)) : 10;
    const poor = tab === 'buy' && total > state.gold;
    const canNego = who.id === 'grubnik' && tab === 'sell' && selId && nego[selId] === undefined;
    const label = tab === 'buy' ? 'Acheter' : 'Vendre';
    return `<div class="buybar">
      <span class="goldline"><i class="coin"></i>${state.gold}</span>
      <span class="qty"><button data-q="-1" ${qtyN <= 1 ? 'disabled' : ''}>−</button><span>${qtyN}</span><button data-q="1" ${qtyN >= max ? 'disabled' : ''}>+</button></span>
      ${canNego ? '<button class="act" data-act="nego">Négocier</button>' : ''}
      <button id="buyBtn" class="big ${poor ? 'poor' : ''}" ${selId ? '' : 'disabled'}><i class="coin"></i>${label} · ${total} or</button>
    </div>${msgHTML()}`;
  }

  function msgHTML() { return `<div id="shopMsg" class="foot">${esc(foot)}</div>`; }

  function listHTML() {
    if (tab === 'runes') {
      const cur = state.gear.melee ? (state.runes[state.gear.melee] ? `Lame actuelle : rune de ${state.runes[state.gear.melee]}.` : 'Lame actuelle : aucune rune.') : 'Aucune arme de mêlée équipée.';
      const owned = Object.keys(state.inv).filter((id) => ITEMS[id].cat === 'rune');
      return `<p class="empty-note">${esc(cur)}</p>` + (owned.map(runeRow).join('')
        || '<p class="empty-note">Achetez une rune d’abord, puis gravez-la.</p>');
    }
    if (tab === 'upgrade') return upgradeRow('melee') + upgradeRow('off');
    return '';
  }

  function runeRow(id) {
    return `<div class="row" style="--c:${ITEMS[id].color}"><img class="ico" src="${ICON(id)}" alt="">
      <div class="meta"><b>${esc(ITEMS[id].name)}</b><small>${esc(ITEMS[id].desc)}</small></div>
      <button class="act" data-act="rune" data-id="${id}">Appliquer</button></div>`;
  }

  function upgradeRow(slot) {
    const id = state.gear[slot];
    if (!id) return `<div class="row"><div class="meta"><b>${SLOT_LABEL[slot]} : aucun</b><small>Équipez-en un depuis votre sac (touche I).</small></div></div>`;
    const it = ITEMS[id];
    const lv = state.lv[id] ?? 1;
    const c = lv >= 5 ? null : upgradeCost(lv);
    const cost = c ? `${c.gold} or · ${c.ingots} lingot(s)${c.stones ? ` · ${c.stones} pierre(s) de forge` : ''}` : 'au maximum';
    const stat = it.stats?.dmg ? `Dégâts ${Math.round(it.stats.dmg * (1 + 0.15 * (lv - 1)))}` : it.stats?.def ? `Défense ${it.stats.def}` : '';
    const rune = state.runes[id] ? ` · rune de ${state.runes[id]}` : '';
    return `<div class="row" style="--c:${it.color}">
      <img class="ico" src="${ICON(id)}" alt="">
      <div class="meta"><b>${esc(it.name)} <span style="color:var(--gold)">+${lv}</span></b><small>${stat}${rune}</small><em>Prochain niveau : ${cost}</em></div>
      <button class="act" data-act="upgrade" data-slot="${slot}" ${c ? '' : 'disabled'}>Améliorer</button>
    </div>`;
  }

  function chestHTML() {
    const c = who;
    if (state.chests[c.id]) return '<p class="empty-note">Vide. Vous avez déjà tout pris.</p>';
    if (A.isLocked(c)) {
      const k = count('rare_key'), p = count('rare_lockpick');
      return `<div class="row"><div class="meta"><b>Fermé à clé</b><small>Une clé l’ouvre à coup sûr. Un crochet, une fois sur deux. Les deux se consument.</small></div>
        <button class="act" data-act="key" ${k ? '' : 'disabled'}>Clé ×${k}</button>
        <button class="act" data-act="pick" ${p ? '' : 'disabled'}>Crochet ×${p}</button></div>`;
    }
    const gold = Math.round(c.gold * (hasBuff('chance') ? 1.5 : 1));
    const items = Object.entries(c.items).map(([id, n]) => `<div class="row" style="--c:${ITEMS[id].color}">
      <img class="ico" src="${ICON(id)}" alt=""><div class="meta"><b>${esc(ITEMS[id].name)} ×${n}</b><small>${esc(ITEMS[id].desc)}</small></div></div>`).join('');
    const goldRow = gold ? `<div class="row"><div class="meta"><b>${gold} or</b><small>${hasBuff('chance') ? 'Votre chance a fait pleuvoir la mise.' : 'Quelques pièces, usées par les mains.'}</small></div></div>` : '';
    return `${goldRow}${items}<div class="tabs" style="margin-top:10px"><button class="act" data-act="loot">Prendre tout</button></div>`;
  }

  // Prix de revente unitaire, négociation comprise (Grubnik seulement)
  function unitSell(id) {
    const base = A.sellPrice(id, who);
    return Math.max(1, Math.round(base * (who.id === 'grubnik' ? (nego[id] ?? 1) : 1)));
  }

  function flip() {
    const el = $('shopList');
    el.classList.remove('flip');
    void el.offsetWidth;
    el.classList.add('flip');
  }

  function bind() {
    $('shopTabs').querySelectorAll('[data-tab]').forEach((b) => {
      b.onclick = () => { tab = b.dataset.tab; foot = ''; selId = null; qtyN = 1; sfx(audio.page); flip(); renderShop(); };
    });
    $('shopList').querySelectorAll('.cell').forEach((b) => {
      b.onclick = () => choose(b.dataset.id);
      b.onmouseenter = () => choose(b.dataset.id);
    });
    $('shopList').querySelectorAll('[data-act]').forEach((b) => {
      b.onclick = () => act(b.dataset.act, b.dataset.id, b.dataset.slot, Number(b.dataset.i));
    });
    bindFoot();
  }

  function bindFoot() {
    $('shopFoot').querySelectorAll('[data-q]').forEach((b) => { b.onclick = () => bump(Number(b.dataset.q)); });
    $('shopFoot').querySelectorAll('[data-act]').forEach((b) => { b.onclick = () => act(b.dataset.act, selId, undefined, 0); });
    const buy = $('buyBtn');
    if (buy) buy.onclick = () => commit();
  }

  // Sélection : seule la fiche et la barre changent, la grille reste en place (survol sans clignotement)
  function choose(id) {
    if (!id || id === selId) return;
    selId = id;
    qtyN = 1;
    refreshSel();
  }

  function refreshSel() {
    $('shopList').querySelectorAll('.cell').forEach((c) => c.classList.toggle('on', c.dataset.id === selId));
    $('shopDetail').innerHTML = detailHTML();
    $('shopFoot').innerHTML = footHTML();
    bindFoot();
  }

  function bump(d) {
    const max = tab === 'sell' && selId ? Math.max(1, count(selId)) : 10;
    qtyN = Math.min(max, Math.max(1, qtyN + d));
    refreshSel();
  }

  function commit() {
    if (!selId) return;
    if (tab === 'sell') sellSel();
    else purchase();
  }

  function purchase() {
    const total = (priceOf(who.shop, selId) ?? 0) * qtyN;
    if (state.gold < total) {
      sfx(() => audio.bell(true));
      foot = 'Pas assez d’or, l’étranger.';
      renderShop();
      return;
    }
    const res = A.buy(selId, qtyN, who.shop);
    foot = res.msg;
    if (res.ok) {
      sfx(audio.coin);
      const T = SHOP_TEXT[who.shop];
      hooks.react?.(who, T?.achat ? pick(T.achat, rnd(8)) : '');
    }
    toast(res.msg);
    renderShop();
  }

  function sellSel() {
    const n = Math.min(qtyN, count(selId));
    const res = A.sell(selId, n, unitSell(selId));
    foot = res.msg;
    if (res.ok) { sfx(audio.coin); qtyN = 1; }
    toast(res.msg);
    renderShop();
  }

  function act(name, id, slot, i) {
    if (name === 'nego') {
      const up = Math.random() < 0.5;
      nego[id] = up ? 1.25 : 0.8;
      foot = up ? 'D’accord, pour votre belle gueule. Ne le répétez pas à ma femme.' : 'Vous me vexez. Je baisse le prix, pour vous punir.';
      renderShop();
      return;
    }
    let res = null;
    if (name === 'trade') res = A.trade(GRUB_DEALS[i]);
    else if (name === 'rune') res = A.applyRune(id);
    else if (name === 'upgrade') { res = A.upgrade(slot); if (res.ok) hooks.forge?.(); }
    else if (name === 'key') res = A.unlock(who, 'key');
    else if (name === 'pick') res = A.unlock(who, 'pick');
    else if (name === 'loot') { res = A.loot(who); if (res.ok) hooks.chestOpen?.(who.id); }
    if (res) {
      foot = res.msg;
      toast(res.msg);
      if (res.ok) sfx(audio.coin);
    }
    renderShop();
  }

  // ---- Inventaire (I) ----
  function openInv() {
    if (mode === 'inv') { closeAll(); return; }
    closeAll(false);
    mode = 'inv';
    $('inv').classList.add('show');
    renderInv();
  }

  function renderInv() {
    const gear = Object.entries(state.gear).filter(([, id]) => id);
    let h = '<div class="sec">Équipé</div>';
    h += gear.length ? gear.map(([slot, id]) => {
      const it = ITEMS[id];
      const lv = state.lv[id] ?? 1;
      const runeTxt = state.runes[id] ? ` · rune de ${state.runes[id]}` : '';
      return `<div class="row" style="--c:${it.color}"><img class="ico" src="${ICON(id)}" alt="">
        <div class="meta"><b>${SLOT_LABEL[slot]} : ${esc(it.name)}${lv > 1 ? ` +${lv}` : ''}</b><small>${esc(it.desc)}${runeTxt}</small></div>
        <button data-unequip="${slot}">Retirer</button></div>`;
    }).join('') : '<p class="empty-note">Rien d’équipé.</p>';
    const ids = Object.keys(state.inv);
    if (!ids.length) h += '<p class="empty-note">Votre sac est vide.</p>';
    for (const cat of Object.keys(CAT_LABEL)) {
      const list = ids.filter((id) => ITEMS[id].cat === cat);
      if (list.length) h += `<div class="sec">${CAT_LABEL[cat]}</div>` + list.map(invRow).join('');
    }
    $('invList').innerHTML = h;
    $('invList').querySelectorAll('[data-use]').forEach((b) => { b.onclick = () => useOne(b.dataset.use); });
    $('invList').querySelectorAll('[data-equip]').forEach((b) => {
      b.onclick = () => { if (equip(b.dataset.equip)) toast(`${ITEMS[b.dataset.equip].name} équipé.`); };
    });
    $('invList').querySelectorAll('[data-unequip]').forEach((b) => {
      b.onclick = () => { if (unequip(b.dataset.unequip)) toast('Remis dans le sac.'); };
    });
  }

  function invRow(id) {
    const it = ITEMS[id];
    let btn;
    if (it.use) btn = `<button data-use="${id}">Utiliser</button>`;
    else if (it.slot) btn = `<button data-equip="${id}">Équiper</button>`;
    else if (it.throw) btn = '<span class="badge">Réservé au combat</span>';
    else btn = `<span class="badge">${WHERE[it.cat] ?? ''}</span>`;
    return `<div class="row" style="--c:${it.color}"><img class="ico" src="${ICON(id)}" alt="">
      <div class="meta"><b>${esc(it.name)} ×${state.inv[id]}</b><small>${esc(it.desc)}</small></div>${btn}</div>`;
  }

  // Utilise un objet (sac, raccourcis 1–4)
  function useOne(id) {
    const res = A.useItem(id, { nearFire: hooks.nearFire?.() ?? false });
    toast(res.msg);
    if (res.reveal) hooks.reveal?.();
  }

  // ---- Fermeture ----
  function closeAll(hide = true) {
    const wasOpen = mode === 'dialog' || mode === 'shop';
    mode = null;
    who = null;
    tab = null;
    typing = false;
    choicesShown = false;
    for (const id of ['dialog', 'shop', 'inv']) $(id).classList.remove('show');
    if (wasOpen) hooks.unfocus?.();
    if (hide) prompt(promptText);
  }

  function blocking() { return mode !== null; }

  // Touches de l'interface (appelé par main)
  function key(code) {
    if (mode === 'dialog') {
      if (code === 'KeyE' || code === 'Space' || code === 'Enter') { advance(); return true; }
      if (code === 'Escape') { closeAll(); return true; }
      const d = /^Digit([1-9])$/.exec(code);
      if (d && choicesShown && choiceFns[Number(d[1]) - 1]) choiceFns[Number(d[1]) - 1]();
      return true;
    }
    if (mode === 'shop' || mode === 'inv') {
      if (code === 'Escape' || code === 'KeyI') closeAll();
      return true;
    }
    if (code === 'KeyI') { openInv(); return true; }
    if (code === 'Digit1' || code === 'Digit2' || code === 'Digit3' || code === 'Digit4') {
      const id = consumables()[Number(code.slice(-1)) - 1];
      if (id) useOne(id);
      return true;
    }
    return false;
  }

  // Machine à écrire (appelé à chaque image) : un son de plume toutes les trois lettres
  function update(dt) {
    document.body.classList.toggle('modal', mode !== null);   // l'aide du bas de l'écran se cache sous les fenêtres
    if (mode !== 'dialog' || !typing) return;
    const full = $('dt').dataset.full || '';
    const before = Math.floor(typed);
    typed = Math.min(full.length, typed + dt * 45);
    const now = Math.floor(typed);
    if (Math.floor(now / 3) > Math.floor(before / 3)) sfx(audio.quill);
    $('dt').textContent = full.slice(0, now);
    if (typed >= full.length) finishLine();
  }

  $('dialog').addEventListener('click', () => { if (mode === 'dialog') advance(); });
  $('shopClose').addEventListener('click', () => closeAll());

  function saved() { toast('Partie sauvegardée. Vos forces reviennent.'); }

  renderHud();
  return { render, toast, zone, prompt, openDialog, openChest, openInv, closeAll, blocking, key, update, saved, mode: () => mode };
}
