"""Écrit toutes les formes du décor dans assets/integres et leur liste dans src/partage/Commun/PiecesDecor.luau
et src/partage/Maps/Masses.luau. Usage : python3 tout.py [modèles…]  (sans rien : tout)"""
import sys, os, glob, json, concurrent.futures as cf
import numpy as np
from base import *
from bati import COUCHES
import maisons, batiments, objets, nature, animaux, ruines
FAMILLES = dict(maison={**maisons.MODELES, **{k: v for k, v in batiments.MODELES.items()}, **ruines.MAISONS}, objet={**objets.MODELES, **ruines.OBJETS}, nature=nature.MODELES, animal=animaux.MODELES)
TEINTES = { # couche -> teinte particulière (sinon la palette)
    'toit_creve': dict(accent='suie', bois='brule'), 'toit_creve_b': dict(accent='suie', bois='brule'),
    'tonneau': dict(bois='chene'), 'caisse': dict(bois='caisse'), 'charrette': dict(bois='chene'), 'charrette_foin': dict(bois='chene', feuilles='foin'), 'bois_empile': dict(bois='buche'), 'foin': dict(feuilles='foin', bois='chene'), 'banc': dict(bois='caisse'), 'cloture': dict(bois='gris_bois'), 'abreuvoir': dict(bois='chene', vitres='eau'),
    'lampadaire': dict(bois='fer'), 'sacs': dict(enduit='toile', bois='corde'), 'pot': dict(accent='terre_cuite', enduit='petale'), 'canon': dict(accent='bronze', bois='chene'), 'torche': dict(bois='fer'), 'wagonnet': dict(bois='chene'), 'chaine': dict(bois='fer'), 'ravitaillement': dict(bois='caisse', accent='fer', enduit='acier'), 'barque': dict(bois='coque'),
    'pan_mur': dict(pierre='mur'), 'pan_mur_b': dict(pierre='mur'), 'fissure': dict(accent='ombre', pierre='mur'), 'mousse_mur': dict(feuilles='mousse'), 'rocher': dict(pierre='roche', feuilles='mousse'), 'rocher_b': dict(pierre='roche', feuilles='mousse'),
    **{f'enseigne_{k}': dict(bois='chene', accent='or') for k in ('chope', 'pain', 'botte', 'marteau', 'cle')}, 'chene': dict(bois='ecorce'), 'hetre': dict(bois='ecorce_claire'), 'bouleau': dict(bois='ecorce_blanche'), 'peuplier': dict(bois='ecorce'), 'sapin': dict(bois='ecorce_rousse'), 'saule': dict(bois='ecorce'), 'mort': dict(bois='bois_mort'), 'geant': dict(bois='ecorce_rousse', feuilles='mousse'), 'souche': dict(bois='ecorce', enduit='aubier', feuilles='mousse'),
    'buisson': dict(accent='petale'), 'rideau': dict(enduit='toile', bois='chene'), 'fleurs': dict(accent='petale', enduit='coeur'), 'ble': dict(feuilles='ble'), 'roseau': dict(bois='quenouille'), 'cheval_corps': dict(bois='robe', accent='criniere'), 'cheval_tete': dict(bois='robe', accent='criniere'), 'cheval_cuisse': dict(bois='robe', accent='criniere'), 'cheval_canon': dict(bois='robe', accent='criniere'),
    'mouton_corps': dict(enduit='laine', accent='museau'), 'mouton_patte': dict(accent='museau'), 'chat_corps': dict(bois='robe', accent='yeux', enduit='laine'), 'chat_patte': dict(bois='robe'), 'chat_queue': dict(bois='robe'), 'poule_corps': dict(bois='robe', accent='criniere', enduit='bec', toit='crete', vitres='yeux'), 'poule_patte': dict(enduit='bec'), 'oiseau_corps': dict(bois='robe', accent='bec'), 'oiseau_aile': dict(bois='robe')}
def graine(n): return sum(ord(c)*(i + 3) for i, c in enumerate(n)) % 9973
def alleger_loin(f):
    """Vue de loin : seulement les grandes faces tournées vers dehors, posées à plat."""
    P, T = f.tout()
    if not len(T): return None
    n = np.cross(P[T[:,1]] - P[T[:,0]], P[T[:,2]] - P[T[:,0]]); a = np.linalg.norm(n, axis=1)/2; n = n/np.maximum(a*2, 1e-9)[:, None]; c = P[T].mean(1); r = (c - [0, 0, 0])*[1, 0, 1]
    ok = (a > .9) & (np.abs(n[:, 1]) < .5) & ((n*r).sum(1) > 0); g = Forme()
    for t in T[ok]: g.face(*P[t])
    return g if ok.any() else None
def fabriquer(x):
    fam, n = x; b = FAMILLES[fam][n](graine(n)); C = []; t = 0; tri = 0
    for k in COUCHES:
        if b.c[k].n: q = ecrire(f'd_{n}_{k}', b.c[k]); C.append(k); t += q[2]; tri += q[1]
    loin = False
    if fam == 'maison':
        g = alleger_loin(b.c['bois'])
        if g: q = ecrire(f'd_{n}_loin', g); loin = True; t += q[2]
    braise = False
    if fam == 'nature' and any(m['r'] == 'Tronc' for m in b.masses): # l'écorce qui rougeoie, après l'explosion du Colossal
        g = ruines.braises(b.c['bois'], b.c['bois'].tout()[0][:, 1].max(), b.r); q = ecrire(f'd_{n}_braise', g); braise = True; t += q[2]
    P = np.concatenate([b.c[k].tout()[0] for k in COUCHES if b.c[k].n]); lo, hi = P.min(0), P.max(0)
    return n, dict(famille=fam, couches=C, loin=loin, braise=braise, bas=lo, haut=hi, lampes=b.lampes, fumees=b.fumees, feux=getattr(b, 'feux', []), objets=b.objets, touffes=getattr(b, 'touffes', None), genre=getattr(b, 'genre', None), teintes={**TEINTES.get(n, {}), **{k: v for k, v in b.teintes.items()}}), b.masses, t, tri
def v(x, d=2): return '{ ' + ', '.join(f'{round(float(q), d):g}' for q in x) + ' }'
if __name__ == '__main__':
    tous = [(f, n) for f, m in FAMILLES.items() for n in m if not sys.argv[1:] or n in sys.argv[1:]]
    with cf.ProcessPoolExecutor(4) as e: R = list(e.map(fabriquer, tous, chunksize=2))
    print(len(R), 'modèles', sum(len(r[1]['couches']) + r[1]['loin'] for r in R), 'formes', sum(r[3] for r in R)//1000, 'Ko', sum(r[4] for r in R), 'triangles')
    if not sys.argv[1:]:
        A = ['--!strict', '-- Liste des modèles du décor (fichier écrit par outils/decor/tout.py, ne pas modifier à la main).', '-- couches : une forme par matière. touffes : { x, y, z, rayon, écrasement } du feuillage.', 'local D: { [string]: any } = {']
        for n, d, _, _, _ in R:
            q = [f"famille = \"{d['famille']}\"", 'couches = { ' + ', '.join(f'"{k}"' for k in d['couches']) + ' }', f"bas = {v(d['bas'],1)}, haut = {v(d['haut'],1)}"]
            if d['loin']: q.append('loin = true')
            if d['braise']: q.append('braise = true')
            for k in ('lampes', 'fumees', 'feux'):
                if d[k]: q.append(f'{k} = {{ ' + ', '.join(v(x) for x in d[k]) + ' }')
            if d['objets']: q.append('objets = { ' + ', '.join(f"{{ o = \"{o['o']}\", p = {v(o['p'])}, a = {o['a']:g} }}" for o in d['objets']) + ' }')
            if d['touffes']: q.append(f"genre = \"{d['genre']}\", touffes = {{ " + ', '.join(v(x) for x in d['touffes']) + ' }')
            if d['teintes']: q.append('teintes = { ' + ', '.join(f'{k} = "{x}"' for k, x in d['teintes'].items()) + ' }')
            A.append(f'\t{n} = {{ ' + ', '.join(q) + ' },')
        open(os.path.join(ICI, '../../src/partage/Commun/PiecesDecor.luau'), 'w').write('\n'.join(A + ['}', 'return D']) + '\n')
        M = ['--!strict', '-- Volumes simples des modèles du décor (fichier écrit par outils/decor/tout.py) : collision, accroche des câbles et vue de loin.', '-- { forme, x, y, z, largeur, hauteur, profondeur, matière, rôle, obstacle, angleX, angleY, angleZ }', 'local M: { [string]: { { any } } } = {']
        for n, _, m, _, _ in R:
            if m: M.append(f'\t{n} = {{'); M += ['\t\t{ "%s", %s, "%s", "%s", %d%s },' % (x['f'], ', '.join(f'{round(float(q),2):g}' for q in (*x['c'], *x['d'])), x['m'], x['r'], x.get('o', 0), (', ' + ', '.join(f'{round(q,3):g}' for q in x['a'])) if any(abs(q) > 1e-4 for q in x['a']) else '') for x in m]; M.append('\t},')
        open(os.path.join(ICI, '../../src/partage/Maps/Masses.luau'), 'w').write('\n'.join(M + ['}', 'return M']) + '\n')
