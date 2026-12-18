"""The outdoor map around the boutique, modelled in Blender. The boutique is the hero: a ruined
stone plaza around it, a ring of broken pillars, braziers and crystals. The valley is flanked
by two mountain ranges, with a giant bone dragon draped over each range, waterfalls down the
slopes and a row of towers at the back.

Positions are Roblox studs, with the pavilion centre at (0, 0) and the entrance on +Z.
"""

import math
import random

from mathutils import Vector

import blender_kit as K
from blender_kit import Piece, mat, polar

PLAZA_R = 96.0
VALLEY_Y = -6.0
RING_R = 88.0
SPRING_Y = 17.2
BROKEN = {3, 9, 15, 21}
TERRAIN_HALF = 300.0   # the terrain covers x and z from -300 to 300 ...
TERRAIN_FRONT = 160.0  # ... but stops at z = 160, where the open side of the map is


def smoothstep(edge0, edge1, x):
    t = min(max((x - edge0) / (edge1 - edge0), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def height_at(x, z):
    """Ground height: a flat valley floor around the plaza, mountain ranges on both sides and
    a higher wall at the back."""
    r = math.hypot(x, z)
    flat = VALLEY_Y - 1.0
    valley = flat + 1.8 * K.fbm((x * 0.01, 0.0, z * 0.01), 4) * smoothstep(110.0, 170.0, r)
    side = smoothstep(115.0, 240.0, abs(x))
    broad = K.fbm((x * 0.008, 2.0, z * 0.008), 5)            # the shape of each range
    crest = 1.0 - min(abs(K.fbm((x * 0.02, 1.5, z * 0.02), 5)) * 2.2, 1.0)  # sharp ridges
    mountain = side * (25.0 + 70.0 * max(broad + 0.25, 0.0) + 60.0 * crest)
    back = smoothstep(-190.0, -280.0, z) * 90.0
    return valley + mountain + back


def crystal(piece, x, z, base_y, height, radius=0.55):
    piece.lathe((x, base_y + height / 2, z),
                [(0.0, -height / 2), (radius, -height / 2), (radius, 0.0),
                 (radius * 0.5, height * 0.35), (0.0, height / 2)], segments=6)


# ------------------------------------------------------------------ plaza
def plaza(root):
    col = K.new_collection("Plaza", root)
    slab = Piece("Plaza_Dalle", mat("plaza"), smooth=False)
    slab.cylinder((0.0, VALLEY_Y / 2, 0.0), PLAZA_R, -VALLEY_Y, 128)
    slab.finish(col)
    for n, radius in enumerate((22.0, 40.0, 58.0, 76.0)):
        tiles = Piece(f"Plaza_Dalles_{n + 1}", mat("marble"), smooth=False)
        count = round(2 * math.pi * radius / 8.0)
        for k in range(count):
            angle = 360.0 * k / count
            x, _, z = polar(radius, angle)
            tiles.box((x, 0.08, z), (7.2, 0.16, 7.2), yaw=angle)
        tiles.finish(col)
    gold = Piece("Plaza_Incrustations_Or", mat("gold"))
    for radius, count in ((92.0, 96), (74.0, 72), (40.0, 48)):
        gold.ring((0.0, 0.12, 0.0), radius, 0.55, count)
    for k in range(8):
        angle = 45.0 * k
        mid = polar((40.0 + 92.0) / 2, angle, 0.12)
        gold.box(mid, (92.0 - 40.0, 0.14, 0.8), yaw=angle)
    gold.finish(col)
    stairs = Piece("Plaza_Escaliers", mat("plaza"))
    for angle in (45.0, 135.0, 225.0, 315.0):
        for k in range(5):
            top = -(k + 1.0)
            height = top - VALLEY_Y
            x, _, z = polar(PLAZA_R + 1.0 + 2.0 * k, angle)
            stairs.box((x, VALLEY_Y + height / 2, z), (2.0, height, 6.0), yaw=angle, bevel=0.1)
    stairs.finish(col)


# ------------------------------------------------------------------ ruins
def ruins(root, rng):
    col = K.new_collection("Ruines", root)
    groups = [Piece(f"Ruines_Piliers_{g + 1}", mat("marble")) for g in range(3)]
    fragments = Piece("Ruines_Fragments", mat("marble"))
    for k in range(24):
        angle = 15.0 * k
        x, _, z = polar(RING_R, angle)
        group = groups[k // 8]
        broken = k in BROKEN
        top = 7.2 if broken else SPRING_Y
        group.box((x, 0.6, z), (4.4, 1.2, 4.4), yaw=angle, bevel=0.15)
        height = top - 1.2
        centre_y = 1.2 + height / 2
        if broken:
            profile = [(0.0, -height / 2), (1.5, -height / 2), (1.5, height / 2 - 0.6),
                       (1.1, height / 2), (0.0, height / 2 + 0.4)]
            group.lathe((x, centre_y, z), profile, segments=24)
            fx, _, fz = polar(RING_R - 5.0, angle + 6.0)
            fragments.rock((fx, 0.8, fz), 2.0, k, detail=2, roughness=0.3, squash=0.5)
        else:
            profile = [(0.0, -height / 2), (1.45, -height / 2), (1.25, 0.0),
                       (1.45, height / 2), (0.0, height / 2)]
            group.lathe((x, centre_y, z), profile, segments=32, flutes=16, flute_depth=0.07)
            group.box((x, SPRING_Y + 0.4, z), (4.0, 0.8, 4.0), yaw=angle, bevel=0.2)
    fragments.finish(col)
    arches = Piece("Ruines_Arches", mat("marble"))
    for k in range(0, 24, 3):
        i, j = k, (k + 1) % 24
        if i in BROKEN or j in BROKEN:
            continue
        p0 = polar(RING_R, 15.0 * i, SPRING_Y)
        p1 = polar(RING_R, 15.0 * j, SPRING_Y)
        dx, dz = p1[0] - p0[0], p1[2] - p0[2]
        chord = math.hypot(dx, dz)
        ux, uz = dx / chord, dz / chord
        centre = ((p0[0] + p1[0]) / 2, SPRING_Y, (p0[2] + p1[2]) / 2)
        arches.ring(centre, chord / 2, 1.1, count=18, arc=(0.0, math.pi), along=(ux, 0.0, uz))
        arches.box((centre[0], SPRING_Y + chord / 2, centre[2]), (2.4, 2.2, 2.4),
                   yaw=math.degrees(math.atan2(uz, ux)), bevel=0.2)
    arches.finish(col)
    for n, k in enumerate((2, 6, 10, 14, 18, 22)):
        angle = 15.0 * k
        cx, _, cz = polar(RING_R - 2.0, angle)
        cloth = Piece(f"Ruines_Banniere_{n + 1}", mat("navy" if n % 2 == 0 else "burgundy"))
        cloth.sheet((cx, 9.5, cz), 2.6, 9.0, yaw=angle + 90.0, bulge=0.6, nx=4, ny=10)
        cloth.finish(col)
        trim = Piece(f"Ruines_Banniere_{n + 1}_Or", mat("gold"))
        trim.box((cx, 14.1, cz), (2.8, 0.3, 0.3), yaw=angle + 90.0)
        trim.box((cx, 4.9, cz), (2.8, 0.3, 0.3), yaw=angle + 90.0)
        trim.finish(col)
    gravel = Piece("Ruines_Gravats", mat("basalt_light"))
    for i in range(18):
        x, _, z = polar(rng.uniform(72.0, 86.0), rng.uniform(0.0, 360.0))
        gravel.rock((x, 0.6, z), rng.uniform(0.9, 2.0), 100 + i, detail=2, roughness=0.3,
                    squash=0.6)
    gravel.finish(col)
    fallen = Piece("Ruines_Colonnes_Tombees", mat("marble"))
    for angle, r, yaw in ((58.0, 66.0, 20.0), (212.0, 70.0, 140.0), (300.0, 62.0, 75.0)):
        x, _, z = polar(r, angle)
        d = (math.cos(math.radians(yaw)), 0.0, math.sin(math.radians(yaw)))
        p0 = (x - d[0] * 5.5, 1.3, z - d[2] * 5.5)
        p1 = (x + d[0] * 5.5, 1.3, z + d[2] * 5.5)
        fallen.tube([p0, p1], [1.3, 1.3], segments=16)
        fallen.box((x + d[0] * 8.5, 1.0, z + d[2] * 8.5), (3.4, 2.0, 3.4), yaw=yaw, bevel=0.2)
    fallen.finish(col)
    shrubs = Piece("Ruines_Arbustes", mat("leaf"))
    for i in range(26):
        x, _, z = polar(rng.uniform(70.0, 90.0), rng.uniform(0.0, 360.0))
        radius = rng.uniform(1.3, 2.1)
        shrubs.rock((x, radius * 0.6, z), radius, 200 + i, detail=2, roughness=0.35, squash=0.7)
    shrubs.finish(col)
    crystals = Piece("Ruines_Cristaux", mat("crystal"))
    for angle in range(7, 360, 60):
        x, _, z = polar(80.0, angle)
        for _ in range(3):
            crystal(crystals, x + rng.uniform(-1.2, 1.2), z + rng.uniform(-1.2, 1.2), 0.0,
                    rng.uniform(2.4, 3.8))
    crystals.finish(col)
    iron = Piece("Braseros_Fer", mat("iron"))
    fire = Piece("Braseros_Flammes", mat("flame"))
    for k in range(8):
        x, _, z = polar(66.0, 22.5 + 45.0 * k)
        iron.lathe((x, 0.0, z), [(0.0, 0.0), (1.2, 0.0), (0.6, 0.5), (0.45, 1.5), (0.8, 2.6),
                                 (0.0, 2.6)], segments=16)
        iron.lathe((x, 0.0, z), [(0.8, 2.6), (1.4, 2.9), (1.8, 3.3), (1.9, 3.5)], segments=16)
        fire.lathe((x, 0.0, z), [(0.0, 3.4), (0.9, 3.5), (0.45, 4.3), (0.0, 5.0)], segments=10)
    iron.finish(col)
    fire.finish(col)


# ---------------------------------------------------------------- terrain
def terrain(root, rng):
    """The valley floor and both mountain ranges, as a height field in square chunks."""
    col = K.new_collection("Montagnes", root)
    chunk = 100.0
    columns = int(2 * TERRAIN_HALF / chunk)
    rows = math.ceil((TERRAIN_FRONT + TERRAIN_HALF) / chunk)
    for i in range(columns):
        for j in range(rows):
            x0 = -TERRAIN_HALF + i * chunk
            z0 = -TERRAIN_HALF + j * chunk
            rock = abs(x0 + chunk / 2) > 130.0
            kind = rng.choice(("basalt", "basalt_light", "basalt")) if rock else "moss"
            ground = Piece(f"Terrain_{i}_{j}", mat(kind), smooth=True)
            ground.heightfield(x0, z0, x0 + chunk, z0 + chunk, 6.0, height_at)
            ground.finish(col)
    boulders = Piece("Montagnes_Rochers", mat("basalt_light"))
    for i in range(24):
        side = rng.choice((-1.0, 1.0))
        x = side * rng.uniform(140.0, 240.0)
        z = rng.uniform(-200.0, 120.0)
        radius = rng.uniform(3.0, 7.0)
        boulders.rock((x, height_at(x, z) + radius * 0.2, z), radius, 500 + i, detail=2,
                      roughness=0.3, squash=0.6)
    boulders.finish(col)
    shrubs = Piece("Vallee_Arbustes", mat("leaf"))
    for i in range(32):
        x, _, z = polar(rng.uniform(100.0, 150.0), rng.uniform(0.0, 360.0))
        radius = rng.uniform(1.3, 2.5)
        shrubs.rock((x, height_at(x, z) + radius * 0.3, z), radius, 300 + i, detail=2,
                    roughness=0.35, squash=0.7)
    shrubs.finish(col)
    crystals = Piece("Vallee_Cristaux", mat("crystal"))
    for _ in range(8):
        x, _, z = polar(rng.uniform(110.0, 160.0), rng.uniform(0.0, 360.0))
        for _ in range(3):
            crystal(crystals, x + rng.uniform(-1.2, 1.2), z + rng.uniform(-1.2, 1.2),
                    height_at(x, z), rng.uniform(2.4, 3.8))
    crystals.finish(col)


# ---------------------------------------------------------------- dragons
def dragon(root, sign, z0, z1, seed):
    """A giant bone dragon lying over the mountain range on one side: spine, vertebrae, ribs
    that reach down to the slope, and a skull at the crest."""
    col = K.new_collection(f"Dragon_{seed}", root)
    bone, bone_dark = mat("bone"), mat("bone_dark")

    def spine(t):
        x = sign * (140.0 + 90.0 * t)
        z = z0 + (z1 - z0) * t
        return Vector((x, height_at(x, z) + 6.0 + 16.0 * math.sin(math.pi * t), z))

    def tangent(t):
        lo, hi = max(0.0, t - 0.01), min(1.0, t + 0.01)
        return (spine(hi) - spine(lo)).normalized()

    body = Piece(f"Dragon_{seed}_Colonne", bone)
    steps = 40
    body.tube([tuple(spine(i / steps)) for i in range(steps + 1)],
              [3.4 - 1.8 * i / steps for i in range(steps + 1)], segments=10)
    body.finish(col)
    vertebrae = Piece(f"Dragon_{seed}_Vertebres", bone)
    for i in range(20):
        vertebrae.ball(tuple(spine((i + 0.5) / 20)), 4.4 - 0.1 * i, steps=6, segments=12)
    vertebrae.finish(col)
    ribs = Piece(f"Dragon_{seed}_Cotes", bone_dark)
    up = Vector((0.0, 1.0, 0.0))
    for i in range(7):
        t0 = 0.15 + 0.1 * i
        size = 15.0 - 1.2 * i
        base = spine(t0)
        lateral = tangent(t0).cross(up).normalized()
        for side in (1.0, -1.0):
            ground = height_at(base.x + side * lateral.x * size,
                               base.z + side * lateral.z * size) + 1.0
            points = []
            for k in range(6):
                u = k / 5.0
                offset = size * math.sin(math.pi / 2 * u)
                points.append((base.x + side * lateral.x * offset,
                               base.y + (ground - base.y) * u ** 1.5,
                               base.z + side * lateral.z * offset))
            ribs.tube(points, [1.6] * 6, segments=6)
    ribs.finish(col)
    end = spine(1.0)
    fwd = tangent(1.0)
    side_dir = fwd.cross(up).normalized()

    def at(f=0.0, s=0.0, u=0.0):
        p = end + fwd * f + side_dir * s + up * u
        return (p.x, p.y, p.z)

    head = Piece(f"Dragon_{seed}_Crane", bone)
    head.ball(tuple(end), 11.0, steps=8, segments=16)
    head.tube([at(f=4.0), at(f=18.0, u=-1.5)], [4.0, 3.4], segments=8)
    head.tube([at(f=3.0, u=-4.0), at(f=15.0, u=-4.6)], [3.0, 2.4], segments=8)
    for s_ in (-1.0, 1.0):
        head.tube([at(f=-2.0, s=s_ * 3.4), at(f=-9.0, s=s_ * 6.5, u=6.5)], [1.6, 0.7],
                  segments=6)
    head.finish(col)
    eyes = Piece(f"Dragon_{seed}_Yeux", mat("flame"))
    for s_ in (-1.0, 1.0):
        eyes.ball(at(f=4.5, s=s_ * 2.6, u=1.8), 1.7, steps=5, segments=10)
    eyes.finish(col)


def waterfalls(root):
    col = K.new_collection("Cascades", root)
    sheets = Piece("Cascades_Nappes", mat("water"))
    pools = Piece("Cascades_Bassins", mat("water"))
    for x, z in ((-158.0, -30.0), (158.0, 40.0)):
        top = height_at(x, z) - 1.0
        bottom = VALLEY_Y + 1.0
        sheets.sheet((x, (top + bottom) / 2, z), 6.0, top - bottom, yaw=90.0, bulge=0.6,
                     nx=4, ny=16)
        pools.cylinder((x + math.copysign(10.0, -x), VALLEY_Y + 0.1, z), 9.0, 0.3, 32)
    sheets.finish(col)
    pools.finish(col)


def towers(root):
    col = K.new_collection("Tours", root)
    stone = Piece("Tours_Pierre", mat("basalt_light"))
    crowns = Piece("Tours_Couronnes", mat("basalt"))
    lamps = Piece("Tours_Lanternes", mat("orb"))
    for k in range(7):
        x = -210.0 + 70.0 * k
        z = -235.0 - 10.0 * (k % 2)
        y = height_at(x, z)
        stone.cylinder((x, y + 50.0, z), 6.5, 100.0, 12)
        crowns.cylinder((x, y + 103.0, z), 8.0, 5.0, 12)
        lamps.ball((x, y + 108.0, z), 3.2, steps=6, segments=12)
    stone.finish(col)
    crowns.finish(col)
    lamps.finish(col)


def build(root):
    """Builds the outdoor map under the given parent collection."""
    rng = random.Random(20260)
    plaza(root)
    ruins(root, rng)
    terrain(root, rng)
    dragon(root, -1.0, 60.0, -150.0, 1)
    dragon(root, 1.0, -40.0, 120.0, 2)
    waterfalls(root)
    towers(root)
