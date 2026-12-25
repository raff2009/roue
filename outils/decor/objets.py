"""Objets de rue, mur, ravitaillement : un petit Bati par objet, origine au sol, devant vers -Z."""
from bati import *
from maisons import faces
def N(g): return Bati(g)
def B(b, k, c, d, ay=0, ax=0, az=0, **o): boite(b.c[k], c, d, rot(ax, ay, az), **o)
def roue(b, c, r, l=.35, axe='x', k='bois'):
    """Roue à rayons, axe x."""
    c = V(*c); n = 12
    for i in range(n):
        a, e = 2*math.pi*i/n, 2*math.pi*(i+1)/n; barre(b.c[k], c + V(0, math.cos(a)*r, math.sin(a)*r), c + V(0, math.cos(e)*r, math.sin(e)*r), l, .4, (1,0,0))
        if i % 2 == 0: barre(b.c[k], c, c + V(0, math.cos(a)*r, math.sin(a)*r), .22, .22, (1,0,0), ('-y','+y'))
    tournage(b.c['metal'], c - V(l*.8, 0, 0), [(0, 0), (.42, 0), (.42, l*1.6), (0, l*1.6)], 8, axe=0)
def tonneau(g): b = N(g); b.tonneau((0,0,0), 1.6, 4.); b.masse('cyl', (0,2,0), (2.9,4,0), 'planches', 'Loin'); return b
def caisse(g):
    b = N(g); B(b, 'bois', (0,2,0), (3.7,3.7,3.7))
    for s in (-1, 1):
        for y in (.3, 3.7): [B(b, 'bois', (0, y, s*1.9), (4,.6,.35)), B(b, 'bois', (s*1.9, y, 0), (.35,.6,4))]
        for t in (-1, 1): B(b, 'bois', (s*1.75, 2, t*1.9), (.6,4,.4)), B(b, 'bois', (s*1.9, 2, t*1.75), (.4,4,.6))
        barre(b.c['bois'], (-1.5, .5, s*1.95), (1.5, 3.5, s*1.95), .5, .25, (0,0,1)); barre(b.c['bois'], (s*1.95, .5, -1.5), (s*1.95, 3.5, 1.5), .5, .25, (1,0,0))
    b.masse('bloc', (0,2,0), (3.8,4,3.8), 'planches', 'Loin'); return b
def charrette(g, foin=False):
    b = N(g); [roue(b, (s*3.1, 2.3, .6), 2.2) for s in (-1, 1)]; barre(b.c['bois'], (-3.1,2.3,.6), (3.1,2.3,.6), .4, .4); B(b, 'bois', (0,3.1,.4), (5,.35,9))
    for i in range(5): B(b, 'bois', (-2.3 + i*1.15, 3.3, .4), (1.05,.1,9))
    for s in (-1, 1):
        for y in (3.9, 4.8): B(b, 'bois', (s*2.55, y, .4), (.2,.6,9), az=-s*.12)
        for z in (-3.6, .4, 4.4): B(b, 'bois', (s*2.62, 4.1, z), (.3,2.4,.3), az=-s*.12)
        barre(b.c['bois'], (s*1.7, 3, -3.6), (s*1.5, 1.6, -10.4), .35, .35)
    B(b, 'bois', (0, 3.9, 4.8), (5,1.5,.25)); barre(b.c['bois'], (0,3,-3.8), (0,.2,-4.6), .3, .3)
    if foin:
        boule(b.c['feuilles'], (0, 5.1, .4), 2.4, 10, 6, .1, b.r, k=(1.05,.75,1.8))
        for i in range(60): a, u = b.r.uniform(0,6.28), b.r.uniform(-1,1); c = V(math.cos(a)*2.3, 5.2 + b.r.uniform(-.2,1.4), u*3.9 + .4); barre(b.c['feuilles'], c, c + b.r.uniform(-1,1,3)*.9, .12, .05)
    b.masse('bloc', (0,3,.4), (6.4,4,9), 'planches', 'Loin'); return b
def bois_empile(g):
    b = N(g); f = b.c['bois']
    for j in range(5):
        for i in range(9 - j % 2): r = b.r.uniform(.42,.56); z = b.r.uniform(-.2,.2); tournage(f, (-4.2 + i*1.05 + (j%2)*.5, .5 + j*.92, z - 2), [(0,0),(r,0),(r,4),(0,4)], 7, axe=2)
    for s in (-1, 1): [B(b, 'bois', (s*5, 2.6, z), (.45,5.4,.45)) for z in (-1.6,1.6)]
    b.pan((-5.9,5,-3), (5.9,5,-3), (5.9,6.6,3), (-5.9,6.6,3)); b.masse('bloc', (0,2.6,0), (10.4,5.2,4.4), 'planches', 'Loin'); return b
def puits(g):
    b = N(g); P = b.c['pierre']
    for j in range(4):
        for i in range(10): a = 2*math.pi*(i + .5*(j%2))/10; R = rot(0, -a); boite(P, (math.cos(a)*2.9, .5 + j*.95, math.sin(a)*2.9), (b.r.uniform(1.1,1.4), .9, 1.75), R)
    tournage(P, (0,3.9,0), [(2.3,0),(3.7,0),(3.7,.4),(2.3,.4)], 14); [B(b,'bois',(s*2.9,6.2,0),(.5,5.4,.5)) for s in (-1,1)]; barre(b.c['bois'], (-3.6,8,0), (3.6,8,0), .7,.7); barre(b.c['bois'], (3.6,8,0),(3.6,7,.0),.25,.25); barre(b.c['enduit'], (0,8,0), (0,4.4,0), .12,.12); tournage(b.c['bois'], (0,3.2,0), [(.55,0),(.7,1.2),(.6,1.2),(.5,.2)], 9)
    b.toit_x(6.4, 5, 8.9, 3.2, deb=(.6,.6)) if False else [b.pan(*q) for q in (((-4.2,8.6,-3.4),(4.2,8.6,-3.4),(4.2,11.4,0),(-4.2,11.4,0)), ((4.2,8.6,3.4),(-4.2,8.6,3.4),(-4.2,11.4,0),(4.2,11.4,0)))]
    b.masse('cyl', (0,2,0), (6.4,4.2,0), 'pierre', 'Loin', o=1); b.masse('bloc', (0,10,0), (7.6,1.6,4), 'toit', 'Loin'); return b
def banc(g):
    b = N(g); B(b,'bois',(0,1.9,0),(6,.3,1.5)); B(b,'bois',(0,3.3,.75),(6,1.1,.2),ax=.15); [(B(b,'bois',(s*2.4,.9,0),(.4,1.9,1.3)), B(b,'bois',(s*2.4,2.7,.7),(.35,2.4,.3),ax=.15)) for s in (-1,1)]; b.masse('bloc',(0,1.2,0),(6,1.8,1.5),'planches','Loin'); return b
def etal(g, k=0):
    b = N(g); w, p = 10., 5.; [B(b,'bois',(sx*(w/2-.3), 3.6 + (.9 if sz > 0 else 0), sz*(p/2)), (.4, 7.2 + (1.8 if sz > 0 else 0), .4)) for sx in (-1,1) for sz in (-1,1)]
    B(b,'bois',(0,2.9,-.6),(w,.35,3.4)); [B(b,'bois',(x,1.4,-2.1),(1.7,2.8,.2)) for x in (-4,-2,0,2,4)]
    for i in range(8): # toile à bandes
        x0 = -w/2 - .4 + i*(w + .8)/8; x1 = x0 + (w + .8)/8; T = b.c['accent' if i % 2 else 'enduit']; q = [(-p/2 - 1.6, 6.7), (-p/2 + .6, 7.9), (p/2 + .3, 9.1)]
        for (z0,y0),(z1,y1) in zip(q[:-1], q[1:]): T.face((x1,y0,z0),(x0,y0,z0),(x0,y1,z1),(x1,y1,z1)); T.face((x0,y0-.12,z0),(x1,y0-.12,z0),(x1,y1-.12,z1),(x0,y1-.12,z1))
        T.face((x1,5.7,q[0][0]),((x0+x1)/2,5.3,q[0][0]),(x0,5.7,q[0][0]),(x0,6.7,q[0][0]),(x1,6.7,q[0][0]))
    for i in range(4): # paniers garnis
        x = -3.7 + i*2.45; B(b,'bois',(x,3.5,-.7),(2.1,.8,2.4),pince=None)
        for j in range(12): c = V(x + b.r.uniform(-.8,.8), 4. + b.r.uniform(0,.35), -.7 + b.r.uniform(-1,1)); (boule(b.c[('feuilles','accent','enduit','accent')[(i + k) % 4]], c, .36, 6, 4) if (i + k) % 3 else boite(b.c['feuilles' if i % 2 else 'enduit'], c, (.9,.4,.5), rot(0, b.r.uniform(0,3), 0)))
    b.tonneau((w/2 - 1.4, 0, 3.6), 1.2, 3); b.masse('bloc',(0,1.6,-.6),(w,3.2,3.4),'planches','Loin'); b.masse('bloc',(0,7.9,-.4),(w + .6,.4,6.6),'tissu','Loin'); return b
def cloture(g):
    b = N(g); [B(b,'bois',(x,2.,0),(.55,4.2 + b.r.uniform(-.2,.4),.55),az=b.r.uniform(-.05,.05)) for x in (-4.8,0,4.8)]; [barre(b.c['bois'],(-5,y + b.r.uniform(-.2,.2),.35),(5,y + b.r.uniform(-.2,.2),.35),.45,.25,(0,0,1)) for y in (1.5,3.1)]; b.masse('bloc',(0,2,0),(10,3,.5),'planches','Loin'); return b
def abreuvoir(g):
    b = N(g); B(b,'bois',(0,.7,0),(8,.4,2.6)); [B(b,'bois',(0,1.6,s*1.3),(8,1.9,.3)) for s in (-1,1)]; [B(b,'bois',(s*4,1.6,0),(.35,2.2,3)) for s in (-1,1)]; b.c['vitres'].face((-3.8,2.1,-1.2),(-3.8,2.1,1.2),(3.8,2.1,1.2),(3.8,2.1,-1.2)); b.masse('bloc',(0,1.3,0),(8,2.4,2.8),'planches','Loin'); return b
def lampadaire(g):
    b = N(g); tournage(b.c['pierre'],(0,0,0),[(1.1,0),(1.1,.8),(.7,1.4)],8); B(b,'metal',(0,6.6,0),(.5,11,.5)); barre(b.c['metal'],(0,9.4,0),(0,11.6,-2.2),.25,.25,(1,0,0)); B(b,'metal',(0,11.7,-1.3),(.3,.3,2.8)); c = V(0,9.9,-2.4)
    for i in (-1,1):
        for j in (-1,1): boite(b.c['metal'], c + V(i*.55,0,j*.55),(.12,1.9,.12))
    B(b,'metal',c + V(0,-1,0),(1.4,.2,1.4)); boite(b.c['metal'], c + V(0,1.3,0),(1.6,.8,1.6),pince=(.2,.2)); b.lampes.append([0,9.9,-2.4]); b.masse('bloc',(0,6,0),(.5,12,.5),'metal','Loin'); return b
def sacs(g):
    b = N(g); [boule(b.c['enduit'],(x,y,z),1.1,8,5,.05,b.r,k=(1,.75,.8)) for x,y,z in ((-1.2,.8,0),(1.1,.8,.2),(0,.8,1.5),(0,2.1,.5))]; [boite(b.c['bois'],(x,y,z),(.3,.5,.3)) for x,y,z in ((-1.2,1.7,0),(1.1,1.7,.2),(0,3,.5))]; b.masse('bloc',(0,1,.5),(4,2,3),'tissu','Loin'); return b
def pot(g):
    b = N(g); tournage(b.c['accent'],(0,0,0),[(.8,0),(1.2,1.6),(1.35,1.6),(1.35,2),(1,2),(1,1.7)],10); [boule(b.c['feuilles'],(b.r.uniform(-.5,.5),2.5 + b.r.uniform(-.2,.6),b.r.uniform(-.5,.5)),.85,7,5,.25,b.r) for _ in range(4)]; [boite(b.c['enduit'],(b.r.uniform(-1,1),3.1 + b.r.uniform(-.3,.5),b.r.uniform(-1,1)),(.35,)*3,rot(*b.r.uniform(0,3,3))) for _ in range(9)]; b.masse('cyl',(0,1,0),(2.3,2,0),'toit','Loin'); return b
def fontaine(g):
    b = N(g); P = b.c['pierre']; tournage(P,(0,0,0),[(9.6,0),(9.6,.8),(8.8,.8),(8.6,3),(9.1,3.1),(9.1,3.8),(7.9,3.8),(7.9,1)],16); tournage(P,(0,1,0),[(2,0),(2,1.4),(1.1,2),(1,7),(1.7,8)],10); tournage(P,(0,9,0),[(1,-1),(3.6,.3),(3.9,1),(3.3,1),(0,.4)],14); tournage(P,(0,9.4,0),[(.6,0),(.7,3),(1.1,3.6),(.5,4.4),(0,5.2)],9)
    for i in range(8): a = 2*math.pi*i/8 + .2; boite(P,(math.cos(a)*9,1.9,math.sin(a)*9),(.8,3.9,1.2),rot(0,-a))
    b.masse('cyl',(0,1.7,0),(17.6,3.4,0),'pierre','Loin',o=1); b.masse('cyl',(0,3.3,0),(15.8,.3,0),'eau','Eau'); b.masse('cyl',(0,7,0),(2.2,11,0),'pierre','Loin'); return b
def foin(g):
    b = N(g); boule(b.c['feuilles'],(0,2.4,0),4,12,7,.06,b.r,k=(1,1.15,1)); [barre(b.c['feuilles'],V(math.cos(a)*3.7*math.sin(t),2.4 + 4.5*math.cos(t),math.sin(a)*3.7*math.sin(t)),V(math.cos(a)*4.6*math.sin(t),1.2 + 4.6*math.cos(t),math.sin(a)*4.6*math.sin(t)),.16,.05) for a,t in zip(b.r.uniform(0,6.28,70),b.r.uniform(.1,1.6,70))]; barre(b.c['bois'],(0,4,0),(0,8.6,0),.35,.35); b.masse('cyl',(0,2.6,0),(6.8,5.4,0),'chaume','Loin'); return b
def barque(g):
    b = N(g); C = b.c['bois']; n = 9; W = [0.15,1.5,2.3,2.7,2.8,2.7,2.4,1.9,1.5]; Y = [2.7,2.2,1.9,1.8,1.75,1.75,1.8,1.9,2.]; Z = [-8,-6,-4,-2,0,2,4,6,7.4]
    for i in range(n-1):
        for s in (-1,1):
            A = [(s*W[i]*.55,0 + (.8 if i == 0 else 0),Z[i]),(s*W[i+1]*.55,0,Z[i+1]),(s*W[i+1],Y[i+1],Z[i+1]),(s*W[i],Y[i],Z[i])]; C.face(*(A if s > 0 else A[::-1])); q = [(x*.88,y,z) for x,y,z in A]; C.face(*(q[::-1] if s > 0 else q)); barre(C,A[3],A[2],.4,.3)
        C.face((W[i]*.55,.25,Z[i]),(-W[i]*.55,.25,Z[i]),(-W[i+1]*.55,.25,Z[i+1]),(W[i+1]*.55,.25,Z[i+1])); C.face((-W[i]*.55,0,Z[i]),(W[i]*.55,0,Z[i]),(W[i+1]*.55,0,Z[i+1]),(-W[i+1]*.55,0,Z[i+1]))
    boite(C,(0,1,7.4),(2.9,2.2,.3)); [boite(C,(0,1.5,z),(4.9,.25,1.1)) for z in (-3,1.4,4.6)]; [barre(C,(s*2.4,2.,1),(s*5.4,.2,-3),.2,.2) for s in (-1,1)]; b.masse('bloc',(0,1,-.4),(4.6,2,14),'planches','Loin'); return b
def enseigne(motif):
    def f(g):
        b = N(g); M, A = b.c['metal'], b.c['accent']; tournage(b.c['bois'],(0,-1.6,-.15),[(0,0),(1.45,0),(1.45,.3),(0,.3)],14,axe=2); [barre(M,(x,0,0),(x,-.4,0),.08,.08) for x in (-.8,.8)]; barre(M,(-1.1,0,0),(1.1,0,0),.14,.14)
        for z in (-1,1):
            e = z*.24; q = lambda x,y,l,h,a=0: boite(A,(x,y - 1.6,e),(l,h,.2),rot(0,0,a))
            if motif == 'chope': q(-.15,0,.9,1.2); q(.5,.05,.2,.7); q(.4,.4,.3,.15); q(.4,-.3,.3,.15)
            elif motif == 'pain': q(0,0,1.8,.7,.35); [q(x,0,.12,.8,.9) for x in (-.4,.1,.6)]
            elif motif == 'botte': q(-.15,.2,.6,1.3); q(.2,-.6,1.2,.45)
            elif motif == 'marteau': q(0,-.2,.22,1.5); q(0,.55,1.2,.55)
            else: q(0,-.2,.2,1.3); q(.25,-.65,.4,.16); q(.25,-.35,.3,.16); tournage(A,(0,-.95,e - .1),[(.25,0),(.5,0),(.5,.2),(.25,.2)],10,axe=2)
        b.masse('cyl',(0,-1.6,0),(2.9,.3,0),'planches','Loin',ax=math.pi/2); return b
    return f
def rideau(g):
    """Deux pans de tissu plissés, suspendus à une tringle (z vers dehors)."""
    b = N(g); T = b.c['tissu']; barre(b.c['bois'],(-1.55,.02,0),(1.55,.02,0),.12,.12)
    for s in (-1, 1):
        X = [s*(1.5 - 1.15*i/8) for i in range(9)]
        for j in range(5):
            y0, y1 = -.86*j, -.86*(j + 1); e = lambda i, j: (.05 + .035*j)*(1 if i % 2 else -1); r = lambda x, j: s*(1.5 - (1.5 - abs(x))*(1 + .05*j))
            for i in range(8):
                q = [(r(X[i],j),y0,e(i,j)),(r(X[i+1],j),y0,e(i+1,j)),(r(X[i+1],j+1),y1,e(i+1,j+1)),(r(X[i],j+1),y1,e(i,j+1))]; T.face(*q); T.face(*[(a,c,d - .03) for a,c,d in q[::-1]])
    b.masse('bloc',(0,-2.1,0),(3,4.2,.2),'tissu','Loin'); return b
# ---- le mur
def pan_mur(g):
    """Panneau de gros blocs en relief, 48 x 60, à poser contre le mur (z vers dehors)."""
    b = N(g); P = b.c['pierre']; y = 0; j = 0
    while y < 59.5:
        h = 5.; x = -24 - (j % 2)*4
        while x < 24:
            l = b.r.uniform(6.5,10.5); a, c = max(x,-24), min(x + l,24)
            if c - a > 1: e = b.r.uniform(.25,1.0) if b.r.random() < .86 else .12; boite(P,((a+c)/2,y + h/2,-e/2),(c - a - .35,h - .35,e),None,('+z',),pince=None)
            x += l
        y += h; j += 1
    return b
def fissure(g):
    b = N(g); n = 9; pts = [V(0,0,0)]; [pts.append(pts[-1] + V(b.r.uniform(-3,3),-b.r.uniform(3,5.5),0)) for _ in range(n)]
    for i in range(n):
        w = 1.1*(1 - i/n) + .15; barre(b.c['accent'],pts[i] - V(0,0,.06),pts[i+1] - V(0,0,.06),w,.16,(0,0,1),('+z',))
        if b.r.random() < .7: d = pts[i] + V(b.r.choice([-1,1])*b.r.uniform(2,5),-b.r.uniform(.5,3),0); barre(b.c['accent'],pts[i] - V(0,0,.05),d - V(0,0,.05),w*.45,.14,(0,0,1),('+z',))
        for s in (-1,1): boite(b.c['pierre'],pts[i] + V(s*(w + .7),b.r.uniform(-1,1),-.35),(b.r.uniform(.8,1.8),b.r.uniform(.8,2),.8),rot(*b.r.uniform(-.3,.3,3)),('+z',))
    return b
def mousse_mur(g):
    b = N(g)
    for _ in range(120): x, y = b.r.normal(0,5), -abs(b.r.normal(0,9)); s = b.r.uniform(.8,1.9)*(1 - min(.7,abs(y)/40)); c = V(x,y,-.12); a = b.r.uniform(0,6.28); q = [c + V(math.cos(a + t)*s*k,math.sin(a + t)*s*1.3*k,-abs(math.sin(t))*.35) for t,k in ((0,1),(1.3,.7),(2.6,1),(3.9,.8),(5.2,1))]; b.c['feuilles'].face(*q[::-1])
    return b
def canon(g):
    b = N(g); [roue(b,(s*2.3,2.1,1.2),2.1,.5) for s in (-1,1)]; barre(b.c['bois'],(-2.3,2.1,1.2),(2.3,2.1,1.2),.7,.7); [(barre(b.c['bois'],(s*1.1,2.9,-1.6),(s*1.1,.6,7.),.55,1.5,(1,0,0))) for s in (-1,1)]; [barre(b.c['bois'],(-1.1,y,z),(1.1,y,z),.6,.6) for y,z in ((2.3,1.4),(1.2,5))]
    f = Forme(); tournage(f,(0,0,0),[(0,-1.4),(.5,-1.2),(.4,-.6),(1.25,-.3),(1.25,.3),(1.1,.35),(1.1,3.2),(1.2,3.3),(1.2,3.7),(.98,3.8),(.82,8.6),(1.05,9),(1.05,9.8),(.6,9.8),(.5,8)],14); b.c['accent'].ajouter(f,rot(math.radians(-78)),V(0,3.7,2.6)); [boule(b.c['accent'],(3.6 + (i%2)*1.1,.6 + (i//4)*.95,4 + (i//2%2)*1.1),.58,8,6) for i in range(5)]
    b.masse('bloc',(0,1.8,1.6),(4.6,2.4,6),'planches','Loin'); b.masse('cyl',(0,4.1,-1.4),(2.2,10,0),'metal','Loin',ax=math.radians(-78)); return b
def torche(g):
    b = N(g); [barre(b.c['metal'],(0,y,0),(0,y + .6,-1.4),.25,.25,(1,0,0)) for y in (0,1.4)]; tournage(b.c['bois'],(0,.4,-1.5),[(.22,0),(.34,2.6)],7); tournage(b.c['metal'],(0,2.7,-1.5),[(.35,0),(.75,.5),(.8,1.1),(.6,1.1),(.5,.4)],8); b.lampes.append([0,4,-1.5]); return b
def wagonnet(g):
    b = N(g); B(b,'bois',(0,2.6,0),(4.6,.4,7)); [B(b,'bois',(s*2.4,3.7,0),(.3,2.2,7.2),az=-s*.14) for s in (-1,1)]; [B(b,'bois',(0,3.7,s*3.6),(4.8,2.2,.3)) for s in (-1,1)]; [B(b,'metal',(s*2.55,3.7,z),(.3,2.5,.5),az=-s*.14) for s in (-1,1) for z in (-2.6,0,2.6)]; [tournage(b.c['metal'],(x - .2,1.3,z),[(0,0),(1.1,0),(1.1,.4),(0,.4)],10,axe=0) for x in (-2.6,2.6) for z in (-2,2)]; [boite(b.c['metal'],(0,1.3,z),(5.4,.3,.3)) for z in (-2,2)]; [b.tonneau((x,2.8,z),.95,2.4) for x,z in ((-1.1,-2),(1.1,-2),(0,0))]; B(b,'bois',(0,3.8,2.2),(3.4,2,2)); b.masse('bloc',(0,3.2,0),(5,3.4,7.4),'planches','Loin'); return b
def chaine(g):
    b = N(g); # 20 de haut, vers le bas
    for i in range(11): R = rot(0,math.pi/2*(i%2)); y = -1 - i*1.85; [boite(b.c['metal'],V(0,y,0) + R @ V(s*.55,0,0),(.35,1.9,.35),R) for s in (-1,1)]; [boite(b.c['metal'],V(0,y + s*1.05,0),(1.4,.35,.35),R) for s in (-1,1)]
    return b
# ---- ravitaillement : caisses, bonbonnes, lames, lanterne
def ravitaillement(g):
    b = N(g); BO, ME, LA = b.c['bois'], b.c['accent'], b.c['enduit']
    boite(BO,(0,1.5,0),(8,2.8,4)); [boite(ME,(x,1.5,0),(.5,3,4.25)) for x in (-3.2,0,3.2)]; [boite(ME,(s*3.9,.35,t*1.9),(.7,.7,.7)) for s in (-1,1) for t in (-1,1)]
    boite(BO,(0,4.9,2.5),(8.2,.4,4.2),rot(math.radians(66))); [boite(ME,(x,4.9,2.5),(.5,.55,4.3),rot(math.radians(66))) for x in (-3.2,3.2)]; boite(BO,(0,3.,0),(7.4,.2,3.5))
    for i in range(12): x = -3.3 + i*.6; barre(LA,(x,3.4,-1.3),(x,3.5,1.3),.1,.34,(1,0,0)); boite(ME,(x,3.4,-1.5),(.24,.4,.6)) # lames alignées
    for i in range(5): # bonbonnes dressées
        x = -6.6 - (i % 2)*1.7; z = -1.6 + (i//2)*1.7; tournage(LA,(x,0,z),[(0,0),(.68,0),(.72,.3),(.72,3.),(.5,3.5),(.24,3.7),(.24,4),(0,4)],10); tournage(ME,(x,.9,z),[(.76,0),(.76,.4)],10); boite(ME,(x,4,z),(.7,.2,.2))
    boite(BO,(6.7,1.2,.2),(3.4,2.3,3.4)); [boite(BO,(6.7,1.2,s*1.75 + .2),(3.7,.5,.25)) for s in (-1,1)]; tournage(LA,(6.1,2.4,-.2),[(.7,0),(.7,1.6),(.3,1.9),(0,1.9)],10); boite(ME,(7.6,2.9,.6),(1.1,1,1.1)) # petite caisse
    barre(BO,(4.9,0,2.6),(4.9,17,2.6),.45,.45); barre(BO,(4.9,8.6,2.6),(4.9,8.6,.4),.25,.25); c = V(4.9,7.4,.6); [boite(ME,c + V(i*.45,0,j*.45),(.12,1.5,.12)) for i in (-1,1) for j in (-1,1)]; boite(ME,c + V(0,-.8,0),(1.2,.2,1.2)); boite(ME,c + V(0,1,0),(1.3,.6,1.3),pince=(.2,.2)); b.lampes.append([4.9,7.4,.6])
    b.masse('bloc',(0,1.5,0),(8,3,4),'planches','Loin'); b.masse('bloc',(-7.4,1.8,0),(3,3.6,4.6),'metal','Loin'); b.masse('bloc',(6.7,1.2,.2),(3.4,2.4,3.4),'planches','Loin'); b.masse('bloc',(4.9,8.5,2.6),(.5,17,.5),'planches','Loin'); return b
def pont(g): return None
MODELES = dict(tonneau=tonneau,caisse=caisse,charrette=charrette,charrette_foin=lambda g: charrette(g,True),bois_empile=bois_empile,puits=puits,banc=banc,etal=etal,etal_b=lambda g: etal(g,2),cloture=cloture,abreuvoir=abreuvoir,lampadaire=lampadaire,sacs=sacs,pot=pot,fontaine=fontaine,foin=foin,barque=barque,
  enseigne_chope=enseigne('chope'),enseigne_pain=enseigne('pain'),enseigne_botte=enseigne('botte'),enseigne_marteau=enseigne('marteau'),enseigne_cle=enseigne('cle'),rideau=rideau,pan_mur=pan_mur,pan_mur_b=lambda g: pan_mur(g + 50),fissure=fissure,mousse_mur=mousse_mur,canon=canon,torche=torche,wagonnet=wagonnet,chaine=chaine,ravitaillement=ravitaillement)
