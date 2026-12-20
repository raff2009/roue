// Interface : barre de vie, dialogues sur parchemin, boutiques et revente, amélioration, runes, coffres et sac.
import { ITEMS, SHOPS, GRUB_DEALS, RUMOURS } from '../game/data.js';
import { state, onChange, count, consumables, equip, unequip, hasBuff, upgradeCost } from '../game/state.js';
import * as A from '../game/actions.js';
import { iconURL } from './icons.js';

const $ = (id) => document.getElementById(id);
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const ICON = (id) => iconURL(ITEMS[id].icon, ITEMS[id].color);
const CAT_LABEL = {
  potion: 'Potions', food: 'Nourriture & boissons', weapon: 'Armes & boucliers', armor: 'Armures',
  bow: 'Arcs & carquois', ammo: 'Flèches', rune: 'Runes', rare: 'Objets rares', loot: 'Trésors', material: 'Matériaux',
};
const WHERE = { ammo: 'Réservé au combat', rune: 'Chez Orvel', loot: 'Chez Grubnik', material: 'Chez Brakkar', rare: 'Pour un coffre' };
const SLOT_LABEL = { melee: 'Arme', off: 'Bouclier', ranged: 'Arc', quiver: 'Carquois', body: 'Armure', cape: 'Cape', boots: 'Bottes', amulet: 'Amulette' };

// hooks : forge() après une amélioration, chestOpen(id), nearFire() -> bool, reveal() après la carte
export function createUI({ hooks = {} } = {}) {
  let mode = null;          // null | 'dialog' | 'shop' | 'inv'
  let who = null;           // PNJ ou coffre courant
  let tab = null;           // onglet de la boutique (buy, sell, runes, upgrade, chest)
  let lines = [], li = 0, typed = 0, typing = false, choicesShown = false;
  let promptText = '';
  let talkN = 0, rumour = '';
  let foot = '';            // message sous la liste
  const qty = {};           // quantité choisie par ligne
  const nego = {};         // négociation de la visite : id -> multiplicateur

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
    const cons = consumables().slice(0, 4);
    $('quick').innerHTML = [0, 1, 2, 3].map((i) => {
      const id = cons[i];
      if (!id) return `<div class="slot empty"><kbd>${i + 1}</kbd></div>`;
      return `<div class="slot" style="--c:${ITEMS[id].color}"><kbd>${i + 1}</kbd><span>${esc(ITEMS[id].name)}</span><b>${s.inv[id]}</b></div>`;
    }).join('');
  }
  // Les listes ouvertes suivent l'état (achat, vente, sac) ; le reste se rafraîchit à intervalles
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
    if (text === promptText) return;
    promptText = text;
    const el = $('prompt');
    el.textContent = text;
    el.classList.toggle('show', !!text && mode === null);
  }

  // ---- Dialogue ----
  function openDialog(target) {
    closeAll(false);
    who = target;
    mode = 'dialog';
    talkN = 0;
    rumour = RUMOURS[Math.floor(Math.random() * RUMOURS.length)];
    lines = [target.hail ?? target.lines?.[0] ?? '…'];
    li = 0;
    $('dn').textContent = target.name;
    $('dtitle').textContent = target.title ?? '';
    $('dialog').classList.add('show');
    $('prompt').classList.remove('show');
    startLine();
  }

  function startLine() {
    typed = 0; typing = true; choicesShown = false;
    $('dc').innerHTML = '';
    $('dhint').textContent = 'E / clic pour continuer';
    $('dt').textContent = '';
    $('dt').dataset.full = lines[li];
  }

  function finishLine() {
    typing = false;
    $('dt').textContent = $('dt').dataset.full || '';
    if (li < lines.length - 1) $('dhint').textContent = 'E / clic pour continuer';
    else showChoices();
  }

  // Choix selon les services du PNJ : acheter, vendre/échanger, améliorer, runes, parler, partir
  function showChoices() {
    choicesShown = true;
    $('dhint').textContent = '';
    const s = who.services ?? [];
    const btns = [];
    if (s.includes('shop')) btns.push(['Acheter', () => openShop('buy')]);
    if (s.includes('sell') || s.includes('shop')) btns.push(['Vendre / Échanger', () => openShop('sell')]);
    if (s.includes('upgrade')) btns.push(['Améliorer mon arme', () => openShop('upgrade')]);
    if (s.includes('runes')) btns.push(['Appliquer une rune', () => openShop('runes')]);
    if (s.includes('talk')) btns.push(['Parler', () => talk()]);
    btns.push(['Partir', () => closeAll()]);
    $('dc').innerHTML = btns.map(([label], i) => `<button data-i="${i}">${esc(label)}</button>`).join('');
    [...$('dc').querySelectorAll('button')].forEach((b, i) => { b.onclick = (e) => { e.stopPropagation(); btns[i][1](); }; });
  }

  // « Parler » : une réplique du caractère, puis une rumeur à chaque deuxième fois
  function talk() {
    const L = who.lines ?? [];
    const seq = talkN % 2 === 1 && rumour ? [`« ${rumour} »`] : [L[(talkN >> 1) % Math.max(1, L.length)] ?? '…'];
    talkN++;
    lines = seq;
    li = 0;
    startLine();
  }

  function advance() {
    if (mode !== 'dialog') return;
    if (typing) { finishLine(); return; }
    if (choicesShown) return;
    if (li < lines.length - 1) { li++; startLine(); }
  }

  // ---- Boutiques, revente, amélioration, runes, coffres ----
  function tabsFor(m) {
    const s = m.services ?? [];
    const t = [];
    if (s.includes('shop')) t.push(['buy', 'Acheter']);
    if (s.includes('sell') || s.includes('shop')) t.push(['sell', s.includes('sell') ? 'Vendre / Échanger' : 'Revendre']);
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
    foot = '';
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
    $('shopFoot').textContent = foot;
    $('shopGold').textContent = `Or : ${state.gold}`;
    if (tab === 'chest') {
      $('shopTitle').textContent = who.hidden ? 'Coffre caché' : 'Coffre';
      $('shopTabs').innerHTML = '';
      $('shopList').innerHTML = chestHTML();
      bind();
      return;
    }
    const tabs = tabsFor(who);
    if (!tabs.some(([k]) => k === tab)) tab = tabs[0]?.[0] ?? null;
    $('shopTitle').textContent = `${who.name} · ${who.sign?.[0] ?? ''}`;
    $('shopTabs').innerHTML = tabs.map(([k, label]) => `<button class="tab ${k === tab ? 'on' : ''}" data-tab="${k}">${esc(label)}</button>`).join('');
    $('shopList').innerHTML = tabHTML();
    bind();
  }

  function tabHTML() {
    if (tab === 'buy') {
      return (SHOPS[who.shop] ?? []).map((id) => {
        const q = qty[`buy:${id}`] ?? 1;
        const total = ITEMS[id].price * q;
        return rowHTML(id, { price: `${total} or`, act: 'buy', label: `Acheter ×${q}`, disabled: state.gold < total, withQty: true });
      }).join('') || '<p class="empty-note">Rien en vente pour le moment.</p>';
    }
    if (tab === 'sell') {
      let h = '';
      if (who.id === 'grubnik') {
        const loot = Object.keys(state.inv).filter((id) => ITEMS[id].cat === 'loot');
        h += '<div class="sec">Il achète</div>';
        h += loot.map((id) => {
          const q = qty[`sell:${id}`] ?? 1;
          const unit = unitSell(id);
          const second = nego[id] === undefined
            ? `<button class="act" data-act="nego" data-id="${id}">Négocier</button>`
            : '<span class="badge">Négocié</span>';
          return rowHTML(id, { price: `${unit * q} or`, act: 'sell', label: `Vendre ×${q}`, withQty: true, extra: second });
        }).join('') || '<p class="empty-note">Vous n’avez rien à me vendre. Dommage.</p>';
        h += '<div class="sec">Échanges</div>';
        h += GRUB_DEALS.map((d, i) => {
          const ok = Object.entries(d.give).every(([id, n]) => count(id) >= n);
          return `<div class="row"><div class="meta"><b>${esc(d.label)}</b><small>Il vous donne ce qu’il a dans son coffre, pas un centime de plus.</small></div>
            <button class="act" data-act="trade" data-i="${i}" ${ok ? '' : 'disabled'}>Échanger</button></div>`;
        }).join('');
        return h;
      }
      const mine = Object.keys(state.inv).filter((id) => (SHOPS[who.shop] ?? []).includes(id));
      return mine.map((id) => {
        const q = qty[`sell:${id}`] ?? 1;
        const unit = unitSell(id);
        return rowHTML(id, { price: `${unit * q} or`, act: 'sell', label: `Revendre ×${q}`, withQty: true });
      }).join('') || '<p class="empty-note">Rien de ce que je vends ne traîne dans votre sac.</p>';
    }
    if (tab === 'runes') {
      const cur = state.gear.melee ? (state.runes[state.gear.melee] ? `Lame actuelle : rune de ${state.runes[state.gear.melee]}.` : 'Lame actuelle : aucune rune.') : 'Aucune arme de mêlée équipée.';
      const owned = Object.keys(state.inv).filter((id) => ITEMS[id].cat === 'rune');
      return `<p class="empty-note">${esc(cur)}</p>` + (owned.map((id) => rowHTML(id, { price: '', act: 'rune', label: 'Appliquer' })).join('')
        || '<p class="empty-note">Achetez une rune d’abord, puis gravez-la.</p>');
    }
    if (tab === 'upgrade') {
      return upgradeRow('melee') + upgradeRow('off');
    }
    return '';
  }

  // Ligne générique : icône, nom, description, possession, quantité, prix, action
  function rowHTML(id, { price = '', act = '', label = '', disabled = false, withQty = false, extra = '' }) {
    const it = ITEMS[id];
    const q = qty[`${tab}:${id}`] ?? 1;
    const owned = count(id);
    return `<div class="row" style="--c:${it.color}">
      <img class="ico" src="${ICON(id)}" alt="">
      <div class="meta"><b>${esc(it.name)}</b><small>${esc(it.desc)}</small>${owned ? `<em>Possédé : ×${owned}</em>` : ''}</div>
      ${withQty ? `<div class="qty"><button data-act="qm" data-id="${id}">−</button><span>${q}</span><button data-act="qp" data-id="${id}">+</button></div>` : ''}
      <span class="price">${price}</span>
      ${act ? `<button class="act" data-act="${act}" data-id="${id}" ${disabled ? 'disabled' : ''}>${label}</button>` : ''}
      ${extra}
    </div>`;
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

  function bind() {
    $('shopTabs').querySelectorAll('[data-tab]').forEach((b) => {
      b.onclick = () => { tab = b.dataset.tab; foot = ''; renderShop(); };
    });
    $('shopList').querySelectorAll('[data-act]').forEach((b) => {
      b.onclick = () => act(b.dataset.act, b.dataset.id, b.dataset.slot, Number(b.dataset.i));
    });
  }

  function act(name, id, slot, i) {
    const key = `${tab}:${id}`;
    if (name === 'qm' || name === 'qp') {
      const max = tab === 'sell' ? Math.max(1, count(id)) : 10;
      qty[key] = Math.min(max, Math.max(1, (qty[key] ?? 1) + (name === 'qp' ? 1 : -1)));
      renderShop();
      return;
    }
    if (name === 'nego') {
      const up = Math.random() < 0.5;
      nego[id] = up ? 1.25 : 0.8;
      foot = up ? 'D’accord, pour votre belle gueule. Ne le répétez pas à ma femme.' : 'Vous me vexez. Je baisse le prix, pour vous punir.';
      renderShop();
      return;
    }
    let res = null;
    if (name === 'buy') res = A.buy(id, qty[key] ?? 1);
    else if (name === 'sell') { res = A.sell(id, qty[key] ?? 1, unitSell(id)); qty[key] = 1; }
    else if (name === 'trade') res = A.trade(GRUB_DEALS[i]);
    else if (name === 'rune') res = A.applyRune(id);
    else if (name === 'upgrade') { res = A.upgrade(slot); if (res.ok) hooks.forge?.(); }
    else if (name === 'key') res = A.unlock(who, 'key');
    else if (name === 'pick') res = A.unlock(who, 'pick');
    else if (name === 'loot') { res = A.loot(who); if (res.ok) hooks.chestOpen?.(who.id); }
    if (res) { foot = res.msg; toast(res.msg); }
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
    mode = null;
    who = null;
    tab = null;
    typing = false;
    for (const id of ['dialog', 'shop', 'inv']) $(id).classList.remove('show');
    if (hide) prompt(promptText);
  }

  function blocking() { return mode !== null; }

  // Touches de l'interface (appelé par main)
  function key(code) {
    if (mode === 'dialog') {
      if (code === 'KeyE' || code === 'Space' || code === 'Enter') { advance(); return true; }
      if (code === 'Escape') { closeAll(); return true; }
      return true;
    }
    if (mode === 'shop' || mode === 'inv') {
      if (code === 'Escape' || code === 'KeyI') { closeAll(); return true; }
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

  // Machine à écrire (appelé à chaque image)
  function update(dt) {
    if (mode === 'dialog' && typing) {
      const full = $('dt').dataset.full || '';
      typed = Math.min(full.length, typed + dt * 45);
      $('dt').textContent = full.slice(0, Math.floor(typed));
      if (typed >= full.length) finishLine();
    }
  }

  $('dialog').addEventListener('click', () => { if (mode === 'dialog') advance(); });
  $('shopClose').addEventListener('click', () => closeAll());

  function saved() { toast('Partie sauvegardée. Vos forces reviennent.'); }

  renderHud();
  return { render, toast, zone, prompt, openDialog, openChest, openInv, closeAll, blocking, key, update, saved, mode: () => mode };
}
