// Bulles de parole : parchemin à queue, texte en serif, dessiné sur un canevas puis posé en sprite.
// setSpeech() redessine une bulle existante (une seule bulle par table, texte changé à chaque fois).
import * as THREE from 'three';

const W = 512;
const FONT = '26px Georgia, "Times New Roman", serif';

function drawSpeech(text) {
  const c = document.createElement('canvas');
  const g = c.getContext('2d');
  g.font = FONT;
  const words = text.split(' ');
  const lines = [];
  let cur = '';
  for (const w of words) {
    const test = cur ? cur + ' ' + w : w;
    if (g.measureText(test).width > W - 60 && cur) { lines.push(cur); cur = w; } else cur = test;
  }
  if (cur) lines.push(cur);
  const H = 36 + lines.length * 34 + 28;
  c.width = W; c.height = H;
  const r = 26;
  g.fillStyle = '#f0e2b8';
  g.strokeStyle = '#3a2716';
  g.lineWidth = 6;
  g.beginPath();
  g.moveTo(r, 4); g.lineTo(W - r, 4); g.quadraticCurveTo(W - 4, 4, W - 4, r);
  g.lineTo(W - 4, H - 36 - r); g.quadraticCurveTo(W - 4, H - 36, W - r, H - 36);
  g.lineTo(W / 2 + 14, H - 36); g.lineTo(W / 2, H - 4); g.lineTo(W / 2 - 14, H - 36);
  g.lineTo(r, H - 36); g.quadraticCurveTo(4, H - 36, 4, H - 36 - r);
  g.lineTo(4, r); g.quadraticCurveTo(4, 4, r, 4);
  g.closePath(); g.fill(); g.stroke();
  g.fillStyle = '#2a1a0e';
  g.font = FONT;
  g.textBaseline = 'middle';
  lines.forEach((l, i) => g.fillText(l, 30, 30 + i * 34 + 14));
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  return { tex, H };
}

// Crée une bulle (sprite masqué par défaut)
export function speechSprite(text, worldW = 1.9) {
  const { tex, H } = drawSpeech(text);
  const mat = new THREE.SpriteMaterial({ map: tex, transparent: true, depthWrite: false });
  const sp = new THREE.Sprite(mat);
  sp.scale.set(worldW, worldW * H / W, 1);
  sp.visible = false;
  sp.renderOrder = 5;
  sp.userData.worldW = worldW;
  return sp;
}

// Change le texte d'une bulle existante (libère l'ancienne texture)
export function setSpeech(sp, text) {
  const { tex, H } = drawSpeech(text);
  sp.material.map?.dispose();
  sp.material.map = tex;
  sp.material.needsUpdate = true;
  const w = sp.userData.worldW ?? 1.9;
  sp.scale.set(w, w * H / W, 1);
}
