"""The floating island of the boutique, modelled in Blender (version 2).

A plaza of irregular flagstones carries the boutique at the centre. Around it the island rises
into a grassy, rocky massif on both sides and at the back. Two giant bone dragons lie over the
side ridges (open skulls with teeth, spines, ribs), a dorsal arc of ribs borders the back, and
waterfalls fall from the rim into the clouds. Crystals and braziers light the plaza; ruins, an
aqueduct and a row of towers complete the scene. Underneath, the island ends in a rock that
hangs in the sky.

Positions are Roblox studs, with the pavilion centre at (0, 0) and the entrance on +Z. The sky
and the clouds go in the "Ciel" collection, which the export leaves out.
"""

import math
import random

from mathutils import Vector

import blender_kit as K
from blender_kit import Piece, mat, polar

PLAZA_R = 96.0      # flat plaza around the boutique
ISLAND_R = 250.0    # the island's rim; the top falls to the underside there
SKIRT_Y = -12.0     # height of the rim, where the top meets the underside
RING_R = 88.0       # the ring of columns around the plaza
SPRING_Y = 17.2     # height where the arches start
BROKEN = {3, 9, 15, 21}
SECTORS = 16        # the top is cut into sectors so each object stays under 10 000 triangles
SEGMENTS = 24       # segments per sector
RINGS = 120         # rings from the plaza edge to the rim
UP = Vector((0.0, 1.0, 0.0))

# (radius, height, wobble) of the underside, from the rim down to the tip
UNDERSIDE = (
    (ISLAND_R, SKIRT_Y, 0.0),
    (ISLAND_R - 6.0, SKIRT_Y - 14.0, 0.03),
    (236.0, -48.0, 0.10),
    (214.0, -86.0, 0.11),
    (182.0, -122.0, 0.12),
    (138.0, -156.0, 0.12),
    (90.0, -184.0, 0.11),
    (48.0, -207.0, 0.09),
    (18.0, -222.0, 0.04),
    (0.0, -230.0, 0.0),
)

# Control points (Roblox studs) of the skeletons. The first point is the head. Each point is
# lifted above the ground when the dragon is built, so the spine never sinks into a mountain.
LEFT_DRAGON = [(-150, 84, -40), (-180, 104, -8), (-184, 96, 40), (-162, 66, 92),
               (-138, 40, 146), (-120, 30, 190)]
RIGHT_DRAGON = [(150, 80, 30), (182, 100, 4), (180, 92, -54), (156, 62, -112),
                (124, 38, -158)]


def smoothstep(edge0, edge1, x):
    t = min(max((x - edge0) / (edge1 - edge0), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def top_height(x, z):
    """Height of the island top at (x, z): a flat plaza, gentle hills, mountain chains on both
    sides and at the back, and a rim that falls toward the underside."""
    r = math.hypot(x, z)
    if r <= PLAZA_R:
        return 0.0
    fall = smoothstep(PLAZA_R, PLAZA_R + 18.0, r)
    rolling = (-2.5 + 4.0 * K.fbm((x * 0.02, 3.0, z * 0.02), 4)) * fall
    side = smoothstep(120.0, 200.0, abs(x))
    back = smoothstep(-120.0, -190.0, z)
    broad = K.fbm((x * 0.009, 7.0, z * 0.009), 5)
    crest = 1.0 - min(abs(K.fbm((x * 0.021, 1.0, z * 0.021), 5)) * 2.4, 1.0)
    mountain = 20.0 + 60.0 * max(broad + 0.25, 0.0) + 48.0 * crest * crest
    lift = max(side, 0.85 * back)
    edge = smoothstep(ISLAND_R - 40.0, ISLAND_R - 4.0, r)
    detail = 6.0 * K.fbm((x * 0.07, 9.0, z * 0.07), 3)     # ridges and gullies, about 15 studs
    height = rolling + lift * (mountain + detail)
    return height * (1.0 - edge) + SKIRT_Y * edge


def underside_y(r):
    """Height of the underside at radius r, interpolated along the UNDERSIDE profile."""
    for (r0, y0, _), (r1, y1, _) in zip(UNDERSIDE, UNDERSIDE[1:]):
        if r1 <= r <= r0:
            return y0 + (y1 - y0) * (r - r0) / (r1 - r0)
    return UNDERSIDE[-1][1]


def sample_top(rng, count, r_min, r_max, max_slope):
    """Points on the island top where the slope is gentle enough for grass, moss or a rock."""
    points = []
    tries = 0
    while len(points) < count and tries < count * 40:
        tries += 1
        r = math.sqrt(rng.uniform(r_min * r_min, r_max * r_max))
        x, _, z = polar(r, rng.uniform(0.0, 360.0))
        gx = (top_height(x + 1.0, z) - top_height(x - 1.0, z)) * 0.5
        gz = (top_height(x, z + 1.0) - top_height(x, z - 1.0)) * 0.5
        if math.hypot(gx, gz) <= max_slope:
            points.append((x, top_height(x, z), z))
    return points


# ------------------------------------------------------------------ island
def island_top(col):
    """The top of the island, in sectors of rings so the slopes follow the relief."""
    radii = [PLAZA_R + (ISLAND_R - PLAZA_R) * k / RINGS for k in range(RINGS + 1)]
    for s in range(SECTORS):
        piece = Piece(f"Ile_Dessus_{s + 1}", mat("terrain"))
        grid = []
        for r in radii:
            row = []
            for j in range(SEGMENTS + 1):
                x, _, z = polar(r, 360.0 * (s * SEGMENTS + j) / (SECTORS * SEGMENTS))
                row.append(piece.bm.verts.new(K.R(x, top_height(x, z), z)))
            grid.append(row)
        for i in range(RINGS):
            for j in range(SEGMENTS):
                piece._quad(grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j])
        piece.finish(col)


def island_underside(col, rng):
    """The rock the island hangs from: a lathe of the underside, ledges and stalactites."""
    body = Piece("Ile_Dessous_Roche", mat("stone_rock"))
    body.revolve((0.0, 0.0, 0.0), UP, UNDERSIDE, segments=96, seed=3.0)
    body.finish(col)
    ledges = Piece("Ile_Dessous_Saillies", mat("stone_rock"))
    for i in range(16):
        x, _, z = polar(rng.uniform(170.0, 225.0), rng.uniform(0.0, 360.0))
        ledges.rock((x, underside_y(math.hypot(x, z)) - 2.0, z), rng.uniform(9.0, 18.0),
                    600 + i, detail=2, roughness=0.3, squash=0.7)
    ledges.finish(col)
    hanging = Piece("Ile_Dessous_Stalactites", mat("stone_rock"))
    for i in range(14):
        x, _, z = polar(rng.uniform(50.0, 160.0), rng.uniform(0.0, 360.0))
        top = underside_y(math.hypot(x, z)) + 3.0
        length = rng.uniform(44.0, 58.0)
        hanging.revolve((x, top, z), (0.0, -1.0, 0.0),
                        ((rng.uniform(7.0, 11.0), 0.0), (5.0, 18.0), (2.5, length * 0.65),
                         (0.0, length)),
                        segments=8, wobble=0.12, seed=float(i))
    hanging.finish(col)


def plateau(col, rng):
    """The plaza: irregular flagstones (the material draws the joints), a kerb, gold inlay."""
    slab = Piece("Plateau_Dalles", mat("flagstone"), smooth=False)
    slab.revolve((0.0, 0.0, 0.0), UP,
                 ((PLAZA_R, 0.0), (PLAZA_R * 0.66, 0.0), (PLAZA_R * 0.33, 0.0), (0.0, 0.0)),
                 segments=96)
    slab.finish(col)
    kerb = Piece("Plateau_Bordure", mat("stone_ruin"))
    count = 118
    for k in range(count):
        angle = 360.0 * k / count
        x, _, z = polar(PLAZA_R + 1.4, angle)
        kerb.box((x, 0.0, z), (2.6, 1.4, 5.0), yaw=angle, bevel=0.2)
    kerb.finish(col)
    gold = Piece("Plateau_Incrustations_Or", mat("gold"))
    for radius, count in ((90.0, 128), (74.0, 112), (57.0, 96), (40.0, 80), (22.0, 56)):
        gold.ring((0.0, 0.1, 0.0), radius, 0.42, count)
    for k in range(16):
        angle = 22.5 * k
        gold.box(polar((24.0 + 88.0) / 2.0, angle, 0.1), (88.0 - 24.0, 0.12, 0.5), yaw=angle)
    gold.finish(col)
    cracks = Piece("Plateau_Fissures", mat("basalt"), smooth=False)
    for _ in range(34):
        x, _, z = polar(rng.uniform(12.0, PLAZA_R - 8.0), rng.uniform(0.0, 360.0), 0.03)
        cracks.box((x, 0.03, z), (rng.uniform(3.0, 9.0), 0.06, 0.25),
                   yaw=rng.uniform(0.0, 180.0))
    cracks.finish(col)


# ------------------------------------------------------------------ ruins
def ruins(col, rng):
    """Fluted columns, broken shafts, arches, banners, rubble and shrubs around the plaza."""
    groups = [Piece(f"Ruines_Piliers_{g + 1}", mat("marble")) for g in range(3)]
    fragments = Piece("Ruines_Fragments", mat("stone_ruin"))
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
    for group in groups:
        group.finish(col)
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
        cloth = Piece(f"Ruines_Banniere_{n + 1}", mat("cloth" if n % 2 == 0 else "burgundy"))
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


def braziers(col):
    """Eight iron braziers with flames around the plaza, each one a warm light in the renders."""
    iron = Piece("Braseros_Fer", mat("iron"))
    fire = Piece("Braseros_Flammes", mat("flame"))
    for k in range(8):
        x, _, z = polar(66.0, 22.5 + 45.0 * k)
        iron.lathe((x, 0.0, z), [(0.0, 0.0), (1.2, 0.0), (0.6, 0.5), (0.45, 1.5), (0.8, 2.6),
                                 (0.0, 2.6)], segments=16)
        iron.lathe((x, 0.0, z), [(0.8, 2.6), (1.4, 2.9), (1.8, 3.3), (1.9, 3.5)], segments=16)
        fire.ellipsoid((x, 4.6, z), (1.7, 1.9, 1.7), steps=6, segments=10)
        fire.ellipsoid((x + 0.3, 5.9, z - 0.2), (1.0, 1.7, 1.0), steps=5, segments=8)
    iron.finish(col)
    fire.finish(col)


def crystals(col, rng):
    """Glowing cyan crystal clusters on the plaza rim and on the rocks of the massif."""
    shards = Piece("Cristaux_Eclats", mat("crystal"), smooth=False)
    spots = []
    for k in range(24):
        x, _, z = polar(PLAZA_R - 3.0, 15.0 * k + rng.uniform(-4.0, 4.0))
        spots.append((x, z))
    while len(spots) < 52:
        x = rng.choice((-1.0, 1.0)) * rng.uniform(130.0, 210.0)
        z = rng.uniform(-170.0, 110.0)
        if math.hypot(x, z) < ISLAND_R - 24.0:
            spots.append((x, z))
    for x, z in spots:
        base_y = top_height(x, z)
        for _ in range(rng.randint(2, 4)):
            shards.crystal((x + rng.uniform(-1.6, 1.6), base_y, z + rng.uniform(-1.6, 1.6)),
                           rng.uniform(2.6, 5.2), rng.uniform(0.55, 0.9),
                           yaw=rng.uniform(0.0, 2.0 * math.pi), lean=rng.uniform(-0.12, 0.12))
    shards.finish(col)


# ------------------------------------------------------------------ dragons
def spline(points, t):
    """Catmull-Rom curve through the points: t = 0 is the first point, t = 1 the last."""
    n = len(points) - 1
    s = min(max(t, 0.0), 1.0) * n
    i = min(int(s), n - 1)
    u = s - i
    p0, p1, p2 = points[max(i - 1, 0)], points[i], points[i + 1]
    p3 = points[min(i + 2, n)]
    return 0.5 * (2.0 * p1 + (p2 - p0) * u
                  + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u
                  + (3.0 * p1 - p0 - 3.0 * p2 + p3) * u * u * u)


def dragon(col, name, control, skull=True):
    """A giant bone dragon lying over the relief: a spine with vertebrae and spines, ribs that
    arch down to the ground, and, with skull=True, an open skull with teeth at the head end."""
    pts = [Vector((x, max(y, top_height(x, z) + 16.0), z)) for x, y, z in control]
    bone, dark = mat("bone"), mat("bone_dark")

    def spine(t):
        return spline(pts, t)

    def tangent(t):
        return (spine(min(t + 0.01, 1.0)) - spine(max(t - 0.01, 0.0))).normalized()

    steps = 60
    body = Piece(f"{name}_Colonne", bone)
    body.tube([tuple(spine(i / steps)) for i in range(steps + 1)],
              [(3.2 if skull else 2.2) - 1.6 * i / steps for i in range(steps + 1)], segments=10)
    body.finish(col)

    count = 24
    vertebrae = Piece(f"{name}_Vertebres", bone)
    spikes = Piece(f"{name}_Epines", dark)
    for i in range(count):
        t = (i + 0.5) / count
        p = spine(t)
        d = tangent(t)
        size = 3.4 - 1.2 * t
        vertebrae.ellipsoid(tuple(p), (size * 1.15, size * 0.8, size),
                            yaw=math.atan2(d.z, d.x), steps=5, segments=10)
        spikes.revolve(tuple(p + UP * (size * 0.6)), UP,
                       ((1.2 - 0.6 * t + 0.2, 0.0), (0.0, 2.4 - 1.0 * t + 0.4)), segments=6)
    vertebrae.finish(col)
    spikes.finish(col)

    ribs = Piece(f"{name}_Cotes", bone)
    for i in range(2, count - 2, 2):
        t = (i + 0.5) / count
        c = spine(t)
        d = tangent(t)
        side = UP.cross(Vector((d.x, 0.0, d.z)).normalized())
        span = (13.0 if skull else 17.0) - 4.0 * t
        for sign in (1.0, -1.0):
            arc = []
            for k in range(7):
                phi = 0.5 * math.pi * k / 6.0
                arc.append(c + UP * (8.0 * math.cos(phi)) + side * (sign * span * math.sin(phi)))
            ground = top_height(arc[-1].x, arc[-1].z) + 1.0
            arc.append(Vector((arc[-1].x, max(ground, arc[-1].y - 16.0), arc[-1].z)))
            ribs.tube([tuple(p) for p in arc], [1.2] * len(arc), segments=6)
    ribs.finish(col)

    if not skull:
        return
    head = spine(0.0)
    back = tangent(0.0)
    fwd = -Vector((back.x, 0.0, back.z)).normalized()   # away from the body
    side = UP.cross(fwd)
    yaw = math.atan2(fwd.z, fwd.x)

    def at(f=0.0, s=0.0, u=0.0):
        return head + fwd * f + side * s + UP * u

    cranium = Piece(f"{name}_Crane", bone)
    cranium.ellipsoid(tuple(at(0.0, 0.0, 2.0)), (15.0, 11.0, 12.0), yaw=yaw, steps=8, segments=16)
    cranium.tube([tuple(at(8.0, 0.0, 1.0)), tuple(at(20.0, 0.0, 0.0)), tuple(at(32.0, 0.0, -1.0))],
                 [7.5, 5.8, 4.0], segments=10)
    cranium.finish(col)

    jaw = Piece(f"{name}_Machoire", bone)
    jaw.tube([tuple(at(10.0, 0.0, -4.0)), tuple(at(24.0, 0.0, -9.0)), tuple(at(35.0, 0.0, -17.0))],
             [4.0, 3.0, 1.8], segments=8)
    jaw.finish(col)

    teeth = Piece(f"{name}_Dents", bone)
    for k in range(9):
        f = 17.0 + 2.2 * k
        upper_base = 1.0 - (f - 8.0) / 12.0 - 4.6          # under the upper snout
        lower_base = -4.0 - 0.52 * (f - 10.0) + 1.5        # on top of the open lower jaw
        for sign in (-1.0, 1.0):
            teeth.crystal(tuple(at(f, sign * 2.6, upper_base)), -3.0, 0.7, yaw=yaw, sides=4)
            teeth.crystal(tuple(at(f, sign * 2.2, lower_base)), 3.0, 0.6, yaw=yaw, sides=4)
    teeth.finish(col)

    sockets = Piece(f"{name}_Orbites", mat("basalt"))
    for sign in (-1.0, 1.0):
        sockets.ellipsoid(tuple(at(7.0, sign * 10.2, 2.5)), (4.2, 3.0, 2.6), yaw=yaw,
                          steps=5, segments=10)
    sockets.finish(col)

    horns = Piece(f"{name}_Cornes", bone)
    for sign in (-1.0, 1.0):
        horns.tube([tuple(at(-6.0, sign * 7.0, 9.0)), tuple(at(-16.0, sign * 13.0, 19.0)),
                    tuple(at(-22.0, sign * 17.0, 31.0))], [3.2, 2.0, 0.4], segments=7)
    horns.finish(col)


def dorsal_arc():
    """Control points of the ribcage arching across the back of the island."""
    points = []
    for angle in (200.0, 222.0, 244.0, 266.0, 288.0, 310.0, 332.0):
        x, _, z = polar(200.0, angle)
        points.append((x, 30.0, z))
    return points


# ------------------------------------------------------------------ edges, towers, aqueduct
def waterfalls(col):
    """Four falls that leave the rim and drop through the clouds."""
    sheets = Piece("Cascades_Nappes", mat("falls"))
    for angle in (18.0, 160.0, 200.0, 342.0):
        x, _, z = polar(ISLAND_R + 3.0, angle)
        top, bottom = SKIRT_Y + 2.0, -132.0
        sheets.sheet((x, (top + bottom) / 2.0, z), 22.0, top - bottom, yaw=angle + 90.0,
                     bulge=1.2, nx=6, ny=24)
    sheets.finish(col)


def towers(col):
    """Six fluted towers standing on the back ridge, each with a crown and a lamp."""
    stone = Piece("Tours_Pierre", mat("stone_ruin"))
    crowns = Piece("Tours_Couronnes", mat("basalt"))
    lamps = Piece("Tours_Lanternes", mat("orb"))
    for k, x in enumerate((-170.0, -110.0, -50.0, 10.0, 70.0, 130.0)):
        z = -176.0 - 12.0 * (k % 2)
        base = top_height(x, z)
        height = 70.0 + 14.0 * (k % 3)
        stone.lathe((x, base + height / 2, z),
                    [(6.8, -height / 2), (5.4, 0.0), (3.6, height / 2 - 6.0), (0.0, height / 2)],
                    segments=14, flutes=10, flute_depth=0.05)
        crowns.cylinder((x, base + height + 2.5, z), 8.0, 5.0, 14)
        lamps.ball((x, base + height + 7.0, z), 3.2, steps=6, segments=12)
    stone.finish(col)
    crowns.finish(col)
    lamps.finish(col)


def aqueduct(col):
    """A two-level aqueduct behind the boutique: fluted piers, round arches and a deck."""
    xs = (-110.0, -70.0, -30.0, 10.0, 50.0, 90.0)
    z = -150.0
    piers = Piece("Aqueduc_Piles", mat("marble"))
    for x in xs:
        base = min(top_height(x, z), 36.0) - 1.0
        piers.cylinder((x, (base + 40.0) / 2.0, z), 4.2, 40.0 - base, 16, flutes=8,
                       flute_depth=0.06)
    piers.finish(col)
    arches = Piece("Aqueduc_Arcades", mat("marble"))
    for x0, x1 in zip(xs, xs[1:]):
        arches.ring(((x0 + x1) / 2.0, 40.0, z), 20.0, 2.6, count=20, arc=(0.0, math.pi),
                    along=(1.0, 0.0, 0.0))
    arches.finish(col)
    deck = Piece("Aqueduc_Tablier", mat("stone_ruin"))
    deck.box(((xs[0] + xs[-1]) / 2.0, 61.5, z), (xs[-1] - xs[0] + 10.0, 3.0, 8.0), bevel=0.3)
    deck.finish(col)


# ------------------------------------------------------------------ vegetation
def vegetation(col, rng):
    """Grass blades on the gentle ground, moss and boulders on the slopes."""
    grass = sample_top(rng, 9000, PLAZA_R + 4.0, ISLAND_R - 16.0, 0.8)
    for n in range(3):
        blades = Piece(f"Vegetation_Herbe_{n + 1}", mat("grass"), smooth=False)
        blades.blades(grass[n * 3000:(n + 1) * 3000], rng, height=(1.2, 2.6),
                      width=(0.3, 0.55), lean=0.35)
        blades.finish(col)
    rocks = sample_top(rng, 40, 120.0, ISLAND_R - 30.0, 1.0)
    for part in range(2):
        stones = Piece(f"Vegetation_Rochers_{part + 1}", mat("stone_rock"))
        for i, (x, y, z) in enumerate(rocks[part * 20:(part + 1) * 20]):
            radius = rng.uniform(3.5, 8.0)
            stones.rock((x, y + radius * 0.2, z), radius, 500 + part * 40 + i, detail=2,
                        roughness=0.3, squash=0.6)
        stones.finish(col)
    mossy = sample_top(rng, 40, 130.0, ISLAND_R - 30.0, 1.2)
    for part in range(2):
        mound = Piece(f"Vegetation_Mousse_{part + 1}", mat("moss"))
        for i, (x, y, z) in enumerate(mossy[part * 20:(part + 1) * 20]):
            radius = rng.uniform(2.5, 5.0)
            mound.rock((x, y + radius * 0.1, z), radius, 700 + part * 40 + i, detail=2,
                       roughness=0.35, squash=0.45)
        mound.finish(col)


# ------------------------------------------------------------------ sky
def sky_layer(col, rng):
    """Clouds around and under the island, and mist at the foot of the falls. Not exported."""
    for i in range(34):
        angle = rng.uniform(0.0, 360.0)
        radius = rng.uniform(280.0, 560.0)
        height = rng.uniform(-260.0, -40.0) if i % 3 else rng.uniform(-30.0, 70.0)
        cx, _, cz = polar(radius, angle)
        cloud = Piece(f"Nuage_{i + 1}", mat("cloud"))
        for _ in range(rng.randint(7, 11)):
            rr = rng.uniform(18.0, 38.0)
            cloud.ellipsoid((cx + rng.uniform(-60.0, 60.0), height + rng.uniform(-6.0, 6.0),
                             cz + rng.uniform(-40.0, 40.0)),
                            (rr, rr * 0.55, rr * 0.8), yaw=rng.uniform(0.0, 2.0 * math.pi),
                            steps=6, segments=10)
        cloud.finish(col)
    for i in range(16):   # cumulus banks high above the island, beyond its rim
        angle = rng.uniform(0.0, 360.0)
        radius = rng.uniform(330.0, 640.0)
        height = rng.uniform(90.0, 230.0)
        cx, _, cz = polar(radius, angle)
        bank = Piece(f"Cumulus_{i + 1}", mat("cloud"))
        for _ in range(rng.randint(9, 13)):
            rr = rng.uniform(26.0, 56.0)
            bank.ellipsoid((cx + rng.uniform(-90.0, 90.0), height + rng.uniform(-10.0, 10.0),
                            cz + rng.uniform(-60.0, 60.0)),
                           (rr, rr * 0.5, rr * 0.8), yaw=rng.uniform(0.0, 2.0 * math.pi),
                           steps=6, segments=10)
        bank.finish(col)
    mist = Piece("Brume_Cascades", mat("cloud"))
    for angle in (18.0, 160.0, 200.0, 342.0):
        x, _, z = polar(ISLAND_R + 6.0, angle, -128.0)
        mist.ellipsoid((x, -128.0, z), (30.0, 12.0, 26.0), yaw=math.radians(angle),
                       steps=6, segments=10)
    mist.finish(col)


def build(root, sky):
    """Builds the island and its decor under `root`, and the clouds under `sky`."""
    rng = random.Random(20260)
    island = K.new_collection("Ile", root)
    island_top(island)
    island_underside(island, rng)
    plateau(K.new_collection("Plateau", root), rng)
    ruins(K.new_collection("Ruines", root), rng)
    braziers(K.new_collection("Braseros", root))
    crystals(K.new_collection("Cristaux", root), rng)
    dragons = K.new_collection("Dragons", root)
    dragon(dragons, "Dragon_Gauche", LEFT_DRAGON)
    dragon(dragons, "Dragon_Droite", RIGHT_DRAGON)
    dragon(dragons, "Arc_Dorsal", dorsal_arc(), skull=False)
    waterfalls(K.new_collection("Cascades", root))
    towers(K.new_collection("Tours", root))
    aqueduct(K.new_collection("Aqueduc", root))
    vegetation(K.new_collection("Vegetation", root), rng)
    sky_layer(sky, rng)
