"""The small lot that every company building stands on, and pieces those buildings share.

Everything is placed around the middle of the lot with the pavement at height 0. finish() then
moves it to the middle of the scene.
"""

import json
import math

import ads
import block as b
import high as u
import numpy as np
import parts as p
from block import UP, X, Z, box, dice, quad, rod, sheet

MIDDLE = np.array([23.0, 0.17, 23.0])
HALF = 10.5
WALL_KINDS = dict(metal="steel", concrete="smooth", plaster="pale", roof="roof")
halos = []


def v(*spot):
    return np.array(spot, dtype=float)


def glow_of(color, power):
    return tuple(c * power for c in color)


def halo(at, wide, high, color, power=0.06):
    """A soft glow in the smog, drawn by the game."""
    halos.append([*(v(*at) + MIDDLE), wide, high, *(c * power for c in color)])


def faces(wide, deep, at=(0, 0, 0)):
    """The two sides the camera sees: the corner to start from, the way along, the way out, the length."""
    yield v(*at) + (-wide / 2, 0, deep / 2), X, Z, wide
    yield v(*at) + (wide / 2, 0, deep / 2), -Z, X, deep


def pavement(kind="paving"):
    low, high = -45.0, 45.0
    sheet("asphalt", (low, -0.17, high), (high, -0.17, high), (high, -0.17, low), (low, -0.17, low), 1.5)
    sheet(kind, (-HALF, 0, HALF), (HALF, 0, HALF), (HALF, 0, -HALF), (-HALF, 0, -HALF), 0.7)
    for s in (-1, 1):
        box("concrete", (0.25, 0.36, 2 * HALF + 0.3), (s * HALF, -0.17, 0), (0.8, 0.78, 0.74), cell=1)
        box("concrete", (2 * HALF + 0.3, 0.36, 0.25), (0, -0.17, s * HALF), (0.8, 0.78, 0.74), cell=1)


def block_of(mat, wide, high, deep, at, tint=b.WHITE, cell=1.0):
    """A plain solid standing on at."""
    box(mat, (wide, high, deep), v(*at) + UP * high / 2, tint, cell=cell, faces="xXYzZ")


def line(a, c, color, power=12, width=0.09):
    """A bar of light between two points."""
    pale = tuple(0.65 * k + 0.35 for k in color)
    rod("light", v(*a), v(*c), width, pale, 4, glow=glow_of(color, power))


def edges(wide, deep, at, color, power=12):
    """Lines of light along the two edges the camera sees."""
    for corner, along, out, long in faces(wide, deep, at):
        line(corner + out * 0.05, corner + along * long + out * 0.05, color, power)


def ring(at, radius, color, axis=UP, count=36, power=10, width=0.12, share=1.0, mat="light"):
    axis = v(*axis) / np.linalg.norm(axis)
    side = np.cross(axis, X if abs(axis[0]) < 0.8 else Z)
    side /= np.linalg.norm(side)
    other = np.cross(axis, side)
    spots = [
        v(*at) + (side * math.cos(t) + other * math.sin(t)) * radius
        for t in (2 * math.pi * share * i / count for i in range(count + 1))
    ]
    for a, c in zip(spots, spots[1:]):
        if mat == "light":
            line(a, c, color, power, width)
        else:
            rod(mat, a, c, width, color, 6)


def globe(mat, at, radius, tint, glow=None, count=20, low=-1.0):
    """A ball. low cuts off its bottom, from -1 for a whole ball to 0 for a dome."""
    first = low * math.pi / 2
    rows = count // 2

    def spot(i, j):
        up, turn = first + (math.pi / 2 - first) * j / rows, 2 * math.pi * i / count
        return v(*at) + radius * v(math.cos(up) * math.cos(turn), math.sin(up), math.cos(up) * math.sin(turn))

    for i in range(count):
        for j in range(rows):
            quad(mat, spot(i + 1, j), spot(i, j), spot(i, j + 1), spot(i + 1, j + 1), tint, glow=glow)


def letters(words, at, side, color, tall, upright=False, backing=False, width=0.13):
    p.neon(words, at, side, color, tall, upright, backing, width=width)
    halo(at, max(7, len(words) * tall * (0.9 if not upright else 0.6)), tall * 6 if not upright else len(words) * tall * 1.8, color)


def corner_top(corner, along, long, out, slope, high, far=0.0):
    """The top edge of a sloping wall that meets another one at the corner facing the camera.

    far is how much the wall also leans in at its other end.
    """
    top = corner - out * slope + UP * high
    if along is X:
        return top + along * far, top + along * (long - slope)
    return top + along * slope, top + along * (long - far)


def queue(spots, count, umbrellas=None):
    """People standing in line along a path."""
    path = [v(*s) for s in spots]
    lengths = [np.linalg.norm(c - a) for a, c in zip(path, path[1:])]
    for i in range(count):
        far = sum(lengths) * i / max(1, count - 1)
        for (a, c), long in zip(zip(path, path[1:]), lengths):
            if far <= long + 1e-6:
                shift = v(dice.uniform(-0.12, 0.12), 0, dice.uniform(-0.12, 0.12))
                b.person(a + (c - a) * far / long + shift, dice.choice(umbrellas or b.UMBRELLAS))
                break
            far -= long


def passers(count):
    for _ in range(count):
        near, far = dice.uniform(9.2, 10.1), dice.uniform(-9, 9)
        b.person(v(far, 0, near) if dice.random() < 0.5 else v(near, 0, far), dice.choice(b.UMBRELLAS))


def ropes(spots):
    """Brass posts with a rope between them."""
    path = [v(*s) for s in spots]
    for a in path:
        rod("steel", a, a + UP * 0.95, 0.07, u.BRONZE, 6)
    for a, c in zip(path, path[1:]):
        b.cable(a + UP * 0.9, c + UP * 0.9, 0.15, 0.05, 4, (0.3, 0.03, 0.05))


def mast(at, wide, top, high, parts=8, tint=(0.75, 0.75, 0.75)):
    """A steel lattice that narrows as it rises."""
    at = v(*at)

    def corner(level, i):
        half = (wide + (top - wide) * level / parts) / 2
        x, z = ((-1, 1), (1, 1), (1, -1), (-1, -1))[i % 4]
        return at + (x * half, high * level / parts, z * half)

    for level in range(parts):
        for i in range(4):
            rod("metal", corner(level, i), corner(level + 1, i), 0.16, tint)
            rod("metal", corner(level + 1, i), corner(level + 1, i + 1), 0.09, tint)
            rod("metal", corner(level, i), corner(level + 1, i + 1), 0.07, tint)
            rod("metal", corner(level, i + 1), corner(level + 1, i), 0.07, tint)


def dish(at, radius, out, tint=(0.95, 0.95, 0.92)):
    """A round antenna that faces out."""
    at, out = v(*at), v(*out) / np.linalg.norm(out)
    side = np.cross(out, UP)
    side /= np.linalg.norm(side)
    up = np.cross(side, out)
    rows = [(0.0, 0.0), (0.55, 0.1), (1.0, 0.34)]

    def spot(row, i):
        far, deep = rows[row]
        t = 2 * math.pi * i / 14
        return at + radius * ((side * math.cos(t) + up * math.sin(t)) * far + out * deep)

    for i in range(14):
        for row in range(2):
            points = [spot(row, i), spot(row + 1, i), spot(row + 1, i + 1), spot(row, i + 1)]
            quad("steel", *points, tint)
            quad("steel", *[q - out * 0.03 for q in points[::-1]], tint)
    rod("steel", at, at + out * radius * 0.7, 0.05, tint)


def curved_screen(at, radius, high, start, end, which, count=10):
    """A wide ad bent around a drum. Angles go from the X side towards the Z side."""
    glow = glow_of(b.SIGN_LIGHT[("wide", which)], 7)
    long = abs(end - start) * radius

    def spot(i, y):
        t = start + (end - start) * i / count
        return v(*at) + (radius * math.cos(t), y, radius * math.sin(t))

    for i in range(count):
        s, t = i / count, (i + 1) / count
        quad(
            "sign", spot(i, 0), spot(i + 1, 0), spot(i + 1, high), spot(i, high),
            uv=[(s, 1), (t, 1), (t, 0), (s, 0)], more=(0, which, 0, long / high), glow=glow,
        )  # fmt: skip


def gable(at, wide, deep, high, tint, wall_tint, over=0.6):
    """A pitched roof with its ridge along X, and the triangles under its ends."""
    at = v(*at)
    w, d = wide / 2 + over, deep / 2 + over
    drop = over * high / (deep / 2)
    left, right = at + (-w, high, 0), at + (w, high, 0)
    sheet("corrugated", at + (-w, -drop, d), at + (w, -drop, d), right, left, 0.8, tint)
    sheet("corrugated", at + (w, -drop, -d), at + (-w, -drop, -d), left, right, 0.8, tint)
    for s in (-1, 1):
        a, c = at + (s * wide / 2, 0, s * deep / 2), at + (s * wide / 2, 0, -s * deep / 2)
        top = at + (s * wide / 2, high, 0)
        quad("deck", a, c, top, top, wall_tint)
        for side in (-1, 1):
            rod("deck", at + (s * w, -drop, side * d), at + (s * w, high, 0), 0.2, wall_tint)


def drone(at, turn=0.0, tint=(0.25, 0.27, 0.3), light=(0.1, 0.35, 1.0)):
    at = v(*at)
    box("steel", (0.7, 0.24, 0.9), at, tint, turn)
    for i in range(4):
        t = turn + math.pi * (i / 2 + 0.25)
        hub = at + v(math.cos(t), 0.08, math.sin(t)) * (0.85, 1, 0.85)
        rod("steel", at, hub, 0.09, tint)
        b.lathe("steel", [(0.36, 0), (0.4, 0.05), (0.36, 0.1), (0, 0.06)], hub, 10, tint)
    box("light", (0.16, 0.08, 0.16), at + UP * 0.17, light, glow=glow_of(light, 12))


def drones_pad(at, light):
    b.lathe("slate", [(1.3, 0), (1.3, 0.16), (0, 0.16)], v(*at), 18, (1.6, 1.6, 1.6))
    ring(v(*at) + UP * 0.2, 1.1, light, count=18, width=0.07, power=8)


def start(name, swaps, ground="paving"):
    b.swaps.clear()
    b.swaps.update(swaps)
    b.SIGN_LIGHT = ads.light(name)
    dice.seed(sum(ord(letter) for letter in name))
    pavement(ground)


def finish(name, samples):
    for items in b.quads.values():
        for i, (points, uv, tint, *rest) in enumerate(items):
            # Colors are saved from 0 to 1, so scale bright ones down instead of clipping their hue.
            tint = tuple(k / max(1.0, *tint) for k in tint)
            items[i] = (points + MIDDLE, uv, tint, *rest)
    (b.FOLDER / f"{name}.json").write_text(json.dumps(halos))
    b.write(*b.bake(samples), name)
