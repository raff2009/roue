import sys; sys.path.insert(0,'.')
import numpy as np, struct, base64, os, zstandard
from PIL import Image
R=os.path.abspath(os.path.join(os.path.dirname(__file__),'../../assets/integres'))+'/'; os.makedirs(R,exist_ok=True); z=zstandard.ZstdCompressor(level=22)
def faire(nom,f,tex,cote,os_=0):
    d=np.load(f); P,U,T=d['P'],d['U'],d['T']; lo,hi=P.min(0),P.max(0)
    q=np.round((P-lo)/(hi-lo)*65535).astype('<u2'); uq,inv=np.unique(q,axis=0,return_inverse=True); inv=inv.reshape(-1)
    uu=np.clip(np.round((U-np.floor(U.min(0)))*65535) if U.min()<0 or U.max()>1 else np.round(U*65535),0,65535).astype('<u2'); uv,iu=np.unique(uu,axis=0,return_inverse=True); iu=iu.reshape(-1)
    out=struct.pack('<4H',len(uq),len(uv),len(T),25 if os_ else 0)+struct.pack('<6f',*(hi-lo),*((hi+lo)/2))+uq.tobytes()+uv.tobytes()+inv[T].astype('<u2').tobytes()+iu[T].astype('<u2').tobytes()
    if os_:
        prem=np.zeros(len(uq),int); prem[inv]=np.arange(len(P)); w=np.round(d['W'][prem]*255).astype(int); w[:,0]+=255-w.sum(1); out+=d['J'][prem].astype('u1').tobytes()+w.astype('u1').tobytes()
    im=Image.open(tex).convert('RGB').resize((cote,cote),Image.LANCZOS); p=im.quantize(256,method=Image.Quantize.MEDIANCUT,kmeans=2,dither=Image.Dither.NONE)
    pal=(p.getpalette()+[0]*768)[:768]; img=struct.pack('<2H',cote,0)+bytes(pal)+np.array(p,dtype='u1').tobytes()
    for s,b in (('forme',out),('image',img)):
        c=z.compress(b); open(R+f'{nom}_{s}.txt','wb').write(base64.b64encode(c)); print(nom,s,len(b)//1000,'->',len(c)//1000,'Ko')
import concurrent.futures as cf
if __name__=='__main__':
    t=[('titan_'+i,f'final_{i}.npz',f'tex_{i}_couleur.png',1024,1) for i in('colossal','cuirasse','feminin','assaillant')]+[('serum_'+i,f'serum_{i}.npz',f'stex_{i}_couleur.png',512,0) for i in('colossal','cuirasse','assaillant','feminin','bestial')]
    with cf.ProcessPoolExecutor(3) as e: list(e.map(faire,*zip(*t)))
