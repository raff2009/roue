# Extrait la geometrie + textures reduites -> petits GLB
import json,struct,sys,io,os
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
src,dst,size=sys.argv[1],sys.argv[2],int(sys.argv[3])
d=open(src,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); b=d[20+n+8:]
views=j['bufferViews']; imgs={i['bufferView']:i for i in j['images']}
out=bytearray(); 
for k,v in enumerate(views):
    data=b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
    if k in imgs:
        im=Image.open(io.BytesIO(data)); print(os.path.basename(src),im.size,im.mode)
        im=im.convert('RGB').resize((size,size),Image.LANCZOS); o=io.BytesIO(); im.save(o,'PNG',optimize=True); data=o.getvalue(); imgs[k]['mimeType']='image/png'
    while len(out)%4: out+=b'\0'
    v['byteOffset']=len(out); v['byteLength']=len(data); out+=data
while len(out)%4: out+=b'\0'
j['buffers']=[{'byteLength':len(out)}]
js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
open(dst,'wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(out))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(out),b'BIN\0')+out)
print(dst,os.path.getsize(dst)//1000,'Ko')
