// La grande carte du Royaume, ouverte par-dessus le jeu avec la touche M. Elle se trace une seule fois, à la
// première ouverture ; ensuite elle s'affiche tout de suite. Molette et glisser pour la parcourir, M ou Échap pour
// la fermer (la fermeture est gérée par main.js, qui connaît l'état du clavier).
import { renderAtlas } from './render.js';
import { mountViewer } from './viewer.js';

const CSS = `
#atlas { position: fixed; inset: 0; z-index: 60; display: none; align-items: center; justify-content: center; background: rgba(4, 3, 5, .97); }
#atlas.show { display: flex; }
#atlas .frame { width: min(96vw, calc((100vh - 100px) * 1.5)); display: flex; flex-direction: column; gap: 8px; }
#atlas .stage { position: relative; box-sizing: border-box; width: 100%; aspect-ratio: 3 / 2; overflow: hidden; background: #0a0908; border: 2px solid #6e5428; box-shadow: 0 0 0 1px #000, 0 20px 80px #000; cursor: grab; user-select: none; }
#atlas .stage.drag { cursor: grabbing; }
#atlas .wait { position: absolute; inset: 0; display: flex; align-items: center; justify-content: center; font: italic 22px Georgia, "Times New Roman", serif; color: #d8b56a; }
#atlas .toolbar { display: flex; align-items: center; gap: 12px; flex-wrap: wrap; height: 36px; color: #c9b58a; font: 14px Georgia, "Times New Roman", serif; }
#atlas .toolbar .title { font-size: 17px; color: #d8b56a; margin-right: auto; }
#atlas .toolbar .keys { opacity: .7; }
`;

const HTML = `
<div class="frame">
  <div class="stage"><div class="wait">Le cartographe trace la carte…</div></div>
  <div class="toolbar">
    <span class="title">Carte du Royaume d’Éternombre</span>
    <span class="keys">Molette : zoom · glisser : déplacer · M ou Échap : fermer</span>
    <button type="button" data-fit>Recentrer</button>
    <button type="button" data-close>Fermer</button>
  </div>
</div>`;

// onOpen : appelé à chaque ouverture (main.js y relâche les touches de déplacement)
export function initAtlas({ onOpen } = {}) {
  const style = document.createElement('style');
  style.textContent = CSS;
  document.head.append(style);
  const root = document.createElement('div');
  root.id = 'atlas';
  root.innerHTML = HTML;
  document.body.append(root);
  const stage = root.querySelector('.stage');
  let open = false, view = null, pending = false;

  function show() {
    if (open) return;
    open = true;
    root.classList.add('show');
    onOpen?.();
    if (view) { view.fit(); return; }
    if (pending) return;
    pending = true;
    // Laisse le temps d'afficher le cadre avant le calcul (long la première fois)
    setTimeout(() => {
      pending = false;
      try {
        const canvas = renderAtlas(3000);
        stage.querySelector('.wait')?.remove();
        stage.append(canvas);
        view = mountViewer(stage, canvas);
        view.fit();
      } catch (err) {
        console.error(err);
        const wait = stage.querySelector('.wait');
        if (wait) wait.textContent = 'La carte n’a pas pu être tracée.';
      }
    }, 30);
  }
  function close() {
    if (!open) return;
    open = false;
    root.classList.remove('show');
  }

  root.querySelector('[data-close]').addEventListener('click', close);
  root.querySelector('[data-fit]').addEventListener('click', () => view?.fit());
  window.addEventListener('resize', () => { if (open) view?.fit(); });
  return { isOpen: () => open, open: show, close, toggle: () => (open ? close() : show()) };
}
