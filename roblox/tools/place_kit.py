"""Building blocks for the Armurerie map generators (map_world.py, map_boutique.py).

Each helper returns a plain dict in the node format read by tools/rbxbuild:
{"class", "name", "props", "children"}. Units are studs, +Y is up, and part
positions are centres. Typed values use the [type, value] pairs documented in
rbxbuild/src/main.rs.
"""

from __future__ import annotations

import math

# ---------------------------------------------------------------- palette
CREAM = (0.93, 0.91, 0.87)
STONE_WHITE = (0.95, 0.94, 0.91)
LIMESTONE = (0.88, 0.84, 0.76)
SLATE_PLAZA = (0.52, 0.49, 0.45)
BASALT_A = (0.31, 0.30, 0.29)
BASALT_B = (0.37, 0.35, 0.32)
BASALT_C = (0.25, 0.24, 0.24)
GRANITE = (0.42, 0.30, 0.24)
WOOD_DARK = (0.30, 0.19, 0.12)
WOOD_MID = (0.44, 0.29, 0.19)
BRASS = (0.80, 0.63, 0.36)
GOLD = (0.92, 0.72, 0.30)
GOLD_LIGHT = (1.00, 0.86, 0.50)
GOLD_TEXT = (0.95, 0.80, 0.50)
BRONZE = (0.55, 0.38, 0.18)
DARK_METAL = (0.18, 0.16, 0.15)
IRON = (0.40, 0.40, 0.43)
DARK = (0.10, 0.08, 0.07)
NAVY = (0.12, 0.16, 0.30)
BURGUNDY = (0.42, 0.09, 0.13)
PEDESTAL = (0.90, 0.88, 0.84)
GLASS_TINT = (0.80, 0.90, 0.96)
WARM = (1.00, 0.86, 0.62)
MOSS = (0.22, 0.36, 0.18)
LEAF = (0.30, 0.46, 0.24)
ROCK_GREEN = (0.28, 0.36, 0.22)
GRASS_GREEN = (0.32, 0.46, 0.20)
CRYSTAL = (0.45, 0.78, 1.00)
ORB_BLUE = (0.30, 0.62, 1.00)
ICE = (0.70, 0.88, 1.00)
MIST = (0.85, 0.90, 0.95)
FLAME_HOT = (1.00, 0.92, 0.55)
FLAME_MID = (1.00, 0.55, 0.15)
BONE = (0.86, 0.82, 0.72)
BONE_DARK = (0.66, 0.60, 0.50)

TEX_SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
TEX_FIRE = "rbxasset://textures/particles/fire_main.dds"


# ------------------------------------------------------- typed property values
def b(value):
    return ["bool", bool(value)]


def f(value):
    return ["float", float(value)]


def v2(x, y):
    return ["vec2", [float(x), float(y)]]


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


def numrange(lo, hi):
    return ["numberrange", [float(lo), float(hi)]]


def nseq(*points):
    """NumberSequence from (time, value) pairs, envelope 0."""
    flat = []
    for t, value in points:
        flat += [float(t), float(value), 0.0]
    return ["numbersequence", flat]


def cseq(*points):
    """ColorSequence from (time, (r, g, b)) pairs."""
    flat = []
    for t, c in points:
        flat += [float(t), float(c[0]), float(c[1]), float(c[2])]
    return ["colorsequence", flat]


# ------------------------------------------------------------ vector maths
def vadd(a, c):
    return (a[0] + c[0], a[1] + c[1], a[2] + c[2])


def vsub(a, c):
    return (a[0] - c[0], a[1] - c[1], a[2] - c[2])


def vmul(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def vdot(a, c):
    return a[0] * c[0] + a[1] * c[1] + a[2] * c[2]


def vlen(a):
    return math.sqrt(vdot(a, a))


def vunit(a):
    n = vlen(a)
    return (a[0] / n, a[1] / n, a[2] / n)


def cross(a, c):
    return (
        a[1] * c[2] - a[2] * c[1],
        a[2] * c[0] - a[0] * c[2],
        a[0] * c[1] - a[1] * c[0],
    )


def lerp(a, c, t):
    return vadd(vmul(a, 1 - t), vmul(c, t))


def polar(r, degrees, y=0.0):
    """Point at radius r and angle in degrees on the ground plane (x = cos, z = sin)."""
    a = math.radians(degrees)
    return (r * math.cos(a), y, r * math.sin(a))


def side_up(d):
    """A unit vector perpendicular to the unit vector d, preferring world +Y."""
    hint = (0.0, 1.0, 0.0) if abs(d[1]) < 0.9 else (1.0, 0.0, 0.0)
    return vunit(vsub(hint, vmul(d, vdot(hint, d))))


# ------------------------------------------------------------- node format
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


def model(name, children):
    return node("Model", name, None, children)


# ---------------------------------------------------------------- parts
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
    """A cylinder whose axis is the given world axis ("X", "Y" or "Z"); length is along it."""
    right, up = AXES[axis]
    return part(name, pos, (length, diameter, diameter), material, color,
                right=right, up=up, shape="Cylinder", **kwargs)


def cylinder_between(name, p0, p1, diameter, material, color, **kwargs):
    """A cylinder spanning p0 to p1 (pipes, spokes, pillar shafts that lean)."""
    d = vunit(vsub(p1, p0))
    return part(name, lerp(p0, p1, 0.5), (vlen(vsub(p1, p0)), diameter, diameter), material,
                color, right=d, up=side_up(d), shape="Cylinder", **kwargs)


def ball(name, pos, diameter, material, color, **kwargs):
    return part(name, pos, (diameter, diameter, diameter), material, color,
                shape="Ball", **kwargs)


def disc(name, cx, cz, base_y, top_y, radius, material, color, **kwargs):
    """A round slab (vertical cylinder) with its centre at (cx, cz)."""
    return cylinder(name, (cx, (base_y + top_y) / 2, cz), "Y", top_y - base_y, 2 * radius,
                    material, color, **kwargs)


def bar(name, p0, p1, thickness, height, material, color, **kwargs):
    """A box from p0 to p1. Its length follows the segment; `height` is across it upward
    and `thickness` is across it sideways."""
    d = vunit(vsub(p1, p0))
    return part(name, lerp(p0, p1, 0.5), (vlen(vsub(p1, p0)), height, thickness), material,
                color, right=d, up=side_up(d), **kwargs)


def hoop(prefix, centre, radius, e1, e2, count, *, width, height, material, color,
         start=0.0, end=2 * math.pi, **kwargs):
    """Blocks along an arc of a circle lying in the plane spanned by unit vectors e1 and e2.
    `width` is each block's size along the radius, `height` its size along the plane normal.
    The arc runs from `start` to `end` radians, measured from e1 towards e2."""
    normal = vunit(cross(e1, e2))
    step = (end - start) / count
    chord = radius * step * 1.12
    parts = []
    for k in range(count):
        mid = start + (k + 0.5) * step
        radial = vadd(vmul(e1, math.cos(mid)), vmul(e2, math.sin(mid)))
        tangent = vadd(vmul(e1, -math.sin(mid)), vmul(e2, math.cos(mid)))
        pos = vadd(centre, vmul(radial, radius))
        parts.append(part(f"{prefix}_{k + 1:02d}", pos, (chord, height, width), material, color,
                          right=tangent, up=normal, **kwargs))
    return parts


def anchor(name, pos, *children):
    """An invisible, non-colliding carrier for lights and particle emitters."""
    return part(name, pos, (1, 1, 1), "SmoothPlastic", (1, 1, 1), transparency=1.0,
                can_collide=False, cast_shadow=False, children=list(children))


# ------------------------------------------------------------ lights & FX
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


def particle_emitter(name, *, texture, rate, lifetime, speed, spread=(0.0, 0.0),
                     accel=(0.0, 0.0, 0.0), size=((0, 0.6), (1, 0.6)),
                     transparency=((0, 0.4), (1, 1)), color=((0, WARM), (1, WARM)),
                     light=0.5, rotation=(0, 0), rot_speed=(0, 0)):
    """ParticleEmitter with textures shipped in the engine (rbxasset://)."""
    return node("ParticleEmitter", name, {
        "Texture": ["content", texture],
        "Enabled": b(True),
        "Rate": f(rate),
        "Lifetime": numrange(*lifetime),
        "Speed": numrange(*speed),
        "SpreadAngle": v2(*spread),
        "Acceleration": v3(*accel),
        "Size": nseq(*size),
        "Transparency": nseq(*transparency),
        "Color": cseq(*color),
        "LightEmission": f(light),
        "Rotation": numrange(*rotation),
        "RotSpeed": numrange(*rot_speed),
    })


# ------------------------------------------------------- signs & prompts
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


def prompt_node(object_text):
    """ProximityPrompt (E) on a slot part; the client reads the slot name from its parent."""
    return node("ProximityPrompt", "Prompt", {
        "ActionText": text("Voir"),
        "ObjectText": text(object_text),
        "KeyboardKeyCode": en("KeyCode", "E"),
        "MaxActivationDistance": f(9.0),
        "RequiresLineOfSight": b(False),
        "HoldDuration": f(0.0),
    })


def spawn_pad(name, x, z):
    """A round SpawnLocation pad at ground level (top surface at y = 0.4)."""
    props = part_props((x, 0.2, z), (0.4, 7.0, 7.0), "Metal", GOLD_LIGHT, (0, 1, 0), (0, 0, 1),
                       0.3, 0.0, "Cylinder", True, False)
    props["Neutral"] = b(True)
    props["Enabled"] = b(True)
    return node("SpawnLocation", name, props)
