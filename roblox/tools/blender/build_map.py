"""Builds the Armurerie map in Blender: the ruined plaza, the valley with its two mountain ranges
and dragons, and the boutique at the centre. Lights and cameras are only for previews; the
export (roblox/tools/export_blender_map.py) writes the mesh collections, not the lights.

Run it headless from the repository root:

    blender -b --factory-startup --python roblox/tools/blender/build_map.py -- \
        --out /path/armurerie_map.blend --renders /path/renders

Options after -- : --out saves the .blend, --renders writes preview PNGs, --samples sets the
render quality of the previews.
"""

import argparse
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import blender_kit as K  # noqa: E402
import boutique  # noqa: E402
import outdoor  # noqa: E402

WEAPONS = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "weapons"))


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build the Armurerie map in Blender.")
    parser.add_argument("--out", default="", help="where to save the .blend")
    parser.add_argument("--renders", default="", help="folder for the preview PNG files")
    parser.add_argument("--samples", type=int, default=48, help="render samples for previews")
    return parser.parse_args(argv)


def point_light(name, centre, energy, color, col):
    light = bpy.data.lights.new(name, "POINT")
    light.energy = energy
    light.color = color
    light.shadow_soft_size = 0.6
    obj = bpy.data.objects.new(name, light)
    obj.location = K.R(*centre)
    col.objects.link(obj)


def lighting(root):
    """A low golden sun over a sky fill, and warm lamps at the places that glow in the game."""
    scene = bpy.context.scene
    world = bpy.data.worlds.new("Ciel")
    world.use_nodes = True
    background = world.node_tree.nodes["Background"]
    background.inputs["Color"].default_value = (0.42, 0.55, 0.72, 1.0)
    background.inputs["Strength"].default_value = 1.0
    scene.world = world
    lights = K.new_collection("Lumieres")
    sun = bpy.data.lights.new("Soleil", "SUN")
    sun.energy = 4.0
    sun.color = (1.0, 0.86, 0.66)
    sun_obj = bpy.data.objects.new("Soleil", sun)
    sun_obj.rotation_euler = (math.radians(58.0), 0.0, math.radians(-35.0))
    lights.objects.link(sun_obj)
    point_light("Lumiere_Orbe", (0.0, 12.0, -24.5), 300.0, (0.5, 0.75, 1.0), lights)
    point_light("Lumiere_Lustre_Centre", (0.0, 13.0, 0.0), 250.0, (1.0, 0.85, 0.55), lights)
    point_light("Lumiere_Lustre_Ouest", (-13.0, 13.0, -2.0), 150.0, (1.0, 0.85, 0.55), lights)
    point_light("Lumiere_Lustre_Est", (13.0, 13.0, -2.0), 150.0, (1.0, 0.85, 0.55), lights)
    for k, (_, side, z, _) in enumerate(boutique.SHOWCASES):
        x = -boutique.SHOWCASE_X if side == "W" else boutique.SHOWCASE_X
        point_light(f"Lumiere_Vitrine_{k + 1}", (x, 13.0, z), 120.0, (1.0, 0.85, 0.6), lights)
    for k, (_, x) in enumerate(boutique.ALTARS):
        point_light(f"Lumiere_Autel_{k + 1}", (x, 13.0, boutique.ALTAR_Z), 120.0,
                    (1.0, 0.85, 0.6), lights)
    for k in range(8):
        x, _, z = outdoor.polar(66.0, 22.5 + 45.0 * k, 4.0)
        point_light(f"Lumiere_Brasero_{k + 1}", (x, 4.5, z), 60.0, (1.0, 0.5, 0.15), lights)
    return lights


def look_camera(name, location, target, lens, col):
    data = bpy.data.cameras.new(name)
    data.lens = lens
    obj = bpy.data.objects.new(name, data)
    obj.location = K.R(*location)
    direction = K.R(*target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    col.objects.link(obj)
    return obj


def setup_render(samples):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 960
    scene.render.resolution_y = 540
    scene.render.image_settings.file_format = "PNG"


def render_views(folder, samples, col):
    os.makedirs(folder, exist_ok=True)
    setup_render(samples)
    views = (
        ("vue_aerienne", (0.0, 210.0, 260.0), (0.0, 20.0, -40.0), 35),
        ("vue_spawn", (0.0, 9.0, 52.0), (0.0, 14.0, -20.0), 35),
        ("vue_interieur", (0.0, 7.0, 14.0), (0.0, 10.0, -22.0), 30),
        ("vue_montagnes", (-70.0, 45.0, 70.0), (-190.0, 60.0, -60.0), 35),
    )
    scene = bpy.context.scene
    for name, location, target, lens in views:
        cam = look_camera(name, location, target, lens, col)
        scene.camera = cam
        scene.render.filepath = os.path.join(folder, name + ".png")
        bpy.ops.render.render(write_still=True)
        print("RENDU", scene.render.filepath)
        bpy.data.objects.remove(cam)


def main():
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    root = K.new_collection("Carte")
    outdoor.build(root)
    boutique.build(root, WEAPONS)
    lights = lighting(root)
    K.report()
    if args.out:
        os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(args.out))
        print("FICHIER", args.out)
    if args.renders:
        render_views(args.renders, args.samples, lights)


if __name__ == "__main__":
    main()
