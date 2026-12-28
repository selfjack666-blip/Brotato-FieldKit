"""Sparse ink layers for the game's own body, aligned to a 150px canvas.

The same accessories are composed on an original ink silhouette for the
selection tile. Source pixels from the base game are never copied.
"""
from pathlib import Path
from PIL import Image
from ink import Ink, curve, polar, circle

ART = Path(__file__).resolve().parent
BLACK = "#090909"
GREY = "#6b6b6c"
IRON = "#3e4043"
MILK = "#fff"
CYAN = "#65c0d6"
GOLD = "#e8b546"
GREEN = "#96c788"
RED = "#bf5254"
VIOLET = "#ae87cb"
ORANGE = "#e78438"
CREW = ["arc","rig","bloom","guard","mark","fuse"]


def base(b):
    outline = curve((74,35),(91,33),(103,64))+curve((103,64),(121,108),(79,111))
    outline += curve((79,111),(33,114),(45,74))+curve((45,74),(55,39),(74,35))
    b.p(outline,MILK,5.2,BLACK)
    b.p(curve((47,81),(46,109),(92,106))+curve((92,106),(40,120),(47,81)),"#d6d3d3",0)
    b.line(outline+[outline[0]],BLACK,4.7)


def eye(a,x,y):
    a.e((x-3.0,y-5.3,x+3.0,y+5.3),BLACK,0)


def lens(a,x,y,r,c):
    a.o(x,y,r,IRON,3.3,BLACK)
    a.o(x,y,r-3.3,c,2.3,BLACK)
    a.line([(x-r*.38,y+.3),(x-.2,y-r*.32)],MILK,2.1)


def bolt(a,x,y):
    a.p([(x-1,y-9),(x+8,y-10),(x+3,y-3),(x+8,y-3),(x-5,y+11),(x-2,y+2),(x-8,y+2)],CYAN,3.2,BLACK)


def arc(h,f):
    # An electric headband, with most of the native face exposed.
    h.line([(56,60),(43,46),(38,45)],BLACK,5.5)
    h.line([(56,60),(43,46),(38,45)],GREY,2.5)
    bolt(h,36,38)
    h.p(curve((44,62),(73,65),(106,55))+[(110,64)]+curve((110,64),(79,76),(41,71)),GREY,3.5,BLACK)
    h.o(47,67,11,IRON,3.6,BLACK)
    h.o(47,67,5,CYAN,2,BLACK)
    f.p([(57,66),(80,69),(86,67),(111,61),(109,76),(94,81),(84,75),(76,82),(61,80)],BLACK,2.5,BLACK)
    f.p([(62,69),(79,72),(74,78),(64,76)],CYAN,0)
    f.p([(90,70),(107,66),(105,73),(94,77)],CYAN,0)
    f.line([(81,91),(91,93),(96,89)],BLACK,3.1)
    f.line([(63,87),(60,93)],BLACK,2.0)
    f.line([(67,87),(64,93)],BLACK,2.0)


def rig(h,f):
    h.p(curve((41,57),(46,28),(73,28))+curve((73,28),(98,27),(105,56)),GOLD,4.0,BLACK)
    h.p([(63,50),(67,26),(77,25),(74,50)],"#b48936",3,BLACK)
    h.p(curve((38,52),(70,57),(114,51))+[(115,58)]+curve((115,58),(65,65),(37,59)),GOLD,3.6,BLACK)
    h.box(40,43,57,52,3,IRON,2.5,BLACK)
    h.o(96,47,10,IRON,3.3,BLACK)
    h.o(96,47,5,"#ffe996",1.7,BLACK)
    f.line([(44,68),(69,74)],BLACK,7.5)
    lens(f,69,74,12.7,GOLD)
    eye(f,96,72)
    f.line([(87,65),(101,68)],BLACK,3.5)
    f.line([(78,93),(94,93)],BLACK,3)
    f.rod((92,93),(111,98),2.6,GREY,BLACK,1.8)
    f.line([(108,101),(113,95)],BLACK,3)


def bloom(h,f):
    h.p(curve((45,55),(48,31),(72,33))+curve((72,33),(103,30),(106,56)),GREY,3.6,BLACK)
    h.line([(75,37),(73,28)],BLACK,5)
    h.p(curve((74,32),(49,31),(48,13))+curve((48,13),(69,10),(74,32)),GREEN,3.4,BLACK)
    h.p(curve((74,31),(82,9),(98,12))+curve((98,12),(98,31),(74,31)),GREEN,3.4,BLACK)
    h.p(curve((38,51),(84,58),(114,51))+[(115,59)]+curve((115,59),(74,65),(38,59)),GREEN,3.6,BLACK)
    f.rod((44,68),(94,73),4,GREY,BLACK,1.8)
    for x in [69,96]:
        f.o(x,72,12.5,"#c5e4b0",3.2,BLACK)
        eye(f,x+1,72)
    f.line(curve((77,89),(81,97),(89,89)),BLACK,2.8)
    for x,y in [(60,85),(65,89),(67,84)]:
        f.o(x,y,1.55,BLACK,0)


def guard(h,f):
    h.p(curve((40,69),(40,26),(75,27))+curve((75,27),(108,27),(109,63))
        +[(94,59),(68,61),(52,72)],RED,3.9,BLACK)
    h.p([(66,30),(75,26),(88,29),(83,36),(79,55),(70,55)],IRON,3.2,BLACK)
    h.box(35,54,59,93,10,RED,3.9,BLACK)
    h.line([(44,63),(44,80)],"#ed9793",3.3)
    h.box(102,58,116,87,6,RED,3.4,BLACK)
    f.line([(60,64),(79,73)],BLACK,5)
    f.line([(88,73),(101,66)],BLACK,4.7)
    eye(f,72,74)
    eye(f,93,74)
    f.p([(72,94),(77,87),(94,88),(97,95)],MILK,3,BLACK)
    f.line([(84,89),(84,94)],BLACK,1.8)
    f.line([(65,85),(61,91)],BLACK,2.5)


def mark(h,f):
    h.p([(46,52),(53,35),(67,27),(84,36),(98,33),(103,55)],GREY,4,BLACK)
    h.p([(50,41),(74,48),(99,42),(102,51),(77,57),(48,51)],VIOLET,2.8,BLACK)
    h.p(curve((25,47),(69,61),(120,40))+curve((120,40),(119,58),(80,61))
        +curve((80,61),(33,70),(25,47)),IRON,4.0,BLACK)
    h.star(68,49,7,GOLD,1.5)
    eye(f,70,74)
    f.line([(60,67),(77,70)],BLACK,3.6)
    f.line([(95,79),(97,91)],BLACK,2.5)
    lens(f,95,72,13,VIOLET)
    f.line([(95,65),(95,79)],BLACK,1.6)
    f.line([(88,72),(102,72)],BLACK,1.6)
    f.line(curve((74,94),(87,94),(92,88)),BLACK,3.0)


def fuse(h,f):
    for x,dx in [(53,-11),(68,-3)]:
        h.rod((x,48),(x+dx,23),8,ORANGE,BLACK,2.8)
        h.line([(x+dx-2,32),(x+dx+5,30)],MILK,3)
    h.p(curve((42,66),(42,34),(76,33))+curve((76,33),(104,34),(107,59)),GREY,4.0,BLACK)
    h.p([(57,40),(107,35),(111,56),(63,61)],IRON,3.3,BLACK)
    h.p([(68,44),(101,41),(103,50),(70,55)],ORANGE,2.7,BLACK)
    f.line([(43,70),(100,71)],BLACK,7)
    for x,y in [(69,71),(97,71)]:
        lens(f,x,y,13,ORANGE)
    f.p(curve((67,87),(79,94),(99,84))+curve((99,84),(87,111),(67,87)),MILK,3.3,BLACK)
    f.line([(80,91),(81,97)],BLACK,2)
    f.line([(87,90),(89,96)],BLACK,2)
    f.p([(42,68),(49,62),(58,68),(55,81),(43,82)],IRON,3,BLACK)


def main():
    board = Image.new("RGBA",(6*158,202),"#463f39")
    for i,key in enumerate(CREW):
        b,h,f = Ink(),Ink(),Ink()
        base(b)
        globals()[key](h,f)
        for part,layer in [("hat",h),("face",f)]:
            layer.finish(150).save(ART/"radio"/f"{key}_{part}.png")
            b.img.alpha_composite(layer.img)
        tile = b.finish(128,(20,9,130,119))
        tile.save(ART/"radio"/f"{key}.png")
        board.alpha_composite(tile,(158*i+15,5))
        board.alpha_composite(b.finish(52,(20,9,130,119)),(158*i+53,138))
    board.save(ART/"lineup.png")


if __name__=="__main__":
    main()
