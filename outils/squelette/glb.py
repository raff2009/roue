import json,struct,io
import numpy as np
from PIL import Image
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def lire(f):
    d=open(f,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); b=d[20+n+8:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); t=CT[a['componentType']]; c=NC[a['type']]
        st=v.get('byteStride'); 
        if st and st!=t().nbytes*c:
            r=np.stack([np.frombuffer(b,t,c,o+k*st) for k in range(a['count'])])
        else: r=np.frombuffer(b,t,a['count']*c,o).reshape(-1,c)
        return r.astype(np.float64) if t==np.float32 else r
    def mat(n):
        if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
        m=np.eye(4)
        x,y,z,w=n.get('rotation',[0,0,0,1])
        R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
        m[:3,:3]=R*np.array(n.get('scale',[1,1,1])); m[:3,3]=n.get('translation',[0,0,0]); return m
    P,N,U,T=[],[],[],[]; nb=0
    def visite(i,M):
        nonlocal nb
        n=j['nodes'][i]; M=M@mat(n)
        if 'mesh' in n:
            for p in j['meshes'][n['mesh']]['primitives']:
                a=p['attributes']; v=acc(a['POSITION']); P.append(v@M[:3,:3].T+M[:3,3])
                if 'NORMAL' in a:
                    nn=acc(a['NORMAL'])@np.linalg.inv(M[:3,:3]); N.append(nn/np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-9))
                U.append(acc(a['TEXCOORD_0'])); T.append(acc(p['indices']).reshape(-1,3).astype(np.int64)+nb); nb+=len(v)
        for c in n.get('children',[]): visite(c,M)
    for i in j['scenes'][j.get('scene',0)]['nodes']: visite(i,np.eye(4))
    im={}
    mt=j['materials'][0]; pbr=mt.get('pbrMetallicRoughness',{})
    def img(t): 
        s=j['images'][j['textures'][t['index']]['source']]; v=j['bufferViews'][s['bufferView']]; return Image.open(io.BytesIO(b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])).convert('RGB')
    if 'baseColorTexture' in pbr: im['couleur']=img(pbr['baseColorTexture'])
    if 'metallicRoughnessTexture' in pbr: im['mr']=img(pbr['metallicRoughnessTexture'])
    if 'normalTexture' in mt: im['normale']=img(mt['normalTexture'])
    if 'emissiveTexture' in mt: im['emission']=img(mt['emissiveTexture'])
    return np.concatenate(P),(np.concatenate(N) if N else None),np.concatenate(U),np.concatenate(T),im
def ecrire(f,P,N,U,T,im,os=None,J=None,W=None,nom='Titan'):
    # os : liste (nom, parent, position monde) ; rotations identité
    bl=bytearray(); views=[]; accs=[]
    def add(a,ct,ty,target=None,mm=False):
        while len(bl)%4: bl.append(0)
        v={'buffer':0,'byteOffset':len(bl),'byteLength':a.nbytes}
        if target: v['target']=target
        views.append(v); bl.extend(a.tobytes()); ac={'bufferView':len(views)-1,'componentType':ct,'count':len(a),'type':ty}
        if mm: ac['min']=a.min(0).tolist(); ac['max']=a.max(0).tolist()
        accs.append(ac); return len(accs)-1
    at={'POSITION':add(P.astype('<f4'),5126,'VEC3',34962,True),'NORMAL':add(N.astype('<f4'),5126,'VEC3',34962),'TEXCOORD_0':add(U.astype('<f4'),5126,'VEC2',34962)}
    j={'asset':{'version':'2.0'},'scene':0}
    if os:
        at['JOINTS_0']=add(J.astype('u1'),5121,'VEC4',34962); at['WEIGHTS_0']=add(W.astype('<f4'),5126,'VEC4',34962)
    idx=add(T.astype('<u4').reshape(-1),5125,'SCALAR',34963)
    imgs=[]; tex=[]
    def image(i,qual=88,fmt='JPEG'):
        o=io.BytesIO(); i.save(o,fmt,quality=qual) if fmt=='JPEG' else i.save(o,fmt)
        while len(bl)%4: bl.append(0)
        views.append({'buffer':0,'byteOffset':len(bl),'byteLength':len(o.getvalue())}); bl.extend(o.getvalue()); imgs.append({'bufferView':len(views)-1,'mimeType':'image/'+fmt.lower()}); tex.append({'source':len(imgs)-1}); return {'index':len(tex)-1}
    mt={'name':nom,'pbrMetallicRoughness':{'metallicFactor':1.0 if 'mr' in im else 0.0,'roughnessFactor':1.0 if 'mr' in im else .8},'doubleSided':False}
    if 'couleur' in im: mt['pbrMetallicRoughness']['baseColorTexture']=image(im['couleur'],90)
    if 'mr' in im: mt['pbrMetallicRoughness']['metallicRoughnessTexture']=image(im['mr'])
    if 'normale' in im: mt['normalTexture']=image(im['normale'],92)
    prim={'attributes':at,'indices':idx,'material':0}
    nodes=[{'name':nom,'mesh':0}]; racines=[0]
    if os:
        k={o[0]:i+1 for i,o in enumerate(os)}; pos={o[0]:np.array(o[2]) for o in os}
        for n,p,q in os: nodes.append({'name':n,'translation':(np.array(q)-(pos[p] if p else 0)).tolist()})
        for n,p,q in os:
            if p: nodes[k[p]].setdefault('children',[]).append(k[n])
            else: racines.append(k[n])
        ib=np.stack([np.block([[np.eye(3),-np.array(q).reshape(3,1)],[np.zeros((1,3)),1]]).T.reshape(-1) for n,p,q in os]).astype('<f4')
        j['skins']=[{'joints':[k[o[0]] for o in os],'inverseBindMatrices':add(ib,5126,'MAT4'),'skeleton':k[os[0][0]]}]; nodes[0]['skin']=0
    j.update(scenes=[{'nodes':racines}],nodes=nodes,meshes=[{'name':nom,'primitives':[prim]}],materials=[mt],textures=tex,images=imgs,accessors=accs,bufferViews=views)
    while len(bl)%4: bl.append(0)
    j['buffers']=[{'byteLength':len(bl)}]
    if not imgs: j.pop('images'); j.pop('textures')
    js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
    open(f,'wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(bl))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(bl),b'BIN\0')+bytes(bl))
