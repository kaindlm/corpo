"""Builds the district models and the wall textures they share.

Run: python art/models/districts.py
Writes assets/models/districts/<industry>_<level>.glb, lot.glb and assets/textures/facade_*.png.
Lengths are in metres and get scaled so a 32 m plot becomes 4 units in the game. The camera only
sees the front (-Y in Blender, +Z in Godot) and the right (+X), so detail goes on those sides.
The models carry no textures: the game matches materials by name.
"""

import math
import random
import sys
from pathlib import Path

import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art/samples/building_styles"))
from build import facade_images  # noqa: E402  The style Matt chose.

MODELS = ROOT / "assets/models/districts"
TEXTURES = ROOT / "assets/textures"
SCALE = 0.125
TILE = 24.0
MATERIALS = ["Facade", "Concrete", "Steel", "Rust", "Lamp", "Neon", "Ad"]


class Block:
    """Collects simple shapes into one mesh, grouped by material."""

    def __init__(self, seed):
        self.points, self.faces, self.uvs, self.slots = [], [], [], []
        self.random = random.Random(seed)

    def face(self, points, slot, uvs=None):
        start = len(self.points)
        self.points += points
        self.faces.append(tuple(range(start, start + len(points))))
        self.uvs += uvs or [(0, 0)] * len(points)
        self.slots.append(MATERIALS.index(slot))

    def box(self, size, centre, slot, sides="frbkt"):
        """Sides are front, right, back, left (k) and top. Bottoms are never seen."""
        (w, d, h), (x, y, z) = size, centre
        x0, x1, y0, y1, z0, z1 = x - w / 2, x + w / 2, y - d / 2, y + d / 2, z - h / 2, z + h / 2
        shift = self.shift if slot == "Facade" else 0
        quads = {
            "f": ([(x0, y0), (x1, y0)], w),
            "r": ([(x1, y0), (x1, y1)], d),
            "b": ([(x1, y1), (x0, y1)], w),
            "k": ([(x0, y1), (x0, y0)], d),
        }
        for side in sides:
            if side == "t":
                top = [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
                self.face(top, "Concrete" if slot == "Facade" else slot)
                continue
            (a, b), length = quads[side]
            points = [(*a, z0), (*b, z0), (*b, z1), (*a, z1)]
            u = [shift, shift + max(1, round(length / 2)) * 2 / TILE]
            v = [0, max(1, round(h / 3)) * 3 / TILE]
            self.face(points, slot, [(u[0], v[0]), (u[1], v[0]), (u[1], v[1]), (u[0], v[1])])

    @property
    def shift(self):
        """Starts each wall at a different window, so neighbors don't light up alike."""
        return self.random.randrange(12) / 12

    def lathe(self, profile, centre, slot, sides=16):
        """Turns (radius, height) pairs around an upright axis, and caps the top."""
        x, y, z = centre
        rings = [
            [
                (x + r * math.cos(i * math.tau / sides), y + r * math.sin(i * math.tau / sides), z + h)
                for i in range(sides)
            ]
            for r, h in profile
        ]
        for low, high in zip(rings, rings[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                self.face([low[i], low[j], high[j], high[i]], slot)
        self.face(rings[-1], slot)

    def pipe(self, start, end, width, slot):
        """A square beam between any two points."""
        a, b = np.array(start, float), np.array(end, float)
        along = (b - a) / np.linalg.norm(b - a)
        side = np.cross(along, (0, 0, 1) if abs(along[2]) < 0.9 else (1, 0, 0))
        side *= width / 2 / np.linalg.norm(side)
        up = np.cross(side, along)
        corners = [side + up, up - side, -side - up, side - up]
        for i in range(4):
            j = (i + 1) % 4
            self.face([tuple(p) for p in (a + corners[i], a + corners[j], b + corners[j], b + corners[i])], slot)

    def wire(self, start, end, sag):
        points = []
        for i in range(7):
            t = i / 6
            p = [s + (e - s) * t for s, e in zip(start, end)]
            p[2] -= sag * 4 * t * (1 - t)
            points.append(p)
        for a, b in zip(points, points[1:]):
            self.pipe(a, b, 0.14, "Steel")

    def ad(self, centre, width, height, side="f"):
        """A panel for the game's scrolling ads. One full ad is four times as tall as it is wide."""
        x, y, z = centre
        w, h = width / 2, height / 2
        turns = height / width / 4
        uvs = [(0, 1 - turns), (1, 1 - turns), (1, 1), (0, 1)]
        if side == "f":
            self.box((width + 0.7, 0.5, height + 0.7), (x, y + 0.3, z), "Steel")
            points = [(x - w, y, z - h), (x + w, y, z - h), (x + w, y, z + h), (x - w, y, z + h)]
        else:
            self.box((0.5, width + 0.7, height + 0.7), (x - 0.3, y, z), "Steel")
            points = [(x, y - w, z - h), (x, y + w, z - h), (x, y + w, z + h), (x, y - w, z + h)]
        self.face(points, "Ad", uvs)

    def tower(self, x, y, w, d, floors, base=0.0, ad=None, neon=True, clutter=True):
        """A block of windows with a parapet, air conditioners and pipes. Returns its height."""
        h = floors * 3.0
        self.box((w, d, h), (x, y, base + h / 2), "Facade")
        top = base + h
        for dx, dy, bw, bd in (
            (0, -d / 2, w + 0.4, 0.4),
            (0, d / 2, w + 0.4, 0.4),
            (-w / 2, 0, 0.4, d + 0.4),
            (w / 2, 0, 0.4, d + 0.4),
        ):
            self.box((bw, bd, 1.0), (x + dx, y + dy, top + 0.2), "Concrete")
        for floor in range(floors if clutter else 0):
            z = base + floor * 3 + 0.6
            for _ in range(max(1, int(w / 5))):
                if self.random.random() < 0.5:
                    along = x - w / 2 + 1 + 2 * self.random.randrange(max(1, int(w / 2)))
                    self.box((0.9, 0.6, 0.6), (along, y - d / 2 - 0.3, z), "Steel", "frkt")
                else:
                    along = y - d / 2 + 1 + 2 * self.random.randrange(max(1, int(d / 2)))
                    self.box((0.6, 0.9, 0.6), (x + w / 2 + 0.3, along, z), "Steel", "frbt")
        if clutter:
            self.box((0.3, 0.3, h), (x + w / 2 + 0.15, y - d / 2 + 0.6, base + h / 2), "Rust", "fr")
            self.box((2, 1.6, 1.2), (x + w * 0.15, y + d * 0.15, top + 0.6), "Steel")
        if neon:
            self.box((w + 0.7, 0.2, 0.3), (x, y - d / 2 - 0.25, top + 0.4), "Neon", "ft")
            self.box((0.2, d + 0.7, 0.3), (x + w / 2 + 0.25, y, top + 0.4), "Neon", "rt")
        if ad:
            width = min(ad, w - 0.8)
            self.ad((x, y - d / 2 - 0.7, base + h * 0.56), width, min(h * 0.8, width * 6))
        return top

    def shops(self, x, y, w, d):
        """A lit ground floor under a building."""
        self.box((w, d, 3.6), (x, y, 1.8), "Concrete")
        self.box((w - 1.6, 0.1, 2.0), (x, y - d / 2 - 0.06, 1.5), "Lamp", "f")
        self.box((0.1, d - 1.6, 2.0), (x + w / 2 + 0.06, y, 1.5), "Lamp", "r")
        self.box((w, 1.2, 0.2), (x, y - d / 2 - 0.6, 3.0), "Rust")
        self.box((1.2, d, 0.2), (x + w / 2 + 0.6, y, 3.0), "Rust")
        return 3.6

    def mast(self, x, y, base, height):
        for dx, dy in ((-0.7, -0.7), (0.7, -0.7), (0, 0.8)):
            self.pipe((x + dx, y + dy, base), (x, y, base + height), 0.25, "Steel")
        for i in range(1, 4):
            z = base + height * i / 5
            self.box((1.6 - i * 0.3, 1.6 - i * 0.3, 0.15), (x, y, z), "Steel")
        self.box((0.6, 0.6, 0.6), (x, y, base + height), "Neon")

    def tank(self, x, y, base, radius=1.6, height=3.0):
        self.lathe([(radius, 1), (radius, 1 + height), (0.2, 1.8 + height)], (x, y, base), "Rust", 12)
        for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            at = (x + dx * radius * 0.6, y + dy * radius * 0.6, base + 0.5)
            self.box((0.2, 0.2, 1.0), at, "Steel", "fr")

    def poles(self):
        """Power lines along the front street."""
        tops = []
        for x in (-15.5, 15.5):
            self.box((0.35, 0.35, 9), (x, -15.5, 4.5), "Rust")
            self.box((0.2, 2.6, 0.2), (x, -15.5, 8.2), "Rust")
            tops.append([(x, -16.6, 8.4), (x, -14.4, 8.4)])
        for a, b in zip(*tops):
            self.wire(a, b, 1.3)

    def save(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([tuple(c * SCALE for c in p) for p in self.points], [], self.faces)
        used = sorted(set(self.slots))
        for slot in used:
            mesh.materials.append(bpy.data.materials[MATERIALS[slot]])
        mesh.polygons.foreach_set("material_index", [used.index(s) for s in self.slots])
        layer = mesh.uv_layers.new()
        layer.data.foreach_set("uv", [c for uv in self.uvs for c in uv])
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        bpy.ops.export_scene.gltf(
            filepath=str(MODELS / f"{name}.glb"), export_format="GLB", export_yup=True
        )
        triangles = sum(len(face) - 2 for face in self.faces)
        print(f"{name}: {triangles} triangles, {len(used)} materials")
        bpy.data.objects.remove(obj)


def power(block, level):
    block.box((11, 13, 7), (9, 7, 3.5), "Concrete")
    block.box((11.4, 0.2, 0.4), (9, 0.4, 6), "Neon", "f")
    block.box((0.2, 13.4, 0.4), (14.6, 7, 6), "Neon", "r")
    for i in range(4):
        block.box((1.6, 0.1, 2.4), (5 + i * 2.6, 0.44, 2.6), "Lamp", "f")
    for x, y in [(-8, 7), (-8, -7), (2, -8)][:level]:
        shape = [(6.2, 0), (5.2, 5), (4.3, 11), (4.1, 14), (4.6, 18)]
        block.lathe(shape, (x, y, 0), "Concrete", 20)
        block.lathe([(4.75, 17), (4.75, 17.5)], (x, y, 0), "Neon", 20)
        block.lathe([(4.0, 18.05), (3.9, 18.1)], (x, y, 0), "Steel", 20)
    for i in range(3):
        x = 8 + i * 2.8
        block.box((1.8, 2.2, 2.4), (x, -5, 1.2), "Steel")
        block.box((0.3, 0.3, 1.4), (x, -5, 3.1), "Rust")
    for x in (7, 14):
        block.pipe((x - 1, -10.5, 0), (x, -10.5, 13), 0.3, "Steel")
        block.pipe((x + 1, -10.5, 0), (x, -10.5, 13), 0.3, "Steel")
        block.box((4, 0.25, 0.25), (x, -10.5, 11), "Steel")
    for dx in (-1.8, 1.8):
        block.wire((7 + dx, -10.5, 11), (14 + dx, -10.5, 11), 1)
    top = block.tower(10, 9, 7, 7, 3 + level * 2, 7, ad=4 if level > 1 else None)
    block.mast(10, 10, top, 6)


def factory(block, level):
    halls = [(-7, 5, 16, 18), (-7, -9, 16, 9), (8, 6, 13, 16)][: level + 0 if level > 1 else 1]
    for x, y, w, d in halls:
        block.box((w, d, 7), (x, y, 3.5), "Concrete")
        teeth = int(d / 4.5)
        for i in range(teeth):
            y0 = y - d / 2 + i * d / teeth
            y1 = y0 + d / teeth
            left, right = x - w / 2, x + w / 2
            block.face([(left, y0, 7), (right, y0, 7), (right, y0, 9.6), (left, y0, 9.6)], "Lamp")
            block.face([(left, y0, 9.6), (right, y0, 9.6), (right, y1, 7), (left, y1, 7)], "Steel")
            block.face([(right, y0, 7), (right, y1, 7), (right, y0, 9.6)], "Rust")
        block.box((w + 0.3, 0.2, 0.4), (x, y - d / 2 - 0.1, 6.2), "Neon", "f")
        block.box((0.2, d + 0.3, 0.4), (x + w / 2 + 0.1, y, 6.2), "Neon", "r")
        for i in range(int(w / 4)):
            block.box((2.4, 0.1, 3), (x - w / 2 + 2.4 + i * 4, y - d / 2 - 0.06, 1.8), "Steel", "f")
    if level < 3:
        for i, at in enumerate([(6, 11), (12, 11), (6, 4), (12, 4)]):
            block.tank(*at, 0, 2.3, 4 + i % 2 * 2)
    for i in range(level + 1):
        x = -13 + i * 4.5
        block.lathe([(1.3, 0), (0.95, 20 + level * 2)], (x, 12.5, 0), "Rust", 12)
        block.lathe([(1.2, 0), (1.2, 0.5)], (x, 12.5, 17 + level * 2), "Neon", 12)
    base = block.shops(9, -8, 11, 9)
    top = block.tower(9, -8, 9, 7, 2 + level * 2, base, ad=4)
    block.tank(8, -7, top)
    for z in (4, 5.2):
        block.pipe((1, -2.5, z), (13, -2.5, z), 0.5, "Rust")
    block.box((0.4, 0.4, 5), (4, -2.5, 2.5), "Steel")


def clinic(block, level):
    base = block.shops(-1, 3, 26, 20)
    top = block.tower(-5, 5, 13, 12, 3 + level * 3, base, clutter=False)
    for z in range(1, level + 2):
        block.box((13.6, 0.4, 0.5), (-5, -1.1, base + z * 6 - 3), "Concrete", "ft")
    size = 5 + level
    middle = base + 9 * level / 3 + 5
    block.box((size, 0.5, size * 0.32), (-5, -1.5, middle), "Neon")
    block.box((size * 0.32, 0.5, size), (-5, -1.5, middle), "Neon")
    block.lathe([(4.6, 0), (4.6, 0.8)], (-5, 5, top), "Steel", 20)
    block.lathe([(3.6, 0.8), (3.6, 0.9)], (-5, 5, top), "Lamp", 20)
    if level > 1:
        side = block.tower(8, 6, 8, 11, 2 + level * 2, base, ad=5)
        block.tank(8, 8, side)
    if level > 2:
        block.box((6, 2.4, 2.6), (3, 4, base + 12), "Facade")
    for i in range(3):
        block.box((2.2, 4.4, 2.0), (-10 + i * 4, -11.5, 1.2), "Concrete")
        block.box((1.6, 0.6, 0.3), (-10 + i * 4, -12, 2.35), "Neon")
    block.box((6, 4, 3), (8, -11, 1.5), "Concrete")
    block.box((5, 0.1, 1.6), (8, -13.05, 1.5), "Lamp", "f")


def housing(block, level):
    spots = [(-9, 8, 10, 9), (5, 9, 13, 8), (-9, -6, 9, 10), (8, -5, 9, 9)]
    for i, (x, y, w, d) in enumerate(spots):
        base = block.shops(x, y, w + 1.4, d + 1.4)
        floors = 2 + level * 2 + (3 if i < 2 else 0) + block.random.randrange(level + 1)
        top = block.tower(x, y, w, d, floors, base, ad=4 if i == 3 or (i == 0 and level > 1) else None)
        for floor in range(1, floors):
            z = base + floor * 3
            if i != 3 and block.random.random() < 0.6:
                block.box((w * 0.5, 1.1, 0.15), (x + w * 0.2, y - d / 2 - 0.55, z), "Concrete")
                block.box((w * 0.5, 0.1, 0.5), (x + w * 0.2, y - d / 2 - 1.05, z + 0.5), "Rust")
        if block.random.random() < 0.7:
            block.tank(x - w * 0.2, y + d * 0.1, top)
        if level > 2 and i < 2:
            block.tower(x + 1, y, w * 0.6, d * 0.6, 3, top, clutter=False)
    for z in (9, 12):
        block.wire((-4.5, -6, z), (3.5, -5, z + 1), 1.2)


def media(block, level):
    base = block.shops(0, 2, 27, 22)
    block.box((27.3, 0.2, 0.5), (0, -9.1, 3.9), "Neon", "ft")
    top = block.tower(-6, 5, 11, 11, 4 + level * 3, base, ad=8)
    block.ad((-0.4, 5, base + 6 + level * 3), 6, 8 + level * 5, "r")
    block.mast(-6, 6, top, 10 + level * 2)
    second = block.tower(8, 6, 9, 10, 2 + level * 2, base, ad=6)
    block.lathe([(0.4, 0), (0.4, 1.6), (3.4, 3.6), (3.5, 3.8)], (8, 7, second), "Steel", 16)
    block.lathe([(0.3, 3.8), (0.3, 5.4)], (8, 7, second), "Neon", 8)
    if level > 1:
        block.box((14, 6, 5), (3, -5, base + 2.5), "Facade")
        block.ad((3, -8.6, base + 5), 12, 7)
    if level > 2:
        block.tower(1.5, 7, 6, 7, 14, base, clutter=False)
    block.box((5, 3, 3), (-9, -12, 1.5), "Concrete")
    block.box((4, 0.1, 1.6), (-9, -13.55, 1.6), "Lamp", "f")


def security(block, level):
    for x, y, w, d in ((0, -13, 28, 1), (13.5, 0, 1, 27), (0, 13.5, 28, 1), (-13.5, 0, 1, 27)):
        block.box((w, d, 4), (x, y, 2), "Concrete")
        block.box((w + 0.1, d + 0.1, 0.2), (x, y, 4), "Neon")
    for x, y in [(12.5, -12), (-12.5, -12), (12.5, 12.5), (-12.5, 12.5)][: 1 + level]:
        block.box((2.6, 2.6, 9), (x, y, 4.5), "Concrete")
        block.box((3.8, 3.8, 1.8), (x, y, 9.6), "Lamp")
        block.box((4.4, 4.4, 0.5), (x, y, 10.8), "Steel")
    height = 7 + level * 4
    block.box((17, 13, height), (-2, 3, height / 2), "Concrete")
    for i in range(height // 3):
        block.box((15, 0.1, 0.5), (-2, -3.55, 2.5 + i * 3), "Lamp", "f")
        block.box((0.1, 11, 0.5), (6.55, 3, 2.5 + i * 3), "Lamp", "r")
    block.box((17.4, 0.3, 0.4), (-2, -3.6, height), "Neon", "ft")
    block.box((0.3, 13.4, 0.4), (6.6, 3, height), "Neon", "rt")
    top = block.tower(-4, 4, 9, 8, 1 + level, height, ad=4 if level > 1 else None)
    block.mast(-4, 5, top, 8)
    block.lathe([(3, 0), (3, 0.4)], (3.5, 6, height), "Steel", 16)
    for i in range(4):
        block.box((2, 4, 1.8), (-9 + i * 3.4, -9, 0.9), "Steel")
        block.box((1.4, 0.4, 0.25), (-9 + i * 3.4, -9, 1.95), "Neon")


def lot(block):
    for x, y, w, d in ((0, -13, 28, 0.2), (13.5, 0, 0.2, 27), (-13.5, 0, 0.2, 27)):
        block.box((w, d, 2.2), (x, y, 1.1), "Steel")
    for _ in range(16):
        size = [block.random.uniform(1, 4) for _ in range(3)]
        at = (block.random.uniform(-10, 10), block.random.uniform(-9, 11), size[2] / 4)
        block.box((size[0], size[1], size[2] / 2), at, block.random.choice(["Concrete", "Rust"]))
    for x in (-3.5, 3.5):
        block.box((0.4, 0.4, 5), (x, -13, 2.5), "Steel")
    block.ad((0, -13.6, 8), 7, 7)


def save_textures():
    color, glow, rough = facade_images()
    for name, pixels in (("color", color), ("glow", glow)):
        pixels = np.where(pixels <= 0.0031308, pixels * 12.92, 1.055 * pixels ** (1 / 2.4) - 0.055)
        write_png(TEXTURES / f"facade_{name}.png", pixels)
    write_png(TEXTURES / "facade_rough.png", np.repeat(rough[..., None], 3, axis=2))


def write_png(path, pixels):
    size = pixels.shape[0]
    image = bpy.data.images.new(path.stem, size, size)
    rgba = np.ones((size, size, 4), dtype=np.float32)
    rgba[..., :3] = pixels
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw = str(path)
    image.file_format = "PNG"
    image.save()


def main():
    MODELS.mkdir(parents=True, exist_ok=True)
    TEXTURES.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    save_textures()
    for name in MATERIALS:
        bpy.data.materials.new(name)
    for number, build in enumerate((power, factory, clinic, housing, media, security)):
        for level in (1, 2, 3):
            block = Block(number)
            build(block, level)
            block.poles()
            block.save(f"{build.__name__}_{level}")
    block = Block(9)
    lot(block)
    block.poles()
    block.save("lot")


main()
