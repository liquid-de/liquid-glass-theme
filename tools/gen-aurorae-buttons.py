#!/usr/bin/env python3
"""Generate macOS-style traffic-light Aurorae button SVGs.

Usage: gen-aurorae-buttons.py OUT_DIR [--light]

Each SVG is a 140x16 strip of seven 16x16 states, 20 px apart. Every button is a
glossy disc: a vertical gradient fill that brightens towards the bottom, a thin rim
that is darkest on the sides and fades out at the bottom, and a soft coloured glow
underneath. --light gives the greys used on inactive and disabled buttons a
light-mode palette; the red, yellow and green buttons are the same in both modes.
"""
import os, sys

args = [a for a in sys.argv[1:] if not a.startswith("--")]
if len(args) != 1:
    sys.exit(__doc__)
OUT = args[0]
LIGHT = "--light" in sys.argv
os.makedirs(OUT, exist_ok=True)

# Each palette: fill gradient (top, middle, bottom), rim gradient (top, upper side,
# side, lower side, bottom), glow colour and its strongest opacity.
PALETTES = {
    # Measured from macOS Tahoe screenshots.
    "red": {
        "fill": ("#fd6f6b", "#f77368", "#f2827a"),
        "rim":  ("#d9605f", "#b83a38", "#a32a27", "#c0504c", "#cc6d68"),
        "glow": ("#ff3b30", 0.12),
    },
    "yellow": {
        "fill": ("#fdbd2c", "#fec432", "#fdd142"),
        "rim":  ("#dba640", "#b98420", "#996707", "#b8891e", "#d4ad45"),
        "glow": ("#ffaa00", 0.12),
    },
    "green": {
        "fill": ("#69cf39", "#78d24c", "#95d872"),
        "rim":  ("#63b343", "#52983a", "#4b9325", "#5e9e3e", "#7cbc62"),
        "glow": ("#34c030", 0.12),
    },
    # inactive window
    "grey": {
        "fill": ("#d2d2d6", "#d6d6da", "#dedee2"),
        "rim":  ("#c6c6cb", "#b8b8be", "#b0b0b6", "#c2c2c7", "#d6d6da"),
        "glow": ("#8e8e96", 0.08),
    } if LIGHT else {
        "fill": ("#575761", "#5a5a64", "#62626c"),
        "rim":  ("#4c4c55", "#43434c", "#3e3e46", "#494952", "#5e5e68"),
        "glow": ("#000000", 0.12),
    },
    # disabled button
    "faded": {
        "fill": ("#e2e2e5", "#e4e4e7", "#e9e9ec"),
        "rim":  ("#d8d8dc", "#d0d0d4", "#cbcbd0", "#d4d4d8", "#e4e4e7"),
        "glow": ("#8e8e96", 0.04),
    } if LIGHT else {
        "fill": ("#42424a", "#44444c", "#4a4a52"),
        "rim":  ("#3b3b42", "#36363d", "#333339", "#3a3a41", "#47474f"),
        "glow": ("#000000", 0.08),
    },
}

GLYPHS = {
    # an X with square ends
    "close":    '<path d="M5.2 4.7 L10.8 10.3 M10.8 4.7 L5.2 10.3" stroke="#8f0f0a" stroke-width="1.4" fill="none"/>',
    "minimize": '<rect x="4.6" y="6.8" width="6.8" height="1.4" fill="#985712"/>',
    # a square split along its top-left to bottom-right diagonal
    "maximize": '<path d="M5.6 4.3 H11.2 V9.9 Z M4.8 5.1 L10.4 10.7 H4.8 Z" fill="#0b650d"/>',
    # two triangles pointing in at the centre
    "restore":  '<path d="M8.7 6.8 V3.7 L11.8 6.8 Z M7.3 8.2 V11.3 L4.2 8.2 Z" fill="#0b650d"/>',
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

# Geometry: a 15.2 px disc (rim included) centred in the 16 px cell, the size of the
# theme's original flat buttons. The glow underneath stays inside the cell, so only its
# lower edge shows. The glyph paths are drawn around (8, 7.5) and moved to the centre.
CX, CY, R, RIM = 8, 8, 7.2, 0.8
GLOW_CY, GLOW_R = 8.4, 7.6
GLYPH_SCALE = 1
GLYPH_CY = 7.5


def defs(pal):
    p = PALETTES[pal]
    top, mid, bottom = p["fill"]
    r0, r1, r2, r3, r4 = p["rim"]
    glow, alpha = p["glow"]
    return "\n".join([
        f'    <linearGradient id="fill-{pal}" x1="0" y1="0" x2="0" y2="1">',
        f'      <stop offset="0" stop-color="{top}"/>',
        f'      <stop offset="0.45" stop-color="{mid}"/>',
        f'      <stop offset="0.85" stop-color="{bottom}"/>',
        f'      <stop offset="1" stop-color="{bottom}"/>',
        '    </linearGradient>',
        f'    <linearGradient id="rim-{pal}" x1="0" y1="0" x2="0" y2="1">',
        f'      <stop offset="0" stop-color="{r0}"/>',
        f'      <stop offset="0.22" stop-color="{r1}"/>',
        f'      <stop offset="0.6" stop-color="{r2}"/>',
        f'      <stop offset="0.8" stop-color="{r3}"/>',
        f'      <stop offset="1" stop-color="{r4}"/>',
        '    </linearGradient>',
        f'    <radialGradient id="glow-{pal}">',
        f'      <stop offset="0.8" stop-color="{glow}" stop-opacity="{alpha}"/>',
        f'      <stop offset="0.9" stop-color="{glow}" stop-opacity="{alpha * 0.4:.3f}"/>',
        f'      <stop offset="1" stop-color="{glow}" stop-opacity="0"/>',
        '    </radialGradient>',
    ])


def button(key, pal, glyph, pressed, x):
    lines = [
        f'  <g id="{key}" transform="translate({x},0)">',
        '    <rect width="16" height="16" fill="none" opacity="0"/>',
        f'    <circle cx="{CX}" cy="{GLOW_CY}" r="{GLOW_R}" fill="url(#glow-{pal})"/>',
        f'    <circle cx="{CX}" cy="{CY}" r="{R}" fill="url(#fill-{pal})" stroke="url(#rim-{pal})" stroke-width="{RIM}"/>',
    ]
    if pressed:
        lines.append(f'    <circle cx="{CX}" cy="{CY}" r="{R + RIM / 2}" fill="#000" fill-opacity="0.2"/>')
    if glyph:
        lines.append(f'    <g transform="translate({CX},{CY}) scale({GLYPH_SCALE:.4f}) translate({-CX},{-GLYPH_CY})">'
                     + GLYPHS[glyph] + "</g>")
    lines.append("  </g>")
    return "\n".join(lines)


for name in GLYPHS:
    colour = BUTTON_COLOUR[name]
    states = [(sid, pal or colour, show, pressed) for sid, pal, show, pressed in STATES]
    used = list(dict.fromkeys(pal for _, pal, _, _ in states))
    parts = [button(sid, pal, name if show else None, pressed, i * 20)
             for i, (sid, pal, show, pressed) in enumerate(states)]
    width = len(STATES) * 20
    svg = "\n".join([
        '<?xml version="1.0" encoding="UTF-8"?>',
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="16" viewBox="0 0 {width} 16">',
        "  <defs>",
        *(defs(pal) for pal in used),
        "  </defs>",
        *parts,
        "</svg>",
    ]) + "\n"
    with open(os.path.join(OUT, f"{name}.svg"), "w") as f:
        f.write(svg)
    print("wrote", os.path.join(OUT, f"{name}.svg"))
