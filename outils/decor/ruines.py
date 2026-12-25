"""Ce qui reste après l'explosion du Titan Colossal : décombres noircis, maisons éventrées, toits troués, braises dans l'écorce."""
from batiments import *
def decombre(g, w=26., p=24., coin=12., cheminee=24., pente=1.):
    """Tout près du centre : un tas de gravats, un angle de mur encore debout et une cheminée, assez hauts pour accrocher un câble."""
    b = Bati(g); F = faces(w, p); r = b.r
    # Le grand tas : un dôme bosselé fait de blocs, plus haut au milieu.
    n = 11
    for i in range(n):
        for j in range(n):
            x, z = ((i + .5)/n - .5)*w*1.12 + r.uniform(-.8, .8), ((j + .5)/n - .5)*p*1.12 + r.uniform(-.8, .8); q = math.hypot(x/(w*.56), z/(p*.56))
            if q > 1.08: continue
            h = max(.3, 5.2*pente*(1 - q**1.6)*(.75 + .5*r.random())); k = r.uniform(1.6, 3.1); u = r.random()
            boite(b.c['pierre' if u < .62 else 'enduit' if u < .84 else 'toit'], (x, h - k*.3, z), (k*1.35, k*(.95 if u < .84 else .35), k), rot(*r.uniform(-.7, .7, 3)))
    for i in range(46): # éclats de tuiles et de pierre autour
        a, d = r.uniform(0, 6.28), r.uniform(.5, .72); k = r.uniform(.4, 1.1); boite(b.c['toit' if i % 3 == 0 else 'pierre'], (math.cos(a)*d*w, k*.2, math.sin(a)*d*p), (k*1.4, k*.6, k), rot(*r.uniform(-1, 1, 3)))
    for i in range(9): # poutres calcinées plantées dans le tas
        a = r.uniform(0, 6.28); d = r.uniform(.1, .36); x, z = math.cos(a)*d*w, math.sin(a)*d*p; L = r.uniform(6, 13); t = r.uniform(.25, .95); e = V(math.cos(a + r.uniform(-1.4, 1.4))*math.cos(t), math.sin(t), math.sin(a)*math.cos(t)); barre(b.c['bois'], V(x, 1.2, z) - e*2, V(x, 1.2, z) + e*L, r.uniform(.7, 1.), .8)
    # Restes de murs : très bas partout, un angle plus haut.
    for k, f in F.items():
        m = 5; L = f.larg/m
        for i in range(m):
            fin = (k == 'ar' and i == 0) or (k == 'd' and i == m - 1); t = coin*r.uniform(.8, 1.05) if fin else coin*.55 if (k == 'ar' and i == 1) or (k == 'd' and i == m - 2) else r.uniform(.6, 3.6); x = -f.larg/2 + (i + .5)*L
            if t < 1.4: continue
            if fin or t > 5: d = (L + .02, t + 2, 1.6) if abs(f.n[2]) > .5 else (1.6, t + 2, L + .02); b.masse('bloc', f.p(x, t/2 - 1, -.8), d, 'pierre', 'Mur', o=1)
            for j in range(5): a = x - L/2 + (j + .5)*L/5; b.b('pierre' if t < 9 else 'enduit', f, a - L/9.6, a + L/9.6, -1, t + r.uniform(-1.3, 1.3)*min(1, t/4), -1.5, .05, sans=())
    if cheminee:
        x, z = -w*.2, p*.12; b.cheminee(x, z, -1, cheminee, 3.6, 3.1, pots=0)
        for j in range(5): boite(b.c['pierre'], (x + r.uniform(-1.4, 1.4), cheminee + r.uniform(-.2, .8), z + r.uniform(-1.1, 1.1)), (1.1, r.uniform(.6, 1.5), 1.1), rot(0, r.uniform(-.3, .3), 0))
        boite(b.c['pierre'], (x, 2.6, z - 2), (6.4, 6, 2.2)); boite(b.c['bois'], (x, 4.2, z - 3.12), (3.4, 2.8, .1)) # l'âtre, noir de suie
    b.masse('bloc', (0, .6, 0), (w*.9, 3., p*.9), 'pierre', 'Gravats'); b.masse('bloc', (0, 2.2*pente, 0), (w*.52, 4.4*pente, p*.52), 'pierre', 'Gravats', ay=.4)
    b.teintes['bois'] = 'brule'; b.fumees.append([w*.12, 5., 0., 2]); return b
def toit_creve(g, m=11):
    """Un trou dans un toit, posé à plat sur la pente : rayon 1, le haut du toit vers +Z, dehors vers +Y."""
    b = Bati(g); r = b.r; R = [r.uniform(.68, 1.06) for _ in range(m)]; P = [V(math.cos(2*math.pi*i/m)*R[i], .075, math.sin(2*math.pi*i/m)*R[i]*.86) for i in range(m)]
    b.c['accent'].brut([V(0, .075, 0)] + P, [(0, (k + 1) % m + 1, k + 1) for k in range(m)])
    for i in range(5): x = -.72 + i*.36; q = r.uniform(.3, .84); barre(b.c['bois'], (x, .1, -.8), (x + r.uniform(-.05, .05), .1 + r.uniform(-.02, .1), -.8 + 1.7*q), .075, .09)
    for i in range(3): z = -.5 + i*.42; barre(b.c['bois'], (-.85, .14, z), (-.85 + r.uniform(.6, 1.6), .14, z + r.uniform(-.04, .04)), .05, .05)
    for i in range(m*2): # tuiles soulevées tout autour
        a = 2*math.pi*(i + r.uniform(-.3, .3))/(m*2); q = r.uniform(.84, 1.12); boite(b.c['toit'], (math.cos(a)*q, .1, math.sin(a)*q*.86), (.24, .05, .22), rot(r.uniform(-.5, .5), r.uniform(-.3, .3), r.uniform(-.5, .5)))
    return b
def braises(f, haut, r):
    """Fissures rougeoyantes : de petites bandes de l'écorce, décollées de quelques centimètres."""
    P, T = f.tout(); g = Forme()
    if not len(T): return g
    bas = P[:, 1].max()*.62; voisins = {}
    for i, t in enumerate(T):
        for a, c in ((0, 1), (1, 2), (2, 0)): voisins.setdefault(tuple(sorted((tuple(np.round(P[t[a]], 2)), tuple(np.round(P[t[c]], 2))))), []).append(i)
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); A = np.linalg.norm(n, axis=1); n = n/np.maximum(A, 1e-9)[:, None]; C = P[T].mean(1); bon = np.where((C[:, 1] > .5) & (C[:, 1] < bas) & (A > 1e-4))[0]
    if not len(bon): return g
    for i in r.choice(bon, min(len(bon), 44), replace=False):
        a, c, d = P[T[i]]; e = max(np.linalg.norm(c - a), np.linalg.norm(d - c), np.linalg.norm(a - d)); lg, ls = min(e*.8, haut*.09), min(e*.12, haut*.006)
        v = unit(V(0, 1, 0) - n[i]*n[i][1] + r.uniform(-.25, .25, 3)); u = unit(np.cross(v, n[i])); o = C[i] + n[i]*.05; k = 4
        z = [o + v*lg*(j/k - .5) + u*r.uniform(-1, 1)*ls*1.6 for j in range(k + 1)]; q = [ls*math.sin(math.pi*(j + .25)/(k + .5)) for j in range(k + 1)]
        for j in range(k): g.face(z[j] - u*q[j], z[j] + u*q[j], z[j+1] + u*q[j+1], z[j+1] - u*q[j+1])
    return g
MAISONS = dict(decombre_a=lambda g: decombre(g), decombre_b=lambda g: decombre(g, 30., 24., 15., 0., 1.15), decombre_c=lambda g: decombre(g, 24., 26., 9., 30., .9))
OBJETS = dict(toit_creve=lambda g: toit_creve(g), toit_creve_b=lambda g: toit_creve(g + 5, 9))
