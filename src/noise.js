// Bruit procédural déterministe (Simplex 2D) + utilitaires mathématiques.

export function rng(seed) {
  let s = seed >>> 0;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const GX = [1, -1, 1, -1, 1, -1, 0, 0];
const GY = [1, 1, -1, -1, 0, 0, 1, -1];
const F2 = 0.5 * (Math.sqrt(3) - 1);
const G2 = (3 - Math.sqrt(3)) / 6;

export function makeNoise(seed = 1337) {
  const rand = rng(seed);
  const p = new Uint8Array(256);
  for (let i = 0; i < 256; i++) p[i] = i;
  for (let i = 255; i > 0; i--) {
    const j = Math.floor(rand() * (i + 1));
    [p[i], p[j]] = [p[j], p[i]];
  }
  const perm = new Uint8Array(512);
  const permMod8 = new Uint8Array(512);
  for (let i = 0; i < 512; i++) {
    perm[i] = p[i & 255];
    permMod8[i] = perm[i] % 8;
  }

  // Simplex 2D, résultat approximativement dans [-1, 1]
  function n2(x, y) {
    const s = (x + y) * F2;
    const i = Math.floor(x + s);
    const j = Math.floor(y + s);
    const t = (i + j) * G2;
    const x0 = x - (i - t);
    const y0 = y - (j - t);
    const i1 = x0 > y0 ? 1 : 0;
    const j1 = 1 - i1;
    const x1 = x0 - i1 + G2, y1 = y0 - j1 + G2;
    const x2 = x0 - 1 + 2 * G2, y2 = y0 - 1 + 2 * G2;
    const ii = i & 255, jj = j & 255;
    let n = 0;
    let a = 0.5 - x0 * x0 - y0 * y0;
    if (a > 0) { a *= a; const g = permMod8[ii + perm[jj]]; n += a * a * (GX[g] * x0 + GY[g] * y0); }
    let b = 0.5 - x1 * x1 - y1 * y1;
    if (b > 0) { b *= b; const g = permMod8[ii + i1 + perm[jj + j1]]; n += b * b * (GX[g] * x1 + GY[g] * y1); }
    let c = 0.5 - x2 * x2 - y2 * y2;
    if (c > 0) { c *= c; const g = permMod8[ii + 1 + perm[jj + 1]]; n += c * c * (GX[g] * x2 + GY[g] * y2); }
    return 70 * n;
  }

  // Bruit fractal (somme d'octaves), ≈ [-1, 1]
  function fbm(x, y, oct = 4, lac = 2.02, gain = 0.5) {
    let a = 0.5, f = 1, sum = 0, norm = 0;
    for (let o = 0; o < oct; o++) {
      sum += a * n2(x * f, y * f);
      norm += a;
      a *= gain;
      f *= lac;
    }
    return sum / norm;
  }

  // Crêtes (montagnes), ≈ [0, 1]
  function ridged(x, y, oct = 4) {
    let a = 0.5, f = 1, sum = 0, norm = 0, prev = 1;
    for (let o = 0; o < oct; o++) {
      let r = 1 - Math.abs(n2(x * f, y * f));
      r *= r;
      sum += r * a * prev;
      norm += a;
      prev = r;
      a *= 0.5;
      f *= 2.1;
    }
    return sum / norm;
  }

  return { n2, fbm, ridged, rand };
}

export const N = makeNoise(1337);

export const clamp = (x, a = 0, b = 1) => (x < a ? a : x > b ? b : x);
export const lerp = (a, b, t) => a + (b - a) * t;
export function ss(a, b, x) {
  const t = clamp((x - a) / (b - a));
  return t * t * (3 - 2 * t);
}
export const TAU = Math.PI * 2;
