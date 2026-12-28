"""Builds the same building in three styles for Matt to compare.

Run: python art/samples/building_styles/build.py
Writes low_poly.glb, detailed.glb, neon_line.glb and ad.png beside this file.
Units are metres and the front faces -Y in Blender, which is +Z in Godot.
"""

import math
import random
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

FOLDER = Path(__file__).resolve().parent
FLOOR = 3.0

# name: size and centre of each main block, shared by all three styles
BLOCKS = {
    "podium": ((15, 12, 5), (0, 0, 2.5)),
    "tower": ((10, 9, 24), (-1.5, 0, 17)),
    "wing": ((5, 7, 14), (5.5, 0.5, 12)),
    "crown": ((7, 6, 5), (-1.5, 0.5, 31.5)),
}
AD_SIZE = (3.8, 30.4)
AD_CENTRE = (-0.6, -5.3, 24)
POLES = [(-12, -9.5), (12, -9.5)]
POLE_HEIGHT = 11


def material(name, color, emission=0.0, roughness=0.8, metallic=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    if emission:
        shader.inputs["Emission Color"].default_value = (*color, 1)
        shader.inputs["Emission Strength"].default_value = emission
    return mat


def box(size, centre, mat, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=centre)
    obj = bpy.context.object
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, scale=True)
    if bevel:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 1
        bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.data.materials.append(mat)
    return obj


def cylinder(radius, height, centre, mat, sides=8):
    bpy.ops.mesh.primitive_cylinder_add(
        radius=radius, depth=height, location=centre, vertices=sides
    )
    bpy.context.object.data.materials.append(mat)
    return bpy.context.object


def beam(start, end, width, mat):
    start, end = Vector(start), Vector(end)
    obj = box((width, width, (end - start).length), (start + end) / 2, mat)
    obj.rotation_euler = (end - start).to_track_quat("Z", "Y").to_euler()
    return obj


def cable(start, end, sag, mat, width=0.09, steps=10):
    points = []
    for i in range(steps + 1):
        t = i / steps
        point = Vector(start).lerp(Vector(end), t)
        point.z -= sag * 4 * t * (1 - t)
        points.append(point)
    for a, b in zip(points, points[1:]):
        beam(a, b, width, mat)


def edges(size, centre):
    """The twelve edges of a block, as pairs of points."""
    half = Vector(size) / 2
    corners = [
        Vector((x, y, z)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)
    ]
    for i, a in enumerate(corners):
        for b in corners[i + 1 :]:
            if (a - b).length == 2:
                yield [Vector(centre) + Vector(p * h for p, h in zip(c, half)) for c in (a, b)]


def window_spots(size, centre, step):
    """Centres of windows on the two sides the camera sees: front (-Y) and right (+X)."""
    floors = int(size[2] / FLOOR)
    for floor in range(floors):
        z = centre[2] - size[2] / 2 + (floor + 0.5) * size[2] / floors
        for axis, side in ((0, "front"), (1, "right")):
            count = max(1, int((size[axis] - 0.8) / step))
            for i in range(count):
                along = centre[axis] + (i - (count - 1) / 2) * step
                if side == "front":
                    yield side, (along, centre[1] - size[1] / 2, z)
                else:
                    yield side, (centre[0] + size[0] / 2, along, z)


def behind_ad(spot):
    return abs(spot[0] - AD_CENTRE[0]) < AD_SIZE[0] / 2 + 0.8 and spot[1] < 0


def ad_panel(frame, image):
    x, y, z = AD_CENTRE
    width, height = AD_SIZE
    box((width + 0.5, 0.5, height + 0.5), (x, y + 0.3, z), frame)
    for side in (-1, 1):
        beam((x + side * 1.5, y + 0.5, 34), (x + side * 1.5, -1, 34), 0.25, frame)
        beam((x + side * 1.5, y + 0.5, 38.5), (x + side * 1.5, -1, 34), 0.2, frame)
    mesh = bpy.data.meshes.new("Ad")
    left, right = x - width / 2, x + width / 2
    low, high = z - height / 2, z + height / 2
    mesh.from_pydata(
        [(left, y, low), (right, y, low), (right, y, high), (left, y, high)], [], [(0, 1, 2, 3)]
    )
    uv = mesh.uv_layers.new()
    for loop, value in zip(uv.data, [(0, 0), (1, 0), (1, 1), (0, 1)]):
        loop.uv = value
    obj = bpy.data.objects.new("Ad", mesh)
    bpy.context.collection.objects.link(obj)
    mat = material("Ad", (0, 0, 0))
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = image
    shader = nodes["Principled BSDF"]
    links.new(texture.outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 1.0
    mesh.materials.append(mat)


def power_lines(pole, wire, width):
    tops = []
    for x, y in POLES:
        cylinder(0.22, POLE_HEIGHT, (x, y, POLE_HEIGHT / 2), pole, 6)
        ends = []
        for z in (9.2, 10.4):
            box((0.2, 3.0, 0.2), (x, y, z), pole)
            ends += [(x, y - 1.3, z + 0.2), (x, y + 1.3, z + 0.2)]
        tops.append(ends)
        box((0.8, 0.8, 1.2), (x + 0.4, y, 7.5), pole)
    for a, b in zip(*tops):
        cable(a, b, 1.6, wire, width)
        cable(a, (a[0] - 25, a[1], a[2]), 1.6, wire, width)
        cable(b, (b[0] + 25, b[1], b[2]), 1.6, wire, width)
    cable(tops[0][1], (-6.5, -4.5, 13), 0.8, wire, width)
    cable(tops[0][3], (-6.5, -4.5, 16), 0.8, wire, width)
    cable(tops[1][1], (8, -3, 14), 0.8, wire, width)
    cable(tops[1][3], (8, -3, 17), 0.8, wire, width)


def roof(tank, metal, light, sides):
    cylinder(1.5, 2.6, (5.6, 1, 21.6), tank, sides)
    for x in (4.7, 6.5):
        for y in (0.1, 1.9):
            box((0.18, 0.18, 1.4), (x, y, 19.7), metal)
    box((1.8, 1.4, 1.1), (6.4, -2, 19.55), metal)
    box((1.6, 1.6, 1.2), (-4, 2, 34.6), metal)
    box((2.2, 1.2, 0.8), (0.6, 2, 34.4), metal)
    cylinder(0.12, 9, (-3.2, 0, 38.5), metal, 6)
    box((1.4, 0.1, 0.1), (-3.2, 0, 40.5), metal)
    box((0.35, 0.35, 0.35), (-3.2, 0, 43.1), light)


def shop(front, awning, sign, bevel):
    box((9, 0.2, 2.6), (1.5, -6.05, 1.9), front)
    for i in range(4):
        box((0.2, 0.3, 2.8), (-3 + i * 3, -6.1, 1.9), awning)
    top = box((10, 1.8, 0.25), (1.5, -6.9, 3.6), awning, bevel)
    top.rotation_euler.x = 0.2
    box((3.4, 0.3, 0.9), (-5.1, -6.2, 3.9), sign, bevel)


def low_poly():
    random.seed(4)
    colors = {
        "podium": (0.20, 0.09, 0.22),
        "tower": (0.10, 0.10, 0.27),
        "wing": (0.04, 0.17, 0.25),
        "crown": (0.17, 0.09, 0.29),
    }
    dark = material("Dark", (0.02, 0.025, 0.06))
    metal = material("Metal", (0.12, 0.13, 0.2))
    orange = material("Orange", (0.6, 0.17, 0.05))
    pink = material("Pink", (1.0, 0.05, 0.4), 2.5)
    cyan = material("Cyan", (0.03, 0.75, 1.0), 2.0)
    lit = [
        material("Warm window", (1.0, 0.55, 0.16), 1.6),
        material("Cool window", (0.2, 0.7, 0.95), 1.1),
        material("Dim window", (0.25, 0.16, 0.42), 0.5),
    ]
    for name, (size, centre) in BLOCKS.items():
        box(size, centre, material(name.title(), colors[name]), 0.35)
        top = centre[2] + size[2] / 2
        box((size[0] + 0.5, size[1] + 0.5, 0.5), (centre[0], centre[1], top), dark, 0.12)
        if name in ("podium", "crown"):
            continue
        for side, spot in window_spots(size, centre, 2.1):
            if side == "front" and name == "tower" and behind_ad(spot):
                continue
            shape = (1.4, 0.16, 1.6) if side == "front" else (0.16, 1.4, 1.6)
            box(shape, spot, random.choices([dark, *lit], [5, 3, 2, 3])[0])
    box((15.3, 0.25, 0.3), (0, -6.05, 4.6), pink)
    box((0.25, 12.3, 0.3), (7.55, 0, 4.6), pink)
    box((0.3, 0.3, 14), (8.05, -3.05, 12), cyan)
    box((0.3, 0.3, 24), (-6.55, -4.55, 17), pink)
    for z in (30.2, 33):
        box((7.3, 0.3, 0.3), (-1.5, -2.55, z), cyan)
        box((0.3, 6.3, 0.3), (2.05, 0.5, z), cyan)
    ad_panel(dark, bpy.data.images.load(str(FOLDER / "ad.png")))
    shop(lit[0], orange, cyan, 0.06)
    roof(orange, metal, pink, 7)
    power_lines(metal, dark, 0.12)


def facade_images(size=1024, floors=8, columns=12, seed=2):
    """Concrete with window rows, seams, stains and lit rooms. Tiles 24 m by 24 m."""
    rng = np.random.default_rng(seed)

    def noise(cells_y, cells_x):
        grid = rng.random((cells_y, cells_x))
        y = np.linspace(0, cells_y, size, endpoint=False)
        x = np.linspace(0, cells_x, size, endpoint=False)
        y0, x0 = y.astype(int), x.astype(int)
        fy = ((1 - np.cos((y - y0) * np.pi)) / 2)[:, None]
        fx = ((1 - np.cos((x - x0) * np.pi)) / 2)[None, :]
        y1, x1 = (y0 + 1) % cells_y, (x0 + 1) % cells_x
        top = grid[y0][:, x0] * (1 - fx) + grid[y0][:, x1] * fx
        low = grid[y1][:, x0] * (1 - fx) + grid[y1][:, x1] * fx
        return top * (1 - fy) + low * fy

    grain = 0.5 * noise(8, 8) + 0.3 * noise(40, 40) + 0.2 * noise(200, 200)
    streaks = noise(5, 160) * noise(6, 30)
    shade = 0.13 + 0.12 * grain - 0.13 * streaks
    color = shade[..., None] * np.array([1.0, 0.95, 0.95])
    rust = np.clip(noise(7, 60) * noise(12, 12) - 0.42, 0, 1)[..., None] * 1.6
    color = color * (1 - rust) + np.array([0.2, 0.075, 0.03]) * rust
    glow = np.zeros_like(color)
    rough = 0.75 + 0.2 * grain
    fh, cw = size // floors, size // columns
    for f in range(floors):
        color[f * fh : f * fh + 3] *= 0.35
        for c in range(columns):
            y, x = f * fh + int(fh * 0.3), c * cw + int(cw * 0.12)
            h, w = int(fh * 0.52), int(cw * 0.76)
            pane = (slice(y, y + h), slice(x, x + w))
            color[y - 4 : y + h + 4, x - 4 : x + w + 4] *= 0.35
            color[pane] = np.array([0.012, 0.018, 0.028])
            rough[pane] = 0.12
            if rng.random() < 0.42:
                tint = [(1.0, 0.55, 0.2), (1.0, 0.72, 0.42), (0.35, 0.75, 0.9), (0.9, 0.2, 0.5)][
                    rng.choice(4, p=[0.45, 0.3, 0.18, 0.07])
                ]
                room = np.linspace(0.5, 1.0, h)[:, None, None] * np.array(tint)
                glow[pane] = room * rng.uniform(0.25, 1.0)
                blind = int(h * rng.uniform(0, 0.6))
                glow[y + h - blind : y + h, x : x + w][::4] *= 0.3
            middle = x + w // 2
            for image in (color, glow):
                image[y : y + h, middle - 2 : middle + 2] = 0.01
    return np.clip(color, 0, 1), np.clip(glow, 0, 1), np.clip(rough, 0, 1)


def to_image(name, pixels, data=False):
    size = pixels.shape[0]
    if not data:
        pixels = np.where(pixels <= 0.0031308, pixels * 12.92, 1.055 * pixels ** (1 / 2.4) - 0.055)
    image = bpy.data.images.new(name, size, size)
    if data:
        image.colorspace_settings.name = "Non-Color"
    rgba = np.ones((size, size, 4), dtype=np.float32)
    rgba[..., :3] = pixels
    image.pixels.foreach_set(rgba.ravel())
    image.pack()
    return image


def facade_material():
    color, glow, rough = facade_images()
    mat = material("Facade", (1, 1, 1))
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes["Principled BSDF"]
    orm = np.stack([np.ones_like(rough), rough, np.zeros_like(rough)], axis=-1)

    def texture(image):
        node = nodes.new("ShaderNodeTexImage")
        node.image = image
        return node.outputs["Color"]

    links.new(texture(to_image("FacadeColor", color)), shader.inputs["Base Color"])
    links.new(texture(to_image("FacadeGlow", glow)), shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 1.4
    split = nodes.new("ShaderNodeSeparateColor")
    links.new(texture(to_image("FacadeRough", orm, data=True)), split.inputs["Color"])
    links.new(split.outputs["Green"], shader.inputs["Roughness"])
    return mat


def wrap(obj, tile=24.0):
    """Maps the facade onto the sides in metres, so windows are the same size everywhere."""
    mesh = obj.data
    uv = mesh.uv_layers.active or mesh.uv_layers.new()
    low = min((obj.matrix_world @ v.co).z for v in mesh.vertices)
    for face in mesh.polygons:
        for loop in face.loop_indices:
            point = obj.matrix_world @ mesh.vertices[mesh.loops[loop].vertex_index].co
            if abs(face.normal.z) > 0.7:
                uv.data[loop].uv = (point.x / 900, point.y / 900 + 0.004)
            else:
                along = point.x if abs(face.normal.y) > 0.7 else point.y + 6
                uv.data[loop].uv = (along / tile, (point.z - low) / tile)


def detailed():
    random.seed(7)
    facade = facade_material()
    concrete = material("Concrete", (0.09, 0.085, 0.09), roughness=0.85)
    steel = material("Steel", (0.13, 0.135, 0.15), roughness=0.45, metallic=0.6)
    rust = material("Rust", (0.19, 0.07, 0.03), roughness=0.9)
    rubber = material("Cable", (0.012, 0.012, 0.015), roughness=0.6)
    warm = material("Shop light", (1.0, 0.5, 0.18), 1.8)
    red = material("Red neon", (1.0, 0.04, 0.12), 3.0)
    blue = material("Blue neon", (0.05, 0.45, 1.0), 2.5)
    for name, (size, centre) in BLOCKS.items():
        block = box(size, centre, concrete if name == "podium" else facade)
        if name != "podium":
            bpy.context.view_layer.update()
            wrap(block)
        top = centre[2] + size[2] / 2
        for dx, dy, w, d in (
            (0, -size[1] / 2, size[0] + 0.4, 0.3),
            (0, size[1] / 2, size[0] + 0.4, 0.3),
            (-size[0] / 2, 0, 0.3, size[1] + 0.4),
            (size[0] / 2, 0, 0.3, size[1] + 0.4),
        ):
            box((w, d, 1.0), (centre[0] + dx, centre[1] + dy, top + 0.2), concrete, 0.05)
        if name in ("podium", "crown"):
            continue
        for side, spot in window_spots(size, centre, 2.0):
            if side == "front" and name == "tower" and behind_ad(spot):
                continue
            x, y, z = spot
            if random.random() < 0.3:
                shape = (0.9, 0.6, 0.6) if side == "front" else (0.6, 0.9, 0.6)
                box(shape, (x, y, z - 1.05), steel, 0.04)
            elif random.random() < 0.18:
                deep = (1.9, 1.0, 0.12) if side == "front" else (1.0, 1.9, 0.12)
                out = Vector((0, -0.5, 0)) if side == "front" else Vector((0.5, 0, 0))
                base = Vector((x, y, z - 1.0)) + out
                box(deep, base, concrete)
                rail = (1.9, 0.05, 0.05) if side == "front" else (0.05, 1.9, 0.05)
                for height in (0.35, 0.7):
                    box(rail, base + out * 0.95 + Vector((0, 0, height)), rust)
    for i in range(8):
        z = 6.5 + i * 2.9
        beam((3.58, -3.6, z), (3.58, -3.6, z + 2.9), 0.22, rust)
        box((0.35, 0.35, 0.12), (3.58, -3.6, z), steel)
    for y in (-2, -1.4, 4.2):
        beam((7.6, y, 0), (7.6, y, 5), 0.25, steel)
    box((15.1, 0.12, 0.12), (0, -6.12, 4.75), red)
    box((0.12, 12.1, 0.12), (7.62, 0, 4.75), red)
    box((0.12, 0.12, 13), (8.08, -3.08, 12), blue)
    box((0.25, 2.0, 6.0), (8.3, -1.6, 14.5), steel)
    for i in range(5):
        box((0.1, 1.5, 0.75), (8.45, -1.6, 12.3 + i * 1.1), blue if i % 2 else red)
    ad_panel(steel, bpy.data.images.load(str(FOLDER / "ad.png")))
    for i in range(16):
        box((4.6, 0.12, 0.08), (AD_CENTRE[0], AD_CENTRE[1] + 0.62, 9.5 + i * 1.9), steel)
    shop(warm, rust, red, 0.03)
    roof(rust, steel, red, 20)
    power_lines(rust, rubber, 0.07)


def neon_line():
    random.seed(11)
    black = material("Black", (0.006, 0.007, 0.018), roughness=0.5)
    cyan = material("Cyan line", (0.02, 0.8, 1.0), 2.2)
    pink = material("Pink line", (1.0, 0.03, 0.55), 2.4)
    violet = material("Violet line", (0.28, 0.09, 0.9), 1.6)
    dim = material("Dim line", (0.03, 0.16, 0.3), 0.8)
    colors = {"podium": pink, "tower": cyan, "wing": violet, "crown": pink}
    for name, (size, centre) in BLOCKS.items():
        box(size, centre, black)
        for a, b in edges(size, centre):
            beam(a, b, 0.2, colors[name])
        if name in ("podium", "crown"):
            continue
        front, right = centre[1] - size[1] / 2, centre[0] + size[0] / 2
        for floor in range(1, int(size[2] / 1.5)):
            z = centre[2] - size[2] / 2 + floor * 1.5
            for axis in (0, 1):
                start = centre[axis] - size[axis] / 2 + 0.6
                end = centre[axis] + size[axis] / 2 - 0.6
                while start < end - 0.5:
                    length = min(random.uniform(0.6, 3.0), end - start)
                    middle = start + length / 2
                    hidden = axis == 0 and name == "tower" and abs(middle - AD_CENTRE[0]) < 2.8
                    if random.random() < 0.62 and not hidden:
                        mat = random.choices([dim, colors[name], pink], [7, 3, 1])[0]
                        shape = (length, 0.1, 0.16) if axis == 0 else (0.1, length, 0.16)
                        place = (middle, front, z) if axis == 0 else (right, middle, z)
                        box(shape, place, mat)
                    start += length + 0.5
    ad_panel(black, bpy.data.images.load(str(FOLDER / "ad.png")))
    x, y, z = AD_CENTRE
    for a, b in edges((AD_SIZE[0] + 0.5, 0.5, AD_SIZE[1] + 0.5), (x, y + 0.3, z)):
        beam(a, b, 0.14, pink)
    box((9, 0.15, 2.6), (1.5, -6.05, 1.9), dim)
    for i in range(7):
        box((0.12, 0.2, 2.6), (-3 + i * 1.5, -6.1, 1.9), cyan)
    box((10, 1.6, 0.2), (1.5, -6.8, 3.5), pink)
    box((3.4, 0.3, 0.9), (-5.1, -6.2, 3.9), violet)
    cylinder(1.5, 2.6, (5.6, 1, 20.6), black, 12)
    for height in (19.4, 20.6, 21.9):
        cylinder(1.56, 0.14, (5.6, 1, height), violet, 12)
    beam((-3.2, 0, 34), (-3.2, 0, 43), 0.16, cyan)
    box((0.4, 0.4, 0.4), (-3.2, 0, 43.1), pink)
    power_lines(dim, dim, 0.08)


def make_ad():
    """Renders the ad: a tall strip that repeats, so it can scroll without a seam."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 8
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = 256, 2048
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 8
    camera.location = (0, 0, 5)
    scene.collection.objects.link(camera)
    scene.camera = camera

    def flat(name, color):
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        nodes.clear()
        glow = nodes.new("ShaderNodeEmission")
        glow.inputs["Color"].default_value = (*color, 1)
        links.new(glow.outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs[0])
        return mat

    pink, cyan, dark, white, yellow = (
        flat("p", (0.95, 0.02, 0.32)),
        flat("c", (0.0, 0.42, 0.62)),
        flat("d", (0.02, 0.01, 0.06)),
        flat("w", (1, 1, 1)),
        flat("y", (1.0, 0.62, 0.05)),
    )

    def text(body, y, width, mat, height=None):
        curve = bpy.data.curves.new(body, "FONT")
        curve.body = body
        curve.align_x, curve.align_y = "CENTER", "CENTER"
        curve.offset = 0.012
        obj = bpy.data.objects.new(body, curve)
        scene.collection.objects.link(obj)
        curve.materials.append(mat)
        bpy.context.view_layer.update()
        scale = width / obj.dimensions.x
        obj.scale = (scale, height / obj.dimensions.y if height else scale, 1)
        obj.location = (0, y, 0.1)

    for mat, low, high in ((pink, 0, 4), (dark, -2, 0), (cyan, -4, -2)):
        bpy.ops.mesh.primitive_plane_add(size=1, location=(0, (low + high) / 2, 0))
        plane = bpy.context.object
        plane.scale = (1, high - low, 1)
        plane.data.materials.append(mat)
    text("AIR", 3.2, 0.82, white, 0.95)
    text("PLUS", 2.2, 0.82, white, 0.55)
    text("BREATHE", 1.35, 0.84, white)
    text("LIKE AN", 1.02, 0.84, white)
    text("OWNER", 0.66, 0.84, white)
    text("$9", -0.65, 0.7, yellow, 0.75)
    text("A DAY", -1.45, 0.8, yellow)
    text("OR HOLD", -2.6, 0.84, white)
    text("YOUR", -3.0, 0.84, white)
    text("BREATH", -3.45, 0.84, white)
    scene.render.filepath = str(FOLDER / "ad.png")
    bpy.ops.render.render(write_still=True)


def export(name, make):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make()
    groups = {}
    for obj in list(bpy.context.scene.objects):
        groups.setdefault(obj.data.materials[0].name, []).append(obj)
    triangles = 0
    for label, objects in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        if len(objects) > 1:
            bpy.ops.object.join()
        joined = bpy.context.view_layer.objects.active
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        joined.name = label
        joined.data.calc_loop_triangles()
        triangles += len(joined.data.loop_triangles)
    path = FOLDER / f"{name}.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(path), export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88
    )
    print(f"{name}: {triangles} triangles, {len(groups)} materials, {path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    make_ad()
    export("low_poly", low_poly)
    export("detailed", detailed)
    export("neon_line", neon_line)
