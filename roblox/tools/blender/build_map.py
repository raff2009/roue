"""Builds the Armurerie map in Blender: the floating island with the boutique at its centre, the
sky and the clouds. Lights and cameras are only for previews; the export
(roblox/tools/export_blender_map.py) writes the mesh collections, not the lights, the sky or the
clouds.

Run it headless from the repository root:

    blender -b --factory-startup --python roblox/tools/blender/build_map.py -- \
        --out /path/armurerie_map.blend --renders /path/renders --width 1280 --height 720 \
        --samples 128

Options after -- : --out saves the .blend, --renders writes preview PNG files, --samples sets the
render quality, --width and --height the picture size, and --only keeps some views by name
(comma-separated).
"""

import argparse
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import blender_kit as K  # noqa: E402
import boutique  # noqa: E402
import outdoor  # noqa: E402

WEAPONS = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "weapons"))

# Direction from the scene towards the sun, in Blender axes (Z up): left, toward the entrance
# and high. The sky and the sun lamp both use it, so the light comes from where the sky glows.
SUN_DIRECTION = Vector((-0.5, -0.5, 0.7)).normalized()
SKY_STRENGTH = 0.3   # the physical sky is very bright in "Standard": keep it under 1 to avoid white
SUN_ENERGY = 3.0

# name, camera (Roblox studs), target (Roblox studs), lens in mm or "ORTHO"
VIEWS = (
    ("01_vue_heros", (-40.0, 26.0, 200.0), (0.0, 30.0, -10.0), 24),
    ("02_vue_aerienne", (0.0, 250.0, 230.0), (0.0, 0.0, -30.0), 35),
    ("03_vue_panoramique", (-330.0, -40.0, 270.0), (30.0, 30.0, -20.0), 28),
    ("04_detail_crane", (-95.0, 44.0, 70.0), (-150.0, 84.0, -40.0), 45),
    ("05_isometrique", (-260.0, 190.0, 260.0), (0.0, -20.0, 0.0), 50),
    ("06_vue_dessus", (0.0, 420.0, 0.0), (0.0, 0.0, 0.0), "ORTHO"),
    ("07_vue_entree", (0.0, 9.0, 52.0), (0.0, 14.0, -20.0), 35),
)


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build the Armurerie map in Blender.")
    parser.add_argument("--out", default="", help="where to save the .blend")
    parser.add_argument("--renders", default="", help="folder for the preview PNG files")
    parser.add_argument("--samples", type=int, default=48, help="render samples for previews")
    parser.add_argument("--width", type=int, default=960, help="picture width in pixels")
    parser.add_argument("--height", type=int, default=540, help="picture height in pixels")
    parser.add_argument("--only", default="", help="comma-separated view names to render")
    return parser.parse_args(argv)


def point_light(name, centre, energy, color, col):
    light = bpy.data.lights.new(name, "POINT")
    light.energy = energy
    light.color = color
    light.shadow_soft_size = 0.6
    obj = bpy.data.objects.new(name, light)
    obj.location = K.R(*centre)
    col.objects.link(obj)


def sky_and_sun(scene, lights):
    """A physical (Nishita) sky whose sun sits where the sun lamp shines from."""
    world = bpy.data.worlds.new("Ciel")
    world.use_nodes = True
    tree = world.node_tree
    background = tree.nodes["Background"]
    sky = tree.nodes.new("ShaderNodeTexSky")
    sky.sky_type = "NISHITA"
    sky.sun_disc = False
    sky.sun_elevation = math.asin(SUN_DIRECTION.z)
    sky.sun_rotation = math.atan2(SUN_DIRECTION.y, SUN_DIRECTION.x)
    sky.air_density = 1.0
    sky.dust_density = 0.35   # less dust: a deeper blue, as in the reference
    sky.ozone_density = 1.0
    tree.links.new(sky.outputs["Color"], background.inputs["Color"])
    background.inputs["Strength"].default_value = SKY_STRENGTH
    scene.world = world

    sun = bpy.data.lights.new("Soleil", "SUN")
    sun.energy = SUN_ENERGY
    sun.color = (1.0, 0.9, 0.75)
    sun.angle = math.radians(1.5)
    sun_obj = bpy.data.objects.new("Soleil", sun)
    # A sun lamp shines along its -Z axis, so that axis must point away from the sun.
    sun_obj.rotation_euler = (-SUN_DIRECTION).to_track_quat("-Z", "Y").to_euler()
    lights.objects.link(sun_obj)


def lighting(root):
    """The sun and sky, and warm lamps where the game has light: orb, chandeliers, showcases,
    altars and braziers."""
    scene = bpy.context.scene
    lights = K.new_collection("Lumieres")
    sky_and_sun(scene, lights)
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
        point_light(f"Lumiere_Brasero_{k + 1}", (x, 6.0, z), 60.0, (1.0, 0.5, 0.15), lights)
    return lights


def look_camera(name, location, target, lens, col):
    data = bpy.data.cameras.new(name)
    data.clip_start = 0.5
    data.clip_end = 5000.0   # the island is hundreds of studs across
    obj = bpy.data.objects.new(name, data)
    obj.location = K.R(*location)
    if lens == "ORTHO":
        data.type = "ORTHO"
        data.ortho_scale = 340.0
        obj.rotation_euler = (0.0, 0.0, 0.0)   # a Blender camera looks down -Z: straight down
    else:
        data.lens = lens
        direction = K.R(*target) - obj.location
        obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    col.objects.link(obj)
    return obj


def setup_render(width, height, samples):
    scene = bpy.context.scene
    render = scene.render
    render.engine = "CYCLES"
    render.resolution_x = width
    render.resolution_y = height
    render.resolution_percentage = 100
    render.image_settings.file_format = "PNG"
    cycles = scene.cycles
    cycles.device = "CPU"
    cycles.samples = samples
    cycles.use_adaptive_sampling = True
    cycles.adaptive_threshold = 0.03
    cycles.adaptive_min_samples = 16
    cycles.use_denoising = False              # no OpenImageDenoise in this Blender build
    cycles.max_bounces = 6
    cycles.diffuse_bounces = 2
    cycles.glossy_bounces = 3
    cycles.transmission_bounces = 3
    cycles.transparent_max_bounces = 6
    view = scene.view_settings
    view.view_transform = "Standard"          # keeps the blue sky saturated, as in the reference
    view.look = "None"
    view.exposure = 0.0
    view.gamma = 1.0


def render_views(folder, width, height, samples, col, only):
    os.makedirs(folder, exist_ok=True)
    setup_render(width, height, samples)
    scene = bpy.context.scene
    for name, location, target, lens in VIEWS:
        if only and name not in only:
            continue
        cam = look_camera(name, location, target, lens, col)
        scene.camera = cam
        scene.render.filepath = os.path.join(folder, name + ".png")
        bpy.ops.render.render(write_still=True)
        print("RENDU", scene.render.filepath, flush=True)
        bpy.data.objects.remove(cam)


def main():
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    root = K.new_collection("Carte")
    sky = K.new_collection("Ciel")
    outdoor.build(root, sky)
    boutique.build(root, WEAPONS)
    lights = lighting(root)
    K.report()
    if args.out:
        os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(args.out))
        print("FICHIER", args.out, flush=True)
    if args.renders:
        only = [name for name in args.only.split(",") if name]
        render_views(args.renders, args.width, args.height, args.samples, lights, only)


if __name__ == "__main__":
    main()
