// Zoom à la molette et déplacement à la souris, pour un canvas placé dans un cadre (stage) en position relative.
export function mountViewer(stage, canvas) {
  let s = 1, tx = 0, ty = 0, drag = null;
  canvas.style.position = 'absolute';
  canvas.style.left = '0';
  canvas.style.top = '0';
  canvas.style.transformOrigin = '0 0';
  canvas.style.width = canvas.width + 'px';
  canvas.style.height = canvas.height + 'px';
  canvas.style.maxWidth = 'none';
  canvas.style.userSelect = 'none';
  canvas.draggable = false;

  const apply = () => { canvas.style.transform = `translate(${tx}px, ${ty}px) scale(${s})`; };

  // Recadre la carte entière dans le cadre
  function fit() {
    const cw = stage.clientWidth, ch = stage.clientHeight;
    if (!cw || !ch) return;
    s = Math.min(cw / canvas.width, ch / canvas.height) * 0.98;
    tx = (cw - canvas.width * s) / 2;
    ty = (ch - canvas.height * s) / 2;
    apply();
  }

  // Molette : zoom centré sur le pointeur
  stage.addEventListener('wheel', (e) => {
    e.preventDefault();
    const rect = stage.getBoundingClientRect();
    const mx = e.clientX - rect.left, my = e.clientY - rect.top;
    const ns = Math.min(4, Math.max(0.2, s * Math.exp(-e.deltaY * 0.0015)));
    const f = ns / s;
    tx = mx - (mx - tx) * f;
    ty = my - (my - ty) * f;
    s = ns;
    apply();
  }, { passive: false });

  // Glisser : déplacement de la carte
  stage.addEventListener('pointerdown', (e) => {
    drag = { x: e.clientX, y: e.clientY };
    stage.setPointerCapture?.(e.pointerId);
    stage.classList.add('drag');
  });
  stage.addEventListener('pointermove', (e) => {
    if (!drag) return;
    tx += e.clientX - drag.x;
    ty += e.clientY - drag.y;
    drag = { x: e.clientX, y: e.clientY };
    apply();
  });
  const end = () => { drag = null; stage.classList.remove('drag'); };
  stage.addEventListener('pointerup', end);
  stage.addEventListener('pointercancel', end);

  return { fit };
}
