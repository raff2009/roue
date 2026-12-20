// Sons synthétiques (aucun fichier) : pièces, cloche, page, plume, verres, rires, hoquets, foule, feu et luth.
// Le contexte audio ne démarre qu'après une première touche ou un clic (règle des navigateurs).
let ctx = null, master = null, noise = null;
const bus = {};
const lute = { on: false, t: 0, step: 0, gain: 0 };
let fireT = 0, mixT = 0;

const MELODY = [
  [293.66, 0.5], [349.23, 0.25], [440.0, 0.5], [392.0, 0.25], [349.23, 0.5], [329.63, 0.25], [293.66, 0.5], [220.0, 0.5],
  [261.63, 0.5], [293.66, 0.25], [349.23, 0.5], [329.63, 0.25], [293.66, 0.5], [261.63, 0.25], [220.0, 0.75], [0, 0.25],
];

export function unlock() {
  if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return; }
  const AC = window.AudioContext || window.webkitAudioContext;
  if (!AC) return;
  ctx = new AC();
  master = ctx.createGain();
  master.gain.value = 0.7;
  master.connect(ctx.destination);
  for (const name of ['sfx', 'amb', 'lute']) {
    bus[name] = ctx.createGain();
    bus[name].gain.value = name === 'amb' ? 1 : 0.9;
    bus[name].connect(master);
  }
  // Bruit blanc de deux secondes, rejoué en boucle pour la foule, le feu et le vent
  noise = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
  const d = noise.getChannelData(0);
  for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  startAmbience();
  lute.on = false;
}

export function isOn() { return !!ctx && ctx.state === 'running'; }

// Enveloppe rapide : attaque puis décroissance exponentielle
function env(g, t, a, d, peak) {
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(Math.max(0.0002, peak), t + a);
  g.gain.exponentialRampToValueAtTime(0.0001, t + a + d);
}

function tone(f, dur, { type = 'sine', vol = 0.2, to = 'sfx', at = 0, a = 0.004, bend = null, filter = null } = {}) {
  if (!ctx) return;
  const t = ctx.currentTime + at;
  const o = ctx.createOscillator();
  const g = ctx.createGain();
  o.type = type;
  o.frequency.setValueAtTime(f, t);
  if (bend) o.frequency.exponentialRampToValueAtTime(bend, t + dur);
  let out = g;
  if (filter) {
    const fl = ctx.createBiquadFilter();
    fl.type = 'lowpass'; fl.frequency.value = filter;
    g.connect(fl); out = fl;
  }
  o.connect(g);
  out.connect(bus[to]);
  env(g, t, a, dur, vol);
  o.start(t); o.stop(t + a + dur + 0.05);
}

function burst(dur, { f = 2000, q = 0.8, type = 'bandpass', vol = 0.2, to = 'sfx', at = 0, a = 0.003 } = {}) {
  if (!ctx) return;
  const t = ctx.currentTime + at;
  const s = ctx.createBufferSource();
  s.buffer = noise;
  s.playbackRate.value = 0.9 + Math.random() * 0.2;
  const fl = ctx.createBiquadFilter();
  fl.type = type; fl.frequency.value = f; fl.Q.value = q;
  const g = ctx.createGain();
  s.connect(fl); fl.connect(g); g.connect(bus[to]);
  env(g, t, a, dur, vol);
  s.start(t, Math.random() * 1.5, dur + a + 0.05);
}

// ---- Effets ponctuels ----------------------------------------------------------
export function coin() {
  tone(2400, 0.25, { type: 'triangle', vol: 0.12 });
  tone(3000, 0.25, { type: 'triangle', vol: 0.1, at: 0.05 });
  tone(3600, 0.3, { type: 'triangle', vol: 0.08, at: 0.1 });
  burst(0.03, { f: 6000, q: 4, vol: 0.06 });
}
export function bell(deep = false) {
  const f = deep ? 110 : 220;
  tone(f, 2.6, { vol: 0.28 });
  tone(f * 2.01, 2.0, { vol: 0.12 });
  tone(f * 3.0, 1.4, { vol: 0.07 });
  tone(f * 4.2, 0.9, { vol: 0.04 });
  burst(0.01, { f: 3000, q: 1, vol: 0.1 });
}
export function page() { burst(0.5, { f: 2600, q: 0.6, vol: 0.14, a: 0.08 }); }
export function quill() { burst(0.025, { f: 4200 + Math.random() * 1200, q: 6, vol: 0.05 }); }
export function clink() {
  tone(1750, 0.35, { type: 'sine', vol: 0.09 });
  tone(2330, 0.3, { type: 'sine', vol: 0.07, at: 0.02 });
}
export function laugh() {
  for (let i = 0; i < 4; i++) burst(0.11, { f: 820 - i * 60, q: 2.2, vol: 0.1, at: i * 0.13, a: 0.01 });
}
export function slam() { burst(0.28, { f: 170, type: 'lowpass', q: 0.7, vol: 0.4, a: 0.002 }); }
export function hiccup() {
  tone(520, 0.14, { type: 'sine', vol: 0.2, bend: 300 });
  burst(0.02, { f: 1800, q: 3, vol: 0.12, at: 0.1 });
}
export function pour() { burst(0.7, { f: 1400, q: 1.2, vol: 0.05, a: 0.2 }); }
export function rattle() { for (let i = 0; i < 5; i++) burst(0.05, { f: 3000, q: 2, vol: 0.08, at: i * 0.07 }); }

// ---- Ambiance : foule, feu et vent, mélangés selon la position du joueur -----------
function loopNoise(to, type, f, q, vol) {
  const s = ctx.createBufferSource();
  s.buffer = noise; s.loop = true;
  const fl = ctx.createBiquadFilter();
  fl.type = type; fl.frequency.value = f; fl.Q.value = q;
  const g = ctx.createGain();
  g.gain.value = 0;
  s.connect(fl); fl.connect(g); g.connect(bus[to]);
  s.start(0, Math.random());
  return { g, vol };
}

const amb = {};
function startAmbience() {
  amb.crowd = loopNoise('amb', 'bandpass', 900, 0.45, 0.05);     // murmure de la foule
  amb.fire = loopNoise('amb', 'highpass', 2600, 0.7, 0.025);      // crépitement
  amb.wind = loopNoise('amb', 'lowpass', 420, 0.5, 0.035);        // vent dans les branches
}

// k : 0..1 pour la taverne (foule), le feu, le vent et le luth
export function setMix({ tavern = 0, fire = 0, wind = 0.6, lute: l = 0 } = {}) {
  if (!ctx) return;
  const now = ctx.currentTime;
  const set = (node, v) => node && node.g.gain.setTargetAtTime(v, now, 0.5);
  set(amb.crowd, amb.crowd.vol * tavern);
  set(amb.fire, amb.fire.vol * fire);
  set(amb.wind, amb.wind.vol * wind);
  bus.lute.gain.setTargetAtTime(l, now, 0.4);
}

// Crépitements aléatoires du feu (appelé à chaque image avec le niveau du feu)
export function updateFire(dt, level) {
  if (!ctx || level <= 0) return;
  fireT -= dt;
  if (fireT <= 0) {
    burst(0.02, { f: 3200 + Math.random() * 2400, q: 3, vol: 0.05 * level });
    fireT = 0.05 + Math.random() * 0.35;
  }
}

// ---- Luth : une mélodie courte en boucle, jouée par le barde près du feu ----------
export function luteUpdate(dt, on) {
  if (!ctx) return;
  if (!on) { lute.t = 0; return; }
  lute.t -= dt;
  if (lute.t > 0) return;
  const [f, beats] = MELODY[lute.step % MELODY.length];
  lute.step++;
  const dur = beats * 0.62;
  if (f > 0) {
    tone(f, 1.1, { type: 'sawtooth', vol: 0.05, to: 'lute', filter: 1700, a: 0.004 });
    tone(f * 2, 0.6, { type: 'triangle', vol: 0.02, to: 'lute', a: 0.004 });
  }
  lute.t = dur;
}
