import sys; sys.path.insert(0,'.')
import numpy as np, glb, collections
for t in ['colosal','cuirasser','femal','assaillant']:
    P,N,U,T,im=glb.lire(f'../glb/titan_{t}.glb')
    P=P*[-1,1,-1]; N=N*[-1,1,-1]   # face à -Z, droite du titan en +X
    P[:,1]-=P[:,1].min(); P/=P[:,1].max()
    q=np.round(P*1e5).astype(int); _,inv=np.unique(q,axis=0,return_inverse=True); inv=inv.reshape(-1)
    Tw=inv[T]; e=np.sort(np.concatenate([Tw[:,[0,1]],Tw[:,[1,2]],Tw[:,[2,0]]]),1); u,c=np.unique(e,axis=0,return_counts=True)
    import scipy.sparse as sp, scipy.sparse.csgraph as cg
    n=inv.max()+1; nc,_l=cg.connected_components(sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(n,n)))
    sz=np.bincount(_l); print(t,'verts',len(P),'soudés',n,'tris',len(T),'aretes',dict(collections.Counter(c.tolist())),'morceaux',nc,sorted(sz)[-6:],{k:v.size for k,v in im.items()})
    glb.ecrire(f'n_{t}.glb',P,N,U,T,im); np.savez(f'n_{t}.npz',P=P,N=N,U=U,T=T)
