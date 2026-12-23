# Fabrique l'icône (512 x 512) et la vignette (1920 x 1080) à mettre sur la page Roblox du jeu.
# Utilisation : python3 publication.py <décor 1920x1080 transparent> <colossal transparent> <logo transparent> <dossier de sortie>
import sys
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
decor, colosse, logo, sortie = (Image.open(sys.argv[1]).convert('RGBA'), Image.open(sys.argv[2]).convert('RGBA'), Image.open(sys.argv[3]).convert('RGBA'), sys.argv[4])
g = np.random.default_rng(8)
def nuage(L, H, base, octaves=6):
    r = np.zeros((H, L)); a = 1.0; s = 0
    for i in range(octaves):
        k = base * 2 ** i; r += np.asarray(Image.fromarray((g.random((k * H // L + 2, k)) * 255).astype('uint8')).resize((L, H), Image.BICUBIC)) / 255 * a; s += a; a *= .55
    return r / s
def ciel(L, H, feu):
    y, x = np.mgrid[0:H, 0:L]; u, v = x / L, y / H
    c = np.clip((nuage(L, H, 3) - .3) * 2, 0, 1)[..., None] * [.36, .31, .33] + [.05, .04, .045]
    f = np.clip(1 - np.hypot((u - feu[0]) * 1.0, (v - feu[1]) * 1.2) * 1.25, 0, 1)[..., None] * (.35 + nuage(L, H, 5)[..., None]) * [1.15, .40, .15]
    return Image.fromarray((np.clip(c + f, 0, 1) * 255).astype('uint8')).convert('RGBA')
def finir(im, fumee, braises, bas=.35):
    L, H = im.size; y, x = np.mgrid[0:H, 0:L]; u, v = x / L, y / H; a = np.asarray(im.convert('RGB')) / 255.
    s = np.clip((nuage(L, H, 4) - .42) * 2, 0, 1) * np.clip((v - bas) * 1.8, 0, 1) * fumee; a = a * (1 - s[..., None]) + s[..., None] * np.array([.17, .11, .10])
    b = np.zeros((H, L))
    for _ in range(braises):
        X, Y, r = g.integers(8, L - 8), g.integers(H // 6, H - 6), (g.random() * 1.6 + .7) * L / 1280; R = int(r * 5) + 1
        sy, sx = slice(max(0, Y - R), min(H, Y + R)), slice(max(0, X - R), min(L, X + R)); yy, xx = np.mgrid[sy, sx]; b[sy, sx] += np.exp(-((xx - X) ** 2 + (yy - Y) ** 2) / (r * r))
    a = a + b[..., None] * [1, .45, .14]; a *= np.clip(1.15 - ((u - .5) ** 2 + (v - .5) ** 2) * 1.1, 0, 1)[..., None]
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'))
def poser_logo(im, largeur, haut):
    l = logo.crop(logo.getbbox()); l = l.resize((largeur, l.height * largeur // l.width), Image.LANCZOS); x = (im.width - largeur) // 2
    o = Image.new('RGBA', im.size); o.paste((0, 0, 0, 255), (x, haut + 6), l.getchannel('A')); o = o.filter(ImageFilter.GaussianBlur(largeur / 55)); im = im.convert('RGBA'); im.alpha_composite(o); im.alpha_composite(o); im.alpha_composite(l, (x, haut)); return im.convert('RGB')
# vignette
v = ciel(1920, 1080, (.9, .5)); d = decor.resize((1920, 1080), Image.LANCZOS); al = d.getchannel('A'); d = ImageEnhance.Brightness(d.convert('RGB')).enhance(1.45).convert('RGBA'); d.putalpha(al); v.alpha_composite(d)
poser_logo(finir(v, .4, 230), 980, 26).save(f'{sortie}/vignette.png')
# icône : le visage du colosse en gros, le nom en bas
n = 1024; i = ciel(n, n, (.5, .35)); c = colosse.crop(colosse.getbbox()); k = float(sys.argv[5]) if len(sys.argv) > 5 else 1.0
t = int(n * 1.5 * k); c = c.resize((t, c.height * t // c.width), Image.LANCZOS); al = c.getchannel('A'); c = ImageEnhance.Contrast(ImageEnhance.Brightness(c.convert('RGB')).enhance(1.25)).enhance(1.1).convert('RGBA'); c.putalpha(al)
halo = Image.new('RGBA', i.size); halo.paste((255, 110, 40, 255), ((n - t) // 2, int(n * .07)), al); i.alpha_composite(halo.filter(ImageFilter.GaussianBlur(26))); i.alpha_composite(c, (0, int(n * .07)), ((t - n) // 2, 0, (t + n) // 2, min(c.height, int(n * .93))))
poser_logo(finir(i, .75, 120, .5), 940, 735).resize((512, 512), Image.LANCZOS).save(f'{sortie}/icone.png')
