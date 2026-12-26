"""Range les icônes dans deux planches (512 x 1024 points, 32 cases de 128) avec leur contour noir.
   python3 planches.py <dossier des icônes> <assets/integres> <src/partage/Config/Icones.luau>"""
import sys, os, struct, base64
import numpy as np, zstandard
from PIL import Image
from scipy import ndimage as nd
from scipy.cluster.vq import kmeans2
from scipy.spatial import cKDTree
SRC, DST, LUA = sys.argv[1:4]
CASE, COL, LIG = 128, 4, 8
ENCRE = np.array([22, 14, 34.])
def cerner(nom):
    a = np.asarray(Image.open(f'{SRC}/{nom}.png').convert('RGBA')).astype(float) / 255; n = a.shape[0]
    i = np.asarray(Image.open(f'{SRC}/{nom}_id.png').convert('RGBA')).astype(int)
    c = a[..., :3]
    g = c.mean(-1, keepdims=True); c = np.clip(g + (c - g) * 1.14, 0, 1) # couleurs franches
    k = i[..., 0] * 65536 + i[..., 1] * 256 + i[..., 2]; plein = i[..., 3] > 128
    f = np.zeros((n, n), bool)
    for dy, dx in ((0, 1), (1, 0)):
        q = np.roll(k, (dy, dx), (0, 1)); d = np.abs(i[..., :3] - np.roll(i[..., :3], (dy, dx), (0, 1))).sum(-1) > 6
        f |= d & plein & np.roll(plein, (dy, dx), (0, 1))
    trait = np.clip(2.6 - nd.distance_transform_edt(~f), 0, 1) * .62 * plein
    c = c * (1 - trait[..., None]) + ENCRE / 255 * trait[..., None]
    dist = nd.distance_transform_edt(a[..., 3] < .5); bord = np.clip(11.5 - dist, 0, 1) # contour épais
    al = a[..., 3:]; rgb = c * al + ENCRE / 255 * (1 - al); al = np.maximum(al[..., 0], bord)
    ys, xs = np.where(al > .02); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    m = max(y1 - y0, x1 - x0) + 4; cy, cx = (y0 + y1) / 2, (x0 + x1) / 2
    r = np.zeros((m, m, 4)); r[..., :3] = ENCRE / 255; oy, ox = int(round(m / 2 - (cy - y0))), int(round(m / 2 - (cx - x0)))
    r[oy:oy + y1 - y0, ox:ox + x1 - x0, :3] = rgb[y0:y1, x0:x1]; r[oy:oy + y1 - y0, ox:ox + x1 - x0, 3] = al[y0:y1, x0:x1]
    p = r.copy(); p[..., :3] *= p[..., 3:]
    z = np.stack([np.asarray(Image.fromarray(p[..., j].astype('float32')).resize((CASE, CASE), Image.LANCZOS)) for j in range(4)], -1)
    z[..., :3] /= np.maximum(z[..., 3:], 1e-3); return np.clip(z, 0, 1)
noms = sorted(f[:-4] for f in os.listdir(SRC) if f.endswith('.png') and not f.endswith('_id.png') and not f.startswith('_'))
print(len(noms), 'icônes'); assert len(noms) <= 2 * COL * LIG
lignes = []
def ranger(P, nom, voir):
    """256 couleurs avec transparence, compressé, au format des images du jeu."""
    H, W = P.shape[:2]; v = (P * 255).round().astype('uint8').reshape(-1, 4); w = v.astype(float)
    if (v[:, :3] == 255).all(): # blanc : la palette ne sert qu'à la transparence
        pal = np.full((256, 4), 255, 'uint8'); pal[:, 3] = np.arange(256); idx = v[:, 3]
    else:
        vis = v[:, 3] > 6; w[:, :3] = w[:, :3] * (w[:, 3:] / 255); g = np.random.default_rng(3); ech = w[vis]; ech = ech[g.choice(len(ech), min(60000, len(ech)), False)]
        cen, _ = kmeans2(ech, 255, 24, minit='++', seed=5)
        idx = np.zeros(len(v), 'uint8'); idx[vis] = cKDTree(cen).query(w[vis])[1] + 1
        pal = np.zeros((256, 4)); al = np.clip(cen[:, 3:], 1, 255); pal[1:, :3] = np.clip(cen[:, :3] / (al / 255), 0, 255); pal[1:, 3] = np.clip(cen[:, 3], 0, 255); pal[0, :3] = ENCRE
        pal[1:][pal[1:, 3] > 247, 3] = 255; pal = pal.round().astype('uint8')
    brut = struct.pack('<2H', W + 32768, H) + pal.tobytes() + idx.tobytes()
    t = base64.b64encode(zstandard.ZstdCompressor(level=19).compress(brut)).decode(); open(f'{DST}/image_{nom}.txt', 'w').write(t); print(nom, len(t) // 1000, 'Ko')
    if voir: Image.fromarray(pal[idx].reshape(H, W, 4)).save(f'{voir}/_{nom}.png')
for b in range(2):
    P = np.zeros((LIG * CASE, COL * CASE, 4)); P[..., :3] = ENCRE / 255
    for j, nom in enumerate(noms[b::2]):
        x, y = j % COL, j // COL; P[y * CASE:(y + 1) * CASE, x * CASE:(x + 1) * CASE] = cerner(nom); lignes.append((nom, b + 1, x * CASE, y * CASE))
    ranger(P, f'icones{b + 1}', SRC)
# Petit motif répété (éclairs, étoiles et ronds penchés) et rayons de lumière : blancs, la couleur vient du jeu.
from PIL import ImageDraw
import math
def motif():
    n = 512; im = Image.new('L', (n, n), 0); d = ImageDraw.Draw(im)
    def dessin(cx, cy, pts, r):
        for ox in (-n, 0, n):
            for oy in (-n, 0, n): d.polygon([(cx + ox + r * (x * .9 - y * .42), cy + oy + r * (x * .42 + y * .9)) for x, y in pts], fill=255)
    ecl = [(.18, -1.02), (-.62, .12), (-.08, .12), (-.3, 1.02), (.66, -.26), (.1, -.26), (.5, -1.02)]
    eto = [((1 if i % 2 == 0 else .48) * math.sin(i * math.pi / 5), -(1 if i % 2 == 0 else .48) * math.cos(i * math.pi / 5)) for i in range(10)]
    los = [(0, -1), (.5, 0), (0, 1), (-.5, 0)]
    dessin(128, 128, ecl, 78); dessin(384, 384, ecl, 78); dessin(384, 128, eto, 66); dessin(128, 384, los, 74)
    for x, y in ((0, 0), (256, 256), (0, 256), (256, 0)):
        for ox in (0, n):
            for oy in (0, n): d.ellipse([x + ox - 18, y + oy - 18, x + ox + 18, y + oy + 18], fill=255)
    a = np.asarray(im.resize((128, 128), Image.LANCZOS)) / 255.; return np.dstack([np.ones((128, 128, 3)), a])
def rayons():
    n = 256; y, x = np.mgrid[0:n, 0:n] - (n - 1) / 2; r = np.hypot(x, y) / (n / 2); t = np.arctan2(y, x)
    k = np.clip((np.sin(t * 12) + .12) * r * 14 + .5, 0, 1); a = k * np.clip(1.02 - r, 0, 1) ** .75; a = np.where(r < 1, a, 0)
    return np.dstack([np.ones((n, n, 3)), a])
ranger(motif(), 'motif', None); ranger(rayons(), 'rayons', None)
with open(LUA, 'w') as f:
    f.write('''--!strict
-- Les grosses icônes en relief, rangées dans deux images. Fichier écrit par outils/images/planches.py : ne pas le modifier à la main.
-- Pour mettre ta propre icône à la place d'une autre, écris-la dans Config/ThemeMenu (Icones).
-- nom = { planche, x, y }, en points. Chaque case fait 128 x 128.
return {
''')
    for nom, b, x, y in sorted(lignes): f.write(f'	{nom} = {{ {b}, {x}, {y} }},\n')
    f.write('} :: { [string]: { number } }\n')
