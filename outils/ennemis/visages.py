# Les 10 visages des titans ennemis : mêmes points que la tête de base, expressions et formes différentes.
from humain import *
E='E:'; O='eye-{e}-'; S='eyebrows-{e}-'; H='head/head-'; M='mouth/mouth-'; N='nose/nose-'; Y='eyes/{c}-eye-'
def v(vieux,muscle,poids,expr,forme,**k): return dict(regl={**macro(muscle=muscle,poids=poids,vieux=vieux),**{E+n:x for n,x in expr.items()},**forme},**k)
VISAGES={
 'sourire':   v(.1,.5,.45,{'mouth-corner-puller':1.75,'mouth-part-later':.75,'mouth-upward-retraction':.9,'mouth-retraction':.8,O+'opened-up':1.3,S+'extern-up':.7},{M+'scale-horiz-incr':1.1,H+'fat-incr':.5,H+'scale-horiz-incr':.4,Y+'scale-incr':.5},oeil=.34),
 'coin':      v(.2,.5,.35,{'mouth-corner-puller':.9,'mouth-retraction':.5,O+'opened-up':1.7,S+'up':.9},{M+'scale-horiz-incr':.7,H+'triangular':.5,'chin/chin-prominent-incr':.6,Y+'scale-incr':.9,N+'scale-vert-incr':.5},cote=1.3,oeil=.28),
 'enerve':    v(.25,.85,.4,{'mouth-part-later':1.25,'mouth-depression-retraction':.55,'nose-compression':1.2,S+'down':1.7,O+'slit':.35,'neck-platysma':.6},{H+'square':.7,'chin/chin-width-incr':.6,M+'scale-horiz-incr':.7,N+'flaring-incr':.8},oeil=.36),
 'beant':     v(.15,.45,.4,{'mouth-open':1.35,'mouth-retraction':.35,O+'opened-up':.9,S+'inner-up':.8},{M+'scale-horiz-incr':.8,H+'oval':.6,'chin/chin-height-incr':.3},oeil=.38),
 'vide':      v(.05,.45,.5,{'mouth-parling':.45,O+'opened-up':.5},{H+'rectangular':.6,H+'scale-vert-incr':.5,'cheek/{c}-cheek-volume-decr':.6,Y+'trans-out':.8,M+'scale-horiz-decr':.3,N+'width3-incr':.7},oeil=.44),
 'triste':    v(.6,.35,.35,{'mouth-depression':1.8,'neck-platysma':.7,S+'inner-up':1.8,O+'slit':.25},{H+'invertedtriangular':.5,M+'angles-down':1.,'cheek/{c}-cheek-volume-decr':.7,'eyes/{c}-eye-bag-incr':1.},oeil=.42),
 'surpris':   v(.0,.4,.55,{'mouth-open':.42,'mouth-protusion':.75,O+'opened-up':2.1,S+'up':1.7},{H+'round':.8,Y+'scale-incr':1.1,M+'scale-horiz-decr':.5,'ears/{c}-ear-wing-incr':1.},oeil=.24),
 'fourire':   v(.35,.45,.6,{'mouth-open':.75,'mouth-corner-puller':1.7,'mouth-upward-retraction':1.,'mouth-part-later':.5,O+'slit':.55,S+'up':.8,'nose-compression':.5},{M+'scale-horiz-incr':1.2,H+'fat-incr':.8,H+'scale-vert-decr':.4,'cheek/{c}-cheek-volume-incr':1.},oeil=.34),
 'endormi':   v(.45,.4,.7,{'mouth-parling':.7,'mouth-depression':.4,O+'closure':.58,S+'up':.5},{H+'fat-incr':1.,'eyes/{c}-eye-bag-incr':1.,M+'lowerlip-volume-incr':1.,M+'upperlip-volume-incr':.7,N+'volume-incr':.8},oeil=.42),
 'travers':   v(.3,.65,.4,{'mouth-part-later':.8,'mouth-open':.35,'mouth-depression-retraction':.4,O+'opened-up':.6,S+'down':.5},{H+'diamond':.6,'chin/chin-prognathism-incr':1.2,'chin/chin-bones-incr':.8,M+'scale-horiz-incr':.5,N+'hump-incr':1.},travers=.0105,oeil=.32),
}
ORDRE_V=list(VISAGES)
