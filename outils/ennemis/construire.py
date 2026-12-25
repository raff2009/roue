# Fabrique les titans ennemis : 8 corps, 10 têtes, 7 coiffures, une peau, un seul squelette.
# Usage : MAKEHUMAN=dossier/data python3 construire.py dossier_sortie
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.path.insert(1,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../squelette'))
import numpy as np, bpy
from corps import *; from visages import *
OS=[('bassin',None),('colonne','bassin'),('buste','colonne'),('cou','buste'),('tete','cou')]
for c in 'GD': OS+=[(f'epaule{c}','buste'),(f'coude{c}',f'epaule{c}'),(f'poignet{c}',f'coude{c}'),(f'doigts{c}',f'poignet{c}'),(f'phalange{c}',f'doigts{c}'),(f'pouce{c}',f'poignet{c}')]
for c in 'GD': OS+=[(f'hanche{c}','bassin'),(f'genou{c}',f'hanche{c}'),(f'cheville{c}',f'genou{c}'),(f'orteil{c}',f'cheville{c}')]
NOMS=[n for n,_ in OS]; PAR=dict(OS)
TETE=[('cou',None),('tete','cou'),('machoire','tete'),('oeilG','tete'),('oeilD','tete'),('paupieres','tete'),('sourcils','tete')]; NT=[n for n,_ in TETE]
TOUS=NOMS+['claviculeG','claviculeD']+NT[2:]; IT={n:i for i,n in enumerate(TOUS)}
V0,VT,G=base(); NV=len(V0)
sm=lambda t:(lambda t:t*t*(3-2*t))(np.clip(t,0,1)); U=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
def poids():
    O=np.zeros((NV,len(TOUS)))
    for n,l in squelette()[1].items():
        i=np.array([a for a,_ in l],int); w=np.array([b for _,b in l],float); np.add.at(O[:,IT[vers(n)]],i,w)
    return O/np.maximum(O.sum(1,keepdims=True),1e-9)
O=poids()
def joints(P):
    t=tetes(P); m=lambda l,k=0:np.mean([t[x][k] for x in l],0); J={}
    J.update(bassin=t['spine05'][0],colonne=t['spine04'][1],buste=t['spine02'][0],cou=t['neck01'][0],tete=t['head'][0],machoire=t['jaw'][0])
    for s,c in (('L','G'),('R','D')):
        f=[f'finger{d}' for d in (2,3,4,5)]
        J.update({f'epaule{c}':t[f'upperarm01.{s}'][0],f'coude{c}':t[f'lowerarm01.{s}'][0],f'poignet{c}':t[f'wrist.{s}'][0],f'doigts{c}':m([f'{x}-1.{s}' for x in f]),f'phalange{c}':m([f'{x}-2.{s}' for x in f]),f'pouce{c}':t[f'finger1-1.{s}'][0],
          f'hanche{c}':t[f'upperleg01.{s}'][0],f'genou{c}':t[f'lowerleg01.{s}'][0],f'cheville{c}':t[f'foot.{s}'][0],f'orteil{c}':m([f'toe{d}-1.{s}' for d in (1,2,3,4,5)]),f'oeil{c}':t[f'eye.{s}'][0]})
        J.update({f'B:phalange{c}':m([f'{x}-3.{s}' for x in f],1),f'B:pouce{c}':t[f'finger1-3.{s}'][1],f'B:orteil{c}':m([f'toe{d}-{3 if d>1 else 2}.{s}' for d in (1,2,3,4,5)],1)})
    return J
# Tête de référence : toutes les têtes et tous les cous se raccordent dessus.
S0=tourner(deformer(macro(muscle=.5,poids=.42))); J0=joints(S0); BODY=np.array(sorted({i for f in G['body'] for i,_ in f})); H0=S0[BODY,1].max()-S0[BODY,1].min(); HAUT=S0[BODY,1].max()
CY=J0['cou'][1]+.62*(J0['tete'][1]-J0['cou'][1])            # hauteur de la coupe tête / corps
incl=lambda P:P[:,1]-.30*(P[:,2]-J0['cou'][2])                  # la coupe suit la pente du cou
YC=CY
COUCHE=incl(S0)
def coudre(P,ech,ancre):
    """Le cou rejoint exactement celui de la tête de référence, posée au bout du cou."""
    T=(S0-J0['tete'])*ech+ancre; w=sm(1-(YC-COUCHE)/(.052*H0)); w[BODY]*=1; w=w*(O[:,[IT[n] for n in ('cou','tete','buste','machoire','claviculeG','claviculeD')]].sum(1)>.5); w[COUCHE>=YC-1e-9]=np.where(S0[COUCHE>=YC-1e-9][:,1]>J0['cou'][1],1,0)
    return P+(T-P)*w[:,None]
def etirer(P,J,prop):
    """Allonge ou épaissit chaque membre le long de son os."""
    suite={'epaule':'coude','coude':'poignet','poignet':'doigts','hanche':'genou','genou':'cheville','cheville':'orteil'}
    N=dict(J); K={}
    for c in 'GD':
        for a,b in (('epaule','coude'),('coude','poignet'),('poignet','doigts'),('hanche','genou'),('genou','cheville'),('cheville','orteil')):
            L,R=prop.get(a,(1,1)); K[a+c]=(L,R)
            for q in ([b,'pouce'] if a=='poignet' else [b]): N[q+c]=N[a+c]+(J[q+c]-J[a+c])*(L if a not in('poignet','cheville') else 1)*(R if a in('poignet','cheville') else 1)
        N['phalange'+c]=N['doigts'+c]+(J['phalange'+c]-J['doigts'+c])*prop.get('poignet',(1,1))[1]
    out=np.zeros_like(P); tot=np.zeros(len(P))
    for n in TOUS:
        w=O[:,IT[n]]; m=w>0
        if not m.any(): continue
        q=P[m]; b=n[:-1]; c=n[-1:]
        if n in K:
            L,R=K[n]; d=q-J[n]
            if b in('poignet','cheville'): r=N[n]+d*R
            else: a=U(J[suite[b]+c]-J[n]); l=(d@a)[:,None]*a; r=N[n]+l*L+(d-l)*R
        elif b in('doigts','phalange','pouce'): r=N[n]+(q-J[n])*prop.get('poignet',(1,1))[1]
        elif b=='orteil': r=N[n]+(q-J[n])*prop.get('cheville',(1,1))[1]
        else: r=q+(N[n]-J[n] if n in J else 0)
        out[m]+=w[m,None]*r; tot[m]+=w[m]
    ok=tot>.5; Q=P.copy(); Q[ok]=out[ok]/tot[ok,None]
    s=prop.get('poignet',(1,1))[1]; z=prop.get('cheville',(1,1))[1]
    for c in 'GD':
        for k,r in (('phalange',s),('pouce',s),('orteil',z)): N['B:'+k+c]=N[k+c]+(J['B:'+k+c]-J[k+c])*r
    return Q,N
def mannequin(P,J):
    """Le bas du corps devient totalement lisse, comme un mannequin de vitrine : aucun détail, aucun trou."""
    E=np.array(sorted({tuple(sorted((a[0],b[0]))) for q in G['body'] for a,b in zip(q,q[1:]+q[:1])})); hy=.5*(J['hancheG'][1]+J['hancheD'][1]); n=np.bincount(E.ravel(),minlength=len(P))+1e-9
    k=sm((hy+.045-P[:,1])/.035)*sm((P[:,1]-hy+.072)/.045)*sm((.088-abs(P[:,0]))/.035); P=P.copy()
    for _ in range(34):
        m=np.zeros_like(P); np.add.at(m,E[:,0],P[E[:,1]]); np.add.at(m,E[:,1],P[E[:,0]]); P+=(.5*k*(n>.5))[:,None]*(m/n[:,None]-P)
    return P
def corps(nom):
    d=CORPS[nom]; P=tourner(deformer(d['regl'])); J=joints(P); P,J=etirer(P,J,d['prop']); P=coudre(P,d['tete'],J['tete']); J['cou']=(J0['cou']-J0['tete'])*d['tete']+J['tete']   # même articulation du cou pour la tête et pour le corps
    lo=P[BODY,1].min(); h=P[BODY,1].max()-lo; f=lambda p:(p-[0,lo,0])/h; P=f(P); J={k:f(v) for k,v in J.items()}; return mannequin(P,J),J,d['tete']*H0/h
# Peau du crâne sous les cheveux : la même pour toutes les têtes, pour que toutes les coiffures aillent à tout le monde.
def crane(): 
    q=(S0-J0['tete'])/H0; ligne=.0615+.20*np.clip(-q[:,2]-.028,-.5,.03)-1.05*np.clip(q[:,2]-.004,0,.09); return sm((q[:,1]-ligne+.004)/.010)
def tete(nom):
    d=VISAGES[nom]; r=d['regl']; P=tourner(deformer(r)); J=joints(P)
    if 'cote' in d:                                                     # sourire d'un seul côté
        Q=tourner(deformer({'E:mouth-corner-puller':d['cote'],'E:mouth-upward-retraction':.35}))-tourner(V0); P=P+Q*sm((P[:,:1]-J['tete'][0])/.12+.35)
    if 'travers' in d: w=O[:,IT['machoire']][:,None]; t=d['travers']*H0; P=P+w*[t,0,0]; a=np.radians(5); c=J['machoire']; R=np.array([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]]); P=P+w*((P-c)@R.T+c-P)
    P=P-J['tete']+J0['tete']; k=J0['tete']-J['tete']; J={a:b+k for a,b in J.items()}
    w=np.maximum(sm((YC+.030*H0-COUCHE)/(.026*H0)),crane()*(O[:,IT['tete']]+O[:,IT['sourcils']]>.5)); P=P+(S0-P)*w[:,None]
    f=lambda p:(p-J0['tete'])/H0; return f(P),{k:f(v) for k,v in J.items()}
# ------------------------------------------------------------------ alléger un maillage en gardant peau et os
def alleger(P,F,UVf,W,cible,garder=None):
    """F : faces (listes de sommets). UVf : coordonnées par coin. W : poids. garder : sommets intouchables."""
    bpy.ops.wm.read_factory_settings(use_empty=True); m=bpy.data.meshes.new('m'); m.from_pydata(P.tolist(),[],[list(map(int,f)) for f in F]); m.update(); o=bpy.data.objects.new('o',m); bpy.context.scene.collection.objects.link(o)
    l=m.uv_layers.new(name='u'); l.data.foreach_set('uv',np.concatenate([np.asarray(u,float).reshape(-1,2) for u in UVf]).ravel())
    for k in range(W.shape[1]):
        vg=o.vertex_groups.new(name=str(k)); q=W[:,k]
        for v in np.nonzero(q>.001)[0]: vg.add([int(v)],float(q[v]),'REPLACE')
    vg=o.vertex_groups.new(name='prot'); g=np.ones(len(P)) if garder is None else 1-garder
    for v in range(len(P)): vg.add([v],float(g[v]),'REPLACE')
    t=o.modifiers.new('t','TRIANGULATE'); nt=sum(len(f)-2 for f in F); dd=o.modifiers.new('d','DECIMATE'); dd.ratio=min(1,cible/nt); dd.vertex_group='prot'; dd.vertex_group_factor=1.; dd.use_collapse_triangulate=True
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); n=len(m.vertices); P2=np.empty(n*3); m.vertices.foreach_get('co',P2); T=np.empty(len(m.loops),int); m.loops.foreach_get('vertex_index',T); u=np.empty(len(m.loops)*2); m.uv_layers[0].data.foreach_get('uv',u)
    W2=np.zeros((n,W.shape[1]))
    for v in m.vertices:
        for q in v.groups:
            if q.group<W.shape[1]: W2[v.index,q.group]=q.weight
    return P2.reshape(-1,3),T.reshape(-1,3),u.reshape(-1,3,2),W2/np.maximum(W2.sum(1,keepdims=True),1e-9)
def prendre(faces,P,W,uvf=None):
    """Garde ces faces et renumérote les sommets."""
    ids=sorted({i for f in faces for i,_ in f}); r={a:b for b,a in enumerate(ids)}; F=[[r[i] for i,_ in f] for f in faces]; uvf=uvf or (lambda u:u); return P[ids],F,[uvf(VT[[u for _,u in f]]) for f in faces],W[ids],np.array(ids)
def quatre(W): 
    k=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,k,1); w[w<.02]=0; return k,w/w.sum(1,keepdims=True)
def reduire(cols):
    """Poids ramenés aux os gardés."""
    W=np.zeros((NV,len(cols)))
    for n in TOUS:
        m=n
        while m not in cols: m={'claviculeG':'buste','claviculeD':'buste','machoire':'tete','oeilG':'tete','oeilD':'tete','paupieres':'tete','sourcils':'tete'}.get(m) or (PAR.get(m) if m in PAR and cols!=NT else 'cou')
        W[:,cols.index(m)]+=O[:,IT[n]]
    return W/np.maximum(W.sum(1,keepdims=True),1e-9)
WC,WT=reduire(NOMS),reduire(NT)
centre=lambda f:np.mean([COUCHE[i] for i,_ in f]); haut=lambda f:np.mean([S0[i,1] for i,_ in f])>J0['cou'][1]
FT=[f for f in G['body'] if centre(f)>YC and haut(f)]; FC=[f for f in G['body'] if not(centre(f)>YC and haut(f))]
st={i for f in FT for i,_ in f}; sc={i for f in FC for i,_ in f}; ANNEAU=st&sc
RT=[f for f in FC if any(i in ANNEAU for i,_ in f)]; RC=[f for f in FT if any(i in ANNEAU for i,_ in f)]   # une bande cachée de chaque côté de la coupe
def rentrer(P,ids,bande):
    """Les sommets de la bande cachée passent sous la peau."""
    m=np.array([i in bande and i not in ANNEAU for i in ids]); q=P.copy(); r=q[m]-[0,0,np.mean(P[[i in ANNEAU for i in ids]][:,2])]; q[m]-=U(r*[1,0,1])*.0022; return q
# Autour de la coupe, le corps et la tête suivent exactement les mêmes os : le raccord reste fermé quand le cou plie.
_b=np.array(sorted({i for f in RT+RC for i,_ in f}))
WC[_b]=0; WC[_b,NOMS.index('cou')]=WT[_b][:,[NT.index(x) for x in NT if x!='tete']].sum(1); WC[_b,NOMS.index('tete')]=WT[_b,NT.index('tete')]
WT[_b]=0; WT[_b,0]=WC[_b,NOMS.index('cou')]; WT[_b,1]=WC[_b,NOMS.index('tete')]
def ventre(P,J,W):
    """Ajoute l'os du ventre : seul le devant du ventre le suit, il ballotte en marchant."""
    y=.42*J['bassin'][1]+.58*J['buste'][1]; tr=(abs(P[:,1]-y)<.03)&(abs(P[:,0])<.03); av=P[tr][:,2].min(); zc=J['colonne'][2]
    k=.9*np.exp(-((P[:,1]-y)/.052)**2)*sm((zc-P[:,2])/max(zc-av,1e-3))*np.exp(-(P[:,0]/.085)**2)*(W[:,[NOMS.index(x) for x in('bassin','colonne','buste')]].sum(1)>.6)
    return np.concatenate([W*(1-k[:,None]),k[:,None]],1),np.array([0,y,.5*(zc+av)])
LEGERS=[n for n in NOMS if n[:-1] not in('doigts','phalange','pouce')]   # os gardés de loin : pas de doigts
def sans_doigts(W):
    R_=np.zeros((len(W),len(LEGERS)))
    for i,n in enumerate(NOMS):
        while n not in LEGERS: n=PAR[n]
        R_[:,LEGERS.index(n)]+=W[:,i]
    return R_
if __name__=='__main__':
    from cheveux import coiffures
    S=sys.argv[1]; os.makedirs(S,exist_ok=True); rigs={}
    import textures as tx
    for n in ORDRE:
        P,J,ech=corps(n); fa=FC+RC; Q,F,uv,W,ids=prendre(fa,P,WC); bande={i for f in RC for i,_ in f}; Q=rentrer(Q,ids,bande); an=np.array([i in ANNEAU or i in bande for i in ids],float)
        fin=O[ids][:,[IT[x+c] for x in ('doigts','phalange','pouce') for c in 'GD']].sum(1); prot=np.maximum(an,.55*(fin>.4)*0)
        for niv,c in (('pres',5200),('moyen',1500)): p,t,u,w=alleger(Q,F,uv,W,c,prot); w=ventre(p,J,w)[0] if niv=='pres' else sans_doigts(w); k,q=quatre(w); np.savez(f'{S}/corps_{n}_{niv}.npz',P=p,T=t,uv=u,J=k,W=q); print(n,niv,len(p),len(t))
        E,F2,u2,W2,_=prendre(G['body'],P,WC); p,t,u,w=alleger(E,F2,u2,W2,620); k,q=quatre(sans_doigts(w)); np.savez(f'{S}/corps_{n}_loin.npz',P=p,T=t,uv=u,J=k,W=q)
        som=np.argmax(WC,1); ray={}; enf={'bassin':'colonne','buste':'cou'}; bouts={k[2:]:v for k,v in J.items() if k[:2]=='B:'}; bouts['tete']=np.array([0,1,J['tete'][2]])
        for x,_ in OS:
            e=enf.get(x) or next((m for m,p_ in OS if p_==x),None); a,b=J[x],J[e] if e else bouts[x]; q=P[BODY][som[BODY]==NOMS.index(x)]
            if len(q)<4: ray[x]=.012; continue
            ab=b-a; s=np.clip((q-a)@ab/max(ab@ab,1e-9),0,1); ray[x]=float(np.median(np.linalg.norm(q-(a+s[:,None]*ab),axis=1)))
        dos=P[BODY]; dos=dos[(abs(dos[:,0])<.012)&(abs(dos[:,1]-(J['cou'][1]*.4+J['tete'][1]*.6))<.012)&(dos[:,2]>J['cou'][2])]; nq=np.array([0,J['cou'][1]*.4+J['tete'][1]*.6,dos[:,2].max()])
        oe=(J0['oeilG']+J0['oeilD'])/2; oe=(oe-J0['tete'])/H0*ech+J['tete']+[0,0,-.012*ech]
        rigs[n]=dict(ventre=ventre(P,J,WC)[1].round(4).tolist(),dos=CORPS[n].get('dos',0),repos={x:J[x].round(4).tolist() for x in NOMS},bouts={k:v.round(4).tolist() for k,v in bouts.items()},rayons={k:round(v,4) for k,v in ray.items()},oeil=oe.round(4).tolist(),nuque=nq.round(4).tolist(),tete=round(float(ech),4))
    vis={}
    for n in ORDRE_V:
        P,J=tete(n); fa=FT+RT; Q,F,uv,W,ids=prendre(fa,P,WT,tx.uv_tete); bande={i for f in RT for i,_ in f}; an=np.array([i in ANNEAU or i in bande for i in ids],float); Q=rentrer(Q,ids,bande)
        yx=(J['oeilG']+J['oeilD'])/2; bou=np.mean(P[[i for f in G['helper-upper-teeth'] for i,_ in f]],0); d=np.minimum(np.linalg.norm((Q-[0,bou[1],bou[2]])/[1.6,1.1,1.5],axis=1),np.minimum(*[np.linalg.norm(Q-J['oeil'+c]-[0,.002,-.012],axis=1) for c in 'GD'])); pr=np.maximum(np.maximum(an,.88*(1-sm((d-.012)/.022))),.62*(O[ids][:,IT['tete']]>.5)*(Q[:,1]>.03))
        a=alleger(Q,F,uv,W,2750,pr); PP,TT,UU,WW=[a[0]],[a[1]],[a[2]],[a[3]]; k=len(a[0])
        for gr,os_,f_uv in (('helper-l-eye','oeilG',tx.uv_oeil),('helper-r-eye','oeilD',tx.uv_oeil),('helper-upper-teeth','tete',tx.uv_dents),('helper-lower-teeth','machoire',tx.uv_dents),('helper-tongue','machoire',tx.uv_langue)):
            q,f,_,w,idd=prendre(G[gr],P,WT); u=f_uv(q,J[os_] if 'eye' in gr else None,VISAGES[n].get('oeil',.36),gr); tri=[(x[0],x[a],x[a+1]) for x in f for a in range(1,len(x)-1)]
            w=np.zeros((len(q),len(NT))); w[:,NT.index(os_)]=1
            if 'eye' in gr: dv=q-J[os_]; av=dv[:,2]<.25*np.linalg.norm(dv,axis=1).max(); tri=[t for t in tri if av[list(t)].all()]
            if 'tongue' in gr: q2,t2,u2,w2=alleger(q,f,[u[x] for x in f],w,70); PP.append(q2);TT.append(t2+k);UU.append(u2);WW.append(w2); k+=len(q2); continue
            t2=np.array(tri); PP.append(q); TT.append(t2+k); UU.append(u[t2]); WW.append(w); k+=len(q)
        p,t,u,w=np.concatenate(PP),np.concatenate(TT),np.concatenate(UU),np.concatenate(WW); kk,q=quatre(w); np.savez(f'{S}/tete_{n}_pres.npz',P=p,T=t,uv=u,J=kk,W=q)
        # De loin : mêmes traits, bien moins de triangles, sans os du visage
        a=alleger(Q,F,uv,W,820,np.maximum(np.maximum(an,.8*(d<.03)),.72*(O[ids][:,IT['tete']]>.5)*(Q[:,1]>.055))); pp=[a[0]]+PP[1:5]; tt,k=[a[1]],len(a[0]); uu=[a[2]]+UU[1:5]
        for i in range(1,5): d0=TT[i]-TT[i].min(); d0=d0[:len(d0)]; tt.append(d0+k); k+=len(PP[i])
        ww=np.zeros((k,2)); ww[:len(a[0]),0]=a[3][:,0]; ww[:,1]=1-ww[:,0]; tt=np.concatenate(tt); uu=np.concatenate(uu); pp=np.concatenate(pp); garde=np.ones(len(tt),bool); garde[len(a[1]):]=(np.arange(len(tt)-len(a[1]))%1==0); kk=np.tile([0,1,0,0],(k,1)); q=np.concatenate([ww,np.zeros((k,2))],1); np.savez(f'{S}/tete_{n}_loin.npz',P=pp,T=tt,uv=uu,J=kk,W=q); lt=len(tt)
        # Angle qui ferme les paupières, mesuré autour du centre de l'œil
        c=J['oeilD']; lid=P[BODY][O[BODY,IT['paupieres']]>.6]; lid=lid[np.linalg.norm(lid-c,axis=1)<.03]; an_=np.degrees(np.arctan2(lid[:,1]-c[1],-(lid[:,2]-c[2]))); ferme=float(np.clip(np.percentile(an_,4)+26,14,62)) if len(lid) else 34
        J['paupieres']=yx; J['sourcils']=yx+[0,.016,-.012]; vis[n]=dict(repos={x:(J[x] if x!='cou' else (J0['cou']-J0['tete'])/H0).round(4).tolist() for x in NT},ferme=round(np.radians(ferme),3)); print(n,len(p),len(t),lt,'paupières',round(ferme))
    for niv in ('pres','loin'):
        for n,(p,t,u) in coiffures(S0,J0,H0,O,IT,G,crane(),niv=='loin').items(): np.savez(f'{S}/cheveux_{n}_{niv}.npz',P=p,T=t,uv=u); print('cheveux',n,niv,len(p),len(t))
    json.dump(dict(corps=rigs,tetes=vis),open(f'{S}/rigs.json','w'))
