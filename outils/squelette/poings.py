# Calcule un vrai poing pour chaque titan : les quatre doigts repliés, puis le pouce couché en travers de l'index et du majeur, sans les traverser.
# Usage : python3 poings.py dossier_titans sortie.luau    (à relancer après livrer.py)
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Rot
from titans import IX
from livrer import TITANS,SKINS
LONGS=('index','majeur','annulaire','auriculaire'); PLIS=np.radians((84,100,70)) # les mêmes angles que dans Animateur.luau (Poing)
D={'index':(.96,0),'majeur':(1,.02),'annulaire':(1.03,.04),'auriculaire':(1.06,.07)}
U=lambda v:v/max(np.linalg.norm(v),1e-9)
def chaine(J,rots,bout,base=np.eye(3)):
    """Enchaîne trois os : rend les quatre points (trois articulations et le bout) et l'orientation de chaque os."""
    p=[J[0]]; G=base; Gs=[]
    for k in range(3): G=G@rots[k]; Gs.append(G); p.append(p[-1]+G@((J[k+1] if k<2 else bout)-J[k]))
    return np.array(p),Gs
def seg(a0,a1,b0,b1): # distance entre deux segments (échantillonnés, suffisant ici)
    s=np.linspace(0,1,9)[:,None]; A=a0+(a1-a0)*s; B=b0+(b1-b0)*s; return np.sqrt(((A[:,None]-B[None])**2).sum(-1)).min()
def main_(d,n,c):
    j=json.load(open(f'{d}/{n}.json')); z=np.load(f'{d}/{n}.npz'); R={**j['repos'],**j['fins']}; R={k:np.array(v) for k,v in R.items()}; P,Jz,Wz=z['P'],z['J'],z['W']; ax={k:U(np.array(v)) for k,v in j['axes'].items()}
    def points(os_,s=.5): i=IX[os_]; return P[(Wz*(Jz==i)).sum(1)>s]
    def bout(d_): # le bout du doigt : le point le plus loin de la dernière articulation
        q=points(f'{d_}3{c}',.6); a=R[f'{d_}3{c}']; u=U(a-R[f'{d_}2{c}']); h=(q-a)@u; return a+u*np.quantile(h,.98) if d_!='pouce' else q[h>np.quantile(h,.9)].mean(0)
    def rayon(d_,k,b):
        a=R[f'{d_}{k}{c}']; q=points(f'{d_}{k}{c}',.6); u=U(b-a); v=q-a; return np.median(np.linalg.norm(v-(v@u)[:,None]*u,axis=1))
    doigts={}
    for d_ in LONGS:
        J=[R[f'{d_}{k}{c}'] for k in (1,2,3)]; f,g=D[d_]; rots=[Rot.from_rotvec(ax[f'{d_}{k}{c}']*(PLIS[k-1]*f+g-j['plie'].get(f'{d_}{k}{c}',0))).as_matrix() for k in (1,2,3)]; b=bout(d_); p,Gs=chaine(J,rots,b); r=[rayon(d_,k,J[k] if k<3 else b) for k in (1,2,3)]
        doigts[d_]=(p,r,[G@U(np.cross(ax[f'{d_}1{c}'],b-J[0])) for G in Gs])
    J=[R[f'pouce{k}{c}'] for k in (1,2,3)]; b=bout('pouce'); rp=[rayon('pouce',k,J[k] if k<3 else b) for k in (1,2,3)]; pi,ri,_=doigts['index']; pm,rm,_=doigts['majeur']; W=R['poignet'+c]
    # dehors du poing, devant les deuxièmes phalanges : à l'opposé de la paume
    ci,cm=(pi[1]+pi[2])/2,(pm[1]+pm[2])/2; paume=np.mean([doigts[x][0][0] for x in LONGS],0); long_=U(pi[2]-pi[1]); deh=ci-(paume+W)/2; plan=np.cross(U(cm-ci),long_); deh=plan if plan@deh>0 else -plan
    ci,cm=pi[1]*.42+pi[2]*.58,pm[1]*.42+pm[2]*.58; cote=U(ci-cm); cible3=ci+deh*(ri[1]+rp[2])*1.0+cote*ri[1]*.55; cibleb=cm+deh*(rm[1]+rp[2]*.9)*1.0+cote*rm[1]*.35; am=ax['pouce2'+c]
    def rotations(x): return [Rot.from_rotvec(x[:3]).as_matrix(),Rot.from_rotvec(am*x[3]).as_matrix(),Rot.from_rotvec(ax['pouce3'+c]*x[4]).as_matrix()]
    mou=lambda e:max(e,0)
    def cout(x):
        p,_=chaine(J,rotations(x),b); o=[*(p[2]-cible3)*46,*(p[3]-cibleb)*60,*(x[:3]*.055),x[3]*.05,(x[4]-.5)*.05,mou(-x[3])*2,mou(-x[4])*2,mou(x[3]-1.1)*2,mou(x[4]-1.3)*2,mou(np.linalg.norm(x[:3])-1.25)*2]
        for k in range(3):
            for dd in ('index','majeur'):
                q,r,_=doigts[dd]
                for m in range(3): o.append(mou((r[m]+rp[k])*.93-seg(p[k],p[k+1],q[m],q[m+1]))*(120 if k else 40))
        return o
    best=min((least_squares(cout,x0,method='trf',max_nfev=60) for x0 in ([0,0,0,.3,.5],[*(ax['pouce1'+c]*.6),.5,.6],[*(-ax['pouce1'+c]*.4),.5,.6],[*(U(cm-ci)*.5),.4,.4])),key=lambda s:s.cost); x=best.x; p,_=chaine(J,rotations(x),b)
    v=[Rot.from_matrix(r).as_rotvec() for r in rotations(x)]
    return v,(np.linalg.norm(p[3]-cibleb),np.linalg.norm(p[2]-cible3),best.cost,rp[2],np.degrees(np.linalg.norm(x[:3])),np.degrees(x[3]),np.degrees(x[4]))
if __name__=='__main__':
    d,s=sys.argv[1:3]; import concurrent.futures as cf; L=['--!strict','-- Le pouce de chaque titan quand la main est un poing (fichier écrit par outils/squelette/poings.py, ne pas modifier à la main).','-- Pour chaque morceau du pouce : axe multiplié par angle (radians), depuis la main au repos.','local V = Vector3.new','local P: { [string]: { [string]: Vector3 } } = {']
    T=[(d,n,c) for n in TITANS+SKINS for c in 'GD']
    with cf.ProcessPoolExecutor(4) as e: O=list(e.map(main_,*zip(*T)))
    for (d_,n,c),(v,m) in zip(T,O):
        print(n,c,'écart bout %.4f milieu %.4f coût %.4f rayon %.4f angles %.0f %.0f %.0f'%m)
        if c=='G': L.append(f'\t{n} = {{')
        L+= [f'\t\tpouce{k+1}{c} = V({", ".join(f"{q:.3f}" for q in x)}),' for k,x in enumerate(v)]
        if c=='D': L.append('\t},')
    open(s,'w').write('\n'.join(L+['}','return P'])+'\n')
