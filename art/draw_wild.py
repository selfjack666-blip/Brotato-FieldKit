"""Author the twelve small shop sprites with our existing ink primitives."""
from pathlib import Path
from math import sin, cos, pi
from PIL import Image
from ink import Ink, INK, GOLD, RED, STEEL, LIGHT, CYAN, SHADE, WHITE, SNOW, ORANGE, GREEN, VIOLET, circle, curve, polar

OUT = Path(__file__).resolve().parent
KEYS = "yeast scrapyard spool abacus dentures circus scope snakeeyes lastgun invoice busbar martyr".split()
RUBY, BRONZE, CREAM, MINT = "#ac2845", "#aa572b", "#ffe09b", "#86f6c4"


def draw(key):
    a = Ink(150, 5)
    if key == "yeast":
        # A lively loaf escapes a cracked test tube.
        a.box(35,69,110,136,23,"#98c4df",6)
        a.box(45,79,100,125,15,"#67b754",0)
        a.box(25,64,120,84,9,LIGHT,6)
        a.p([(45,86),(52,103),(65,101),(73,119),(69,99),(59,95),(60,84)],INK,1)
        a.o(48,56,25,BRONZE,6)
        a.o(99,57,30,BRONZE,6)
        a.o(69,43,33,ORANGE,6)
        a.box(34,41,120,70,12,ORANGE,0)
        for x,y in [(48,36),(86,27),(109,50)]:
            a.line([(x,y),(x+6,y+11)],CREAM,6)
        for x,y in [(57,58),(89,59)]:
            a.o(x,y,6,INK,0)
        a.p([(65,64),(78,64),(70,77)],SNOW,3)
        a.o(125,22,10,MINT,5)
        a.o(23,97,7,MINT,4)
        a.o(84,109,8,CREAM,3)
    elif key == "scrapyard":
        a.rod((23,65),(122,118),12,STEEL,border=5)
        a.rod((116,62),(28,120),12,STEEL,border=5)
        for x,y in [(122,118),(28,120)]:
            a.p(circle(x,y,17,6,17),STEEL,5)
            a.o(x,y,6,INK,0)
        a.p([(24,51),(115,45),(109,119),(91,134),(44,130),(27,116)],"#608e82",6)
        a.p([(40,76),(102,68),(99,114),(83,121),(43,115)],"#a0cec0",0)
        a.p([(27,63),(14,21),(47,37),(65,9),(89,35),(121,12),(115,55)],GOLD,6)
        a.rod((29,65),(114,56),11,ORANGE,border=5)
        a.p([(73,29),(86,44),(73,58),(58,45)],RED,4)
        for x in [50,83]:
            a.line([(x,89),(x+14,82)],INK,6)
            a.line([(x,80),(x+12,91)],INK,6)
        a.line([(61,105),(82,103)],INK,5)
    elif key == "spool":
        a.p([(18,91),(10,57),(37,32),(77,25),(125,41),(135,63),(114,100),(84,113),(35,106)],STEEL,6)
        a.p([(36,54),(54,94),(81,140),(112,90),(113,52)],SHADE,6)
        a.p([(63,94),(80,136),(89,99)],LIGHT,3)
        for y,w in [(95,18),(78,29),(61,39)]:
            a.rod((74-w,y+8),(74+w,y-3),9,CYAN,border=5)
        a.e((11,16,135,76),INK,6)
        a.e((17,20,129,69),GOLD,0)
        pts=[(73+cos(t*.15)*t*.77,44+sin(t*.15)*t*.33) for t in range(66)]
        a.line(pts,INK,6)
        a.line([(10,112),(26,113),(32,121)],CYAN,5)
        a.line([(135,79),(137,95),(122,109)],CYAN,5)
    elif key == "abacus":
        a.box(12,24,138,125,12,BRONZE,7)
        a.box(25,37,125,112,6,INK,3)
        for row,y in enumerate((51,75,99)):
            a.rod((26,y),(125,y),5,STEEL,border=2)
            for i,x in enumerate(([37,58,108],[47,91,112],[37,58,78])[row]):
                a.box(x-9,y-12,x+9,y+12,6,(GOLD,CYAN,ORANGE)[(i+row)%3],4)
                a.o(x-2,y-5,2.7,SNOW,0)
        for x in (23,126):
            for y in (33,117):
                a.o(x,y,4,STEEL,2)
        a.p([polar(106,108,29 if i%2==0 else 20,i*22.5) for i in range(16)],GOLD,5)
        a.o(106,108,10,INK,3)
    elif key == "dentures":
        a.p([(18,51),(32,30),(109,24),(137,42),(125,70),(37,81)],RUBY,6)
        a.p([(20,78),(50,102),(125,85),(136,99),(119,127),(48,135),(15,114)],RED,6)
        for top in [False,True]:
            for i in range(4):
                x=22+i*27
                y=(47 if top else 109)-i*3
                d=1 if top else -1
                tip=(32 if i in [0,3] else 22)*d
                a.p([(x,y),(x+24,y-3),(x+21,y+tip*.6),(x+14,y+tip),(x+6,y+tip*.7)],STEEL,4)
                a.p([(x+3,y+4*d),(x+14,y+3*d),(x+13,y+tip*.77)],LIGHT,0)
        a.spark(121,29,19,WHITE,4)
    elif key == "circus":
        a.p([(17,51),(117,14),(137,51),(125,66),(138,85),(33,131),(13,96),(24,77)],ORANGE,7)
        a.p([(30,55),(100,30),(121,79),(44,111)],CREAM,3)
        for i in range(4):
            a.o(109+i*5,36+i*12,3,INK,0)
        a.o(69,73,34,INK,0)
        a.p([(44,68),(43,39),(66,53),(87,37),(92,72),(80,91),(56,93)],VIOLET,5)
        a.e((51,56,83,83),SNOW,4)
        a.o(68,69,7,RUBY,2)
        for x in (58,74):
            a.p([(x-4,87),(x+6,86),(x+3,99)],WHITE,3)
        a.spark(123,106,17,GOLD,4)
    elif key == "scope":
        a.rod((43,133),(75,85),10,STEEL,border=4)
        a.rod((107,130),(72,81),10,STEEL,border=4)
        a.rod((26,91),(111,38),23,VIOLET,border=6)
        a.rod((39,84),(110,43),37,"#685293",border=5)
        a.rod((65,65),(109,41),45,VIOLET,border=5)
        a.o(109,43,31,STEEL,6)
        a.o(110,43,21,"#297ab3",4)
        a.e((96,27,122,45),CYAN,0)
        a.spark(112,37,12,WHITE,0)
        a.o(69,91,14,GOLD,5)
        a.spark(30,36,19,GOLD,4)
        a.spark(128,92,10,VIOLET,3)
    elif key == "snakeeyes":
        a.p([(14,45),(78,12),(136,39),(134,108),(74,138),(15,113)],"#6944b3",7)
        a.p([(15,46),(69,68),(74,136),(15,112)],VIOLET,5)
        a.p([(14,45),(76,11),(136,39),(70,69)],"#ccadff",5)
        for x,y in [(48,42),(77,30),(79,50),(104,38)]:
            a.e((x-7,y-4,x+7,y+4),INK,0)
        for x,y in [(34,69),(53,87),(36,102),(97,111),(118,63)]:
            a.o(x,y,7,INK,0)
        a.o(108,87,23,CREAM,5)
        a.p([(108,70),(115,84),(109,103),(101,88)],RUBY,3)
        a.spark(21,34,14,SNOW,3)
    elif key == "lastgun":
        a.p(circle(74,75,63,8,21),SHADE,7)
        a.o(74,75,52,STEEL,5)
        for i in range(6):
            x,y=polar(74,75,35,i*60-90)
            a.o(x,y,15,INK,0)
            a.o(x,y+2,9,SHADE,0)
        a.o(74,75,13,INK,0)
        a.o(74,39,21,GOLD,6)
        a.o(74,39,9,ORANGE,4)
        a.spark(94,27,19,SNOW,3)
    elif key == "invoice":
        a.p([(23,17),(113,17),(112,112),(94,133),(77,117),(60,136),(42,117),(23,133)],CREAM,6)
        a.box(17,12,120,35,9,SNOW,5)
        for x,y in [(33,53),(33,73),(33,93)]:
            a.line([(x,y),(x+28,y)],BRONZE,6)
            a.line([(x+43,y),(x+56,y)],RED,6)
        a.o(101,97,35,RUBY,6)
        a.o(101,97,25,RED,3,CREAM)
        a.line([(88,97),(114,97)],SNOW,8)
    elif key == "busbar":
        for i,c in enumerate([CYAN,RED,GOLD,GREEN]):
            x,y=polar(75,75,53,90*i)
            a.rod((75,75),(x,y),21,STEEL,border=5)
            a.box(x-16,y-15,x+16,y+15,6,c,5)
            for delta in (-1,1):
                p,q=polar(x,y,delta*7,90*i+90)
                a.line([polar(p,q,-4,i*90),polar(p,q,5,i*90)],INK,4)
        a.p(circle(75,75,38,8,22.5),SHADE,6)
        a.p(circle(75,75,26,8,22.5),VIOLET,4)
        a.bolt(74,74,1.75,SNOW,3)
    elif key == "martyr":
        a.p([(22,18),(64,34),(86,28),(128,14),(121,51),(133,87),(80,139),(19,94),(30,56)],RUBY,7)
        a.o(48,59,35,RED,6)
        a.o(101,56,35,RED,6)
        a.p([(21,68),(68,45),(127,62),(107,94),(80,130),(37,93)],RED,0)
        a.line([(73,29),(53,57),(76,72),(60,100),(78,127)],INK,7)
        a.p([(86,57),(105,39),(116,39),(113,96),(98,104),(99,63),(89,71)],SNOW,4)
        a.line([(29,52),(36,43),(44,40)],"#ffb4ae",5)
        a.spark(127,111,15,GOLD,4)
    else:
        raise ValueError(key)
    return a.finish()


if __name__=="__main__":
    sheet=Image.new("RGB",(6*150,2*150),"#192034")
    for i,key in enumerate(KEYS):
        sprite=draw(key)
        assert sprite.getbbox() and sprite.getbbox()[0]>0 and sprite.getbbox()[2]<128
        sprite.save(OUT/"radio"/(key+".png"))
        sheet.paste(sprite,(11+i%6*150,11+i//6*150),sprite)
    sheet.save(OUT/"wild_preview.png")
