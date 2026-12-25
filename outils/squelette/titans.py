# Transforme un titan lu par fbx.py en modèle du jeu : os du jeu, doigts, bouche, yeux, paupières, cheveux, textures.
# Usage : python3 titans.py dossier_conv dossier_sortie [noms...]
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image,ImageFilter
from visage import *
OS=[('bassin',None),('colonne','bassin'),('buste','colonne'),('cou','buste'),('tete','cou')]
for c in 'GD': OS+=[(f'epaule{c}','buste'),(f'coude{c}',f'epaule{c}'),(f'poignet{c}',f'coude{c}'),(f'doigts{c}',f'poignet{c}'),(f'phalange{c}',f'doigts{c}'),(f'pouce{c}',f'poignet{c}')]
for c in 'GD': OS+=[(f'hanche{c}','bassin'),(f'genou{c}',f'hanche{c}'),(f'cheville{c}',f'genou{c}'),(f'orteil{c}',f'cheville{c}')]
FINS=[]
for c in 'GD':
    FINS.append((f'clavicule{c}','buste'))
    for d in ('index','majeur','annulaire','auriculaire'): FINS+=[(f'{d}1{c}',f'poignet{c}'),(f'{d}2{c}',f'{d}1{c}'),(f'{d}3{c}',f'{d}2{c}')]
    FINS+=[(f'pouce1{c}',f'poignet{c}'),(f'pouce2{c}',f'pouce1{c}'),(f'pouce3{c}',f'pouce2{c}')]
FINS+=[('machoire','tete'),('oeilG','tete'),('oeilD','tete'),('paupieres','tete'),('sourcils','tete'),('cheveux','tete')]
NOMS=[n for n,_ in OS]+[n for n,_ in FINS]; IX={n:i for i,n in enumerate(NOMS)}
MX={'Index':'index','Middle':'majeur','Ring':'annulaire','Pinky':'auriculaire','Thumb':'pouce'}
U=lambda v:np.asarray(v,float)/max(np.linalg.norm(v),1e-12)
def tourner(a,b):
    a,b=U(a),U(b); v=np.cross(a,b); c=a@b; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
def axe(a,t):
    a=U(a); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
def poids(d):
    """Poids Mixamo -> os du jeu."""
    no=[str(n) for n in d['noms']]; W=d['W']; W=W/np.maximum(W.sum(1,keepdims=True),1e-9); O=np.zeros((len(W),len(NOMS)))
    for i,n in enumerate(no):
        k=i
        while no[k].startswith('Bone_'): k=d['par'][k] # os de torsion ou de jupe : comme son parent
        n=no[k]
        c='G' if n.startswith('Left') else 'D' if n.startswith('Right') else ''; m=n.replace('Left','').replace('Right','')
        if m.startswith('Hand') and m!='Hand': O[:,IX[f"{MX[m[4:-1]]}{m[-1]}{c}"]]+=W[:,i]
        elif m=='Spine1': O[:,IX['colonne']]+=.5*W[:,i]; O[:,IX['buste']]+=.5*W[:,i]
        else: O[:,IX[{'Hips':'bassin','Spine':'colonne','Spine2':'buste','Neck':'cou','Head':'tete','Shoulder':'clavicule','Arm':'epaule','ForeArm':'coude','Hand':'poignet','UpLeg':'hanche','Leg':'genou','Foot':'cheville','ToeBase':'orteil'}[m]+c]]+=W[:,i]
    return O
def mains(d,ligne,lateral,pouce):
    """Un modèle sans os de doigts : on les ajoute à partir des mesures de la main droite (la gauche en miroir)."""
    d={k:d[k] for k in d.files}; no=[str(n) for n in d['noms']]; P,W=d['P'],d['W'].copy(); B,Q,par=list(d['B']),list(d['Q']),list(d['par']); ligne=np.array(ligne); pouce=np.array(pouce); ajout=[]
    seg=lambda p,L:min((np.linalg.norm(p-(a+np.clip((p-a)@(b-a)/((b-a)@(b-a)),0,1)*(b-a))),k+np.clip((p-a)@(b-a)/((b-a)@(b-a)),0,1)) for k,(a,b) in enumerate(zip(L[:-1],L[1:])))
    for s,c in (('Right',1),('Left',-1)):
        h=no.index(s+'Hand'); I={}
        for m,z in list(zip(('Index','Middle','Ring','Pinky'),lateral))+[('Thumb',None)]:
            L=pouce if z is None else np.array([(x,y,z) for x,y in ligne])
            for k in range(3): I[m,k]=len(no); no.append(f'{s}Hand{m}{k+1}'); B.append(L[k]*[c,1,1]); Q.append(L[k+1]*[c,1,1]); par.append(h if k==0 else len(no)-2); ajout.append(np.zeros(len(P)))
        n0=len(no)-15
        for v in np.nonzero(W[:,h]>.02)[0]:
            p=P[v]*[c,1,1]; dp,sp=seg(p,pouce); lat=np.array(lateral)
            if dp<.013 and p[2]<lat[1]+.01 and p[1]>ligne[1][1]+.008: noms,t=[('Thumb',1.)],sp
            else:
                du,t=seg(p[:2],ligne)
                if p[1]>ligne[0][1]+.004 or du>.014: continue
                o=np.argsort(abs(lat-p[2]))[:1]; noms=[(('Index','Middle','Ring','Pinky')[o[0]],1.)]
            w=W[v,h]; g=[max(0,1-abs(t-(k+.5))) if 0<k<2 else (min(1,max(0,1.5-t)) if k==0 else min(1,max(0,t-1.5))) for k in range(3)]; b=min(1,max(0,t/.35)); g=np.array(g)/sum(g)*b   # la racine du doigt se fond dans la paume
            for m,x in noms:
                for k in range(3): ajout[I[m,k]-len(d['noms'])][v]=w*x*g[k]
            W[v,h]=w*(1-b)
    d.update(noms=np.array(no),W=np.concatenate([W,np.stack(ajout,1)],1),B=np.array(B),Q=np.array(Q),par=np.array(par)); return d
def souder(d):
    """Un seul sommet par endroit : la peau reste lisse quand on la coupe."""
    d={k:d[k] for k in (d.files if hasattr(d,'files') else d)}; _,pr,inv=np.unique(np.round(d['P'],5),axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); W=np.zeros((len(pr),d['W'].shape[1])); np.add.at(W,inv,d['W']); d['P']=d['P'][pr]; d['W']=W/np.bincount(inv)[:,None]; d['T']=inv[d['T']]; return d
def affiner(P,O,T,uv,dedans,L,tours=3):
    """Ajoute des sommets là où la peau du visage doit se plier (arêtes plus longues que L)."""
    for _ in range(tours):
        nP,nO=list(P),list(O); mil={}; nT,nU=[],[]
        def m(a,b):
            k=(min(a,b),max(a,b))
            if k not in mil: mil[k]=None if np.linalg.norm(P[a]-P[b])<L or not dedans((P[a]+P[b])/2) else len(nP); (mil[k] is not None) and (nP.append((P[a]+P[b])/2),nO.append((O[a]+O[b])/2))
            return mil[k]
        for i,u in zip(T,uv):
            e=[m(i[k],i[(k+1)%3]) for k in range(3)]; c=[(u[k]+u[(k+1)%3])/2 for k in range(3)]; n=sum(x is not None for x in e)
            if n==0: nT.append(tuple(i)); nU.append(tuple(u)); continue
            if n==3: nT+=[(i[0],e[0],e[2]),(e[0],i[1],e[1]),(e[2],e[1],i[2]),(e[0],e[1],e[2])]; nU+=[(u[0],c[0],c[2]),(c[0],u[1],c[1]),(c[2],c[1],u[2]),(c[0],c[1],c[2])]; continue
            r=next(k for k in range(3) if (e[k] is not None if n==1 else e[k] is None)); a,b,g=(r,(r+1)%3,(r+2)%3)
            if n==1: nT+=[(i[a],e[a],i[g]),(e[a],i[b],i[g])]; nU+=[(u[a],c[a],u[g]),(c[a],u[b],u[g])]
            else: nT+=[(i[a],i[b],e[b]),(i[a],e[b],e[g]),(e[g],e[b],i[g])]; nU+=[(u[a],u[b],c[b]),(u[a],c[b],c[g]),(c[g],c[b],u[g])]
        P,O,T,uv=np.array(nP),np.array(nO),np.array(nT),np.array(nU)
    return P,O,T,uv
def ailes(P,O,T,uv,R,bouts,r0,r1):
    """Les ailes sont collées aux bras dans le modèle : ce qui est loin des os du bras suit le dos."""
    f=np.zeros(len(P)); bras=np.zeros(len(NOMS),bool); E=np.unique(np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1),axis=0); deg=np.bincount(E.ravel(),minlength=len(P))+1e-9
    dm=np.full(len(P),9.)
    for c in 'GD':
        L=[R['epaule'+c],R['coude'+c],R['poignet'+c],(R['doigts'+c]+R['phalange'+c])/2,bouts['phalange'+c]]
        for a,b in zip(L[:-1],L[1:]): k=np.clip((P-a)@(b-a)/((b-a)@(b-a)),0,1); dm=np.minimum(dm,np.linalg.norm(P-a-k[:,None]*(b-a),axis=1))
        for n in NOMS: bras[IX[n]]|=n[-1]==c and not n.startswith(('clavicule','hanche','genou','cheville','orteil'))
    f=sm((dm-r0)/(r1-r0))
    for _ in range(2): g=np.zeros(len(P)); np.add.at(g,E[:,0],f[E[:,1]]); np.add.at(g,E[:,1],f[E[:,0]]); f=.5*f+.5*g/deg
    f=sm((f-.25)/.5); a=O[:,bras].sum(1); O[:,bras]*=(1-f)[:,None]; O[:,IX['buste']]+=a*f
    t=f[T]*(a[T]>.3); w=(a*(1-f))[T]; long=np.stack([np.linalg.norm(P[T[:,i]]-P[T[:,(i+1)%3]],axis=1) for i in range(3)],1).max(1)
    ok=~((w.max(1)-w.min(1)>.45)&(long>.012)&(P[T][:,:,1].max(1)<R['epauleD'][1]-.03)); return O,T[ok],uv[ok],int((~ok).sum())
def demeler(P,O,T,uv,R,bouts):
    """Une main posée contre la jupe : chaque sommet suit la main ou la jambe, jamais les deux."""
    n=0; ok=np.ones(len(T),bool)
    for c in 'GD':
        M=np.array([x[-1]==c and x.startswith(('poignet','doigts','phalange','pouce','index','majeur','annulaire','auriculaire')) for x in NOMS]); H=np.array([x=='bassin' or x.startswith(('hanche','genou')) for x in NOMS])
        L=[[R['poignet'+c],R['doigts'+c],R['phalange'+c],bouts['phalange'+c]],[R['poignet'+c],R['pouce'+c],R['pouce2'+c],bouts['pouce'+c]]]; dm=np.full(len(P),9.)
        for l in L:
            for a,b in zip(l[:-1],l[1:]): k=np.clip((P-a)@(b-a)/((b-a)@(b-a)),0,1); dm=np.minimum(dm,np.linalg.norm(P-a-k[:,None]*(b-a),axis=1))
        m,h=O[:,M].sum(1),O[:,H].sum(1)
        for i in np.nonzero((m>.03)&(h>.03))[0]:
            g,p=(M,H) if dm[i]<.03 else (H,M); O[i,g]*=(m[i]+h[i])/O[i,g].sum(); O[i,p]=0; n+=1
        m,h=O[:,M].sum(1),O[:,H].sum(1); ok&=~((m[T].max(1)>.35)&(h[T].max(1)>.35))   # la peau qui collait la main à la jupe
    return O,T[ok],uv[ok],(n,int((~ok).sum()))
def repos(d):
    no=[str(n) for n in d['noms']]; B={n:d['B'][i] for i,n in enumerate(no)}; Q={n:d['Q'][i] for i,n in enumerate(no)}; R={}; bouts={}
    R.update(bassin=B['Hips'],colonne=B['Spine'],buste=(B['Spine1']+B['Spine2'])/2,cou=B['Neck'],tete=B['Head'])
    for s,c in (('Left','G'),('Right','D')):
        R.update({f'epaule{c}':B[s+'Arm'],f'coude{c}':B[s+'ForeArm'],f'poignet{c}':B[s+'Hand'],f'hanche{c}':B[s+'UpLeg'],f'genou{c}':B[s+'Leg'],f'cheville{c}':B[s+'Foot'],f'orteil{c}':B[s+'ToeBase'],f'clavicule{c}':B[s+'Shoulder']})
        f=[x for x in MX if x!='Thumb' and s+'Hand'+x+'1' in B]; w=lambda k,D=B:np.mean([D[f'{s}Hand{x}{k}'] for x in f],0)
        R[f'doigts{c}']=w(1); R[f'phalange{c}']=w(2); R[f'pouce{c}']=B[s+'HandThumb1']; bouts[f'phalange{c}']=w(3,Q); bouts[f'pouce{c}']=Q[s+'HandThumb3']; bouts[f'orteil{c}']=Q[s+'ToeBase']
        for x,y in MX.items():
            for k in '123':
                R[f'{y}{k}{c}']=B.get(f'{s}Hand{x}{k}',w(k)); 
                if k=='3': bouts[f'{y}3{c}']=Q.get(f'{s}Hand{x}3',w(3,Q))
    return R,bouts
def deplacer(P,O,R,bouts,rot):
    """Change la pose de repos : rot[nom] = rotation monde (delta) de l'os ; les autres suivent leur parent."""
    par=dict(OS+FINS); D={}; pos={}
    for n in NOMS:
        if n not in R: continue
        p=par[n]
        if p is None: D[n]=np.eye(3); pos[n]=R[n]; continue
        D[n]=rot.get(n,D[p]); pos[n]=pos[p]+D[p]@(R[n]-R[p])
    out=np.zeros_like(P)
    for n in D: out+=O[:,IX[n]:IX[n]+1]*((P-R[n])@D[n].T+pos[n])
    return out/np.maximum(O.sum(1,keepdims=True),1e-9),pos,{k:pos[k]+D[k]@(v-R[k]) if k in D else v for k,v in bouts.items()}
def pied_plat(P,O,R,c,sortie):
    """Rotation qui pose la semelle à plat, orteils presque devant."""
    m=(O[:,IX['cheville'+c]]+O[:,IX['orteil'+c]])>.6; q=P[m]-R['cheville'+c]; s=1 if c=='D' else -1
    av=R['orteil'+c]-R['cheville'+c]; av[1]=0
    from scipy.optimize import minimize
    base=tourner(av,(s*np.sin(sortie),0,-np.cos(sortie)))
    def cout(x):
        z=q@(axe((0,0,1),x[1])@axe((1,0,0),x[0])@base).T; y=np.sort(z[:,1]); return np.mean(y[:max(20,len(y)//4)])-y[0]+.15*abs(x[1])*.02
    best=min((minimize(cout,(a,0),method='Nelder-Mead') for a in (-.5,-.25,0,.25,.5)),key=lambda r:r.fun); return axe((0,0,1),best.x[1])@axe((1,0,0),best.x[0])@base,best.x
VISAGES={
 'assaillant':dict(zone=lambda x,y,z,t:t&((y>.876)|((z<-.046)&(y>.834))),flou=9,boite=(.0335,.862,.952,-.03),devant=[((.0005,.9335),(.0152,.8845),.0030,-.0722)],bouche=dict(cx=0,xc=.0262,f=lambda x:.8934+.0196*(abs(x)/.0258)**2.93,pz=-.012,py=.917,zb=-.028,ouv=1,enveloppe=1),yeux=[(.0172,.9262),(-.0172,.9262)],ze=-.0712,r=.0068,oeil=dict(iris=(110,220,150),blanc=(236,232,214),ri=.5),paupiere=(120,78,58),cheveux=(.95,.10),teinte=lambda c:(c[:,0]-c[:,2]>25)&(c.sum(1)<345),coldent=(232,218,176),ndents=16),
 'feminin':dict(bouche=dict(cx=-.006,xc=.0095,f=lambda x:.8868+0*x,pz=-.005,py=.905,zb=-.018,ouv=.8),yeux=[(.0158,.9225),(-.0196,.9225)],ze=-.0412,r=.0068,oeil=dict(iris=(90,150,226),blanc=(240,232,230),ri=.52),paupiere=(214,150,140),cheveux=(.94,.09),zone=lambda x,y,z,t:(t&(y>.838+1.1*np.maximum(0,abs(x)-.04)))|((y>.838+1.1*np.maximum(0,abs(x)-.04))&(np.hypot(x,z-.012)>.044)&((abs(x)>.034)|(z>0))),teinte=lambda c:(c.sum(1)>600)&(c[:,1]>c[:,2]+14)&(c[:,1]>.93*c[:,0]),ndents=12),
 'cuirasse':dict(bouche=dict(cx=0,xc=.0225,f=lambda x:.9015+.0035*np.clip(abs(x)/.02,0,1)**2,pz=.005,py=.925,zb=-.014,ouv=.9),yeux=[(.0186,.9336),(-.0186,.9336)],ze=-.0486,r=.0072,creux=.92,oeil=dict(iris=(252,214,110),blanc=(248,240,212),ri=.4,pupille=.1,noir=(120,70,20)),paupiere=(150,116,82),cheveux=None),
 'colossal':dict(bouche=dict(cx=0,xc=.0195,f=lambda x:.9305+.002*(abs(x)/.02)**2,pz=.004,py=.944,zb=-.012,ouv=1),yeux=[(.0172,.9562),(-.0172,.9562)],ze=-.0325,r=.0060,creux=.95,oeil=dict(iris=(238,236,220),blanc=(150,132,116),ri=.36,pupille=.12),paupiere=(126,42,36),cheveux=None,ndents=14),
 'bestial':dict(bouche=dict(cx=.004,xc=.0118,f=lambda x:.9338+0*x,pz=-.095,py=.945,zb=-.118,ouv=1),yeux=[(.0128,.9535),(-.0058,.9535)],ze=-.1424,r=.0042,oeil=dict(iris=(232,176,70),blanc=(226,212,190),ri=.55),paupiere=(196,166,140),cheveux=None,ndents=12),
# Les modèles offerts comme skins (Config/Skins).
 'samourai':dict(neuf=1,mains=dict(ligne=[(.215,.470),(.197,.450),(.178,.443),(.163,.440)],lateral=(-.088,-.068,-.052,-.036),pouce=[(.186,.500,-.074),(.172,.480,-.084),(.163,.468,-.089),(.155,.462,-.091)]),
  bouche=dict(cx=0,xc=.0165,f=lambda x:.8695+.0085*(abs(x)/.0155)**2.4,pz=-.018,py=.893,zb=-.045,ouv=1,enveloppe=1),yeux=[(.0153,.8990),(-.0162,.8992)],ze=(-.0625,-.0605),r=.0056,creux=.90,menton=.024,oeil=dict(iris=(90,240,205),blanc=(24,52,46),ri=.55,pupille=.12,noir=(8,26,22)),paupiere=(52,40,32),cheveux=None),
 'metal':dict(neuf=1,bouche=dict(cx=-.0064,xc=.0158,f=lambda x:.8816+.0062*(abs(x)/.0147)**2.2,pz=-.006,py=.905,zb=-.012,ouv=1,enveloppe=1),yeux=[(.0064,.9145),(-.0232,.9150)],ze=(-.0385,-.0375),r=.0060,creux=.95,menton=.024,oeil=dict(iris=(255,244,214),blanc=(10,10,12),ri=.42,pupille=.0,noir=(10,10,12)),paupiere=(34,34,38),cheveux=(.965,.09),
  zone=lambda x,y,z,t:t&(y>.835)&~((abs(x+.0075)<.029)&(y<.95)&(z<-.012)),teinte=lambda c:c.sum(1)<150),
 'oni':dict(neuf=1,bouche=dict(cx=.008,xc=.0165,f=lambda x:.8340+.0080*(abs(x)/.0165)**2,pz=.004,py=.857,zb=-.008,ouv=1,enveloppe=1),yeux=[(.0232,.8606),(-.0068,.8606)],ze=(-.0385,-.0370),r=.0058,creux=.93,menton=.026,oeil=dict(iris=(255,58,20),blanc=(58,8,6),ri=.5,pupille=.13,noir=(24,2,2)),paupiere=(74,40,42),cheveux=(.93,.10),
  zone=lambda x,y,z,t:t&(y>.80)&~((abs(x-.008)<.034)&(y<.905)&(z<-.006)),teinte=lambda c:(c.sum(1)<165)&(c[:,0]-c[:,2]<14)),
 'seraphim':dict(neuf=1,ailes=(.062,.088),bouche=dict(cx=.004,xc=.0165,f=lambda x:.8405+.0062*(abs(x)/.0165)**2.4,pz=.006,py=.864,zb=-.004,ouv=1,enveloppe=1),yeux=[(.0172,.8700),(-.0060,.8697)],ze=(-.0300,-.0310),r=.0052,creux=.93,menton=.024,oeil=dict(iris=(255,214,96),blanc=(250,244,226),ri=.46,pupille=.0,noir=(255,250,220)),paupiere=(112,92,78),cheveux=(.92,.10),
  zone=lambda x,y,z,t:t&(y>.70)&(z<.075)&(abs(x)<.09)&~((abs(x-.005)<.024)&(y<.885)&(z<-.006)),teinte=lambda c:(c.sum(1)<215)&(c[:,0]-c[:,2]<34)),
 'violet':dict(neuf=1,ailes=(.066,.092),bouche=dict(cx=.0072,xc=.0098,f=lambda x:.8480+0*x,pz=.012,py=.866,zb=.008,ouv=.85),yeux=[(.0196,.8706),(-.0056,.8710)],ze=(-.0118,-.0150),r=.0052,creux=.93,menton=.022,oeil=dict(iris=(206,110,255),blanc=(26,8,40),ri=.5,pupille=.0,noir=(240,210,255)),paupiere=(44,26,62),cheveux=(.92,.10),gencive=(58,20,66),coldent=(214,200,226),ndents=10,
  zone=lambda x,y,z,t:t&(y>.70)&(z<.07)&(abs(x-.004)<.085)&~((abs(x-.0072)<.028)&(y<.905)&(z<.004)),teinte=lambda c:c.sum(1)<190),
 'marteau':dict(bouche=dict(cx=0,xc=.021,f=lambda x:.889+.004*(abs(x)/.02)**2,pz=.0,py=.91,zb=-.018,ouv=1),yeux=[(.0205,.929),(-.0205,.929)],ze=-.0502,r=.0082,creux=.96,oeil=dict(iris=(236,244,255),blanc=(112,12,20),ri=.34,pupille=.09,noir=(120,10,20)),paupiere=(188,188,204),cheveux=None,gencive=(120,24,30)),
}
def meches(P,T,t,v):
    """Sommets de cheveux : couleur (lissée), hors du visage, plus les mèches qui passent devant (segments)."""
    t=t.copy()
    if 'zone' in v: t=v['zone'](P[:,0],P[:,1],P[:,2],t)
    if 'boite' in v:
        x,y0,y1,z=v['boite']; t[(abs(P[:,0])<x)&(P[:,1]>y0)&(P[:,1]<y1)&(P[:,2]<z)]=False
        for (ax,ay),(bx,by),l,zm in v.get('devant',[]):
            d=np.array([bx-ax,by-ay]); q=P[:,:2]-[ax,ay]; k=np.clip(q@d/(d@d),0,1); t|=(np.linalg.norm(q-k[:,None]*d,axis=1)<l)&(P[:,2]<zm-.0*k)
    return t
def visage(nom,P,O,T,uv,R,tex):
    v=VISAGES[nom]; te=IX['tete']; b=v['bouche']; f=lambda x:b['f'](x-b['cx']); par={}
    # couleur de chaque sommet, pour reconnaître les cheveux
    c=np.zeros((len(P),3)); a=np.asarray(tex.filter(ImageFilter.GaussianBlur(v.get('flou',0))))[...,:3].astype(float); h,w=a.shape[:2]; c[T.reshape(-1)]=a[np.clip((uv.reshape(-1,2)[:,1]*h).astype(int),0,h-1),np.clip((uv.reshape(-1,2)[:,0]*w).astype(int),0,w-1)]
    chev=meches(P,T,v['teinte'](c),v) if v['cheveux'] else np.zeros(len(P),bool)
    ze=np.broadcast_to(np.asarray(v['ze'],float),2)
    if v.get('neuf'):
        O=np.concatenate([O,chev[:,None].astype(float)],1); bz=b['zb']+.014
        P,O,T,uv=affiner(P,O,T,uv,lambda q:abs(q[0]-b['cx'])<b['xc']*1.9 and f(b['cx'])-.034<q[1]<max(y for _,y in v['yeux'])+.012 and q[2]<bz,.0062); chev=O[:,-1]>.99; O=O[:,:-1]
    O=np.concatenate([O,chev[:,None].astype(float)],1)          # colonne provisoire : ce sommet est un cheveu
    ztri=P[T][:,:,2].max(1)
    P,O,T,uv,H,B=fendre(P,O,T,uv,f,b['xc'],b['cx'],b['zb'],f(b['cx'])-.02,f(b['cx']+b['xc'])+.02) if not chev.any() else fendre_sans(P,O,T,uv,f,b,chev)
    chev=O[:,-1]>.5; O=O[:,:-1].copy(); uh=sorted({i for s in H for i in s},key=lambda i:P[i,0]); ub=sorted({i for s in B for i in s},key=lambda i:P[i,0]); assert len(uh)==len(ub)>3,(nom,len(uh),len(ub))
    dx=abs(P[:,0]-b['cx'])/b['xc']; coin=1-sm((dx-.62)/.38); d=f(P[:,0])-P[:,1]
    m=sm(d/.012); bas=np.zeros(len(P),bool); bas[ub]=True; hau=np.zeros(len(P),bool); hau[uh]=True
    m=np.where((d>-1e-6)&(dx<1),np.maximum(m,coin),m); m[bas]=coin[bas]; m[hau]=0
    larg=v.get('menton',.034); m*=sm((b['zb']+.022-P[:,2])/.022)*(1-sm((abs(P[:,0]-b['cx'])-larg)/.012)); m[chev]=0
    dep=O[:,te]*m; O[:,te]-=dep; O[:,IX['machoire']]+=dep; R['machoire']=np.array([b['cx'],b['py'],b['pz']])
    # Cheveux : suivent la tête avec retard, de plus en plus vers la pointe
    if v['cheveux']:
        y0,l=v['cheveux']; g=.85*sm((y0-P[:,1])/l)*chev; tot=O.sum(1); O*=(1-g)[:,None]; O[:,IX['cheveux']]+=g*tot
    R['cheveux']=np.array([0,(v['cheveux'] or (.95,0))[0],R['tete'][2]])
    nP,nO,nT,nU=[P],[O],[T],[uv*MARGE]; n=len(P)
    def ajouter(p,poi,tr,u):
        nonlocal n
        o=np.zeros((len(p),len(NOMS)))
        for k,x in poi.items(): o[:,IX[k]]=x
        nP.append(p); nO.append(o); nT.append(tr+n); nU.append(u[tr]); n+=len(p)
    def nappe(l,k): # triangles d'une nappe de l lignes sur k colonnes
        r=[]
        for i in range(l-1):
            for j in range(k-1): q=i*k+j; r+=[(q,q+k,q+1),(q+1,q+k,q+k+1)]
        return np.array(r)
    # Gorge : une poche fermée derrière les lèvres
    if b.get('enveloppe'):
        gx=b['cx']+np.linspace(-1,1,25)*b['xc']*.985; q=P[uh]; gz=np.array([min([z for z,xx in zip(q[:,2],q[:,0]) if abs(xx-g)<.0035] or [np.interp(g,q[:,0],q[:,2])]) for g in gx]); gz=np.convolve(np.pad(gz,2,'edge'),[.1,.2,.4,.2,.1],'valid')+.0012; L=np.stack([gx,f(gx),gz],1); cu=1-sm((abs(np.linspace(-1,1,25))*.985-.62)/.38)
    else: L=P[uh]; cu=coin[ub]
    k=len(L); x=L[:,0]-b['cx']; e=b['xc']; prof=np.sqrt(np.clip(1-(x/(e*1.02))**2,0,1)); lig=[]; mac=[]; vv=[]; cj=cu
    for dy,dz,ma in ((0,0,0),(.0035,.006,0),(.007,.016,0),(.002,.030,.45),(-.007,.016,1),(-.0035,.006,1),(0,0,1)):
        q=L.copy(); q[:,0]=b['cx']+x*(1-.25*dz/.03); q[:,1]+=dy*prof*b['ouv']; q[:,2]+=dz*(.25+.75*prof)*b['ouv']+(.0004 if dz else 0); lig.append(q); mac.append(ma*cj); vv.append(np.full(k,min(1,dz/.02)))
    p=np.concatenate(lig); ma=np.concatenate(mac); u=zone('gorge',np.tile((x/e+1)/2,len(lig)),np.concatenate(vv)); ajouter(p,{'tete':1-ma,'machoire':ma},nappe(len(lig),k),u)
    # Dents : deux arcs, cachés derrière les lèvres quand la bouche est fermée
    xs=np.linspace(-.93,.93,11); zl=np.interp(b['cx']+xs*e,L[:,0],L[:,2]); hd=.0062*(b['xc']/.02)**.5*b['ouv']; ff=f(b['cx']+xs*e); c1=1-sm((abs(xs)-.62)/.38)
    for haut in (() if b.get('enveloppe') else (1,0)):   # l'Assaillant a déjà ses dents sculptées
        z=zl+.0022+(0 if haut else .0012)+.002*xs**2; y1=ff+hd*(.55 if haut else .3)*np.sqrt(1.05-xs**2); y0=ff-hd*(.42 if haut else .75)*np.sqrt(1.05-xs**2)
        p=np.concatenate([np.stack([b['cx']+xs*e,y1,z],1),np.stack([b['cx']+xs*e*.985,y0,z+.0004],1)]); u=zone('dents_h' if haut else 'dents_b',np.tile((xs+1)/2,2),np.repeat([0.,1.],11))
        ajouter(p,{'tete':1.} if haut else {'machoire':np.tile(c1,2),'tete':1-np.tile(c1,2)},nappe(2,11),u)
    # Yeux et paupières
    r=v['r']; czs=ze+r*v.get('creux',.84); cz=float(czs.mean())
    for cote,(ex,ey),cz in zip('DG',v['yeux'],czs):
        R['oeil'+cote]=np.array([ex,ey,cz]); p=[(0,0,-r)]; 
        for a in (.3,.62,.95,1.3,1.62):
            for j in range(12): t=j/12*2*np.pi; p.append((r*np.sin(a)*np.cos(t),r*np.sin(a)*np.sin(t),-r*np.cos(a)))
        p=np.array(p); tr=[(0,1+j,1+(j+1)%12) for j in range(12)]
        for i in range(4):
            for j in range(12): q=1+i*12+j; s=1+i*12+(j+1)%12; tr+=[(q,q+12,s),(s,q+12,s+12)]
        ajouter(p+R['oeil'+cote],{'oeil'+cote:1.},np.array(tr),zone('oeil'+cote,.5-.5*p[:,0]/r,.5-.5*p[:,1]/r))
    cz=float(czs.mean()); ym=np.mean([y for _,y in v['yeux']]); R['paupieres']=np.array([np.mean([x for x,_ in v['yeux']]),ym,cz]); rp=r*1.09
    for (ex,ey),cz in zip(v['yeux'],czs):
        p=[];u=[]
        for i,ph in enumerate(np.linspace(.62,2.0,6)):
            for j,az in enumerate(np.linspace(-1.35,1.35,9)): p.append((rp*np.sin(az),rp*np.cos(az)*np.sin(ph),-rp*np.cos(az)*np.cos(ph))); u.append((j/8,1-i/5))
        ajouter(np.array(p)+[ex,ey,cz],{'paupieres':1.},nappe(6,9),zone('paupiere',np.array(u)[:,0],np.array(u)[:,1]))
    P=np.concatenate(nP); O=np.concatenate(nO); T=np.concatenate(nT); uv=np.concatenate(nU)
    # Sourcils : la peau au-dessus des yeux
    nb=len(nP[0]); g=np.zeros(len(P))
    for ex,ey in v['yeux']: g[:nb]=np.maximum(g[:nb],np.exp(-(((P[:nb,0]-ex)/(r*2.2))**2+((P[:nb,1]-ey-r*1.9)/(r*1.5))**2))*(P[:nb,2]<ze.max()+.02)*(~chev))
    dep=O[:,te]*.85*g; O[:,te]-=dep; O[:,IX['sourcils']]+=dep; R['sourcils']=np.array([0,ym+r*2,ze.mean()])
    return P,O,T,uv
def fendre_sans(P,O,T,uv,f,b,chev):
    # La mèche qui passe devant la bouche n'est pas coupée
    z=P[:,2].copy(); z[chev]=9; Q=P.copy(); Q[:,2]=z; r=fendre(Q,O,T,uv,f,b['xc'],b['cx'],b['zb'],f(b['cx'])-.02,f(b['cx']+b['xc'])+.02); r[0][:len(P)]=P; return r
def faire(nom,entree,sortie):
    d=np.load(f'{entree}/{nom}.npz'); v=VISAGES[nom]
    if 'mains' in v: d=mains(d,**v['mains'])
    if v.get('neuf'): d=souder(d)
    P,T,uv=d['P'].copy(),d['T'],d['UV'][d['TL']]; O=poids(d); R,bouts=repos(d); infos={}
    if v.get('neuf'): O,T,uv,infos['demeles']=demeler(P,O,T,uv,R,bouts)
    if 'ailes' in v: O,T,uv,infos['peaux enlevees']=ailes(P,O,T,uv,R,bouts,*v['ailes'])
    rot={}
    if nom in ('assaillant','bestial'):
        for c in 'GD':
            s=1 if c=='D' else -1; r1=tourner(R['genou'+c]-R['hanche'+c],(s*.06,-1,0)); r2=tourner(R['cheville'+c]-R['genou'+c],(s*.03,-1,0)); rot['hanche'+c]=r1; rot['genou'+c]=r2
            q,inf=pied_plat(P,O,R,c,.16); rot['cheville'+c]=q; rot['orteil'+c]=q; infos['pied'+c]=inf.round(3).tolist()
        P,R,bouts=deplacer(P,O,R,bouts,rot)
        # Au sol : la semelle la plus basse de chaque pied
        y=np.mean([P[(O[:,IX['cheville'+c]]+O[:,IX['orteil'+c]])>.6][:,1].min() for c in 'GD']); P[:,1]-=y; R={k:v-[0,y,0] for k,v in R.items()}; bouts={k:v-[0,y,0] for k,v in bouts.items()}
        h=P[:,1].max(); P/=h; R={k:v/h for k,v in R.items()}; bouts={k:v/h for k,v in bouts.items()}
        if nom in VISAGES: infos['h']=h
    tex=Image.open(f'{entree}/{nom}_baseColor.png').convert('RGB'); VISAGES[nom]=recaler(nom,h if rot else 1,y if rot else 0)
    P,O,T,uv=visage(nom,P,O,T,uv,R,tex)
    # Quatre os par sommet au plus
    ordre=np.argsort(-O,1)[:,:4]; W=np.take_along_axis(O,ordre,1); W/=W.sum(1,keepdims=True)
    # Flexion des doigts : axe commun (la ligne des phalanges) et angle déjà plié dans le modèle
    axes={}; plie={}
    for c in 'GD':
        dernier='auriculaire1' if np.linalg.norm(R['auriculaire1'+c]-(R['doigts'+c]))>1e-3 else 'annulaire1'
        t=U(R['index1'+c]-R[dernier+c]); s=1 if c=='D' else -1; m=U(R['majeur1'+c]-R['poignet'+c]); t=U(t-m*(t@m)); pa=s*np.cross(t,m); a=U(np.cross(m,pa)); ang=lambda u,v:float(np.arctan2(np.cross(u,v)@a,u@v))
        for q in ('index','majeur','annulaire','auriculaire','pouce'):
            pr=m; ax=a if q!='pouce' else None
            for k in '123':
                n=q+k+c; b=R[q+str(int(k)+1)+c] if k<'3' else bouts[q+'3'+c]; dd=U(b-R[n])
                if q=='pouce': axes[n]=U(np.cross(dd,U(pa-t*.9))); plie[n]=0.
                else: axes[n]=a; plie[n]=ang(pr,dd); pr=dd
    # Rayon de chaque os
    par=dict(OS); ray={}; som=np.argmax(O,1); enf={'bassin':'colonne','buste':'cou'}
    red={i:NOMS.index({'index':'doigts','majeu':'doigts','annul':'doigts','auric':'doigts','pouce':'pouce'}[n[:5]]+n[-1] if n[:-1][-1:]!='2' and n[:-1][-1:]!='3' or n.startswith('pouce') else 'phalange'+n[-1]) for i,n in enumerate(NOMS) if n[:5] in ('index','majeu','annul','auric','pouce') and i>=len(OS)}
    red.update({i:IX['buste'] for i in (IX['claviculeG'],IX['claviculeD'])}); red.update({i:IX['tete'] for i in range(IX['machoire'],len(NOMS))}); som=np.array([red.get(i,i) for i in som])
    for i,(n,_) in enumerate(OS):
        e=enf.get(n) or next((m for m,p in OS if p==n),None); a=R[n]; b=R[e] if e else bouts.get(n,np.array([0,1,0])); q=P[som==i]
        if len(q)<4: ray[n]=.012; continue
        ab=b-a; s=np.clip((q-a)@ab/max(ab@ab,1e-9),0,1); ray[n]=float(np.median(np.linalg.norm(q-(a+s[:,None]*ab),axis=1)))
    bouts['tete']=np.array([0,1,R['tete'][2]]); tn=IX['cou']
    dos=P[(abs(P[:,0])<.02)&(P[:,1]>R['cou'][1]-.01)&(P[:,1]<R['tete'][1]+.01)&(P[:,2]>R['cou'][2])]; nuq=np.array([0,(R['cou'][1]*.45+R['tete'][1]*.55),np.percentile(dos[:,2],60) if len(dos) else R['cou'][2]+.03]); oe=(R['oeilG']+R['oeilD'])/2+[0,0,-.004]
    np.savez(f'{sortie}/{nom}.npz',P=P,T=T,uv=uv,J=ordre,W=W)
    json.dump(dict(repos={n:R[n].round(4).tolist() for n,_ in OS},fins={n:R[n].round(4).tolist() for n,_ in FINS},axes={k:v.round(3).tolist() for k,v in axes.items()},plie={k:round(v,3) for k,v in plie.items()},bouts={k:v.round(4).tolist() for k,v in bouts.items() if k in par},rayons={k:round(v,4) for k,v in ray.items()},oeil=oe.round(4).tolist(),nuque=nuq.round(4).tolist()),open(f'{sortie}/{nom}.json','w'))
    v=VISAGES[nom]; atlas(tex,v).save(f'{sortie}/{nom}_couleur.png')
    for g,x in (('relief','normal'),('rugosite','roughness'),('metal','metallic')):
        f=f'{entree}/{nom}_{x}.png'
        if os.path.exists(f): atlas(Image.open(f),v,g).save(f'{sortie}/{nom}_{g}.png')
    print(nom,len(P),len(T),infos,'nuque',nuq.round(3),'rayons',{k:round(x,3) for k,x in ray.items() if k[-1]!='G'})
def recaler(nom,h,y):
    # Les mesures du visage ont été prises avant le redressement des jambes
    v=dict(VISAGES[nom]); b=dict(v['bouche'])
    if h==1 and y==0: return v
    g=lambda k:(k-y)/h
    f0=b['f']; b['f']=lambda x:(f0(x*h)-y)/h; b['cx']/=h; b['xc']/=h; b['pz']/=h; b['zb']/=h; b['py']=g(b['py']); v['bouche']=b; v['yeux']=[(a/h,g(c)) for a,c in v['yeux']]; v['ze']/=h; v['r']/=h
    if v['cheveux']: v['cheveux']=(g(v['cheveux'][0]),v['cheveux'][1]/h)
    return v
if __name__=='__main__':
    os.makedirs(sys.argv[2],exist_ok=True)
    for n in sys.argv[3:] or list(VISAGES): faire(n,sys.argv[1],sys.argv[2])
