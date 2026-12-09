#!/usr/bin/env python3
"""Generate flat macOS-style traffic-light Aurorae button SVGs.

Usage: gen-aurorae-buttons.py OUT_DIR [--light]

Each SVG is a 140x16 strip of seven 16x16 states, 20 px apart. --light gives the
greys used on inactive and disabled buttons a light-mode palette; the red, yellow and
green buttons are the same in both modes.
"""
import os, sys

args = [a for a in sys.argv[1:] if not a.startswith("--")]
if len(args) != 1:
    sys.exit(__doc__)
OUT = args[0]
LIGHT = "--light" in sys.argv
os.makedirs(OUT, exist_ok=True)

# (fill, ring)
PALETTES = {
    "red":    ("#ff5f57", "#e0443e"),
    "yellow": ("#ffbd2e", "#dea123"),
    "green":  ("#28c840", "#1aab29"),
    # inactive window / disabled button
    "grey":   ("#d4d4d8", "#c2c2c6") if LIGHT else ("#5a5a64", "#46464f"),
    "faded":  ("#e4e4e7", "#d4d4d8") if LIGHT else ("#44444c", "#38383f"),
}

GLYPHS = {
    # an X with square ends
    "close":    '<path d="M5.2 5.2 L10.8 10.8 M10.8 5.2 L5.2 10.8" stroke="#8f0f0a" stroke-width="1.4" fill="none"/>',
    "minimize": '<rect x="4.6" y="7.3" width="6.8" height="1.4" fill="#985712"/>',
    # a square split along its top-left to bottom-right diagonal
    "maximize": '<path d="M5.6 4.8 H11.2 V10.4 Z M4.8 5.6 L10.4 11.2 H4.8 Z" fill="#0b650d"/>',
    # two triangles pointing in at the centre
    "restore":  '<path d="M8.7 7.3 V4.2 L11.8 7.3 Z M7.3 8.7 V11.8 L4.2 8.7 Z" fill="#0b650d"/>',
}

BUTTON_COLOUR = {"close": "red", "minimize": "yellow", "maximize": "green", "restore": "green"}

# state -> (palette key or None for the button's own colour, show glyph, pressed)
STATES = [
    ("active-center",               None,    False, False),
    ("hover-center",                None,    True,  False),
    ("pressed-center",              None,    True,  True),
    ("inactive-center",             "grey",  False, False),
    ("hover-inactive-center",       None,    True,  False),
    ("deactivated-center",          "faded", False, False),
    ("deactivated-inactive-center", "faded", False, False),
]


def button(key, pal, glyph, pressed, x):
    fill, ring = PALETTES[pal]
    lines = [
        f'  <g id="{key}" transform="translate({x},0)">',
        '    <rect width="16" height="16" fill="none" opacity="0"/>',
        f'    <circle cx="8" cy="8" r="7.2" fill="{fill}" stroke="{ring}" stroke-width="0.8"/>',
    ]
    if pressed:
        lines.append('    <circle cx="8" cy="8" r="7.2" fill="#000" fill-opacity="0.2"/>')
    if glyph:
        lines.append("    " + GLYPHS[glyph])
    lines.append("  </g>")
    return "\n".join(lines)


for name in GLYPHS:
    colour = BUTTON_COLOUR[name]
    parts = [button(sid, pal or colour, name if show else None, pressed, i * 20)
             for i, (sid, pal, show, pressed) in enumerate(STATES)]
    width = len(STATES) * 20
    svg = "\n".join([
        '<?xml version="1.0" encoding="UTF-8"?>',
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="16" viewBox="0 0 {width} 16">',
        *parts,
        "</svg>",
    ]) + "\n"
    with open(os.path.join(OUT, f"{name}.svg"), "w") as f:
        f.write(svg)
    print("wrote", os.path.join(OUT, f"{name}.svg"))
