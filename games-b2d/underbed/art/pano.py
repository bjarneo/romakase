"""The picture of the room far away, all around a track: data/room_N.webp. A picture of a ball, with the way to +z in its middle."""
import math

import numpy as np

from kit import DATA, V
from light import b_, tone


def far_view(light, at, number, wide=1280, samples=40, hide=()):
    """Draw what a small car at `at` sees around it. The things in `hide` are real in the game, so they do not show."""
    from PIL import Image
    bpy = light.bpy
    for o in hide:
        o.hide_render = True
    c = bpy.data.cameras.new("pano")
    c.type = "PANO"
    c.panorama_type = "EQUIRECTANGULAR"
    o = bpy.data.objects.new("pano", c)
    o.location = b_(V(*at))
    # Look to +z of the game, which is -y of Blender.
    o.rotation_euler = (math.radians(90), 0, math.radians(180))
    light.scene.collection.objects.link(o)
    light.scene.camera = o
    c.clip_start = 2.0
    c.clip_end = 5000
    r = light.scene.render
    r.resolution_x, r.resolution_y, r.resolution_percentage = wide, wide // 2, 100
    r.image_settings.file_format = "OPEN_EXR"
    r.image_settings.color_mode = "RGB"
    import os, tempfile
    path = os.path.join(tempfile.mkdtemp(), "pano.exr")
    r.filepath = path
    light.scene.cycles.samples = samples
    light.scene.cycles.use_denoising = True
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(path)
    im.colorspace_settings.name = "Non-Color"
    px = np.empty(im.size[0] * im.size[1] * 4, "f4")
    im.pixels.foreach_get(px)
    c = px.reshape(im.size[1], im.size[0], 4)[::-1, :, :3] * light.exposure
    # Dark places far away are blue, not black.
    c = c + np.array([.020, .024, .075]) * np.exp(-c.mean(-1, keepdims=True) / .06)
    pic = tone(c)
    Image.fromarray((pic * 255).astype("u1")).save(DATA / f"room_{number}.webp", quality=84, method=6)
    os.remove(path)
    for o in hide:
        o.hide_render = False
    return pic
