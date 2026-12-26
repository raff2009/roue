"""Les grosses icônes en relief des menus et de l'affichage en jeu, modélisées puis dessinées avec un contour noir.
   python3 icones.py <dossier de travail> [noms…]   : dessine (512 px, fond transparent)
   L'assemblage dans deux planches se fait avec planches.py."""
import sys, math, os
import bpy
from mathutils import Vector, Matrix
pi = math.pi
def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c] + [1]
MATS, OBJ = {}, []
def mat(h, g=.32, m=0., e=0.):
    k = (h, g, m, e)
    if k not in MATS:
        x = bpy.data.materials.new('m'); x.use_nodes = True; b = x.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = lin(h); b.inputs['Roughness'].default_value = g; b.inputs['Metallic'].default_value = m
        if e: b.inputs['Emission Color'].default_value = lin(h); b.inputs['Emission Strength'].default_value = e
        MATS[k] = x
    return MATS[k]
def fini(o, c, r=(0, 0, 0), bev=0, lisse=True, **k):
    bpy.context.view_layer.update()
    if any(r): o.rotation_euler = r
    if bev:
        q = o.modifiers.new('b', 'BEVEL'); q.width = bev; q.segments = 4; q.limit_method = 'ANGLE'; q.angle_limit = .6
    o.data.materials.append(mat(c, **k))
    if lisse and o.type == 'MESH':
        for p in o.data.polygons: p.use_smooth = True
        w = o.modifiers.new('n', 'WEIGHTED_NORMAL')
    OBJ.append(o); return o
def boite(x, y, z, sx, sy, sz, c, bev=.06, r=(0, 0, 0), **k):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z)); o = bpy.context.object; o.scale = (sx, sy, sz); bpy.ops.object.transform_apply(location=False, rotation=False)
    return fini(o, c, r, min(bev, .49 * min(sx, sy, sz)), **k)
AXES = {'z': (0, 0, 0), 'x': (0, pi / 2, 0), 'y': (pi / 2, 0, 0)}
def cyl(x, y, z, r, h, c, axe='z', bev=.04, n=56, r2=None, **k):
    a = AXES[axe] if isinstance(axe, str) else axe
    bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r, radius2=r if r2 is None else r2, depth=h, location=(x, y, z)); return fini(bpy.context.object, c, a, bev, **k)
def boule(x, y, z, r, c, e=(1, 1, 1), rot=(0, 0, 0), **k):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=28, radius=r, location=(x, y, z)); o = bpy.context.object; o.scale = e; return fini(o, c, rot, **k)
def tore(x, y, z, R, r, c, axe='z', e=(1, 1, 1), **k):
    a = AXES[axe] if isinstance(axe, str) else axe
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=64, minor_segments=20, location=(x, y, z)); o = bpy.context.object; o.scale = e; return fini(o, c, a, **k)
def forme(pts, ep, c, bev=.05, z=0, pos=(0, 0), rot=(0, 0, 0), e=1, trous=(), rond=False, **k):
    """Une plaque découpée : liste de points, épaisseur, bords arrondis."""
    q = bpy.data.curves.new('f', 'CURVE'); q.dimensions = '2D'; q.fill_mode = 'BOTH'; q.extrude = max(.001, ep / 2 - bev); q.bevel_depth = bev; q.bevel_resolution = 3
    for L in [pts, *trous]:
        s = q.splines.new('BEZIER' if rond else 'POLY')
        if rond:
            s.bezier_points.add(len(L) - 1)
            for p, u in zip(s.bezier_points, L): p.co = (u[0] * e, u[1] * e, 0); p.handle_left_type = p.handle_right_type = 'AUTO'
        else:
            s.points.add(len(L) - 1)
            for p, u in zip(s.points, L): p.co = (u[0] * e, u[1] * e, 0, 1)
        s.use_cyclic_u = True
    o = bpy.data.objects.new('f', q); o.location = (pos[0], pos[1], z); bpy.context.collection.objects.link(o)
    return fini(o, c, rot, lisse=False, **k)
def tube(pts, r, c, ferme=False, **k):
    q = bpy.data.curves.new('t', 'CURVE'); q.dimensions = '3D'; q.bevel_depth = r; q.bevel_resolution = 5; q.use_fill_caps = True
    s = q.splines.new('BEZIER'); s.bezier_points.add(len(pts) - 1); s.use_cyclic_u = ferme
    for p, u in zip(s.bezier_points, pts): p.co = u; p.handle_left_type = p.handle_right_type = 'AUTO'
    o = bpy.data.objects.new('t', q); bpy.context.collection.objects.link(o); return fini(o, c, lisse=False, **k)
def bouger(l, dx=0, dy=0, dz=0, rz=0, e=1, rx=0, ry=0):
    bpy.context.view_layer.update(); m = Matrix.Translation((dx, dy, dz)) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(ry, 4, 'Y') @ Matrix.Rotation(rx, 4, 'X') @ Matrix.Scale(e, 4)
    for o in l: o.matrix_world = m @ o.matrix_world
    return l
class Groupe:
    def __enter__(s): s.n = len(OBJ); return s
    def __exit__(s, *a): s.l = OBJ[s.n:]
def etoile(n, R, r, d=pi / 2): return [((R if i % 2 == 0 else r) * math.cos(d + i * pi / n), (R if i % 2 == 0 else r) * math.sin(d + i * pi / n)) for i in range(2 * n)]
def poly(n, R, d=pi / 2, ex=1, ey=1): return [(R * ex * math.cos(d + i * 2 * pi / n), R * ey * math.sin(d + i * 2 * pi / n)) for i in range(n)]
def arrondi(w, h, r, n=8):
    L = []
    for cx, cy, a in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, pi / 2), (-w / 2 + r, -h / 2 + r, pi), (w / 2 - r, -h / 2 + r, 1.5 * pi)):
        L += [(cx + r * math.cos(a + i / n * pi / 2), cy + r * math.sin(a + i / n * pi / 2)) for i in range(n + 1)]
    return L
OR, OR2, OR3 = 'FFC21A', 'FF9A0D', 'FFE46B'
BLANC, NOIR, ACIER, ACIER2, FER = 'FFFFFF', '1B1726', 'DCE6F2', '9DB0C8', '4A5168'
ROUGE, VERT, BLEU, VIOLET, CYAN, ROSE = 'FF3347', '35D94A', '2E8BFF', '9A3DFF', '22D9FF', 'FF4FA0'
BOIS, BOIS2, PEAU, CUIR = 'B8672E', '7E3F1B', 'F6C08C', 'A6562A'
def gemme(x, y, r, h, c1, c2, c3, z=0, rz=0, e=1, bas=.55):
    """Un cristal taillé : six faces, pointe en haut et en bas, chaque face de sa couleur."""
    pr, n = [], 6
    H = [(-h * bas, 0), (-h * .28, r), (h * .38, r), (h * .62, 0)]
    me = bpy.data.meshes.new('g'); vs = [(0, H[0][0], 0)]
    for yy, q in H[1:3]: vs += [(q * math.cos(i / n * 2 * pi + .26), yy, q * math.sin(i / n * 2 * pi + .26)) for i in range(n)]
    vs.append((0, H[3][0], 0)); f = []
    for i in range(n):
        j = (i + 1) % n; f += [(0, 1 + i, 1 + j), (1 + i, 7 + i, 7 + j, 1 + j), (7 + i, 13, 7 + j)]
    me.from_pydata(vs, [], f); me.update(); o = bpy.data.objects.new('g', me); bpy.context.collection.objects.link(o)
    for c in (c1, c2, c3): me.materials.append(mat(c, .12, e=.35))
    for k, p in enumerate(me.polygons): p.material_index = (0, 1, 2, 1, 0, 2)[(k // 3) % 6] if k % 3 != 2 else (2, 0, 2, 0, 1, 0)[(k // 3) % 6]
    o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Scale(e, 4); OBJ.append(o); o['faces'] = 1; return o
def cristal1(x=0, y=0, e=1, rz=0, z=0): return gemme(x, y, .52, 1.75, '7DF0FF', '19C2F5', 'D9FCFF', z, rz, e)
def une_piece(x=0, y=0, z=0, e=1, r=(0, 0, 0)):
    with Groupe() as g:
        cyl(0, 0, 0, .92, .26, OR2, bev=.06); cyl(0, 0, .04, .8, .27, OR, bev=.03); tore(0, 0, .15, .74, .07, OR3)
        forme([(-.42, .42), (-.17, .42), (0, -.08), (.17, .42), (.42, .42), (.12, -.46), (-.12, -.46)], .16, OR3, .03, z=.2)
    bpy.context.view_layer.update(); m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(r[2], 4, 'Z') @ Matrix.Rotation(r[0], 4, 'X') @ Matrix.Rotation(r[1], 4, 'Y') @ Matrix.Scale(e, 4)
    for o in g.l: o.matrix_world = m @ o.matrix_world
def lame(c=ACIER, poignee='2C2438', garde=OR):
    """Une lame de soldat : longue, coupée en biais, avec ses segments."""
    with Groupe() as g:
        forme([(-.15, -.28), (.15, -.28), (.15, 1.0), (-.15, 1.32)], .12, c, .025)
        for i in range(4): boite(0, .02 + i * .26, .065, .3, .035, .02, ACIER2, .005, r=(0, 0, .5))
        boite(0, -.36, 0, .46, .15, .26, garde, .05); boite(0, -.7, 0, .23, .58, .22, poignee, .07)
        for i in range(3): boite(0, -.56 - i * .15, 0, .26, .05, .25, FER, .02)
        boite(0, -1.02, 0, .3, .12, .28, garde, .05)
    return g.l
def personne(x, y, e, c, peau=PEAU, z=0):
    with Groupe() as g:
        boule(0, .38, 0, .36, peau); forme([(-.62, -.72), (-.58, -.3), (-.34, -.06), (0, 0), (.34, -.06), (.58, -.3), (.62, -.72)], .5, c, .12)
        boule(0, .5, -.14, .4, '5A2E18', e=(1, .84, .95))
        for q in (-.13, .13): boule(q, .38, .34, .055, NOIR, e=(1, 1.5, .5))
    bouger(g.l, x, y, z, 0, e)
def coffre(corps, corps2, bord, pierre, brille):
    boite(0, -.42, 0, 1.9, .85, 1.25, corps, .07); cyl(0, .0, 0, .62, 1.86, corps2, 'x', .05); boite(0, -.02, 0, 1.94, .12, 1.3, brille, .02, e=1.2)
    for x in (-.78, .78): boite(x, -.42, 0, .24, .92, 1.33, bord, .05); cyl(x, 0, 0, .68, .2, bord, 'x', .04)
    boite(0, -.84, 0, 1.98, .14, 1.33, bord, .05); boite(0, -.12, .64, 1.96, .12, .1, bord, .03); boite(0, .1, .64, 1.96, .1, .1, bord, .03)
    forme(arrondi(.46, .56, .14), .2, OR3, .05, z=.72, pos=(0, -.06)); boule(0, -.02, .84, .15, pierre, e=(1, 1, .6), g=.1)
def flacon(liq, liq2, bouchon=BOIS):
    boule(0, -.3, 0, .74, liq, g=.12)
    cyl(0, .5, 0, .27, .5, 'E8F7FF', 'y', .03, g=.1); tore(0, .74, 0, .29, .08, 'E8F7FF', 'y'); cyl(0, .96, 0, .23, .34, bouchon, 'y', .05)
    boule(.28, -.42, .56, .13, liq2, e=(1, 1, .5)); boule(.05, -.62, .55, .09, liq2, e=(1, 1, .5)); boule(-.28, .02, .5, .17, BLANC, e=(1.5, .75, .35), rot=(0, 0, .75))
ICONES = {}
def icone(f): ICONES[f.__name__] = f; return f

@icone
def piece(): une_piece()
@icone
def cristal(): cristal1(0, -.05)
@icone
def pieces(): une_piece(-.42, -.32, -.2, .72, (-1.15, 0, .1)); une_piece(-.4, -.08, -.2, .72, (-1.15, 0, -.1)); une_piece(.5, -.38, .1, .72, (-1.15, 0, 0)); une_piece(.1, .28, .5, .74, (0, .1, -.15))
@icone
def pieces_sac():
    boule(0, -.3, 0, .8, CUIR, e=(1.05, .95, .9)); cyl(0, .42, 0, .36, .4, CUIR, 'y', .05, r2=.5); tore(0, .34, 0, .4, .09, OR, 'y'); une_piece(0, -.3, .72, .5)
    une_piece(.72, -.8, .5, .38, (-.9, 0, 0)); une_piece(-.7, -.84, .5, .34, (-.9, 0, .3)); une_piece(0, .72, 0, .36, (-.3, .3, .2)); une_piece(.25, .66, -.1, .34, (-.3, -.3, -.4))
@icone
def pieces_coffre():
    coffre(BOIS, BOIS2, OR2, ROUGE, OR3)
    for x, y, a in ((-.6, .82, .3), (-.1, .98, -.2), (.45, .85, .4), (.15, .74, .1), (-.35, .7, -.4)): une_piece(x, y, .2, .36, (-.2, a, a))
@icone
def cristaux(): cristal1(-.42, -.14, .72, .42, -.2); cristal1(.42, -.18, .68, -.42, -.2); cristal1(0, .06, .92, 0, .2)
@icone
def cristaux_grappe():
    for x, y, e, a, z in ((-.66, -.28, .56, .75, -.3), (.66, -.28, .56, -.75, -.3), (-.34, .02, .78, .32, -.1), (.36, .0, .78, -.32, -.1), (0, .12, 1, 0, .2), (.2, -.5, .4, -.3, .6), (-.26, -.52, .42, .3, .6)): cristal1(x, y, e, a, z)
@icone
def cristaux_coffre():
    coffre('6A3BD6', '4E24AE', OR, CYAN, CYAN)
    for x, y, e, a in ((-.55, .85, .42, .4), (0, 1.0, .5, 0), (.5, .86, .42, -.4)): cristal1(x, y, e, a, .1)
@icone
def xp():
    forme(etoile(5, 1.02, .5), .42, '1FC95B', .13); forme(etoile(5, .74, .36), .3, '7CFF8F', .08, z=.12)
@icone
def etoile_or():
    forme(etoile(5, 1.02, .5), .42, OR2, .13); forme(etoile(5, .74, .36), .3, OR3, .08, z=.12)
@icone
def boutique():
    boite(0, -.42, -.1, 1.6, .95, .9, '3B7BFF', .06); boite(0, -.3, .38, 1.1, .5, .1, 'BFEFFF', .03); boite(0, -.86, .1, 1.8, .16, 1.15, BOIS, .05); boite(0, -.58, .42, 1.3, .12, .3, BOIS, .04)
    for i in range(6):
        c = ROUGE if i % 2 == 0 else BLANC; x = -.83 + i * .332
        boite(x, .42, .3, .332, .1, 1.05, c, .02, r=(.62, 0, 0)); cyl(x, .12, .72, .166, .12, c, 'z', .03)
    boite(0, .72, -.12, 2.0, .16, .25, OR, .06)
@icone
def inventaire():
    boite(0, -.2, 0, 1.35, 1.35, .75, 'FF8A1F', .28); boite(0, -.42, .42, 1.0, .62, .3, 'FFA53D', .14); boite(0, .28, .18, 1.4, .5, .72, 'E8641A', .2); boite(0, -.2, .6, .34, .14, .08, OR3, .03)
    for x in (-.34, .34): boite(x, .12, .52, .17, .5, .1, BOIS2, .04); boite(x, .0, .58, .24, .16, .08, OR3, .03)
    tube([(-.26, .5, 0), (-.24, .82, 0), (0, .93, 0), (.24, .82, 0), (.26, .5, 0)], .085, BOIS2)
    for x in (-.78, .78): boite(x, -.38, .05, .28, .6, .5, 'E8641A', .12)
@icone
def quetes():
    boite(0, -.02, 0, 1.3, 1.5, .1, 'FFEFC2', .03)
    for y in (.76, -.8): cyl(0, y, .04, .17, 1.62, 'FFDF9A', 'x', .04); cyl(-.86, y, .04, .11, .14, OR2, 'x', .03); cyl(.86, y, .04, .11, .14, OR2, 'x', .03)
    for i, y in enumerate((.4, .02, -.36)):
        boite(.2, y, .08, .66, .11, .05, 'B07A3E', .02); boite(-.38, y, .08, .25, .25, .07, BLANC, .03)
        if i < 2: tube([(-.48, y + .01, .15), (-.4, y - .08, .15), (-.24, y + .15, .15)], .045, VERT)
@icone
def passe():
    with Groupe() as g:
        forme([(-1, .6), (-.32, .6), (-.24, .48), (-.16, .6), (1, .6), (1, .16), (.86, 0), (1, -.16), (1, -.6), (-.16, -.6), (-.24, -.48), (-.32, -.6), (-1, -.6), (-1, -.16), (-.86, 0), (-1, .16)], .2, 'FF3D8B', .05)
        forme(arrondi(1.0, .9, .1), .12, 'FF7CB4', .03, z=.08, pos=(.36, 0)); forme(etoile(5, .4, .19), .16, OR3, .05, z=.18, pos=(.36, 0))
        for y in (-.3, -.1, .1, .3): boite(-.24, y, .11, .05, .1, .03, BLANC, .01)
        boite(-.58, 0, .11, .26, .7, .03, 'FFC2DC', .01)
    bouger(g.l, rz=.32)
def ecu(e=1, d=0): return [(-.8 * e, .72 * e), (-.4 * e, .78 * e), (0, .92 * e), (.4 * e, .78 * e), (.8 * e, .72 * e), (.78 * e, .05 * e), (.55 * e, -.5 * e), (0, -.98 * e), (-.55 * e, -.5 * e), (-.78 * e, .05 * e)]
@icone
def famille():
    forme(ecu(1), .34, OR, .09); forme(ecu(.8), .3, 'D91E3C', .05, z=.08)
    forme([(0, .74), (.6, .56), (.58, .04), (.42, -.4), (0, -.74)], .3, 'FF4A5E', .04, z=.1)
    forme([(-.42, -.2), (-.46, .3), (-.2, .08), (0, .42), (.2, .08), (.46, .3), (.42, -.2)], .2, OR3, .05, z=.28)
    boite(0, -.32, .28, .84, .13, .2, OR3, .04)
@icone
def code():
    forme(arrondi(1.5, 1.9, .26), .4, '5B2BD9', .1); forme(arrondi(1.16, .4, .1), .16, '1A1040', .03, z=.18, pos=(0, .58))
    for i, x in enumerate((-.36, -.12, .12, .36)): boule(x, .58, .28, .08, OR3, e=(1, 1, .5))
    for i in range(9):
        c = (ROUGE, OR, VERT, BLEU, BLANC, ROSE, CYAN, OR2, VERT)[i]
        boite(-.38 + (i % 3) * .38, .13 - (i // 3) * .37, .24, .29, .28, .2, c, .07)
@icone
def reglages():
    n = 8; L = []
    for i in range(n):
        for d, r in ((-.27, .74), (-.17, 1.0), (.17, 1.0), (.27, .74)): a = i / n * 2 * pi + d; L.append((r * math.cos(a), r * math.sin(a)))
    forme(L, .42, 'B9C6DA', .08, trous=[poly(40, .36)]); tore(0, 0, .16, .52, .1, 'EDF4FF'); tore(0, 0, .02, .4, .12, '6D7C98')
def croiser(c=ACIER):
    bouger(lame(c), rz=.72, dz=-.12, dy=-.12); bouger(lame(c), rz=-.72, dz=.12, dy=-.12)
@icone
def jouer(): croiser()
@icone
def lames(): bouger(lame(), rz=.35, dx=-.28, dz=-.1, dy=-.16); bouger(lame(), rz=-.35, dx=.28, dz=.1, dy=-.16)
@icone
def lame_seule(): bouger(lame(), rz=-.72, dx=-.12, dy=-.12)
@icone
def missions():
    for i, (x, c) in enumerate(((-.62, '8BE36B'), (0, 'A9F07F'), (.62, '8BE36B'))): boite(x, -.2, 0, .64, 1.35, .1, c, .02, r=(0, .3 if i % 2 == 0 else -.3, 0))
    tube([(-.75, -.6, .2), (-.35, -.3, .2), (0, -.55, .2), (.35, -.45, .2)], .055, BLANC); forme(poly(4, .2, 0), .1, ROUGE, .02, z=.2, pos=(-.75, -.62))
    boule(.35, .5, .3, .42, ROUGE); forme([(-.37, .3), (.37, .3), (0, -.62)], .4, ROUGE, .1, z=.3, pos=(.35, .12)); boule(.35, .5, .58, .17, BLANC, e=(1, 1, .6))
@icone
def raids():
    boule(0, .16, 0, .82, 'F4ECDC', e=(1, .95, .9)); boite(0, -.52, .1, .92, .5, .85, 'F4ECDC', .16)
    for x in (-.34, .34): boule(x, .06, .62, .25, NOIR, e=(1, 1.05, .6)); boule(x, .04, .78, .1, ROUGE, e=(1, 1, .5))
    forme([(-.1, -.12), (.1, -.12), (0, .12)], .2, NOIR, .02, z=.74, pos=(0, -.24))
    for i in range(5): boite(-.32 + i * .16, -.55, .5, .12, .34, .14, BLANC, .03)
    for s in (-1, 1): tube([(s * .6, .62, 0), (s * .98, .8, 0), (s * 1.02, 1.22, .1)], .17, ROUGE); boule(s * 1.02, 1.24, .1, .13, 'FF8A5C')
@icone
def rejoindre(): personne(-.42, .12, .82, BLEU, z=-.4); personne(.42, .12, .82, OR2, z=-.4); personne(0, -.12, 1.05, VERT, z=.3)
@icone
def amis():
    personne(-.12, .08, 1.15, BLEU); forme([(-.14, .42), (.14, .42), (.14, .14), (.42, .14), (.42, -.14), (.14, -.14), (.14, -.42), (-.14, -.42), (-.14, -.14), (-.42, -.14), (-.42, .14), (-.14, .14)], .3, VERT, .07, z=.6, pos=(.62, -.55), e=.95)
@icone
def coffre1(): coffre(BOIS, 'C9783A', ACIER2, BLEU, OR3)
@icone
def coffre2():
    coffre('6A22C9', '8A3BF0', OR, ROSE, 'FFD1F4'); forme([(-.42, 0), (-.48, .42), (-.22, .2), (0, .56), (.22, .2), (.48, .42), (.42, 0)], .2, OR3, .05, z=.1, pos=(0, .66))
@icone
def potion_xp(): flacon('1FA8FF', '9BE2FF')
@icone
def potion_or(): flacon('FFB414', 'FFE88A')
@icone
def equipement():
    cyl(-.2, .1, 0, .72, .5, FER, bev=.08); cyl(-.2, .1, .2, .54, .3, ACIER, bev=.05); cyl(-.2, .1, .34, .2, .16, OR, bev=.04)
    for i in range(6): a = i / 6 * 2 * pi; cyl(-.2 + .38 * math.cos(a), .1 + .38 * math.sin(a), .34, .07, .08, NOIR, bev=.01)
    boite(.62, -.46, 0, .5, .95, .5, ACIER2, .12); boite(.62, .1, 0, .3, .26, .3, OR, .06); tube([(.1, .75, 0), (.6, .95, 0), (1.0, .7, 0)], .06, NOIR); forme([(-.1, -.14), (.1, -.14), (.16, .08), (0, .26), (-.16, .08)], .16, ROUGE, .03, pos=(1.0, .62), rot=(0, 0, -.9))
    boite(-.2, -.75, 0, 1.0, .22, .3, CUIR, .06)
@icone
def sac():
    boite(0, -.15, 0, 1.3, 1.5, .7, '19A974', .3); boite(0, .3, .2, 1.36, .62, .7, '0E7F56', .22); boite(0, -.45, .42, .95, .6, .28, '2CD39A', .13); boite(0, .0, .6, .3, .24, .1, OR3, .04)
    cyl(0, .78, -.1, .2, 1.25, 'F2D3A0', 'x', .06); tore(-.4, .78, -.1, .2, .045, CUIR, 'x'); tore(.4, .78, -.1, .2, .045, CUIR, 'x')
@icone
def skin_titan():
    c, d = '7A8AAE', '5B6A8E'
    forme([(-1.0, -1.0), (-.98, -.5), (-.55, -.2), (-.28, -.1), (.28, -.1), (.55, -.2), (.98, -.5), (1.0, -1.0)], .8, c, .18); cyl(0, -.12, 0, .3, .4, d, 'y', .04); boule(0, .38, .05, .5, c, e=(.92, 1.12, 1)); boite(0, .08, .22, .62, .4, .5, c, .16)
    for x in (-.19, .19): boule(x, .42, .52, .1, 'FFF27A', e=(1.3, .7, .5))
    for i in range(7): a = -1.2 + i * .4; forme([(-.14, 0), (.14, 0), (0, .42)], .3, NOIR, .06, pos=(.42 * math.sin(a), .5 + .42 * math.cos(a)), rot=(0, 0, -a))
@icone
def gaz():
    cyl(0, -.24, 0, .52, 1.3, '8A2BFF', 'y', .16); cyl(0, -.24, 0, .54, .16, 'D9B8FF', 'y', .03); cyl(0, -.72, 0, .54, .12, '5A12B8', 'y', .03); cyl(0, .52, 0, .22, .26, ACIER2, 'y', .04); cyl(0, .72, 0, .34, .16, OR, 'y', .05)
    tube([(.1, .72, 0), (.55, .9, 0), (.72, .6, 0)], .09, FER); boule(-.24, .06, .44, .1, BLANC, e=(1, 2, .4))
@icone
def reservoir():
    for x in (-.38, .38): cyl(x, -.15, 0, .36, 1.4, ACIER, 'y', .14); cyl(x, -.15, 0, .38, .14, OR, 'y', .03); cyl(x, .68, 0, .15, .26, FER, 'y', .03)
    boite(0, -.15, .1, .5, .3, .3, CUIR, .06); boite(0, .84, 0, 1.0, .14, .22, OR, .05)
@icone
def bobine():
    cyl(0, 0, -.34, .9, .16, OR2, bev=.05); cyl(0, 0, .34, .9, .16, OR, bev=.05); cyl(0, 0, 0, .6, .6, ACIER2, bev=.02)
    for i in range(5): tore(0, 0, -.22 + i * .11, .62, .06, ACIER)
    cyl(0, 0, .44, .26, .1, FER, bev=.03); tube([(.62, 0, 0), (1.0, -.5, 0), (.8, -1.05, 0)], .06, ACIER)
@icone
def lances():
    with Groupe() as g:
        cyl(0, -.35, 0, .1, 1.5, BOIS2, 'y', .02); cyl(0, .38, 0, .24, .62, ROUGE, 'y', .05); cyl(0, .38, 0, .26, .12, OR, 'y', .03); cyl(0, .92, 0, .2, .55, ACIER, (-pi / 2, 0, 0), .01, r2=.0); cyl(0, .08, 0, .26, .1, FER, 'y', .02)
        for x in (-.2, .2): boite(x, -.98, 0, .22, .36, .06, OR, .02, r=(0, 0, x * 2))
    bouger(g.l, rz=-.75, e=1.05)
@icone
def coeur():
    L = [(16 * math.sin(t) ** 3 / 17, (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17 + .1) for t in [i / 60 * 2 * pi for i in range(60)]]
    forme([(x * .9, y * .9) for x, y in L if abs(x) > .06], .6, 'FF2E4D', .1); boule(-.42, .42, .3, .15, 'FFC2CC', e=(1.3, .8, .4), rot=(0, 0, .6))
@icone
def cadenas():
    tore(0, .28, 0, .46, .14, 'C9D5E8', e=(1, 1.25, 1)); boite(0, -.36, .02, 1.4, 1.1, .6, OR, .2); boule(0, -.24, .32, .16, NOIR, e=(1, 1, .4)); forme([(-.09, .2), (.09, .2), (.14, -.24), (-.14, -.24)], .1, NOIR, .02, z=.33, pos=(0, -.42))
@icone
def valide(): forme([(-.95, .02), (-.62, .34), (-.25, -.06), (.62, .82), (.95, .48), (-.25, -.74)], .4, '3BEB52', .1)
@icone
def croix(): forme([(-.36, 0), (-.9, .54), (-.54, .9), (0, .36), (.54, .9), (.9, .54), (.36, 0), (.9, -.54), (.54, -.9), (0, -.36), (-.54, -.9), (-.9, -.54)], .4, BLANC, .1)
@icone
def eclair(): forme([(.18, 1.02), (-.62, -.12), (-.08, -.12), (-.3, -1.02), (.66, .26), (.1, .26), (.5, 1.02)], .4, 'FFD21F', .08)
@icone
def temps():
    cyl(0, -.12, 0, .84, .36, ROUGE, bev=.1); cyl(0, -.12, .06, .66, .32, BLANC, bev=.03); cyl(0, .86, 0, .15, .22, ACIER2, 'y', .03); cyl(0, 1.0, 0, .22, .12, OR, 'y', .03); boite(.62, .62, 0, .2, .24, .2, OR, .05, r=(0, 0, -.8))
    for i in range(12): a = i / 6 * pi; boite(.54 * math.cos(a), -.12 + .54 * math.sin(a), .23, .1, .04, .03, NOIR, .01, r=(0, 0, a))
    boite(0, .08, .26, .08, .42, .05, NOIR, .02); boite(.13, -.06, .27, .32, .08, .05, ROUGE, .02, r=(0, 0, .5)); boule(0, -.12, .28, .09, NOIR)
@icone
def crane():
    boule(0, .16, 0, .84, BLANC, e=(1, .92, .9)); boite(0, -.55, .12, .86, .44, .8, BLANC, .14)
    for x in (-.34, .34): boule(x, .04, .62, .26, NOIR, e=(1, 1.05, .6))
    forme([(-.1, -.12), (.1, -.12), (0, .12)], .2, NOIR, .02, z=.74, pos=(0, -.26))
    for x in (-.2, 0, .2): boite(x, -.62, .5, .05, .3, .1, NOIR, .01)
@icone
def cible():
    for r, c, z in ((.95, ROUGE, 0), (.7, BLANC, .05), (.46, ROUGE, .1), (.2, OR3, .15)): cyl(0, 0, z, r, .26, c, bev=.04)
    with Groupe() as g: cyl(0, .55, 0, .06, 1.1, BOIS, 'y', .01); [boite(x, 1.0, 0, .2, .3, .04, BLEU, .01, r=(0, 0, x * 3)) for x in (-.11, .11)]
    bouger(g.l, .02, .02, .3, -.75)
@icone
def porte():
    boite(0, -.05, -.1, 1.9, 1.7, .5, 'C7BDAE', .06)
    for i in range(4): boite(-.78 + i * .52, .92, -.1, .32, .34, .52, 'DDD3C2', .05)
    L = [(-.55, -.9), (-.55, .1)] + [(-.55 * math.cos(a), .1 + .55 * math.sin(a)) for a in [i / 12 * pi for i in range(1, 12)]] + [(.55, .1), (.55, -.9)]
    forme([(x * 1.18, y * 1.1 if y > 0 else y) for x, y in L], .3, 'A79A88', .04, z=.08); forme(L, .3, BOIS, .03, z=.16); boite(0, -.12, .34, .05, 1.5, .04, BOIS2, .01)
    for y in (-.55, -.02): boite(0, y, .34, 1.06, .12, .06, FER, .02)
    for x in (-.14, .14): tore(x, -.28, .4, .09, .03, OR)
@icone
def cadeau():
    boite(0, -.35, 0, 1.45, 1.05, 1.3, ROSE, .08); boite(0, .24, 0, 1.65, .32, 1.5, 'FF7CB4', .08); boite(0, -.35, .02, .3, 1.07, 1.34, OR3, .03); boite(0, .25, .02, .32, .34, 1.54, OR3, .03)
    for s in (-1, 1): tore(s * .3, .62, .1, .26, .1, OR, e=(1.15, .8, 1), axe=(0, 0, s * .5))
    boule(0, .52, .12, .14, OR)
@icone
def couronne():
    forme([(-.85, -.5), (-.98, .5), (-.45, .06), (0, .78), (.45, .06), (.98, .5), (.85, -.5)], .42, OR, .09); boite(0, -.52, .02, 1.74, .3, .5, OR2, .08)
    for x, y, c in ((-.98, .56, ROUGE), (0, .86, CYAN), (.98, .56, ROUGE)): boule(x, y, 0, .16, c)
    for x, c in ((-.5, CYAN), (0, ROUGE), (.5, CYAN)): boule(x, -.52, .28, .13, c, e=(1, 1, .5))
@icone
def trophee():
    cyl(0, .38, 0, .4, .95, OR, (-pi / 2, 0, 0), .05, r2=.68); tore(0, .86, 0, .64, .09, OR3, 'y'); cyl(0, -.3, 0, .14, .5, OR2, 'y', .03); cyl(0, -.58, 0, .42, .18, OR, 'y', .04); boite(0, -.82, 0, 1.05, .32, .8, '3A2A5C', .07)
    for s in (-1, 1): tore(s * .72, .46, 0, .28, .09, OR2, e=(.85, 1.1, 1))
    forme(etoile(5, .3, .14), .14, BLANC, .03, z=.62, pos=(0, .42))
@icone
def alerte():
    forme([(0, 1.0), (1.02, -.78), (-1.02, -.78)], .4, 'FFC21A', .16); boite(0, .1, .22, .2, .72, .14, NOIR, .06); boule(0, -.5, .26, .13, NOIR, e=(1, 1, .6))
@icone
def info():
    cyl(0, 0, 0, .92, .4, BLEU, bev=.12); cyl(0, 0, .06, .74, .36, '6FB4FF', bev=.04); boite(0, -.2, .28, .24, .72, .14, BLANC, .06); boule(0, .42, .3, .16, BLANC, e=(1, 1, .6))
@icone
def musique():
    for x, y in ((-.48, -.62), (.52, -.44)): boule(x, y, 0, .34, 'FF4FA0', e=(1.1, .85, .8), rot=(0, 0, .35))
    boite(-.2, .1, 0, .16, 1.45, .2, 'FF4FA0', .05); boite(.8, .28, 0, .16, 1.45, .2, 'FF4FA0', .05); boite(.3, .86, 0, 1.18, .34, .24, 'FF7CB4', .06, r=(0, 0, .18))
@icone
def son():
    boite(-.62, 0, 0, .42, .64, .5, 'DDE6F5', .08); forme([(-.42, .3), (.12, .82), (.12, -.82), (-.42, -.3)], .55, BLANC, .1)
    for r in (.42, .74): tube([(.18 + r * math.cos(a), r * 1.05 * math.sin(a), 0) for a in (-.85, -.45, 0, .45, .85)], .085, OR)
@icone
def souris():
    boule(0, -.1, 0, .68, BLANC, e=(1, 1.35, .7)); boite(0, .38, .42, .07, .75, .1, NOIR, .02); boite(0, .42, .5, .18, .34, .14, ROUGE, .06); tube([(0, .82, 0), (.05, 1.02, 0), (.4, 1.1, 0)], .05, NOIR)
@icone
def plus():
    forme(arrondi(1.8, 1.8, .4), .4, '27C93F', .1); forme([(-.18, .62), (.18, .62), (.18, .18), (.62, .18), (.62, -.18), (.18, -.18), (.18, -.62), (-.18, -.62), (-.18, -.18), (-.62, -.18), (-.62, .18), (-.18, .18)], .22, BLANC, .06, z=.22)
@icone
def bouclier(): forme(ecu(1), .34, ACIER2, .09); forme(ecu(.8), .3, BLEU, .05, z=.08); forme(etoile(5, .42, .2), .2, OR3, .05, z=.26, pos=(0, .06))
@icone
def cadre(): # un tableau vide : « rien ici pour l'instant »
    boite(0, -.25, 0, 1.5, 1.0, 1.0, 'D9A15E', .05); forme([(-.8, 0), (.8, 0), (1.05, .42), (-.55, .42)], .08, 'F2C384', .02, z=.5, pos=(0, .22)); forme([(-.8, 0), (.8, 0), (.55, .42), (-1.05, .42)], .08, 'C48A45', .02, z=-.5, pos=(0, .22)); boite(0, -.25, .51, .3, 1.0, .04, 'F7E2B8', .01)
@icone
def horloge_sablier():
    for y in (.86, -.86): boite(0, y, 0, 1.3, .2, .9, OR, .07)
    cyl(0, .4, 0, .12, .76, 'CFF2FF', (-pi / 2, 0, 0), .01, r2=.5); cyl(0, -.4, 0, .5, .76, 'CFF2FF', (-pi / 2, 0, 0), .01, r2=.12)
    for x in (-.56, .56): cyl(x, 0, .1, .07, 1.6, BOIS, 'y', .01)
    cyl(0, -.6, .02, .46, .34, OR2, (-pi / 2, 0, 0), .01, r2=.3)
@icone
def livre():
    boite(0, 0, 0, 1.4, 1.8, .4, '2E62E8', .08); boite(.06, 0, 0, 1.34, 1.66, .3, 'FFF4D6', .02); boite(-.6, 0, 0, .2, 1.82, .44, '1D45B8', .06); forme(etoile(5, .36, .17), .12, OR3, .03, z=.24, pos=(.1, .1))

@icone
def fleche(): forme([(-.62, .86), (.86, 0), (-.62, -.86)], .44, '3BEB52', .16)
def serum(id):
    """Le vrai modèle du sérum, avec sa peinture (assets/integres/serum_<id>)."""
    import struct, base64, zstandard, numpy as np
    ici = os.path.dirname(os.path.abspath(__file__)) + '/../../assets/integres/serum_' + id
    lire = lambda f: zstandard.ZstdDecompressor().decompress(base64.b64decode(open(f).read()), max_output_size=1 << 27)
    b = lire(ici + '_forme.txt'); nv, nuv, nt, _ = struct.unpack_from('<4H', b, 0); o = 32
    P = np.frombuffer(b, '<u2', nv * 3, o).reshape(-1, 3) / 65535. - .5; o += nv * 6
    U = np.frombuffer(b, '<u2', nuv * 2, o).reshape(-1, 2) / 65535.; o += nuv * 4
    T = np.frombuffer(b, '<u2', nt * 3, o).reshape(-1, 3); o += nt * 6; Q = np.frombuffer(b, '<u2', nt * 3, o)
    t = np.frombuffer(b, '<f4', 6, 8)[:3]; t = np.abs(t) / np.abs(t).max(); P = P * t * 2
    b = lire(ici + '_image.txt'); w, h = struct.unpack_from('<2H', b, 0); k = 4 if w >> 15 else 3; w &= 32767; h = h or w
    pal = np.frombuffer(b, 'u1', 256 * k, 4).reshape(256, k); im = pal[np.frombuffer(b, 'u1', w * h, 4 + 256 * k)].reshape(h, w, k)[::-1, :, :3] / 255.
    img = bpy.data.images.new('s', w, h); img.pixels.foreach_set(np.concatenate([np.clip(im * 1.25, 0, 1), np.ones((h, w, 1))], -1).astype('f4').ravel())
    me = bpy.data.meshes.new('s'); me.from_pydata(P.tolist(), [], T.tolist()); u = me.uv_layers.new(); q = U[Q].copy(); q[:, 1] = 1 - q[:, 1]; u.data.foreach_set('uv', q.astype('f4').ravel())
    m = bpy.data.materials.new('s'); m.use_nodes = True; x = m.node_tree; e = x.nodes.new('ShaderNodeTexImage'); e.image = img; f = x.nodes['Principled BSDF']; x.links.new(e.outputs[0], f.inputs['Base Color']); x.links.new(e.outputs[0], f.inputs['Emission Color']); f.inputs['Emission Strength'].default_value = .45; f.inputs['Roughness'].default_value = .3
    me.materials.append(m); me.update(); o = bpy.data.objects.new('s', me); bpy.context.collection.objects.link(o); o.rotation_euler = (0, .42, -.35)
    for p in me.polygons: p.use_smooth = True
    OBJ.append(o)
for _id in ('assaillant', 'feminin', 'cuirasse', 'colossal', 'bestial', 'marteau'): ICONES['serum_' + _id] = (lambda i: lambda: serum(i))(_id)

def rendre(nom, sortie, fil=False):
    s = bpy.context.scene; s.render.filepath = f'{sortie}/{nom}{"_id" if fil else ""}.png'; bpy.ops.render.render(write_still=True)
def scene():
    bpy.ops.wm.read_factory_settings(use_empty=True); MATS.clear(); OBJ.clear(); s = bpy.context.scene
    s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.cycles.samples = 20; s.cycles.use_denoising = False; s.render.resolution_x = s.render.resolution_y = 384; s.render.film_transparent = True
    s.view_settings.view_transform = 'Standard'; s.view_settings.look = 'None'; s.render.threads_mode = 'FIXED'; s.render.threads = 1; s.cycles.max_bounces = 3
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .62
    for d, f in (((-.5, .9, 1.0), 2.1), ((1, .1, .5), .5)):
        l = bpy.data.lights.new('l', 'SUN'); l.energy = f; l.angle = .5; o = bpy.data.objects.new('l', l); o.rotation_euler = Vector(d).to_track_quat('Z', 'Y').to_euler(); s.collection.objects.link(o)
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; o = bpy.data.objects.new('c', c); o.location = (0, 0, 20); s.collection.objects.link(o); s.camera = o; return s, c, o
if __name__ == '__main__':
    d = sys.argv[1]; os.makedirs(d, exist_ok=True)
    for nom in sys.argv[2:] or ICONES:
        s, cam, oc = scene(); ICONES[nom](); bpy.context.view_layer.update()
        plat = nom in ('valide', 'croix', 'plus', 'info', 'xp', 'etoile_or', 'coeur', 'cible', 'piece')
        T = Matrix.Rotation(.18 if plat else .32, 4, 'X') @ Matrix.Rotation(-.22 if plat else -.42, 4, 'Y')
        for o in OBJ: o.matrix_world = T @ o.matrix_world
        bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); P = []
        for o in OBJ:
            e = o.evaluated_get(dg); m = e.to_mesh(); P += [e.matrix_world @ v.co for v in m.vertices]; e.to_mesh_clear()
        x0, x1, y0, y1 = min(p.x for p in P), max(p.x for p in P), min(p.y for p in P), max(p.y for p in P)
        oc.location = ((x0 + x1) / 2, (y0 + y1) / 2, 20); cam.ortho_scale = max(x1 - x0, y1 - y0) * 1.16
        rendre(nom, d)
        # Deuxième passage : une couleur unie par pièce, pour tracer les traits intérieurs.
        w = s.world.node_tree.nodes['Background'].inputs[1]; w.default_value = 0; s.cycles.samples = 1; s.render.filter_size = .01
        for i, o in enumerate(OBJ):
            n = max(1, len(o.data.materials))
            for j in range(n):
                k = i * 7 + (j if o.get('faces') else 0); x = bpy.data.materials.new('i'); x.use_nodes = True; t = x.node_tree; t.nodes.clear(); e = t.nodes.new('ShaderNodeEmission'); u = t.nodes.new('ShaderNodeOutputMaterial'); t.links.new(e.outputs[0], u.inputs[0])
                e.inputs[0].default_value = ((k * 37 % 97) / 97, (k * 61 % 89) / 89, (k * 23 % 83) / 83, 1); o.data.materials[j] = x
        rendre(nom, d, True)
