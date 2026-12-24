# Les « couches » des titans jouables : os du squelette et armes blanches (formes sans texture), peaux de muscles,
# armure fissurée puis brisée. Tout est original, sculpté ici par le calcul.
# Usage : PYTHONPATH=<bpy> python3 couches.py dossier_titans dossier_apercus [formes|peaux]
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image,ImageFilter
from livrer import b64,forme,image,TITANS
from scipy.ndimage import gaussian_filter,distance_transform_edt

# ---------------------------------------------------------------- Formes : champs de distance, puis marching cubes
def lisse(a,b,k):
    h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def boule(p,c,r): return np.linalg.norm((p-np.array(c))/np.array(r),axis=-1)*min(r)-min(r) if hasattr(r,'__len__') else np.linalg.norm(p-np.array(c),axis=-1)-r
def tige(p,a,b,ra,rb=None):
    a,b=np.array(a,float),np.array(b,float); rb=ra if rb is None else rb; ab=b-a; h=np.clip(((p-a)@ab)/(ab@ab),0,1); return np.linalg.norm(p-a-h[...,None]*ab,axis=-1)-(ra+(rb-ra)*h)
def boite(p,c,d,r=0):
    q=np.abs(p-np.array(c))-(np.array(d)-r); return np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-r
def chemin(p,pts,r,k=.01):
    d=None
    for i in range(len(pts)-1):
        t=tige(p,pts[i],pts[i+1],r if not hasattr(r,'__len__') else r[i],r if not hasattr(r,'__len__') else r[i+1]); d=t if d is None else lisse(d,t,k)
    return d
def os_long(p): # tête en haut (0), condyles en bas (-1)
    d=tige(p,(0,-.06,0),(0,-.93,0),.045,.04); d=lisse(d,boule(p,(.03,-.04,0),.075),.05); d=lisse(d,boule(p,(-.05,-.08,.01),.05),.05)
    for s in (-1,1): d=lisse(d,boule(p,(s*.04,-.95,.01),.055),.05)
    return d
def os_double(p):
    d=np.minimum(chemin(p,[(-.03,-.02,0),(-.045,-.5,.01),(-.03,-.97,0)],[.042,.03,.04]),chemin(p,[(.05,-.05,0),(.065,-.5,0),(.045,-.96,0)],[.032,.022,.034])); return lisse(d,boule(p,(0,-.01,0),(.07,.045,.05)),.03)
def crane(p): # hauteur 1, menton en bas, face vers -z
    d=boule(p,(0,.64,.08),(.31,.34,.42)); d=lisse(d,boite(p,(0,.3,-.18),(.2,.16,.2),.08),.1); d=lisse(d,boite(p,(0,.1,-.2),(.16,.09,.17),.07),.05)
    for s in (-1,1):
        d=np.maximum(d,-boule(p,(s*.145,.46,-.38),(.105,.095,.16))); d=lisse(d,tige(p,(s*.27,.38,-.18),(s*.3,.4,.08),.035),.03) # orbites, pommettes
        d=lisse(d,tige(p,(s*.2,.13,-.06),(s*.27,.33,.06),.05),.04)
    d=np.maximum(d,-boule(p,(0,.32,-.42),(.05,.08,.12))) # nez
    d=np.maximum(d,-boite(p,(0,.185,-.36),(.17,.008,.12))) # bouche
    for i in range(-3,4): d=np.maximum(d,-boite(p,(i*.042,.19,-.38),(.005,.055,.05)))
    return d
def cage(p): # de la taille (0) à la base du cou (1)
    d=None
    for i in range(11): # vertèbres
        y=i/10; z=.16-.1*np.sin(y*3.1)*.6
        v=lisse(boite(p,(0,y,z),(.05,.034,.045),.02),tige(p,(0,y,z+.02),(0,y-.03,z+.1),.018),.02); d=v if d is None else np.minimum(d,v)
    for i in range(9): # côtes
        y=.3+i*.072; l=.24+.1*np.sin(min(1,(i+2)/7)*np.pi*.62); l=l*(1 if i<7 else .86-.12*(i-7)); prof=.2+.02*(8-i)
        for s in (-1,1):
            pts=[(s*l*np.sin(a),y+.02-.085*(1-np.cos(a))*.9-(.05 if i<2 else 0)*a/3,.1-(-np.cos(a)*.5+.5)*prof*1.35+.02) for a in np.linspace(.12,2.75 if i>1 else 2.1,9)]; d=np.minimum(d,chemin(p,pts,.0165))
    d=np.minimum(d,boite(p,(0,.62,-.2),(.035,.2,.014),.012)) # sternum
    for s in (-1,1):
        d=np.minimum(d,chemin(p,[(s*.02,.86,-.18),(s*.2,.93,-.12),(s*.4,.92,.04)],.02)) # clavicules
        o=np.maximum(boite(p,(s*.24,.72,.2),(.1,.16,.011),.01),(np.abs(p[...,0])-.1-(p[...,1]-.55)*.62)*.8); d=np.minimum(d,lisse(o,tige(p,(s*.14,.84,.21),(s*.4,.9,.08),.02),.02))
    return d
def bassin(p):
    d=boite(p,(0,.02,.12),(.09,.16,.05),.04)
    for s in (-1,1):
        a=boule(p,(s*.25,.08,.03),(.2,.19,.12)); a=np.maximum(a,-boule(p,(s*.2,.15,-.07),(.18,.18,.13))); a=lisse(a,boule(p,(s*.3,-.12,0),.085),.06); a=lisse(a,chemin(p,[(s*.3,-.12,0),(s*.2,-.3,.04),(s*.08,-.2,-.06)],.035),.03); d=lisse(d,a,.05)
    return d
def main(p): # paume puis doigts vers le bas
    d=None
    for i,x in enumerate((-.15,-.05,.05,.15)):
        l=[.9,1,.95,.8][i]; a=chemin(p,[(x*.5,-.02,0),(x,-.45*l,0)],.028); a=np.minimum(a,chemin(p,[(x,-.5*l,0),(x*1.1,-.72*l,-.03)],.026)); a=np.minimum(a,chemin(p,[(x*1.1,-.75*l,-.03),(x*1.15,-.99*l,-.09)],.022)); d=a if d is None else np.minimum(d,a)
    d=np.minimum(d,chemin(p,[(-.06,-.06,0),(-.24,-.3,-.06),(-.3,-.52,-.12)],.03)); return lisse(d,boite(p,(0,-.03,0),(.1,.05,.05),.03),.04)
def pied(p): # cheville en haut, orteils vers -z
    d=lisse(boule(p,(0,-.2,.16),(.11,.12,.17)),boite(p,(0,-.12,0),(.1,.1,.1),.05),.06)
    for i in range(5):
        x=(i-2)*.075; a=np.minimum(chemin(p,[(x*.6,-.14,-.08),(x,-.24,-.42)],.036),chemin(p,[(x,-.25,-.47),(x*1.1,-.29,-.68+abs(i-1)*.04)],.03)); d=np.minimum(d,a)
    return d
def epee(p): # manche en (0,0,0), lame vers +y ; longueur totale 1
    y=p[...,1]; u=np.clip((y-.16)/.8,0,1); large=.05*(1-u**3*.15)*np.where(y>.86,np.clip((1.0-y)/.14,0,1)**.8,1); x,z=np.abs(p[...,0]),np.abs(p[...,2]); e=.016*np.clip(1-x/np.maximum(large,1e-4),0,1)+.0015
    lame=np.maximum(np.maximum(x-large,(z-e)*.9),np.maximum(.14-y,y-1)); garde=np.minimum(chemin(p,[(-.12,.17,0),(-.05,.145,0),(.05,.145,0),(.12,.17,0)],[.012,.02,.02,.012]),boule(p,(0,.15,0),(.032,.03,.028)))
    return np.minimum(np.minimum(lame,garde),np.minimum(tige(p,(0,-.13,0),(0,.14,0),.0145),boule(p,(0,-.145,0),(.024,.022,.024))))
def masse(): # grand marteau, en blocs à facettes : prise en (0,0,0), tête en haut
    P,T=[],[]
    def facettes(faces): # une face = des points dans l'ordre ; légèrement rentrée pour garder une arête vive
        for f in faces:
            f=np.array(f,float); c=f.mean(0); f=f+(c-f)*.004; b=len(P); P.extend(f.tolist()); T.extend([b,b+q,b+q+1] for q in range(1,len(f)-1))
    def prisme(sec,a,b,axe,ha=1,hb=1): # section (x,y) le long d'un axe, plus étroite à un bout si besoin
        m={'y':lambda x,y,t:(x,t,y),'z':lambda x,y,t:(x,y,t)}[axe]; A=[m(x*ha,y*ha,a) for x,y in sec]; B=[m(x*hb,y*hb,b) for x,y in sec]; n=len(sec); facettes([A,B[::-1]]+[[A[q],B[q],B[(q+1)%n],A[(q+1)%n]] for q in range(n)])
    rond=lambda r,n:[(r*np.cos(2*np.pi*q/n),r*np.sin(2*np.pi*q/n)) for q in range(n)]; oct_=lambda r,c,y=0:[(x,y+z) for x,z in ((r,c),(c,r),(-c,r),(-r,c),(-r,-c),(-c,-r),(c,-r),(r,-c))]
    prisme(rond(.018,10),-.3,.64,'y'); prisme(rond(.03,8),-.33,-.29,'y',.7,1); [prisme(oct_(.026,.014),y,y+.02,'y') for y in (-.24,.04,.2,.36,.52)]
    prisme(oct_(.055,.03),.58,.66,'y',.6,1); H=.76; c=lambda r,k:[(x,y+H) for x,y in oct_(r,k)]
    def bloc(r,k,a,b,r2=None): # le bloc le long de z, centré sur la tête
        S=oct_(r,k); q=(r2 or r)/r; A=[(x,y+H,a) for x,y in S]; B=[(x*q,y*q+H,b) for x,y in S]; n=8; facettes([A,B[::-1]]+[[A[i],B[i],B[(i+1)%n],A[(i+1)%n]] for i in range(n)])
    bloc(.1,.06,-.13,.13)
    for s in (-1,1):
        bloc(.1,.06,s*.13,s*.16,.14); bloc(.14,.085,s*.16,s*.225); bloc(.14,.085,s*.225,s*.24,.125)
        for i in range(-1,2):
            for j in range(-1,2):
                x,y,z,e=i*.062,H+j*.062,s*.24,.028; o=(x,y,z+s*.04); q=[(x-e,y-e,z),(x+e,y-e,z),(x+e,y+e,z),(x-e,y+e,z)]; facettes([[q[a],q[(a+1)%4],o] for a in range(4)])
    prisme(oct_(.05,.03),.86,.9,'y',1,.6); P=np.array(P); T=np.array(T)
    n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); return P,T
FORMES={'os_long':(os_long,(-.2,-1.1,-.2),(.2,.1,.2),70,700),'os_double':(os_double,(-.16,-1.08,-.12),(.16,.08,.12),80,700),'os_crane':(crane,(-.45,-.05,-.55),(.45,1.08,.6),70,2600),'os_cage':(cage,(-.5,-.12,-.45),(.5,1.06,.4),110,6500),
 'os_bassin':(bassin,(-.6,-.45,-.25),(.6,.4,.3),70,1500),'os_main':(main,(-.42,-1.1,-.25),(.32,.1,.15),80,1500),'os_pied':(pied,(-.3,-.42,-.8),(.3,.05,.42),70,1300),'arme_epee':(epee,(-.16,-.2,-.05),(.16,1.02,.05),300,1500),'arme_marteau':None}
def croc(): # une dent pointue, légèrement courbée : racine en (0,0,0), pointe en bas (-1)
    R=[];N=9;K=6
    for k in range(K):
        u=k/K; r=.24*(1-u**1.4); R.append([(r*np.cos(a),-u,r*.85*np.sin(a)+.16*u*u) for a in np.arange(N)/N*2*np.pi])
    P=[p for c in R for p in c]+[(0,-1,.16),(0,.04,0)];T=[]
    for k in range(K-1):
        for i in range(N): a,b,c,d=k*N+i,k*N+(i+1)%N,(k+1)*N+i,(k+1)*N+(i+1)%N; T+=[(a,b,c),(b,d,c)]
    for i in range(N): T+=[((K-1)*N+i,(K-1)*N+(i+1)%N,K*N),((i+1)%N,i,K*N+1)]
    P=np.array(P,float);T=np.array(T);c=P[T].mean(1);n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]])
    if (n*(c-np.array([0,-.4,.03]))).sum()<0: T=T[:,::-1]
    return P,T
def sculpter(n):
    if n=='arme_marteau': return n,*masse()
    if n=='croc': return n,*croc()
    import bpy
    f,lo,hi,res,cible=FORMES[n]; lo,hi=np.array(lo),np.array(hi); pas=(hi-lo).max()/res if n!='arme_epee' else None
    nb=np.maximum(8,np.ceil((hi-lo)/pas).astype(int)) if pas else np.array([128,250,40]); ax=[np.linspace(lo[i],hi[i],nb[i]) for i in range(3)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1)
    D=np.concatenate([f(G[i:i+8]) for i in range(0,len(G),8)]); P,T=cubes(D,ax)
    bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new(n); me.from_pydata(P.tolist(),[],T.tolist()); ob=bpy.data.objects.new(n,me); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob
    if not n.startswith('arme'): m=ob.modifiers.new('s','SMOOTH'); m.iterations=2
    m=ob.modifiers.new('d','DECIMATE'); m.ratio=min(1,cible/len(T)); dg=bpy.context.evaluated_depsgraph_get(); e=ob.evaluated_get(dg).to_mesh(); e.calc_loop_triangles()
    P=np.array([v.co[:] for v in e.vertices]); T=np.array([t.vertices[:] for t in e.loop_triangles]); return n,P,T
def cubes(D,ax): # tétraèdres : simple, sans trou
    A=np.array([[0,5,1,6],[0,1,2,6],[0,2,3,6],[0,3,7,6],[0,7,4,6],[0,4,5,6]]); C=np.array([[0,0,0],[1,0,0],[1,1,0],[0,1,0],[0,0,1],[1,0,1],[1,1,1],[0,1,1]])
    nx,ny,nz=D.shape; idx=np.arange(nx*ny*nz).reshape(D.shape); d=D.reshape(-1); neg=D<0
    occ=neg[:-1,:-1,:-1]*0; tot=sum(neg[c[0]:nx-1+c[0],c[1]:ny-1+c[1],c[2]:nz-1+c[2]].astype(int) for c in C); I=np.argwhere((tot>0)&(tot<8)); V=np.stack([idx[I[:,0]+c[0],I[:,1]+c[1],I[:,2]+c[2]] for c in C],1)
    pos=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3); cles=[]; 
    for t in A:
        v=V[:,t]; s=d[v]<0; k=s.sum(1)
        for n in (1,3):
            q=np.where(k==n)[0]; w=v[q]; seul=(s[q] if n==1 else ~s[q]).argmax(1); au=np.array([[1,2,3],[0,3,2],[0,1,3],[0,2,1]])[seul]; a=w[np.arange(len(q)),seul]; tri=np.stack([np.stack([a,w[np.arange(len(q)),au[:,j]]],1) for j in range(3)],1); cles.append(tri if n==1 else tri[:,::-1])
        q=np.where(k==2)[0]; w=v[q]; o=np.argsort(~s[q],axis=1,kind='stable'); a,b,c,e=[w[np.arange(len(q)),o[:,j]] for j in range(4)]; E=lambda x,y:np.stack([x,y],1)
        cles+= [np.stack([E(a,c),E(a,e),E(b,e)],1),np.stack([E(a,c),E(b,e),E(b,c)],1)]
    K=np.concatenate(cles); K=np.sort(K,2); u,inv=np.unique(K.reshape(-1,2),axis=0,return_inverse=True); T=inv.reshape(-1,3); a,b=u[:,0],u[:,1]; h=d[a]/(d[a]-d[b]); P=pos[a]+(pos[b]-pos[a])*h[:,None]
    T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]
    # sens des faces : vers l'extérieur (le champ monte)
    g=np.stack(np.gradient(D,*ax),-1).reshape(-1,3); n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); gv=g[a]; inv2=(n*gv[T[:,0]]).sum(1)<0; T[inv2]=T[inv2][:,::-1]; return P,T

# ---------------------------------------------------------------- Peaux : image des positions, puis peinture
def carte(P,T,uv,extra,cote):
    pos=np.zeros((cote,cote,3)); ex=np.zeros((cote,cote),int)-1
    Q=uv*cote
    for k in range(len(T)):
        q=Q[k]; x0,y0=np.floor(q.min(0)).astype(int); x1,y1=np.ceil(q.max(0)).astype(int); x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,cote-1),min(y1,cote-1)
        if x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); a,b,c=q; de=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(de)<1e-9: continue
        l0=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/de; l1=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/de; l2=1-l0-l1; m=(l0>-.02)&(l1>-.02)&(l2>-.02)
        if not m.any(): continue
        t=T[k]; p=l0[...,None]*P[t[0]]+l1[...,None]*P[t[1]]+l2[...,None]*P[t[2]]; pos[y0:y1+1,x0:x1+1][m]=p[m]; ex[y0:y1+1,x0:x1+1][m]=extra[t[np.argmax(np.stack([l0,l1,l2]),0)]][m]
    return pos,ex
def bruit(p,g=0):
    r=np.random.RandomState(g); d=np.zeros(p.shape[:-1])
    for f,a in ((9,.5),(21,.3),(47,.2)):
        G=r.rand(33,33,33); q=(p*f)%32; i=np.floor(q).astype(int); u=q-i; u=u*u*(3-2*u); s=0
        for dx in (0,1):
            for dy in (0,1):
                for dz in (0,1): s=s+G[i[...,0]+dx,i[...,1]+dy,i[...,2]+dz]*(u[...,0] if dx else 1-u[...,0])*(u[...,1] if dy else 1-u[...,1])*(u[...,2] if dz else 1-u[...,2])
        d+=a*s
    return d
def voronoi(p,n,g):
    from scipy.spatial import cKDTree
    m=p.reshape(-1,3); v=np.random.RandomState(g); s=m[v.choice(len(m),n,replace=False)]; d,i=cKDTree(s).query(m,k=2); return (d[:,1]-d[:,0]).reshape(p.shape[:-1]),i[:,0].reshape(p.shape[:-1])
GRANDES=('peau_cuirasse_fissure','peau_cuirasse_brise','peau_assaillant_rage') # portées longtemps : aussi nettes que la peau d'origine
def peaux(d,n,cote,vues):
    from titans import OS,FINS,NOMS
    z=np.load(f'{d}/{n}.npz'); j=json.load(open(f'{d}/{n}.json')); P,T,uv=z['P'],z['T'],z['uv']; dom=z['J'][:,0]; rep={**j['repos'],**j['fins']}; par=dict(OS+FINS)
    pos,ex=carte(P,T,uv,dom,cote); plein=ex>=0; base=np.asarray(Image.open(f'{d}/{n}_couleur.png').convert('RGB').resize((cote,cote),Image.LANCZOS)).astype(float)/255
    enfants={}
    for k,p in OS: enfants.setdefault(p,[]).append(k)
    axe=np.zeros((len(NOMS),3)); axe[:,1]=-1; org=np.zeros((len(NOMS),3)); long=np.ones(len(NOMS))*.1
    for i,k in enumerate(NOMS):
        org[i]=rep[k]; e=[x for x in enfants.get(k,[]) if x[:-1] not in('pouce','epaule','hanche')]
        if e: v=np.array(rep[e[0]])-org[i]; l=np.linalg.norm(v); axe[i],long[i]=v/max(l,1e-6),max(l,1e-3)
    e=np.where(plein,ex,0); rel=pos-org[e]; a=axe[e]; h=(rel*a).sum(-1); r=rel-h[...,None]*a; t=np.cross(a,[0,0,1.]); t/=np.maximum(np.linalg.norm(t,axis=-1,keepdims=True),1e-6); s=np.cross(a,t); ang=np.arctan2((r*t).sum(-1),(r*s).sum(-1)); u=np.clip(h/long[e],0,1)
    b=bruit(pos,1); fibre=.5+.5*np.sin(ang*26+b*13+u*2.2*np.sin(ang*2)); gros=.5+.5*np.sin(ang*4+b*5+1.2*np.sin(u*3.1)); lum=base@[.3,.6,.1]; flou=gaussian_filter(lum,cote/48); relief=np.clip(.5+(lum-flou)*2.6,0,1)
    muscle=np.array([.30,.035,.03])+(np.array([.70,.15,.11])-np.array([.30,.035,.03]))*(np.clip(.2+.45*fibre*.6+.5*gros*relief+.22*b,0,1))[...,None]
    tendon=np.clip((np.abs(u-.5)-.4)/.1,0,1)*np.clip(b*1.9-.55,0,1); muscle=muscle*(1-tendon[...,None])+np.array([.86,.74,.62])*tendon[...,None]
    def finir(im,nom):
        if (nom in GRANDES)!=(cote>512): return 0
        im=np.where(plein[...,None],im,0); i=distance_transform_edt(~plein,return_distances=False,return_indices=True); im=im[i[0],i[1]]; I=Image.fromarray((np.clip(im,0,1)*255).astype('u1')); I.save(f'{vues}/{nom}.png'); return b64(f'{nom}_image',image(I,cote))
    garde=np.isin(ex,[i for i,k in enumerate(NOMS) if k[:4]=='oeil']); muscle=np.where(garde[...,None],base,muscle); out=[finir(muscle,f'peau_{n}_muscle')]
    if n=='cuirasse':
        rouge=(base[...,0]-base[...,1])>.18; v1,_=voronoi(pos+.012*bruit(pos,5)[...,None],420,2); v2,ce=voronoi(pos+.01*bruit(pos,6)[...,None],150,3)
        f=np.clip(1-v1/.0032,0,1)*(bruit(pos,8)>.42); creux=np.array([.10,.045,.03]); fis=base*(1-.92*f[...,None])+creux*.92*f[...,None]; bord=np.clip(1-v1/.009,0,1)*(f<=0); fis=fis+.10*bord[...,None]*~rouge[...,None]; out.append(finir(fis,'peau_cuirasse_fissure'))
        tombe=np.random.RandomState(4).rand(150)[ce]<.62; lis=np.clip(v2/.004,0,1); q=tombe&~rouge; im=np.where(q[...,None],muscle*(.45+.55*np.clip(v2/.014,0,1))[...,None],fis); arete=np.clip(1-v2/.0045,0,1)[...,None]*~rouge[...,None]; im=im*(1-.8*arete)+creux*.8*arete; out.append(finir(im,'peau_cuirasse_brise'))
    if n=='assaillant': # rage : des marques rouges qui suivent les muscles, et la même image en lumière
        from titans import OS as _o; cat=np.array([k.rstrip('GD') for k in NOMS]+['x'],dtype=object)[np.where(plein,ex,-1)]
        w=bruit(pos*.55,11); w2=bruit(pos*.8,12); zone=np.zeros(pos.shape[:2]); nb=np.zeros(pos.shape[:2])
        for k,z_,m in (('epaule',1,4),('coude',1,4),('poignet',.8,4),('doigts',.7,4),('hanche',.9,4),('genou',.9,4),('cheville',.6,3),('buste',1,5),('colonne',1,5),('bassin',.35,5),('cou',1,5),('clavicule',1,5)): q=cat==k; zone[q]=z_; nb[q]=m
        tronc=np.isin(cat,['buste','colonne','bassin','clavicule','cou']); hh=pos[...,1]
        ph=np.where(tronc,np.abs(pos[...,0])*42+hh*26+w*9,ang*nb+w*11+u*2.4); l=np.abs(np.sin(ph)); fin=.13+.10*w2; trait=np.clip(1-l/np.maximum(fin,.02),0,1)*np.clip((w2-.40)*9,0,1)*zone
        # le visage : deux traits qui descendent des yeux, comme des larmes de braise
        o=np.array([rep['oeilG'],rep['oeilD']]); tete=(cat=='tete')|(cat=='machoire')|(cat=='paupieres')|(cat=='sourcils')
        for q in o:
            for dx,la,lo in ((0,.0042,.062),(.012,.0030,.045),(-.010,.0026,.034)):
                s_=np.sign(q[0]); y=(q[1]-.006)-hh; x=np.abs(pos[...,0]-(q[0]+s_*(dx+y*.16+.0025*np.sin(y*190)))); v=np.clip(1-x/(la*np.clip(1.15-y/lo,0,1)+1e-6),0,1)*(y>0)*(y<lo)*(pos[...,2]<rep['tete'][2])*tete; trait=np.maximum(trait,v)
        trait=np.clip(trait*1.5,0,1); halo=np.clip(gaussian_filter(trait,cote/200)*1.6,0,1); coeur=trait**2
        im=base*(1-.55*halo[...,None])+np.array([.42,.02,.01])*.55*halo[...,None]; im=im*(1-trait[...,None])+(np.array([.92,.06,.03])*(1-coeur[...,None])+np.array([1,.42,.22])*coeur[...,None])*trait[...,None]
        out.append(finir(im,'peau_assaillant_rage')); g=np.clip(trait+.35*halo,0,1)[...,None]*np.ones(3); out.append(finir(g,'peau_assaillant_lueur'))
    return n,out
if __name__=='__main__':
    d,vues=sys.argv[1],sys.argv[2]; quoi=sys.argv[3] if len(sys.argv)>3 else 'tout'; import concurrent.futures as cf
    with cf.ProcessPoolExecutor(4) as ex_:
        if quoi!='peaux':
            for n,P,T in ex_.map(sculpter,FORMES):
                np.savez(f'{vues}/{n}.npz',P=P,T=T); o,nv,nt=forme(P,T,np.zeros((len(T),3,2))); print(n,nv,nt,b64(f'objet_{n}_forme',o),'Ko')
        if quoi!='formes':
            for r in ex_.map(peaux,[d]*8,TITANS+['cuirasse','assaillant'],[512]*6+[1024]*2,[vues]*8): print(*r)
