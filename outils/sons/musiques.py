"""Les musiques du jeu, jouées par un vrai orchestre enregistré note par note (VSCO 2, domaine public).
Un seul thème, « Vertige », revient partout : il est doux à l'accueil, sombre en mission, énorme en raid, clair à la victoire."""
from atelier import *
import re
V = 'vsco/'; NOTES = dict(zip(['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'], range(12)))
def midi(n): m = re.match(r'([A-G][#b]?)(-?\d)', n); q = NOTES[m[1]] if m[1] in NOTES else NOTES[m[1][0]] - 1; return q + 12 * (int(m[2]) + 1)
@functools.lru_cache(None)
def fichier(f):
    p = subprocess.run(['ffmpeg', '-nostdin', '-v', 'error', '-i', f, '-ar', str(SR), '-ac', '2', '-f', 'f32le', '-t', '9', '-'], capture_output=True); x = np.frombuffer(p.stdout, np.float32).astype(float).reshape(-1, 2).T
    e = np.abs(x).max(0); k = np.where(e > .02 * e.max())[0][0]; return x[:, max(0, k - 60):]
def frequence(x, attendu):
    """la vraie hauteur de l'enregistrement, cherchée autour des octaves de la note écrite dans son nom"""
    a = x.sum(0)[int(.25 * SR):int(1.6 * SR)]; a = a - a.mean(); n = 1 << 17; P = np.abs(np.fft.rfft(a * np.hanning(len(a)), n)); f = np.arange(len(P)) * SR / n; meilleur = (-1, 0)
    for o in (-1, 0, 1, 2):
        for c in np.arange(-60, 61, 4):
            g = 440 * 2 ** ((attendu + 12 * o - 69 + c / 100) / 12)
            if g < 28 or g > 4200: continue
            k = (g * np.arange(1, 9) / SR * n).astype(int); k = k[k < len(P) - 8]; h = np.array([P[q - 3:q + 4].max() for q in k]); creux = np.array([P[int(q - g / 2 / SR * n) - 3:int(q - g / 2 / SR * n) + 4].max() for q in k]); s = (np.sqrt(h) - np.sqrt(creux)).sum() / np.sqrt(len(k)) ** .5
            if s > meilleur[0]: meilleur = (s, attendu + 12 * o + c / 100)
    return meilleur[1]
# nom : dossier, motif du fichier (note en groupe 1), force douce, force forte, octave ajoutée au nom
I = {
    'vln': ('Strings/Violin Section/susVib', r'susVib_(.+)_v1', r'susVib_(.+)_v2'), 'vla': ('Strings/Viola Section/susvib', r'susvib_([A-G]#?\d)_v1_1', r'susvib_([A-G]#?\d)_v[23]_1'), 'vc': ('Strings/Cello Section/susvib', r'susvib_([A-G]#?\d)_v1_1', r'susvib_([A-G]#?\d)_v3_1'),
    'cb': ('Strings/Solo Contrabass/SusVib', r'SusVib_([A-G]#?\d)_v1_rr1', r'SusVib_([A-G]#?\d)_v3_rr1'), 'solo': ('Strings/Solo Violin/Arco Vib', r'ArcoVib_([A-G]#?\d)_p', r'ArcoVib_([A-G]#?\d)_f'),
    'vlns': ('Strings/Violin Section/Spic', r'Spic_([A-G]#?\d)_v1_rr1', r'Spic_([A-G]#?\d)_v2_rr1'), 'vlas': ('Strings/Viola Section/spic', r'([A-G]#?\d)_v1_(?:rr)?1', r'([A-G]#?\d)_v[23]_(?:rr)?1'), 'vcs': ('Strings/Cello Section/spic', r'([A-G]#?\d)_v1_(?:rr)?1', r'([A-G]#?\d)_v[23]_(?:rr)?1'),
    'cbs': ('Strings/Solo Contrabass/Spic', r'([A-G]#?\d)_v1_(?:rr)?1', r'([A-G]#?\d)_v[23]_(?:rr)?1'), 'vlnt': ('Strings/Violin Section/Trem', r'([A-G]#?\d)_v1', r'([A-G]#?\d)_v[23]'), 'vct': ('Strings/Cello Section/trem', r'([A-G]#?\d)_v1', r'([A-G]#?\d)_v[23]'), 'vlat': ('Strings/Viola Section/trem', r'([A-G]#?\d)_v1', r'([A-G]#?\d)_v[23]'),
    'harpe': ('Strings/Harp', r'KSHarp_([A-G]#?\d)', None), 'cor': ('Brass/F Horn/sus', r'sus_([A-G]#?\d)_v1_1', r'sus_([A-G]#?\d)_v3_1'), 'tb': ('Brass/Tenor Trombone/sus', r'sus_([A-G]#?\d)_v1_1', r'sus_([A-G]#?\d)_v[23]_1'), 'tbs': ('Brass/Tenor Trombone/stac', r'([A-G]#?\d)_v1', r'([A-G]#?\d)_v[23]'), 'tuba': ('Brass/Tuba/sus', r'sus_([A-G]#?\d)_v1_rr1', r'sus_([A-G]#?\d)_v[23]_rr1'),
}
@functools.lru_cache(None)
def prises_de(nom, fort):
    d, a, b = I[nom]; m = b if fort and b else a; r = {}
    for f in sorted(glob.glob(glob.escape(f'{L}/{V}{d}') + '/*.wav')):
        q = re.search(m, os.path.basename(f), re.I)
        if q and q[1] not in r: r[q[1]] = f
    l = [(midi(n), frequence(fichier(f), midi(n)), f) for n, f in r.items()]; assert l, nom; c = [round((h - m) / 12) for m, h, _ in l]; o = 12 * max(sorted(set(c), reverse=True), key=c.count)   # chaque pupitre compte ses octaves à sa façon : on prend l'avis de la majorité
    return sorted((m + o + (h - m - o if abs(h - m - o) < .7 else 0), f) for m, h, f in l)
@functools.lru_cache(None)
def prises_piano(): return [(21 + 2 * k, f'{L}/{V}Keys/Upright Piano/Player_dyn2_rr1_{k:03d}.wav') for k in range(0, 44, 2)]   # une touche blanche ou noire sur quatre, depuis le la le plus grave
def note(nom, m, d, v=.7, att=.012, rel=.25):
    """une note : instrument, hauteur (midi), durée en secondes, force de 0 à 1"""
    l = prises_piano() if nom == 'piano' else prises_de(nom, v > .62); h, f = min(l, key=lambda q: abs(q[0] - m)); x = fichier(f); r = 2 ** ((m - h) / 12); n = int((d + rel) * SR); p = np.arange(n) * r; ok = p < x.shape[1] - 2
    y = np.stack([np.interp(p[ok], np.arange(x.shape[1]), c) for c in x]); y /= np.abs(y[:, :SR]).max() + 1e-9; k = np.arange(y.shape[1]) / SR; e = np.minimum(1, k / att) * np.where(k > d, np.exp(-(k - d) / (rel / 4)), 1); z = min(len(e), int(.01 * SR)); e[-z:] *= np.linspace(1, 0, z); return y * e * (.25 + .75 * v ** 1.6)
@functools.lru_cache(None)
def tape(q):
    x = fichier(f'{L}/{V}{q}'); return x / (np.abs(x).max() + 1e-9)
P = {'timb': 'Percussion/Timpani/Timpani{}_Hit_v3_rr1_Sum.wav', 'timbf': 'Percussion/Timpani/Timpani{}_Hit_v4_rr1_Sum.wav', 'roul': 'Percussion/Timpani/Rolls/Timpani{}_Roll_v3_rr1_Sum.wav'}
PX = 'VSCO 1 Percussion/'
T_ = {'gc': PX + 'drums/bass/bdrum_mp_1.wav', 'gcf': PX + 'drums/bass/bdrum_fff_1.wav', 'geant': PX + 'drums/other/ethnic/giant/mallet/EthnicLargeMallet_hit_ff_1.wav', 'geant2': PX + 'drums/other/ethnic/giant/mallet/EthnicLargeMallet_hit_ff_2.wav', 'geantp': PX + 'drums/other/ethnic/giant/mallet/EthnicLargeMallet_hit_mf_1.wav',
      'bat': PX + 'drums/other/ethnic/giant/sticks/EthnicLargeSticks_hit_f_1.wav', 'bat2': PX + 'drums/other/ethnic/giant/sticks/EthnicLargeSticks_hit_mf_1.wav', 'batp': PX + 'drums/other/ethnic/giant/sticks/EthnicLargeSticks_hit_p_1.wav', 'cym': PX + 'varMetal/Cymbals/susp/susp_hit_softmall_ff.wav', 'cymp': PX + 'varMetal/Cymbals/susp/susp_hit_softmall_p.wav', 'cymr': PX + 'varMetal/Cymbals/susp/susp_hit_softmall_roll2_cresc.wav', 'cymm': PX + 'varMetal/Cymbals/susp/susp_hit_metal_2_ff.wav', 'gratte': PX + 'varMetal/Cymbals/susp/susp_FX_scrape_1.wav',
      'gong': PX + 'varMetal/Gong/gong/hit_full1.mp3', 'gongg': PX + 'varMetal/Gong/gong/hit_full2_loudest.mp3'}
# place de chaque instrument sur la scène : gauche -1 … droite 1, part de salle, volume
SCENE = {'vln': (-.45, .5, .5), 'vlns': (-.45, .4, .55), 'vlnt': (-.45, .5, .42), 'solo': (-.2, .55, .6), 'vla': (.15, .5, .5), 'vlas': (.15, .4, .55), 'vlat': (.15, .5, .42), 'vc': (.4, .45, .6), 'vcs': (.4, .35, .7), 'vct': (.4, .45, .5), 'cb': (.55, .4, .7), 'cbs': (.55, .35, .8), 'harpe': (-.55, .5, .6), 'piano': (-.1, .4, .6), 'cor': (-.3, .7, .55), 'tb': (.35, .6, .5), 'tbs': (.35, .55, .6), 'tuba': (.45, .55, .6), 'per': (0, .45, .8)}
def salle(x, d=2.6, clair=4200):
    g = np.random.default_rng(12); n = int(d * SR); r = []
    for c in x:
        q = g.standard_normal(n) * np.exp(-np.arange(n) / SR / (d / 6.2)) * np.minimum(1, np.arange(n) / SR / .012); q = filtre(q, 160, clair); q /= np.sqrt((q ** 2).sum()); r.append(fftconvolve(c, np.concatenate([np.zeros(int(.018 * SR)), q])))
    return np.stack(r)
class Piece:
    """une musique : tempo et nombre de mesures ; en boucle, ce qui dépasse revient au début"""
    def __init__(s, tempo, mesures, boucle=True, queue=3., d=2.6): s.b = 60 / tempo; s.n = int(mesures * 4 * s.b * SR); s.boucle = boucle; s.t = s.n + int((queue + 4) * SR); s.sec = np.zeros((2, s.t)); s.hum = np.zeros((2, s.t)); s.d = d; s.g = np.random.default_rng(5)
    def pose(s, x, o, nom, v=1., flou=.006):
        pan, h, vol = SCENE[nom]; k = max(0, int((o * s.b + (s.g.uniform(-flou, flou) if flou else 0)) * SR)); m = min(x.shape[1], s.t - k)
        if m <= 0: return
        g = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)])[:, None] * 1.3; y = x[:, :m] * g * vol * v; s.sec[:, k:k + m] += y * (1 - h * .5); s.hum[:, k:k + m] += y * h
    def j(s, nom, o, m, d, v=.7, att=.012, rel=.25): s.pose(note(nom, m, d * s.b, v, att, rel), o, nom)
    def ligne(s, nom, o, l, v=.7, oct=0, att=.03, rel=.3, lie=1.03):
        """l : suite « note:durée » séparée par des espaces ; « - » = silence"""
        for q in l.split():
            n, d = q.split(':'); d = float(d)
            if n != '-': s.j(nom, o, midi(n) + 12 * oct, d * lie, v * s.g.uniform(.94, 1.04), att, rel)
            o += d
    def accord(s, nom, o, notes, d, v=.5, att=.25, rel=.6):
        for n in notes.split(): s.j(nom, o, midi(n), d, v * s.g.uniform(.95, 1.03), att, rel)
    def tap(s, q, o, v=.8, vit_=1.): x = tape(T_[q] if q in T_ else q); s.pose(x if vit_ == 1 else np.stack([vit(c, vit_) for c in x]), o, 'per', v, .003)
    def timb(s, o, m, v=.8):
        # les cinq timbales sont accordées à la mesure de leur vraie hauteur
        l = timbales(); h, f = min(l, key=lambda q: abs(q[0] - m)); x = tape(f); r = 2 ** ((m - h) / 12); s.pose(np.stack([vit(c, r) for c in x]), o, 'per', v, .003)
    def brute(s, x, o, v=1., nom='per'): s.pose(np.stack([x, x]), o, nom, v, 0)
    def fini(s, crete=.85, k=1.35):
        y = s.sec + salle(s.hum, s.d)[:, :s.t] * .9; y = np.stack([filtre(c, 32) for c in y])
        if s.boucle: z = np.zeros((2, s.n)); [z.__setitem__((slice(None), slice(0, y[:, o:o + s.n].shape[1])), z[:, :y[:, o:o + s.n].shape[1]] + y[:, o:o + s.n]) for o in range(0, s.t, s.n)]; y = z
        else: m = int(1.2 * SR); y[:, -m:] *= np.linspace(1, 0, m)
        y /= np.percentile(np.abs(y), 99.95) + 1e-9; y = np.tanh(y * k * .75) / np.tanh(k); return y / np.abs(y).max() * crete
def timbales(): return [(m, P['timb'].format(i + 1)) for i, m in enumerate((41.5, 46.8, 49.5, 52.4, 54.6))]   # leur note mesurée
M = {}
def musique(f): M[f.__name__] = f; return f
# ---------------------------------------------------------------- le thème « Vertige » (ré mineur)
THEME_A = 'D4:1.5 F4:.5 A4:2 A#4:1.5 A4:.5 F4:2 C5:1.5 A#4:.5 A4:1 G4:1 G4:3 E4:1 A#4:1.5 D5:.5 D5:1 C5:1 A4:3 F4:1 G4:1.5 F4:.5 E4:1 D4:1 E4:2 A4:2'
THEME_B = 'D5:2 F5:1 D5:1 E5:3 C5:1 F5:2 E5:1 D5:1 C5:2 A4:2 A#4:1.5 C5:.5 D5:2 C5:1.5 A#4:.5 A4:2 G4:2 A#4:2 A4:2 C#5:2'
ACC_A = ['D3 A3 F4', 'A#2 F3 D4', 'F2 C3 A3', 'C3 G3 E4', 'G2 D3 A#3', 'D3 A3 F4', 'E3 A#3 G4', 'A2 E3 C#4']
ACC_B = ['A#2 F3 D4', 'C3 G3 E4', 'D3 A3 F4', 'F3 C4 A4', 'G2 D3 A#3', 'F2 C3 A3', 'G2 D3 A#3', 'A2 E3 C#4']
BASSE = lambda a: [q.split()[0] for q in a]
def nappe(p, o, acc, v, noms=('vc', 'vla', 'vln'), d=4., att=.5):
    for k, a in enumerate(acc):
        for n, i in zip(a.split(), noms): p.j(i, o + k * d, midi(n), d * 1.06, v * p.g.uniform(.92, 1.05), att, .9)
def arpege(p, nom, o, acc, v, pas=.5, dessin=(0, 1, 2, 3, 4, 3, 2, 1), d=4.):
    for k, a in enumerate(acc):
        b = [midi(n) for n in a.split()]; g = b + [b[1] + 12, b[2] + 12]
        for q in range(int(d / pas)): p.j(nom, o + k * d + q * pas, g[dessin[q % len(dessin)]], pas * 2.6, v * (1.12 if q == 0 else .9) * p.g.uniform(.85, 1.08), .003, .7)

@musique
def musique_accueil():
    p = Piece(66, 24, d=3.4); nappe(p, 0, ACC_A[:4] + ACC_A[4:], .36); nappe(p, 32, ACC_A, .45); nappe(p, 64, ACC_B, .55)
    for k, n in enumerate(BASSE(ACC_A) * 2 + BASSE(ACC_B)): p.j('cb', k * 4, midi(n) - (12 if midi(n) > 38 else 0), 4.1, .4 + .1 * (k // 8), .3, .8)
    arpege(p, 'harpe', 0, ACC_A, .45); arpege(p, 'harpe', 64, ACC_B, .55)
    p.ligne('cor', 32, THEME_A, .52, 0, .06, .5); p.ligne('solo', 64, THEME_B, .66, 0, .05, .5); p.ligne('vln', 64, THEME_B, .5, 0, .12, .5)
    p.ligne('vc', 0, '-:16 D4:3 C4:1 A3:4 A#3:2 G3:2 A3:4', .5, 0, .1, .6)
    for k in range(8, 24): p.tap('gc', k * 4, .32); p.tap('gc', k * 4 + 2.5, .16)
    p.tap('cymr', 60, .3); p.tap('cymp', 64, .4); p.timb(63, 45, .25); p.timb(63.5, 45, .33); p.timb(64, 46, .5); p.timb(80, 43, .35); return p.fini(.8)
@musique
def musique_lobby_1():
    p = Piece(72, 16, d=3.); A = ['F2 C3 A3', 'C3 G3 E4', 'D3 A3 F4', 'A#2 F3 D4'] * 2 + ['G2 D3 A#3', 'D3 A3 F4', 'A#2 F3 D4', 'C3 G3 E4', 'F2 C3 A3', 'E3 C4 G4', 'A#2 F3 D4', 'C3 G3 E4']
    arpege(p, 'piano', 0, A, .5, .5, (0, 2, 1, 3, 2, 4, 1, 3)); nappe(p, 16, A[4:], .34)
    p.ligne('vc', 16, 'A3:3 C4:1 G3:4 F3:2 A3:1 C4:1 D4:3 C4:1 A#3:3 A3:1 A3:2 F3:2 D4:3 C4:1 C4:4 A3:3 F3:1 G3:3 E3:1 F3:2 D3:2 E3:4', .55, 0, .12, .5); p.ligne('solo', 48, 'C5:3 F5:1 E5:2 C5:2 D5:1.5 C5:.5 A#4:2 C5:4', .5, 0, .1, .5); return p.fini(.75)
@musique
def musique_lobby_2():
    p = Piece(88, 16, d=2.4); A = ['D3 A3 F4', 'C3 G3 E4', 'A#2 F3 D4', 'A2 E3 C#4'] * 2 + ['F3 C4 A4', 'C3 G3 E4', 'G2 D3 A#3', 'D3 A3 F4', 'A#2 F3 D4', 'F2 C3 A3', 'E3 A#3 G4', 'A2 E3 C#4']
    arpege(p, 'harpe', 0, A, .55, .5, (0, 2, 3, 1, 2, 4, 3, 2)); mel = 'A4:1 D5:1 D5:.5 E5:.5 F5:1 E5:1.5 D5:.5 C5:2 D5:1 A#4:1 F4:1 A#4:1 A4:3 -:1 '
    p.ligne('vla', 16, mel, .55, 0, .05, .3); p.ligne('solo', 32, 'F5:1.5 E5:.5 C5:2 E5:1.5 D5:.5 C5:2 D5:1 A#4:1 G4:1 A#4:1 A4:2 F4:2 F4:1 A#4:1 D5:1 F5:1 E5:1 C5:1 A4:2 G4:1 A#4:1 E5:1 D5:1 C#5:3 -:1', .6, 0, .05, .35)
    for k in range(16):
        n = midi(BASSE(A)[k]); p.j('cbs', k * 4, n - 12 if n > 40 else n, .9, .55); p.j('vcs', k * 4 + 2, n, .7, .45)
        if k >= 4: p.tap('batp', k * 4, .4); p.tap('batp', k * 4 + 1.5, .22); p.tap('batp', k * 4 + 2, .3); p.tap('batp', k * 4 + 3.5, .18)
    nappe(p, 32, A[8:], .32); return p.fini(.75)
@musique
def musique_lobby_3():
    p = Piece(60, 14, d=3.8); A = ['D3 A3 F4', 'A#2 F3 D4', 'G2 D3 A#3', 'A2 E3 A3', 'D3 A3 F4', 'F3 C4 A4', 'G2 D3 A#3'] + ['A#2 F3 D4', 'C3 G3 E4', 'A2 E3 C4', 'D3 A3 F4', 'G2 D3 A#3', 'E3 A#3 G4', 'A2 E3 C#4']
    nappe(p, 0, A, .42, att=.9); [p.j('cb', k * 4, midi(n) - (12 if midi(n) > 38 else 0), 4.1, .42, .5, .9) for k, n in enumerate(BASSE(A))]
    p.ligne('solo', 8, '-:2 D5:2 C#5:1 D5:1 E5:2 F5:3 E5:1 C5:3 A4:1 A#4:2 D5:2', .58, 0, .08, .6); p.ligne('cor', 28, 'D4:2 F4:2 G4:3 E4:1 C4:2 A3:2 F4:3 E4:1 D4:2 A#3:2 G4:2 E4:2 E4:4', .42, 0, .1, .6)
    for k, n in enumerate(('D5', 'A5', 'F5', 'E5', 'D5', 'C6', 'A#5')): p.j('harpe', k * 8 + 3, midi(n), 2, .5, .003, 1.2)
    return p.fini(.72)

# ---------------------------------------------------------------- mission : trois couches exactement synchronisées
MIS = ['D3 A3 F4', 'D3 A3 F4', 'A#2 F3 D4', 'C3 G3 E4', 'D3 A3 F4', 'D3 A3 F4', 'G2 D3 A#3', 'A2 E3 C#4'] * 2; TM = 104
@musique
def musique_calme():
    p = Piece(TM, 16, d=3.); nappe(p, 0, MIS, .38); [p.j('cb', k * 4, midi(n) - (12 if midi(n) > 38 else 0), 4.1, .45, .3, .6) for k, n in enumerate(BASSE(MIS))]
    for k in range(16):
        b = midi(BASSE(MIS)[k]); [p.j('vcs', k * 4 + q, b + (0, 0, 7, 0, 0, 12, 7, 0)[i], .45, .34 if i % 4 else .46) for i, q in enumerate(np.arange(0, 4, .5))]; p.tap('gc', k * 4, .3); p.tap('gc', k * 4 + .5, .16)
    p.ligne('cor', 32, 'D4:3 F4:1 A4:4 A#4:3 A4:1 G4:4 A4:2 F4:2 D4:4 A#3:2 D4:2 C#4:4', .42, 0, .1, .5); return p.fini(.7)
@musique
def musique_tension():
    p = Piece(TM, 16, d=2.)
    for k in range(16):
        o = k * 4; [p.tap('bat2' if q in (0, 1.5, 3) else 'batp', o + q, .6 if q in (0, 1.5, 3) else .3) for q in (0, .5, .75, 1.5, 2, 2.5, 3, 3.5, 3.75)]; p.tap('geantp', o, .8); p.tap('geantp', o + 2.5, .55)
        if k % 4 == 3: [p.tap('bat', o + 3 + i * .25, .4 + .12 * i) for i in range(4)]
        b = midi(MIS[k].split()[2]); [p.j('vlas', o + i * .25, b + (0, 0, 0, -1 if k % 2 else 2)[i // 4 if i % 4 == 3 else 0], .22, .5 if i % 4 == 0 else .34) for i in range(16)]
    return p.fini(.7)
@musique
def musique_combat():
    p = Piece(TM, 16, d=2.2)
    for k in range(16):
        o = k * 4; a = [midi(n) for n in MIS[k].split()]; b = a[0]
        for i in range(16): m = b + (0, 0, 12, 0, 0, 12, 0, 0, 7, 0, 0, 12, 0, 7, 12, 7)[i]; p.j('vcs', o + i * .25, m, .22, .8 if i % 4 == 0 else .55); p.j('vlns', o + i * .25, m + 24, .22, .75 if i % 4 == 0 else .5)
        for q, v in ((0, .85), (1.5, .6), (2.5, .7)): p.j('tbs', o + q, b, .4, v); p.j('cbs', o + q, b - 12 if b > 40 else b, .4, .85)
        p.tap('geant', o, .9); p.tap('geant2', o + 1.5, .6); p.tap('geant', o + 2.5, .75); p.tap('gcf', o, .5); p.timb(o, 38 + (b - 38) % 12, .5)
    L_ = 'D4:3 F4:1 A4:4 A#4:1.5 A4:.5 F4:2 G4:2 E4:2 D5:3 C5:1 A4:4 A#4:2 D5:2 C#5:4 '
    p.ligne('cor', 0, L_, .85, 0, .03, .3); p.ligne('tb', 32, L_, .9, -1, .02, .3); p.ligne('vln', 32, L_, .85, 1, .03, .3); p.ligne('cor', 32, L_, .85, 0, .03, .3); nappe(p, 32, MIS[8:], .7, ('tb', 'tb', 'cor'), att=.06)
    p.tap('cym', 0, .5); p.tap('cym', 32, .7); p.tap('cymr', 28, .4); return p.fini(.85, 1.7)
@musique
def musique_lancement():
    p = Piece(104, 4, False, 3.); p.tap('gongg', 0, .45); p.tap('geant', 0, 1.); p.accord('vct', 0, 'D3 A3', 8, .6, .1); p.accord('vlnt', 0, 'D4 F4 A4', 8, .55, .3)
    for i in range(16): p.tap('bat' if i % 2 == 0 else 'bat2', 4 + i * .25, .3 + .04 * i)
    p.ligne('cor', 0, 'D4:1.5 F4:.5 A4:2 A#4:1.5 A4:.5 D5:2', .9, 0, .02); p.ligne('tb', 0, 'D3:1.5 F3:.5 A3:2 A#3:1.5 A3:.5 D4:2', .9, 0, .02); p.tap('cymr', 3.4, .6)
    p.accord('tb', 8, 'D3 A3 D4', 5, .95, .02, .8); p.accord('cor', 8, 'F4 A4 D5', 5, .95, .02, .8); p.accord('vln', 8, 'D5 A5 D6', 5, .9, .03, .8); p.j('tuba', 8, 38, 5, .9, .02, .8); p.timb(8, 38, 1.); p.tap('geant', 8, 1.); p.tap('gcf', 8, .9); p.tap('cym', 8, .9); return p.fini(.88, 1.6)
@musique
def musique_victoire():
    p = Piece(92, 6, False, 3.5, 3.2); p.tap('cymr', -0, .4); [p.timb(i * .25, 45, .2 + .06 * i) for i in range(8)]
    p.ligne('cor', 0, '-:1 A4:.5 A4:.5 D5:3 E5:.5 F#5:.5 G5:1.5 F#5:.5 E5:2 F#5:2 D5:2 E5:2 F#5:1 G5:1 A5:6', .9, -1, .02); p.ligne('tb', 0, '-:1 A3:.5 A3:.5 D4:3 E4:.5 F#4:.5 G4:1.5 F#4:.5 E4:2 D4:2 B3:2 C#4:2 A3:2 D4:6', .85, 0, .02); p.ligne('vln', 2, 'D5:3 E5:.5 F#5:.5 G5:1.5 F#5:.5 E5:2 F#5:2 D5:2 E5:2 F#5:1 G5:1 A5:6', .8, 1, .04); p.ligne('vla', 2, 'D5:3 E5:.5 F#5:.5 G5:1.5 F#5:.5 E5:2 F#5:2 D5:2 E5:2 F#5:1 G5:1 A5:6', .85, 0, .04)
    for o, a in ((2, 'D3 A3 F#4'), (6, 'G2 D3 B3'), (8, 'A2 E3 C#4'), (10, 'B2 F#3 D4'), (12, 'G2 D3 B3'), (14, 'A2 E3 C#4'), (18, 'D3 A3 F#4')): p.accord('vc', o, a, 4 if o in (2,) else (6 if o == 18 else 2), .7, .06); p.j('tuba', o, midi(a.split()[0]), 1.9 if o not in (2, 18) else 4, .75, .03); p.timb(o, 38 + (midi(a.split()[0]) - 38) % 12, .8); p.tap('geant', o, .7)
    p.accord('vla', 18, 'D4 F#4 A4', 6, .7, .1); p.tap('cym', 2, .8); p.tap('cym', 18, 1.); [p.j('harpe', 16 + i * .125, m, 2, .6, .002, 1) for i, m in enumerate((50, 54, 57, 62, 66, 69, 74, 78, 81, 86, 90, 93, 98))]; return p.fini(.86, 1.4)
@musique
def musique_defaite():
    p = Piece(58, 5, False, 4., 4.); p.ligne('vc', 0, 'D4:1.5 F4:.5 A4:2 A#4:1.5 A4:.5 F4:2 E4:2 C#4:2 D4:5', .6, -0, .12, .7); [p.accord('piano', o, a, 4.5, .55, .004, 1.5) for o, a in ((0, 'D2 A2 F3'), (4, 'A#1 F2 D3'), (8, 'A1 E2 G3'), (12, 'D2 A2 D3 F3'))]
    p.accord('vla', 4, 'F3 A#3', 4, .35, .6); p.accord('vla', 8, 'E3 A3', 4, .35, .6); p.accord('vln', 12, 'F4 A4', 6, .35, .9); p.j('cb', 0, 38, 4, .4, .4); p.j('cb', 4, 34, 4, .4, .4); p.j('cb', 8, 33, 4, .4, .4); p.j('cb', 12, 26, 6, .45, .4); [p.tap('gc', o, .35) for o in (0, 4, 8, 12)]; return p.fini(.75)
@musique
def musique_serum():   # silence, battement, montée
    p = Piece(60, 3, False, 3., 3.6); coeur = sature(glisse(.42, 90, 45, .05) * env(.42, .006, .09), 2.2); o, e, k = 0., 1.1, 0
    while o < 9.6: p.brute(coeur, o, .5 + .4 * o / 10); p.brute(coeur, o + .21 * e, .36 + .3 * o / 10); o += e; e = max(.46, e * .93)
    p.accord('vct', 1.5, 'D2 A2', 8.2, .5, 2.5, .3); [p.j('vlnt', 3 + i * .84, m, 1.0, .3 + .06 * i, .3, .3) for i, m in enumerate((62, 63, 65, 66, 68, 69, 71, 73))]; [p.j('vlat', 4 + i * .95, m, 1.1, .3 + .06 * i, .3, .3) for i, m in enumerate((57, 58, 60, 61, 63, 64))]; p.tap('cymr', 6.6, .5); [p.timb(7.2 + i * .1, 38, .06 + .025 * i) for i in range(25)]; return p.fini(.8)[:, :int(10.4 * SR)] * np.minimum(1, np.maximum(0, (10.4 - np.arange(int(10.4 * SR)) / SR) / .12))

# ---------------------------------------------------------------- raid : une base, plus la couleur du titan qu'on affronte
RAID = ['D3 A3 F4', 'D3 A3 F4', 'D#3 A#3 G4', 'D3 A3 F4', 'A#2 F3 D4', 'C3 G3 E4', 'G2 D3 A#3', 'A2 E3 C#4'] * 2; TR = 132
@musique
def musique_raid():
    p = Piece(TR, 16, d=2.2)
    for k in range(16):
        o = k * 4; b = midi(BASSE(RAID)[k]); [p.j('vcs', o + i * .5, b + (0, 0, 12, 0, 7, 0, 12, 7)[i], .4, .85 if i in (0, 3, 6) else .6) for i in range(8)]; [p.j('cbs', o + q, b - 12 if b > 40 else b, .5, .9) for q in (0, 1.5, 3)]
        p.tap('geant', o, 1.); p.tap('geant2', o + 1.5, .75); p.tap('geant', o + 3, .8); [p.tap('bat2', o + q, .45) for q in (.5, 1, 2, 2.5, 3.5)]; p.tap('gcf', o, .5); p.timb(o + 2, 38 + (b - 38) % 12, .45)
        if k % 8 == 7: [p.tap('bat', o + 2 + i * .25, .4 + .07 * i) for i in range(8)]
    nappe(p, 0, RAID, .5, ('vc', 'vla', 'vla'), att=.15); p.tap('cym', 0, .6); return p.fini(.75, 1.6)
def couleur(): return Piece(TR, 16, d=2.4)
@musique
def raid_assaillant():
    p = couleur(); l = 'D4:1.5 F4:.5 A4:2 A#4:1.5 A4:.5 F4:2 G4:1.5 A#4:.5 D#5:2 D5:4 D5:1.5 C5:.5 A#4:2 C5:1.5 A#4:.5 G4:2 A#4:2 G4:2 A4:2 C#5:2 '; p.ligne('tb', 0, l * 2, 1., -1, .015, .2); p.ligne('cor', 0, l * 2, .95, 0, .015, .2); p.ligne('vln', 32, l, .9, 1, .03)
    for k in range(16): b = midi(BASSE(RAID)[k]); [p.j('tbs', k * 4 + q, b, .35, .95) for q in (0, .75, 1.5, 2.5, 3)]
    return p.fini(.8, 2.2)
@musique
def raid_cuirasse():
    p = couleur()
    for k in range(16):
        b = midi(BASSE(RAID)[k]); o = k * 4; [p.j('tuba', o + q, b - (12 if b > 41 else 0), .8, .95, .01) for q in (0, 1, 2, 3)]; [p.j('piano', o + q, m, .8, .9, .002, .4) for q in (0, 2) for m in (b - 24, b - 12)]; [p.brute(norme(piece(pris('i:impactPlate_heavy_00%d' % (q % 5), v=.8), .8, 4000, .25)), o + q, .55 if q % 2 else .8) for q in (1, 3)]; p.brute(norme(pris('w:hammer_02', v=.7)), o + 3.5, .4)
    p.ligne('tb', 0, 'D3:4 F3:2 E3:2 D#3:4 D3:4 A#2:4 C3:4 G2:2 A#2:2 A2:4 ' * 2, .95, 0, .03); return p.fini(.8, 1.9)
@musique
def raid_feminin():
    p = couleur(); l = 'A5:3 F5:1 D6:2 C#6:1 D6:1 D#6:2 A#5:2 A5:4 F6:2 D6:2 E6:2 C6:2 D6:1 A#5:1 G5:2 E6:2 C#6:2 '; p.ligne('solo', 0, l * 2, .85, 0, .03, .3)
    for k in range(16): a = [midi(n) for n in RAID[k].split()]; [p.j('vlnt', k * 4, m + 12, 4.05, .6, .06, .2) for m in a[1:]]; [p.j('harpe', k * 4 + i * .25, sorted([a[0] + 12, a[1] + 12, a[2] + 12, a[0] + 24, a[1] + 24, a[2] + 24, a[0] + 36, a[1] + 36])[i % 8], .8, .6, .002, .5) for i in range(8)]
    return p.fini(.75, 1.4)
def voix_choeur(m, d, v=1.):
    k = t(d); y = 0
    for i in range(5): f = 440 * 2 ** ((m - 69 + G.uniform(-.1, .1)) / 12); q = np.cumsum(f * (1 + .006 * np.sin(2 * np.pi * G.uniform(4.6, 5.6) * k + i))) / SR; y = y + 2 * (q % 1) - 1
    y = y + .25 * bruit(d); return norme(sum(g * filtre(y, f0 * .8, f0 * 1.25) for f0, g in ((520, 1), (900, .7), (2500, .18)))) * v
@musique
def raid_colossal():
    p = couleur()
    for k in range(0, 16, 2):
        a = [midi(n) for n in RAID[k].split()]; o = k * 4; p.tap('gongg', o, .7, .8); p.tap('gcf', o, 1., .8); p.tap('geant', o + 4, 1., .75); [p.j(i, o, m, 7.8, .95, .08, .5) for i, m in (('tuba', a[0] - 12), ('tb', a[0]), ('tb', a[1]), ('cor', a[2]))]; [p.brute(forme(voix_choeur(m, 8 * p.b), (0, 0), (.5, 1), (7 * p.b, .9), (8 * p.b, 0)), o, .34, 'vla') for m in (a[0], a[1], a[2])]
    return p.fini(.82, 1.8)
@musique
def raid_marteau():
    p = couleur()
    for k in range(16):
        a = [midi(n) for n in RAID[k].split()]; g = [a[0] + 24, a[2] + 12, a[1] + 24, a[2] + 24]; o = k * 4; [p.j('piano', o + i * .25, g[(0, 3, 1, 2, 3, 1, 2, 0)[i % 8]], .3, .75 if i % 4 == 0 else .5, .002, .3) for i in range(16)]; [p.j('vlas', o + i * .5, a[2], .3, .7) for i in range(8)]
        q = tinte_froid(); p.brute(q, o, .6); p.brute(vit(q, 1.19), o + 1.5, .4); p.brute(vit(q, .94), o + 3, .4)
    p.ligne('vln', 0, 'D5:4 C#5:4 D#5:4 D5:4 F5:4 E5:4 A#4:4 C#5:4 ' * 2, .6, 0, .3); return p.fini(.75, 1.4)
def tinte_froid(): return norme(piece(filtre(pris('n:Big Knife - Tap 3'), 600), 1.2, 8000, .3))
@musique
def raid_bestial():
    p = couleur(); l = 'D3:.5 A3:3.5 D3:.5 A3:1.5 G3:1 F3:1 D#3:.5 A#3:3.5 D3:.5 A3:3.5 D4:3 C4:1 E4:3 C4:1 D4:2 A#3:2 A3:4 '; p.ligne('cor', 0, l * 2, .95, 0, .015, .3); p.ligne('tb', 32, l, .9, 0, .015, .3)
    for k in range(16): o = k * 4; b = midi(BASSE(RAID)[k]); [p.tap('bat' if i % 3 == 0 else 'bat2', o + i / 3, .85 if i % 3 == 0 else .5, .85) for i in range(12)]; p.accord('vct', o, ' '.join(RAID[k].split()[:2]), 4.05, .85, .03, .2); p.tap('geant', o + 2, .9, .8)
    return p.fini(.8, 1.9)
@musique
def raid_machoire():
    p = couleur()
    for k in range(16):
        a = [midi(n) for n in RAID[k].split()]; o = k * 4; g = (0, 1, 3, 1, 0, -1, 0, 1, 3, 4, 3, 1, 0, 1, 0, -1); [p.j('vlns', o + i * .25, a[2] + 12 + g[i], .2, .9 if i % 4 == 0 else .65) for i in range(16)]; [p.j('vlas', o + i * .25, a[1] + g[(i + 4) % 16], .2, .7) for i in range(16)]; p.tap('gratte', o + 2, .5, 1.4)
        [p.tap('batp', o + i * .25, .6 if i % 2 == 0 else .4, 1.5) for i in range(16)]
    return p.fini(.75, 1.6)
