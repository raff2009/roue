"""Bâtiments où l'on peut entrer (taverne, maison, caserne, église) et maisons en ruine."""
from maisons import *
def plancher(b, w, p, y=0.12, mat='planches', cz=0.): b.masse('bloc', (0, y - .5, cz), (w, 1.1, p), mat, 'Sol')
def interieur(F, w, p, ep=1.4): return dict(av=Face((0,0,-p/2+ep), (0,0,1), w), ar=Face((0,0,p/2-ep), (0,0,-1), w), g=Face((-w/2+ep,0,0), (1,0,0), p), d=Face((w/2-ep,0,0), (-1,0,0), p))
def taverne(g):
    b = Bati(g); w, p, h = 44., 32., 12.; F = faces(w, p); I = interieur(F, w, p); plancher(b, w, p)
    tr = [(0, 0, 6, 9)] + [(x, 3.2, 5, 5.2) for x in (-15.5, -8.5, 8.5, 15.5)]; b.mur(F['av'], 0, h, trous=tr); [b.cadre(F['av'], *t, porte=t[1] == 0, carreaux=(4, 3)) for t in tr]
    b.mur(F['ar'], 0, h, trous=[(12, 0, 5, 8.4), (-6, 3.2, 5, 5)]); b.cadre(F['ar'], 12, 0, 5, 8.4, porte=True); b.cadre(F['ar'], -6, 3.2, 5, 5)
    for k in 'gd': b.mur(F[k], 0, h, trous=[(-7, 3.2, 4.4, 5)]); b.cadre(F[k], -7, 3.2, 4.4, 5)
    b.moellons(F['av'], 0, 3, .8); b.moellons(F['g'], 0, 3, .5); b.moellons(F['d'], 0, 3, .5); b.moellons(F['ar'], 0, 3, .4)
    b.b('accent', F['av'], -3.1, -2.6, 0, 9, -4.8, -.2, sans=()) # porte ouverte
    b.lanterne(F['av'], -4.8, 9.6); b.lanterne(F['av'], 4.8, 9.6); b.enseigne(F['av'], -11.8, 11.4, 'chope')
    y = h; b.masse('bloc', (0, h + .5, 0), (w, 1.2, p), 'planches', 'Plafond')
    for i in range(9): boite(b.c['bois'], (-w/2 + 2.6 + i*(w - 5.2)/8, h - .55, 0), (.9, .9, p - 2.8))
    for e, plan in enumerate(('fxffffxf', 'xfkffdfx')):
        G = faces(w + .8*(e+1), p + 1.6*(e+1)); corps(b, w + .8*(e+1), p + 1.6*(e+1), y + (.9 if e == 0 else 0), y + ET); b.etage(G['av'], y, y + ET, 8, plan, fleurs=.4); b.etage(G['ar'], y, y + ET, 8, 'xffxxffx', fleurs=0)
        for k in 'gd': b.etage(G[k], y, y + ET, 5, 'fxkxf', fleurs=0)
        y += ET
    G = faces(w + 1.6, p + 3.2); [pignon(b, G[k], y, 17) for k in 'gd']; b.toit_x(w + 1.6, p + 3.2, y, 17); [b.lucarne(x, y + 2.8, -(p + 3.2)/2 + 2.6, prof=6.5) for x in (-15, -5, 5, 15)]; b.cheminee(-17, 6, y + 6, y + 21, 3.6, 3, 3, fumee=True); b.cheminee(12, 5, y + 6, y + 20)
    # salle : comptoir, tonneaux, tables, foyer
    boite(b.c['bois'], (12, 2., 4), (14, 4, .6)); boite(b.c['bois'], (12, 4.1, 3.7), (15, .4, 2.2)); b.dur((12, 2, 4), (15, 4.2, 2)); [boite(b.c['accent'], (6.4 + i*2.8, 2., 3.65), (2.2, 2.8, .2)) for i in range(5)]
    b.etagere(I['ar'], -3.4, 3.4, 6.4) if False else b.etagere(Face((w/2 - 1.4, 0, 9), (-1,0,0), 10), 0, 3.2, 9); [b.pichet((6 + i*1.7, 4.3, 3.6 + (i % 2)*.4), 1.2) for i in range(8)]
    for i in range(3): b.tonneau((7 + i*3.4, .2, 12.6), 1.6, 4)
    for i in range(2): b.tonneau((8.7 + i*3.4, 5.6, 14.6), 1.5, 3.8, rot(math.pi/2)); 
    b.dur((10.4, 2, 12.6), (10.4, 4, 3.4)); b.foyer(I['g'], 6, 8, 6, 3.2, 11.4)
    for x, z in ((-13, -9), (-4, -8), (-13, 0), (-4, 1), (7, -8), (15, -8)):
        b.table(x, .2, z, 5.4, 3.2); b.banc(x, .2, z - 2.8, 5); b.banc(x, .2, z + 2.8, 5)
    for i in range(4): b.tabouret(7 + i*3, .2, .8)
    b.lustre(-8, 8, -4); b.lustre(9, 8, -5); return b
def maison_ouverte(g):
    b = Bati(g); w, p, h = 30., 25., 11.; F = faces(w, p); I = interieur(F, w, p); plancher(b, w, p); tr = [(-4, 0, 5.4, 8.4), (7.6, 3, 5, 4.8), (-11.4, 3, 3.6, 4.8)]; b.mur(F['av'], 0, h, trous=tr); [b.cadre(F['av'], *t, porte=t[1] == 0) for t in tr]
    b.mur(F['ar'], 0, h, trous=[(-6, 3, 4.6, 4.8), (7, 3, 4.6, 4.8)]); [b.cadre(F['ar'], x, 3, 4.6, 4.8) for x in (-6, 7)]
    for k in 'gd': b.mur(F[k], 0, h, trous=[(6 if k == 'g' else -6, 3, 4, 4.8)]); b.cadre(F[k], 6 if k == 'g' else -6, 3, 4, 4.8)
    [b.moellons(F[k], 0, 2.8, .7) for k in F]; b.b('accent', F['av'], -6.9, -6.4, 0, 8.4, -4.6, -.2, sans=()); b.lanterne(F['av'], .2, 9)
    y = h; b.masse('bloc', (0, h + .5, 0), (w, 1.2, p), 'planches', 'Plafond'); [boite(b.c['bois'], (-w/2 + 2.4 + i*(w - 4.8)/6, h - .5, 0), (.8, .8, p - 2.8)) for i in range(7)]
    G = faces(w + .8, p + 1.8); corps(b, w + .8, p + 1.8, y + .9, y + ET); b.etage(G['av'], y, y + ET, 5, 'fxfkf', fleurs=.5); b.etage(G['ar'], y, y + ET, 5, 'xfxfx', fleurs=0); [b.etage(G[k], y, y + ET, 4, 'fxkf', fleurs=0) for k in 'gd']; y += ET
    [pignon(b, G[k], y, 14) for k in 'gd']; b.toit_x(w + .8, p + 1.8, y, 14); [b.lucarne(x, y + 2.6, -(p + 1.8)/2 + 2.4) for x in (-7, 7)]; b.cheminee(12, 3, y + 4, y + 18, 3.2, 2.8, 2, fumee=True)
    b.foyer(I['d'], 4, 7, 5.6, 3, 10.6); b.table(3, .2, 1, 6, 3.4); b.banc(3, .2, -1.8, 5.4); b.banc(3, .2, 3.8, 5.4); b.lit(-11.4, .2, 7, 0.); b.lit(-6.6, .2, 7, 0.); b.etagere(I['ar'], 0, 3, 5, 3); b.tonneau((12, .2, -8.6), 1.3, 3.2); b.tonneau((9.2, .2, -9.6), 1.2, 3); b.lustre(3, 7, 1, 1.7, 3.6)
    for i in range(6): boite(b.c['bois'], (-11.6, .6 + i*1.6, -8.6 + i*1.4), (4, .4, 1.6)) # escalier
    for i in range(6): b.masse('bloc', (-11.6, .4 + i*.8, -8.6 + i*1.4), (4, .8 + i*1.6, 1.5), 'planches', 'Marche') if i < 5 else None
    return b
def caserne(g):
    b = Bati(g); w, p, h = 92., 32., 13.; F = faces(w, p); I = interieur(F, w, p); plancher(b, w, p, mat='pierre'); X = [x for x in range(-40, 41, 10)]
    tr = [(0, 0, 9, 10.4)] + [(x, 3.6, 4, 5.8) for x in X if abs(x) > 9]; b.mur(F['av'], 0, h, 1.8, trous=tr); [b.cadre(F['av'], *t, ep=1.8, porte=t[1] == 0, carreaux=(2, 4), couche='pierre') for t in tr]
    tr = [(-24, 0, 6, 9)] + [(x, 3.6, 4, 5.8) for x in X if abs(x + 24) > 6]; b.mur(F['ar'], 0, h, 1.8, trous=tr); [b.cadre(F['ar'], *t, ep=1.8, porte=t[1] == 0, carreaux=(2, 4), couche='pierre') for t in tr]
    [b.mur(F[k], 0, h, 1.8, trous=[(0, 3.6, 4, 5.8)]) for k in 'gd']; [b.cadre(F[k], 0, 3.6, 4, 5.8, ep=1.8, couche='pierre') for k in 'gd']
    for k in F: f = F[k]; b.chaines(f, 0, h + 18, 1.9); [b.b('pierre', f, -f.larg/2 - e, f.larg/2 + e, y, y + q, 0, e) for y, e, q in ((0, .6, 2.6) if k != 'av' and k != 'ar' else (12.4, .7, 1.), (h, .7, 1.), (h + 17, 1.1, 1.3))]
    b.masse('bloc', (0, h + 9, 0), (w, 18.2, p), 'pierre', 'Etages'); [boite(b.c['bois'], (-w/2 + 4 + i*(w - 8)/12, h - .7, 0), (1.1, 1.2, p - 3.6)) for i in range(13)]
    for k in ('av', 'ar'):
        for x in X: b.fenetre(F[k], x, h + 2.6, 3.4, 5, volets=False, pierre=True, rideaux=False); b.fenetre(F[k], x, h + 10.6, 3.4, 4.6, volets=False, pierre=True, rideaux=False)
    for k in 'gd': [b.fenetre(F[k], x, y, 3.4, 4.8, volets=False, pierre=True, rideaux=False) for x in (-8, 8) for y in (h + 2.6, h + 10.6)]
    [b.lanterne(F['av'], x, 10.6) for x in (-6.4, 6.4)]; y = h + 18.2; [pignon(b, F[k], y, 14) for k in 'gd']; b.toit_x(w, p, y, 14, deb=(1.4, 1.8)); [b.lucarne(x, y + 2.4, -p/2 + 2, prof=6.4) for x in (-36, -24, -12, 12, 24, 36)]; [b.cheminee(x, 5, y + 6, y + 18) for x in (-30, 30)]
    # donjon carré au-dessus de l'entrée
    T = faces(20., 20., 0, -p/2 + 8); b.masse('bloc', (0, h + 26, -p/2 + 8), (20, 50, 20), 'pierre', 'Donjon'); [(b.chaines(T[k], h + 1, h + 51, 2.), b.moellons(T[k], h + 20, h + 50, .22, 2.)) for k in T]
    for k in T: [b.fenetre(T[k], x, yy, 2.4, 5, volets=False, pierre=True, rideaux=False) for x in (-4.6, 4.6) for yy in (h + 22, h + 38)]; b.b('pierre', T[k], -11.2, 11.2, h + 50, h + 52, -1, 1.2, sans=())
    for i in range(5):
        for k in T: b.b('pierre', T[k], -10.6 + i*4.8, -8 + i*4.8, h + 52, h + 55, -1.4, 1., sans=()) if i < 5 else None
    b.masse('bloc', (0, h + 51.4, -p/2 + 8), (22, 1.4, 22), 'pierre', 'Terrasse')
    # dortoir à gauche, armurerie au milieu, réfectoire à droite
    for i in range(6):
        for z in (-10, 9): b.lit(-42 + i*5.6, .2, z, 0. if z > 0 else math.pi, True)
    for i in range(3): b.table(24 + (i % 2)*0, .2, -8 + i*8, 26, 3); b.banc(24, .2, -10.6 + i*8, 25); b.banc(24, .2, -5.4 + i*8, 25)
    for x in (-8.6, 8.6): b.masse('bloc', (x, h/2, 5), (1, h, 20), 'pierre', 'Cloison', o=1)
    R = I['ar']
    for i in range(12): barre(b.c['enduit'], R.p(-6.6 + i*1.2, 1.2, .5), R.p(-6.4 + i*1.2, 7.4, .3), .3, .12); boite(b.c['accent'], R.p(-6.6 + i*1.2, 1.4, .5), (.4, 1.4, .3), R.R)
    [b.b('bois', R, -7.4, 7.4, yy, yy + .5, 0, .9, sans=()) for yy in (2.8, 6)]; b.table(0, .2, 4, 8, 5); b.etagere(Face((8, 0, 8), (-1,0,0), 8), 0, 3, 7, 3); b.lustre(-26, 9, 0, 2.6, 3); b.lustre(24, 9, 0, 2.6, 3); b.lustre(0, 9, 2, 2, 3); return b
def eglise(g):
    b = Bati(g); w, p, h = 42., 92., 40.; F = faces(w, p); plancher(b, w, p, mat='pierre'); zz = [-30, -15, 0, 15, 30]
    b.mur(F['av'], 0, h, 2.4, trous=[(0, 0, 11, 17), (0, 0, .01, .01)][:1]); 
    for k in 'gd': b.mur(F[k], 0, h, 2.4, trous=[(z, 10, 6, 20) for z in zz])
    b.mur(F['ar'], 0, h, 2.4, trous=[(x, 10, 5, 20) for x in (-11, 0, 11)])
    def ogive(f, x, y, l, hh, ep=2.4):
        """Fenêtre haute en ogive : fausse pointe en pierre, vitrail, meneaux."""
        for i in (-1, 1): b.b('pierre', f, x + i*(l/2 + .2) - .6, x + i*(l/2 + .2) + .6, y - .4, y + hh, -ep - .3, .5, sans=())
        b.b('pierre', f, x - l/2 - 1.2, x + l/2 + 1.2, y - 1.2, y - .2, -ep - .5, 1., sans=()); ym = y + hh - l*.9
        for z in (.3, -ep - .1):
            s_ = 1 if z > 0 else -1; pts = [(x - l/2, ym), (x - l/2 + l*.1, ym + l*.42), (x - l*.2, ym + l*.72), (x, ym + l*.92)]
            for i_ in (1, -1):
                q = [f.p(x + i_*(a - x), c, z) for a, c in pts]; coin_ = f.p(x + i_*(-l/2), y + hh, z); haut = f.p(x, y + hh, z)
                for a, c in zip(q[:-1], q[1:]): b.c['pierre'].face(*([a, c, coin_] if i_*s_ > 0 else [a, coin_, c]))
                b.c['pierre'].face(*([q[-1], haut, coin_] if i_*s_ > 0 else [q[-1], coin_, haut]))
        b.c['vitres'].face(f.p(x - l/2, y, -ep/2), f.p(x + l/2, y, -ep/2), f.p(x + l/2, y + hh, -ep/2), f.p(x - l/2, y + hh, -ep/2)); b.c['vitres'].face(f.p(x + l/2, y, -ep/2 - .02), f.p(x - l/2, y, -ep/2 - .02), f.p(x - l/2, y + hh, -ep/2 - .02), f.p(x + l/2, y + hh, -ep/2 - .02))
        for q in (-l/6, l/6): b.b('pierre', f, x + q - .16, x + q + .16, y, y + hh, -ep/2 - .3, -ep/2 + .3, sans=())
        for i in range(1, 6): b.b('bois', f, x - l/2, x + l/2, y + hh*i/6 - .08, y + hh*i/6 + .08, -ep/2 - .15, -ep/2 + .15, sans=())
    for k in 'gd': [ogive(F[k], z, 10, 6, 20) for z in zz]
    [ogive(F['ar'], x, 10, 5, 20) for x in (-11, 0, 11)]
    for k in 'gd': # contreforts
        f = F[k]
        for z in (-38, -22.5, -7.5, 7.5, 22.5, 38): b.masse('bloc', f.p(z, 16, 2.2), (4.6, 34, 3.2), 'pierre', 'Contrefort', o=1); b.c['pierre'].face(f.p(z - 1.7, 33, 4.6), f.p(z + 1.7, 33, 4.6), f.p(z + 1.7, 38, 0), f.p(z - 1.7, 38, 0)); b.b('pierre', f, z - 1.9, z + 1.9, 12, 13, 0, 5, sans=()); b.b('pierre', f, z - 1.9, z + 1.9, 0, 3, 0, 5.4, sans=())
        b.b('pierre', f, -p/2, p/2, h - 1.6, h + .4, 0, 1.4); b.b('pierre', f, -p/2, p/2, 0, 2.4, 0, .8)
    b.moellons(F['ar'], 2, 38, .12, 2.2); G = F
    for k in ('ar',): b.c['pierre'].face(F[k].p(-w/2, h, .1), F[k].p(w/2, h, .1), F[k].p(0, h + 30, .1)); b.b('pierre', F[k], -w/2 - .8, w/2 + .8, h - 1, h + .4, 0, 1.2)
    b.teintes['toit'] = 'ardoise'; b.toit_z(w, p, h, 30, deb=(2., .6), mat='ardoise')
    b.masse('bloc', (0, h - .6, 0), (w - 4.6, 1., p - 4.6), 'planches', 'Voute')
    # intérieur : colonnes, bancs, autel, tapis
    for z in (-28, -14, 0, 14, 28):
        for x in (-12.4, 12.4):
            tournage(b.c['pierre'], (x, 0, z), [(2.2, 0), (2.2, 1.6), (1.5, 2.2), (1.4, 28), (2.1, 30), (2.4, 31.4)], 10); b.masse('cyl', (x, 20, z), (2.7, 39, 0), 'pierre', 'Colonne', o=1)
            a = 1 if x < 0 else -1; barre(b.c['pierre'], (x, 31, z), (x + a*12.4, 39, z), 1.1, 1.3)
    for i in range(9):
        for x in (-6.4, 6.4): z = -20 + i*4.6; b.banc(x, .2, z, 8.4, h=2.); boite(b.c['bois'], (x, 3.4, z - .7 + 1.4), (8.4, 1.7, .25)); b.dur((x, 1.4, z), (8.4, 2.6, 1.4))
    boite(b.c['accent'], (0, .7, 4), (4, .08, 64)); b.masse('bloc', (0, 1, 38), (26, 2, 12), 'pierre', 'Estrade'); boite(b.c['pierre'], (0, 3.8, 38), (8, 3.6, 3.4)); b.c['enduit'] and boite(b.c['enduit'], (0, 5.7, 38), (8.6, .25, 3.8)); b.dur((0, 3.8, 38), (8, 3.6, 3.4)); [b.pichet((x, 5.8, 38), 1.6) for x in (-3, 3)]
    [b.lustre(0, 20, z, 3.4, 19) for z in (-16, 10)]
    # clocher : la base est un porche, le haut est ouvert avec sa cloche
    cz, t, H = -p/2 - 9, 22., 104.; T = faces(t, t, 0, cz); ep = 3.
    b.mur(T['av'], 0, 30, ep, trous=[(0, 0, 10, 16)]); [b.mur(T[k], 0, 30, ep) for k in 'gd']; b.masse('bloc', (0, 30 + 27, cz), (t, 54, t), 'pierre', 'Clocher'); plancher(b, t, t, mat='pierre', cz=cz)
    for r_, e in ((5.4, 1.2), (6.6, 2.4)): # portail à voussures
        for i in range(9): a0, a1 = math.pi*i/9, math.pi*(i+1)/9; f = T['av']; b.c['pierre'].face(*[f.p(math.cos(a)*q, 10.8 + math.sin(a)*q, e*.6) for a, q in ((a0, r_), (a0, r_ + 1.), (a1, r_ + 1.), (a1, r_))])
        for i in (-1, 1): b.b('pierre', T['av'], i*(r_ + .5) - .5, i*(r_ + .5) + .5, 0, 10.8, 0, e*.6, sans=())
    for k in T:
        f = T[k]; b.moellons(f, 2, 82, .1, 2.4); [b.b('pierre', f, i*(t/2 - 1.6) - 2, i*(t/2 - 1.6) + 2, 0, 84, 0, 1.6 - .0) for i in (-1, 1)]; [b.b('pierre', f, -t/2 - 1.7, t/2 + 1.7, y, y + 1.6, 0, 2.) for y in (30, 56, 83)]
        for x in (-3.6, 3.6): b.fenetre(f, x, 62, 2.6, 15, volets=False, pierre=True, carreaux=(1, 8), rideaux=False)
        if k != 'ar': b.fenetre(f, 0, 36, 3.4, 12, volets=False, pierre=True, carreaux=(2, 5), rideaux=False)
    R_ = T['av']; tournage(b.c['pierre'], R_.p(0, 52, .8), [(3.9, 0), (3.9, .9), (2.9, .9), (2.9, .2)], 16, axe=2) if False else None
    for i in (-1, 1): # beffroi ouvert
        for j in (-1, 1): b.masse('bloc', (i*(t/2 - 2), 93, cz + j*(t/2 - 2)), (4, 18.5, 4), 'pierre', 'Beffroi'); [boite(b.c['pierre'], (i*(t/2 - 2), y, cz + j*(t/2 - 2)), (4.8, 1, 4.8)) for y in (86, 100)]
    b.masse('bloc', (0, 103, cz), (t + 2, 2, t + 2), 'pierre', 'Corniche'); boite(b.c['bois'], (0, 100.6, cz), (18, 1.2, 1.2)); b.objets.append(dict(o='cloche', p=[0., 100., cz], a=0.))
    a = b.c['toit']; q = [(0, 104, 13.), (0, 108, 10.4), (0, 168, .3)]
    for (y0, r0), (y1, r1) in (((104, 13.), (109, 9.6)), ((109, 9.6), (170, .3))):
        n = 8
        for i in range(n):
            a0, a1 = math.pi/n + 2*math.pi*i/n, math.pi/n + 2*math.pi*(i+1)/n; P = [(math.cos(x)*r, y, cz - math.sin(x)*r) for x, r, y in ((a0, r0, y0), (a1, r0, y0), (a1, r1, y1), (a0, r1, y1))]; b.pan(*P, rang=3.6, tuile=3.)
    for i in range(6): y0 = 104 + i*10.6; r = 2*max(1.2, 9.4*(1 - (y0 + 6 - 109)/61)); b.masse('cyl', (0, y0 + 5.3, cz), (min(r, 19)*.86, 10.7, 0), 'ardoise', 'Fleche')
    for i in (-1, 1): [tournage(b.c['pierre'], (i*(t/2 - .6), 104, cz + j*(t/2 - .6)), [(1.6, 0), (1.6, 4), (2, 4.4), (0.05, 13)], 8) for j in (-1, 1)]
    b.epi((0, 169.4, cz)); return b
def ruine(g, w=28., p=25., et=1, restes=(.95, .5, .75, .3), brule=False):
    b = Bati(g); F = faces(w, p); r = b.r; cimes = []; H = [REZ + et*ET*q for q in restes]
    for (k, h) in zip(('av', 'g', 'ar', 'd'), H):
        f = F[k]; n = 4; L = f.larg/n
        for i in range(n):
            t = h * (1 - .55*abs(i - r.uniform(.5, 2.5))/n) * r.uniform(.8, 1.08); t = max(t, 3.); x = -f.larg/2 + (i + .5)*L
            if k == 'ar': cimes.append((-x, t))
            if k == 'av' and i == 1: # brèche de la porte
                if t > 10: b.masse('bloc', f.p(x, (8.4 + t)/2, -.8), (L, t - 8.4, 1.6), 'pierre' if t < 12 else 'enduit', 'Mur')
                b.b('bois', f, x - L/2 - .1, x + L/2 + .1, 7.7, 8.6, -1.7, .3, sans=()); continue
            y1 = min(t, REZ); d = (L + .02, y1 + 2, 1.6) if abs(f.n[2]) > .5 else (1.6, y1 + 2, L + .02); b.masse('bloc', f.p(x, y1/2 - 1, -.8), d, 'pierre', 'Mur', o=1)
            if t > REZ: d = (L + .02, t - REZ, 1.2) if abs(f.n[2]) > .5 else (1.2, t - REZ, L + .02); b.masse('bloc', f.p(x, (REZ + t)/2, -.7), d, 'enduit', 'Mur')
            # arête cassée : blocs de tailles différentes au sommet
            for j in range(6): a = x - L/2 + (j + .5)*L/6; e = r.uniform(.2, 2.4)*(1 - .3*abs(j - 2.5)/2.5); b.b('pierre' if t < REZ + 2 else 'enduit', f, a - L/12*1.05, a + L/12*1.05, t - .6, t + e, -1.55 if t < REZ + 2 else -1.25, .05, sans=())
            if t > REZ + 3: b.poutre(f, (x - L/2 + .4, REZ), (x - L/2 + .4, t + r.uniform(.5, 3)), .85, .45); b.poutre(f, (x - L/2 + .4, REZ + .6), (x + L/2, t - .4), .7, .36)
        b.moellons(f, 0, min(h, REZ) - 1.4, .5); b.poutre(f, (-f.larg/2, REZ + .4), (f.larg/2*r.uniform(-.2, 1), REZ + .4), .95, .5) if h > REZ + 1 else None
    b.fenetre(F['av'], w*.27, 3, 3.6, 4.6, volets=False, rideaux=False) if H[0] > 9 else None
    for i in range(7): # poutres du plancher et de la charpente, cassées
        x = -w/2 + 2.4 + i*(w - 4.8)/6; q = r.uniform(.25, 1); barre(b.c['bois'], (x, REZ - .4, p/2 - .4), (x + r.uniform(-.5, .5), REZ - .4 - (1 - q)*r.uniform(2, 9), p/2 - .4 - (p - 1)*q), .8, .9)
    for x, y in cimes: # chevrons cassés, encore posés sur le mur du fond
        q = r.uniform(4, 8); barre(b.c['bois'], (x, y - .3, p/2 - .2), (x + r.uniform(-.8, .8), y + q*1.1, p/2 - q), .7, .7)
    if H[2] > REZ + 3 and not brule: # un morceau de toit tient encore
        y = H[2] - 1; b.pan((-1, y, p/2 + 1.6), (w/2 + .6, y, p/2 + 1.6), (w/2 - 1, y + 10, 3.4), (4, y + 10, 3.4), manque=.22)
        for i in range(4): barre(b.c['bois'], (1.4 + i*4, y - .3, p/2 + 1.2), (3 + i*3.2, y + 9.8, 3.4), .6, .6)
    for x, z, q in ((-w*.2, p*.1, 6.4), (w*.24, -p*.16, 5.4), (w*.1, -p/2 - 3.4, 5.), (w/2 + 2.6, p*.1, 5.6)): b.gravats(x, z, q, 30); b.masse('bloc', (x, q*.08, z), (q*1.1, q*.34, q*1.1), 'pierre', 'Gravats')
    if brule: b.teintes['bois'] = 'brule'; b.fumees.append([0., 4., 0., 2])
    else: b.lierre(F['g'], -8, 6, .5, max(5, H[1] - 1), 60)
    return b
MODELES = dict(taverne=taverne, maison_ouverte=maison_ouverte, caserne=caserne, eglise=eglise, ruine_a=lambda g: ruine(g), ruine_b=lambda g: ruine(g, 24., 23., 2, (.9, .7, .35, .6)), ruine_c=lambda g: ruine(g, 32., 25., 1, (.4, .9, .6, .8), True))
