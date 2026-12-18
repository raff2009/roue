"""Export the collections of a Blender scene as FBX files for Roblox Studio.

This file runs inside Blender (it imports bpy); do not run it with the system Python:

    blender <scene>.blend --background --python roblox/tools/export_blender_map.py -- --out roblox/assets/map

Or open the .blend, go to the Scripting tab, open this file and press Run Script
(the default output folder is then roblox/assets/map next to this repository).

Rules applied:
- Each sub-collection of a top-level collection becomes one FBX file (Plaza.fbx,
  Boutique.fbx...). A top-level collection without sub-collections is exported whole.
- Modifiers are applied and each object's transform is baked into its vertices. The
  .blend file is not modified and not saved.
- Y is up and -Z is forward, Roblox's axes. Coordinates are multiplied by GLOBAL_SCALE:
  1.0 keeps Blender units, so 1 unit = 1 stud when Studio imports the file unchanged.
- Objects hidden in the viewport or for rendering are skipped, and so are collections hidden
  or excluded in the view layer. Each object is written once per file, under its own name.
- The collections named in NOT_EXPORTED (the sky and clouds "Ciel", the lights "Lumieres") are
  never written: they are for the renders only.
"""

import argparse
import os
import re
import sys
import unicodedata

import bmesh
import bpy
from mathutils import Vector

TEMP_NAME = "__roblox_export"
GLOBAL_SCALE = 1.0      # multiplies every coordinate written to the FBX files
STUD_LIMIT = 2048.0     # Roblox limits a part to 2048 studs along each axis
TRIANGLE_LIMIT = 10000  # per mesh object: above this, Studio cannot import the object as one part
NOT_EXPORTED = ("Ciel", "Lumieres")  # top-level collections of sky, clouds and lights: never written


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    here = os.path.dirname(os.path.abspath(__file__))
    default_out = os.path.normpath(os.path.join(here, "..", "assets", "map"))
    parser = argparse.ArgumentParser(description="Export Blender collections to FBX for Roblox.")
    parser.add_argument("--out", default=default_out, help="output folder for the .fbx files")
    return parser.parse_args(argv)


def safe_stem(name):
    """An ASCII file name: accents are folded (Entrée -> Entree), other characters become _."""
    ascii_name = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode("ascii")
    return re.sub(r"[^A-Za-z0-9_\-]+", "_", ascii_name).strip("_") or "export"


def find_layer(layer, collection):
    if layer.collection == collection:
        return layer
    for child in layer.children:
        found = find_layer(child, collection)
        if found is not None:
            return found
    return None


def is_skipped(collection, view_layer):
    """Hidden in the viewport or for rendering, or excluded from the view layer."""
    if collection.hide_viewport or collection.hide_render:
        return True
    layer = find_layer(view_layer.layer_collection, collection)
    return layer is not None and layer.exclude


def collection_objects(collection, view_layer):
    """Objects of a collection and of its sub-collections that are not skipped."""
    objects = list(collection.objects)
    for child in collection.children:
        if not is_skipped(child, view_layer):
            objects += collection_objects(child, view_layer)
    return objects


def visible_meshes(objects):
    """Mesh objects that are shown, each listed once (an object can sit in two collections)."""
    seen, result = set(), []
    for obj in objects:
        if obj.type != "MESH" or obj.name in seen:
            continue
        if obj.hide_viewport or obj.hide_render:
            continue
        seen.add(obj.name)
        result.append(obj)
    return result


def export_groups(scene, view_layer):
    """(name, mesh objects) for every group to export, in scene order."""
    groups = []
    for top in scene.collection.children:
        if top.name in NOT_EXPORTED or is_skipped(top, view_layer):
            continue
        if top.children:
            for sub in top.children:
                if not is_skipped(sub, view_layer):
                    groups.append((sub.name, visible_meshes(collection_objects(sub, view_layer))))
            direct = visible_meshes(top.objects)
            if direct:
                groups.append((top.name, direct))
        else:
            groups.append((top.name, visible_meshes(collection_objects(top, view_layer))))
    return [(name, objs) for name, objs in groups if objs]


def bake_copy(obj, target, name):
    """A copy named `name` with the modifiers applied and the world transform baked in."""
    depsgraph = bpy.context.evaluated_depsgraph_get()
    evaluated = obj.evaluated_get(depsgraph)
    mesh = bpy.data.meshes.new_from_object(evaluated, depsgraph=depsgraph)
    mesh.transform(obj.matrix_world)
    if obj.matrix_world.determinant() < 0:  # mirrored objects need their faces turned back
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
    copy = bpy.data.objects.new(name, mesh)
    target.objects.link(copy)
    return copy


def triangles_of(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def export_group(scene, objects, path):
    """Writes one FBX. Returns (size in output units, triangles, object count, heavy objects)."""
    temp = bpy.data.collections.new(TEMP_NAME)
    scene.collection.children.link(temp)
    originals, copies = [], []
    try:
        for i, obj in enumerate(objects):
            # The copy takes the object's name so the FBX has clean names (no ".001"); the
            # original is renamed meanwhile and gets its name back in the finally block.
            originals.append((obj, obj.name))
            obj.name = f"{TEMP_NAME}_{i}"
            copies.append(bake_copy(obj, temp, originals[-1][1]))

        points = [v.co for c in copies for v in c.data.vertices]
        lo = Vector(tuple(min(p[k] for p in points) for k in range(3)))
        hi = Vector(tuple(max(p[k] for p in points) for k in range(3)))
        counts = [(c.name, triangles_of(c)) for c in copies]
        triangles = sum(n for _, n in counts)
        heavy = [(name, n) for name, n in counts if n > TRIANGLE_LIMIT]

        bpy.ops.object.select_all(action="DESELECT")
        for copy in copies:
            copy.select_set(True)
        bpy.context.view_layer.objects.active = copies[0]
        bpy.ops.export_scene.fbx(
            filepath=path,
            use_selection=True,
            object_types={"MESH"},
            global_scale=GLOBAL_SCALE,
            apply_unit_scale=False,
            apply_scale_options="FBX_SCALE_NONE",
            axis_forward="-Z",
            axis_up="Y",
            use_mesh_modifiers=False,
            mesh_smooth_type="FACE",
            add_leaf_bones=False,
            bake_anim=False,
            path_mode="COPY",
            embed_textures=False,
        )
        return (hi - lo) * GLOBAL_SCALE, triangles, len(copies), heavy
    finally:
        for copy in copies:
            mesh = copy.data
            bpy.data.objects.remove(copy)
            bpy.data.meshes.remove(mesh)
        for obj, name in originals:
            obj.name = name
        scene.collection.children.unlink(temp)
        bpy.data.collections.remove(temp)


def main():
    args = parse_args()
    scene = bpy.context.scene
    view_layer = bpy.context.view_layer
    if bpy.context.object is not None and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    os.makedirs(args.out, exist_ok=True)

    scale = scene.unit_settings.scale_length
    if abs(scale - 1.0) > 1e-6:
        print(f"ATTENTION : Unit Scale = {scale}. Mets-le à 1.0 (Scene > Units) pour que "
              "1 unité Blender = 1 stud.")

    groups = export_groups(scene, view_layer)
    if not groups:
        print("ATTENTION : aucun objet visible à exporter.")
        return

    used = set()
    for name, objects in groups:
        stem = safe_stem(name)
        unique, n = stem, 2
        while unique in used:
            unique, n = f"{stem}_{n}", n + 1
        used.add(unique)
        path = os.path.join(args.out, unique + ".fbx")
        size, triangles, count, heavy = export_group(scene, objects, path)
        print(f"{unique}.fbx : {count} objets, {triangles} triangles, taille "
              f"{size.x:.2f} x {size.y:.2f} x {size.z:.2f}")
        if max(size) > STUD_LIMIT:
            print(f"  ATTENTION : plus de {STUD_LIMIT:.0f} unités sur un axe, à découper")
        for obj_name, n_tris in heavy:
            print(f"  ATTENTION : {obj_name} a {n_tris} triangles (limite {TRIANGLE_LIMIT}), "
                  "à découper")

    print(f"Export terminé dans {args.out}")
    print(f"Tailles en unités finales (GLOBAL_SCALE = {GLOBAL_SCALE}). Après Fichier > Importer 3D "
          "dans Studio, compare la taille de la boutique : si elle n'est pas la même en studs, "
          "change GLOBAL_SCALE et relance l'export.")


if __name__ == "__main__":
    main()
