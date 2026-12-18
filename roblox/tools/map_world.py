"""The outdoor map around the boutique: a ruined stone plaza sunk into a mossy valley, a
ring of broken pillars and arches, braziers, blue crystals, cliffs with waterfalls, giant
bone dragons and distant towers. world() returns the Model nodes for the Map model.

The layout is deterministic (seeded random), so every build gives the same place.
"""

from __future__ import annotations

import math
import random

from place_kit import (
    BASALT_A, BASALT_B, BASALT_C, BONE, BONE_DARK, BURGUNDY, CRYSTAL, DARK_METAL, FLAME_HOT,
    FLAME_MID, GOLD, GRANITE, GRASS_GREEN, ICE, LEAF, MIST, MOSS, NAVY, ORB_BLUE, ROCK_GREEN,
    SLATE_PLAZA, STONE_WHITE, TEX_FIRE, TEX_SMOKE, anchor, ball, bar, cylinder,
    cylinder_between, disc, hoop, lerp, model, particle_emitter, part, point, polar, vlen,
    vsub, vunit, cross,
)

PLAZA_R = 124.0       # radius of the circular plaza (its top is y = 0)
VALLEY_Y = -6.0       # top of the valley floor, 6 studs below the plaza
RING_R = 118.0        # the ring of pillars around the plaza
SPRING_Y = 17.2       # height where the ring arches spring from the pillars
CLIFF_R = 220.0       # centre radius of the cliff segments
CLIFF_SEGMENTS = 48   # 7.5 degrees each
CLIFF_BASE_Y = -12.0
WATER_R = 202.6       # waterfall sheets stand just in front of the cliff face
BROKEN = {3, 9, 15, 21}  # pillar indices that are broken off


def _along(p0, p1):
    """Unit direction from p0 to p1."""
    return vunit(vsub(p1, p0))


def _tangent(degrees):
    """Horizontal unit vector tangent to the ring at this angle."""
    a = math.radians(degrees)
    return (-math.sin(a), 0.0, math.cos(a))


def _radial(degrees):
    a = math.radians(degrees)
    return (math.cos(a), 0.0, math.sin(a))


# ---------------------------------------------------------------- plaza
def plaza():
    parts = [
        disc("Plaza_Slab", 0, 0, VALLEY_Y, 0.0, PLAZA_R, "Slate", SLATE_PLAZA, reflectance=0.04),
    ]
    # Concentric gold inlay rings, flush with the paving.
    for tag, radius, count in (("Outer", 117.5, 72), ("Middle", 96.0, 60), ("Inner", 52.0, 48)):
        parts += hoop(f"Inlay_{tag}", (0, 0.05, 0), radius, (1, 0, 0), (0, 0, 1), count,
                      width=1.2, height=0.12, material="Metal", color=GOLD, reflectance=0.25)
    # Eight radial gold lines from the inner ring to the outer one.
    for k in range(8):
        a = 45.0 * k
        parts.append(bar(f"Inlay_Spoke_{k + 1}", polar(52.0, a, 0.05), polar(117.5, a, 0.05),
                         0.8, 0.12, "Metal", GOLD, reflectance=0.25))
    # Four stair runs down from the plaza rim to the valley floor.
    for run, angle in enumerate((45.0, 135.0, 225.0, 315.0)):
        radial = _radial(angle)
        for k in range(5):
            top = -(k + 1.0)
            r = PLAZA_R + 1.0 + 2.0 * k
            x, _, z = polar(r, angle)
            height = top - VALLEY_Y
            parts.append(part(f"Stair_{run + 1}_{k + 1}", (x, VALLEY_Y + height / 2, z),
                              (2.0, height, 6.0), "Slate", SLATE_PLAZA, reflectance=0.04,
                              right=radial, up=(0, 1, 0)))
    return parts


# -------------------------------------------------------- the ring of ruins
def ring_pillars(rng):
    parts = []
    for k in range(24):
        angle = 15.0 * k
        x, _, z = polar(RING_R, angle)
        broken = k in BROKEN
        top = 7.2 if broken else SPRING_Y
        parts.append(part(f"Pillar_{k:02d}_Base", (x, 0.6, z), (4.4, 1.2, 4.4), "Marble",
                          STONE_WHITE, reflectance=0.1))
        shaft = top - 1.2
        parts.append(cylinder(f"Pillar_{k:02d}_Shaft", (x, 1.2 + shaft / 2, z), "Y", shaft, 3.0,
                              "Marble", STONE_WHITE, reflectance=0.1))
        if broken:
            # Snapped top: a jagged block, and a fragment lying beside the pillar.
            parts.append(part(f"Pillar_{k:02d}_Break", (x, top + 0.5, z), (3.0, 1.0, 2.6),
                              "Marble", STONE_WHITE, reflectance=0.1, right=_tangent(angle),
                              up=(0, 1, 0)))
            fx, _, fz = polar(RING_R - 5.0, angle + 6.0)
            parts.append(part(f"Pillar_{k:02d}_Fragment", (fx, 1.0, fz), (3.6, 2.0, 2.6),
                              "Marble", STONE_WHITE, reflectance=0.1,
                              right=_tangent(angle + 6.0), up=(0, 1, 0)))
        else:
            parts.append(part(f"Pillar_{k:02d}_Capital", (x, SPRING_Y + 0.4, z), (4.0, 0.8, 4.0),
                              "Marble", STONE_WHITE, reflectance=0.1))
    return parts


def ring_arches():
    """Semicircular arches on five of the eight pillar pairs; pairs touching a broken pillar
    are left open, as in the reference."""
    parts = []
    for k in range(0, 24, 3):
        a, c = k, (k + 1) % 24
        if a in BROKEN or c in BROKEN:
            continue
        p0 = polar(RING_R, 15.0 * a, SPRING_Y)
        p1 = polar(RING_R, 15.0 * c, SPRING_Y)
        chord = vlen(vsub(p1, p0))
        centre = lerp(p0, p1, 0.5)
        parts += hoop(f"Arch_{k:02d}", centre, chord / 2, _along(p0, p1), (0, 1, 0), 12,
                      width=2.2, height=2.6, material="Marble", color=STONE_WHITE,
                      start=0.0, end=math.pi, reflectance=0.1)
    return parts


def ring_banners():
    """Navy and burgundy cloth hung on the inner face of six pillars, with gold trim."""
    parts = []
    for n, k in enumerate((2, 6, 10, 14, 18, 22)):
        angle = 15.0 * k
        cloth = NAVY if n % 2 == 0 else BURGUNDY
        radial = _radial(angle)
        tangent = _tangent(angle)
        cx, _, cz = polar(RING_R - 2.0, angle)
        parts.append(part(f"Banner_{n + 1}_Cloth", (cx, 9.5, cz), (2.6, 9.0, 0.2), "Fabric",
                          cloth, right=tangent, up=(0, 1, 0)))
        parts.append(part(f"Banner_{n + 1}_TrimTop", (cx, 14.1, cz), (2.8, 0.3, 0.3), "Metal",
                          GOLD, reflectance=0.25, right=tangent, up=(0, 1, 0)))
        parts.append(part(f"Banner_{n + 1}_TrimBottom", (cx, 4.9, cz), (2.8, 0.3, 0.3), "Metal",
                          GOLD, reflectance=0.25, right=tangent, up=(0, 1, 0)))
        parts.append(cylinder_between(
            f"Banner_{n + 1}_Emblem", (cx - radial[0] * 0.2, 11.0, cz - radial[2] * 0.2),
            (cx + radial[0] * 0.2, 11.0, cz + radial[2] * 0.2), 1.3, "Metal", GOLD,
            reflectance=0.25))
        parts.append(bar(f"Banner_{n + 1}_Bracket", polar(RING_R - 1.4, angle, 13.0),
                         polar(RING_R - 2.0, angle, 13.0), 0.4, 0.4, "Metal", DARK_METAL))
    return parts


def braziers():
    parts = []
    for k in range(8):
        x, _, z = polar(100.0, 22.5 + 45.0 * k)
        tag = f"Brazier_{k + 1}"
        parts.append(cylinder(f"{tag}_Stand", (x, 1.6, z), "Y", 3.2, 1.8, "Granite", GRANITE))
        parts.append(cylinder(f"{tag}_Bowl", (x, 3.5, z), "Y", 0.8, 3.6, "CorrodedMetal",
                              DARK_METAL))
        fire = particle_emitter(
            f"{tag}_Fire", texture=TEX_FIRE, rate=35, lifetime=(0.6, 1.1), speed=(1.5, 3.0),
            spread=(12, 12), accel=(0, 2, 0),
            size=((0, 1.2), (0.6, 2.0), (1, 0.1)),
            transparency=((0, 0.1), (1, 1)),
            color=((0, FLAME_HOT), (0.5, FLAME_MID), (1, (0.85, 0.20, 0.05))),
            light=0.9)
        glow = point(f"{tag}_Light", 2.4, 30, FLAME_MID)
        parts.append(anchor(f"{tag}_Flame", (x, 4.6, z), glow, fire))
    return parts


def ring_debris(rng):
    parts = []
    # Three fallen column drums lying across the plaza, each with a broken block.
    for index, (angle, r, yaw) in enumerate(((58.0, 108.0, 20.0), (212.0, 112.0, 140.0),
                                             (300.0, 92.0, 75.0))):
        x, _, z = polar(r, angle)
        d = (math.cos(math.radians(yaw)), 0.0, math.sin(math.radians(yaw)))
        p0 = (x - d[0] * 5.5, 1.3, z - d[2] * 5.5)
        p1 = (x + d[0] * 5.5, 1.3, z + d[2] * 5.5)
        parts.append(cylinder_between(f"Fallen_Column_{index + 1}", p0, p1, 2.6, "Marble",
                                      STONE_WHITE, reflectance=0.1))
        parts.append(part(f"Fallen_Block_{index + 1}", (x + d[0] * 8.5, 1.0, z + d[2] * 8.5),
                          (3.4, 2.0, 3.4), "Marble", STONE_WHITE, reflectance=0.1, right=d,
                          up=(0, 1, 0)))
    # Rubble heaps on the plaza, scattered in the gaps of the ring.
    for i in range(18):
        angle = rng.uniform(0, 360)
        x, _, z = polar(rng.uniform(108, 121), angle)
        size = (rng.uniform(1.2, 3.0), rng.uniform(0.6, 1.6), rng.uniform(1.2, 2.6))
        parts.append(part(f"Rubble_{i + 1:02d}", (x, size[1] / 2, z), size, "Slate",
                          BASALT_B, right=_tangent(angle + rng.uniform(-30, 30)), up=(0, 1, 0),
                          cast_shadow=False))
    return parts


def ring_dressing(rng):
    """Shrubs and blue crystal clusters between the pillars."""
    parts = []
    for i in range(26):
        x, _, z = polar(rng.uniform(104, 121), rng.uniform(0, 360))
        diameter = rng.uniform(2.6, 4.2)
        parts.append(ball(f"Shrub_{i + 1:02d}", (x, diameter * 0.35, z), diameter, "LeafyGrass",
                          rng.choice((LEAF, MOSS, GRASS_GREEN)), can_collide=False,
                          cast_shadow=False))
    for i, angle in enumerate(range(7, 360, 60)):
        x, _, z = polar(108.0, angle)
        parts += _crystal_cluster(f"Ring_Crystal_{i + 1}", x, z, rng)
    return parts


def _crystal_cluster(name, x, z, rng):
    parts = []
    for k in range(3):
        height = rng.uniform(2.4, 3.8)
        dx, dz = rng.uniform(-1.2, 1.2), rng.uniform(-1.2, 1.2)
        yaw = rng.uniform(0, 180)
        parts.append(part(f"{name}_{k + 1}", (x + dx, height / 2, z + dz),
                          (0.9, height, 0.9), "Neon", CRYSTAL, transparency=0.15,
                          right=_tangent(yaw), up=(0, 1, 0), can_collide=False,
                          cast_shadow=False))
    parts.append(anchor(f"{name}_Glow", (x, 2.0, z), point(f"{name}_Light", 1.2, 14, CRYSTAL)))
    return parts


# ------------------------------------------------------------- the valley
def valley(rng):
    parts = [disc("Valley_Floor", 0, 0, -12.0, VALLEY_Y, 270.0, "Grass", ROCK_GREEN)]
    for i in range(32):
        x, _, z = polar(rng.uniform(132, 262), rng.uniform(0, 360))
        diameter = rng.uniform(2.5, 5.0)
        parts.append(ball(f"Valley_Shrub_{i + 1:02d}", (x, VALLEY_Y + diameter * 0.4, z), diameter,
                          "LeafyGrass", rng.choice((LEAF, MOSS, ROCK_GREEN)),
                          can_collide=False, cast_shadow=False))
    for i in range(8):
        x, _, z = polar(rng.uniform(140, 240), rng.uniform(0, 360))
        parts += _crystal_cluster(f"Valley_Crystal_{i + 1}", x, z, rng)
    for i in range(20):
        x, _, z = polar(rng.uniform(128, 160), rng.uniform(0, 360))
        size = (rng.uniform(1.5, 4.0), rng.uniform(0.8, 2.2), rng.uniform(1.5, 3.5))
        parts.append(part(f"Valley_Rock_{i + 1:02d}", (x, VALLEY_Y + size[1] / 2, z), size,
                          "Basalt", rng.choice((BASALT_A, BASALT_B, BASALT_C)),
                          right=_tangent(rng.uniform(0, 360)), up=(0, 1, 0), cast_shadow=False))
    # Ground mist, drifting low over the valley floor.
    for i, angle in enumerate((30.0, 120.0, 210.0, 300.0)):
        x, _, z = polar(170.0, angle, VALLEY_Y + 1.0)
        mist = particle_emitter(
            f"Valley_Mist_{i + 1}", texture=TEX_SMOKE, rate=5, lifetime=(8, 12),
            speed=(0.5, 1.5), spread=(180, 180), accel=(1.5, 0, 0.5),
            size=((0, 40), (1, 60)), transparency=((0, 0.9), (0.3, 0.78), (1, 1)),
            color=((0, MIST), (1, MIST)), light=0.0)
        parts.append(anchor(f"Valley_Mist_{i + 1}_Anchor", (x, VALLEY_Y + 2.0, z), mist))
    return parts


# ----------------------------------------------------------------- cliffs
def cliffs(rng, tops):
    parts = []
    for i in range(CLIFF_SEGMENTS):
        angle = i * 360.0 / CLIFF_SEGMENTS
        top = tops[i]
        x, _, z = polar(CLIFF_R, angle)
        tangent = _tangent(angle)
        colour = rng.choice((BASALT_A, BASALT_B, BASALT_C))
        parts.append(part(f"Cliff_{i + 1:02d}", (x, (CLIFF_BASE_Y + top) / 2, z),
                          (34.0, top - CLIFF_BASE_Y, 32.0), "Basalt", colour,
                          right=tangent, up=(0, 1, 0)))
        parts.append(part(f"Cliff_{i + 1:02d}_Moss", (x, top + 0.4, z), (34.0, 1.2, 30.0),
                          "Grass", ROCK_GREEN, right=tangent, up=(0, 1, 0),
                          cast_shadow=False))
    for i in range(16):
        x, _, z = polar(rng.uniform(198, 207), rng.uniform(0, 360))
        diameter = rng.uniform(4.0, 9.0)
        parts.append(ball(f"Cliff_Boulder_{i + 1:02d}", (x, CLIFF_BASE_Y + diameter * 0.25, z),
                          diameter, "Basalt", rng.choice((BASALT_A, BASALT_B)),
                          cast_shadow=False))
    return parts


def waterfalls(tops):
    parts = []
    for n, index in enumerate((5, 23, 40)):
        angle = index * 360.0 / CLIFF_SEGMENTS + 3.75
        top = tops[index] - 1.0
        x, _, z = polar(WATER_R, angle)
        height = top - (CLIFF_BASE_Y + 2.0)
        parts.append(part(f"Waterfall_{n + 1}_Sheet", (x, top - height / 2, z), (5.4, height, 0.6),
                          "Glass", ICE, transparency=0.45, reflectance=0.2,
                          right=_tangent(angle), up=(0, 1, 0), can_collide=False,
                          cast_shadow=False))
        source = particle_emitter(
            f"Waterfall_{n + 1}_Mist", texture=TEX_SMOKE, rate=22, lifetime=(1.0, 1.6),
            speed=(0.5, 1.0), spread=(8, 8), accel=(0, -30, 0),
            size=((0, 1.5), (1, 3.0)), transparency=((0, 0.4), (1, 1)),
            color=((0, ICE), (1, MIST)), light=0.0)
        parts.append(anchor(f"Waterfall_{n + 1}_Source", (x, top, z), source))
        splash = particle_emitter(
            f"Waterfall_{n + 1}_Spray", texture=TEX_SMOKE, rate=26, lifetime=(1.5, 2.5),
            speed=(3.0, 7.0), spread=(45, 45), accel=(0, -8, 0),
            size=((0, 4.0), (1, 7.0)), transparency=((0, 0.5), (1, 1)),
            color=((0, ICE), (1, MIST)), light=0.0)
        sx, _, sz = polar(197.0, angle)
        parts.append(anchor(f"Waterfall_{n + 1}_Splash", (sx, VALLEY_Y + 0.5, sz), splash))
        parts.append(disc(f"Waterfall_{n + 1}_Pool", sx, sz, VALLEY_Y - 0.3, VALLEY_Y + 0.2, 7.0,
                          "Glass", ICE, transparency=0.35, reflectance=0.25,
                          can_collide=False, cast_shadow=False))
    return parts


# ---------------------------------------------------------------- dragons
def dragon_a(rng):
    """A bone dragon: a spine arcing from the cliff across the valley, ending in a skull that
    hangs over the valley above the plaza."""
    start = polar(206.0, 200.0, 66.0)
    end = polar(150.0, 160.0, 30.0)
    c1 = (start[0] * 0.92, 82.0, start[2] * 0.92)
    c2 = (end[0] * 1.05, 44.0, end[2] * 1.05)

    def spine(t):
        u = 1.0 - t
        return tuple(u ** 3 * start[k] + 3 * u * u * t * c1[k] + 3 * u * t * t * c2[k]
                     + t ** 3 * end[k] for k in range(3))

    def tangent(t):
        lo, hi = max(0.0, t - 0.01), min(1.0, t + 0.01)
        return vunit(vsub(spine(hi), spine(lo)))

    parts = []
    count = 18
    for i in range(count):
        p0, p1 = spine(i / count), spine((i + 1) / count)
        parts.append(bar(f"Dragon_A_Spine_{i + 1:02d}", p0, p1, 1.6, 1.6, "SmoothPlastic", BONE,
                         reflectance=0.05))
        parts.append(ball(f"Dragon_A_Vertebra_{i + 1:02d}", spine((i + 0.5) / count),
                          3.4 - 0.07 * i, "SmoothPlastic", BONE, reflectance=0.05,
                          cast_shadow=False))
    # Seven pairs of ribs, each arching out and down from the spine.
    for i in range(7):
        t0 = 0.12 + 0.1 * i
        size = 9.0 - 0.4 * i
        for side in (1.0, -1.0):
            points = []
            for k in range(6):
                u = k / 5.0
                tt = t0 + 0.05 * u
                tangent_here = tangent(min(tt, 0.99))
                lateral = vunit(cross(tangent_here, (0.0, 1.0, 0.0)))
                s = spine(tt)
                bulge = math.sin(math.pi * u)
                points.append((s[0] + side * lateral[0] * size * bulge,
                               s[1] - 6.0 * bulge,
                               s[2] + side * lateral[2] * size * bulge))
            for k in range(5):
                parts.append(bar(f"Dragon_A_Rib_{i + 1}_{'L' if side > 0 else 'R'}_{k + 1}",
                                 points[k], points[k + 1], 0.7, 0.7, "SmoothPlastic", BONE_DARK,
                                 reflectance=0.05))
    # Skull, facing the direction the spine ends in.
    fwd = tangent(1.0)
    side = vunit(cross(fwd, (0.0, 1.0, 0.0)))
    up = (0.0, 1.0, 0.0)

    def at(base, f_=0.0, s_=0.0, u_=0.0):
        return (base[0] + fwd[0] * f_ + side[0] * s_ + up[0] * u_,
                base[1] + fwd[1] * f_ + side[1] * s_ + up[1] * u_,
                base[2] + fwd[2] * f_ + side[2] * s_ + up[2] * u_)

    parts += [
        ball("Dragon_A_Skull", end, 9.0, "SmoothPlastic", BONE, reflectance=0.05),
        bar("Dragon_A_Snout", at(end, f_=3.0), at(end, f_=13.0, u_=-1.0), 3.2, 3.6,
            "SmoothPlastic", BONE, reflectance=0.05),
        bar("Dragon_A_Jaw", at(end, f_=2.0, u_=-3.0), at(end, f_=11.0, u_=-3.4), 2.4, 2.0,
            "SmoothPlastic", BONE_DARK, reflectance=0.05),
    ]
    for s_ in (-1.0, 1.0):
        tag = "L" if s_ > 0 else "R"
        parts.append(bar(f"Dragon_A_Horn_{tag}", at(end, f_=-2.0, s_=s_ * 2.8),
                         at(end, f_=-7.0, s_=s_ * 5.0, u_=4.5), 1.2, 1.2, "SmoothPlastic", BONE,
                         reflectance=0.05))
        eye = at(end, f_=3.5, s_=s_ * 2.0, u_=1.2)
        parts.append(ball(f"Dragon_A_Eye_{tag}", eye, 1.4, "Neon", FLAME_MID, can_collide=False,
                          cast_shadow=False,
                          children=[point(f"Dragon_A_Eye_{tag}_Light", 1.2, 14, FLAME_MID)]))
    return parts


def dragon_b():
    """Six rib arches spanning from the valley floor up to the cliff face."""
    parts = []
    for n, angle in enumerate((306.0, 315.0, 324.0, 333.0, 342.0, 351.0)):
        a = polar(150.0, angle, VALLEY_Y)
        c = polar(206.0, angle, 40.0)
        pts = []
        for k in range(9):
            u = k / 8.0
            p = lerp(a, c, u)
            pts.append((p[0], p[1] + 18.0 * math.sin(math.pi * u), p[2]))
        for k in range(8):
            parts.append(bar(f"Dragon_B_{n + 1}_Rib_{k + 1}", pts[k], pts[k + 1], 1.6, 1.6,
                             "SmoothPlastic", BONE_DARK, reflectance=0.05))
    return parts


# ----------------------------------------------------------------- towers
def towers(rng):
    parts = []
    for k in range(7):
        x, _, z = polar(262.0, 10.0 + k * (360.0 / 7.0))
        height = rng.uniform(120.0, 165.0)
        tag = f"Tower_{k + 1}"
        parts.append(cylinder(f"{tag}_Shaft", (x, CLIFF_BASE_Y + height / 2, z), "Y",
                              height - CLIFF_BASE_Y, 15.0, "Basalt", BASALT_A))
        parts.append(cylinder(f"{tag}_Crown", (x, CLIFF_BASE_Y + height + 2.5, z), "Y", 5.0,
                              18.0, "Basalt", BASALT_B))
        lantern = point(f"{tag}_Light", 2.0, 60, ORB_BLUE)
        parts.append(ball(f"{tag}_Lantern", (x, CLIFF_BASE_Y + height + 6.5, z), 4.0, "Neon",
                          ORB_BLUE, can_collide=False, cast_shadow=False, children=[lantern]))
    # Clouds far behind the towers.
    for k in range(6):
        x, y, z = polar(340.0, 30.0 + k * 60.0, 120.0 + 8.0 * (k % 3))
        parts.append(ball(f"Cloud_{k + 1}", (x, y, z), 90.0,
                          "SmoothPlastic", (0.95, 0.95, 0.97), transparency=0.35,
                          can_collide=False, cast_shadow=False))
    return parts


# -------------------------------------------------------------- assembly
def world():
    rng = random.Random(20260)
    tops = [rng.uniform(60.0, 92.0) for _ in range(CLIFF_SEGMENTS)]
    return [
        model("Plaza", plaza()),
        model("Ruins", ring_pillars(rng) + ring_arches() + ring_banners() + braziers()
              + ring_debris(rng) + ring_dressing(rng)),
        model("Valley", valley(rng)),
        model("Cliffs", cliffs(rng, tops)),
        model("Waterfalls", waterfalls(tops)),
        model("Dragons", dragon_a(rng) + dragon_b()),
        model("Towers", towers(rng)),
    ]
