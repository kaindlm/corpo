"""Fetches photo textures from Poly Haven, eight of them in place of generated surfaces.

Run after textures.py: python art/samples/gritty_block/photos.py
Every Poly Haven texture is CC0, so it can be used and shared freely. photo-licenses.csv lists
each one. Colors are matched to the brightness of the generated surface they replace.
"""

import tempfile
import urllib.request
from pathlib import Path

import bpy
import numpy as np

FOLDER = Path(__file__).resolve().parent
TEXTURES = FOLDER.parents[2] / "game/prototypes/gritty_block/textures"
SITE = "https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k"
SIZE = 1024
# surface: Poly Haven name, and how much of its color to keep
PHOTOS = {
    "concrete": ("dirty_concrete", 0.9),
    "brick": ("brick_wall_006", 0.75),
    "plaster": ("damaged_plaster", 0.85),
    "metal": ("rusty_metal_04", 0.9),
    "corrugated": ("worn_corrugated_iron", 0.9),
    "roof": ("bitumen", 0.8),
    "asphalt": ("asphalt_02", 0.7),
    "paving": ("large_square_pattern_01", 0.7),
}
# The same for the high-income block, with the brightness to aim for instead.
UPTOWN = {
    "stone": ("marble_01", 0.55, 0.4),
    "pale": ("stone_tile_wall", 0.8, 0.45),
    "smooth": ("concrete_wall_008", 0.35, 0.3),
    "slate": ("concrete_tile_facade", 0.6, 0.07),
    "steel": ("clean_asphalt", 0.3, 0.25),
    "flagstone": ("granite_tile_04", 0.5, 0.2),
    "deck": ("wood_floor_deck", 0.65, 0.12),
    "grass": ("leafy_grass", 0.9, 0.09),
}


def load(path):
    image = bpy.data.images.load(str(path))
    image.colorspace_settings.name = "Non-Color"
    if tuple(image.size) != (SIZE, SIZE):
        image.scale(SIZE, SIZE)
    values = np.empty(SIZE * SIZE * 4, dtype=np.float32)
    image.pixels.foreach_get(values)
    return values.reshape(SIZE, SIZE, 4)[..., :3].copy()


def fetch(name, part, folder):
    request = urllib.request.Request(
        f"{SITE}/{name}/{name}_{part}_1k.jpg", headers={"User-Agent": "texture-fetch/1.0"}
    )
    path = Path(folder) / f"{name}_{part}.jpg"
    with urllib.request.urlopen(request, timeout=60) as reply:
        path.write_bytes(reply.read())
    return load(path)


def linear(values):
    return np.where(values <= 0.04045, values / 12.92, ((values + 0.055) / 1.055) ** 2.4)


def encoded(values):
    values = np.clip(values, 0, 1)
    return np.where(values <= 0.0031308, values * 12.92, 1.055 * values ** (1 / 2.4) - 0.055)


def save(name, pixels):
    image = bpy.data.images.new(name, SIZE, SIZE)
    image.colorspace_settings.name = "Non-Color"
    rgba = np.ones((SIZE, SIZE, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(pixels, 0, 1)
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw = str(TEXTURES / f"{name}.jpg")
    image.file_format = "JPEG"
    image.save(quality=93)


def main():
    rows = ["path,author,license,source"]
    with tempfile.TemporaryDirectory() as folder:
        todo = {
            surface: (name, keep, linear(load(TEXTURES / f"{surface}_color.jpg")).mean())
            for surface, (name, keep) in PHOTOS.items()
        } | UPTOWN
        for surface, (name, keep, level) in todo.items():
            color = linear(fetch(name, "diff", folder))
            grey = color.mean(-1, keepdims=True)
            color = grey + (color - grey) * keep
            save(f"{surface}_color", encoded(color * level / color.mean()))
            detail = fetch(name, "nor_gl", folder)
            detail[..., 2] = fetch(name, "rough", folder)[..., 0]
            save(f"{surface}_detail", detail)
            rows.append(f"game/prototypes/gritty_block/textures/{surface}_*.jpg,Poly Haven,CC0,https://polyhaven.com/a/{name}")
            print(surface, name)
    rows.append("game/prototypes/gritty_block/textures/cloth_*.jpg,Corpo project (made with Claude),Project-owned,textures.py")
    (FOLDER / "photo-licenses.csv").write_text("\n".join(rows) + "\n")


if __name__ == "__main__":
    main()
