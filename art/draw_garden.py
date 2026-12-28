"""Original item icons for Field Kit. Run with Python 3 and Pillow 10+."""
from pathlib import Path
from math import sqrt

from PIL import Image, ImageDraw


OUT = Path(__file__).resolve().parent
S = 10
INK = "#1d1826"


class Art:
    """Draw at 10x resolution. A four-number node represents a quadratic curve."""

    def __init__(self):
        self.canvas = Image.new("RGBA", (128 * S, 128 * S))
        self.pen = ImageDraw.Draw(self.canvas)

    @staticmethod
    def _path(nodes):
        result = []
        for node in nodes:
            if len(node) == 2:
                result.append(node)
                continue
            x0, y0 = result[-1]
            cx, cy, x1, y1 = node
            for t in range(1, 25):
                b = t / 24
                a = 1 - b
                result.append((a*a*x0 + 2*a*b*cx + b*b*x1, a*a*y0 + 2*a*b*cy + b*b*y1))
        return [(round(x*S), round(y*S)) for x, y in result]

    def oval(self, box, color, rim=0):
        coords = tuple(round(v*S) for v in box)
        self.pen.ellipse(coords, color)
        if rim:
            p = round(rim*S*.5)
            x1, y1, x2, y2 = coords
            self.pen.ellipse((x1-p, y1-p, x2+p, y2+p), outline=INK, width=2*p)

    def line(self, nodes, color, width, loop=False):
        path = self._path(nodes)
        if loop:
            path.append(path[0])
        self.pen.line(path, color, round(width*S), joint="curve")
        r = round(width*S/2)
        for x, y in [path[0], path[-1]]:
            self.pen.ellipse((x-r, y-r, x+r, y+r), color)

    def fill(self, nodes, color, rim=0):
        self.pen.polygon(self._path(nodes), color)
        if rim:
            self.line(nodes, INK, rim, True)

    def star(self, x, y, radius, color):
        path = [(x+u*radius, y+v*radius) for u, v in [
            (0,-1), (.24,-.24), (.85,0), (.24,.24),
            (0,1), (-.24,.24), (-.85,0), (-.24,-.24)
        ]]
        self.line(path, INK, 4, True)
        self.fill(path, color)

    def export(self, output):
        image = self.canvas.resize((128, 128), Image.Resampling.LANCZOS)
        image.save(OUT / output, optimize=True)
        return image


def nursery():
    a = Art()
    # A bell-shaped, blue tinted cloche with a cool rim and two reflections.
    bell = [(20,84), (20,53), (20,29,38,17), (51,8,64,8),
            (82,8,96,22), (108,34,108,53), (108,84)]
    a.fill(bell, "#78cad2")
    a.fill([(26,81), (26,51), (27,31,42,22), (54,13,66,14),
            (86,14,96,34), (102,42,101,57), (99,78)], "#b6f1df")
    a.fill([(27,73), (62,80,99,48), (101,73), (99,82), (26,83)], "#66b0b7")
    a.line(bell, INK, 5.6, True)
    a.line([(29,49), (30,28,54,20)], "#f1fffa", 5.4)
    a.line([(29,59), (29,65)], "#f1fffa", 4.5)
    a.line([(98,60), (98,70)], "#c8fbef", 3.5)

    # Fired clay body, dark potting soil, and a wide overhanging lip.
    pot = [(26,86), (102,86), (94,110), (92,116,83,117),
           (64,120,45,117), (36,116,34,110)]
    a.fill(pot, "#d2703c")
    a.fill([(36,107), (80,111,90,97), (100,92), (93,113),
            (87,120,44,117)], "#9e4335")
    a.line([(40,101), (43,109), (46,110)], "#ffb660", 4.5)
    a.line(pot, INK, 5.6, True)
    a.fill([(21,85), (30,69,48,73), (58,65,74,71), (92,67,107,85)],
           "#774137", 4)
    a.line([(35,78), (42,75,47,77)], "#cc7a4a", 2.5)
    a.line([(80,76), (84,74,89,76)], "#cc7a4a", 2.5)
    rim = [(18,79), (61,85,110,79), (114,79,114,84),
           (113,91), (113,94,108,95), (64,103,20,95), (15,95,15,91),
           (14,84), (14,79,18,79)]
    a.fill(rim, "#ff9952")
    a.fill([(19,90), (74,96,99,83), (111,81), (112,93),
            (65,103,18,94)], "#dc602e")
    a.line([(23,85), (35,87,51,87)], "#ffdc92", 3.5)
    a.line(rim, INK, 5.2)

    # Stalk and two tapered leaves with distinct light and dark halves.
    stalk = [(62,76), (58,58,68,43)]
    a.line(stalk, INK, 9.5)
    a.line(stalk, "#669e38", 4.2)
    left = [(59,61), (39,65,35,35), (62,33,60,56), (59,61)]
    a.fill(left, "#89e65c")
    a.fill([(36,36), (47,48,58,52), (59,60), (39,65,36,36)], "#1d9a65")
    a.line(left, INK, 4.5)
    a.line([(48,48), (61,61)], "#215441", 3.5)
    a.line([(42,40), (48,39,52,43)], "#d5ff8c", 2.8)
    right = [(63,69), (66,46,94,49), (94,72,63,69)]
    a.fill(right, "#4bcb78")
    a.fill([(65,68), (83,62,94,50), (94,72,65,68)], "#168168")
    a.line(right, INK, 4.5)
    a.line([(64,69), (80,60)], "#215441", 3.5)
    a.line([(73,57), (80,53,86,54)], "#aefb80", 2.8)

    # A single ripe gold fruit, shaded at the lower edge.
    a.line([(72,26), (73,21,80,19)], INK, 4.8)
    a.oval((60,24,86,49), "#ffac25")
    a.oval((61,24,82,43), "#ffdc39")
    a.oval((66,28,72,34), "#ffffd9")
    a.oval((60,24,86,49), None, 4.6)
    a.star(20,23,8.5, "#ffe489")
    a.star(109,38,7, "#faffed")
    return a


def ember():
    a = Art()

    def match(x1, y1, x2, y2, scorched):
        length = sqrt((x1-x2)**2 + (y1-y2)**2)
        dx, dy = (x2-x1)/length, (y2-y1)/length

        def p(x, y):
            return (x1+x*dx-y*dy, y1+x*dy+y*dx)

        def local(nodes):
            return [p(*pair) for pair in nodes]

        shaft = local([(0,-6),(length,-6),(length,6),(0,6)])
        a.fill(shaft, "#f8cb81")
        a.fill(local([(0,0),(length,0),(length,6),(0,6)]), "#be7548")
        a.line(local([(7,-3),(length-19,-3)]), "#ffefbd", 2.5)
        if scorched:
            a.fill(local([(length-22,-6),(length,-6),(length,6),
                          (length-17,6),(length-15,1)]), "#5e3640")
        a.line(shaft, INK, 5, True)
        tip = local([(-12,-5),(-6,-10),(3,-11),(10,-8),(13,-3),
                     (13,3),(8,9),(0,11),(-9,8),(-12,5)])
        tip = [(x+x2-x1,y+y2-y1) for x,y in tip]
        a.fill(tip, "#f64535")
        a.fill([tip[0], p(length-3,0), tip[3], *tip[4:]], "#ad263b")
        a.line(tip, INK, 4.6, True)
        a.line([p(length-4,-5),p(length+3,-6)], "#ffa069", 3.6)

    # The cold match sits behind the burning one.
    match(26,113,98,44,False)
    fire = [(44,72), (25,70,18,54), (12,41,20,25),
            (21,38,31,39), (26,21,45,7), (43,22,56,27),
            (70,33,69,46), (74,43,77,37), (81,60,63,68),
            (54,73,44,72)]
    a.fill(fire, "#ff6329")
    a.fill([(19,40), (28,58,44,58), (65,61,77,39),
            (81,60,63,68), (37,81,19,54)], "#e53524")
    a.fill([(24,46), (33,54,39,47), (45,40,41,28),
            (56,34,56,47), (62,42,61,37), (73,54,57,64),
            (31,75,24,46)], "#ffc42a")
    a.fill([(35,57), (44,57,47,42), (55,50,53,56),
            (59,54,60,49), (61,65,46,65)], "#fff59e")
    a.line(fire, INK, 5.3)
    a.line([(36,33), (34,27,39,20)], "#ffb24b", 3.8)
    match(100,113,43,61,True)
    # Little licks of fire and flying embers, separated for a crisp silhouette.
    a.fill([(69,24), (63,14,71,9), (77,17,69,24)], "#ffbb28", 3.6)
    a.fill([(14,73), (7,67,11,60), (19,66,14,73)], "#ff8322", 3.4)
    a.star(109,76,7.4, "#ffd75e")
    a.star(94,18,5.8, "#fff0a3")
    return a


def main():
    board = Image.new("RGBA", (680, 570), "#282634")
    for center, item, output in [(142, nursery(), "nursery.png"), (427, ember(), "ember.png")]:
        icon = item.export(output)
        for x, size in ((155,264), (380,128), (500,64), (578,40), (641,32)):
            source = item.canvas if size > 128 else icon
            scaled = source.resize((size, size), Image.Resampling.LANCZOS)
            board.alpha_composite(scaled, (x-size//2, center-size//2))
    board.save(OUT / "garden_preview.png", optimize=True)


if __name__ == "__main__":
    main()
