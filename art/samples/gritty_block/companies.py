"""Builds one company building on its own lot. The list is in docs/world.md.

Run: python art/samples/gritty_block/companies.py gristwell [light samples per point]
Writes gristwell.bin and gristwell.json, which holds its glows. Its ads come from ads.py.
"""

import math
import sys

import block as b
import headquarters as h
import high as u
import lot
import numpy as np
import parts as p
from block import COLD, TUBE, UP, WARM, X, Z, box, car, dice, lathe, look, pane, quad, rod, sheet, tower
from lot import block_of, edges, faces, glow_of, halo, letters, line, queue, ring, v

ORANGE, PINK, RED = (1.0, 0.36, 0.05), (1.0, 0.1, 0.38), (1.0, 0.05, 0.03)
BLUE, GREEN, TEAL = (0.1, 0.32, 1.0), (0.1, 1.0, 0.3), (0.08, 0.95, 0.75)
VIOLET, CREAM, WHITE = (0.5, 0.16, 1.0), (1.0, 0.82, 0.55), (0.85, 0.93, 1.0)


def gristwell():
    """A vat farm with a shop in front and a drive-through around it."""
    red, cream = (1.0, 0.22, 0.1), (1.25, 1.15, 0.95)
    block_of("smooth", 15, 0.3, 9, (-0.8, 0, -4.2), (0.7, 0.7, 0.7))
    for x in (-6, -2.2, 1.6, 5.4):
        for z in (-6.6, -2.6):
            at = v(x - 0.6, 0.3, z)
            high = 11 if z < -4 else 8.5
            lathe("steel", [(1.7, 0), (1.75, 0.5), (1.75, high), (1.3, high + 0.7), (0.4, high + 1), (0, high + 1)], at, 18, (0.95, 0.95, 0.93))
            for y in (2, 4.5, 7, 9.5):
                if y < high:
                    ring(at + UP * y, 1.79, (0.6, 0.6, 0.6), count=18, mat="steel", width=0.13)
            line(at + v(1.0, 1.5, 1.5), at + v(1.0, high - 1.2, 1.5), ORANGE, 14, 0.16)
            rod("steel", at + UP * (high + 0.9), at + UP * (high + 2), 0.3, cream, 8)
        rod("steel", v(x - 0.6, 12.9, -6.6), v(x - 0.6, 10.4, -2.6), 0.24, red, 8)
    rod("steel", v(-6.6, 12.9, -6.6), v(4.8, 12.9, -6.6), 0.42, red, 10)
    for x in (-4.6, -0.8, 3.0):
        box("steel", (3.0, 0.1, 1.0), (x + 0.1, 8.0, -0.6), (0.45, 0.45, 0.45))
        for y in (8.5, 9.0):
            rod("steel", v(x - 1.4, y, -0.15), v(x + 1.6, y, -0.15), 0.05, u.BRONZE)
    # The shop.
    for corner, along, out, long in faces(11, 5.2, (-2.4, 0, 3.4)):
        for i in range(round(long / 2.6)):
            wide = long / round(long / 2.6)
            pane(corner + along * (wide * i + 0.08) + UP * 0.5, along, wide - 0.16, 2.6, True, (1.0, 0.78, 0.5), out, 0.99)
            box("steel", np.abs(along) * 0.16 + np.abs(out) * 0.3 + UP * 3.3, corner + along * wide * i + UP * 1.65, cream)
        box("steel", np.abs(along) * long + np.abs(out) * 0.25 + UP * 0.5, corner + along * long / 2 + UP * 0.25, red, cell=1)
        box("steel", np.abs(along) * (long + 1.0) + np.abs(out) * 1.0 + UP * 1.9, corner + along * long / 2 + UP * 4.2, (0.22, 0.03, 0.015), cell=0.8)
        for y in (3.3, 5.1):
            line(corner + out * 0.55 + UP * y - along * 0.5, corner + along * (long + 0.5) + out * 0.55 + UP * y, CREAM, 14)
    sheet("roof", (-8.2, 5.1, 6.3), (3.4, 5.1, 6.3), (3.4, 5.1, 0.6), (-8.2, 5.1, 0.6), 1)
    letters("GRISTWELL", (-2.4, 4.2, 6.6), True, ORANGE, 1.55, width=0.24)
    # The drive-through down the right side, with its canopy, menu boards and cars.
    for z in (-6.4, -2.4, 1.6):
        rod("steel", v(8.5, 0, z), v(8.5, 3.4, z), 0.24, cream, 8)
    box("steel", (4.2, 0.5, 9), (6.7, 3.6, -2.4), red, cell=1)
    edges(4.3, 9.1, (6.7, 3.4, -2.4), CREAM, 12)
    for z in (-3.8, 0.4):
        box("steel", (0.2, 1.7, 2.2), (4.1, 1.6, z), (0.2, 0.2, 0.2))
        box("light", (0.06, 1.4, 1.9), (4.24, 1.6, z), CREAM, glow=glow_of(CREAM, 14))
    for i, tint in enumerate(((0.6, 0.6, 0.62), (0.2, 0.28, 0.4), (0.7, 0.7, 0.66))):
        car(v(6.4, 0, -4.6 + i * 5.2), False, -1, tint, i == 1)
    car(v(1.6, 0, 9.1), True, 1, (0.5, 0.13, 0.1))
    p.billboard((-3.2, 9.6, 3.6), 9, 0, True, 2.2, (0.9, 0.25, 0.12))
    halo((-3.2, 9.6, 4.2), 17, 12, ORANGE)
    halo((6.5, 2.5, 4), 14, 9, CREAM, 0.045)
    queue([(1.5, 0, 7.2), (-6.5, 0, 7.4)], 8)


def vantrel():
    """A glass cube of a store on a black stone step."""
    block_of("slate", 17, 0.35, 17, (0, 0, 0), (1.2, 1.2, 1.25))
    size, base = 13.0, 0.35
    for corner, along, out, long in faces(size, size, (0, base, 0)):
        for floor in range(3):
            for i in range(4):
                wide = long / 4
                pane(corner + along * (wide * i + 0.04) + UP * (4 * floor + 0.05), along, wide - 0.08, 3.85, True, WHITE, out, 0.99 if floor == 0 else 0.7)
        for i in range(5):
            size_of = np.abs(along) * 0.08 + np.abs(out) * 0.35 + UP * 12
            box("steel", size_of, corner + along * long * i / 4 + UP * 6, (0.2, 0.2, 0.22), cell=2)
        for y in (0, 4, 8, 12):
            box("steel", np.abs(along) * long + np.abs(out) * 0.3 + UP * 0.12, corner + along * long / 2 + UP * y, (0.2, 0.2, 0.22), cell=2)
    # The logo is a thin V that hangs in front of the glass on both sides.
    for corner, along, out, long in faces(size + 0.7, size + 0.7, (0, base, 0)):
        middle = corner + along * long / 2
        for a, c in (((-2.7, 10.6), (0, 5.2)), ((0, 5.2), (2.7, 10.6)), ((-1.35, 10.6), (0, 7.9)), ((0, 7.9), (1.35, 10.6))):
            line(middle + along * a[0] + UP * a[1], middle + along * c[0] + UP * c[1], WHITE, 16, 0.2)
    halo((0, 8, 7), 15, 14, WHITE)
    halo((7, 8, 0), 15, 14, WHITE)
    u.slab(v(0, 12.6, 0), 13.4, 13.4, 0.3, "slate")
    for i in range(4):
        for j in range(4):
            at = v(-4.5 + i * 3, 12.62, -4.5 + j * 3)
            box("light", (2.1, 0.12, 2.1), at, (0.36, 0.42, 0.48), glow=glow_of(WHITE, 1.5))
    edges(13.5, 13.5, (0, 12.6, 0), WHITE, 14)
    edges(17, 17, (0, 0.3, 0), WHITE, 8)
    letters("VANTREL", (0, 13.6, 6.4), True, WHITE, 1.3, backing=True)
    letters("VANTREL", (6.4, 13.6, 0), False, WHITE, 1.3, backing=True)
    queue([(1, 0.35, 7.8), (-7.8, 0.35, 7.8), (-9.6, 0, 9.4), (3, 0, 9.6)], 20)
    for x in (-8, 8):
        u.tree((x, 0, 9.4 if x < 0 else -9), 4.2, 1.3, 260)


BODY = [
    (0.25, 5.85), (0.4, 5.6), (1.15, 5.35), (1.4, 4.9), (1.62, 3.0), (1.32, 2.95), (1.0, 4.4), (0.75, 3.9),
    (0.85, 3.1), (0.72, 1.6), (0.62, 0), (0.2, 0), (0.12, 2.7), (0, 2.85),
]  # fmt: skip


def body(at, along, color, scale):
    at = v(*at)
    for s in (-1, 1):
        spots = [at + along * s * x * scale + UP * y * scale for x, y in BODY]
        for a, c in zip(spots, spots[1:]):
            line(a, c, color, 16, 0.16)
    ring(at + UP * 6.55 * scale, 0.62 * scale, color, np.cross(along, UP), 18, 16, 0.16)


def betterkin():
    """A walk-in clinic with frosted windows, so you can see that something is going on."""
    blush = (0.86, 0.72, 0.74)
    for y, wide, deep in ((0, 15, 14), (4.4, 14, 13), (8.4, 14, 13), (12.4, 9, 9)):
        at = v(-(15 - wide) / 2, y, -(14 - deep) / 2)
        high = 4.1 if y else 4.4
        for corner, along, out, long in faces(wide - 0.5, deep - 0.5, at):
            count = round(long / 1.9)
            for i in range(count):
                step = long / count
                a = corner + along * (step * i + 0.07) + UP * 0.5
                c = a + along * (step - 0.14)
                shade = dice.uniform(0.22, 0.62)
                tint = tuple(k * shade for k in blush)
                quad("light", a, c, c + UP * (high - 1.1), a + UP * (high - 1.1), tint, glow=glow_of(tint, 2.6))
                if dice.random() < 0.4:
                    # A blurred figure behind the glass.
                    m = a + along * step * dice.uniform(0.3, 0.6) + out * 0.02
                    w = along * 0.26
                    dark = tuple(k * 0.55 for k in tint)
                    quad("light", m - w, m + w, m + w * 0.7 + UP * 1.5, m - w * 0.7 + UP * 1.5, dark)
        # Rounded white bands wrap each floor.
        for level, thick in ((0, 0.5), (high - 0.6, 0.6)):
            box("pale", (wide, thick, deep), at + UP * (level + thick / 2), (1.5, 1.45, 1.45), cell=0.9)
            rod("pale", at + v(wide / 2, level, deep / 2), at + v(wide / 2, level + thick, deep / 2), 0.9, (1.5, 1.45, 1.45), 12)
        edges(wide + 0.1, deep + 0.1, at + UP * (high - 0.62), PINK, 9)
    sheet("pale", (-7.5, 16.55, 1.8), (1.4, 16.55, 1.8), (1.4, 16.55, -7), (-7.5, 16.55, -7), 1, (1.2, 1.2, 1.2))
    box("steel", (3, 1.4, 2.4), (-4, 17.2, -3), (0.8, 0.8, 0.8), cell=0.9)
    u.planter((-6.2, 12.4, 5.2), (3, 12.4, 5.2), 0.45, 4, 2.4)
    # The sign: a body in pink tube, standing on the front corner of the roof.
    box("slate", (7.2, 12.2, 0.3), (3.0, 18.4, 4.4), (0.5, 0.45, 0.5), math.pi / 4, cell=1.2)
    body((3.2, 12.8, 4.6), v(0.707, 0, -0.707), PINK, 1.35)
    for s in (-1, 1):
        rod("steel", v(3.2, 12.4, 4.6) + v(0.707, 0, -0.707) * s, v(3.2, 15.5, 4.6) + v(0.707, 0, -0.707) * s - v(0.8, 0, 0.8), 0.1)
    halo((3.6, 17, 5), 15, 17, PINK, 0.09)
    letters("BETTERKIN", (-1.0, 5.3, 7.15), True, PINK, 1.3, backing=True)
    box("pale", (4.6, 0.3, 2.4), (2.8, 3.4, 7.8), (1.5, 1.45, 1.45), cell=0.8)
    edges(4.6, 2.4, (2.8, 3.25, 7.8), PINK, 14)
    pane(v(1.2, 0.1, 7.02), X, 3.2, 3.0, True, (1.0, 0.8, 0.78), Z, 0.7)
    p.tall_ad((7.1, 8.4, -2), 2.7, 7.6, 0, False)
    for x in (-7, -4, -1):
        u.hedge((x, 0, 8.2), (x + 2, 0, 8.2), 0.7, 0.7)
    queue([(4, 0, 8.6), (8.6, 0, 8.6), (8.8, 0, 2)], 8)


def corvane():
    """A tower that shows the cars, with a showroom at its foot."""
    dark, chrome = (0.32, 0.33, 0.36), (1.5, 1.5, 1.55)
    colors = [(0.7, 0.06, 0.04), (0.75, 0.75, 0.78), (0.06, 0.07, 0.09), (0.55, 0.4, 0.12), (0.08, 0.16, 0.4), (0.9, 0.9, 0.88)]
    for corner, along, out, long in faces(15, 13.5, (0, 0, -0.5)):
        for i in range(5):
            wide = long / 5
            pane(corner + along * (wide * i + 0.05) + UP * 0.15, along, wide - 0.1, 3.9, True, WHITE, out, 0.7)
            box("steel", np.abs(along) * 0.1 + np.abs(out) * 0.3 + UP * 4.2, corner + along * wide * i + UP * 2.1, dark, cell=2)
    u.slab(v(0, 4.8, -0.5), 15.8, 14.3, 0.75, "slate")
    edges(15.8, 14.3, (0, 4.1, -0.5), RED, 14)
    base, floors, tall = v(-1.6, 4.8, -2), 7, 3.3
    for floor in range(floors + 1):
        at = base + UP * tall * floor
        box("steel", (10.6, 0.26, 9.6), at + UP * 0.13, (0.75, 0.75, 0.78), cell=0.9)
        edges(10.65, 9.65, at + UP * 0.13, RED if floor % 4 == 0 else WHITE, 9)
        if floor == floors:
            continue
        car(at + v(-1.8, 0.26, 3.4), True, 1 if floor % 2 else -1, colors[floor % 6])
        car(at + v(4.0, 0.26, -1.2), False, 1 if floor % 2 else -1, colors[(floor + 3) % 6])
        box("light", (9.6, 0.06, 0.16), at + v(0, 3.2, 3.4), WHITE, glow=glow_of(WHITE, 26))
        box("steel", (9.8, 3.1, 0.3), at + v(0, 1.7, -4.4), (0.5, 0.5, 0.52), cell=1.2)
        box("steel", (0.3, 3.1, 9.0), at + v(-5, 1.7, 0), (0.5, 0.5, 0.52), cell=1.2)
        for spot in ((5.15, 4.65), (-5.15, 4.65), (5.15, -4.65)):
            rod("steel", at + v(spot[0], 0, spot[1]), at + v(spot[0], tall, spot[1]), 0.3, chrome, 8)
        for a, c in (((-5.1, 4.7), (5.1, 4.7)), ((5.2, 4.7), (5.2, -4.7))):
            rod("steel", at + v(a[0], 1.0, a[1]), at + v(c[0], 1.0, c[1]), 0.06, chrome)
    # The badge: a chrome ring with wings, lit red from behind.
    top = base + UP * (tall * floors + 0.3)
    along, out = v(0.707, 0, -0.707), v(0.707, 0, 0.707)
    place = top + v(2.2, 3.4, 1.8)
    ring(place, 1.9, chrome, out, 28, mat="steel", width=0.42)
    ring(place - out * 0.25, 1.9, RED, out, 28, 20, 0.2)
    for side in (-1, 1):
        for i in range(3):
            reach = 5.6 - i * 0.9
            a, c = (place + along * side * k + UP * (0.7 - i * 0.7) for k in (2.0, reach))
            rod("steel", a, c, 0.34, chrome, 6)
            line(a - out * 0.25, c - out * 0.25, RED, 18, 0.16)
        rod("steel", place + along * side * 1.5 - UP * 3.4, place + along * side * 1.5 - UP * 1.2, 0.2, dark)
    halo(place, 20, 14, RED, 0.07)
    letters("CORVANE", (0, 6.0, 6.5), True, RED, 1.45, backing=True)
    p.wide_ad((7.7, 7.6, -2.5), 7.5, 0, False)
    halo((8, 7.6, -2.5), 13, 10, RED, 0.03)
    b.lathe("slate", [(2.7, 0), (2.7, 0.3), (0, 0.3)], v(5.4, 0, 8.4), 24)
    ring((5.4, 0.32, 8.4), 2.6, RED, count=24)
    car(v(5.4, 0.3, 8.4), True, 1, (0.8, 0.05, 0.03))
    lot.passers(5)


def softglove():
    """A fortified police station that calls itself a customer centre."""
    grey, navy = (0.85, 0.87, 0.92), (0.16, 0.2, 0.32)
    # Sloping concrete walls around the foot.
    for corner, along, out, long in faces(15.6, 13.6, (-0.6, 0, -1.4)):
        a, c = lot.corner_top(corner, along, long, out, 1.1, 4.2, 0.8)
        sheet("smooth", corner, corner + along * long, c, a, 0.9, grey)
        for i in range(6):
            at = corner + along * long * (i + 0.6) / 6.3 - out * 0.48 + UP * 2.2
            box("steel", np.abs(along) * 1.5 + np.abs(out) * 0.7 + UP * 0.6, at, navy)
            line(at - along * 0.6 + out * 0.37, at + along * 0.6 + out * 0.37, COLD, 8, 0.14)
    body_look = look(mat="smooth", tint=grey, trim="steel", bay=2.4, opening=(0.7, 0.75), sill=1.35, depth=0.45, lit=0.75, ledges=False, bands=True, boarded=0, shuttered=0, frame=(0.1, 0.12, 0.18), parts=3, lamps=(0, 5, 2, 0))
    tower(v(-1.1, 4.2, -2), (13, 11), 3, body_look, False)
    roof = v(-1.1, 13.2, -2)
    # A watchtower on the corner, with a shield that is always blinking.
    block_of("smooth", 4, 20, 4, (5.2, 0, 3.4), grey)
    for corner, along, out, long in faces(5, 5, (5.2, 20, 3.4)):
        pane(corner + UP * 0.8, along, long, 1.6, True, COLD, out, 0.7)
        box("steel", np.abs(along) * (long + 0.2) + np.abs(out) * 0.3 + UP * 0.8, corner + along * long / 2 + UP * 0.4, navy)
        for i in range(4):
            box("steel", np.abs(along) * 0.12 + np.abs(out) * 0.2 + UP * 1.7, corner + along * long * i / 3 + UP * 1.6, navy)
    block_of("steel", 5.6, 0.5, 5.6, (5.2, 22.4, 3.4), navy)
    edges(5.65, 5.65, (5.2, 22.5, 3.4), BLUE, 16)
    for place, along, out in ((v(5.2, 15.6, 5.55), X, Z), (v(7.35, 15.6, 3.4), -Z, X)):
        shape = [(0, 2.1), (1.35, 1.5), (1.25, -0.4), (0, -2.0), (-1.25, -0.4), (-1.35, 1.5), (0, 2.1)]
        for a, c in zip(shape, shape[1:]):
            line(place + along * a[0] + UP * a[1], place + along * c[0] + UP * c[1], BLUE, 6, 0.2)
        for x, y0, y1 in ((-0.5, -0.3, 0.7), (-0.17, -0.5, 1.0), (0.17, -0.5, 0.95), (0.5, -0.3, 0.7)):
            line(place + along * x + UP * y0, place + along * x + UP * y1, WHITE, 3, 0.15)
        halo(place, 11, 13, BLUE, 0.035)
    letters("SOFTGLOVE", (-2.6, 12.0, 3.75), True, BLUE, 1.25, backing=True)
    # Drones wait on the roof, and two are on their way out.
    for x, z in ((-5, -5), (-1.2, -5), (2.6, -5), (-5, -1), (-1.2, -1)):
        lot.drones_pad(roof + v(x, 0, z + 1.2), BLUE)
        if x < 2:
            lot.drone(roof + v(x, 0.45, z + 1.2), dice.random() * 3)
    lot.drone(v(1.5, 19, 3), 0.4)
    lot.drone(v(-4.5, 17.4, 2), 1.1)
    # The gate, barriers and vans.
    box("steel", (4.4, 3.4, 0.5), (-1.5, 1.7, 5.4), navy, cell=0.8)
    for y in (0.6, 1.3, 2.0, 2.7):
        box("steel", (4.0, 0.08, 0.1), (-1.5, y, 5.7), (0.5, 0.55, 0.65))
    line((-3.6, 3.6, 5.8), (0.6, 3.6, 5.8), WHITE, 22)
    for x in (-8.6, -6.4, 2.6):
        box("smooth", (1.9, 0.9, 0.5), (x, 0.45, 8.6), (0.9, 0.9, 0.9))
        box("steel", (1.9, 0.18, 0.54), (x, 0.7, 8.6), (0.2, 0.35, 0.9))
    for x, z, along_x in ((-6, 7, True), (8.9, -3.6, False)):
        car(v(x, 0, z), along_x, 1, (0.1, 0.13, 0.22), True)
        for s, color in ((-0.4, BLUE), (0.4, RED)):
            shift = v(0, 2.35, s) if along_x else v(s, 2.35, 0)
            box("light", (0.35, 0.18, 0.5), v(x, 0, z) + shift, color, glow=glow_of(color, 26))
    for x in (-3.6, 0.8):
        b.person(v(x, 0, 6.8))
    p.wide_ad((5.65, 8.2, -3.6), 5.6, 0, False)


def everwire():
    """A cable exchange with no windows and a mast on its roof."""
    grey, green = (0.7, 0.75, 0.7), (0.35, 0.5, 0.4)
    block_of("smooth", 14.4, 12, 13, (-0.6, 0, -1.4), grey)
    for corner, along, out, long in faces(14.4, 13, (-0.6, 0, -1.4)):
        count = 6
        for i in range(count + 1):
            box("smooth", np.abs(along) * 0.6 + np.abs(out) * 0.7 + UP * 12.4, corner + along * long * i / count + UP * 6.2, grey, cell=1.4)
        for floor in range(2):
            for i in range(count):
                if along is X and floor == 1 or along is X and i in (2, 3) and floor == 0:
                    continue
                middle = corner + along * long * (i + 0.5) / count + UP * (3.4 + 4.6 * floor)
                for y in range(9):
                    size = np.abs(along) * (long / count - 0.7) + np.abs(out) * 0.24 + UP * 0.16
                    box("steel", size, middle + UP * (y * 0.34 - 1.4) + out * 0.08, green, tilt=0.0)
        box("smooth", np.abs(along) * (long + 0.5) + np.abs(out) * 0.7 + UP * 0.7, corner + along * long / 2 + UP * 12.2, grey, cell=1)
    # Five signal bars. They never fill.
    for i in range(5):
        high = 0.9 + i * 0.75
        at = v(-4.6 + i * 1.25, 7.0 + high / 2, 5.5)
        lit = i < 2
        box("steel", (0.95, high + 0.2, 0.2), at, (0.1, 0.12, 0.1))
        if lit:
            box("light", (0.75, high, 0.1), at + Z * 0.12, GREEN, glow=glow_of(GREEN, 12))
        else:
            for a, c in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
                line(at + v(a[0] * 0.38, a[1] * high / 2, 0.14), at + v(c[0] * 0.38, c[1] * high / 2, 0.14), (0.02, 0.3, 0.09), 2, 0.05)
    halo((-3.4, 8.6, 6), 13, 11, GREEN, 0.05)
    letters("EVERWIRE", (2.4, 13.6, 4.9), True, GREEN, 1.3, backing=True)
    box("steel", (3.6, 3.2, 0.3), (-0.6, 1.6, 5.2), green)
    box("light", (0.8, 0.14, 0.2), (-0.6, 3.5, 5.4), TUBE, glow=glow_of(TUBE, 30))
    # The mast, with its dishes and cables.
    lot.mast((-1.6, 12.4, -2.4), 4.2, 0.9, 19, 9)
    tip = v(-1.6, 31.4, -2.4)
    rod("steel", tip, tip + UP * 3.6, 0.14)
    for y in (20, 26, 31.6, 35):
        box("light", (0.34, 0.34, 0.34), v(-1.6, y, -2.4) + (v(0, 0, 0) if y > 30 else v(1.4, 0, 1.4) * (32 - y) / 14), RED, glow=glow_of(RED, 14))
    for y, r, out in ((17, 1.3, (1, 0.1, 0.3)), (17.6, 1.1, (0.2, 0.1, 1)), (21, 1.0, (0.7, 0.1, 0.8)), (24, 0.8, (1, 0, 0)), (24.4, 0.8, (0, 0, 1))):
        reach = 0.5 + (31 - y) * 0.1
        lot.dish(v(-1.6, y, -2.4) + v(*out) * reach, r, v(*out))
    for x, z in ((6.4, 4.9), (-7.6, 4.9), (6.4, -7.6)):
        for y in (22, 25, 28):
            b.cable(v(-1.6, y, -2.4), v(x, 12.6, z), 0.8, 0.05, 10)
    for x, z in ((9.4, 9.4), (9.4, -8), (-8.6, 9.4)):
        for end in b.pole(v(x, 0, z)):
            b.cable(end, v(min(x, 6.5), 11.4, min(z, 5)) + v(dice.uniform(-0.6, 0.6), 0, dice.uniform(-0.6, 0.6)), 0.8, 0.045, 8)
    b.roof_clutter(v(2.6, 12.4, -4.6), 7.6, 6, 8)
    p.tall_ad((6.95, 6.3, -4.4), 2.7, 9, 0, False)
    car(v(4.4, 0, 8.2), True, -1, (0.2, 0.5, 0.28), True)
    lot.passers(6)


def cross(at, along, out, scale, color, power):
    shape = [(1, 3), (1, 1), (3, 1), (3, -1), (1, -1), (1, -3), (-1, -3), (-1, -1), (-3, -1), (-3, 1), (-1, 1), (-1, 3), (1, 3)]
    for a, c in zip(shape, shape[1:]):
        line(v(*at) + (along * a[0] + UP * a[1]) * scale, v(*at) + (along * c[0] + UP * c[1]) * scale, color, power, 0.2)
    for wide, high in ((6, 2), (2, 6)):
        size = np.abs(along) * wide * scale * 0.86 + np.abs(out) * 0.08 + UP * high * scale * 0.86
        shade = tuple(k * min(1.0, power / 18) * 0.8 for k in color)
        box("light", size, v(*at) - out * 0.1, shade, glow=glow_of(color, power * 0.25))


def tolerable():
    """A hospital with an entrance for each tier: marble, plain, and a hatch round the side."""
    white, teal = (1.35, 1.38, 1.36), (0.1, 0.55, 0.48)
    ward = look(mat="pale", tint=(1.2, 1.22, 1.2), trim="steel", bay=2.5, opening=(0.82, 1.6), sill=0.8, depth=0.2, lit=0.72, ledges=False, bands=True, boarded=0, shuttered=0, frame=(0.5, 0.55, 0.55), parts=2, lamps=(1, 5, 5, 1), parapet=False)
    tower(v(-0.8, 4.5, -3), (14.4, 9), 5, ward, False)
    tower(v(-4.6, 4.5, 2), (6.8, 6), 3, ward, False)
    u.slab(v(-4.6, 13.7, 2), 7.2, 6.4, 0.4)
    u.slab(v(-0.8, 19.7, -3), 14.8, 9.4, 0.4)
    block_of("pale", 14.4, 4.5, 9, (-0.8, 0, -3), white)
    block_of("pale", 6.8, 4.5, 6, (-4.6, 0, 2), white)
    sheet("steel", (-8, 4.52, 5), (6.4, 4.52, 5), (6.4, 4.52, -7), (-8, 4.52, -7), 1)
    # Tier one: marble steps, a gold canopy, trees and somebody to hold the door.
    for i in range(3):
        block_of("stone", 6.4 - i * 0.6, 0.18, 3.0 - i * 0.6, (-4.6, 0.18 * i, 6.2), (1.2, 1.15, 1.05))
    pane(v(-6.8, 0.6, 5.06), X, 4.4, 3.2, True, u.SOFT, Z, 0.7)
    box("steel", (5.6, 0.3, 3.2), (-4.6, 4.1, 6.4), (1.3, 0.85, 0.35), cell=0.8)
    edges(5.6, 3.2, (-4.6, 3.95, 6.4), u.SOFT, 20)
    for x in (-7.2, -2.0):
        rod("steel", v(x, 0, 7.8), v(x, 4, 7.8), 0.22, (1.3, 0.85, 0.35), 10)
        u.tree((x, 0, 8.9), 3.4, 1.0, 220)
    b.person(v(-3.2, 0.54, 6.2))
    halo((-4.6, 2.5, 7), 11, 8, u.SOFT, 0.07)
    # Tier two: a sliding door and a short line.
    pane(v(1.2, 0.1, 1.56), X, 3.2, 2.7, True, COLD, Z, 0.7)
    box("steel", (4, 0.25, 1.6), (2.8, 3.2, 2.3), teal)
    line((0.9, 3.1, 3.1), (4.7, 3.1, 3.1), COLD, 14)
    queue([(2.8, 0, 3.0), (2.8, 0, 6.4)], 5)
    # Tier three: a hatch, a bare bulb and a long line.
    box("steel", (0.2, 1.3, 1.3), (6.45, 1.6, -5.2), (0.12, 0.12, 0.12))
    box("light", (0.1, 0.8, 0.9), (6.52, 1.6, -5.2), TUBE, glow=glow_of(TUBE, 8))
    box("light", (0.2, 0.2, 0.2), (6.7, 2.8, -5.2), WARM, glow=glow_of(WARM, 40))
    queue([(7.4, 0, -5.2), (7.8, 0, 6.6), (9.4, 0, 8.4), (0, 0, 9.4)], 24)
    # One cross for each tier. The last one is nearly out.
    for x, scale, power in ((-4.6, 0.62, 22), (0.5, 0.5, 8), (4.4, 0.38, 2.2)):
        spot = v(x, 16.2 if x < 0 else 17.0, 1.9)
        if x < 0:
            spot = v(-4.6, 11.0, 5.4)
        cross(spot, X, Z, scale, TEAL, power)
        halo(spot, 11 * scale / 0.5, 11 * scale / 0.5, TEAL, 0.004 * power)
    letters("TOLERABLE", (-0.8, 20.8, 1.4), True, TEAL, 1.4, backing=True)
    b.lathe("slate", [(3, 0), (3, 0.3), (0, 0.3)], v(3.0, 19.7, -4.2), 24, (1.4, 1.4, 1.4))
    ring((3.0, 20.05, -4.2), 2.7, TEAL, count=24, power=3)
    p.wide_ad((6.7, 13.2, -3), 7.6, 0, False)
    halo((7, 13.2, -3), 14, 10, TEAL, 0.035)
    car(v(5.2, 0, 6.6), False, 1, (0.85, 0.88, 0.86), True)
    for s in (-0.4, 0.4):
        box("light", (0.4, 0.18, 0.3), (5.2 + s, 2.35, 6.6), RED, glow=glow_of(RED, 22))


def unlikely():
    """A marble temple to insurance, with a very long line."""
    marble, navy = (1.25, 1.2, 1.08), (0.08, 0.11, 0.24)
    for i in range(5):
        block_of("stone", 16 - i * 0.7, 0.24, 14.4 - i * 0.7, (-0.6, 0.24 * i, -1.6), marble)
    base = 1.2
    hall = v(-0.6, base, -2.6)
    block_of("stone", 11, 9, 8.6, hall, marble)
    for corner, along, out, long in faces(11, 8.6, hall):
        count = 4 if along is X else 3
        for i in range(count):
            step = long / count
            at = corner + along * (step * i + step * 0.24) + UP * 1.2
            pane(at + out * 0.03, along, step * 0.52, 5.2, True, u.SOFT, out, 0.7)
            for x in (0, 0.5, 1):
                box("steel", np.abs(along) * 0.08 + np.abs(out) * 0.12 + UP * 5.2, at + along * step * 0.52 * x + UP * 2.6 + out * 0.06, navy)
    column = [(0.72, 0), (0.72, 0.3), (0.56, 0.4), (0.52, 4), (0.45, 7.7), (0.7, 8.0), (0.7, 8.3)]
    for i in range(6):
        lathe("stone", column, v(-6.9 + i * 2.52, base, 3.6), 14, marble)
    for i in range(1, 5):
        lathe("stone", column, v(5.7, base, 3.6 - i * 2.4), 14, marble)
    top = base + 8.3
    block_of("stone", 14.6, 1.5, 12, (-0.6, top, -1.8), marble)
    block_of("stone", 15.4, 0.35, 12.8, (-0.6, top + 1.5, -1.8), marble)
    edges(15.4, 12.8, (-0.6, top + 1.45, -1.8), CREAM, 9)
    box("slate", (13.4, 1.5, 0.2), (-0.6, top + 0.72, 4.75), navy)
    letters("UNLIKELY MUTUAL", (-0.6, top + 0.72, 4.75), True, CREAM, 1.1)
    # The pediment.
    y = top + 1.85
    for z in (4.4,):
        a, c, m = v(-8.2, y, z), v(7.0, y, z), v(-0.6, y + 3.0, z)
        quad("stone", a, c, m, m, marble)
        for s, e in ((a, m), (c, m), (a, c)):
            rod("stone", s, e, 0.45, marble)
    back = v(0, 0, -12.4)
    a, c, m = v(-8.2, y, 4.4), v(7.0, y, 4.4), v(-0.6, y + 3.0, 4.4)
    sheet("slate", c, c + back, m + back, m, 1, (1.3, 1.35, 1.6))
    sheet("slate", a + back, a, m, m + back, 1, (1.3, 1.35, 1.6))
    # A closed umbrella in tube light, their mark.
    spot = v(-0.6, y + 1.0, 4.65)
    for i in range(6):
        s, t = math.pi * i / 6, math.pi * (i + 1) / 6
        line(spot + v(math.cos(s), math.sin(s), 0) * 1.1, spot + v(math.cos(t), math.sin(t), 0) * 1.1, CREAM, 14, 0.1)
    line(spot - X * 1.1, spot + X * 1.1, CREAM, 14, 0.1)
    line(spot + UP * 1.1, spot - UP * 0.7, CREAM, 14, 0.1)
    halo((-0.6, 5, 5), 24, 16, CREAM, 0.045)
    # The line folds back and forth, then goes off round the corner.
    path = [(-0.6, 0.3, 5.2), (-7, 0, 6.3), (-7, 0, 7.2), (5.8, 0, 7.2), (5.8, 0, 8.2), (-7, 0, 8.2), (-7, 0, 9.3), (9.2, 0, 9.3), (9.2, 0, -9.4)]
    queue(path, 62, [(0.08, 0.08, 0.09), (0.12, 0.14, 0.24), (0.7, 0.66, 0.55), None, None])
    for z in (6.75, 7.7, 8.75):
        lot.ropes([(-6 + i * 2.2, 0, z) for i in range(6)])
    for x in (-8.4, 7.4):
        u.lamp(v(x, 0, 5.6), Z)


def probable():
    """A sealed lab. The atom on the roof is missing a ring."""
    white, hazard = (1.15, 1.15, 1.2), (1.3, 0.85, 0.05)
    middle = v(-0.8, 0, -1.4)
    profile = [(7.2, 0), (7.2, 0.8), (6.9, 1.0), (6.9, 4.4), (6.9, 7.8), (6.4, 8.6), (5.2, 9.0), (0, 9.0)]
    lathe("steel", profile, middle, 32, white)
    for i in range(32):
        s, t = 2 * math.pi * i / 32, 2 * math.pi * (i + 1) / 32
        if i % 2:
            a, c = (middle + v(math.cos(k) * 7.24, 0.1, math.sin(k) * 7.24) for k in (t, s))
            quad("steel", a, c, c + UP * 0.6, a + UP * 0.6, hazard)
        # Panel seams and small sealed ports.
        rod("steel", middle + v(math.cos(s) * 6.93, 1, math.sin(s) * 6.93), middle + v(math.cos(s) * 6.93, 7.8, math.sin(s) * 6.93), 0.08, (0.4, 0.4, 0.45))
        if i % 3 == 0:
            m = (s + t) / 2
            out = v(math.cos(m), 0, math.sin(m))
            ring(middle + out * 6.98 + UP * 5.6, 0.5, VIOLET, out, 12, 14, 0.12)
    for y in (3.4, 7.7):
        ring(middle + UP * y, 6.98, VIOLET, count=48, power=9, width=0.12)
    roof = middle + UP * 9
    lathe("steel", [(3.2, 0), (3.0, 1.4), (2.2, 2.0), (0, 2.0)], roof, 24, white)
    core = roof + UP * 6.8
    rod("steel", roof + UP * 2, core - UP * 0.9, 0.3, (0.6, 0.6, 0.65), 8)
    lot.globe("light", core, 0.95, (0.9, 0.7, 1.0), glow_of(VIOLET, 26), 16)
    ring(core, 3.7, VIOLET, (0.35, 1, 0.5), 48, 20, 0.2)
    ring(core, 3.7, VIOLET, (0.9, 0.25, -0.35), 48, 20, 0.2)
    # The third ring has come loose, and only a stub is left.
    ring(core, 3.7, VIOLET, (-0.35, 0.25, 0.9), 12, 7, 0.16, 0.12)
    halo(core, 17, 17, VIOLET, 0.1)
    # Vents, stacks and warning lights.
    for i, (x, z) in enumerate(((-5.4, -5.4), (-3.4, -6.6), (3.6, -5.6), (5.0, 1.2))):
        at = v(x - 0.4, 7.8, z)
        lathe("steel", [(0.6, 0), (0.6, 5 + i % 2), (0.8, 5.1 + i % 2), (0.8, 5.5 + i % 2), (0.5, 5.5 + i % 2)], at, 14, (0.8, 0.8, 0.85))
        box("light", (0.22, 0.22, 0.22), at + UP * (6 + i % 2) + v(0.6, 0, 0.6), (1.0, 0.5, 0.05), glow=(22, 9, 1))
    for t in (0.35, 0.75, 1.75, 2.3):
        out = v(math.cos(t), 0, math.sin(t))
        at = middle + out * 7.6
        b.lathe("steel", [(0.7, 0), (0.7, 3.2), (0.4, 3.7), (0, 3.7)], at, 14, (0.75, 0.75, 0.8))
        rod("steel", at + UP * 3.6, at + UP * 5 - out * 0.7, 0.28, hazard, 8)
    # The airlock.
    door = middle + v(4.95, 0, 4.95)
    turn = math.pi / 4
    box("steel", (4.4, 4, 3.6), door + UP * 2, white, turn, cell=0.9)
    out, along = v(0.707, 0, 0.707), v(0.707, 0, -0.707)
    front = door + out * 1.83
    box("steel", (2.6, 2.8, 0.1), front + UP * 1.5, (0.25, 0.25, 0.3), turn)
    for x in (-1.45, 1.45):
        line(front + along * x + UP * 0.1, front + along * x + UP * 3.1, VIOLET, 18, 0.14)
    line(front - along * 1.45 + UP * 3.1, front + along * 1.45 + UP * 3.1, VIOLET, 18, 0.14)
    halo(front + UP * 2, 11, 9, VIOLET, 0.07)
    letters("PROBABLE", (-1.2, 10.4, 4.3), True, VIOLET, 1.4, backing=True)
    for x in (-4, 1.6):
        rod("steel", v(x, 8.6, 4.2), v(x, 9.8, 4.2), 0.16)
    for corner, way, _, long in faces(19.4, 19.4):
        for i in range(17):
            if 6 < i < 10:
                continue
            foot = corner + way * long * i / 16
            rod("steel", foot, foot + UP * 1.9, 0.07, (0.5, 0.5, 0.5))
            if i < 16 and i != 6:
                for y in (0.4, 0.9, 1.4, 1.9):
                    rod("steel", foot + UP * y, foot + way * long / 16 + UP * y, 0.035, (0.5, 0.5, 0.5))
    p.billboard((-6.3, 5.9, 8.2), 6.4, 0, True, 1.6)
    for spot in ((7.4, 0, 8.2), (8.3, 0, 7.2)):
        b.person(v(*spot))


def autoplay():
    """An arena wrapped in screens, with a studio tower that is one tall ad."""
    dark = (0.22, 0.2, 0.24)
    middle = v(-0.6, 0, 0.4)
    lathe("steel", [(8.4, 0), (8.4, 0.3), (7.4, 0.3)], middle, 40, (0.8, 0.8, 0.85))
    for i in range(20):
        s, t = 2 * math.pi * (i + 0.1) / 20, 2 * math.pi * (i + 0.9) / 20
        a, c = (middle + v(math.cos(k), 0, math.sin(k)) * 7.0 + UP * 0.3 for k in (t, s))
        long = np.linalg.norm(c - a)
        way, out = (c - a) / long, v(math.cos((s + t) / 2), 0, math.sin((s + t) / 2))
        pane(a, way, long, 3.2, True, (1.0, 0.75, 0.45), out, 0.7)
        rod("steel", a, a + UP * 3.4, 0.2, dark, 6)
    lathe("steel", [(7.0, 3.5), (8.3, 3.6), (8.3, 4.1), (7.55, 4.1), (7.55, 14.2), (7.9, 14.3), (7.9, 14.9), (6.8, 14.9), (6.2, 14.3), (0, 15.6)], middle, 40, dark)
    ring(middle + UP * 3.85, 8.36, (1.0, 0.5, 0.05), count=48, power=16)
    ring(middle + UP * 14.6, 7.96, PINK, count=48, power=14)
    # Two rows of screens, set off from each other so no seams line up.
    for row, (y, shift) in enumerate(((4.4, -0.75), (9.35, -1.3))):
        for i in range(4):
            begin = shift + i * 1.22
            lot.curved_screen(middle + UP * y, 7.68, 4.65, begin + 1.18, begin, (i * 3 + row * 2) % 4, 9)
    halo(middle + v(3, 9, 6), 26, 22, (1.0, 0.5, 0.1), 0.07)
    halo(middle + v(7, 7, 2), 18, 16, PINK, 0.04)
    # Lighting rigs and dishes on the roof.
    for i in range(12):
        t = 2 * math.pi * i / 12
        spot = middle + v(math.cos(t) * 5.6, 14.5, math.sin(t) * 5.6)
        rod("steel", spot, spot + UP * 1.3, 0.1)
        box("light", (0.4, 0.4, 0.4), spot + UP * 1.4, WHITE, glow=glow_of(WHITE, 16))
    lot.dish(middle + v(-2, 16, -2), 1.8, (0.5, 0.8, 0.5))
    # The studio tower behind.
    studio = look(mat="slate", tint=(1.5, 1.4, 1.5), trim="steel", bay=2.0, opening=(0.85, 2.1), sill=0.45, depth=0.15, lit=0.6, ledges=False, bands=True, boarded=0, shuttered=0, frame=(0.2, 0.2, 0.2), parts=1, lamps=(2, 3, 0, 4), parapet=True)
    block_of("slate", 6, 14.4, 6, (-6, 0, -6.6), (1.5, 1.4, 1.5))
    tower(v(-6, 14.4, -6.6), (6, 6), 5, studio, False)
    for place, side in ((v(-6, 23.6, -3.2), True), (v(-2.7, 23.6, -6.6), False)):
        p.tall_ad(place, 3.4, 11.0, 0 if side else 1, side)
    halo((-4.5, 23.6, -4), 18, 20, (1.0, 0.55, 0.1), 0.06)
    letters("AUTOPLAY", (-0.6, 16.0, 6.4), True, (1.0, 0.55, 0.06), 1.5, backing=True)
    queue([(8.2, 0, 4.4), (5.8, 0, 8.4), (-3, 0, 9.6), (-9, 0, 9.4)], 22)
    lot.passers(5)


PLAIN, CLEAN = lot.WALL_KINDS, h.CLEAN
# name: the building, its surfaces and the pavement around it
BUILDINGS = {
    "gristwell": (gristwell, PLAIN, "paving"), "vantrel": (vantrel, CLEAN, "flagstone"),
    "betterkin": (betterkin, CLEAN, "flagstone"), "corvane": (corvane, PLAIN, "paving"),
    "softglove": (softglove, PLAIN, "paving"), "everwire": (everwire, dict(concrete="smooth"), "paving"),
    "tolerable": (tolerable, PLAIN, "paving"), "unlikely": (unlikely, CLEAN, "flagstone"),
    "probable": (probable, PLAIN, "paving"), "autoplay": (autoplay, PLAIN, "paving"),
} | h.BUILDINGS  # fmt: skip


if __name__ == "__main__":
    name = sys.argv[1]
    build, swaps, ground = BUILDINGS[name]
    lot.start(name, swaps, ground)
    build()
    print(name, sum(len(q) for q in b.quads.values()) * 2, "triangles to light")
    lot.finish(name, int(sys.argv[2]) if len(sys.argv) > 2 else 128)
