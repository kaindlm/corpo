"""Makes the wall and ad textures for the city look sample.

Run: python art/samples/city_look/build.py
Writes the PNG files beside this file. render.gd builds the city from them.
"""

from pathlib import Path

import bpy
import numpy as np

FOLDER = Path(__file__).resolve().parent
SIZE = 1024
FLOORS = 8
FONTS = Path(bpy.utils.system_resource("DATAFILES")) / "fonts"

WARM = [(1.0, 0.52, 0.18), (1.0, 0.7, 0.38), (0.4, 0.8, 0.95), (1.0, 0.2, 0.5)]
# name: windows across, window width and height as a share of the bay, share lit, wall colour
WALLS = {
    "homes": (12, 0.62, 0.5, 0.45, (0.30, 0.27, 0.27)),
    "offices": (8, 0.94, 0.72, 0.5, (0.10, 0.13, 0.17)),
    "works": (6, 0.8, 0.32, 0.3, (0.27, 0.19, 0.14)),
}


def noise(rng, down, across):
    """Smooth random values that tile."""
    grid = rng.random((down, across))
    y, x = np.linspace(0, down, SIZE, False), np.linspace(0, across, SIZE, False)
    y0, x0 = y.astype(int), x.astype(int)
    fy = ((1 - np.cos((y - y0) * np.pi)) / 2)[:, None]
    fx = ((1 - np.cos((x - x0) * np.pi)) / 2)[None, :]
    y1, x1 = (y0 + 1) % down, (x0 + 1) % across
    top = grid[y0][:, x0] * (1 - fx) + grid[y0][:, x1] * fx
    low = grid[y1][:, x0] * (1 - fx) + grid[y1][:, x1] * fx
    return top * (1 - fy) + low * fy


def room(rng, high, wide):
    """One lit window: brighter towards the ceiling, with furniture, people and blinds."""
    tint = np.array(WARM[rng.choice(4, p=[0.42, 0.33, 0.18, 0.07])])
    fall = np.linspace(0.35, 1.0, high)[:, None] * np.ones((1, wide))
    lamp = rng.uniform(0.15, 0.85) * wide
    fall *= 0.55 + 0.6 * np.exp(-(((np.arange(wide) - lamp) / (wide * 0.35)) ** 2))
    for _ in range(rng.integers(1, 4)):
        left = rng.integers(0, max(1, wide - 6))
        span = rng.integers(4, max(5, wide // 3))
        fall[: int(high * rng.uniform(0.15, 0.5)), left : left + span] *= 0.3
    kind = rng.random()
    if kind < 0.35:
        fall[high - int(high * rng.uniform(0.2, 0.8)) :][::4] *= 0.35
    elif kind < 0.55:
        side = int(wide * rng.uniform(0.2, 0.45))
        fall[:, :side] *= 0.45
    return fall[..., None] * tint * rng.uniform(0.3, 1.0)


def wall(name, seed):
    across, share_w, share_h, lit, base = WALLS[name]
    rng = np.random.default_rng(seed)
    grain = 0.5 * noise(rng, 8, 8) + 0.3 * noise(rng, 40, 40) + 0.2 * noise(rng, 200, 200)
    streaks = noise(rng, 4, 170) * noise(rng, 6, 30)
    color = np.array(base) * (0.55 + 0.75 * grain - 0.6 * streaks)[..., None]
    rust = np.clip(noise(rng, 6, 70) * noise(rng, 12, 12) - 0.42, 0, 1)[..., None] * 1.8
    color = color * (1 - rust) + np.array([0.26, 0.09, 0.035]) * rust
    glow, height = np.zeros_like(color), 0.6 + 0.1 * grain
    fh, cw = SIZE // FLOORS, SIZE // across
    for floor in range(FLOORS):
        low = floor * fh
        color[low : low + 5] *= 1.35
        color[low + 5 : low + 9] *= 0.4
        height[low : low + 5] = 1.0
        dark_floor = rng.random() < 0.12
        for bay in range(across):
            w, h = int(cw * share_w), int(fh * share_h)
            x, y = bay * cw + (cw - w) // 2, low + int((fh - h) * 0.6)
            color[y - 3 : y + h + 3, max(0, x - 3) : x + w + 3] *= 0.45
            color[y - 6 : y - 3, max(0, x - 5) : x + w + 5] *= 1.7
            pane = (slice(y, y + h), slice(x, x + w))
            color[pane] = np.array([0.012, 0.02, 0.034])
            height[pane] = 0.1
            if rng.random() < lit and not dark_floor:
                glow[pane] = room(rng, h, w)
            for part in range(1, 3 if name != "offices" else 2):
                bar = x + w * part // (3 if name != "offices" else 2)
                color[y : y + h, bar - 1 : bar + 2] = np.array(base) * 0.4
                glow[y : y + h, bar - 1 : bar + 2] = 0
    dx = np.roll(height, -1, 1) - np.roll(height, 1, 1)
    dy = np.roll(height, -1, 0) - np.roll(height, 1, 0)
    normal = np.stack([-dx * 1.6, -dy * 1.6, np.ones_like(dx)], -1)
    normal = normal / np.linalg.norm(normal, axis=-1, keepdims=True) * 0.5 + 0.5
    save(f"{name}_color", np.clip(color, 0, 1))
    save(f"{name}_glow", np.clip(glow, 0, 1))
    save(f"{name}_normal", normal, data=True)


def save(name, pixels, data=False):
    if not data:
        pixels = np.where(pixels <= 0.0031308, pixels * 12.92, 1.055 * pixels ** (1 / 2.4) - 0.055)
    image = bpy.data.images.new(name, SIZE, SIZE)
    rgba = np.ones((SIZE, SIZE, 4), dtype=np.float32)
    rgba[..., :3] = pixels
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw = str(FOLDER / f"{name}.png")
    image.file_format = "PNG"
    image.save()


PINK, CYAN, DARK = (0.95, 0.02, 0.28), (0.0, 0.36, 0.6), (0.012, 0.01, 0.045)
WHITE, YELLOW, RED = (1, 1, 1), (1.0, 0.55, 0.03), (0.75, 0.012, 0.01)
TEAL, BLACK = (0.0, 0.45, 0.32), (0.004, 0.004, 0.008)
# Tall ads repeat from top to bottom so they can scroll. Each line: text, middle, height, colour
TALL = [
    (DARK, PINK, [("SLEEP", 3.2, 0.62, WHITE), ("LESS", 2.45, 0.62, WHITE), ("OWE", 1.0, 0.8, YELLOW),
     ("LESS", 0.15, 0.62, YELLOW), ("HALCYON", -2.2, 0.2, WHITE), ("CREDIT", -2.6, 0.24, WHITE)]),
    (RED, BLACK, [("RENT", 3.1, 0.7, WHITE), ("YOUR", 2.3, 0.6, WHITE), ("LUNGS", 1.5, 0.6, WHITE),
     ("BACK", 0.7, 0.7, WHITE), ("FROM", -1.8, 0.22, WHITE), ("$49", -2.5, 0.75, YELLOW)]),
    (CYAN, DARK, [("MERCY", 3.1, 0.55, WHITE), ("NOW IN", 2.2, 0.3, WHITE), ("3", 0.9, 1.5, YELLOW),
     ("TIERS", -0.4, 0.45, WHITE), ("BASIC", -2.0, 0.24, WHITE), ("PLUS", -2.5, 0.28, WHITE),
     ("HUMAN", -3.0, 0.26, YELLOW)]),
    (YELLOW, BLACK, [("WATER", 3.1, 0.6, BLACK), ("ALMOST", 2.2, 0.35, BLACK),
     ("CLEAR", 1.6, 0.5, BLACK), ("NOW", -1.6, 0.6, YELLOW), ("LEGAL", -2.4, 0.5, YELLOW)]),
]
WIDE = [
    (PINK, [("SMILE", 0.42, 0.62, WHITE), ("IT'S BILLABLE", -0.45, 0.3, WHITE)]),
    (BLACK, [("CLEAN AIR", 0.35, 0.5, (0.1, 0.8, 1.0)), ("FIRST MINUTE FREE", -0.45, 0.26, WHITE)]),
    (YELLOW, [("DEBT", 0.4, 0.7, BLACK), ("NOW HEREDITARY", -0.45, 0.28, BLACK)]),
    (TEAL, [("WE CARE*", 0.3, 0.6, WHITE), ("*TERMS APPLY", -0.5, 0.24, WHITE)]),
]


def flat(color):
    mat = bpy.data.materials.new("Flat")
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()
    glow = nodes.new("ShaderNodeEmission")
    glow.inputs["Color"].default_value = (*color, 1)
    links.new(glow.outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs[0])
    return mat


def panel(low, high, left, right, color, depth=0.0):
    bpy.ops.mesh.primitive_plane_add(size=1, location=((left + right) / 2, (low + high) / 2, depth))
    bpy.context.object.scale = (right - left, high - low, 1)
    bpy.context.object.data.materials.append(flat(color))


def text(body, x, y, height, widest, color, font):
    curve = bpy.data.curves.new(body, "FONT")
    curve.body, curve.font, curve.offset = body, font, 0.008
    curve.align_x, curve.align_y = "CENTER", "CENTER"
    obj = bpy.data.objects.new(body, curve)
    bpy.context.scene.collection.objects.link(obj)
    curve.materials.append(flat(color))
    bpy.context.view_layer.update()
    tall = height / obj.dimensions.y
    obj.scale = (min(tall, widest / obj.dimensions.x), tall, 1)
    obj.location = (x, y, 0.1)


def ads():
    """One square image: four tall ads on the left half, four wide ads on the right."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 8
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = 2048
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 8
    camera.location = (4, 0, 5)
    scene.collection.objects.link(camera)
    scene.camera = camera
    font = bpy.data.fonts.load(str(FONTS / "Inter.woff2"))
    for i, (top, low, lines) in enumerate(TALL):
        panel(-1, 4, i, i + 1, top)
        panel(-4, -1, i, i + 1, low)
        for body, y, height, color in lines:
            text(body, i + 0.5, y, height, 0.84, color, font)
    for i, (back, lines) in enumerate(WIDE):
        middle = 3 - i * 2
        panel(middle - 1, middle + 1, 4, 8, back)
        for body, y, height, color in lines:
            text(body, 6, middle + y, height, 3.6, color, font)
    scene.render.filepath = str(FOLDER / "ads.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    ads()
    for number, wall_name in enumerate(WALLS):
        wall(wall_name, number + 3)
