# Fabrique les matières des menus (métal usé, cuir, parchemin) et les portraits des titans.
# Utilisation : python3 matieres.py <dossier des rendus portrait_*.png> <dossier assets/integres>
import sys, struct, base64
import numpy as np, zstandard
from PIL import Image
from scipy import ndimage as nd
SRC, DST = sys.argv[1], sys.argv[2]
N = 256
g = np.random.default_rng(21)
yy, xx = np.mgrid[0:N, 0:N]
def bruit(base, octaves=5, perte=.55): # bruit qui se répète sans couture
    r = np.zeros((N, N)); a = 1.0; s = 0
    for o in range(octaves):
        n = min(N, base * 2 ** o); q = g.random((n, n)); q = np.pad(q, 2, mode='wrap'); k = N // n
        im = Image.fromarray((q * 255).astype('uint8')).resize(((n + 4) * k, (n + 4) * k), Image.BICUBIC)
        r += np.asarray(im)[2 * k:2 * k + N, 2 * k:2 * k + N] / 255 * a; s += a; a *= perte
    return r / s
def flou(a, r): # flou qui se répète aussi
    return nd.gaussian_filter(a, r, mode='wrap')
def ecrire(nom, im, alpha=False):
    im = im.convert('RGBA' if alpha else 'RGB'); l, h = im.size
    if alpha:
        q = im.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG); p = np.array(q.getpalette('RGBA') + [0] * 1024, 'uint8')[:1024]
        brut = struct.pack('<2H', l + 32768, h) + p.tobytes() + np.asarray(q, 'uint8').tobytes()
    else:
        q = im.quantize(palette=im.quantize(256, method=Image.Quantize.MEDIANCUT), dither=Image.Dither.NONE); p = np.array(q.getpalette('RGB') + [0] * 768, 'uint8')[:768]
        brut = struct.pack('<2H', l, h) + p.tobytes() + np.asarray(q, 'uint8').tobytes()
    t = base64.b64encode(zstandard.ZstdCompressor(level=19).compress(brut)).decode()
    open(f'{DST}/image_{nom}.txt', 'w').write(t); q.convert('RGBA').save(f'{SRC}/fini_{nom}.png'); print(nom, len(t) // 1000, 'Ko')
def couleur(v, a, b): v = np.clip(v, 0, 1)[..., None]; return np.array(a) * (1 - v) + np.array(b) * v
def rayures(n, force, long=(20, 90), pente=.12):
    r = np.zeros((N, N))
    for _ in range(n):
        x, y, l, a, f = g.integers(N), g.integers(N), g.integers(*long), (g.random() - .5) * pente * 2 + (np.pi / 2 if g.random() < .12 else 0), g.random() * force
        for t in range(l): r[int(y + np.sin(a) * t) % N, int(x + np.cos(a) * t) % N] += f * min(1, t / 6, (l - t) / 6)
    return r
# Métal usé : brossé, taché, rayé
bross = g.random((N, N)); bross = np.stack([np.convolve(np.pad(l, 24, mode='wrap'), np.ones(49) / 49, 'valid') for l in bross])
m = .5 + (bross - .5) * 1.5 + (bruit(4, 5) - .5) * .5 + rayures(60, .28) - rayures(40, .3)
tache = np.clip((bruit(4, 6, .62) - .55) * 5, 0, 1)
a = couleur(m, (34, 35, 38), (92, 92, 95)); a = a * (1 - tache[..., None] * .35) + np.array([88, 62, 42]) * tache[..., None] * .22
ecrire('metal', Image.fromarray(np.clip(a, 0, 255).astype('uint8')))
# Cuir : grain en cellules, plis doux, usure claire
P = g.random((520, 2)) * N; d1 = np.full((N, N), 1e9); d2 = d1.copy()
for px, py in P:
    dx, dy = np.abs(xx - px), np.abs(yy - py); d = np.hypot(np.minimum(dx, N - dx), np.minimum(dy, N - dy)); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
grain = np.clip((d2 - d1) / 4.5, 0, 1); relief = flou(grain, .7); gx = np.roll(relief, 1, 1) - np.roll(relief, -1, 1); gy = np.roll(relief, 1, 0) - np.roll(relief, -1, 0)
v = .42 + (relief - .6) * .32 - (gx + gy) * .42 + (bruit(4, 5) - .5) * .75 + np.clip(bruit(8, 4) - .62, 0, 1) * 1.6
a = couleur(v, (44, 26, 17), (148, 102, 66)); ecrire('cuir', Image.fromarray(np.clip(a, 0, 255).astype('uint8')))
# Parchemin : fibres, taches de thé
fib = rayures(420, .1, (10, 40), 3.1); v = .62 + (bruit(4, 6, .6) - .5) * .8 + fib - rayures(220, .12, (8, 30), 3.1) + (g.random((N, N)) - .5) * .05
a = couleur(v, (150, 122, 84), (232, 215, 178)); th = np.clip((bruit(4, 5) - .6) * 5, 0, 1); a = a * (1 - th[..., None] * .16)
ecrire('parchemin', Image.fromarray(np.clip(a, 0, 255).astype('uint8')))
# Portraits des titans, fond transparent
for id in ['assaillant', 'feminin', 'cuirasse', 'colossal', 'bestial', 'marteau', 'machoire']:
    im = Image.open(f'{SRC}/portrait_{id}.png').convert('RGBA').resize((224, 224), Image.LANCZOS)
    ecrire('portrait_' + id, im, True)
