"""Range les habitants dans le jeu. Usage : python3 livrer.py dossier_de_construire.py"""
import sys, os, json, importlib.util as u; I = os.path.dirname(os.path.abspath(__file__)); q = u.spec_from_file_location('l', os.path.join(I, '../squelette/livrer.py')); sys.path.insert(0, os.path.join(I, '../squelette')); L = u.module_from_spec(q); q.loader.exec_module(L)
import numpy as np; from PIL import Image
S = sys.argv[1]; d = json.load(open(S + '/rigs.json')); f = lambda v: 'V(' + ', '.join(f'{x:g}' for x in v) + ')'
for n in d['rigs']:
    z = np.load(f'{S}/{n}.npz'); uv = z['uv'].astype(float).copy(); uv = (np.floor(uv*4) + .5)/4 # l'image des couleurs est écrite dans le sens du jeu
    o, nv, nt = L.forme(z['P'], z['T'], uv, z['J'], z['W'], len(d['os'])); print(n, nv, nt, L.b64(f'habitant_{n}_forme', o), 'Ko')
for i, p in enumerate(d['palettes']): im = np.array([[int(h[k:k+2], 16) for k in (1, 3, 5)] for h in p], 'u1').reshape(4, 4, 3).repeat(4, 0).repeat(4, 1); L.b64(f'habitant_{i+1}_image', L.image(Image.fromarray(im), 16))
T = ['--!strict', "-- Squelettes des habitants (fichier écrit par outils/habitants/livrer.py, ne pas modifier à la main).", 'local V = Vector3.new', 'local H: any = {}', 'H.Os = { ' + ', '.join(f'"{x}"' for x in d['os']) + ' }', 'H.Parents = ({ ' + ', '.join(f'"{x}"' if x else 'false' for x in d['par']) + ' } :: { any })', f"H.Palettes = {len(d['palettes'])}", 'H.Rigs = {']
for n, r in d['rigs'].items(): T.append(f"\t{n} = {{ " + ', '.join(f'{k} = {f(v)}' for k, v in r.items()) + ' },')
open(os.path.join(I, '../../src/partage/Commun/RigsHabitants.luau'), 'w').write('\n'.join(T + ['}', '-- Les os d’un habitant, avec leur place (hauteur du corps = 1).', 'function H.osDe(sorte: string): { any }', '\tlocal l = {}', '\tfor i, nom in H.Os do', '\t\tl[i] = { nom = nom, parent = H.Parents[i] or nil, place = H.Rigs[sorte][nom] }', '\tend', '\treturn l', 'end', 'return H']) + '\n')
