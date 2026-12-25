"""Les outils de l'atelier : lire une prise de son, la ralentir, l'étirer, la salir, la mettre dans une pièce.
Toutes les prises viennent de dossiers du domaine public (CC0) ou des sons fournis pour le jeu : voir docs/SONS.md."""
import subprocess, functools, glob, os
import numpy as np
from numba import njit
from scipy.signal import butter, sosfilt, fftconvolve
SR = 44100
L = os.environ.get('SONS_LIBRES', '')
R = {'c': 'lav/80-CC0-creature-SFX/', 'd': 'lav/80-CC0-creature-sfx-2/', 'r': 'lav/80-CC0-RPG-SFX/', 'i': 'lav/kenney_impactsounds/Audio/', 'k': 'lav/kenney_rpgaudio/Audio/',
     'u': 'lav/kenney_interfacesounds/Audio/', 'b': 'lav/75-cc0-breaking-falling-hit-sfx/', 'w': 'lav/100-CC0-wood-metal-SFX/', 's': 'lav/100-CC0-SFX/', 't': 'lav/100-cc0-sfx-2/',
     'l': 'lav/30-cc0-sfx-loops/', 'e': 'lav/40-cc0-water-splash-slime-sfx/', 'o': 'lav/Micro Pack - Organic Wooshes/', 'n': 'lav/Micro Pack - Kitchen Knives/', 'x': 'esc/', 'm': 'fournis/', 'v': 'vsco/'}
G = np.random.default_rng(7)
utilises = set()

def chemin(q):
    g, n = q.split(':', 1); f = [f for f in glob.glob(glob.escape(L + '/' + R[g] + n) + '*') if f.lower().endswith(('.ogg', '.wav', '.mp3'))]
    if not f: raise FileNotFoundError(q)
    return min(f, key=len)
@functools.lru_cache(None)
def brut(q, ch=1):
    p = subprocess.run(['ffmpeg', '-nostdin', '-v', 'error', '-i', chemin(q), '-ar', str(SR), '-ac', str(ch), '-f', 'f32le', '-'], capture_output=True)
    x = np.frombuffer(p.stdout, np.float32).astype(float); return x if ch == 1 else x.reshape(-1, ch).T
def bords(x, a=.003, r=.006):
    x = x.copy(); n, m = min(len(x) // 2, int(a * SR)), min(len(x) // 2, int(r * SR))
    if n: x[:n] *= np.linspace(0, 1, n)
    if m: x[-m:] *= np.linspace(1, 0, m)
    return x
def norme(x): return x / (np.abs(x).max() + 1e-9)
def pris(q, a=0., b=None, v=1., net=True):
    """Une prise : de a à b secondes, rejouée à la vitesse v (0.5 = deux fois plus lent et plus grave), au volume plein."""
    utilises.add(q); x = brut(q); x = x[int(a * SR):None if b is None else int(b * SR)]
    if net:
        e = np.abs(x); k = np.where(e > .012 * e.max())[0]
        if len(k): x = x[max(0, k[0] - 40):k[-1] + 400]
    return norme(vit(bords(x), v))
def filtre(x, bas=None, haut=None, ordre=2):
    if haut and haut < SR / 2.1: x = sosfilt(butter(ordre, haut, 'low', fs=SR, output='sos'), x)
    if bas: x = sosfilt(butter(ordre, bas, 'high', fs=SR, output='sos'), x)
    return x
def cloche_eq(x, f, q, db):
    """monte ou baisse une zone de fréquences"""
    b, a = f / q, 0; y = sosfilt(butter(1, [max(20, f - b / 2), f + b / 2], 'band', fs=SR, output='sos'), x); return x + (10 ** (db / 20) - 1) * y
def vit(x, v):
    if abs(v - 1) < 1e-4: return x
    if v > 1: x = filtre(x, None, SR / 2.2 / v, 4)
    p = np.arange(0, len(x) - 1, v); i = p.astype(int); f = p - i
    g = lambda k: x[np.clip(i + k, 0, len(x) - 1)]
    a, b, c, d = g(-1), g(0), g(1), g(2); return ((((d - a) / 2 + 1.5 * (b - c)) * f + a - 2.5 * b + 2 * c - d / 2) * f + (c - a) / 2) * f + b
def glissando(x, v0, v1, courbe=1.):
    """rejoue x à une vitesse qui passe de v0 à v1"""
    n = int(len(x) / ((v0 + v1) / 2)); v = v0 + (v1 - v0) * np.linspace(0, 1, n) ** courbe; p = np.cumsum(v); p = p[p < len(x) - 1]; return np.interp(p, np.arange(len(x)), x)
def etire(x, k, taille=.06):
    """allonge x (k = 2 : deux fois plus long) sans changer sa hauteur"""
    n = int(taille * SR) // 2 * 2; h = n // 2; w = np.hanning(n + 1)[:n]; cherche = h // 2; N = int(len(x) * k); y = np.zeros(N + 2 * n); x = np.concatenate([np.zeros(cherche), x, np.zeros(2 * n + cherche)])
    prec = None; o = 0
    while o < N:
        c = int(o / k) + cherche
        if prec is not None:
            z = x[c - cherche:c + cherche + h]; m = prec
            if len(z) < h + 2 * cherche: z = np.pad(z, (0, h + 2 * cherche - len(z)))
            co = fftconvolve(z, m[::-1], 'valid')[:2 * cherche]; c += int(co.argmax()) - cherche
        g = x[c:c + n]
        if len(g) < n: break
        y[o:o + n] += g * w; prec = x[c + h:c + n]
        if len(prec) < h: break
        o += h
    return y[:N]
def hauteur(x, v): return etire(vit(x, v), v)
def texture(x, d, grain=.18, vmin=.94, vmax=1.06, graine=1):
    """nappe continue de d secondes faite de grains pris au hasard dans x ; elle boucle sans couture"""
    g = np.random.default_rng(graine); n = int(d * SR); y = np.zeros(n); m = int(grain * SR); pas = m // 4; w = np.hanning(m) ** .8
    for o in range(0, n, pas):
        v = g.uniform(vmin, vmax); L_ = int(m * v) + 4; i = g.integers(0, max(1, len(x) - L_)); s = vit(x[i:i + L_], v)[:m]; s = np.pad(s, (0, m - len(s))) * w; k = (o + np.arange(m)) % n; np.add.at(y, k, s)
    return y
def t(d): return np.arange(int(SR * d)) / SR
def bruit(d): return G.standard_normal(int(SR * d))
def env(d, a, r, courbe=1.):
    k = t(d); e = np.minimum(1, k / max(a, 1e-4)) ** courbe * np.exp(-np.maximum(0, k - a) / r); n = min(len(e), int(.006 * SR)); e[-n:] *= np.linspace(1, 0, n); return e
def forme(x, *pts):
    """enveloppe par points (seconde, niveau)"""
    return x * np.interp(np.arange(len(x)) / SR, [p[0] for p in pts], [p[1] for p in pts])
@njit(cache=True)
def _svf(x, g, d):
    y = np.zeros(len(x)); lo = 0.; bd = 0.
    for i in range(len(x)):
        lo += g[i] * bd; hi = x[i] - lo - d * bd; bd += g[i] * hi; y[i] = bd
    return y
def balaye(x, f0, f1, q=1.2, courbe=1.):
    f = f0 * (f1 / f0) ** (np.linspace(0, 1, len(x)) ** courbe); return _svf(x, 2 * np.sin(np.pi * np.minimum(f, SR / 7) / SR), 1 / q)
def glisse(d, f0, f1, tau): return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t(d) / tau)) / SR)
def metal(d, f, partiels, r, brillance=.7):
    k = t(d); return sum(brillance ** i * np.sin(2 * np.pi * f * p * k + G.uniform(0, 6)) * np.exp(-k / (r / (1 + .45 * i))) for i, p in enumerate(partiels))
def mele(*l):
    """mélange : (départ en secondes, son) ou (départ, son, volume)"""
    n = max(int(q[0] * SR) + len(q[1]) for q in l); y = np.zeros(n)
    for q in l: i = int(q[0] * SR); y[i:i + len(q[1])] += q[1] * (q[2] if len(q) > 2 else 1)
    return y
def coupe(x, d, r=.1):
    x = x[:int(d * SR)]; return bords(x, .001, min(r, d * .8))
def sature(x, k): return np.tanh(x * k) / np.tanh(k)
def compresse(x, seuil=.25, taux=4., attaque=.004, relache=.12):
    e = np.abs(x); a, r = np.exp(-1 / attaque / SR), np.exp(-1 / relache / SR); s = _suit(e, a, r); return x * np.where(s > seuil, (s / seuil) ** (1 / taux - 1), 1)
@njit(cache=True)
def _suit(e, a, r):
    y = np.zeros(len(e)); s = 0.
    for i in range(len(e)): c = a if e[i] > s else r; s = c * s + (1 - c) * e[i]; y[i] = s
    return y
def piece(x, taille=.9, clair=3200, part=.3, avant=0., graine=3):
    """réverbération : le son dans un lieu"""
    n = int(SR * taille); g = np.random.default_rng(graine); q = g.standard_normal(n) * np.exp(-np.arange(n) / SR / (taille / 5)); q = filtre(q, 120, clair); q /= np.sqrt((q ** 2).sum()); q = np.concatenate([np.zeros(int(avant * SR)), q])
    s = np.concatenate([x, np.zeros(len(q))]); s = s + part * np.concatenate([fftconvolve(x, q), [0]])[:len(s)]; m = int(.05 * SR); s[-m:] *= np.linspace(1, 0, m); return s
def echo(x, d, part, n=3, clair=2500):
    y = [(0, x)]
    for i in range(1, n + 1): x = filtre(x, None, clair) * part; y.append((d * i, x))
    return mele(*y)
def armure(x, f=140, part=.8):
    """comme si le son sortait de derrière des plaques de métal"""
    y = x.copy()
    for k, a in ((1, .55), (1.47, .4), (2.09, .3), (2.77, .22)):
        n = int(SR / (f * k)); z = np.zeros(len(x) + n); z = _peigne(x, n, .86); y = y + part * a * z
    return y
@njit(cache=True)
def _peigne(x, n, r):
    y = x.copy()
    for i in range(n, len(x)): y[i] += r * y[i - n]
    return y
def anneau(x, f, part=.6): return x * (1 - part) + part * x * np.sin(2 * np.pi * f * np.arange(len(x)) / SR)
def gorge(x, f=28, prof=.5):
    """fait râler une voix : elle se casse f fois par seconde"""
    k = np.arange(len(x)) / SR; j = f * (1 + .15 * np.interp(k, np.arange(0, k[-1] + .2, .07), G.standard_normal(int((k[-1] + .2) / .07) + 1)[:len(np.arange(0, k[-1] + .2, .07))]))
    return x * (1 - prof + prof * np.clip(np.sin(2 * np.pi * np.cumsum(j) / SR) * 1.6 + .5, 0, 1))
def sous(d, f0=60, f1=30, a=.01, r=.4): return sature(glisse(d, f0, f1, d * .15) * env(d, a, r), 2)
def grave(d, f, haut=900, souffle=.4):
    """voix énorme calculée : corde basse irrégulière à travers un grand corps"""
    k = t(d); vib = 1 + .4 * filtre(bruit(d), None, 7) + .02 * np.sin(2 * np.pi * 5.2 * k); ph = np.cumsum(f * vib) / SR
    corde = 2 * (ph % 1) - 1 + .6 * (2 * ((ph * .503) % 1) - 1); x = corde * (1 + .3 * np.sign(np.sin(np.pi * 2 * ph * .5))) + souffle * bruit(d); y = np.zeros(len(x))
    for f0, q, g in ((190, 2, 1), (430, 3, .8), (820, 4, .45), (1500, 4, .2)): y += g * balaye(x, f0 * 1.08, f0 * .9, q)
    return norme(filtre(y, 35, haut * 3))
def boucle(x, fondu=.4):
    """raccorde la fin au début, sans couture"""
    n = int(fondu * SR); a = np.linspace(0, 1, n); y = x[n:].copy(); y[-n:] = y[-n:] * np.sqrt(1 - a) + x[:n] * np.sqrt(a); return y
def tourne(x, d):
    """replie x sur une boucle de d secondes"""
    n = int(d * SR); y = np.zeros(n)
    for i in range(0, len(x), n): s = x[i:i + n]; y[:len(s)] += s
    return y
