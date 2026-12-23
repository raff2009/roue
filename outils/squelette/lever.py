# Relève l'Assaillant (accroupi dans le fichier d'origine) en pose debout, comme les trois autres.
import sys; sys.path.insert(0,'.')
from pose import *
def lever(up=(.28,1,-.05),av=(.5,-.12,-1),dq=.6,bas=0):
    d=np.load('n_assaillant.npz'); w=np.load('w_assaillant.npz'); b={k:np.array(v,float) for k,v in S['assaillant'].items()}; c={k:np.array(v,float) for k,v in S['cuirasser'].items()}
    db=lambda n:b[ENF[n]]-b[n]; dc=lambda n:c[ENF[n]]-c[n]; R={}
    X=np.array([1,0,0.])
    hx=b['hancheD']-b['hancheG']; ex=b['epauleD']-b['epauleG']
    R['bassin']=rep(dc('bassin'),X)@rep(db('bassin'),hx).T
    a=np.radians(bas); R['bassin']=np.array([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]])@R['bassin']
    R['colonne']=rep(dc('colonne'),X)@rep(db('colonne'),U(hx)+U(ex)).T
    R['buste']=rep(dc('buste'),X)@rep(db('buste'),ex).T
    f=U(av); u=U(np.array(up)-f*(np.array(up)@f)); r=np.cross(f,u); R['tete']=np.stack([X,[0,1,0],[0,0,-1.]],1)@np.stack([r,u,f],1).T
    R['cou']=swing(R['tete']@db('cou')*.5+R['buste']@db('cou')*.5,dc('cou'))@R['buste']
    for s in 'GD':
        h=np.cross(db('epaule'+s),db('coude'+s)); g=-np.cross(db('hanche'+s),db('genou'+s))
        for n in('epaule','coude'): R[n+s]=rep(dc(n+s),X)@rep(db(n+s),h).T
        for n in('hanche','genou'): R[n+s]=rep(dc(n+s),X)@rep(db(n+s),g).T
        R['cheville'+s]=swing(R['genou'+s]@db('cheville'+s),dc('cheville'+s))@R['genou'+s]
        R['orteil'+s]=swing(R['cheville'+s]@db('orteil'+s),dc('orteil'+s))@R['cheville'+s]
        R['poignet'+s]=swing(R['coude'+s]@db('poignet'+s),dc('poignet'+s))@R['coude'+s]
        if s=='G':
            R['doigtsG']=swing(R['poignetG']@db('doigtsG'),dc('doigtsG'))@R['poignetG']; R['phalangeG']=R['doigtsG']; R['pouceG']=R['poignetG']
        else:
            for n in('doigts','phalange','pouce'): R[n+s]=R['poignet'+s]
    # longueurs égales à gauche et à droite
    pos={'bassin':np.zeros(3)}; ech={}
    lg=lambda n:np.linalg.norm(db(n))
    off={}
    for n,p in OS[1:]: off[n]=R[p]@(b[n]-b[p])
    for n in('hanche','epaule'):
        m=(off[n+'D']+off[n+'G']*[-1,1,1])/2; off[n+'D']=m; off[n+'G']=m*[-1,1,1]
    for n,e in(('epaule','coude'),('coude','poignet'),('hanche','genou'),('genou','cheville'),('cheville','orteil')):
        m=(lg(n+'D')+lg(n+'G'))/2
        for s in 'GD': ech[n+s]=m/lg(n+s); off[e+s]=off[e+s]*ech[n+s]
    for n,p in OS[1:]: pos[n]=pos[p]+off[n]
    for q,a in BOUT.items(): pos[a]=pos[q]+R[q]@(b[a]-b[q])
    RS={n:R[n]@(np.eye(3)+(ech.get(n,1)-1)*np.outer(U(db(n)),U(db(n)))) for n in R}
    p,_=peau(d['P'],d['N'],w['J'],w['W'],b,pos,RS,0); _,n=peau(d['P'],d['N'],w['J'],w['W'],b,pos,R,dq)
    if dq: p=dq*peau(d['P'],d['N'],w['J'],w['W'],b,pos,R,1)[0]+(1-dq)*p
    y0=p[:,1].min(); H=p[:,1].max()-y0; o=np.array([pos['bassin'][0],y0,0])
    p=(p-o)/H
    import scipy.sparse as sp
    inv=w['inv']; nv=inv.max()+1; V=np.zeros((nv,3)); V[inv]=p; T=inv[d['T']]
    e=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]); A=sp.coo_matrix((np.ones(2*len(e)),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(nv,nv)).tocsr(); A.data[:]=1; dg=np.asarray(A.sum(1)).reshape(-1,1)
    hy=(pos['hancheD'][1]-y0)/H
    def zone(c,r):
        q=np.linalg.norm((V-np.array(c))/np.array(r),axis=1); return np.clip((1-q)*2.2,0,1)[:,None]
    for c,r,k in (((0,hy-.035,-.02),(.085,.10,.11),90),((0,hy-.03,.06),(.10,.085,.09),25)):
        m=zone(c,r)
        for _ in range(k): V=V+m*.6*((A@V)/dg-V)
    p=V[inv]; fn=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); nn=np.zeros((nv,3))
    for k in range(3): np.add.at(nn,T[:,k],fn)
    n=(nn/np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-12))[inv]
    return p,n,{k:((v-o)/H) for k,v in pos.items()},d,w
if __name__=='__main__':
    a=float(sys.argv[1]) if len(sys.argv)>1 else 0; p,n,pos,d,w=lever(dq=float(sys.argv[2]) if len(sys.argv)>2 else .6,bas=a); _,_,_,_,im=glb.lire('n_assaillant.glb'); glb.ecrire('l_assaillant.glb',p,n,d['U'],d['T'],im); print({k:np.round(v,3).tolist() for k,v in pos.items() if k[-1]!='G'})
    np.savez('l_assaillant.npz',P=p,N=n,U=d['U'],T=d['T']); import json; json.dump({k:v.tolist() for k,v in pos.items()},open('l_assaillant.json','w'))
