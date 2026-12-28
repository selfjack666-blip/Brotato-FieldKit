"""Small supersampled drawing primitives shared by the portraits and gear."""
from math import sin, cos, radians, pi
from PIL import Image, ImageDraw

INK = "#211b2d"
SNOW = "#fffdf1"
GOLD = "#ffca44"
RED = "#fb4858"
CYAN = "#49eaf7"
BLUE = "#3770c9"
VIOLET = "#8365ef"
STEEL = "#7793b3"
WHITE = "#ffffff"
LIGHT = "#d6f2ff"
SHADE = "#464462"
BROWN = "#9b4931"
ORANGE = "#ff8135"
GREEN = "#69dc65"
DARK = "#273151"


def polar(x, y, radius, a):
    return (x + radius * cos(radians(a)), y + radius * sin(radians(a)))


def circle(x, y, r, n, angle=-90):
    return [polar(x, y, r, angle + 360 * i / n) for i in range(n)]


def curve(a,b,c,n=14):
    return [tuple((1-i/n)**2*p+2*i/n*(1-i/n)*q+(i/n)**2*r for p,q,r in zip(a,b,c))
            for i in range(n+1)]


class Ink:
    def __init__(self, size=150, scale=6):
        self.s = scale
        self.size = size
        self.img = Image.new("RGBA", (size*scale, size*scale))
        self.d = ImageDraw.Draw(self.img)

    def xy(self, p):
        return tuple(round(x*self.s) for x in p)

    def line(self, ps, color=INK, w=2.5):
        points = [self.xy(p) for p in ps]
        self.d.line(points, color, width=round(w*self.s), joint="curve")
        for x,y in (ps[0],ps[-1]):
            self.o(x,y,w/2,color,0)

    def p(self, ps, color, w=2.5, edge=INK):
        self.d.polygon([self.xy(p) for p in ps], color)
        if w:
            self.line(ps+[ps[0]], edge, w)

    def e(self, box, color, w=2.5, edge=INK):
        self.d.ellipse(self.xy(box), color, outline=edge if w else None, width=round(w*self.s))

    def o(self,x,y,r,color,w=2.5,edge=INK):
        self.e((x-r,y-r,x+r,y+r),color,w,edge)

    def box(self,a,b,c,d,r,color,w=2.5,edge=INK):
        self.d.rounded_rectangle(self.xy((a,b,c,d)),round(r*self.s),fill=color,
                                 outline=edge if w else None, width=round(w*self.s))

    def rod(self,a,b,w,color,edge=INK,border=2.5):
        self.line([a,b],edge,w+2*border)
        self.line([a,b],color,w)

    def spark(self,x,y,r,c=SNOW,w=0):
        self.p([(x,y-r),(x+r*.24,y-r*.24),(x+r*.72,y),(x+r*.24,y+r*.24),
                (x,y+r),(x-r*.24,y+r*.24),(x-r*.72,y),(x-r*.24,y-r*.24)],c,w)

    def star(self,x,y,r,c=GOLD,w=2):
        self.p([polar(x,y,r*(1 if i%2==0 else .5),i*36-90) for i in range(10)],c,w)

    def bolt(self,x,y,s,c=GOLD,w=2):
        self.p([(x+s*u,y+s*v) for u,v in [(-2,-10),(7,-10),(1,-2),(7,-2),
             (-6,12),(-2,2),(-8,2)]],c,w)

    def leaf(self,a,b,k,c=GREEN,w=2.5):
        x,y=(a[0]+b[0])/2,(a[1]+b[1])/2
        dx,dy=a[0]-b[0],a[1]-b[1]
        self.p(curve(a,(x+k*dy,y-k*dx),b)+curve(b,(x-k*dy,y+k*dx),a),c,w)
        self.line([a,(x,y)],INK,w*.63)

    def finish(self,size=128,bbox=None):
        image=self.img.crop(self.xy(bbox)) if bbox else self.img
        return image.resize((size,size),Image.Resampling.LANCZOS)
