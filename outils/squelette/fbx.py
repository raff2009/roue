# Lit un titan FBX (squelette Mixamo) : maillage au repos, poids, os, course « Running », textures réduites.
# Usage : python3 fbx.py fichier.fbx nom dossier_sortie   (bpy doit être installé ; son dossier peut être donné par BPYLIB)
import sys,os
if os.environ.get('BPYLIB'): sys.path.insert(0,os.environ['BPYLIB'])
import bpy, numpy as np, json
from mathutils import Matrix
f,nom,sortie=sys.argv[-3:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=f)
me=[o for o in bpy.data.objects if o.type=='MESH'][0]; ar=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
sc=bpy.context.scene; ar.data.pose_position='REST'; bpy.context.view_layer.update()
G=lambda v:np.stack([-v[...,0],v[...,2],v[...,1]],-1)   # Blender -> jeu : +X droite du titan, +Y haut, -Z devant
m=me.data; m.calc_loop_triangles(); M=np.array(me.matrix_world); nv=len(m.vertices)
co=np.empty(nv*3); m.vertices.foreach_get('co',co); co=co.reshape(-1,3)@M[:3,:3].T+M[:3,3]
no=np.empty(nv*3); m.vertices.foreach_get('normal',no); no=no.reshape(-1,3)@np.linalg.inv(M[:3,:3])
nt=len(m.loop_triangles); tv=np.empty(nt*3,int); m.loop_triangles.foreach_get('vertices',tv); tl=np.empty(nt*3,int); m.loop_triangles.foreach_get('loops',tl)
uv=np.empty(len(m.loops)*2); m.uv_layers.active.data.foreach_get('uv',uv); uv=uv.reshape(-1,2); uv=np.stack([uv[:,0],1-uv[:,1]],1)
P=G(co); N=G(no); N/=np.linalg.norm(N,axis=1,keepdims=True)
bas=P[:,1].min(); H=P[:,1].max()-bas
court=lambda n:n.split(':')[-1]
W=np.zeros((nv,len(ar.data.bones))); noms=[court(b.name) for b in ar.data.bones]
gi={g.index:noms.index(court(g.name)) for g in me.vertex_groups}
for v in m.vertices:
    for g in v.groups: W[v.index,gi[g.group]]+=g.weight
A=np.array(ar.matrix_world); tete=np.array([(ar.matrix_world@b.head_local)[:] for b in ar.data.bones]); queue=np.array([(ar.matrix_world@b.tail_local)[:] for b in ar.data.bones])
par=[noms.index(court(b.parent.name)) if b.parent else -1 for b in ar.data.bones]
B=G(tete); Q=G(queue); dec=np.array([B[noms.index('Hips'),0],bas,B[noms.index('Hips'),2]])
P=(P-dec)/H; B=(B-dec)/H; Q=(Q-dec)/H
# Course : rotation de chaque os par rapport au repos, dans le repère du jeu
ar.data.pose_position='POSE'; C=np.array([[-1,0,0],[0,0,1],[0,1,0]],float); a0,a1=map(int,bpy.data.actions[0].frame_range); cyc=[]; racine=[]
rep=[np.array((ar.matrix_world@b.matrix_local).to_3x3().normalized()) for b in ar.data.bones]
for k in range(a0,a1+1):
    sc.frame_set(k); R=[]
    for i,b in enumerate(ar.pose.bones):
        w=np.array((ar.matrix_world@b.matrix).to_3x3().normalized()); R.append(C@w@rep[i].T@C.T)
    cyc.append(R); racine.append((G(np.array((ar.matrix_world@ar.pose.bones[noms.index('Hips')].matrix).translation[:]))-dec)/H)
os.makedirs(sortie,exist_ok=True)
np.savez(f'{sortie}/{nom}.npz',P=P,N=N,T=tv.reshape(-1,3),TL=tl.reshape(-1,3),UV=uv,W=W,B=B,Q=Q,par=np.array(par),noms=np.array(noms),cycle=np.array(cyc),hanches=np.array(racine),H=H)
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
for i in bpy.data.images:
    if i.size[0]==0: continue
    c=i.name.rsplit('_',1)[-1].split('.')[0]; t=f'{sortie}/{nom}_{c}_brut'
    if i.packed_file: open(t,'wb').write(i.packed_file.data)
    else: t=bpy.path.abspath(i.filepath)
    im=Image.open(t).convert('RGB' if c in('baseColor','normal') else 'L'); im=im.reduce(im.width//2048) if im.width>2048 else im; im.save(f'{sortie}/{nom}_{c}.png')
    if i.packed_file: os.remove(t)
print(nom,'H',round(H,3),'v',nv,'t',nt,'os',len(noms),'uv',uv.min(0).round(3),uv.max(0).round(3),'cycle',np.array(cyc).shape)
