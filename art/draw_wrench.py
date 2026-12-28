"""Render the Ballast Wrench from original geometry. Requires Python and Pillow."""
import math
from pathlib import Path

from PIL import Image, ImageDraw


OUT = Path(__file__).resolve().parent
SCALE = 10
INK = "#1d1826"
STEEL = "#b8cfdb"
LIGHT = "#ecf8f9"
canvas = Image.new("RGBA", (128 * SCALE, 128 * SCALE))
draw = ImageDraw.Draw(canvas)


def xy(x, y):
    # Coordinates follow the long axis of the wrench from counterweight to jaw.
    return (64 + (x + y) / math.sqrt(2), 64 + (y - x) / math.sqrt(2))


def points(nodes):
    """A pair specifies a corner. A quadruple adds a quadratic Bézier."""
    path = []
    for node in nodes:
        if len(node) == 2:
            path.append(node)
            continue
        x0, y0 = path[-1]
        xc, yc, x1, y1 = node
        for step in range(1, 17):
            t = step / 16
            u = 1 - t
            path.append((u*u*x0 + 2*t*u*xc + t*t*x1, u*u*y0 + 2*t*u*yc + t*t*y1))
    return [tuple(round(v*SCALE) for v in xy(x, y)) for x, y in path]


def line(nodes, color=INK, width=2, close=False):
    vertices = points(nodes)
    if close:
        vertices.append(vertices[0])
    draw.line(vertices, color, round(width*SCALE), joint="curve")
    r = width*SCALE/2
    for x, y in (vertices[0], vertices[-1]):
        draw.ellipse((x-r, y-r, x+r, y+r), fill=color)


def panel(nodes, color, border=0):
    draw.polygon(points(nodes), color)
    if border:
        line(nodes, width=border, close=True)


def star(x, y, radius, color):
    pts = []
    for dx, dy in [(0, -1), (.25, -.25), (.84, 0), (.25, .25),
                   (0, 1), (-.25, .25), (-.84, 0), (-.25, -.25)]:
        pts.append((round((x+dx*radius)*SCALE), round((y+dy*radius)*SCALE)))
    draw.line(pts+[pts[0]], INK, round(SCALE*5.0), joint="curve")
    draw.polygon(pts, color)


# Forged head and shaft. The jaw gap remains transparent.
body = [
    (-39, -12), (5, -12), (9, -12, 12, -17),
    (18, -28, 34, -29), (49, -30, 58, -21),
    (64, -16, 64, -12), (41, -12), (35, -6), (35, 6),
    (41, 12), (64, 12), (62, 20, 51, 26), (42, 31, 30, 29),
    (18, 28, 12, 17), (9, 12, 5, 12), (-39, 12),
]
panel(body, STEEL)
panel([(-35, 4), (6, 4), (12, 4, 17, 12), (25, 28, 57, 18),
       (51, 26), (42, 31, 30, 29), (18, 28, 12, 17),
       (9, 12, 5, 12), (-35, 12)], "#7186a2")
panel([(26, -2), (38, -19), (59, -19), (64, -12), (41, -12),
       (35, -6), (35, 6), (41, 12), (32, 12)], "#7c92aa")
panel([(-32, -12), (5, -12), (9, -12, 12, -17),
       (18, -28, 34, -29), (49, -30, 58, -21), (39, -22),
       (25, -23, 19, -13), (15, -6, 8, -6), (-32, -6)], LIGHT)
panel([(36, 7), (42, 11), (61, 12), (57, 16), (40, 16)], LIGHT)
line([(-29, -1), (5, -1)], "#59728d", 5)
line([(-26, 2), (4, 2)], LIGHT, 1.8)
line([(20, -7), (29, -14)], "#f9ffff", 3)
line([(21, -1), (25, -4)], LIGHT, 2)
line(body, width=5.6, close=True)

# Orange copper ballast, clamped on the blunt end of the wrench.
weight = [(-60, -16), (-55, -23), (-31, -23), (-25, -17),
          (-25, 17), (-31, 23), (-55, 23), (-60, 16)]
panel(weight, "#ff9234")
panel([(-60, -16), (-55, -23), (-31, -23), (-25, -17),
       (-31, -14), (-54, -14)], "#ffda79")
panel([(-60, -16), (-53, -13), (-53, 14), (-60, 16)], "#c25a26")
panel([(-60, 16), (-54, 13), (-30, 13), (-25, 17), (-31, 23), (-55, 23)], "#a63e23")
panel([(-31, -14), (-25, -17), (-25, 17), (-31, 13)], "#ed6a24")
line([(-58, -10), (-26, -10)], "#633123", 2.6)
line([(-58, 10), (-26, 10)], "#633123", 2.6)
line([(-50, -17), (-38, -17)], "#fff2bc", 3.2)
line([(-49, 15), (-40, 15)], "#ffb044", 2.5)
line(weight, width=5.5, close=True)

# A single recessed hex bolt.
bolt = [(-53, 0), (-48, -9), (-37, -9), (-32, 0), (-37, 9), (-48, 9)]
panel(bolt, "#90a5b7")
panel([(-53, 0), (-48, -9), (-37, -9), (-32, 0)], "#edfafa")
line(bolt, width=3.4, close=True)
line([(-46, 0), (-39, 0)], INK, 3.5)

star(29, 27, 9, "#ffd86b")
star(98, 91, 7, "#fff8d4")

icon = canvas.resize((128, 128), Image.Resampling.LANCZOS)
icon.save(OUT / "wrench.png", optimize=True)
preview = Image.new("RGBA", (680, 320), "#282634")
for x, size in ((155, 264), (380, 128), (500, 64), (578, 40), (641, 32)):
    image = canvas if size > 128 else icon
    scaled = image.resize((size, size), Image.Resampling.LANCZOS)
    preview.alpha_composite(scaled, (x-size//2, 160-size//2))
preview.save(OUT / "wrench_preview.png", optimize=True)
