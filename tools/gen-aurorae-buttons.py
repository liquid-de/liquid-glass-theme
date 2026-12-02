#!/usr/bin/env python3
"""Generate glossy macOS-style Aurorae button SVGs (Golden Gate look)."""
import os, sys

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)

# (base, light, dark/rim, glyph colour)
PALETTES = {
    "red":    ("#f2272c", "#ff8a7a", "#a3101a", "#5c0a0d"),
    "yellow": ("#ffbb00", "#ffe680", "#b07800", "#6b4200"),
    "green":  ("#1fc22a", "#8cf27a", "#0f7a17", "#0a4a10"),
    "grey":   ("#6b6b78", "#a4a4b0", "#3e3e48", "#2a2a30"),
    "faded":  ("#55555f", "#7a7a85", "#3a3a42", "#2a2a30"),
}

GLYPHS = {
    "close":    '<path d="M5.4 5.4 L10.6 10.6 M10.6 5.4 L5.4 10.6" stroke="{c}" stroke-width="1.25" stroke-linecap="round" fill="none"/>',
    "minimize": '<path d="M4.8 8 H11.2" stroke="{c}" stroke-width="1.35" stroke-linecap="round" fill="none"/>',
    # macOS full-screen arrows: two triangles pointing out
    "maximize": '<path d="M5.3 5.3 H8.7 L5.3 8.7 Z M10.7 10.7 H7.3 L10.7 7.3 Z" fill="{c}"/>',
    # restore: triangles pointing in
    "restore":  '<path d="M7.6 7.6 H4.2 L7.6 4.2 Z M8.4 8.4 H11.8 L8.4 11.8 Z" fill="{c}"/>',
}

BUTTON_COLOUR = {"close": "red", "minimize": "yellow", "maximize": "green", "restore": "green"}

# state -> (palette key, show glyph, pressed)
STATES = [
    ("active-center",               None,    False, False),
    ("hover-center",                None,    True,  False),
    ("pressed-center",              None,    True,  True),
    ("inactive-center",             "grey",  False, False),
    ("hover-inactive-center",       None,    True,  False),
    ("deactivated-center",          "faded", False, False),
    ("deactivated-inactive-center", "faded", False, False),
]


def defs(key, pal):
    base, light, dark, _ = PALETTES[pal]
    return f'''
    <radialGradient id="{key}-body" cx="0.5" cy="0.5" r="0.6">
      <stop offset="0" stop-color="{base}"/>
      <stop offset="0.35" stop-color="{base}"/>
      <stop offset="0.7" stop-color="{base}"/>
      <stop offset="1" stop-color="{dark}"/>
    </radialGradient>
    <linearGradient id="{key}-shine" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#ffffff" stop-opacity="0.38"/>
      <stop offset="1" stop-color="#ffffff" stop-opacity="0"/>
    </linearGradient>
    <radialGradient id="{key}-glow" cx="0.5" cy="1" r="0.75">
      <stop offset="0" stop-color="{light}" stop-opacity="0.3"/>
      <stop offset="1" stop-color="{light}" stop-opacity="0"/>
    </radialGradient>'''


def button(key, pal, glyph, pressed, x):
    _, _, dark, gcol = PALETTES[pal]
    dim = '<circle cx="8" cy="8" r="7" fill="#000" fill-opacity="0.22"/>' if pressed else ""
    g = GLYPHS[glyph].format(c=gcol) if glyph else ""
    return f'''
  <g id="{key}" transform="translate({x},0)">
    <rect width="16" height="16" fill="none" opacity="0"/>
    <circle cx="8" cy="8.4" r="7.4" fill="#000" fill-opacity="0.18"/>
    <circle cx="8" cy="8" r="7.2" fill="url(#{pal}-body)" stroke="{dark}" stroke-width="0.5"/>
    <ellipse cx="8" cy="11.6" rx="4.6" ry="2.6" fill="url(#{pal}-glow)"/>
    <ellipse cx="8" cy="4.4" rx="4.2" ry="2.5" fill="url(#{pal}-shine)"/>
    {dim}
    {g}
  </g>'''


for name, glyph in GLYPHS.items():
    colour = BUTTON_COLOUR[name]
    used = sorted({colour, "grey", "faded"})
    parts = []
    for i, (sid, pal, show, pressed) in enumerate(STATES):
        parts.append(button(sid, pal or colour, name if show else None, pressed, i * 20))
    width = len(STATES) * 20
    svg = f'''<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="16" viewBox="0 0 {width} 16">
  <defs>{"".join(defs(p, p) for p in used)}
  </defs>{"".join(parts)}
</svg>
'''
    with open(os.path.join(OUT, f"{name}.svg"), "w") as f:
        f.write(svg)
    print("wrote", name)
