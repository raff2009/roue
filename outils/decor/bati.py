"""Éléments d'architecture : murs, colombages, fenêtres, portes, toits de tuiles, cheminées, balcons."""
import math
import numpy as np
from base import *
COUCHES = ['bois', 'accent', 'pierre', 'toit', 'vitres', 'enduit', 'feuilles']
ALIAS = {'metal': 'bois', 'tissu': 'enduit', 'petales': 'accent', 'fleurs': 'feuilles'} # rangés avec une couche de couleur proche

class Face:
    """Un pan de mur : x vers la droite, y vers le haut, z vers dehors, vu de dehors."""
    def __init__(s, o, n, larg):
        s.o, s.n, s.u, s.larg = np.asarray(o, float), np.asarray(n, float), np.cross(V(0,1,0), np.asarray(n, float)), larg
        s.R = np.stack([s.u, V(0,1,0), s.n], 1)
    def p(s, x, y, z=0): return s.o + s.u * x + V(0, y, 0) + s.n * z

class Bati:
    def __init__(s, graine=1):
        s.c = {k: Forme() for k in COUCHES}; s.c.update({k: s.c[v] for k, v in ALIAS.items()}); s.masses = []; s.r = np.random.default_rng(graine); s.lampes = []; s.fumees = []; s.objets = []; s.teintes = {}
    # ---- masses : ce que le serveur pose (collision, vue de loin)
    def masse(s, forme, c, d, mat, role, ay=0.0, ax=0.0, az=0.0, **o): s.masses.append(dict(f=forme, c=[float(x) for x in c], d=[float(x) for x in d], m=mat, r=role, a=[float(ax), float(ay), float(az)], **o))
    def b(s, couche, f, x0, x1, y0, y1, z0=0.0, z1=.4, sans=('-z',), **o):
        """Pavé posé contre une face."""
        boite(s.c[couche], f.p((x0+x1)/2, (y0+y1)/2, (z0+z1)/2), (x1-x0, y1-y0, z1-z0), f.R, sans, **o)
    def poutre(s, f, a, b, l=.8, e=.4, couche='bois', z=0.0):
        j = s.r.uniform(-.06, .06, 4); barre(s.c[couche], f.p(a[0]+j[0], a[1], z + e/2), f.p(b[0]+j[1], b[1], z + e/2), l*(1+j[2]), e*(1+j[3]), f.n, ('-z',))
    # ---- ouvertures
    def fenetre(s, f, x, y, l=3.6, h=4.6, volets=True, carreaux=(2, 3), rideaux=None, fleurs=False, pierre=False, z=0.0):
        b, e = 'bois', .55
        s.c['vitres'].face(*[f.p(x + i*l/2, y + j, z + .28) for i, j in ((-1,0),(1,0),(1,h),(-1,h))])
        if pierre:
            for i in (-1, 1): s.b('pierre', f, x + i*(l/2+.45) - .45, x + i*(l/2+.45) + .45, y - .2, y + h + .2, z, z + .55)
            s.b('pierre', f, x - l/2 - 1.3, x + l/2 + 1.3, y + h + .1, y + h + 1.0, z, z + .8); s.b('pierre', f, x - l/2 - 1.2, x + l/2 + 1.2, y - .8, y - .1, z, z + .9)
        else:
            for i in (-1, 1): s.b(b, f, x + i*l/2 - .28, x + i*l/2 + .28, y - .1, y + h + .1, z, z + e)
            s.b(b, f, x - l/2 - .5, x + l/2 + .5, y + h - .05, y + h + .6, z, z + e + .1); s.b(b, f, x - l/2 - .6, x + l/2 + .6, y - .55, y, z, z + .95)
        for i in range(1, carreaux[0]): q = x - l/2 + l*i/carreaux[0]; s.b(b, f, q - .1, q + .1, y, y + h, z + .2, z + .4)
        for i in range(1, carreaux[1]): q = y + h*i/carreaux[1]; s.b(b, f, x - l/2, x + l/2, q - .09, q + .09, z + .2, z + .38)
        if rideaux is None: rideaux = s.r.random() < .5
        if rideaux:
            for i in (-1, 1): s.c['tissu'].face(*[f.p(x + a, y + c, z + .31) for a, c in ([(-l/2, .1), (-l/2 + l*.12, .1), (-l/2 + l*.34, h - .1), (-l/2, h - .1)] if i < 0 else [(l/2 - l*.12, .1), (l/2, .1), (l/2, h - .1), (l/2 - l*.34, h - .1)])])
        if volets:
            for i in (-1, 1):
                lv = l/2 + .1; a = x + i*(l/2 + .35 + lv/2); s.b('accent', f, a - lv/2, a + lv/2, y - .15, y + h + .15, z, z + .36)
                for q in (.2, .78): s.b('accent', f, a - lv/2, a + lv/2, y + h*q - .22, y + h*q + .22, z + .34, z + .48)
        s.nf = getattr(s, 'nf', 0) + 1
        if s.nf % 4 == 2 and 2.6 <= l <= 4 and h >= 4 and not fleurs and sum(o['o'] == 'rideau' for o in s.objets) < 3: # fenêtre ouverte : son rideau vole au vent
            s.objets.append(dict(o='rideau', p=[float(q) for q in f.p(x, y + h - .1, z + .62)], a=float(math.atan2(f.n[0], f.n[2]))))
        if fleurs:
            s.b(b, f, x - l/2 - .2, x + l/2 + .2, y - .5, y + .35, z + .9, z + 1.9, sans=())
            for i in range(5): boule(s.c['fleurs'], f.p(x - l/2 + .3 + i*(l - .6)/4, y + .7 + s.r.uniform(-.1, .2), z + 1.4), s.r.uniform(.42, .6), 6, 4, .2, s.r)
            for i in range(9): boite(s.c['petales'], f.p(x + s.r.uniform(-l/2, l/2), y + 1.05 + s.r.uniform(-.25, .3), z + 1.5 + s.r.uniform(-.3, .5)), (.32,)*3, rot(*s.r.uniform(0, 3, 3)))
    def porte(s, f, x, l=4.4, h=7.6, arc=False, y=0.0, marches=1, double=False, z=0.0):
        s.b('accent', f, x - l/2, x + l/2, y, y + h, z, z + .3)
        n = 5 if not double else 8
        for i in range(1, n): q = x - l/2 + l*i/n; s.b('bois', f, q - .05, q + .05, y + .1, y + h - .1, z + .3, z + .35)
        for q in (.16, .8): s.b('metal', f, x - l/2 + .2, x + l/2 - (.6 if not double else .2), y + h*q - .16, y + h*q + .16, z + .3, z + .44)
        boite(s.c['metal'], f.p(x + (l/2 - .7 if not double else .35), y + h*.47, z + .5), (.35, .9, .35), f.R)
        for i in (-1, 1): s.b('bois', f, x + i*(l/2 + .3) - .4, x + i*(l/2 + .3) + .4, y - .2, y + h + .2, z, z + .6)
        s.b('bois', f, x - l/2 - 1.1, x + l/2 + 1.1, y + h, y + h + .9, z, z + .75)
        for i in range(marches): s.b('pierre', f, x - l/2 - .9 - .5*i, x + l/2 + .9 + .5*i, y - .5 - .55*i, y + .15 - .55*i, z, z + 1.7 + 1.2*i, sans=('-z', '-y'))
    def lanterne(s, f, x, y):
        s.b('metal', f, x - .1, x + .1, y, y + .2, 0, 1.9, sans=()); c = f.p(x, y - 1.1, 1.7)
        for a in (-1, 1):
            for b_ in (-1, 1): boite(s.c['metal'], c + f.u*a*.42 + f.n*b_*.42, (.1, 1.5, .1), f.R)
        boite(s.c['metal'], c + V(0, .95, 0), (1.3, .5, 1.3), f.R, pince=(.2, .2)); boite(s.c['metal'], c - V(0, .8, 0), (1.05, .15, 1.05), f.R); s.lampes.append([float(q) for q in c])
    def enseigne(s, f, x, y, sorte):
        barre(s.c['metal'], f.p(x, y, 0), f.p(x, y, 4.2), .2, .2); barre(s.c['metal'], f.p(x, y - 1.6, 0), f.p(x, y, 2.2), .14, .14)
        s.objets.append(dict(o='enseigne_' + sorte, p=[float(q) for q in f.p(x, y - .1, 2.7)], a=float(math.atan2(f.n[0], f.n[2]))))
    # ---- murs à pans de bois
    def colombage(s, f, x0, x1, y0, y1, motif='x', l=.85, haut=True):
        w = x1 - x0; P = lambda a, b, **k: s.poutre(f, a, b, **k)
        if motif == 'x': P((x0 + .3, y0 + .3), (x1 - .3, y1 - .3), l=l*.8, e=.34); P((x1 - .3, y0 + .3), (x0 + .3, y1 - .3), l=l*.8, e=.3)
        elif motif == 'k': P((x0 + .3, y1 - .4), (x0 + w*.55, y0 + .4), l=l*.8, e=.34); P((x0 + w*.24, (y0+y1)/2 + .2), (x1 - .3, y1 - .4), l=l*.7, e=.3)
        elif motif == 'v': 
            for i in (1, 2): P((x0 + w*i/3, y0), (x0 + w*i/3, y1), l=l*.7, e=.34)
        elif motif == 'd': P((x0 + .3, y0 + .3), (x1 - .3, y1 - .3), l=l*.8, e=.34)
        elif motif == 'g': P((x1 - .3, y0 + .3), (x0 + .3, y1 - .3), l=l*.8, e=.34)
        elif motif == 'l': # losange
            m, c = (x0 + x1)/2, (y0 + y1)/2
            for a, b in (((m, y0+.2), (x1-.3, c)), ((x1-.3, c), (m, y1-.2)), ((m, y1-.2), (x0+.3, c)), ((x0+.3, c), (m, y0+.2))): P(a, b, l=l*.65, e=.32)
    def etage(s, f, y0, y1, n, plan, l=.85, **fen):
        """Un étage à colombages : n travées, plan = une lettre par travée (f fenêtre, x k v d g l motif, . rien)."""
        w = f.larg / n; x0 = -f.larg/2
        s.poutre(f, (x0, y0 + .4), (x0 + f.larg, y0 + .4), l=.95, e=.5); s.poutre(f, (x0, y1 - .35), (x0 + f.larg, y1 - .35), l=.8, e=.46)
        for i in range(n + 1):
            x = min(max(x0 + i*w, x0 + l/2), x0 + f.larg - l/2); s.poutre(f, (x, y0 + .7), (x, y1 - .7), l=l, e=.44)
        for i, m in enumerate(plan):
            a, b = x0 + i*w + l/2, x0 + (i+1)*w - l/2
            if m == 'f':
                lf = min(3.6, w - 2.6); vo = w > 7.4 and fen.get('volets', True); s.fenetre(f, (a+b)/2, y0 + 2.6, lf if not vo else min(lf, (w - 1.6)/2.15), y1 - y0 - 4.6, volets=vo, fleurs=s.r.random() < fen.get('fleurs', .3))
                s.poutre(f, (a, y0 + 1.7), (b, y0 + 1.7), l=.55, e=.34)
            elif m != '.': s.colombage(f, a, b, y0 + .8, y1 - .7, m, l)
    def moellons(s, f, y0, y1, dens=.5, h=1.5):
        """Pierres apparentes en relief, irrégulières."""
        y = y0
        while y < y1 - .4:
            hh = min(h*s.r.uniform(.8, 1.25), y1 - y); x = -f.larg/2 + .1
            while x < f.larg/2 - .5:
                l = min(s.r.uniform(1.6, 3.6), f.larg/2 - x)
                if s.r.random() < dens: s.b('pierre', f, x + .08, x + l - .08, y + .07, y + hh - .07, 0, s.r.uniform(.08, .26))
                x += l
            y += hh
    def chaines(s, f, y0, y1, h=1.7):
        for i in (-1, 1):
            y, k = y0, 0
            while y < y1 - .3: hh = min(h, y1 - y); l = 2.4 if k % 2 else 1.5; a = i*f.larg/2; s.b('pierre', f, min(a, a - i*l), max(a, a - i*l), y + .06, y + hh - .06, 0, .42); y += hh; k += 1
    # ---- toits
    def pan(s, a, b, c, d, rang=2.5, tuile=2.4, manque=.0, couche='toit', e=.34):
        """Rangs de tuiles sur un pan a-b (bas, de gauche à droite vu de dehors) c-d (haut, à droite puis à gauche)."""
        a, b, c, d = [np.asarray(q, float) for q in (a, b, c, d)]; n = unit(np.cross(b - a, d - a)); L = np.linalg.norm((d + c)/2 - (a + b)/2); nr = max(1, int(round(L / rang))); f = s.c[couche]
        for i in range(nr):
            t0, t1 = i/nr, min(1, (i + 1.12)/nr); g0, g1, h0, h1 = a + (d-a)*t0, b + (c-b)*t0, a + (d-a)*t1, b + (c-b)*t1
            l0 = np.linalg.norm(g1 - g0)
            if l0 < .5: continue
            nt = max(1, int(round(l0 / tuile))); dec = .5 if i % 2 else 0.; bords = [0.] + [(k + dec)/nt for k in range(0 if dec else 1, nt)] + [1.]
            for u0, u1 in zip(bords[:-1], bords[1:]):
                if s.r.random() < manque: continue
                z = e * s.r.uniform(.8, 1.25); ru = .012 * (u1 - u0); desc = s.r.uniform(-.1, .16) * (d - a) / L
                p0, p1, q0, q1 = g0 + (g1-g0)*(u0+ru) - desc, g0 + (g1-g0)*(u1-ru) - desc, h0 + (h1-h0)*(u0+ru), h0 + (h1-h0)*(u1-ru)
                f.face(p0 + n*z, p1 + n*z, q1 + n*.06, q0 + n*.06); f.face(p0 - n*.05, p1 - n*.05, p1 + n*z, p0 + n*z)
    def toit_x(s, w, p, y, h, cx=0., cz=0., deb=(1.5, 1.6), mat='toit', role='Toit', pignons=True, manque=0., masse=True, rives=True):
        """Deux pentes, faîtage le long de X. y : bas du toit."""
        lw, lp = w + 2*deb[0], p + 2*deb[1]; pte = h / (p/2); yb = y - deb[1]*pte
        if masse:
            for k, ay in ((-1, 0.), (1, math.pi)): s.masse('coin', (cx, (yb + y + h)/2, cz + k*lp/4), (w + .1, y + h - yb, lp/2), mat, role, ay=ay)
        x0, x1 = cx - lw/2 - .1, cx + lw/2 + .1; top = y + h + .05
        s.pan((x1, yb, cz - lp/2), (x0, yb, cz - lp/2), (x0, top, cz), (x1, top, cz), manque=manque); s.pan((x0, yb, cz + lp/2), (x1, yb, cz + lp/2), (x1, top, cz), (x0, top, cz), manque=manque)
        s.faitage((x0 - .1, y + h + .2, cz), (x1 + .1, y + h + .2, cz))
        if rives:
            for x in (x0, x1):
                for k in (-1, 1): barre(s.c['bois'], (x, yb - .3, cz + k*lp/2), (x, y + h - .3, cz), .5, 1.2, (0, pte, -k) if False else np.cross(V(1,0,0), unit(V(0, h + deb[1]*pte, -k*lp/2))))
            for k in (-1, 1): s.gouttiere((x0, yb - .15, cz + k*(lp/2 + .35)), (x1, yb - .15, cz + k*(lp/2 + .35)))
    def toit_z(s, w, p, y, h, cx=0., cz=0., deb=(1.6, 1.5), manque=0., masse=True, rives=True, gouttieres=True, mat='toit'):
        """Deux pentes, faîtage le long de Z (pignon en façade)."""
        lw, lp = w + 2*deb[0], p + 2*deb[1]; pte = h / (w/2); yb = y - deb[0]*pte
        if masse:
            for k in (-1, 1): s.masse('coin', (cx + k*lw/4, (yb + y + h)/2, cz), (p + .1, y + h - yb, lw/2), mat, 'Toit', ay=-k*math.pi/2)
        z0, z1 = cz - lp/2 - .1, cz + lp/2 + .1; top = y + h + .05
        s.pan((cx - lw/2, yb, z0), (cx - lw/2, yb, z1), (cx, top, z1), (cx, top, z0), manque=manque); s.pan((cx + lw/2, yb, z1), (cx + lw/2, yb, z0), (cx, top, z0), (cx, top, z1), manque=manque)
        s.faitage((cx, y + h + .2, z0 - .1), (cx, y + h + .2, z1 + .1))
        if rives:
            for z in (z0, z1):
                for k in (-1, 1): barre(s.c['bois'], (cx + k*lw/2, yb - .3, z), (cx, y + h - .3, z), .5, 1.2, np.cross(V(0,0,1), unit(V(-k*lw/2, h + deb[0]*pte, 0))))
            if gouttieres:
                for k in (-1, 1): s.gouttiere((cx + k*(lw/2 + .35), yb - .15, z0), (cx + k*(lw/2 + .35), yb - .15, z1))
    def croupe(s, w, p, y, h, cx=0., cz=0., deb=1.6, haut=.0, mat='toit', manque=0., gout=True):
        """Quatre pentes. haut : part de la longueur gardée en haut (0 = pyramide si carré)."""
        lw, lp = w + 2*deb, p + 2*deb; fx, fz = max(lw - lp, 0) + min(lw, lp)*haut, max(lp - lw, 0) + min(lw, lp)*haut; y1 = y + h
        A = [(cx - lw/2, cz - lp/2), (cx + lw/2, cz - lp/2), (cx + lw/2, cz + lp/2), (cx - lw/2, cz + lp/2)]; B = [(cx - fx/2, cz - fz/2), (cx + fx/2, cz - fz/2), (cx + fx/2, cz + fz/2), (cx - fx/2, cz + fz/2)]
        for i in range(4):
            j = (i + 1) % 4; a, b, c, d = A[j], A[i], B[i], B[j]; s.pan((a[0], y, a[1]), (b[0], y, b[1]), (c[0], y1, c[1]), (d[0], y1, d[1]), manque=manque)
            barre(s.c['toit'], (A[i][0], y + .1, A[i][1]), (B[i][0], y1 + .1, B[i][1]), .9, .7)
        qx, qz, ym = (lw - fx)/2, (lp - fz)/2, y + h/2
        for sx, sz, ay in ((-1, 1, 0.), (1, 1, math.pi/2), (1, -1, math.pi), (-1, -1, -math.pi/2)):
            s.masse('cornier', (cx + sx*(fx + qx)/2, ym, cz + sz*(fz + qz)/2), (qx, h, qz) if ay in (0., math.pi) else (qz, h, qx), mat, 'Toit', ay=ay)
        if fx > .5: [s.masse('coin', (cx, ym, cz + k*(fz + qz)/2), (fx, h, qz), mat, 'Toit', ay=ay) for k, ay in ((-1, 0.), (1, math.pi))]
        if fz > .5: [s.masse('coin', (cx + k*(fx + qx)/2, ym, cz), (fz, h, qx), mat, 'Toit', ay=-k*math.pi/2) for k in (-1, 1)]
        if fx > .5 and fz > .5: s.masse('bloc', (cx, ym, cz), (fx, h, fz), mat, 'Toit')
        if fx > 1 or fz > 1:
            if haut > 0: s.b_libre('toit', (cx, y1 + .15, cz), (fx + .5, .5, fz + .5))
            else: s.faitage((cx - fx/2, y1 + .2, cz - fz/2), (cx + fx/2, y1 + .2, cz + fz/2))
        else: s.epi((cx, y1, cz))
        if gout:
            for k in (-1, 1): s.gouttiere((cx - lw/2, y - .1, cz + k*(lp/2 + .3)), (cx + lw/2, y - .1, cz + k*(lp/2 + .3)))
    def b_libre(s, couche, c, d, R=None, **o): boite(s.c[couche], c, d, R, **o)
    def cone(s, c, r, h, n=12, mat='toit'):
        rangs = max(3, int(h/3)); prof = []
        for i in range(rangs): t = i/rangs; prof += [(r*(1-t)*1.02 + .25, h*t), (r*(1 - (i+1)/rangs) + .02, h*(i+1)/rangs)]
        tournage(s.c['toit'], c, prof, n); s.epi((c[0], c[1] + h, c[2]))
        for i in range(4): s.masse('cyl', (c[0], c[1] + h*(i + .5)/4, c[2]), (2*r*(1 - (i + .3)/4), h/4 + .05, 0), mat, 'Toit')
    def epi(s, c): tournage(s.c['metal'], c, [(.35, -.3), (.2, .6), (.5, 1.), (.12, 1.4), (0.01, 3.2)], 6)
    def faitage(s, a, b, r=.62):
        a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); n = max(2, int(L/2.6)); d = (b - a)/L; cote = np.cross(V(0,1,0), d)
        for i in range(n):
            p, q = a + d*(L*i/n), a + d*(L*(i + 1.08)/n); k = 1.12 - .24*(i % 1); e = s.r.uniform(.95, 1.1)
            pts = [[p0 + cote*math.cos(t)*r*kk*e*1.3 + V(0, math.sin(t)*r*kk*e - .25, 0) for t in (0, math.pi/3, 2*math.pi/3, math.pi)] for p0, kk in ((p, 1.12), (q, .92))]
            for j in range(3): s.c['toit'].face(pts[0][j], pts[0][j+1], pts[1][j+1], pts[1][j])
            s.c['toit'].face(*pts[0][::-1])
    def gouttiere(s, a, b):
        a, b = np.asarray(a, float), np.asarray(b, float); d = unit(b - a); c = np.cross(V(0,1,0), d); g = s.c['metal']
        P = [[q + c*x + V(0, y, 0) for x, y in ((-.36, .22), (-.24, -.22), (.24, -.22), (.36, .22))] for q in (a, b)]
        for i in range(3): g.face(P[0][i], P[1][i], P[1][i+1], P[0][i+1]); g.face(P[0][i+1], P[1][i+1], P[1][i], P[0][i])
    def descente(s, f, x, y0, y1): tube(s.c['metal'], [f.p(x, y1, .55), f.p(x, y0 + .8, .55), f.p(x, y0 + .3, 1.2)], .26, 6)
    def cheminee(s, x, z, y0, y1, l=3., p=2.6, pots=2, fumee=False):
        s.masse('bloc', (x, (y0+y1)/2, z), (l - .2, y1 - y0, p - .2), 'brique', 'Cheminee'); f = s.c['pierre']
        for i, (e, h) in enumerate(((.0, 0),)): pass
        g = s.c['toit']
        n = int((y1 - y0)/1.1)
        for i in range(n):
            if s.r.random() < .6:
                k = s.r.integers(4); y = y0 + (i + .5)*1.1; q = s.r.uniform(-.3, .3)
                c, d = ((x + q*l, y, z - p/2) if k == 0 else (x + q*l, y, z + p/2) if k == 1 else (x - l/2, y, z + q*p) if k == 2 else (x + l/2, y, z + q*p)), ((1.2, .55, .3) if k < 2 else (.3, .55, 1.2)); boite(g, c, d)
        for y, e in ((y1 - 1.3, .35), (y1 - .5, .7), (y1 + .1, .4)): boite(f, (x, y, z), (l + e, .62, p + e))
        for i in range(pots): tournage(g, (x + (i - (pots-1)/2)*1.3, y1 + .3, z), [(.5, 0), (.42, 1.3), (.56, 1.4), (.5, 1.7), (.3, 1.7)], 7)
        s.fumees.append([float(x), float(y1 + 2.2), float(z), 1 if fumee else 0])
    def lucarne(s, x, y, z, sens=-1, l=4.6, h=4.6, prof=6., pente=1.):
        """Fenêtre de toit. (x, y, z) : bas de sa façade ; sens : -1 vers la rue."""
        zf, zb = z, z - sens*prof; e = s.c['enduit']; n = V(0, 0, sens); f = Face((x, y, z), n, l)
        boite(e, (x, y + h/2, (zf + zb)/2), (l, h, abs(zb - zf)), sans=('-y',)); ht = l*.62
        e.face(f.p(-l/2, h, 0), f.p(l/2, h, 0), f.p(0, h + ht, 0))
        s.fenetre(f, 0, 1.0, l - 1.9, h - 1.5, volets=False, carreaux=(2, 2))
        for i in (-1, 1):
            s.b('bois', f, i*l/2 - .3, i*l/2 + .3, 0, h + .2, 0, .35); barre(s.c['bois'], f.p(i*(l/2 + .8), h - .7, .7), f.p(0, h + ht + .3, .7), .7, .35, n)
        q0, q1 = z + sens*.9, zb; a = l/2 + .9; yb = h - .9*ht/(l/2)
        L, R_ = x - a, x + a
        for (xa, k) in ((x - a, 1), (x + a, -1)):
            pts = [(xa, y + yb + .15, q0), (xa, y + yb + .15, q1), (x, y + h + ht + .25, q1), (x, y + h + ht + .25, q0)]
            if (k == 1) == (q1 > q0): s.pan(*pts, rang=2.2, tuile=2.)
            else: s.pan(pts[1], pts[0], pts[3], pts[2], rang=2.2, tuile=2.)
        s.faitage((x, y + h + ht + .35, q0), (x, y + h + ht + .35, q1), .45)
    def balcon(s, f, x, y, l=8., p=3.2, balustre=.9, couche='bois'):
        s.b(couche, f, x - l/2, x + l/2, y - .45, y, 0, p, sans=('-z',))
        for i in range(max(2, int(l/3)) ): q = x - l/2 + .6 + i*(l - 1.2)/max(1, int(l/3) - 1); s.poutre(f, (q, y - 3), (q, y - 3.02), .01, .01); barre(s.c[couche], f.p(q, y - 3.2, .1), f.p(q, y - .4, p - .4), .5, .5, f.u)
        for a, b in (((-l/2, p - .2), (l/2, p - .2)), ((-l/2, 0), (-l/2, p - .2)), ((l/2, 0), (l/2, p - .2))):
            for h in (2.9, .5): barre(s.c[couche], f.p(x + a[0], y + h, a[1]), f.p(x + b[0], y + h, b[1]), .34, .34, (0, 1, 0))
        n = int(l/balustre)
        for i in range(n + 1): boite(s.c[couche], f.p(x - l/2 + l*i/n, y + 1.6, p - .2), (.22, 2.6, .22), f.R)
        for i in (-1, 1): boite(s.c[couche], f.p(x + i*l/2, y + 1.7, p - .2), (.55, 3.6, .55), f.R)
        s.masse('bloc', f.p(x, y - .3, p/2), (l, .5, p) if abs(f.n[2]) > .5 else (p, .5, l), 'planches', 'Balcon')
    def auvent(s, f, x, y, l, p=5., chute=1.8, bandes=9):
        for i in range(bandes):
            a, b = x - l/2 + l*i/bandes, x - l/2 + l*(i+1)/bandes; co = 'accent' if i % 2 else 'tissu'
            s.c[co].face(f.p(a, y - chute, p), f.p(b, y - chute, p), f.p(b, y, .1), f.p(a, y, .1)); s.c[co].face(f.p(b, y - chute - .05, p), f.p(a, y - chute - .05, p), f.p(a, y - .05, .1), f.p(b, y - .05, .1))
            s.c[co].face(f.p(a, y - chute - .9, p), f.p(b, y - chute - .9, p), f.p(b, y - chute, p), f.p(a, y - chute, p))
        for i in (-1, 1): barre(s.c['bois'], f.p(x + i*(l/2 - .2), y - chute - 3.4, .1), f.p(x + i*(l/2 - .2), y - chute + .05, p - .2), .3, .3, f.u)
    def lierre(s, f, x0, x1, y0, y1, n=60):
        for i in range(n):
            t = s.r.random()**1.5; x = x0 + (x1 - x0)*(.5 + (s.r.random() - .5)*(1.2 - t)); y = y0 + (y1 - y0)*t; k = s.r.uniform(.7, 1.5); a = s.r.uniform(-.7, .7); c = f.p(x, y, s.r.uniform(.25, .7)); u = f.u*math.cos(a) + V(0,1,0)*math.sin(a); v = -f.u*math.sin(a) + V(0,1,0)*math.cos(a) + f.n*s.r.uniform(.1, .5)
            s.c['feuilles'].face(c - v*k*.7, c + u*k*.6, c + v*k*.6, c - u*k*.6)
    def mousse(s, a, b, c, d, n=3): # plaques de mousse sur un pan
        a, b, c, d = [np.asarray(q, float) for q in (a, b, c, d)]; nn = unit(np.cross(b - a, d - a))
        for i in range(n):
            u, v = s.r.uniform(.1, .9), s.r.uniform(.05, .6); o = a + (b-a)*u + (d-a)*v + nn*.36; e1, e2 = unit(b - a), unit(d - a); m = 9; r = s.r.uniform(1.2, 2.8)
            P = [o + nn*.25] + [o + (e1*math.cos(t) * 1.3 + e2*math.sin(t))*r*s.r.uniform(.6, 1.15) for t in np.arange(m)*2*math.pi/m]; s.c['feuilles'].brut(P, [(0, k + 1, (k + 1) % m + 1) for k in range(m)])

    # ---- bâtiments où l'on peut entrer
    def mur(s, f, y0, y1, ep=1.4, mat='pierre', trous=(), role='Mur', obstacle=True):
        """Mur épais (vers l'intérieur) avec des ouvertures (x, y, largeur, hauteur)."""
        L = f.larg/2; xs = sorted({-L, L, *[t[0] - t[2]/2 for t in trous], *[t[0] + t[2]/2 for t in trous]})
        def bloc(xa, xb, ya, yb):
            if xb - xa > .05 and yb - ya > .05: s.masse('bloc', f.p((xa+xb)/2, (ya+yb)/2, -ep/2), (xb-xa, yb-ya, ep) if abs(f.n[2]) > .5 else (ep, yb-ya, xb-xa), mat, role, o=1 if obstacle and ya < 6 else 0)
        for xa, xb in zip(xs[:-1], xs[1:]):
            ici = sorted([t for t in trous if t[0] - t[2]/2 <= xa + .01 and t[0] + t[2]/2 >= xb - .01], key=lambda t: t[1]); y = y0
            for t in ici: bloc(xa, xb, y, t[1]); y = t[1] + t[3]
            bloc(xa, xb, y, y1)
    def cadre(s, f, x, y, l, h, ep=1.4, porte=False, carreaux=(3, 3), couche='bois'):
        """Encadrement d'une ouverture traversante, avec petits bois et vitre fine."""
        for i in (-1, 1): s.b(couche, f, x + i*l/2 - .35, x + i*l/2 + .35, y, y + h, -ep - .3, .3, sans=())
        s.b(couche, f, x - l/2 - .7, x + l/2 + .7, y + h - .1, y + h + .7, -ep - .35, .35, sans=())
        if not porte:
            s.b(couche, f, x - l/2 - .7, x + l/2 + .7, y - .6, y, -ep - .5, .8, sans=())
            for i in range(1, carreaux[0]): q = x - l/2 + l*i/carreaux[0]; s.b('bois', f, q - .1, q + .1, y, y + h, -ep*.6, -ep*.4, sans=())
            for i in range(1, carreaux[1]): q = y + h*i/carreaux[1]; s.b('bois', f, x - l/2, x + l/2, q - .1, q + .1, -ep*.6, -ep*.4, sans=())
    def dur(s, c, d, ay=0.): s.masse('bloc', c, d, 'planches', 'Invisible', ay=ay)
    def table(s, x, y, z, l=5., p=3., h=3.4, ay=0., nappe=False):
        R = rot(0, ay); q = lambda a, b, c: V(x, y, z) + R @ V(a, b, c); B = s.c['bois']; boite(B, q(0, h, 0), (l, .35, p), R)
        for i in (-1, 1):
            for j in (-1, 1): boite(B, q(i*(l/2 - .4), h/2, j*(p/2 - .4)), (.4, h, .4), R)
        s.dur((x, y + h/2, z), (l, h, p), ay)
        for i in range(3): s.pichet(q(s.r.uniform(-l*.35, l*.35), h + .18, s.r.uniform(-p*.3, p*.3)))
    def pichet(s, c, k=1.): tournage(s.c['enduit'], c, [(.22*k, 0), (.3*k, .35*k), (.2*k, .7*k), (.26*k, .85*k)], 7)
    def banc(s, x, y, z, l=5., ay=0., h=1.9):
        R = rot(0, ay); q = lambda a, b, c: V(x, y, z) + R @ V(a, b, c); boite(s.c['bois'], q(0, h, 0), (l, .3, 1.2), R)
        for i in (-1, 1): boite(s.c['bois'], q(i*(l/2 - .6), h/2, 0), (.35, h, 1.), R)
    def tabouret(s, x, y, z): tournage(s.c['bois'], (x, y, z), [(.6, 1.7), (.65, 1.75), (.65, 2.), (0, 2.)], 8); [barre(s.c['bois'], (x + math.cos(a)*.6, y, z + math.sin(a)*.6), (x + math.cos(a)*.4, y + 1.75, z + math.sin(a)*.4), .2, .2) for a in (0, 2.1, 4.2)]
    def tonneau(s, c, r=1.5, h=3.6, R=None):
        f = Forme(); g = Forme(); tournage(f, (0, 0, 0), [(0, 0), (r*.8, 0), (r, h*.35), (r, h*.65), (r*.8, h), (0, h)], 10)
        for y in (.18, .82): tournage(g, (0, y*h - .14, 0), [(r*.92 + .06, 0), (r*.95 + .06, .3)], 10)
        s.c['bois'].ajouter(f, R, np.asarray(c, float)); s.c['bois'].ajouter(g, R, np.asarray(c, float))
    def etagere(s, f, x, y, l, n=3, garni=True, h=2.4):
        for i in range(n):
            s.b('bois', f, x - l/2, x + l/2, y + i*h, y + i*h + .25, 0, 1.3, sans=())
            if garni:
                for j in range(int(l/.9)): 
                    if s.r.random() < .8: tournage(s.c['accent' if s.r.random() < .4 else 'enduit'], f.p(x - l/2 + .5 + j*.9, y + i*h + .25, .65), [(.24, 0), (.26, .7), (.1, 1.), (.1, 1.35)], 6)
        for i in (-1, 1): s.b('bois', f, x + i*l/2 - .15, x + i*l/2 + .15, y - .4, y + n*h - .8, 0, 1.3, sans=())
    def foyer(s, f, x, l=7., h=6., prof=3., haut=12.):
        """Cheminée intérieure, avec un feu."""
        for i in (-1, 1): s.b('pierre', f, x + i*(l/2 - .6) - .6, x + i*(l/2 - .6) + .6, 0, h, 0, prof, sans=()); s.dur(f.p(x + i*(l/2 - .6), h/2, prof/2), (1.2, h, prof) if abs(f.n[2]) > .5 else (prof, h, 1.2))
        s.b('pierre', f, x - l/2 - .4, x + l/2 + .4, h, h + 1.2, 0, prof + .5, sans=()); s.b('pierre', f, x - l/2 + .8, x + l/2 - .8, h + 1.2, haut, 0, prof - .8, sans=()); s.b('pierre', f, x - l/2, x + l/2, 0, .4, 0, prof + 1, sans=())
        for i in range(4): barre(s.c['bois'], f.p(x - 1.6 + i*.4, .7 + .2*(i % 2), prof*.3), f.p(x + 1.4 - i*.3, .8, prof*.75), .5, .5)
        s.feux = getattr(s, 'feux', []); s.feux.append([float(q) for q in f.p(x, 1.2, prof*.5)])
    def lustre(s, x, y, z, r=2.4, corde=4.):
        tournage(s.c['bois'], (x, y, z), [(r, 0), (r + .25, .15), (r, .4), (r - .3, .2), (r, 0)], 12); [barre(s.c['bois'], (x + math.cos(a)*r, y + .3, z + math.sin(a)*r), (x, y + corde, z), .1, .1) for a in (0, math.pi/2, math.pi, -math.pi/2)]
        for i in range(6): a = i*math.pi/3; boite(s.c['enduit'], (x + math.cos(a)*r, y + .8, z + math.sin(a)*r), (.28, .9, .28))
        s.lampes.append([x, y + 1.2, z])
    def lit(s, x, y, z, ay=0., double=False):
        R = rot(0, ay); q = lambda a, b, c: V(x, y, z) + R @ V(a, b, c)
        for e in ((0, 4.4) if double else (0,)):
            boite(s.c['bois'], q(0, e + 1.4, 0), (3.6, .5, 7.4), R); boite(s.c['enduit'], q(0, e + 1.95, 0), (3.3, .6, 7.), R); boite(s.c['accent'], q(0, e + 2.3, 1.2), (3.5, .3, 4.6), R); boite(s.c['enduit'], q(0, e + 2.5, -2.6), (2.6, .55, 1.4), R)
        H = 7.6 if double else 3.4
        for i in (-1, 1):
            for j in (-1, 1): boite(s.c['bois'], q(i*1.7, H/2, j*3.6), (.4, H, .4), R)
        s.dur((x, y + (3.4 if double else 1.2), z), (3.6, 6.8 if double else 2.4, 7.4), ay)
    def gravats(s, x, z, r=5., n=26, y=0.):
        for i in range(n):
            a, d = s.r.uniform(0, 6.28), r*s.r.random()**.7; k = s.r.uniform(.5, 1.7); c = V(x + math.cos(a)*d, y + max(0, (r - d)*.34) + k*.2, z + math.sin(a)*d); u = s.r.random()
            boite(s.c['pierre' if u < .6 else 'toit' if u < .85 else 'enduit'], c, (k*1.4, k*(.9 if u < .6 else .3), k), rot(*s.r.uniform(-1, 1, 3)))
        for i in range(3): a = s.r.uniform(0, 6.28); barre(s.c['bois'], (x + math.cos(a)*r*.7, y + .4, z + math.sin(a)*r*.7), (x - math.cos(a + .4)*r*.5, y + r*.5 + s.r.uniform(0, 2), z - math.sin(a + .4)*r*.5), .7, .7)
