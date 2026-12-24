"""Petite boîte à outils pour fabriquer les formes 3D du décor (maisons, arbres, murs, animaux).
Une « couche » = une matière du jeu : le jeu lui donne sa couleur et sa matière Roblox."""
import base64, math, os, struct
import numpy as np, zstandard
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, '../../assets/integres/')
V = lambda *a: np.array(a, float)
def unit(v): return v / max(np.linalg.norm(v), 1e-9)

class Forme:
    """Un maillage : faces plates (sommets à part) ou lisses (sommets partagés)."""
    def __init__(s): s.P, s.T, s.n = [], [], 0
    def brut(s, P, T):
        P = np.asarray(P, float).reshape(-1, 3); T = np.asarray(T, int).reshape(-1, 3)
        s.P.append(P); s.T.append(T + s.n); s.n += len(P)
    def face(s, *pts): # polygone convexe, sens inverse des aiguilles vu de dehors
        s.brut(pts, [(0, i, i + 1) for i in range(1, len(pts) - 1)])
    def tout(s):
        return (np.concatenate(s.P), np.concatenate(s.T)) if s.P else (np.zeros((0, 3)), np.zeros((0, 3), int))
    def ajouter(s, o, R=None, t=None, k=1.0):
        P, T = o.tout()
        if len(P): s.brut((P * k) @ (R.T if R is not None else np.eye(3)) + (t if t is not None else 0), T)
    def tris(s): return sum(len(t) for t in s.T)

def rot(ax=0, ay=0, az=0): # radians, ordre Y X Z
    c, d = math.cos, math.sin
    X = np.array([[1,0,0],[0,c(ax),-d(ax)],[0,d(ax),c(ax)]]); Y = np.array([[c(ay),0,d(ay)],[0,1,0],[-d(ay),0,c(ay)]]); Z = np.array([[c(az),-d(az),0],[d(az),c(az),0],[0,0,1]])
    return Y @ X @ Z

FACES = {'-x': (0,4,6,2), '+x': (1,3,7,5), '-y': (0,1,5,4), '+y': (2,6,7,3), '-z': (0,2,3,1), '+z': (4,5,7,6)}
def boite(f, c, d, R=None, sans=(), pince=None):
    """Boîte de centre c et dimensions d. sans : faces cachées. pince : (kx, kz) taille du haut."""
    c, d = V(*c), V(*d) / 2; pts = []
    for i in range(8):
        q = V(d[0] * (1 if i & 1 else -1), d[1] * (1 if i & 2 else -1), d[2] * (1 if i & 4 else -1))
        if pince and i & 2: q[0] *= pince[0]; q[2] *= pince[1]
        pts.append((R @ q if R is not None else q) + c)
    for n, ids in FACES.items():
        if n not in sans: f.face(*[pts[i] for i in ids])
def pave(f, x0, x1, y0, y1, z0, z1, **o): boite(f, ((x0+x1)/2, (y0+y1)/2, (z0+z1)/2), (x1-x0, y1-y0, z1-z0), **o)
def barre(f, a, b, l, e, cote=None, sans=()):
    """Barre de a à b, large de l (dans le sens « cote ») et épaisse de e."""
    a, b = np.asarray(a, float), np.asarray(b, float); y = unit(b - a)
    z = np.asarray(cote if cote is not None else ((0,0,1) if abs(y[2]) < .9 else (1,0,0)), float); z = unit(z - y * (z @ y)); x = np.cross(y, z)
    boite(f, (a + b) / 2, (l, np.linalg.norm(b - a), e), np.stack([x, y, z], 1), sans)
def tube(f, pts, r, n=8, lisse=True, bouts=(False, False), phase=0.0):
    """Tube le long de points, rayon r par point. Sommets partagés = lisse."""
    pts = [np.asarray(p, float) for p in pts]; r = list(r) if hasattr(r, '__len__') else [r] * len(pts)
    ax = None; P = []
    for i, p in enumerate(pts):
        d = unit((pts[min(i+1, len(pts)-1)] - pts[max(i-1, 0)]))
        if ax is None: ax = unit(np.cross(d, V(0,0,1) if abs(d[2]) < .9 else V(1,0,0)))
        ax = unit(ax - d * (ax @ d)); bx = np.cross(d, ax)
        for k in range(n):
            a = 2 * math.pi * k / n + phase; P.append(p + (ax * math.cos(a) + bx * math.sin(a)) * r[i])
    T = []
    for i in range(len(pts) - 1):
        for k in range(n):
            a, b, c, d = i*n+k, i*n+(k+1)%n, (i+1)*n+(k+1)%n, (i+1)*n+k; T += [(a, b, c), (a, c, d)]
    if lisse: f.brut(P, T)
    else:
        for t in T: f.face(*[P[i] for i in t])
    if bouts[0]: f.face(*[P[k] for k in range(n)][::-1])
    if bouts[1]: f.face(*[P[(len(pts)-1)*n + k] for k in range(n)])
def tournage(f, c, prof, n=12, lisse=False, axe=1):
    """Profil [(rayon, hauteur)] tourné autour d'un axe vertical."""
    c = np.asarray(c, float); P = []
    for r, y in prof:
        for k in range(n):
            a = 2 * math.pi * k / n; q = V(math.cos(a) * r, y, -math.sin(a) * r)
            P.append(c + (q if axe == 1 else (V(y, q[0], q[2]) if axe == 0 else V(q[0], q[2], y))))
    T = []
    for i in range(len(prof) - 1):
        for k in range(n):
            a, b, d, e = i*n+k, i*n+(k+1)%n, (i+1)*n+(k+1)%n, (i+1)*n+k
            if prof[i][0] > 1e-6: T.append((a, b, d))
            if prof[i+1][0] > 1e-6: T.append((a, d, e))
    if axe == 0: T = [t[::-1] for t in T]
    if lisse: f.brut(P, T)
    else:
        for t in T: f.face(*[P[i] for i in t])
def boule(f, c, r, n=8, m=5, bosse=0.0, rng=None, lisse=True, k=(1,1,1)):
    c = np.asarray(c, float); P = [c + V(0, r * k[1], 0)]
    for i in range(1, m):
        a = math.pi * i / m
        for j in range(n):
            b = 2 * math.pi * (j + .5 * (i % 2)) / n; e = r * (1 + (rng.uniform(-bosse, bosse) if rng is not None else 0))
            P.append(c + V(math.sin(a) * math.cos(b) * k[0], math.cos(a) * k[1], -math.sin(a) * math.sin(b) * k[2]) * e)
    P.append(c - V(0, r * k[1], 0)); T = [(0, 1 + j, 1 + (j + 1) % n) for j in range(n)]
    for i in range(m - 2):
        for j in range(n):
            a, b, d, e = 1+i*n+j, 1+i*n+(j+1)%n, 1+(i+1)*n+(j+1)%n, 1+(i+1)*n+j; T += [(a, e, d), (a, d, b)]
    q = 1 + (m - 2) * n; T += [(len(P) - 1, q + (j + 1) % n, q + j) for j in range(n)]
    if lisse: f.brut(P, T)
    else:
        for t in T: f.face(*[P[i] for i in t])

def loft(f, pts, rayons, n=10, ax=(1,0,0), bouts=True):
    """Volume lisse le long de points, section en ellipse (largeur, hauteur) : corps d'animaux, troncs, coques."""
    pts = [np.asarray(p, float) for p in pts]; P = []; ax = np.asarray(ax, float)
    for i, p in enumerate(pts):
        d = unit(pts[min(i+1, len(pts)-1)] - pts[max(i-1, 0)]); a = unit(ax - d*(ax @ d)); b = np.cross(d, a); rx, ry = rayons[i]
        for k in range(n): t = 2*math.pi*k/n; P.append(p + a*math.cos(t)*rx + b*math.sin(t)*ry)
    T = []
    for i in range(len(pts)-1):
        for k in range(n): a, b, c, d = i*n+k, i*n+(k+1)%n, (i+1)*n+(k+1)%n, (i+1)*n+k; T += [(a, b, c), (a, c, d)]
    if bouts:
        for i, s in ((0, -1), (len(pts)-1, 1)):
            P.append(pts[i] + unit(pts[i] - pts[1 if i == 0 else -2])*min(rayons[i])*.5); q = len(P)-1
            for k in range(n): a, b = i*n+k, i*n+(k+1)%n; T.append((q, b, a) if s < 0 else (q, a, b))
    f.brut(P, T)

def ecrire(nom, f, dossier=SORTIE):
    """Range une forme au format du jeu : positions sur 16 bits, un seul point de couleur."""
    P, T = f.tout()
    c0, c1 = P.min(0), P.max(0); d = np.maximum(c1 - c0, 1e-3); c = (c0 + c1) / 2
    q = np.round((P - c0) / d * 65535).astype('<u2')
    T = T[(np.ptp(q[T].astype(int), axis=1).sum(1) > 0)]
    assert len(q) < 65535 and len(T) < 65535, nom
    b = struct.pack('<4H', len(q), 1, len(T), 0) + struct.pack('<6f', *d, *c) + q.tobytes() + struct.pack('<2H', 32768, 32768) + T.astype('<u2').tobytes() + np.zeros(len(T) * 3, '<u2').tobytes()
    t = base64.b64encode(zstandard.ZstdCompressor(level=22).compress(b)).decode()
    open(os.path.join(dossier, f'objet_{nom}_forme.txt'), 'w').write(t)
    return len(q), len(T), len(t)
