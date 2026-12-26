# Refait les mains et l'avant des pieds des titans avec une vraie anatomie : phalanges, articulations, plis, ongles.
# Le reste du modèle ne change pas : la main est coupée au poignet, la nouvelle est cousue sur la même coupe et reprend ses couleurs.
# Usage : MAKEHUMAN=dossier/data python3 mains.py dossier_entree dossier_sortie [noms...]
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import binary_dilation,distance_transform_edt,gaussian_filter
import mains_modele as MM
from titans import NOMS,IX
U=MM.U; sm=lambda t:(lambda t:t*t*(3-2*t))(np.clip(t,0,1)); LONGS=('index','majeur','annulaire','auriculaire')
# Réglages par titan. coupe : où la main est coupée, du poignet (0) aux jointures (1). pied : pareil, du talon (0) au bout des orteils (1).
# peau : couleur d'origine reprise (None) ou peau prise ailleurs sur le corps. ongle : couleur. sombre : force des plis.
T_={
 'assaillant':dict(coupe=.10,pied=.52,peau='corps',ongle=(.44,.33,.25),plis=.55),
 'feminin':dict(coupe=.16,pied=.52,ongle=(.93,.74,.68),plis=.30),
 'cuirasse':dict(coupe=.12,pied=.52,ongle=(.80,.74,.56),plis=.45),
 'colossal':dict(coupe=.12,pied=.55,ongle=(.83,.74,.55),plis=.45),
 'bestial':dict(coupe=.12,paume=-.04,direct=True,pied=.55,ongle=(.22,.15,.12),plis=.45),
 'marteau':dict(coupe=.08,pied=.52,ongle=(.90,.93,.98),plis=.40),
 # les skins de l'Assaillant. gant : la main neuve se glisse dans le gantelet, qui reste ; pied None : il porte des chaussures
 'samourai':dict(coupe=.02,pied=None,gant=.80,taille=(.060,.064,.066,.058),net=1,ongle=(.72,.60,.50),plis=.45),
 'metal':dict(coupe=.14,pied=.62,poupee=True,ongle=(.86,.87,.90),plis=.12),
 'oni':dict(coupe=.16,net=1,pied=.52,ongle=(.30,.20,.22),plis=.40),
 'seraphim':dict(coupe=.28,net=2,pied=.52,ongle=(.62,.50,.40),plis=.45),
 'violet':dict(coupe=.30,net=2,pied=.52,ongle=(.24,.18,.28),plis=.45),
}
# Courbure de repos de chaque doigt (radians) : une main détendue. L'écart au milieu de la main est gardé à moitié.
REPOS=dict(index=(.12,.24,.14),majeur=(.16,.28,.16),annulaire=(.22,.32,.18),auriculaire=(.28,.34,.20))
def tri(F): return np.array([(q[0],q[k],q[k+1]) for q in F for k in range(1,len(q)-1)])
def tri_uv(uv): return np.array([(q[0],q[k],q[k+1]) for q in uv for k in range(1,len(q)-1)])
def tri_face(F): return np.array([i for i,q in enumerate(F) for k in range(1,len(q)-1)])
def miroir(z):
    s=np.array([-1.,1,1]); o=dict(z); o['P']=z['P']*s; o['J']={k:v*s for k,v in z['J'].items()}; o['a']=-z['a']*s; o['m']=z['m']*s; o['pa']=z['pa']*s; o['F']=[q[::-1] for q in z['F']]; o['uv']=np.asarray(z['uv'])[:,::-1]; return o
def base_locale(a,m): a=U(a-m*(a@m)); return np.stack([a,m,np.cross(a,m)],1) # colonnes : travers, long, paume
def peser(P,W,os_,A,B):
    """Déplace chaque sommet avec ses os. A, B : os -> (origine, repère, échelles)."""
    o=np.zeros_like(P)
    for k,n in enumerate(os_):
        (a,Fa),(b,Fb,e)=A[n],B[n]; o+=W[:,k,None]*(b+((P-a)@Fa*e)@Fb.T)
    return o
def bande(P,sel,K,F,l,lo,hi,ax):
    q=(P-K)@F; s=sel&(q[:,1]>lo*l)&(q[:,1]<hi*l); return np.ptp(np.quantile(q[s][:,ax],[.02,.98])) if s.sum()>6 else np.nan
def couper(P,O,T,uv,zone,o,n):
    """Garde ce qui est avant le plan (o, n) dans la zone. O : poids pleins. Rend aussi les sommets posés sur la coupe."""
    d=(P-o)@n; P=list(P); O=list(O); neufs={}; Tn=[]; un=[]; garde=[]
    def entre(i,j):
        k=(min(i,j),max(i,j))
        if k not in neufs: i,j=k; t=d[i]/(d[i]-d[j]); neufs[k]=len(P); P.append(P[i]+(P[j]-P[i])*t); O.append(O[i]+(O[j]-O[i])*t)
        i2,j2=k; return neufs[k],d[i2]/(d[i2]-d[j2])
    for f,t in enumerate(T):
        if not zone[f] or (d[t]<=0).all(): Tn.append(tuple(t)); un.append(uv[f]); garde.append(f); continue
        if (d[t]>0).all(): continue
        poly=[]; pu=[]
        for a in range(3):
            i,j=t[a],t[(a+1)%3]
            if d[i]<=0: poly.append(i); pu.append(uv[f][a])
            if (d[i]<=0)!=(d[j]<=0):
                k,s=entre(i,j); ui,uj=(uv[f][a],uv[f][(a+1)%3]) if i<j else (uv[f][(a+1)%3],uv[f][a]); poly.append(k); pu.append(ui+(uj-ui)*s)
        for a in range(1,len(poly)-1): Tn.append((poly[0],poly[a],poly[a+1])); un.append(np.array([pu[0],pu[a],pu[a+1]])); garde.append(f)
    return np.array(P),np.array(O),np.array(Tn),np.array(un),sorted(neufs.values()),np.array(garde)
def boucle(P,T,surcoupe,c,e1,e2):
    """Le bord ouvert, dans l'ordre, en tournant autour du centre."""
    s=set(surcoupe); ar={}
    for t in T:
        for a in range(3):
            i,j=t[a],t[(a+1)%3]
            if i in s and j in s: ar[(min(i,j),max(i,j))]=ar.get((min(i,j),max(i,j)),0)+1
    v={}
    for (i,j),n in ar.items():
        if n==1: v.setdefault(i,set()).add(j); v.setdefault(j,set()).add(i)
    vus=set(); L=[]
    for g in v:
        if g in vus: continue
        l=[g]; vus.add(g)
        while True:
            w=[x for x in v[l[-1]] if x not in vus]
            if not w: break
            l.append(w[0]); vus.add(w[0])
        L.append(l)
    tour=lambda l:np.linalg.norm(np.diff(P[l],axis=0),axis=1).sum(); L.sort(key=lambda l:-tour(l)); l=L[0]
    if len(L)>1 and tour(L[1])>.08*tour(l): # bord en plusieurs morceaux (tissu, peau posée dessus) : on garde le tour extérieur, dans l'ordre
        a=[i for x in L if tour(x)>.08*tour(l) for i in x]; q=P[a]; m=(np.array([q@e1]).max()+np.array([q@e1]).min())/2,(np.array([q@e2]).max()+np.array([q@e2]).min())/2; x,y=q@e1-m[0],q@e2-m[1]; th=np.arctan2(y,x); r=np.hypot(x,y); b=((th+np.pi)/(2*np.pi)*44).astype(int)%44; g=[max(np.nonzero(b==k)[0],key=lambda i:r[i]) for k in range(44) if (b==k).any()]; g=[i for k,i in enumerate(g) if r[i]>.72*np.median([r[g[(k+d)%len(g)]] for d in (-2,-1,1,2)])]; l=[a[i] for i in g]
    q=P[l]-c if c is not None else P[l]-P[l].mean(0); x,y=q@e1,q@e2
    if (x*np.roll(y,-1)-np.roll(x,-1)*y).sum()<0: l=l[::-1]
    return l,[len(x) for x in L]
def recoudre(P,A,B,c,e1,e2):
    """Bande de triangles entre deux bords fermés, tournés dans le même sens."""
    f=lambda l:np.unwrap(np.arctan2((P[l]-c)@e2,(P[l]-c)@e1)); a=f(A); b=f(B); k=int(np.argmin(np.abs((b-a[0]+np.pi)%(2*np.pi)-np.pi))); B=B[k:]+B[:k]; b=f(B); b+=np.round((a[0]-b[0])/(2*np.pi))*2*np.pi; a=np.maximum.accumulate(a); b=np.maximum.accumulate(b)
    A2,B2=A+[A[0]],B+[B[0]]; a=np.append(a,a[0]+2*np.pi); b=np.append(b,b[0]+2*np.pi); i=j=0; T=[]
    while i<len(A) or j<len(B):
        if j>=len(B) or (i<len(A) and a[i+1]<=b[j+1]): T.append((A2[i],A2[i+1],B2[j])); i+=1
        else: T.append((A2[i],B2[j+1],B2[j])); j+=1
    return T
def polaire(P,l,c,e1,e2):
    q=P[l]-c; x,y=q@e1,q@e2; th=np.arctan2(y,x); r=np.hypot(x,y); o=np.argsort(th); th,r=th[o],r[o]; g=np.linspace(-np.pi,np.pi,181); return g,np.interp(g,np.concatenate([th-2*np.pi,th,th+2*np.pi]),np.tile(r,3))
def raccord(P,s,Lr,ct,cm,gt,gm,e1,e2):
    """Près de la coupe, la main prend exactement le tour du poignet du titan."""
    w=1-sm(s/Lr); q=P-cm; x,y=q@e1,q@e2; th=np.arctan2(y,x); k=np.interp(th,gt[0],gt[1])/np.maximum(np.interp(th,gm[0],gm[1]),1e-6); k=np.clip(k,.4,2.2)
    return P+(w*(k-1))[:,None]*(x[:,None]*e1+y[:,None]*e2)+w[:,None]*(ct-cm)
# ---------------------------------------------------------------- la main
def reperes(j,P,O,c):
    R={**j['repos'],**j['fins']}; R={k:np.array(v,float) for k,v in R.items()}; W=R['poignet'+c]; recul=T_.get(j.get('nom'),{}).get('paume')
    K=np.mean([R[d+('2' if recul else '1')+c] for d in LONGS],0); m=U(K-W)
    if recul: W=W+m*recul # le poignet d'origine est au milieu de la paume : on le remonte
    return R,W,base_locale(np.array(j['axes']['majeur1'+c]),m),np.linalg.norm(K-W)
def poids_de(O,noms): return O[:,[IX[n] for n in noms]].sum(1)
def bout(P,w,A,B):
    s=w>.5
    return B if s.sum()<4 else A+U(B-A)*max(((P[s]-A)@U(B-A)).max(),.5*np.linalg.norm(B-A))
def os_main(z,c,W,F,l,sW,sZ,sF,plies,pouce,serre=.5):
    """Les os de la nouvelle main, posée au poignet W, repère F, longueur de paume l."""
    J=z['J']; Wm=J['poignet']; Km=np.mean([J[d+'1'] for d in LONGS],0); lm=np.linalg.norm(Km-Wm); Fm=base_locale(z['a'],Km-Wm); e=np.array([sW,l/lm,sZ]); pal=lambda p:W+F@(((p-Wm)@Fm)*e)
    A={'poignet':(Wm,Fm)}; B={'poignet':(W,F,e)}; R={}
    for d in LONGS:
        q=pal(J[d+'1']); d1=Fm.T@U(J[d+'2']-J[d+'1']); phi=np.arctan2(d1[0],d1[1])*serre; th=0.
        for k in (1,2,3):
            a0,b0=J[f'{d}{k}'],J[f'{d}{k+1}']; L=np.linalg.norm(b0-a0); th+=plies[d][k-1]; v=U(F@np.array([np.sin(phi)*np.cos(th),np.cos(phi)*np.cos(th),np.sin(th)])); A[f'{d}{k}']=(a0,base_locale(z['a'],U(b0-a0))); B[f'{d}{k}']=(q,base_locale(F[:,0],v),np.array([sW,sF,sW])); R[f'{d}{k}']=q; q=q+v*L*sF
        R[d+'4']=q
    q=pal(J['pouce1']); Rot=F@Fm.T
    for k in (1,2,3):
        a0,b0=J[f'pouce{k}'],J[f'pouce{k+1}']; L=np.linalg.norm(b0-a0); v=U(Rot@U(b0-a0)); fa=base_locale(z['a'],U(b0-a0)); A[f'pouce{k}']=(a0,fa); B[f'pouce{k}']=(q,Rot@fa,np.array([sW,pouce,sW])); R[f'pouce{k}']=q; q=q+v*L*pouce
    R['pouce4']=q; return A,B,R
def main_neuve(nom,z,j,P,O,T,uv,c,mes):
    v=T_[nom]; R,W,F,l=reperes(j,P,O,c); A,B,RN=os_main(z,c,W,F,l,mes['W'],mes['Z'],mes['F'],REPOS,mes['P']); Q=peser(z['P'],z['W'],z['os'],A,B)
    # la même main dans la pose d'origine du titan : sert à reprendre la couleur au bon endroit
    B2=dict(B)
    for d in LONGS+('pouce',):
        for k in (1,2,3):
            a=R[f'{d}{k}{c}']; b=R[f'{d}{k+1}{c}'] if k<3 else bout(P,poids_de(O,[d+'3'+c]),a,a+(a-R[d+'2'+c])); L=np.linalg.norm(z['J'][f'{d}{k+1}']-z['J'][f'{d}{k}']); f=base_locale(F[:,0] if d!='pouce' else B[f'pouce{k}'][1][:,0],U(b-a)); B2[f'{d}{k}']=(a,f,np.array([mes['W'],np.linalg.norm(b-a)/L,mes['W']]))
    QA=peser(z['P'],z['W'],z['os'],A,B2)
    for d in LONGS+('pouce',): # chaque doigt se colle sur celui du titan : la couleur tombe au bon endroit
        s=z['W'][:,[z['os'].index(f'{d}{k}') for k in (1,2,3)]].sum(1)>.5; f=(poids_de(O,[f'{d}{k}{c}' for k in (1,2,3)])[T]>.4).all(1)
        if f.sum()<12: continue
        S=surface(P,T,uv,6000,np.zeros((4,4,3)),np.nonzero(f)[0],3)[0]; ar=cKDTree(S); q=QA[s]
        for _ in range(12):
            i=ar.query(q)[1]; j2=cKDTree(q).query(S)[1]; a=np.concatenate([q,q[j2]]); b=np.concatenate([S[i],S]); p=np.concatenate([np.full(len(q),1/len(q)),np.full(len(S),1/len(S))])[:,None]/2; ma,mb=(a*p).sum(0),(b*p).sum(0); u_,_s,vt=np.linalg.svd(((a-ma)*p).T@(b-mb)); D=np.diag([1,1,np.sign(np.linalg.det(vt.T@u_.T))]); R_=vt.T@D@u_.T; q=(q-ma)@R_.T+mb
        QA[s]=q
    return dict(Q=Q,QA=QA,RN=RN,W=W,F=F,l=l,o=W+F[:,1]*l*v['coupe'],n=F[:,1])
def mesurer(nom,Z,j,P,O):
    """Largeur, épaisseur et longueur des mains du titan, comparées à celles du modèle : moyenne des deux mains."""
    r=dict(W=[],Z=[],F=[],P=[])
    for c,z in Z.items():
        R,W,F,l=reperes(j,P,O,c); J=z['J']; Km=np.mean([J[d+'1'] for d in LONGS],0); Fm=base_locale(z['a'],Km-J['poignet']); lm=np.linalg.norm(Km-J['poignet']); K=W+F[:,1]*l
        st=(poids_de(O,['poignet'+c]+[f'{d}{k}{c}' for d in LONGS for k in (1,2)])>.6); sm_=z['W'][:,[z['os'].index(f'pouce{k}') for k in (1,2,3)]].sum(1)<.3
        for ax,k in ((0,'W'),(2,'Z')): r[k].append(bande(P,st,K,F,l,-.35,.12,ax)/bande(z['P'],sm_,Km,Fm,lm,-.35,.12,ax))
        x=[]
        if T_[nom].get('paume'): # doigts mesurés sur la forme : ses os n'ont que deux phalanges justes
            s=poids_de(O,[f'{d}{k}{c}' for d in LONGS for k in (1,2,3)])>.5; f=((P[s]-K)@F[:,1]).max(); Lm=np.mean([sum(np.linalg.norm(J[f'{d}{k+1}']-J[f'{d}{k}']) for k in (1,2,3)) for d in LONGS]); r['F'].append(f/Lm/.95); r['P'].append(l/lm); r.setdefault('L',[]).append(l/lm); continue
        for d in LONGS+('pouce',):
            a=[R[f'{d}{k}{c}'] for k in (1,2,3)]; b=bout(P,poids_de(O,[d+'3'+c]),a[2],a[2]+(a[2]-a[1])); L=sum(np.linalg.norm(q-p) for p,q in zip(a,a[1:]+[b])); Lm=sum(np.linalg.norm(J[f'{d}{k+1}']-J[f'{d}{k}']) for k in (1,2,3)); x.append(L/Lm)
        r['F'].append(np.mean(x[:4])); r['P'].append(x[4]); r.setdefault('L',[]).append(l/lm)
    return {k:float(np.nanmean(x)) for k,x in r.items()},r
# ---------------------------------------------------------------- l'avant du pied
def pied_repere(P,T,sel,recul=None):
    """Repère du pied posé à plat sur sa plante : travers (dehors), long (vers les orteils), dessous."""
    f=sel[T].all(1); n=np.cross(P[T[f,1]]-P[T[f,0]],P[T[f,2]]-P[T[f,0]]); s=(U(n)@[0,-1.,0])>.7; pa=U(n[s].sum(0)); q=P[sel]; q=q-q.mean(0); q=q-(q@pa)[:,None]*pa; w,v=np.linalg.eigh(q.T@q); m=v[:,-1]; m=m*(1 if m[2]<0 else -1); return base_locale(np.cross(m,pa),m)
def etendue(q):
    lo,hi=q[:,1].min(),q[:,1].max(); L=hi-lo; b=(q[:,1]>lo+.62*L)&(q[:,1]<lo+.80*L); x0,x1=np.quantile(q[b][:,0],[.01,.99]); return dict(lo=lo,L=L,cx=(x0+x1)/2,W=x1-x0,sol=np.quantile(q[b][:,2],.99),haut=np.ptp(np.quantile(q[b][:,2],[.01,.99])))
def attache(P,O,T,c,j):
    """Les sommets du pied lui-même : ce qui est relié au bout des orteils sans passer par un tissu."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    C,B=np.array(j['repos']['cheville'+c]),np.array(j['repos']['orteil'+c]); _,inv=np.unique(np.round(P*2e4),axis=0,return_inverse=True); inv=inv.reshape(-1); n=inv.max()+1; m=B-C; m[1]=0; m=U(m); ok=(poids_de(O,['cheville'+c,'orteil'+c])>.5)&(np.abs((P-C)@np.array([m[2],0,-m[0]]))<.065)&(P[:,1]<C[1]*1.02); f=T[ok[T].all(1)]; e=inv[np.concatenate([f[:,:2],f[:,1:]])]; g=connected_components(coo_matrix((np.ones(len(e)),e.T),(n,n)),directed=False)[1][inv]; i=np.nonzero(ok)[0]; h=(P[i]-C)@m; av=i[h>np.quantile(h,.97)]; u,k=np.unique(g[av],return_counts=True); return ok&(g==u[k.argmax()])
def pied_neuf(nom,z,j,P,O,T,c):
    v=T_[nom]; seul=attache(P,O,T,c,j); sel=(poids_de(O,['cheville'+c,'orteil'+c])>.6)&(P[:,1]<j['repos']['cheville'+c][1]*.75)&seul; F=pied_repere(P,T,sel); q=P[sel]@F; e=etendue(q)
    Tm=tri(z['F']); sm_=z['P'][:,1]<z['J']['cheville'][1]*.75+.25*z['P'][:,1].min(); Fm=pied_repere(z['P'],Tm,sm_); em=etendue((z['P']@Fm)[sm_]); x=z['P']@Fm
    y=np.stack([(x[:,0]-em['cx'])/em['W']*e['W']+e['cx'],(x[:,1]-em['lo'])/em['L']*e['L']+e['lo'],(x[:,2]-em['sol'])*(.5*e['W']/em['W']+.5*e['haut']/em['haut'])+e['sol']],1); Q=y@F.T
    o=F@np.array([e['cx'],e['lo']+v['pied']*e['L'],e['sol']]); return dict(Q=Q,QA=Q,F=F,o=o,n=F[:,1],l=e['L']*(1-v['pied']),seul=seul)
# ---------------------------------------------------------------- couture, texture
def greffer(P,O,T,uv,z,g,zone,poids,Lr):
    """Coupe le titan, coupe la nouvelle pièce au même endroit, ajuste son bord et coud. Rend aussi d'où vient chaque coin."""
    F,o,n=g['F'],g['o'],g['n']; e1,e2=F[:,0],F[:,2]; eps=.0012
    if zone is None: return glisser(P,O,T,uv,z,g,poids)
    P1,O1,T1,uv1,sur,_=couper(P,O,T,uv,zone,o,n); lt,brut=boucle(P1,T1,sur,None,e1,e2); ct=P1[lt].mean(0)
    # la nouvelle pièce : positions, positions pour la couleur, positions du modèle et poids se coupent ensemble
    Tm=tri(z['F']); um=tri_uv(z['uv']); tf=tri_face(z['F']); att=np.concatenate([poids,g['QA'],MM.normales(g['QA'],z['F']),z['P'],z['N'],z['cav'][:,None]],1); k0=poids.shape[1]
    def coupe_neuve(Q): Q2,A2,T2,u2,s2,gd=couper(Q,att,Tm,um,np.ones(len(Tm),bool),o+n*eps,-n); return Q2,A2,T2,u2,s2,gd
    Q=g['Q']
    for _ in range(3): # le bord bouge avec l'ajustement : on recommence jusqu'à ce que les deux tours se confondent
        Q2,A2,T2,u2,s2,gd=coupe_neuve(Q); lm,_b=boucle(Q2,T2,s2,None,e1,e2); cm=Q2[lm].mean(0); s=np.maximum((Q-o)@n,0); Q=raccord(Q,s,Lr,ct+n*eps,cm,polaire(P1,lt,ct,e1,e2),polaire(Q2,lm,cm,e1,e2),e1,e2)
    Q2,A2,T2,u2,s2,gd=coupe_neuve(Q); gd=tf[gd]; lm,b2=boucle(Q2,T2,s2,None,e1,e2)
    util=np.unique(T2); re=np.full(len(Q2),-1); re[util]=np.arange(len(util)); Q2,A2,T2=Q2[util],A2[util],re[T2]; lm=[int(re[i]) for i in lm]
    # les poids passent doucement de l'avant-bras à la main
    w=A2[:,:k0]; s=np.maximum((Q2-o)@n,0); th=np.arctan2((Q2-ct)@e2,(Q2-ct)@e1); gt=np.arctan2((P1[lt]-ct)@e2,(P1[lt]-ct)@e1); pr=np.abs((th[:,None]-gt[None]+np.pi)%(2*np.pi)-np.pi).argmin(1); k=sm(s/(.45*Lr))[:,None]; w=(1-k)*O1[np.array(lt)][pr]+k*w
    n1=len(P1); PP=np.concatenate([P1,Q2]); OO=np.concatenate([O1,w]); lm2=[i+n1 for i in lm]; bande_=recoudre(PP,lt,lm2,ct,e1,e2); q=np.array(bande_); nb=np.cross(PP[q[:,1]]-PP[q[:,0]],PP[q[:,2]]-PP[q[:,0]]); bande_=[x[::-1] for x in bande_] if (nb*(PP[q].mean(1)-ct)).sum()<0 else bande_
    # coins de la bande : la couleur du bord de la nouvelle pièce
    coin={}
    for f in range(len(T2)):
        for a in range(3): coin.setdefault(int(T2[f][a]),(u2[f][a],gd[f]))
    proche=lambda i:min(lm,key=lambda q:np.linalg.norm(Q2[q]-P1[i])); ub=[]; gb=[]
    for t in bande_:
        q=[(i-n1 if i>=n1 else proche(i)) for i in t]; r=coin[q[0]][1]; ub.append([coin[x][0] for x in q]); gb.append(r)
    Tn=np.concatenate([T2+n1,np.array(bande_)]); un=np.concatenate([u2,np.array(ub)]); gdn=np.concatenate([gd,gb]); mo=z['morceau'][gdn]
    # une bande à cheval sur deux morceaux prendrait des couleurs au hasard : tout au même point
    for f in range(len(T2),len(Tn)):
        a=[coin[(i-n1 if i>=n1 else proche(i))][1] for i in Tn[f]]
        if len({z['morceau'][x] for x in a})>1: un[f]=un[f][:1]
    return PP,OO,T1,uv1,Tn,un,dict(mo=mo,face=gdn,bord=brut[:3],bord2=b2[:3],tris=len(Tn),A2=A2,Q2=Q2,T2=T2,u2=u2,gd=gd,k0=k0,centre=ct)
def glisser(P,O,T,uv,z,g,poids):
    Tm=tri(z['F']); um=tri_uv(z['uv']); tf=tri_face(z['F']); att=np.concatenate([poids,g['QA'],MM.normales(g['QA'],z['F']),z['P'],z['N'],z['cav'][:,None]],1); k0=poids.shape[1]; Q2,A2,T2,u2,s2,gd=couper(g['Q'],att,Tm,um,np.ones(len(Tm),bool),g['o'],-g['n']); gd=tf[gd]; u=np.unique(T2); re=np.full(len(Q2),-1); re[u]=np.arange(len(u)); Q2,A2,T2=Q2[u],A2[u],re[T2]
    return np.concatenate([P,Q2]),np.concatenate([O,A2[:,:k0]]),T,uv,T2+len(P),u2,dict(mo=z['morceau'][gd],face=gd,bord=[],bord2=[],tris=len(T2),A2=A2,Q2=Q2,T2=T2,u2=u2,gd=gd,k0=k0,centre=g['o'])
def surface_faces(uv,im): q=uv.mean(1); return im[np.clip((q[:,1]*im.shape[0]).astype(int),0,im.shape[0]-1),np.clip((q[:,0]*im.shape[1]).astype(int),0,im.shape[1]-1)]
COTE=1024
def remplir(tris,vals,face,img,num,marge=.6):
    """Peint chaque texel des triangles (en pixels) avec les valeurs mélangées des trois coins ; num : la face."""
    H,W=num.shape
    for t,v,f in zip(tris,vals,face):
        x0,y0=np.floor(t.min(0)-marge).astype(int); x1,y1=np.ceil(t.max(0)+marge).astype(int); x0,y0,x1,y1=max(x0,0),max(y0,0),min(x1,W-1),min(y1,H-1)
        if x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); a,b,c=t; d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d)<1e-6: continue
        l1=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d; l2=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d; l0=1-l1-l2; h=marge*np.array([np.linalg.norm(c-b),np.linalg.norm(a-c),np.linalg.norm(b-a)])/abs(d); m=(l0>-h[0])&(l1>-h[1])&(l2>-h[2]); dedans=(l0>=0)&(l1>=0)&(l2>=0)
        yy,xx=Y.astype(int),X.astype(int); m&=dedans|(num[yy,xx]<0)
        L=np.clip(np.stack([l0,l1,l2],-1)[m],0,1); L/=L.sum(-1,keepdims=True); img[yy[m],xx[m]]=L@v; num[yy[m],xx[m]]=f
def ranger(occ,morceaux,marge=2):
    """Place chaque morceau dans un trou libre de la texture. morceaux : triangles en pixels. Rend rotation et décalage, ou rien si ça ne tient pas."""
    from scipy.fft import rfft2,irfft2
    N=COTE; occ=occ.copy(); r=[None]*len(morceaux)
    for k in sorted(range(len(morceaux)),key=lambda k:-np.prod(np.ptp(morceaux[k].reshape(-1,2),0))):
        F=rfft2(occ.astype('f'),(N,N)); ok=False
        for ech,rot in [(.93**a,b) for a in range(18) for b in (0,1,2,3)]:
            q=morceaux[k]*ech
            for _ in range(rot): q=np.stack([-q[...,1],q[...,0]],-1)
            q=q-np.floor(q.reshape(-1,2).min(0))+marge+1; w,h=np.ceil(q.reshape(-1,2).max(0)).astype(int)+marge+2
            m=np.full((h,w),-1); remplir(q,np.zeros((len(q),3,1)),np.zeros(len(q),int),np.zeros((h,w,1)),m); m=binary_dilation(m>=0,iterations=marge)
            G=rfft2(m.astype('f'),(N,N)); s=irfft2(F*np.conj(G),(N,N))[:N-h,:N-w]; l=np.argwhere(s<.5)
            if len(l):
                y,x=l[0]; occ[y:y+h,x:x+w]|=m; r[k]=(rot,ech,np.array([x,y])); ok=True; break
        if not ok: return None
    return r
def surface(P,T,uv,n,im,faces,g=0):
    """Points tirés sur les faces, avec leur couleur et leur sens."""
    a=.5*np.linalg.norm(np.cross(P[T[faces,1]]-P[T[faces,0]],P[T[faces,2]]-P[T[faces,0]]),axis=1); r=np.random.default_rng(g); f=faces[r.choice(len(faces),n,p=a/a.sum())]; b=r.random((n,2)); s=b.sum(1)>1; b[s]=1-b[s]; L=np.stack([1-b.sum(1),b[:,0],b[:,1]],1); p=np.einsum('ij,ijk->ik',L,P[T[f]]); u=np.einsum('ij,ijk->ik',L,uv[f]); N=U(np.cross(P[T[f,1]]-P[T[f,0]],P[T[f,2]]-P[T[f,0]]))
    x=np.clip(u[:,0]*im.shape[1]-.5,0,im.shape[1]-1.001); y=np.clip(u[:,1]*im.shape[0]-.5,0,im.shape[0]-1.001); i,j=x.astype(int),y.astype(int); fx,fy=(x-i)[:,None],(y-j)[:,None]; C=(im[j,i]*(1-fx)+im[j,i+1]*fx)*(1-fy)+(im[j+1,i]*(1-fx)+im[j+1,i+1]*fx)*fy
    return p,N,C
def reprendre(p,n,S,k=10):
    """La couleur du titan à cet endroit : les points les plus proches qui regardent du même côté."""
    P,N,C=S; d,i=cKDTree(P).query(p,k=k); w=np.exp(-(d/np.maximum(d[:,:1],4e-4))**2)*np.clip(np.einsum('ijk,ik->ij',N[i],n)+.15,.002,1); return (w[...,None]*C[i]).sum(1)/w.sum(1,keepdims=True)
def bruit(p,g=0,o=3):
    r=np.random.RandomState(g); s=0; q=p
    for k in range(o):
        G=r.rand(32,32,32); x=q%32; i=np.floor(x).astype(int); f=x-i; f=f*f*(3-2*f); v=0
        for a in (0,1):
            for b in (0,1):
                for c in (0,1): v=v+G[(i[:,0]+a)%32,(i[:,1]+b)%32,(i[:,2]+c)%32]*(f[:,0] if a else 1-f[:,0])*(f[:,1] if b else 1-f[:,1])*(f[:,2] if c else 1-f[:,2])
        s=s+v*.5**k; q=q*2.07+5.3
    return s/(2-.5**(o-1))
def creux(z):
    """Ce qui est en creux sur le modèle : plis, entre les doigts, autour des ongles (0 = plat, 1 = profond)."""
    P,N=z['P'],z['N']; v=[set() for _ in P]
    for q in z['F']:
        for a,b in zip(q,q[1:]+q[:1]): v[a].add(b); v[b].add(a)
    l=np.array([np.mean([P[b] for b in v[i]],0) for i in range(len(P))]); e=np.array([np.mean([np.linalg.norm(P[b]-P[i]) for b in v[i]]) for i in range(len(P))]); c=((l-P)*N).sum(1)/np.maximum(e,1e-6); e=np.linalg.norm(np.ptp(P,0))
    return np.clip(np.clip(c*2.2,0,1)*.6+.8*(1-MM.ombre(P/e,tri(z['F']),N,48,.10)),0,1)
def lignes(z,p,n,doigt):
    """Les plis de la peau : rides au dos des articulations, plis de flexion dessous, lignes de la paume. 0 à 1."""
    r=np.zeros(len(p)); J=z['J']; pa=z['pa']; g=lambda x,s:np.exp(-(x/s)**2); a=z['a']; b1=bruit(p*3.1,3)-.5; b2=bruit(p*6.,4)
    if 'poignet' in J:
        for i,d in enumerate(z['digits']):
            s=doigt==i+1
            if not s.any(): continue
            A=[J[f'{d}{k}'] for k in (1,2,3,4)]; t=sum(np.clip(((p[s]-A[k])@(A[k+1]-A[k]))/((A[k+1]-A[k])@(A[k+1]-A[k])),0,1) for k in range(3)); ax=U(A[3]-A[0]); tr=U(np.cross(ax,pa)); R=np.abs((p[s]-A[1])@tr); la=((p[s]-A[1])-((p[s]-A[1])@ax)[:,None]*ax)@tr; dos=np.clip(-(n[s]@pa)*1.4,0,1) if i else np.clip(np.abs(n[s]@U(np.cross(ax,a))),0,1); des=np.clip((n[s]@pa)*1.4,0,1); v=np.zeros(s.sum()); lat=(la/.42)**2
            for art,f in ((1,1.),(2,.75)):
                for dt,k in ((-.17,.35),(-.10,.7),(-.045,.9),(.01,1.),(.065,.85),(.125,.55),(.19,.25)): v=np.maximum(v,f*k*dos*g(t-art-dt*(1+.9*lat)-.05*b1[s],.013)*(1-.55*lat).clip(0,1)*(.6+.6*b2[s]))
                for dt,k in ((0,1.),(.075 if art==1 else 9,.6)): v=np.maximum(v,f*k*des*g(t-art-dt-.05*b1[s],.022))
            v=np.maximum(v,.9*des*g(t-.42-.05*b1[s],.022) if i else 0); r[s]=v
        s=doigt==0; W=J['poignet']; F=base_locale(a,np.mean([J[d+'1'] for d in LONGS],0)-W); q=(p[s]-W)@F; l=((np.mean([J[d+'1'] for d in LONGS],0)-W)@F)[1]; w=np.abs(((J['auriculaire1']-J['index1'])@F)[0])/2; x=q[:,0]/w; y=q[:,1]/l; des=np.clip((n[s]@pa)*1.6-.2,0,1); b=b1[s]*.10
        coeur=g(y-(.93-.13*sm((x+.9)/1.9))-b,.022)*(x>-.75); tete=g(y-(.74-.20*np.maximum(x+1,0)**1.2*.55)-b,.022)*(x<.75); vie=g(np.hypot((x+1.15)/1.0,(y-.36)/.44)-1-b*.8,.035)*(y>.05); r[s]=des*np.maximum(np.maximum(coeur,tete),vie)*.45
    else:
        for i in range(5):
            s=doigt==i+1
            if not s.any(): continue
            A,B,C=J[f'orteil{i+1}'],J[f'der{i+1}'],J[f'bout{i+1}']; h=((p[s]-B)@U(C-B))/np.linalg.norm(C-B); dos=np.clip(-(n[s]@pa)*1.4,0,1); des=np.clip((n[s]@pa)*1.4,0,1); v=0
            for dt,k in ((-.30,.5),(-.14,.9),(.0,1.),(.14,.7)): v=np.maximum(v,k*dos*g(h-dt-.10*b1[s],.035))
            r[s]=np.maximum(v,.9*des*g(h+.05-.1*b1[s],.05))
    return np.clip(r,0,1)

def feuille(P,T,uv,O,im,c,j,cote=360):
    """Le grain de la peau pris sur la cuisse (sans les zones peintes en noir), et la teinte moyenne du bras : sert là où la peau d'origine était cachée."""
    A,B=np.array(j['repos']['hanche'+c]),np.array(j['repos']['genou'+c]); ax=U(B-A); L=np.linalg.norm(B-A); f=np.nonzero((poids_de(O,['hanche'+c])[T]>.6).all(1))[0]; S=surface(P,T,uv,140000,im,f,2); p=S[0]-A; h=p@ax; dev=U(np.array([0,0,-1.])-ax*(-ax[2])); cot=np.cross(ax,dev); th=np.arctan2(p@cot,p@dev); r=np.median(np.hypot(p@cot,p@dev)); lu=S[2]@[.3,.6,.1]; k=(np.abs(th)<1.1)&(h>.15*L)&(h<.85*L)&(lu>.30)&(np.ptp(S[2],axis=1)>.10); X=np.stack([th[k]*r,h[k]],1); C=S[2][k]; lo,hi=X.min(0),X.max(0); g=np.stack(np.meshgrid(np.linspace(lo[0],hi[0],cote),np.linspace(lo[1],hi[1],cote)),-1).reshape(-1,2); d,i=cKDTree(X).query(g,k=4); w=1/(d+1e-5)**2; F=((w[...,None]*C[i]).sum(1)/w.sum(1,keepdims=True)).reshape(cote,cote,3)
    b=np.stack([gaussian_filter(F[...,q],cote/14,mode='reflect') for q in range(3)],-1); grain=np.clip(F/np.maximum(b,.05),.55,1.35); f=np.nonzero((poids_de(O,['epaule'+c])[T]>.6).all(1))[0]; C=surface(P,T,uv,20000,im,f,3)[2]; lu=C@[.3,.6,.1]; teinte=np.median(np.concatenate([C[lu>np.quantile(lu,.45)],F.reshape(-1,3)[::9]]),0); return grain*teinte,hi-lo
def poser(F,taille,x,y):
    """Lit la feuille de peau en mètres de titan ; elle se répète en miroir."""
    n=F.shape[0]; m=lambda t:np.abs((t%2)-1); u=np.stack([m(y/taille[1])*(n-1.01),m(x/taille[0])*(n-1.01)]); from scipy.ndimage import map_coordinates; return np.stack([map_coordinates(F[...,k],u,order=1,mode='nearest') for k in range(3)],-1)
def coudre_doubles(P,O,T,uv):
    """Aux bras et aux jambes, les sommets posés au même endroit n'en font plus qu'un : le bord de la coupe se suit d'un bout à l'autre."""
    s=poids_de(O,[n for n in NOMS if n[-1] in 'GD' and n[:-1].rstrip('123') in ('coude','poignet','doigts','phalange','pouce','index','majeur','annulaire','auriculaire','genou','cheville','orteil')])>.5; cle=np.concatenate([np.round(P*4e4),np.where(s,0,1+np.arange(len(P)))[:,None]],1); _,prem,inv=np.unique(cle,axis=0,return_index=True,return_inverse=True); T=prem[inv.reshape(-1)][T]; ok=(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2]); return P,O,T[ok],uv[ok]
def poupee(z,p,n,dg,S):
    """La main du skin métal : une main d'automate, un joint noir à chaque articulation."""
    lu=S@[.3,.6,.1]; blanc=np.median(S[lu>np.quantile(lu,.5)],0); J=z['J']; g=lambda x,s:np.exp(-(x/s)**2); r=np.zeros(len(p)); b=bruit(p*3.1,3)-.5
    for i,d in enumerate(z['digits']):
        s=dg==i+1; A=[J[f'{d}{k}'] for k in (1,2,3,4)]; t=sum(np.clip(((p[s]-A[k])@(A[k+1]-A[k]))/((A[k+1]-A[k])@(A[k+1]-A[k])),0,1) for k in range(3)); r[s]=np.maximum(np.maximum(g(t-.985,.030),g(t-1.985,.030)),g(t-(.30 if i else .12),.034))
    s=dg==0; W=J['poignet']; K=[J[d+'1'] for d in LONGS]; dos=np.clip(-(n[s]@z['pa'])*2,0,1)
    for a,c in zip(K,K[1:]): m=(a+c)/2; u=U(m-W); q=p[s]-W; h=(q@u)/np.linalg.norm(m-W); r[s]=np.maximum(r[s],dos*g(np.linalg.norm(q-(q@u)[:,None]*u-((q@z['pa'])[:,None]*z['pa']),axis=1)+.04*b[s],.030)*(h>.18)*(h<.93))
    return blanc*(.97+.05*bruit(p*1.3,8)[:,None])*(1-.80*np.clip(r,0,1)[:,None])
def axes_droits(j):
    """Chaque doigt se plie bien droit, dans son propre plan, et les bouts se rapprochent un peu comme dans une vraie main qui se ferme."""
    r={**j['repos'],**j['fins']}
    for c in 'GD':
        A={}
        for d in LONGS: a=np.array(j['axes'][f'{d}1{c}']); u=U(np.array(r[f'{d}3{c}'])-np.array(r[f'{d}1{c}'])); A[d]=(U(a-(a@u)*u),u)
        m=np.array(r[f'majeur1{c}'])
        for d,v in (('index',3.),('majeur',0.),('annulaire',4.),('auriculaire',8.)):
            a,u=A[d]; dos=np.cross(u,a); b=[U(a*np.cos(s)+np.cross(dos,a)*np.sin(s)) for s in (np.radians(v),-np.radians(v))]; vers=m-np.array(r[f'{d}1{c}']); plie=lambda x:u*np.cos(1.6)+np.cross(x,u)*np.sin(1.6)
            a=max(b,key=lambda x:(plie(x)+plie(x)*0+np.cross(x,plie(x))*.8)@vers) if v else a
            for k in (1,2,3): j['axes'][f'{d}{k}{c}']=[round(float(x),4) for x in a]
def refaire(nom,din,dout,M,dens0=1700):
    v=T_[nom]; a=np.load(f'{din}/{nom}.npz'); j=json.load(open(f'{din}/{nom}.json')); j['nom']=nom; P=a['P'].astype(float); T=a['T'].reshape(-1,3).astype(int); uv=a['uv'].reshape(-1,3,2).astype(float); O=np.zeros((len(P),len(NOMS))); np.put_along_axis(O,a['J'].astype(int),a['W'].astype(float),1)
    IM={g:np.asarray(Image.open(f'{din}/{nom}_{g}.png').convert('RGB').resize((COTE,COTE),Image.LANCZOS)).astype(float)/255 for g in ('couleur','relief','rugosite','metal') if os.path.exists(f'{din}/{nom}_{g}.png')}; infos={}
    P,O,T,uv=coudre_doubles(P,O,T,uv); Z={k:{'G':M[k],'D':miroir(M[k])} for k in M}; mes,_=mesurer(nom,Z['main'],j,P,O)
    if v.get('peau')=='corps':
        import plaques; P,O,T,uv,IM=plaques.enlever(P,O,T,uv,IM,j)
    P0,O0,T0,uv0=P,O,T,uv; mes['Z']=mes['W']*np.clip(mes['Z']/mes['W'],.95,1.25) if mes['Z']==mes['Z'] else mes['W']; mes['F']=np.clip(mes['F'],.9*mes['W'],1.75*mes['W']); mes['P']=np.clip(mes['P'],.95*mes['W'],1.3*mes['W']); parts=[]
    if v.get('taille'): mes.update(zip(('W','Z','F','P'),v['taille']))
    for kind in ('main','pied'):
        if v[{'main':'coupe','pied':'pied'}[kind]] is None: continue
        for c in 'GD':
            z=Z[kind][c]; w=np.zeros((len(z['P']),len(NOMS)))
            if kind=='main':
                g=main_neuve(nom,z,j,P0,O0,T0,uv0,c,mes)
                if v.get('direct') or v.get('peau')=='corps': g['QA']=g['Q']
                for k,n in enumerate(z['os']): w[:,IX[n+c]]+=z['W'][:,k]
                s=poids_de(O,[f'coude{c}',f'poignet{c}',f'doigts{c}',f'phalange{c}',f'pouce{c}']+[f'{d}{k}{c}' for d in LONGS+('pouce',) for k in (1,2,3)])>.5; zone=s[T].all(1)&(((P[T].mean(1)-g['W'])@g['n'])>-.6*g['l']); Lr=.55*g['l']
            else:
                g=pied_neuf(nom,z,j,P0,O0,T0,c); x=(g['Q']-np.array(j['repos']['orteil'+c]))@g['n']; k=sm(x/(.30*g['l'])+.5); w[:,IX['orteil'+c]]=k; w[:,IX['cheville'+c]]=1-k; zone=(np.concatenate([g['seul'],np.zeros(len(P)-len(P0),bool)]) if len(P)>len(P0) else g['seul'])[T].all(1); Lr=.55*g['l']
            if v.get('gant'): # rien à coudre : les doigts d'origine partent, le gantelet reste et cache le poignet neuf
                R_,W_,F_,l_=reperes(j,P0,O0,c); dg=poids_de(O,[f'{d}{k}{c}' for d in LONGS+('pouce',) for k in (1,2,3)]); cl=surface_faces(uv,IM['couleur']); peau=(cl.max(1)-cl.min(1)<.28)&(cl@[.3,.6,.1]>.30); part_=zone&((dg[T]>.45).all(1)|((dg[T].mean(1)>.2)&peau)); T=T[~part_]; uv=uv[~part_]; q=g['Q']-g['W']; pm=z['W'][:,z['os'].index('poignet')][:,None]; ax_=(q@g['n'])[:,None]*g['n']; g['Q']=g['W']+q*1.-(q-ax_)*(1-v['gant'])*pm
                P,O,T,uv,Tn,un,inf=greffer(P,O,T,uv,z,g,None,w,Lr)
            else: P,O,T,uv,Tn,un,inf=greffer(P,O,T,uv,z,g,zone,w,Lr)
            parts.append(dict(kind=kind,c=c,z=z,g=g,T=Tn,u=un,**inf)); infos[kind+c]=(inf['bord'],inf['bord2'],inf['tris'])
            if kind=='main':
                R=g['RN']; f=lambda x:[round(float(q),4) for q in x]
                for d in LONGS+('pouce',):
                    for k in (1,2,3): j['fins'][f'{d}{k}{c}']=f(R[f'{d}{k}'])
                F=g['F']; j['repos']['poignet'+c]=f(g['W']) if v.get('paume') else j['repos']['poignet'+c]; mo=lambda k:np.mean([R[f'{d}{k}'] for d in LONGS],0); j['repos'].update({'doigts'+c:f(mo(1)),'phalange'+c:f(mo(2)),'pouce'+c:f(R['pouce1'])}); j['bouts'].update({'phalange'+c:f(mo(4)),'pouce'+c:f(R['pouce4'])})
                pa=F[:,2]; t=F[:,0]*(1 if c=='D' else -1)
                for d in LONGS:
                    for k in (1,2,3): j['axes'][f'{d}{k}{c}']=[round(float(q),3) for q in F[:,0]]; j['plie'][f'{d}{k}{c}']=REPOS[d][k-1]
                for k in (1,2,3): j['axes'][f'pouce{k}{c}']=[round(float(q),3) for q in U(np.cross(U(R[f'pouce{k+1}']-R[f'pouce{k}']),U(pa-t*.9)))]; j['plie'][f'pouce{k}{c}']=0.
                for n,(A,B),q in (('doigts',(mo(1),mo(2)),[f'{d}1{c}' for d in LONGS]),('phalange',(mo(2),mo(4)),[f'{d}{k}{c}' for d in LONGS for k in (2,3)]),('pouce',(R['pouce1'],R['pouce4']),[f'pouce{k}{c}' for k in (1,2,3)])):
                    p=g['Q'][w[:,[IX[x] for x in q]].sum(1)>.5]; ab=B-A; s=np.clip((p-A)@ab/(ab@ab),0,1); j['rayons'][n+c]=round(float(np.median(np.linalg.norm(p-(A+s[:,None]*ab),axis=1))),4)
            else: j['bouts']['orteil'+c]=[round(float(q),4) for q in np.mean([g['Q'][z['ongle']==i+1 if 0 else np.unique([x for k,q in enumerate(z['F']) if abs(z['ongle'][k])==i+1 for x in q])].mean(0) for i in range(5)],0)]
    # ---- place dans la texture
    ent=[(p,i) for p in parts for i in range(p['z']['morceau'].max()+1)]; occ=np.full((COTE,COTE),-1); remplir(uv*COTE,np.zeros((len(T),3,1)),np.zeros(len(T),int),np.zeros((COTE,COTE,1)),occ); occ=occ>=0; occ=binary_dilation(occ); dens=dens0; ech={'main':mes['W'],'pied':mes['W']*.95}
    while True:
        cles=[]; mor=[]
        for kind in ('main','pied'):
            q=[p for p in parts if p['kind']==kind]
            if not q: continue
            nm=q[0]['z']['morceau'].max()+1
            for i in range(nm):
                f=np.concatenate([p['u'][p['mo']==i] for p in q]); 
                if len(f): cles.append((kind,i)); mor.append(f*dens*ech[kind])
        r=ranger(occ,mor)
        if r: break
        dens*=.93
    infos['densite']=round(dens),[round(x[1],2) for x in r]; lieu=dict(zip(cles,r)); IM['couleur']=IM['couleur'].copy(); pris0=occ
    for p in parts:
        U_=p['u']*dens*ech[p['kind']]; q=np.empty_like(U_)
        for i in np.unique(p['mo']):
            s=p['mo']==i; rot,ec,dec=lieu[(p['kind'],i)]; m=[m for m,k in zip(mor,cles) if k==(p['kind'],i)][0]; tour=lambda x:x if rot==0 else np.stack([-x[...,1],x[...,0]],-1) if rot==1 else -x if rot==2 else np.stack([x[...,1],-x[...,0]],-1); z0=np.floor(tour(m*ec).reshape(-1,2).min(0)); q[s]=tour(U_[s]*ec)-z0+3+dec
        p['px']=q
    # ---- couleurs : le côté gauche du titan sert aux deux mains
    neuf=np.zeros((COTE,COTE),bool)
    for kind in ('main','pied'):
        if not any(q['kind']==kind for q in parts): continue
        img=np.zeros((COTE,COTE,13)); num=np.full((COTE,COTE),-1)
        for p in [q for q in parts if q['kind']==kind]: # la main gauche peinte en premier, la droite ne remplit que ce qui dépasse
            n=len(p['T2']); k0=p['k0']; vals=p['A2'][p['T2']][:,:,k0:]
            if p['c']=='D': vals=vals.copy(); vals[:,:,[0,3,6,9]]*=-1 # la main droite relue comme une gauche
            i2=np.zeros_like(img); n2=np.full_like(num,-1); remplir(p['px'][:n],vals,p['face'][:n],i2,n2); s=(num<0)&(n2>=0); img[s]=i2[s]; num[s]=n2[s]
        s=num>=0; x=img[s]; f=num[s]; z=M[kind]; q,qn,p0,n0,cav=x[:,:3],U(x[:,3:6]),x[:,6:9],U(x[:,9:12]),x[:,12]; dg=z['doigt'][f]; ong=z['ongle'][f]; c='G'
        faces=np.nonzero((poids_de(O0,([f'coude{c}',f'poignet{c}']+[f'{d}{k}{c}' for d in LONGS+('pouce',) for k in (1,2,3)]) if kind=='main' else [f'cheville{c}',f'orteil{c}'])[T0]>.6).all(1)&(attache(P0,O0,T0,c,j)[T0].all(1) if kind=='pied' else True))[0]; matiere={}
        if v.get('peau')=='corps' and kind=='main':
            Fe,ta=feuille(P0,T0,uv0,O0,IM['couleur'],c,j); y=(p0-z['J']['poignet'])*mes['W']; b=base_locale(z['a'],z['m']); x_=y@b[:,0]; C=poser(Fe,ta,x_+.012+np.where(n0@z['pa']>0,.05,0),y@b[:,1]+.03)*(1.06-.14*bruit(p0*.9,21)[:,None])
            J=z['J']; dos=np.clip(-(n0@z['pa'])*1.5,0,1)*(dg==0); W=J['poignet']; e=np.min([np.linalg.norm((p0-W)-np.clip((p0-W)@U(J[d+'1']-W),0,9)[:,None]*U(J[d+'1']-W),axis=1) if 0 else np.abs((p0-W)@np.cross(U(J[d+'1']-W),z['pa'])) for d in LONGS],0); C=C*(1+.10*dos*(np.exp(-(e/.07)**2)-.55*(1-np.exp(-(e/.13)**2))))[:,None] # les tendons du dos de la main
        else:
            C=np.zeros((len(q),3)); g_=[z['digits'][i-1] for i in range(1,6)] if kind=='main' else []
            for i in range(6 if kind=='main' else 1):
                h=dg==i if kind=='main' else np.ones(len(q),bool)
                if not h.any(): continue
                ff=faces
                if kind=='main' and not v.get('direct'):
                    wd=np.stack([poids_de(O0,[f'{d}{k}{c}' for k in (1,2,3)]) for d in g_],1)[T0[faces]].mean(1); ff=faces[(wd[:,i-1]>.35) if i else (wd.max(1)<.75)]
                    if len(ff)<8: ff=faces
                Sx=surface(P0,T0,uv0,40000,IM['couleur'],ff,i)
                if kind=='main' and v.get('net') and (i or v['net']==2): # seulement la peau : ni tissu, ni métal
                    med=np.median(surface(P0,T0,uv0,8000,IM['couleur'],faces[wd.max(1)>.4],9)[2],0)
                    k=np.linalg.norm(Sx[2]-med,axis=1)<(.24 if v['net']==1 else .17); Sx=tuple(a_[k] for a_ in Sx) if k.sum()>200 else (Sx[0],Sx[1],np.tile(med,(len(Sx[0]),1)))
                C[h]=reprendre(q[h],qn[h],Sx)
            if v.get('poupee') and kind=='main': C[:]=poupee(z,p0,n0,dg,surface(P0,T0,uv0,20000,IM['couleur'],faces,1)[2])
        for g_ in ('rugosite','metal'):
            if g_ in IM: matiere[g_]=np.median(surface(P0,T0,uv0,4000,IM[g_],faces,1)[2],0)
        li=lignes(z,p0,n0,dg); reb=z['rebord'][f]; bru=bruit(p0*2.3,9)[:,None]; gr=bruit(p0*9.,7)[:,None]; C=C*(1-v['plis']*li[:,None])*(1-.42*cav[:,None]*(ong==0)[:,None])*(1-.22*reb[:,None])*(.93+.14*bru)*(.96+.08*gr)
        on=np.array(v['ongle']); o=ong>0; b=ong<0; C[o]=(on*.88+C[o]*.12)*(.92+.16*bru[o]); C[b]=np.clip(on*1.10+.05,0,1)*(.94+.12*bru[b])
        yy,xx=np.nonzero(s); IM['couleur'][yy,xx]=np.clip(C,0,1); neuf|=s; ha=np.zeros((COTE,COTE)); ha[yy,xx]=-(li*.8+cav*.4)*(ong==0)
        if 'relief' in IM: gy,gx=np.gradient(ha); nn=U(np.stack([-gx*1.2,gy*1.2,np.ones_like(gx)],-1)); IM['relief'][yy,xx]=(nn*.5+.5)[yy,xx]
        for g_,m in matiere.items(): IM[g_][yy,xx]=m*(1 if g_=='metal' else 1); IM[g_][yy[ong!=0],xx[ong!=0]]*= .7 if g_=='rugosite' else 1
    pris=binary_dilation(pris0|neuf,iterations=0) if 0 else pris0|neuf; i=distance_transform_edt(~pris,return_distances=False,return_indices=True); d=distance_transform_edt(~neuf); bord=(~pris)&(d<6)
    for g_ in IM: IM[g_][bord]=IM[g_][i[0],i[1]][bord]
    # ---- fondu : la peau du bras rejoint celle de la main
    for p in ([] if v.get('gant') else parts):
        g=p['g']; n=len(p['T2']); S=surface(p['Q2'],p['T2'],p['px'][:n]/COTE,30000,IM['couleur'],np.nonzero((((p['Q2']-g['o'])@g['n'])[p['T2']]<.012).all(1))[0],5); La=(.022 if p['kind']=='main' else .018)*(.18 if v.get('net') and p['kind']=='main' else 1); h=((P-g['o'])@g['n']); f=np.nonzero(((h[T]>-La*1.6).any(1))&(h[T]<=1e-6).all(1)&(np.linalg.norm(P[T].mean(1)-p['centre'],axis=1)<.09))[0]
        if not len(f): continue
        img=np.zeros((COTE,COTE,6)); num=np.full((COTE,COTE),-1); N=MM.normales(P,T[f].tolist()); remplir(uv[f]*COTE,np.concatenate([P[T[f]],N[T[f]]],-1),f,img,num,.9); s=num>=0; x=img[s]; k=sm(1+((x[:,:3]-g['o'])@g['n'])/La)[:,None]; IM['couleur'][s]=IM['couleur'][s]*(1-k)+reprendre(x[:,:3],U(x[:,3:]),S,16)*k
    TT=np.concatenate([T]+[p['T'] for p in parts]); uu=np.concatenate([uv]+[p['px']/COTE for p in parts]); u=np.unique(TT); re=np.full(len(P),-1); re[u]=np.arange(len(u)); P,O,TT=P[u],O[u],re[TT]; od=np.argsort(-O,1)[:,:4]; W=np.take_along_axis(O,od,1); W/=W.sum(1,keepdims=True); j.pop('nom'); os.makedirs(dout,exist_ok=True)
    np.savez(f'{dout}/{nom}.npz',P=P,T=TT,uv=uu,J=od,W=W); axes_droits(j); json.dump(j,open(f'{dout}/{nom}.json','w'))
    for g_,m in IM.items(): Image.fromarray((np.clip(m,0,1)*255+.5).astype('u1')).save(f'{dout}/{nom}_{g_}.png')
    return nom,len(P),len(TT),infos,{k:round(float(x),4) for k,x in mes.items()}
ALLEGE=dict(main=.66,pied=.64) # part des triangles gardés
def preparer():
    M=MM.charger()
    for k,z in list(M.items()): MM.deplier(z); z['cav']=creux(z); o=set(np.nonzero(z['ongle'])[0]); z['rebord']=np.array([float(k not in o and any(b in o for b,_ in l)) for k,l in enumerate(MM._voisins(z['F']))]); M[k]=MM.alleger(z,ALLEGE[k])
    return M
if __name__=='__main__':
    sys.modules['mains']=sys.modules['__main__']; M=preparer(); d,s=sys.argv[1:3]
    for n in sys.argv[3:] or list(T_): print(*refaire(n,d,s,M))
