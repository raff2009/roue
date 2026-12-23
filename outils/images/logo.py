# Dessine le logo du jeu : lettres de pierre fissurée, deux entailles rouges de lame derrière.
# Utilisation : python3 logo.py <police .ttf> <dossier assets/integres> <aperçu .png> [mot]
import sys, struct, base64
import numpy as np, zstandard
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd
POLICE, DST, APERCU = sys.argv[1:4]
MOT = sys.argv[4] if len(sys.argv) > 4 else 'VERTIGE'
W, H, K = 640, 132, 3 # taille finale, et finesse du dessin
w, h = W * K, H * K
g = np.random.default_rng(12)
def bruit(base, octaves=5, perte=.55):
    r = np.zeros((h, w)); a = 1.0; s = 0
    for o in range(octaves):
        n = base * 2 ** o
        r += np.asarray(Image.fromarray((g.random((max(2, n * h // w + 2), n)) * 255).astype('uint8')).resize((w, h), Image.BICUBIC)) / 255 * a; s += a; a *= perte
    return r / s
# Lettres : larges, puis étirées en hauteur, bien serrées
f = ImageFont.truetype(POLICE, 300)
L = [(c, f.getbbox(c)) for c in MOT]
haut = max(b[3] for _, b in L) - min(b[1] for _, b in L)
bande = Image.new('L', (4000, 600), 0); d = ImageDraw.Draw(bande); x = 40
for c, b in L:
    d.text((x - b[0], 100 - min(q[1] for _, q in L)), c, font=f, fill=255); x += b[2] - b[0] + 13
bande = bande.crop((40, 100, x - 13, 100 + haut))
LW, LH = int(w * .86), int(h * .75)
m = Image.new('L', (w, h), 0); m.paste(bande.resize((LW, LH), Image.LANCZOS), ((w - LW) // 2, int(h * .09)))
m = np.asarray(m).astype(float) / 255
yy, xx = np.mgrid[0:h, 0:w]
# Bords ébréchés
dist = nd.distance_transform_edt(m > .5)
m = nd.gaussian_filter(((dist - np.clip(bruit(60, 4) - .56, 0, 1) * 46) > .5).astype(float), .8)
dist = nd.distance_transform_edt(m > .5)
# Pierre : lumière du haut, grain, biseau, fissures
v = (yy - h * .09) / LH
a = .93 - .36 * np.clip(v, 0, 1) ** 1.2
a += (bruit(26, 6, .7) - .5) * .5 + (bruit(300, 2) - .5) * .16
relief = np.clip(dist / 9, 0, 1)
gy, gx = np.gradient(nd.gaussian_filter(relief, 2))
a += np.clip(gy * 5.5 + gx * 2.6, -.42, .3)
fiss = Image.new('L', (w, h), 0); d = ImageDraw.Draw(fiss)
for _ in range(46):
    px, py = g.integers(int(w * .09), int(w * .91)), g.integers(int(h * .12), int(h * .86)); an = g.random() * 6.3; ep = g.integers(2, 6)
    for _ in range(g.integers(4, 11)):
        nx, ny = px + np.cos(an) * 17, py + np.sin(an) * 17; d.line((px, py, nx, ny), fill=255, width=int(ep)); px, py = nx, ny; an += g.normal(0, .65); ep = max(1, ep - .5)
fi = np.asarray(fiss).astype(float) / 255
a = a * (1 - nd.gaussian_filter(fi, .9) * .8) + np.roll(nd.gaussian_filter(fi, 1), 3, 0) * .12
a *= 1 - np.clip(bruit(40, 4) - .6, 0, 1) * 2.6
rgb = np.clip(a, 0.05, 1)[..., None] * [1.0, .975, .94]
# Entailles rouges : deux longs coups de lame, avec des éclats
def entaille(x0, y0, x1, y1, ep):
    dx, dy = x1 - x0, y1 - y0; n = np.hypot(dx, dy)
    t = ((xx - x0) * dx + (yy - y0) * dy) / n / n; e = np.abs((xx - x0) * dy - (yy - y0) * dx) / n
    fil = bruit(9, 6, .8)
    return np.clip((np.clip(np.sin(np.clip(t, 0, 1) * np.pi), 0, 1) ** .55 * ep * (.35 + fil * 1.25) - e) / 5, 0, 1) * (fil > .37)
s = np.maximum(entaille(w * .0, h * .93, w * 1.0, h * .12, 30), entaille(w * .03, h * .2, w * .98, h * .9, 24))
feu = np.zeros((h, w)) # étincelles : de petits traits dans le sens des coups
for _ in range(190):
    t = g.random(); cote = g.integers(0, 2); pente = -.27 if cote else .25
    ex, ey = w * t + g.normal(0, 40), (h * .93 - h * .81 * t if cote else h * .2 + h * .7 * t) + g.normal(0, 42); r = g.random() * 1.6 + .9; lo = g.random() * 26 + 6; an = np.arctan(pente) + g.normal(0, .25)
    y0, y1, x0, x1 = [int(q) for q in (max(0, ey - 30), min(h, ey + 30), max(0, ex - 34), min(w, ex + 34))]
    if y1 > y0 and x1 > x0:
        X, Y = xx[y0:y1, x0:x1] - ex, yy[y0:y1, x0:x1] - ey; u = np.abs(X * np.cos(an) + Y * np.sin(an)) / lo; e = np.abs(Y * np.cos(an) - X * np.sin(an))
        feu[y0:y1, x0:x1] = np.maximum(feu[y0:y1, x0:x1], np.clip(r * 1.6 * (1 - u) - e, 0, 1))
rouge = np.stack([.42 + bruit(20) * .42, .03 + bruit(20) * .05, .035 + bruit(20) * .05], -1)
bord = np.minimum(np.minimum(xx, w - xx) / (w * .05), np.minimum(yy, h - yy) / (h * .06)); s *= np.clip(bord, 0, 1) * .92
ombre = np.clip(nd.gaussian_filter(nd.grey_dilation(m, size=(13, 13)), 7) * 1.25, 0, 1) * np.clip(np.minimum(yy, h - yy) / 30, 0, 1)
contour = nd.gaussian_filter(nd.grey_dilation(m, size=(11, 11)), 1.4)
feu *= np.clip(bord, 0, 1); s2 = np.maximum(s, feu)
rouge = rouge * (1 - feu[..., None]) + np.array([1., .5, .16]) * feu[..., None]; s = s2
C, A = rouge * s[..., None], s.copy()
for couche, al in ((np.zeros(3), ombre * .82), (np.array([.03, .03, .035]), contour), (rgb, m)):
    n = al + A * (1 - al); C = couche * al[..., None] + C * (1 - al[..., None]); A = n
C = C / np.maximum(A, 1e-3)[..., None]
im = np.concatenate([np.clip(C, 0, 1), np.clip(A, 0, 1)[..., None]], -1)
pm = im.copy(); pm[..., :3] *= pm[..., 3:]
pm = pm.reshape(H, K, W, K, 4).mean((1, 3)); pm[..., :3] /= np.maximum(pm[..., 3:], 1e-3)
im = Image.fromarray((np.clip(pm, 0, 1) * 255 + .5).astype('uint8'), 'RGBA')
q = im.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG)
p = np.array(q.getpalette('RGBA') + [0] * 1024, 'uint8')[:1024]
# Largeur + 32768 : la palette a une transparence.
brut = struct.pack('<2H', W + 32768, H) + p.tobytes() + np.asarray(q, 'uint8').tobytes()
t = base64.b64encode(zstandard.ZstdCompressor(level=19).compress(brut)).decode()
open(f'{DST}/image_logo.txt', 'w').write(t); print('logo', len(t) // 1000, 'Ko')
q.convert('RGBA').save(APERCU)
