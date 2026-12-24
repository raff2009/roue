# Donne un visage qui bouge à un titan qui n'a pas d'os dans la tête : bouche qui s'ouvre (dents, gorge), yeux, paupières, sourcils.
# Appelé par titans.py. Toutes les mesures sont en part de la taille du titan, dans le repère du jeu (+X droite, +Y haut, -Z devant).
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
MARGE=960/1024                     # la peau d'origine garde ce côté de l'image, le reste sert aux dents et aux yeux
PATCH={'dents_h':(0,960,256,992),'dents_b':(0,992,256,1024),'oeilD':(256,960,320,1024),'oeilG':(320,960,384,1024),'gorge':(384,960,448,1024),'paupiere':(448,960,512,1024),'gencive':(512,960,576,1024)}
sm=lambda x:(lambda t:t*t*(3-2*t))(np.clip(x,0,1))
def zone(nom,u,v):
    a,b,c,d=PATCH[nom]; m=1.5; return np.stack([(a+m+np.clip(u,0,1)*(c-a-2*m))/1024,(b+m+np.clip(v,0,1)*(d-b-2*m))/1024],-1)
def bruit(h,w,e,g=0):
    r=np.random.default_rng(g); im=Image.fromarray((r.random((max(2,h//e),max(2,w//e)))*255).astype('u1')).resize((w,h),Image.BICUBIC); return np.asarray(im)/255.
def oeil(c,taille=64,fente=False):
    k=4; n=taille*k; yy,xx=np.mgrid[0:n,0:n]; x=(xx+.5)/n*2-1; y=(yy+.5)/n*2-1; r=np.hypot(x,y); o=np.zeros((n,n,3)); o[:]=c.get('blanc',(226,216,204))
    o*=(1-.35*sm((r-.55)/.5))[...,None]; ve=bruit(n,n,14,3); o[...,1:]*=(1-.35*sm((ve-.62)/.2)*sm((r-.45)/.3))[...,None]
    ri=c.get('ri',.44); iris=sm((ri-r)/.03); a=np.arctan2(y,x); st=.72+.28*np.sin(a*23+3*np.sin(a*7)); col=np.array(c['iris'])[None,None]*(st*(.55+.6*r/ri))[...,None]
    o=o*(1-iris[...,None])+col*iris[...,None]; an=sm((r-ri*.82)/(ri*.12))*iris; o*=(1-.6*an)[...,None]
    rp=c.get('pupille',.17); d=np.hypot(x*(3 if fente else 1),y*(.8 if fente else 1)); p=sm((rp-d)/.03); o=o*(1-p[...,None])+np.array(c.get('noir',(12,8,8)))*p[...,None]
    e=sm((.09-np.hypot(x+.16,y+.2))/.04); o=o*(1-e[...,None])+np.array((255,255,250))*e[...,None]
    return Image.fromarray(np.clip(o,0,255).astype('u1')).resize((taille,taille),Image.LANCZOS)
def dents(n,w,h,haut,croc,col=(226,212,178),gen=(120,40,42)):
    k=4; im=Image.new('RGB',(w*k,h*k),gen); d=ImageDraw.Draw(im); L=w*k/n
    for i in range(n):
        c=abs((i+.5)/n*2-1); x0=i*L+L*.05; x1=(i+1)*L-L*.05; f=.86+.14*np.sin(i*2.7); t=tuple(int(q*f) for q in col); y0=h*k*(.2+.08*np.sin(i*1.9))
        pts=[(x0,y0+h*k*.08),(x0+L*.2,y0),(x1-L*.2,y0),(x1,y0+h*k*.08),(x1-L*.05,h*k),(x0+L*.05,h*k)]
        d.polygon(pts,fill=t); d.rectangle([x0,h*k*.82,x1,h*k],fill=tuple(int(q*1.06) if q*1.06<255 else 255 for q in t)); d.line([(x0,y0),(x0,h*k)],fill=(70,44,30),width=max(1,int(L*.08)))
    a=np.asarray(im.resize((w,h),Image.LANCZOS)).astype(float); g=np.linspace(.62,1.05,h)[:,None,None]; a*=g
    im=Image.fromarray(np.clip(a,0,255).astype('u1')); return im if haut else im.transpose(Image.FLIP_TOP_BOTTOM)
def atlas(tex,par,genre='couleur'):
    """Range la texture d'origine dans l'image du jeu et dessine les dents, les yeux et la gorge dans la bande libre."""
    im=tex.convert('RGB').resize((960,960),Image.LANCZOS); o=Image.new('RGB',(1024,1024)); o.paste(im.resize((1024,1024)),(0,0)); o.paste(im,(0,0))
    plat={'relief':(128,128,255),'rugosite':(110,)*3,'metal':(0,)*3}
    if genre!='couleur':
        for a in PATCH.values(): o.paste(plat[genre] if not (genre=='rugosite' and a[0]<256) else (70,)*3,a)
        return o
    e=par['oeil']; n=par.get('ndents',14)
    o.paste(dents(n,256,32,True,0,par.get('coldent',(226,212,178)),par.get('gencive',(120,40,42))),PATCH['dents_h'][:2]); o.paste(dents(n,256,32,False,0,par.get('coldent',(226,212,178)),par.get('gencive',(120,40,42))),PATCH['dents_b'][:2])
    oe=oeil(e); o.paste(oe,PATCH['oeilD'][:2]); o.paste(oe,PATCH['oeilG'][:2])
    g=np.array(par.get('gorge',(74,18,20)),float)[None,None]*(np.linspace(1,.28,64)[:,None,None])*(.8+.4*bruit(64,64,8)[...,None]); o.paste(Image.fromarray(g.clip(0,255).astype('u1')),PATCH['gorge'][:2])
    c=np.array(par['paupiere'],float); p=c[None,None]*(np.linspace(1.05,.62,64)[:,None,None])*(.88+.2*bruit(64,64,6,2)[...,None]); o.paste(Image.fromarray(p.clip(0,255).astype('u1')),PATCH['paupiere'][:2])
    o.paste(par.get('gencive',(120,40,42)),PATCH['gencive']); return o
def fendre(P,W,T,uv,f,xc,cx,zmax,ymin,ymax):
    """Coupe la peau le long de la bouche y=f(x). Renvoie le nouveau maillage et les points des lèvres (haut, bas)."""
    s=P[:,1]-f(P[:,0]); s=np.where(abs(s)<1e-7,1e-7,s); ok=(P[:,2]<zmax)&(P[:,1]>ymin)&(P[:,1]<ymax)
    nP,nW,nT,nU=list(P),list(W),[],[]; cache={}; haut,bas=[],[]
    def pt(a,b):
        k=(min(a,b),max(a,b))
        if k not in cache:
            t=s[a]/(s[a]-s[b]); q=P[a]+(P[b]-P[a])*t; w=W[a]+(W[b]-W[a])*t; nP.append(q); nW.append(w); nP.append(q.copy()); nW.append(w.copy()); cache[k]=(len(nP)-2,len(nP)-1)
        return cache[k]
    for t,(i,u) in enumerate(zip(T,uv)):
        g=s[i]>0
        if ok[i].all() and g.any() and not g.all():
            seul=int(np.nonzero(g==(g.sum()==1))[0][0]); a,b,c=i[seul],i[(seul+1)%3],i[(seul+2)%3]; ua,ub,uc=u[seul],u[(seul+1)%3],u[(seul+2)%3]
            ta,tb=s[a]/(s[a]-s[b]),s[a]/(s[a]-s[c]); q1=P[a]+(P[b]-P[a])*ta; q2=P[a]+(P[c]-P[a])*tb
            if max(abs(q1[0]-cx),abs(q2[0]-cx))<xc:
                h=0 if s[a]>0 else 1; m1,m2=pt(a,b),pt(a,c); u1=ua+(ub-ua)*ta; u2=ua+(uc-ua)*tb
                nT+= [(a,m1[h],m2[h]),(m1[1-h],b,c),(m1[1-h],c,m2[1-h])]; nU+=[(ua,u1,u2),(u1,ub,uc),(u1,uc,u2)]; haut.append((m1[0],m2[0])); bas.append((m1[1],m2[1])); continue
        nT.append(tuple(i)); nU.append(tuple(u))
    return np.array(nP),np.array(nW),np.array(nT),np.array(nU),haut,bas
