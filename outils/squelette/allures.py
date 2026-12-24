# Écrit src/partage/Commun/Course.luau : la vraie course des modèles fournis, os par os (degrés x10).
# Usage : python3 allures.py course.json sortie.luau
import sys,json
d=json.load(open(sys.argv[1])); o=['--!strict','-- La course de tes modèles 3D (animation « Running »), lue par outils/squelette/course.py. Ne pas modifier à la main.','-- Pour chaque os : 19 images de trois angles, en dixièmes de degré. L\'image 1 est le moment où le pied droit quitte le sol.','return {']
for n,v in d['os'].items(): o.append(f'\t{n} = {{ '+', '.join(str(int(round(x*10))) for a in v[:19] for x in a)+' },')
o.append('} :: { [string]: { number } }'); open(sys.argv[2],'w').write('\n'.join(o)+'\n')
