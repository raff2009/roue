"""Les formes des grandes scènes : la main qui se fait mordre, la boule vivante, les nuages, le champignon du Colossal.
Main : corps libre de droits MakeHuman (CC0). Le reste est calculé ici. Lancer : python3 outils/scenes/pieces.py [nom ...]"""
import os, sys, math
import numpy as np
I = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [I + '/../decor', I + '/../ennemis']
from base import Forme, ecrire, unit, tube
A = lambda *v: np.array(v, float)

def mailler(champ, bas, haut, pas, cible):
    """Surface d'un champ de distance, puis allégée."""
    from skimage.measure import marching_cubes
    ax = [np.arange(b, h + pas, pas) for b, h in zip(bas, haut)]
    G = np.stack(np.meshgrid(*ax, indexing='ij'), -1); D = champ(G.reshape(-1, 3)).reshape(G.shape[:3])
    P, T, _, _ = marching_cubes(D, 0, spacing=(pas,) * 3); P = P + np.array(bas); T = T[:, ::-1]
    return reduire(P, T, cible)
def reduire(P, T, cible):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new('x'); me.from_pydata(P.tolist(), [], T.tolist()); o = bpy.data.objects.new('x', me); bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, cible / len(T)); e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles()
    P = np.array([v.co[:] for v in e.vertices]); T = np.array([t.vertices[:] for t in e.loop_triangles])
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); vol = (P[T[:, 0]] * n).sum()
    return P, (T if vol > 0 else T[:, ::-1])
def poser(nom, P, T):
    f = Forme(); f.brut(P, T); print(nom, *ecrire(nom, f), 'min', P.min(0).round(2), 'max', P.max(0).round(2))
    v = os.environ.get('VUES')
    if v: np.savez(f'{v}/{nom}.npz', P=P, T=T)
def lisse_min(D, k):
    """Union arrondie de plusieurs volumes."""
    return -np.log(np.exp(-D / k).sum(1)) * k

# --------------------------------------------------------------- La main
def main():
    from humain import base, deformer, macro, tetes, squelette
    P = deformer(macro(muscle=.62, poids=.45)); S, W = squelette(); os_ = tetes(P); G = base()[2]
    par = {n: b['parent'] for n, b in S['bones'].items()}
    garde = [n for n in S['bones'] if n.endswith('.R') and (n.startswith('finger') or n.startswith('metacarpal') or n.startswith('wrist'))]
    # Doigts repliés comme une main qui se crispe ; le pouce reste sorti.
    poignet, majeur, pouce = os_['wrist.R'][0], os_['finger3-1.R'][0], os_['finger1-3.R'][1]
    bas = -unit(majeur - poignet); av = pouce - poignet; av = unit(av - bas * (av @ bas)); cote = np.cross(bas, -av)  # +Y vers le poignet, -Z vers le pouce, +X le dos de la main
    R = np.stack([cote, bas, -av])
    def tourne(axe, a):
        x, y, z = axe; c, s = math.cos(a), math.sin(a); K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]]); return np.eye(3) + s * K + (1 - c) * K @ K
    M = {}
    def mat(n):
        if n in M: return M[n]
        if n not in garde: M[n] = np.eye(4); return M[n]
        p = mat(par[n]); L = np.eye(4); o = os_[n][0]; r = np.eye(3)
        if n.startswith('finger'):
            d, k = int(n[6]), int(n[8])
            if d == 1: r = tourne(av, 0) if k == 1 else tourne(cote, math.radians(-14))
            else: r = tourne(-av, math.radians({1: 34, 2: 52, 3: 34}[k] + (d - 3) * 4) * SENS)
        L[:3, :3] = r; L[:3, 3] = o - r @ o; M[n] = p @ L; return M[n]
    SENS = 1
    def essai():
        Q = np.zeros_like(P); w = np.zeros(len(P))
        for n, l in W.items():
            m = mat(n) if n in garde else np.eye(4)
            for i, k in l: Q[i] += k * (m[:3, :3] @ P[i] + m[:3, 3]); w[i] += k
        return Q, w
    Q, w = essai()
    # Le bon sens de fermeture rapproche le bout des doigts de la paume.
    bout = lambda: (mat('finger3-3.R')[:3, :3] @ os_['finger3-3.R'][1] + mat('finger3-3.R')[:3, 3] - poignet) @ cote
    if bout() > 0: M.clear(); SENS = -1; Q, w = essai()
    pris = np.zeros(len(P)); 
    for n in garde:
        for i, k in W.get(n, []): pris[i] += k
    faces = [[c[0] for c in f] for f in G['body']]; garde_f = [f for f in faces if min(pris[i] for i in f) > .3]
    T = np.array([t for f in garde_f for t in ((f[0], f[1], f[2]), (f[0], f[2], f[3]))]); u, T = np.unique(T, return_inverse=True); T = T.reshape(-1, 3)
    X = (Q[u] - poignet) @ R.T; k = 1 / np.abs(((majeur - poignet) @ R.T)[1]) * .55; X = X * k
    b = ((os_['finger1-2.R'][0] - poignet) @ R.T) * k; print('base du pouce', b.round(3), 'tris', len(T))
    n = np.cross(X[T[:, 1]] - X[T[:, 0]], X[T[:, 2]] - X[T[:, 0]]); T = T if (X[T[:, 0]] * n).sum() > 0 else T[:, ::-1]
    poser('main_mordue', X, T)

# --------------------------------------------------------------- La boule vivante (rayon 1)
def vagues(D, graine, force):
    r = np.random.default_rng(graine); h = np.zeros(len(D))
    for q, a in ((3, .8), (6, 1.), (10, .5)):
        for _ in range(5): h += a * np.sin(D @ unit(r.normal(size=3)) * q + r.uniform(0, 6.28))
    return 1 + force * h / np.abs(h).max()
def boule_vive():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=5, radius=1); m = bpy.context.object.data
    P = np.array([v.co[:] for v in m.vertices]); T = np.array([p.vertices[:] for p in m.polygons]); D = P / np.linalg.norm(P, axis=1)[:, None]
    for i, (g, f) in enumerate(((4, .17), (19, .22)), 1): poser(f'boule_vive{i}', D * vagues(D, g, f)[:, None], T)
def boule_filets():
    """La couche d'énergie : des filets qui courent autour de la boule, plus épais au milieu."""
    r = np.random.default_rng(8); f = Forme()
    for _ in range(20):
        n = unit(r.normal(size=3)); a = unit(np.cross(n, r.normal(size=3))); b = np.cross(n, a); L = r.uniform(1.8, 4.2); t0 = r.uniform(0, 6.28); ph = r.uniform(0, 6.28); w = r.uniform(.12, .3)
        pts, ray = [], []
        for i in range(19):
            u = i / 18; t = t0 + L * u; d = unit(a * math.cos(t) + b * math.sin(t) + n * w * math.sin(ph + t * 3)); pts.append(d * (1.02 + .07 * math.sin(ph + t * 5))); ray.append(max(.002, .042 * math.sin(math.pi * u) ** .8))
        tube(f, pts, ray, n=5)
    P, T = f.tout(); poser('boule_filets', P, T)

# --------------------------------------------------------------- Nuages de dessin animé et champignon
def bourgeons(C, R, r, n, part, bas=None):
    """Ajoute des bourrelets plus petits sur la surface des gros, comme un chou-fleur."""
    C, R = list(map(tuple, C)), list(R); k0 = len(C); fait = 0
    for _ in range(n * 30):
        if fait >= n: break
        k = r.integers(k0); d = unit(r.normal(size=3)); d[1] = abs(d[1]) if bas is not None else d[1]; q = np.array(C[k]) + d * R[k] * .86
        if bas is not None and q[1] < bas: continue
        if any(np.linalg.norm(q - np.array(c)) < e * .8 for m, (c, e) in enumerate(zip(C[:k0], R[:k0])) if m != k): continue
        C.append(tuple(q)); R.append(R[k] * r.uniform(*part)); fait += 1
    return np.array(C), np.array(R)
def boules(C, R, k): return lambda X: lisse_min(np.stack([np.linalg.norm(X - c, axis=1) - q for c, q in zip(C, R)], 1), k)
def nuage(nom, graine, l, h, p, n, cible=1700):
    """Un cumulus : dessous presque plat, dessus en gros bourrelets ronds."""
    r = np.random.default_rng(graine); C, R = [], []
    for i in range(n):
        x = -1 + 2 * (i + .5) / n; haut = max(.25, 1 - abs(x + r.uniform(-.15, .15)) ** 1.5); q = h * (.24 + .3 * haut) * r.uniform(.85, 1.15); q = max(q, l * 1.25 / n)
        C.append((x * l * .86, q * .45, r.uniform(-.25, .25) * p)); R.append(q)
        if haut > .5: C.append((x * l * .8 + r.uniform(-.05, .05), q * .5 + h * .52 * haut, r.uniform(-.2, .2) * p)); R.append(q * r.uniform(.62, .85))
        C.append((x * l * .82, q * .3, (1 if i % 2 else -1) * p * .5 * haut)); R.append(q * .72)
    C, R = bourgeons(C, R, r, 26, (.36, .55), .04); f = boules(C, R, .012)
    P, T = mailler(lambda X: np.maximum(f(X), -X[:, 1]), (-l * 1.4, -.08, -p * 1.5), (l * 1.4, h * 1.7, p * 1.5), .032, cible); poser(nom, P, T)
def nuages():
    nuage('nuage_1', 3, 1, .55, .5, 6); nuage('nuage_2', 12, 1, .42, .45, 7); nuage('nuage_3', 23, .75, .8, .5, 5); nuage('nuage_4', 31, 1, .28, .35, 9, 1300)
def champignon():
    r = np.random.default_rng(5); C, R = [], []
    # Le chapeau : une couronne de bourrelets qui s'enroulent, un dôme au-dessus.
    for i in range(13): a = i / 13 * 6.283 + r.uniform(-.1, .1); C.append((math.cos(a) * .7, r.uniform(-.1, .06), math.sin(a) * .7)); R.append(r.uniform(.24, .33))
    for i in range(9): a = i / 9 * 6.283 + r.uniform(-.2, .2); C.append((math.cos(a) * .46, r.uniform(.2, .32), math.sin(a) * .46)); R.append(r.uniform(.24, .33))
    for i in range(4): a = i / 4 * 6.283; C.append((math.cos(a) * .2, r.uniform(.42, .52), math.sin(a) * .2)); R.append(r.uniform(.22, .28))
    C.append((0, .12, 0)); R.append(.5); C, R = bourgeons(C, R, r, 46, (.4, .62))
    P, T = mailler(boules(C, R, .008), (-1.25, -.6, -1.25), (1.25, 1.0, 1.25), .036, 3200); poser('champignon_tete', P, T)
    # Le pied : une colonne bosselée, évasée en bas (hauteur 1).
    C, R = [], []
    for k in range(9):
        y = k / 8; l = .2 + .16 * (1 - y) ** 3 + .07 * y ** 4
        for i in range(6): a = i / 6 * 6.283 + k * .6 + r.uniform(-.2, .2); C.append((math.cos(a) * l * .62, y, math.sin(a) * l * .62)); R.append(l * r.uniform(.46, .64))
    C, R = bourgeons(C, R, r, 40, (.45, .65)); P, T = mailler(boules(C, R, .005), (-.6, -.3, -.6), (.6, 1.35, .6), .02, 2600); poser('champignon_pied', P, T)
    # La collerette de poussière qui roule au ras du sol.
    C, R = [], []
    for i in range(34): a = i / 34 * 6.283 + r.uniform(-.06, .06); e = r.uniform(.92, 1.06); C.append((math.cos(a) * e, r.uniform(.01, .07), math.sin(a) * e)); R.append(r.uniform(.085, .15))
    for i in range(26): a = i / 26 * 6.283 + r.uniform(-.1, .1); e = r.uniform(.78, .9); C.append((math.cos(a) * e, .02, math.sin(a) * e)); R.append(r.uniform(.05, .1))
    C, R = bourgeons(C, R, r, 60, (.4, .6), .01); f = boules(C, R, .004)
    P, T = mailler(lambda X: np.maximum(f(X), -X[:, 1]), (-1.3, -.03, -1.3), (1.3, .3, 1.3), .018, 4200); poser('collerette', P, T)
def ciel():
    """Le ciel rouge : une coupole vue de dedans, en cinq bandes, de l'horizon au sommet. Rayon 1.
    Roblox limite une pièce à 2048 : chaque bande est une part de 18 degrés, posée vingt fois en tournant."""
    H = [-14, 5, 17, 40, 65, 90]; n = 3
    for b in range(5):
        P, T = [], []; m = 2 if b < 3 else 3
        for i in range(m + 1):
            e = math.radians(H[b] + (H[b+1] - H[b]) * i / m)
            for k in range(n + 1): a = math.radians(18) * (k / n - .5) * 1.004; P.append((math.cos(e) * math.cos(a), math.sin(e), math.cos(e) * math.sin(a)))
        for i in range(m):
            for k in range(n):
                q = [i*(n+1) + k, i*(n+1) + k+1, (i+1)*(n+1) + k+1, (i+1)*(n+1) + k]; T += [(q[0], q[1], q[2])]
                if not (b == 4 and i == m - 1): T += [(q[0], q[2], q[3])]
        P, T = np.array(P), np.array(T); c = P[T].mean(1); nn = np.cross(P[T[:,1]] - P[T[:,0]], P[T[:,2]] - P[T[:,0]])
        T[(nn * c).sum(1) > 0] = T[(nn * c).sum(1) > 0][:, [0, 2, 1]] # tournées vers le centre
        poser(f'ciel_{b + 1}', P, T)
if __name__ == '__main__':
    F = dict(main=main, boule_vive=boule_vive, boule_filets=boule_filets, nuages=nuages, champignon=champignon, ciel=ciel)
    for n in sys.argv[1:] or F: F[n]()
