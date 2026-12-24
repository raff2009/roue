"""Animaux en pièces : corps, tête, pattes, ailes. Origine de chaque pièce = son articulation. Devant = -Z."""
from bati import *
def N(g): return Bati(g)
def tous(*l): return [np.array(x, float) for x in l]
def cheval_corps(g):
    b = N(g); f = b.c['bois']; loft(f, tous((0,6.0,4.1),(0,6.35,3.4),(0,6.3,2.),(0,6.0,.2),(0,6.1,-1.6),(0,6.4,-2.8),(0,6.5,-3.5)), [(.7,.9),(1.25,1.45),(1.4,1.55),(1.38,1.6),(1.35,1.6),(1.1,1.4),(.6,.9)], 14)
    loft(b.c['accent'], tous((0,7,4.3),(0,6.9,5.),(0,5.6,5.5),(0,3.6,5.5),(0,2.4,5.3)), [(.25,.25),(.4,.35),(.5,.4),(.42,.3),(.1,.08)], 8); return b
def cheval_tete(g): # articulation à la base du cou (0, 7, -3)
    b = N(g); f = b.c['bois']; loft(f, tous((0,-.6,.6),(0,.5,-.5),(0,1.9,-1.5),(0,3.1,-2.2),(0,3.7,-2.6)), [(.95,1.35),(.75,1.15),(.55,.85),(.48,.66),(.4,.5)], 12); loft(f, tous((0,3.9,-2.2),(0,3.6,-3.),(0,2.9,-3.9),(0,2.2,-4.7),(0,1.9,-5.)), [(.5,.6),(.6,.72),(.46,.55),(.38,.42),(.3,.32)], 12)
    [loft(f, tous((s*.32,4.2,-2.3),(s*.38,4.7,-2.35),(s*.34,5.1,-2.3)), [(.18,.1),(.16,.08),(.03,.02)], 6) for s in (-1,1)]; [boule(b.c['accent'], (s*.56,3.6,-3.1), .11, 7, 5) for s in (-1,1)]; [boule(b.c['accent'], (s*.2,2.02,-5.1), .08, 6, 4) for s in (-1,1)]
    for i in range(9): t = i/8; c = V(0,.7 + 3.6*t,.75 - 2.75*t + .55*(1 - t)); boite(b.c['accent'], c, (.3,1.,.75), rot(.55 + b.r.uniform(-.15,.15),0,b.r.uniform(-.2,.2)))
    boite(b.c['accent'], (0,4.2,-2.9), (.3,.35,.9), rot(.5)); return b
def patte(haut, prof, sabot=True):
    def f_(g):
        b = N(g); loft(b.c['bois'], tous(*[p for p,_ in prof]), [r for _,r in prof], 9)
        if sabot: tournage(b.c['accent'], (0,haut,prof[-1][0][2] - .05), [(.42,0),(.34,.55),(0,.55)], 9)
        return b
    return f_
cheval_cuisse = patte(0, [((0,.7,0),(.55,.8)),((0,-.2,0),(.62,.85)),((0,-1.4,.1),(.42,.5)),((0,-2.7,.0),(.3,.32)),((0,-2.95,0),(.26,.28))], False)
cheval_canon = patte(-3.0, [((0,.2,0),(.3,.33)),((0,-.5,.02),(.22,.24)),((0,-1.8,.0),(.2,.21)),((0,-2.35,-.05),(.27,.27)),((0,-2.6,-.1),(.24,.25))])
def mouton_corps(g):
    b = N(g); r = b.r; [boule(b.c['enduit'], (r.uniform(-.55,.55),2.5 + r.uniform(-.3,.45),-1.5 + i*3/13), r.uniform(.8,1.02), 7, 5, .1, r) for i in range(14)]; loft(b.c['accent'], tous((0,2.9,-2.),(0,3.1,-2.7),(0,2.8,-3.5),(0,2.6,-3.8)), [(.4,.5),(.46,.55),(.34,.36),(.2,.2)], 9); [loft(b.c['accent'], tous((s*.35,3.3,-2.6),(s*.9,3.2,-2.55),(s*1.1,3.05,-2.5)), [(.12,.2),(.14,.24),(.03,.05)], 6) for s in (-1,1)]; boule(b.c['enduit'],(0,3.5,-2.5),.42,7,5,.1,r); return b
def mouton_patte(g): b = N(g); loft(b.c['accent'], tous((0,.3,0),(0,-.8,0),(0,-1.7,0)), [(.2,.22),(.15,.16),(.18,.2)], 7); return b
def chat_corps(g):
    b = N(g); f = b.c['bois']; loft(f, tous((0,1.05,.95),(0,1.12,.6),(0,1.1,0),(0,1.1,-.55),(0,1.15,-.85)), [(.18,.22),(.3,.36),(.28,.34),(.27,.33),(.18,.24)], 10); loft(f, tous((0,1.2,-.7),(0,1.45,-.98)), [(.2,.24),(.2,.22)], 9); boule(f, (0,1.62,-1.12), .31, 10, 7, k=(1.02,.92,.98)); boule(b.c['enduit'], (0,1.52,-1.36), .13, 7, 5, k=(1.1,.8,.8))
    [f.face(*(p if s > 0 else p[::-1])) for s in (-1,1) for p in ([V(s*.08,1.86,-1.12),V(s*.27,1.78,-1.1),V(s*.21,2.1,-1.1)],[V(s*.27,1.78,-1.1),V(s*.08,1.86,-1.12),V(s*.21,2.1,-1.1)])]; [boule(b.c['accent'], (s*.13,1.67,-1.38), .05, 6, 4) for s in (-1,1)]; return b
def chat_patte(g): b = N(g); loft(b.c['bois'], tous((0,.2,0),(0,-.4,0),(0,-.85,-.02),(0,-.92,-.1)), [(.12,.16),(.08,.09),(.07,.08),(.09,.12)], 7); return b
def chat_queue(g): b = N(g); tube(b.c['bois'], [(0,0,0),(0,.25,.3),(0,.7,.5),(0,1.15,.45),(0,1.4,.25)], [.09,.09,.08,.075,.03], 7); return b
def poule_corps(g):
    b = N(g); f = b.c['bois']; loft(f, tous((0,1.75,.95),(0,1.35,.55),(0,1.1,.05),(0,1.2,-.45),(0,1.6,-.62),(0,1.95,-.66)), [(.1,.22),(.34,.4),(.44,.5),(.34,.42),(.19,.21),(.17,.17)], 11); [boite(b.c['accent'], (x,1.75 + abs(x)*-.4,.98), (.08,.62,.34), rot(-.5,0,x*1.4)) for x in (-.16,-.05,.05,.16)]; [loft(f, tous((s*.38,1.35,-.3),(s*.47,1.2,.15),(s*.36,1.2,.62)), [(.07,.22),(.09,.3),(.03,.08)], 7) for s in (-1,1)]
    boite(b.c['enduit'], (0,1.92,-.9), (.1,.09,.24)); [boite(b.c['toit'], (0,2.16 - abs(z)*.2,-.66 + z), (.05,.2,.11)) for z in (-.12,0,.12)]; boite(b.c['toit'], (0,1.78,-.84), (.07,.16,.06)); [boule(b.c['vitres'], (s*.15,1.98,-.74), .035, 5, 4) for s in (-1,1)]; return b
def poule_patte(g): b = N(g); barre(b.c['enduit'], (0,.2,0),(0,-.72,0),.07,.07); [barre(b.c['enduit'],(0,-.7,0),(math.sin(a)*.26,-.74,-math.cos(a)*.26),.05,.05) for a in (-.6,0,.6,math.pi)]; return b
def oiseau_corps(g): b = N(g); f = b.c['bois']; loft(f, tous((0,.05,.95),(0,.02,.45),(0,0,0),(0,.05,-.4),(0,.12,-.6)), [(.2,.03),(.14,.12),(.22,.22),(.17,.17),(.13,.13)], 8); boite(b.c['accent'], (0,.1,-.8), (.05,.05,.2)); return b
def oiseau_aile(g): # aile droite, vers +X
    b = N(g); f = b.c['bois']; p = [V(0,0,-.2),V(0,0,.25),V(.75,.02,.3),V(.75,.03,-.3),V(1.6,.0,.32),V(1.7,.0,.02)]; [f.face(*q) for q in ((p[0],p[1],p[2],p[3]),(p[3],p[2],p[1],p[0]),(p[3],p[2],p[4],p[5]),(p[5],p[4],p[2],p[3]))]; return b
MODELES = dict(cheval_corps=cheval_corps,cheval_tete=cheval_tete,cheval_cuisse=cheval_cuisse,cheval_canon=cheval_canon,mouton_corps=mouton_corps,mouton_patte=mouton_patte,chat_corps=chat_corps,chat_patte=chat_patte,chat_queue=chat_queue,poule_corps=poule_corps,poule_patte=poule_patte,oiseau_corps=oiseau_corps,oiseau_aile=oiseau_aile)
def monter(n): # assemblage, seulement pour l'image
    b = N(1); M = lambda k: MODELES[k](3)
    def a(k, p, R=None):
        for c in COUCHES: b.c[c].ajouter(M(k).c[c], R, V(*p))
    if n == 'cheval': a('cheval_corps',(0,0,0)); a('cheval_tete',(0,7,-3)); [(a('cheval_cuisse',(s*.75,6 - .1,z),rot(r)), a('cheval_canon',V(s*.75,5.9,z) + rot(r)@V(0,-2.9,0))) for s in (-1,1) for z,r in ((-2.5,.0),(3.,.0))]
    if n == 'mouton': a('mouton_corps',(0,0,0)); [a('mouton_patte',(s*.5,1.8,z)) for s in (-1,1) for z in (-1.1,1.1)]
    if n == 'chat': a('chat_corps',(0,0,0)); a('chat_queue',(0,1.1,.95)); [a('chat_patte',(s*.17,.95,z)) for s in (-1,1) for z in (-.65,.7)]
    if n == 'poule': a('poule_corps',(0,0,0)); [a('poule_patte',(s*.17,.78,.05)) for s in (-1,1)]
    if n == 'oiseau': a('oiseau_corps',(0,1,0)); a('oiseau_aile',(.12,1.05,0),rot(0,0,.25)); a('oiseau_aile',(-.12,1.05,0),rot(0,0,-.25)@np.diag([-1.,1,1]))
    return b
