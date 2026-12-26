# Dessine le logo du jeu : grosses lettres rondes en relief, dorées, sur un coup de lame rouge.
# Utilisation : python3 logo.py <police .ttf> <dossier assets/integres> <aperçu .png> [mot]
import sys, struct, base64
import numpy as np, zstandard
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd
POLICE, DST, APERCU = sys.argv[1:4]
MOT = sys.argv[4] if len(sys.argv) > 4 else 'VERTIGE'
W, H, K = 640, 200, 3 # taille finale, et finesse du dessin
w, h = W * K, H * K
NOIR = (22, 13, 34)
def masque(): return Image.new('L', (w, h), 0)
# Les lettres : plus grandes au milieu, posées sur un arc, un peu penchées.
n = len(MOT); lettres = []
total = 0
for i, c in enumerate(MOT):
    u = (i - (n - 1) / 2) / ((n - 1) / 2)
    t = int((118 - 14 * u * u + (12 if i in (0, n - 1) else 0)) * K)
    f = ImageFont.truetype(POLICE, t); b = f.getbbox(c)
    lettres.append((c, u, f, b)); total += b[2] - b[0]
ecart = 5 * K; total += ecart * (n - 1)
face = masque(); x = (w - total) / 2
for c, u, f, b in lettres:
    l, a = b[2] - b[0], b[3] - b[1]
    m = Image.new('L', (l + 120, a + 120), 0); ImageDraw.Draw(m).text((60 - b[0], 60 - b[1]), c, font=f, fill=255)
    m = m.rotate(-u * 5, Image.BICUBIC, center=(m.width / 2, m.height / 2))
    y = 84 * K + 15 * K * u * u - a / 2
    p = masque(); p.paste(m, (int(x - 60), int(y - 60))); face = Image.fromarray(np.maximum(np.asarray(face), np.asarray(p))); x += l + ecart
F = np.asarray(face).astype(float) / 255
F = nd.gaussian_filter(F, 1.2)
def gonfler(m, r): return np.clip(r - nd.distance_transform_edt(m < .5) + .5, 0, 1) if r > 0 else m
yy, xx = np.mgrid[0:h, 0:w]
# Le relief : la face, copiée vers le bas.
E = F.copy()
for d in range(1, 16 * K): E = np.maximum(E, np.roll(F, d, 0))
img = np.zeros((h, w, 3)); al = np.zeros((h, w))
def poser(m, couleur):
    global img, al
    c = np.asarray(couleur, float); c = c if c.ndim == 3 else np.broadcast_to(c, (h, w, 3))
    img = img * (1 - m[..., None]) + c * m[..., None]; al = al + m * (1 - al)
# Derrière : un grand coup de lame rouge, en croissant, avec son contour.
t = np.clip((xx - w * .02) / (w * .96), 0, 1)
milieu = h * (.80 - .52 * t) + np.sin(t * np.pi) * h * .10
ep = np.sin(t * np.pi) ** .7 * h * .115
lame = np.clip((ep - np.abs(yy - milieu)) / 2 + .5, 0, 1) * (t > 0) * (t < 1)
poser(gonfler(lame, 5 * K), NOIR); poser(lame, np.stack([255 - 60 * (yy > milieu), 59 - 40 * (yy > milieu), 78 - 36 * (yy > milieu)], -1))
fil = np.clip((ep * .26 - np.abs(yy - milieu + ep * .42)) / 2 + .5, 0, 1) * (t > .1) * (t < .9); poser(fil, (255, 158, 166))
# Contour noir, filet blanc, relief orange, puis la face dorée.
poser(gonfler(E, 8 * K), NOIR)
v = np.clip((yy - 34 * K) / (100 * K), 0, 1)
bas = np.stack([196 - 60 * v, 84 - 40 * v, 10 + 14 * v], -1); poser(E, bas)
haut_, bas_ = np.array([255, 236, 120.]), np.array([255, 158, 20.]); g = np.clip((yy - 34 * K) / (96 * K), 0, 1)[..., None]
poser(F, haut_ * (1 - g) + bas_ * g)
D = nd.distance_transform_edt(F > .5)
bord = np.clip((3.2 * K - D) / 2, 0, 1) * (F > .5) # arête claire en haut, sombre en bas
gy, gx = np.gradient(nd.gaussian_filter(np.clip(D / (5 * K), 0, 1), 3)); lum = np.clip((gy * .9 + gx * .45) * 26, -1, 1)
img = np.where((bord > 0)[..., None], np.clip(img + (np.clip(lum, 0, 1)[..., None] * (np.array([255, 255, 235]) - img) * .9 - np.clip(-lum, 0, 1)[..., None] * img * .3) * bord[..., None], 0, 255), img)
reflet = np.clip((D - 5.5 * K) / 3, 0, 1) * np.clip(((62 * K + np.sin(xx / w * np.pi) * -3 * K) - yy) / 4 + .5, 0, 1); img = img * (1 - .5 * reflet[..., None]) + np.array([255, 255, 240]) * .5 * reflet[..., None]
# Trois petits éclats de lumière.
def eclat(cx, cy, r):
    dx, dy = np.abs(xx - cx * K) / (r * K), np.abs(yy - cy * K) / (r * K); m = np.clip((1 - (dx ** .5 + dy ** .5)) * 14, 0, 1); poser(m, (255, 255, 255))
eclat(118, 40, 15); eclat(396, 30, 12); eclat(548, 66, 17)
im = Image.fromarray(np.dstack([np.clip(img, 0, 255), al * 255]).astype('uint8'), 'RGBA')
a = np.asarray(im).astype(float); a[..., :3] *= a[..., 3:] / 255
p = np.asarray(Image.fromarray(a.astype('uint8'), 'RGBA').resize((W, H), Image.LANCZOS)).astype(float); p[..., :3] = np.where(p[..., 3:] > 0, np.clip(p[..., :3] / np.maximum(p[..., 3:], 1) * 255, 0, 255), 0)
im = Image.fromarray(p.astype('uint8'), 'RGBA'); im.save(APERCU)
q = im.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE); pal = np.array(q.getpalette('RGBA')).reshape(-1, 4); pal = np.vstack([pal, np.zeros((256 - len(pal), 4), int)]).astype('uint8')
b = struct.pack('<2H', W + 32768, H) + pal.tobytes() + np.asarray(q).astype('uint8').tobytes()
t = base64.b64encode(zstandard.ZstdCompressor(19).compress(b)).decode()
open(f'{DST}/image_logo.txt', 'w').write(t); print('logo', len(t) // 1000, 'Ko')
