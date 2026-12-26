# Enlève les petits blocs soudés aux avant-bras du Titan Assaillant : ils ne reviennent qu'avec sa capacité « Mains durcies ».
# L'avant-bras est refait en peau lisse, à la même forme et de la même couleur, entre le coude et la main. Appelé par mains.py.
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import distance_transform_edt,binary_dilation
import mains as M, mains_modele as MM
from titans import NOMS,IX
NT,NH=40,26 # facettes autour du bras, et le long
def rayons(q,cot,larg=.16):
    """Rayon du bras sous les blocs, dans chaque direction et à chaque hauteur. q : angle, hauteur, rayon des points de la surface."""
    th=np.linspace(-np.pi,np.pi,NT,endpoint=False); hs=np.linspace(0,1,NH); R=np.zeros((NH,NT))
    for a,h in enumerate(hs):
        dh=np.abs(q[:,1]-h)
        for b,t in enumerate(th):
            da=np.abs((q[:,0]-t+np.pi)%(2*np.pi)-np.pi); s=(dh<.07)&(da<larg*1.6); k=1
            while s.sum()<25: k+=1; s=(dh<.07*k)&(da<larg*1.6*k)
            R[a,b]=np.quantile(q[s,2],.12 if np.cos(t-cot)>.25 else .5)
    for _ in range(6): # adoucir, en gardant les deux bouts
        S=(np.roll(R,1,1)+np.roll(R,-1,1)+2*R)/4; S[1:-1]=(S[:-2]+S[2:]+2*S[1:-1])/4; R=S
    return th,hs,R
def pieds_clairs(P,O,T,uv,IM):
    """La peinture noire sous les pieds devient une peau un peu plus foncée que la jambe."""
    from scipy.ndimage import gaussian_filter
    for c in 'GD':
        f=np.nonzero((M.poids_de(O,['cheville'+c,'orteil'+c])[T]>.5).all(1))[0]; j=np.nonzero((M.poids_de(O,['genou'+c])[T]>.6).all(1))[0]; C=M.surface(P,T,uv,9000,IM['couleur'],j,3)[2]; lu=C@[.3,.6,.1]; te=np.median(C[lu>np.quantile(lu,.5)],0)*.80
        img=np.zeros((M.COTE,M.COTE,1)); num=np.full((M.COTE,M.COTE),-1); M.remplir(uv[f]*M.COTE,np.zeros((len(f),3,1)),np.arange(len(f)),img,num); s=num>=0; x=IM['couleur']; mx,mn=x.max(-1),x.min(-1); g=((mx<.36)&(mx-mn<.11)).astype(float)*s; w=np.clip(gaussian_filter(g,2)/np.maximum(gaussian_filter(s.astype(float),2),1e-3)*1.25,0,1)*s
        gr=gaussian_filter(mx,6); neuf=te*np.clip(.62+.55*(mx/np.maximum(gr,.03)-.45),.55,1.15)[...,None]; x[:]=x*(1-w[...,None])+neuf*w[...,None]
def enlever(P,O,T,uv,IM,j):
    COTE=M.COTE; IM={g:x.copy() for g,x in IM.items()}; pieds_clairs(P,O,T,uv,IM); P0,O0,T0,uv0=P,O,T,uv; neufs=[]
    for c in 'GD':
        R_,W,F,l=M.reperes(j,P0,O0,c); C=np.array(j['repos']['coude'+c]); ax=MM.U(W-C); L=np.linalg.norm(W-C); dos=-F[:,2]; e1=MM.U(dos-ax*(dos@ax)); e2=np.cross(ax,e1); a0,a1=.22*L,L+.42*l # du haut des blocs jusque dans la paume : la main neuve se coud dedans
        bras=M.poids_de(O0,[n for n in NOMS if n[-1]==c and n[:-1].rstrip('123') in ('epaule','coude','poignet','doigts','phalange','pouce','index','majeur','annulaire','auriculaire')])>.5; f=np.nonzero(bras[T0].all(1))[0]; S=M.surface(P0,T0,uv0,90000,IM['couleur'],f,4)
        # l'axe suit le centre du bras, tranche par tranche
        h=(S[0]-C)@ax; g=np.linspace(a0,a1,9); cen=np.array([[np.mean(np.quantile((S[0][np.abs(h-x)<.012]-C)@e,[.03,.97])) for e in (e1,e2)] for x in g]); cen[:,0]-=.0015; ce=lambda x:np.stack([np.interp(x,g,np.convolve(np.pad(cen[:,k],1,'edge'),[.25,.5,.25],'valid')) for k in (0,1)],-1)
        s=(h>a0-.02)&(h<a1+.004); y=S[0][s]-C; hh=h[s]; k=ce(hh); u,v=y@e1-k[:,0],y@e2-k[:,1]; q=np.stack([np.arctan2(v,u),(hh-a0)/(a1-a0),np.hypot(u,v)],1); poing=(hh>L+.12*l); q=q[~poing]
        th,hs,R=rayons(q,0.); H=a0+hs*(a1-a0); K=ce(H); G=C+H[:,None,None]*ax+(K[:,0,None]+R*np.cos(th))[...,None]*e1+(K[:,1,None]+R*np.sin(th))[...,None]*e2
        # couper le bras d'origine juste au-dessus des blocs, coudre le premier anneau
        zone=bras[T].all(1) if len(T)==len(T0) else (M.poids_de(O,[n for n in NOMS if n[-1]==c and n[:-1].rstrip('123') in ('epaule','coude','poignet','doigts','phalange','pouce','index','majeur','annulaire','auriculaire')])>.5)[T].all(1)
        zone&=((P[T].mean(1)-C)@ax)>-.1*L
        o=C+ax*(a0-.0012); P,O,T,uv,sur,_=M.couper(P,O,T,uv,zone,o,ax); lt,_b=M.boucle(P,T,sur,None,e1,e2); ct=P[lt].mean(0); n0=len(P)
        # près de la coupe, le tour est exactement celui du bras
        gt=M.polaire(P,lt,ct,e1,e2)
        for a in range(5):
            w=1-M.sm(a/5); p=G[a]; m=p.mean(0); r=np.interp(np.arctan2((p-m)@e2,(p-m)@e1),gt[0],gt[1]); d=MM.U((p-m)-((p-m)@ax)[:,None]*ax); G[a]=p*(1-w)+w*(ct+ax*(H[a]-(ct-C)@ax)+d*r[:,None])
        w=np.zeros((NH*NT,len(NOMS))); t=np.repeat(H,NT); k=M.sm((t-(L-.030))/.050); w[:,IX['coude'+c]]=1-k; w[:,IX['poignet'+c]]=k; ar=cKDTree(P0[bras]); i=ar.query(G.reshape(-1,3),k=6)[1]; near=O0[bras][i].mean(1); k2=M.sm(np.repeat(np.arange(NH),NT)/6)[:,None]; w=near*(1-k2)+w*k2
        P=np.concatenate([P,G.reshape(-1,3)]); O=np.concatenate([O,w]); ix=lambda a,b:n0+a*NT+b%NT; tt=[]; tu=[]
        for a in range(NH-1):
            for b in range(NT): # la texture : le bras déroulé, coupé en deux dessous
                x0,x1=b,b+1; qd=((ix(a,b),(x0,a)),(ix(a,b+1),(x1,a)),(ix(a+1,b+1),(x1,a+1)),(ix(a+1,b),(x0,a+1))); 
                for z in ((0,1,2),(0,2,3)): tt.append([qd[i][0] for i in z]); tu.append([qd[i][1] for i in z])
        tt=np.array(tt); tu=np.array(tu,float); nb=np.cross(P[tt[:,1]]-P[tt[:,0]],P[tt[:,2]]-P[tt[:,0]]); 
        if (nb*(P[tt].mean(1)-G.reshape(-1,3).mean(0))).sum()<0: tt=tt[:,::-1]; tu=tu[:,::-1]
        bd=M.recoudre(P,lt,[ix(0,b) for b in range(NT)],ct,e1,e2); q_=np.array(bd); nb=np.cross(P[q_[:,1]]-P[q_[:,0]],P[q_[:,2]]-P[q_[:,0]]); bd=[x[::-1] for x in bd] if (nb*(P[q_].mean(1)-ct)).sum()<0 else bd
        an=lambda i:(np.arctan2((P[i]-ct)@e2,(P[i]-ct)@e1)+np.pi)/(2*np.pi)*NT; ub=[]
        for x in bd:
            y=np.array([an(i) if i<n0 else float(i-n0) for i in x]); y=np.where(y-y.min()>NT/2,y-NT,y); ub.append([(max(v,0),0.) for v in y])
        tour=float(2*np.pi*R.mean()); ech=np.array([tour/NT,(a1-a0)/(NH-1)]); neufs.append(dict(c=c,T=np.concatenate([tt,np.array(bd)]),u=np.concatenate([tu,np.array(ub)])*ech,F=(C,ax,e1,e2,L,l),S=S,nb=len(tt)))
    # ---- place et couleurs
    # l'ancienne peau des bras et des mains libère sa place ; chaque avant-bras se range en quatre bandes
    occ=np.full((COTE,COTE),-1); M.remplir(uv*COTE,np.zeros((len(T),3,1)),np.zeros(len(T),int),np.zeros((COTE,COTE,1)),occ); occ=binary_dilation(occ>=0); morc=[]; cle=[]; dens=1000
    NB=5
    for k,n in enumerate(neufs):
        larg=np.ptp(n['u'][:,:,0])/NB; n['mo']=np.clip((n['u'][:,:,0].mean(1)/larg).astype(int),0,NB-1)
        for i in range(NB): morc.append(n['u'][n['mo']==i]*dens); cle.append((k,i))
    r=M.ranger(occ,morc); assert r,'pas de place pour les avant-bras'; IM={g:x.copy() for g,x in IM.items()}; neuf=np.zeros((COTE,COTE),bool)
    for k,n in enumerate(neufs):
        px=np.empty_like(n['u'])
        for (kk,i),m,(rot,ec,dec) in zip(cle,morc,r):
            if kk!=k: continue
            tour=lambda x:x if rot==0 else np.stack([-x[...,1],x[...,0]],-1) if rot==1 else -x if rot==2 else np.stack([x[...,1],-x[...,0]],-1)
            px[n['mo']==i]=tour(m*ec)-np.floor(tour(m*ec).reshape(-1,2).min(0))+3+dec
        c=n['c']; C,ax,e1,e2,L,l=n['F']; N=MM.normales(P,n['T'].tolist()); img=np.zeros((COTE,COTE,6)); num=np.full((COTE,COTE),-1); M.remplir(px,np.concatenate([P[n['T']],N[n['T']]],-1),np.arange(len(px)),img,num); s=num>=0; x=img[s]; p,no=x[:,:3],MM.U(x[:,3:])
        Sp,Sn,Sc=n['S']; mx,mn=Sc.max(1),Sc.min(1); gris=((mx-mn)/np.maximum(mx,.02)<.27)|(mx<.24); h=(Sp-C)@ax; dd,ii=cKDTree(Sp).query(p,k=40); w=1/(dd+.002)**2; g=(w*gris[ii]).sum(1)/w.sum(1); hp=(p-C)@ax
        # là où étaient les blocs et la peinture grise : la peau de sa cuisse ; ailleurs, sa couleur d'origine
        g=np.maximum(M.sm((g-.10)/.22),M.sm((hp-.62*L)/(.22*L)),M.sm((np.cos(np.arctan2((p-C)@e2,(p-C)@e1))-.05)/.45)); ok=~gris; org=M.reprendre(p,no,(Sp[ok],Sn[ok],Sc[ok])); Fe,ta=M.feuille(P0,T0,uv0,O0,IM['couleur'],c,j); th=np.arctan2((p-C)@e2,(p-C)@e1); peau=M.poser(Fe,ta,th*.024+.012,hp+.03-L)*(1.06-.14*M.bruit(p*14.,21)[:,None]); col=org*(1-g[:,None])+peau*g[:,None]; ha=((Sp-C)@ax)<.22*L-.0005; w=(1-M.sm((hp-.22*L)/.030))[:,None]; col=col*(1-w)+M.reprendre(p,no,(Sp[ha],Sn[ha],Sc[ha]),16)*w # le haut se fond dans le coude
        yy,xx=np.nonzero(s); IM['couleur'][yy,xx]=col; neuf|=s
        for q,m in (('rugosite',None),('metal',None)):
            if q in IM: IM[q][yy,xx]=np.median(M.surface(P0,T0,uv0,4000,IM[q],np.nonzero((M.poids_de(O0,['hanche'+c])[T0]>.6).all(1))[0],1)[2],0)
        if 'relief' in IM: IM['relief'][yy,xx]=(.5,.5,1.)
        n['px']=px
    pris=occ|neuf; i=distance_transform_edt(~pris,return_distances=False,return_indices=True); d=distance_transform_edt(~neuf); bord=(~pris)&(d<6)
    for g in IM: IM[g][bord]=IM[g][i[0],i[1]][bord]
    return P,O,np.concatenate([T]+[n['T'] for n in neufs]),np.concatenate([uv]+[n['px']/COTE for n in neufs]),IM
