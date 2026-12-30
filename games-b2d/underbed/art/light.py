"""Light for a track: Blender works out lamps, shadows and the light that comes back from walls, and the result goes into the colours of the corners.

The game then shows these colours without any light of its own, so a small graphics chip has nearly nothing to do.
"""
import numpy as np
from scipy.ndimage import gaussian_filter, zoom

from kit import PI, V, linear, rgb, screen, unit


def tone(x):
    """From light to the screen. Bright places keep their colour."""
    x = np.clip(x, 0, None)
    k = x.max(-1, keepdims=True)
    soft = np.where(k > 0.6, 0.6 + 0.4 * (1 - np.exp(-(k - 0.6) / 0.4 * 0.8)), k)
    c = x * soft / np.maximum(k, 1e-6)
    # Very bright light goes a little to white.
    c = c + np.clip(k - 1.2, 0, 3) * 0.05 * (1 - c)
    return np.clip(screen(c), 0, 1)


def b_(p):
    """From the game to Blender: z is up there."""
    p = np.asarray(p, float)
    return np.stack([p[..., 0], -p[..., 2], p[..., 1]], -1)


class Light:
    def __init__(s, air=0x101A3C, much=1.0, exposure=1.0):
        import bpy
        s.bpy = bpy
        bpy.ops.wm.read_factory_settings(use_empty=True)
        sc = s.scene = bpy.context.scene
        sc.render.engine = "CYCLES"
        c = sc.cycles
        c.device, c.use_adaptive_sampling, c.max_bounces, c.diffuse_bounces = "CPU", False, 3, 2
        c.sample_clamp_indirect = 6.0
        sc.render.threads_mode, sc.render.threads = "FIXED", 10
        sc.view_settings.view_transform = "Raw"
        w = bpy.data.worlds.new("w")
        sc.world = w
        w.use_nodes = True
        w.node_tree.nodes["Background"].inputs[0].default_value = (*(linear(rgb(air)) * much), 1)
        s.exposure = exposure

    # Lamps. The colour is one of the screen, and `much` is about 1 at the place where the light falls.
    def _lamp(s, kind, at, to, color, energy, **more):
        l = s.bpy.data.lights.new("l", kind)
        l.color, l.energy = linear(rgb(color)), energy
        for k, v in more.items():
            setattr(l, k, v)
        o = s.bpy.data.objects.new("l", l)
        o.location = b_(at)
        if to is not None:
            from mathutils import Vector
            o.rotation_mode = "QUATERNION"
            o.rotation_quaternion = Vector(b_(V(*to) - V(*at))).to_track_quat("-Z", "Y")
        s.scene.collection.objects.link(o)
        return o

    def sun(s, way, color, much, angle=3):
        """Light from far away, such as the moon. `way` goes to it."""
        s._lamp("SUN", V(*way) * 100, (0, 0, 0), color, much * PI, angle=np.radians(angle))

    def point(s, at, color, much, far=20, size=2.0):
        """`much` is the light at the distance `far`."""
        s._lamp("POINT", at, None, color, much * far * far * 4 * PI * PI, shadow_soft_size=size)

    def spot(s, at, to, color, much, angle=50, blend=0.4, size=2.0):
        far = np.linalg.norm(V(*to) - V(*at))
        s._lamp("SPOT", at, to, color, much * far * far * 4 * PI * PI, spot_size=np.radians(angle), spot_blend=blend, shadow_soft_size=size)

    def area(s, at, to, color, much, size=20):
        far = np.linalg.norm(V(*to) - V(*at))
        s._lamp("AREA", at, to, color, much * PI * PI * far * far, shape="DISK", size=size)

    def _material(s, image=None):
        mt = s.bpy.data.materials.new("m")
        mt.use_nodes = True
        t = mt.node_tree
        t.nodes.clear()
        new, link = t.nodes.new, t.links.new
        out, dif, em, add = new("ShaderNodeOutputMaterial"), new("ShaderNodeBsdfDiffuse"), new("ShaderNodeEmission"), new("ShaderNodeAddShader")
        if image is None:
            col, e = new("ShaderNodeVertexColor"), new("ShaderNodeAttribute")
            col.layer_name, e.attribute_name = "albedo", "shine"
            link(e.outputs["Fac"], em.inputs["Strength"])
        else:
            col = new("ShaderNodeTexImage")
            col.image = image
            em.inputs["Strength"].default_value = 0
        link(col.outputs[0], dif.inputs[0])
        link(col.outputs[0], em.inputs[0])
        link(dif.outputs[0], add.inputs[0])
        link(em.outputs[0], add.inputs[1])
        link(add.outputs[0], out.inputs[0])
        return mt

    def thing(s, m, name="t"):
        """Put a mesh of the kit into the scene."""
        me = s.bpy.data.meshes.new(name)
        me.vertices.add(len(m.p))
        me.vertices.foreach_set("co", b_(m.p).astype("f4").ravel())
        me.loops.add(len(m.f) * 3)
        me.loops.foreach_set("vertex_index", m.f.astype("i4").ravel())
        me.polygons.add(len(m.f))
        me.polygons.foreach_set("loop_start", np.arange(len(m.f), dtype="i4") * 3)
        me.update(calc_edges=True)
        me.normals_split_custom_set_from_vertices(b_(unit(m.n)).tolist())
        a = me.color_attributes.new("albedo", "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", np.c_[linear(m.c), np.ones(len(m.p))].astype("f4").ravel())
        e = me.attributes.new("shine", "FLOAT", "POINT")
        e.data.foreach_set("value", m.e.astype("f4"))
        a = me.color_attributes.new("light", "FLOAT_COLOR", "CORNER")
        me.color_attributes.active_color = a
        me.materials.append(s._material())
        o = s.bpy.data.objects.new(name, me)
        s.scene.collection.objects.link(o)
        return o

    def floor(s, x0, z0, x1, z1, paint, y=0.0, light=512):
        """Flat ground with a picture. `paint` is an array of colours of the screen, with x to the right and z down."""
        h, w = paint.shape[:2]
        im = s.bpy.data.images.new("paint", w, h, float_buffer=True)
        im.pixels.foreach_set(np.concatenate([linear(paint[::-1]), np.ones((h, w, 1))], -1).astype("f4").ravel())
        me = s.bpy.data.meshes.new("floor")
        me.from_pydata([tuple(b_(q)) for q in ((x0, y, z1), (x1, y, z1), (x1, y, z0), (x0, y, z0))], [], [(0, 1, 2, 3)])
        uv = me.uv_layers.new(name="uv")
        for i, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
            uv.data[i].uv = q
        me.materials.append(s._material(im))
        to = s.bpy.data.images.new("light", light, light, float_buffer=True)
        t = me.materials[0].node_tree
        n = t.nodes.new("ShaderNodeTexImage")
        n.image = to
        t.nodes.active = n
        o = s.bpy.data.objects.new("floor", me)
        s.scene.collection.objects.link(o)
        s.ground = (o, to, light, paint)
        return o

    def _bake(s, o, samples):
        s.scene.cycles.samples = samples
        b = s.scene.render.bake
        b.use_pass_direct = b.use_pass_indirect = True
        b.use_pass_color = False
        b.margin = 0
        for x in s.scene.objects:
            x.select_set(x is o)
        s.bpy.context.view_layer.objects.active = o
        s.bpy.ops.object.bake(type="DIFFUSE")

    def bake(s, o, m, samples=256):
        """The light on each corner of a mesh, in the order of its places."""
        s.scene.render.bake.target = "VERTEX_COLORS"
        s._bake(o, samples)
        c = np.empty(len(m.f) * 12, "f4")
        o.data.color_attributes["light"].data.foreach_get("color", c)
        c = c.reshape(-1, 3, 4)[..., :3]
        # Large triangles count more than slivers.
        area = np.linalg.norm(np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]]), axis=-1) + 1e-6
        sum_, w = np.zeros((len(m.p), 3)), np.zeros(len(m.p))
        for k in range(3):
            np.add.at(sum_, m.f[:, k], c[:, k] * area[:, None])
            np.add.at(w, m.f[:, k], area)
        return sum_ / np.maximum(w, 1e-9)[:, None] * s.exposure

    def bake_floor(s, samples=256, low=.1):
        """The picture of the floor with its light, for the screen."""
        o, to, n, paint = s.ground
        s.scene.render.bake.target = "IMAGE_TEXTURES"
        s._bake(o, samples)
        c = np.empty(n * n * 4, "f4")
        to.pixels.foreach_get(c)
        l = c.reshape(n, n, 4)[::-1, :, :3] * s.exposure
        l = np.stack([gaussian_filter(l[..., k], 1.1) for k in range(3)], -1)
        h, w = paint.shape[:2]
        l = np.stack([zoom(l[..., k], (h / n, w / n), order=1) for k in range(3)], -1)
        l = l + low * np.array(LOW) * np.exp(-l.mean(-1, keepdims=True) / low)
        return tone(linear(paint) * l), l


LOW = (0.62, 0.72, 1.25)


def finish(m, light, low=.1):
    """The colours of the screen for a mesh with its light. No place is quite black: `low` is the least light."""
    a = linear(m.c)
    light = light + low * np.array(LOW) * np.exp(-light.mean(-1, keepdims=True) / low)
    return tone(a * light + a * np.clip(m.e, 0, 1.6)[:, None])


def show(name, things, wide=1400, high=900, up=35, turn=25, columns=None, samples=48):
    """Draw meshes side by side into a picture, to check them without the game."""
    import math
    l = Light(0x8090B0, 0.9)
    l.sun((-.5, .9, .6), 0xFFE8C8, 1.0, 12)
    n = len(things)
    columns = columns or math.ceil(math.sqrt(n * wide / high))
    rows = math.ceil(n / columns)
    cell = 1.0
    for i, m in enumerate(things):
        k = 0.82 / max(np.ptp(m.p[:, 0]), np.ptp(m.p[:, 1]), np.ptp(m.p[:, 2]) * .8)
        mid = (m.low + m.high) / 2
        q = m.move(-V(mid[0], m.low[1], mid[2])).move(size=k)
        a, b = math.radians(turn), math.radians(up)
        q = q.move(turn=-turn).move(tip=up).move((((i % columns) + .5 - columns / 2) * cell, (rows / 2 - .8 - i // columns) * cell, 0))
        l.thing(q)
    back = l.thing(__import__("kit").patch((-40, -40, -2), (80, 0, 0), (0, 80, 0), 1, 1, 0x39405A))
    c = l.bpy.data.cameras.new("c")
    c.type, c.ortho_scale = "ORTHO", max(columns * cell, rows * cell * wide / high)
    o = l.bpy.data.objects.new("c", c)
    o.location = b_(V(0, 0, 20))
    o.rotation_euler = (math.radians(90), 0, 0)
    l.scene.collection.objects.link(o)
    l.scene.camera = o
    r = l.scene.render
    r.resolution_x, r.resolution_y, r.filepath = wide, high, name
    l.scene.view_settings.view_transform = "Standard"
    l.scene.cycles.samples = samples
    l.bpy.ops.render.render(write_still=True)
