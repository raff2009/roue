# Les lames de tous les soldats, d'après le modèle fourni « lames-pistolets » : sa crosse (sans le levier qui pendait sur le côté),
# et une vraie longue lame de métal, fine, à segments, avec une pointe. Chaque point de la lame garde sa place sur l'image du camouflage.
# Usage : python3 lames.py dossier_npz
# Repère : longueur 1 = l'unité du modèle, origine au milieu de la crosse, lame vers +Y, gâchette et tranchant vers -Z.
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../decor'))
import base64, struct
import numpy as np, bpy, bmesh, zstandard
from base import Forme, ecrire, SORTIE
from parures_outils import vif
D = sys.argv[1]; V = np.array
d = np.load(f'{D}/gunblade.npz'); P0, T0 = d['P'].astype(float), d['T'].astype(int)
tour = lambda P: np.stack([P[:, 2], P[:, 1] - .11, -(P[:, 0] + .047)], 1)
def couper(plans, cible, enlever=()):
    """Garde ce qui est du côté positif de chaque plan, enlève les coins (listes de plans), referme les coupes et allège."""
    bpy.ops.wm.read_factory_settings(use_empty=True); m = bpy.data.meshes.new('m'); m.from_pydata(P0.tolist(), [], T0.tolist()); b = bmesh.new(); b.from_mesh(m); bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5)
    def plan(p, n, jeter):
        r = bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=p, plane_no=n, clear_inner=jeter); return [x for x in r['geom_cut'] if isinstance(x, bmesh.types.BMEdge)]
    def boucher(e):
        e = [x for x in e if x.is_valid and len(x.link_faces) < 2]
        if e: bmesh.ops.holes_fill(b, edges=e, sides=0)
    for p, n in plans: boucher(plan(p, n, True))
    for coin in enlever:
        for p, n in coin: plan(p, n, False)
        hors = [f for f in b.faces if all(float(np.dot(V(f.calc_center_median()) - V(p), V(n))) > 0 for p, n in coin)]
        bmesh.ops.delete(b, geom=hors, context='FACES'); boucher([e for e in b.edges if len(e.link_faces) == 1])
    # Les petits morceaux qui ne tiennent plus à rien disparaissent.
    vus, ilots = set(), []
    for v in b.verts:
        if v in vus: continue
        pile, ilot = [v], []; vus.add(v)
        while pile:
            x = pile.pop(); ilot.append(x)
            for e in x.link_edges:
                y = e.other_vert(x)
                if y not in vus: vus.add(y); pile.append(y)
        ilots.append(ilot)
    ilots.sort(key=len, reverse=True)
    for i in ilots[1:]:
        if len(i) < len(ilots[0]) * .08: bmesh.ops.delete(b, geom=i, context='VERTS')
    bmesh.ops.triangulate(b, faces=b.faces[:]); b.to_mesh(m); o = bpy.data.objects.new('o', m); bpy.context.scene.collection.objects.link(o)
    q = o.modifiers.new('d', 'DECIMATE'); q.ratio = min(1, cible / max(1, len(m.polygons))); q.use_collapse_triangulate = True
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); return V([v.co[:] for v in e.vertices]), V([t.vertices[:] for t in e.loop_triangles])
def ranger(nom, P, T):
    P, T = vif(P, T); f = Forme(); f.brut(P, T); print(nom, *ecrire(nom, f), 'taille', np.ptp(P, 0).round(3), 'centre', ((P.min(0) + P.max(0)) / 2).round(3))
HAUT = ((0, .291, 0), (0, -1, 0))
LEVIER = [((.0335, 0, 0), (1, 0, 0))]; FIL = [((.0085, 0, 0), (1, 0, 0)), ((0, .262, 0), (0, 1, 0))]
CUIR = [((-.0135, 0, 0), (-1, 0, 0)), ((0, .199, 0), (0, -1, 0))]
p, t = couper([HAUT], 2100, [LEVIER, FIL, CUIR]); ranger('lame_soldat_monture', tour(p), t)
p, t = couper(CUIR, 700); ranger('lame_soldat_crosse', tour(p), t)

# La lame. Tranchant en -Z, dos en +Z.
BAS, LONG, Z0, Z1, EP, FILF, JEU, PENTE, N = .168, 1.0, -.047, .008, .0056, .0007, .0016, .55, 9
PIC = .115 # longueur de la pointe
def cote(z): # demi-épaisseur : le tranchant est taillé en biais
    return FILF + (EP - FILF) * min(1, max(0, (z - Z0) / ((Z1 - Z0) * .42)))
ZB = Z0 + (Z1 - Z0) * .42; TOUT = BAS + LONG
def limite(z): # le haut de la lame : longue pointe, son sommet près du tranchant
    zp = Z0 + (Z1 - Z0) * .16
    return TOUT - (z - zp) / (Z1 - zp) * PIC if z >= zp else TOUT - (zp - z) / (zp - Z0) * .03
class Lame:
    def __init__(s): s.P, s.T = [], []
    def face(s, *pts):
        n = len(s.P); s.P += pts; s.T += [(n, n + i, n + i + 1) for i in range(1, len(pts) - 1)]
    def tranche(s, a, b, k=1.0, jeu=0.0):
        """Le morceau entre deux biais a et b (hauteurs au tranchant), épaisseur k."""
        zs = [Z0 + (0 if k == 1 else .002), Z0 + (Z1 - Z0) * .16, ZB, Z1 - (0 if k == 1 else .0015)]
        bas = [max(BAS, a + jeu + (z - Z0) * PENTE) for z in zs]; haut = [min(limite(z) - (0 if k == 1 else .003), b - jeu + (z - Z0) * PENTE) for z in zs]
        e = [cote(z) * k for z in zs]
        for i in range(3):
            z, y = zs[i], zs[i + 1]
            if haut[i] <= bas[i] and haut[i + 1] <= bas[i + 1]: continue
            h0, h1 = max(haut[i], bas[i]), max(haut[i + 1], bas[i + 1])
            A, B, C, E = (e[i], bas[i], z), (e[i], h0, z), (e[i + 1], h1, y), (e[i + 1], bas[i + 1], y); m = lambda p: (-p[0], p[1], p[2])
            s.face(A, B, C, E); s.face(m(E), m(C), m(B), m(A))
            s.face(B, m(B), m(C), C); s.face(A, E, m(E), m(A)) # dessus et dessous
            if i == 0: s.face(A, m(A), m(B), B)
            if i == 2: s.face(E, C, m(C), m(E))
    def ecrire(s, nom):
        P, T = V(s.P), V(s.T); n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); garde = np.linalg.norm(n, axis=1) > 1e-9; T = T[garde]
        uv = np.stack([np.clip((P[:, 2] - Z0) / (Z1 - Z0), 0, 1), np.clip(1 - (P[:, 1] - BAS) / LONG, 0, 1)], 1)
        c0, c1 = P.min(0), P.max(0); dd = np.maximum(c1 - c0, 1e-3); c = (c0 + c1) / 2; q = np.round((P - c0) / dd * 65535).astype('<u2'); u = np.round(uv * 65535).astype('<u2')
        b = struct.pack('<4H', len(q), len(u), len(T), 0) + struct.pack('<6f', *dd, *c) + q.tobytes() + u.tobytes() + T.astype('<u2').tobytes() + T.astype('<u2').tobytes()
        t = base64.b64encode(zstandard.ZstdCompressor(level=22).compress(b)).decode(); open(os.path.join(SORTIE, f'objet_{nom}_forme.txt'), 'w').write(t); print(nom, len(q), len(T), len(t), 'taille', dd.round(3), 'centre', c.round(3))
pas = (LONG + (Z1 - Z0) * PENTE) / N; debut = BAS - (Z1 - Z0) * PENTE; CASSE = 4
for nom, a, b in (('bas', 0, CASSE), ('haut', CASSE, N)):
    l = Lame()
    for i in range(a, b): l.tranche(debut + i * pas, debut + (i + 1) * pas + (1 if i == N - 1 else 0), jeu=JEU)
    l.tranche(debut + a * pas + .001, debut + b * pas - .001 + (1 if b == N else 0), k=.6)
    l.ecrire('lame_soldat_' + nom)
