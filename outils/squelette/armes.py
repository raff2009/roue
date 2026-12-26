# Les plaques durcies du Titan Assaillant (cinq formes, toutes différentes) et l'épée du Titan Marteau d'armes en trois morceaux : poignée, garde, lame.
# Usage : python3 armes.py            (écrit les formes « objet_plaque_1… » et « objet_arme_poignee, garde, lame »)
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../decor'))
import numpy as np
from base import Forme, ecrire
from parures_outils import vif
V = np.array
def ranger(nom, P, T, angle=38):
    P, T = vif(V(P, float), V(T), angle); f = Forme(); f.brut(P, T); print(nom, *ecrire(nom, f), 'taille', np.ptp(P, 0).round(3))
def sens(P, T, c):
    P, T = V(P, float), V(T); n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); m = P[T].mean(1) - c; T[(n * m).sum(1) < 0] = T[(n * m).sum(1) < 0][:, ::-1]; return P, T
# ---------------------------------------------------------------- plaques : largeur X et longueur Y de -0,5 à 0,5, épaisseur de 0 (contre la peau) à 1
def plaque(k):
    h = np.random.default_rng(40 + k); N = 30; an = np.arange(N) / N * 2 * np.pi; c, s = np.cos(an), np.sin(an)
    e = [4.2, 5, 3.6, 4.6, 5.4][k]; r = (np.abs(c) ** e + np.abs(s) ** e) ** (-1 / e)                                  # un rectangle aux coins ronds
    r *= 1 + .035 * np.sin(2 * an + h.uniform(0, 6)) + .03 * np.sin(3 * an + h.uniform(0, 6)) + h.normal(0, .012, N)     # un peu déformé
    for _ in range(3):                                                                                                   # bords usés : de petits éclats partis
        i = h.integers(N); r[i] *= h.uniform(.86, .94); r[(i + 1) % N] *= h.uniform(.93, .98)
    biais, fuite = h.uniform(-.09, .09), h.uniform(-.1, .1); P, T = [], []
    X = lambda q: (.5 * q * r * c * (1 + fuite * s), .5 * q * r * s)
    a1, a2, creux = h.uniform(0, 6, 3), h.uniform(2, 4, 3), h.uniform(-.35, .35, 2)
    def haut(x, y): return .9 - .55 * (x * x * 2.2) + .05 * sum(np.sin(a2[i] * 2.3 * (x * np.cos(a1[i]) + y * np.sin(a1[i])) + a1[i]) for i in range(3)) - .1 * np.exp(-((x * .8 + y * .6 - creux[0]) / .035) ** 2)
    for q, bas in ((1, 0.), (1.02, .22), (.985, .48), (.9, .74), (.72, None), (.4, None)):
        x, y = X(q); z = haut(x, y) if bas is None else np.minimum(haut(x, y) * (.98 if bas > .7 else 1), bas); P += [(x[i] + biais * y[i], y[i], z[i]) for i in range(N)]
    P.append((0, 0, haut(0, 0))); P.append((0, 0, 0)); m = 6
    for a in range(m - 1):
        for i in range(N): p, q, u, w = a * N + i, a * N + (i + 1) % N, (a + 1) * N + i, (a + 1) * N + (i + 1) % N; T += [(p, q, u), (q, w, u)]
    T += [((m - 1) * N + i, (m - 1) * N + (i + 1) % N, m * N) for i in range(N)] + [((i + 1) % N, i, m * N + 1) for i in range(N)]
    return sens(P, T, V([0, 0, .35]))
for k in range(5): ranger(f'plaque_{k + 1}', *plaque(k), angle=30)
# ---------------------------------------------------------------- épée : longueur totale 1. Chaque morceau a son origine à sa base, il pousse vers +Y
def tour(profil, n=14, ex=1, ez=1):
    P, T = [], []
    for y, r in profil: P += [(np.cos(a) * r * ex, y, np.sin(a) * r * ez) for a in np.arange(n) / n * 2 * np.pi]
    m = len(profil)
    for a in range(m - 1):
        for i in range(n): p, q, u, w = a * n + i, a * n + (i + 1) % n, (a + 1) * n + i, (a + 1) * n + (i + 1) % n; T += [(p, q, u), (q, w, u)]
    P += [(0, profil[0][0], 0), (0, profil[-1][0], 0)]; T += [(i, (i + 1) % n, m * n) for i in range(n)] + [((m - 1) * n + i, (m - 1) * n + (i + 1) % n, m * n + 1) for i in range(n)]
    return P, T
def coller(*L):
    P, T = [], []
    for p, t in L: b = len(P); P += [tuple(x) for x in p]; T += [tuple(i + b for i in f) for f in t]
    return P, T
def oriente(P, T): # chaque morceau est convexe ou presque : ses faces regardent dehors
    P, T = V(P, float), V(T); ax = V([0, 1, 0]); n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); c = P[T].mean(1); y0, y1 = P[:, 1].min(), P[:, 1].max(); o = np.stack([0 * c[:, 0], np.clip(c[:, 1], y0 + (y1 - y0) * .1, y1 - (y1 - y0) * .1), 0 * c[:, 0]], 1); T[(n * (c - o)).sum(1) < 0] = T[(n * (c - o)).sum(1) < 0][:, ::-1]; return P, T
# Poignée : pommeau à facettes, manche fin aux anneaux à peine marqués.
R = .0125; anneaux = [(y, R * (1.0 if i % 2 else 1.13)) for i, y in enumerate(np.linspace(.034, .176, 15))]
ranger('arme_poignee', *oriente(*coller(oriente(*tour([(0, .008), (.006, .0185), (.018, .022), (.029, .0165), (.034, .0118)], 10)), oriente(*tour(anneaux, 12)))), angle=28)
# Garde : deux bras qui se relèvent en pointe, un cœur taillé au milieu.
def garde():
    P, T = [], []; xs = np.linspace(-1, 1, 25); n = 8
    for x in xs:
        a = abs(x); y = .004 + .036 * a ** 2.2; h = .0135 * (1 - a ** 3) + .0012; e = .0125 * (1 - .75 * a ** 2) + .0012; k = 1 + .75 * np.exp(-(a / .16) ** 2)
        P += [(x * .092, y + np.sin(t) * h * k, np.cos(t) * e * k) for t in np.arange(n) / n * 2 * np.pi]
    for a in range(len(xs) - 1):
        for i in range(n): p, q, u, w = a * n + i, a * n + (i + 1) % n, (a + 1) * n + i, (a + 1) * n + (i + 1) % n; T += [(p, q, u), (q, w, u)]
    P += [(-.0935, .0405, 0), (.0935, .0405, 0)]; m = len(xs); T += [((i + 1) % n, i, m * n) for i in range(n)] + [((m - 1) * n + i, (m - 1) * n + (i + 1) % n, m * n + 1) for i in range(n)]
    P, T = V(P), V(T); q = P[T]; n_ = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]); c = q.mean(1); o = np.stack([c[:, 0], .004 + .036 * (np.abs(c[:, 0]) / .092) ** 2.2, 0 * c[:, 0]], 1); bout = np.abs(c[:, 0]) > .0915; o[bout] = [0, .02, 0]; T[(n_ * (c - o)).sum(1) < 0] = T[(n_ * (c - o)).sum(1) < 0][:, ::-1]; return P, T
ranger('arme_garde', *garde(), angle=34)
# Lame : arête au milieu, deux gorges, tranchants droits, longue pointe. Hauteur 1 : elle s'allonge jusqu'à la pointe.
def lame():
    P, T = [], []; ys = list(np.linspace(0, .86, 9)) + [.92, .965, .99]; sec = [(-1, 0), (-.72, .42), (-.34, .62), (-.16, .46), (0, .8), (.16, .46), (.34, .62), (.72, .42), (1, 0)]; tourne = sec + [(-x, -z) for x, z in sec[1:-1]]; n = len(tourne)
    for y in ys:
        l = .036 * (1 - .22 * y) * (1 if y < .84 else max(.03, 1 - ((y - .84) / .16) ** 1.5)); e = .0135 * (1 - .45 * y) * (1 if y < .84 else max(.08, 1 - ((y - .84) / .16) ** 2)); P += [(x * l, y, z * e) for x, z in tourne]
    for a in range(len(ys) - 1):
        for i in range(n): p, q, u, w = a * n + i, a * n + (i + 1) % n, (a + 1) * n + i, (a + 1) * n + (i + 1) % n; T += [(p, q, u), (q, w, u)]
    P += [(0, 0, 0), (0, 1, 0)]; m = len(ys); T += [(i, (i + 1) % n, m * n) for i in range(n)] + [((m - 1) * n + i, (m - 1) * n + (i + 1) % n, m * n + 1) for i in range(n)]
    P, T = V(P), V(T); q = P[T]; n_ = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]); c = q.mean(1); o = c * V([.2, 1, 0]); bas, ht = c[:, 1] < 1e-6, T.max(1) == m * n + 1; o[bas] = [0, .1, 0]; o[ht] = [0, .9, 0]; T[(n_ * (c - o)).sum(1) < 0] = T[(n_ * (c - o)).sum(1) < 0][:, ::-1]; return P, T
ranger('arme_lame', *lame(), angle=14)
