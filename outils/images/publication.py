# Fabrique l'icône (512 x 512) et la vignette (1920 x 1080) à mettre sur la page Roblox du jeu : ciel bleu, titans fournis, logo du jeu.
# Utilisation : python3 publication.py <dossier des rendus portrait_*.png et map_*.png> <assets/integres> <assets/publication>
import sys, struct, base64
import numpy as np, zstandard
from PIL import Image, ImageEnhance, ImageFilter
SRC, INT, DST = sys.argv[1:4]
def lire(nom): # une image du jeu, avec sa transparence
    b = zstandard.ZstdDecompressor().decompress(base64.b64decode(open(f'{INT}/image_{nom}.txt').read())); l, h = struct.unpack('<2H', b[:4]); l -= 32768
    p = np.frombuffer(b[4:1028], 'uint8').reshape(256, 4); return Image.fromarray(p[np.frombuffer(b[1028:1028 + l * h], 'uint8')].reshape(h, l, 4), 'RGBA')
def fond(carte, L, H, flou, zoom=1.0, haut=.35):
    im = Image.open(f'{SRC}/map_{carte}.png').convert('RGB'); im = im.crop((0, int(im.height * .035), im.width, im.height)); k = max(L / im.width, H / im.height) * zoom; im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)
    x, y = (im.width - L) // 2, int((im.height - H) * haut); im = im.crop((x, y, x + L, y + H))
    a = np.asarray(im).astype(float) / 255; v = np.linspace(0, 1, H)[:, None, None]
    ciel = np.clip((a[..., 2:] - a[..., :1]) * 8, 0, 1) * np.clip((a.sum(2, keepdims=True) - 1.6) * 4, 0, 1) * np.clip((.62 - v) * 6, 0, 1)
    a = a * (1 - ciel * .8) + (np.array([.16, .52, .98]) * (1 - v) + np.array([.78, .93, 1.0]) * v) * ciel * .8
    return ImageEnhance.Color(Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(flou))).enhance(1.25).convert('RGBA')
def poser(im, nom, haut, x, y, trait): # un titan, avec sa lueur et son contour sombre
    t = Image.open(f'{SRC}/portrait_{nom}.png').convert('RGBA'); t = t.crop(t.getbbox()); t = t.resize((t.width * haut // t.height, haut), Image.LANCZOS)
    al = t.getchannel('A'); t = ImageEnhance.Contrast(ImageEnhance.Brightness(t.convert('RGB')).enhance(1.18)).enhance(1.08).convert('RGBA'); t.putalpha(al)
    c = Image.new('RGBA', im.size); c.paste(t, (x - t.width // 2, y)); f = c.getchannel('A')
    im = Image.composite(Image.new('RGBA', im.size, (255, 240, 190, 255)), im, f.filter(ImageFilter.GaussianBlur(trait * 4)).point(lambda q: int(q * .7)))
    im = Image.composite(Image.new('RGBA', im.size, (24, 14, 36, 255)), im, f.filter(ImageFilter.MaxFilter(trait * 2 + 1)).filter(ImageFilter.GaussianBlur(1.2)))
    im.alpha_composite(c); return im
def nom_du_jeu(im, large, y):
    l = lire('logo'); l = l.crop(l.getbbox()); l = l.resize((large, l.height * large // l.width), Image.LANCZOS); x = (im.width - large) // 2
    o = Image.new('RGBA', im.size); o.paste((10, 4, 24, 235), (x, y + large // 70), l.getchannel('A')); im.alpha_composite(o.filter(ImageFilter.GaussianBlur(large / 45))); im.alpha_composite(l, (x, y)); return im
v = fond('Rempart', 1920, 1080, 2.5)
for nom, haut, x, y in (('colossal', 1010, 960, 70), ('feminin', 760, 330, 560), ('cuirasse', 680, 1600, 400), ('bestial', 520, 1270, 560), ('assaillant', 620, 690, 460)): v = poser(v, nom, haut, x, y, 5)
nom_du_jeu(v, 1120, 730).convert('RGB').save(f'{DST}/vignette.png')
i = poser(fond('Quartiers', 1024, 1024, 6), 'colossal', 1060, 512, 60, 9)
nom_du_jeu(i, 940, 720).convert('RGB').resize((512, 512), Image.LANCZOS).save(f'{DST}/icone.png')
