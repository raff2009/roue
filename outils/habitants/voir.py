"""Aperçu des habitants. Usage : python3 voir.py dossier sortie.png"""
import sys, os, json; I = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(I, '../ennemis'))
import numpy as np; from voir import scene
S, o = sys.argv[1:3]; d = json.load(open(S + '/rigs.json')); PC = []
def lin(h): c = np.array([int(h[i:i+2], 16) for i in (1, 3, 5)])/255; return np.where(c <= .04045, c/12.92, ((c + .055)/1.055)**2.4)
x = -1.35
for n, pal in (('homme', 0), ('homme', 2), ('paysan', 3), ('femme', 0), ('femme', 1), ('garde', 4), ('garde', 4)):
    z = np.load(f'{S}/{n}.npz'); P, T, uv = z['P'], z['T'], z['uv']; q = P.copy()
    if x > 1.2: q[:, [0, 2]] *= -1
    from PIL import Image
    im = np.array([[int(h[i:i+2], 16) for i in (1, 3, 5)] for h in d['palettes'][pal]], 'u1').reshape(4, 4, 3)[::-1].repeat(8, 0).repeat(8, 1); Image.fromarray(im).save(f'{S}/pal{pal}.png'); PC.append((q + [x, 0, 0], T, f'{S}/pal{pal}.png', uv)); x += .45
scene(PC, o, cam=(0, .75, -5.2), vise=(0, .48, 0), champ=34, taille=(1500, 620), ech=20)
