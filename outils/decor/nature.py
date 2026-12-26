"""Arbres (tronc + touffes de feuilles qui bougent à part), herbe, fleurs, rochers."""
from bati import *
def N(g): return Bati(g)
def ecorce(f, pts, r, n, rng, creux=.16, racines=0):
    """Tronc à écorce en relief : section cannelée, plus large au pied."""
    pts = [np.asarray(p, float) for p in pts]; P = []; ax = V(1,0,0); ph = rng.uniform(0, 1, n)
    for i, p in enumerate(pts):
        d = unit(pts[min(i+1,len(pts)-1)] - pts[max(i-1,0)]); a = unit(ax - d*(ax @ d)); b = np.cross(d, a); t = i/(len(pts)-1)
        for k in range(n):
            u = 2*math.pi*k/n; e = 1 + creux*((k % 2)*2 - 1)*(.6 + .4*ph[k]); 
            if racines: e += max(0,1 - t*6)**2*(.5 + 1.3*max(0,math.cos(u*racines/1. + ph[0]*6)))
            P.append(p + (a*math.cos(u) + b*math.sin(u))*r[i]*e)
    for i in range(len(pts)-1):
        for k in range(n): a, b, c, d = i*n+k, i*n+(k+1)%n, (i+1)*n+(k+1)%n, (i+1)*n+k; f.face(P[a],P[b],P[c]); f.face(P[a],P[c],P[d])
def branche(f, a, d, l, r, rng, n=5, courbe=.35):
    pts = [np.asarray(a,float)]; d = unit(np.asarray(d,float)); k = 4
    for i in range(k): d = unit(d + rng.uniform(-1,1,3)*courbe*.35 + V(0,courbe*.35,0)); pts.append(pts[-1] + d*l/k)
    tube(f,pts,[r*(1 - .8*i/k) for i in range(k+1)],n); return pts
def feuille(f, c, d, haut, l, w):
    d = unit(d); s = unit(np.cross(d,haut)); h = np.cross(s,d); f.face(c, c + d*l*.45 + s*w*.5 + h*l*.06, c + d*l, c + d*l*.45 - s*w*.5 + h*l*.06)
def touffe(g, n=150, plat=.72, l=.42, w=.3):
    """Boule de feuillage de rayon 1 : cœur sombre et vraies feuilles tournées dans tous les sens."""
    b = N(g); f = b.c['feuilles']; r = b.r; boule(f,(0,0,0),.74,9,6,.16,r,k=(1,plat,1))
    for i in range(n):
        y = 1 - 2*(i + .5)/n; a = i*2.39996; q = math.sqrt(1 - y*y); d = V(math.cos(a)*q,y,math.sin(a)*q); c = d*V(1,plat,1)*r.uniform(.62,.86); t = unit(d*.75 + r.uniform(-1,1,3)*.7 + V(0,-.15,0)); feuille(f,c,t,unit(d + r.uniform(-.5,.5,3)),r.uniform(.8,1.25)*l,w*r.uniform(.8,1.2))
    return b
def aiguilles(g):
    """Étage de sapin : branches tombantes en étoile, rayon 1."""
    b = N(g); f = b.c['feuilles']; r = b.r; n = 13
    for i in range(n):
        a = 2*math.pi*(i + r.uniform(-.2,.2))/n; d = V(math.cos(a),0,math.sin(a)); s = V(-d[2],0,d[0]); L = r.uniform(.85,1.08); m = 6
        for j in range(m): # chevron de feuilles
            t0, t1 = j/m, (j+1)/m; w0, w1 = .25*(1 - t0*.75), .25*(1 - t1*.8); y = lambda t: .26 - .5*t*t + .02; p0, p1 = d*L*t0 + V(0,y(t0),0), d*L*t1 + V(0,y(t1),0)
            for k in (-1,1): e = d*.13; q = [p0, p1, p1 + s*k*w1*.35 - V(0,.02,0), p0 + s*k*w0 + e - V(0,.09,0)]; f.face(*(q if k < 0 else q[::-1]))
    tournage(f,(0,-.05,0),[(.62,0),(.3,.22),(0,.55)],9); return b
def retombant(g):
    """Rideau de saule : lianes de feuilles qui pendent, rayon 1, hauteur 2."""
    b = N(g); f = b.c['feuilles']; r = b.r; boule(f,(0,-.05,0),.6,8,5,.2,r,k=(1,.6,1))
    for i in range(34):
        a, q = r.uniform(0,6.28), r.uniform(.45,1); x = V(math.cos(a)*q,.35*(1 - q*q),math.sin(a)*q); L = r.uniform(1.2,2.); m = 7
        for j in range(m): c = x + V(math.cos(a)*.05*j,-L*j/m,math.sin(a)*.05*j); [feuille(f,c,V(r.uniform(-.5,.5),-1,r.uniform(-.5,.5)) + V(-math.sin(a),0,math.cos(a))*k*.5,V(math.cos(a),.2,math.sin(a)),.34,.09) for k in (-1,1)]
    return b
def finir(b, genre, touffes, haut, diam):
    """touffes : [x, y, z, rayon, écrasement]. Le serveur pose un tronc simple et quelques boules pour la vue de loin."""
    b.touffes = [[round(float(q),2) for q in t] for t in touffes]; b.genre = genre; b.masse('cyl',(0,haut/2 - 1,0),(diam,haut + 2,0),'tronc','Tronc',o=1); T = np.array([t[:4] for t in touffes]) if touffes else np.zeros((0,4))
    if len(T) and genre != 'aiguilles':
        k = 1 if genre == 'peuplier' else 2 if len(T) < 9 else 3; o = np.argsort(np.arctan2(T[:,2],T[:,0])) if k > 1 else np.arange(len(T))
        for q in np.array_split(o,k): P = T[q]; a, z = (P[:,:3] - P[:,3:]*[.8,.62,.8]).min(0),(P[:,:3] + P[:,3:]*[.8,.62,.8]).max(0); b.masse('boule',(a + z)/2,(z - a),'feuillage','Loin')
    elif len(T): y0, y1 = T[:,1].min() - T[0,3]*.3, T[:,1].max() + T[-1,3]; [b.masse('boule',(0,y0 + (y1 - y0)*(i + .5)/3*1.,0),(T[0,3]*2*(1 - i*.27),(y1 - y0)*.52,T[0,3]*2*(1 - i*.27)),'feuillage','Loin') for i in range(3)]
    return b
def chene(g):
    b = N(g); r = b.r; f = b.c['bois']; ecorce(f,[(0,-1,0),(0,1.5,0),(.4,6,.2),(.2,11,.5)],[2.1,1.7,1.35,1.2],12,r,racines=5); T = []
    for i in range(6): a = 2*math.pi*(i + r.uniform(-.2,.2))/6; q = branche(f,(.2,9.5 + i*.4,.4),(math.cos(a),.75,math.sin(a)),r.uniform(8,10.5),.8,r); e = q[-1]; T += [[*e,r.uniform(4.6,5.6),1],[*(q[2] + V(0,2.4,0)),4.2,1]]
    q = branche(f,(.2,10.8,.4),(0,1,.1),8,1.,r); T += [[*q[-1],5.6,1],[*(q[-1] + V(2,-2.5,-2)),4.6,1]]; return finir(b,'rond',T,11,2.8)
def hetre(g):
    b = N(g); r = b.r; f = b.c['bois']; ecorce(f,[(0,-1,0),(0,2,0),(-.3,9,.2),(.1,17,.0),(0,23,0)],[1.5,1.15,.95,.7,.35],10,r,.07,4); T = []
    for i in range(9): a = i*2.4; y = 9 + i*1.6; q = branche(f,(0,y,0),(math.cos(a),1.,math.sin(a)),7.4 - i*.35,.42,r,4); T.append([*q[-1],4.9 - i*.16,1.1])
    T += [[0,25,0,4.2,1.2],[0,18,0,4.6,1]]; return finir(b,'rond',T,17,1.9)
def bouleau(g):
    b = N(g); r = b.r; f = b.c['bois']; ecorce(f,[(0,-1,0),(.2,5,0),(-.2,12,.3),(.3,20,.1)],[.8,.62,.48,.2],8,r,.05); T = []
    for i in range(8): a = i*2.4; y = 9.5 + i*1.35; q = branche(f,(0,y,.2),(math.cos(a),1.3,math.sin(a)),4.4,.2,r,4); T.append([*q[-1],2.7 - i*.08,1.15])
    T.append([.2,21,.1,2.5,1.3]); return finir(b,'rond',T,14,1.1)
def peuplier(g): b = N(g); r = b.r; f = b.c['bois']; ecorce(f,[(0,-1,0),(0,5,0),(.2,18,0),(0,33,0)],[1.2,.9,.6,.15],9,r,.1,4); return finir(b,'peuplier',[[r.uniform(-.7,.7),6.5 + i*3.4,r.uniform(-.7,.7),3.5*math.sin((i + 1.4)/10.5*math.pi)**.6 + .6,1.35] for i in range(9)],12,1.7)
def sapin(g):
    b = N(g); r = b.r; f = b.c['bois']; ecorce(f,[(0,-1,0),(0,6,0),(.2,20,0),(0,35,0)],[1.3,1,.6,.12],9,r,.12,4); [branche(f,(0,4 + i*1.1,0),(math.cos(i*2.1),-.1,math.sin(i*2.1)),2.6,.14,r,3) for i in range(3)]; n = 9; return finir(b,'aiguilles',[[0,6.5 + i*3.2,0,8.4*(1 - i/n)**.85 + .9,1] for i in range(n)],10,1.9)
def saule(g):
    b = N(g); r = b.r; f = b.c['bois']; ecorce(f,[(0,-1,0),(0,2,0),(.9,7,.3),(.7,11,.6)],[2,1.6,1.4,1.2],11,r,.16,5); T = []
    for i in range(8): a = 2*math.pi*i/8; q = branche(f,(.7,10,.5),(math.cos(a),1.1,math.sin(a)),7,.6,r); T.append([*q[-1],4.4,1.25])
    T.append([.7,17.5,.6,4.6,1.1]); return finir(b,'retombant',T,11,2.7)
def mort(g):
    b = N(g); r = b.r; f = b.c['bois']; ecorce(f,[(0,-1,0),(0,2,0),(-.5,8,.3),(.3,14,0),(0,18,.6)],[1.6,1.2,.9,.6,.2],10,r,.16,5)
    for i in range(8): a = i*2.4; q = branche(f,(0,6 + i*1.4,.1),(math.cos(a),.8,math.sin(a)),6 - i*.3,.4,r,4,.5); branche(f,q[2],(math.cos(a + .9),.9,math.sin(a + .9)),2.6,.15,r,3,.6)
    return finir(b,'rien',[],16,1.8)
def geant(g):
    """Arbre géant, 190 de haut : contreforts, écorce profonde, grosses branches où s'accrocher."""
    b = N(g); r = b.r; f = b.c['bois']; H = 190; ecorce(f,[(0,-6,0),(0,3,0),(0,14,0),(1,40,0),(-1,90,1),(1,140,0),(0,H,0)],[15,12,10,8.8,7.6,6,2.4],22,r,.11,7); T = []
    for i in range(7): a = 2*math.pi*(i + .3)/7; tube(f,[(math.cos(a)*7,13,math.sin(a)*7),(math.cos(a)*13,5,math.sin(a)*13),(math.cos(a + .2)*21,.6,math.sin(a + .2)*21),(math.cos(a + .1)*28,-1.5,math.sin(a + .1)*28)],[3.4,3,1.9,.6],7)
    for i in range(13): a = i*2.39996; y = 78 + i*8.6; L = 44 - i*1.7; q = branche(f,(0,y,0),(math.cos(a),.3,math.sin(a)),L,2.7 - i*.09,r,6,.22); T += [[*q[-1],15 - i*.35,1],[*(q[3] + V(0,4,0)),12.5 - i*.2,1]]; b.masse('cyl',(q[0] + q[3])/2,(2.7,float(np.linalg.norm(q[3] - q[0])),0),'tronc','Branche',ax=math.acos((q[3] - q[0])[1]/np.linalg.norm(q[3] - q[0])),ay=math.atan2((q[3] - q[0])[0],(q[3] - q[0])[2]))
    T += [[0,H + 2,0,17,1.1],[7,H - 14,6,14,1],[-7,H - 12,-5,14,1]]
    [branche(f,(math.cos(i*1.9)*7,20 + i*9,math.sin(i*1.9)*7),(math.cos(i*1.9),.1,math.sin(i*1.9)),5,.7,r,5,.6) for i in range(6)]; [boule(b.c['feuilles'],(math.cos(a)*9.4,y,math.sin(a)*9.4),2.4,7,4,.2,r,k=(1,.45,1)) for a,y in ((.5,16),(2.4,26),(4.1,20),(5.4,34))]
    b = finir(b,'rond',T,150,16.4); b.masses.insert(1,dict(f='cyl',c=[0.,4.,0.],d=[24.,16.,0.],m='tronc',r='Tronc',a=[0.,0.,0.])); b.masse('cyl',(0,168,0),(9,40,0),'tronc','Tronc'); return b
def souche(g): b = N(g); ecorce(b.c['bois'],[(0,-1,0),(0,1,0),(0,3,0)],[2.4,1.8,1.6],12,b.r,.12,5); tournage(b.c['enduit'],(0,2.9,0),[(1.6,0),(0,.05)],12); boule(b.c['feuilles'],(1.4,2.3,.6),.8,7,4,.2,b.r,k=(1,.4,1)); b.masse('cyl',(0,1,0),(3.4,4,0),'tronc','Loin'); return b
def brins(f, r, n, h, larg, ouv, rayon):
    for _ in range(n):
        a, q = r.uniform(0,6.28), rayon*math.sqrt(r.random()); c = V(math.cos(a)*q,0,math.sin(a)*q); t = r.uniform(0,6.28); d = V(math.cos(t),0,math.sin(t)); s = V(-d[2],0,d[0])*larg*.5; H = h*r.uniform(.6,1.1); m = c + d*ouv*.35*H + V(0,H*.6,0); e = c + d*ouv*H + V(0,H,0); f.face(c - s,c + s,m + s*.7,m - s*.7); f.face(m - s*.7,m + s*.7,e)
def touffes_brins(f, r, t, n, h, larg, ouv, rayon):
    """Des petites touffes : les brins partent du même pied et s'ouvrent vers dehors."""
    for i in range(t):
        a, q = i*2.39996 + r.uniform(-.4,.4), rayon*math.sqrt((i + .5)/t); c = V(math.cos(a)*q,0,math.sin(a)*q); g = r.uniform(.7,1.15)
        for j in range(n):
            t0 = (j + r.uniform(-.3,.3))/n*6.283; d = V(math.cos(t0),0,math.sin(t0)); s = V(-d[2],0,d[0])*larg*.5*g; H = h*g*r.uniform(.6,1.1); o = c + d*.12; m = o + d*ouv*.3*H + V(0,H*.6,0); e = o + d*ouv*H + V(0,H,0); f.face(o - s,o + s,m + s*.72,m - s*.72); f.face(m - s*.72,m + s*.72,e)
def herbe(g): b = N(g); touffes_brins(b.c['feuilles'],b.r,9,7,2.1,.4,.5,2.9); return b
def herbes_hautes(g): b = N(g); brins(b.c['feuilles'],b.r,40,4.6,.34,.28,2.4); return b
def fleurs(g):
    b = N(g); brins(b.c['feuilles'],b.r,16,1.5,.2,.4,1.5)
    for i in range(9): a, q = b.r.uniform(0,6.28), 1.6*math.sqrt(b.r.random()); c = V(math.cos(a)*q,b.r.uniform(1.3,2.3),math.sin(a)*q); barre(b.c['feuilles'],(c[0]*.8,0,c[2]*.8),c,.07,.07); [b.c['accent'].face(c + V(0,.05,0),c + V(math.cos(t - .5)*.3,.16,math.sin(t - .5)*.3),c + V(math.cos(t)*.46,.1,math.sin(t)*.46),c + V(math.cos(t + .5)*.3,.16,math.sin(t + .5)*.3)) for t in np.arange(5)*1.2566]; boule(b.c['enduit'],c + V(0,.12,0),.13,5,3)
    return b
def fougere(g):
    b = N(g); f = b.c['feuilles']; r = b.r
    for i in range(9):
        a = 2*math.pi*i/9 + r.uniform(-.2,.2); d = V(math.cos(a),0,math.sin(a)); s = V(-d[2],0,d[0]); L = r.uniform(2.2,3.); m = 8; q = lambda t: d*L*t + V(0,5.2*t*(1.3 - t),0)
        for j in range(m): t = (j + .6)/m; w = .85*math.sin(min(1,t*1.15)*math.pi*.88) + .06; c, e = q(t - .06), q(t + .07); [f.face(*([c,e,c + (d*.32 + s*k)*w] if k < 0 else [e,c,c + (d*.32 + s*k)*w])) for k in (-1,1)]
    return b
def buisson(g):
    b = N(g); f = b.c['feuilles']; r = b.r
    for c,k in (((0,1.5,0),1.9),((1.7,1.2,.6),1.5),((-1.6,1.1,-.5),1.5),((.2,1.1,-1.6),1.3)): t = touffe(int(r.integers(99)),60); f.ajouter(t.c['feuilles'],None,V(*c),k)
    [boite(b.c['accent'],V(*r.uniform(-1,1,3))*V(2.4,.9,1.9) + V(0,2,0),(.3,)*3,rot(*r.uniform(0,3,3))) for _ in range(12)]; b.masse('boule',(0,1.3,0),(5,3,4.4),'feuillage','Loin'); return b
def roseau(g):
    b = N(g); brins(b.c['feuilles'],b.r,26,6,.26,.22,1.8); [(barre(b.c['feuilles'],(x,0,z),(x*1.2,h,z*1.2),.1,.1),tournage(b.c['bois'],(x*1.2,h,z*1.2),[(0,0),(.2,.1),(.2,1.3),(0,1.5)],6)) for x,z,h in [(*b.r.uniform(-1.4,1.4,2),b.r.uniform(4.6,6.4)) for _ in range(7)]]; return b
def rocher(g):
    b = N(g); r = b.r; f = Forme(); boule(f,(0,0,0),1,9,6,.24,r,lisse=False,k=(1.2,.8,1)); P, T = f.tout(); boule(b.c['pierre'],(0,1.6,0),3,9,6,.0,None,False,(1.2,.8,1)) if False else b.c['pierre'].ajouter(roc(r,3),None,V(0,1.4,0)); b.c['pierre'].ajouter(roc(r,1.5),None,V(3.2,.7,1.4)); b.c['pierre'].ajouter(roc(r,1.1),None,V(-2.6,.5,-2)); [b.c['feuilles'].face(*[V(math.cos(t)*s + x,y,math.sin(-t)*s + z) for t in np.arange(6)*1.047]) for x,y,z,s in ((.4,3.86,.2,1),(3.2,1.9,1.4,.5))]; b.masse('boule',(0,1.2,0),(7.2,5,5.6),'roche','Loin',ay=.3); return b
def roc(r, k):
    """Caillou à facettes, taillé par des plans au hasard."""
    f = Forme(); boule(f,(0,0,0),1,10,8,0,None,True); P, T = f.tout()
    for _ in range(11): d = unit(r.normal(size=3)); e = r.uniform(.62,.85); q = P @ d; P = P - np.outer(np.maximum(q - e,0),d)
    o = Forme(); [o.face(*(P[t]*V(1.25,.85,1)*k)) for t in T]; return o
def ble(g):
    b = N(g); f = b.c['feuilles']; r = b.r
    for _ in range(30): a, q = r.uniform(0,6.28), 2.6*math.sqrt(r.random()); c = V(math.cos(a)*q,0,math.sin(a)*q); e = c + V(r.uniform(-.3,.3),r.uniform(2.6,3.5),r.uniform(-.3,.3)); barre(f,c,e,.08,.08,None,('-y','+y')); barre(f,e,e + V(r.uniform(-.3,.3),.75,r.uniform(-.3,.3)),.17,.15)
    return b
MODELES = dict(chene=chene,hetre=hetre,bouleau=bouleau,peuplier=peuplier,sapin=sapin,saule=saule,mort=mort,geant=geant,souche=souche,touffe=touffe,touffe_b=lambda g: touffe(g + 7,120,.8,.5,.36),aiguilles=aiguilles,retombant=retombant,herbe=herbe,herbes_hautes=herbes_hautes,fleurs=fleurs,fougere=fougere,buisson=buisson,roseau=roseau,rocher=rocher,rocher_b=lambda g: rocher(g + 11),ble=ble)
