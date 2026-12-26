# Ce que parures.py et armes.py partagent.
import numpy as np
V = np.array
def vif(P, T, angle=38):
    """Un sommet par côté d'une arête vive : la lumière reste franche sur les bords."""
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12); c = np.cos(np.radians(angle)); de = {}; ar = {}
    for i, t in enumerate(T):
        for k in range(3): de.setdefault(t[k], []).append(i); ar.setdefault(tuple(sorted((t[k], t[(k + 1) % 3]))), []).append(i)
    Q, U = [], T.copy()
    for s, fs in de.items():
        g = {f: f for f in fs}
        def r(x):
            while g[x] != x: x = g[x]
            return x
        for f in fs:
            for k in range(3):
                a, b = T[f][k], T[f][(k + 1) % 3]
                if s in (a, b):
                    for h in ar[tuple(sorted((a, b)))]:
                        if h != f and n[f] @ n[h] > c: g[r(f)] = r(h)
        num = {}
        for f in fs:
            q = r(f)
            if q not in num: num[q] = len(Q); Q.append(P[s])
            U[f][T[f] == s] = num[q]
    return V(Q), U
