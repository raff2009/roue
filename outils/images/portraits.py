# Range les portraits des skins de titans (fond transparent) dans le jeu.
# Utilisation : python3 portraits.py <dossier des rendus portrait_*.png> <dossier assets/integres> nom1 nom2 …
import sys, struct, base64
import numpy as np, zstandard
from PIL import Image
SRC, DST = sys.argv[1:3]
for nom in sys.argv[3:]:
    im = Image.open(f'{SRC}/portrait_{nom}.png').convert('RGBA').resize((224, 224), Image.LANCZOS)
    l, h = im.size
    q = im.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG)
    p = np.array(q.getpalette('RGBA') + [0] * 1024, 'uint8')[:1024]
    brut = struct.pack('<2H', l + 32768, h) + p.tobytes() + np.asarray(q, 'uint8').tobytes()
    t = base64.b64encode(zstandard.ZstdCompressor(level=19).compress(brut)).decode()
    open(f'{DST}/image_portrait_{nom}.txt', 'w').write(t); print(nom, len(t) // 1000, 'Ko')
