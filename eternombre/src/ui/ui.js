// Interface : ATH (or, vie, endurance, raccourcis), dialogues avec machine à écrire, boutique, inventaire, messages.
import { ITEMS, SHOPS } from '../game/data.js';
import { state, onChange, addItem, removeItem, spend, consumables, heal, addBuff } from '../game/state.js';

const $ = (id) => document.getElementById(id);
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

export function createUI({ onSave } = {}) {
  let mode = null;           // null | 'dialog' | 'shop' | 'inv'
  let npc = null;
  let lines = [], li = 0, typed = 0, typing = false, choicesShown = false;
  let promptText = '';

  // ---- Affichage général ----
  function render(s = state) {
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
      return `<div class="slot" data-id="${id}" style="--c:${ITEMS[id].color}"><kbd>${i + 1}</kbd><span>${esc(ITEMS[id].name)}</span><b>${s.inv[id]}</b></div>`;
    }).join('');
    if (mode === 'inv') renderInv();
    if (mode === 'shop') renderShopGold();
  }
  onChange(render);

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
    npc = target;
    mode = 'dialog';
    lines = target.lines.slice();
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
    typed = (($('dt').dataset.full) || '').length;
    $('dt').textContent = $('dt').dataset.full;
    if (li < lines.length - 1) {
      $('dhint').textContent = 'E / clic pour continuer';
    } else {
      showChoices();
    }
  }

  function showChoices() {
    choicesShown = true;
    $('dhint').textContent = '';
    const btns = [];
    if (npc.shop) btns.push(['Voir la marchandise', () => openShop(npc.shop)]);
    btns.push(['Partir', () => closeAll()]);
    $('dc').innerHTML = btns.map(([label], i) => `<button data-i="${i}">${esc(label)}</button>`).join('');
    [...$('dc').querySelectorAll('button')].forEach((b, i) => { b.onclick = (e) => { e.stopPropagation(); btns[i][1](); }; });
  }

  function advance() {
    if (mode !== 'dialog') return;
    if (typing) { finishLine(); return; }
    if (choicesShown) return;
    if (li < lines.length - 1) { li++; startLine(); }
  }

  // ---- Boutique ----
  function openShop(shopId) {
    typing = false;
    $('dialog').classList.remove('show');
    $('inv').classList.remove('show');
    mode = 'shop';
    $('shopTitle').textContent = `Boutique de ${npc?.name ?? 'marchand'}`;
    $('shop').classList.add('show');
    const ids = SHOPS[shopId] ?? [];
    $('shopList').innerHTML = ids.map((id) => {
      const it = ITEMS[id];
      return `<div class="item" style="--c:${it.color}">
        <i></i><div class="meta"><b>${esc(it.name)}</b><small>${esc(it.desc)}</small></div>
        <span class="price">${it.price} or</span>
        <button data-buy="${id}">Acheter</button></div>`;
    }).join('');
    [...$('shopList').querySelectorAll('[data-buy]')].forEach((b) => {
      b.onclick = () => buy(b.dataset.buy);
    });
    renderShopGold();
  }
  function renderShopGold() { $('shopGold').textContent = `${state.gold} or`; }
  function buy(id) {
    const it = ITEMS[id];
    if (!spend(it.price)) { toast('Pas assez d’or.'); return; }
    addItem(id, 1);
    toast(`${it.name} achetée`);
  }

  // ---- Inventaire ----
  function openInv() {
    if (mode === 'inv') { closeAll(); return; }
    closeAll(false);
    mode = 'inv';
    $('inv').classList.add('show');
    renderInv();
  }
  function renderInv() {
    const ids = Object.keys(state.inv);
    if (!ids.length) { $('invList').innerHTML = '<p class="empty-note">Votre sac est vide.</p>'; return; }
    $('invList').innerHTML = ids.map((id) => {
      const it = ITEMS[id];
      const usable = it.cat === 'potion' || it.cat === 'food';
      return `<div class="item" style="--c:${it.color}"><i></i>
        <div class="meta"><b>${esc(it.name)} ×${state.inv[id]}</b><small>${esc(it.desc)}</small></div>
        ${usable ? `<button data-use="${id}">Utiliser</button>` : ''}</div>`;
    }).join('');
    [...$('invList').querySelectorAll('[data-use]')].forEach((b) => { b.onclick = () => useItem(b.dataset.use); });
  }

  function useItem(id) {
    const it = ITEMS[id];
    if (!it || !removeItem(id, 1)) return;
    switch (id) {
      case 'potion_heal': heal(state.maxHp * 0.5); break;
      case 'potion_force': addBuff('force', 'Force', 60); break;
      case 'potion_invis': addBuff('invis', 'Invisible', 30); break;
      case 'potion_speed': addBuff('speed', 'Vitesse', 45); break;
      case 'potion_night': addBuff('night', 'Vision nocturne', 120); break;
      case 'food_ragout': heal(25); break;
      case 'food_pain': heal(10); break;
      case 'food_champi': heal(15); addBuff('vigor', 'Vigueur', 60); break;
      case 'food_hydromel': state.end = Math.min(state.maxEnd, state.end + 40); break;
      default: break;
    }
    toast(`${it.name} utilisée`);
  }

  // ---- Fermeture ----
  function closeAll(hide = true) {
    mode = null;
    npc = null;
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
      const cons = consumables();
      const id = cons[Number(code.slice(-1)) - 1];
      if (id) useItem(id);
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

  // Clic dans la boîte de dialogue : avance ou termine la ligne
  $('dialog').addEventListener('click', () => { if (mode === 'dialog') advance(); });
  $('shopClose').addEventListener('click', () => closeAll());

  // Sauvegarde (point de l'arbre à runes, appelé par main)
  function saved() { toast('Partie sauvegardée. Vos forces reviennent.'); }

  render();
  return { render, toast, zone, prompt, openDialog, openInv, openShop, closeAll, blocking, key, update, saved, mode: () => mode, onSave };
}
