"""Builds the gritty block sample and works out its soft lighting ahead of time.

Run: python art/samples/gritty_block/block.py [light samples per point]
Reads plan.json, which holds the same block from the city look sample, and writes block.bin.
Units are metres, with Y up as in Godot. Light is stored at the corners of each surface, so the
game only has to read it.
"""

import json
import math
import random
import struct
import sys
from pathlib import Path

import bpy
import numpy as np

FOLDER = Path(__file__).resolve().parent
UP = np.array([0.0, 1.0, 0.0])
X, Z = np.array([1.0, 0, 0]), np.array([0, 0, 1.0])

# name: metres each texture covers, and the average colour that light picks up when it bounces
MATERIALS = {
    "concrete": (4.5, (0.25, 0.24, 0.23)),
    "brick": (3.0, (0.17, 0.09, 0.07)),
    "plaster": (4.0, (0.36, 0.34, 0.31)),
    "metal": (2.5, (0.25, 0.2, 0.17)),
    "corrugated": (2.2, (0.22, 0.16, 0.13)),
    "roof": (14.0, (0.09, 0.088, 0.085)),
    "asphalt": (5.0, (0.075, 0.074, 0.072)),
    "paving": (3.0, (0.17, 0.165, 0.16)),
    "cloth": (3.0, (0.35, 0.34, 0.33)),
    "glass": (1.0, (0.02, 0.022, 0.025)),
    "light": (1.0, (0, 0, 0)),
    "sign": (1.0, (0.05, 0.05, 0.05)),
}
WARM, COLD, TUBE = (1.0, 0.56, 0.24), (0.62, 0.85, 1.0), (0.8, 1.0, 0.82)
SODIUM = (1.0, 0.5, 0.17)
SIGN_LIGHT = {
    ("tall", 0): (0.55, 0.12, 0.35), ("tall", 1): (0.8, 0.07, 0.04), ("wide", 1): (0.12, 0.4, 0.5),
    ("wide", 3): (0.05, 0.65, 0.48),
}
WHITE = (1, 1, 1)

dice = random.Random(4)
# Lets another block use its own surfaces in place of these. See uptown.py.
swaps = {}
quads = {name: [] for name in MATERIALS}


def quad(mat, a, b, c, d, tint=WHITE, uv=None, more=(0, 0, 0, 0), alpha=0.0, glow=None):
    """Corners run anticlockwise as seen from the front. glow is the light it gives off."""
    mat = swaps.get(mat, mat)
    points = np.array([a, b, c, d], dtype=float)
    if uv is None:
        normal = np.abs(np.cross(points[1] - points[0], points[3] - points[0]))
        tile = MATERIALS[mat][0]
        if normal[1] >= max(normal[0], normal[2]):
            uv = points[:, [0, 2]] / tile
        elif normal[0] > normal[2]:
            uv = np.stack([points[:, 2] + 3.7, -points[:, 1]], 1) / tile
        else:
            uv = np.stack([points[:, 0], -points[:, 1]], 1) / tile
    quads[mat].append((points, np.array(uv, dtype=float), tint, alpha, more, glow))


def sheet(mat, a, b, c, d, cell=1.0, tint=WHITE):
    """A flat area cut into small squares, so light can vary across it."""
    a, b, c, d = (np.array(p, dtype=float) for p in (a, b, c, d))
    across = max(1, round(np.linalg.norm(b - a) / cell))
    down = max(1, round(np.linalg.norm(d - a) / cell))

    def at(i, j):
        s, t = i / across, j / down
        return (a * (1 - s) + b * s) * (1 - t) + (d * (1 - s) + c * s) * t

    for i in range(across):
        for j in range(down):
            quad(mat, at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1), tint)


def box(mat, size, at, tint=WHITE, turn=0.0, tilt=0.0, cell=2.5, faces="xXyYzZ", glow=None):
    """A box. turn spins it around the vertical, tilt leans it around its long axis."""
    half = np.array(size, dtype=float) / 2
    ct, st, cl, sl = math.cos(turn), math.sin(turn), math.cos(tilt), math.sin(tilt)
    lean = np.array([[1, 0, 0], [0, cl, -sl], [0, sl, cl]])
    spin = np.array([[ct, 0, st], [0, 1, 0], [-st, 0, ct]]) @ lean

    def corner(x, y, z):
        return np.array(at) + spin @ (half * (x, y, z))

    sides = {
        "X": ((1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)),
        "x": ((-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)),
        "Z": ((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)),
        "z": ((1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)),
        "Y": ((-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)),
        "y": ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)),
    }
    for face in faces:
        points = [corner(*c) for c in sides[face]]
        if glow is not None:
            quad(mat, *points, tint, glow=glow)
        else:
            sheet(mat, *points, cell, tint)


def rod(mat, a, b, width, tint=WHITE, sides=4, glow=None):
    a, b = np.array(a, dtype=float), np.array(b, dtype=float)
    along = (b - a) / max(np.linalg.norm(b - a), 1e-6)
    side = np.cross(along, X if abs(along[1]) > 0.9 else UP)
    side /= np.linalg.norm(side)
    other = np.cross(along, side)
    ring = [
        (side * math.cos(t) + other * math.sin(t)) * width / 2
        for t in (2 * math.pi * (i + 0.5) / sides for i in range(sides))
    ]
    for i in range(sides):
        p, q = ring[i], ring[(i + 1) % sides]
        quad(mat, a + p, a + q, b + q, b + p, tint, glow=glow)


def cable(a, b, sag, width=0.05, steps=8, tint=(0.05, 0.05, 0.05)):
    a, b = np.array(a, dtype=float), np.array(b, dtype=float)
    points = [
        a + (b - a) * t - UP * sag * 4 * t * (1 - t) for t in (i / steps for i in range(steps + 1))
    ]
    for p, q in zip(points, points[1:]):
        rod("metal", p, q, width, tint, 3)
    return points


def lathe(mat, profile, at, sides=10, tint=WHITE, squash=(1, 1)):
    """A round shape from (radius, height) pairs, listed from the bottom up."""
    at = np.array(at, dtype=float)
    turn = dice.random()
    angles = [2 * math.pi * (i + turn) / sides for i in range(sides + 1)]

    def point(radius, height, t):
        return at + (radius * math.cos(t) * squash[0], height, radius * math.sin(t) * squash[1])

    for (r0, h0), (r1, h1) in zip(profile, profile[1:]):
        for s, t in zip(angles, angles[1:]):
            quad(mat, point(r0, h0, t), point(r0, h0, s), point(r1, h1, s), point(r1, h1, t), tint)


# --- buildings -----------------------------------------------------------------------------


def pane(a, along, wide, high, lit, color, out, style=None):
    """A window you can see into. The shader draws the room behind it."""
    style = dice.random() if style is None else style
    low, right, top = np.array(a), along * wide, UP * high
    level = dice.uniform(0.35, 1.0) if lit else 0.0
    glow = tuple(c * level * 2.2 for c in color) if lit else None
    quad(
        "glass", low, low + right, low + right + top, low + top, color,
        uv=[(0, 0), (1, 0), (1, 1), (0, 1)], more=(wide, high, dice.random(), style),
        alpha=level, glow=glow,
    )  # fmt: skip


def wall(low, along, out, wide, floors, look):
    """One side of a building with openings cut into it, floor by floor."""
    mat, tint, bay, opening, sill, depth, lit = (
        look[k] for k in ("mat", "tint", "bay", "opening", "sill", "depth", "lit")
    )
    count = round(wide / bay)
    bay = wide / count
    ow, oh = bay * opening[0], opening[1]
    for floor in range(floors):
        for i in range(count):
            at = low + along * bay * i + UP * 3 * floor
            x0, x1, y0, y1 = (bay - ow) / 2, (bay + ow) / 2, sill, sill + oh
            shade = dice.uniform(0.9, 1.08)
            color = tuple(c * shade for c in tint)

            def spot(x, y, back=0.0, at=at):
                return at + along * x + UP * y - out * back

            for a, b, c, d in (
                (0, 0, bay, y0), (0, y1, bay, 3), (0, y0, x0, y1), (x1, y0, bay, y1),
            ):  # fmt: skip
                sheet(mat, spot(a, b), spot(c, b), spot(c, d), spot(a, d), 1.1, color)
            trim = tuple(c * 0.75 for c in color)
            quad("concrete", spot(x0, y0), spot(x0, y0, depth), spot(x0, y1, depth), spot(x0, y1), trim)
            quad("concrete", spot(x1, y0, depth), spot(x1, y0), spot(x1, y1), spot(x1, y1, depth), trim)
            quad("concrete", spot(x0, y0), spot(x1, y0), spot(x1, y0, depth), spot(x0, y0, depth), trim)
            quad("concrete", spot(x0, y1, depth), spot(x1, y1, depth), spot(x1, y1), spot(x0, y1), trim)
            window(spot, x0, y0, ow, oh, depth, along, out, lit, look)
            if look["ledges"]:
                size = np.abs(along) * (ow + 0.24) + np.abs(out) * 0.22 + UP * 0.12
                box("concrete", size, spot((x0 + x1) / 2, y0 - 0.06, -0.08), (0.9, 0.88, 0.85))
        if look["bands"] and floor:
            size = np.abs(along) * (wide + 0.1) + np.abs(out) * 0.16 + UP * 0.22
            box(look["trim"], size, low + along * wide / 2 + UP * 3 * floor + out * 0.05, tint)


def window(spot, x0, y0, wide, high, depth, along, out, lit, look):
    kind = dice.random()
    middle = spot(x0 + wide / 2, y0 + high / 2, depth - 0.03)
    flat = np.abs(along) * wide + np.abs(out) * 0.05
    if kind < look["boarded"]:
        box(dice.choice(["corrugated", "metal"]), flat + UP * high, middle, (0.6, 0.55, 0.5))
        return
    on = dice.random() < lit
    color = dice.choices([WARM, COLD, TUBE, (1.0, 0.75, 0.5)], look["lamps"])[0]
    pane(spot(x0, y0, depth), along, wide, high, on, color, out)
    frame = look["frame"]
    parts = look["parts"]
    for i in range(parts + 1):
        size = np.abs(along) * 0.07 + np.abs(out) * 0.09 + UP * high
        box("metal", size, spot(x0 + wide * i / parts, y0 + high / 2, depth - 0.04), frame, cell=9)
    for y in (0, 0.68, 1) if look["ledges"] else (0, 1):
        size = np.abs(along) * wide + np.abs(out) * 0.09 + UP * 0.07
        box("metal", size, spot(x0 + wide / 2, y0 + high * y, depth - 0.04), frame, cell=9)
    if kind < look["boarded"] + look["shuttered"]:
        cover = high * dice.uniform(0.3, 0.7)
        at = spot(x0 + wide / 2, y0 + high - cover / 2, depth - 0.1)
        box("corrugated", flat + UP * cover, at, (0.7, 0.68, 0.62))
    elif look["ledges"] and kind < 0.52:
        cooler(spot(x0 + wide * dice.uniform(0.35, 0.65), y0 - 0.45), along, out)
    elif look["ledges"] and kind < 0.62:
        balcony(spot(x0 + wide / 2, y0 - 0.35), along, out, wide)


def cooler(at, along, out):
    pale = dice.uniform(0.6, 1.1)
    size = np.abs(along) * 0.85 + np.abs(out) * 0.42 + UP * 0.6
    middle = at + out * 0.36
    box("metal", size, middle, (pale, pale * 0.97, pale * 0.9))
    front = middle + out * 0.215
    corners = [
        front + (along * math.cos(t) + UP * math.sin(t)) * 0.22 - along * 0.12
        for t in (math.pi * i / 4 for i in range(8))
    ]
    dark = (0.04, 0.04, 0.04)
    flip = np.dot(np.cross(along, UP), out) < 0
    for i in range(1, 7, 2):
        points = [corners[0], corners[i], corners[i + 1], corners[(i + 2) % 8]]
        quad("metal", *(points[::-1] if flip else points), dark)
    for side in (-0.3, 0.3):
        rod("metal", at + along * side - UP * 0.32, at + along * side + out * 0.55 - UP * 0.32, 0.05)
    rod("metal", at + along * 0.35, at + along * 0.35 - UP * dice.uniform(1, 4) + out * 0.06, 0.05, (0.2, 0.2, 0.2))


def balcony(at, along, out, wide):
    wide += 0.5
    slab = np.abs(along) * wide + np.abs(out) * 0.95 + UP * 0.14
    box("concrete", slab, at + out * 0.47, (0.8, 0.78, 0.75))
    for i in range(9):
        foot = at + along * (i / 8 - 0.5) * wide + out * 0.9
        rod("metal", foot, foot + UP * 0.95, 0.035, (0.35, 0.3, 0.28))
    for high in (0.5, 0.95):
        a, b = (at + along * s * wide / 2 + out * 0.9 + UP * high for s in (-1, 1))
        rod("metal", a, b, 0.05, (0.35, 0.3, 0.28))
        for end, s in ((a, -1), (b, 1)):
            rod("metal", end, at + along * s * wide / 2 + UP * high, 0.05, (0.35, 0.3, 0.28))
    for i in range(dice.randint(1, 4)):
        hang = at + along * dice.uniform(-0.4, 0.4) * wide + out * 0.95 + UP * 0.9
        drop, half = dice.uniform(0.4, 0.8), along * 0.2
        color = dice.choice([(0.7, 0.68, 0.6), (0.3, 0.4, 0.5), (0.55, 0.2, 0.15), (0.4, 0.42, 0.3)])
        quad("cloth", hang - half - UP * drop, hang + half - UP * drop, hang + half, hang - half, color)
    if dice.random() < 0.6:
        box("metal", (0.5, 0.5, 0.5), at + out * 0.5 + UP * 0.32, (0.4, 0.38, 0.3), dice.random())


def pipes(low, along, out, wide, high):
    """Drains and conduits, with brackets, joints and a few leaks to hang from."""
    for _ in range(3):
        x = dice.choice([0.18, wide - 0.18, wide * dice.uniform(0.3, 0.7)])
        width = dice.choice([0.1, 0.16, 0.22])
        foot = low + along * x + out * (width / 2 + 0.06)
        top = high * dice.choice([1, 1, 0.7])
        shade = dice.choice([(0.6, 0.55, 0.5), (0.35, 0.33, 0.3), (0.75, 0.5, 0.38)])
        for part in range(math.ceil(top / 2.5)):
            a, b = part * 2.5, min((part + 1) * 2.5, top)
            rod("metal", foot + UP * a, foot + UP * b, width, shade, 6)
            box("metal", (width * 1.5, 0.12, width * 1.5), foot + UP * a, shade, cell=9)
    for _ in range(4):
        y0, y1 = high * dice.random(), high * dice.random()
        a, b = low + UP * y0 + out * 0.1, low + along * wide + UP * y1 + out * 0.1
        if abs(y1 - y0) < 4:
            cable(a, b, dice.uniform(0.2, 0.9), 0.045)


def fire_escape(low, along, out, floors):
    """Iron landings joined by stairs down the side of a building."""
    iron, wide, deep = (0.3, 0.25, 0.22), 3.6, 1.15
    for floor in range(1, floors):
        base = low + UP * (3 * floor + 0.55)
        size = np.abs(along) * wide + np.abs(out) * deep + UP * 0.07
        box("metal", size, base + along * wide / 2 + out * deep / 2, iron)
        for i in range(11):
            foot = base + along * wide * i / 10 + out * deep
            rod("metal", foot, foot + UP, 0.035, iron)
        for y in (0.5, 1.0):
            a = base + out * deep + UP * y
            rod("metal", a, a + along * wide, 0.05, iron)
            for x in (0, wide):
                rod("metal", base + along * x + UP * y, a + along * x, 0.05, iron)
        for x in (0.1, wide - 0.1):
            rod("metal", base + along * x - UP * 0.9, base + along * x + out * deep, 0.06, iron)
        if floor > 1:
            start, end = (0.5, wide - 0.4) if floor % 2 else (wide - 0.4, 0.5)
            for lane in (0.45, 0.95):
                a = base + along * start + out * lane
                rod("metal", a, base + along * end + out * lane - UP * 3, 0.07, iron)
            for i in range(1, 11):
                step = base + along * (start + (end - start) * i / 11) - UP * 3 * i / 11
                box("metal", np.abs(along) * 0.24 + np.abs(out) * 0.5 + UP * 0.04, step + out * 0.7, iron)


def tower(low, size, floors, look, extras=True):
    """low is the bottom centre. Only the two sides the camera sees get openings."""
    wide, deep = size
    high = floors * 3
    left_front = low + np.array([-wide / 2, 0, deep / 2])
    right_front = low + np.array([wide / 2, 0, deep / 2])
    wall(left_front, X, Z, wide, floors, look)
    wall(right_front, -Z, X, deep, floors, look)
    back = low + np.array([-wide / 2, 0, -deep / 2])
    sheet(look["mat"], back, left_front, left_front + UP * high, back + UP * high, 2.5, look["tint"])
    other = low + np.array([wide / 2, 0, -deep / 2])
    sheet(look["mat"], other, back, back + UP * high, other + UP * high, 2.5, look["tint"])
    if extras:
        pipes(left_front, X, Z, wide, high)
        pipes(right_front, -Z, X, deep, high)
    if look["parapet"]:
        parapet(low + UP * high, wide, deep, look)


def parapet(at, wide, deep, look):
    a, b = at + (-wide / 2, 0, deep / 2), at + (wide / 2, 0, deep / 2)
    c, d = at + (wide / 2, 0, -deep / 2), at + (-wide / 2, 0, -deep / 2)
    sheet("roof", a, b, c, d, 0.7)
    for along, size in ((1, (wide + 0.36, 0.95, 0.3)), (0, (0.3, 0.95, deep + 0.36))):
        for s in (-1, 1):
            move = (0, 0.35, s * deep / 2) if along else (s * wide / 2, 0.35, 0)
            box(look["trim"], size, at + move, look["tint"], cell=0.9)
            cap = np.array(size) * (1, 0, 1) + (0.12, 0.09, 0.12)
            box("concrete", cap, at + np.array(move) + UP * 0.51, (0.75, 0.73, 0.7), cell=1.2)


def roof_clutter(at, wide, deep, count, keep=None):
    taken = [keep] if keep else []

    def place(size):
        for _ in range(60):
            x = dice.uniform(-wide / 2 + 0.8 + size / 2, wide / 2 - 0.8 - size / 2)
            z = dice.uniform(-deep / 2 + 0.8 + size / 2, deep / 2 - 0.8 - size / 2)
            if all(math.hypot(x - a, z - b) > (size + s) * 0.62 for a, b, s in taken):
                taken.append((x, z, size))
                return at + (x, 0, z)
        return None

    for i in range(count):
        kind = i % 6
        spot = place((2.6, 2.4, 1.0, 0.7, 1.6, 1.2)[kind])
        if spot is None:
            continue
        if kind == 0:
            box("concrete", (2.6, 2.4, 2.2), spot + UP * 1.2, (0.85, 0.82, 0.78), cell=1)
            box("roof", (2.9, 0.14, 2.5), spot + UP * 2.45, cell=1)
            box("metal", (0.95, 1.9, 0.08), spot + (0.3, 0.97, 1.13), (0.35, 0.42, 0.4))
            box("light", (0.3, 0.12, 0.14), spot + (0.3, 2.1, 1.2), TUBE, glow=tuple(c * 9 for c in TUBE))
        elif kind == 1:
            box("metal", (2.3, 1.25, 1.5), spot + UP * 0.85, (0.8, 0.8, 0.76), cell=0.8)
            for x in (-0.55, 0.55):
                lathe("metal", [(0.46, 0), (0.46, 0.16), (0.36, 0.17), (0.34, 0.06), (0, 0.06)], spot + (x, 1.47, 0), 12, (0.45, 0.45, 0.43))
                for turn in (0.3, 1.35, 2.4):
                    box("metal", (0.6, 0.02, 0.12), spot + (x, 1.58, 0), (0.12, 0.12, 0.12), turn, cell=9)
            for x in (-0.9, 0.9):
                box("concrete", (0.25, 0.24, 1.7), spot + (x, 0.12, 0), cell=9)
        elif kind == 2:
            lathe("metal", [(0.34, 0), (0.34, 0.9), (0.55, 0.95), (0.5, 1.2), (0, 1.32)], spot, 12, (0.7, 0.68, 0.64))
        elif kind == 3:
            rod("metal", spot, spot + UP * 1.5, 0.08)
            lathe("metal", [(0.03, 0), (0.3, 0.07), (0.5, 0.22)], spot + UP * 1.4, 12, (0.9, 0.9, 0.86))
            lathe("metal", [(0.5, 0.22), (0.3, 0.09), (0.03, 0.03)], spot + UP * 1.41, 12, (0.9, 0.9, 0.86))
        elif kind == 4:
            run = X if dice.random() < 0.5 else Z
            for part in range(3):
                size = np.abs(run) * 1.1 + (X + Z - run) * 0.55 + UP * 0.5
                box("metal", size, spot + run * (part - 1) * 1.15 + UP * 0.55, (0.75, 0.76, 0.74), cell=0.8)
                rod("metal", spot + run * (part - 1), spot + run * (part - 1) + UP * 0.4, 0.07)
        else:
            for _ in range(5):
                bit = spot + (dice.uniform(-0.6, 0.6), 0.09, dice.uniform(-0.6, 0.6))
                size = (dice.uniform(0.3, 1.1), dice.uniform(0.1, 0.35), dice.uniform(0.2, 0.5))
                box(dice.choice(["metal", "concrete", "corrugated"]), size, bit, (0.6, 0.55, 0.5), dice.random() * 3)
    for _ in range(4):
        z = dice.uniform(-deep / 2 + 0.7, deep / 2 - 0.7)
        a, b = at + (-wide / 2 + 0.3, 0.1, z), at + (wide / 2 - 0.3, 0.1, z + dice.uniform(-0.5, 0.5))
        rod("metal", a, b, dice.choice([0.06, 0.1, 0.14]), (0.4, 0.36, 0.33), 5)


def tank(at):
    wood = (0.62, 0.42, 0.3)
    for x in (-1, 1):
        for z in (-1, 1):
            foot = at + (x * 1.05, -3.2, z * 1.05)
            rod("metal", foot, foot + UP * 1.9, 0.16, (0.45, 0.32, 0.27))
            rod("metal", foot + UP * 0.2, foot + (-2.1 * x, 1.8, 0), 0.06, (0.4, 0.3, 0.25))
    box("metal", (2.9, 0.15, 2.9), at - UP * 1.35, (0.35, 0.3, 0.27))
    lathe("corrugated", [(1.5, -1.3), (1.5, -0.4), (1.5, 0.5), (1.5, 1.2)], at, 20, wood)
    for y in (-0.9, 0, 0.9):
        lathe("metal", [(1.51, y), (1.55, y + 0.02), (1.55, y + 0.08), (1.51, y + 0.1)], at, 20, (0.35, 0.28, 0.25))
    lathe("metal", [(1.68, 1.15), (1.62, 1.22), (0.9, 1.65), (0, 2.0)], at, 20, (0.5, 0.42, 0.38))
    rod("metal", at + (1.3, -3.2, 0.9), at + (1.3, -1.2, 0.9), 0.14, (0.5, 0.4, 0.35), 6)


# --- signs ---------------------------------------------------------------------------------


def sign(item, frame_depth=0.45):
    at, (wide, high, _) = np.array(item["at"]), item["size"]
    along, out = (X, Z) if item["side"] else (-Z, X)
    key = ("wide" if item["wide"] else "tall", item["which"])
    glow = tuple(c * 8 for c in SIGN_LIGHT.get(key, (0.4, 0.4, 0.4)))
    down = -UP * high / 2
    steps = max(1, round(high / 1.5))
    corners = [at - along * wide / 2 + down, at + along * wide / 2 + down]
    # The face sits in a deep steel case with a hood, bolts and a service walkway.
    quad(
        "sign", corners[0], corners[1], corners[1] + UP * high, corners[0] + UP * high, WHITE,
        uv=[(0, 1), (1, 1), (1, 0), (0, 0)],
        more=(0 if item["wide"] else 1, item["which"], item["scroll"], wide / high), glow=glow,
    )  # fmt: skip
    steel = (0.4, 0.37, 0.35)
    for s in (-1, 1):
        size = np.abs(along) * 0.2 + np.abs(out) * 0.6 + UP * (high + 0.4)
        box("metal", size, at + along * s * (wide / 2 + 0.1) - out * 0.12, steel, cell=1.5)
        size = np.abs(along) * (wide + 0.4) + np.abs(out) * 0.6 + UP * 0.2
        box("metal", size, at + UP * s * (high / 2 + 0.1) - out * 0.12, steel, cell=1.5)
    back = np.abs(along) * wide + np.abs(out) * 0.2 + UP * high
    box("corrugated", back, at - out * frame_depth * 0.9, steel, cell=1.5)
    for i in range(steps + 1):
        y = -high / 2 + high * i / steps
        for s in (-1, 1):
            a = at + along * s * wide * 0.42 + UP * y - out * 0.4
            rod("metal", a, a - out * 1.1, 0.08, steel)


def blade(item):
    """A tall narrow sign that sticks out from the wall, in glass tube on painted steel."""
    at, color, count = np.array(item["at"]), item["color"], item["count"]
    out, along = (Z, X) if item["side"] else (X, Z)
    size = np.abs(out) * 1.5 + np.abs(along) * 0.3 + UP * (count * 1.3 + 0.3)
    box("metal", size, at, (0.13, 0.13, 0.14))
    side = along
    pale = tuple(0.65 * c + 0.35 for c in color)
    for i in range(count):
        middle = at + UP * (i - (count - 1) / 2) * 1.3 + side * 0.21
        dead = dice.random() < 0.08
        for a, b, c, d in dice.choice([
            [(-1, 1, 1, 1), (-1, 0, 1, 0), (0, 1, 0, -1)], [(-1, 1, -1, -1), (-1, -1, 1, -1), (1, 1, 1, -1)],
            [(-1, 1, 1, 1), (1, 1, -1, -1), (-1, -1, 1, -1)], [(0, 1, -1, -1), (0, 1, 1, -1), (-0.5, 0, 0.5, 0)],
            [(-1, 1, 1, 1), (0, 1, 0, -1), (-1, -1, 1, -1)],
        ]):  # fmt: skip
            p, q = middle + out * a * 0.42 + UP * b * 0.42, middle + out * c * 0.42 + UP * d * 0.42
            if dead:
                rod("metal", p, q, 0.08, (0.3, 0.3, 0.3))
            else:
                rod("light", p, q, 0.085, pale, 5, glow=tuple(c * 9 for c in color))
    for y in (-0.4, 0.4):
        rod("metal", at + UP * y * count * 1.3, at + UP * y * count * 1.3 - out * 1.3, 0.1)


# --- street level --------------------------------------------------------------------------


def shops(low, along, out, wide):
    """The ground floor: grubby shop windows, shutters and torn awnings."""
    cream = (0.6, 0.57, 0.52)
    sheet("concrete", low, low + along * wide, low + along * wide + UP * 4.5, low + UP * 4.5, 0.75, cream)
    x = 0.5
    while x < wide - 2.2:
        span = min(dice.uniform(2.3, 3.8), wide - 0.4 - x)
        at = low + along * x + out * 0.04
        middle = at + along * span / 2
        shut = dice.random() < 0.3
        flat = np.abs(along) * span + np.abs(out) * 0.08
        if shut:
            box("corrugated", flat + UP * 2.7, middle + UP * 1.4, dice.choice([(0.5, 0.5, 0.47), (0.35, 0.42, 0.42), (0.5, 0.32, 0.25)]), cell=0.8)
        else:
            color = dice.choice([WARM, TUBE, COLD, WARM])
            pane(at + UP * 0.45, along, span, 2.15, True, color, out, 0.99)
            box("metal", flat + UP * 0.45, middle + UP * 0.22, (0.4, 0.35, 0.33), cell=0.8)
            for i in range(4):
                size = np.abs(along) * 0.09 + np.abs(out) * 0.14 + UP * 2.6
                box("metal", size, at + along * span * i / 3 + UP * 1.35, (0.25, 0.23, 0.22), cell=9)
        size = np.abs(along) * (span + 0.1) + np.abs(out) * 0.3 + UP * 0.65
        name = middle + UP * 3.35 + out * 0.12
        box("metal", size, name, dice.choice([(0.3, 0.12, 0.1), (0.12, 0.25, 0.25), (0.4, 0.35, 0.2), (0.15, 0.15, 0.17)]), cell=0.8)
        if not shut:
            glow = dice.choice([(1, 0.25, 0.12), (0.2, 0.85, 0.75), (1, 0.62, 0.25), (0.9, 0.9, 0.8)])
            for part in range(int(span / 0.45) - 1):
                if dice.random() < 0.85:
                    a = name + out * 0.18 + along * (part * 0.45 - span / 2 + 0.5)
                    b = a + along * dice.uniform(-0.1, 0.26) + UP * dice.choice([-0.18, 0.18])
                    rod("light", a + UP * dice.choice([-0.18, 0.18]), b, 0.06, tuple(0.6 * c + 0.4 for c in glow), 4, glow=tuple(c * 7 for c in glow))
        if dice.random() < 0.75:
            awning(middle + UP * 2.95 + out * 0.1, along, out, span + 0.2)
        x += span + 0.35


def awning(at, along, out, wide):
    color = dice.choice([(0.45, 0.17, 0.13), (0.2, 0.32, 0.3), (0.42, 0.36, 0.24), (0.25, 0.26, 0.3)])
    drape(at - along * wide / 2, along * wide, out * 1.5 - UP * 0.6, color, 0.09)
    for s in (-1, 1):
        a = at + along * s * wide * 0.47
        rod("metal", a - UP * 0.9, a + out * 1.45 - UP * 0.62, 0.05, (0.3, 0.28, 0.26))


def drape(corner, across, down, tint, sag, cells=6):
    """Cloth that sags between its supports, with an uneven edge."""
    lift = [[dice.uniform(-0.04, 0.04) for _ in range(cells + 1)] for _ in range(cells + 1)]

    def at(i, j):
        s, t = i / cells, j / cells
        drop = sag * 16 * s * (1 - s) * t * (1 - t) - lift[i][j]
        ragged = dice_edge[i] if j == cells else 0
        return corner + across * s + down * (t + ragged) - UP * drop

    dice_edge = [dice.uniform(-0.03, 0.05) for _ in range(cells + 1)]
    flip = np.cross(across, down)[1] < 0
    for i in range(cells):
        for j in range(cells):
            points = [at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)]
            points = points[::-1] if flip else points
            quad("cloth", *points, tint)
            quad("cloth", *[p - UP * 0.015 for p in points[::-1]], tint)
    edge = [at(i, cells) for i in range(cells + 1)]
    for p, q in zip(edge, edge[1:]):
        hang = UP * 0.2
        quad("cloth", p - hang, q - hang, q, p, tint)
        quad("cloth", q - hang, p - hang, p, q, tint)


def person(at, umbrella=None):
    coat = dice.choice([(0.1, 0.1, 0.11), (0.2, 0.17, 0.13), (0.13, 0.15, 0.18), (0.24, 0.22, 0.2), (0.28, 0.1, 0.08), (0.3, 0.27, 0.12)])
    tall = dice.uniform(0.92, 1.05)
    flat = (1, 0.72)
    for s in (-0.1, 0.1):
        lathe("cloth", [(0.075, 0), (0.085, 0.45), (0.1, 0.8)], at + (s, 0, 0.03 * s), 5, (0.09, 0.09, 0.1))
    shape = [(0.24, 0.62), (0.2, 0.95), (0.23, 1.3), (0.19, 1.43), (0.07, 1.5)]
    lathe("cloth", [(r, h * tall) for r, h in shape], at, 8, coat, flat)
    for s in (-1, 1):
        rod("cloth", at + (s * 0.23, 1.38 * tall, 0), at + (s * 0.27, 0.85, 0.1), 0.11, coat, 5)
    skin = dice.choice([(0.75, 0.5, 0.38), (0.45, 0.28, 0.2), (0.9, 0.66, 0.52), (0.1, 0.1, 0.1)])
    head = [(0.05, 1.46), (0.1, 1.55), (0.115, 1.64), (0.09, 1.74), (0, 1.78)]
    lathe("cloth", [(r, h * tall) for r, h in head], at, 7, skin)
    if umbrella:
        top = at + (0.12, 2.25, 0.08)
        rod("metal", at + (0.12, 1.1, 0.12), top, 0.03, (0.2, 0.2, 0.2))
        lathe("cloth", [(0.72, -0.24), (0.55, -0.1), (0.3, 0), (0, 0.05)], top, 8, umbrella)
        lathe("cloth", [(0, 0.02), (0.3, -0.03), (0.55, -0.13), (0.72, -0.25)], top, 8, tuple(c * 0.4 for c in umbrella))


UMBRELLAS = [(0.08, 0.08, 0.09), (0.1, 0.1, 0.12), (0.45, 0.1, 0.08), (0.2, 0.25, 0.3), (0.7, 0.7, 0.66), None, None]


def market(at):
    colors = [(0.55, 0.2, 0.13), (0.24, 0.34, 0.38), (0.6, 0.42, 0.18), (0.5, 0.49, 0.45), (0.3, 0.34, 0.24)]
    for i in range(4):
        for j in range(3):
            spot = at + ((i - 1.5) * 3.8 + dice.uniform(-0.2, 0.2), 0.05, (j - 1) * 4.8 + dice.uniform(-0.3, 0.3))
            high = dice.uniform(2.3, 2.7)
            wide, deep = dice.uniform(2.9, 3.5), dice.uniform(2.2, 2.8)
            for x in (-1, 1):
                for z in (-1, 1):
                    foot = spot + (x * wide * 0.46, 0, z * deep * 0.46)
                    rod("metal", foot, foot + UP * (high - 0.2 * z), 0.07, (0.4, 0.33, 0.28))
            drape(spot + (-wide / 2, high + 0.25, -deep / 2), X * wide, Z * deep - UP * 0.5, dice.choice(colors), 0.16)
            box("metal", (wide * 0.85, 0.85, 1.0), spot + (0, 0.45, 0.2), (0.45, 0.38, 0.3), cell=0.8)
            for _ in range(7):
                color = dice.choice([(0.8, 0.35, 0.1), (0.35, 0.5, 0.15), (0.7, 0.6, 0.25), (0.5, 0.12, 0.1), (0.5, 0.5, 0.5)])
                goods = spot + (dice.uniform(-0.38, 0.38) * wide, 0.97, dice.uniform(-0.1, 0.55))
                box("cloth", (dice.uniform(0.25, 0.5), 0.2, 0.3), goods, color, dice.uniform(-0.2, 0.2))
            for x in (-0.3, 0.25):
                bulb = spot + (x * wide, high - 0.35, 0.3)
                rod("light", bulb, bulb - UP * 0.13, 0.12, WARM, 6, glow=tuple(c * 60 for c in WARM))
            person(spot + (dice.uniform(-0.6, 0.6), 0, -0.7))
            for _ in range(dice.randint(2, 4)):
                person(spot + (dice.uniform(-1.6, 1.6), 0, dice.uniform(1.5, 2.6)), dice.choice(UMBRELLAS))
            for _ in range(3):
                crate = spot + (dice.choice([-1, 1]) * wide * dice.uniform(0.45, 0.6), 0.2, dice.uniform(-1, 1))
                box("corrugated", (0.5, 0.4, 0.4), crate, (0.6, 0.45, 0.3), dice.random() * 3)
    for j in range(4):
        z = at[2] - 7 + j * 4.7
        points = cable((at[0] - 7.6, 4.6, z), (at[0] + 7.4, 4.2, z + 1.2), 0.7, 0.03, 12)
        for p in points[1:-1]:
            color = WARM if dice.random() < 0.85 else (1, 0.2, 0.12)
            rod("light", p, p - UP * 0.14, 0.1, color, 5, glow=tuple(c * 28 for c in color))


def car(at, along_x, way, tint, van=False):
    """A dented car from a side outline pushed across its width. It faces way along its street."""
    forward = (X if along_x else Z) * way
    side = np.cross(UP, forward)
    if van:
        outline = [(-2.5, 0.35), (2.5, 0.35), (2.55, 1.0), (2.1, 1.25), (1.6, 2.15), (-2.4, 2.25), (-2.5, 1.2)]
        glass = [(1.62, 2.02, 2.08, 1.3)]
    else:
        outline = [(-2.2, 0.35), (2.2, 0.35), (2.25, 0.72), (1.15, 0.92), (0.45, 1.42), (-1.0, 1.45), (-1.75, 0.98), (-2.25, 0.9)]
        glass = [(0.47, 1.38, 1.12, 0.95), (-1.05, 1.42, -1.7, 1.0)]
    half = 0.92

    def spot(x, y, s):
        narrow = half - max(0, y - 0.95) * 0.32
        return at + forward * x + UP * y + side * s * narrow

    count = len(outline)
    for i in range(count):
        (x0, y0), (x1, y1) = outline[i], outline[(i + 1) % count]
        quad("metal", spot(x0, y0, 1), spot(x1, y1, 1), spot(x1, y1, -1), spot(x0, y0, -1), tint)
        quad("metal", spot(x0, y0, -1), spot(x1, y1, -1), spot(x1, y1, 1), spot(x0, y0, 1), tint)
    middle = (0, 0.8)
    for s in (-1, 1):
        for i in range(count):
            p, q = spot(*outline[i], s), spot(*outline[(i + 1) % count], s)
            c = spot(*middle, s)
            quad("metal", *((c, q, p, c) if s > 0 else (c, p, q, c)), tint)
            quad("metal", *((c, p, q, c) if s > 0 else (c, q, p, c)), tint)
    dark = (0.025, 0.028, 0.032)
    for x0, y0, x1, y1 in glass:
        push = UP * 0.03 + forward * 0.02 * (1 if x1 > x0 else -1)
        points = [spot(x1, y1, 0.86) + push, spot(x1, y1, -0.86) + push, spot(x0, y0, -0.86) + push, spot(x0, y0, 0.86) + push]
        quad("metal", *points, dark)
        quad("metal", *points[::-1], dark)
    windows = [(0.2, 1.0, 1.35, 0.85), (-0.85, 1.0, 1.35, 0.85)] if not van else [(1.0, 1.3, 1.95, 0.9)]
    for s in (-1, 1):
        for x, y0, y1, w in windows:
            points = [spot(x - w / 2, y0, s * 1.02), spot(x + w / 2, y0, s * 1.02), spot(x + w / 2 - 0.12, y1, s * 1.02), spot(x - w / 2 + 0.05, y1, s * 1.02)]
            quad("metal", *points, dark)
            quad("metal", *points[::-1], dark)
        for x in (-1.4, 1.4):
            hub = at + forward * x + side * s * 0.82 + UP * 0.34
            rod("metal", hub - side * 0.12, hub + side * 0.12, 0.68, (0.05, 0.05, 0.05), 12)
            for a, b in ((side, 0.125), (-side, 0.125)):
                size = 0.2
                u = np.cross(a, UP)
                c = hub + a * b
                quad("metal", c - u * size - UP * size, c + u * size - UP * size, c + u * size + UP * size, c - u * size + UP * size, (0.35, 0.33, 0.3))
        for x, color, power in ((2.26, (1.0, 0.9, 0.7), 24), (-2.27, (1.0, 0.05, 0.03), 9)):
            if van:
                x += 0.28 * (1 if x > 0 else -1)
            size = np.abs(forward) * 0.05 + np.abs(side) * 0.34 + UP * 0.14
            box("light", size, at + forward * x + side * s * 0.66 + UP * 0.72, color, glow=tuple(c * power for c in color))


def lamp(at, out):
    grey = (0.42, 0.4, 0.38)
    rod("metal", at, at + UP * 6.4, 0.15, grey, 8)
    rod("metal", at, at + UP * 0.9, 0.26, grey, 8)
    rod("metal", at + UP * 6.3, at + UP * 6.6 + out * 1.7, 0.09, grey, 6)
    head = at + out * 1.8 + UP * 6.58
    box("metal", np.abs(out) * 0.75 + np.abs(np.cross(out, UP)) * 0.3 + UP * 0.12, head, grey)
    box("light", np.abs(out) * 0.5 + np.abs(np.cross(out, UP)) * 0.22 + UP * 0.05, head - UP * 0.08, SODIUM, glow=tuple(c * 55 for c in SODIUM))


def pole(at):
    wood = (0.42, 0.3, 0.22)
    rod("concrete", at, at + UP * 9.6, 0.3, wood, 8)
    ends = []
    for y in (8.2, 9.1):
        box("concrete", (2.5, 0.16, 0.14), at + UP * y, wood)
        for x in (-1.1, -0.5, 0.5, 1.1):
            lathe("metal", [(0.05, 0), (0.07, 0.12), (0, 0.2)], at + (x, y + 0.08, 0), 6, (0.5, 0.6, 0.55))
            ends.append(at + (x, y + 0.24, 0))
    lathe("metal", [(0.3, 0), (0.34, 0.1), (0.34, 0.9), (0.2, 1.0), (0, 1.02)], at + (0.5, 6.6, 0), 10, (0.55, 0.55, 0.52))
    box("metal", (0.45, 0.7, 0.25), at + (0, 2.2, 0.25), (0.5, 0.5, 0.46))
    return ends


def rubbish(at, count):
    for _ in range(count):
        spot = at + (dice.uniform(-0.9, 0.9), 0, dice.uniform(-0.6, 0.6))
        size = dice.uniform(0.25, 0.45)
        shade = dice.choice([(0.05, 0.05, 0.055), (0.07, 0.07, 0.08), (0.35, 0.34, 0.3)])
        lathe("cloth", [(size * 0.8, 0), (size, size * 0.45), (size * 0.7, size), (size * 0.15, size * 1.3), (size * 0.25, size * 1.5)], spot, 8, shade, (1, dice.uniform(0.7, 1)))


def dumpster(at, turn):
    green = (0.25, 0.32, 0.26)
    box("metal", (1.9, 1.05, 1.05), at + UP * 0.65, green, turn, cell=0.7)
    box("metal", (1.95, 0.06, 1.1), at + (0, 1.3, -0.12), (0.12, 0.12, 0.12), turn, 0.3)
    rubbish(at + (0.3, 0, 1.0), 4)


def streets(sidewalk="paving"):
    low, high = -16.0, 62.0
    sheet("asphalt", (low, 0, high), (high, 0, high), (high, 0, low), (low, 0, low), 1.0)
    far = 130.0
    for a, b in (
        ((-far, -far), (far, low)), ((-far, high), (far, far)),
        ((-far, low), (low, high)), ((high, low), (far, high)),
    ):  # fmt: skip
        sheet("asphalt", (a[0], 0, b[1]), (b[0], 0, b[1]), (b[0], 0, a[1]), (a[0], 0, a[1]), 13)
    sheet(sidewalk, (6.5, 0.17, 39.5), (39.5, 0.17, 39.5), (39.5, 0.17, 6.5), (6.5, 0.17, 6.5), 0.8)
    for s, x in ((-1, 6.4), (1, 39.6)):
        box("concrete", (0.25, 0.36, 33.3), (x, 0.0, 23), (0.8, 0.78, 0.74), cell=1.0)
        box("concrete", (33.3, 0.36, 0.25), (23, 0.0, x), (0.8, 0.78, 0.74), cell=1.0)
    # Sidewalks across the street, so the block does not float.
    for a, b in (((-16, 52.5), (62, 62)), ((52.5, -16), (62, 39.5)), ((-16, 52.5), (-6.5, 62))):
        size = (b[0] - a[0], 0.34, b[1] - a[1])
        box("paving", size, ((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2), cell=1.6, faces="YzxZX")
    for x, z in ((9, 46), (36, 47.5), (46, 14), (47, 33), (22, 45)):
        lathe("metal", [(0.42, 0.012), (0.36, 0.016), (0, 0.016)], (x, 0, z), 14, (0.3, 0.27, 0.25))


def look(**changes):
    base = dict(
        mat="brick", tint=WHITE, trim="concrete", bay=2.33, opening=(0.56, 1.65), sill=0.85, depth=0.28,
        lit=0.5, ledges=True, bands=False, boarded=0.07, frame=(0.3, 0.28, 0.26), parts=2,
        shuttered=0.13, lamps=(5, 2, 3, 4), parapet=True,
    )  # fmt: skip
    return base | changes


def build():
    plan = json.loads((FOLDER / "plan.json").read_text())
    inside = [p for p in plan if 6 < p["at"][0] < 40 and 6 < p["at"][2] < 41]
    streets()
    # The flats on the left.
    at = np.array([15.0, 0, 31.0])
    flats = look()
    for along, out, corner in ((X, Z, (-7.2, 0, 7.2)), (-Z, X, (7.2, 0, 7.2))):
        shops(at + corner, along, out, 14.4)
    sheet("roof", at + (-7.2, 4.5, 7.2), at + (7.2, 4.5, 7.2), at + (7.2, 4.5, -7.2), at + (-7.2, 4.5, -7.2), 2)
    tower(at + UP * 4.5, (14, 14), 7, flats)
    fire_escape(at + (0.4, 4.5, 7.0), X, Z, 7)
    roof_clutter(at + UP * 25.5, 14, 14, 13, (-3.2, -2.7, 3.6))
    # The office tower at the back.
    at = np.array([15.0, 0, 15.0])
    offices = look(
        mat="concrete", tint=(0.92, 0.92, 0.9), bay=3.0, opening=(0.86, 1.75), sill=0.7, depth=0.42,
        lit=0.55, ledges=False, bands=True, boarded=0.04, parts=3,
    )  # fmt: skip
    for along, out, corner in ((X, Z, (-6.2, 0, 7.2)), (-Z, X, (6.2, 0, 7.2))):
        shops(at + corner, along, out, 12.4 if along[0] else 14.4)
    tower(at + UP * 4.5, (12, 14), 5, offices)
    tower(at + UP * 19.5, (10, 12), 3, offices)
    roof_clutter(at + UP * 28.5, 10, 12, 11, (-2, -2.2, 3.6))
    # The low flats on the right.
    at = np.array([31.0, 0, 15.0])
    low_flats = look(mat="plaster", tint=(0.72, 0.7, 0.56), opening=(0.54, 1.55), boarded=0.1)
    for along, out, corner in ((X, Z, (-7.2, 0, 6.2)), (-Z, X, (7.2, 0, 6.2))):
        shops(at + corner, along, out, 14.4 if along[0] else 12.4)
    sheet("roof", at + (-7.2, 4.5, 6.2), at + (7.2, 4.5, 6.2), at + (7.2, 4.5, -6.2), at + (-7.2, 4.5, -6.2), 2)
    tower(at + UP * 4.5, (14, 12), 4, low_flats)
    roof_clutter(at + UP * 16.5, 14, 12, 14)
    for item in inside:
        if item["kind"] == "sign":
            sign(item)
            if item["at"][1] > 30:
                foot = np.array(item["at"])
                for z in (-3.5, 0, 3.5):
                    top = foot + (-0.5, 0, z)
                    rod("metal", top + (0, -4.5, 0), top + UP * 2, 0.18, (0.4, 0.32, 0.28))
                    rod("metal", top + (-2.6, -4.5, 0), top + UP, 0.12, (0.4, 0.32, 0.28))
        elif item["kind"] == "blade":
            blade(item)
        elif item["kind"] == "tank":
            tank(np.array(item["at"]))
        elif item["kind"] == "market":
            market(np.array(item["at"]) + UP * 0.17)
    for spot, out in (((39, 0.17, 27), X), ((39, 0.17, 10), X), ((9.5, 0.17, 39), Z), ((25.5, 0.17, 39), Z)):
        lamp(np.array(spot), np.array(out))
    ends = [pole(np.array(p) + 0.0) for p in ((38.6, 0.17, -14), (38.6, 0.17, 16.5), (38.4, 0.17, 38.2), (38.4, 0, 60))]
    for a, b in zip(ends, ends[1:]):
        for p, q in zip(a, b):
            cable(p, q, 0.9, 0.05, 12)
    for goal in ((24, 9.5, 24), (22.2, 12, 36), (31, 12.4, 21.2)):
        cable(ends[2][1], goal, 1.0, 0.045, 10)
    for spot, along_x, way, tint, van in (
        ((12, 0, 41.6), True, 1, (0.55, 0.42, 0.2), False), ((17.8, 0, 41.5), True, 1, (0.4, 0.16, 0.13), False),
        ((29.5, 0, 44.2), True, 1, (0.5, 0.5, 0.48), True), ((21, 0, 49.6), True, -1, (0.22, 0.27, 0.3), False),
        ((41.6, 0, 20), False, 1, (0.33, 0.34, 0.33), False), ((44.3, 0, 30.5), False, 1, (0.5, 0.36, 0.18), False),
        ((49.4, 0, 12), False, -1, (0.3, 0.15, 0.12), False), ((3.2, 0, 47.6), True, -1, (0.5, 0.48, 0.42), False),
    ):  # fmt: skip
        car(np.array(spot, dtype=float), along_x, way, tint, van)
    for _ in range(26):
        if dice.random() < 0.6:
            spot = (dice.uniform(7.5, 39), 0.17, dice.uniform(38.4, 39.3))
        else:
            spot = (dice.uniform(38.4, 39.3), 0.17, dice.uniform(8, 38))
        person(np.array(spot), dice.choice(UMBRELLAS))
    for x in (30, 31.4, 33):
        person(np.array([x, 0.0, dice.uniform(40.5, 43)]) + X * 8, dice.choice(UMBRELLAS))
    dumpster(np.array([22.9, 0.17, 26.2]), 1.57)
    dumpster(np.array([25.4, 0.17, 22.6]), 0.05)
    for spot in ((8, 38.8), (20.6, 38.9), (38.9, 22.3), (36.5, 22.0), (23.4, 37), (38.9, 12.5)):
        rubbish(np.array([spot[0], 0.17, spot[1]]), dice.randint(4, 8))


# --- light ---------------------------------------------------------------------------------


def bake(samples):
    """Works out the light at every corner with Blender's Cycles. Returns light and openness."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    points, glows, slots, names = [], [], [], {}
    mats = []
    for name, items in quads.items():
        for corners, _, tint, _, _, glow in items:
            color = tuple(round(min(0.8, a * b), 1) for a, b in zip(MATERIALS[name][1], tint))
            key = (color, None if glow is None else tuple(round(g, 2) for g in glow))
            if key not in names:
                names[key] = len(mats)
                mats.append(surface(MATERIALS[name][1] if glow is None else (0, 0, 0), key[1]))
            slots.append(names[key])
            points.append(corners)
            glows.append(glow)
    corners = np.concatenate(points)
    turned = np.stack([corners[:, 0], -corners[:, 2], corners[:, 1]], 1)
    count = len(points)

    def add(name, spots):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(spots, [], np.arange(count * 4).reshape(count, 4).tolist())
        for mat in mats:
            mesh.materials.append(mat)
        mesh.polygons.foreach_set("material_index", slots)
        obj = bpy.data.objects.new(name, mesh)
        scene.collection.objects.link(obj)
        return obj

    add("Block", turned)
    # Light is read from a copy pulled in from the edges and just off the surface. Corners that
    # touch another object would otherwise come out black.
    sides = turned.reshape(count, 4, 3)
    normal = np.cross(sides[:, 1] - sides[:, 0], sides[:, 2] - sides[:, 0])
    other = np.cross(sides[:, 2] - sides[:, 0], sides[:, 3] - sides[:, 0])
    normal = np.where(np.linalg.norm(normal, axis=1, keepdims=True) > 1e-9, normal, other)
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)
    middle = sides.mean(1, keepdims=True)
    inward = middle - sides
    far = np.maximum(np.linalg.norm(inward, axis=2, keepdims=True), 1e-6)
    sides = sides + inward * np.minimum(0.35, 0.18 / far) + normal[:, None] * 0.02
    obj = add("Reader", sides.reshape(-1, 3))
    for ray in ("camera", "diffuse", "glossy", "transmission", "volume_scatter", "shadow"):
        setattr(obj, f"visible_{ray}", False)
    mesh = obj.data
    layer = mesh.color_attributes.new("Light", "FLOAT_COLOR", "CORNER")
    mesh.color_attributes.active_color = layer
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    world = bpy.data.worlds.new("Sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.46, 0.5, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    world.light_settings.distance = 2.2
    scene.world = world
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.max_bounces = 3
    scene.cycles.sample_clamp_indirect = 6
    scene.render.bake.target = "VERTEX_COLORS"
    scene.render.bake.use_pass_color = False

    def read():
        values = np.empty(count * 16, dtype=np.float32)
        layer.data.foreach_get("color", values)
        return values.reshape(-1, 4)[:, :3].copy()

    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"})
    light = read()
    bpy.ops.object.bake(type="AO")
    return light, read()[:, 0]


def surface(color, glow):
    mat = bpy.data.materials.new("Surface")
    mat.use_nodes = True
    shader = mat.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = 1
    if glow:
        shader.inputs["Emission Color"].default_value = (*glow, 1)
        shader.inputs["Emission Strength"].default_value = 1
    return mat


def write(light, open_share, name="block"):
    """One group per material: name, corner count, then 20 numbers for each corner."""
    with open(FOLDER / f"{name}.bin", "wb") as file:
        file.write(struct.pack("<I", sum(1 for items in quads.values() if items)))
        start = total = 0
        for kind, items in quads.items():
            if not items:
                continue
            rows = []
            for corners, uv, tint, alpha, more, _ in items:
                normal = np.cross(corners[1] - corners[0], corners[2] - corners[0])
                if np.linalg.norm(normal) < 1e-9:
                    normal = np.cross(corners[2] - corners[0], corners[3] - corners[0])
                normal = normal / max(np.linalg.norm(normal), 1e-9)
                same = np.concatenate([normal, tint, [alpha], more])
                rows.append(np.hstack([corners, uv, np.tile(same, (4, 1))]))
            size = len(items) * 4
            part = slice(start, start + size)
            data = np.hstack([np.concatenate(rows), light[part], open_share[part, None]])
            assert data.shape[1] == 20
            file.write(struct.pack("<16sI", kind.encode(), size))
            file.write(data.astype("<f4").tobytes())
            start += size
            total += len(items) * 2
            print(f"{kind}: {len(items) * 2} triangles")
    print(f"{total} triangles in all")


if __name__ == "__main__":
    build()
    print(sum(len(q) for q in quads.values()) * 2, "triangles to light")
    write(*bake(int(sys.argv[1]) if len(sys.argv) > 1 else 96))
