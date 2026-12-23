"""Fabrique tous les bruitages du jeu, sans aucun enregistrement : tout est calculé ici.
Utilisation : python3 outils/sons/bruitages.py assets/sons [nom]   (demande numpy, scipy et ffmpeg)"""
import subprocess, sys, zlib
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
R = np.random.default_rng(7)

def t(d): return np.arange(int(SR * d)) / SR
def bruit(d): return R.standard_normal(int(SR * d))
def filtre(x, bas=None, haut=None, ordre=2):
    if haut: x = sosfilt(butter(ordre, min(haut, SR / 2.1), 'low', fs=SR, output='sos'), x)
    if bas: x = sosfilt(butter(ordre, bas, 'high', fs=SR, output='sos'), x)
    return x
def env(d, a, r, courbe=1.0):
    """attaque a (s), puis chute exponentielle de constante r (s)"""
    k = t(d); e = np.minimum(1, k / max(a, 1e-4)) ** courbe * np.exp(-np.maximum(0, k - a) / r)
    n = int(0.006 * SR); e[-n:] *= np.linspace(1, 0, n); return e
def balaye(x, f0, f1, q=1.2, courbe=1.0):
    """filtre passe-bande qui glisse de f0 à f1 (filtre d'état, échantillon par échantillon par blocs)"""
    n = len(x); y = np.zeros(n); lo = bd = 0.0
    f = f0 * (f1 / f0) ** (np.linspace(0, 1, n) ** courbe); g = 2 * np.sin(np.pi * np.minimum(f, SR / 7) / SR); d = 1 / q
    for i in range(n):
        lo += g[i] * bd; hi = x[i] - lo - d * bd; bd += g[i] * hi; y[i] = bd
    return y
def glisse(d, f0, f1, tau):
    """sinus dont la hauteur tombe de f0 vers f1"""
    f = f1 + (f0 - f1) * np.exp(-t(d) / tau); return np.sin(2 * np.pi * np.cumsum(f) / SR)
def metal(d, f, partiels, r, brillance=0.7):
    """corps métallique : partiels qui ne sont pas en harmonie"""
    y = np.zeros(int(SR * d)); k = t(d)
    for i, p in enumerate(partiels):
        y += brillance ** i * np.sin(2 * np.pi * f * p * k + R.uniform(0, 6)) * np.exp(-k / (r / (1 + 0.45 * i)))
    return y
def piece(x, taille=0.9, clair=3200, part=0.3):
    """réverbération : bruit filtré qui s'éteint"""
    n = int(SR * taille); q = R.standard_normal(n) * np.exp(-np.arange(n) / SR / (taille / 5)); q = filtre(q, 120, clair)
    q /= np.sqrt((q ** 2).sum()); m = fftconvolve(np.concatenate([x, np.zeros(n)]), q)[:len(x) + n]
    s = np.concatenate([x, np.zeros(n)]) + part * m
    n2 = int(0.05 * SR); s[-n2:] *= np.linspace(1, 0, n2); return s
def mele(*l):
    n = max(int(d * SR) + len(x) for d, x in l); y = np.zeros(n)
    for d, x in l: i = int(d * SR); y[i:i + len(x)] += x
    return y
def sature(x, k): return np.tanh(x * k) / np.tanh(k)
def norme(x): return x / (np.abs(x).max() + 1e-9)
def boucle(x, fondu=0.4):
    """raccorde la fin au début, sans clic"""
    n = int(fondu * SR); a = np.linspace(0, 1, n); y = x[n:].copy(); y[-n:] = y[-n:] * np.sqrt(1 - a) + x[:n] * np.sqrt(a); return y

S = {}
def son(f): S[f.__name__] = f; return f

# ----- équipement
@son
def cable_part():
    souffle = balaye(bruit(.26), 900, 4200, 1.6) * env(.26, .008, .07)
    claque = filtre(bruit(.05), 1500, 9000) * env(.05, .001, .008)
    acier = metal(.3, 1480, [1, 1.51, 2.27, 3.1], .05) * .35
    return mele((0, claque * .9), (0, glisse(.09, 260, 90, .02) * env(.09, .001, .03)), (.004, souffle * 1.1), (.01, acier))
@son
def cable_accroche():
    choc = glisse(.12, 330, 120, .018) * env(.12, .001, .03)
    pointe = metal(.45, 2150, [1, 1.34, 1.92, 2.71, 3.6], .11) * env(.45, .001, .2)
    return piece(mele((0, choc), (0, filtre(bruit(.06), 900, 7000) * env(.06, .001, .012)), (.002, pointe * .45)), .35, 5000, .18)
@son
def cable_retour():
    d = .34; r = balaye(bruit(d), 2600, 900, 2.2) * env(d, .03, .12)
    cli = np.zeros(int(SR * d)); p = 0.0
    while p < d - .03:
        i = int(p * SR); c = metal(.02, 3400, [1, 1.7, 2.6], .004); cli[i:i + len(c)] += c * (1 - p / d); p += .014 + p * .03
    return mele((0, r * .7), (0, cli * .5), (d - .03, metal(.08, 900, [1, 1.6], .02) * .6))
@son
def decrochage_parfait():
    y = mele(*[(i * .045, np.sin(2 * np.pi * f * t(.5)) * env(.5, .002, .12) + .3 * np.sin(2 * np.pi * f * 2.01 * t(.5)) * env(.5, .001, .05)) for i, f in enumerate((587.3, 880, 1174.7))])
    return piece(y, .5, 6000, .25)
@son
def gaz():
    x = filtre(bruit(2.6), 700, 7500) + .5 * filtre(bruit(2.6), 180, 520); k = t(2.6)
    return boucle(x * (1 + .12 * np.sin(2 * np.pi * 31 * k) + .06 * filtre(bruit(2.6), None, 9) * 8), .5)
@son
def vent():
    k = t(6.5); a = filtre(bruit(6.5), 90, 700); b = balaye(bruit(6.5), 520, 640, 3); m = 1 + .3 * np.sin(2 * np.pi * k / 3) + .18 * np.sin(2 * np.pi * k / 1.3 + 1)
    return boucle((a + .5 * b) * m, .5)
@son
def saut(): return mele((0, filtre(bruit(.16), 250, 1800) * env(.16, .012, .04)), (0, glisse(.14, 150, 90, .04) * env(.14, .004, .04) * .7))
@son
def double_saut(): return mele((0, balaye(bruit(.34), 600, 3000, 1.1) * env(.34, .012, .1)), (0, glisse(.12, 220, 80, .03) * env(.12, .001, .035)))
@son
def reception(): return mele((0, glisse(.22, 130, 52, .035) * env(.22, .001, .06) * 1.2), (0, filtre(bruit(.18), 160, 1400) * env(.18, .001, .03)), (.03, metal(.2, 1700, [1, 1.44, 2.3], .035) * .12))
@son
def glissade():
    d = .75; k = t(d); grain = filtre(bruit(d), 350, 3400) * (.6 + .4 * np.abs(filtre(bruit(d), None, 60)) * 6)
    return grain * np.minimum(1, k / .03) * np.exp(-k / .28)
@son
def caisse(): return mele((0, glisse(.12, 200, 110, .02) * env(.12, .001, .03)), (0, filtre(bruit(.1), 400, 3500) * env(.1, .001, .02)), (.1, metal(.3, 1250, [1, 1.5, 2.4], .06) * .4), (.2, balaye(bruit(.4), 1500, 4500, 1.4) * env(.4, .05, .1) * .5))

# ----- lames
def tranche(d, f0, f1, r): return balaye(bruit(d), f0, f1, 1.8, .6) * env(d, d * .22, r, 2)
@son
def lame(): return mele((0, tranche(.24, 1200, 5200, .045)), (.012, tranche(.24, 900, 3800, .05) * .7), (.02, metal(.2, 3300, [1, 1.6, 2.2], .03) * .07))
@son
def lame_touche():
    chair = filtre(bruit(.2), 180, 2100) * env(.2, .002, .05)
    return mele((0, chair), (0, glisse(.16, 190, 62, .03) * env(.16, .001, .05) * 1.1), (0, tranche(.18, 2500, 6000, .03) * .7), (.004, metal(.35, 2700, [1, 1.5, 2.2, 3.1], .07) * .16))
@son
def lame_rebond(): return piece(mele((0, metal(.8, 1830, [1, 1.41, 2.13, 2.9, 3.77], .2) * .8), (0, filtre(bruit(.05), 2000, 12000) * env(.05, .001, .009)), (0, glisse(.08, 400, 180, .02) * env(.08, .001, .02) * .6)), .5, 7000, .22)
@son
def lame_change(): return mele((0, balaye(bruit(.22), 2200, 5200, 2.6) * env(.22, .05, .06) * .8), (.16, metal(.3, 1650, [1, 1.5, 2.6], .05) * .6), (.17, filtre(bruit(.04), 1500, 8000) * env(.04, .001, .008)), (.4, metal(.5, 2350, [1, 1.33, 2.1, 2.9], .13) * .5), (.39, filtre(bruit(.04), 1800, 9000) * env(.04, .001, .007) * .8))
@son
def nuque_tranchee():
    coup = glisse(.7, 170, 38, .06) * env(.7, .001, .2) * 1.4
    y = mele((0, tranche(.2, 2200, 7000, .035) * .9), (.015, sature(coup, 2)), (.015, filtre(bruit(.3), 150, 1800) * env(.3, .001, .07)), (.02, metal(.9, 1320, [1, 1.52, 2.24, 3.05], .22) * .22), (.06, balaye(bruit(.8), 2600, 500, 1.0) * env(.8, .05, .22) * .5))
    return piece(y, 1.1, 3500, .3)
@son
def degats(): return mele((0, sature(glisse(.24, 150, 55, .04) * env(.24, .001, .07), 2)), (0, filtre(bruit(.14), 200, 1600) * env(.14, .001, .03)))

# ----- titans
def grave(d, f, seuil=700, souffle=.4):
    """voix énorme : corde basse irrégulière à travers un grand corps"""
    k = t(d); vib = 1 + .035 * filtre(bruit(d), None, 7) * 12 + .02 * np.sin(2 * np.pi * 5.2 * k); ph = np.cumsum(f * vib) / SR
    corde = 2 * (ph % 1) - 1 + .6 * (2 * ((ph * .503) % 1) - 1); rauque = 1 + .5 * np.sign(np.sin(2 * np.pi * ph * .5)) * .6
    x = corde * rauque + souffle * bruit(d); y = np.zeros(len(x))
    for f0, q, g in ((190, 2, 1), (430, 3, .8), (820, 4, .45), (1500, 4, .2)): y += g * balaye(x, f0 * 1.08, f0 * .9, q)
    return filtre(y, 35, seuil * 3)
@son
def pas_titan(): return piece(mele((0, sature(glisse(.6, 95, 30, .05) * env(.6, .002, .17), 2.4) * 1.3), (0, filtre(bruit(.35), 60, 700) * env(.35, .002, .08)), (.04, filtre(bruit(.5), 300, 1600) * env(.5, .02, .1) * .18)), .9, 900, .3)
@son
def coup_titan(): return piece(mele((0, sature(glisse(.7, 130, 34, .045) * env(.7, .001, .2), 3) * 1.3), (0, filtre(bruit(.4), 90, 1500) * env(.4, .001, .09)), (.05, filtre(bruit(.8), 250, 2600) * env(.8, .02, .2) * .3)), 1.1, 1600, .32)
@son
def cri_titan():
    d = 2.3; k = t(d); f = 62 + 34 * np.sin(np.pi * np.minimum(1, k / 1.5)) ** 1.5; y = grave(d, f, 900, .5) * np.minimum(1, k / .16) * np.minimum(1, (d - k) / .8) ** 1.3
    return piece(sature(norme(y), 2.2), 2.2, 2200, .45)
@son
def effondrement():
    y = [(0, sature(glisse(1.4, 88, 26, .12) * env(1.4, .004, .4), 2.6) * 1.3), (0, filtre(bruit(1.6), 50, 900) * env(1.6, .01, .4))]
    for i in range(16): d = R.uniform(.05, 1.3); y.append((d, filtre(bruit(.14), 200, R.uniform(900, 2600)) * env(.14, .001, .03) * R.uniform(.2, .5) * (1.4 - d)))
    return piece(mele(*y), 1.6, 1300, .35)
@son
def maison_brisee():
    y = [(0, sature(glisse(.9, 120, 34, .06) * env(.9, .001, .22), 2.4)), (0, filtre(bruit(1.1), 120, 2400) * env(1.1, .003, .25))]
    for i in range(34):
        d = R.uniform(0, 1.2) ** 1.3; bois = metal(.12, R.uniform(280, 900), [1, 2.4, 4.1], .02) if i % 2 else filtre(bruit(.1), 500, 4000) * env(.1, .001, .018)
        y.append((d, bois * R.uniform(.15, .55) * (1.5 - d)))
    return piece(mele(*y), .9, 2600, .22)
@son
def vapeur():
    d = 1.7; k = t(d); return (filtre(bruit(d), 1400, 9500) + .5 * balaye(bruit(d), 700, 2200, 1.2)) * np.minimum(1, k / .08) * np.exp(-np.maximum(0, k - .5) / .4)
@son
def explosion():
    d = 4.2; y = mele((0, sature(glisse(d, 80, 19, .35) * env(d, .004, 1.3), 3.4) * 1.5), (0, filtre(bruit(d), 25, 520) * env(d, .006, 1.0) * 1.3), (0, filtre(bruit(.9), 300, 6000) * env(.9, .001, .16) * .9), (.25, balaye(bruit(3.6), 1500, 120, .8) * env(3.6, .2, 1.0) * .8))
    return piece(sature(norme(y), 1.7), 2.6, 1500, .4)
@son
def cristaux():
    y = [(R.uniform(0, .5) ** 1.4, metal(.5, R.uniform(1900, 5200), [1, 1.62, 2.5], R.uniform(.05, .14)) * R.uniform(.12, .35)) for _ in range(26)]
    return piece(mele((0, filtre(bruit(.3), 1500, 9000) * env(.3, .002, .06) * .6), *y), .8, 8000, .3)

# ----- lieux
@son
def cloche():
    f = 196; k = t(5.5); y = sum(g * np.sin(2 * np.pi * f * p * k + R.uniform(0, 6)) * np.exp(-k / r) for p, g, r in ((.5, .6, 2.6), (1, .8, 2.1), (1.19, .6, 1.5), (1.5, .4, 1.2), (2, .5, .9), (2.51, .28, .6), (2.99, .22, .45), (4.07, .16, .3)))
    return piece(mele((0, y), (0, filtre(bruit(.03), 800, 5000) * env(.03, .001, .006))), 2.4, 2800, .35)

# ----- transformation
@son
def serum_souffle():
    d = 2.6; k = t(d); a = np.exp(-((k - .55) / .3) ** 2); b = np.exp(-((k - 1.75) / .42) ** 2)
    return balaye(bruit(d), 900, 1000, 2) * a * .8 + balaye(bruit(d), 700, 420, 1.6) * b
@son
def serum_declic(): return mele((0, metal(.1, 2600, [1, 1.7, 2.9], .012)), (0, filtre(bruit(.02), 2000, 11000) * env(.02, .0005, .003)), (.07, metal(.12, 1500, [1, 1.6, 2.7], .02) * .8), (.09, balaye(bruit(.35), 3500, 6500, 2) * env(.35, .01, .08) * .4))
@son
def serum_coeur():
    b = lambda f: sature(glisse(.34, f, f * .5, .05) * env(.34, .006, .075), 2)
    return filtre(mele((0, b(92)), (.23, b(74) * .75), (.6, np.zeros(200))), None, 420)
@son
def serum_sceau(): return piece(mele((0, filtre(bruit(.08), 1200, 12000) * env(.08, .001, .014)), *[(R.uniform(0, .1), metal(.7, R.uniform(1700, 4300), [1, 1.55, 2.4], .12) * .3) for _ in range(9)], (.02, glisse(.4, 300, 60, .05) * env(.4, .002, .1))), 1.0, 7000, .35)
@son
def serum_eclair():
    d = 3.2; crac = np.zeros(int(SR * .5))
    for _ in range(46):
        i = int(R.uniform(0, .34) ** 1.5 * SR); c = filtre(bruit(.03), 700, 14000) * env(.03, .0004, .005) * R.uniform(.3, 1); crac[i:i + len(c)] += c[:len(crac) - i]
    y = mele((0, crac * 1.2), (.01, sature(glisse(d, 110, 24, .16) * env(d, .002, .8), 3.2) * 1.4), (.02, filtre(bruit(d), 35, 700) * env(d, .01, .75)))
    return piece(sature(norme(y), 1.8), 2.6, 1800, .45)
@son
def serum_gronde():
    d = 3.0; k = t(d); y = sature(np.sin(2 * np.pi * np.cumsum(28 + 26 * (k / d) ** 2) / SR), 2.5) + .7 * filtre(bruit(d), 30, 260) * 3 + .25 * filtre(bruit(d), 300, 1500) * (.4 + .6 * (R.random(len(k)) > .996).astype(float))
    return y * (k / d) ** 1.4 * np.minimum(1, (d - k) / .05)

# ----- interface
@son
def ui_survol(): return np.sin(2 * np.pi * 1320 * t(.06)) * env(.06, .002, .012) * .6 + filtre(bruit(.06), 3000, 9000) * env(.06, .001, .004) * .3
@son
def ui_clic(): return mele((0, glisse(.09, 900, 420, .012) * env(.09, .001, .02)), (0, filtre(bruit(.03), 1500, 9000) * env(.03, .0005, .004) * .7), (.012, metal(.12, 2100, [1, 1.5], .02) * .25))
@son
def ui_recompense(): return piece(mele((0, glisse(.18, 240, 90, .03) * env(.18, .001, .05) * .8), *[(i * .03, (np.sin(2 * np.pi * f * t(.9)) + .25 * np.sin(2 * np.pi * f * 2.76 * t(.9))) * env(.9, .002, .22) * .4) for i, f in enumerate((440, 659.3, 880))]), .9, 6500, .3)
@son
def ui_victoire():
    def cuivre(f, d, g):
        k = t(d); x = sum(np.sin(2 * np.pi * f * h * k * (1 + dt)) / h ** 1.1 for h in range(1, 11) for dt in (-.0016, .0019)); return filtre(sature(norme(x), 1.4), 70, 2600) * np.minimum(1, k / .05) * np.minimum(1, (d - k) / (d * .5)) * g
    y = [(q, cuivre(f, d, .5)) for q, d, l in ((0, .34, (146.8, 220)), (.34, .3, (174.6, 261.6)), (.62, 2.4, (220, 293.7, 440))) for f in l]
    y += [(q, sature(glisse(.9, 120, 48, .05) * env(.9, .001, .25), 2) * .9) for q in (0, .34, .62)]
    return piece(mele(*y), 2.2, 3200, .4)

NIVEAU = {'gaz': .5, 'vent': .5, 'ui_survol': .4, 'ui_clic': .55, 'saut': .6, 'glissade': .6, 'cable_retour': .6}
def ecrire(nom, x, dossier, ):
    x = norme(filtre(np.asarray(x, float), 24)) * NIVEAU.get(nom, .89)
    if nom not in ('gaz', 'vent'): n = 60; x[:n] *= np.linspace(0, 1, n) ** .5
    p = subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', '-map_metadata', '-1', f'{dossier}/{nom}.ogg'], input=x.astype(np.float32).tobytes())
    return p.returncode, len(x) / SR, float(np.sqrt((x ** 2).mean()))

if __name__ == '__main__':
    for nom, f in S.items():
        if len(sys.argv) > 2 and nom not in sys.argv[2:]: continue
        R = np.random.default_rng(zlib.crc32(nom.encode()))
        c, d, r = ecrire(nom, f(), sys.argv[1]); print(f'{nom:20s} {d:5.2f} s  énergie {r:.3f}', '' if c == 0 else 'ERREUR')
