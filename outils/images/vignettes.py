# Prépare les images du panneau « Jouer » : lumière, fumée, braises, puis format du jeu.
# Utilisation : python3 vignettes.py <dossier des rendus> <dossier assets/integres>
import sys, struct, base64
import numpy as np, zstandard
from PIL import Image, ImageFilter
SRC, DST = sys.argv[1], sys.argv[2]
L, H = 480, 270
g = np.random.default_rng(4)
def nuage(l, h, base=4, octaves=5):
    r = np.zeros((h, l)); a = 1.0; s = 0
    for o in range(octaves):
        n = base * 2 ** o
        im = Image.fromarray((g.random((max(2, n * h // l + 1), n)) * 255).astype('uint8')).resize((l, h), Image.BICUBIC)
        r += np.asarray(im) / 255 * a; s += a; a *= 0.55
    return r / s
def ecrire(nom, im):
    im = im.resize((L, H), Image.LANCZOS)
    q = im.quantize(palette=im.quantize(256, method=Image.Quantize.MEDIANCUT), dither=Image.Dither.FLOYDSTEINBERG)
    p = np.array(q.getpalette('RGB') + [0] * 768, 'uint8')[:768]
    brut = struct.pack('<2H', L, H) + p.tobytes() + np.asarray(q, 'uint8').tobytes()
    t = base64.b64encode(zstandard.ZstdCompressor(level=19).compress(brut)).decode()
    open(f'{DST}/image_{nom}.txt', 'w').write(t)
    q.convert('RGB').save(f'{SRC}/fini_{nom}.png'); print(nom, len(t) // 1000, 'Ko')
yy, xx = np.mgrid[0:540, 0:960]; u, v = xx / 960, yy / 540
vign = np.clip(1.12 - ((u - .5) ** 2 * 1.7 + (v - .5) ** 2 * 1.5), 0, 1)
for f, nom in dict(Rempart='rempart', Quartiers='quartiers', VilleHaute='villehaute', Foret='foret', Chateau='chateau', Essai='essai').items():
    a = np.asarray(Image.open(f'{SRC}/carte_{f}.png').convert('RGB')).astype(float) / 255
    gris = a @ [.3, .59, .11]
    a = gris[..., None] * .22 + a * .78
    haut = np.clip(1 - v / .45, 0, 1)
    n = nuage(960, 540, 3)
    ciel = haut * (gris > .5) * np.clip((n - .38) * 2.6, 0, 1)
    a = a * (1 - ciel[..., None] * .42) # nuages lourds dans le ciel
    a = np.clip((a - .5) * 1.18 + .47, 0, 1) * vign[..., None]
    a = a ** 1.08 * [1.03, .98, .96]
    ecrire(nom, Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')))
for nom, teinte in dict(assaillant=(.62, .16, .08), feminin=(.55, .12, .14), cuirasse=(.6, .26, .1), colossal=(.7, .14, .06)).items():
    t = Image.open(f'{SRC}/boss_{nom}.png').convert('RGBA')
    n = nuage(960, 540, 3); m = nuage(960, 540, 6)
    feu = np.clip(1 - np.hypot((u - .62) * 1.3, v - .75) * 1.25, 0, 1) ** 1.4
    fond = np.stack([.035 + n * .10 + feu * c * (.35 + n * .9) for c in teinte], -1)
    fond = Image.fromarray((np.clip(fond, 0, 1) * 255).astype('uint8')).convert('RGBA')
    halo = t.split()[3].filter(ImageFilter.GaussianBlur(22))
    fond = Image.composite(Image.new('RGBA', fond.size, tuple(int(c * 200) for c in teinte) + (255,)), fond, halo.point(lambda x: int(x * .35)))
    fond.alpha_composite(t)
    a = np.asarray(fond.convert('RGB')).astype(float) / 255
    bas = np.clip((v - .55) / .45, 0, 1) * np.clip(m * 1.7 - .2, 0, 1)
    a = a * (1 - bas[..., None] * .8) + np.array(teinte) * bas[..., None] * .16 # fumée en bas
    br = np.zeros((540, 960))
    for _ in range(90):
        x, y, r = g.integers(4, 956), int(540 - abs(g.normal(0, 240))) % 540, g.random() * 1.8 + .7
        br += np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / (r * r)) * (g.random() * .8 + .4)
    a = a + br[..., None] * [1, .45, .14]
    a = np.clip(a * vign[..., None], 0, 1)
    ecrire('boss_' + nom, Image.fromarray((a * 255).astype('uint8')))
