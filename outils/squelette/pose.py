import sys; sys.path.insert(0,'.')
import numpy as np, glb
from squelettes import *
PAR=dict(OS); NOMS=[n for n,_ in OS]
U=lambda v:np.asarray(v,float)/max(np.linalg.norm(v),1e-12)
def rep(y,x):
    y=U(y); z=U(np.cross(x,y)); return np.stack([np.cross(y,z),y,z],1)
def swing(a,b):
    a,b=U(a),U(b); v=np.cross(a,b); c=a@b
    if c<-.9999: 
        p=U(np.cross(a,[1,0,.3])); return 2*np.outer(p,p)-np.eye(3)
    K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
def quat(R):
    K=np.array([[R[0,0]-R[1,1]-R[2,2],0,0,0],[R[0,1]+R[1,0],R[1,1]-R[0,0]-R[2,2],0,0],[R[0,2]+R[2,0],R[1,2]+R[2,1],R[2,2]-R[0,0]-R[1,1],0],[R[2,1]-R[1,2],R[0,2]-R[2,0],R[1,0]-R[0,1],R[0,0]+R[1,1]+R[2,2]]])/3
    w,V=np.linalg.eigh(K); q=V[[3,0,1,2],np.argmax(w)]; return q if q[0]>=0 else -q
def qm(a,b):
    aw,ax,ay,az=np.moveaxis(a,-1,0); bw,bx,by,bz=np.moveaxis(b,-1,0)
    return np.stack([aw*bw-ax*bx-ay*by-az*bz,aw*bx+ax*bw+ay*bz-az*by,aw*by-ax*bz+ay*bw+az*bx,aw*bz+ax*by-ay*bx+az*bw],-1)
def peau(P,N,J,W,bind,pos,R,dq=False):
    B=np.stack([bind[n] for n in NOMS]); Q=np.stack([pos[n] for n in NOMS]); RR=np.stack([R[n] for n in NOMS]); t=Q-np.einsum('bij,bj->bi',RR,B)
    lp=np.einsum('vkij,vj->vki',RR[J],P)+t[J]; ln=np.einsum('vkij,vj->vki',RR[J],N)
    p=(lp*W[...,None]).sum(1); n=(ln*W[...,None]).sum(1)
    if dq:
        q0=np.stack([quat(r) for r in RR]); qt=np.concatenate([np.zeros((len(t),1)),t],1); q1=.5*qm(qt,q0)
        a=q0[J]; s=np.sign((a*a[:,:1]).sum(-1,keepdims=True)); s[s==0]=1; r=(a*s*W[...,None]).sum(1); d=(q1[J]*s*W[...,None]).sum(1)
        l=np.linalg.norm(r,axis=1,keepdims=True); r/=l; d/=l; c=r*[1,-1,-1,-1]
        tr=2*qm(d,c)[:,1:]; f=lambda v:qm(qm(r,np.concatenate([np.zeros((len(v),1)),v],1)),c)[:,1:]
        p2=f(P)+tr; p=dq*p2+(1-dq)*p; n=f(N)
    return p,n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
def fk(bind,R,base):
    pos={'bassin':np.array(base,float)}
    for n,p in OS[1:]: pos[n]=pos[p]+R[p]@(np.array(bind[n])-np.array(bind[p]))
    for b,a in BOUT.items(): pos[a]=pos[b]+R[b]@(np.array(bind[a])-np.array(bind[b]))
    return pos
