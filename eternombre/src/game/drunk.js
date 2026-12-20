// Ivresse (0 à 10) : paliers, effets à l'écran, contrôles inversés, hoquets et perte de connaissance.
// L'ivresse se dissipe d'un point toutes les 30 secondes. À 10, le joueur s'effondre et se réveille dehors.
import { state } from './state.js';

export const TIERS = [[1, 'Joyeux'], [3, 'Pompette'], [5, 'Éméché'], [7, 'Bourré'], [9, 'Ivre mort']];

export function tierName(v) {
  if (v <= 0) return 'Sobre';
  let name = 'Sobre';
  for (const [min, label] of TIERS) if (v >= min) name = label;
  return name;
}

// Effets continus : chaque valeur monte avec l'ivresse (pas de saut d'un palier à l'autre)
export function fxFor(v) {
  const k = (a, b) => Math.max(0, Math.min(1, (v - a) / (b - a)));
  return {
    warm: v >= 1 ? 0.12 : 0,          // joyeux : teinte chaude
    wobble: k(2, 3),                  // pompette : l'écran tremble un peu
    edge: k(4, 5) * 0.7,              // éméché : bords flous
    sway: k(4, 5),                    // éméché : la caméra se balance
    drift: k(4, 5) * 0.8,             // éméché : dérive latérale en marchant
    double: k(6, 7) * 0.012,          // bourré : image double
    sat: 1 + k(6, 7) * 0.45 + k(8, 9) * 0.25,
    blur: k(8, 9) * 0.5,              // ivre mort : flou général
    invert: v >= 7,                   // bourré : contrôles inversés par moments
    hiccup: v >= 7,                   // bourré : hoquets
  };
}

// Contrôleur appelé à chaque image. onPassOut() est appelé une seule fois à 10 ; busy reste vrai
// jusqu'à finish(), le temps de la séquence (fondu, réveil dehors, gueule de bois).
export function createDrunk({ onPassOut, onHiccup } = {}) {
  let busy = false;
  let hiccupT = 6;
  let invT = 0;
  let inverted = false;
  const out = { ...fxFor(0), inverted: false, busy: false, tier: 'Sobre' };

  function update(dt) {
    // Dissipation : un point toutes les 30 secondes
    if (state.ivresse > 0) {
      state.ivresseT += dt;
      if (state.ivresseT >= 30) { state.ivresseT = 0; state.ivresse -= 1; }
    } else {
      state.ivresseT = 0;
    }
    const v = state.ivresse;
    const fx = fxFor(v);

    // Contrôles inversés : quelques secondes, puis plus rien pendant un moment
    if (fx.invert) {
      invT -= dt;
      if (invT <= 0) {
        inverted = !inverted;
        invT = inverted ? 1.2 + Math.random() * 1.2 : 4 + Math.random() * 6;
      }
    } else {
      inverted = false;
      invT = 0;
    }

    if (fx.hiccup && !busy) {
      hiccupT -= dt;
      if (hiccupT <= 0) { onHiccup?.(); hiccupT = 5 + Math.random() * 7; }
    }

    if (v >= 10 && !busy) { busy = true; onPassOut?.(); }

    Object.assign(out, fx, { inverted, busy, tier: tierName(v) });
    return out;
  }

  return {
    update,
    get fx() { return out; },
    get busy() { return busy; },
    finish() { busy = false; state.ivresse = 0; state.ivresseT = 0; },
  };
}
