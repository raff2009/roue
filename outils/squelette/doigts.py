# Mesure le premier morceau de chaque doigt sur chaque titan : où poser une plaque durcie, et à quelle largeur.
# Usage : python3 doigts.py sortie.luau dossier_pret…    (dossier_pret : fichiers .npz et .json écrits par livrer.py)
import sys, json, glob, os; import numpy as np
from titans import NOMS
sortie, D = sys.argv[1], [a for a in sys.argv[2:] if a != '-v']; LONGS = ('index', 'majeur', 'annulaire', 'auriculaire')
u = lambda v: v / max(np.linalg.norm(v), 1e-9)
L = ['--!strict', "-- Le dos de chaque doigt, mesuré sur tes modèles (fichier écrit par outils/squelette/doigts.py, ne pas modifier à la main).",
     "-- Par doigt : centre de la plaque, sens du doigt, sens vers l'extérieur (comptés depuis l'articulation, en part de la taille), puis largeur et longueur.", 'local V = Vector3.new', 'local D: { [string]: { [string]: { any } } } = {']
def semer(P, T, w, seuil=.2, k=200):
    """Des points partout sur la peau tenue par un os : même un doigt fait de six triangles donne une vraie mesure."""
    t = T[w[T].max(1) > seuil]
    if not len(t): return np.zeros((0, 3))
    h = np.random.default_rng(1).dirichlet([1, 1, 1], (len(t), k)); q = np.einsum('tsk,tkx->tsx', h, P[t]).reshape(-1, 3); wq = np.einsum('tsk,tk->ts', h, w[t]).reshape(-1); return q[wq > min(.5, wq.max() * .7)]
v = lambda t, e=4: 'V(' + ', '.join(f'{x:.{e}f}'.rstrip('0').rstrip('.') for x in t) + ')'
for f in sorted(sum((glob.glob(d + '/*.npz') for d in D), []), key=os.path.basename):
    n = os.path.basename(f)[:-4]; z = np.load(f); j = json.load(open(f[:-4] + '.json')); P, J, W, T = z['P'], z['J'], z['W'], z['T'].reshape(-1, 3)
    if n == 'machoire': continue
    fins, axes = j['fins'], j['axes']; L.append(f'\t{n} = {{'); poids = lambda os_: (W * np.isin(J, [NOMS.index(o) for o in os_])).sum(1)
    for c in 'GD':
        A = {d: np.array(fins[f'{d}1{c}']) for d in LONGS + ('pouce',)}; B = {d: np.array(fins[f'{d}2{c}']) for d in LONGS + ('pouce',)}
        axe = u(sum(np.array(axes[f'{d}1{c}']) for d in LONGS)); long = sum(B[d] - A[d] for d in LONGS) / 4; pas = np.linalg.norm(long); long = u(long - axe * (long @ axe)); dos = u(np.cross(long, axe))
        q = semer(P, T, poids([f'{d}1{c}' for d in LONGS])); x = q @ axe; x0, x1 = np.quantile(x, [.015, .985]); s = 1 if (A['auriculaire'] - A['index']) @ axe > 0 else -1; bord = np.linspace(x0, x1, 5)[::s]
        # Les doigts sont côte à côte : quatre bandes égales, de l'index à l'auriculaire.
        for i, d in enumerate(LONGS):
            a, b = sorted(bord[i:i + 2]); g = q[(x > a) & (x < b)] - A[d]; g = g if len(g) > 40 else q - A[d]; y, h = g @ long, g @ dos; m = (a + b) / 2 - A[d] @ axe; coeur = np.abs(g @ axe - m) < (b - a) * .3; coeur = coeur if coeur.sum() > 20 else np.ones(len(g), bool)
            y0 = np.quantile(y, .04); y1 = min(np.quantile(y, .96), y0 + max(pas * 1.35, (b - a) * 1.7)); mi = coeur & (y > y0 + (y1 - y0) * .25) & (y < y0 + (y1 - y0) * .75); haut = np.quantile(h[mi if mi.sum() > 20 else coeur], .93)
            L.append(f"\t\t{d}{c} = {{ {v(axe * m + long * (y0 + y1) / 2 + dos * haut)}, {v(long, 3)}, {v(dos, 3)}, {(b - a):.4f}, {y1 - y0:.4f} }},")
            if '-v' in sys.argv and n in ('assaillant', 'marteau'): print(n, d + c, len(g), 'large', round(b - a, 4), 'long', round(y1 - y0, 4), 'dos', round(haut, 4))
        w = poids([f'pouce2{c}']); q = semer(P, T, w) - B['pouce']; axe = u(np.array(axes[f'pouce2{c}'])); long = np.array(fins[f'pouce3{c}']) - B['pouce']; long = u(long - axe * (long @ axe)); dos = u(np.cross(long, axe))
        if len(q) > 50:
            x, y, h = q @ axe, q @ long, q @ dos; m = np.median(x); la = min(np.quantile(x, .94) - np.quantile(x, .06), abs(bord[1] - bord[0]) * 1.2); y0, y1 = np.quantile(y, [.08, .92]); y1 = min(y1, y0 + la * 1.6)
            L.append(f"\t\tpouce{c} = {{ {v(axe * m + long * (y0 + y1) / 2 + dos * np.quantile(h[np.abs(x - m) < la * .4], .9))}, {v(long, 3)}, {v(dos, 3)}, {la:.4f}, {y1 - y0:.4f} }},")
        else: print(n, 'pouce' + c, 'sans mesure')
    L.append('\t},')
open(sortie, 'w').write('\n'.join(L + ['}', 'return D', '']))
