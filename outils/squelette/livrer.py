# Range les titans et les sérums dans le jeu : mesures (Rigs.luau), modèles intégrés (assets/integres), textures complètes (assets/reserve).
# Usage : python3 livrer.py dossier_titans [serum.glb nom ...]
import sys,os,json,struct,base64; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, zstandard, concurrent.futures as cf
from PIL import Image
R=os.path.abspath(os.path.join(os.path.dirname(__file__),'../..'))+'/'
TITANS=['assaillant','feminin','cuirasse','colossal','bestial','marteau']
SKINS=['samourai','metal','oni','seraphim','violet']   # modèles offerts comme skins (Config/Skins)
def b64(nom,b,niveau=22,ou='integres'):
    c=zstandard.ZstdCompressor(level=niveau).compress(b); open(f'{R}assets/{ou}/{nom}.txt','wb').write(base64.b64encode(c)); return len(c)//1000
def forme(P,T,uv,J=None,W=None,nos=0):
    lo,hi=P.min(0),P.max(0); q=np.round((P-lo)/(hi-lo)*65535).astype('<u2')
    cle=q if J is None else np.concatenate([q,J.astype('<u2'),np.round(W*255).astype('<u2')],1); _,prem,inv=np.unique(cle,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); q=q[prem]
    uu=np.clip(np.round(uv.reshape(-1,2)*65535),0,65535).astype('<u2'); u,iu=np.unique(uu,axis=0,return_inverse=True); iu=iu.reshape(-1,3); T=inv[T]; ok=(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2]); T=T[ok]; iu=iu[ok]
    o=struct.pack('<4H',len(q),len(u),len(T),nos)+struct.pack('<6f',*(hi-lo),*((hi+lo)/2))+q.tobytes()+u.tobytes()+T.astype('<u2').tobytes()+iu.astype('<u2').tobytes()
    if nos: w=np.round(W[prem]*255).astype(int); w[:,0]+=255-w.sum(1); o+=J[prem].astype('u1').tobytes()+w.astype('u1').tobytes()
    return o,len(q),len(T)
def image(im,cote):
    p=im.convert('RGB').resize((cote,cote),Image.LANCZOS).quantize(256,method=Image.Quantize.MEDIANCUT,kmeans=2,dither=Image.Dither.NONE); return struct.pack('<2H',cote,0)+bytes((p.getpalette()+[0]*768)[:768])+np.array(p,dtype='u1').tobytes()
def paeth(a):
    l=np.zeros_like(a); u=np.zeros_like(a); c=np.zeros_like(a); l[:,1:]=a[:,:-1]; u[1:]=a[:-1]; c[1:,1:]=a[:-1,:-1]
    p=l+u-c; pa,pb,pc=abs(p-l),abs(p-u),abs(p-c); return ((a-np.where((pa<=pb)&(pa<=pc),l,np.where(pb<=pc,u,c)))&255).astype('u1')
def reserve(nom,im,couches,cote):
    a=np.asarray(im.convert('RGB').resize((cote,cote),Image.LANCZOS)).astype(int)//2; return b64(nom,struct.pack('<HBB',cote,len(couches),0)+b''.join(paeth(a[:,:,k]).tobytes() for k in couches),19,'reserve')
def titan(a):
    d,n=a; z=np.load(f'{d}/{n}.npz'); o,nv,nt=forme(z['P'],z['T'],z['uv'],z['J'],z['W'],63); t=[b64(f'titan_{n}_forme',o)]; im=Image.open(f'{d}/{n}_couleur.png'); t.append(b64(f'titan_{n}_image',image(im,1024))); t.append(reserve(f'titan_{n}_couleur',im,(0,1,2),1024))
    f=f'{d}/{n}_relief.png'
    if os.path.exists(f): t.append(reserve(f'titan_{n}_relief',Image.open(f),(0,1),1024))
    f=f'{d}/{n}_rugosite.png'
    if os.path.exists(f):
        r=np.asarray(Image.open(f).convert('L')); m=np.asarray(Image.open(f'{d}/{n}_metal.png').convert('L')) if os.path.exists(f'{d}/{n}_metal.png') else r*0; t.append(reserve(f'titan_{n}_matiere',Image.fromarray(np.stack([r,r,m],-1)),(1,2),512))
    return n,nv,nt,t
def serum(a):
    import glb
    f,n=a; P,_,U,T,im=glb.lire(f); c=(P.min(0)+P.max(0))/2; P=(P-c)/(P.max(0)-P.min(0))[1]; h=np.linalg.norm(P[P[:,1]>.44][:,[0,2]],axis=1).max(); b=np.linalg.norm(P[P[:,1]<-.44][:,[0,2]],axis=1).max()
    if h<b: P=P*[-1,-1,1]   # l'aiguille (le bout fin) va vers le bas
    o,nv,nt=forme(P,T,U[T]); t=[b64(f'serum_{n}_forme',o),b64(f'serum_{n}_image',image(im['couleur'],512)),reserve(f'serum_{n}_couleur',im['couleur'],(0,1,2),512)]
    if 'normale' in im: t.append(reserve(f'serum_{n}_relief',im['normale'],(0,1),512))
    if 'mr' in im: t.append(reserve(f'serum_{n}_matiere',im['mr'],(1,2),512))
    return 'serum '+n,nv,nt,t
def rigs(d,noms):
    f=lambda v:'V('+', '.join(f'{x:g}' for x in v)+')'
    L=['--!strict','-- Squelettes mesurés sur tes modèles 3D (fichier écrit par outils/squelette/livrer.py, ne pas modifier à la main).','-- Positions en part de la taille : +X = droite du titan, -Z = devant. fins : doigts, visage, cheveux. axes, plie : comment chaque doigt se ferme.','local V = Vector3.new','return {']
    for n in noms:
        r=json.load(open(f'{d}/{n}.json')); L.append(f'\t{n} = {{')
        for b in ('repos','fins','axes','bouts'): L.append(f'\t\t{b} = {{ '+', '.join(f'{k} = {f(v)}' for k,v in r[b].items())+' },')
        for b in ('rayons','plie'): L.append(f'\t\t{b} = {{ '+', '.join(f'{k} = {v:g}' for k,v in r[b].items() if abs(v)>1e-3 or b=='rayons')+' },')
        L.append(f"\t\toeil = {f(r['oeil'])}, nuque = {f(r['nuque'])},"); L.append('\t},')
    L[4]='local R: { [string]: any } = {'; L+=['}','-- Le pouce du poing fermé.','for nom, pouces in require(script.Parent.Poings) do','\tR[nom].poing = pouces','end','-- Les corps des titans ennemis des missions.','for nom, corps in (require(script.Parent.RigsEnnemis) :: any).Corps do','\tR["ennemi_" .. nom] = corps','end','return R']; return '\n'.join(L)+'\n'
if __name__=='__main__':
    d=sys.argv[1]; s=list(zip(sys.argv[2::2],sys.argv[3::2])); open(R+'src/partage/Commun/Rigs.luau','w').write(rigs(d,TITANS+SKINS))
    with cf.ProcessPoolExecutor(4) as e:
        for r in list(e.map(titan,[(d,n) for n in (TITANS+SKINS if len(sys.argv)<3 or sys.argv[2]!='skins' else SKINS)]))+list(e.map(serum,s)): print(*r,'Ko')
