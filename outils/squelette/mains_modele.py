# La main et le pied très détaillés dont partent les doigts de tous les titans : articulations, plis, ongles.
# Source : corps humain MakeHuman, licence CC0 (domaine public). Main gauche et pied gauche, repère du jeu (+X droite, +Y haut, -Z devant).
import sys,os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../ennemis'))
import numpy as np
from humain import base,deformer,macro,tourner,tetes,squelette
U=lambda v:np.asarray(v,float)/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
DOIGTS=['pouce','index','majeur','annulaire','auriculaire']
def _poids(n,nv): w=np.zeros(nv); l=squelette()[1][n]; w[[a for a,_ in l]]=[b for _,b in l]; return w
def normales(P,F):
    N=np.zeros_like(P)
    for q in F: n=np.cross(P[q[2]]-P[q[0]],P[q[-1]]-P[q[1]]); N[q]+=n
    return U(N)
def _ongle(P,F,vois,A,B,D,R,bord):
    """Les faces de l'ongle : on part du milieu et on s'arrête au petit bourrelet qui l'entoure."""
    m=U(B-A); D=U(D-m*(D@m)); c=np.array([P[q].mean(0) for q in F]); n=np.array([U(np.cross(P[q[2]]-P[q[0]],P[q[3]]-P[q[1]])) for q in F]); ar=np.array([np.linalg.norm(np.cross(P[q[2]]-P[q[0]],P[q[3]]-P[q[1]])) for q in F])
    X=np.cross(D,m); ok=(n@D>.8)&(np.abs((c-A)@X)<.4*R)&((c-A)@m>.55*np.linalg.norm(B-A)); g=int(np.argmax(np.where(ok,ar,0))); S={g}; f=[g]
    while f:
        a=f.pop()
        for b,(i,j) in vois[a]:
            q=F[b]; o=[k for k in q if k not in (i,j)]; h=np.linalg.norm(P[[i,j]].mean(0)-P[o].mean(0))
            if b not in S and len(o)==2 and h>bord*R and n[b]@n[a]>.8 and n[b]@D>.45 and abs((c[b]-A)@X)<.6*R and (c[b]-A)@m>.3*np.linalg.norm(B-A): S.add(b); f.append(b)
    return S
def _zone(P,faces,noms,garde):
    nv=len(P); w=sum(_poids(n,nv) for n in noms); F=[f for f in faces if min(w[i] for i,_ in f)>garde]; ids=sorted({i for f in F for i,_ in f}); m={i:k for k,i in enumerate(ids)}
    return ids,[[m[i] for i,_ in f] for f in F],[[b for _,b in f] for f in F]
def _voisins(F):
    e={}
    for k,q in enumerate(F):
        for i,j in zip(q,q[1:]+q[:1]): e.setdefault((min(i,j),max(i,j)),[]).append(k)
    v=[[] for _ in F]
    for ij,l in e.items():
        for a in l:
            for b in l:
                if a!=b: v[a].append((b,ij))
    return v
def _morceaux(n,groupe,liens):
    par=list(range(n))
    def r(x):
        while par[x]!=x: par[x]=par[par[x]]; x=par[x]
        return x
    for a,b in liens:
        if groupe[a]==groupe[b]: par[r(a)]=r(b)
    ra=[r(i) for i in range(n)]; u={x:k for k,x in enumerate(dict.fromkeys(ra))}; return np.array([u[x] for x in ra])
def charger():
    P=tourner(deformer(macro(muscle=.85,poids=.5))); nv=len(P); faces=base()[2]['body']; t=tetes(P); L='.L'; r={}
    # ---- la main
    noms=[f'finger{d}-{k}{L}' for d in range(1,6) for k in (1,2,3)]; paume=[f'metacarpal{k}{L}' for k in range(1,5)]+['wrist'+L]; bras=['lowerarm02'+L,'lowerarm01'+L]
    ids,F,FU=_zone(P,faces,noms+paume+bras,.95); Q=P[ids]; W=np.stack([sum(_poids(n,nv) for n in paume+bras)[ids]]+[_poids(n,nv)[ids] for n in noms],1); W/=np.maximum(W.sum(1,keepdims=True),1e-9)
    os_=['poignet']+[f'{DOIGTS[d-1]}{k}' for d in range(1,6) for k in (1,2,3)]; J={'poignet':t['wrist'+L][0]}
    for d in range(1,6):
        for k in (1,2,3): J[f'{DOIGTS[d-1]}{k}']=t[f'finger{d}-{k}{L}'][0]
        J[f'{DOIGTS[d-1]}4']=t[f'finger{d}-3{L}'][1]
    # la pulpe dépasse le dernier os : le bout du doigt est le point le plus loin
    for d in DOIGTS:
        a,b=J[d+'3'],J[d+'4']; q=Q[W[:,os_.index(d+'3')]>.5]; J[d+'4']=a+U(b-a)*((q-a)@U(b-a)).max()
    r['main']=_finir(Q,F,FU,W,os_,J,DOIGTS,3)
    # ---- l'avant du pied
    noms=[f'toe1-1{L}',f'toe1-2{L}']+[f'toe{d}-{k}{L}' for d in range(2,6) for k in (1,2,3)]
    jambe=['lowerleg02'+L,'lowerleg01'+L]; ids,F,FU=_zone(P,faces,noms+['foot'+L]+jambe,.95); Q=P[ids]; O=['orteil%d'%d for d in range(1,6)]; W=np.stack([sum(_poids(n,nv) for n in ['foot'+L]+jambe)[ids]]+[sum(_poids(n,nv) for n in noms if n.startswith(f'toe{d}-'))[ids] for d in range(1,6)],1); W/=np.maximum(W.sum(1,keepdims=True),1e-9)
    J={'cheville':t['foot'+L][0]}
    for d in range(1,6): J[f'orteil{d}']=t[f'toe{d}-1{L}'][0]; J[f'der{d}']=t[f'toe{d}-{2 if d==1 else 3}{L}'][0]; J[f'bout{d}']=t[f'toe{d}-{2 if d==1 else 3}{L}'][1]
    r['pied']=_finir(Q,F,FU,W,['cheville']+O,J,O,1)
    return r
def _finir(Q,F,FU,W,os_,J,digits,nk):
    v=_voisins(F); main=nk==3; nf=len(F); label=np.zeros(nf,int); wd=np.stack([W[:,[k for k,o in enumerate(os_) if o.startswith(d) and k>0]].sum(1) for d in digits],1); fd=np.array([wd[q].mean(0) for q in F])
    label=np.where(fd.max(1)>.5,fd.argmax(1)+1,0)
    if main: m=U(np.mean([J[d+'1'] for d in digits[1:]],0)-J['poignet']); a=J['auriculaire1']-J['index1']; a=U(a-m*(a@m)); pa=U(np.cross(a,m))  # +a ferme les doigts, pa sort de la paume (main gauche)
    else: m=np.array([0,0,-1.]); a=np.array([1.,0,0]); pa=np.array([0,-1.,0])
    ong=np.zeros(nf,int); N=normales(Q,F)
    for i,d in enumerate(digits):
        A,B=(J[d+'3'],J[d+'4']) if main else (J[f'der{i+1}'],J[f'bout{i+1}']); s=[k for k in range(nf) if label[k]==i+1 and min(((Q[F[k]]-A)@U(B-A)))>-.1*np.linalg.norm(B-A)]; R=np.linalg.norm((Q[[x for k in s for x in F[k]]]-A)-((Q[[x for k in s for x in F[k]]]-A)@U(B-A))[:,None]*U(B-A),axis=1).max()
        D=-pa
        if main and d=='pouce': # le pouce regarde de côté : son dos est là où les faces sont les plus petites
            c=np.array([U(np.cross(Q[F[k][2]]-Q[F[k][0]],Q[F[k][3]]-Q[F[k][1]])) for k in s]); ar=np.array([np.linalg.norm(np.cross(Q[F[k][2]]-Q[F[k][0]],Q[F[k][3]]-Q[F[k][1]])) for k in s]); D=U(c[np.argsort(ar)[:30]].mean(0))
        ix={k:x for x,k in enumerate(s)}; vs=[[(ix[b],ij) for b,ij in v[k] if b in ix] for k in s]
        for x in _ongle(Q,[F[k] for k in s],vs,A,B,D,R,(.2,.13,.13,.13,.13)[i] if main else (.085,.085,.16,.085,.15)[i]): ong[s[x]]=i+1
    for i in range(len(digits)): # le bord libre de l'ongle, devant : compté en négatif
        for _ in range(2 if (not main and i in (2,4)) else 1):
            s=[k for k in range(nf) if abs(ong[k])==i+1]; A,B=(J[digits[i]+'3'],J[digits[i]+'4']) if main else (J[f'der{i+1}'],J[f'bout{i+1}']); h=lambda k:(Q[F[k]].mean(0)-A)@U(B-A); av=max(h(k) for k in s); D=U(np.mean([np.cross(Q[F[k][2]]-Q[F[k][0]],Q[F[k][3]]-Q[F[k][1]]) for k in s],0))
            for k in s:
                for b,_e in v[k]:
                    if not ong[b] and h(b)>av and U(np.cross(Q[F[b][2]]-Q[F[b][0]],Q[F[b][3]]-Q[F[b][1]]))@D>.35: ong[b]=-(i+1)
    # morceaux de la texture : dos et dessous de chaque doigt, dos et paume, séparés par la couture d'origine quand elle existe
    fn=np.array([U(N[q].mean(0)) for q in F]); cote=np.zeros(nf,int)
    for i in range(len(digits)+1):
        s=np.nonzero(label==i)[0]
        if i and main and digits[i-1]=='pouce': A,B=J['pouce3'],J['pouce4']; D=U(fn[(ong==i)].mean(0))
        else: D=-pa
        cote[s]=fn[s]@D>0
    for _ in range(6): # bords nets : une face isolée suit ses voisines
        cote=np.array([round(np.mean([cote[b] for b,_ in v[k] if label[b]==label[k]]+[cote[k]]*1.01 if 0 else [cote[b] for b,_ in v[k] if label[b]==label[k]]+[cote[k]])+(.01 if cote[k] else -.01)) for k in range(nf)])
    g=label*2+cote; mo=_morceaux(nf,g,[(k,b) for k in range(nf) for b,_ in v[k]])
    for _ in range(4): # les miettes rejoignent le morceau d'à côté
        c=np.bincount(mo)
        for k in range(nf):
            if c[mo[k]]<14:
                w=[mo[b] for b,_ in v[k] if c[mo[b]]>=14]
                if w: mo[k]=max(set(w),key=w.count)
    u,mo=np.unique(mo,return_inverse=True)
    return dict(P=Q,F=F,W=W,os=os_,J=J,digits=digits,doigt=label,ongle=ong,morceau=mo,N=N,a=a,m=m,pa=pa)
def ombre(P,T,N,n=72,loin=.12):
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    b=BVHTree.FromPolygons([tuple(p) for p in P],[tuple(map(int,t)) for t in T]); g=np.random.default_rng(1).normal(size=(n,3)); g/=np.linalg.norm(g,axis=1,keepdims=True); r=np.zeros(len(P))
    for i in range(len(P)):
        d=g*np.sign(g@N[i])[:,None]; o=Vector(P[i]+N[i]*.0012); k=0.; tot=0.
        for v in d:
            w=float(v@N[i]); tot+=w; x=b.ray_cast(o,Vector(v),loin)
            if x[0] is not None: k+=w*(1-x[3]/loin)
        r[i]=1-k/tot
    return r
def deplier(z):
    """Coordonnées de texture de chaque morceau, sans étirement, à l'échelle du modèle."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new('m'); me.from_pydata(z['P'].tolist(),[],[list(map(int,q)) for q in z['F']]); me.update(); o=bpy.data.objects.new('o',me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True)
    e={}
    for f in me.polygons:
        for k in f.edge_keys: e.setdefault(k,[]).append(z['morceau'][f.index])
    for a in me.edges: a.use_seam=len(set(e[tuple(sorted(a.vertices))]))>1
    me.uv_layers.new(name='u'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.unwrap(method='ANGLE_BASED',margin=.01); bpy.ops.object.mode_set(mode='OBJECT')
    u=np.empty(len(me.loops)*2); me.uv_layers[0].data.foreach_get('uv',u); u=u.reshape(-1,2); r=[]; s=0
    for q in z['F']: r.append(u[s:s+len(q)]); s+=len(q)
    r=np.array(r); P=z['P'][np.array(z['F'])]; plein=lambda q:np.concatenate([q,np.zeros(q.shape[:2]+(1,))],-1) if q.shape[-1]==2 else q; aire=lambda q:.5*np.linalg.norm(np.cross(plein(q)[:,2]-plein(q)[:,0],plein(q)[:,3]-plein(q)[:,1]),axis=1)
    for k in np.unique(z['morceau']):
        s=z['morceau']==k; e=np.sqrt(aire(P[s]).sum()/aire(r[s]).sum()); x=r[s]*e; r[s]=x-x.reshape(-1,2).min(0)
    z['uv']=r; return z
def alleger(z,part):
    """Moins de triangles là où c'est plat ; les ongles, leur bourrelet et les coutures de texture ne bougent pas."""
    import bpy
    F=z['F']; P=z['P']; cl=np.stack([z['doigt'],z['ongle'],z['morceau'],z['rebord'].astype(int)],1); gr,lab=np.unique(cl,axis=0,return_inverse=True); lab=lab.reshape(-1)
    bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new('m'); me.from_pydata(P.tolist(),[],[list(map(int,q)) for q in F]); me.update(); o=bpy.data.objects.new('o',me); bpy.context.scene.collection.objects.link(o)
    me.polygons.foreach_set('material_index',lab.astype('i')); [me.materials.append(None) for _ in range(len(gr))]; me.polygons.foreach_set('material_index',lab.astype('i')); u=me.uv_layers.new(name='u'); u.data.foreach_set('uv',np.concatenate([np.asarray(x) for x in z['uv']]).astype('f').ravel())
    g=np.zeros(len(P)); e={}
    for k,q in enumerate(F):
        if z['ongle'][k] or z['rebord'][k]: g[q]=1
        for i,j in zip(q,q[1:]+q[:1]): e.setdefault((min(i,j),max(i,j)),set()).add(z['morceau'][k])
    for (i,j),s in e.items():
        if len(s)>1: g[[i,j]]=np.maximum(g[[i,j]],.8)
    vg=o.vertex_groups.new(name='p'); [vg.add([i],float(1-x),'REPLACE') for i,x in enumerate(g)]
    o.modifiers.new('t','TRIANGULATE'); d=o.modifiers.new('d','DECIMATE'); d.ratio=part; d.vertex_group='p'; d.vertex_group_factor=1.5; d.use_collapse_triangulate=True
    m=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); Q=np.empty(len(m.vertices)*3); m.vertices.foreach_get('co',Q); Q=Q.reshape(-1,3); T=np.empty(len(m.loops),int); m.loops.foreach_get('vertex_index',T); uv=np.empty(len(m.loops)*2); m.uv_layers[0].data.foreach_get('uv',uv); mi=np.empty(len(m.polygons),'i'); m.polygons.foreach_get('material_index',mi)
    from scipy.spatial import cKDTree
    dd,ii=cKDTree(P).query(Q,k=4); w=1/(dd+1e-6)**2; w/=w.sum(1,keepdims=True); mel=lambda A:np.einsum('ij,ij...->i...',w,A[ii]); r=dict(z); r.update(P=Q,F=T.reshape(-1,3).tolist(),uv=uv.reshape(-1,3,2),W=mel(z['W']),N=U(mel(z['N'])),cav=mel(z['cav']),doigt=gr[mi,0],ongle=gr[mi,1],morceau=gr[mi,2],rebord=gr[mi,3].astype(float)); return r
if __name__=='__main__':
    r=charger()
    for z in r.values(): deplier(z)
    for k,z in r.items(): print([np.ptp(z['uv'][z['morceau']==i].reshape(-1,2),0).round(2).tolist() for i in range(z['morceau'].max()+1)]); print(k,len(z['P']),len(z['F']),'morceaux',np.bincount(z['morceau']).tolist(),'ongles',np.unique(z['ongle'],return_counts=True))
