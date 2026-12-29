"""Draws the interface icons in assets/icons/.

PICTURES are small color pictures with a dark edge, so they stand out on the map and on any
button. SIGNS are plain white outlines for controls such as "close", which the game tints.

Orange and red are kept for anger, so no other picture uses them as its main color.

Run: python3 art/icons/icons.py
"""

from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[2] / "assets/icons"
EDGE = "#080a0e"
EDGE_WIDTH = 4.4

WHITE, PALE, GREY, STEEL, SLATE, DARK = (
    "#ffffff", "#dfe7ec", "#aab7c0", "#74838f", "#46525d", "#232b33",
)
MINT, GREEN, FOREST = "#a5f3c0", "#4cc47c", "#23804c"
AQUA, TEAL, SEA = "#9ff5ea", "#2fd0c0", "#16877f"
SKY, BLUE, NAVY = "#a9d8ff", "#4c9bea", "#2660a8"
LILAC, VIOLET, PLUM = "#dcc4ff", "#a87bf0", "#6b45b0"
LEMON, GOLD, BRASS = "#fff6b0", "#ffe04d", "#c9a227"
SAND, TAN, BROWN = "#e8c9a0", "#bd8f62", "#7c5637"
YOLK, FLAME, EMBER = "#ffe27a", "#ff9d2e", "#e2571e"
PINK, RED, BLOOD = "#ffb0a0", "#ff4a3a", "#b81f22"


def p(d: str, fill: str) -> tuple:
    """A filled path."""
    return (d, fill, 0)


def s(d: str, color: str, width: float = 3) -> tuple:
    """A line."""
    return (d, color, width)


def r(x: float, y: float, w: float, h: float, fill: str) -> tuple:
    return p(f"M{x} {y}h{w}v{h}h{-w}z", fill)


def c(x: float, y: float, radius: float, fill: str) -> tuple:
    return o(x, y, radius, radius, fill)


def o(x: float, y: float, rx: float, ry: float, fill: str) -> tuple:
    return p(f"M{x - rx} {y}a{rx} {ry} 0 1 0 {2 * rx} 0a{rx} {ry} 0 1 0 {-2 * rx} 0z", fill)


def dollar(x: float, y: float, k: float, color: str, width: float) -> list:
    """A dollar sign, 2k wide."""
    return [
        s(
            f"M{x + k} {y - k * 0.8}c{-k * 0.3} {-k * 0.9} {-k * 2} {-k * 0.9} {-k * 2} {-k * 0.05}"
            f"c0 {k * 1.1} {k * 2} {k * 0.6} {k * 2} {k * 1.75}"
            f"c0 {k * 0.9} {-k * 1.7} {k * 0.9} {-k * 2} 0M{x} {y - k * 2}v{k * 4}",
            color,
            width,
        )
    ]


def windows(xs: list, ys: list, w: float, h: float, fill: str) -> list:
    return [r(x, y, w, h, fill) for y in ys for x in xs]


def person(x: float, y: float, k: float, skin: str, coat: str) -> list:
    """Head and shoulders. "y" is the bottom, "k" the half width."""
    return [
        p(f"M{x - k} {y}v{-k * 0.55}a{k} {k * 0.95} 0 0 1 {2 * k} 0v{k * 0.55}z", coat),
        c(x, y - k * 2.05, k * 0.72, skin),
    ]


def tile(top: str, left: str, right: str) -> list:
    """A piece of ground seen like the map."""
    return [
        p("M3 31 24 20 45 31 24 42z", top),
        p("M3 31 24 42v4L3 35z", left),
        p("M45 31 24 42v4l21-11z", right),
    ]


FLAME_BODY = "M25 2c2 8 14 13 14 27a15 16 0 0 1-30 0c0-6 3-10 6-13 1 3 2 5 5 6 1-7 0-13 5-20z"
SHIELD = "M24 3l18 6v13c0 12-8 19-18 23C14 41 6 34 6 22V9z"

PICTURES = {
    # What a corp has.
    "cash": [
        p("M8 11l34-5v20l-34 5z", FOREST),
        r(3, 16, 38, 23, GREEN),
        p("M6.5 19.500h31v16h-31z", MINT),
        c(22, 27.5, 7.5, FOREST),
        *dollar(22, 27.5, 2.4, WHITE, 2),
    ],
    "coin": [
        *[
            part
            for y in (38, 31, 24)
            for part in (p(f"M4 {y - 4}v4a13 5 0 0 0 26 0v-4z", BRASS), o(17, y - 4, 13, 5, GOLD))
        ],
        c(31, 17, 14, BRASS),
        c(31, 17, 11, GOLD),
        *dollar(31, 17, 3.6, DARK, 2.8),
    ],
    "science": [
        p("M18 6h12v13l12 21a3.5 3.5 0 0 1-3 5H9a3.5 3.5 0 0 1-3-5l12-21z", PALE),
        p("M15 28h18l7 12.500a1.5 1.5 0 0 1-1.5 2.500h-29A1.5 1.5 0 0 1 8 40.500z", TEAL),
        p("M27 28h6l7 12.500a1.5 1.5 0 0 1-1.5 2.500H32z", SEA),
        r(15, 3, 18, 5, STEEL),
        c(19, 36, 2.7, AQUA),
        c(26, 32.5, 1.9, AQUA),
        c(24, 22, 2, TEAL),
    ],
    "materials": [
        # Bricks, with their far sides in the shade.
        *[
            part
            for x, y in ((1.5, 31), (23, 31), (12.2, 14.5))
            for part in (
                p(f"M{x} {y}l5-6h18v10l-4 6H{x}z", BROWN),
                p(f"M{x} {y}l5-6h18l-4 6z", SAND),
                r(x, y, 19, 11, TAN),
            )
        ],
    ],
    "influence": [
        s("M14 30l4 12", PLUM, 6),
        p("M5 17h10v15H5a3 3 0 0 1-3-3v-9a3 3 0 0 1 3-3z", PLUM),
        p("M14 17 34 6v37L14 32z", VIOLET),
        p("M14 17 34 6v9L14 22z", LILAC),
        o(34, 24.5, 4, 18.5, PLUM),
        o(34, 24.5, 1.7, 7, LILAC),
        s("M42 16.500c2.5 5 2.5 11 0 16", WHITE, 3),
    ],
    "bolt": [
        p("M29 2 8 27h13l-4 19 23-27H26z", GOLD),
        p("M29 2 8 27h6L27 10z", LEMON),
        p("M40 19 17 46l3-14 9-11z", BRASS),
    ],
    "people": [
        *person(11, 38, 8, SAND, STEEL),
        *person(37, 38, 8, TAN, STEEL),
        *person(24, 44, 11, SAND, PALE),
        p("M24 32l3.5 4-3.5 8-3.5-8z", BLUE),
    ],
    # Goals and time.
    "target": [
        c(21, 27, 18, PALE),
        c(21, 27, 13.5, NAVY),
        c(21, 27, 9, PALE),
        c(21, 27, 4.5, NAVY),
        s("M21 27 38 10", GREEN, 3.4),
        p("M35 13V6l6-5v6h6l-5 6z", MINT),
    ],
    "calendar": [
        p("M6 8h36v34a3 3 0 0 1-3 3H9a3 3 0 0 1-3-3z", PALE),
        r(6, 8, 36, 11, BLUE),
        s("M15 4v8M33 4v8", GREY, 4),
        *windows([11.5, 21, 30.5], [23, 33.5], 6.5, 6.5, GREY),
        r(30.5, 33.5, 6.5, 6.5, NAVY),
    ],
    "value": [
        r(4, 29, 9, 15, BLUE),
        r(16, 22, 9, 22, BLUE),
        r(28, 26, 9, 18, BLUE),
        s("M4 20l12-9 9 6L40 6", GREEN, 4),
        p("M33 2h13v13z", GREEN),
    ],
    # Anger.
    "anger": [
        p(FLAME_BODY, EMBER),
        p("M25 9c2 7 11 12 11 21a12 12 0 0 1-24 0c0-3 1-6 3-8 1 3 3 4 6 4 2-6 1-11 4-17z", FLAME),
        p("M25 24c1 4 6 6 6 12a7 7 0 0 1-14 0c0-3 1-4 2-6 1 1 2 2 3 2 1-3 1-5 3-8z", YOLK),
    ],
    "rage": [
        p("M13 5c0 8 6 9 4 17M37 9c0 6-5 8-3 14", BLOOD),
        p(
            "M25 1c1 6 5 8 7 12 2-2 3-5 2-8 6 5 11 14 11 24a20 17.5 0 0 1-42 0"
            "C3 20 7 14 10 7c2 4 2 8 5 10 2-6 5-11 10-16z",
            BLOOD,
        ),
        p(
            "M25 9c1 5 5 8 7 12 2-1 3-3 3-5 4 4 6 9 6 14a16 14 0 0 1-33 0c0-6 2-9 4-13 1 4 3 6 5 7"
            " 2-6 4-10 8-15z",
            RED,
        ),
        p("M24 23c1 4 8 7 8 13a8 7.5 0 0 1-16 0c0-3 1-5 2-7 1 2 2 2 3 2 1-3 1-5 3-8z", YOLK),
    ],
    "protest": [
        s("M24 26v20", TAN, 4.5),
        p("M4 4h40v25H4z", PALE),
        p("M4 25h40v4H4z", GREY),
        s("M24 9.500v8", BLOOD, 5),
        c(24, 23, 2.7, BLOOD),
    ],
    "strike": [
        p("M15 3h18l12 12v18L33 45H15L3 33V15z", BLOOD),
        p("M16 6h16l10 10v16L32 42H16L6 32V16z", RED),
        s("M17.5 25V15.500M22 23V12M26.5 23V12M31 25v-9.5", WHITE, 3.6),
        p("M15.7 23h17.100v5c0 6-3 9-8.5 9-4 0-6-2-8-5l-5-7c1.5-2 3-1.5 4.4 0z", WHITE),
    ],
    "revolt": [
        # A boot that kicks.
        p("M9 3h16v19l16 8c3 1.5 4 4 4 7H9z", BROWN),
        p("M9 3h16v5H9z", TAN),
        p("M7 36h38v6H27l-3-2h-3v4H7z", SLATE),
        s("M20 14h5M20 20h6M25 25.500l4-3", SAND, 2.4),
        s("M2 14h3M1 22h4M2 30h3", WHITE, 2.8),
    ],
    # Industries, as the building or thing you see on the map.
    "power": [
        p("M5 45c5-10 5-17 3-25h20c-2 8-2 15 3 25z", PALE),
        p("M20 20h8c-2 8-2 15 3 25h-9c-1-9-2-17-2-25z", GREY),
        o(18, 20, 10, 3, SLATE),
        c(14, 11, 5, WHITE),
        c(21, 8, 6, WHITE),
        p("M39 14 27 31h7l-3 14 14-19h-8z", GOLD),
    ],
    "factory": [
        p("M33 13h8l2 32H31z", STEEL),
        r(33, 13, 8, 5, PALE),
        c(36, 7, 4, GREY),
        c(42, 4.5, 3, GREY),
        p("M3 45V22l10 7v-7l10 7v-7l11 7v16z", TAN),
        p("M3 22l10 7v-7l10 7v-7l11 7v4H3z", SAND),
        *windows([7, 16, 25], [36], 5.5, 5, LEMON),
    ],
    "clinic": [
        r(4, 12, 40, 33, PALE),
        r(4, 39, 40, 6, GREY),
        r(11, 4, 26, 8, STEEL),
        p("M19.5 15h9v7h7v9h-7v7h-9v-7h-7v-9h7z", TEAL),
    ],
    "housing": [
        r(4, 16, 17, 29, STEEL),
        r(19, 4, 25, 41, PALE),
        r(38, 4, 6, 41, GREY),
        *windows([22.5, 30.5], [9, 17, 25], 5, 5, NAVY),
        r(30.5, 17, 5, 5, GOLD),
        *windows([8], [21, 29, 37], 6.5, 4.5, GOLD),
        r(26, 35, 7, 10, DARK),
    ],
    "media": [
        s("M16 3l8 9 8-9", GREY, 3),
        p("M6 11h36a3 3 0 0 1 3 3v24a3 3 0 0 1-3 3H6a3 3 0 0 1-3-3V14a3 3 0 0 1 3-3z", PLUM),
        r(7, 15, 34, 22, LILAC),
        p("M7 37 41 15v22z", VIOLET),
        p("M19 18.500v15L32 26z", WHITE),
        s("M13 44h22", GREY, 3.4),
    ],
    "security": [
        p(SHIELD, NAVY),
        p("M24 7l14 4.700V22c0 9-6 15-14 18.500C16 37 10 31 10 22V11.700z", SKY),
        p("M24 7l14 4.700V22c0 9-6 15-14 18.500z", BLUE),
        c(24, 20, 4.6, DARK),
        p("M22 22h4l2 10h-8z", DARK),
    ],
    "lot": [
        *tile(TAN, BROWN, "#5d3f28"),
        o(27, 32, 9, 3.6, BROWN),
        s("M27 30 38 9", SAND, 3.6),
        s("M33.5 7.500l8 4", GREY, 4),
        p("M21 26l8 4-3 7c-2 2-6 2-9-1 0-4 2-8 4-10z", PALE),
    ],
    # Districts.
    "land": [
        *tile(GREEN, FOREST, "#195c37"),
        p("M12 13l8-3 8 3v20l-8 4-8-4z", PALE),
        p("M20 16l8-3v20l-8 4z", STEEL),
        s("M34 31V8", WHITE, 2.6),
        p("M34 6l11 4.500L34 15z", VIOLET),
    ],
    "level": [
        r(3, 31, 12, 14, STEEL),
        r(17, 19, 13, 26, GREY),
        r(32, 5, 13, 40, PALE),
        *windows([35, 39.5], [10, 18, 26, 34], 3, 4.5, NAVY),
        *windows([20, 24.5], [24, 32], 3, 4.5, DARK),
        r(7, 36, 4, 4.5, DARK),
    ],
    "up": [
        r(3, 14, 23, 31, PALE),
        r(20, 14, 6, 31, STEEL),
        *windows([7, 14], [19, 27, 35], 4.5, 5, NAVY),
        p("M34 4 47 20h-7v25H28V20h-7z", GREEN),
        p("M34 4 21 20h7l6-8z", MINT),
    ],
    "tag": [
        p("M23 4h19a3 3 0 0 1 3 3v19L25 46 3 24z", GREEN),
        p("M23 4h19a3 3 0 0 1 3 3L9 30l-6-6z", MINT),
        c(37.5, 11.5, 3.4, DARK),
        *dollar(23, 26, 4, DARK, 3),
    ],
    "gavel": [
        r(4, 39, 26, 6, BROWN),
        r(7, 35, 20, 4, TAN),
        s("M25 21l18 17", TAN, 5.5),
        p("M10 18 25 3l12 12-15 15z", BROWN),
        p("M10 18 25 3l5 5-15 15z", TAN),
        s("M7.5 17 22 31.500M22.5 2 38 17", BRASS, 4.4),
    ],
    "wallet": [
        p("M9 13 34 4l4 11-25 7z", GREEN),
        p("M15 14 32 8l2 6-14 5z", MINT),
        p("M4 14h36a4 4 0 0 1 4 4v23a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4z", BROWN),
        r(4, 14, 40, 5, TAN),
        r(30, 25, 16, 11, SAND),
        c(36, 30.5, 2.6, DARK),
    ],
    "talk": [
        p("M7 5h34a4 4 0 0 1 4 4v22a4 4 0 0 1-4 4H23L11 45V35H7a4 4 0 0 1-4-4V9a4 4 0 0 1 4-4z", PALE),
        s("M12 15h24M12 24h15", SLATE, 4),
    ],
    "pin": [
        o(24, 42, 11, 4, SLATE),
        p("M24 43C14 31 9 25 9 18a15 15 0 0 1 30 0c0 7-5 13-15 25z", BLUE),
        p("M24 43V3a15 15 0 0 1 15 15c0 7-5 13-15 25z", NAVY),
        c(24, 18, 6, WHITE),
    ],
    # What a corp does.
    "flowers": [
        s("M24 28 17 14M24 28V10M24 28 32 14", GREEN, 3),
        p("M12 24h24L27 41v5h-6v-5z", PALE),
        p("M24 24h12L27 41v5h-3z", GREY),
        r(18, 35, 12, 4.5, VIOLET),
        *[
            part
            for x, y in ((12, 16), (36, 16), (24, 10))
            for part in (
                *[
                    c(x + dx, y + dy, 4.3, "#ff9ccf")
                    for dx, dy in ((-4, -2), (4, -2), (-2.6, 3.4), (2.6, 3.4), (0, -5))
                ],
                c(x, y, 3, GOLD),
            )
        ],
    ],
    "molotov": [
        p("M15 21h11l4 8v14a3 3 0 0 1-3 3H14a3 3 0 0 1-3-3V29z", FOREST),
        p("M11 32h19v11a3 3 0 0 1-3 3H14a3 3 0 0 1-3-3z", GREEN),
        r(16.5, 14, 8, 9, FOREST),
        s("M20 15c1-4 5-5 9-4", PALE, 4.5),
        p("M34 1c1 5 9 7 9 14a8 7.5 0 0 1-16 0c0-3 1-5 3-7 0 2 1 3 2 3 1-3 0-6 2-10z", EMBER),
        p("M35 9c0 3 4 4 4 7a4 3.7 0 0 1-8 0c0-2 1-2 2-4 1 0 1-1 2-3z", YOLK),
    ],
    "dice": [
        p("M24 2 44 12v23L24 46 4 35V12z", PALE),
        p("M4 12l20 11v23L4 35z", GREY),
        p("M44 12 24 23v23l20-11z", STEEL),
        o(24, 12, 4, 2.4, DARK),
        o(10.5, 22, 2.3, 3, DARK),
        o(17.5, 36, 2.3, 3, DARK),
        o(30, 28, 2.2, 3, DARK),
        o(34, 33.5, 2.2, 3, DARK),
        o(38.5, 20, 2.2, 3, DARK),
        o(30, 38.5, 2.2, 3, DARK),
        o(38.5, 31, 2.2, 3, DARK),
    ],
    "siren": [
        p("M10 34V24a14 14 0 0 1 28 0v10z", BLUE),
        p("M15 34V24a9 9 0 0 1 9-9v19z", SKY),
        r(5, 34, 38, 10, SLATE),
        r(5, 34, 38, 3.5, GREY),
        s("M24 2v4M6 9l3 3M42 9l-3 3", WHITE, 3.4),
    ],
    "thief": [
        # A ski mask.
        p("M24 2C12 2 7 11 7 22v14c0 6 7 10 17 10s17-4 17-10V22C41 11 36 2 24 2z", STEEL),
        p("M24 2c12 0 17 9 17 20v14c0 6-7 10-17 10 7-6 9-32 0-44z", SLATE),
        p("M10 21c4-3 9-3 14 0 5-3 10-3 14 0 0 6-3 9-7 9-3 0-5-1-7-3-2 2-4 3-7 3-4 0-7-3-7-9z", SAND),
        c(17, 24, 2.7, DARK),
        c(31, 24, 2.7, DARK),
        o(24, 38, 5, 2.2, TAN),
    ],
    "truce": [
        s("M9 3v42", TAN, 4.5),
        p("M11 5c8-4 13 4 21 2 4-1 8-2 13-1l-5 11 5 11c-8-2-12 3-19 1-6-1-9-2-15 0z", WHITE),
        p("M32 7c4-1 8-2 13-1l-5 11 5 11c-5-1-9 0-13 1z", GREY),
    ],
    "trophy": [
        s("M12 9H5c0 9 4 13 10 14M36 9h7c0 9-4 13-10 14", BRASS, 3.6),
        p("M11 4h26v12c0 9-5 14-13 14S11 25 11 16z", GOLD),
        p("M26 4h11v12c0 9-5 14-13 14 4-8 4-18 2-26z", BRASS),
        r(21, 29, 6, 8, BRASS),
        r(13, 37, 22, 8, SLATE),
    ],
    "rival": [
        # An executive with a lit visor.
        p("M3 46v-5c0-7 7-10 14-11h14c7 1 14 4 14 11v5z", SLATE),
        p("M17 30h14l-7 15z", WHITE),
        p("M22 33h4l2 9-4 4-4-4z", VIOLET),
        p("M13 14C13 6 17 2 24 2s11 4 11 12v6c0 8-5 13-11 13S13 28 13 20z", SAND),
        p("M12 17C11 6 16 1 24 1s13 5 12 16l-3-6H15z", DARK),
        p("M11 16h26v7l-10 1-3-2-3 2-10-1z", VIOLET),
        s("M15 19.300h18", WHITE, 2),
    ],
    "ballot": [
        p("M14 2h20v24H14z", WHITE),
        s("M19 11l4 4 7-8", GREEN, 3.4),
        p("M8 20h32l5 8H3z", SKY),
        s("M13 24h22", DARK, 3.6),
        r(3, 28, 42, 17, BLUE),
        r(3, 40, 42, 5, NAVY),
    ],
    "hall": [
        s("M24 9V2", GREY, 2.6),
        p("M24 2h8v5h-8z", VIOLET),
        p("M13 19a11 11 0 0 1 22 0z", TEAL),
        p("M24 8a11 11 0 0 1 11 11H24z", SEA),
        r(5, 18, 38, 5, WHITE),
        r(8, 23, 32, 16, STEEL),
        *windows([9, 17.5, 26, 34.5], [23], 4.5, 16, PALE),
        r(3, 39, 42, 6, GREY),
    ],
    # Mercs and war.
    "mercs": [
        # A helmet with a visor and a breathing mask.
        p("M4 46v-3c0-6 6-9 12-9h16c6 0 12 3 12 9v3z", "#4d5b3c"),
        p("M8 24C8 10 14 3 24 3s16 7 16 21l-3 11H11z", "#7d9160"),
        p("M24 3c10 0 16 7 16 21l-3 11h-7c4-10 3-23-6-32z", "#4d5b3c"),
        p("M11 18h26v9l-9 2h-8l-9-2z", DARK),
        p("M14 20.500h20v4l-7 1.500h-6l-7-1.500z", TEAL),
        s("M16 22.300h7", WHITE, 2),
        p("M17 29h14l-2 11H19z", SLATE),
        c(24, 35, 3.7, GREY),
    ],
    "swords": [
        *[
            part
            for m in (1, -1)
            for part in (
                p(f"M{24 - 21 * m} 3l{8 * m} 2 {23 * m} 25-{5 if m > 0 else -5} 5z", PALE),
                p(f"M{24 - 21 * m} 3l{26 * m} 32 {5 * m} -5z", GREY if m > 0 else STEEL),
                s(f"M{24 + 17 * m} 26 {24 + 4 * m} 38", BRASS, 4.4),
                s(f"M{24 + 11 * m} 33l{8 * m} 9", TAN, 4.6),
            )
        ],
    ],
    "rank": [
        *[
            part
            for y in (6, 18, 30)
            for part in (
                p(f"M6 {y + 9} 24 {y - 3} 42 {y + 9}v8L24 {y + 5} 6 {y + 17}z", GOLD),
                p(f"M24 {y - 3} 42 {y + 9}v8L24 {y + 5}z", BRASS),
            )
        ],
    ],
    "train": [
        s("M12 24h24", PALE, 5.5),
        r(8, 11, 8, 26, STEEL),
        r(32, 11, 8, 26, STEEL),
        r(8, 11, 8, 8, GREY),
        r(32, 11, 8, 8, GREY),
        r(2, 16, 6, 16, SLATE),
        r(40, 16, 6, 16, SLATE),
    ],
    "press": [
        # A tank that rolls forward.
        s("M26 14h20", GREY, 5),
        p("M11 9h15l5 5v7H8v-7z", "#7d9160"),
        p("M3 21h40l3 6v5H2v-6z", "#64774b"),
        p("M8 29h32a7.5 7.5 0 0 1 0 15H8a7.5 7.5 0 0 1 0-15z", DARK),
        *[c(x, 36.5, 4, GREY) for x in (9, 19, 29, 39)],
    ],
    "raid": [
        p("M17 12h14c10 7 14 15 14 23 0 7-4 10-9 10H12c-5 0-9-3-9-10 0-8 4-16 14-23z", TAN),
        p("M31 12c10 7 14 15 14 23 0 7-4 10-9 10h-8c9-8 9-22 3-33z", BROWN),
        p("M14 3c4 2 6 0 10 0s6 2 10 0l-4 9H18z", SAND),
        s("M16 12.500h16", DARK, 3.4),
        *dollar(22, 29, 4.4, DARK, 3.4),
    ],
    "guard": [
        s("M10 24v21M38 24v21", STEEL, 5),
        r(2, 8, 44, 13, WHITE),
        r(2, 26, 44, 9, GREY),
        *[p(f"M{x} 21l7-13h7l-7 13z", NAVY) for x in (4, 18, 32)],
        *[p(f"M{x} 35l5-9h7l-5 9z", NAVY) for x in (4, 18, 32)],
    ],
    # Research.
    "bill": [
        p("M8 2h32v43l-5.3-4-5.3 4-5.4-4-5.3 4-5.3-4L8 45z", WHITE),
        p("M34 2h6v43l-5.3-4-.7.500z", GREY),
        s("M14 29h15M14 35h9", STEEL, 3),
        *dollar(21.5, 15, 4.2, FOREST, 3.2),
    ],
    "pill": [
        p("M5 43a10.5 10.5 0 0 1 0-15L19 14l15 15-14 14a10.5 10.5 0 0 1-15 0z", WHITE),
        p("M19 14l9-9a10.5 10.5 0 0 1 15 15l-9 9z", VIOLET),
        s("M25 13l6-5.5", LILAC, 3.4),
        s("M8 32.5 14 26.5", PALE, 3.4),
    ],
    "wall": [
        r(3, 8, 42, 36, SLATE),
        r(4, 9, 25, 10, PALE),
        r(31, 9, 13, 10, GREY),
        r(4, 21, 12, 10, GREY),
        r(18, 21, 26, 10, PALE),
        r(4, 33, 25, 10, GREY),
        r(31, 33, 13, 10, PALE),
        s("M36 8l-6 9 5 6-9 8", DARK, 2.8),
    ],
    "robot": [
        s("M24 12V5", GREY, 3),
        c(24, 4.5, 3.2, TEAL),
        r(2, 21, 6, 13, STEEL),
        r(40, 21, 6, 13, STEEL),
        p("M11 11h26a4 4 0 0 1 4 4v24a5 5 0 0 1-5 5H12a5 5 0 0 1-5-5V15a4 4 0 0 1 4-4z", PALE),
        p("M34 11h3a4 4 0 0 1 4 4v24a5 5 0 0 1-5 5h-6c4-8 5-22 4-33z", GREY),
        r(11, 18, 26, 10, DARK),
        c(17.5, 23, 3, TEAL),
        c(30.5, 23, 3, TEAL),
        s("M16 36h16", SLATE, 3.6),
    ],
}

# Paths on a 24 by 24 grid.
SIGNS = {
    "check": "M4 12l5 5L20 6",
    "close": "M5 5l14 14M19 5L5 19",
    "menu": "M3 6.5h18M3 12h18M3 17.5h18",
    "more": "M9 4H4v5M15 20h5v-5M4 4l6 6M20 20l-6-6",
    "music": "M9 18V5l11-2v13M9 18a2.5 2.5 0 1 1-.01-1M20 16a2.5 2.5 0 1 1-.01-1",
    "restart": "M20 12a8 8 0 1 1-2.5-5.8M20 3v5h-5",
}
SIGN_SVG = (
    '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24" '
    'fill="none" stroke="#fff" stroke-width="2.2" stroke-linejoin="round" '
    'stroke-linecap="round"><path d="%s"/></svg>\n'
)
# The room around the 48 by 48 grid is for the dark edge.
PICTURE_SVG = (
    '<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="-2 -2 52 52" '
    'stroke-linejoin="round" stroke-linecap="round">\n%s</svg>\n'
)


def draw(shape: tuple, edge: bool) -> str:
    path, color, width = shape
    if edge:
        fill = "none" if width else EDGE
        return f'<path d="{path}" fill="{fill}" stroke="{EDGE}" stroke-width="{width + EDGE_WIDTH}"/>\n'
    if width:
        return f'<path d="{path}" fill="none" stroke="{color}" stroke-width="{width}"/>\n'
    return f'<path d="{path}" fill="{color}"/>\n'


def picture(shapes: list) -> str:
    """All the edges go first, so that only the outside of the picture gets one."""
    edges = "".join(draw(shape, True) for shape in shapes)
    return PICTURE_SVG % (edges + "".join(draw(shape, False) for shape in shapes))


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for old in OUTPUT.glob("*.svg"):
        if old.stem not in PICTURES and old.stem not in SIGNS:
            old.unlink()
            old.with_name(old.name + ".import").unlink(missing_ok=True)
    for name, shapes in PICTURES.items():
        (OUTPUT / f"{name}.svg").write_text(picture(shapes), encoding="utf-8")
    for name, path in SIGNS.items():
        (OUTPUT / f"{name}.svg").write_text(SIGN_SVG % path, encoding="utf-8")
