# Extrait la vraie course fournie dans les modèles (animation « Running ») et la traduit dans les os du jeu.
# Usage : python3 course.py dossier_conv sortie.json
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from titans import OS,repos,tourner
def alignes(R):
    a={n:np.eye(3) for n,_ in OS}
    for c in 'GD':
        a['epaule'+c]=tourner(R['coude'+c]-R['epaule'+c],(0,-1,0)); a['coude'+c]=tourner(R['poignet'+c]-R['coude'+c],(0,-1,0))
        for n in('poignet','doigts','phalange','pouce'): a[n+c]=a['coude'+c]
        a['hanche'+c]=tourner(R['genou'+c]-R['hanche'+c],(0,-1,0)); a['genou'+c]=tourner(R['cheville'+c]-R['genou'+c],(0,-1,0))
    return a
def euler(R): # CFrame.Angles(x,y,z) = Rx Ry Rz
    y=np.arcsin(np.clip(R[0,2],-1,1)); return np.degrees([np.arctan2(-R[1,2],R[2,2]),y,np.arctan2(-R[0,1],R[0,0])])
def lire(f):
    d=np.load(f); no=[str(n) for n in d['noms']]; R,_=repos(d); A=alignes(R); C=d['cycle']; par=dict(OS); G={}
    m={'bassin':'Hips','colonne':'Spine','buste':'Spine2','cou':'Neck','tete':'Head'}
    for s,c in (('Left','G'),('Right','D')): m.update({f'epaule{c}':s+'Arm',f'coude{c}':s+'ForeArm',f'poignet{c}':s+'Hand',f'hanche{c}':s+'UpLeg',f'genou{c}':s+'Leg',f'cheville{c}':s+'Foot',f'orteil{c}':s+'ToeBase'})
    L=(np.linalg.norm(R['genouD']-R['hancheD'])+np.linalg.norm(R['chevilleD']-R['genouD'])); out={n:[] for n in m}; pied={'G':[],'D':[]}; hb=[]
    for f in range(len(C)):
        W={n:C[f][no.index(m[n])]@A[n].T for n in m}
        for n in m: p=par[n]; out[n].append(euler((W[p].T@W[n]) if p else W[n]))
        for c in 'GD':
            h=R['hanche'+c]; g=h+W['bassin']@(R['hanche'+c]-R['bassin'])*0; k=W['hanche'+c]@np.array([0,-np.linalg.norm(R['genou'+c]-R['hanche'+c]),0]); a=k+W['genou'+c]@np.array([0,-np.linalg.norm(R['cheville'+c]-R['genou'+c]),0]); pied[c].append((a/L).tolist())
    return {n:np.round(v,1).tolist() for n,v in out.items()},pied,(np.array(d['hanches'])/L)
if __name__=='__main__':
    o,p,h=lire(f'{sys.argv[1]}/marteau.npz'); h=h-h.mean(0)
    json.dump(dict(os=o,pied=p,hanches=h.round(4).tolist()),open(sys.argv[2],'w'))
    for n in ('bassin','buste','epauleD','coudeD','hancheD','genouD','chevilleD','orteilD','tete'): print(n,[[int(round(x)) for x in v] for v in o[n]])
    for c in 'GD': print('pied',c,[[round(a[1],2),round(a[2],2)] for a in p[c]])
    print('bassin',h.round(3).tolist())
