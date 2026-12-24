# Les 7 coiffures (la 8e est « chauve ») : une calotte et des mèches en rubans qui suivent la forme du crâne.
import numpy as np
from scipy.spatial import cKDTree
U=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
MECHES=(.545,.985,.03,.54)   # place des mèches dans la peinture de la tête
NB=6                          # colonnes de mèches différentes
STYLES={
 # n : nombre de mèches ; l : longueur ; large : largeur ; monte : distance au crâne ; vrac : désordre ; tombe : poids des cheveux ; devant : longueur devant (part)
 'court':    dict(n=170,l=.034,large=.0078,monte=.004,vrac=.25,tombe=.3,devant=.75),
 'milong':   dict(n=150,l=.098,large=.0100,monte=.006,vrac=.16,tombe=.9,devant=.50,raie=.012),
 'long':     dict(n=150,l=.180,large=.0112,monte=.007,vrac=.12,tombe=1.1,devant=.62,raie=0.),
 'frise':    dict(n=190,l=.040,large=.0088,monte=.010,vrac=1.1,tombe=.15,devant=.8,boucle=1.),
 'frange':   dict(n=160,l=.070,large=.0095,monte=.006,vrac=.10,tombe=.9,devant=.60,frange=1),
 'degarni':  dict(n=92, l=.050,large=.0085,monte=.004,vrac=.22,tombe=.8,devant=.6,degarni=1),
 'ebouriffe':dict(n=170,l=.050,large=.0095,monte=.010,vrac=.80,tombe=.12,devant=.9,leve=.34),
}
def coiffures(S0,J0,H0,O,IT,G,crane,leger=False):
    """leger : la version vue de loin, avec trois fois moins de mèches, plus larges et sans volume."""
    F=[[i for i,_ in f] for f in G['body']]; ok=crane>.02; F=[f for f in F if ok[f].all()]; ids=np.array(sorted({i for f in F for i in f})); r={a:b for b,a in enumerate(ids)}; P=(S0[ids]-J0['tete'])/H0; T=np.array([[r[f[0]],r[f[a]],r[f[a+1]]] for f in F for a in range(1,len(f)-1)])
    n=np.zeros_like(P); fn=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); [np.add.at(n,T[:,k],fn) for k in range(3)]; n=U(n); c=P.mean(0); 
    if ((P-c)*n).sum()<0: n=-n; T=T[:,::-1]
    tout=[f for f in G['body'] if S0[f[0][0],1]>J0['cou'][1]]; it=np.array(sorted({i for f in tout for i,_ in f})); PT=(S0[it]-J0['tete'])/H0; cen=np.array([0,.045,-.005]); arb=cKDTree(PT); nt=U((PT-cen)*[1,.8,1])
    haut=P[:,1].max(); som=np.array([0,haut,.022]); sorties={}
    u0,u1,v0,v1=MECHES
    for nom,s in STYLES.items():
        h=np.random.default_rng(sum(map(ord,nom))); front=lambda p:np.clip((-p[...,2]-.01)/.05,0,1); PP=[];TT=[];UV=[];k=0
        garde=np.ones(len(P),bool)
        if s.get('degarni'): garde=(P[:,1]<.092-.35*np.clip(-P[:,2],0,.1))
        # Calotte : la peau du crâne, un peu écartée, couleur des racines
        tg=T[garde[T].all(1)]; us=np.unique(tg); rr={a:b for b,a in enumerate(us)}; bosse=(.0016+.0035*s.get('boucle',0)*h.random(len(us))); Q=P[us]+n[us]*(bosse+.0012)[:,None]; az=np.arctan2(P[us][:,0],P[us][:,2]); uu=np.stack([u0+(u1-u0)*(.02+.96*((az/np.pi+1)/2)),v1-(v1-v0)*(.03+.30*np.clip((haut-P[us][:,1])/.12,0,1))],1)
        tt=np.array([[rr[i] for i in t] for t in tg]); PP.append(Q);TT.append(tt);UV.append(uu[tt]); k=len(Q)
        # Racines bien réparties
        aire=np.linalg.norm(np.cross(P[tg[:,1]]-P[tg[:,0]],P[tg[:,2]]-P[tg[:,0]]),axis=1); cand=h.choice(len(tg),4000,p=aire/aire.sum()); b=h.dirichlet((1,1,1),4000); R=(P[tg[cand]]*b[...,None]).sum(1); N=U((n[tg[cand]]*b[...,None]).sum(1)); pris=[0]; d=np.linalg.norm(R-R[0],axis=1)
        poids=1+.6*(R[:,1]<.07)                              # plus de mèches sur les bords
        for _ in range(s['n']-1): j=int(np.argmax(d*poids)); pris.append(j); d=np.minimum(d,np.linalg.norm(R-R[j],axis=1))
        if leger: pris=pris[:max(34,s['n']//3)]
        for j in pris:
            p=R[j]+N[j]*.001; f=float(front(p)); l=s['l']*(1-f*(1-s['devant']))*h.uniform(.8,1.15); raie=s.get('raie')
            dirv=(p-som)*[1,1,1] if raie is None else np.array([np.sign(p[0]-raie+1e-4)*(.05+abs(p[0])),-.02,.35*(p[2])-.012*f])
            if s.get('frange') and p[2]<.0 : dirv=np.array([p[0]*.25,-.01,-.06]) if p[1]>.075 else dirv
            dirv=U(dirv-N[j]*(dirv@N[j])); dirv=U(dirv+s['vrac']*h.normal(size=3)*.6+N[j]*s.get('leve',.25 if s.get('boucle') else .10)); m=3 if leger else 6 if l>.06 else 5; pas=l/m; L=[p]; ph=h.uniform(0,6.28); q=p.copy(); d1=dirv
            for i in range(m):
                d1=U(d1+np.array([0,-1,0])*s['tombe']*.34*(pas/.016)**.5)
                if s.get('boucle'): lat=U(np.cross(d1,N[j])); d1=U(d1+.9*(np.cos(ph+i*1.9)*lat+np.sin(ph+i*1.9)*N[j]))
                q=q+d1*pas; dd,a=arb.query(q); a_=PT[a]; nn=nt[a]; prof=(q-a_)@nn; mini=s['monte']*(.55+.6*min(1,(i+1)/2))
                if prof<mini and dd<.045: q=q+nn*(mini-prof)
                L.append(q.copy())
            L=np.array(L); tan=U(np.gradient(L,axis=0)); ext=U(L-cen*[1,0,1]-np.outer(L[:,1],[0,1,0])*.6); lat=U(np.cross(tan,ext)); out=U(np.cross(lat,tan)); 
            t_=np.linspace(0,1,m+1); la=s['large']*(2.1 if leger else 1)*h.uniform(.75,1.2)*np.sqrt(np.clip(1-t_**2.2,0,1))*(.55+.45*np.minimum(1,t_*4)); la[-1]=.0002; ep=la*.42
            if leger:
                pts=np.stack([L-lat*la[:,None]*.5+out*ep[:,None]*.6,L+lat*la[:,None]*.5+out*ep[:,None]*.6],1).reshape(-1,3); col=h.integers(NB); w=(u1-u0)/NB; uv=np.array([[u0+w*(col+.06+.88*c_),v1-(v1-v0)*(.02+.96*x)] for x in t_ for c_ in (0,1)]); tr=np.array([q for i in range(m) for q in ((2*i,2*i+2,2*i+1),(2*i+1,2*i+2,2*i+3))]); PP.append(pts);TT.append(tr+k);UV.append(uv[tr]); k+=len(pts); continue
            pts=np.stack([L-lat*la[:,None]*.5,L+out*ep[:,None],L+lat*la[:,None]*.5],1).reshape(-1,3); col=h.integers(NB); w=(u1-u0)/NB; uv=np.array([[u0+w*(col+.06+.44*c_),v1-(v1-v0)*(.02+.96*x)] for x in t_ for c_ in (0,1,2)]); tr=[]
            for i in range(m):
                for c_ in (0,1): a,b_=3*i+c_,3*i+c_+1; tr+=[(a,a+3,b_),(b_,a+3,b_+3)]
            tr=np.array(tr); PP.append(pts);TT.append(tr+k);UV.append(uv[tr]); k+=len(pts)
        p,t,u=np.concatenate(PP),np.concatenate(TT),np.concatenate(UV); sorties[nom]=(p,t,u)
    return sorties
