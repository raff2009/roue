# Écrit assets/reserve/*.txt : les textures complètes des titans et des sérums, relues par l'installation dans Studio.
# Format : largeur (u16), nombre de couches (u8), puis chaque couche sur 7 bits, prédite par ses voisines (filtre Paeth des PNG).
import json,struct,io,os,base64,concurrent.futures as cf
import numpy as np, zstandard
from PIL import Image
R=os.path.abspath(os.path.join(os.path.dirname(__file__),'../../assets'))+'/'
def paeth(a):
    l=np.zeros_like(a); u=np.zeros_like(a); c=np.zeros_like(a); l[:,1:]=a[:,:-1]; u[1:]=a[:-1]; c[1:,1:]=a[:-1,:-1]
    p=l+u-c; pa,pb,pc=abs(p-l),abs(p-u),abs(p-c); return ((a-np.where((pa<=pb)&(pa<=pc),l,np.where(pb<=pc,u,c)))&255).astype('u1')
def faire(t):
    d,i=t; f=open(f'{R}{d}s/{i}.glb','rb').read(); n=struct.unpack('<I',f[12:16])[0]; j=json.loads(f[20:20+n]); b=f[28+n:]; m=j['materials'][0]; q=m['pbrMetallicRoughness']; s=''
    # couleur : rouge, vert, bleu ; relief : x, y ; matiere : rugosité, métal
    for nom,x,couches,cote in (('couleur',q.get('baseColorTexture'),(0,1,2),1024 if d=='titan' else 512),('relief',m.get('normalTexture'),(0,1),1024 if d=='titan' else 512),('matiere',q.get('metallicRoughnessTexture'),(1,2),512)):
        if not x: continue
        v=j['bufferViews'][j['images'][j['textures'][x['index']]['source']]['bufferView']]
        im=Image.open(io.BytesIO(b[v.get('byteOffset',0):][:v['byteLength']])).convert('RGB').resize((cote,cote),Image.LANCZOS); a=np.asarray(im).astype(int)//2
        o=zstandard.ZstdCompressor(level=19).compress(struct.pack('<HBB',cote,len(couches),0)+b''.join(paeth(a[:,:,k]).tobytes() for k in couches))
        open(f'{R}reserve/{d}_{i}_{nom}.txt','wb').write(base64.b64encode(o)); s+=f' {nom} {len(o)//1000}'
    return f'{d} {i}{s} Ko'
if __name__=='__main__':
    os.makedirs(R+'reserve',exist_ok=True)
    with cf.ProcessPoolExecutor(4) as e:
        for r in e.map(faire,[('titan',i) for i in('assaillant','feminin','cuirasse','colossal')]+[('serum',i) for i in('assaillant','feminin','cuirasse','colossal','bestial')]): print(r)
