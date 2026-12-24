# Peint la peau, les yeux, les dents, les cheveux et le tissu. Tout est calculé, aucune photo.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from scipy.ndimage import gaussian_filter,map_coordinates,distance_transform_edt
from PIL import Image
from humain import *
# Place de chaque partie dans la peinture de la tête (u0, u1, v0, v1)
YEUX=(.77,.985,.77,.985); DENTS=(.55,.98,.60,.68); LANGUE=(.76,.96,.695,.755); MECHES=(.545,.985,.03,.54)
def uv_tete(u):
    u=np.asarray(u,float).copy(); m=u.mean(0)
    if m[0]<.2 and m[1]>.5: return (u-[.01,.545])*1.4+[.54,.84]          # oreilles
    if m[1]>.9 and m[0]<.5: return (u-[.32 if m[0]<.39 else .40,.93])*1.+[.488,.40 if m[0]<.39 else .30]   # deux petits bouts du cou
    if m[1]<.145 and m[0]>.7: return (u-[.755,.02])*1.+[.545,.70]          # intérieur de la bouche
    return (u-[.638,.145])*1.42+[.005,.01]
def uv_oeil(q,c,iris,_):
    d=q-c; d=d/np.maximum(np.linalg.norm(d,axis=1,keepdims=True),1e-9); a=np.arccos(np.clip(-d[:,2],-1,1)); r=a/(np.pi/2)*(.36/iris); t=np.arctan2(d[:,1],-d[:,0]); r=np.clip(r,0,1.35)/1.36; u0,u1,v0,v1=YEUX
    return np.stack([(u0+u1)/2+(u1-u0)/2*r*np.cos(t),(v0+v1)/2+(v1-v0)/2*r*np.sin(t)],1)
def uv_dents(q,_a,_b,gr):
    a=np.arctan2(q[:,0]-q[:,0].mean(),-(q[:,2]-q[:,2].max()-.002)); x=(a-a.min())/(a.max()-a.min()); y=(q[:,1]-q[:,1].min())/(q[:,1].max()-q[:,1].min()); u0,u1,v0,v1=DENTS; m=(v0+v1)/2
    return np.stack([u0+(u1-u0)*(.02+.96*x),(m+(v1-m)*(.05+.9*y)) if 'upper' in gr else (v0+(m-v0)*(.05+.9*y))],1)
def uv_langue(q,_a,_b,_c):
    u0,u1,v0,v1=LANGUE; n=lambda x:(x-x.min())/(x.max()-x.min()); return np.stack([u0+(u1-u0)*n(q[:,0]),v0+(v1-v0)*n(q[:,2])],1)
h=np.random.default_rng(3); BR=[gaussian_filter(h.normal(size=(64,64,64)),1.,mode='wrap') for _ in range(4)]; BR=[b/b.std() for b in BR]
def bruit(P,f,k=0): return map_coordinates(BR[k],((P*f+[3.1*k,7.7,1.3])%1*64).T,order=1,mode='grid-wrap')
def fbm(P,f,k=0,o=3): return sum(bruit(P,f*2**i,(k+i)%4)*.55**i for i in range(o))/1.4
sm=lambda t:(lambda t:t*t*(3-2*t))(np.clip(t,0,1))
def rasteriser(T,UV,vals,cote):
    """Remplit chaque pixel avec les valeurs des sommets. UV par coin."""
    img=np.zeros((cote,cote,vals.shape[1]),'f'); pris=np.zeros((cote,cote),bool); p=UV*[cote,-cote]+[0,cote]-.5
    for t,q in zip(T,p):
        x0,y0=np.floor(q.min(0)).astype(int)-1; x1,y1=np.ceil(q.max(0)).astype(int)+1; x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,cote-1),min(y1,cote-1)
        if x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1)); a,b,c=q; d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d)<1e-9: continue
        l1=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d; l2=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d; l0=1-l1-l2; m=(l0>-.02)&(l1>-.02)&(l2>-.02)
        if m.any(): img[Y[m],X[m]]=l0[m,None]*vals[t[0]]+l1[m,None]*vals[t[1]]+l2[m,None]*vals[t[2]]; pris[Y[m],X[m]]=True
    return img,pris
def etaler(a,pris): i=distance_transform_edt(~pris,return_distances=False,return_indices=True); return a[i[0],i[1]]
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
def melange(a,b,k): return a+(np.asarray(b,float)-a)*np.clip(k,0,1)[:,None]
def peau(P,N,ao,cav,J,uv0):
    """Couleur, hauteur (relief) et brillance de la peau en chaque point. P : corps de taille 1. uv0 : coordonnées d'origine."""
    n=len(P); c=np.tile([232.,190.,162.],(n,1)); g=lambda p,r:np.exp(-((P-p)**2).sum(1)/(2*r*r))
    c*=(1+.045*fbm(P,2.2,0))[:,None]; rouge=.10+.10*np.clip(fbm(P,5,1),-1,2)
    for k,r,f in (('genou',.026,.6),('coude',.018,.55),('epaule',.030,.28),('doigts',.014,.55),('phalange',.010,.6),('cheville',.020,.35),('orteil',.018,.5),('poignet',.014,.22)):
        for s in 'GD': rouge+=f*g(J[k+s],r)
    t=J['tete']; ye=(J['oeilG']+J['oeilD'])/2; nez=ye+[0,-.022,-.016]
    rouge+=.75*g(nez,.0085)+.45*(g(ye+[.024,-.022,-.004],.011)+g(ye+[-.024,-.022,-.004],.011))+.35*np.exp(-((abs(P[:,0])-.043)/.008)**2)*(abs(P[:,1]-ye[1]+.008)<.024)*(P[:,2]>ye[2]+.015)
    c=melange(c,[206,122,100],rouge*.8); c=melange(c,[214,178,120],.14*np.clip(fbm(P,3.1,2),0,1.5)); c=melange(c,[190,150,140],.18*np.clip(fbm(P,9,3),0,1.5))
    H=.35*fbm(P,60,1,2)+.22*bruit(P,140,2)
    # Veines : lignes fines sous la peau
    pp=P+.012*np.stack([fbm(P,9,0,2),fbm(P,9,1,2),fbm(P,9,2,2)],1); l=1-np.clip(abs(fbm(pp,7,3,2))/.055,0,1); av=lambda a,b,r:sum(np.exp(-(np.linalg.norm(np.cross(P-J[a+s],U(J[b+s]-J[a+s])),axis=1)/r)**2)*(((P-J[a+s])@U(J[b+s]-J[a+s]))>-.01)*(((P-J[a+s])@U(J[b+s]-J[a+s]))<np.linalg.norm(J[b+s]-J[a+s])+.03) for s in 'GD')
    zone=.75*av('coude','poignet',.05)+.8*av('poignet','phalange',.04)+.35*av('hanche','genou',.07)+.55*av('genou','cheville',.05)+.5*g(J['cou'],.035)+.55*(g(ye+[.036,.022,.018],.016)+g(ye+[-.036,.022,.018],.016))+.18
    c=melange(c,[150,128,146],.42*l*zone); H+=1.6*l*np.clip(zone-.15,0,1)
    # Côtes et creux du ventre
    b=J['buste']; y=P[:,1]; flanc=sm((abs(P[:,0])-.018)/.03)*sm((y-(b[1]-.075))/.03)*sm((b[1]+.055-y)/.03)*(1-np.clip(av('epaule','coude',.05),0,1)); on=np.sin(2*np.pi*(y+.42*abs(P[:,0])-.25*np.clip(-P[:,2],-1,1))/.0205); c*=(1-.055*flanc*np.clip(-on,0,1))[:,None]; c*=(1+.035*flanc*np.clip(on,0,1))[:,None]; H+=2.0*flanc*on
    # Plis aux articulations
    for k,r in (('genou',.020),('coude',.015),('phalange',.010),('doigts',.009),('poignet',.010)):
        for s in 'GD': q=np.exp(-(np.linalg.norm(P-J[k+s],axis=1)/r)**2); w=np.clip(np.sin((P[:,1]*.8+P[:,0]*.6)*2*np.pi/.0052+2*fbm(P,20,1)),-1,1); c*=(1-.07*q*np.clip(w,0,1))[:,None]; H-=1.6*q*np.clip(w,0,1)
    # Rides du front et cernes
    fr=np.exp(-((P[:,1]-ye[1]-.034)/.014)**2)*sm((ye[2]+.022-P[:,2])/.02)*(1-sm((abs(P[:,0])-.022)/.012)); w=np.sin(P[:,1]*2*np.pi/.0072+.8*np.sin(P[:,0]*90)); c*=(1-.08*fr*np.clip(w,0,1))[:,None]; H-=2.2*fr*np.clip(w,0,1)
    for s in 'GD':
        o=J['oeil'+s]; d=np.linalg.norm((P-o-[0,-.003,-.012])/[1.45,.95,1.4],axis=1); c=melange(c,[150,88,84],.62*np.exp(-(np.clip(d-.0055,0,1)/.0050)**2)); c=melange(c,[120,62,58],.55*np.exp(-(np.clip(d-.004,0,1)/.0022)**2))
        # Sourcils : petits poils
        x=(P[:,0]-o[0])*(1 if s=='D' else -1); yy=P[:,1]-(o[1]+.0148+.0045*np.clip(x/.014,-1,1)-.0052*np.clip(x/.016,0,2)**2); m=np.exp(-(yy/.0030)**2)*sm((x+.0165)/.005)*sm((.0195-x)/.008)*(P[:,2]<o[2]); poil=.62+.38*np.sin((P[:,0]*1.4*(1 if s=='D' else -1)-P[:,1]*.9)*2*np.pi/.0019+2*bruit(P,40,1)); c=melange(c,[84,58,46],.86*m*np.clip(poil,.25,1))
    # Barbe rasée, à peine visible
    ba=sm((ye[1]-.036-P[:,1])/.012)*sm((P[:,1]-ye[1]+.085)/.012)*sm((ye[2]+.045-P[:,2])/.03); c=melange(c,[150,138,136],.17*ba*(.7+.3*bruit(P,150,0)))
    # Lèvres : dans la peinture d'origine, un anneau autour de la bouche
    du,dv=(uv0[:,0]-LEVRE[0]),(uv0[:,1]-LEVRE[1]); lv=np.sqrt((du/LEVRE[2])**2+(dv/LEVRE[3])**2); c=melange(c,[176,92,86],.72*sm((1.12-lv)/.25)*(uv0[:,0]>.63))
    # Creux : ombre rougie, arêtes plus claires
    c=melange(c*[1,.985,.975],c*[.60,.44,.40],1-ao**1.15); c=melange(c,[128,70,58],.55*np.clip(cav,0,1)); c*=(1+.10*np.clip(-cav,0,1))[:,None]
    c*=(1+.022*bruit(P,170,1)+.018*bruit(P,90,3))[:,None]
    # Ongles
    for s in 'GD':
        for q in ONGLES[s]:
            d=np.linalg.norm(P-q[0],axis=1); k=sm((q[2]-d)/(.25*q[2]))*(N@q[1]>.45); c=melange(c,[232,200,184],.75*k); c=melange(c,[150,100,86],.5*sm((q[2]*1.25-d)/(.3*q[2]))*(N@q[1]>.45)*(1-k))
    # Sous le pagne : le corps porte un linge noué, peint dessus. Rien n'est jamais découvert, même quand il court.
    hy=.5*(J['hancheG'][1]+J['hancheD'][1]); bo=.004*fbm(P,16,1); linge=sm((hy+.034+bo-P[:,1])/.003)*sm((P[:,1]-hy+.088+bo)/.003)*(abs(P[:,0])<.14); tis=.62+.12*fbm(P,30,2)+.10*np.sin(P[:,1]*2*np.pi/.0032)*np.sin((P[:,0]+P[:,2])*2*np.pi/.0032); tis=tis*(.55+.45*ao); c=melange(c,np.stack([tis*132,tis*122,tis*92],1),linge); H=H*(1-linge)+linge*(1.2*np.sin(P[:,1]*2*np.pi/.0032)*np.sin((P[:,0]+P[:,2])*2*np.pi/.0032)+1.5*fbm(P,12,3))
    br=.60-.16*np.exp(-((P-nez)**2).sum(1)/(2*.02**2))-.08*fr+.05*fbm(P,20,1); br=np.where(lv<1,.42,br); br=br*(1-linge)+.92*linge
    return np.clip(c,0,255),H,np.clip(br,.2,.95)
U=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
LEVRE=(.9095,.4838,.0165,.0330); ONGLES={'G':[],'D':[]}
def relief(H,force):
    g=gaussian_filter(H,.6); gx=np.gradient(g,axis=1)*force; gy=np.gradient(g,axis=0)*force; n=np.stack([-gx,gy,np.ones_like(g)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); return Image.fromarray(np.uint8(np.round((n+1)*127.5)))
def peindre(S,cote=2048):
    from corps import CORPS
    import construire as k
    G=base()[2]; P=tourner(deformer(macro(muscle=.66,poids=.34))); J=k.joints(P); lo=P[k.BODY,1].min(); hh=P[k.BODY,1].max()-lo; f=lambda p:(p-[0,lo,0])/hh; P=f(P); J={a:f(b) for a,b in J.items()}
    F=G['body']; T=np.array([[q[0][0],q[a][0],q[a+1][0]] for q in F for a in range(1,len(q)-1)]); TU=np.array([[q[0][1],q[a][1],q[a+1][1]] for q in F for a in range(1,len(q)-1)])
    N=np.zeros_like(P); fn=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); [np.add.at(N,T[:,q],fn) for q in range(3)]; N=U(N); b=k.BODY
    if (N[b]*(P[b]-[0,.5,0]))[:,[0,2]].sum()<0: N=-N
    A=np.ones(len(P)); r={a:i for i,a in enumerate(b)}; A[b]=ombre(P[b],np.vectorize(r.get)(T),N[b])
    # Creux et bosses : écart à la moyenne des voisins, le long de la normale
    m=np.zeros_like(P); nb=np.zeros(len(P)); 
    for a_,b_ in ((0,1),(1,2),(2,0)): np.add.at(m,T[:,a_],P[T[:,b_]]); np.add.at(m,T[:,b_],P[T[:,a_]]); np.add.at(nb,T[:,a_],1); np.add.at(nb,T[:,b_],1)
    m=m/np.maximum(nb,1)[:,None]; e=np.zeros(len(P)); L=np.linalg.norm(m-P,axis=1); cav=((m-P)*N).sum(1)/.0011
    for _ in range(2): q=np.zeros(len(P)); [np.add.at(q,T[:,a_],cav[T[:,b_]]) for a_,b_ in ((0,1),(1,2),(2,0),(1,0),(2,1),(0,2))]; cav=.5*cav+.5*q/np.maximum(nb,1)
    te=tetes(tourner(deformer(macro(muscle=.66,poids=.34))))
    for s,c in (('L','G'),('R','D')):
        for d in range(1,6):
            a_,b_=(f(x) for x in te[f'finger{d}-3.{s}']); ax=U(b_-a_); dos=U(np.array([(1 if c=='D' else -1)*.35,1.,0])-ax*ax[1]); 
            if d==1: dos=U(np.cross(ax,[0,1,0])*(1 if c=='D' else -1)+[0,.5,0])
            ONGLES[c].append((b_-ax*.0032+dos*.0025,dos,.0042))
        for d in range(1,6): a_,b_=(f(x) for x in te[f'toe{d}-{2 if d==1 else 3}.{s}']); ax=U(b_-a_); ONGLES[c].append((b_-ax*.002+np.array([0,.004,0]),np.array([0,1.,-.3]),.0060 if d==1 else .0036))
    # --- tête et corps ont chacun leur peinture, faite par la même fonction : la couture ne se voit pas
    VT=base()[1]; vals=np.concatenate([P,N,A[:,None],cav[:,None]],1)
    def zone(sel,uvf):
        t=T[sel]; u=np.array([uvf(VT[x]) for x in TU[sel]]); o=VT[TU[sel]]; v=vals[t.reshape(-1)]; v=np.concatenate([v,o.reshape(-1,2)],1); im,pr=rasteriser(np.arange(len(t)*3).reshape(-1,3),u,v,cote); y,x=np.nonzero(pr); q=im[y,x]; n=U(q[:,3:6]); c,H,br=peau(q[:,:3],n,q[:,6],q[:,7],J,q[:,8:10])
        C=np.zeros((cote,cote,3)); C[y,x]=c; HH=np.zeros((cote,cote)); HH[y,x]=H; B=np.full((cote,cote),.6); B[y,x]=br; return etaler(C,pr),etaler(HH,pr),etaler(B,pr),pr
    tf={tuple(i for i,_ in q) for q in k.FT+k.RT}; tet=np.array([tuple(i for i,_ in q) in tf for q in F for a in range(1,len(q)-1)]); C,H,B,_=zone(np.arange(len(T)),lambda u:u)
    # Tissu
    from pagne import ZONE
    def cadre(z): return slice(int((1-z[3])*cote),int((1-z[2])*cote)),slice(int(z[0]*cote),int(z[1]*cote))
    ys,xs=cadre(ZONE); a,b_=np.mgrid[0:1:(ys.stop-ys.start)*1j,0:1:(xs.stop-xs.start)*1j]; q=np.stack([a.ravel()*.9,b_.ravel()*2.2,np.zeros(a.size)],1); tr=.5+.25*np.sin(2*np.pi*a*90)+.25*np.sin(2*np.pi*b_*150); ta=fbm(q,1.3,1).reshape(a.shape); t2=fbm(q*[1,.25,1],6,2).reshape(a.shape); x=np.clip(.66+.09*ta+.10*t2+.10*(tr-.5)-.34*sm((a-.72)/.28)+.10*sm((.14-a)/.05),.1,1.1); C[ys,xs]=x[...,None]*np.array([214,192,158]); H[ys,xs]=2*tr+3*t2; B[ys,xs]=.95
    corps=(C,H,B); C,H,B,_=zone(np.nonzero(tet)[0],uv_tete); 
    # Intérieur de la bouche
    ys,xs=cadre((.53,.735,.695,.84)); C[ys,xs]=C[ys,xs]*.12+np.array([116,34,36])*.88; B[ys,xs]=.35
    # Yeux
    ys,xs=cadre(YEUX); n=ys.stop-ys.start; a,b_=np.mgrid[-1:1:n*1j,-1:1:(xs.stop-xs.start)*1j]; r=np.hypot(a,b_)*1.36; t=np.arctan2(a,b_); q=np.stack([np.cos(t).ravel()*.3,np.sin(t).ravel()*.3,r.ravel()*.05],1); w=np.zeros((*r.shape,3))+[240,234,224]
    ve=sm((r-.55)/.5)*np.clip(1-abs(np.sin(t*9+3*fbm(q,3,1).reshape(r.shape))+.4*np.sin(t*23))/.16,0,1); w=w+(np.array([196,84,72])-w)*(.55*ve)[...,None]; w=w+(np.array([214,150,136])-w)*(.6*sm((r-.8)/.5))[...,None]
    ir=.36; f=.5+.5*np.sin(t*46+3*fbm(q,6,2).reshape(r.shape)); co=np.array([112,122,104.])*(.62+.5*f)[...,None]*(1-.55*sm((r-.27)/.09))[...,None]+np.array([60,44,20])*(1-sm((r-.15)/.08))[...,None]*.7; k_=1-sm((r-ir)/.018); w=w+(co-w)*k_[...,None]; w=w*(1-(1-sm((r-.115)/.014)))[...,None]; w=w+(255-w)*(1-sm((np.hypot(a*1.36+.11,b_*1.36+.10)-.040)/.014))[...,None]; C[ys,xs]=w; B[ys,xs]=.12; H[ys,xs]=0
    # Dents : 14 en haut, 14 en bas
    ys,xs=cadre(DENTS); a,b_=np.mgrid[0:1:(ys.stop-ys.start)*1j,0:1:(xs.stop-xs.start)*1j]; hau=a<.5; y=np.where(hau,a*2,2-2*a); g_=np.clip(b_+0*y,0,1)*14; fr=abs(g_%1-.5)*2; bord=.66+.12*np.sin(np.floor(g_)*2.4+hau*1.7); gen=sm((bord*.42-y+.05*(1-fr**2)*-1)/.06); c=np.array([238,228,200.])*(1-.12*sm((y-.5)/.5)-.10*(np.sin(np.floor(g_)*5.1)*.5+.5))[...,None]; c=c*(1-.72*sm((fr-.86)/.12))[...,None]; c=c+(np.array([176,84,84])*(1-.25*fr**2)[...,None]-c)*gen[...,None]; C[ys,xs]=c; B[ys,xs]=.22; H[ys,xs]=6*(1-fr**4)*(1-gen)
    ys,xs=cadre(LANGUE); C[ys,xs]=[186,82,84]; B[ys,xs]=.3
    # Mèches
    ys,xs=cadre(MECHES); a,b_=np.mgrid[0:1:(ys.stop-ys.start)*1j,0:1:(xs.stop-xs.start)*1j]; q=np.stack([b_.ravel()*3.,a.ravel()*.05,np.zeros(a.size)],1); s1=fbm(q,8,1).reshape(a.shape); s2=fbm(q,26,2).reshape(a.shape); x=np.clip(.70+.17*s1+.13*s2-.34*sm((.16-a)/.16)-.10*sm((a-.8)/.2)+.16*np.exp(-((a-.38)/.08)**2),.12,1.05); C[ys,xs]=x[...,None]*np.array([226,222,216]); H[ys,xs]=3*s1+3*s2; B[ys,xs]=.48
    for n_,(C,H,B),fo in (('corps',corps,.055),('tete',(C,H,B),.075)):
        Image.fromarray(np.uint8(np.clip(C,0,255))).save(f'{S}/{n_}_couleur.png'); relief(H,fo*10*cote/2048).save(f'{S}/{n_}_relief.png'); Image.fromarray(np.uint8(np.clip(B,0,1)*255)).save(f'{S}/{n_}_rugosite.png')
if __name__=='__main__': os.makedirs(sys.argv[1],exist_ok=True); peindre(sys.argv[1],int(sys.argv[2]) if len(sys.argv)>2 else 2048)
