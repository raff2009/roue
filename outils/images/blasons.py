# Dessine l'écu des familles : le fond et le bord, en blanc. Le jeu les colorie avec Config/Familles.
# Utilisation : python3 blasons.py <dossier assets/integres> <aperçu .png>
import sys, struct, base64
import numpy as np, zstandard
from PIL import Image, ImageDraw, ImageFilter
DST, APERCU = sys.argv[1:3]
L, H, K = 128, 148, 6
def ecu(marge):
    im = Image.new('L', (L * K, H * K), 0); d = ImageDraw.Draw(im); m = marge * K; w, h = L * K, H * K
    pts = [(m + 10 * K, m), (w - m - 10 * K, m), (w - m, m + 10 * K)]
    n = 40
    for i in range(n + 1): # le côté droit descend en pointe
        t = i / n; x = (w - m) - (w / 2 - m) * t ** 2.3; y = h * .44 + (h - m - h * .44) * (1 - (1 - t) ** 1.35) if i else h * .44
        pts.append((x, y))
    for i in range(n, -1, -1):
        t = i / n; x = m + (w / 2 - m) * t ** 2.3; y = h * .44 + (h - m - h * .44) * (1 - (1 - t) ** 1.35) if i else h * .44
        pts.append((x, y))
    pts.append((m, m + 10 * K)); d.polygon(pts, fill=255)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(K * 1.6)).point(lambda v: 255 if v > 127 else 0)).astype(float) / 255
yy, xx = np.mgrid[0:H * K, 0:L * K]
contour, bord, dedans = ecu(2), ecu(7), ecu(17)
def ecrire(nom, gris, alpha):
    a = np.dstack([gris * alpha, alpha]) * 255
    im = Image.fromarray(np.dstack([a[..., 0]] * 3 + [a[..., 1]]).clip(0, 255).astype('uint8'), 'RGBA').resize((L, H), Image.LANCZOS)
    p = np.asarray(im).astype(float); p[..., :3] = np.where(p[..., 3:] > 0, np.clip(p[..., :3] / np.maximum(p[..., 3:], 1) * 255, 0, 255), 0); im = Image.fromarray(p.astype('uint8'), 'RGBA')
    q = im.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE); pal = np.array(q.getpalette('RGBA')).reshape(-1, 4); pal = np.vstack([pal, np.zeros((256 - len(pal), 4), int)]).astype('uint8')
    t = base64.b64encode(zstandard.ZstdCompressor(level=19).compress(struct.pack('<2H', L + 32768, H) + pal.tobytes() + np.asarray(q).astype('uint8').tobytes())).decode()
    open(f'{DST}/image_{nom}.txt', 'w').write(t); print(nom, len(t) // 1000, 'Ko'); return im
v = yy / (H * K)
fond = ecrire('blason', np.where(contour > 0, np.where(bord > 0, 1.0 - .22 * v - .16 * (xx > L * K / 2), .07), 0), contour)
g = 1.0 - .30 * v; clair = np.clip((ecu(8) - ecu(10)), 0, 1)
g = np.where(clair > 0, np.minimum(1, g + .18), g); ombre = np.clip(ecu(14.4) - dedans, 0, 1); g = np.where(ombre > 0, .22, g)
rebord = ecrire('blason_bord', g, np.clip(bord - dedans, 0, 1))
def teinter(im, c): a = np.asarray(im).astype(float); a[..., :3] *= np.array(c) / 255; return Image.fromarray(a.astype('uint8'), 'RGBA')
vue = Image.new('RGBA', (L * 4, H), (200, 60, 80, 255))
for i, (c, f) in enumerate([((232, 40, 60), (42, 15, 30)), ((255, 201, 40), (90, 42, 140)), ((201, 214, 232), (43, 76, 134)), ((255, 224, 138), (138, 90, 18))]):
    vue.alpha_composite(teinter(fond, f), (i * L, 0)); vue.alpha_composite(teinter(rebord, c), (i * L, 0))
vue.convert('RGB').save(APERCU)
