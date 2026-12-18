#!/usr/bin/env python3
"""Builds roblox/Armurerie.rbxlx: the hotel lobby and boutique geometry, the
lighting setup, and every Luau script found under roblox/src/.

The place file is written by tools/rbxbuild (Rust, rbx_* crates from Rojo's
ecosystem), so the XML is exactly what Roblox Studio reads and writes.

Usage (from the repository root):
    python3 roblox/tools/build_place.py
"""

from __future__ import annotations

import json
import math
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]  # .../roblox
SRC = ROOT / "src"
BUILD_DIR = ROOT / "build"
RBXBUILD = ROOT / "tools" / "rbxbuild" / "target" / "release" / "rbxbuild"
OUTPUT = ROOT / "Armurerie.rbxlx"

# ---------------------------------------------------------------- palette
CREAM = (0.93, 0.91, 0.87)
STONE_WHITE = (0.95, 0.94, 0.91)
LIMESTONE = (0.88, 0.84, 0.76)
WOOD_DARK = (0.30, 0.19, 0.12)
WOOD_MID = (0.44, 0.29, 0.19)
BRASS = (0.80, 0.63, 0.36)
BURGUNDY = (0.40, 0.09, 0.12)
NAVY = (0.16, 0.22, 0.34)
FABRIC_BEIGE = (0.78, 0.70, 0.60)
GLASS_TINT = (0.80, 0.90, 0.96)
WARM = (1.0, 0.86, 0.62)
DARK = (0.10, 0.08, 0.07)
GOLD_TEXT = (0.95, 0.80, 0.50)
MOSS = (0.22, 0.36, 0.18)
LEAF = (0.30, 0.46, 0.24)
GRANITE = (0.42, 0.30, 0.24)
PEDESTAL = (0.90, 0.88, 0.84)

# ------------------------------------------------- typed property helpers
# Each helper returns the [type, value] pair understood by rbxbuild.


def b(value):
    return ["bool", bool(value)]


def f(value):
    return ["float", float(value)]


def v3(x, y, z):
    return ["vec3", [float(x), float(y), float(z)]]


def col(c):
    return ["color3", [float(c[0]), float(c[1]), float(c[2])]]


def en(enum_name, item):
    return ["enum", enum_name, item]


def text(value):
    return ["string", value]


def udim2(xs, xo, ys, yo):
    return ["udim2", [float(xs), float(xo), float(ys), float(yo)]]


def cross(a, c):
    return (
        a[1] * c[2] - a[2] * c[1],
        a[2] * c[0] - a[0] * c[2],
        a[0] * c[1] - a[1] * c[0],
    )


def cframe(pos, right=(1, 0, 0), up=(0, 1, 0)):
    back = cross(right, up)
    values = [*pos, *right, *up, *back]
    return ["cframe", [float(v) for v in values]]


def node(cls, name=None, props=None, children=None):
    item = {"class": cls}
    if name is not None:
        item["name"] = name
    if props:
        item["props"] = props
    if children:
        item["children"] = children
    return item


# --------------------------------------------------------- part helpers
AXES = {
    "X": ((1, 0, 0), (0, 1, 0)),
    "Y": ((0, 1, 0), (0, 0, 1)),
    "Z": ((0, 0, 1), (0, 1, 0)),
}


def part_props(pos, size, material, color, right, up, reflectance, transparency,
               shape, can_collide, cast_shadow):
    return {
        "Anchored": b(True),
        "CanCollide": b(can_collide),
        "CanQuery": b(can_collide),
        "CastShadow": b(cast_shadow),
        "Size": v3(*size),
        "CFrame": cframe(pos, right, up),
        "Color": col(color),
        "Material": en("Material", material),
        "Reflectance": f(reflectance),
        "Transparency": f(transparency),
        "Shape": en("PartType", shape),
        "TopSurface": en("SurfaceType", "Smooth"),
        "BottomSurface": en("SurfaceType", "Smooth"),
    }


def part(name, pos, size, material="SmoothPlastic", color=(0.8, 0.8, 0.8), *,
         right=(1, 0, 0), up=(0, 1, 0), reflectance=0.0, transparency=0.0,
         shape="Block", can_collide=True, cast_shadow=True, children=None):
    props = part_props(pos, size, material, color, right, up, reflectance,
                       transparency, shape, can_collide, cast_shadow)
    return node("Part", name, props, children)


def cylinder(name, pos, axis, length, diameter, material, color, **kwargs):
    right, up = AXES[axis]
    return part(name, pos, (length, diameter, diameter), material, color,
                right=right, up=up, shape="Cylinder", **kwargs)


def ball(name, pos, diameter, material, color, **kwargs):
    return part(name, pos, (diameter, diameter, diameter), material, color,
                shape="Ball", **kwargs)


def spot(name, brightness, range_, angle, color=WARM):
    return node("SpotLight", name, {
        "Brightness": f(brightness),
        "Range": f(range_),
        "Angle": f(angle),
        "Color": col(color),
        "Face": en("NormalId", "Left"),  # the disc's local X axis is world Y: Left = -X = down
        "Shadows": b(False),
        "Enabled": b(True),
    })


def point(name, brightness, range_, color=WARM):
    return node("PointLight", name, {
        "Brightness": f(brightness),
        "Range": f(range_),
        "Color": col(color),
        "Shadows": b(False),
        "Enabled": b(True),
    })


def sign(name, face, label, text_color=GOLD_TEXT, background=DARK):
    """A SurfaceGui with one centred, auto-sized label (nameplates and signs)."""
    label_node = node("TextLabel", "Label", {
        "BackgroundColor3": col(background),
        "BackgroundTransparency": f(0.0),
        "Position": udim2(0, 0, 0, 0),
        "Size": udim2(1, 0, 1, 0),
        "Text": text(label),
        "TextColor3": col(text_color),
        "TextScaled": b(True),
        "TextWrapped": b(True),
        "Font": en("Font", "GothamBold"),
        "TextXAlignment": en("TextXAlignment", "Center"),
        "TextYAlignment": en("TextYAlignment", "Center"),
    })
    return node("SurfaceGui", name, {"Face": en("NormalId", face)}, [label_node])


# ------------------------------------------------------------- the lobby
HALL_X = 70.0      # half width of the hall (inner faces at x = +/-70)
HALL_Z = 52.0      # half depth (inner faces at z = +/-52)
WALL_H = 30.0


def structure():
    parts = []
    # Floor: polished marble, reflective enough to read as "sol brillant".
    parts.append(part("Floor_Marble", (0, -0.5, 0), (140, 1, 104), "Marble", CREAM,
                      reflectance=0.22))
    # Brass inlay around the floor perimeter.
    parts += [
        part("Inlay_West", (-68.8, 0.08, 0), (0.5, 0.16, 102), "Metal", BRASS, reflectance=0.25),
        part("Inlay_East", (68.8, 0.08, 0), (0.5, 0.16, 102), "Metal", BRASS, reflectance=0.25),
        part("Inlay_Back", (0, 0.08, -50.8), (136, 0.16, 0.5), "Metal", BRASS, reflectance=0.25),
        part("Inlay_Front_L", (-39.5, 0.08, 50.8), (58, 0.16, 0.5), "Metal", BRASS, reflectance=0.25),
        part("Inlay_Front_R", (39.5, 0.08, 50.8), (58, 0.16, 0.5), "Metal", BRASS, reflectance=0.25),
    ]
    # Walls: limestone, with the entrance opening (x between -9 and 9) in the front wall.
    parts += [
        part("Wall_West", (-70.5, 15, 0), (1, WALL_H, 104), "Limestone", LIMESTONE),
        part("Wall_East", (70.5, 15, 0), (1, WALL_H, 104), "Limestone", LIMESTONE),
        part("Wall_Back", (0, 15, -52.5), (142, WALL_H, 1), "Limestone", LIMESTONE),
        part("Wall_Front_L", (-39.5, 15, 52.5), (61, WALL_H, 1), "Limestone", LIMESTONE),
        part("Wall_Front_R", (39.5, 15, 52.5), (61, WALL_H, 1), "Limestone", LIMESTONE),
        part("Wall_Door_Lintel", (0, 26.5, 52.5), (18, 7, 1), "Limestone", LIMESTONE),
    ]
    # Wood wainscot to waist height.
    parts += [
        part("Wainscot_West", (-69.8, 2, 0), (0.4, 4, 103), "WoodPlanks", WOOD_MID, reflectance=0.05),
        part("Wainscot_East", (69.8, 2, 0), (0.4, 4, 103), "WoodPlanks", WOOD_MID, reflectance=0.05),
        part("Wainscot_Back", (0, 2, -51.8), (138, 4, 0.4), "WoodPlanks", WOOD_MID, reflectance=0.05),
        part("Wainscot_Front_L", (-39.5, 2, 51.8), (61, 4, 0.4), "WoodPlanks", WOOD_MID, reflectance=0.05),
        part("Wainscot_Front_R", (39.5, 2, 51.8), (61, 4, 0.4), "WoodPlanks", WOOD_MID, reflectance=0.05),
    ]
    # Crown mouldings where wall meets ceiling.
    parts += [
        part("Crown_West", (-69.55, 28.6, 0), (0.9, 1.2, 104), "Marble", STONE_WHITE),
        part("Crown_East", (69.55, 28.6, 0), (0.9, 1.2, 104), "Marble", STONE_WHITE),
        part("Crown_Back", (0, 28.6, -51.55), (140, 1.2, 0.9), "Marble", STONE_WHITE),
        part("Crown_Front_L", (-39.5, 28.6, 51.55), (61, 1.2, 0.9), "Marble", STONE_WHITE),
        part("Crown_Front_R", (39.5, 28.6, 51.55), (61, 1.2, 0.9), "Marble", STONE_WHITE),
    ]
    # Ceiling and coffered beams.
    parts.append(part("Ceiling", (0, 30.5, 0), (140, 1, 104), "Limestone", LIMESTONE))
    for z in (-40, -20, 0, 20, 40):
        parts.append(part(f"Beam_X_{z}", (0, 29.2, z), (140, 1.2, 1.2), "Wood", WOOD_DARK))
    for x in (-60, -40, -20, 0, 20, 40, 60):
        parts.append(part(f"Beam_Z_{x}", (x, 29.2, 0), (1.2, 1.2, 104), "Wood", WOOD_DARK))
    return parts


def columns():
    """Stone columns: a colonnade along both long walls and two at the door."""
    parts = []
    positions = [(-63.5, z) for z in (-40, -20, 0, 20, 40)]
    positions += [(63.5, z) for z in (-40, -20, 0, 20, 40)]
    positions += [(-12, 44), (12, 44)]
    for index, (x, z) in enumerate(positions):
        tag = f"{index + 1:02d}"
        parts.append(cylinder(f"Column_{tag}_Shaft", (x, 14, z), "Y", 24, 3.0,
                              "Marble", STONE_WHITE, reflectance=0.12))
        parts.append(part(f"Column_{tag}_Base", (x, 1, z), (4.2, 2, 4.2), "Marble", STONE_WHITE,
                          reflectance=0.12))
        parts.append(part(f"Column_{tag}_Capital", (x, 27.1, z), (4.4, 2.2, 4.4), "Marble",
                          STONE_WHITE, reflectance=0.12))
    return parts


def reception():
    """Hotel reception desk with a backdrop and a brass nameplate."""
    parts = [
        part("Reception_Desk", (-40, 1.75, 28), (18, 3.5, 4), "WoodPlanks", WOOD_DARK,
             reflectance=0.05),
        part("Reception_Top", (-40, 3.7, 28), (18.6, 0.4, 4.6), "Marble", STONE_WHITE,
             reflectance=0.2),
        part("Reception_Backdrop", (-40, 5, 22.5), (22, 10, 0.8), "WoodPlanks", WOOD_MID,
             children=[sign("ReceptionSign", "Back", "RECEPTION")]),
    ]
    return parts


def lounge():
    """Sofas, armchair, coffee table, rug and potted plants near the entrance."""
    parts = [
        part("Lounge_Rug", (44, 0.06, 32), (24, 0.12, 18), "Fabric", FABRIC_BEIGE),
        part("Sofa_Base", (44, 1.2, 37), (12, 2.4, 4.4), "Fabric", NAVY),
        part("Sofa_Seat", (44, 2.8, 36.8), (11.4, 0.8, 3.8), "Fabric", NAVY),
        part("Sofa_Back", (44, 2.8, 39.0), (12, 5.6, 1.0), "Fabric", NAVY),
        part("Coffee_Table_Top", (44, 2.2, 32), (6, 0.5, 3), "Marble", STONE_WHITE, reflectance=0.2),
        part("Coffee_Table_Base", (44, 0.9, 32), (4, 1.8, 2), "Wood", WOOD_DARK),
        part("Armchair_Seat", (56, 1.1, 30), (4, 2.2, 4), "Fabric", BURGUNDY),
        part("Armchair_Back", (57.5, 2.0, 30), (1, 4, 4), "Fabric", BURGUNDY),
        part("Armchair_Arm_N", (56, 2.6, 28.2), (4, 1.2, 0.8), "Fabric", BURGUNDY),
        part("Armchair_Arm_S", (56, 2.6, 31.8), (4, 1.2, 0.8), "Fabric", BURGUNDY),
    ]
    for index, (x, z) in enumerate([(-62, 44), (62, 44), (30, 46)]):
        tag = f"Plant_{index + 1}"
        parts.append(cylinder(f"{tag}_Pot", (x, 1.3, z), "Y", 2.6, 2.6, "Granite", GRANITE))
        parts.append(ball(f"{tag}_Foliage", (x, 4.4, z), 3.6, "LeafyGrass", LEAF))
        parts.append(ball(f"{tag}_Foliage2", (x + 0.8, 5.6, z - 0.3), 2.4, "Grass", MOSS,
                          cast_shadow=False))
    return parts


def chandelier(name, cx, cz):
    """Hanging chandelier: rod, gold ring, bulbs, crystal drops and a warm light."""
    parts = [
        cylinder(f"{name}_Rod", (cx, 25.2, cz), "Y", 6.8, 0.3, "Metal", BRASS,
                 can_collide=False, cast_shadow=False),
        cylinder(f"{name}_Ring", (cx, 21.0, cz), "Y", 0.35, 5.0, "Metal", BRASS,
                 reflectance=0.3, can_collide=False),
    ]
    hub_light = point(f"{name}_Light", 1.4, 26)
    parts.append(ball(f"{name}_Hub", (cx, 21.4, cz), 1.0, "Neon", WARM,
                      can_collide=False, cast_shadow=False, children=[hub_light]))
    for k in range(6):
        angle = k * math.pi / 3
        bx, bz = cx + 2.2 * math.cos(angle), cz + 2.2 * math.sin(angle)
        parts.append(ball(f"{name}_Bulb_{k + 1}", (bx, 21.6, bz), 0.9, "Neon", WARM,
                          can_collide=False, cast_shadow=False))
        dx, dz = cx + 2.6 * math.cos(angle), cz + 2.6 * math.sin(angle)
        parts.append(ball(f"{name}_Drop_{k + 1}", (dx, 20.2, dz), 0.7, "Glass",
                          (0.92, 0.95, 1.0), transparency=0.25, can_collide=False,
                          cast_shadow=False))
    return parts


def wall_sconces():
    parts = []
    for side, x in (("West", -69.2), ("East", 69.2)):
        for z in (-30, 30):
            tag = f"Sconce_{side}_{z}".replace("-", "N")
            parts.append(part(f"{tag}_Arm", (x, 14, z), (0.6, 2.4, 0.6), "Metal", BRASS,
                              reflectance=0.3, can_collide=False))
            bulb_light = point(f"{tag}_Light", 0.9, 14)
            parts.append(ball(f"{tag}_Bulb", (x + (0.6 if x < 0 else -0.6), 14.8, z), 1.0,
                              "Neon", WARM, can_collide=False, cast_shadow=False,
                              children=[bulb_light]))
    return parts


def grand_staircase():
    """Twelve solid steps up to a landing in the back-right corner, with posts."""
    parts = []
    for i in range(12):
        top = 0.6 * (i + 1)
        zc = -30 - 1.2 * i - 0.6
        parts.append(part(f"Stair_{i + 1:02d}", (53, top / 2, zc), (14, top, 1.2),
                          "Marble", STONE_WHITE, reflectance=0.15))
        parts.append(part(f"Stair_{i + 1:02d}_Post", (46.2, top + 1.5, zc), (0.4, 3, 0.4),
                          "Metal", BRASS, reflectance=0.3, can_collide=False))
    parts.append(part("Stair_Landing", (53, 3.6, -48.3), (14, 7.2, 7.4), "Marble", STONE_WHITE,
                      reflectance=0.15))
    for z in (-45.5, -47.5, -49.5, -51.5):
        parts.append(part(f"Landing_Post_{z}", (46.2, 8.7, z), (0.4, 3, 0.4), "Metal", BRASS,
                          reflectance=0.3, can_collide=False))
    return parts


def prompt_node(object_text):
    """ProximityPrompt (E) placed on a pedestal; the client reads the slot name from its parent."""
    return node("ProximityPrompt", "Prompt", {
        "ActionText": text("Voir"),
        "ObjectText": text(object_text),
        "KeyboardKeyCode": en("KeyCode", "E"),
        "MaxActivationDistance": f(9.0),
        "RequiresLineOfSight": b(False),
        "HoldDuration": f(0.0),
    })


def showcase(weapon_id, label, side, z):
    """A glass display case on a pedestal. The pedestal is the slot the client uses."""
    sign_face = "Right" if side == "W" else "Left"
    x = -58.0 if side == "W" else 58.0
    facing = 1 if side == "W" else -1
    wall_x = -69.7 if side == "W" else 69.7
    parts = [
        part(f"Showcase_{weapon_id}_Plinth", (x, 0.4, z), (5.4, 0.8, 5.4), "Marble", PEDESTAL,
             reflectance=0.12),
        part(f"WeaponSlot_{weapon_id}", (x, 2.0, z), (3.2, 2.4, 3.2), "Marble", PEDESTAL,
             reflectance=0.12,
             children=([prompt_node(label.split(" - ")[0])]
                       if not weapon_id.startswith("reserve") else [])),
        cylinder(f"PulseRing_{weapon_id}", (x, 3.26, z), "Y", 0.12, 2.9, "Neon", GOLD_TEXT,
                 transparency=0.2, can_collide=False, cast_shadow=False),
        part(f"Showcase_{weapon_id}_Glass", (x, 3.6, z), (4.6, 5.6, 4.6), "Glass", GLASS_TINT,
             transparency=0.72, reflectance=0.05, cast_shadow=False),
    ]
    for dx in (-2.25, 2.25):
        for dz in (-2.25, 2.25):
            parts.append(part(f"Showcase_{weapon_id}_Post", (x + dx, 3.6, z + dz), (0.25, 5.6, 0.25),
                              "Metal", BRASS, reflectance=0.3))
    for dx in (-2.25, 2.25):
        parts.append(part(f"Showcase_{weapon_id}_TopZ", (x + dx, 6.4, z), (0.3, 0.3, 4.8),
                          "Metal", BRASS, reflectance=0.3))
    for dz in (-2.25, 2.25):
        parts.append(part(f"Showcase_{weapon_id}_TopX", (x, 6.4, z + dz), (4.8, 0.3, 0.3),
                          "Metal", BRASS, reflectance=0.3))
    # Nameplate on the front of the plinth, readable from the aisle.
    plate_x = x + facing * 2.8
    parts.append(part(f"Nameplate_{weapon_id}", (plate_x, 0.4, z), (0.2, 0.7, 3.0), "Metal",
                      BRASS, reflectance=0.3,
                      children=[sign(f"Nameplate_{weapon_id}_Gui", sign_face, label)]))
    # Category plate on the wall behind the case.
    parts.append(part(f"CategoryPlate_{weapon_id}", (wall_x, 9.6, z), (0.3, 1.6, 4.4), "Metal",
                      BRASS, reflectance=0.3,
                      children=[sign(f"CategoryPlate_{weapon_id}_Gui", sign_face, label.split(" - ")[0].upper(),
                                     text_color=DARK, background=GOLD_TEXT)]))
    # Hanging lamp with a downward spotlight.
    parts.append(cylinder(f"Lamp_{weapon_id}_Rod", (x, 24.3, z), "Y", 8.6, 0.2, "Metal", BRASS,
                          can_collide=False, cast_shadow=False))
    parts.append(cylinder(f"Lamp_{weapon_id}_Disc", (x, 19.6, z), "Y", 0.4, 1.6, "Neon", WARM,
                          can_collide=False, cast_shadow=False,
                          children=[spot(f"Lamp_{weapon_id}_Spot", 2.6, 22, 40)]))
    return parts


SHOWCASES = [
    # (weapon id, nameplate text, side, z)
    ("sabre_dragon", "Katana Dragon - Sabre", "W", -22),
    ("sabre_glacier", "Katana Glacier - Sabre", "W", -4),
    ("knife_arcane", "Karambit Arcane - Couteau", "W", 14),
    ("pistol_glacier", "Pistolet Glace - Pistolet", "W", 32),
    ("sniper_dragon", "Sniper Dragon - Sniper", "E", -22),
    ("mg_lava", "Prop Lave - Mitrailleuse", "E", -4),  # categorie provisoire
    ("rifle_nature", "Prop Nature - Fusil", "E", 14),  # categorie provisoire
    ("reserve_e", "Emplacement reserve - Bientot", "E", 32),  # pas d'arme : socle vide
]


def crate_altar(crate_id, label, x, z):
    parts = [
        part(f"Altar_{crate_id}_Plinth", (x, 0.6, z), (6, 1.2, 6), "Marble", STONE_WHITE,
             reflectance=0.12),
        part(f"CrateSlot_{crate_id}", (x, 2.2, z), (5, 2.0, 5), "Marble", PEDESTAL,
             reflectance=0.15, children=[prompt_node(label)]),
        cylinder(f"PulseRing_{crate_id}", (x, 3.26, z), "Y", 0.12, 6.2, "Neon", GOLD_TEXT,
                 transparency=0.2, can_collide=False, cast_shadow=False),
        part(f"Chest_{crate_id}_Body", (x, 4.1, z), (4.4, 1.8, 3.0), "Wood", WOOD_MID,
             reflectance=0.04),
        part(f"Chest_{crate_id}_Lid", (x, 5.55, z), (4.5, 0.7, 3.1), "Wood", WOOD_DARK,
             reflectance=0.04),
        part(f"Chest_{crate_id}_BandW", (x - 1.2, 4.1, z), (0.25, 2.0, 3.2), "Metal", BRASS,
             reflectance=0.3),
        part(f"Chest_{crate_id}_BandE", (x + 1.2, 4.1, z), (0.25, 2.0, 3.2), "Metal", BRASS,
             reflectance=0.3),
        part(f"Chest_{crate_id}_Lock", (x, 4.3, z + 1.6), (0.9, 1.0, 0.25), "Metal", BRASS,
             reflectance=0.3),
        part(f"Altar_{crate_id}_Nameplate", (x, 1.2, z + 3.1), (4.2, 0.9, 0.2), "Metal", BRASS,
             reflectance=0.3,
             children=[sign(f"Altar_{crate_id}_Gui", "Back", label)]),
    ]
    parts.append(cylinder(f"Altar_{crate_id}_Rod", (x, 24.3, z), "Y", 8.6, 0.2, "Metal", BRASS,
                          can_collide=False, cast_shadow=False))
    parts.append(cylinder(f"Altar_{crate_id}_Disc", (x, 19.6, z), "Y", 0.4, 1.6, "Neon", WARM,
                          can_collide=False, cast_shadow=False,
                          children=[spot(f"Altar_{crate_id}_Spot", 3.0, 22, 40)]))
    return parts


def entrance_and_signs():
    parts = [
        part("Carpet_Runner", (0, 0.06, 14), (10, 0.12, 74), "Fabric", BURGUNDY),
        part("Hall_Sign", (0, 19, -51.7), (46, 6, 0.6), "Metal", DARK, reflectance=0.2,
             children=[sign("Hall_Sign_Gui", "Back", "ARMURERIE PREMIUM")]),
        node("SpawnLocation", "Spawn", {
            **part_props((0, 0.5, 38), (6, 1, 6), "Plastic", DARK, (1, 0, 0), (0, 1, 0),
                         0.0, 1.0, "Block", True, False),
            "Neutral": b(True),
            "Enabled": b(True),
        }),
    ]
    return parts


def lobby_model():
    children = []
    children += structure()
    children += columns()
    children += reception()
    children += lounge()
    children += grand_staircase()
    children += wall_sconces()
    children += chandelier("Chandelier_Center_Back", 0, -26)
    children += chandelier("Chandelier_Center", 0, 14)
    children += chandelier("Chandelier_Lounge", 44, 32)
    children += entrance_and_signs()
    for weapon_id, label, side, z in SHOWCASES:
        children += showcase(weapon_id, label, side, z)
    children += crate_altar("crate_standard", "COFFRE STANDARD", -16, -26)
    children += crate_altar("crate_prestige", "COFFRE PRESTIGE", 16, -26)
    return node("Model", "Lobby", None, children)


# ------------------------------------------------------ scripts & lighting


def lighting_service():
    props = {
        "Technology": en("Technology", "Future"),
        "Brightness": f(2.0),
        "ClockTime": f(14.0),
        "GeographicLatitude": f(35.0),
        "Ambient": col((0.20, 0.17, 0.15)),
        "OutdoorAmbient": col((0.30, 0.27, 0.24)),
        "EnvironmentDiffuseScale": f(0.6),
        "EnvironmentSpecularScale": f(0.8),
        "GlobalShadows": b(True),
        "ExposureCompensation": f(0.1),
    }
    children = [
        node("Atmosphere", "Atmosphere", {
            "Density": f(0.22),
            "Offset": f(0.1),
            "Color": col((0.87, 0.82, 0.74)),
            "Decay": col((0.45, 0.38, 0.30)),
            "Glare": f(0.15),
            "Haze": f(0.6),
        }),
        node("SunRaysEffect", "SunRays", {
            "Intensity": f(0.04),
            "Spread": f(0.6),
        }),
        node("BloomEffect", "Bloom", {
            "Intensity": f(0.35),
            "Size": f(24.0),
            "Threshold": f(0.95),
        }),
        node("ColorCorrectionEffect", "ColorCorrection", {
            "Brightness": f(0.02),
            "Contrast": f(0.10),
            "Saturation": f(-0.05),
            "TintColor": col((1.0, 0.96, 0.90)),
        }),
    ]
    return node("Lighting", None, props, children)


def script_class(stem):
    if stem.endswith(".server"):
        return "Script", stem[: -len(".server")]
    if stem.endswith(".client"):
        return "LocalScript", stem[: -len(".client")]
    return "ModuleScript", stem


def tree_from_dir(directory: Path):
    """Mirrors a source folder: subfolders become Folders, .lua files become scripts."""
    nodes = []
    if not directory.is_dir():
        return nodes
    for entry in sorted(directory.iterdir()):
        if entry.is_dir():
            nodes.append(node("Folder", entry.name, None, tree_from_dir(entry)))
        elif entry.suffix in (".lua", ".luau"):
            cls, name = script_class(entry.stem)
            source = entry.read_text(encoding="utf-8").replace("\r\n", "\n")
            # ProtectedString is the type Studio uses for script sources (<ProtectedString>).
            nodes.append(node(cls, name, {"Source": ["protectedstring", source]}))
    return nodes


REMOTES = ["GetProfile", "BuyWeapon", "BuyCrate", "OpenCrate", "SelectSkin", "EquipWeapon"]


def gui_root():
    """StarterGui > ArmurerieGui: 'Boutique' button, toast area and the empty ShopRoot that the
    client fills (client/ShopUI.luau). ResetOnSpawn is false so the UI survives respawns."""
    hud = node("Frame", "Hud", {
        "AnchorPoint": ["vec2", [0.5, 1.0]],
        "Position": udim2(0.5, 0, 1.0, -18),
        "Size": udim2(0, 260, 0, 52),
        "BackgroundTransparency": f(1.0),
        "BorderSizePixel": ["int", 0],
    }, [
        node("TextButton", "BoutonBoutique", {
            "Size": udim2(1, 0, 1, 0),
            "BackgroundColor3": col((0.16, 0.12, 0.10)),
            "BorderSizePixel": ["int", 0],
            "Font": en("Font", "GothamBold"),
            "Text": text("Boutique"),
            "TextColor3": col(GOLD_TEXT),
            "TextScaled": b(True),
        }),
    ])
    toasts = node("Frame", "Toasts", {
        "AnchorPoint": ["vec2", [0.5, 0.0]],
        "Position": udim2(0.5, 0, 0, 16),
        "Size": udim2(0, 420, 0, 200),
        "BackgroundTransparency": f(1.0),
        "BorderSizePixel": ["int", 0],
    })
    shop_root = node("Frame", "ShopRoot", {
        "Size": udim2(1, 0, 1, 0),
        "BackgroundColor3": col((0.0, 0.0, 0.0)),
        "BackgroundTransparency": f(0.45),
        "BorderSizePixel": ["int", 0],
        "Visible": b(False),
    })
    return node("StarterGui", None, None, [
        node("ScreenGui", "ArmurerieGui", {"ResetOnSpawn": b(False)}, [hud, toasts, shop_root]),
    ])


def services():
    return [
        node("Workspace", None, None, [lobby_model()]),
        gui_root(),
        lighting_service(),
        node("ReplicatedStorage", None, None, [
            node("Folder", "Shared", None, tree_from_dir(SRC / "shared")),
            node("Folder", "WeaponModels", None, None),
            node("Folder", "Remotes", None, [node("RemoteFunction", name) for name in REMOTES]),
        ]),
        node("ServerScriptService", None, None, [
            node("Folder", "Server", None, tree_from_dir(SRC / "server")),
        ]),
        node("StarterPlayer", None, None, [
            node("StarterPlayerScripts", None, None, [
                node("Folder", "Client", None, tree_from_dir(SRC / "client")),
            ]),
        ]),
    ]


def canonical_script_sources(path: Path) -> int:
    """rbx_xml writes every string-typed value as <string>, including script Source.
    Roblox Studio stores script sources as <ProtectedString name="Source">, so rewrite them."""
    xml = path.read_text(encoding="utf-8")
    pattern = re.compile(r'<string name="Source">(.*?)</string>', re.DOTALL)
    xml, count = pattern.subn(r'<ProtectedString name="Source">\1</ProtectedString>', xml)
    path.write_text(xml, encoding="utf-8")
    return count


def main() -> int:
    if not RBXBUILD.exists():
        print(f"missing {RBXBUILD}: run `cargo build --release` in roblox/tools/rbxbuild",
              file=sys.stderr)
        return 1
    BUILD_DIR.mkdir(parents=True, exist_ok=True)
    spec_path = BUILD_DIR / "place.json"
    spec_path.write_text(json.dumps({"services": services()}, ensure_ascii=False, indent=1),
                         encoding="utf-8")
    subprocess.run([str(RBXBUILD), "build", str(spec_path), str(OUTPUT)], check=True)
    count = canonical_script_sources(OUTPUT)
    print(f"script sources written as <ProtectedString>: {count}")
    subprocess.run([str(RBXBUILD), "verify", str(OUTPUT)], check=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
