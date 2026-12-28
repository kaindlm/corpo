"""Makes the worn surface textures for the gritty block sample.

Run: python art/samples/gritty_block/textures.py
Each surface gets two square images that tile: NAME_color.jpg, and NAME_detail.jpg with the
bumps in red and green and the roughness in blue.
"""

from pathlib import Path

import bpy
import numpy as np

FOLDER = Path(__file__).resolve().parent
TEXTURES = FOLDER.parents[2] / "game/prototypes/gritty_block/textures"
SIZE = 1024
GRID = np.stack(np.meshgrid(np.arange(SIZE), np.arange(SIZE), indexing="ij")) / SIZE


def cloud(rng, slope, low=1, stretch=(1, 1)):
    """Natural looking noise from 0 to 1 that tiles. A steeper slope is smoother."""
    y = np.fft.fftfreq(SIZE)[:, None] * SIZE * stretch[0]
    x = np.fft.rfftfreq(SIZE)[None, :] * SIZE * stretch[1]
    far = np.hypot(y, x)
    far[0, 0] = 1
    strength = np.where(far < low, 0, far ** (-slope))
    phase = np.exp(2j * np.pi * rng.random(far.shape))
    value = np.fft.irfft2(strength * phase, (SIZE, SIZE))
    order = np.clip((value - value.mean()) / (value.std() * 5) + 0.5, 0, 1)
    return order


def step(low, high, value):
    share = np.clip((value - low) / (high - low), 0, 1)
    return share * share * (3 - 2 * share)


def cells(rng, count):
    """Distance to the border between scattered cells, for cracks, plus a value per cell."""
    points = rng.random((count, 2))
    around = np.concatenate([points + (i, j) for i in (-1, 0, 1) for j in (-1, 0, 1)])
    values = np.tile(rng.random(count), 9)
    warp = np.stack([cloud(rng, 1.8, 2), cloud(rng, 1.8, 2)]) - 0.5
    spots = GRID + warp * 0.12
    first = np.full((SIZE, SIZE), 9.0)
    second = first.copy()
    owner = np.zeros((SIZE, SIZE))
    near = ((around > -0.3) & (around < 1.3)).all(1)
    for (y, x), value in zip(around[near], values[near]):
        away = np.hypot(spots[0] - y, spots[1] - x)
        closer = away < first
        second = np.where(closer, first, np.minimum(second, away))
        first = np.where(closer, away, first)
        owner = np.where(closer, value, owner)
    return second - first, owner


def mix(a, b, share):
    return a * (1 - share[..., None]) + np.asarray(b) * share[..., None]


def flat(color, shade):
    return np.asarray(color) * shade[..., None]


def concrete(rng):
    broad, fine = cloud(rng, 1.6), cloud(rng, 0.7, 20)
    color = flat((0.33, 0.32, 0.30), 0.55 + 0.6 * broad + 0.35 * (fine - 0.5))
    height = 0.5 + 0.25 * (broad - 0.5) + 0.2 * (fine - 0.5)
    pits = step(0.68, 0.74, cloud(rng, 0.9, 40))
    crack, _ = cells(rng, 9)
    line = (1 - step(0.0, 0.006, crack)) * step(0.45, 0.6, cloud(rng, 1.8, 2))
    seam = np.minimum(np.abs(GRID[0] * 2 % 1 - 0.5), 1).copy()
    seam = 1 - step(0.0, 0.008, np.abs(seam - 0.5) * 0 + np.abs((GRID[0] * 2) % 1 - 0.02))
    color = mix(color, (0.05, 0.047, 0.043), np.clip(pits * 0.6 + line * 0.85 + seam * 0.6, 0, 1))
    lost = step(0.66, 0.69, cloud(rng, 1.7, 3))
    color = mix(color, (0.24, 0.215, 0.185), lost * 0.7)
    height -= pits * 0.25 + line * 0.5 + seam * 0.4 + lost * 0.3 * (0.6 + 0.8 * fine)
    streak = cloud(rng, 1.3, 2, (6, 0.7))
    color *= (1 - 0.55 * step(0.5, 0.8, streak))[..., None]
    return color, height, 0.8 + 0.2 * fine, 5


def brick(rng):
    rows, across = 24, 10
    row = np.floor(GRID[0] * rows)
    shift = (row % 2) * 0.5
    wobble = (cloud(rng, 1.4, 8) - 0.5) * 0.05
    u, v = GRID[1] * across + shift + wobble, GRID[0] * rows + wobble * 2
    column = np.floor(u) % across
    edge = np.minimum(
        np.minimum(u % 1, 1 - u % 1) / across * rows, np.minimum(v % 1, 1 - v % 1)
    )
    broad, fine = cloud(rng, 1.6), cloud(rng, 0.7, 20)
    body = step(0.05, 0.14, edge + (fine - 0.5) * 0.08)
    each = rng.random((rows, across))[(row % rows).astype(int), column.astype(int)]
    tone = rng.random((rows, across))[(row % rows).astype(int), column.astype(int)]
    face = mix(flat((0.27, 0.115, 0.075), np.ones_like(fine)), (0.17, 0.10, 0.08), tone)
    face *= (0.45 + 0.6 * each + 0.7 * (fine - 0.5))[..., None]
    color = mix(flat((0.20, 0.185, 0.165), 0.6 + 0.8 * fine), face, body)
    soot = step(0.45, 0.8, broad)
    color = mix(color, (0.045, 0.04, 0.037), soot * 0.65)
    salt = step(0.62, 0.8, cloud(rng, 1.4, 3)) * (0.3 + 0.7 * fine)
    color = mix(color, (0.42, 0.40, 0.37), salt * 0.35)
    broken = step(0.93, 0.95, each) * body
    height = 0.2 + body * 0.5 + 0.2 * (fine - 0.5) + (each - 0.5) * 0.1 - broken * 0.3
    return color, height, 0.85 + 0.15 * fine, 5


def plaster(rng):
    """Pale paint, so it can be tinted, peeling off dirty render."""
    broad, fine = cloud(rng, 1.6), cloud(rng, 0.7, 20)
    paint = flat((0.52, 0.51, 0.47), 0.6 + 0.6 * broad + 0.15 * (fine - 0.5))
    under = flat((0.22, 0.195, 0.165), 0.5 + 0.9 * fine)
    where = cloud(rng, 1.45, 3) + (fine - 0.5) * 0.1
    bare = step(0.585, 0.6, where)
    rim = step(0.555, 0.585, where) * (1 - bare)
    crack, _ = cells(rng, 26)
    line = (1 - step(0.0, 0.004, crack)) * step(0.4, 0.55, cloud(rng, 1.8, 2))
    streak = step(0.48, 0.8, cloud(rng, 1.25, 2, (7, 0.6)))
    color = mix(paint, (0.60, 0.58, 0.53), rim * 0.4)
    color = color * (1 - bare[..., None]) + under * bare[..., None]
    color = mix(color, (0.07, 0.06, 0.05), np.clip(line * 0.8 + streak * 0.6, 0, 1))
    height = 0.6 + rim * 0.12 - bare * 0.25 - line * 0.3 + (fine - 0.5) * (0.05 + 0.2 * bare)
    return color, height, 0.65 + 0.3 * bare + 0.05 * fine, 5


def metal(rng):
    """Painted steel with rust eating in from the scratches. Pale, so it can be tinted."""
    broad, fine = cloud(rng, 1.5), cloud(rng, 0.6, 20)
    paint = flat((0.40, 0.41, 0.41), 0.7 + 0.5 * broad)
    where = cloud(rng, 1.35, 3) + (fine - 0.5) * 0.12
    rust = step(0.54, 0.6, where)
    tone = cloud(rng, 1.1, 8)
    color = mix(np.zeros_like(paint) + (0.26, 0.095, 0.035), (0.085, 0.04, 0.025), step(0.35, 0.65, tone))
    color = paint * (1 - rust[..., None]) + color * (0.6 + 0.8 * fine[..., None]) * rust[..., None]
    streak = step(0.5, 0.78, cloud(rng, 1.2, 2, (8, 0.6)))
    color = mix(color, (0.13, 0.055, 0.025), streak * 0.55)
    height = 0.5 - rust * 0.08 + rust * (fine - 0.5) * 0.5
    return color, height, 0.42 + 0.5 * rust + 0.1 * fine, 3


def corrugated(rng):
    color, height, rough, _ = metal(rng)
    wave = np.sin(GRID[1] * 2 * np.pi * 20) * 0.5 + 0.5
    lap = 1 - step(0.0, 0.01, np.abs(GRID[0] - 0.5))
    color = color * (0.45 + 0.6 * wave[..., None]) * (1 - 0.6 * lap[..., None])
    return color, height * 0.3 + wave * 0.9, rough, 9


def roof(rng):
    """Tar paper with patches, seams, grit and dried puddle rings."""
    broad, fine = cloud(rng, 1.6), cloud(rng, 0.25, 60)
    color = flat((0.115, 0.11, 0.105), 0.45 + 0.8 * broad + 0.7 * (fine - 0.5))
    height = 0.5 + 0.25 * (fine - 0.5)
    wobble = (cloud(rng, 1.8, 2) - 0.5) * 0.02
    lap = (GRID[1] * 4 + wobble * 4) % 1
    seam = 1 - step(0.0, 0.03, lap)
    height += lap * 0.1
    color = mix(color, (0.02, 0.02, 0.02), seam * 0.8)
    for _ in range(7):
        y, x, h, w = *rng.random(2), rng.uniform(0.05, 0.16), rng.uniform(0.05, 0.2)
        dy = np.abs((GRID[0] - y + 0.5) % 1 - 0.5) + wobble
        dx = np.abs((GRID[1] - x + 0.5) % 1 - 0.5) + wobble
        inside = (1 - step(h - 0.004, h, dy)) * (1 - step(w - 0.004, w, dx))
        color = mix(color, np.array((0.07, 0.068, 0.066)) * rng.uniform(0.5, 2.6), inside * 0.75)
        height += inside * 0.12
    stain = cloud(rng, 1.7, 2)
    ring = step(0.55, 0.58, stain) * (1 - step(0.58, 0.63, stain))
    color = mix(color, (0.20, 0.18, 0.15), ring * 0.45)
    color = mix(color, (0.035, 0.034, 0.032), step(0.56, 0.75, stain) * 0.4)
    return color, height, 0.95 - 0.35 * step(0.55, 0.75, stain), 3


def asphalt(rng):
    broad, fine = cloud(rng, 1.7), cloud(rng, 0.1, 90)
    color = flat((0.10, 0.098, 0.094), 0.55 + 0.6 * broad + 1.1 * (fine - 0.5))
    height = 0.5 + 0.5 * (fine - 0.5) + 0.25 * (broad - 0.5)
    crack, owner = cells(rng, 34)
    where = step(0.48, 0.6, cloud(rng, 1.8, 2))
    line = (1 - step(0.0, 0.006, crack)) * where
    color = mix(color, (0.015, 0.014, 0.013), line * 0.9)
    color *= (1 + (owner - 0.5) * 0.35 * where)[..., None]
    height -= line * 0.6
    oil = step(0.6, 0.85, cloud(rng, 1.8, 3))
    color = mix(color, (0.03, 0.029, 0.03), oil * 0.3)
    return color, height, 0.9 - 0.3 * oil, 4


def paving(rng):
    broad, fine = cloud(rng, 1.6), cloud(rng, 0.5, 30)
    rows = 5
    y, x = GRID[0] * rows, GRID[1] * rows
    cell = (np.floor(y).astype(int) % rows, np.floor(x).astype(int) % rows)
    edge = np.minimum(np.minimum(y % 1, 1 - y % 1), np.minimum(x % 1, 1 - x % 1))
    each = rng.random((rows, rows))[cell]
    gap = 1 - step(0.008, 0.03, edge + (fine - 0.5) * 0.012)
    color = flat((0.22, 0.212, 0.20), (0.5 + 0.5 * each + 0.5 * (broad - 0.3)) + 0.6 * (fine - 0.5))
    crack, _ = cells(rng, 22)
    line = (1 - step(0.0, 0.004, crack)) * step(0.5, 0.6, cloud(rng, 1.8, 2))
    color = mix(color, (0.025, 0.023, 0.02), np.clip(gap * 0.9 + line * 0.9, 0, 1))
    gum = step(0.74, 0.76, cloud(rng, 0.9, 25))
    color = mix(color, (0.05, 0.047, 0.045), gum * 0.6 + step(0.55, 0.75, broad) * 0.35)
    height = 0.6 + (each - 0.5) * 0.15 - gap * 0.4 - line * 0.35 + (fine - 0.5) * 0.2
    return color, height, 0.85 + 0.1 * fine, 4


def cloth(rng):
    broad, fine = cloud(rng, 1.6), cloud(rng, 0.5, 40)
    weave = np.sin(GRID[0] * 2 * np.pi * 128) * np.sin(GRID[1] * 2 * np.pi * 128)
    fold = cloud(rng, 1.9, 2, (1, 3))
    color = flat((0.5, 0.49, 0.47), 0.5 + 0.5 * broad + 0.3 * (fold - 0.5) + 0.05 * weave)
    color = mix(color, (0.08, 0.07, 0.06), step(0.52, 0.8, cloud(rng, 1.4, 3)) * 0.7)
    return color, 0.5 + 0.9 * (fold - 0.5) + 0.03 * fine, 0.8 + 0.1 * fine, 8


SURFACES = {
    "concrete": concrete, "brick": brick, "plaster": plaster, "metal": metal,
    "corrugated": corrugated, "roof": roof, "asphalt": asphalt, "paving": paving, "cloth": cloth,
}


def save(name, pixels, linear):
    if linear:
        pixels = np.where(pixels <= 0.0031308, pixels * 12.92, 1.055 * np.maximum(pixels, 1e-6) ** (1 / 2.4) - 0.055)
    image = bpy.data.images.new(name, SIZE, SIZE)
    image.colorspace_settings.name = "Non-Color"
    rgba = np.ones((SIZE, SIZE, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(pixels, 0, 1)
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw = str(TEXTURES / f"{name}.jpg")
    image.file_format = "JPEG"
    image.save(quality=93)


def main():
    TEXTURES.mkdir(exist_ok=True)
    for number, (name, make) in enumerate(SURFACES.items()):
        color, height, rough, bump = make(np.random.default_rng(number + 20))
        dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * bump
        dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * bump
        size = np.sqrt(dx**2 + dy**2 + 1)
        detail = np.stack([-dx / size * 0.5 + 0.5, -dy / size * 0.5 + 0.5, rough], -1)
        save(f"{name}_color", np.clip(color, 0, 1), True)
        save(f"{name}_detail", detail, False)


if __name__ == "__main__":
    main()
