"""Draws the interface icons in assets/icons/.

They are white, and the game tints them: in the corp's color, the rival's, or amber and red for a
warning. They follow the panels around them, with thin lines, sharp corners and cut edges. Each
part of an icon is one of four kinds:

- body: an outline with a faint fill, for the thing itself
- line: an outline alone
- thin: a finer line, for detail that may fade when the icon is small
- solid: filled in, for the one spot that should catch the eye

Parts never overlap, because a tinted icon can't hide one line behind another.

Run: python3 art/icons/icons.py
"""

from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[2] / "assets/icons"
FILL = 0.2


def body(d: str) -> tuple:
    return ("body", d)


def line(d: str) -> tuple:
    return ("line", d)


def thin(d: str) -> tuple:
    return ("thin", d)


def solid(d: str) -> tuple:
    return ("solid", d)


def box(x: float, y: float, w: float, h: float) -> str:
    return f"M{x} {y}h{w}v{h}h{-w}z"


def boxes(xs: list, ys: list, w: float, h: float) -> str:
    return "".join(box(x, y, w, h) for y in ys for x in xs)


def ring(x: float, y: float, r: float) -> str:
    return f"M{x - r} {y}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0z"


def dollar(x: float, y: float, k: float) -> str:
    """An angular dollar sign, 2k wide."""
    return (
        f"M{x + k} {y - k * 1.2}h{-2 * k}v{k * 1.2}h{2 * k}v{k * 1.2}h{-2 * k}"
        f"M{x} {y - k * 1.2}v{-k * 0.9}M{x} {y + k * 1.2}v{k * 0.9}"
    )


SHIELD = "M24 4l17 6v13c0 10-7 16-17 21C14 39 7 33 7 23V10z"
FLAME = "M25 3l11 14 2 4v11l-8 12H18l-8-12v-8l5-8 4 6z"

ICONS = {
    # What a corp has.
    "cash": [
        body("M4 17h32v22H4z"),
        line("M10 11h32v22"),
        thin(dollar(20, 28, 3.2)),
        solid(box(8, 21, 3, 3) + box(29, 32, 3, 3)),
    ],
    "coin": [
        body("M17 5h14l12 12v14L31 43H17L5 31V17z"),
        line(dollar(24, 24, 5)),
    ],
    "science": [
        line("M18 5v14L6 38l4 5h28l4-5-12-19V5M14 5h20"),
        solid("M16.5 28h15L38 38.500l-1.5 1.500h-25L10 38.500z"),
        solid(box(22, 21, 3.5, 3.5) + box(25.5, 13, 3, 3)),
    ],
    "materials": [
        body("M14 7h20v13H14z"),
        body("M3 26h19.500v14H3z"),
        body("M25.5 26H45v14H25.500z"),
        solid(box(18, 11.5, 12, 4) + box(7, 31, 11.5, 4) + box(29.5, 31, 11.5, 4)),
    ],
    "influence": [
        body("M5 18h11L33 7v34L16 30H5z"),
        line("M10 30l3 13h6l-2-9"),
        thin("M16 18v12"),
        line("M38 18l3 3v6l-3 3M42 11l4 5v16l-4 5"),
    ],
    "bolt": [body("M28 3 9 27h12l-3 18 21-26H26z")],
    "people": [
        body("M24 6l6 4v7l-6 4-6-4v-7z"),
        body("M13 42V31l6-5h10l6 5v11z"),
        line("M12 14H7l-2 2v6l3 2h4M9 29H7l-4 4v9h5M36 14h5l2 2v6l-3 2h-4M39 29h2l4 4v9h-5"),
        solid("M24 29l3 4-3 7-3-7z"),
    ],
    # Goals and time.
    "target": [
        line("M29 8.5 20 7 8.5 12 4 24l4.5 12L20 41l12-4.500L37 25l-1-6"),
        line("M24 16l-4-.5-6 3L11.5 24l3 6.500L20 33l6-2.500L28.5 25"),
        line("M20 24.5 36 9"),
        solid("M34 11V6l6-5v7h7l-5 6h-5z"),
    ],
    "calendar": [
        body("M6 10h36v28l-5 5H6z"),
        line("M15 4v9M33 4v9M6 19h36"),
        solid(box(28, 29, 7, 7)),
        thin(boxes([12, 20], [24, 32], 3, 3) + box(28, 23, 3, 1)),
    ],
    "value": [
        body(box(5, 30, 8, 13) + box(18, 24, 8, 19) + box(31, 27, 8, 16)),
        line("M4 22l12-9 9 6L40 7"),
        solid("M33 3h12v12z"),
    ],
    # Anger.
    "anger": [
        body(FLAME),
        solid("M24 24l6 8v4l-4 5h-5l-4-5v-5l3-3 2 2z"),
    ],
    "rage": [
        body("M25 2l8 12 3-5 8 13v12l-9 11H14L4 34V21l7-13 4 8z"),
        solid("M24 17l6 8 3-2 3 7v4l-6 7H18l-6-7v-5l3-5 3 3z"),
    ],
    "protest": [
        body("M5 5h38v24H5z"),
        line("M24 29v16"),
        solid("M22 9h4v9h-4zM22 21h4v4h-4z"),
    ],
    "strike": [
        line("M16 3h16l13 13v16L32 45H16L3 32V16z"),
        solid(
            "M14 23h3.500V14h3v8h2v-11h3v11h2v-9h3v10h2v-6h3v13l-6 8h-8l-7.5-9z"
        ),
    ],
    "revolt": [
        body("M13 4h13v19l17 8v6H13z"),
        solid("M13 40h30v4H30l-3-2h-4v2H13z"),
        thin("M26 12h-5M26 18h-5M31 25.500l-3 4"),
        line("M3 12h5M2 21h6M3 30h5"),
    ],
    # Industries.
    "power": [
        body("M4 44l4-13-2-14h16l-2 14 4 13z"),
        line("M11 12V8l4-3M18 12V9l4-3"),
        solid("M39 13 27 31h8l-3 14 14-19h-8z"),
    ],
    "factory": [
        body("M4 43V23l9 7v-7l9 7v-7l9 7h3V13h7l3 30z"),
        solid(boxes([10, 19, 28], [35], 5, 4)),
        line("M35 7h4l3-4"),
    ],
    "clinic": [
        body("M5 12h38v31H5z"),
        line("M15 12V6h18v6"),
        solid("M20.5 17h7v7h7v7h-7v7h-7v-7h-7v-7h7z"),
    ],
    "housing": [
        body("M20 43V5h17l6 6v32z"),
        line("M20 18H5v25h15"),
        solid(boxes([26, 33.5], [13, 21, 29], 4, 4)),
        thin("M10 25h5M10 31h5M10 37h5"),
    ],
    "media": [
        body("M4 12h40v23l-5 5H4z"),
        line("M16 4l8 8 8-8M14 45h20"),
        solid("M19 18v16l13-8z"),
    ],
    "security": [
        body(SHIELD),
        solid("M24 14l5 4v5l-2.5 2 1.5 8h-8l1.5-8-2.5-2v-5z"),
    ],
    "lot": [
        line("M21 20 4 29l20 12 20-12-9-5"),
        thin("M12 29l12 7 12-7"),
        line("M38 4 27 22M33 3l9 5"),
        solid("M24 20l7 4-3 7-7 1 0-6z"),
    ],
    # Districts.
    "land": [
        line("M12 27 3 32l21 12 21-12-10-5.5"),
        body("M14 11l8-4 8 4v22l-8 4-8-4z"),
        thin("M14 11l8 4 8-4M22 15v22"),
        solid("M34 24V5l11 5-8 5v9z"),
    ],
    "level": [
        line(box(4, 31, 10, 12)),
        line(box(18, 19, 10, 24)),
        body(box(32, 5, 11, 38)),
        solid(boxes([35.5], [10, 18, 26, 34], 4, 4)),
    ],
    "up": [
        body("M4 43V14h18v29z"),
        solid(boxes([8.5, 14.5], [19, 26, 33], 3, 4)),
        line("M30 43V23h-5L36 6l11 17h-5v20z"),
    ],
    "tag": [
        body("M22 5h21v21L25 44 4 23z"),
        line(ring(36.5, 11.5, 2.2)),
        line(dollar(22, 25, 4)),
    ],
    "gavel": [
        body("M9 19 24 4l12 12-15 15z"),
        line("M6 18l17 16M22 2l17 17M29 25l15 15"),
        solid("M4 39h22v5H4z"),
    ],
    "wallet": [
        body("M4 15h36v28H8l-4-4z"),
        line("M9 15 32 5l4 10"),
        line("M40 24H30v10h10"),
        solid(box(33.5, 27, 4, 4)),
    ],
    "talk": [
        body("M4 6h40v28H24L13 44V34H4z"),
        line("M12 16h24M12 24h14"),
    ],
    "pin": [
        body("M24 45 9 25V13l8-9h14l8 9v12z"),
        solid("M24 12l6 6-6 6-6-6z"),
    ],
    # What a corp does.
    "flowers": [
        body("M11 28h26L28 40v5h-8v-5z"),
        line("M17 28l-4-9M24 28v-9M31 28l4-9"),
        line("M24 3l6 4v6l-6 4-6-4V7zM10 7l5 4v5l-5 4-5-3v-6zM38 7l5 4v6l-5 3-5-4v-5z"),
        solid(box(22, 8, 4, 4) + box(8.5, 12, 3.5, 3.5) + box(36, 12, 3.5, 3.5)),
    ],
    "molotov": [
        body("M15 22h9l5 8v15H10V30z"),
        line("M15 22v-7h9v7M10 35h19"),
        line("M20 15v-4l8-3"),
        solid("M36 2l7 9v6l-5 5h-5l-4-5v-4l3-3 2 2z"),
    ],
    "dice": [
        body("M24 3l19 10v22L24 45 5 35V13z"),
        line("M5 13l19 10 19-10M24 23v22"),
        solid(
            "M24 10l5 3-5 3-5-3zM9 20l3.5 2v4L9 24zM16.5 32l3.5 2v4l-3.5-2z"
            "M28 27l3.5-2v4L28 31zM35.5 31l3.5-2v4l-3.5 2zM28 36l3.5-2v4L28 40z"
            "M35.5 22l3.5-2v4l-3.5 2z"
        ),
    ],
    "siren": [
        body("M11 33V21l7-7h12l7 7v12z"),
        solid(box(5, 37, 38, 6)),
        line("M24 3v6M6 8l5 4M42 8l-5 4"),
        thin("M18 28v-5l3-3"),
    ],
    "thief": [
        body("M15 4h18l8 10v22L32 45H16L7 36V14z"),
        line("M11 19h11l2 3 2-3h11v7l-4 3h-5l-4-3-4 3h-5l-4-3z"),
        solid(box(15, 21.5, 4, 4) + box(29, 21.5, 4, 4) + box(20, 36, 8, 3)),
    ],
    "truce": [
        line("M9 3v42"),
        body("M9 6h13l4 3h18l-5 9 5 9H26l-4-3H9z"),
    ],
    "trophy": [
        body("M13 5h22v14l-7 9h-8l-7-9z"),
        line("M13 9H5v7l8 7M35 9h8v7l-8 7M24 28v9"),
        solid(box(13, 38, 22, 6)),
    ],
    "rival": [
        line("M15 15V9l5-5h8l5 5v6M15 23v4l6 6h6l6-6v-4"),
        solid("M12 16h24v6H26l-2-2-2 2H12z"),
        body("M4 45v-6l7-5 9 2 4 9 4-9 9-2 7 5v6z"),
    ],
    "ballot": [
        line("M13 21V4h22v17"),
        line("M18 12l5 5 8-9"),
        body("M4 27h40v17H4z"),
        line("M4 27l5-6M44 27l-5-6"),
        solid(box(14, 31, 20, 4)),
    ],
    "hall": [
        line("M24 10V3M10 18l7-8h14l7 8"),
        solid("M24 2h9v5h-9z"),
        line("M4 18h40v5H4zM4 39h40v5H4z"),
        body(boxes([8, 17, 26, 35], [23], 5, 16)),
    ],
    # Mercs and war.
    "mercs": [
        body("M9 24V13l9-9h12l9 9v11l-3 6H12z"),
        solid("M13 17h22v7l-7 2h-8l-7-2z"),
        line("M15 30l3 8h12l3-8M18 38l-11 2-3 5M30 38l11 2 3 5"),
        thin("M21 34h6M24 4v9"),
    ],
    "swords": [
        line("M21 25 5 9V4h5l15 15M27 23 43 9V4h-5L12 30"),
        line("M25 28l3 3M30 23l5 6"),
        line("M8 28l12 12M40 28 28 40"),
        solid("M12 35l3 3-7 7-4-4zM36 35l-3 3 7 7 4-4z"),
    ],
    "rank": [
        body("M7 19 24 7l17 12v8L24 15 7 27z"),
        solid("M7 34l17-12 17 12v8L24 30 7 42z"),
    ],
    "train": [
        body(box(9, 10, 7, 28) + box(32, 10, 7, 28)),
        line("M16 24h16M9 17H3v14h6M39 17h6v14h-6"),
    ],
    "press": [
        body("M12 20v-8h15l5 8z"),
        line("M30 13h16"),
        body("M4 20h36l4 7H4z"),
        line("M8 31h32l5 5-5 8H8l-5-8z"),
        solid(boxes([10, 18, 26, 34], [35.5], 4, 4)),
    ],
    "raid": [
        body("M17 14h14l12 16v9l-6 5H11l-6-5v-9z"),
        line("M17 14 13 4h22l-4 10"),
        line(dollar(24, 30, 4.4)),
    ],
    "guard": [
        line("M11 22v3M37 22v3M11 36v9M37 36v9"),
        body("M3 9h42v12H3z"),
        line("M3 26h42v9H3z"),
        solid("M8 21l6-12h6l-6 12zM22 21l6-12h6l-6 12zM36 21l6-12h3v5l-3 7z"),
    ],
    # Research.
    "bill": [
        body("M9 4h30v41l-5-5-5 5-5-5-5 5-5-5-5 5z"),
        line(dollar(24, 15, 4)),
        thin("M15 27h18M15 33h12"),
    ],
    "pill": [
        line("M24 14l9-9h6l4 4v6l-9 9z"),
        solid("M22 16l10 10-15 15h-6l-5-5v-5z"),
    ],
    "wall": [
        body("M4 8h40v33H4z"),
        line("M4 19h18M28 19h16M4 30h13M25 30h19M16 8v11M12 30v11M35 30v11M36 19v11"),
        solid("M27 8l-6 11 6 4-9 18 15-20-6-4 5-9z"),
    ],
    "robot": [
        line("M24 12V7"),
        solid(box(21.5, 2, 5, 5)),
        body("M8 12h32v27l-5 5H13l-5-5z"),
        line("M8 22H3v11h5M40 22h5v11h-5M17 36h14"),
        solid(box(14, 20, 7, 7) + box(27, 20, 7, 7)),
    ],
    # Time.
    "build": [
        # A tower crane with its load.
        line("M14 45V13h7v32M14 24l7 6M21 24l-7 6M9 45h17"),
        line("M17.5 3v6M3 13V9h42v4H21M17.5 3 40 9"),
        line("M38 13v10"),
        solid("M32 23h12v10H32z"),
    ],
    "time": [
        line("M9 4h30M9 44h30"),
        body("M13 4v9l8 11-8 11v9h22v-9l-8-11 8-11V4z"),
        solid("M18 13h12l-6 8zM17 40v-3l7-7 7 7v3z"),
    ],
    "recap": [
        body("M8 8h32v36H8z"),
        solid("M16 3h16v9H16z"),
        line("M14 20l3 3 5-6M14 32l3 3 5-6M27 21h8M27 33h8"),
    ],
    # Leaders, and what they and the mercs learn.
    "leader": [
        # A name badge.
        line("M19 9V3h10v6"),
        body("M8 9h32v31l-4 4H8z"),
        solid("M24 14l5 3v5l-5 4-5-4v-5zM14 37v-5l5-4h10l5 4v5z"),
    ],
    "captain": [
        # A peaked cap with a star.
        body("M5 16 24 5l19 11-5 9H10z"),
        solid("M24 9l2 4h4l-3 3.5 1 4.5-4-2-4 2 1-4.5-3-3.500h4z"),
        line("M10 25v7h28v-7"),
        solid("M10 35h28l-5 8H15z"),
    ],
    "points": [
        body("M24 3l6 14 15 1.5-11 10L37 44l-13-8-13 8 3-15.5-11-10L18 17z"),
        solid("M22 18h4v5h5v4h-5v5h-4v-5h-5v-4h5z"),
    ],
    "xp": [
        line("M6 20 24 7l18 13M6 31l18-13 18 13"),
        solid("M5 37h25v7H5z"),
        line("M30 38h12v5H30"),
    ],
    "lock": [
        line("M14 21V11l6-6h8l6 6v10"),
        body("M8 21h32v19l-4 4H8z"),
        solid("M24 26l4 3v4l-2 1.500V39h-4v-4.500L20 33v-4z"),
    ],
    "squeeze": [
        # A coin in a clamp.
        solid("M5 3h38v6H5zM5 39h38v6H5z"),
        line("M24 9v4M24 39v-4"),
        body("M18 14h12l6 6v8l-6 6H18l-6-6v-8z"),
        line(dollar(24, 24, 3)),
        line("M5 24h3M40 24h3"),
    ],
    "charm": [
        body("M24 43 5 24V12l7-6h6l6 6 6-6h6l7 6v12z"),
        solid("M14 19h5v5h-5zM29 19h5v5h-5z"),
        line("M15 28l5 4h8l5-4"),
    ],
    "foreman": [
        # A hard hat.
        line("M20 20V7h8v13"),
        body("M20 11h-4l-8 9v10h32V20l-8-9h-4v11h-8z"),
        solid("M3 33h42v7H3z"),
    ],
    "assault": [
        # A rifle.
        body("M3 18h9l3-3h17v10H19l-4 5H3z"),
        line("M32 19h13M19 15v-5h9v5M34 19v-4"),
        solid("M22 27h7l3 13h-7z"),
        line("M12 31l-3 9h5l4-10"),
    ],
    "plunder": [
        # An open strongbox.
        body("M5 24h38v20H5z"),
        line("M5 24 10 9h28l5 15"),
        line(dollar(24, 34, 3.2)),
        solid("M14 14h6v6h-6zM22 13h6v7h-6zM30 15h5v5h-5z"),
    ],
    "shield": [
        # A riot shield with a window.
        body("M10 4h28l4 5v29l-6 7H12l-6-7V9z"),
        solid("M13 11h22v9H13z"),
        line("M15 27h18M15 34h18"),
    ],
    # District branches.
    "grid": [
        # A pylon.
        line("M24 3 12 45M24 3l12 42M8 15h32M5 25h38"),
        thin("M20 17l11 10M28 17 17 27M17 29l17 14M31 29 14 43"),
        solid("M6 15h5v5H6zM37 15h5v5h-5zM3 25h5v5H3zM40 25h5v5h-5z"),
    ],
    "meters": [
        body("M10 4h28l4 5v22l-6 6H12l-6-6V9z"),
        line("M13 22v-5l6-6h10l6 6v5M24 22l7-7"),
        solid("M14 27h20v5H14z"),
        line("M18 37v8M30 37v8"),
    ],
    "blackout": [
        # A bulb that is crossed out.
        body("M19 32l-7-9V13l8-8h8l8 8v10l-7 9z"),
        solid("M18 36h12v4H18zM20 42h8v3h-8z"),
        line("M18 13l12 12M30 13 18 25"),
    ],
    "robots": [
        # A robot arm with a box.
        line("M10 36V20l14-11 11 8v5"),
        body("M4 36h14v8H4z"),
        solid("M6 16h8v8H6zM20 5h8v8h-8z"),
        line("M28 30v-8h14v8"),
        solid("M30 32h10v12H30z"),
    ],
    "contracts": [
        body("M8 4h23l9 9v31H8z"),
        line("M14 13h12M14 20h19M14 27h9"),
        solid("M27 25h9v7l-2 2 2 8-4.5-3-4.5 3 2-8-2-2z"),
    ],
    "kits": [
        # Two blocks that lock together.
        body("M5 27h15v-5h8v5h15v17H5z"),
        line("M10 4h28v13h-8v-5H18v5h-8z"),
        solid("M12 33h6v6h-6zM30 33h6v6h-6z"),
    ],
    "labs": [
        # A microscope.
        line("M8 44h32M30 44c8-5 9-17-2-22"),
        body("M15 9l8-4 9 18-8 4z"),
        solid("M12 32h16v4H12zM17 2l6-2 1 3-7 3z"),
        line("M20 36v8"),
    ],
    "private": [
        # A cut diamond with a cross.
        body("M13 6h22l10 12-21 26L3 18z"),
        solid("M21.5 12h5v6h6v5h-6v6h-5v-6h-6v-5h6z"),
    ],
    "air": [
        # A breathing mask between two gusts.
        line("M4 12h24l5-4-4-4M4 20h34l6 5-5 5h-4"),
        line("M4 28h20l5 6-5 7h-5"),
        solid("M4 35h9v4H4z"),
    ],
    "stacks": [
        # Capsules with people in them.
        body("M5 4h38v11H5zM5 18.500h38v11H5zM5 33h38v11H5z"),
        solid("M9 8h4v4H9zM16 9h16v3H16zM9 22.500h4v4H9zM16 23.500h16v3H16zM9 37h4v4H9zM16 38h16v3H16z"),
    ],
    "gated": [
        line("M5 44V12l5-6 5 6v32zM33 44V12l5-6 5 6v32z"),
        line("M15 19l9-5 9 5M15 40h18M21 17v23M27 17v23"),
        solid("M8 17h4v6H8zM36 17h4v6h-4z"),
    ],
    "staff": [
        # A bed over a briefcase.
        line("M4 5v19M4 17h40v7M44 17v-6H20v6"),
        solid("M8 9h8v6H8z"),
        body("M8 31h32v14H8z"),
        line("M19 31v-4h10v4M8 38h32"),
    ],
    "news": [
        body("M4 7h30v37H9l-5-5z"),
        line("M34 16h10v23l-5 5h-5"),
        solid("M10 13h18v9H10z"),
        line("M10 28h18M10 35h18"),
    ],
    "campaigns": [
        # A rosette.
        body("M17 3h14l8 8v11l-8 8H17l-8-8V11z"),
        solid("M24 8l2.5 5.5 6 .5-4.5 4 1.5 6-5.5-3-5.5 3 1.5-6-4.5-4 6-.5z"),
        line("M17 30l-5 14 8-3 3-11M31 30l5 14-8-3-3-11"),
    ],
    "ads": [
        body("M3 5h42v25H3z"),
        line("M14 30v15M34 30v15M9 38h30"),
        line("M10 24l5-13 5 13M12 20h6M26 11h6l5 4v5l-5 4h-6z"),
    ],
    "patrols": [
        # A patrol car from the front.
        solid("M14 5h8v6h-8zM26 5h8v6h-8z"),
        line("M11 24l4-9h18l4 9"),
        body("M5 24h38v14H5z"),
        solid("M9 28h7v5H9zM32 28h7v5h-7z"),
        line("M20 31h8M9 38v6h6v-6M33 38v6h6v-6"),
    ],
    "barracks": [
        # A hut with a flag and a star.
        body("M4 44V26l9-9h22l9 9v18z"),
        line("M24 17V3"),
        solid("M24 3h12l-3 4 3 4H24zM24 23l2 4.5 5 .5-4 3.5 1 5-4-2.5-4 2.5 1-5-4-3.5 5-.5z"),
    ],
    "agents": [
        # A hat and dark glasses.
        line("M12 18l3-13h6l3 3 3-3h6l3 13"),
        solid("M3 18h42v5H3z"),
        body("M7 29h14v6l-4 5h-6l-4-5zM27 29h14v6l-4 5h-6l-4-5z"),
        line("M21 31h6"),
    ],
    # Research projects.
    "overtime": [
        # A clock with a plus.
        line("M29 6.5 24 4h-9L5 14v14l10 10h14l5-5M20 11v11l8 5"),
        solid("M34 4h6v7h7v6h-7v7h-6v-7h-7v-6h7z"),
    ],
    "control": [
        # A desk with sliders.
        body("M4 5h40v38H4z"),
        line("M14 11v26M24 11v26M34 11v26"),
        solid("M10 26h8v6h-8zM20 14h8v6h-8zM30 22h8v6h-8z"),
    ],
    "selfbuild": [
        # A house with a cog.
        line("M19 44H7V20L24 6l17 14v3"),
        body("M31 26h6v4l4-1 3 5-3 3 3 3-3 5-4-1v2h-6v-2l-4 1-3-5 3-3-3-3 3-5 4 1z"),
        solid("M31 34h6v6h-6zM13 25h6v6h-6z"),
    ],
    "profiles": [
        # A file about a person, with a lens.
        line("M26 43H5V5h28v17"),
        solid("M19 10l5 3v5l-5 3-5-3v-5zM10 31v-4l4-3h10l3 3-4 4z"),
        body("M31 27h7l4 4v7l-4 4h-7l-4-4v-7z"),
        line("M41 41l5 5"),
    ],
    "genes": [
        line("M13 3v7l22 13v3L13 39v6M35 3v7L26 15.500M22 18l-9 5.500V26l9 5.500M26 33.5 35 39v6"),
        solid("M17 4h14v3H17zM17 41h14v3H17zM15 23h10v3H15z"),
    ],
    "bundles": [
        # A parcel with a bow.
        body("M5 19h38v26H5z"),
        line("M24 19 13 14V6l11 7 11-7v8z"),
        solid("M21.5 19h5v26h-5z"),
        thin("M5 29h15M28 29h15"),
    ],
    "total": [
        # Everything goes round one core.
        line("M10 30 5 24l9-15h13M38 18l5 6-9 15H21"),
        solid("M26 3l9 6-9 6zM22 45l-9-6 9-6z"),
        body("M24 16l8 4v8l-8 4-8-4v-8z"),
    ],
    "combat": [
        # A flexed arm.
        body("M8 5h10l3 6-5 4-1 9 8-4h10l10 8v9l-9 7H13L4 35V20z"),
        line("M19 30l5-3 6 2"),
        solid("M34 4h4v5h5v4h-5v5h-4v-5h-5V9h5z"),
    ],
    "walls": [
        # A wall with an ear.
        line("M26 7H4v37h22M4 19h15M4 31h15M13 7v12M10 19v12M14 31v13"),
        body("M27 13l6-6h6l6 6v10l-6 7v8l-5 6h-4l-3-4z"),
        line("M33 19v-4l3-2 3 3v5l-5 4"),
    ],
    "happy": [
        body("M15 4h18l11 11v18L33 44H15L4 33V15z"),
        solid("M14 16h6v6h-6zM28 16h6v6h-6z"),
        line("M13 28l6 7h10l6-7"),
    ],
    "outrage": [
        # A post that shouts.
        body("M4 5h40v28H27L14 45V33H4z"),
        solid("M12 11h4v10h-4zM12 24h4v4h-4zM22 11h4v10h-4zM22 24h4v4h-4zM32 11h4v10h-4zM32 24h4v4h-4z"),
    ],
    "audience": [
        # Viewers in front of a screen.
        body("M4 4h40v22H4z"),
        solid("M20 9v12l10-6z"),
        line("M8 45v-7l3-4h4l3 4v7M19 45v-7l3-4h4l3 4v7M30 45v-7l3-4h4l3 4v7"),
    ],
    "tenants": [
        # A house with a robot in it.
        line("M6 45V21L24 5l18 16v24z"),
        body("M14 26h20v14H14z"),
        solid("M17 30h5v5h-5zM26 30h5v5h-5zM22.5 19h3v5h-3z"),
    ],
    "infantry": [
        # A robot that stands guard.
        body("M14 3h16v12H14z"),
        solid("M17 7h10v4H17z"),
        line("M9 31V19h26v8M16 19v12h12V19M17 31v14M27 31v14"),
        line("M39 9v34"),
        solid("M37 21h4v12h-4z"),
    ],
    # Controls.
    "check": [line("M7 25l11 11L41 12")],
    "close": [line("M10 10l28 28M38 10 10 38")],
    "menu": [line("M6 13h36M6 24h36M6 35h36")],
    "more": [line("M19 8H8v11M29 40h11V29M8 8l13 13M40 40 27 27")],
    "music": [
        line("M17 37V9l23-4v27"),
        solid("M9 33h8v6l-3 4H8l-3-3v-3zM32 28h8v6l-3 4h-6l-3-3v-3z"),
    ],
    "restart": [line("M40 27l-3 9-9 6h-9l-9-6-4-9 3-10 9-7h11l8 6M38 6v11H27")],
}
WIDTHS = {"body": 2.4, "line": 2.4, "thin": 1.7}
SVG = (
    '<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 48 48" '
    'fill="none" stroke="#fff" stroke-linejoin="miter" stroke-miterlimit="3">\n%s</svg>\n'
)


def draw(kind: str, d: str) -> str:
    if kind == "solid":
        return f'<path d="{d}" fill="#fff" stroke="none"/>\n'
    fill = f' fill="#fff" fill-opacity="{FILL}"' if kind == "body" else ""
    return f'<path d="{d}" stroke-width="{WIDTHS[kind]}"{fill}/>\n'


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for old in OUTPUT.glob("*.svg"):
        if old.stem not in ICONS:
            old.unlink()
            old.with_name(old.name + ".import").unlink(missing_ok=True)
    for name, parts in ICONS.items():
        shapes = "".join(draw(*part) for part in parts)
        (OUTPUT / f"{name}.svg").write_text(SVG % shapes, encoding="utf-8")
