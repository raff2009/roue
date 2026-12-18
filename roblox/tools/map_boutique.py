"""The boutique at the centre of the map: a marble pavilion with a colonnade, a golden dome,
and a hall with a raised dais and an orb, eight glass display cases, two crate altars and
the three spawn pads at the foot of the front steps. boutique() returns the child nodes of
the Boutique model. Coordinates: the centre of the pavilion is (0, 0); +Z is the entrance.
"""

from __future__ import annotations

import math

from place_kit import (
    BRASS, BURGUNDY, CRYSTAL, DARK, DARK_METAL, GLASS_TINT, GOLD, GOLD_LIGHT, GOLD_TEXT, GRANITE,
    ICE, IRON, NAVY, ORB_BLUE, PEDESTAL, STONE_WHITE, TEX_SPARKLE, WARM, WOOD_DARK, WOOD_MID,
    anchor, ball, bar, cylinder, cylinder_between, disc, hoop, model, part, particle_emitter,
    point, polar, prompt_node, sign, spawn_pad, spot,
)

FLOOR_Y = 2.0            # marble floor of the pavilion (top of the stylobate)
STYLOBATE_R = 38.0       # base platform
COLUMN_R = 33.0          # colonnade: 16 columns, the gap faces the entrance (+Z)
CEILING_Y = 17.6         # underside of the entablature (the interior ceiling)
ENTABLATURE_TOP = 19.8
DOME_BASE = 22.6         # top of the drum
DOME_R = 23.0
DOME_LEVELS = (0.0, 3.3, 6.5, 9.6, 12.5, 15.4, 18.3, 23.0)  # heights of the dome tiers
SHOWCASE_X = 21.0        # display cases stand this far from the centre, on each side
ALTAR_Z = 18.0

SHOWCASES = [
    # (weapon id, nameplate text, side, z)
    ("sabre_dragon", "Katana Dragon - Sabre", "W", -18.0),
    ("sabre_glacier", "Katana Glacier - Sabre", "W", -6.0),
    ("knife_arcane", "Karambit Arcane - Couteau", "W", 6.0),
    ("pistol_glacier", "Pistolet Glace - Pistolet", "W", 18.0),
    ("sniper_dragon", "Sniper Dragon - Sniper", "E", -18.0),
    ("mg_lava", "Prop Lave - Mitrailleuse", "E", -6.0),  # categorie provisoire
    ("rifle_nature", "Prop Nature - Fusil", "E", 6.0),  # categorie provisoire
    ("reserve_e", "Emplacement reserve - Bientot", "E", 18.0),  # pas d'arme : socle vide
]

ALTARS = [
    # (crate id, prompt text, x)
    ("crate_standard", "COFFRE STANDARD", -12.0),
    ("crate_prestige", "COFFRE PRESTIGE", 12.0),
]


# ------------------------------------------------------------- the pavilion
def stylobate():
    parts = [disc("Stylobate", 0, 0, 0.0, FLOOR_Y, STYLOBATE_R, "Marble", STONE_WHITE,
                  reflectance=0.15)]
    parts += hoop("Stylobate_Rim", (0, FLOOR_Y + 0.04, 0), STYLOBATE_R + 0.1, (1, 0, 0), (0, 0, 1),
                  72, width=0.6, height=0.12, material="Metal", color=GOLD, reflectance=0.25)
    # Three shallow treads down to the plaza, twelve studs wide.
    for i, (z, top) in enumerate(((38.8, 1.5), (40.4, 1.0), (42.0, 0.5))):
        parts.append(part(f"Tread_{i + 1}", (0, top / 2, z), (12.0, top, 1.6), "Marble",
                          STONE_WHITE, reflectance=0.15))
    return parts


def columns():
    parts = []
    for k in range(16):
        x, _, z = polar(COLUMN_R, (k + 0.5) * 22.5)
        tag = f"Column_{k + 1:02d}"
        parts.append(part(f"{tag}_Base", (x, 2.6, z), (3.6, 1.2, 3.6), "Marble", STONE_WHITE,
                          reflectance=0.12))
        parts.append(cylinder(f"{tag}_Shaft", (x, 9.8, z), "Y", 13.2, 2.4, "Marble", STONE_WHITE,
                              reflectance=0.12))
        parts.append(cylinder(f"{tag}_Collar", (x, 15.9, z), "Y", 0.5, 2.8, "Metal", GOLD,
                              reflectance=0.25))
        parts.append(part(f"{tag}_Capital", (x, 17.0, z), (3.8, 1.2, 3.8), "Marble", STONE_WHITE,
                          reflectance=0.12))
    return parts


def crown():
    """Entablature, gold frieze, drum, tiered dome, finial and the two BOUTIQUE fascias."""
    parts = [disc("Entablature", 0, 0, CEILING_Y, ENTABLATURE_TOP, 35.2, "Marble", STONE_WHITE,
                  reflectance=0.1)]
    parts += hoop("Frieze", (0, 18.7, 0), 35.1, (1, 0, 0), (0, 0, 1), 72, width=0.6, height=2.0,
                  material="Metal", color=GOLD, reflectance=0.25)
    parts.append(cylinder("Drum", (0, (ENTABLATURE_TOP + DOME_BASE) / 2, 0), "Y",
                          DOME_BASE - ENTABLATURE_TOP, 2 * DOME_R, "Marble", STONE_WHITE,
                          reflectance=0.1))
    for i in range(7):
        h0, h1 = DOME_LEVELS[i], DOME_LEVELS[i + 1]
        # Each tier's bottom rim lies on the dome profile, so the tiers step inwards.
        radius = math.sqrt(DOME_R ** 2 - h0 ** 2)
        parts.append(cylinder(f"Dome_{i + 1}", (0, DOME_BASE + (h0 + h1) / 2, 0), "Y", h1 - h0,
                              2 * radius, "Metal", GOLD, reflectance=0.2, can_collide=False))
    top = DOME_BASE + DOME_R
    parts.append(cylinder("Dome_Cap", (0, top + 0.3, 0), "Y", 0.6, 8.0, "Metal", GOLD,
                          reflectance=0.2))
    parts.append(cylinder("Finial", (0, top + 2.3, 0), "Y", 4.0, 0.9, "Metal", GOLD,
                          reflectance=0.25))
    crown_light = point("Finial_Light", 2.0, 40, GOLD_LIGHT)
    parts.append(ball("Finial_Crown", (0, top + 5.0, 0), 1.8, "Neon", GOLD_LIGHT,
                      can_collide=False, cast_shadow=False, children=[crown_light]))
    # The fascia faces the viewer: SurfaceGui "Back" is +Z, "Front" is -Z.
    parts.append(part("Fascia_Front", (0, 18.7, 35.5), (16.0, 3.4, 0.5), "Metal", DARK,
                      reflectance=0.2,
                      children=[sign("Fascia_Front_Gui", "Back", "BOUTIQUE")]))
    parts.append(part("Fascia_Rear", (0, 18.7, -35.5), (16.0, 3.4, 0.5), "Metal", DARK,
                      reflectance=0.2,
                      children=[sign("Fascia_Rear_Gui", "Front", "BOUTIQUE")]))
    return parts


# ------------------------------------------------------------ the hall
def hall_floor():
    parts = []
    for tag, radius, count in (("Outer", 30.0, 72), ("Middle", 15.0, 48), ("Inner", 8.0, 32)):
        parts += hoop(f"Floor_Ring_{tag}", (0, FLOOR_Y + 0.08, 0), radius, (1, 0, 0), (0, 0, 1),
                      count, width=0.5, height=0.16, material="Metal", color=GOLD,
                      reflectance=0.3)
    parts.append(disc("Floor_Medallion", 0, 0, FLOOR_Y, FLOOR_Y + 0.05, 4.0, "Marble",
                      GOLD_LIGHT, reflectance=0.3))
    return parts


def dais():
    """Six steps up to a raised dais at the back, with a pedestal holding a blue orb inside
    three gold armillary rings."""
    parts = []
    for i in range(6):
        z_front = -12.5 - 1.25 * i
        top = FLOOR_Y + (i + 1) * (4.0 / 6.0)
        parts.append(part(f"Dais_Step_{i + 1}", (0, top / 2, z_front - 0.625), (12.0, top, 1.25),
                          "Marble", STONE_WHITE, reflectance=0.15))
    parts.append(part("Dais_Block", (0, 3.0, -24.25), (14.0, 6.0, 8.5), "Marble", STONE_WHITE,
                      reflectance=0.15))
    parts.append(cylinder("Orb_Pedestal", (0, 7.75, -24.5), "Y", 3.5, 4.0, "Marble", PEDESTAL,
                          reflectance=0.12))
    parts.append(cylinder("Orb_Collar", (0, 9.6, -24.5), "Y", 0.4, 4.4, "Metal", GOLD,
                          reflectance=0.25))
    parts.append(ball("Orb_Core", (0, 12.0, -24.5), 3.0, "Neon", ORB_BLUE, can_collide=False,
                      cast_shadow=False, children=[point("Orb_Light", 3.0, 30, ORB_BLUE)]))
    parts.append(ball("Orb_Shell", (0, 12.0, -24.5), 4.4, "Glass", ICE, transparency=0.7,
                      can_collide=False, cast_shadow=False))
    centre = (0.0, 12.0, -24.5)
    for tag, e1, e2 in (("XY", (1, 0, 0), (0, 1, 0)), ("YZ", (0, 1, 0), (0, 0, 1)),
                        ("Tilt", (0.7071, 0, 0.7071), (0, 1, 0))):
        parts += hoop(f"Armillary_{tag}", centre, 3.0, e1, e2, 18, width=0.35, height=0.35,
                      material="Metal", color=GOLD, reflectance=0.3)
    return parts


def statues():
    """Two armoured statues on plinths beside the dais stairs."""
    parts = []
    for side, x in (("W", -9.5), ("E", 9.5)):
        z = -16.0
        tag = f"Statue_{side}"
        parts += [
            part(f"{tag}_Plinth", (x, 2.8, z), (2.8, 1.6, 2.8), "Granite", GRANITE),
            part(f"{tag}_Torso", (x, 5.1, z), (2.4, 3.0, 1.8), "Metal", IRON, reflectance=0.2),
            ball(f"{tag}_PauldronW", (x - 1.5, 6.4, z), 1.6, "Metal", IRON, reflectance=0.2),
            ball(f"{tag}_PauldronE", (x + 1.5, 6.4, z), 1.6, "Metal", IRON, reflectance=0.2),
            ball(f"{tag}_Head", (x, 7.5, z), 1.8, "Metal", IRON, reflectance=0.2),
            part(f"{tag}_Helm", (x, 8.9, z), (2.0, 1.2, 2.0), "Metal", IRON, reflectance=0.2),
            part(f"{tag}_Crest", (x, 9.9, z), (0.3, 1.2, 1.4), "Metal", GOLD, reflectance=0.25),
        ]
    return parts


def chandelier(name, cx, cz, radius, ring_y=14.0):
    """Hanging from the ceiling: rod, gold ring, bulbs, crystal drops, a warm light and
    a slow drift of gold motes."""
    parts = [cylinder(f"{name}_Rod", (cx, (CEILING_Y + ring_y + 0.4) / 2, cz), "Y",
                      CEILING_Y - ring_y - 0.4, 0.3, "Metal", BRASS, can_collide=False,
                      cast_shadow=False)]
    parts += hoop(f"{name}_Ring", (cx, ring_y, cz), radius, (1, 0, 0), (0, 0, 1), 24,
                  width=0.3, height=0.3, material="Metal", color=GOLD, reflectance=0.3)
    for k in range(6):
        a = k * math.pi / 3
        parts.append(ball(f"{name}_Bulb_{k + 1}",
                          (cx + radius * math.cos(a), ring_y + 0.25, cz + radius * math.sin(a)),
                          0.7, "Neon", WARM, can_collide=False, cast_shadow=False))
        d = radius + 0.4
        parts.append(ball(f"{name}_Drop_{k + 1}",
                          (cx + d * math.cos(a + 0.5), ring_y - 1.2, cz + d * math.sin(a + 0.5)),
                          0.6, "Glass", ICE, transparency=0.25, can_collide=False,
                          cast_shadow=False))
    parts.append(anchor(f"{name}_Hub", (cx, ring_y + 0.4, cz), point(f"{name}_Light", 1.4, 26)))
    motes = particle_emitter(
        f"{name}_Motes_Emitter", texture=TEX_SPARKLE, rate=2, lifetime=(4, 7),
        speed=(0.1, 0.3), spread=(180, 180), size=((0, 0.25), (1, 0.1)),
        transparency=((0, 0.2), (1, 1)), color=((0, GOLD_LIGHT), (1, GOLD_LIGHT)), light=0.8)
    parts.append(anchor(f"{name}_Motes", (cx, 11.5, cz), motes))
    return parts


def hanging_sign():
    """The BOUTIQUE sign over the central floor, on two chains from the ceiling."""
    parts = [part("Hanging_Sign", (0, 12.0, -6.0), (15.0, 3.4, 0.5), "Metal", DARK,
                  reflectance=0.2,
                  children=[sign("Hanging_Sign_Front", "Front", "BOUTIQUE"),
                            sign("Hanging_Sign_Back", "Back", "BOUTIQUE")])]
    for x, tag in ((-5.5, "L"), (5.5, "R")):
        parts.append(cylinder_between(f"Hanging_Chain_{tag}", (x, 13.7, -6.0),
                                      (x, CEILING_Y, -6.0), 0.2, "Metal", DARK_METAL,
                                      can_collide=False, cast_shadow=False))
    return parts


def hall_banners():
    """Navy and burgundy banners on the inner wall, with gold emblems."""
    parts = []
    for n, angle in enumerate((60.0, 120.0, 240.0, 300.0)):
        x, _, z = polar(31.0, angle)
        radial = (x / 31.0, 0.0, z / 31.0)
        tangent = (-radial[2], 0.0, radial[0])
        cloth = NAVY if n % 2 == 0 else BURGUNDY
        parts.append(part(f"Banner_{n + 1}", (x, 11.5, z), (2.4, 10.2, 0.2), "Fabric", cloth,
                          right=tangent, up=(0, 1, 0)))
        parts.append(cylinder_between(
            f"Banner_{n + 1}_Emblem", (x - radial[0] * 0.2, 13.0, z - radial[2] * 0.2),
            (x + radial[0] * 0.2, 13.0, z + radial[2] * 0.2), 1.2, "Metal", GOLD, reflectance=0.25))
    return parts


def hall_lights():
    """Eight soft lights around the hall, out of sight, to light the cases from the side."""
    parts = []
    for k in range(8):
        x, _, z = polar(27.0, 22.5 + 45.0 * k)
        parts.append(anchor(f"Hall_Light_{k + 1}", (x, 10.0, z),
                            point(f"Hall_Light_{k + 1}_Lamp", 1.6, 20)))
    return parts


def crystal_pedestal(n, angle):
    x, _, z = polar(27.0, angle)
    return [
        cylinder(f"Crystal_Pedestal_{n}", (x, FLOOR_Y + 0.9, z), "Y", 1.8, 2.0, "Marble",
                 PEDESTAL, reflectance=0.12),
        part(f"Crystal_{n}", (x, FLOOR_Y + 2.7 + 1.3, z), (1.1, 2.6, 1.1), "Neon", CRYSTAL,
             transparency=0.15, right=(0.7071, 0.0, 0.7071), up=(0, 1, 0), can_collide=False,
             cast_shadow=False,
             children=[point(f"Crystal_{n}_Light", 1.0, 12, CRYSTAL)]),
    ]


# -------------------------------------------------- display cases & altars
def showcase(weapon_id, label, side, z):
    """A glass case on a plinth. WeaponSlot_<id> is the slot the client reads; its prompt is
    what the player presses E on. Nameplate and category plate face into the hall."""
    x = -SHOWCASE_X if side == "W" else SHOWCASE_X
    facing = 1.0 if side == "W" else -1.0
    sign_face = "Right" if side == "W" else "Left"
    wall_x = -24.4 if side == "W" else 24.4
    y0 = FLOOR_Y
    is_reserve = weapon_id.startswith("reserve")
    parts = [
        part(f"Showcase_{weapon_id}_Plinth", (x, y0 + 0.4, z), (5.4, 0.8, 5.4), "Marble",
             PEDESTAL, reflectance=0.12),
        part(f"WeaponSlot_{weapon_id}", (x, y0 + 2.0, z), (3.2, 2.4, 3.2), "Marble", PEDESTAL,
             reflectance=0.12,
             children=[] if is_reserve else [prompt_node(label.split(" - ")[0])]),
        cylinder(f"PulseRing_{weapon_id}", (x, y0 + 3.26, z), "Y", 0.12, 2.9, "Neon", GOLD_TEXT,
                 transparency=0.2, can_collide=False, cast_shadow=False),
        part(f"Showcase_{weapon_id}_Glass", (x, y0 + 3.6, z), (4.6, 5.6, 4.6), "Glass",
             GLASS_TINT, transparency=0.72, reflectance=0.05, cast_shadow=False),
    ]
    for dx in (-2.25, 2.25):
        for dz in (-2.25, 2.25):
            parts.append(part(f"Showcase_{weapon_id}_Post", (x + dx, y0 + 3.6, z + dz),
                              (0.25, 5.6, 0.25), "Metal", BRASS, reflectance=0.3))
    for dx in (-2.25, 2.25):
        parts.append(part(f"Showcase_{weapon_id}_TopZ", (x + dx, y0 + 6.4, z), (0.3, 0.3, 4.8),
                          "Metal", BRASS, reflectance=0.3))
    for dz in (-2.25, 2.25):
        parts.append(part(f"Showcase_{weapon_id}_TopX", (x, y0 + 6.4, z + dz), (4.8, 0.3, 0.3),
                          "Metal", BRASS, reflectance=0.3))
    parts.append(part(f"Nameplate_{weapon_id}", (x + facing * 2.8, y0 + 0.4, z), (0.2, 0.7, 3.0),
                      "Metal", BRASS, reflectance=0.3,
                      children=[sign(f"Nameplate_{weapon_id}_Gui", sign_face, label)]))
    parts.append(part(f"CategoryPlate_{weapon_id}", (wall_x, y0 + 9.6, z), (0.3, 1.6, 4.4),
                      "Metal", BRASS, reflectance=0.3,
                      children=[sign(f"CategoryPlate_{weapon_id}_Gui", sign_face,
                                     label.split(" - ")[0].upper(), text_color=DARK,
                                     background=GOLD_TEXT)]))
    # Lamp hung from the ceiling, with a downward spotlight onto the case.
    parts.append(cylinder(f"Lamp_{weapon_id}_Rod", (x, 16.3, z), "Y", 2.6, 0.2, "Metal", BRASS,
                          can_collide=False, cast_shadow=False))
    parts.append(cylinder(f"Lamp_{weapon_id}_Disc", (x, 14.9, z), "Y", 0.4, 1.6, "Neon", WARM,
                          can_collide=False, cast_shadow=False,
                          children=[spot(f"Lamp_{weapon_id}_Spot", 2.6, 22, 40)]))
    sparkle = particle_emitter(
        f"Showcase_{weapon_id}_Glint", texture=TEX_SPARKLE, rate=2, lifetime=(1.5, 2.5),
        speed=(0.2, 0.5), spread=(180, 180), size=((0, 0.35), (1, 0.15)),
        transparency=((0, 0.0), (1, 1)), color=((0, GOLD_LIGHT), (1, GOLD_TEXT)), light=0.8)
    parts.append(anchor(f"Showcase_{weapon_id}_Glint_Anchor", (x, y0 + 5.0, z), sparkle))
    return parts


def crate_altar(crate_id, label, x, z):
    """A chest on a plinth. CrateSlot_<id> carries the prompt; the chest is the visual."""
    y0 = FLOOR_Y
    parts = [
        part(f"Altar_{crate_id}_Plinth", (x, y0 + 0.6, z), (6.0, 1.2, 6.0), "Marble", STONE_WHITE,
             reflectance=0.12),
        part(f"CrateSlot_{crate_id}", (x, y0 + 2.2, z), (5.0, 2.0, 5.0), "Marble", PEDESTAL,
             reflectance=0.15, children=[prompt_node(label)]),
        cylinder(f"PulseRing_{crate_id}", (x, y0 + 3.26, z), "Y", 0.12, 6.2, "Neon", GOLD_TEXT,
                 transparency=0.2, can_collide=False, cast_shadow=False),
        part(f"Chest_{crate_id}_Body", (x, y0 + 4.1, z), (4.4, 1.8, 3.0), "Wood", WOOD_MID,
             reflectance=0.04),
        part(f"Chest_{crate_id}_Lid", (x, y0 + 5.55, z), (4.5, 0.7, 3.1), "Wood", WOOD_DARK,
             reflectance=0.04),
        part(f"Chest_{crate_id}_BandW", (x - 1.2, y0 + 4.1, z), (0.25, 2.0, 3.2), "Metal", BRASS,
             reflectance=0.3),
        part(f"Chest_{crate_id}_BandE", (x + 1.2, y0 + 4.1, z), (0.25, 2.0, 3.2), "Metal", BRASS,
             reflectance=0.3),
        part(f"Chest_{crate_id}_Lock", (x, y0 + 4.3, z + 1.6), (0.9, 1.0, 0.25), "Metal", BRASS,
             reflectance=0.3),
        part(f"Altar_{crate_id}_Nameplate", (x, y0 + 1.2, z + 3.1), (4.2, 0.9, 0.2), "Metal",
             BRASS, reflectance=0.3,
             children=[sign(f"Altar_{crate_id}_Gui", "Back", label)]),
        cylinder(f"Altar_{crate_id}_Rod", (x, 16.3, z), "Y", 2.6, 0.2, "Metal", BRASS,
                 can_collide=False, cast_shadow=False),
        cylinder(f"Altar_{crate_id}_Disc", (x, 14.9, z), "Y", 0.4, 1.6, "Neon", WARM,
                 can_collide=False, cast_shadow=False,
                 children=[spot(f"Altar_{crate_id}_Spot", 3.0, 22, 40)]),
    ]
    return parts


def front_chest(name, x, z):
    """A large wooden chest in a front corner of the hall (decor only)."""
    return [
        part(f"{name}_Body", (x, 3.0, z), (3.2, 2.0, 2.4), "Wood", WOOD_MID, reflectance=0.04),
        part(f"{name}_Lid", (x, 4.25, z), (3.3, 0.5, 2.5), "Wood", WOOD_DARK, reflectance=0.04),
        part(f"{name}_BandW", (x - 1.0, 3.0, z), (0.25, 2.1, 2.6), "Metal", BRASS, reflectance=0.3),
        part(f"{name}_BandE", (x + 1.0, 3.0, z), (0.25, 2.1, 2.6), "Metal", BRASS, reflectance=0.3),
    ]


def spawns():
    """Three spawn pads at the foot of the front steps: the boutique is where players arrive."""
    return [
        spawn_pad("Spawn", -8.0, 46.0),
        spawn_pad("Spawn_2", 0.0, 46.0),
        spawn_pad("Spawn_3", 8.0, 46.0),
    ]


# ---------------------------------------------------------------- assembly
def boutique():
    parts = []
    parts += stylobate()
    parts += columns()
    parts += crown()
    parts += hall_floor()
    parts += dais()
    parts += statues()
    parts += chandelier("Chandelier_Centre", 0.0, 0.0, 2.6)
    parts += chandelier("Chandelier_West", -13.0, -2.0, 1.8)
    parts += chandelier("Chandelier_East", 13.0, -2.0, 1.8)
    parts += hanging_sign()
    parts += hall_banners()
    parts += hall_lights()
    for n, angle in enumerate((30.0, 150.0, 210.0, 330.0)):
        parts += crystal_pedestal(n + 1, angle)
    for weapon_id, label, side, z in SHOWCASES:
        parts += showcase(weapon_id, label, side, z)
    for crate_id, label, x in ALTARS:
        parts += crate_altar(crate_id, label, x, ALTAR_Z)
    parts += front_chest("Chest_Front_West", -18.0, 22.0)
    parts += front_chest("Chest_Front_East", 18.0, 22.0)
    parts += spawns()
    return parts


def boutique_model():
    return model("Boutique", boutique())
