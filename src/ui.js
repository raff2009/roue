// Interface : chargement, nom de zone, mini-carte, aide, statistiques (F3).
import { heightAt } from './terrain.js';
import { ROADS, SIGNS, ZONES, CAVE, BRIDGE, sampleRoad, riverDist, MAP_HALF, WATER_Y } from './layout.js';

const MM = 240;                 // résolution de la mini-carte (pixels internes)
const SHORT = {
  castle: 'Château', market: 'Marché', village: 'Village', cave: 'Grotte', graveyard: 'Cimetière',
};

export class UI {
  constructor() {
    this.el = {
      loader: document.getElementById('loader'),
      bar: document.getElementById('bar'),
      status: document.getElementById('loader-status'),
      zone: document.getElementById('zone'),
      zoneName: document.getElementById('zone-name'),
      zoneSub: document.getElementById('zone-sub'),
      minimap: document.getElementById('minimap'),
      hint: document.getElementById('hint'),
      stats: document.getElementById('stats'),
    };
    this.zoneTimer = 0;
    this.currentZone = null;
    this.hintTimer = 14;
    this.statsOn = new URLSearchParams(location.search).has('debug');
    this.el.stats.style.display = this.statsOn ? 'block' : 'none';
    this.fpsFrames = 0;
    this.fpsTime = 0;
    this.fps = 0;
    this.mmCtx = this.el.minimap.getContext('2d');
    this.mmBase = null;
    window.addEventListener('keydown', (e) => {
      if (e.code === 'F3') {
        this.statsOn = !this.statsOn;
        this.el.stats.style.display = this.statsOn ? 'block' : 'none';
      }
    });
  }

  setProgress(p, status) {
    this.el.bar.style.width = `${Math.round(Math.min(1, Math.max(0, p)) * 100)}%`;
    if (status) this.el.status.textContent = status;
  }

  hideLoader() {
    this.el.loader.classList.add('done');
    setTimeout(() => this.el.loader.remove(), 900);
  }

  setLocked(locked) {
    this.el.hint.classList.toggle('pinned', !locked);
    if (locked) this.hintTimer = 6;
    else this.hintTimer = Infinity;
    this.el.hint.classList.toggle('faded', false);
  }

  // Nom de zone affiché à l'entrée d'une zone
  updateZone(zone, dt) {
    if (zone !== this.currentZone) {
      this.currentZone = zone;
      if (zone) {
        this.el.zoneName.textContent = zone.name;
        this.el.zoneSub.textContent = ZONE_SUB[zone.id] ?? '';
        this.el.zone.classList.add('show');
        this.zoneTimer = 4.2;
      } else {
        this.el.zone.classList.remove('show');
      }
    }
    if (this.zoneTimer > 0) {
      this.zoneTimer -= dt;
      if (this.zoneTimer <= 0) this.el.zone.classList.remove('show');
    }
    if (this.hintTimer !== Infinity) {
      this.hintTimer -= dt;
      if (this.hintTimer <= 0) this.el.hint.classList.add('faded');
    }
  }

  // Compteur d'images et statistiques de rendu
  updateStats(dt, renderer, extra = '') {
    this.fpsFrames++;
    this.fpsTime += dt;
    if (this.fpsTime >= 0.5) {
      this.fps = Math.round(this.fpsFrames / this.fpsTime);
      this.fpsFrames = 0;
      this.fpsTime = 0;
      if (this.statsOn) {
        const r = renderer.info.render;
        this.el.stats.textContent = `FPS ${this.fps}\nDraw calls ${r.calls}\nTriangles ${(r.triangles / 1000).toFixed(0)} k\nGéométries ${renderer.info.memory.geometries}  Textures ${renderer.info.memory.textures}\n${extra}`;
      }
    }
  }

  // Mini-carte : fond pré-calculé une fois, puis marqueurs à chaque image
  buildMinimap() {
    const c = document.createElement('canvas');
    c.width = c.height = MM;
    const g = c.getContext('2d');
    const img = g.createImageData(MM, MM);
    const scale = (2 * MAP_HALF) / MM;
    for (let j = 0; j < MM; j++) {
      for (let i = 0; i < MM; i++) {
        const x = -MAP_HALF + (i + 0.5) * scale, z = -MAP_HALF + (j + 0.5) * scale;
        const h = heightAt(x, z);
        const d = riverDist(x, z);
        let r, gg, b;
        if (d < 12 && h < WATER_Y + 0.6) { r = 30; gg = 52; b = 66; }
        else {
          const t = Math.min(1, Math.max(0, h / 170));
          const snow = Math.min(1, Math.max(0, (h - 200) / 60));
          r = 48 + 70 * t; gg = 46 + 58 * t; b = 36 + 40 * t;
          r = r + (210 - r) * snow; gg = gg + (216 - gg) * snow; b = b + (226 - b) * snow;
        }
        const k = (j * MM + i) * 4;
        img.data[k] = r; img.data[k + 1] = gg; img.data[k + 2] = b; img.data[k + 3] = 255;
      }
    }
    g.putImageData(img, 0, 0);
    // Routes
    g.strokeStyle = 'rgba(214,190,140,0.75)';
    g.lineWidth = 1.6;
    for (const road of ROADS) {
      g.beginPath();
      sampleRoad(road.pts, 6).forEach((p, k) => {
        const [px, py] = toPx(p.x, p.z);
        if (k === 0) g.moveTo(px, py); else g.lineTo(px, py);
      });
      g.stroke();
    }
    // Pont
    const [bx, by] = toPx(BRIDGE.x, BRIDGE.z);
    g.fillStyle = '#d6c08a';
    g.fillRect(bx - 4, by - 1.5, 8, 3);
    // Panneaux
    g.fillStyle = '#e8c27a';
    for (const s of SIGNS) { const [px, py] = toPx(s.x, s.z); g.beginPath(); g.arc(px, py, 2, 0, 7); g.fill(); }
    // Zones
    for (const zone of ZONES) {
      const [px, py] = toPx(zone.x, zone.z);
      g.strokeStyle = '#f0d79a'; g.lineWidth = 1.5;
      g.beginPath(); g.arc(px, py, 6, 0, Math.PI * 2); g.stroke();
      g.fillStyle = '#f5e6bf'; g.font = 'bold 11px Georgia, serif';
      g.textAlign = 'center';
      g.fillText(SHORT[zone.id] ?? zone.id, px, py - 10);
    }
    // Cercle de la zone de la grotte et de l'entrée
    const [cx, cy] = toPx(CAVE.mouth.x, CAVE.mouth.z);
    g.fillStyle = '#7fe6ff'; g.beginPath(); g.arc(cx, cy, 2.2, 0, 7); g.fill();
    this.mmBase = c;
  }

  drawMinimap(cam, yaw) {
    if (!this.mmBase) this.buildMinimap();
    const g = this.mmCtx;
    g.clearRect(0, 0, MM, MM);
    g.drawImage(this.mmBase, 0, 0);
    const [px, py] = toPx(cam.x, cam.z);
    // Cône de vision
    g.save();
    g.translate(px, py);
    g.rotate(-yaw);
    g.fillStyle = 'rgba(255,240,200,0.18)';
    g.beginPath(); g.moveTo(0, 0); g.lineTo(-22, -46); g.lineTo(22, -46); g.closePath(); g.fill();
    g.fillStyle = '#ffe9b0';
    g.strokeStyle = '#1a1206'; g.lineWidth = 1.2;
    g.beginPath(); g.moveTo(0, -7); g.lineTo(5, 5); g.lineTo(0, 2.5); g.lineTo(-5, 5); g.closePath(); g.fill(); g.stroke();
    g.restore();
  }
}

const ZONE_SUB = {
  castle: 'Forteresse sur la falaise',
  market: 'Enceinte, places et tavernes',
  village: 'Ruines, cendres et silence',
  cave: 'Galeries, cristaux et lac souterrain',
  graveyard: 'Tombes et brumes',
};

function toPx(x, z) {
  const s = MM / (2 * MAP_HALF);
  return [(x + MAP_HALF) * s, (z + MAP_HALF) * s];
}
