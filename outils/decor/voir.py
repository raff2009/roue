"""Aperçu : python3 voir.py sortie.json [modèles] — écrit les couches et les masses pour le rendu."""
import sys, json, base64
import numpy as np
from bati import COUCHES
import maisons, batiments, objets, nature, animaux, ruines
TOUS = {**maisons.MODELES, **batiments.MODELES, **objets.MODELES, **nature.MODELES, **animaux.MODELES, **ruines.MAISONS, **ruines.OBJETS}
MONTES = {n: (lambda g, n=n: animaux.monter(n)) for n in ('cheval', 'mouton', 'chat', 'poule', 'oiseau')}
def graine(n): return sum(ord(c)*(i + 3) for i, c in enumerate(n)) % 9973
def b64(a, t): return base64.b64encode(np.ascontiguousarray(np.asarray(a).astype(t)).tobytes()).decode()
def garnir(b): # pose les touffes, seulement pour l'image
    g = {'rond': 'touffe', 'peuplier': 'touffe', 'aiguilles': 'aiguilles', 'retombant': 'retombant'}.get(getattr(b, 'genre', None))
    if g:
        t = TOUS[g](graine(g)).c['feuilles']
        for i, q in enumerate(b.touffes): b.c['feuilles'].ajouter(t, objets.rot(0, i*1.7, 0) @ np.diag([1, q[4], 1]), np.array(q[:3]), q[3])
def exporter(b): return dict(c={k: dict(P=b64(b.c[k].tout()[0], '<f4'), T=b64(b.c[k].tout()[1], '<u4')) for k in COUCHES if b.c[k].n}, m=[m for m in b.masses if m['r'] not in ('Loin', 'Invisible')] if b.c['bois'].n or b.c['pierre'].n or b.c['feuilles'].n else b.masses)
if __name__ == '__main__':
    r = {}
    for n in sys.argv[2:] or TOUS:
        b = {**TOUS, **MONTES}[n](graine(n)); c = {k: b.c[k].tris() for k in COUCHES if b.c[k].n}; print(n.ljust(16), 'tris', c, 'total', sum(c.values()), 'masses', len(b.masses)); garnir(b); r[n] = exporter(b)
    json.dump(r, open(sys.argv[1], 'w'))
