"""Contrôle des maps : surfaces qui se superposent (clignotement à l'écran), pièces trop fines, pièces en double.
Utilisation : python3 outils/verifs/maps.py <dossier des map_*.json écrits par outils/fabriquer> [nom]"""
import json, sys, os
from collections import defaultdict
import numpy as np

def lire(f):
    d = json.load(open(f))['pieces']
    p = [x for x in d if x['f'] in ('bloc', 'coin') and x['a'] < 0.98 and x['m'] != 'Water']
    c = np.array([x['c'] for x in p]); t = np.array([x['t'] for x in p])
    return p, c[:, :3], c[:, 3:].reshape(-1, 3, 3), t

def contient(pos, rot, t, q, marge=0.0):
    l = (q - pos) @ rot
    return np.all(np.abs(l) <= t / 2 - marge, axis=-1)

def controler(nom, f):
    p, pos, rot, t = lire(f)
    n = len(p)
    seaux = defaultdict(list)
    for i in range(n):
        coin = p[i]['f'] == 'coin'
        for a in range(3):
            for s in (1, -1):
                if coin and ((a == 1 and s == 1) or (a == 2 and s == -1)): continue
                nm = rot[i][:, a] * s
                o = float(nm @ pos[i]) + t[i][a] / 2
                k = tuple(np.round(nm, 2) + 0.0)
                for dq in (0, 1): seaux[(k, int(np.floor(o / 0.04)) + dq)].append((i, a, s, o))
    vus, mauvais = set(), []
    for (k, _), l in seaux.items():
        if len(l) < 2: continue
        l.sort(key=lambda e: e[3])
        idx = np.array([e[0] for e in l]); P = pos[idx]; R = np.linalg.norm(t[idx], axis=1) / 2
        for u in range(len(l)):
            i, a, s, o = l[u]
            d = np.linalg.norm(P[u + 1:] - P[u], axis=1) < R[u + 1:] + R[u]
            for v in np.nonzero(d)[0] + u + 1:
                j, b, s2, o2 = l[v]
                if j == i or abs(o - o2) > 0.02 or (min(i, j), max(i, j), k) in vus: continue
                if p[i]['m'] == p[j]['m'] and np.allclose(p[i]['k'], p[j]['k'], atol=0.02): continue
                nm = np.array(k)
                x, y = [z for z in range(3) if z != a]
                g = np.linspace(-0.47, 0.47, 9)
                A, B = np.meshgrid(g, g)
                q = pos[i] + rot[i][:, a] * s * t[i][a] / 2 + A.reshape(-1, 1) * t[i][x] * rot[i][:, x] + B.reshape(-1, 1) * t[i][y] * rot[i][:, y]
                dans = contient(pos[j], rot[j], t[j] + 0.0, q - rot[i][:, a] * s * 0.03)
                if p[i]['f'] == 'coin' or p[j]['f'] == 'coin': 
                    dans &= True
                aire = dans.mean() * t[i][x] * t[i][y]
                if aire < 1.5:
                    # l'autre peut être bien plus petite : on échantillonne aussi depuis elle
                    x2, y2 = [z for z in range(3) if z != b]
                    q = pos[j] + rot[j][:, b] * s2 * t[j][b] / 2 + A.reshape(-1, 1) * t[j][x2] * rot[j][:, x2] + B.reshape(-1, 1) * t[j][y2] * rot[j][:, y2]
                    dans = contient(pos[i], rot[i], t[i], q - rot[j][:, b] * s2 * 0.03)
                    aire = dans.mean() * t[j][x2] * t[j][y2]
                    if aire < 1.5: continue
                vus.add((min(i, j), max(i, j), k))
                c = q[dans].mean(axis=0)
                # caché dans une troisième pièce ?
                dev = c + nm * 0.12
                pr = np.linalg.norm(pos - dev, axis=1) < np.linalg.norm(t, axis=1) / 2
                pr[[i, j]] = False
                idx3 = np.nonzero(pr)[0]
                if any(contient(pos[m], rot[m], t[m], dev) for m in idx3): continue
                mauvais.append((aire, i, j, c, k))
    mauvais.sort(key=lambda e: -e[0])
    print(f'{nom:11s} {n:5d} blocs, {len(mauvais)} surfaces superposées visibles, {sum(m[0] for m in mauvais):.0f} studs²')
    groupes = defaultdict(list)
    for m in mauvais:
        a, b = p[m[1]], p[m[2]]
        s = lambda x: f"{x['m']}({'x'.join(str(round(v, 1)) for v in x['t'])})"
        groupes[tuple(sorted((a['m'] + ' ' + ','.join(str(round(255 * v)) for v in a['k']), b['m'] + ' ' + ','.join(str(round(255 * v)) for v in b['k']))))].append((m, s(a), s(b)))
    for g, l in sorted(groupes.items(), key=lambda e: -sum(x[0][0] for x in e[1]))[:9]:
        m, a, b = l[0]
        print(f'   {len(l):4d} x  {a} / {b}  aire {m[0]:.1f}  vers {np.round(m[3]).astype(int).tolist()}  normale {m[4]}')
    return len(mauvais)

if __name__ == '__main__':
    dos = sys.argv[1]; voulu = sys.argv[2] if len(sys.argv) > 2 else None
    for f in sorted(os.listdir(dos)):
        if f.startswith('map_') and f.endswith('.json') and (not voulu or voulu in f):
            controler(f[4:-5], os.path.join(dos, f))
