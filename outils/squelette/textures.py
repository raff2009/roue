# Remet dans les GLB à importer les textures d'origine (PNG sans perte, ou JPEG léger). Usage : textures.py modele.glb couleur.png [mr.png normale.png]
import sys,json,struct
f,*T=sys.argv[1:]
d=open(f,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); b=d[20+n+8:]
m=j['materials'][0]; q=m['pbrMetallicRoughness']; ordre=[q['baseColorTexture']]+([q['metallicRoughnessTexture'],m['normalTexture']] if 'normalTexture' in m else [])
assert len(ordre)==len(T),(len(ordre),len(T))
neuf={}
for o,t in zip(ordre,T):
    i=j['images'][j['textures'][o['index']]['source']]; i['mimeType']='image/png' if t.endswith('.png') else 'image/jpeg'; neuf[i['bufferView']]=open(t,'rb').read()
s=bytearray()
for k,v in enumerate(j['bufferViews']):
    x=neuf.get(k) or b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
    s+=b'\0'*(-len(s)%4); v['byteOffset']=len(s); v['byteLength']=len(x); s+=x
s+=b'\0'*(-len(s)%4); j['buffers']=[{'byteLength':len(s)}]
js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
open(f,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(s))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(s),b'BIN\0')+bytes(s))
