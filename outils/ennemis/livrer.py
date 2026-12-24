# Range les titans ennemis dans le jeu : assets/integres, assets/reserve et src/partage/Commun/RigsEnnemis.luau
# Usage : python3 livrer.py dossier_de_construire.py
import sys,os,json,glob; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../squelette'))
import numpy as np, concurrent.futures as cf
from PIL import Image
from livrer import R,b64,forme,image,reserve
NOS={'corps_pres':26,'corps_moyen':19,'corps_loin':19,'tete_pres':7,'tete_loin':2}
def piece(f):
    n=os.path.basename(f)[:-4]; z=np.load(f); g=n.split('_'); nos=NOS.get(g[0]+'_'+g[-1],0)
    uv=z['uv'].astype(float).copy(); uv[...,1]=1-uv[...,1] # Roblox compte la hauteur de l'image depuis le haut, Blender depuis le bas
    o,nv,nt=forme(z['P'],z['T'],uv,z['J'],z['W'],nos) if nos else forme(z['P'],z['T'],uv); return n,nv,nt,b64(f'ennemi_{n}_forme',o)
def peau(a):
    d,n=a; im=Image.open(f'{d}/{n}_couleur.png'); r=np.asarray(Image.open(f'{d}/{n}_rugosite.png').convert('L'))
    return n,b64(f'ennemi_{n}_image',image(im,1024)),reserve(f'ennemi_{n}_couleur',im,(0,1,2),1024),reserve(f'ennemi_{n}_relief',Image.open(f'{d}/{n}_relief.png'),(0,1),1024),reserve(f'ennemi_{n}_matiere',Image.fromarray(np.stack([r,r,r*0],-1)),(1,2),512)
def rigs(d):
    q=json.load(open(d+'/rigs.json')); f=lambda v:'V('+', '.join(f'{x:g}' for x in v)+')'; tab=lambda t:'{ '+', '.join(f'{k} = {f(v)}' for k,v in t.items())+' }'
    L=['--!strict',"-- Squelettes des titans ennemis (fichier écrit par outils/ennemis/livrer.py, ne pas modifier à la main).",'-- Corps : même forme que Rigs, plus « tete » (taille de la tête) et « dos » (dos voûté, en degrés).','-- Visages : os de la tête, mesurés depuis sa base ; ferme : angle qui ferme les paupières.','local V = Vector3.new','local E: any = { Corps = {}, Visages = {} }']
    for n,r in q['corps'].items():
        L.append(f"E.Corps.{n} = {{ tete = {r['tete']:g}, dos = {r['dos']:g}, oeil = {f(r['oeil'])}, nuque = {f(r['nuque'])}, ventre = {f(r['ventre'])},"); L.append(f"\trepos = {tab(r['repos'])},"); L.append(f"\tbouts = {tab(r['bouts'])},"); L.append('\trayons = { '+', '.join(f'{k} = {v:g}' for k,v in r['rayons'].items())+' },'); L.append('\tfins = {}, axes = {}, plie = {},'); L.append('}')
    for n,r in q['tetes'].items(): L.append(f"E.Visages.{n} = {{ ferme = {r['ferme']:g}, os = {tab(r['repos'])} }}")
    L.append('return E'); open(R+'src/partage/Commun/RigsEnnemis.luau','w').write('\n'.join(L)+'\n')
if __name__=='__main__':
    d=sys.argv[1]; rigs(d)
    with cf.ProcessPoolExecutor(4) as e:
        t=0
        for r in e.map(piece,sorted(glob.glob(d+'/*.npz'))): t+=r[3]
        print('formes',t,'Ko'); [print(*r) for r in e.map(peau,[(d,'corps'),(d,'tete')])]
