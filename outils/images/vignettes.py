# Prépare l'image de chaque map (cartes de mission, écran de chargement) : ciel bien bleu, couleurs vives, puis format du jeu.
# Utilisation : python3 vignettes.py <dossier des rendus map_<Map>.png> <dossier assets/integres>
import sys, struct, base64
import numpy as np, zstandard
from PIL import Image, ImageFilter, ImageEnhance
SRC, DST = sys.argv[1], sys.argv[2]
L, H = 480, 270
def ecrire(nom, im):
    im = im.resize((L, H), Image.LANCZOS)
    q = im.quantize(palette=im.quantize(256, method=Image.Quantize.MEDIANCUT), dither=Image.Dither.FLOYDSTEINBERG)
    p = np.array(q.getpalette('RGB') + [0] * 768, 'uint8')[:768]
    brut = struct.pack('<2H', L, H) + p.tobytes() + np.asarray(q, 'uint8').tobytes()
    t = base64.b64encode(zstandard.ZstdCompressor(level=19).compress(brut)).decode()
    open(f'{DST}/image_{nom}.txt', 'w').write(t)
    q.convert('RGB').save(f'{SRC}/fini_{nom}.png'); print(nom, len(t) // 1000, 'Ko')
for f in ('Rempart', 'Quartiers', 'VilleHaute', 'Foret', 'Chateau', 'Essai'):
    im = Image.open(f'{SRC}/map_{f}.png').convert('RGB'); l, h = im.size
    im = im.crop((int(l * .02), int(h * .035), l - int(l * .02), h - int(h * .005))).resize((960, 540), Image.LANCZOS)
    a = np.asarray(im).astype(float) / 255
    r, v, b = a[..., 0], a[..., 1], a[..., 2]
    haut = np.clip(1 - np.linspace(0, 1, 540) / .36, 0, 1)[:, None]
    # Le ciel : clair, un peu bleu, en haut de l'image. Les nuages, plus gris, gardent leur couleur.
    ciel = np.clip((b - r) * 14, 0, 1) * np.clip((r + v + b - 1.75) * 5, 0, 1) * np.clip((b - v) * 30 + .2, 0, 1) * np.clip(haut * 6, 0, 1)
    ciel = np.asarray(Image.fromarray((ciel * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1))) / 255
    bleu = np.array([.24, .60, .97]) * haut[..., None] + np.array([.70, .89, 1.0]) * (1 - haut[..., None])
    a = a * (1 - ciel[..., None] * .85) + bleu * ciel[..., None] * .85
    nuage = np.clip(1 - np.abs(b - r) * 9, 0, 1) * np.clip(haut * 6, 0, 1) * np.clip((v - .42) * 6, 0, 1)
    a = a + nuage[..., None] * .10
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'))
    im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.28)).enhance(1.06)
    ecrire(f.lower(), im)
# Les raids : le titan (portrait_<titan>.png, fond transparent), un contour clair, devant la map où il attend.
# zoom, place à gauche et place en haut, pour une image de 960 x 540. Le Féminin est cadré tête et épaules.
CADRES = dict(assaillant=('quartiers', 1.12, 420, 10), feminin=('foret', .98, 330, 40), cuirasse=('villehaute', 1.12, 370, 0), colossal=('rempart', 1.12, 330, -30))
for nom, (carte, k, x, y) in CADRES.items():
    fond = Image.open(f'{SRC}/fini_{carte}.png').convert('RGB').resize((960, 540), Image.LANCZOS).filter(ImageFilter.GaussianBlur(5))
    fond = ImageEnhance.Brightness(fond).enhance(1.05).convert('RGBA')
    t = Image.open(f'{SRC}/portrait_{nom}.png').convert('RGBA')
    t = t.resize((int(t.width * k), int(t.height * k)), Image.LANCZOS)
    c = np.asarray(t).astype(float); c[..., :3] = 255 * np.clip(c[..., :3] / 255 * 1.12 + .02, 0, 1); t = Image.fromarray(c.astype('uint8'))
    toile = Image.new('RGBA', (960, 540)); toile.paste(t, (x, y))
    forme = toile.split()[3]
    lueur = forme.filter(ImageFilter.GaussianBlur(26)).point(lambda q: min(255, int(q * 1.1)))
    fond = Image.composite(Image.new('RGBA', fond.size, (255, 244, 205, 255)), fond, lueur.point(lambda q: int(q * .75)))
    bord = forme.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1))
    fond = Image.composite(Image.new('RGBA', fond.size, (30, 22, 52, 255)), fond, bord)
    fond.alpha_composite(toile)
    ecrire('boss_' + nom, ImageEnhance.Contrast(ImageEnhance.Color(fond.convert('RGB')).enhance(1.15)).enhance(1.04))
