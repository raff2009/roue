# Découpe les modèles « lames-pistolets », « équipement d'acier clair » et « marteau » en pièces que le jeu peut casser, jeter, tordre ou faire pousser.
# Usage : python3 parures.py dossier_npz    (npz : P sommets, T triangles ; écrits par fbx.py)
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../decor'))
import numpy as np, bpy, bmesh
from base import Forme, ecrire
D = sys.argv[1]; V = np.array
def lire(n): d = np.load(f'{D}/{n}.npz'); return d['P'].astype(float), d['T'].astype(int)
def couper(P, T, plans, cible):
    """Garde ce qui est du côté positif de chaque plan (point, normale), referme les coupes, allège, et sépare les arêtes vives."""
    bpy.ops.wm.read_factory_settings(use_empty=True); m = bpy.data.meshes.new('m'); m.from_pydata(P.tolist(), [], T.tolist()); b = bmesh.new(); b.from_mesh(m); bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5 * np.ptp(P, 0).max())
    for p, n in plans:
        r = bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=p, plane_no=n, clear_inner=True); e = [x for x in r['geom_cut'] if isinstance(x, bmesh.types.BMEdge)]
        if e: bmesh.ops.holes_fill(b, edges=e, sides=0)
    bmesh.ops.triangulate(b, faces=b.faces[:]); b.to_mesh(m); o = bpy.data.objects.new('o', m); bpy.context.scene.collection.objects.link(o)
    d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, cible / max(1, len(m.polygons))); d.use_collapse_triangulate = True
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); return V([v.co[:] for v in e.vertices]), V([t.vertices[:] for t in e.loop_triangles])
def vif(P, T, angle=38):
    """Un sommet par côté d'une arête vive : la lumière reste franche sur les bords."""
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12); c = np.cos(np.radians(angle)); de = {}; ar = {}
    for i, t in enumerate(T):
        for k in range(3): de.setdefault(t[k], []).append(i); ar.setdefault(tuple(sorted((t[k], t[(k + 1) % 3]))), []).append(i)
    Q, U = [], T.copy()
    for s, fs in de.items():
        g = {f: f for f in fs}
        def r(x):
            while g[x] != x: x = g[x]
            return x
        for f in fs:
            for k in range(3):
                a, b = T[f][k], T[f][(k + 1) % 3]
                if s in (a, b):
                    for h in ar[tuple(sorted((a, b)))]:
                        if h != f and n[f] @ n[h] > c: g[r(f)] = r(h)
        num = {}
        for f in fs:
            q = r(f)
            if q not in num: num[q] = len(Q); Q.append(P[s])
            U[f][T[f] == s] = num[q]
    return V(Q), U
def ranger(nom, P, T, k=1.0):
    P, T = vif(P, T); f = Forme(); f.brut(P * k, T); print(nom, *ecrire(nom, f), 'taille', np.ptp(P, 0).round(3), 'centre', ((P.min(0) + P.max(0)) / 2).round(3))
# ---------------------------------------------------------------- lames-pistolets : longueur 1, origine au milieu de la crosse, lame vers +Y, gâchette vers -Z
P, T = lire('gunblade'); tour = lambda P: np.stack([P[:, 2], P[:, 1] - .11, -(P[:, 0] + .047)], 1)
biais = lambda y: ((-.066, y, 0), V([-.04, .056, 0]) / np.hypot(.04, .056))
A = biais(.557); B = (A[0], -A[1]); g = .288
for nom, plans, cible in (('poignee', [((0, g, 0), (0, -1, 0))], 2600), ('bas', [((0, g - .012, 0), (0, 1, 0)), B], 420), ('haut', [A], 620)):
    p, t = couper(P, T, plans, cible); ranger('lame_gunblade_' + nom, tour(p), t)
# ---------------------------------------------------------------- équipement d'acier clair : tambours, caissons et bonbonnes
P, T = lire('odm')
p, t = couper(P, T, [((0, .70, 0), (0, 1, 0)), ((0, 0, -.275), (0, 0, 1)), ((0, 0, .012), (0, 0, -1))], 3400); ranger('equipement_odm_dos', p - V([0, .84, -.12]), t)
for c, s in (('G', -1), ('D', 1)):
    C = V([s * .58, .21, 0]); cote = [((s * .452, 0, 0), (s, 0, 0))]
    p, t = couper(P, T, cote + [((0, .268, 0), (0, -1, 0)), ((0, 0, -.632), (0, 0, 1))], 900); ranger('equipement_odm_caisse' + c, p - C, t)
    p, t = couper(P, T, cote + [((0, .268, 0), (0, 1, 0)), ((0, .435, 0), (0, -1, 0)), ((0, 0, -.60), (0, 0, 1))], 520); ranger('equipement_odm_bonbonne' + c, p - C, t)
# ---------------------------------------------------------------- marteau : remis droit (manche = +Y, tête = X), hauteur 1, origine au bas du manche
P, T = lire('marteau_arme'); bas, haut = P[P[:, 1] < 1].mean(0), P[(P[:, 1] > 14) & (P[:, 1] < 16)].mean(0); y = (haut - bas) / np.linalg.norm(haut - bas); tete = P[P[:, 1] > 18]; q = tete - tete.mean(0); q = q - np.outer(q @ y, y); x = np.linalg.svd(q, full_matrices=False)[2][0]; x *= np.sign(x[0]); z = np.cross(x, y)
P = (P - bas) @ np.stack([x, y, z], 1); P[:, 1] -= P[:, 1].min(); H = P[:, 1].max(); P /= H; axe = P[P[:, 1] < .7][:, [0, 2]].mean(0); P[:, 0] -= axe[0]; P[:, 2] -= axe[1]
np.savez(f'{D}/marteau_droit.npz', P=P, T=T, UV=np.zeros((len(T), 3, 2))); print('marteau', P.min(0).round(3), P.max(0).round(3), 'manche r', np.linalg.norm(P[(P[:, 1] > .3) & (P[:, 1] < .6)][:, [0, 2]], axis=1).max().round(4))
def groupes(P, T):
    g = list(range(len(P)))
    def r(x):
        while g[x] != x: g[x] = g[g[x]]; x = g[x]
        return x
    for t in T: g[r(t[0])] = r(t[1]); g[r(t[1])] = r(t[2])
    k = {}
    for i in range(len(P)): k.setdefault(r(i), []).append(i)
    return [v for v in k.values() if len(v) > 5]
COL = .884; q = P[P[:, 1] > .925]; C = V([0, .957, 0]); f = q[:, 1] < .93   # la tête penche un peu : on mesure son axe
angles = np.radians(np.linspace(-12, 12, 97)); larg = [np.ptp((q @ V([-np.sin(a), np.cos(a), 0]))[np.abs((q - C) @ V([np.cos(a), np.sin(a), 0])) < .045]) for a in angles]; a = angles[int(np.argmin(larg))]; X = V([np.cos(a), np.sin(a), 0]); print('tete penchee de', round(np.degrees(a), 1))
u = (P[P[:, 1] > .915] - C) @ X; r = lambda s, k: s * np.quantile(u * s, k); print('bouts', np.quantile(u, [0, .02, .05, .1, .9, .95, .98, 1]).round(4))
GX, DX = -.056, .066
p, t = couper(P, T, [((0, .40, 0), (0, 1, 0)), ((0, .52, 0), (0, -1, 0))], 160); ranger('arme_manche', (p - V([0, .46, 0])) / V([1, .12, 1]), t)
p, t = couper(P, T, [((0, .035, 0), (0, -1, 0))], 160); ranger('arme_pommeau', p, t)
p, t = couper(P, T, [((0, COL, 0), (0, 1, 0)), (C + X * GX, X), (C + X * DX, -X)], 1500); ranger('arme_tete', p - V([0, COL, 0]), t)
pics, forme = [], None; Y = V([-X[1], X[0], 0])
for s, d in ((1, DX), (-1, GX)):
    p, t = couper(P, T, [(C + X * d, X * s), ((0, COL, 0), (0, 1, 0))], 9999)
    for ids in groupes(p, t):
        q = p[ids] - C; h = (q @ X * s).max() - d * s; b = q[np.abs(q @ X - d) < .0015]; y, z = b @ Y, b[:, 2]
        if h < .006 or len(b) < 3: continue
        ray = max(np.ptp(y), np.ptp(z)) / 2; ray = min(ray, .0075); pics.append((d * X + (y.max() + y.min()) / 2 * Y + V([0, .957 - COL, (z.max() + z.min()) / 2]), s, h, ray))
        if forme is None and .012 < h < .017 and ray < .0066: # un vrai pic du modèle sert pour tous : pointe vers +Y, hauteur 1, rayon 1
            g = {i: k for k, i in enumerate(ids)}; tt = V([[g[i] for i in f] for f in t if f[0] in g]); w = np.stack([(q @ Y - (y.max() + y.min()) / 2) / ray * -s, (q @ X * s - d * s) / h, (q[:, 2] - (z.max() + z.min()) / 2) / ray], 1); forme = (w, tt)
ranger('arme_pic', *forme, k=1.0)
print('Pics = {', ', '.join(f'{{ V({c[0]:.4f}, {c[1]:.4f}, {c[2]:.4f}), {s}, {h:.4f}, {r:.4f} }}' for c, s, h, r in pics), '}')
