"""Draw the cars and the things from their real shapes into small pictures: art/icons/*.png. art/make.py puts them on the sheet.

    python icons.py          needs bpy, and data/models.png is not used: the shapes come from cars.py
"""
import math
import sys
from pathlib import Path

from cars import *
from light import Light, b_

HERE = Path(__file__).parent


def picture(name, m, turn=28, up=16, size=168, flat=False):
    l = Light(0x98A0C8, 1.0)
    l.sun((-.6, 1, .8), 0xFFF0D8, 1.5, 14)
    l.sun((.9, .3, -.2), 0x9CC0FF, .8, 10)
    mid = (m.low + m.high) / 2
    q = m.move(-mid).move(turn=-turn).move(tip=up)
    k = 0.96 / max(np.ptp(q.p[:, 0]), np.ptp(q.p[:, 1]))
    q = q.move(size=k)
    q = q.move((-(q.low[0] + q.high[0]) / 2, -(q.low[1] + q.high[1]) / 2, 0))
    l.thing(q)
    c = l.bpy.data.cameras.new("c")
    c.type, c.ortho_scale = "ORTHO", 1.0
    o = l.bpy.data.objects.new("c", c)
    o.location = b_(V(0, 0, 20))
    o.rotation_euler = (math.radians(90), 0, 0)
    l.scene.collection.objects.link(o)
    l.scene.camera = o
    r = l.scene.render
    r.film_transparent = True
    r.resolution_x = r.resolution_y = size
    r.filepath = str(HERE / "icons" / f"{name}.png")
    r.image_settings.color_mode = "RGBA"
    l.scene.view_settings.view_transform = "Standard"
    l.scene.view_settings.exposure = .45
    l.scene.cycles.samples = 64
    l.bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    (HERE / "icons").mkdir(exist_ok=True)
    for i, make in enumerate(BODIES):
        body, top = make()
        wheels = [wheel(i).move((x * .8, .42, z), turn=0 if x > 0 else 180) for x in (1, -1) for z in (.86, -.86)]
        picture(f"car{i}", soft_dark(join(body, top, *wheels)), 38, 20)
    for name, m, turn, up in (("item1", marble(.7, BLUE), 20, 20), ("item2", spring_thing(), 10, 16), ("item3", sweet_thing(PINK), 10, 38), ("item4", balloon(), 0, 0), ("item5", torch_thing(), 118, 24), ("box", box(), 30, 24), ("star", star_thing(), 14, 4)):
        picture(name, m, turn, up, 128)
