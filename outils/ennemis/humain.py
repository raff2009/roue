# Lit le corps humain libre de droits (MakeHuman, licence CC0 : domaine public) et le déforme avec ses réglages.
# Repère de sortie : +X = droite du personnage, +Y haut, -Z devant, comme dans le jeu.
import os,json,functools
import numpy as np
D=os.environ.get('MAKEHUMAN','makehuman/data')+'/'
@functools.lru_cache(None)
def base():
    v=[];vt=[];gr={};g=None
    for l in open(D+'3dobjs/base.obj'):
        p=l.split()
        if not p: continue
        if p[0]=='v': v.append([float(x) for x in p[1:4]])
        elif p[0]=='vt': vt.append([float(x) for x in p[1:3]])
        elif p[0]=='g': g=p[1]; gr.setdefault(g,[])
        elif p[0]=='f': gr[g].append([tuple(int(x)-1 for x in q.split('/')[:2]) for q in p[1:]])
    return np.array(v),np.array(vt),gr
@functools.lru_cache(None)
def cible(nom):
    i=[];d=[]
    for l in open(D+f'targets/{nom}.target'):
        if l[0]=='#' or not l.strip(): continue
        p=l.split(); i.append(int(p[0])); d.append([float(x) for x in p[1:4]])
    return np.array(i,int),np.array(d,float).reshape(-1,3)
def deformer(regl):
    P=base()[0].copy()
    for n,k in regl.items():
        noms=[n] if '{c}' not in n else [n.replace('{c}',c) for c in 'lr']
        if '{e}' in n: noms=[n.replace('{e}',c) for c in ('left','right')]
        for m in noms:
            if m.startswith('E:'): m='expression/units/caucasian/'+m[2:]
            i,d=cible(m); P[i]+=k*d
    return P
def tourner(P): return P*np.array([-1,1,-1])
def macro(age='young',muscle=.5,poids=.5,sexe='male',vieux=0.):
    """Mélange des corps types : muscle et poids de 0 à 1, vieux de 0 à 1."""
    f=lambda k,n:{f'min{n}':max(0,1-2*k),f'average{n}':1-abs(2*k-1),f'max{n}':max(0,2*k-1)}
    r={}
    for a,ka in (('young',1-vieux),('old',vieux)):
        if ka<=0: continue
        r[f'macrodetails/caucasian-{sexe}-{a}']=ka
        for m,km in f(muscle,'muscle').items():
            for w,kw in f(poids,'weight').items():
                if km*kw>0: r[f'macrodetails/universal-{sexe}-{a}-{m}-{w}']=ka*km*kw
    return r
@functools.lru_cache(None)
def squelette():
    return json.load(open(D+'rigs/default.mhskel')),json.load(open(D+'rigs/default_weights.mhw'))['weights']
def tetes(P):
    s=squelette()[0]; return {n:(P[s['joints'][b['head']]].mean(0),P[s['joints'][b['tail']]].mean(0)) for n,b in s['bones'].items()}
# Os de MakeHuman -> os du jeu. L = gauche du personnage.
def vers(n):
    b=n.split('.')[0]; c={'L':'G','R':'D'}.get(n.split('.')[1] if '.' in n else '','')
    if b.startswith('finger'): d,k=int(b[6]),int(b[8]); return ('pouce' if d==1 else 'phalange' if k>=2 else 'doigts')+c
    if b.startswith('metacarpal') or b=='wrist': return 'poignet'+c
    if b.startswith('toe'): return 'orteil'+c
    if b.startswith('levator') or b.startswith('risorius') or b.startswith('temporalis') or b in('special01','special03','special05','special06'): return 'tete'
    return {'root':'bassin','pelvis':'bassin','spine05':'bassin','spine04':'colonne','spine03':'colonne','spine02':'buste','spine01':'buste','breast':'buste','clavicle':'clavicule','shoulder01':'epaule','upperarm01':'epaule','upperarm02':'epaule','lowerarm01':'coude','lowerarm02':'coude','upperleg01':'hanche','upperleg02':'hanche','lowerleg01':'genou','lowerleg02':'genou','foot':'cheville','neck01':'cou','neck02':'cou','neck03':'cou','head':'tete','jaw':'machoire','special04':'machoire','oris01':'machoire','oris02':'machoire','oris06':'machoire','oris07':'machoire','oris05':'tete','oris03':'tete','oris04':'tete','orbicularis03':'paupieres','orbicularis04':'tete','oculi01':'sourcils','oculi02':'sourcils','eye':'oeil'}.get(b,'machoire' if b.startswith('tongue') else None)+(c if b in('clavicle','shoulder01','upperarm01','upperarm02','lowerarm01','lowerarm02','upperleg01','upperleg02','lowerleg01','lowerleg02','foot','eye') else '')
