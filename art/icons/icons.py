"""Draws the interface icons as white outlines in assets/icons/. The game tints them.

Run: python3 art/icons/icons.py
"""

from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[2] / "assets/icons"

# Paths on a 24 by 24 grid.
ICONS = {
    "ballot": "M4 11h16v10H4zM8 11V3h8v8M9.5 15h5",
    "bill": "M6 3h12v18l-3-2-3 2-3-2-3 2zM9.5 8h5M9.5 12h5",
    "box": "M12 3l8 4.5v9L12 21l-8-4.5v-9zM4 7.5l8 4.5 8-4.5M12 12v9",
    "cash": "M3 6h18v12H3zM12 9.5a2.5 2.5 0 1 0 .01 0z",
    "check": "M4 12l5 5L20 6",
    "clinic": "M9 3h6v6h6v6h-6v6H9v-6H3V9h6z",
    "clock": "M12 3a9 9 0 1 0 .01 0zM12 7v5l3.5 2",
    "close": "M5 5l14 14M19 5L5 19",
    "coin": (
        "M12 3a9 9 0 1 0 .01 0zM15 9.6c-.5-1-1.5-1.5-3-1.5-1.7 0-3 .7-3 1.9s1.3 1.7 3 2 3 .8 3 2-1.3 1.9-3 1.9c-1.5 0-2.5-.5-3-1.5M12 6.3v11.4"
    ),
    "dice": "M4 4h16v16H4zM8.5 8.2v.7M15.5 15.2v.7M12 11.7v.7M15.5 8.2v.7M8.5 15.2v.7",
    "exit": "M11 4H4v16h7M9 12h12M17 8l4 4-4 4",
    "eye": "M2 12c3-5 6.5-7 10-7s7 2 10 7c-3 5-6.5 7-10 7s-7-2-10-7zM12 9a3 3 0 1 0 .01 0z",
    "factory": "M3 21V10l6 4v-4l6 4V5h6v16z",
    "fire": (
        "M12 3c1 4 6 6 6 11a6 6 0 0 1-12 0c0-2 1-3.5 2-4.5.5 1.5 1.5 2 2 2 .5-3 0-5.5 2-8.5z"
    ),
    "flag": "M6 21V3M6 4h13l-3 4.5 3 4.5H6",
    "flask": (
        "M9 3h6M10 3v6L4.6 19a1.4 1.4 0 0 0 1.2 2h12.4a1.4 1.4 0 0 0 1.2-2L14 9V3M7.5 15h9"
    ),
    "hall": "M3 9l9-6 9 6zM5 9v9M9.7 9v9M14.3 9v9M19 9v9M3 20.5h18",
    "horn": "M4 9.5v5h4l9 4.5V5L8 9.5zM21 10v4",
    "housing": "M5 21V3h14v18zM9 8h2M13 8h2M9 13h2M13 13h2",
    "key": "M8 11a4.5 4.5 0 1 0 .01 0zM11.3 12.3L20 4M16 7.5l3 3",
    "land": "M12 4l9 8-9 8-9-8z",
    "level": "M4 20v-5M12 20V10M20 20V4",
    "lot": "M4 4h16v16H4zM4 20 20 4",
    "media": "M3 5h18v12H3zM8 21h8",
    "menu": "M3 6.5h18M3 12h18M3 17.5h18",
    "more": "M9 4H4v5M15 20h5v-5M4 4l6 6M20 20l-6-6",
    "music": "M9 18V5l11-2v13M9 18a2.5 2.5 0 1 1-.01-1M20 16a2.5 2.5 0 1 1-.01-1",
    "people": (
        "M9 5a3.5 3.5 0 1 0 .01 0zM2 20c0-4 3-6.5 7-6.5s7 2.5 7 6.5M16 5.3a3.3 3.3 0 0 1 0 6.4M18 14c2.5.8 4 3 4 6"
    ),
    "pill": "M4.9 12.1l7.2-7.2a4.9 4.9 0 0 1 7 7l-7.2 7.2a4.9 4.9 0 0 1-7-7zM8.5 8.5l7 7",
    "pin": (
        "M12 21c4-5 6-8 6-11a6 6 0 0 0-12 0c0 3 2 6 6 11zM12 8.5a1.8 1.8 0 1 0 .01 0z"
    ),
    "press": "M4 5l7 7-7 7M12.5 5l7 7-7 7",
    "power": "M13 3 5 14h6l-1 7 8-11h-6z",
    "protest": "M4 3h16v10H4zM12 13v8M8 8h8",
    "restart": "M20 12a8 8 0 1 1-2.5-5.8M20 3v5h-5",
    "raid": "M9 9h11v11H9zM4 4l7 7M4 9.5V4h5.5",
    "robot": "M4 9h16v11H4zM12 9V4M9 13.5v2M15 13.5v2",
    "security": "M12 3l8 3v6c0 5-4 8-8 9-4-1-8-4-8-9V6z",
    "star": "M12 3l2.7 5.8 6.3.8-4.6 4.3 1.2 6.2L12 17l-5.6 3.1 1.2-6.2L3 9.6l6.3-.8z",
    "strike": "M12 3a9 9 0 1 0 .01 0zM5.7 5.7l12.6 12.6",
    "swords": "M4 3.5l12.5 12.5M20 3.5L7.5 16M13 19.5l6.5-6.5M4.5 13l6.5 6.5M17 17l3.5 3.5M7 17l-3.5 3.5",
    "tag": "M3 3h8l10 10-8 8L3 11zM7.5 7.5v.01",
    "talk": "M4 4h16v12h-9l-5 4.5V16H4zM8.5 8.5h7M8.5 12h4",
    "target": "M12 3a9 9 0 1 0 .01 0zM12 7.5a4.5 4.5 0 1 0 .01 0zM12 11.7v.6",
    "trend": "M3 17l6-6 4 4 8-9M15 6h6v6",
    "up": "M12 20V5M5 12l7-7 7 7",
    "value": "M2 21h20M5 21v-8M12 21V4M19 21V9",
    "wall": "M3 5h18v14H3zM3 12h18M9 5v7M15 12v7",
    "wallet": "M4 7.5h16V19H4zM4 7.5L16 4v3.5M15.5 13.2v.1",
}
# Solid shapes. The gaps between the fingers and around the thumb are left open.
SOLID = {
    "anger": (
        "M3.9 5.4a1.75 1.75 0 0 1 3.5 0V9.8H3.9zM8.2 4a1.75 1.75 0 0 1 3.5 0V9.8H8.2z"
        "M12.5 4.2a1.75 1.75 0 0 1 3.5 0V9.8H12.5z"
        "M16.8 5.9a1.75 1.75 0 0 1 3.5 0V13c0 2.2-1 3.7-2.5 4.8V22.5H7.2V17.7"
        "C5.1 16.5 3.9 14.8 3.9 12.4V10.7H13.7a1.7 1.7 0 0 1 0 3.4H10.3V15"
        "H13.9a2.6 2.6 0 0 0 2.5-3.2c.2-.4.4-.8.4-1.3z"
    ),
}
SVG = (
    '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24" '
    'fill="none" stroke="#fff" stroke-width="2.2" stroke-linejoin="round" '
    'stroke-linecap="round"><path d="%s"/></svg>\n'
)
SOLID_SVG = (
    '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24" '
    'fill="#fff"><path d="%s"/></svg>\n'
)

if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name, path in ICONS.items():
        (OUTPUT / f"{name}.svg").write_text(SVG % path, encoding="utf-8")
    for name, path in SOLID.items():
        (OUTPUT / f"{name}.svg").write_text(SOLID_SVG % path, encoding="utf-8")
