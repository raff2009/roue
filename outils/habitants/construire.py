"""Habitants et soldats de garde : corps humain libre de droits (MakeHuman, CC0) habillé, allégé, avec un petit squelette.
Usage : MAKEHUMAN=dossier/data python3 construire.py dossier_sortie"""
import sys, os, json, math; I = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [I, os.path.join(I, '../ennemis'), os.path.join(I, '../squelette'), os.path.join(I, '../decor')]
import numpy as np
sys.argv, ARGS = sys.argv[:1] + ['/tmp'], sys.argv[1:]
import importlib.util as _u; _s = _u.spec_from_file_location('corps_ennemis', os.path.join(I, '../ennemis/construire.py')); _m = _u.module_from_spec(_s); _s.loader.exec_module(_m); globals().update({k: v for k, v in vars(_m).items() if not k.startswith('__')}) # mêmes outils que les titans ennemis
from base import Forme, tournage, boule, boite, barre, tube, rot, V, loft
CASES = ['peau', 'cheveux', 'haut', 'bas', 'cuir', 'blanc', 'coiffe', 'oeil', 'iris', 'bouche', 'metal', 'haut2', 'bottes', 'cape', 'paille', 'peau2']
OSH = LEGERS # sans doigts
def lisser(P, F, n, garde=None):
    v = [set() for _ in P]
    for f in F:
        for a, b in zip(f, list(f[1:]) + [f[0]]): v[a].add(b); v[b].add(a)
    v = [list(x) for x in v]
    for _ in range(n): Q = np.array([P[x].mean(0) if x else P[i] for i, x in enumerate(v)]); P = P + (Q - P)*(.5 if garde is None else .5*garde[:, None])
    return P
def normales(P, F):
    n = np.zeros_like(P)
    for f in F:
        for a in range(1, len(f) - 1): q = np.cross(P[f[a]] - P[f[0]], P[f[a+1]] - P[f[0]]); n[[f[0], f[a], f[a+1]]] += q
    return U(n)
def habiller(nom, regl, robe=False, tunique=.5, soldat=False, coiffe=None, barbe=False, cheveux='court'):
    P = tourner(deformer(regl)); J = joints(P); lo = P[BODY, 1].min(); H = P[BODY, 1].max() - lo; P = (P - [0, lo, 0])/H; J = {k: (v - [0, lo, 0])/H for k, v in J.items()}
    W = WC; dom = np.argmax(W, 1); base_ = lambda i: NOMS[dom[i]].rstrip('GD')
    parts = []; SOURCILS = [] # P, F, couleur par face, W
    def garder(faces, dehors=0., lisse=0, couleur=None, src=None, plis=0.):
        ids = sorted({i for f in faces for i in f}); r = {a: b for b, a in enumerate(ids)}; F = [[r[i] for i in f] for f in faces]; Q = (P if src is None else src)[ids]; w = W[ids]
        if np.any(dehors) or lisse: Q = Q + normales(Q, F)*SENS*np.asarray(dehors if np.ndim(dehors) == 0 else dehors[ids][:, None]); Q = lisser(Q, F, lisse)
        parts.append([Q, F, couleur if isinstance(couleur, list) else [couleur]*len(F), w]); return Q, F, ids
    body = [[i for i, _ in f] for f in G['body']]; n0 = normales(P, body); SENS = 1 if ((P[BODY] - P[BODY].mean(0))*n0[BODY]).sum() > 0 else -1
    cen = {}; tete, main, jambe, pied, torse, bras = [], [], [], [], [], []
    genou, chev = J['genouG'][1], J['chevilleG'][1]; haut_botte = genou - .02 if soldat else chev + (genou - chev)*(.35 if not robe else .1)
    for f in body:
        b = base_(f[0]); c = P[f].mean(0); vi = COUCHE[f].mean()
        if b in ('tete',) or (b == 'cou' and c[1] > J['cou'][1] + .004): tete.append(f)
        elif b in ('poignet', 'doigts', 'phalange', 'pouce') : main.append(f)
        elif b in ('epaule', 'coude'): bras.append(f)
        elif b in ('hanche', 'genou', 'cheville', 'orteil'):
            if c[1] < haut_botte: pied.append(f)
            if c[1] > haut_botte - .055: jambe.append(f)
        else: torse.append(f)
    oe = (J['oeilG'] + J['oeilD'])/2; crane_ = crane()
    def cteint(f):
        c = P[f].mean(0); q = np.abs(c - oe)
        if crane_[f].min() > .3 and not robe: return 'cheveux'
        if crane_[f].min() > .3: return 'cheveux'
        for s in 'GD':
            d = c - J['oeil' + s]
            pass
        bou = np.mean(P[[i for f_ in G['helper-upper-teeth'] for i, _ in f_]], 0); d = c - bou
        if barbe and c[1] < bou[1] + .004 and c[1] > J['cou'][1] + .02 and c[2] < J['tete'][2] - .02: return 'cheveux'
        return 'peau'
    dh = np.zeros(len(P)); dh[:] = .006*np.clip(crane_*1.6, 0, 1); 
    if barbe:
        for f in tete:
            if cteint(f) == 'cheveux' and crane_[f].min() < .3: dh[f] = np.maximum(dh[f], .012)
    garder(tete, dh, 0, [cteint(f) for f in tete])
    for gr, s in (('helper-l-eye', 'G'), ('helper-r-eye', 'D')):
        fa = [[i for i, _ in f] for f in G[gr]]; ce = P[sorted({i for f in fa for i in f})].mean(0); av = [f for f in fa if P[f][:, 2].mean() < ce[2] + .001]; r_ = max(np.linalg.norm(P[i] - ce) for f in fa for i in f)
        garder(av, 0, 0, ['iris' if np.linalg.norm((P[f].mean(0) - ce)[:2]) < r_*.62 else 'oeil' for f in av])
    garder(main, 0.0, 0, 'peau')
    for s in 'GD': # sourcils
        o = J['oeil' + s]; m = 1 if o[0] > 0 else -1; f = Forme(); zz = P[[i for f_ in tete for i in f_ if np.linalg.norm((P[i] - o)[:2] - [0, .013]) < .007]][:, 2].min(); barre(f, (o[0] - m*.009, o[1] + .0125, zz - .0005), (o[0] + m*.013, o[1] + .0135, zz + .004), .0045 if not robe else .003, .004, (0, 0, 1)); SOURCILS.append(f)
    taille = J['colonne'][1] - .012; ep = np.full(len(P), .011)
    anneau = [f for f in tete if P[f][:, 1].mean() < J['cou'][1] + .018]
    garder(torse + bras + anneau + [f for f in jambe if P[f][:, 1].mean() > J['bassin'][1] - .02], ep, 5, ['haut']*(len(torse) + len(bras)) + ['haut2']*len(anneau) + ['haut']*sum(P[f][:, 1].mean() > J['bassin'][1] - .02 for f in jambe))
    for s in 'GD': # poignets de la manche et ceinture, à part pour garder un bord net
        ga = [f for f in bras if base_(f[0]) == 'coude' and np.linalg.norm(P[f].mean(0) - J['poignet' + s]) < .034]; garder(ga, np.full(len(P), .0155), 3, 'haut2')
    if not robe: garder(jambe, np.full(len(P), .0065), 3, 'bas')
    semelle = np.full(len(P), .0165); q, F, ids = garder(pied, semelle, 9, 'bottes'); q[:, 1] = np.maximum(q[:, 1], 0); 
    # jupe ou pan de la tunique, à partir de la jupe d'aide de MakeHuman
    sk = [[i for i, _ in f] for f in G['helper-skirt']]; ids = sorted({i for f in sk for i in f}); y1, y0 = P[ids, 1].max(), P[ids, 1].min(); hl = (P[:, 1] - y0)/(y1 - y0); lim = 0. if robe else tunique
    fa = [f for f in sk if hl[f].mean() > lim]; Q = P.copy(); c = np.array([0, 0, J['bassin'][2]]); ray = (Q - c)*[1, 0, 1]; L = np.maximum(np.linalg.norm(ray, axis=1), 1e-6); th = np.arctan2(ray[:, 0], -ray[:, 2]); des = np.clip(1 - hl, 0, 1)
    Q = Q + ray/L[:, None]*((.012 + des*(.028 if robe else .035) + .009*np.sin(th*(11 if robe else 9))*des**.7))[:, None]
    if robe: Q[:, 1] = y1 + (Q[:, 1] - y1)*((y1 - .035)/(y1 - y0))
    W0 = W.copy(); wj = W[ids].copy(); wj2 = np.zeros((len(P), W.shape[1])); b0 = NOMS.index('bassin'); hg, hd = NOMS.index('hancheG'), NOMS.index('hancheD'); cote = 1/(1 + np.exp(-P[:, 0]*60)); part = np.clip(des*1.5, 0, .72); g_, d_ = (hd, hg) if J['hancheD'][0] > 0 else (hg, hd)
    wj2[:, b0] = 1 - part; wj2[:, g_] = part*cote; wj2[:, d_] = part*(1 - cote); W_ = wj2; r = {a: b for b, a in enumerate(sorted({i for f in fa for i in f}))}; ii = np.array(sorted(r))
    parts.append([Q[ii], [[r[i] for i in f] for f in fa], ['bas' if robe else 'haut']*len(fa), W_[ii]])
    def morceau(cond, d, coul): # un morceau du même tissu, posé par-dessus
        fb = [f for f in fa if cond(f)]; r2 = {a: b for b, a in enumerate(sorted({i for f in fb for i in f}))}; jj = np.array(sorted(r2)); parts.append([Q[jj] + (ray/L[:, None])[jj]*d, [[r2[i] for i in f] for f in fb], [coul]*len(fb), W_[jj]])
    hf = lambda f: hl[f].mean()
    if robe: morceau(lambda f: abs(th[f]).max() < .75 and hf(f) > .2, .006, 'blanc')
    if soldat: morceau(lambda f: hf(f) < lim + .075, .005, 'haut2')
    cb = sorted({i for f in fa for i in f if hl[i] > .93}); f = Forme(); m_ = 20; hy = y1 - .004; rr = []
    for a in np.linspace(-np.pi, np.pi, m_, endpoint=False): near = [i for i in cb if abs((th[i] - a + np.pi) % (2*np.pi) - np.pi) < .3] or cb; e_ = max(np.linalg.norm((Q[i] - c)*[1, 0, 1]) for i in near) + .001; rr.append((math.sin(a)*e_, -math.cos(a)*e_ + c[2]))
    for i in range(m_):
        a, b = rr[i], rr[(i + 1) % m_]; h_ = .014 if not robe else .010; f.face((a[0], hy - h_, a[1]), (a[0], hy + h_, a[1]), (b[0], hy + h_, b[1]), (b[0], hy - h_, b[1])); f.face((a[0], hy + h_, a[1]), (a[0]*.85, hy + h_, c[2] + (a[1] - c[2])*.85), (b[0]*.85, hy + h_, c[2] + (b[1] - c[2])*.85), (b[0], hy + h_, b[1]))
    ceinture = f; bo = Forme(); fr = min(rr, key=lambda q: q[1]); boite(bo, (0, hy, fr[1] - .003), (.026, .024, .008))
    # accessoires rigides
    def rigide(f, os_, coul): p, t = f.tout(); w = np.zeros((len(p), W.shape[1])); w[:, NOMS.index(os_)] = 1; parts.append([p, [list(x) for x in (t if SENS > 0 else t[:, ::-1])], [coul]*len(t), w])
    [rigide(f, 'tete', 'cheveux') for f in SOURCILS]; rigide(ceinture, 'bassin', 'cuir' if not robe else 'blanc')
    if not robe: rigide(bo, 'bassin', 'metal')
    som = P[BODY, 1].max(); ct = np.array([0, som, J['tete'][2] - .004]); k_ = 1.
    if coiffe == 'chapeau': f = Forme(); tournage(f, (ct[0], som - .036, ct[2]), [(.0, -.002), (.098, -.006), (.1, 0), (.056, .008), (.05, .036), (.03, .046), (0, .047)], 16, True); rigide(f, 'tete', 'paille')
    if coiffe == 'bonnet': f = Forme(); tournage(f, (0, som - .046, ct[2]), [(.056, -.006), (.061, 0), (.061, .014), (.052, .036), (.03, .056), (0, .062)], 14, True); rigide(f, 'tete', 'coiffe')
    if coiffe == 'casque': f = Forme(); tournage(f, (0, som - .044, ct[2]), [(.056, -.004), (.088, -.012), (.09, -.006), (.060, .006), (.058, .024), (.042, .046), (.012, .058), (0, .06)], 16, True); rigide(f, 'tete', 'metal')
    if coiffe == 'foulard':
        f = Forme(); g_ = Forme(); zc = J['tete'][2] - .004; boule(g_, (0, som - .058, zc), .064, 16, 10, k=(1.02, 1.06, 1.22)); Pg, Tg = g_.tout(); ok_ = [t for t in Tg if not (Pg[t][:, 2].mean() < zc - .012 and Pg[t][:, 1].mean() < som - .036) and Pg[t][:, 1].mean() > som - .112]; f.brut(Pg, ok_); rigide(f, 'tete', 'coiffe'); f = Forme(); boule(f, (0, som - .072, J['tete'][2] + .066), .030, 9, 6); rigide(f, 'tete', 'coiffe'); f = Forme(); [loft(f, [(s*.004, som - .100, J['tete'][2] + .062), (s*.016, som - .125, J['tete'][2] + .070)], [(.008, .003), (.013, .002)], 6) for s in (-1, 1)]; rigide(f, 'tete', 'coiffe')
    if soldat: # cape courte et bandoulière
        f = Forme(); y = J['cou'][1] - .004; n = 11; rangs = [(0, .070, .035), (.05, .108, .052), (.16, .118, .075), (.30, .135, .092), (.42, .150, .104)]; pts = [[V(math.sin(a)*rx*(1 + .05*math.sin(a*9)*(i/4)), y - dy, J['buste'][2] + .008 + math.cos(a)*rz) for a in np.linspace(-1.75, 1.75, n)] for i, (dy, rx, rz) in enumerate(rangs)]
        for a, b in zip(pts[:-1], pts[1:]):
            for i in range(n - 1): f.face(a[i], a[i+1], b[i+1], b[i]); f.face(a[i], b[i], b[i+1], a[i+1])
        rigide(f, 'buste', 'cape')
    # assemblage + allègement par morceau
    PP, TT, CC, WW = [], [], [], []; k = 0; tot = sum(sum(len(f) - 2 for f in x[1]) for x in parts); cibles = [1250, 24, 24, 260] + [640, 40, 40] + ([] if robe else [220]) + [260, 420]
    for i, (q, F, coul, w) in enumerate(parts):
        nt = sum(len(f) - 2 for f in F); idx = [CASES.index(c) for c in coul]; uv = [np.tile([(j % 4 + .5)/4, (j//4 + .5)/4], (len(f), 1)) for j, f in zip(idx, F)]; c = cibles[i] if i < len(cibles) else 240
        if nt > c:
            q, t, u, w = alleger(q, F, uv, w, c); m = np.clip(np.floor(u.mean(1)*4), 0, 3).astype(int); u = np.repeat(((m + .5)/4)[:, None], 3, 1)
        else: t = np.array([(f[0], f[a], f[a+1]) for f in F for a in range(1, len(f)-1)]); u = np.concatenate([np.repeat(x[:1][None], len(x) - 2, 0).repeat(3, 1) for x in uv])
        PP.append(q); TT.append(t + k); CC.append(u); WW.append(w); k += len(q)
    p, t, u, w = np.concatenate(PP), np.concatenate(TT), np.concatenate(CC), np.concatenate(WW)
    if SENS < 0: t = t[:, ::-1]; u = u[:, ::-1]
    kk, q = quatre(sans_doigts(w)); bouts = {k[2:]: v for k, v in J.items() if k[:2] == 'B:'}
    return p, t, u, kk, q, {x: J[x].round(4).tolist() for x in OSH}
MODELES = dict(
    homme=dict(regl=macro(muscle=.55, poids=.5), tunique=.62, coiffe='chapeau'), paysan=dict(regl={**macro(muscle=.5, poids=.72, vieux=.45), 'stomach/stomach-pregnant-incr': .4}, tunique=.55, barbe=True, coiffe='bonnet'),
    femme=dict(regl=macro(muscle=.4, poids=.5, sexe='female'), robe=True, coiffe='foulard'), garde=dict(regl=macro(muscle=.75, poids=.5), tunique=.6, soldat=True, coiffe='casque'))
PALETTES = [ # peau cheveux haut bas cuir blanc coiffe oeil iris bouche metal haut2 bottes cape paille peau2
    ['#d8a585', '#4a3020', '#4c6b5e', '#5a4a3c', '#4a3020', '#e6dcc8', '#a84a3a', '#f0ece4', '#3a2a1c', '#a86458', '#8a9098', '#385046', '#3c2a20', '#7a2c28', '#c8a464', '#c08a6c'],
    ['#e6bc9c', '#8c6438', '#4e6a80', '#6a5444', '#523624', '#ece4d4', '#e0d4bc', '#f0ece4', '#3c5668', '#b4705f', '#8a9098', '#3a5268', '#44301f', '#7a2c28', '#b89458', '#d09c7c'],
    ['#b47c58', '#241a14', '#6e7a48', '#4a4038', '#46301f', '#dcd0b8', '#c08c3c', '#f0ece4', '#2c1c12', '#8c4c40', '#8a9098', '#545e36', '#2e2018', '#7a2c28', '#cfae70', '#9c6846'],
    ['#dcac8c', '#a8a098', '#74806c', '#5c4c50', '#503624', '#f0e8d8', '#6c5470', '#f0ece4', '#48584c', '#a86458', '#8a9098', '#5a6454', '#3a2a20', '#7a2c28', '#bc9c60', '#c08a6c'],
    ['#d8a585', '#3c281c', '#39435a', '#c8bca4', '#4a3020', '#e6dcc8', '#39435a', '#f0ece4', '#33261c', '#a86458', '#9aa0a8', '#b08c48', '#2c221c', '#6a2430', '#c8a464', '#c08a6c']]
if __name__ == '__main__':
    import math
    S = ARGS[0]; os.makedirs(S, exist_ok=True); rigs = {}
    for n, d in MODELES.items(): p, t, u, k, q, r = habiller(n, **d); np.savez(f'{S}/{n}.npz', P=p, T=t, uv=u, J=k, W=q); rigs[n] = r; print(n, len(p), len(t))
    json.dump(dict(rigs=rigs, os=OSH, par=[PAR[n] for n in OSH], palettes=PALETTES), open(f'{S}/rigs.json', 'w'))
