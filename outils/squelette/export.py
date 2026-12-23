import sys; sys.path.insert(0,'.')
from pose import *
import json, os, io, subprocess
from PIL import Image
R=os.path.abspath(os.path.join(os.path.dirname(__file__),'../..')); os.makedirs(R+'/assets/titans',exist_ok=True); os.makedirs(R+'/assets/serums',exist_ok=True)
IDS={'colosal':'colossal','cuirasser':'cuirasse','femal':'feminin','assaillant':'assaillant'}
OEIL={'colosal':(0,.95,-.03),'cuirasser':(0,.934,-.054),'femal':(0,.923,-.043),'assaillant':(0,.918,-.045)}
NUQUE={'colosal':(0,.905,.04),'cuirasser':(0,.875,.05),'femal':(0,.848,.044),'assaillant':(0,.872,.088)}
rigs={}
for t,i in IDS.items():
    if t=='assaillant': d=np.load('l_assaillant.npz'); b={k:np.array(v) for k,v in json.load(open('l_assaillant.json')).items()}; g='l_assaillant.glb'
    else: d=np.load(f'n_{t}.npz'); b={k:np.array(v,float) for k,v in S[t].items()}; g=f'n_{t}.glb'
    w=np.load(f'w_{t}.npz'); _,_,_,_,im=glb.lire(g); P=d['P']
    ray={}
    for k,(n,_) in enumerate(OS):
        m=w['J'][:,0]==k; a,e=b[n],b[ENF[n]]; q=P[m]; ab=e-a; s=np.clip((q-a)@ab/(ab@ab),0,1); ray[n]=float(np.median(np.linalg.norm(q-(a+s[:,None]*ab),axis=1)))
    rigs[i]=dict(repos={n:b[n].round(4).tolist() for n,_ in OS},bouts={k:b[v].round(4).tolist() for k,v in BOUT.items()},rayons={k:round(v,4) for k,v in ray.items()},oeil=OEIL[t],nuque=NUQUE[t])
    T=54.0
    glb.ecrire(f'{R}/assets/titans/{i}.glb',P*T,d['N'],d['U'],d['T'],im,[(n,p,(b[n]*T).tolist()) for n,p in OS],w['J'],w['W'],nom=i)
    # données pour le modèle intégré
    c=(P.min(0)+P.max(0))/2; dm=P.max(0)-P.min(0)
    np.savez(f'final_{i}.npz',P=P,N=d['N'],U=d['U'],T=d['T'],J=w['J'],W=w['W'],c=c,dm=dm)
    for k,v in im.items(): v.save(f'tex_{i}_{k}.png')
    print(i,os.path.getsize(f'{R}/assets/titans/{i}.glb')//1000,'Ko',{k:round(v,3) for k,v in ray.items() if k[-1]!='G'})
L=['--!strict','-- Squelettes mesurés sur tes modèles 3D (fichier écrit par outils/squelette, ne pas modifier à la main).','-- Positions en part de la taille : +X = droite du titan, -Z = devant.','return {']
f=lambda v:'Vector3.new('+', '.join(f'{x:g}' for x in v)+')'
for i,r in rigs.items():
    L.append(f'\t{i} = {{')
    for bloc in ('repos','bouts'):
        L.append(f'\t\t{bloc} = {{'); L+= [f'\t\t\t{n} = {f(v)},' for n,v in r[bloc].items()]; L.append('\t\t},')
    L.append('\t\trayons = { '+', '.join(f'{n} = {v:g}' for n,v in r['rayons'].items())+' },'); L.append(f"\t\toeil = {f(r['oeil'])}, nuque = {f(r['nuque'])},"); L.append('\t},')
L.append('} :: { [string]: { repos: { [string]: Vector3 }, bouts: { [string]: Vector3 }, rayons: { [string]: number }, oeil: Vector3, nuque: Vector3 } }')
open(R+'/src/partage/Commun/Rigs.luau','w').write('\n'.join(L)+'\n')
