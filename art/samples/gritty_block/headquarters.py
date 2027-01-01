"""The headquarters of the six corps you can play. companies.py builds them."""

import math

import block as b
import high as u
import lot
import numpy as np
import parts as p
from block import UP, X, Z, box, dice, lathe, look, pane, quad, rod, sheet, tower
from lot import block_of, edges, faces, glow_of, halo, letters, line, ring, v

AQUA, AMBER, SUN = (0.05, 0.85, 0.8), (1.0, 0.42, 0.05), (1.0, 0.6, 0.18)
MINT, GOLD, COPPER = (0.55, 1.0, 0.75), (1.0, 0.72, 0.36), (1.0, 0.32, 0.1)
RED, WHITE = (1.0, 0.05, 0.03), (0.85, 0.93, 1.0)


def suite(**changes):
    return look(**(u.SUITE | changes))


def lagoon():
    """A broadcast tower that stands in its own water."""
    white, teal = (1.2, 1.25, 1.25), (0.1, 0.35, 0.4)
    size = 9.6
    for i in range(20):
        for j in range(20):
            x, z = -size + i * size / 10, size - j * size / 10
            s = size / 10
            quad("water", (x, 0.12, z), (x + s, 0.12, z), (x + s, 0.12, z - s), (x, 0.12, z - s), (0.03, 0.4, 0.46), glow=glow_of(AQUA, 0.35))
    for s in (-1, 1):
        box("stone", (0.6, 0.5, 2 * size + 1.2), (s * (size + 0.3), 0.25, 0), cell=1)
        box("stone", (2 * size + 1.2, 0.5, 0.6), (0, 0.25, s * (size + 0.3)), cell=1)
    core = v(-1.4, 0, -1.4)
    for x in (-3.6, 0, 3.6):
        for z in (-3.6, 0, 3.6):
            rod("pale", core + v(x, 0, z), core + v(x, 3, z), 0.7, white, 10)
            ring(core + v(x, 0.2, z), 0.6, AQUA, count=12, power=8)
    base = 3.0
    glass = suite(mat="steel", tint=white, trim="steel", frame=teal, bay=2.0, lit=0.7, lamps=(1, 6, 1, 3))
    for wide, floors in ((10, 2), (8, 2), (6.2, 2)):
        at = core + UP * base
        box("steel", (wide + 1.6, 0.5, wide + 1.6), at + UP * 0.1, white, cell=0.9)
        edges(wide + 1.6, wide + 1.6, at + UP * 0.1, AQUA, 14)
        tower(at + UP * 0.35, (wide, wide), floors, glass, False)
        for x, z in ((-1, 1), (1, 1), (1, -1)):
            rod("steel", at + v(x * wide / 2, 0, z * wide / 2), at + v(x * wide / 2, floors * 3 + 0.6, z * wide / 2), 0.5, white, 10)
        base += floors * 3 + 0.6
    top = core + UP * base
    box("steel", (7.6, 0.5, 7.6), top + UP * 0.1, white, cell=0.9)
    edges(7.6, 7.6, top + UP * 0.1, AQUA, 14)
    # Rings of signal around the mast, wider as they rise.
    lot.mast(top + UP * 0.3, 2.6, 0.5, 11, 6, (1.0, 1.0, 1.0))
    for y, r in ((3.4, 2.4), (6.0, 3.0), (8.6, 3.6)):
        ring(top + UP * y, r, AQUA, count=40, power=16, width=0.2)
        for t in (0.5, 2.6, 4.7):
            rod("steel", top + UP * y, top + v(math.cos(t) * r, y, math.sin(t) * r), 0.09, white)
        halo(top + UP * y, r * 5, 8, AQUA, 0.04)
    rod("steel", top + UP * 11, top + UP * 14, 0.16, white)
    box("light", (0.35, 0.35, 0.35), top + UP * 14, RED, glow=glow_of(RED, 16))
    for spot, r, out in (((3.2, 1.6, 0), 1.2, (1, 0.35, 0.2)), ((0, 1.6, 3.2), 1.2, (0.2, 0.35, 1)), ((2.8, 1.4, 2.8), 0.9, (0.7, 0.3, 0.7))):
        rod("steel", top + v(spot[0], 0.3, spot[2]), top + v(*spot), 0.14)
        lot.dish(top + v(*spot), r, out)
    # The pier, a boat and the way in.
    box("deck", (2.4, 0.24, 9.0), core + v(3.0, 0.75, 7.2), cell=0.8)
    for z in (3.2, 5.6, 8, 10.4):
        for s in (-1.1, 1.1):
            rod("deck", core + v(3.0 + s, -0.1, z + 0.6), core + v(3.0 + s, 1.5, z + 0.6), 0.16)
            box("light", (0.12, 0.12, 0.12), core + v(3.0 + s, 1.6, z + 0.6), AQUA, glow=glow_of(AQUA, 30))
    for z in (4.4, 6.6, 8.6):
        b.person(core + v(3.0 + dice.uniform(-0.5, 0.5), 0.87, z), dice.choice(b.UMBRELLAS))
    boat = v(-5.2, 0.12, 6.6)
    for x0, x1, w, y in ((-2.2, 1.4, 1.5, 0.35), (1.4, 2.4, 0.9, 0.35)):
        box("steel", (x1 - x0, 0.6, w), boat + v((x0 + x1) / 2, y, 0), white)
    box("steel", (1.6, 0.7, 1.1), boat + v(-0.6, 1.0, 0), teal)
    box("light", (0.1, 0.12, 0.7), boat + v(2.45, 0.5, 0), WHITE, glow=glow_of(WHITE, 24))
    letters("LAGOON", core + v(0, 3.45, 6.0), True, AQUA, 1.7)
    p.wide_ad(core + v(4.35, 13.2, 0), 6.6, 0, False)
    p.tall_ad(core + v(0, 17.0, 3.4), 2.4, 7.0, 0, True)
    halo((0, 1, 4), 24, 12, AQUA, 0.04)


def robot(at, turn=0.0, arms=0.0, tint=(1.3, 1.3, 1.3), lit=True):
    """A friendly replacement. arms is how far it lifts them."""
    at = v(*at)
    side, front = v(math.cos(turn), 0, -math.sin(turn)), v(math.sin(turn), 0, math.cos(turn))
    dark = (0.2, 0.2, 0.22)
    for s in (-1, 1):
        rod("steel", at + side * s * 0.16, at + side * s * 0.16 + UP * 0.85, 0.16, dark, 6)
        shoulder = at + side * s * 0.36 + UP * 1.42
        elbow = shoulder + side * s * 0.12 - UP * 0.4 * (1 - arms) + front * 0.1
        rod("steel", shoulder, elbow, 0.13, dark, 6)
        rod("steel", elbow, elbow + front * 0.35 + UP * (0.45 * arms - 0.1), 0.11, tint, 6)
    lathe("steel", [(0.2, 0.8), (0.24, 1.0), (0.34, 1.45), (0.12, 1.55), (0.1, 1.62)], at, 10, tint, (1, 0.8))
    lathe("steel", [(0.12, 1.6), (0.2, 1.68), (0.2, 1.86), (0.1, 1.96), (0, 1.97)], at, 10, tint)
    if lit:
        a = at + UP * 1.77 + front * 0.2
        line(a - side * 0.12, a + side * 0.12, AMBER, 14, 0.07)


def ninth_bridge():
    """A robot factory with an open glass front, under its offices."""
    grey, orange = (0.55, 0.56, 0.6), (1.2, 0.5, 0.08)
    wide, deep, high = 16.0, 9.5, 7.5
    at = v(-0.8, 0, 1.6)
    left, right, front, back = -wide / 2, wide / 2, deep / 2, -deep / 2
    block_of("smooth", wide + 0.8, 0.4, deep + 0.8, at, (0.8, 0.8, 0.8))
    sheet("smooth", at + v(left, 0.42, front), at + v(right, 0.42, front), at + v(right, 0.42, back), at + v(left, 0.42, back), 0.6, (1.5, 1.5, 1.5))
    sheet("steel", at + v(left, 0.4, back), at + v(right, 0.4, back), at + v(right, high, back), at + v(left, high, back), 0.7, (1.4, 1.4, 1.45))
    sheet("steel", at + v(left, 0.4, front), at + v(left, 0.4, back), at + v(left, high, back), at + v(left, high, front), 0.7, (1.4, 1.4, 1.45))
    # Thin frames stand in for the glass, so the machines stay in view.
    for corner, along, out, long in faces(wide, deep, at):
        count = round(long / 2)
        for i in range(count + 1):
            box("steel", np.abs(along) * 0.12 + np.abs(out) * 0.24 + UP * high, corner + along * long * i / count + UP * high / 2, grey, cell=1.5)
        for y in (0.45, 3.9):
            box("steel", np.abs(along) * long + np.abs(out) * 0.2 + UP * 0.14, corner + along * long / 2 + UP * y, grey, cell=1.5)
    box("steel", (wide + 0.6, 1.3, deep + 0.6), at + UP * (high + 0.65), (0.13, 0.13, 0.14), cell=0.9)
    edges(wide + 0.6, deep + 0.6, at + UP * high, AMBER, 14)
    for z in (-3, 0, 3):
        box("light", (14, 0.1, 0.3), at + v(0, high - 0.2, z), WHITE, glow=glow_of(WHITE, 26))
    # The line: robots stand on two belts, and arms work over them.
    for z in (3.3, 0.2):
        box("steel", (15, 0.7, 1.5), at + v(0, 0.75, z), (0.18, 0.18, 0.2), cell=0.9)
        for s in (-0.8, 0.8):
            box("steel", (15, 0.12, 0.1), at + v(0, 1.1, z + s), orange)
        for i in range(9):
            robot(at + v(-6.8 + i * 1.7, 1.1, z), dice.uniform(-0.1, 0.1), dice.choice([0, 0, 1]), lit=i > 2)
        for i in range(4):
            foot = at + v(-5.6 + i * 3.6, 0.4, z - 1.5)
            joints = [foot, foot + UP * 2.6, foot + v(0.8, 4.1, 0.5), foot + v(1.2, 3.1, 1.3)]
            for a, c, w in zip(joints, joints[1:], (0.42, 0.3, 0.2)):
                rod("steel", a, c, w, orange, 8)
                lot.globe("steel", c, w * 0.75, (0.2, 0.2, 0.2), None, 8)
            box("light", (0.14, 0.14, 0.14), joints[-1], (0.6, 0.8, 1.0), glow=(14, 20, 30))
    halo(at + v(0, 4, 5), 24, 12, AMBER, 0.05)
    # The offices.
    offices = suite(mat="steel", tint=(0.6, 0.6, 0.64), trim="steel", frame=(0.12, 0.12, 0.13), bay=2.2, lit=0.62, lamps=(3, 6, 1, 3))
    block_of("steel", 13, 8.8, 5.5, (-2, 0, -6.2), grey)
    tower(v(-2, 8.8, -5.2), (13, 7.5), 6, offices, False)
    roof = v(-2, 26.8, -5.2)
    u.slab(roof + UP * 0.2, 13.6, 8.1, 0.5, "slate")
    edges(13.6, 8.1, roof, AMBER, 12)
    # The ninth bridge: a span in tube light across the roof.
    z = 3.6
    for x in (-3, 3):
        rod("steel", roof + v(x, 0, z), roof + v(x, 5, z), 0.34, orange, 6)
    line(roof + v(-6.4, 1.3, z), roof + v(6.4, 1.3, z), AMBER, 18, 0.18)
    for begin, end, low in ((-6.4, -3, 1.3), (-3, 3, 1.9), (3, 6.4, 1.3)):
        y0, y1 = (1.3 if begin < -4 else 4.9), (1.3 if end > 4 else 4.9)
        last = None
        for i in range(9):
            t = i / 8
            sag = 3.0 * 4 * t * (1 - t) if y0 == y1 else 1.0 * 4 * t * (1 - t)
            q = roof + v(begin + (end - begin) * t, y0 + (y1 - y0) * t - sag, z)
            if last is not None:
                line(last, q, AMBER, 18, 0.14)
            rod("steel", q, v(q[0], roof[1] + 1.3, q[2]), 0.05)
            last = q
    halo(roof + v(0, 3, 4), 20, 11, AMBER, 0.08)
    letters("NINTH BRIDGE", at + v(0, high + 0.65, deep / 2 + 0.4), True, AMBER, 1.5)
    p.tall_ad(v(4.95, 17.5, -5.2), 3.0, 10, 0, False)
    p.wide_ad(v(-2, 18.4, -1.0), 8, 0, True)
    lot.queue([(-6, 0, 8.2), (6, 0, 8.4)], 9)


def evernoon():
    """A stepped tower that holds up its own sun."""
    sand, gold = (1.2, 1.0, 0.72), (1.4, 0.95, 0.4)
    core = v(-0.8, 0, -0.8)
    for i in range(3):
        block_of("stone", 17 - i * 1.0, 0.25, 17 - i * 1.0, core + UP * 0.25 * i, sand)
    base = 0.75
    rooms = suite(mat="stone", tint=sand, trim="stone", frame=(0.7, 0.45, 0.2), bay=2.1, opening=(0.62, 2.45), lit=0.72, lamps=(4, 0, 0, 6))
    for step, (wide, floors) in enumerate(((13.6, 3), (10.8, 3), (8.0, 3))):
        at = core + UP * base
        tower(at, (wide, wide), floors, rooms, False)
        for corner, along, out, long in faces(wide, wide, at):
            u.fins(corner, along, out, long, floors * 3, round(long / 2.1), 0.7)
        base += floors * 3
        u.slab(core + UP * (base + 0.35), wide + 1.0, wide + 1.0, 0.5, "stone")
        edges(wide + 1.0, wide + 1.0, core + UP * (base + 0.05), SUN, 18)
        if step < 2:
            edge = wide / 2 - 0.1
            u.planter(core + v(-edge + 0.4, base + 0.35, edge - 0.2), core + v(edge - 0.6, base + 0.35, edge - 0.2), 0.4, 4, 2.0)
            u.planter(core + v(edge - 0.2, base + 0.35, edge - 0.9), core + v(edge - 0.2, base + 0.35, -edge + 0.4), 0.4, 4, 2.0)
        base += 0.35
    # Four arms hold the sun, inside a ring.
    top = core + UP * base
    sun = top + UP * 5.6
    lot.globe("light", sun, 3.3, (1.0, 0.86, 0.6), glow_of(SUN, 8), 32)
    ring(sun, 4.3, gold, UP, 40, mat="steel", width=0.34)
    ring(sun, 4.3, gold, (1, 0, 1), 40, mat="steel", width=0.3)
    for i in range(4):
        t = math.pi * (i / 2 + 0.25)
        foot = top + v(math.cos(t) * 4.6, 0, math.sin(t) * 4.6)
        rod("steel", foot, sun + v(math.cos(t) * 4.3, 0, math.sin(t) * 4.3), 0.42, gold, 8)
    halo(sun, 17, 17, SUN, 0.12)
    halo(sun, 40, 40, SUN, 0.045)
    for corner, along, out, long in faces(13.7, 13.7, core + UP * 0.75):
        at = corner + along * long / 2
        pane(at - along * 2 + out * 0.4, along, 4, 3.4, True, u.SOFT, out, 0.7)
        box("steel", np.abs(along) * 5.4 + np.abs(out) * 2.6 + UP * 0.3, at + out * 1.3 + UP * 3.6, gold, cell=0.9)
    letters("EVERNOON", core + v(0, 4.75, 9.5), True, SUN, 1.5)
    p.tall_ad(core + v(5.9, 14.6, 0), 2.6, 7.4, 0, False)
    for x, z in ((-8, 9.4), (-3, 9.4), (9.4, 3), (9.4, -4)):
        u.tree((x, 0, z), 4.4, 1.3, 300)
    # Everyone else buys their daylight here.
    lot.queue([(8.9, 0, 8.9), (3, 0, 9.3)], 6)


def edelmark():
    """A quiet white campus. There are no doors that anyone has found."""
    white = (1.7, 1.75, 1.72)
    shapes = ((v(-3.8, 0, -4.0), 5.4, 15.5, (1.05, 0.95)), (v(3.8, 0, -1.6), 3.9, 9.5, (1, 1.2)), (v(-4.4, 0, 4.6), 3.6, 5.6, (1.15, 0.9)))
    for at, radius, high, squash in shapes:
        profile = [(radius * 0.93, 0), (radius * 0.93, 0.35), (radius, 0.36)]
        profile += [(radius, high * i / 8) for i in range(1, 8)]
        profile += [(radius * math.cos(t), high - 1.6 + 1.6 * math.sin(t)) for t in (0.0, 0.4, 0.8, 1.15, 1.4)] + [(0, high)]
        lathe("smooth", profile, at, 44, white, squash)
        # One seam of light near the ground, and one hairline up the side.
        spots = [at + v(math.cos(t) * radius * squash[0] * 1.004, 0.2, math.sin(t) * radius * squash[1] * 1.004) for t in (2 * math.pi * i / 44 for i in range(45))]
        for a, c in zip(spots, spots[1:]):
            line(a, c, MINT, 16, 0.16)
        t = 0.85
        side = at + v(math.cos(t) * radius * squash[0] * 1.006, 0, math.sin(t) * radius * squash[1] * 1.006)
        line(side + UP * high * 0.3, side + UP * high * 0.8, MINT, 7, 0.06)
        halo(at + v(0, 1, radius), radius * 5, 7, MINT, 0.035)
    # Closed bridges join them.
    rod("smooth", v(-1, 7.4, -3), v(3, 7.4, -2), 2.0, white, 16)
    rod("smooth", v(-4.2, 3.4, 0), v(-4.4, 3.4, 3), 1.8, white, 16)
    # Raked gravel, a still pool and trees that are all the same.
    sheet("pale", (-9.9, 0.03, 9.9), (9.9, 0.03, 9.9), (9.9, 0.03, -9.9), (-9.9, 0.03, -9.9), 0.6, (1.1, 1.12, 1.1))
    u.pool((4.6, 0.02, 6.4), 7.4, 3.8, 0.22)
    for x, z in ((8.6, 2.6), (8.6, -1.6), (8.6, -5.8), (0.2, 3.2), (-9, 0.6)):
        lathe("smooth", [(0.9, 0), (0.9, 0.3), (0, 0.3)], v(x, 0.03, z), 20, white)
        u.tree((x, 0.3, z), 4.4, 1.15, 330, (0.75, 1.0, 0.8))
    for x in (-8, -5, -2, 1):
        box("smooth", (1.6, 0.16, 0.8), (x, 0.1, 9.2), white)
    box("slate", (6.6, 1.6, 0.4), (-5.4, 0.8, 9.0), cell=0.7)
    p.neon("EDELMARK", (-5.4, 0.8, 9.25), True, MINT, 0.95, False, False)
    # Two cameras watch the only visitor.
    b.person(v(1.4, 0, 8.6), (0.7, 0.7, 0.66))
    for x, z in ((-1.4, 9.4), (9.6, 9.4)):
        rod("steel", v(x, 0, z), v(x, 3.6, z), 0.1, white)
        box("steel", (0.3, 0.26, 0.6), (x, 3.7, z), white, 0.7)
        box("light", (0.1, 0.1, 0.1), (x + 0.1, 3.7, z + 0.36), RED, glow=glow_of(RED, 10))


def goodnight():
    """A ranch house with a porch, on top of a bunker."""
    grey, wood, roof = (0.8, 0.78, 0.72), (1.6, 1.25, 0.95), (0.42, 0.3, 0.26)
    low, high = 16.5, 9.0
    slope = 1.6
    for corner, along, out, long in faces(low, low, (-0.6, 0, -0.6)):
        a, c = lot.corner_top(corner, along, long, out, slope, high)
        sheet("smooth", corner, corner + along * long, c, a, 0.8, grey)
        for i in range(3):
            y = 5.0
            at = corner + along * long * (i + 0.6) / 3.4 - out * (slope * y / high - 0.1) + UP * y
            box("steel", np.abs(along) * 2.6 + np.abs(out) * 0.9 + UP * 0.9, at, (0.25, 0.25, 0.24))
            line(at - along * 1.0 + out * 0.47, at + along * 1.0 + out * 0.47, GOLD, 12, 0.2)
            for s in (-0.5, 0.5):
                rod("steel", at + along * s, at + along * s + out * 1.4, 0.14, (0.15, 0.15, 0.15), 8)
        for i in range(9):
            at = corner + along * long * (i + 0.5) / 9 + out * 0.8
            box("smooth", (0.9, 0.9, 0.9), at + UP * 0.4, grey, 0.78)
    # The blast door.
    door = v(-0.8, 0, 7.0)
    box("smooth", (6.2, 4.6, 1.6), door + v(0, 2.3, 0.2), grey, cell=0.8)
    box("steel", (4.6, 3.6, 0.3), door + v(0, 1.8, 1.0), (0.3, 0.3, 0.32), cell=0.7)
    ring(door + v(0, 1.8, 1.25), 0.95, (0.7, 0.7, 0.7), Z, 18, mat="steel", width=0.16)
    for i in range(4):
        t = math.pi * i / 4
        rod("steel", door + v(math.cos(t), 0, 0) * 0.95 + v(0, 1.8 + math.sin(t) * 0.95, 1.25), door - v(math.cos(t), 0, 0) * 0.95 + v(0, 1.8 - math.sin(t) * 0.95, 1.25), 0.1)
    line(door + v(-2.6, 4.1, 1.2), door + v(2.6, 4.1, 1.2), GOLD, 24, 0.14)
    halo(door + v(0, 2.5, 2), 14, 10, GOLD, 0.06)
    # The lawn, with a white fence round it.
    lawn = v(-1.4, high, -1.4)
    size = low - slope
    box("smooth", (size + 0.2, 0.5, size + 0.2), lawn - UP * 0.2, grey, cell=0.9)
    half = size / 2
    sheet("grass", lawn + v(-half, 0.08, half), lawn + v(half, 0.08, half), lawn + v(half, 0.08, -half), lawn + v(-half, 0.08, -half), 0.6, (0.85, 1.15, 0.6))
    for corner, along, out, long in faces(size - 0.5, size - 0.5, lawn):
        for i in range(29):
            box("pale", (0.13, 1.0, 0.13), corner + along * long * i / 28 + UP * 0.55, (1.7, 1.7, 1.65), cell=9)
        for y in (0.4, 0.8):
            box("pale", np.abs(along) * long + np.abs(out) * 0.06 + UP * 0.1, corner + along * long / 2 + UP * y, (1.7, 1.7, 1.65), cell=2)
    # The house.
    house = lawn + v(-1.0, 0.08, -2.2)
    block_of("deck", 10, 3.2, 6, house, wood, 0.7)
    lot.gable(house + UP * 3.2, 10, 6, 2.4, roof, wood)
    for corner, along, out, long in faces(10, 6, house):
        spots = (1.0, 6.9) if along is X else (1.0, 3.4)
        for x in spots:
            pane(corner + along * x + UP * 1.0 + out * 0.03, along, 1.7, 1.4, True, b.WARM, out, 0.2)
            for y in (0.95, 2.45):
                box("pale", np.abs(along) * 1.95 + np.abs(out) * 0.12 + UP * 0.13, corner + along * (x + 0.85) + UP * y, (1.6, 1.6, 1.5))
            for s in (-0.08, 0.85, 1.78):
                box("pale", np.abs(along) * 0.1 + np.abs(out) * 0.12 + UP * 1.5, corner + along * (x + s) + UP * 1.7, (1.6, 1.6, 1.5))
    box("deck", (1.1, 2.2, 0.1), house + v(-0.2, 1.1, 3.05), (0.6, 0.2, 0.15))
    box("deck", (11, 0.3, 2.4), house + v(0, 0.15, 4.2), wood, cell=0.7)
    sheet("corrugated", house + v(-5.6, 2.65, 5.7), house + v(5.6, 2.65, 5.7), house + v(5.6, 3.35, 3.0), house + v(-5.6, 3.35, 3.0), 0.7, roof)
    for x in (-5.2, -2.6, 2.6, 5.2):
        box("pale", (0.2, 2.5, 0.2), house + v(x, 1.5, 5.3), (1.7, 1.7, 1.65))
    for x in (-3.8, 1.2, 3.8):
        box("light", (0.2, 0.26, 0.2), house + v(x, 2.4, 4.4), b.WARM, glow=glow_of(b.WARM, 60))
    halo(house + v(0, 2, 5), 17, 9, b.WARM, 0.09)
    box("brick", (1.1, 3.6, 1.1), house + v(-3, 5.4, -1.2), (0.9, 0.7, 0.6), cell=0.8)
    # A rocking chair, with somebody keeping an eye on things.
    chair = house + v(3.4, 0.3, 4.5)
    box("deck", (0.7, 0.1, 0.7), chair + UP * 0.5, wood)
    box("deck", (0.7, 0.9, 0.08), chair + v(0, 0.95, -0.35), wood)
    b.person(house + v(-3.9, 0.3, 4.6))
    tree = lawn + v(5.0, 0.08, 4.4)
    u.tree(tree, 4.6, 1.6, 520)
    for x, z in ((-6.4, 6.2), (6.4, -6.2)):
        at = lawn + v(x, 0, z)
        b.lathe("steel", [(0.7, 0), (0.7, 0.5), (0.45, 0.9), (0, 1.0)], at, 12, (0.4, 0.42, 0.38))
        for s in (-0.14, 0.14):
            rod("steel", at + v(s, 0.75, 0), at + v(0.9 + s, 1.3, 1.5), 0.12, (0.15, 0.15, 0.15), 8)
    flag = lawn + v(6.3, 0, 1.4)
    rod("steel", flag, flag + UP * 8.4, 0.12, (1.2, 1.2, 1.2))
    b.drape(flag + v(-0.05, 8.2, 0), v(-0.4, -0.1, 2.6), v(0, -1.6, 0), (0.12, 0.16, 0.36), 0.12)
    letters("GOODNIGHT", (-1.4, 7.7, 6.75), True, GOLD, 1.35, backing=True)
    p.wide_ad((6.9, 3.2, -4.2), 5.6, 0, False)
    b.car(v(6.4, 0, 9.2), True, -1, (0.1, 0.1, 0.1), True)
    for x in (-5.4, 3.6):
        b.person(v(x, 0, 8.9))


def tres_sombras():
    """A dark slab with its corner cut away in steps, like an open pit."""
    dark = (1.5, 1.3, 1.2)
    full, back = 15.6, v(-0.6, 0, -0.6)
    half = full / 2
    levels = 9
    for level in range(levels):
        cut = 2.6 + level * 1.18
        y, high = level * 2.9, 2.9
        # Each level is an L: a long bar at the back and a short one down the left.
        z_bar = full - cut
        box("slate", (full, high, z_bar), back + v(0, y + high / 2, -half + z_bar / 2), dark, cell=1.0, faces="xXYzZ")
        box("slate", (full - cut, high, cut), back + v(-cut / 2, y + high / 2, half - cut / 2), dark, cell=1.0, faces="xXYzZ")
        inner = half - cut
        edge = y + high + 0.04
        lip = 1.18
        if level < levels - 1:
            line(back + v(inner - lip, edge, inner), back + v(inner - lip, edge, half), COPPER, 12, 0.13)
            line(back + v(inner, edge, inner - lip), back + v(half, edge, inner - lip), COPPER, 12, 0.13)
        # Narrow windows in the cut faces and down the outside.
        for i in range(int(cut / 1.3)):
            if dice.random() < 0.72:
                s = 0.6 + i * 1.3
                for at, along, out in ((back + v(inner, y + 0.7, half - s), -Z, X), (back + v(inner + s - 0.5, y + 0.7, inner), X, Z)):
                    pane(at + out * 0.03, along, 0.55, 1.5, True, (1.0, 0.62, 0.34), out, 0.7)
        for i in range(int((full - cut) / 1.6)):
            if level and dice.random() < 0.5:
                s = 0.8 + i * 1.6
                pane(back + v(-half + s, y + 0.7, half + 0.03), X, 0.4, 1.6, dice.random() < 0.7, (1.0, 0.62, 0.34), Z, 0.7)
                pane(back + v(half + 0.03, y + 0.7, -half + s), -Z, 0.4, 1.6, dice.random() < 0.7, (1.0, 0.62, 0.34), X, 0.7)
    top = levels * 2.9
    for corner, along, out, long in faces(full, full, back + UP * top):
        reach = long - (2.6 + 8 * 1.18)
        a = corner if along is X else corner + along * (long - reach)
        line(a + out * 0.04, a + along * reach + out * 0.04, COPPER, 9, 0.1)
    # The pit floor, with ore still in it.
    pit = back + v(half - 1.3, 0, half - 1.3)
    halo(pit + UP * 3, 14, 16, COPPER, 0.1)
    halo(pit + v(-3, 14, -3), 24, 24, COPPER, 0.035)
    for _ in range(26):
        size = dice.uniform(0.25, 0.75)
        spot = pit + v(dice.uniform(-1.0, 3.4), size * 0.3, dice.uniform(-1.0, 3.4))
        box("slate", (size, size * 0.8, size * 0.9), spot, (1.6, 1.3, 1.1), dice.random() * 3, dice.random(), cell=9)
        if dice.random() < 0.4:
            box("light", (size * 0.4, 0.05, size * 0.3), spot + UP * size * 0.42, COPPER, dice.random() * 3, glow=glow_of(COPPER, 22))
    # Three shadows on the roof, each longer than the last.
    for i in range(3):
        at = back + v(-half + 1.6 + i * 1.5, top, -half + 2.2)
        block_of("slate", 0.8, 3.2 + i * 1.6, 0.8, at, dark)
        line(at + v(0.42, 0.1, 0.42), at + v(0.42, 3.2 + i * 1.6, 0.42), COPPER, 18, 0.14)
    halo(back + v(-half + 3, top + 3, -half + 3), 13, 13, COPPER, 0.08)
    # A crane reaches over the pit.
    crane = back + v(-half + 1.5, top, 1.6)
    lot.mast(crane, 1.0, 1.0, 5, 4, (1.2, 0.6, 0.2))
    tip = crane + v(12.5, 5.2, 4.6)
    for s in (0.0, 0.6):
        rod("steel", crane + v(-2.4, 5 + s, -0.9), tip + UP * s * 0.3, 0.13, (1.2, 0.6, 0.2))
    b.cable(crane + UP * 7, tip, 0.1, 0.06)
    rod("steel", crane + UP * 5, crane + UP * 7, 0.2, (1.2, 0.6, 0.2))
    rod("metal", tip, tip - UP * 14, 0.06)
    box("steel", (1.3, 1.0, 1.3), tip - UP * 14.4, (1.0, 0.5, 0.2))
    box("light", (0.2, 0.2, 0.2), tip + UP * 0.3, RED, glow=glow_of(RED, 14))
    letters("TRES SOMBRAS", back + v(-2.4, 1.9, half + 0.25), True, COPPER, 1.2)
    p.tall_ad(back + v(half + 0.4, 14.5, -half + 2.2), 2.7, 11, 0, False)
    lot.passers(7)


CLEAN = dict(metal="steel", concrete="pale", roof="pale")
BUILDINGS = {
    "lagoon": (lagoon, CLEAN, "flagstone"),
    "ninth_bridge": (ninth_bridge, lot.WALL_KINDS, "paving"),
    "evernoon": (evernoon, CLEAN, "flagstone"),
    "edelmark": (edelmark, CLEAN, "flagstone"),
    "goodnight": (goodnight, lot.WALL_KINDS, "paving"),
    "tres_sombras": (tres_sombras, CLEAN, "paving"),
}
