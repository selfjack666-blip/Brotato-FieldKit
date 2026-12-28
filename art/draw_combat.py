"""Render the two combat items from vector geometry, using Python and Pillow."""
from math import cos, sin, radians
from pathlib import Path

from PIL import Image, ImageDraw


OUT = Path(__file__).resolve().parent
K = 10
INK = "#1d1826"
WHITE = "#ffffff"
MINT = "#a3ffeb"


class Art:
    def __init__(self):
        self.image = Image.new("RGBA", (128*K, 128*K))
        self.d = ImageDraw.Draw(self.image)
        self.angle = 0
        self.scale = 1.0
        self.center_x = 64

    def point(self, x, y):
        a = radians(self.angle)
        dx, dy = (x-64)*self.scale, (y-64)*self.scale
        return (round((self.center_x+dx*cos(a)-dy*sin(a))*K),
                round((64+dx*sin(a)+dy*cos(a))*K))

    def path(self, pts):
        line = []
        for p in pts:
            if len(p) == 2:
                line.append(p)
                continue
            x, y = line[-1]
            a, b, c, d = p
            for i in range(1, 25):
                v = i/24
                u = 1-v
                line.append((u*u*x+2*u*v*a+v*v*c, u*u*y+2*u*v*b+v*v*d))
        return [self.point(*pt) for pt in line]

    def line(self, pts, color=INK, width=2, close=False):
        p = self.path(pts)
        self.d.line(p + p[:1] if close else p, color, round(width*K), joint="curve")
        r = round(width*K/2)
        for x, y in [p[0], p[-1]]:
            self.d.ellipse((x-r, y-r, x+r, y+r), fill=color)

    def fill(self, pts, color, border=0):
        self.d.polygon(self.path(pts), fill=color)
        if border:
            self.line(pts, INK, border, True)

    def circle(self, x, y, r, color, border=0):
        x, y = self.point(x, y)
        r, w = round(r*K*self.scale), round(border*K)
        self.d.ellipse((x-r, y-r, x+r, y+r), fill=color, outline=INK, width=w)

    def star(self, x, y, r, color):
        p = [(x+r*a, y+r*b) for a, b in [
            (0,-1), (.24,-.24), (.87,0), (.24,.24),
            (0,1), (-.24,.24), (-.87,0), (-.24,-.24),
        ]]
        self.line(p, INK, 5, True)
        self.fill(p, color)


def medic_mitt():
    g = Art()
    g.angle = 24
    g.scale = .91
    g.center_x = 68
    # Inflated knuckle pad tapers into the palm and wrist.
    glove = [(29,93), (31,82,24,72), (14,60,17,37),
             (19,7,51,7), (75,4,89,17), (102,27,98,53),
             (102,73,86,94), (29,93)]
    g.fill(glove, "#f34046")
    g.fill([(18,37), (21,6,54,8), (79,5,90,19),
            (68,11,44,20), (26,27,18,54)], "#ff8c6a")
    g.fill([(17,50), (24,68,38,72), (65,82,79,57),
            (89,40,88,17), (103,30,98,53),
            (102,72,86,94), (29,93), (32,82,24,72),
            (18,66,17,50)], "#b2153b")
    g.fill([(28,83), (53,84,68,71), (86,60), (98,65),
            (87,95), (29,93)], "#771f39")
    g.line(glove, INK, 5.6, True)
    g.line([(27,32), (32,19,49,16)], "#ffeded", 4.8)
    g.line([(57,15), (63,15)], "#ffddb6", 3.7)
    g.line([(78,26), (82,34,79,40)], "#ff7968", 2.7)
    # Stitched medical badge, with the green cross aligned to the cuff.
    g.circle(53,48,21.5,"#e1f2f3",3.5)
    g.circle(52,46,17.5,WHITE)
    cross = [(47.5,33), (58.5,33), (58.5,42.5), (68,42.5),
             (68,53.5), (58.5,53.5), (58.5,63), (47.5,63),
             (47.5,53.5), (38,53.5), (38,42.5), (47.5,42.5)]
    g.fill(cross, "#18c67c")
    g.fill([(38,50.5), (47.5,50.5), (47.5,53.5), (38,53.5)], "#009a6d")
    g.fill([(56,50.5), (56,60), (47.5,60), (47.5,63),
            (58.5,63), (58.5,53.5), (68,53.5), (68,45),
            (65,45), (65,50.5)], "#009a6d")
    g.line(cross, "#135050", 1.8, True)
    # Tucked thumb lobe with a sharp seam at the base.
    thumb = [(61,86), (79,79,80,64), (81,51,93,47),
             (108,42,111,58), (116,75,99,85), (88,92,84,95)]
    g.fill(thumb, "#ff504c")
    g.fill([(65,86), (105,76,108,51), (116,61,109,74),
            (103,85,84,94)], "#b3163f")
    g.line(thumb, INK, 5)
    g.line([(87,61), (89,52,98,52)], "#ffe7cc", 3.7)
    g.line([(52,77), (60,78,66,76)], "#7e122e", 3)
    # White boxing tape wraps over the red wrist.
    wrist = [(26,89), (26,85,31,85), (86,85),
             (92,85,92,90), (92,113), (92,119,86,119),
             (32,119), (26,119,26,114), (26,89)]
    g.fill(wrist, "#f8f9ef")
    g.fill([(26,92), (92,88), (92,95), (26,103)], "#ccdce3")
    g.fill([(26,107), (89,114), (90,119), (26,119)], "#b5c6d5")
    g.fill([(73,85), (91,86), (91,118), (73,119), (77,108),
            (76,95), (68,95)], "#8294b4")
    g.line([(27,101), (91,93)], "#44546c", 2.4)
    g.line([(29,107), (91,113)], "#44546c", 2.3)
    g.line([(55,98), (70,111)], "#788a9f", 1.9)
    g.line([(35,91), (58,91)], WHITE, 3.2)
    g.line(wrist, INK, 5.2, True)
    g.angle = 0
    g.scale = 1
    g.center_x = 64
    g.star(21,27,8,"#a1ffcc")
    g.star(97,109,6.5,"#fff6ac")
    return g.image


def phase_prism():
    g = Art()
    # A broad triangular crystal, slightly turned to expose the right edge.
    shell = [(12,98), (53,17), (62,12), (72,17),
             (115,89), (103,108), (24,112)]
    g.fill(shell, "#6559f5")
    g.fill([(13,98), (53,17), (62,12), (56,34),
            (30,92), (24,111)], "#9edcff")
    g.fill([(53,17), (62,12), (72,17), (88,46), (69,39),
            (59,29), (48,35)], "#f0e4ff")
    g.fill([(59,29), (69,39), (72,17), (115,89), (103,108),
            (91,91)], "#422fa8")
    g.fill([(69,39), (72,17), (115,89), (100,76)], "#9155eb")
    g.fill([(13,98), (30,92), (91,91), (115,89),
            (103,108), (24,112)], "#412795")
    g.fill([(30,92), (59,29), (91,91)], "#4346cf")
    g.fill([(30,92), (61,66), (59,29)], "#3fa9ff")
    g.fill([(61,66), (91,91), (30,92)], "#933ef0")
    g.fill([(30,92), (51,87), (61,66), (90,91)], "#c376ff")
    g.fill([(24,111), (30,92), (61,104)], "#57a6ff")
    g.fill([(91,91), (103,108), (84,104), (73,95)], "#716aff")
    g.line([(13,98), (30,92), (59,29), (62,13)], "#dbfbff", 3.1)
    g.line([(59,29), (91,91), (103,108)], "#c5a5ff", 2.8)
    g.line([(30,92), (91,91), (113,89)], "#ebc4ff", 2.9)
    g.line([(32,103), (46,102)], "#affcff", 3)
    g.line([(64,46), (69,55)], "#969fff", 2)
    g.line([(42,49), (50,32)], WHITE, 4)
    g.line(shell, INK, 5.6, True)
    # Unbroken beam passing through the facets, flaring at the exit.
    ray = [(7,76), (41,66), (80,55), (96,45), (120,36),
           (108,49), (121,48), (96,60), (80,66), (41,75),
           (7,84), (12,79)]
    g.fill(ray, "#3bf4ff", 5)
    g.fill([(35,68), (69,59), (92,49), (116,39),
            (104,49), (114,50), (84,63), (42,72)], MINT)
    g.fill([(8,81), (43,69), (75,60), (114,41), (103,51),
            (82,60), (44,72)], WHITE)
    g.fill([(77,57), (82,33), (85,55), (107,58),
            (87,62), (89,81), (79,64), (61,68)], "#74ffff")
    g.fill([(78,57), (82,43), (84,56), (98,58),
            (85,61), (87,72), (80,62), (65,66)], WHITE)
    g.star(23,27,8.5,"#f3c6ff")
    g.star(98,18,6,"#80fdff")
    return g.image


if __name__ == "__main__":
    preview = Image.new("RGBA", (680, 640), "#282634")
    for row, (name, art) in enumerate([("mitt", medic_mitt()), ("prism", phase_prism())]):
        icon = art.resize((128,128), Image.Resampling.LANCZOS)
        icon.save(OUT / (name + ".png"), optimize=True)
        for x, size in [(155,264),(380,128),(500,64),(578,40),(641,32)]:
            scaled = (art if size > 128 else icon).resize((size,size), Image.Resampling.LANCZOS)
            preview.alpha_composite(scaled,(x-size//2,160+row*320-size//2))
    preview.save(OUT / "combat_preview.png", optimize=True)
