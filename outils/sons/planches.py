"""Range tous les sons dans quelques grands fichiers (« planches ») à importer dans Roblox, et écrit où se trouve chacun.
  SONS_LIBRES=<dossier des prises> python3 outils/sons/planches.py <dossier de travail> fabriquer <part> <parts>   (en parallèle)
  SONS_LIBRES=…                    python3 outils/sons/planches.py <dossier de travail> ranger
Résultat : assets/sons/*.ogg (à importer), src/partage/Config/SonsDecoupe.luau (les positions), assets/apercu/*.txt (version légère pour les essais dans Studio)."""
import sys, os, zlib, base64, json, subprocess
import atelier, bruitages, musiques
from atelier import *
from bruitages import S as BRUITS
from musiques import M as MUSIQUES
ICI = os.path.dirname(os.path.abspath(__file__)); DEPOT = os.path.dirname(os.path.dirname(ICI))
LOBBY = ('musique_accueil', 'musique_lobby_1', 'musique_lobby_2', 'musique_lobby_3', 'musique_serum'); MISSION = ('musique_lancement', 'musique_calme', 'musique_tension', 'musique_combat', 'musique_victoire', 'musique_defaite')
UNE_FOIS = ('musique_lancement', 'musique_victoire', 'musique_defaite', 'musique_serum')
def planche_de(n): return {'interface': 'equipement'}.get(BRUITS[n]['planche'], BRUITS[n]['planche']) if n in BRUITS else 'musique_lobby' if n in LOBBY else 'musique_combat'
def nette(x): return norme(x)
def faire(nom, i):
    if nom in MUSIQUES:
        x = MUSIQUES[nom]()
        if nom in UNE_FOIS: e = np.abs(x).max(0); x = x[:, :np.where(e > .0012 * e.max())[0][-1] + 400]
        return x
    atelier.G = bruitages.G = np.random.default_rng(zlib.crc32(f'{nom}{i}'.encode())); x = filtre(np.asarray(BRUITS[nom]['f'](i), float), 24)
    if not BRUITS[nom]['boucle']: k = np.where(np.abs(x) > .0015 * np.abs(x).max())[0]; x = bords(x[max(0, k[0] - 30):k[-1] + 200], .0008, .02)
    return x
K1 = np.array([[1.53512485958697, -2.69169618940638, 1.19839281085285, 1, -1.69065929318241, .73248077421585]]); K2 = np.array([[1, -2, 1, 1, -1.99004745483398, .99007225036621]])
def force(x, fen):
    """ce que l'oreille entend : le moment le plus fort sur « fen » secondes, avec la correction d'écoute (norme K)"""
    y = sosfilt(K2, sosfilt(K1, x, axis=-1), axis=-1); p = (np.atleast_2d(y) ** 2).mean(0); n = min(len(p), int(fen * SR)); c = np.concatenate([[0], np.cumsum(p)]); return 10 * np.log10((c[n:] - c[:-n]).max() / n + 1e-12)
def regle(x, but, fen, plafond=.94):
    """amène le son à la force voulue ; les pointes trop hautes sont arrondies en douceur, jamais coupées net"""
    x = x * 10 ** ((but - force(x, fen)) / 20); c = np.abs(x).max()
    if c > plafond:
        x = x * max(plafond * 1.6 / c, 1) if c > plafond * 1.6 else x; x = x * min(1, plafond * 1.6 / np.abs(x).max()); s = .6 * plafond; a = np.abs(x); x = np.where(a > s, np.sign(x) * (s + (plafond - s) * np.tanh((a - s) / (plafond - s))), x)
    return x
def but(nom, boucle_):
    if nom in MUSIQUES: return -17, 1.5
    return (-19, .6) if boucle_ else (-15, .12)
# ---- version légère : IMA ADPCM 4 bits, un canal, blocs de 1024 échantillons lisibles séparément
PAS = np.array([7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]); IDX = np.array([-1, -1, -1, -1, 2, 4, 6, 8])
BLOC, FA = 1024, 22050
@njit(cache=True)
def _code(x, pas, idx, bloc):
    n = -(-len(x) // bloc); o = np.zeros(n * (4 + bloc // 2), np.uint8); k = 0; j = 0
    for b in range(n):
        p = int(x[b * bloc]); q = j * (4 + bloc // 2) * 0 + b * (4 + bloc // 2); u = p & 0xffff; o[q] = u & 255; o[q + 1] = u >> 8; o[q + 2] = k
        for i in range(bloc):
            v = int(x[b * bloc + i]) if b * bloc + i < len(x) else 0; s = pas[k]; d = v - p; c = 0
            if d < 0: c = 8; d = -d
            e = s >> 3
            if d >= s: c |= 4; d -= s; e += s
            if d >= s >> 1: c |= 2; d -= s >> 1; e += s >> 1
            if d >= s >> 2: c |= 1; e += s >> 2
            p = p - e if c & 8 else p + e; p = max(-32768, min(32767, p)); k = max(0, min(88, k + idx[c & 7])); o[q + 4 + (i >> 1)] |= c << (4 * (i & 1))
    return o
def leger(x):
    x = np.atleast_2d(x).mean(0); x = vit(filtre(x, None, 9800, 6), SR / FA); return _code(np.clip(np.round(x * 32000), -32767, 32767).astype(np.int64), PAS, IDX, BLOC), len(x)
if __name__ == '__main__':
    T = sys.argv[1]; os.makedirs(T, exist_ok=True); taches = [(n, i) for n in BRUITS for i in range(BRUITS[n]['n'])] + [(n, 0) for n in MUSIQUES]
    if sys.argv[2] == 'fabriquer':
        taches.sort(key=lambda q: -(q[0] in MUSIQUES)); garde = sys.argv[5:]
        for n, i in taches[int(sys.argv[3])::int(sys.argv[4])]:
            if garde and n not in garde: continue
            np.save(f'{T}/{n}_{i}.npy', np.asarray(faire(n, i), np.float32))
        json.dump(sorted(atelier.utilises), open(f'{T}/prises_{sys.argv[3]}.json', 'w'))
    else:
        TROU, MARGE = .22, .06; P = {}; bilan = []; os.makedirs(DEPOT + '/assets/sons', exist_ok=True); os.makedirs(DEPOT + '/assets/apercu', exist_ok=True); fiches = {}
        for pl in ('equipement', 'titans', 'decor', 'musique_lobby', 'musique_combat'):
            st = pl.startswith('musique'); morceaux = []; pos = 0.; paquet = b''
            def ajoute(x):
                global pos
                morceaux.append(x if x.ndim == 2 else np.stack([x])); pos += morceaux[-1].shape[1] / SR
            vide = lambda d: ajoute(np.zeros((2 if st else 1, int(d * SR)))); vide(.3)
            for n, i in taches:
                if planche_de(n) != pl: continue
                x = np.load(f'{T}/{n}_{i}.npy').astype(float); assert np.isfinite(x).all(), n; b = BRUITS[n]['boucle'] if n in BRUITS else n not in UNE_FOIS; x = regle(x, *but(n, b)); m = int(MARGE * SR)
                q, brutes = leger(x); d = x.shape[-1] / SR; f = fiches.setdefault(n, dict(planche=pl, boucle=b, l=[]))
                if b: ajoute(x[..., -m:]); a = pos; ajoute(x); ajoute(x[..., :m])   # la boucle est précédée de sa fin et suivie de son début : aucun clic au raccord
                else: a = pos; ajoute(x)
                f['l'].append((round(a, 4), round(a + d, 4), len(paquet), brutes)); paquet += q.tobytes(); bilan.append((n, i, round(d, 2), round(float(np.abs(x).max()), 2), round(force(x, but(n, b)[1]), 1))); vide(TROU)
            y = np.concatenate(morceaux, 1); print(f'{pl}: {y.shape[1] / SR:.0f} s, crête {np.abs(y).max():.2f}, aperçu {len(paquet) / 1e6:.1f} Mo')
            p = subprocess.run(['ffmpeg', '-nostdin', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', str(y.shape[0]), '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', f'{DEPOT}/assets/sons/{pl}.ogg'], input=y.T.astype(np.float32).tobytes(), capture_output=True); assert p.returncode == 0, p.stderr
            open(f'{DEPOT}/assets/apercu/{pl}.txt', 'wb').write(base64.b64encode(paquet))
        with open(DEPOT + '/src/partage/Config/SonsDecoupe.luau', 'w') as f:
            f.write('--!strict\n-- Où se trouve chaque son dans les grands fichiers à importer. Fabriqué tout seul par outils/sons/planches.py : ne pas modifier.\n-- nom = { planche, en boucle ?, { début, fin (secondes), place dans la version légère, nombre d\'échantillons } pour chaque variante }\nlocal D: { [string]: { any } } = {\n')
            for n, q in fiches.items(): f.write(f"\t{n} = {{ \"{q['planche']}\", {str(bool(q['boucle'])).lower()}, {', '.join('{ %s, %s, %d, %d }' % l for l in q['l'])} }},\n")
            f.write('}\nreturn D\n')
        json.dump(bilan, open(T + '/bilan.json', 'w')); faibles = [b for b in bilan if b[4] < -21]; print(len(bilan), 'sons ; trop faibles :', faibles)
