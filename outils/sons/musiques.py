"""Compose et joue les trois musiques du jeu (composition originale, instruments calculés ici).
Utilisation : python3 outils/sons/musiques.py assets/sons accueil|calme|combat   (numpy, scipy, ffmpeg)"""
import subprocess, sys
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 44100
R = np.random.default_rng(11)
NOTES = {'C': 0, 'Db': 1, 'D': 2, 'Eb': 3, 'E': 4, 'F': 5, 'Gb': 6, 'G': 7, 'Ab': 8, 'A': 9, 'Bb': 10, 'B': 11}
def hz(n): return 440 * 2 ** ((NOTES[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)
def filtre(x, bas=None, haut=None, o=2):
    if haut: x = sosfilt(butter(o, min(haut, SR / 2.1), 'low', fs=SR, output='sos'), x)
    if bas: x = sosfilt(butter(o, bas, 'high', fs=SR, output='sos'), x)
    return x
def k(d): return np.arange(int(SR * d)) / SR
def scie(f, d, voix=3, ecart=.004, harm=None, vib=0.0, clair=1.0):
    """scie additive (sans repliement) à plusieurs voix légèrement désaccordées, stéréo"""
    q = k(d); g = np.zeros((2, len(q))); H = min(harm or 24, int(9000 / f))
    v = 1 + vib * np.sin(2 * np.pi * 5.3 * q + R.uniform(0, 6)) * np.minimum(1, q / .5)
    for i in range(voix):
        e = (i - (voix - 1) / 2) * ecart * 2 / max(1, voix - 1) if voix > 1 else 0
        ph = 2 * np.pi * np.cumsum(f * (1 + e) * v) / SR + R.uniform(0, 6); s = sum(np.sin(h * ph) / h ** clair for h in range(1, H + 1)); p = .5 + (i / max(1, voix - 1) - .5) * .8 if voix > 1 else .5
        g[0] += s * np.cos(p * np.pi / 2); g[1] += s * np.sin(p * np.pi / 2)
    return g / voix
def forme(d, a, r, tenu=1.0):
    q = k(d); return np.minimum(1, q / a) * np.minimum(1, np.maximum(0, d - q) / r) * tenu
# ----- instruments : (2, n)
def cordes(n, d, g=.3): x = scie(hz(n), d + .5, 5, .006, 20, .004, 1.15) * forme(d + .5, .35, .6); return filtre(x, 60, 2600) * g
def cordes_courtes(n, d, g=.3, accent=1.0):
    e = d * .9 + .1; q = k(e); x = scie(hz(n), e, 4, .005, 26, 0, 1.0); x += .06 * R.standard_normal(x.shape) * np.exp(-q / .02)
    return filtre(x, 70, 2300 + 2600 * (accent - .6)) * np.minimum(1, q / .008) * np.exp(-q / (d * .55)) * np.minimum(1, (e - q) / .03) * g * accent
def cuivres(n, d, g=.4):
    f = hz(n); q = k(d + .25); e = np.minimum(1, q / .07) ** 1.3 * np.minimum(1, (d + .25 - q) / .25); H = min(22, int(7000 / f)); y = np.zeros((2, len(q)))
    for v, p in ((-.0022, .3), (.0018, .7), (.0004, .5)):
        ph = 2 * np.pi * np.cumsum(f * (1 + v) * (1 + .003 * np.sin(2 * np.pi * 4.8 * q) * np.minimum(1, q / .6))) / SR
        s = sum(np.sin(h * ph) * np.exp(-h * (.42 - .3 * e)) for h in range(1, H + 1)); y[0] += s * np.cos(p * np.pi / 2); y[1] += s * np.sin(p * np.pi / 2)
    return np.tanh(y * e * .8) * g
def choeur(n, d, g=.3):
    f = hz(n); x = scie(f, d + .9, 6, .011, 40, .006, .85) * forme(d + .9, .6, .9); y = np.zeros_like(x)
    for c, l, a in ((620, 130, 1), (1080, 160, .55), (2600, 300, .16)): y += a * sosfilt(butter(1, [c - l, c + l], 'band', fs=SR, output='sos'), x)
    return y * g * 2.2
def pince(n, d=2.4, g=.3):
    """corde pincée (Karplus-Strong par filtre)"""
    f = hz(n); N = int(SR / f - .5); L = int(SR * d); x = np.zeros(L); b = R.uniform(-1, 1, N); b = filtre(b, None, 5200, 1); x[:N] = b
    for i in range(1, L // N): a = x[(i - 1) * N:i * N]; x[i * N:(i + 1) * N] = .4985 * (a + np.roll(a, 1))[:len(x[i * N:(i + 1) * N])]
    x *= np.exp(-k(d)[:L] / (d * .4)); p = R.uniform(.3, .7); return np.stack([x * np.cos(p * np.pi / 2), x * np.sin(p * np.pi / 2)]) * g
def grave(n, d, g=.4): q = k(d); f = hz(n); x = np.sin(2 * np.pi * f * q) + .35 * np.sin(4 * np.pi * f * q) + .12 * np.sin(6 * np.pi * f * q); x = np.tanh(1.4 * x) * forme(d, .02, .08); return np.stack([x, x]) * g
def tambour(f=62, g=1.0, d=1.1, peau=.5, p=.5):
    q = k(d); x = np.sin(2 * np.pi * np.cumsum(f * (1 + 1.3 * np.exp(-q / .022))) / SR) * np.exp(-q / (d * .24)); x += peau * filtre(R.standard_normal(len(q)), 120, 1700) * np.exp(-q / .024) + .25 * np.sin(2 * np.pi * f * 2.3 * q) * np.exp(-q / .07)
    x = np.tanh(1.7 * x); return np.stack([x * np.cos(p * np.pi / 2), x * np.sin(p * np.pi / 2)]) * g
def cadre(g=.4, p=.6): q = k(.16); x = filtre(R.standard_normal(len(q)), 900, 6000) * np.exp(-q / .02) + .7 * np.sin(2 * np.pi * 420 * q) * np.exp(-q / .012); return np.stack([x * np.cos(p * np.pi / 2), x * np.sin(p * np.pi / 2)]) * g
def enclume(g=.3, p=.7): q = k(1.0); x = sum(.7 ** i * np.sin(2 * np.pi * 740 * m * q + i) * np.exp(-q / (.24 / (1 + i * .5))) for i, m in enumerate((1, 1.48, 2.11, 2.9, 3.8))); return np.stack([x * np.cos(p * np.pi / 2), x * np.sin(p * np.pi / 2)]) * g
def montee(d, g=.3): q = k(d); x = np.stack([filtre(R.standard_normal(len(q)), 500, 7000) for _ in range(2)]) * (q / d) ** 3; return x * g * np.minimum(1, (d - q) / .02)
class Piste:
    def __init__(s, d): s.n = int(SR * d); s.x = np.zeros((2, s.n)); s.r = np.zeros((2, s.n))
    def pose(s, t0, x, rev=.3):
        """ce qui dépasse la fin revient au début : la boucle est sans couture"""
        i = int(t0 * SR) % s.n; n = x.shape[1]; o = 0
        while o < n: m = min(n - o, s.n - i); s.x[:, i:i + m] += x[:, o:o + m]; s.r[:, i:i + m] += x[:, o:o + m] * rev; o += m; i = 0
    def finir(s, taille=2.8, clair=3600, gain=1.5):
        L = int(SR * taille); q = np.arange(L) / SR; y = s.x.copy()
        for c in range(2):
            h = filtre(R.standard_normal(L) * np.exp(-q / (taille / 6)), 140, clair); h[:int(.012 * SR)] = 0; h /= np.sqrt((h ** 2).sum()); w = fftconvolve(s.r[c], h); m = w[:s.n].copy(); m[:len(w) - s.n] += w[s.n:]; y[c] += m
        y = np.stack([filtre(np.concatenate([c[-SR:], c]), 28)[SR:] for c in y]); y -= .32 * np.stack([filtre(c, None, 95) for c in y]); y /= np.percentile(np.abs(y), 99.9); y = np.tanh(y * gain * .72) / np.tanh(gain * .9); return y / np.abs(y).max() * .9

ACCORDS = {'Dm': ('D', 'F', 'A'), 'Bb': ('Bb', 'D', 'F'), 'F': ('F', 'A', 'C'), 'C': ('C', 'E', 'G'), 'Gm': ('G', 'Bb', 'D'), 'A': ('A', 'Db', 'E'), 'Eb': ('Eb', 'G', 'Bb'), 'Am': ('A', 'C', 'E')}

def accueil():
    """70 à la noire, 16 mesures : un bourdon, un chœur lointain, une marche lente, puis le thème au cor."""
    T = 60 / 70; M = 4 * T; p = Piste(16 * M); suite = ['Dm', 'Dm', 'Bb', 'Gm', 'Dm', 'F', 'Eb', 'A', 'Dm', 'C', 'Bb', 'Gm', 'Dm', 'Bb', 'Eb', 'A']
    theme = {4: [(0, 'D4', 3), (3, 'E4', 1)], 5: [(0, 'F4', 2), (2, 'C4', 2)], 6: [(0, 'Bb3', 2), (2, 'G4', 2)], 7: [(0, 'E4', 4)], 8: [(0, 'A4', 3), (3, 'G4', 1)], 9: [(0, 'E4', 2), (2, 'G4', 2)], 10: [(0, 'F4', 3), (3, 'D4', 1)], 11: [(0, 'Bb3', 1.5), (1.5, 'D4', 2.5)], 12: [(0, 'A4', 2), (2, 'D5', 2)], 13: [(0, 'Bb4', 3), (3, 'A4', 1)], 14: [(0, 'G4', 2), (2, 'Eb4', 2)], 15: [(0, 'Db4', 4)]}
    for m, a in enumerate(suite):
        t0 = m * M; f, tr, q = ACCORDS[a]
        p.pose(t0, cordes(f + '2', M, .34)); p.pose(t0, cordes(q + '2', M, .2)); p.pose(t0, grave(f + ('1' if f in ('F', 'G', 'A', 'Bb') else '2'), M, .16), .05)
        if m >= 2: p.pose(t0, choeur(tr + '3', M, .2), .6); p.pose(t0, choeur(q + '3', M, .17), .6)
        if m >= 8: p.pose(t0, choeur(f + '4', M, .15), .7); p.pose(t0, cordes(tr + '3', M, .2), .4)
        for b, g in ((0, .8), (.75, .32), (2, .55)) + (((3, .4), (3.5, .5)) if m % 4 == 3 else ()): p.pose(t0 + b * T, tambour(52, g * (.75 if m < 4 else 1), 1.6, .3), .45)
        if m % 4 == 0: p.pose(t0, enclume(.13, .7), .8)
        if m % 8 == 7: p.pose(t0 + 2 * T, montee(2 * T, .1), .3)
        for b, n, d in theme.get(m, []): p.pose(t0 + b * T, cuivres(n, d * T, .22 if m < 8 else .27), .5); p.pose(t0 + b * T, cordes(n, d * T, .15), .4)
    return p.finir(3.6, 3400, .8)

def calme():
    """84 à la noire, 16 mesures : cordes pincées, nappe, un pouls discret. Quand rien n'attaque encore."""
    T = 60 / 84; M = 4 * T; p = Piste(16 * M); suite = ['Dm', 'Dm', 'Gm', 'Gm', 'Bb', 'F', 'C', 'C', 'Dm', 'Am', 'Bb', 'Gm', 'Eb', 'Bb', 'A', 'A']
    motif = ((0, 0, 3), (.75, 2, 3), (1.5, 1, 4), (2, 2, 3), (3, 0, 4), (3.5, 1, 4)); haut = {3: ('D5', 0), 5: ('C5', 1), 7: ('E5', 0), 9: ('C5', 2), 11: ('Bb4', 0), 12: ('G4', 1), 14: ('E4', 0), 15: ('Db5', 1)}
    for m, a in enumerate(suite):
        t0 = m * M; c = ACCORDS[a]
        p.pose(t0, cordes(c[0] + '2', M, .22)); p.pose(t0, cordes(c[2] + '3', M, .12), .5); p.pose(t0, choeur(c[1] + '4', M, .07), .8)
        for b, i, o in motif:
            if R.random() < .9 or b == 0: p.pose(t0 + b * T + R.uniform(0, .012), pince(c[i] + str(o), 2.6, .34 if b in (0, 2) else .22), .4)
        p.pose(t0, tambour(48, .34, 1.4, .12), .4); p.pose(t0 + 2.5 * T, tambour(48, .18, 1.2, .1), .4)
        if m % 2: p.pose(t0 + 3 * T, cadre(.05, .75), .6); p.pose(t0 + 3.5 * T, cadre(.035, .3), .6)
        if m in haut: n, b = haut[m]; p.pose(t0 + b * T, cordes(n, 2.6 * T, .16), .6)
    return p.finir(3.4, 4200, .7)

def combat():
    """152 à la noire, 32 mesures : cordes en croches, grands tambours, thème aux cuivres, pont suspendu, reprise."""
    T = 60 / 152; M = 4 * T; p = Piste(32 * M); A = ['Dm', 'Dm', 'Bb', 'C', 'Dm', 'F', 'Gm', 'A']; B = ['Bb', 'C', 'Dm', 'Dm', 'Gm', 'Eb', 'A', 'A']; suite = A + A + B + A
    th = [[(0, 'D4', 1.5), (1.5, 'F4', .5), (2, 'A4', 2)], [(0, 'G4', 1), (1, 'F4', 1), (2, 'E4', 1), (3, 'F4', 1)], [(0, 'D4', 3), (3, 'F4', 1)], [(0, 'E4', 2), (2, 'G4', 2)], [(0, 'A4', 1.5), (1.5, 'Bb4', .5), (2, 'A4', 1), (3, 'F4', 1)], [(0, 'C5', 2), (2, 'A4', 2)], [(0, 'Bb4', 1.5), (1.5, 'A4', .5), (2, 'G4', 2)], [(0, 'E4', 2), (2, 'Db4', 2)]]
    pont = [('F4', 'Bb3'), ('G4', 'C4'), ('A4', 'D4'), ('D5', 'F4'), ('Bb4', 'G4'), ('G4', 'Eb4'), ('E4', 'Db4'), ('A4', 'E4')]
    croches = (0, 0, 2, 0, 1, 0, 2, 1); acc = (1.25, .75, .9, .75, 1.1, .75, .95, .8)
    for m, a in enumerate(suite):
        t0 = m * M; c = ACCORDS[a]; partie = m // 8; bas = c[0] + ('2' if c[0] in ('C', 'D', 'Eb', 'E', 'F') else '1')
        calme_ = partie == 2 and m % 8 < 4
        for i in range(8):
            o = '3' if c[croches[i]] in ('C', 'Db', 'D', 'Eb', 'E', 'F', 'G') else '2'
            p.pose(t0 + i * T / 2 + R.uniform(0, .004), cordes_courtes(c[croches[i]] + o, T / 2, .26 if not calme_ else .15, acc[i]), .18)
            if partie in (1, 3): p.pose(t0 + i * T / 2, cordes_courtes(c[croches[(i + 2) % 8]] + str(int(o) + 1), T / 2, .13, acc[i]), .25)
        for b in (0, 1.5, 3): p.pose(t0 + b * T, grave(bas, T * .9, .24 if not calme_ else .14), .03); p.pose(t0 + b * T, cordes_courtes(bas, T * 1.1, .22, 1.1), .1)
        if not calme_:
            for b, g in ((0, 1), (.75, .45), (1.5, .8), (2.5, .5), (3, .85)) + (((3.5, .7), (3.75, .6)) if m % 4 == 3 else ()): p.pose(t0 + b * T, tambour(58, g * .8, 1.0, .5, .5), .22)
            for b in (.5, 1, 2, 2.25, 3.25): p.pose(t0 + b * T, tambour(118, .26, .4, .7, .22 if b < 2 else .78), .2)
            for i in range(16): p.pose(t0 + i * T / 4, cadre((.075 if i % 4 == 2 else .035) * (1 + .3 * partie), .5 + .3 * (-1) ** i), .15)
            if m % 2 == 1: p.pose(t0 + 2 * T, enclume(.12, .72), .4)
        else:
            p.pose(t0, tambour(50, .9, 1.8, .35), .5); p.pose(t0 + 3 * T, tambour(50, .45, 1.2, .3), .5)
        if partie in (1, 3):
            for b, n, d in th[m % 8]:
                p.pose(t0 + b * T, cuivres(n, d * T, .27), .35)
                if partie == 3: p.pose(t0 + b * T, cuivres(n[:-1] + str(int(n[-1]) - 1), d * T, .2), .3); p.pose(t0 + b * T, cordes(n[:-1] + str(int(n[-1]) + 1), d * T, .1), .4)
        elif partie == 0 and m % 4 >= 2: p.pose(t0, cuivres(c[0] + '3', M * .8, .2), .4); p.pose(t0, cuivres(c[2] + '3', M * .8, .14), .4)
        if partie == 2:
            for n, g in zip(pont[m % 8], (.2, .16)): p.pose(t0, choeur(n, M, g), .6); p.pose(t0, cordes(n, M, g * .7), .5)
            if m % 8 >= 4: p.pose(t0, cuivres(c[0] + '3', M * .9, .18), .4)
        if m % 8 == 0: p.pose(t0, tambour(40, 1.1, 2.4, .6), .6); p.pose(t0, enclume(.2, .3), .6)
        if m % 8 == 7: p.pose(t0, montee(M, .16), .3)
    return p.finir(2.2, 3800, 1.0)

if __name__ == '__main__':
    d, nom = sys.argv[1:3]; x = {'accueil': accueil, 'calme': calme, 'combat': combat}[nom]().astype(np.float32)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', '-map_metadata', '-1', f'{d}/musique_{nom}.ogg'], input=x.T.tobytes(), check=True)
    print(f'musique_{nom} : {x.shape[1] / SR:.1f} s, énergie {np.sqrt((x ** 2).mean()):.3f}, raccord {np.abs(x[:, 0] - x[:, -1]).max():.3f}')
