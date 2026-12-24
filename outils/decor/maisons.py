"""Les modèles de maisons et de bâtiments. Façade vers -Z, centre au sol. Tailles en studs."""
import math
from bati import *
REZ, ET = 10., 9.
def faces(w, p, cx=0., cz=0., z=0.):
    return dict(av=Face((cx, 0, cz - p/2), (0,0,-1), w), ar=Face((cx, 0, cz + p/2), (0,0,1), w), g=Face((cx - w/2, 0, cz), (-1,0,0), p), d=Face((cx + w/2, 0, cz), (1,0,0), p))
def corps(b, w, p, y0, y1, role='Murs', mat='enduit', cx=0., cz=0., nom=None): b.masse('bloc', (cx, (y0+y1)/2, cz), (w, y1 - y0, p), mat, role)
def socle(b, w, p, h=REZ, mat='pierre', cx=0., cz=0.): b.masse('bloc', (cx, h/2 - 2, cz), (w, h + 4, p), mat, 'Socle')
def pignon(b, f, y, h, mat='enduit', motif=True, fen=True):
    """Triangle de façade sous un toit à deux pentes."""
    w = f.larg; b.c['enduit'].face(f.p(-w/2, y, .12), f.p(w/2, y, .12), f.p(0, y + h - .1, .12))
    if motif:
        pe = h/(w/2); b.poutre(f, (-w/2 + .2, y + .4), (w/2 - .2, y + .4), l=.9, e=.46)
        for i in (-1, 1): b.poutre(f, (i*w*.2, y + .6), (i*w*.2, y + h - w*.2*pe - .3), l=.7, e=.4); b.poutre(f, (i*w*.2, y + h*.42), (i*(w/2 - h*.42/pe) , y + h*.42), l=.6, e=.36); b.poutre(f, (i*w*.38, y + .5), (i*w*.2, y + h*.4), l=.6, e=.32)
        if not fen: b.poutre(f, (0, y + .5), (0, y + h - 1), l=.8, e=.42)
    if fen: b.fenetre(f, 0, y + h*.16 + .6, min(3.2, w*.16), min(4.2, h*.42), volets=False, carreaux=(2, 2))

def grand_pignon(g):
    b = Bati(g); w, p = 22., 26.; F = faces(w, p); socle(b, w, p); y = REZ
    b.moellons(F['av'], 0, 9.4, .55); b.moellons(F['ar'], 0, 9.4, .25); b.moellons(F['g'], 0, 5, .2); b.moellons(F['d'], 0, 5, .2)
    b.porte(F['av'], -5.4, marches=2); b.fenetre(F['av'], 4.6, 3, 4.6, 4.6, fleurs=True); b.lanterne(F['av'], -1.6, 7.6)
    for e, plan in enumerate(('ffk', 'gfd')):
        d = 1.1*(e + 1); G = faces(w, p + 2*d, cz=0); corps(b, w - .1 + .02*e, p + 2*d, y, y + ET)
        for q in range(7): x = -w/2 + 1 + q*(w - 2)/6; b.b('bois', faces(w, p + 2*d - 2.2)['av'], x - .4, x + .4, y - .9, y - .05, -.2, 1.0, sans=())
        b.etage(G['av'], y, y + ET, 3, plan); b.etage(G['ar'], y, y + ET, 3, 'xfx' if e else 'fxf', fleurs=0)
        for k in 'gd': b.etage(G[k], y, y + ET, 4, 'dkfg' if e else 'xfkx', fleurs=0)
        y += ET
    G = faces(w, p + 4.4); pignon(b, G['av'], y, 15); pignon(b, G['ar'], y, 15, fen=False); b.toit_z(w, p + 4.4, y, 15); b.cheminee(6, 5, y + 2, y + 17, fumee=True)
    barre(b.c['bois'], (0, y + 12.4, -p/2 - 2), (0, y + 12.4, -p/2 - 6), .7, .7); barre(b.c['bois'], (0, y + 12.4, -p/2 - 5.6), (0, y + 9, -p/2 - 5.6), .12, .12); b.enseigne(F['av'], 9.6, 9.0, 'cle')
    return b
def longue(g):
    b = Bati(g); w, p = 32., 25.; F = faces(w, p); socle(b, w, p); y = REZ
    b.moellons(F['av'], 0, 4.4, .8); b.moellons(F['ar'], 0, 4, .4)
    b.porte(F['av'], 0, 4.8, marches=1); b.lanterne(F['av'], 4.2, 8.4)
    for x in (-11.4, -5.9, 7.2, 12.2): b.fenetre(F['av'], x, 3.2, 3., 4.4, fleurs=x < 0)
    for x in (-10, 0, 10): b.fenetre(F['ar'], x, 3.2, 3.2, 4.4)
    G = faces(w + .8, p + 1.6); corps(b, w + .8, p + 1.6, y, y + ET); b.etage(G['av'], y, y + ET, 6, 'fxffxf'); b.etage(G['ar'], y, y + ET, 6, 'kfdgfk', fleurs=0)
    for k in 'gd': b.etage(G[k], y, y + ET, 4, 'xfdk', fleurs=0)
    y += ET
    for k in 'gd': pignon(b, G[k], y, 14)
    b.toit_x(w + .8, p + 1.6, y, 14); pe = 14/((p + 1.6)/2)
    for x in (-10, 0, 10): b.lucarne(x, y + 2.6, -(p + 1.6)/2 + 2.4, prof=6.6)
    b.cheminee(12, 3.4, y + 3, y + 17.5); b.mousse((-16, y, -14.9), (-1, y, -14.9), (-1, y + 14, 0), (-16, y + 14, 0), 0)
    b.descente(G['av'], w/2 - .1, 0, y - 1.6); return b
def encorbellement(g):
    b = Bati(g); w, p = 24., 24.; F = faces(w, p); socle(b, w, p); y = REZ
    b.moellons(F['av'], 0, 9.4, .4); b.porte(F['av'], 6.4, 4.2); b.fenetre(F['av'], -5.6, 3, 5.4, 4.8, carreaux=(4, 2)); b.lanterne(F['av'], 2.6, 8); b.enseigne(F['av'], -11, 9, 'chope')
    b.moellons(F['ar'], 0, 5, .4); b.porte(F['ar'], -4)
    for e, plan in enumerate(('fxxf', 'kffk', 'flf')):
        d = 1.25*(e + 1); n = len(plan); G = faces(w + d*.6, p + 2*d); corps(b, w + d*.6, p + 2*d, y, y + ET); H = faces(w + d*.6, p + 2*d - 2.5)
        for q in range(8): x = -w/2 + .8 + q*(w - 1.6)/7; b.b('bois', H['av'], x - .4, x + .4, y - .85, y - .05, -.2, 1.15, sans=())
        b.b('bois', G['av'], -w/2, w/2, y - .3, y + .5, -.1, .55, sans=()); b.etage(G['av'], y, y + ET, n, plan, fleurs=.4); b.etage(G['ar'], y, y + ET, 4, 'xffx', fleurs=0)
        for k in 'gd': b.etage(G[k], y, y + ET, 4, ('xfgx', 'dxfk', 'xkfd')[e], fleurs=0)
        y += ET
    G = faces(w + 2.2, p + 7.5); pignon(b, G['g'], y, 17); pignon(b, G['d'], y, 17); b.toit_x(w + 2.2, p + 7.5, y, 17); b.lucarne(-5, y + 2.8, -(p + 7.5)/2 + 2.6, prof=6); b.lucarne(5, y + 2.8, -(p + 7.5)/2 + 2.6, prof=6); b.cheminee(-8, 5, y + 4, y + 20, fumee=True); return b
def chaumiere(g):
    b = Bati(g); w, p, h = 26., 19., 9.; F = faces(w, p); socle(b, w, p, h)
    for k, d in (('av', .85), ('ar', .5), ('g', .6), ('d', .6)): b.moellons(F[k], 0, h - .3, d, 1.4)
    b.porte(F['av'], -2, 4.2, 6.9); b.fenetre(F['av'], -8.6, 2.8, 3., 3.6, fleurs=True); b.fenetre(F['av'], 6, 2.8, 3.4, 3.6); b.fenetre(F['ar'], 4, 2.8, 3, 3.6); b.fenetre(F['g'], 0, 2.8, 3, 3.6)
    b.teintes['toit'] = 'chaume' # toit de chaume, épais et arrondi
    f = b.c['toit']; lw, lp, H = w + 4.6, p + 6, 13.; n = 9; m = 7; P = []
    for i in range(n):
        x = -lw/2 + lw*i/(n-1); bo = 1 - .035*abs(i - (n-1)/2)
        for j in range(m*2 + 1):
            t = (j - m)/m; z = t*lp/2; y = h + H*(1 - abs(t)**1.25)*bo - 1.6*abs(t) + b.r.uniform(-.16, .16); P.append((x, y, z + b.r.uniform(-.1, .1)))
    k = 2*m + 1; T = []
    for i in range(n-1):
        for j in range(k-1): a, c, d, e = i*k+j, i*k+j+1, (i+1)*k+j+1, (i+1)*k+j; T += [(a, c, d), (a, d, e)]
    f.brut(P, T)
    for z in (-1, 1): boite(f, (0, h - 1.9, z*(lp/2 - .5)), (lw, 1.2, 1.3), rot(z*.3))
    for i in (0, n-1):
        x = P[i*k][0]; s_ = 1 if i else -1
        for j in range(k-1): a, c = P[i*k+j], P[i*k+j+1]; q = [a, c, (c[0] - s_*.2, c[1] - 1.5, c[2]), (a[0] - s_*.2, a[1] - 1.5, a[2])]; f.face(*(q if s_ < 0 else q[::-1]))
    for i in range(12): barre(b.c['bois'], (-lw/2 + 1 + i*(lw - 2)/11, h + H*.97, -.2), (-lw/2 + 1.9 + i*(lw - 2)/11, h + H*.86, -2.4), .22, .22); barre(b.c['bois'], (-lw/2 + 1 + i*(lw - 2)/11, h + H*.97, .2), (-lw/2 + 1.9 + i*(lw - 2)/11, h + H*.86, 2.4), .22, .22)
    for z, ay in ((-1, 0.), (1, math.pi)): b.masse('coin', (0, h + H/2 - 2.1, z*lp/4), (w - .2, H - .8, lp/2 - .3), 'chaume', 'Toit', ay=ay)
    for k_ in 'gd':
        q = F[k_]; b.c['enduit'].face(q.p(-p/2, h, .1), q.p(p/2, h, .1), q.p(p*.28, h + H*.44, .1), q.p(0, h + H*.74, .1), q.p(-p*.28, h + H*.44, .1)); b.poutre(q, (0, h), (0, h + H*.7)); b.poutre(q, (-p/2, h + .4), (p/2, h + .4))
    b.cheminee(8.5, 0, h + 6, h + H + 4, pots=1, fumee=True)
    for i in range(3): # tas de bois contre le mur
        for j in range(6 - i): tube(b.c['bois'], [F['d'].p(-6 + j*1.25 + i*.62, .65 + i*1.08, .1), F['d'].p(-6 + j*1.25 + i*.62, .65 + i*1.08, 3.)], .6, 6, True, (True, True))
    b.lierre(F['ar'], -12, -4, .5, 8, 46); return b
def boutique(g):
    b = Bati(g); w, p = 28., 25.; F = faces(w, p); socle(b, w, p); y = REZ
    for i in range(5): x = -w/2 + .5 + i*(w - 1)/4; b.b('bois', F['av'], x - .5, x + .5, 0, 9.4, 0, .6)
    b.b('bois', F['av'], -w/2, w/2, 8.6, 9.8, 0, .8); b.porte(F['av'], 3.4, 4.4, 7.2, marches=1); b.fenetre(F['av'], -10.3, 2.6, 5, 5, volets=False, carreaux=(4, 3)); b.fenetre(F['av'], -3.4, 2.6, 5, 5, volets=False, carreaux=(4, 3)); b.fenetre(F['av'], 10.4, 2.6, 5, 5, volets=False, carreaux=(4, 3)); b.moellons(F['av'], 0, 2, .9, 1.)
    b.auvent(F['av'], -6.8, 9.2, 13.4); b.enseigne(F['av'], 7.2, 9.4, 'pain'); b.moellons(F['ar'], 0, 9, .3); b.porte(F['ar'], 6)
    for i in range(3): x = -11 + i*3.4; b.b('bois', F['av'], x - 1.4, x + 1.4, 1.6, 2.5, .6, 3.4, sans=()); [boule(b.c['accent' if i % 2 else 'feuilles'], F['av'].p(x + q*.8, 2.8, 2 + b.r.uniform(-.7, .7)), .55, 6, 4) for q in (-1, 0, 1)]
    for e, plan in enumerate(('ffff', 'xffx')):
        G = faces(w + .6*(e+1), p + 1.4*(e+1)); corps(b, w + .6*(e+1), p + 1.4*(e+1), y, y + ET); b.etage(G['av'], y, y + ET, 4, plan, fleurs=.5); b.etage(G['ar'], y, y + ET, 4, 'fkdf', fleurs=0)
        for k in 'gd': b.etage(G[k], y, y + ET, 4, 'xfkd', fleurs=0)
        y += ET
    G = faces(w + 1.2, p + 2.8); b.croupe(w + 1.2, p + 2.8, y, 13, haut=.12); b.cheminee(-7, 2, y + 6, y + 17); b.cheminee(8, 4, y + 6, y + 16.4, fumee=True); return b
def bourgeoise(g):
    b = Bati(g); w, p = 34., 26.; F = faces(w, p); H = REZ + 1 + 2*ET; b.masse('bloc', (0, H/2 - 2, 0), (w, H + 4, p), 'pierre', 'Socle')
    for k in F: b.chaines(F[k], 0, H); b.b('pierre', F[k], -F[k].larg/2 - .3, F[k].larg/2 + .3, 10.4, 11.3, 0, .7); b.b('pierre', F[k], -F[k].larg/2 - .8, F[k].larg/2 + .8, H - .9, H + .3, 0, 1.3); b.b('pierre', F[k], -F[k].larg/2 - .2, F[k].larg/2 + .2, 0, 2.2, 0, .5)
    b.porte(F['av'], 0, 5.4, 8, marches=3, double=True); b.lanterne(F['av'], -4.8, 8.6); b.lanterne(F['av'], 4.8, 8.6)
    for x in (-12.4, -7, 7, 12.4): b.fenetre(F['av'], x, 3, 3.2, 5.4, volets=False, pierre=True)
    for x in (-12.4, -6.4, 6.4, 12.4): b.fenetre(F['av'], x, 12.6, 3.2, 5.6, volets=True, pierre=True, fleurs=abs(x) < 7); b.fenetre(F['av'], x, 21.8, 3.2, 5, volets=True, pierre=True)
    b.fenetre(F['av'], 0, 12, 4.4, 6.6, volets=False, pierre=True, carreaux=(2, 4)); b.fenetre(F['av'], 0, 21.8, 3.6, 5, volets=False, pierre=True); b.balcon(F['av'], 0, 11.6, 9, 3.4)
    for k in ('ar', 'g', 'd'):
        for x in ((-11, 0, 11) if k == 'ar' else (-6.5, 6.5)):
            for y in (3, 12.6, 21.8): b.fenetre(F[k], x, y, 3.2, 5, volets=False, pierre=True)
    b.croupe(w + .6, p + .6, H + .2, 11, haut=.42, deb=1.); 
    for x in (-10, 0, 10): b.lucarne(x, H + 1.6, -p/2 + 1.2, l=4.4, h=4.4, prof=5)
    b.cheminee(-13, 0, H + 3, H + 16, 2.8, 4.4, 3); b.cheminee(13, 0, H + 3, H + 16, 2.8, 4.4, 3); return b
def arcades(g):
    b = Bati(g); w, p = 36., 26.; F = faces(w, p); y = REZ + 1; b.masse('bloc', (0, y/2 - 2, 3), (w, y + 4, p - 6), 'pierre', 'Socle'); R = Face((0, 0, -p/2 + 6), (0,0,-1), w); n = 4; l = w/n
    for i in range(n + 1): x = -w/2 + i*l + (1. if i == 0 else -1. if i == n else 0); b.masse('bloc', (x, y/2 - 1, -p/2 + 1.1), (2., y + 2, 2.2), 'pierre', 'Pilier'); b.b('pierre', F['av'], -x - 1.25, -x + 1.25, 0, 1.4, -2.4, .3, sans=()); b.b('pierre', F['av'], -x - 1.2, -x + 1.2, 5.6, 6.3, -2.3, .25, sans=())
    for i in range(n): # cintres
        x = -w/2 + (i + .5)*l; r = l/2 - 1.; m = 9
        for z, s_ in ((.0, 1), (-2.2, -1)):
            for j in range(m):
                a, c = math.pi*j/m, math.pi*(j+1)/m; q = [(x + r*math.cos(a), 5.8 + r*.95*math.sin(a)), (x + r*math.cos(c), 5.8 + r*.95*math.sin(c)), (x + r*math.cos(c), y), (x + r*math.cos(a), y)]; P = [F['av'].p(u, v, z) for u, v in q]; b.c['pierre'].face(*(P if s_ < 0 else P[::-1]))
        for j in range(m): a, c = math.pi*j/m, math.pi*(j+1)/m; b.c['pierre'].face(*[F['av'].p(x + r*math.cos(t), 5.8 + r*.95*math.sin(t), z) for t, z in ((a, 0), (a, -2.2), (c, -2.2), (c, 0))])
        if i in (0, 2, 3): b.fenetre(R, x, 3, 4.4, 5, volets=False, carreaux=(3, 3))
        else: b.porte(R, x, 4.6, 7.4)
    b.lanterne(R, 4.6, 9); b.lanterne(R, -9.2, 9); b.enseigne(F['av'], -16.6, 10, 'botte')
    b.moellons(F['ar'], 0, 10, .35); b.porte(F['ar'], 8)
    for e, plan in enumerate(('fxffxf', 'kfkkfd')):
        G = faces(w + .4*e, p + 1.2*e); corps(b, w + .4*e, p + 1.2*e, y, y + ET); b.etage(G['av'], y, y + ET, 6, plan, fleurs=.4); b.etage(G['ar'], y, y + ET, 6, 'xffffx', fleurs=0)
        for k in 'gd': b.etage(G[k], y, y + ET, 4, 'gfxd', fleurs=0)
        y += ET
    G = faces(w + .4, p + 1.2)
    for k in 'gd': pignon(b, G[k], y, 15)
    b.toit_x(w + .4, p + 1.2, y, 15)
    for x in (-12, -4, 4, 12): b.lucarne(x, y + 2.4, -(p + 1.2)/2 + 2.2, l=4.2, h=4.2, prof=6)
    b.cheminee(-15, 2, y + 6, y + 18.6, fumee=True); b.cheminee(9, 4, y + 5, y + 17.6); return b
def etroite(g):
    b = Bati(g); w, p = 17., 22.; F = faces(w, p); socle(b, w, p, REZ); y = REZ; b.moellons(F['av'], 0, 9.4, .7); b.moellons(F['g'], 0, 9, .3); b.moellons(F['d'], 0, 9, .3); b.porte(F['av'], 3.6, 4., 7.2, marches=2); b.fenetre(F['av'], -4, 3.4, 3.2, 4.4, fleurs=True); b.lanterne(F['av'], .4, 8)
    for e, plan in enumerate(('ff', 'ff', 'xf', 'ff')):
        d = .5*(e + 1) if e < 3 else 1.5; G = faces(w + d*.4, p + 2*d); corps(b, w + d*.4, p + 2*d, y, y + ET); b.etage(G['av'], y, y + ET, 2, plan, fleurs=.5); b.etage(G['ar'], y, y + ET, 3, 'xfx', fleurs=0)
        for k in 'gd': b.etage(G[k], y, y + ET, 4, ('xfkg', 'dxfx', 'fxgk', 'xxfd')[e], fleurs=0)
        y += ET
    b.balcon(faces(w + .4, p + 2)['av'], 0, REZ + ET + .3, 10, 2.6); b.croupe(w + .6, p + 3, y, 19, deb=1.5); b.cheminee(4.6, 3, y + 5, y + 19, 2.6, 2.6, 1); return b
def deux_pignons(g):
    b = Bati(g); w, p = 34., 25.; F = faces(w, p); socle(b, w, p); y = REZ; b.moellons(F['av'], 0, 9.4, .5); b.moellons(F['ar'], 0, 6, .3); b.porte(F['av'], 0, 5, 7.8, marches=2, double=True); b.lanterne(F['av'], -4, 8.4); b.lanterne(F['av'], 4, 8.4)
    for x in (-12.4, -7.4, 7.4, 12.4): b.fenetre(F['av'], x, 3, 3., 4.6, fleurs=abs(x) > 10)
    G = faces(w + .6, p + 1.6); corps(b, w + .6, p + 1.6, y, y + ET); b.etage(G['av'], y, y + ET, 6, 'fxffxf', fleurs=.4); b.etage(G['ar'], y, y + ET, 6, 'fxkdxf', fleurs=0)
    for k in 'gd': b.etage(G[k], y, y + ET, 4, 'xffk', fleurs=0)
    y += ET
    for k in 'gd': pignon(b, G[k], y, 12)
    b.toit_x(w + .6, p + 1.6, y, 12, deb=(1.5, 1.2))
    for i in (-1, 1): # les deux pignons avancés
        cx = i*w/4; l = w/2 - 1.4; q = Face((cx, 0, -p/2 - 2.2), (0,0,-1), l); corps(b, l, 8, y, y + 5, cx=cx, cz=-p/2 + 1.8); b.etage(q, y, y + 5, 3, 'xlx', fleurs=0); pignon(b, q, y + 5, 11.4); b.toit_z(l, 14.8, y + 5, 11.4, cx=cx, cz=-p/2 + 5.2, deb=(1.2, 1.2), gouttieres=False)
        b.masse('coin', (cx, y + 5 + 5.4, -p/2 + 2.), (8, 10.6, l/2), 'enduit', 'Murs2', ay=math.pi/2*i) if False else None
    b.cheminee(0, 4, y + 5, y + 19, 3.4, 2.8, 3, fumee=True); return b
def atelier(g):
    b = Bati(g); w, p = 30., 25.; F = faces(w, p); H = REZ + 2; b.masse('bloc', (0, H/2 - 2, 0), (w, H + 4, p), 'brique', 'Socle')
    for k in ('av', 'ar'): b.chaines(F[k], 0, H)
    b.porte(F['av'], -6, 10, 9.4, marches=0, double=True); b.fenetre(F['av'], 7.6, 3.6, 7, 5.6, volets=False, carreaux=(5, 4)); b.fenetre(F['ar'], -7, 3.6, 7, 5.6, volets=False, carreaux=(5, 4)); b.fenetre(F['ar'], 7, 3.6, 7, 5.6, volets=False, carreaux=(5, 4)); b.enseigne(F['av'], 1.4, 10.4, 'marteau')
    y = H; G = faces(w + .8, p + 1.6); corps(b, w + .8, p + 1.6, y, y + 8); b.etage(G['av'], y, y + 8, 5, 'vfvfv', fleurs=0, volets=False); b.etage(G['ar'], y, y + 8, 5, 'fvfvf', fleurs=0, volets=False)
    for k in 'gd': b.etage(G[k], y, y + 8, 4, 'vfvx', fleurs=0, volets=False)
    y += 8
    for k in 'gd': pignon(b, G[k], y, 10)
    b.toit_x(w + .8, p + 1.6, y, 10, manque=.03); f = b.c['toit']; tournage(f, (10, 0, 5), [(3.4, 14), (2.9, y + 22), (3.7, y + 22.4), (3.7, y + 24), (2.4, y + 24)], 12); b.masse('cyl', (10, (y + 24)/2, 5), (6, y + 24, 0), 'brique', 'Cheminee'); b.fumees.append([10., y + 26., 5., 1])
    for i in range(7): tournage(b.c['bois'], (10, 0, 5), [(3.42 - i*.07, 15 + i*4.4), (3.42 - i*.07, 15.4 + i*4.4)], 12)
    q = F['d']; b.toit_auvent = None; b.pan(q.p(-10, 9, 8), q.p(10, 9, 8), q.p(10, 12, .2), q.p(-10, 12, .2)); b.masse('bloc', q.p(0, 10.3, 4.1), (8.4, .5, 20.6), 'toit', 'Appentis', az=-math.atan2(3, 8))
    for i in (-1, 0, 1): barre(b.c['bois'], q.p(i*9.4, 0, 7.4), q.p(i*9.4, 9, 7.4), .8, .8)
    return b
def tourelle(g):
    b = Bati(g); w, p = 28., 25.; F = faces(w, p); socle(b, w, p); y = REZ; b.moellons(F['av'], 0, 9.4, .5); b.moellons(F['g'], 0, 9.4, .3); b.porte(F['av'], 2, 4.6, marches=2); b.fenetre(F['av'], -8, 3, 3.4, 4.6, fleurs=True); b.lanterne(F['av'], 5.6, 8); b.fenetre(F['ar'], 0, 3, 4, 4.6)
    for e, plan in enumerate(('fkff', 'ffxf')):
        G = faces(w + .5*(e+1), p + 1.2*(e+1)); corps(b, w + .5*(e+1), p + 1.2*(e+1), y, y + ET); b.etage(G['av'], y, y + ET, 4, plan, fleurs=.4); b.etage(G['ar'], y, y + ET, 4, 'xffx', fleurs=0)
        for k in 'gd': b.etage(G[k], y, y + ET, 4, 'fxkf', fleurs=0)
        y += ET
    G = faces(w + 1, p + 2.4); [pignon(b, G[k], y, 14) for k in 'gd']; b.toit_x(w + 1, p + 2.4, y, 14); b.lucarne(-3, y + 2.6, -(p + 2.4)/2 + 2.4)
    cx, cz, r = 13.6, -12.6, 5.6; ht = y + 7; b.masse('cyl', (cx, ht/2 - 1, cz), (2*r, ht + 2, 0), 'pierre', 'Tourelle')
    for i in range(int(ht/1.6)): # pierres de la tourelle
        for j in range(16):
            if b.r.random() < .42: a = 2*math.pi*(j + .5*(i % 2))/16; boite(b.c['pierre'], (cx + math.cos(a)*r, .8 + i*1.6, cz + math.sin(a)*r), (.5, 1.4, 2.), rot(0, -a))
    for y0 in (REZ, REZ + ET, ht - .6): tournage(b.c['pierre'], (cx, y0 - .3, cz), [(r, 0), (r + .55, .15), (r + .55, .8), (r, 1)], 18)
    for i, y0 in enumerate((5, 13.4, 22, 30)):
        a = -1.9 + .5*(i % 3); n = (math.cos(a), 0, math.sin(a)); b.fenetre(Face((cx + n[0]*(r - .1), 0, cz + n[2]*(r - .1)), n, 4), 0, y0, 2., 4., volets=False, pierre=True, carreaux=(2, 2))
    b.cone((cx, ht, cz), r + 1.1, 17, 14); b.cheminee(-9, 4, y + 5, y + 18, fumee=True); return b
def longere(g):
    b = Bati(g); w, p, h = 40., 20., 9.6; F = faces(w, p); socle(b, w, p, h)
    for k, d in (('av', .7), ('ar', .5), ('g', .5), ('d', .5)): b.moellons(F[k], 0, h - .5, d, 1.5)
    b.porte(F['av'], 4, 4.2, 7); b.porte(F['av'], -12, 8, 7.6, marches=0, double=True)
    for x in (-3.4, 10.6, 16): b.fenetre(F['av'], x, 2.8, 3., 3.8, fleurs=x > 0)
    for x in (-13, -3, 8): b.fenetre(F['ar'], x, 2.8, 3, 3.8)
    b.b('bois', F['av'], -w/2, w/2, h - .6, h + .5, 0, .6); [pignon(b, F[k], h, 12.4) for k in 'gd']; b.toit_x(w, p, h, 12.4, deb=(1.6, 2)); [b.lucarne(x, h + 2.8, -p/2 + 2.3, l=4.2, h=4) for x in (-8, 8)]; b.cheminee(16, 0, h + 8, h + 17, fumee=True); b.cheminee(-2, 1, h + 8, h + 16)
    b.lierre(F['g'], -8, 4, .5, 9, 40); b.mousse((20, h - 1, -12), (-20, h - 1, -12), (-20, h + 12.4, 0), (20, h + 12.4, 0), 6); return b
def grange(g):
    b = Bati(g); w, p, h = 34., 27., 14.; F = faces(w, p); b.masse('bloc', (0, h/2 - 2, 0), (w, h + 4, p), 'planches', 'Socle')
    for k in F:
        f = F[k]; n = int(f.larg/1.7)
        for i in range(n): x = -f.larg/2 + (i + .5)*f.larg/n; b.b('bois', f, x - .72, x + .72, 1.4 + b.r.uniform(-.2, .3), h - b.r.uniform(0, .3), 0, b.r.uniform(.12, .3))
        b.b('pierre', f, -f.larg/2, f.larg/2, 0, 1.5, 0, .5)
    for q in (-1, 1): # grandes portes en croix
        x0 = q*4.3; b.b('accent', F['av'], x0 - 4.2, x0 + 4.2, .6, 11.6, .3, .6)
        for a, c in (((x0 - 4, 1), (x0 + 4, 11.2)), ((x0 + 4, 1), (x0 - 4, 11.2)), ((x0 - 4, 1), (x0 + 4, 1)), ((x0 - 4, 11.2), (x0 + 4, 11.2)), ((x0 - 4, 1), (x0 - 4, 11.2)), ((x0 + 4, 1), (x0 + 4, 11.2))): b.poutre(F['av'], a, c, .7, .25, z=.58)
    for k in ('av', 'ar'): # pignon en planches et toit brisé
        f = F[k]; b.c['bois'].face(f.p(-w/2, h, .1), f.p(w/2, h, .1), f.p(w*.3, h + 9.5, .1), f.p(0, h + 14, .1), f.p(-w*.3, h + 9.5, .1)); b.b('accent', f, -2.6, 2.6, h + 1.6, h + 7, .1, .5); b.poutre(f, (-2.6, h + 1.8), (2.6, h + 6.8), .5, .3, z=.5); b.poutre(f, (-w/2, h + .2), (w/2, h + .2), 1., .5)
    barre(b.c['bois'], (0, h + 11.4, -p/2), (0, h + 11.4, -p/2 - 5), .8, .8)
    z0, z1 = -p/2 - 1.6, p/2 + 1.6; a, m, t = (w/2 + 1.6, h - 1.4), (w*.3 + .3, h + 9.8), (0, h + 14.4)
    for s_ in (-1, 1):
        for (x0, y0), (x1, y1) in ((a, m), (m, t)):
            q = [(s_*x0, y0, z0), (s_*x0, y0, z1), (s_*x1, y1, z1), (s_*x1, y1, z0)]; b.pan(*(q if s_ < 0 else (q[1], q[0], q[3], q[2])), manque=.02)
        b.masse('coin', (s_*(w*.3 + (w/2 - w*.3)/2 + .6), h + 4.2, 0), (z1 - z0 - .4, 11., w/2 - w*.3 + 1.6), 'toit', 'Toit', ay=-s_*math.pi/2); b.masse('coin', (s_*w*.15, h + 9.5 + 2.2, 0), (z1 - z0 - .4, 4.5, w*.3), 'toit', 'Toit', ay=-s_*math.pi/2)
    b.masse('bloc', (0, h + 4.7, 0), (w*.6, 9.6, p), 'planches', 'Murs'); b.faitage((0, h + 14.5, z0 - .1), (0, h + 14.5, z1 + .1)); return b
def hotel(g):
    b = Bati(g); w, p = 46., 33.; F = faces(w, p); H = 12 + 3*9.6; b.masse('bloc', (0, H/2 - 2, 0), (w, H + 4, p), 'pierre', 'Socle'); av = Face((0, 0, -p/2 - 2), (0,0,-1), 16); b.masse('bloc', (0, H/2 - 2, -p/2 - 1), (16, H + 4, 2.4), 'pierre', 'AvantCorps')
    for k in F:
        f = F[k]; b.chaines(f, 0, H, 1.9)
        for y, e, q in ((0, .6, 2.4), (11.4, .9, 1.), (21, .5, .7), (H - 1.3, 1.6, 1.6)): b.b('pierre', f, -f.larg/2 - e, f.larg/2 + e, y, y + q, 0, e)
    for y, e, q in ((0, .6, 2.4), (11.4, .9, 1.), (21, .5, .7), (H - 1.3, 1.6, 1.6)): b.b('pierre', av, -8 - e, 8 + e, y, y + q, 0, e)
    b.porte(av, 0, 6.4, 9, marches=3, double=True); b.lanterne(av, -5.6, 9.4); b.lanterne(av, 5.6, 9.4)
    for i in (-6.6, -3.9, 3.9, 6.6): tournage(b.c['pierre'], av.p(i, 12.4, 1.2), [(.95, 0), (.75, .6), (.72, 14), (1.05, 14.8), (1.05, 15.6)], 10)
    b.b('pierre', av, -8.4, 8.4, 28, 29.4, 0, 2.4); b.c['pierre'].face(av.p(-8.6, 29.4, 2.4), av.p(8.6, 29.4, 2.4), av.p(0, 34.2, 2.4))
    for i in (-1, 1): barre(b.c['pierre'], av.p(i*9, 29.3, 1.3), av.p(0, 34.6, 1.3), 1., 2.8, av.n)
    for y, h in ((13.4, 6.6), (22.6, 5.4)): b.fenetre(av, 0, y, 4.6, h, volets=False, pierre=True, carreaux=(2, 4))
    b.fenetre(av, 0, 31 + .6, 3.6, 4.8, volets=False, pierre=True) if False else None
    for x in (-19, -13.4, 13.4, 19):
        b.fenetre(F['av'], x, 3.4, 3.4, 6.2, volets=False, pierre=True); b.fenetre(F['av'], x, 13.4, 3.4, 6.2, volets=True, pierre=True, fleurs=True); b.fenetre(F['av'], x, 22.8, 3.4, 5.6, volets=True, pierre=True); b.fenetre(F['av'], x, 32, 3., 4.6, volets=False, pierre=True)
    for i in (-1, 1): b.balcon(F['av'], i*16.2, 12.4, 10.6, 3., couche='bois')
    for k in ('ar', 'g', 'd'):
        for x in ((-17, -8.5, 0, 8.5, 17) if k == 'ar' else (-9, 0, 9)):
            for y in (3.4, 13.4, 22.8, 32): b.fenetre(F[k], x, y, 3.4, 5, volets=False, pierre=True, rideaux=False)
    b.croupe(w + .6, p + .6, H + .2, 12, haut=.5, deb=1.); [b.lucarne(x, H + 1.4, -p/2 + 1, l=4.6, h=4.8, prof=5) for x in (-17, -8.5, 8.5, 17)]; b.cheminee(-19, 0, H + 3, H + 17, 3, 5, 3); b.cheminee(19, 0, H + 3, H + 17, 3, 5, 3); return b
def manoir(g):
    b = Bati(g); w, p = 40., 32.; F = faces(w, p); H = 11 + 2*9.6; b.masse('bloc', (0, H/2 - 2, 0), (w, H + 4, p), 'pierre', 'Socle')
    for k in F:
        f = F[k]; b.chaines(f, 0, H, 1.9); [b.b('pierre', f, -f.larg/2 - e, f.larg/2 + e, y, y + q, 0, e) for y, e, q in ((0, .6, 2.), (10.4, .8, .9), (H - 1.1, 1.4, 1.4))]
    bow = [(-6.4, 0.), (-4., 4.), (4., 4.), (6.4, 0.)] # avancée vitrée à trois pans
    for x0 in (-11.,):
        b.masse('bloc', (-x0, 10, -p/2 - 1.8), (9.6, 24, 3.8), 'pierre', 'Oriel')
        for i in range(3):
            (xa, za), (xb, zb) = bow[i], bow[i+1]; A, B = F['av'].p(x0 + xa, 0, za), F['av'].p(x0 + xb, 0, zb); u = unit(B - A); n = np.cross(u, V(0,1,0)); f = Face((A + B)/2, n, np.linalg.norm(B - A))
            b.c['enduit'].face(f.p(-f.larg/2, 0), f.p(f.larg/2, 0), f.p(f.larg/2, 22), f.p(-f.larg/2, 22)); l = 2.6 if i != 1 else 5.4
            b.fenetre(f, 0, 3, l, 6, volets=False, pierre=True, carreaux=(2 if i != 1 else 3, 3)); b.fenetre(f, 0, 13, l, 6, volets=False, pierre=True, carreaux=(2 if i != 1 else 3, 3)); [b.b('pierre', f, -f.larg/2 - .2, f.larg/2 + .2, y, y + 1, 0, .6) for y in (0, 10.4, 21.4)]
    b.porte(F['av'], 3, 5.6, 8.6, marches=3, double=True); b.lanterne(F['av'], -1.4, 9); b.lanterne(F['av'], 7.4, 9)
    for x in (11.6, 16.6): b.fenetre(F['av'], x, 3.2, 3.2, 5.6, volets=False, pierre=True)
    for x in (3, 11, 16.6): b.fenetre(F['av'], x, 12.8, 3.2, 5.6, pierre=True, fleurs=True, volets=x != 11)
    for x in (-16, -8, 3, 11, 16.6): b.fenetre(F['av'], x, 22.6, 3, 4.6, volets=False, pierre=True)
    for k in ('ar', 'g', 'd'):
        for x in ((-14, -4.6, 4.6, 14) if k == 'ar' else (-8, 0, 8)):
            for y in (3.2, 12.8, 22.4): b.fenetre(F[k], x, y, 3.2, 4.8, volets=False, pierre=True, rideaux=False)
    b.croupe(w + .4, p + .4, H + .2, 15); [b.lucarne(x, H + 2.4, -p/2 + 2, l=4.6, h=4.8, prof=6) for x in (-9, 9)]; b.cheminee(-15, 4, H + 3, H + 17, 3, 4, 3); b.cheminee(15, 4, H + 3, H + 17, 3, 4, 3, fumee=True); b.lierre(F['d'], -14, 0, .5, 22, 90); return b
MODELES = dict(grand_pignon=grand_pignon, longue=longue, encorbellement=encorbellement, chaumiere=chaumiere, boutique=boutique, bourgeoise=bourgeoise, arcades=arcades, etroite=etroite, deux_pignons=deux_pignons, atelier=atelier, tourelle=tourelle, longere=longere, grange=grange, hotel=hotel, manoir=manoir)
