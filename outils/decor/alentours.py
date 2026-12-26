"""Les arbres et les massifs des alentours, style dessin animé : gros volumes ronds, dessus clair, dessous sombre.
Usage : python3 alentours.py  (écrit assets/integres/objet_d_al_*_forme.txt). Hauteur normale : environ 60."""
from base import *
from nature import ecorce, branche
def bosse(f, c, r, rng, plat=.8, n=8, m=5, relief=.08):
    """Une boule de feuillage : douce, un peu bosselée, jamais parfaite."""
    boule(f, c, r, n, m, relief, rng, True, (1, plat, 1))
def dessus(f, c, r, rng, plat=.8):
    """La même boule, un peu plus haute et coupée : seul le dessus éclairé dépasse."""
    boule(f, np.asarray(c, float) + V(0, r*.17, 0), r*.93, 8, 4, .06, rng, True, (1, plat, 1))
def arbre(tronc, boules, rng, plat=.8, clairs=1.):
    t, f, c = tronc, Forme(), Forme()
    for b in boules: bosse(f, b[:3], b[3], rng, plat)
    H = max(b[1] + b[3] for b in boules)
    for b in boules:
        if b[1] > H*.42 or b[3] > 9: dessus(c, b[:3], b[3]*clairs, rng, plat)
    return dict(tronc=t, feuilles=f, clair=c)
def rond(rng):
    t = Forme(); ecorce(t, [(0,-3,0),(0,4,0),(.8,16,.4),(.2,28,0),(0,40,0)], [3.6,2.5,1.9,1.5,.7], 9, rng, .1, 5); B = [(0,44,0,14)]
    for i in range(6): a = i*1.05 + rng.uniform(-.2,.2); p = (math.cos(a)*11, 33 + (i % 3)*3.4, math.sin(a)*11); branche(t, (.4,20 + i,.2), (math.cos(a),1.1,math.sin(a)), 14, .9, rng, 4); B.append((*p, rng.uniform(8.6,10.6)))
    return arbre(t, B, rng)
def haut(rng):
    t = Forme(); ecorce(t, [(0,-3,0),(0,4,0),(-.6,20,.5),(.4,40,0),(0,62,0)], [3.1,2.1,1.6,1.1,.4], 8, rng, .09, 4); B = []
    for i in range(7): a = i*2.4; q = 5.4*(1 - i/9); B.append((math.cos(a)*q, 28 + i*6.6, math.sin(a)*q, 9.8 - abs(i - 2)*.95))
    return arbre(t, B, rng, 1.)
def large(rng):
    t = Forme(); ecorce(t, [(0,-3,0),(0,4,0),(1.2,12,.6),(.4,20,1.2),(0,27,.6)], [4.6,3.3,2.6,2.1,1.2], 10, rng, .12, 6); B = [(0,38,0,12)]
    for i in range(8): a = i*.785 + rng.uniform(-.15,.15); d = 15 + (i % 2)*4; branche(t, (.5,15 + i*.6,.8), (math.cos(a),.62,math.sin(a)), 19, 1.2, rng, 4); B.append((math.cos(a)*d, 29 + (i % 3)*3, math.sin(a)*d, rng.uniform(8,10)))
    return arbre(t, B, rng, .68)
def sapin(rng):
    """Des étages de branches, larges en bas, avec un bord qui retombe."""
    t, f, c = Forme(), Forme(), Forme(); ecorce(t, [(0,-3,0),(0,4,0),(0,30,0),(0,66,0)], [2.6,1.8,1.2,.2], 7, rng, .08, 4); n = 12
    for i in range(6):
        y = 13 + i*9.4; R = 14.6 - i*2.15; h = 15.5 - i*.8
        for g, dy, k in ((f, 0, 1.), (c, 1.6, .8)):
            P = []; 
            for q, (r, z) in enumerate(((R*k, 0), (R*k*.62, h*.3), (R*k*.1, h))):
                for j in range(n): a = 2*math.pi*(j + i*.37)/n; e = r*(1 + (.13 if j % 2 else -.1)*(q == 0) + rng.uniform(-.03,.03)); P.append((math.cos(a)*e, y + dy + z - (1.9 if q == 0 and j % 2 else 0), -math.sin(a)*e))
            P.append((0, y + dy + h*.16, 0)); T = []
            for q in range(2):
                for j in range(n): a, b, d, e = q*n+j, q*n+(j+1)%n, (q+1)*n+(j+1)%n, (q+1)*n+j; T += [(a,b,d),(a,d,e)]
            T += [(3*n, (j+1)%n, j) for j in range(n)]; g.brut(P, T)
    return dict(tronc=t, feuilles=f, clair=c)
def geant(rng):
    """120 de haut, un tronc droit et des grosses branches : fait pour accrocher ses câbles."""
    t = Forme(); ecorce(t, [(0,-6,0),(0,5,0),(1,30,.6),(-.6,64,0),(0,98,0)], [9.4,6.2,4.8,3.9,1.6], 12, rng, .1, 6); B = [(0,108,0,19),(0,92,0,17)]
    for i in range(11): a = i*2.39996; y = 58 + i*4.2; d = 25 - i*.9; branche(t, (0,y - 8,0), (math.cos(a),.38,math.sin(a)), d + 3, 1.7, rng, 5, .2); B.append((math.cos(a)*d, y + 3, math.sin(a)*d, 11.4 - i*.22))
    return arbre(t, B, rng, .74)
def massif(rng, sapins=0.):
    """Un morceau de forêt vu de loin : 192 de large, un toit de feuillage bosselé."""
    f, c = Forme(), Forme()
    for i in range(4):
        for j in range(4):
            x, z = (i + .5 - 2)*48 + rng.uniform(-10,10), (j + .5 - 2)*48 + rng.uniform(-10,10); h = rng.uniform(.8,1.25); r = rng.uniform(27,33)
            if rng.random() < sapins:
                for q in range(3): a = q*2.1 + i; u, w = x + math.cos(a)*15, z + math.sin(a)*15; H = 66*h*(1 - q*.13); [tournage(g, (u,4 + dy,w), [(16*k,0),(0,H)], 5, True) for g, k, dy in ((f,1.,0),(c,.74,7))]
            else: boule(f, (x,26*h,z), r, 6, 4, .1, rng, True, (1,1.12,1)); boule(c, (x,26*h + 6,z), r*.88, 6, 3, .05, rng, True, (1,1.12,1))
    return dict(feuilles=f, clair=c)
MODELES = dict(rond=rond, haut=haut, large=large, sapin=sapin, geant=geant, massif=massif, massif_b=lambda r: massif(r, .8))
if __name__ == '__main__':
    for i, (n, m) in enumerate(MODELES.items()):
        for k, f in m(np.random.default_rng(100 + i)).items(): q = ecrire(f'd_al_{n}_{k}', f); P = f.tout()[0]; print(n, k, q, P.min(0).round(1), P.max(0).round(1))
