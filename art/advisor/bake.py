"""Turns face.png into the light that the hologram shader bends: assets/advisor/face.png.

Run: python art/advisor/bake.py. Needs numpy and Pillow, which art/samples also uses.
"""

from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).parent
GLOW, GLOW_WIDTH = 0.18, 8

if __name__ == "__main__":
    picture = np.asarray(Image.open(HERE / "face.png").convert("RGB")).astype("f") / 255
    light = picture @ np.array([0.18, 0.84, 0.18], "f")
    # Cut off the neighbors on the sheet that the picture comes from.
    x, y = np.arange(light.shape[1]) + 400, np.arange(light.shape[0]) + 725
    light = light * ((x > 409) & (x < 831)) * (y > 733)[:, None]
    reach = np.arange(-GLOW_WIDTH * 3, GLOW_WIDTH * 3 + 1)
    kernel = np.exp(-(reach**2) / (2 * GLOW_WIDTH**2))
    glow = light
    for axis in (0, 1):
        glow = np.apply_along_axis(np.convolve, axis, glow, kernel / kernel.sum(), "same")
    light = np.clip((light + GLOW * glow) / 1.3, 0, 1)
    Image.fromarray((light * 255).astype("u1")).save(HERE / "../../assets/advisor/face.png")
