// Page autonome de la grande carte (atlas.html) : le même dessin que la touche M, avec zoom, déplacement et
// export en PNG.
import { renderAtlas } from './render.js';
import { mountViewer } from './viewer.js';

const stage = document.getElementById('stage');
const status = document.getElementById('status');

setTimeout(() => {
  const t0 = performance.now();
  const canvas = renderAtlas(3600);
  window.__atlasMs = Math.round(performance.now() - t0);   // durée du tracé, pour les contrôles
  status.remove();
  stage.append(canvas);
  const view = mountViewer(stage, canvas);
  view.fit();
  window.addEventListener('resize', () => view.fit());
  document.getElementById('fit').addEventListener('click', () => view.fit());
  document.getElementById('png').addEventListener('click', () => {
    canvas.toBlob((blob) => {
      const a = document.createElement('a');
      a.href = URL.createObjectURL(blob);
      a.download = 'royaume-eternombre-carte.png';
      a.click();
      setTimeout(() => URL.revokeObjectURL(a.href), 1000);
    }, 'image/png');
  });
}, 30);
