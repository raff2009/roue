"""The boutique at the centre of the map, modelled in Blender: a marble pavilion with a colonnade,
a golden ribbed dome, a hall with a raised dais and a blue orb, eight glass display cases with
the weapons, two crate altars and the hanging BOUTIQUE sign.

Positions are Roblox studs with the pavilion centre at (0, 0) and the entrance on +Z: the same
numbers as tools/map_boutique.py, so the gameplay slots line up with the model.
"""

import math
import os

import bpy
from mathutils import Matrix, Vector

import blender_kit as K
from blender_kit import Piece, R, mat, polar

FLOOR_Y = 2.0
STYLOBATE_R = 38.0
COLUMN_R = 33.0
CEILING_Y = 17.6
ENTABLATURE_TOP = 19.8
DOME_BASE = 22.6
DOME_R = 23.0
SHOWCASE_X = 21.0
ALTAR_Z = 18.0

# (weapon id, side, z, weapon file in roblox/assets/weapons, or None for the empty slot)
SHOWCASES = [
    ("sabre_dragon", "W", -18.0, "01_Katana_Dragon.obj"),
    ("sabre_glacier", "W", -6.0, "02_Katana_Glacier.obj"),
    ("knife_arcane", "W", 6.0, "03_Karambit_Arcane.obj"),
    ("pistol_glacier", "W", 18.0, "04_Pistolet_Glace.obj"),
    ("sniper_dragon", "E", -18.0, "07_Prop_Sniper_Dragon.obj"),
    ("mg_lava", "E", -6.0, "05_Prop_Lave.obj"),
    ("rifle_nature", "E", 6.0, "06_Prop_Nature.obj"),
    ("reserve_e", "E", 18.0, None),
]
ALTARS = [("crate_standard", -12.0), ("crate_prestige", 12.0)]


def crystal_prism(piece, x, z, base_y, height, radius=0.55):
    """A six-sided crystal with a pointed top, standing on base_y."""
    piece.lathe((x, base_y + height / 2, z),
                [(0.0, -height / 2), (radius, -height / 2), (radius, 0.0),
                 (radius * 0.5, height * 0.35), (0.0, height / 2)], segments=6)


def text_mesh(text, centre, size, material, col, facing_deg=0.0):
    """Extruded lettering standing upright. It faces the entrance (+Z) by default; facing_deg
    turns it around the vertical axis (180 gives the back of a sign)."""
    curve = bpy.data.curves.new(f"Texte_{text}", "FONT")
    curve.body = text
    curve.size = size
    curve.extrude = 0.06
    curve.align_x = "CENTER"
    curve.align_y = "CENTER"
    holder = bpy.data.objects.new(f"Texte_{text}_source", curve)
    col.objects.link(holder)
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(holder.evaluated_get(depsgraph), depsgraph=depsgraph)
    col.objects.unlink(holder)
    bpy.data.objects.remove(holder)
    bpy.data.curves.remove(curve)
    mesh.materials.append(material)
    out = bpy.data.objects.new(f"Texte_{text}", mesh)
    out.matrix_world = (Matrix.Translation(R(*centre))
                        @ Matrix.Rotation(math.radians(90), 4, "X")
                        @ Matrix.Rotation(-math.radians(facing_deg), 4, "Z"))
    col.objects.link(out)
    return out


def place_weapon(file_name, centre, weapons_dir, col):
    """Imports one of the weapon models and fits it inside a display case: the longest side
    becomes 3 studs and its centre goes to `centre`."""
    path = os.path.join(weapons_dir, file_name)
    if not os.path.exists(path):
        print("ARME MANQUANTE :", path)
        return
    before = set(bpy.data.objects)
    bpy.ops.wm.obj_import(filepath=path)
    new = [ob for ob in bpy.data.objects if ob not in before]
    corners = [ob.matrix_world @ Vector(c) for ob in new for c in ob.bound_box]
    if not corners:
        return
    lo = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
    hi = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
    scale = 3.0 / max(hi - lo)
    matrix = (Matrix.Translation(Vector(R(*centre)))
              @ Matrix.Diagonal(Vector((scale, scale, scale, 1.0)))
              @ Matrix.Translation(-(lo + hi) / 2))
    for ob in new:
        for owner in list(ob.users_collection):
            owner.objects.unlink(ob)
        col.objects.link(ob)
        ob.matrix_world = matrix @ ob.matrix_world


# ------------------------------------------------------------ the pavilion
def platform(col):
    base = Piece("Boutique_Socle", mat("marble"))
    base.cylinder((0.0, FLOOR_Y / 2, 0.0), STYLOBATE_R, FLOOR_Y, 96)
    base.finish(col)
    treads = Piece("Boutique_Marches", mat("marble"))
    for z, top in ((38.8, 1.5), (40.4, 1.0), (42.0, 0.5)):
        treads.box((0.0, top / 2, z), (12.0, top, 1.6), bevel=0.05)
    treads.finish(col)
    floor = Piece("Boutique_Sol_Or", mat("gold"))
    for radius, count in ((30.0, 72), (15.0, 48), (8.0, 32)):
        floor.ring((0.0, FLOOR_Y + 0.12, 0.0), radius, 0.25, count)
    floor.cylinder((0.0, FLOOR_Y + 0.03, 0.0), 4.0, 0.1, 48)
    floor.finish(col)


def columns(col):
    pieces = [Piece("Colonnes_1", mat("marble")), Piece("Colonnes_2", mat("marble"))]
    collars = Piece("Colonnes_Colliers", mat("gold"))
    for k in range(16):
        angle = (k + 0.5) * 22.5  # the gap in the colonnade faces the entrance (+Z)
        x, _, z = polar(COLUMN_R, angle)
        piece = pieces[k // 8]
        piece.box((x, 2.6, z), (3.6, 1.2, 3.6), yaw=angle, bevel=0.25)
        piece.cylinder((x, 9.8, z), 1.2, 13.2, 20, flutes=20, flute_depth=0.07)
        collars.cylinder((x, 15.9, z), 1.4, 0.5, 24)
        piece.box((x, 17.0, z), (3.8, 1.2, 3.8), yaw=angle, bevel=0.25)
    for piece in pieces:
        piece.finish(col)
    collars.finish(col)


def crown(col):
    entablature = Piece("Entablement", mat("marble"))
    entablature.cylinder((0.0, (CEILING_Y + ENTABLATURE_TOP) / 2, 0.0), 35.2,
                         ENTABLATURE_TOP - CEILING_Y, 96)
    entablature.finish(col)
    frieze = Piece("Frise_Or", mat("gold"))
    frieze.ring((0.0, 18.7, 0.0), 35.1, 0.6, 96)
    frieze.finish(col)
    drum = Piece("Tambour", mat("marble"))
    drum.cylinder((0.0, (ENTABLATURE_TOP + DOME_BASE) / 2, 0.0), DOME_R,
                  DOME_BASE - ENTABLATURE_TOP, 64, flutes=24, flute_depth=0.03)
    drum.finish(col)
    dome = Piece("Coupole_Or", mat("gold"))
    profile = [(DOME_R * math.cos(math.pi / 2 * k / 24), DOME_R * math.sin(math.pi / 2 * k / 24))
               for k in range(25)]
    dome.lathe((0.0, DOME_BASE, 0.0), profile, segments=72)
    dome.finish(col)
    ribs = Piece("Coupole_Cotes", mat("gold"))
    for m in range(12):
        theta = math.radians(m * 30.0)
        points = []
        for k in range(12):
            phi = math.pi / 2 * k / 12
            r = (DOME_R + 0.35) * math.cos(phi)
            points.append((r * math.cos(theta), DOME_BASE + (DOME_R + 0.35) * math.sin(phi),
                           r * math.sin(theta)))
        ribs.tube(points, [0.4] * len(points), segments=6)
    ribs.finish(col)
    top = DOME_BASE + DOME_R
    finial = Piece("Coupole_Pointe", mat("gold"))
    finial.cylinder((0.0, top + 2.3, 0.0), 0.5, 4.0, 12)
    finial.finish(col)
    lantern = Piece("Coupole_Lanterne", mat("glow_gold"))
    lantern.ball((0.0, top + 5.0, 0.0), 1.8, steps=6, segments=12)
    lantern.finish(col)
    fascia = Piece("Fronton", mat("iron"))
    fascia.box((0.0, 18.7, 35.5), (16.0, 3.4, 0.5))
    fascia.box((0.0, 18.7, -35.5), (16.0, 3.4, 0.5))
    fascia.finish(col)
    text_mesh("BOUTIQUE", (0.0, 18.7, 35.8), 3.0, mat("gold"), col, 0.0)
    text_mesh("BOUTIQUE", (0.0, 18.7, -35.8), 3.0, mat("gold"), col, 180.0)


# -------------------------------------------------------------- the hall
def hall(col):
    steps = Piece("Estrade_Marches", mat("marble"))
    for i in range(6):
        z_front = -12.5 - 1.25 * i
        top = FLOOR_Y + (i + 1) * (4.0 / 6.0)
        steps.box((0.0, top / 2, z_front - 0.625), (12.0, top, 1.25), bevel=0.05)
    steps.box((0.0, 3.0, -24.25), (14.0, 6.0, 8.5), bevel=0.2)
    steps.finish(col)
    pedestal = Piece("Orbe_Piedestal", mat("marble"))
    pedestal.cylinder((0.0, 7.75, -24.5), 2.0, 3.5, 32)
    pedestal.finish(col)
    collar = Piece("Orbe_Collier", mat("gold"))
    collar.cylinder((0.0, 9.6, -24.5), 2.2, 0.4, 32)
    collar.finish(col)
    core = Piece("Orbe_Coeur", mat("orb"))
    core.ball((0.0, 12.0, -24.5), 3.0, steps=10, segments=24)
    core.finish(col)
    shell = Piece("Orbe_Verre", mat("glass"))
    shell.ball((0.0, 12.0, -24.5), 4.4, steps=10, segments=24)
    shell.finish(col)
    armillary = Piece("Armillaire_Or", mat("gold"))
    centre = (0.0, 12.0, -24.5)
    armillary.ring(centre, 3.0, 0.35, 48, along=(1.0, 0.0, 0.0))
    armillary.ring(centre, 3.0, 0.35, 48, along=(0.0, 0.0, 1.0))
    armillary.ring(centre, 3.0, 0.35, 48, along=(0.7071, 0.0, 0.7071))
    armillary.finish(col)


def statues(col):
    plinths = Piece("Statues_Socles", mat("basalt_light"))
    armour = Piece("Statues_Armure", mat("iron"))
    crests = Piece("Statues_Cimiers", mat("gold"))
    for x in (-9.5, 9.5):
        z = -16.0
        plinths.box((x, 2.8, z), (2.8, 1.6, 2.8), bevel=0.1)
        armour.lathe((x, 5.1, z), [(0.0, -1.7), (1.25, -1.7), (1.15, -0.4), (1.3, 0.8),
                                   (1.1, 1.7), (0.0, 1.7)], segments=20)
        armour.box((x, 6.9, z), (3.6, 0.8, 1.8), bevel=0.2)
        armour.ball((x, 7.9, z), 0.95, steps=6, segments=12)
        armour.lathe((x, 8.5, z), [(0.0, -0.4), (1.05, -0.4), (1.1, 0.3), (0.7, 0.7),
                                   (0.0, 0.8)], segments=16)
        crests.box((x, 9.6, z), (0.3, 1.0, 1.4), bevel=0.05)
    plinths.finish(col)
    armour.finish(col)
    crests.finish(col)


def chandeliers(col):
    metal = Piece("Lustres_Tiges", mat("brass"))
    rings = Piece("Lustres_Anneaux", mat("gold"))
    bulbs = Piece("Lustres_Ampoules", mat("lamp"))
    drops = Piece("Lustres_Pendeloques", mat("glass"))
    ring_y = 14.0
    for cx, cz, radius in ((0.0, 0.0, 2.6), (-13.0, -2.0, 1.8), (13.0, -2.0, 1.8)):
        metal.cylinder((cx, (CEILING_Y + ring_y + 0.4) / 2, cz), 0.15,
                       CEILING_Y - ring_y - 0.4, 8)
        rings.ring((cx, ring_y, cz), radius, 0.3, 36)
        rings.ball((cx, ring_y + 0.4, cz), 0.7, steps=5, segments=10)
        for k in range(6):
            a = k * math.pi / 3
            bulbs.ball((cx + radius * math.cos(a), ring_y + 0.25, cz + radius * math.sin(a)),
                       0.7, steps=5, segments=10)
            d = radius + 0.4
            drops.ball((cx + d * math.cos(a + 0.5), ring_y - 1.2, cz + d * math.sin(a + 0.5)),
                       0.6, steps=4, segments=8)
    for ob in (metal, rings, bulbs, drops):
        ob.finish(col)


def hanging_sign(col):
    plate = Piece("Enseigne_Plaque", mat("iron"))
    plate.box((0.0, 12.0, -6.0), (15.0, 3.4, 0.5))
    plate.finish(col)
    chains = Piece("Enseigne_Chaines", mat("iron"))
    for x in (-5.5, 5.5):
        chains.tube([(x, 13.7, -6.0), (x, CEILING_Y, -6.0)], [0.12, 0.12], segments=6)
    chains.finish(col)
    text_mesh("BOUTIQUE", (0.0, 12.0, -5.7), 2.6, mat("gold"), col, 0.0)
    text_mesh("BOUTIQUE", (0.0, 12.0, -6.3), 2.6, mat("gold"), col, 180.0)


def banners(col):
    for n, angle in enumerate((60.0, 120.0, 240.0, 300.0)):
        x, _, z = polar(31.0, angle)
        cloth = Piece(f"Banniere_{n + 1}", mat("navy" if n % 2 == 0 else "burgundy"))
        cloth.sheet((x, 11.5, z), 2.4, 10.2, yaw=angle + 90.0, bulge=0.5, nx=4, ny=10)
        cloth.finish(col)
        trim = Piece(f"Banniere_{n + 1}_Or", mat("gold"))
        trim.box((x, 14.0, z), (2.6, 0.3, 0.3), yaw=angle + 90.0)
        trim.box((x, 7.0, z), (2.6, 0.3, 0.3), yaw=angle + 90.0)
        trim.finish(col)


def crystal_pedestals(col):
    stone = Piece("Piedestaux_Marbre", mat("marble"))
    crystals = Piece("Piedestaux_Cristaux", mat("crystal"))
    for angle in (30.0, 150.0, 210.0, 330.0):
        x, _, z = polar(27.0, angle)
        stone.cylinder((x, FLOOR_Y + 0.9, z), 1.0, 1.8, 24)
        crystal_prism(crystals, x, z, FLOOR_Y + 1.8, 2.6)
    stone.finish(col)
    crystals.finish(col)


# ---------------------------------------------------- cases, altars, chests
def showcases(col, weapons_dir):
    plinths = Piece("Vitrines_Socles", mat("marble"))
    slots = Piece("Vitrines_Supports", mat("marble"))
    glass = Piece("Vitrines_Verre", mat("glass"))
    brass = Piece("Vitrines_Laiton", mat("brass"))
    lamps = Piece("Vitrines_Lampes", mat("lamp"))
    rods = Piece("Vitrines_Tiges", mat("brass"))
    for _, side, z, _ in SHOWCASES:
        x = -SHOWCASE_X if side == "W" else SHOWCASE_X
        facing = 1.0 if side == "W" else -1.0
        wall_x = -24.4 if side == "W" else 24.4
        plinths.box((x, FLOOR_Y + 0.4, z), (5.4, 0.8, 5.4), bevel=0.1)
        slots.box((x, FLOOR_Y + 2.0, z), (3.2, 2.4, 3.2), bevel=0.1)
        glass.box((x, FLOOR_Y + 3.6, z), (4.6, 5.6, 4.6))
        for dx in (-2.25, 2.25):
            for dz in (-2.25, 2.25):
                brass.box((x + dx, FLOOR_Y + 3.6, z + dz), (0.25, 5.6, 0.25))
            brass.box((x + dx, FLOOR_Y + 6.4, z), (0.3, 0.3, 4.8))
        for dz in (-2.25, 2.25):
            brass.box((x, FLOOR_Y + 6.4, z + dz), (4.8, 0.3, 0.3))
        brass.box((x + facing * 2.8, FLOOR_Y + 0.4, z), (0.2, 0.7, 3.0))
        brass.box((wall_x, FLOOR_Y + 9.6, z), (0.3, 1.6, 4.4))
        rods.cylinder((x, 16.3, z), 0.2, 2.6, 6)
        lamps.cylinder((x, 14.9, z), 0.8, 0.4, 24)
    for piece in (plinths, slots, glass, brass, rods, lamps):
        piece.finish(col)
    for _, side, z, file_name in SHOWCASES:
        if file_name:
            x = -SHOWCASE_X if side == "W" else SHOWCASE_X
            place_weapon(file_name, (x, FLOOR_Y + 3.6, z), weapons_dir, col)


def altars(col):
    marble = Piece("Autels_Marbre", mat("marble"))
    wood = Piece("Autels_Coffres_Bois", mat("wood"))
    wood_dark = Piece("Autels_Couvercles", mat("wood_dark"))
    brass = Piece("Autels_Laiton", mat("brass"))
    rods = Piece("Autels_Tiges", mat("brass"))
    lamps = Piece("Autels_Lampes", mat("lamp"))
    for _, x in ALTARS:
        marble.box((x, FLOOR_Y + 0.6, ALTAR_Z), (6.0, 1.2, 6.0), bevel=0.15)
        marble.box((x, FLOOR_Y + 2.2, ALTAR_Z), (5.0, 2.0, 5.0), bevel=0.1)
        wood.box((x, FLOOR_Y + 4.1, ALTAR_Z), (4.4, 1.8, 3.0), bevel=0.1)
        wood_dark.box((x, FLOOR_Y + 5.55, ALTAR_Z), (4.5, 0.7, 3.1), bevel=0.3)
        brass.box((x - 1.2, FLOOR_Y + 4.1, ALTAR_Z), (0.25, 2.0, 3.2))
        brass.box((x + 1.2, FLOOR_Y + 4.1, ALTAR_Z), (0.25, 2.0, 3.2))
        brass.box((x, FLOOR_Y + 4.3, ALTAR_Z + 1.6), (0.9, 1.0, 0.25))
        brass.box((x, FLOOR_Y + 1.2, ALTAR_Z + 3.1), (4.2, 0.9, 0.2))
        rods.cylinder((x, 16.3, ALTAR_Z), 0.2, 2.6, 6)
        lamps.cylinder((x, 14.9, ALTAR_Z), 0.8, 0.4, 24)
    for piece in (marble, wood, wood_dark, brass, rods, lamps):
        piece.finish(col)


def front_chests(col):
    wood = Piece("Coffres_Devant_Bois", mat("wood"))
    wood_dark = Piece("Coffres_Devant_Couvercles", mat("wood_dark"))
    brass = Piece("Coffres_Devant_Laiton", mat("brass"))
    for x in (-18.0, 18.0):
        wood.box((x, 3.0, 22.0), (3.2, 2.0, 2.4), bevel=0.1)
        wood_dark.box((x, 4.25, 22.0), (3.3, 0.5, 2.5), bevel=0.15)
        brass.box((x - 1.0, 3.0, 22.0), (0.25, 2.1, 2.6))
        brass.box((x + 1.0, 3.0, 22.0), (0.25, 2.1, 2.6))
    for piece in (wood, wood_dark, brass):
        piece.finish(col)


def build(root, weapons_dir):
    """Builds the pavilion under the given parent collection."""
    col = K.new_collection("Boutique", root)
    platform(col)
    columns(col)
    crown(col)
    hall(col)
    statues(col)
    chandeliers(col)
    hanging_sign(col)
    banners(col)
    crystal_pedestals(col)
    showcases(col, weapons_dir)
    altars(col)
    front_chests(col)
