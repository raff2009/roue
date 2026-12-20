// Icônes des objets, dessinées sur canevas (aucun fichier image). Une fonction par forme, couleur de l'objet en remplissage.
const cache = new Map();

const fillStroke = (g, color) => { g.fillStyle = color; g.fill(); g.stroke(); };
const shade = (g) => { g.fillStyle = 'rgba(255,255,255,.35)'; };
const poly = (g, pts, color) => {
  g.beginPath();
  pts.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y)));
  g.closePath(); fillStroke(g, color);
};

const DRAW = {
  flask(g, c) {
    g.beginPath(); g.rect(27, 6, 10, 14); g.fillStyle = '#6a4a2a'; g.fill(); g.stroke();
    g.beginPath(); g.arc(32, 42, 17, 0, Math.PI * 2); fillStroke(g, c);
    shade(g); g.beginPath(); g.arc(27, 38, 4, 0, Math.PI * 2); g.fill();
  },
  bread(g, c) {
    g.beginPath(); g.ellipse(32, 38, 24, 14, 0, 0, Math.PI * 2); fillStroke(g, c);
    g.strokeStyle = 'rgba(40,20,5,.6)'; g.beginPath(); g.moveTo(18, 34); g.quadraticCurveTo(32, 26, 46, 34); g.stroke(); g.strokeStyle = '#120c06';
  },
  bowl(g, c) {
    g.beginPath(); g.arc(32, 28, 24, 0, Math.PI); g.closePath(); fillStroke(g, c);
    g.fillStyle = '#e8d8a0'; g.beginPath(); g.ellipse(32, 28, 24, 5, 0, 0, Math.PI * 2); g.fill(); g.stroke();
  },
  skewer(g, c) {
    g.beginPath(); g.moveTo(10, 54); g.lineTo(54, 10); g.strokeStyle = '#8a6a3a'; g.lineWidth = 3; g.stroke();
    g.strokeStyle = '#120c06'; g.lineWidth = 3;
    for (const [x, y] of [[22, 42], [32, 32], [42, 22]]) { g.beginPath(); g.arc(x, y, 7, 0, Math.PI * 2); fillStroke(g, c); }
  },
  sausage(g, c) {
    g.save(); g.translate(32, 32); g.rotate(-0.6);
    g.beginPath(); g.ellipse(0, 0, 24, 9, 0, 0, Math.PI * 2); fillStroke(g, c); g.restore();
  },
  rib(g, c) {
    for (const x of [18, 32, 46]) { g.beginPath(); g.moveTo(x, 12); g.quadraticCurveTo(x + 8, 34, x, 54); g.lineWidth = 7; g.strokeStyle = c; g.stroke(); }
    g.lineWidth = 3; g.strokeStyle = '#120c06';
    g.beginPath(); g.arc(18, 12, 4, 0, 7); g.fillStyle = '#e8e0c8'; g.fill(); g.stroke();
  },
  ham(g, c) {
    g.beginPath(); g.ellipse(30, 34, 22, 16, -0.2, 0, Math.PI * 2); fillStroke(g, c);
    g.beginPath(); g.arc(52, 16, 7, 0, 7); g.fillStyle = '#e8e0c8'; g.fill(); g.stroke();
  },
  leg(g, c) {
    g.beginPath(); g.ellipse(28, 38, 17, 20, 0.5, 0, Math.PI * 2); fillStroke(g, c);
    g.beginPath(); g.moveTo(40, 26); g.lineTo(50, 16); g.lineWidth = 6; g.strokeStyle = '#e8e0c8'; g.stroke();
    g.lineWidth = 3; g.strokeStyle = '#120c06'; g.beginPath(); g.arc(52, 14, 6, 0, 7); g.fillStyle = '#e8e0c8'; g.fill(); g.stroke();
  },
  meat(g, c) {
    g.beginPath(); g.ellipse(32, 34, 22, 15, 0.2, 0, Math.PI * 2); fillStroke(g, c);
    g.strokeStyle = 'rgba(255,220,200,.5)'; g.beginPath(); g.arc(28, 30, 6, 0, 3); g.stroke(); g.strokeStyle = '#120c06';
  },
  mug(g, c) {
    g.beginPath(); g.moveTo(14, 18); g.lineTo(42, 18); g.lineTo(42, 56); g.lineTo(14, 56); g.closePath(); fillStroke(g, c);
    g.beginPath(); g.arc(44, 36, 9, -1.5, 1.5); g.lineWidth = 5; g.stroke(); g.lineWidth = 3;
    g.fillStyle = '#f2ead0'; g.beginPath(); g.rect(14, 12, 28, 8); g.fill(); g.stroke();
  },
  bottle(g, c) {
    poly(g, [[27, 6], [37, 6], [37, 22], [44, 34], [44, 56], [20, 56], [20, 34], [27, 22]], c);
    g.fillStyle = '#e8d8a0'; g.fillRect(24, 32, 16, 8);
  },
  sword(g, c) {
    poly(g, [[30, 4], [34, 4], [36, 40], [28, 40]], c);
    g.fillStyle = '#6a5a3a'; g.fillRect(18, 40, 28, 5); g.strokeRect(18, 40, 28, 5);
    g.fillStyle = '#4a2a18'; g.fillRect(29, 45, 6, 14); g.strokeRect(29, 45, 6, 14);
  },
  axe(g, c) {
    g.fillStyle = '#6a4a22'; g.fillRect(29, 14, 6, 46); g.strokeRect(29, 14, 6, 46);
    poly(g, [[30, 10], [48, 16], [48, 34], [30, 30]], c);
  },
  mace(g, c) {
    g.fillStyle = '#6a4a22'; g.fillRect(29, 26, 6, 32); g.strokeRect(29, 26, 6, 32);
    g.beginPath(); g.arc(32, 18, 13, 0, 7); fillStroke(g, c);
    g.fillStyle = 'rgba(0,0,0,.35)'; for (const [x, y] of [[26, 14], [36, 14], [32, 24]]) g.fillRect(x, y, 3, 3);
  },
  dagger(g, c) {
    poly(g, [[30, 6], [34, 6], [35, 36], [29, 36]], c);
    g.fillStyle = '#6a5a3a'; g.fillRect(22, 36, 20, 4); g.strokeRect(22, 36, 20, 4);
    g.fillStyle = '#4a2a18'; g.fillRect(29, 40, 6, 16); g.strokeRect(29, 40, 6, 16);
  },
  spear(g, c) {
    g.fillStyle = '#7a5a2a'; g.fillRect(30, 14, 4, 46); g.strokeRect(30, 14, 4, 46);
    poly(g, [[32, 2], [40, 16], [24, 16]], c);
  },
  shield(g, c) {
    poly(g, [[14, 12], [50, 12], [50, 32], [32, 58], [14, 32]], c);
    g.beginPath(); g.arc(32, 30, 6, 0, 7); g.fillStyle = '#c9a85a'; g.fill(); g.stroke();
  },
  ingot(g, c) {
    poly(g, [[12, 36], [20, 22], [44, 22], [52, 36], [44, 48], [20, 48]], c);
    g.fillStyle = 'rgba(255,255,255,.3)'; g.fillRect(24, 28, 16, 4);
  },
  stone(g, c) {
    g.beginPath(); g.ellipse(32, 34, 22, 17, 0.1, 0, Math.PI * 2); fillStroke(g, c);
    g.strokeStyle = 'rgba(0,0,0,.4)'; g.beginPath(); g.moveTo(20, 40); g.lineTo(34, 30); g.lineTo(44, 36); g.stroke(); g.strokeStyle = '#120c06';
  },
  armor(g, c) {
    poly(g, [[18, 12], [26, 8], [38, 8], [46, 12], [52, 26], [44, 30], [44, 56], [20, 56], [20, 30], [12, 26]], c);
    g.fillStyle = '#c9a85a'; g.fillRect(28, 10, 8, 6);
  },
  mail(g, c) {
    g.strokeStyle = c; g.lineWidth = 4;
    for (let y = 14; y < 56; y += 12) for (let x = 16 + ((y / 12) % 2 ? 6 : 0); x < 52; x += 12) { g.beginPath(); g.arc(x, y, 5, 0, 7); g.stroke(); }
    g.strokeStyle = '#120c06'; g.lineWidth = 3;
  },
  plate(g, c) {
    g.beginPath(); g.moveTo(16, 14); g.quadraticCurveTo(32, 4, 48, 14); g.lineTo(50, 40); g.quadraticCurveTo(32, 60, 14, 40); g.closePath(); fillStroke(g, c);
    g.strokeStyle = 'rgba(0,0,0,.35)'; g.beginPath(); g.moveTo(32, 10); g.lineTo(32, 52); g.stroke(); g.strokeStyle = '#120c06';
  },
  cape(g, c) {
    poly(g, [[20, 10], [44, 10], [50, 56], [40, 50], [32, 58], [24, 50], [14, 56]], c);
    g.fillStyle = '#c9a85a'; g.beginPath(); g.arc(32, 12, 4, 0, 7); g.fill(); g.stroke();
  },
  boots(g, c) {
    poly(g, [[20, 8], [34, 8], [34, 38], [54, 46], [54, 56], [16, 56], [16, 30], [20, 30]], c);
    g.fillStyle = '#2a1a10'; g.fillRect(16, 50, 38, 6);
  },
  bow(g, c) {
    g.beginPath(); g.arc(40, 32, 26, 2.2, 4.1); g.lineWidth = 5; g.strokeStyle = c; g.stroke(); g.lineWidth = 3; g.strokeStyle = '#120c06';
    g.beginPath(); g.moveTo(40 + 26 * Math.cos(2.2), 32 + 26 * Math.sin(2.2)); g.lineTo(40 + 26 * Math.cos(4.1), 32 + 26 * Math.sin(4.1)); g.stroke();
  },
  quiver(g, c) {
    g.save(); g.translate(32, 36); g.rotate(0.25);
    g.fillStyle = c; g.beginPath(); g.rect(-11, -16, 22, 40); g.fill(); g.stroke(); g.restore();
    g.strokeStyle = '#8a7450'; g.lineWidth = 3;
    for (const x of [24, 30, 36]) { g.beginPath(); g.moveTo(x, 14); g.lineTo(x + 4, 4); g.stroke(); }
    g.strokeStyle = '#120c06';
  },
  arrow(g, c) {
    g.strokeStyle = c; g.lineWidth = 4; g.beginPath(); g.moveTo(10, 54); g.lineTo(46, 18); g.stroke();
    g.strokeStyle = '#120c06'; g.lineWidth = 3;
    poly(g, [[46, 12], [54, 10], [52, 18], [46, 20]], '#b8b8c0');
    g.beginPath(); g.moveTo(10, 54); g.lineTo(6, 54); g.lineTo(12, 48); g.stroke();
  },
  rune(g, c) {
    g.save(); g.translate(32, 32); g.rotate(Math.PI / 4);
    g.fillStyle = c; g.fillRect(-18, -18, 36, 36); g.strokeRect(-18, -18, 36, 36); g.restore();
    g.strokeStyle = '#120c06'; g.lineWidth = 4; g.beginPath(); g.moveTo(32, 18); g.lineTo(32, 46); g.moveTo(24, 26); g.lineTo(32, 34); g.lineTo(40, 26); g.stroke(); g.lineWidth = 3;
  },
  map(g, c) {
    g.fillStyle = c; g.beginPath(); g.rect(10, 12, 44, 40); g.fill(); g.stroke();
    g.strokeStyle = '#7a1c1c'; g.lineWidth = 3; g.beginPath(); g.moveTo(32, 24); g.lineTo(32, 40); g.moveTo(26, 30); g.lineTo(38, 30); g.stroke(); g.strokeStyle = '#120c06';
  },
  key(g, c) {
    g.beginPath(); g.arc(22, 32, 11, 0, 7); fillStroke(g, c);
    g.fillStyle = c; g.fillRect(32, 28, 22, 8); g.strokeRect(32, 28, 22, 8);
    g.fillRect(46, 36, 4, 8); g.strokeRect(46, 36, 4, 8);
  },
  pick(g, c) {
    g.fillStyle = '#6a4a22'; g.fillRect(28, 10, 6, 46); g.strokeRect(28, 10, 6, 46);
    g.strokeStyle = c; g.lineWidth = 5; g.beginPath(); g.arc(44, 14, 10, Math.PI, Math.PI * 1.9); g.stroke(); g.strokeStyle = '#120c06'; g.lineWidth = 3;
  },
  bomb(g, c) {
    g.beginPath(); g.arc(30, 36, 18, 0, 7); fillStroke(g, c);
    g.beginPath(); g.moveTo(38, 22); g.quadraticCurveTo(46, 8, 54, 12); g.lineWidth = 3; g.strokeStyle = '#8a6a3a'; g.stroke(); g.strokeStyle = '#120c06';
    g.fillStyle = '#ffb040'; g.beginPath(); g.arc(54, 12, 4, 0, 7); g.fill();
  },
  amulet(g, c) {
    g.beginPath(); g.arc(32, 22, 18, 0.2, Math.PI - 0.2); g.strokeStyle = '#c9a85a'; g.lineWidth = 3; g.stroke(); g.strokeStyle = '#120c06';
    poly(g, [[32, 26], [42, 38], [32, 56], [22, 38]], c);
  },
  gem(g, c) {
    poly(g, [[22, 14], [42, 14], [52, 28], [32, 54], [12, 28]], c);
    g.strokeStyle = 'rgba(255,255,255,.5)'; g.beginPath(); g.moveTo(12, 28); g.lineTo(52, 28); g.moveTo(32, 14); g.lineTo(32, 54); g.stroke(); g.strokeStyle = '#120c06';
  },
  ring(g, c) {
    g.beginPath(); g.arc(32, 34, 16, 0, 7); g.lineWidth = 7; g.strokeStyle = c; g.stroke(); g.lineWidth = 3; g.strokeStyle = '#120c06';
    g.fillStyle = '#e8f0ff'; g.beginPath(); g.arc(32, 16, 6, 0, 7); g.fill(); g.stroke();
  },
  crown(g, c) {
    poly(g, [[12, 46], [10, 18], [24, 32], [32, 12], [40, 32], [54, 18], [52, 46]], c);
    g.fillStyle = '#7a1c1c'; g.beginPath(); g.arc(32, 36, 4, 0, 7); g.fill(); g.stroke();
  },
  fang(g, c) {
    g.beginPath(); g.moveTo(18, 12); g.quadraticCurveTo(50, 22, 36, 54); g.quadraticCurveTo(28, 30, 18, 12); g.closePath(); fillStroke(g, c);
  },
  skin(g, c) {
    g.beginPath(); g.rect(12, 14, 40, 36); g.fill(); g.stroke();
    g.fillStyle = c; g.beginPath(); g.moveTo(10, 14); g.quadraticCurveTo(32, 6, 54, 14); g.lineTo(54, 50); g.quadraticCurveTo(32, 58, 10, 50); g.closePath(); fillStroke(g, c);
    g.strokeStyle = 'rgba(0,0,0,.35)'; for (let x = 18; x < 52; x += 10) { g.beginPath(); g.moveTo(x, 18); g.lineTo(x - 4, 48); g.stroke(); } g.strokeStyle = '#120c06';
  },
  bone(g, c) {
    g.fillStyle = c; g.fillRect(20, 28, 24, 8); g.strokeRect(20, 28, 24, 8);
    for (const [x, y] of [[18, 26], [18, 38], [46, 26], [46, 38]]) { g.beginPath(); g.arc(x, y, 6, 0, 7); fillStroke(g, c); }
  },
  seal(g, c) {
    g.beginPath(); g.arc(32, 30, 20, 0, 7); fillStroke(g, c);
    g.strokeStyle = 'rgba(40,20,5,.7)'; g.lineWidth = 2; g.beginPath(); g.moveTo(20, 30); g.quadraticCurveTo(26, 22, 32, 30); g.quadraticCurveTo(38, 38, 44, 30); g.stroke(); g.strokeStyle = '#120c06'; g.lineWidth = 3;
    g.fillStyle = '#7a1c1c'; g.beginPath(); g.arc(32, 54, 6, 0, 7); g.fill(); g.stroke();
  },
  horn(g, c) {
    g.beginPath(); g.moveTo(14, 50); g.quadraticCurveTo(14, 14, 50, 12); g.quadraticCurveTo(30, 20, 26, 50); g.closePath(); fillStroke(g, c);
  },
};

// Icône 64 × 64 sous forme d'URL de données (mise en cache)
export function iconURL(name, color = '#c9a85a') {
  const key = name + color;
  if (cache.has(key)) return cache.get(key);
  const c = document.createElement('canvas');
  c.width = 64; c.height = 64;
  const g = c.getContext('2d');
  g.lineWidth = 3; g.strokeStyle = '#120c06'; g.lineJoin = 'round';
  (DRAW[name] ?? DRAW.gem)(g, color);
  const url = c.toDataURL();
  cache.set(key, url);
  return url;
}
