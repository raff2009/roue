# Le morceau de tissu usé noué à la taille, posé sur chaque corps.
import numpy as np
from humain import *
ZONE=(.812,.985,.875,.990)  # place du tissu dans la peinture du corps (u0, u1, v0, v1)
def pagne(P,J,W,S0,H0,corps):
    """Haut de la jupe d'origine, coupé en lambeaux à mi-cuisse."""
    g=base()[2]['helper-skirt']; V=base()[0]; ids=sorted({i for f in g for i,_ in f}); r={a:b for b,a in enumerate(ids)}; Q=P[ids].copy(); w=W[ids].copy(); s=S0[ids]; ha=np.radians(0); h=np.random.default_rng(7)
    th=np.arctan2(s[:,0],-(s[:,2]-J0z(S0))); hb=s[:,1].max(); hl=(s[:,1]-s[:,1].min())/(hb-s[:,1].min())           # 1 = taille, 0 = bas de la jupe
    bord=.655-.13*np.exp(-(th/.6)**2)-.05*np.exp(-((abs(th)-np.pi)/.6)**2)+.05*np.sin(3*th+.6)+.035*np.sin(7*th+2.)+.03*np.sin(13*th)
    F=[]; 
    for f in g:
        l=[r[i] for i,_ in f]; 
        if hl[l].mean()>bord[l].mean(): F.append(l)
    us=sorted({i for f in F for i in f}); q={a:b for b,a in enumerate(us)}; Q,w,th,hl,bord=Q[us],w[us],th[us],hl[us],bord[us]; F=[[q[i] for i in f] for f in F]
    c=np.array([J['bassin'][0],0,J['bassin'][2]]); Q,corps=sous_ventre(Q,th,hl,corps,J['hancheG'][1]-.035)
    for _ in range(2): ray=(Q-c)*[1,0,1]; L=np.linalg.norm(ray,axis=1,keepdims=True); Q=dehors(Q,c,ray/L,L[:,0],corps)
    ray=(Q-c)*[1,0,1]; L=np.linalg.norm(ray,axis=1,keepdims=True); pli=.0035*np.sin(23*th)+.002*np.sin(41*th+1); bas=np.clip((1-hl)/.3,0,1); Q=Q+ray/L*(.0065+pli[:,None]*(.35+bas[:,None])+.004*bas[:,None])
    Q[:,1]+=np.where(hl<bord+.05,h.uniform(-.006,.006,len(Q)),0)
    u0,u1,v0,v1=ZONE; u=(th/(2*np.pi)+.5); vv=np.clip((hl-.55)/.45,0,1); T=[];UV=[]
    for f in F:
        for a in range(1,len(f)-1):
            t=[f[0],f[a],f[a+1]]; x=u[t].copy()
            if x.max()-x.min()>.5: x[x<.5]+=1
            T.append(t); UV.append(np.stack([u0+(u1-u0)*np.clip(x*.98,0,1),v0+(v1-v0)*vv[t]],1))
    # Le tissu bouge comme la peau qu'il recouvre : une cuisse qui se lève le pousse au lieu de le traverser
    from scipy.spatial import cKDTree
    ch=np.unique(np.array([i for f in corps[1] for i in f])); ch=ch[(P[ch,1]<Q[:,1].max()+.05)]; dd,ii=cKDTree(P[ch]).query(Q,k=8); po=1/np.maximum(dd,1e-3)**2; po/=po.sum(1,keepdims=True); w=np.einsum('nk,nkj->nj',po,W[ch][ii])
    # Le pan de devant suit un peu plus le bassin
    k=.12*np.exp(-(th/.5)**2)[:,None]; b=np.zeros(w.shape[1]); b[0]=1; w=w*(1-k)+b*k
    return Q,np.array(T),np.array(UV),w
def sous_ventre(Q,th,hl,corps,bas):
    """Gros ventre : la ceinture passe dessous, comme chez une vraie personne, au lieu de le couper en deux."""
    P=corps[0]; m=abs(P[:,0])<.02; av=Q[abs(th)<.35]; haut=av[:,1].max(); Y=np.arange(bas,haut+.06,.004)
    pr=np.array([-P[m&(abs(P[:,1]-y)<.007),2].min() if (m&(abs(P[:,1]-y)<.007)).any() else np.nan for y in Y]); pr=np.where(np.isnan(pr),np.nanmin(pr),pr)
    a=int(np.argmax(pr)); b=int(np.argmin(pr[:a+1])); creux=pr[a]-pr[b]
    if creux<.05: return Q,corps
    pli=Y[b+int(np.argmax(pr[b:a+1]>pr[b]+.35*creux))]+.006; Q=Q.copy(); Q[:,1]-=max(0,haut-pli)*np.exp(-(th/1.15)**4)*(.55+.45*np.clip((hl-.55)/.45,0,1))
    # le tissu se tend contre le bas-ventre : pour lui, le ventre qui déborde n'existe pas
    P=P.copy(); d=(P[:,1]>Y[b])&(P[:,2]<-pr[b]); P[d,2]=-pr[b]; return Q,(P,corps[1])
def dehors(Q,c,d,L,corps):
    """Pousse le tissu juste devant la peau, là où un ventre ou une cuisse dépasse."""
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    b=BVHTree.FromPolygons([tuple(p) for p in corps[0]],[tuple(map(int,f)) for f in corps[1]]); Q=Q.copy()
    for i in range(len(Q)):
        loin=0.
        for dy in (-.012,0,.012):
            o=np.array([c[0],Q[i,1]+dy,c[2]])+d[i]*1.; x=b.ray_cast(Vector(o),Vector(-d[i]),1.)      # de l'extérieur vers le milieu
            if x[0] is not None: loin=max(loin,1.-x[3])
        if loin>L[i]-.002 and loin<L[i]+.14: Q[i]+=d[i]*(loin-L[i]+.002)
        elif 0<loin<L[i]-.009: Q[i]-=d[i]*(L[i]-loin-.009)*.85
    return Q
def J0z(S0): return S0[[i for f in base()[2]['helper-skirt'] for i,_ in f],2].mean()
