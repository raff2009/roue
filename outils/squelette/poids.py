import sys; sys.path.insert(0,'.')
import numpy as np, scipy.sparse as sp, scipy.sparse.csgraph as cg, scipy.ndimage as nd
from scipy.spatial import cKDTree
from squelettes import *
def interieur(P,T,h,lo,dim):
    # parité par colonnes verticales
    M=np.zeros(dim,np.int32); X=lo[0]+(np.arange(dim[0])+.5)*h; Z=lo[2]+(np.arange(dim[2])+.5)*h
    A,B,C=P[T[:,0]],P[T[:,1]],P[T[:,2]]
    ix0=np.ceil((np.minimum(np.minimum(A[:,0],B[:,0]),C[:,0])-X[0])/h).astype(int); ix1=np.floor((np.maximum(np.maximum(A[:,0],B[:,0]),C[:,0])-X[0])/h).astype(int)
    iz0=np.ceil((np.minimum(np.minimum(A[:,2],B[:,2]),C[:,2])-Z[0])/h).astype(int); iz1=np.floor((np.maximum(np.maximum(A[:,2],B[:,2]),C[:,2])-Z[0])/h).astype(int)
    for t in range(len(T)):
        if ix1[t]<ix0[t] or iz1[t]<iz0[t]: continue
        a,b,c=A[t],B[t],C[t]; gx,gz=np.meshgrid(np.arange(ix0[t],ix1[t]+1),np.arange(iz0[t],iz1[t]+1),indexing='ij')
        x=X[gx]+1.3e-6; z=Z[gz]+2.7e-6; d=(b[2]-c[2])*(a[0]-c[0])+(c[0]-b[0])*(a[2]-c[2])
        if abs(d)<1e-14: continue
        u=((b[2]-c[2])*(x-c[0])+(c[0]-b[0])*(z-c[2]))/d; v=((c[2]-a[2])*(x-c[0])+(a[0]-c[0])*(z-c[2]))/d; w=1-u-v
        k=(u>=0)&(v>=0)&(w>=0)
        if not k.any(): continue
        y=u*a[1]+v*b[1]+w*c[1]; iy=np.clip(np.ceil((y[k]-lo[1])/h-.5).astype(int),0,dim[1]-1)
        np.add.at(M,(gx[k],iy,gz[k]),1)
    return np.cumsum(M,1)%2==1
def calcul(nom,h=1/230,puiss=5.0,lisse=3):
    d=np.load(f'n_{nom}.npz'); P,T=d['P'],d['T']; J={k:np.array(v,float) for k,v in S[nom].items()}
    q=np.round(P*1e5).astype(int); u,inv=np.unique(q,axis=0,return_inverse=True); inv=inv.reshape(-1); V=u/1e5; Tw=inv[T]
    lo=V.min(0)-3*h; dim=tuple(np.ceil((V.max(0)-lo)/h).astype(int)+3)
    I=interieur(V,Tw,h,lo,dim); idx=-np.ones(dim,int); vox=np.argwhere(I); idx[I]=np.arange(len(vox)); C=lo+(vox+.5)*h
    r,c,w=[],[],[]
    for dx in(-1,0,1):
        for dy in(-1,0,1):
            for dz in(-1,0,1):
                if (dx,dy,dz)<=(0,0,0): continue
                n=vox+[dx,dy,dz]; ok=np.all((n>=0)&(n<np.array(dim)),1); k=idx[tuple(n[ok].T)]; s=np.nonzero(ok)[0][k>=0]; k=k[k>=0]
                r.append(s);c.append(k);w.append(np.full(len(s),np.sqrt(dx*dx+dy*dy+dz*dz)*h))
    G=sp.coo_matrix((np.concatenate(w),(np.concatenate(r),np.concatenate(c))),shape=(len(vox),)*2).tocsr()
    arbre=cKDTree(C); 
    nv=np.zeros((len(V),3)); fn=np.cross(V[Tw[:,1]]-V[Tw[:,0]],V[Tw[:,2]]-V[Tw[:,0]])
    for k in range(3): np.add.at(nv,Tw[:,k],fn)
    nv/=np.maximum(np.linalg.norm(nv,axis=1,keepdims=True),1e-12)
    dv,iv=arbre.query(V-nv*h*1.2,k=4)
    D=np.zeros((len(V),len(OS)))
    for b,(n,_) in enumerate(OS):
        a,e=J[n],J[ENF[n]]; m=max(2,int(np.linalg.norm(e-a)/h*1.5)); t=np.linspace(.04,.96,m)[:,None]; pts=a+(e-a)*t
        dd,ii=arbre.query(pts); src=np.unique(ii[dd<h*6]) if (dd<h*6).any() else np.unique(ii)
        dist=cg.dijkstra(G,directed=False,indices=src,min_only=True); dist[np.isinf(dist)]=9
        D[:,b]=(dist[iv]+dv).min(1)+h*.7
    W=(D.min(1,keepdims=True)/D)**puiss
    e=np.unique(np.sort(np.concatenate([Tw[:,[0,1]],Tw[:,[1,2]],Tw[:,[2,0]]]),1),axis=0); A=sp.coo_matrix((np.ones(2*len(e)),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(len(V),)*2).tocsr(); deg=np.asarray(A.sum(1)); 
    W/=W.sum(1,keepdims=True)
    for _ in range(lisse): W=.5*W+.5*(A@W)/deg
    o=np.argsort(-W,1)[:,:4]; w4=np.take_along_axis(W,o,1); w4[w4<.02]=0; w4/=w4.sum(1,keepdims=True)
    print(nom,'voxels',len(vox),'os',np.bincount(o[:,0],minlength=len(OS)).tolist())
    np.savez(f'w_{nom}.npz',J=o[inv],W=w4[inv],inv=inv)
if __name__=='__main__': calcul(sys.argv[1])
