"""Modelling helpers for the Armurerie map, run inside Blender (bpy).

Every position is in Roblox studs (X right, Y up, Z toward the entrance), the same numbers as
tools/map_world.py and tools/map_boutique.py. R() converts them to Blender, which is Z up:
(x, y, z) -> (x, -z, y). export_blender_map.py converts them back for Roblox Studio.
"""

import math

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

TRI_LIMIT = 10_000  # keep each mesh well under this; the export reports any object above it
REPORT = []         # (object name, triangle count) for every piece built


def R(x, y, z):
    """Roblox position -> Blender position."""
    return Vector((x, -z, y))


def polar(radius, degrees, y=0.0):
    a = math.radians(degrees)
    return (radius * math.cos(a), y, radius * math.sin(a))


def fbm(p, octaves=4):
    """Fractal Perlin noise in roughly [-1, 1]."""
    total, amp, freq = 0.0, 0.5, 1.0
    for _ in range(octaves):
        total += amp * noise.noise(Vector(p) * freq, noise_basis="PERLIN_ORIGINAL")
        freq *= 2.03
        amp *= 0.5
    return total


_materials = {}


def material(name, color, roughness=0.6, metallic=0.0, emission=None, strength=0.0, alpha=1.0):
    """A cached Principled BSDF material. Colours are linear RGB in 0..1."""
    if name in _materials:
        return _materials[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = strength
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        mat.blend_method = "BLEND"
    _materials[name] = mat
    return mat


# The palette: name -> Principled BSDF settings. Colours are linear RGB in 0..1.
PALETTE = {
    "marble": dict(color=(0.80, 0.78, 0.74), roughness=0.22),
    "plaza": dict(color=(0.42, 0.40, 0.37), roughness=0.75),
    "gold": dict(color=(0.95, 0.70, 0.26), roughness=0.22, metallic=1.0),
    "brass": dict(color=(0.70, 0.50, 0.22), roughness=0.35, metallic=1.0),
    "iron": dict(color=(0.10, 0.10, 0.11), roughness=0.5, metallic=0.7),
    "navy": dict(color=(0.05, 0.08, 0.20), roughness=0.9),
    "burgundy": dict(color=(0.33, 0.05, 0.08), roughness=0.9),
    "basalt": dict(color=(0.20, 0.19, 0.20), roughness=0.9),
    "basalt_light": dict(color=(0.30, 0.29, 0.28), roughness=0.9),
    "moss": dict(color=(0.16, 0.27, 0.09), roughness=0.95),
    "leaf": dict(color=(0.12, 0.28, 0.08), roughness=0.9),
    "bone": dict(color=(0.84, 0.80, 0.70), roughness=0.5),
    "bone_dark": dict(color=(0.58, 0.54, 0.46), roughness=0.55),
    "crystal": dict(color=(0.20, 0.72, 1.0), roughness=0.08, emission=(0.10, 0.70, 1.0),
                    strength=4.0, alpha=0.85),
    "orb": dict(color=(0.3, 0.6, 1.0), roughness=0.1, emission=(0.3, 0.65, 1.0), strength=4.0),
    "flame": dict(color=(1.0, 0.5, 0.1), roughness=0.5, emission=(1.0, 0.45, 0.1), strength=3.0),
    "glow_gold": dict(color=(1.0, 0.8, 0.4), roughness=0.3, emission=(1.0, 0.8, 0.4), strength=4.0),
    "water": dict(color=(0.5, 0.75, 0.85), roughness=0.05, alpha=0.4),
    "glass": dict(color=(0.75, 0.9, 1.0), roughness=0.05, alpha=0.25),
    "wood": dict(color=(0.30, 0.17, 0.08), roughness=0.7),
    "wood_dark": dict(color=(0.18, 0.10, 0.05), roughness=0.75),
    "lamp": dict(color=(1.0, 0.85, 0.55), roughness=0.4, emission=(1.0, 0.8, 0.5), strength=6.0),
    "cloud": dict(color=(0.93, 0.95, 1.0), roughness=1.0, emission=(1.0, 1.0, 1.0), strength=0.15),
}


# Procedural shaders: a noise field mixes two tints, and a bump map adds grain. They are for the
# renders; the FBX export keeps the average colour (mat.diffuse_color).
TEXTURED = {
    "stone_ruin": dict(colors=((0.76, 0.73, 0.68), (0.52, 0.49, 0.45)), scale=0.09,
                       roughness=0.7, bump=0.5, detail=6.0),
    "stone_rock": dict(colors=((0.34, 0.31, 0.29), (0.14, 0.13, 0.13)), scale=0.045,
                       roughness=0.9, bump=0.8, detail=7.0, distortion=1.5),
    "moss": dict(colors=((0.24, 0.40, 0.12), (0.08, 0.18, 0.05)), scale=0.22,
                 roughness=0.95, bump=0.6, detail=5.0),
    "leaf": dict(colors=((0.20, 0.40, 0.09), (0.06, 0.17, 0.04)), scale=0.35,
                 roughness=0.85, bump=0.5, detail=5.0),
    "grass": dict(colors=((0.38, 0.56, 0.16), (0.14, 0.32, 0.07)), scale=0.5,
                  roughness=0.8, detail=3.0),
    "bone": dict(colors=((0.90, 0.87, 0.78), (0.64, 0.60, 0.52)), scale=0.16,
                 roughness=0.42, bump=0.3, detail=5.0),
    "cloth": dict(colors=((0.08, 0.12, 0.30), (0.03, 0.05, 0.16)), scale=0.6,
                  roughness=0.9, bump=0.25, detail=4.0),
}


def textured(name, colors, scale, roughness, bump=0.0, detail=5.0, distortion=0.0):
    """A procedural Principled material: Noise -> colour ramp -> Base Color (+ optional bump)."""
    if name in _materials:
        return _materials[name]
    mat_ = bpy.data.materials.new(name)
    mat_.use_nodes = True
    tree = mat_.node_tree
    nodes, links = tree.nodes, tree.links
    bsdf = nodes["Principled BSDF"]
    coord = nodes.new("ShaderNodeTexCoord")
    field = nodes.new("ShaderNodeTexNoise")
    field.inputs["Scale"].default_value = scale
    field.inputs["Detail"].default_value = detail
    field.inputs["Distortion"].default_value = distortion
    links.new(coord.outputs["Object"], field.inputs["Vector"])
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*colors[0], 1.0)
    ramp.color_ramp.elements[1].color = (*colors[1], 1.0)
    links.new(field.outputs["Fac"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = roughness
    if bump > 0:
        bump_node = nodes.new("ShaderNodeBump")
        bump_node.inputs["Strength"].default_value = bump
        bump_node.inputs["Distance"].default_value = 0.2
        links.new(field.outputs["Fac"], bump_node.inputs["Height"])
        links.new(bump_node.outputs["Normal"], bsdf.inputs["Normal"])
    average = [(a + b) / 2 for a, b in zip(*colors)]
    mat_.diffuse_color = (*average, 1.0)
    _materials[name] = mat_
    return mat_


def _ramp(nodes, links, fac, stops):
    """A two-stop colour ramp driven by a float output. stops: ((position, rgb), (position, rgb))."""
    ramp = nodes.new("ShaderNodeValToRGB")
    for element, (position, color) in zip(ramp.color_ramp.elements, stops):
        element.position = position
        element.color = (*color, 1.0)
    links.new(fac, ramp.inputs["Fac"])
    return ramp


def terrain_material():
    """The island's ground: grass where the surface is flat, bare rock on steep faces, with moss
    patches and grain. The slope is read from the surface normal, so nothing has to be painted."""
    if "terrain" in _materials:
        return _materials["terrain"]
    mat_ = bpy.data.materials.new("terrain")
    mat_.use_nodes = True
    tree = mat_.node_tree
    nodes, links = tree.nodes, tree.links
    bsdf = nodes["Principled BSDF"]
    coord = nodes.new("ShaderNodeTexCoord")
    geometry = nodes.new("ShaderNodeNewGeometry")
    split = nodes.new("ShaderNodeSeparateXYZ")
    links.new(geometry.outputs["Normal"], split.inputs["Vector"])
    flat = nodes.new("ShaderNodeMapRange")
    flat.clamp = True
    flat.inputs["From Min"].default_value = 0.35
    flat.inputs["From Max"].default_value = 0.75
    links.new(split.outputs["Z"], flat.inputs["Value"])
    grain = nodes.new("ShaderNodeTexNoise")
    grain.inputs["Scale"].default_value = 0.22
    grain.inputs["Detail"].default_value = 9.0
    links.new(coord.outputs["Object"], grain.inputs["Vector"])
    patches = nodes.new("ShaderNodeTexNoise")
    patches.inputs["Scale"].default_value = 0.03
    patches.inputs["Detail"].default_value = 3.0
    links.new(coord.outputs["Object"], patches.inputs["Vector"])
    patch_mask = nodes.new("ShaderNodeMapRange")
    patch_mask.clamp = True
    patch_mask.inputs["From Min"].default_value = 0.35
    patch_mask.inputs["From Max"].default_value = 0.6
    links.new(patches.outputs["Fac"], patch_mask.inputs["Value"])
    share = nodes.new("ShaderNodeMath")
    share.operation = "MULTIPLY"
    links.new(flat.outputs["Result"], share.inputs[0])
    links.new(patch_mask.outputs["Result"], share.inputs[1])
    rock = _ramp(nodes, links, grain.outputs["Fac"],
                 ((0.0, (0.20, 0.20, 0.22)), (1.0, (0.44, 0.41, 0.37))))
    grass = _ramp(nodes, links, grain.outputs["Fac"],
                  ((0.0, (0.10, 0.22, 0.04)), (1.0, (0.30, 0.46, 0.14))))
    mix = nodes.new("ShaderNodeMixRGB")
    links.new(share.outputs["Value"], mix.inputs["Fac"])
    links.new(rock.outputs["Color"], mix.inputs["Color1"])
    links.new(grass.outputs["Color"], mix.inputs["Color2"])
    links.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.5
    bump.inputs["Distance"].default_value = 0.3
    links.new(grain.outputs["Fac"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.9
    mat_.diffuse_color = (0.30, 0.33, 0.20, 1.0)
    _materials["terrain"] = mat_
    return mat_


def flagstone_material():
    """Irregular flagstones: Voronoi cells whose joints are darker and recessed, with grain."""
    if "flagstone" in _materials:
        return _materials["flagstone"]
    mat_ = bpy.data.materials.new("flagstone")
    mat_.use_nodes = True
    tree = mat_.node_tree
    nodes, links = tree.nodes, tree.links
    bsdf = nodes["Principled BSDF"]
    coord = nodes.new("ShaderNodeTexCoord")
    cells = nodes.new("ShaderNodeTexVoronoi")
    cells.feature = "DISTANCE_TO_EDGE"
    cells.inputs["Scale"].default_value = 0.11
    links.new(coord.outputs["Object"], cells.inputs["Vector"])
    joints = nodes.new("ShaderNodeMapRange")
    joints.clamp = True
    joints.inputs["From Min"].default_value = 0.0
    joints.inputs["From Max"].default_value = 0.06
    joints.inputs["To Min"].default_value = 0.35
    joints.inputs["To Max"].default_value = 1.0
    links.new(cells.outputs["Distance"], joints.inputs["Value"])
    grain = nodes.new("ShaderNodeTexNoise")
    grain.inputs["Scale"].default_value = 0.6
    grain.inputs["Detail"].default_value = 8.0
    links.new(coord.outputs["Object"], grain.inputs["Vector"])
    stone = _ramp(nodes, links, grain.outputs["Fac"],
                  ((0.0, (0.52, 0.49, 0.44)), (1.0, (0.80, 0.76, 0.69))))
    shade = nodes.new("ShaderNodeMixRGB")
    shade.blend_type = "MULTIPLY"
    shade.inputs["Fac"].default_value = 1.0
    links.new(stone.outputs["Color"], shade.inputs["Color1"])
    links.new(joints.outputs["Result"], shade.inputs["Color2"])
    links.new(shade.outputs["Color"], bsdf.inputs["Base Color"])
    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.9
    bump.inputs["Distance"].default_value = 0.4
    links.new(cells.outputs["Distance"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.8
    mat_.diffuse_color = (0.66, 0.62, 0.56, 1.0)
    _materials["flagstone"] = mat_
    return mat_


def falls_material():
    """Falling water: a white sheet that is see-through between stretched noise streaks."""
    if "falls" in _materials:
        return _materials["falls"]
    mat_ = bpy.data.materials.new("falls")
    mat_.use_nodes = True
    tree = mat_.node_tree
    nodes, links = tree.nodes, tree.links
    bsdf = nodes["Principled BSDF"]
    output = nodes["Material Output"]
    bsdf.inputs["Base Color"].default_value = (0.82, 0.92, 1.0, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.05
    bsdf.inputs["Emission Color"].default_value = (0.6, 0.8, 1.0, 1.0)
    bsdf.inputs["Emission Strength"].default_value = 0.6
    coord = nodes.new("ShaderNodeTexCoord")
    mapping = nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (7.0, 0.12, 7.0)   # long streaks, running down
    links.new(coord.outputs["Object"], mapping.inputs["Vector"])
    streak = nodes.new("ShaderNodeTexNoise")
    streak.inputs["Scale"].default_value = 1.0
    streak.inputs["Detail"].default_value = 6.0
    links.new(mapping.outputs["Vector"], streak.inputs["Vector"])
    opaque = nodes.new("ShaderNodeMapRange")
    opaque.clamp = True
    opaque.inputs["From Min"].default_value = 0.5
    opaque.inputs["From Max"].default_value = 0.75
    links.new(streak.outputs["Fac"], opaque.inputs["Value"])
    clear = nodes.new("ShaderNodeBsdfTransparent")
    mix = nodes.new("ShaderNodeMixShader")
    links.new(opaque.outputs["Result"], mix.inputs[0])
    links.new(clear.outputs["BSDF"], mix.inputs[1])
    links.new(bsdf.outputs["BSDF"], mix.inputs[2])
    links.new(mix.outputs["Shader"], output.inputs["Surface"])
    mat_.diffuse_color = (0.82, 0.92, 1.0, 1.0)
    _materials["falls"] = mat_
    return mat_


def mat(key):
    if key == "terrain":
        return terrain_material()
    if key == "flagstone":
        return flagstone_material()
    if key == "falls":
        return falls_material()
    if key in TEXTURED:
        return textured(key, **TEXTURED[key])
    return material(key, **PALETTE[key])


def new_collection(name, parent=None):
    collection = bpy.data.collections.new(name)
    (parent or bpy.context.scene.collection).children.link(collection)
    return collection


class Piece:
    """One mesh object made of any number of shapes that share a material."""

    def __init__(self, name, mat, smooth=True):
        self.name = name
        self.mat = mat
        self.smooth = smooth
        self.bm = bmesh.new()

    # -- low-level helpers -------------------------------------------------
    def _quad(self, a, b, c, d):
        try:
            self.bm.faces.new((a, b, c, d))
        except ValueError:  # degenerate after a collapse at a pole
            pass

    def _tri(self, a, b, c):
        try:
            self.bm.faces.new((a, b, c))
        except ValueError:
            pass

    # -- shapes (Roblox coordinates) ---------------------------------------
    def box(self, center, size, yaw=0.0, bevel=0.0):
        """Box with size (x, y, z) in studs, turned by yaw degrees around the vertical axis."""
        sx, sy, sz = size
        out = bmesh.ops.create_cube(self.bm, size=1.0)
        matrix = (Matrix.Translation(R(*center))
                  @ Matrix.Rotation(-math.radians(yaw), 4, "Z")
                  @ Matrix.Diagonal(Vector((sx, sz, sy, 1.0))))
        bmesh.ops.transform(self.bm, matrix=matrix, verts=out["verts"])
        if bevel > 0:
            offset = min(bevel, 0.3 * min(size))
            cube = set(out["verts"])
            edges = [e for e in self.bm.edges if e.verts[0] in cube and e.verts[1] in cube]
            bmesh.ops.bevel(self.bm, geom=edges, offset=offset, segments=2, affect="EDGES")

    def lathe(self, center, profile, segments=32, flutes=0, flute_depth=0.0):
        """Solid of revolution around the vertical axis. profile is a list of (radius, dy)
        from bottom to top; a radius of 0 closes the solid at that height."""
        cx, cy, cz = center
        rings = []
        for radius, dy in profile:
            if radius <= 1e-6:
                rings.append([self.bm.verts.new(R(cx, cy + dy, cz))])
                continue
            ring = []
            for j in range(segments):
                t = 2 * math.pi * j / segments
                k = 1.0
                if flutes:
                    k = 1.0 - flute_depth * (0.5 + 0.5 * math.cos(flutes * t))
                ring.append(R(cx + radius * k * math.cos(t), cy + dy, cz + radius * k * math.sin(t)))
            rings.append([self.bm.verts.new(p) for p in ring])
        self._stitch(rings)

    def cylinder(self, center, radius, height, segments=24, flutes=0, flute_depth=0.0):
        cx, cy, cz = center
        return self.lathe((cx, cy, cz), [(0.0, -height / 2), (radius, -height / 2),
                                         (radius, height / 2), (0.0, height / 2)],
                          segments, flutes, flute_depth)

    def ball(self, center, radius, steps=8, segments=16):
        profile = []
        for k in range(steps + 1):
            phi = -math.pi / 2 + math.pi * k / steps
            profile.append((radius * math.cos(phi), radius * math.sin(phi)))
        self.lathe(center, [(max(r, 0.0), y) for r, y in profile], segments)

    def tube(self, points, radii, segments=10, closed=False):
        """Sweeps a circle of changing radius along a polyline (Roblox points)."""
        pts = [R(*p) for p in points]
        count = len(pts)
        frames = []
        for i in range(count):
            if closed:
                before, after = pts[(i - 1) % count], pts[(i + 1) % count]
            else:
                before, after = pts[max(i - 1, 0)], pts[min(i + 1, count - 1)]
            tangent = (after - before).normalized()
            side = tangent.cross(Vector((0.0, 0.0, 1.0)))
            if side.length < 1e-6:
                side = tangent.cross(Vector((1.0, 0.0, 0.0)))
            side.normalize()
            frames.append((side, side.cross(tangent).normalized()))
        rings = []
        for i in range(count):
            s, u = frames[i]
            ring = []
            for j in range(segments):
                phi = 2 * math.pi * j / segments
                ring.append(pts[i] + (s * math.cos(phi) + u * math.sin(phi)) * radii[i])
            rings.append([self.bm.verts.new(p) for p in ring])
        for i in range(count if closed else count - 1):
            a, b = rings[i], rings[(i + 1) % count]
            for j in range(segments):
                k = (j + 1) % segments
                self._quad(a[j], a[k], b[k], b[j])
        if not closed:
            for index, flip in ((0, True), (count - 1, False)):
                centre = self.bm.verts.new(pts[index])
                ring = rings[index]
                for j in range(segments):
                    k = (j + 1) % segments
                    if flip:
                        self._tri(centre, ring[k], ring[j])
                    else:
                        self._tri(centre, ring[j], ring[k])

    def ring(self, center, radius, thickness, count=72, arc=None, along=None):
        """A circle (or an arc) of tube with radius `thickness`. Horizontal by default; with
        `along` (a horizontal Roblox direction) it stands vertically in that direction, and
        `arc=(start, end)` in radians gives a partial arc such as an archway."""
        cx, cy, cz = center
        start, end = arc if arc else (0.0, 2 * math.pi)
        closed = arc is None
        points = []
        steps = count if closed else count + 1
        for k in range(steps):
            t = start + (end - start) * k / (count if not closed else count)
            if along is None:
                points.append((cx + radius * math.cos(t), cy, cz + radius * math.sin(t)))
            else:
                ux, _, uz = along
                points.append((cx + radius * math.cos(t) * ux, cy + radius * math.sin(t),
                               cz + radius * math.cos(t) * uz))
        if closed:
            points = points[:-1]
        self.tube(points, [thickness] * len(points), segments=8, closed=closed)

    def heightfield(self, x0, z0, x1, z1, step, height):
        """A grid patch over [x0, x1] x [z0, z1] (Roblox). height(x, z) gives the top."""
        nx = max(1, round((x1 - x0) / step))
        nz = max(1, round((z1 - z0) / step))
        grid = []
        for i in range(nx + 1):
            row = []
            for j in range(nz + 1):
                x = x0 + (x1 - x0) * i / nx
                z = z0 + (z1 - z0) * j / nz
                row.append(self.bm.verts.new(R(x, height(x, z), z)))
            grid.append(row)
        for i in range(nx):
            for j in range(nz):
                self._quad(grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1])

    def rock(self, center, radius, seed, detail=3, roughness=0.25, squash=0.8):
        """A lumpy boulder: an icosphere pushed out by noise, then squashed vertically."""
        out = bmesh.ops.create_icosphere(self.bm, subdivisions=detail, radius=1.0)
        offset = Vector((seed * 1.7, seed * 3.1, seed * 5.3))
        for v in out["verts"]:
            direction = v.co.normalized()
            v.co = direction * (1.0 + roughness * fbm(direction * 1.6 + offset, 4))
        matrix = (Matrix.Translation(R(*center))
                  @ Matrix.Diagonal(Vector((radius, radius, radius * squash, 1.0))))
        bmesh.ops.transform(self.bm, matrix=matrix, verts=out["verts"])

    def sheet(self, center, width, height, yaw=0.0, bulge=0.0, nx=6, ny=8):
        """A cloth or water sheet standing in the plane turned by yaw. bulge pushes its middle
        out, like wind in a banner."""
        cx, cy, cz = center
        tx, tz = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        nxr, nzr = -tz, tx
        grid = []
        for j in range(ny + 1):
            v = j / ny
            row = []
            for i in range(nx + 1):
                u = i / nx - 0.5
                along = u * width
                push = bulge * math.sin(math.pi * v) * math.cos(math.pi * u)
                x = cx + tx * along + nxr * push
                z = cz + tz * along + nzr * push
                y = cy + v * height - height / 2
                row.append(self.bm.verts.new(R(x, y, z)))
            grid.append(row)
        for j in range(ny):
            for i in range(nx):
                self._quad(grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i])

    def _stitch(self, rings):
        """Joins consecutive rings of vertices with quads; a ring of one vertex becomes a fan."""
        for a, b in zip(rings, rings[1:]):
            n, m = len(a), len(b)
            if n == m:
                for j in range(n):
                    k = (j + 1) % n
                    self._quad(a[j], a[k], b[k], b[j])
            elif n == 1:
                for j in range(m):
                    self._tri(a[0], b[(j + 1) % m], b[j])
            elif m == 1:
                for j in range(n):
                    self._tri(a[j], a[(j + 1) % n], b[0])

    def revolve(self, center, axis, profile, segments=12, wobble=0.0, seed=0.0):
        """A solid of revolution around any axis (a Roblox direction). profile lists (radius, t)
        or (radius, t, wobble): t is the distance along the axis from the centre, and a radius of
        0 closes the solid there. wobble roughens the surface with noise, as a fraction of the
        radius; a value in the profile overrides the shared one for that ring."""
        a = Vector(axis).normalized()
        helper = Vector((0.0, 1.0, 0.0)) if abs(a.y) < 0.9 else Vector((1.0, 0.0, 0.0))
        u = a.cross(helper).normalized()
        v = a.cross(u).normalized()
        c = Vector(center)
        offset = Vector((seed, seed * 1.3, seed * 0.7))
        rings = []
        for item in profile:
            radius, t = item[0], item[1]
            w = item[2] if len(item) > 2 else wobble
            base = c + a * t
            if radius <= 1e-6:
                rings.append([self.bm.verts.new(R(base.x, base.y, base.z))])
                continue
            ring = []
            for j in range(segments):
                phi = 2 * math.pi * j / segments
                direction = u * math.cos(phi) + v * math.sin(phi)
                r = radius
                if w:
                    r *= 1.0 + w * fbm(base * 0.15 + direction * (radius * 0.15) + offset, 3)
                p = base + direction * r
                ring.append(self.bm.verts.new(R(p.x, p.y, p.z)))
            rings.append(ring)
        self._stitch(rings)

    def ellipsoid(self, center, radii, yaw=0.0, steps=8, segments=14, wobble=0.0, seed=0.0):
        """An ellipsoid with semi-axes radii (x, y, z). yaw (radians) turns it around the vertical
        axis: its local X axis points to (cos yaw, 0, sin yaw), as for box()."""
        rx, ry, rz = radii
        cs, sn = math.cos(yaw), math.sin(yaw)
        c = Vector(center)
        offset = Vector((seed, seed * 1.7, seed * 2.3))
        rings = []
        for i in range(steps + 1):
            phi = -math.pi / 2 + math.pi * i / steps
            if i in (0, steps):
                p = c + Vector((0.0, ry * math.sin(phi), 0.0))
                rings.append([self.bm.verts.new(R(p.x, p.y, p.z))])
                continue
            ring = []
            for j in range(segments):
                theta = 2 * math.pi * j / segments
                lx = rx * math.cos(phi) * math.cos(theta)
                ly = ry * math.sin(phi)
                lz = rz * math.cos(phi) * math.sin(theta)
                p = c + Vector((lx * cs - lz * sn, ly, lx * sn + lz * cs))
                if wobble:
                    p = c + (p - c) * (1.0 + wobble * fbm(p * 0.2 + offset, 3))
                ring.append(self.bm.verts.new(R(p.x, p.y, p.z)))
            rings.append(ring)
        self._stitch(rings)

    def blades(self, roots, rng, height=(1.6, 3.4), width=(0.35, 0.65), lean=0.5):
        """One tapered grass blade (three triangles) per root point (Roblox ground position)."""
        for x, y, z in roots:
            h = rng.uniform(*height)
            w = rng.uniform(*width)
            yaw = rng.uniform(0.0, 2 * math.pi)
            fx, fz = math.cos(yaw), math.sin(yaw)   # the way the blade leans
            sx, sz = -fz, fx                        # across the blade
            bend = rng.uniform(-lean, lean) * h
            base = Vector((x, y, z))
            across = Vector((sx, 0.0, sz))
            up = Vector((0.0, h * 0.5, 0.0))
            drift = Vector((fx * bend * 0.25, 0.0, fz * bend * 0.25))
            b1 = base + across * (w / 2)
            b2 = base - across * (w / 2)
            m1 = base + across * (w * 0.38) + up + drift
            m2 = base - across * (w * 0.38) + up + drift
            tip = base + Vector((fx * bend, h, fz * bend))
            verts = [self.bm.verts.new(R(p.x, p.y, p.z)) for p in (b1, b2, m2, m1, tip)]
            self._quad(verts[0], verts[1], verts[2], verts[3])
            self._tri(verts[3], verts[2], verts[4])

    def crystal(self, base, height, radius, yaw=0.0, lean=0.0, sides=6):
        """A faceted crystal standing on base: a prism with a pointed top. A negative height
        hangs it downward (a tooth, a stalactite). yaw is in radians; lean pushes the top sideways,
        as a fraction of the height."""
        bx, by, bz = base
        dx, dz = math.cos(yaw), math.sin(yaw)
        bottom, top = [], []
        for k in range(sides):
            phi = yaw + 2 * math.pi * k / sides
            x, z = bx + radius * math.cos(phi), bz + radius * math.sin(phi)
            bottom.append(self.bm.verts.new(R(x, by, z)))
            sx, sz = dx * lean * height * 0.8, dz * lean * height * 0.8
            top.append(self.bm.verts.new(R(x + sx, by + height * 0.8, z + sz)))
        tip = self.bm.verts.new(R(bx + dx * lean * height, by + height, bz + dz * lean * height))
        for k in range(sides):
            n = (k + 1) % sides
            self._quad(bottom[k], bottom[n], top[n], top[k])
            self._tri(top[k], top[n], tip)

    # -- output ------------------------------------------------------------
    def finish(self, collection):
        bmesh.ops.recalc_face_normals(self.bm, faces=list(self.bm.faces))
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        mesh.materials.append(self.mat)
        if self.smooth:
            for poly in mesh.polygons:
                poly.use_smooth = True
        triangles = sum(max(len(p.vertices) - 2, 0) for p in mesh.polygons)
        REPORT.append((self.name, triangles))
        obj = bpy.data.objects.new(self.name, mesh)
        collection.objects.link(obj)
        return obj


def report():
    big = [(name, tris) for name, tris in REPORT if tris > TRI_LIMIT]
    total = sum(tris for _, tris in REPORT)
    print(f"{len(REPORT)} objets, {total} triangles au total")
    for name, tris in big:
        print(f"  ATTENTION : {name} a {tris} triangles (> {TRI_LIMIT})")
