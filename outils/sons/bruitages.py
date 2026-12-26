"""Tous les bruitages du jeu, un par fonction. `@son(planche, variantes, boucle)` : la fonction reçoit le numéro de la variante.
On part de vraies prises de son (domaine public) et des sons fournis pour le jeu, puis on les transforme."""
from atelier import *
S = {}
def son(planche, n=1, boucle=False, crete=.89):
    def d(f): S[f.__name__] = dict(f=f, planche=planche, n=n, boucle=boucle, crete=crete); return f
    return d
E, T, D, U = 'equipement', 'titans', 'decor', 'interface'
num = lambda i, l: l[i % len(l)]
def air(i=0, v=1.): return pris(num(i, ('t:sfx100v2_air_01', 't:sfx100v2_air_02')), v=v)
def verrou(v=1.): return pris('k:metalLatch', v=v)
def tinte(i=0, v=1., bas=900): return filtre(pris(f'n:Big Knife - Tap {1 + i % 3}', v=v), bas)
def cailloux(i, v=1.): return pris(f'b:bfh1_rock_falling_0{1 + i % 9}', v=v)
def tonnerre(i=0, v=1.):
    x = num(i, (lambda: pris('x:4-156993-A', .72, 3.9, v), lambda: pris('x:3-144891-B', .82, 4.9, v), lambda: pris('x:5-156999-A', 1.12, 4.2, v)))(); d = len(x) / SR; return forme(x, (0, 1), (d * .45, .8), (d, 0))

# ================================================================ LES LAMES
@son(E)
def lame_sortir(i):
    a = filtre(pris('n:Big Knife - Unsheath 1', .15, 1.75), 700); b = filtre(pris('n:Big Knife - Unsheath 2', .1, 1.4, 1.08), 900)
    return piece(mele((0, a), (.05, b, .55), (.98, tinte(2, .82), .55), (1.02, tinte(0, 1.05), .3)), .8, 6500, .2)
@son(E)
def lame_ranger(i): return piece(mele((0, filtre(pris('n:Big Knife - Sheath 2', .35, 1.05, 1.1), 500), .9), (.62, verrou(.9)), (.63, pris('w:metal_close_01', v=1.3), .5)), .4, 5000, .15)
@son(E, 2)
def fourreau(i): return mele((0, filtre(pris(f'k:drawKnife{1 + i}', v=1.15), 600), .6), (.2, verrou(.95 + .1 * i)), (.21, pris('i:impactMetal_light_00%d' % i), .5), (.215, tinte(1, 1.2), .18))
@son(E)
def lame_garde(i): return mele((0, pris('k:handleSmallLeather'), .8), (.05, filtre(pris('n:Small Knife - Scrape 5', .2, .85, 1.2), 1600), .5), (.12, pris('k:cloth2', v=1.1), .3))
@son(E, 4)
def lame(i):
    w = pris(num(i, ('o:Swish 1', 'o:Swish 4', 'o:Classic Swish 1', 'o:Swish 5')), v=num(i, (1.05, .95, 1.1, 1.))); s = filtre(pris(f'r:blade_0{1 + i % 3}'), 2500)
    return mele((0, filtre(w, 240)), (.02, filtre(w, 2200), .7), (.05, s, .22), (.06, tinte(i, 1.35, 2500), .1))
@son(E, 2)
def lame_lourde(i):
    w = pris(num(i, ('o:Swish 3', 'o:Whistle 5')), v=.72); return mele((0, w), (.0, balaye(bruit(.42), 380, 1500, 1.4, .6) * env(.42, .13, .09, 2), .4), (.1, filtre(pris('r:blade_02', v=.8), 1800), .28), (.12, tinte(2, .9, 1600), .16))
@son(E)
def lame_tourbillon(i): return mele((0, pris('o:Twirl Smol 5', v=1.15)), (.06, filtre(pris('o:Twirl 2', .1, 1.3, 1.25), 900), .6), (.2, tinte(2, 1.1, 1800), .14))
@son(E, crete=.6)
def lame_prete(i): return tinte(1, 1.5, 2600)
@son(E, 4)
def lame_touche(i):
    c = pris(f'i:impactSoft_heavy_00{i}', v=.92 + .05 * i); t_ = pris(num(i, ('k:knifeSlice', 'k:knifeSlice2')), .06, None, 1.05)
    return mele((0, filtre(t_, 900), .75), (.02, c, 1.1), (.02, glisse(.16, 190, 62, .03) * env(.16, .001, .05), .8), (.05, coupe(filtre(air(1, 1.25), 1500), .32, .28), .22))
@son(E, 2)
def nuque_tranchee(i):   # le beau bruit de la mort : l'air fendu, la coupe nette, le choc sourd du corps, puis la vapeur. Rien qui tinte, rien qui ressemble à du verre.
    fend = pris(num(i, ('o:Swish 3', 'o:Whistle 5')), v=.95); coupe_ = filtre(pris('k:knifeSlice2', .04, None, .72), 250, 5200); lame_ = filtre(pris(f'r:blade_0{1 + i}', v=.62), 300, 3800)
    y = mele((0, filtre(fend, 180, 6000), .7), (.05, coupe_, 1.), (.06, lame_, .45), (.07, pris(f'i:impactSoft_heavy_00{1 + i}', v=.5), 1.), (.07, pris(f'i:impactPunch_heavy_00{1 + i}', v=.55), .8), (.07, sous(.6, 120, 38, .001, .16), .8), (.12, forme(filtre(souffle(1.1, .75, 43 + i), 250, 3500), (0, 0), (.12, .8), (1.1, 0)), .16))
    return filtre(piece(compresse(norme(filtre(y, 45))), 1.2, 2200, .3), 40, 7500)
@son(E, 3)
def lame_rebond(i): return piece(mele((0, pris(f'i:impactMetal_medium_00{i}', v=1.1)), (0, tinte(i, .95 + .12 * i), .75), (0, filtre(bruit(.09), 4500) * env(.09, .001, .018), .5), (.03, filtre(pris(f'r:chain_0{1 + i % 2}', v=1.3), 4000), .22)), .5, 7000, .2)
@son(E, 2)
def lame_casse(i):
    return piece(mele((0, pris(num(i, ('b:bfh1_metal_hit_02', 'b:bfh1_metal_hit_04')), v=1.05)), (0, filtre(pris(num(i, ('b:bfh1_glass_breaking_02', 'b:bfh1_glass_breaking_05')), v=.9), 1500), .6), (.01, tinte(2, 1.25), .7), (.12, filtre(pris('b:bfh1_metal_falling_01', v=1.15), 900), .55), (.4, filtre(pris('b:bfh1_metal_falling_05', v=1.3), 900), .35)), .5, 7000, .16)
@son(E)
def lame_jeter(i): return mele((0, pris('w:metal_spring_02', v=1.2)), (.02, verrou(1.1), .8), (.05, pris('o:Swish 4', v=1.2), .5), (.5, pris('b:bfh1_metal_falling_02'), .5), (.62, tinte(0, .9), .2))
@son(E, 3)
def lame_tombe(i): return mele((0, pris(num(i, ('b:bfh1_metal_falling_02', 'b:bfh1_metal_falling_03', 'b:bfh1_metal_falling_04')), v=1.05)), (0, tinte(i, 1.05), .4))
@son(E)
def lame_change(i): return mele((0, verrou(1.05), .7), (.03, pris('w:metal_spring_01', v=1.3), .35), (.2, filtre(pris('n:Small Knife - Unsheath 1', .1, None, 1.3), 900), .6), (.52, verrou(.9)), (.6, verrou(.97), .85), (.55, tinte(2, 1.1), .3))

# ================================================================ LE GAZ
def souffle(d, v=1., g=1): return norme(texture(pris('t:sfx100v2_air_01', .05, 1.5, v), d, .22, .97, 1.03, g))
@son(E, 3)
def gaz_depart(i):
    d = .95; q = souffle(d, .8, 5 + i); q = forme(q, (0, 0), (.012, 1), (.12, .85), (.3, .4), (d, 0)); q = balaye(q, 3200, 700, .7, .7) + .45 * q
    y = mele((0, pris('x:3-166546-A', 1.08, 1.32, .9 + .06 * i), .8), (0, sous(.34, 210, 55, .001, .08), 1.05), (.004, norme(q), .95), (.004, forme(pris('m:5adea3b9', 0, 1.0, 1.05 - .05 * i), (0, 1), (.8, 0)), .4))
    return piece(compresse(norme(y)), .5, 3600, .14)
@son(E, 1, True, .7)
def gaz(i):
    d = 3.; b = souffle(d, 1., 2) + .5 * filtre(norme(texture(brut('l:noise_02'), d, .3, 1, 1, 3)), 500, 6000) + .45 * filtre(norme(texture(brut('l:machine_09'), d, .3, .8, .85, 4)), 90, 420)
    return cloche_eq(b, 900, 1.2, 3)
@son(E, 2)
def gaz_arret(i): return mele((0, forme(balaye(souffle(.34, 1.1, 8 + i), 3800, 900, .8), (0, 1), (.1, .5), (.34, 0)), .9), (.22, verrou(1.25 + .1 * i), .45))
@son(E, 1, True, .7)
def gaz_faible(i):
    d = 2.4; b = souffle(d, 1.25, 11); k = np.arange(len(b)) / SR; g = np.random.default_rng(5); e = np.zeros(len(b)); q = .02
    while q < d - .12: r = g.uniform(.03, .13); a, z = int(q * SR), int((q + r) * SR); e[a:z] = np.hanning(z - a) ** .4 * g.uniform(.35, 1); q += r + g.uniform(.01, .11)
    return filtre(b * e, 700, 7000) + .25 * filtre(b * e, 150, 500)
@son(E, 2)
def gaz_vide(i): return mele((0, pris('k:metalClick', .08, .2, 1. + .12 * i)), (.03, coupe(filtre(air(1, 1.5), 2500), .09, .07), .35), (.09, verrou(1.4), .3))
@son(E, crete=.75)
def gaz_alerte(i): return mele((0, coupe(filtre(air(1, 1.35), 2200), .13, .09), .7), (.02, tinte(1, 1.9, 2500), .3), (.2, coupe(filtre(air(1, 1.45), 2200), .1, .07), .5))
@son(E)
def valve(i): return mele((0, pris('w:lock_open_01', v=.95)), (.08, filtre(pris('n:Small Knife - Scrape 2', .3, .75, .8), 900), .35), (.3, pris('k:creak3', v=1.2), .3), (.45, pris('w:metal_close_01', v=1.1), .6))
@son(E)
def gaz_plein(i):
    q = souffle(1.15, 1.15, 21); q = balaye(q, 700, 5200, 1.1, .8); q = forme(norme(q), (0, 0), (.08, .55), (.9, 1), (1.02, .9), (1.15, 0)); return mele((0, pris('w:metal_close_01', v=.8)), (.02, pris('i:impactPlate_medium_002', v=.75), .5), (.16, q, .75), (1.27, verrou(.8), .8), (1.29, coupe(air(1), .2, .16), .35))
@son(E, 2)
def bonbonne_tombe(i): return piece(mele((0, pris(num(i, ('k:metalPot1', 'k:metalPot3')), v=.72)), (0, pris(f'i:impactTin_medium_00{i}', v=.6), .7), (.28, forme(pris('l:rolling', 0, .9, .9), (0, 0), (.1, .5), (1., 0)), .35)), .4, 4000, .15)
@son(E)
def caisse(i): return mele((0, pris('s:wooded_box_open', v=.9)), (.25, pris('w:tools_08', v=1.05), .6), (.5, verrou(.95), .7), (.62, pris('k:beltHandle1'), .6), (.75, verrou(1.05), .6))

# ================================================================ LES CÂBLES
@son(E, 3)
def cable_part(i):
    fil = balaye(bruit(.42), 1500, 7200, 2.4, .8) * env(.42, .02, .14); acier = filtre(pris(f'r:chain_0{1 + i % 2}', v=1.25), 3000)
    return mele((0, pris('x:2-117615-B', num(i, (.33, 2.52, 4.13)), num(i, (.45, 2.63, 4.26)), 1.15), .95), (0, sous(.16, 260, 85, .001, .035), .9), (.01, pris('w:metal_spring_01', v=1.45 + .1 * i), .4), (.03, fil, .13), (.04, forme(acier, (0, 1), (.35, 0)), .3), (.03, pris('o:Swish 5', v=1.35), .35))
@son(E, 1, True, .6)
def cable_vol(i):
    d = 1.2; k = t(d); f = filtre(norme(texture(pris('o:Twirl Smol 6', .1, 1.6, 1.6), d, .12, .95, 1.05, 3)), 1200); q = balaye(bruit(d), 3000, 3000, 5) * (.6 + .4 * np.sin(2 * np.pi * 25 * k)); return norme(f) + .5 * norme(boucle(np.concatenate([q, q[:int(.1 * SR)]]), .1))
@son(E, 3)
def cable_pierre(i): return piece(mele((0, pris(f'i:impactMining_00{i}', v=1.15)), (0, pris(f'i:impactMetal_light_00{i}', v=.9), .5), (.03, cailloux(1 + i, 1.2), .5), (0, sous(.12, 300, 110, .001, .03), .6)), .4, 5000, .16)
@son(E, 3)
def cable_bois(i): return mele((0, pris(f'i:impactWood_heavy_00{i}', v=.92)), (.01, pris(f'w:wood_cracking_0{1 + i}', v=.8), .7), (0, pris('i:impactMetal_light_001', v=.8), .25), (.05, pris(num(i, ('w:wood_squeak_01', 'w:wood_squeak_02')), v=.8), .15))
@son(E, 2)
def cable_tuile(i): return mele((0, pris(num(i, ('s:dishes_02', 's:dishes_04')), v=.82), .8), (0, pris(f'i:impactMining_00{3 + i}', v=1.3), .6), (.07, pris(num(i, ('b:bfh1_glass_falling_01', 'b:bfh1_glass_falling_03')), v=.62), .45), (.12, cailloux(4 + i, 1.1), .4))
@son(E, 3)
def cable_chair(i): return mele((0, pris(f'i:impactSoft_heavy_00{1 + i}', v=.78)), (0, sous(.2, 170, 58, .001, .05), .8), (.03, coupe(filtre(air(1, .95), 900), .4, .34), .35))
@son(E, 2)
def cable_accroche(i): return mele((0, pris(f'i:impactMetal_heavy_00{i}', v=1.15)), (0, tinte(i, .8), .4), (0, sous(.12, 280, 110, .001, .03), .6))
@son(E, 2)
def cable_tendu(i): return mele((0, filtre(pris(num(i, ('s:spring_06', 's:spring_02')), 0, .8, .55), 90), .8), (0, pris('k:creak3', v=.75), .3), (.0, glisse(.5, 75, 120, .2) * env(.5, .02, .16), .4))
@son(E, 1, True, .6)
def cable_moteur(i): return cloche_eq(norme(texture(brut('l:machine_06'), 2., .3, 1.75, 1.8, 6)), 1300, 2, 4) + .3 * filtre(norme(texture(brut('l:machine_08'), 2., .3, 2., 2.05, 7)), 300, 3500)
@son(E, 2)
def cable_retour(i):
    d = .42; cli = [(p, verrou(1.7 + .5 * p), .28) for p in np.cumsum(.022 + .0022 * np.arange(13)) if p < d]
    return mele((0, forme(balaye(bruit(d), 5200, 1600, 2.4), (0, 0), (.05, .16), (.3, .12), (d, 0))), (0, forme(filtre(pris('r:chain_03', v=1.5), 2500), (0, .3), (.45, 0))), *cli, (d, verrou(.95 + .08 * i), 1.), (d + .01, pris('w:metal_close_01', v=1.5), .3))
@son(E, crete=.6)
def cable_rate(i): return filtre(mele((0, pris('o:Gentle Swish', v=1.2), .5), (.05, cable_retour(1), .6)), 700, 6000)
@son(E, crete=.7)
def decrochage_parfait(i):
    y = mele(*[(j * .05, np.sin(2 * np.pi * f * t(.6)) * env(.6, .002, .14) + .3 * np.sin(2 * np.pi * f * 2.01 * t(.6)) * env(.6, .001, .05), .5) for j, f in enumerate((587.3, 880, 1174.7))], (0, pris('o:Swish 2', v=1.3), .5), (.02, tinte(2, 1.2), .25)); return piece(y, .5, 6000, .25)

# ================================================================ LE CORPS DU SOLDAT ET L'AIR
@son(E, 2)
def saut(i): return mele((0, pris(f'k:cloth{1 + 2 * i}', v=1.25), .7), (0, pris(f'k:footstep0{1 + i}'), .6), (.02, filtre(pris('o:Gentle Swish', v=1.1), 300), .4))
@son(E, 2)
def double_saut(i): return mele((0, coupe(gaz_depart(i), .5, .4), .85), (0, pris('o:Swish 3', v=1.1), .5))
@son(E, 3)
def reception(i): return mele((0, pris(f'i:impactSoft_medium_00{i}', v=.85)), (0, pris(f'k:footstep0{3 + i}', v=.9), .8), (.02, pris('k:clothBelt', v=1.3), .4), (.03, pris('k:metalClick', v=1.2), .16))
@son(E, 2)
def glissade(i): return mele((0, forme(filtre(pris('x:3-94344-A', .3, 1.6, 1.3 + .1 * i), 250, 5500), (0, 0), (.05, 1), (.4, .7), (.95, 0))), (0, pris('k:clothBelt2'), .5), (0, forme(bruit(.7) * .12, (0, 0), (.04, 1), (.7, 0)), 1.))
@son(E, 4, crete=.6)
def pas_pierre(i): return mele((0, pris(f'i:footstep_concrete_00{i}', v=.95)), (0, pris(f'k:footstep0{i}', v=.9), .35), (.02, pris('k:clothBelt', v=1.5), .1))
@son(E, 4, crete=.6)
def pas_terre(i): return mele((0, pris(f'i:footstep_grass_00{i}', v=.95)), (0, pris(f'k:footstep0{4 + i}', v=.85), .4), (.02, pris('k:cloth1', v=1.5), .1))
@son(E, 4, crete=.6)
def pas_bois(i): return mele((0, pris(f'i:footstep_wood_00{i}', v=.95)), (.02, pris('k:clothBelt', v=1.5), .1))
@son(E, 3)
def degats(i): return mele((0, pris(f'i:impactPunch_medium_00{i}', v=.85)), (0, sous(.24, 150, 55, .001, .06), .8), (.01, pris('k:dropLeather', v=1.1), .4))
@son(E, 3)
def bois_brise(i): return mele((0, pris(num(i, ('w:wood_breaking_01', 'w:wood_breaking_02', 'b:bfh1_wood_breaking_03')), v=.85)), (0, pris(f'i:impactPlank_medium_00{i}', v=.8), .8), (.18, pris(f'w:wood_falling_0{1 + i}', v=.95), .5))
@son(E, 3)
def tuile(i): return mele((0, pris(num(i, ('s:dishes_01', 's:dishes_03', 's:dishes_04')), v=.85), .8), (.02, cailloux(3 + i, 1.2), .5))

# ================================================================ LES LANCES
def fusee(d, v0=1.2, v1=.7): return norme(glissando(souffle(d * 1.1, 1., 31), v0, v1)[:int(d * SR)])
@son(E, 2)
def lance_part(i):
    y = mele((0, pris('x:2-117616-A', 0, .62, .8 + .06 * i), 1.), (0, sous(.5, 180, 42, .001, .13), 1.1), (.02, forme(fusee(1., 1.3, .7), (0, 0), (.03, 1), (.4, .5), (1., 0)), .6), (0, pris('m:5adea3b9', 0, 1.1, .9), .5)); return piece(compresse(norme(y)), .8, 3000, .2)
@son(E)
def lance_vol(i): d = 1.6; return forme(fusee(d, 1.25, .6), (0, 0), (.06, 1), (.6, .6), (d, 0)) + forme(filtre(bruit(d), 60, 260), (0, 0), (.1, .5), (d, 0))[:int(d * SR)]
@son(E, 2)
def lance_plante(i): return mele((0, pris(f'i:impactPlate_heavy_00{i}', v=.9), .8), (0, pris(f'i:impactSoft_heavy_00{2 + i}', v=.7), 1.), (0, sous(.25, 160, 55, .001, .06), .8), (.05, coupe(air(1, .9), .4, .3), .25))
@son(E)
def lance_meche(i):
    d = 1.02; q = balaye(souffle(d, 1.3, 41), 1500, 7500, 3, 1.6); s = np.sin(2 * np.pi * np.cumsum(1700 * (3.1 ** (t(d) / d) ** 1.4)) / SR); return forme(norme(q) + .16 * s[:len(q)], (0, .1), (.15, .3), (.95, 1), (d, 0))
@son(E, 3)
def lance_explose(i):
    v = (1., .9, 1.12)[i]; loin = filtre(tonnerre(i, .7), 40, 700)
    y = mele((0, pris('m:356ec8d3', v=v)), (0, pris('m:3c7eddc2', .1, 2.4, 1.25 * v), .7), (0, sous(1.4, 95, 26, .002, .4), .9), (.32, cailloux(i, .8), .3), (.5, pris(f'b:bfh1_falling_0{4 + i}', v=.8), .25), (.42, forme(loin, (0, 0), (.3, .5), (3, 0)), .4)); return compresse(norme(y), .3, 3)
@son(E)
def lance_recharge(i): return mele((0, pris('w:metal_open_01'), .8), (.2, pris('n:Big Knife - Sheath 1', .6, 1.4, 1.2), .45), (.55, pris('w:metal_close_01', v=.85)), (.7, verrou(.85), .9))

# ================================================================ LES TITANS : pas, coups, corps
def gravats(d=1., v=.6, n=5, g=1):
    r = np.random.default_rng(g); return mele(*[(r.uniform(0, d) ** 1.3 * d ** -.3, cailloux(r.integers(0, 9), v * r.uniform(.8, 1.25)), r.uniform(.3, 1)) for _ in range(n)])
def semelle(i, v):   # un vrai pas dans la terre, ralenti : le talon, puis tout le pied qui s'écrase
    return mele((0, pris(f'i:footstep_grass_00{i % 5}', v=v), 1.), (.02, pris(f'i:footstep_concrete_00{i % 5}', v=v * .92), .6), (.11, filtre(pris(f'i:footstep_snow_00{i % 5}', v=v * .9), None, 3200), .45))
def craque(i, v, n=4):   # le sol qui se fend un peu sous le poids
    return mele((0, filtre(pris(f'b:bfh1_rock_breaking_0{1 + i % 2}', 0, .5, v), 200, 4500), .8), (.05, gravats(.55, v, n, 11 + i), .7))
@son(T, 4)
def pas_titan(i):   # poum sourd + la terre qui s'écrase + quelques cailloux. Peu d'infra-basses : on doit l'entendre aussi sur de petites enceintes.
    return piece(compresse(norme(filtre(mele((0, semelle(i, .5), 1.1), (0, pris(f'i:impactSoft_heavy_00{i}', v=.8), .9), (0, pris(f'i:impactPunch_heavy_00{i}', v=.55), .55), (0, sous(.4, 92, 48, .004, .1), .4), (.05, craque(i, .62), .42), (.05, forme(filtre(souffle(.8, .7, 170 + i), 220, 2000), (0, 0), (.09, 1), (.8, 0)), .16)), 48, 5500))), .6, 1600, .16)
@son(T, 3)
def pas_metal(i): return piece(compresse(norme(mele((0, pas_titan(i), 1.), (.01, pris(f'i:impactPlate_heavy_00{i}', v=.45), .55), (.06, pris(num(i, ('w:metal_slam_01', 'b:bfh1_metal_falling_01', 'w:metal_sheet_06')), v=.5), .3)))), .7, 2200, .2)
@son(T, 2)
def pas_colosse(i):
    return piece(compresse(norme(filtre(mele((0, semelle(i, .3), 1.1), (0, pris(f'i:impactSoft_heavy_00{i}', v=.5), 1.), (0, sous(1., 70, 36, .006, .28), .6), (0, pris('m:3c7eddc2', .12, 2.2, .85 + .06 * i), .4), (.1, craque(i, .45, 9), .5), (.12, forme(filtre(souffle(2., .7, 180 + i), 140, 1300), (0, 0), (.25, 1), (2., 0)), .2)), 34, 4500))), 1.4, 1000, .26)
@son(T, 3)
def pas_leger(i): return mele((0, pris(f'i:impactSoft_medium_00{i}', v=.45)), (0, sous(.3, 120, 45, .001, .07), .7), (.02, pris(f'n:Serrated Knife - Scrape {2 + i}', .5, .9, .8), .1), (.03, cailloux(i, .9), .25))
@son(T, 4)
def coup_titan(i): return piece(compresse(norme(mele((0, pris(f'i:impactPunch_heavy_00{i}', v=.42), 1.2), (0, sous(.8, 125, 32, .001, .22), 1.2), (0, pris('m:3c7eddc2', .12, 1.4, 1.05 + .06 * i), .45), (.03, gravats(.6, .7, 5, 30 + i), .25)))), 1., 1500, .28)
@son(T, 3)
def coup_sec(i): return piece(compresse(norme(mele((0, pris(f'i:impactPunch_heavy_00{i}', v=.72), 1.1), (0, pris(f'b:bfh1_hit_0{(2, 7, 8)[i]}', v=.7), .6), (0, sous(.4, 170, 52, .001, .09), .9)))), .6, 2600, .22)
@son(T, 3)
def coup_air(i): return mele((0, pris(num(i, ('o:Whistle 5', 'o:Swish 3', 'o:Whistle 2')), v=.45)), (0, balaye(bruit(.7), 200, 900, 1.2, .7) * env(.7, .22, .14, 2), .45))
@son(T, 2)
def coup_pied(i): return mele((0, pris(num(i, ('o:Swish 6', 'o:Classic Swish 3')), v=.62)), (.02, balaye(bruit(.55), 500, 2600, 1.8, .6) * env(.55, .16, .1, 2), .5), (.03, filtre(pris('o:Whistle 3', v=.6), 700), .5))
@son(T, 4)
def grognement(i):
    a = etire(pris('m:3ee3e417', v=(.85, .7, 1., .76)[i]), 1.25); b = pris(num(i, ('d:grunt_09', 'c:grunt_01', 'd:grunt_06', 'c:grunt_03')), v=(.62, .7, .55, .8)[i]); return piece(sature(norme(mele((0, a, .9), (.03, b, .7))), 1.6), .8, 1800, .22)
@son(T, 1, True, .8)
def respiration_titan(i):
    a = filtre(pris('x:1-18631-A', .9, 1.65, .5), 60, 1500); b = filtre(pris('x:1-18631-A', 2.1, 2.8, .42), 50, 900); g = pris('c:snore', v=.35); return tourne(mele((0, forme(a, (0, 0), (.5, 1), (1.5, 0))), (.1, g, .3), (2., forme(b, (0, 0), (.4, 1), (1.7, 0)), 1.1), (2.05, forme(grave(1.5, 34, 300, .5), (0, 0), (.4, .4), (1.5, 0)), .5), (4.4, np.zeros(10))), 4.4)
@son(T, 2)
def effondrement(i):   # tout le corps qui tombe : le buste, un bras juste après, la terre soulevée, des pierres qui roulent
    return compresse(norme(filtre(mele((0, pris(f'i:impactSoft_heavy_00{1 + i}', v=.55), 1.1), (0, pris(f'i:impactPunch_heavy_00{1 + i}', v=.42), .8), (0, pris('m:3c7eddc2', v=.8 + .08 * i), .5), (0, sous(.9, 78, 38, .004, .26), .5), (.04, semelle(2 + i, .34), .9), (.34, pris(f'i:impactSoft_heavy_00{3 + i}', v=.7), .6), (.08, craque(i, .5, 14), .5), (.2, forme(filtre(souffle(2., .7, 50), 180, 1800), (0, 0), (.35, 1), (2., 0)), .22)), 38, 6000)), .3, 3)
@son(T)
def evaporation(i): d = 3.4; return forme(norme(souffle(d, .72, 61) + .5 * filtre(norme(texture(brut('l:water_boiling'), d, .3, .8, .9, 5)), 300)), (0, 0), (.25, 1), (1.4, .6), (d, 0))
@son(T, 2)
def vapeur(i): d = 1.7 + .3 * i; return forme(norme(balaye(souffle(d, .85 + .15 * i, 62 + i), 1500, 3800, .7) + .5 * souffle(d, .8, 64)), (0, 0), (.06, 1), (.6, .6), (d, 0))
@son(T, 1, True, .85)
def vapeur_pression(i): d = 3.; return souffle(d, .75, 66) + .7 * filtre(norme(texture(pris('x:5-117773-A', 0, 5, .7, False), d, .6, 1, 1, 8)), 40, 500) + .35 * filtre(souffle(d, 1.4, 67), 2500)
@son(T)
def morsure(i): return mele((0, pris('k:chop', v=.9), .7), (.0, pris('c:eat_03'), .5), (.03, pris('w:wood_cracking_02', v=1.1), .4), (.02, sous(.12, 200, 90, .001, .03), .5))
def verre(i, v=1.): return pris(f'b:bfh1_glass_breaking_0{1 + i % 6}', v=v)
def pousse(d, n, v=.7, g=1):
    r = np.random.default_rng(g); return mele(*[(d * (k / n) ** 1.3 + r.uniform(0, .02), pris(num(r.integers(0, 9), [f'i:impactGlass_heavy_00{q}' for q in range(5)] + [f'i:impactGlass_medium_00{q}' for q in range(4)]), v=v * (1 + .7 * k / n) * r.uniform(.92, 1.08)), .35 + .65 * k / n) for k in range(n)])
@son(T, 3)
def cristaux(i): return piece(mele((0, pousse(.5, 12, .62, i), 1.), (.02, verre(i, .6), .6), (0, sous(.4, 130, 50, .002, .1), .6), (.4, tinte(i, 1.7, 2500), .15)), .9, 8000, .25)
@son(T, 2)
def cristal_fissure(i): return piece(mele((0, pris('x:5-263491-A', .2 + i, .9 + i, .7), .8), (.05, verre(3 + i, .72), .6), (.1, pousse(.3, 5, .8, 9 + i), .4)), .5, 7000, .2)
@son(T, 1, True)
def coeur_rage(i):
    b = lambda f: sature(glisse(.4, f, f * .5, .05) * env(.4, .006, .09), 2.4); y = tourne(mele((0, b(88)), (.21, b(70), .8), (.62, b(88), .95), (.83, b(70), .75), (1.24, np.zeros(10))), 1.24); return y + .3 * filtre(norme(texture(grave(2, 33, 260, .5), 1.24, .3, 1, 1, 3)), 25, 260)
@son(T, 1, True)
def charge_train(i):
    y = np.zeros(int(1.2 * SR)); r = np.random.default_rng(3)
    for k in range(6): s = mele((0, pris(f'i:impactPlate_heavy_00{k % 5}', v=.55), .5), (0, pas_titan(k % 4)[:int(.6 * SR)], .9)); j = (int(k * .2 * SR) + np.arange(len(s))) % len(y); np.add.at(y, j, s * (1 if k % 2 == 0 else .72))
    return compresse(norme(y) + .5 * filtre(norme(texture(pris('x:4-165845-A', 0, 5, .8, False), 1.2, .3, 1, 1, 4)), 50, 1400))
@son(T, 3)
def plaque(i): return piece(mele((0, pris(num(i, ('w:metal_slam_01', 'w:metal_falling_01', 'b:bfh1_metal_falling_01')), v=.55)), (0, pris(f'i:impactPlate_heavy_00{1 + i}', v=.5), .9), (.03, cristal_fissure(i % 2), .3), (0, sous(.3, 150, 50, .001, .08), .6)), .7, 4500, .2)
@son(T, 3)
def maison_brisee(i): return compresse(norme(mele((0, pris('m:3c7eddc2', .1, 1.8, 1.05 + .1 * i), .7), (0, pris(num(i, ('w:wood_breaking_01', 'w:wood_breaking_02', 'w:wood_slam_02')), v=.55), .9), (.08, pris(num(i, ('b:bfh1_falling_04', 'b:bfh1_falling_02', 'b:bfh1_falling_07')), v=.7), .6), (.1, gravats(1.2, .65, 12, 60 + i), .4), (.25, pris(f'w:wood_falling_0{1 + i}', v=.6), .5), (.5, pris(f'w:wood_falling_0{4 + i % 2}', v=.7), .35), (.3, pris('s:dishes_01', v=.7), .2))), .3, 3)
@son(T, 2)
def explosion(i): return compresse(norme(mele((0, pris('m:3c7eddc2', v=.62 + .08 * i)), (0, sous(3.2, 70, 18, .003, .9), 1.2), (0, pris('m:356ec8d3', v=.7), .7), (.2, tonnerre(i, .62), .6), (.4, gravats(1.8, .5, 12, 70), .2))), .3, 3)

# ----- outils propres à certains titans
@son(T, 2)
def marteau_creation(i): return piece(mele((0, pris('m:4d7cfc3c', v=1.15 + .15 * i), .9), (.12, pousse(.65, 16, .8, 80 + i), .8), (.8, tinte(2, .7, 400), .5), (.8, pris('i:impactBell_heavy_000', v=.8), .4)), 1., 7000, .25)
@son(T, 2)
def marteau_lame(i): return piece(mele((0, coup_air(i), .9), (.12, tinte(2, .62 + .08 * i, 500), .5), (.1, filtre(pris('n:Big Knife - Scrape 4', .3, 1., .6), 500), .4)), .8, 6000, .22)
@son(T, 2)
def marteau_ecrase(i): return piece(compresse(norme(mele((0, coup_titan(i), 1.), (0, pris(f'i:impactBell_heavy_00{i}', v=.42), .6), (.04, cristal_fissure(i), .35)))), .9, 2600, .2)
@son(T, 2)
def roche_broyee(i): return mele((0, pris(num(i, ('b:bfh1_rock_breaking_02', 'b:bfh1_rock_breaking_01')), v=.45), 1.), (.05, filtre(pris('x:3-94344-A', .5 + i, 1.4 + i, .5), 120, 4000), .7), (0, sous(.6, 90, 40, .01, .2), .6), (.4, gravats(.7, .7, 8, 90 + i), .5))
@son(T)
def lancer_bras(i): return mele((0, coup_air(0), 1.), (.05, coupe(pris('o:Twirl Smol 3', v=.45), 1.4, .6), .7), (.1, balaye(bruit(.8), 120, 900, 1.2, .6) * env(.8, .3, .14, 2), .6))
@son(T, 3)
def pierre_siffle(i): d = 1.1; f = (2100, 1700, 2500)[i]; return forme(norme(balaye(bruit(d), f, f * .28, 7, 1.2)) + .5 * norme(balaye(souffle(d, 1, 95 + i), f * 1.6, f * .5, 1.5)), (0, 0), (.35, .7), (.85, 1), (d, 0))
@son(T)
def pluie_pierres(i): return compresse(norme(mele((0, gravats(1.8, .55, 26, 101), .9), *[(k * .23 + .02 * (k % 3), pris(f'i:impactMining_00{k % 5}', v=.5), .8 - .06 * k) for k in range(8)], (0, sous(1.2, 80, 30, .01, .4), .5))), .3, 3)
@son(T, 3)
def griffes(i): return mele((0, filtre(pris(f'n:Serrated Knife - Scrape {(2, 3, 5)[i]}', .3, 1.2, .55), 250), .8), (0, pris(f'i:impactMining_00{i}', v=.75), .8), (.05, pris('o:Slash', v=.6), .5), (.1, cailloux(i, .8), .4))
@son(T)
def onde_sonore(i): d = 1.7; return piece(mele((0, forme(balaye(bruit(d), 900, 90, 2.2, .7), (0, 0), (.04, 1), (d, 0)), .7), (0, sous(d, 75, 24, .01, .5), 1.1), (0, anneau(forme(bete(1)[:int(d * SR)], (0, 1), (d, 0)), 34, .7), .5)), 1.4, 1600, .35)

# ================================================================ LES VOIX : on reconnaît chaque titan les yeux fermés
def ampli(x, k=2., clair=2600, lieu=1.8, part=.35): return piece(compresse(sature(norme(x), k), .3, 3), lieu, clair, part)
@son(T, 2)
def voix_assaillant(i):   # rage : rauque, long, qui se casse
    a = etire(pris('x:2-158746-A', .02, 2., .62 + .05 * i), 1.05); d = len(a) / SR; b = pris('x:4-174860-B', .3, 1.68, .5 + .03 * i); c = texture(pris('m:3ee3e417', .1, .5, .8), d, .14, .85, 1.1, 5)
    y = mele((0, forme(gorge(a, 31, .45), (0, 0), (.12, 1), (d * .7, .95), (d, 0)), 1.), (.08, forme(b, (0, 0), (.3, 1), (2.2, .8), (len(b) / SR, 0)), .75), (0, forme(norme(c), (0, 0), (.2, .8), (d * .75, .7), (d, 0)), .55), (0, forme(grave(d, 52 + 18 * np.sin(np.pi * np.minimum(1, t(d) / d * 1.3)), 700, .4), (0, 0), (.2, 1), (d, 0)), .4)); return ampli(cloche_eq(y, 420, 1.4, 4), 2.6, 2800, 2., .32)
def bete(i):   # une voix de bête, pour les efforts et l'onde du Bestial
    a = pris('x:5-194899-D', 0, 2.2, .66 + .05 * i); b = etire(pris('x:2-158746-B', 1.95, 2.6, .55), 2.2); c = etire(pris('c:howl', v=.36), 1.6); d = len(a) / SR
    y = mele((0, forme(gorge(a, 24, .3), (0, 0), (.3, 1), (d * .75, 1), (d, 0))), (.1, forme(b, (0, 0), (.4, .8), (2.4, 0)), .65), (.15, forme(c, (0, 0), (.4, 1), (len(c) / SR, 0)), .45), (0, forme(grave(d, 45, 600, .5), (0, 0), (.4, 1), (d, 0)), .4)); return ampli(cloche_eq(y, 330, 1.3, 4), 2.3, 2200, 2.3, .4)
@son(T)
def voix_bestial(i):   # le cri fourni pour le jeu, la même voix, tenue presque deux fois plus longtemps : elle monte, elle tient, puis elle s'éteint
    x = brut('m:529ec41b'); utilises.add('m:529ec41b'); a, b = int(1.2 * SR), int(5.55 * SR); n = int(.12 * SR); q = np.linspace(0, 1, n)
    tenue = etire(x[a - n:b], 1.95, .09); d = len(tenue) / SR
    tenue = tenue * (1 + .06 * np.sin(2 * np.pi * .43 * np.arange(len(tenue)) / SR))   # la force va et vient, comme un vrai souffle
    y = np.concatenate([x[:a], np.zeros(len(tenue) - n)]); y[a - n:a] *= np.sqrt(1 - q); tenue[:n] *= np.sqrt(q); y[a - n:a - n + len(tenue)] += tenue
    T_ = len(y) / SR; y = y * np.interp(np.arange(len(y)) / SR, [0, T_ - 2.2, T_ - .9, T_], [1, 1, .55, 0]); return piece(norme(y), 1.6, 2400, .22)
# ----- efforts : une voix courte à chaque attaque
def effort(v, a, b, i, k=1.): x = v(i); return bords(vit(x[int(a * SR):int(b * SR)], k * (1 + .07 * i)), .01, .16)
@son(T, 2)
def effort_assaillant(i): return effort(voix_assaillant, .1 + .9 * i, .72 + .9 * i, i, 1.18)
@son(T, 2)
def effort_bestial(i): return effort(bete, .3 + 1.1 * i, 1. + 1.1 * i, i, 1.15)

# ================================================================ LES TITANS ENNEMIS : quatre voix et une cinquième pour les imprévisibles
def etrange(x, clair=1700): return piece(compresse(sature(norme(x), 1.7), .3, 3), 1.1, clair, .28)
@son(T, 2)
def ennemi_1(i): return etrange(mele((0, pris(num(i, ('c:troll_02', 'c:troll_01')), v=.52)), (0, gorge(pris('d:grunt_07', v=.5), 20, .4), .5)))
@son(T, 2)
def ennemi_2(i): return etrange(gorge(etire(pris('x:2-158746-B', num(i, (.95, 2.0)), num(i, (1.7, 2.65)), .6), 1.1), 26, .35))
@son(T, 2)
def ennemi_3(i): return etrange(mele((0, etire(pris(num(i, ('d:human_05', 'd:human_07')), v=.45), 1.15)), (.1, pris('d:human_01', v=.38), .4)), 1400)
@son(T, 2)
def ennemi_4(i): return etrange(mele((0, pris(num(i, ('c:monster_07', 'd:monster_12')), v=.6)), (.05, forme(filtre(pris('x:1-18631-A', 2.1, 2.8, .6), 200, 2600), (0, 0), (.3, 1), (1.1, 0)), .5)))
@son(T, 2)
def ennemi_deviant(i): return etrange(gorge(mele((0, pris(num(i, ('d:die_03', 'd:monster_10')), v=.55)), (.2, pris('d:human_06', v=.55), .7), (.5, pris('d:human_06', v=.62), .5)), 13, .55), 2400)
@son(T)
def ennemi_cri_1(i): return ampli(mele((0, etire(pris('d:monster_20', v=.55), 1.2)), (0, etire(pris('c:troll_03', v=.42), 1.6), .6)), 1.8, 1800, 1.5, .32)
@son(T)
def ennemi_cri_2(i): x = etire(pris('x:2-158746-A', 2.45, 3.3, .55), 1.35); return ampli(forme(gorge(x, 29, .4), (0, 0), (.15, 1), (1.4, .9), (len(x) / SR, 0)), 2.1, 2000, 1.5, .32)
@son(T)
def ennemi_cri_3(i): return ampli(mele((0, glissando(pris('x:3-146964-A', .05, 1.9), .36, .27)), (.1, etire(pris('d:human_03', v=.42), 1.5), .4)), 1.6, 1700, 2., .4)
@son(T)
def ennemi_cri_4(i): return ampli(mele((0, etire(pris('r:creature_roar_03', v=.62), 1.4)), (.05, etire(pris('c:roar_03', v=.6), 1.7), .55)), 2., 2200, 1.4, .3)
@son(T, 2)
def ennemi_mort(i):   # un dernier souffle grave qui se vide, sans cri
    v = num(i, ('x:1-202111-A', 'x:4-174860-B')); a = glissando(pris(v, .4, 1.6), .5, .26); d = len(a) / SR
    return etrange(mele((0, forme(a, (0, 0), (.15, 1), (d * .6, .6), (d, 0)), .7), (.1, etire(pris('d:die_02', v=.42), 1.25), .4), (.15, forme(filtre(souffle(d, .7, 285 + i), 150, 1400), (0, 0), (.4, 1), (d, 0)), .3)), 1100)
# ================================================================ LES TRANSFORMATIONS ET LES SÉRUMS
@son(T, 3)
def serum_eclair(i): return piece(mele((0, pris('m:4d7cfc3c', v=(1., .82, 1.2)[i])), (0, pris(num(i, ('x:2-117615-B', 'x:2-117615-D', 'x:2-117615-B')), *num(i, ((.33, .7), (.2, .55), (2.52, 2.9))), 1.1), .5), (.01, sous(.8, 130, 34, .001, .2), .7)), 1.2, 4000, .25)
@son(T)
def transfo_assaillant(i): return compresse(norme(mele((0, tonnerre(0, .92), 1.1), (0, pris('m:4d7cfc3c'), .8), (0, pris('m:fe042b36'), .8), (.02, sous(2.4, 85, 22, .002, .7), 1.), (.9, forme(vapeur_pression(0), (0, 0), (.6, .8), (2.9, 0)), .28))), .3, 3)
@son(T)
def transfo_cuirasse(i): return compresse(norme(mele((0, tonnerre(1, .78), 1.), (0, pris('m:fe042b36', v=.85), .8), (0, sous(2.4, 75, 20, .002, .7), 1.), *[(.75 + k * (.26 - .018 * k), pris(f'i:impactPlate_heavy_00{k % 5}', v=.5 + .03 * k), .55 + .03 * k) for k in range(8)], (2.3, plaque(0), .7))), .3, 3)
@son(T)
def transfo_feminin(i): s = np.sin(2 * np.pi * np.cumsum(4600 * .42 ** (t(1.1) / 1.1)) / SR) * env(1.1, .02, .3); return piece(compresse(norme(mele((0, tonnerre(2, 1.35), 1.), (0, pris('m:4d7cfc3c', v=1.35), .9), (.02, filtre(s, 900), .22), (0, sous(1.2, 120, 34, .001, .3), .8), (.4, forme(souffle(1.6, 1.2, 130), (0, 0), (.2, .7), (1.6, 0)), .22))), .3, 3), 1.8, 6500, .3)
@son(T)
def transfo_colossal(i): b = mele((0, pris('m:3c7eddc2', 0, 1.1, .8), 1.2), (0, tonnerre(0, .7)[:int(1.1 * SR)], .8), (0, sous(1.1, 90, 25, .001, .4), 1.)); b = bords(b[:int(1.15 * SR)], .001, .05); return norme(mele((0, compresse(norme(b), .3, 3), 1.), (1.65, compresse(norme(mele((0, pris('m:3c7eddc2', v=.5), 1.1), (0, sous(4., 52, 15, .01, 1.3), 1.4), (0, pris('m:2d35f544', .9, 6.5, .9), .8), (.1, tonnerre(1, .5), .7), (.3, forme(vapeur_pression(0), (0, 0), (.8, 1), (2.9, 0)), .3))), .3, 3), 1.)))
@son(T)
def transfo_marteau(i): return piece(compresse(norme(mele((0, pris('m:4d7cfc3c', v=1.1), 1.), (0, tonnerre(2, 1.1), .6), (0, sous(1.4, 110, 32, .001, .35), .8), (.35, pousse(1.3, 26, .75, 140), .9), (1.6, pris('i:impactBell_heavy_001', v=.6), .6), (1.62, tinte(2, .55, 300), .5))), .3, 3), 1.6, 7000, .28)
@son(T)
def transfo_bestial(i): return compresse(norme(mele((0, tonnerre(1, .66), 1.1), (0, pris('m:fe042b36', v=.7), .9), (0, sous(2.6, 70, 20, .003, .8), 1.), (.7, forme(grave(2.2, 38, 400, .6), (0, 0), (.7, 1), (2.2, 0)), .45))), .3, 3)
@son(T)
def serum_gronde(i): d = 3.2; return forme(mele((0, pris('m:fe042b36', v=.85), 1.), (0, forme(grave(d, 30, 260, .8), (0, 0), (2.4, 1), (d, 0)), .8), (.4, gravats(2., .5, 10, 150), .15)), (0, .5), (.4, 1), (2.6, 1), (3.4, 0))
@son(U, crete=.7)
def serum_souffle(i): return mele((0, forme(filtre(pris('x:1-18631-A', 1.55, 2.0, .7), 200), (0, 0), (.25, .7), (.6, 0))), (.75, pris('x:1-18631-A', 2.1, 2.8, .85), .9))
@son(U)
def serum_declic(i): return mele((0, verrou(1.3)), (.07, pris('k:metalClick', .08, .2, .9), .8), (.12, coupe(filtre(air(1, 1.4), 2500), .28, .22), .5), (.02, tinte(0, 1.6, 2500), .15))
@son(U)
def serum_coeur(i): b = lambda f: sature(glisse(.42, f, f * .5, .05) * env(.42, .006, .09), 2.2); return filtre(mele((0, b(90)), (.23, b(72), .75), (.7, np.zeros(200))), None, 420)
@son(U)
def serum_sceau(i): return piece(mele((0, pris('s:glass_02'), .7), (0, verre(1, 1.1), .6), (.03, tinte(1, 1.5), .3), (.02, sous(.3, 240, 60, .001, .07), .6)), 1., 7000, .3)
@son(U)
def serum_montee(i): return forme(pris('m:b35793f6'), (0, .6), (3.6, 1), (4.2, 0))
@son(U)
def serum_trouve(i): return piece(mele((0, sous(1.6, 80, 26, .002, .45), 1.), (0, pris('m:3c7eddc2', v=.9), .5), (0, pris('s:gong_01', v=.6), .6), (.05, forme(filtre(pris('m:39161def', 1.5, 8.), 200), (0, 0), (.7, 1), (4.5, 0)), .5), (.1, pousse(.9, 14, 1.1, 160), .22)), 2., 6000, .3)

# ================================================================ LE DÉCOR
def pose_boucle(d, l):
    n = int(d * SR); y = np.zeros(n)
    for o, s, a in l: k = (int(o * SR) + np.arange(len(s))) % n; np.add.at(y, k, s * a)
    return y
def loin(x, clair=1300, lieu=2.2, part=.9): return norme(piece(filtre(x, 150, clair), lieu, clair, part))
def chants(d, g, n, prises, a=(.2, .6), v=(.9, 1.15)):
    r = np.random.default_rng(g); return [(r.uniform(0, d), piece(filtre(pris(q[0], q[1], q[2], r.uniform(*v)), 1800), 1., 7000, .3), r.uniform(*a)) for q in (prises[k % len(prises)] for k in range(n))]
OISEAUX = [('x:2-122616-A', 0, 1.4), ('x:2-122616-A', 2.4, 4.3), ('x:3-181132-A', .8, 1.4), ('x:3-181132-A', 3.2, 4.4), ('x:4-187769-B', .75, 1.6), ('x:4-187769-B', 2.6, 4.9), ('x:4-223127-A', 1.6, 2.4)]
def foule(d, n, g=1):
    r = np.random.default_rng(g); V = ['d:human_0%d' % k for k in (1, 2, 3, 5, 6, 7, 8)]; return norme(filtre(pose_boucle(d, [(r.uniform(0, d), hauteur(pris(V[r.integers(0, 7)], v=1.), r.uniform(.75, 1.2))[:int(.5 * SR)] * 1., r.uniform(.2, 1)) for _ in range(n)]), 180, 1500))
def enclume(i=0, v=1.): return piece(mele((0, pris(f'w:hammer_0{1 + i % 4}', v=v)), (0, tinte(2, .9 * v, 500), .7), (0, pris(f'i:impactMetal_medium_00{i % 5}', v=v), .5)), 1., 4000, .3)
@son(D, 1, True, .75)
def ville(i):
    d = 18; r = np.random.default_rng(3); l = [(0, foule(d, 130, 5), .3)] + chants(d, 6, 7, OISEAUX, (.08, .22)) + [(3.1, loin(pris('k:creak1', v=.7)), .16), (11.4, loin(pris('k:creak2', v=.8)), .14)] + [(q, loin(enclume(k), 2200, 1.6, .7), .1) for k, q in enumerate((6.2, 6.75, 7.3, 7.85))]
    pas = [(1.5 + k * .27 + r.uniform(-.02, .02), loin(pris(f'i:impactWood_light_00{k % 5}', v=.8), 1500, .8, .5), .13 * np.sin(np.pi * k / 16)) for k in range(17)]; return pose_boucle(d, l + pas + [(1.3, forme(filtre(np.tile(pris('l:rolling', v=.7), 4)[:int(5 * SR)], 120, 900), (0, 0), (2.4, 1), (5, 0)), .13)])
@son(D, 1, True, .75)
def foret(i): d = 18; return pose_boucle(d, [(0, norme(filtre(texture(pris('x:4-202749-A', 0, 5, .9, False), d, 1.2, .99, 1.01, 7), 3200)), .07)] + chants(d, 9, 17, OISEAUX, (.15, .45)) + [(2.7, loin(pris('w:wood_squeak_01', v=.45), 1800), .22), (9.3, loin(pris('x:5-191497-A', .5, 2., .6), 1500), .2), (14.8, loin(pris('w:wood_squeak_02', v=.4), 1600), .2)])
@son(D, 1, True, .8)
def rempart(i): d = 15; return pose_boucle(d, [(0, foule(d, 60, 15), .3)] + chants(d, 12, 4, OISEAUX, (.05, .14)) + [(4.2, loin(cloche(1), 1200, 3., 1.2), .14), (10.6, loin(enclume(1), 1500, 2., .9), .06), (11.2, loin(enclume(2), 1500, 2., .9), .06)])   # en haut du mur : la ville, très loin en bas
@son(D, 1, True, .8)
def riviere(i): d = 9; return norme(texture(brut('t:sfx100v2_loop_water_01'), d, .7, .97, 1.03, 16)) + .6 * norme(texture(brut('t:sfx100v2_loop_water_03'), d, .7, .97, 1.03, 17)) + .15 * norme(filtre(texture(brut('l:water_flowing'), d, .5, .9, 1, 18), 200, 2500))
@son(D, 1, True, .7)
def champs(i): d = 16; return pose_boucle(d, [(0, norme(filtre(texture(pris('x:4-202749-A', 0, 5, 1., False), d, 1., .99, 1.01, 22), 2500)), .16), (0, norme(filtre(texture(pris('x:3-134802-A', 0, 5, .95, False), d, 1.6, .99, 1.01, 23), 3000)), .09)] + chants(d, 24, 7, OISEAUX, (.12, .3)))
@son(D, 1, True, .85)
def bataille(i):
    d = 20; r = np.random.default_rng(31); l = [(q, loin(pris('m:356ec8d3', 0, 1.6, .7), 420, 2.4, 1.2), a) for q, a in ((1.2, .8), (5.9, .5), (6.6, .7), (12.4, .9), (17.1, .55))] + [(8.6, loin(voix_assaillant(0), 600), .3), (15., loin(ennemi_cri_3(0), 600), .3)] + [(9.8 + k * .85, loin(pas_titan(k % 4), 300, 1.4, .7), .45) for k in range(5)]
    return pose_boucle(d, l + [(2.4 + k * 1.1, loin(cloche(1)[:int(1.6 * SR)], 1500, 2.4, 1.), .1) for k in range(5)] + [(r.uniform(0, d), loin(pris(num(k, ('d:human_03', 'd:human_07', 'd:human_01'))), 1100), .1) for k in range(6)])
@son(D, 2)
def cloche(i): return piece(num(i, (lambda: pris('x:5-219044-A', 1.55, 5., .72), lambda: pris('x:2-56926-A', 1.08, 3.1, .62)))(), 2.2, 3000, .25)
@son(D)
def cloche_alerte(i): return mele(*[(k * .42, pris('x:2-56926-A', 1.08, 2.6, .92), .9 - .04 * (k % 2)) for k in range(7)])
@son(D, 2)
def oiseaux_envol(i):
    r = np.random.default_rng(50 + i); return mele(*[(r.uniform(0, .25) + k * r.uniform(.045, .075), filtre(pris(f'k:cloth{1 + k % 4}', v=r.uniform(2., 3.)), 500), max(.05, .8 - k * .028)) for k in range(26)], (.05, filtre(pris('x:4-223127-A', 1.6, 2.4, 1.1), 1800), .5), (.5, filtre(pris('x:3-181132-A', .8, 1.4, 1.2), 1800), .3))
@son(D, 2)
def corbeau(i): return piece(filtre(num(i, (lambda: pris('x:1-75162-A', 0, .85), lambda: pris('x:4-188287-A', 0, 1.3)))(), 400), 1., 4500, .22)
@son(D, 2)
def poule(i): return filtre(num(i, (lambda: pris('x:3-187549-B', 1.45, 2.15), lambda: pris('x:4-232495-A', .9, 1.9)))(), 300)
@son(D)
def coq(i): return piece(filtre(pris('x:3-154957-A'), 300), 1.4, 3500, .3)
@son(D, 2)
def cheval(i):   # hennissement : un cri qui tremble en descendant, puis un ébrouement
    d = 1.35; x = etire(pris('x:3-163727-A', .2, 1.7, 1.), 1.); f = 2.6 - 1.3 * np.linspace(0, 1, int(d * SR)) + .22 * np.sin(2 * np.pi * 11 * t(d)); p = np.cumsum(f * (1 + .08 * i)); q = np.interp(p % (len(x) - 2), np.arange(len(x)), x); q = forme(q * (.65 + .35 * np.sin(2 * np.pi * 11 * t(d))), (0, 0), (.06, 1), (.9, .7), (d, 0)); s = bruit(.5) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 27 * t(.5)))) * env(.5, .04, .16)
    return piece(mele((0, filtre(q, 500, 5000)), (1.35, filtre(s, 200, 2500), .25)), .5, 3500, .16)
@son(D)
def charrette(i): d = 3.2; r = np.random.default_rng(61); return forme(mele((0, filtre(np.tile(pris('l:rolling', v=.75), 4)[:int(d * SR)], 80, 1500), .6), *[(k * .27 + r.uniform(0, .03), pris(f'i:footstep_concrete_00{k % 5}', v=.7), .6) for k in range(11)], (.6, pris('k:creak1', v=.8), .35), (2., pris('k:creak3', v=.7), .35)), (0, 0), (.8, 1), (2.3, 1), (d, 0))
@son(D, 3)
def volet(i): return mele((0, pris(num(i, ('k:creak1', 'k:creak2', 'x:4-107120-A')), 0, 1.4, .85)), (.75, pris(f'w:wood_close_0{1 + i % 2}', v=.9), .5))
@son(D, 2)
def enseigne(i): return filtre(pris(num(i, ('x:1-51805-C', 'x:1-51805-F')), 0, 1.6, .95), 300)
@son(D, 3)
def cri_habitant(i): return piece(num(i, (lambda: etire(pris('d:human_02', v=.92), 1.1), lambda: etire(pris('d:die_01', v=.85), 1.3), lambda: etire(pris('d:human_05', v=1.0), 1.2)))(), .8, 4000, .2)
@son(D, 3)
def cri_habitante(i): return piece(num(i, (lambda: etire(pris('c:hurt_02', v=.95), 1.6), lambda: etire(pris('d:human_08', v=1.2), 1.2), lambda: etire(pris('d:human_04', v=1.25), 1.2)))(), .8, 5000, .2)
@son(D, 3)
def forge(i): return enclume(i, .95 + .05 * i)
@son(D, 2)
def canon(i): return piece(mele((0, pris('m:356ec8d3', 0, 1.8, .75 + .1 * i)), (0, sous(1., 90, 30, .001, .28), 1.)), 2.2, 900, .5)
@son(D, 2)
def plouf(i): return mele((0, pris(num(i, ('x:3-164592-A', 'x:3-164593-A')), v=.85)), (0, sous(.25, 140, 60, .001, .06), .4))
@son(D, 1, True, .7)
def feu(i): return norme(texture(pris('x:5-189212-A', 0, 5, 1., False), 5., .8, .98, 1.02, 71)) + .5 * norme(texture(pris('x:4-181563-A', 0, 5, 1., False), 5., .8, .98, 1.02, 72))

# ================================================================ L'INTERFACE : métal, cuir et papier
@son(U, crete=.5)
def ui_survol(i): return coupe(filtre(pris('k:handleSmallLeather2', v=1.7), 500), .09, .06)
@son(U, 2, crete=.75)
def ui_clic(i): return mele((0, verrou(1.35 + .1 * i), .9), (0, pris('k:handleSmallLeather', v=1.4), .4), (.0, sous(.07, 260, 130, .001, .018), .5))
@son(U, crete=.7)
def ui_onglet(i): return mele((0, pris('k:bookFlip3', v=1.1)), (.05, pris('k:beltHandle1', v=1.4), .35))
@son(U, crete=.65)
def ui_ouvre(i): return mele((0, pris('k:bookOpen', v=.95)), (.02, pris('k:cloth2', v=1.2), .5), (.08, verrou(1.1), .3))
@son(U, crete=.6)
def ui_ferme(i): return mele((0, pris('k:bookClose', v=1.05)), (.01, pris('k:handleSmallLeather'), .4))
@son(U, crete=.6)
def ui_refus(i): return mele((0, pris('i:impactWood_light_002', v=.75)), (.09, pris('i:impactWood_light_003', v=.65), .8))
@son(U, crete=.4)
def ui_compte(i): return coupe(verrou(2.1), .05, .03)
@son(U, 2, crete=.7)
def ui_carte(i): return mele((0, pris(num(i, ('k:bookFlip2', 'k:bookFlip3')), v=1.15)), (.03, pris('o:Gentle Swish', v=1.5), .3))
@son(U, crete=.8)
def ui_retourne(i): return mele((0, pris('k:dropLeather', v=1.1)), (.03, pris('k:bookPlace1', v=1.1), .7), (.06, tinte(1, 1.3), .12))
@son(U, crete=.8)
def ui_achat(i): return mele((0, pris('k:handleCoins2')), (.1, pris('k:handleCoins', v=1.1), .6), (.32, pris('k:bookPlace2', v=.9), .7))
@son(U, crete=.8)
def ui_equiper(i): return mele((0, pris('k:clothBelt', v=1.2), .8), (.22, verrou(1.), .9), (.24, tinte(0, 1.2), .22))
@son(U, crete=.8)
def ui_recompense(i): return piece(mele((0, sous(.3, 200, 80, .001, .07), .7), (0, pris('k:handleCoins2', v=1.1), .35), *[(k * .05, tinte(2, v, 600), .5) for k, v in enumerate((.75, 1.0, 1.26))]), .9, 6500, .25)
@son(U, crete=.8)
def ui_etoile(i): return piece(mele((0, pris('i:impactBell_heavy_001', v=1.4), .8), (0, tinte(1, 1.5), .5), (0, sous(.18, 240, 90, .001, .045), .6)), 1., 7000, .28)
@son(U, crete=.85)
def ui_niveau(i): return piece(mele((0, pris('s:gong_02', v=.8), .6), (0, sous(.6, 110, 45, .001, .16), .8), (.03, pris('i:impactBell_heavy_000', v=1.), .5), (.12, tinte(2, 1.), .4), (.22, tinte(2, 1.26), .4), (.32, tinte(2, 1.5), .5)), 1.4, 6500, .3)
@son(U, crete=.7)
def ui_message(i): return mele((0, pris('k:bookPlace3', v=1.2)), (.05, pris('k:bookFlip3', v=1.3), .5))
@son(U, crete=.85)
def ui_double(i): return piece(mele((0, sous(.35, 150, 50, .001, .09), 1.), (0, enclume(2, .9)[:int(.8 * SR)], .6), (.09, tinte(2, 1.2), .4)), .8, 6000, .22)
@son(U, 1, crete=.8)
def ui_annonce(i): return piece(mele((0, pris('s:gong_01', v=.75), .8), (0, sous(.7, 90, 40, .002, .2), .7)), 1.4, 4500, .25)
