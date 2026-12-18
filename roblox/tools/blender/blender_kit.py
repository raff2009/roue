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
    "crystal": dict(color=(0.35, 0.70, 1.0), roughness=0.08, emission=(0.25, 0.6, 1.0),
                    strength=3.0, alpha=0.85),
    "orb": dict(color=(0.3, 0.6, 1.0), roughness=0.1, emission=(0.3, 0.65, 1.0), strength=12.0),
    "flame": dict(color=(1.0, 0.5, 0.1), roughness=0.5, emission=(1.0, 0.45, 0.1), strength=10.0),
    "glow_gold": dict(color=(1.0, 0.8, 0.4), roughness=0.3, emission=(1.0, 0.8, 0.4), strength=4.0),
    "water": dict(color=(0.5, 0.75, 0.85), roughness=0.05, alpha=0.4),
    "glass": dict(color=(0.75, 0.9, 1.0), roughness=0.05, alpha=0.25),
    "wood": dict(color=(0.30, 0.17, 0.08), roughness=0.7),
    "wood_dark": dict(color=(0.18, 0.10, 0.05), roughness=0.75),
    "lamp": dict(color=(1.0, 0.85, 0.55), roughness=0.4, emission=(1.0, 0.8, 0.5), strength=6.0),
}


def mat(key):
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
        for a, b in zip(rings, rings[1:]):
            n, m = len(a), len(b)
            if n == m:
                for j in range(n):
                    k = (j + 1) % n
                    self._quad(a[j], a[k], b[k], b[j])
            elif n == 1:
                for j in range(m):
                    self._tri(a[0], b[(j + 1) % m], b[j])
            else:
                for j in range(n):
                    self._tri(a[j], a[(j + 1) % n], b[0])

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
