"""Original inked Overdrive equipment. Run from the project root."""
from pathlib import Path
from PIL import Image
from ink import Ink, INK, SNOW, GOLD, RED, CYAN, BLUE, VIOLET, STEEL, LIGHT, SHADE
from ink import BROWN, ORANGE, GREEN, DARK, polar, circle, curve

OUT = Path(__file__).resolve().parent
MINT = "#a3ffbd"
PURPLE = "#ae77ff"
PEACH = "#ffc0a5"
BRASS = "#d98539"
PINK = "#ff709b"
FOREST = "#288454"


def plinth(a, x, y, c):
    a.p([(x-13,y),(x+9,y),(x+4,y+30),(x-21,y+30)],SHADE,4)
    for i in range(3):
        a.line([(x-11-i*2,y+7+i*7),(x+3-i*2,y+7+i*7)],c,3)
    a.p([(x-22,y+29),(x+4,y+29),(x+5,y+35),(x-23,y+35)],STEEL,3)


def weapon(key):
    a = Ink()
    if key == "rail":
        plinth(a,47,73,BLUE)
        a.box(8,55,121,86,9,INK,0)
        a.box(9,59,65,83,6,BLUE,3)
        a.p([(41,53),(132,53),(127,63),(75,68),(57,82),(42,82)],STEEL,4)
        a.p([(61,80),(85,72),(136,75),(131,87),(60,87)],BLUE,4)
        a.line([(72,69),(140,69)],CYAN,6)
        a.line([(81,69),(141,69)],SNOW,2)
        for x in (85,107):
            a.p([(x,48),(x+12,48),(x+7,66),(x-4,66)],CYAN,3.5)
            a.line([(x+2,53),(x+7,53)],SNOW,3)
        a.p([(20,54),(10,35),(43,54),(43,67)],CYAN,3.5)
        a.o(49,68,20,DARK,4)
        a.o(49,68,15,CYAN,2)
        a.bolt(49,67,1.15,SNOW,2.5)
        a.line([(63,56),(77,56)],SNOW,3)
    elif key == "hive":
        plinth(a,58,82,GOLD)
        for i in range(3):
            y=41+21*i
            a.box(83,y,136-i%2*5,y+18,5,SHADE,4)
            a.box(118,y-2,136,y+19,4,GOLD,3.5)
            a.line([(124,y+3),(131,y+3)],SNOW,2.5)
        a.p([(9,65),(25,47),(57,48),(57,99),(26,95)],BRASS,4)
        for y in (57,69,81):
            a.line([(27,y),(40,y+3)],INK,4)
        a.p(circle(71,70,42,6,0),GOLD,4)
        a.p(circle(71,70,33,6,0),SHADE,3)
        for x,y in [(71,54),(56,78),(86,78)]:
            a.p(circle(x,y,14,6,0),ORANGE,3)
            a.p(circle(x,y,8,6,0),GOLD,1.7)
            a.o(x-3,y-3,3.4,SNOW,0)
        a.line([(51,43),(81,43)],SNOW,3)
        a.p([(29,48),(14,21),(50,33),(56,40)],LIGHT,3)
    elif key == "sickle":
        a.rod((17,90),(99,62),16,BROWN,border=4)
        for i in range(4):
            x=28+i*10
            a.line([(x,80-i*3.4),(x+6,93-i*3.4)],GOLD,3.5)
        a.o(17,91,12,GOLD,3.5)
        a.o(17,91,5,SHADE,2)
        a.p(curve((66,40),(155,-3),(131,87))+curve((131,87),(120,120),(74,137))
            +curve((74,137),(118,95),(94,76))+[(80,75)],MINT,4)
        a.p(curve((71,41),(147,4),(128,83))+curve((128,83),(119,48),(96,58))
            +[(85,72)],FOREST,2.5)
        a.line(curve((112,66),(124,93),(94,116)),SNOW,5)
        a.leaf((79,58),(38,39),.38,GREEN,3.3)
        a.leaf((81,54),(62,16),.38,MINT,3.3)
        a.o(85,60,18,GOLD,4)
        a.p(circle(85,60,10,6,0),ORANGE,3)
        a.spark(91,52,9)
    elif key == "ram":
        a.box(10,42,64,109,12,SHADE,4)
        a.box(19,33,47,117,8,RED,4)
        a.line([(26,43),(26,100)],PINK,5)
        for y in (50,72,94):
            a.o(34,y,6,GOLD,3)
        a.p([(47,43),(82,29),(119,38),(127,99),(84,117),(47,107)],RED,4)
        for y in (33,58,83):
            a.box(95,y,137,y+30,9,STEEL,4)
            a.p([(114,y+3),(138,y+3),(138,y+17),(122,y+19)],LIGHT,3)
            a.o(111,y+15,6,INK,0)
            a.o(111,y+15,3,ORANGE,0)
        a.p([(58,50),(85,38),(94,59),(70,80),(93,89),(76,108),(52,87)],BROWN,3)
        a.p([(53,49),(77,55),(85,72),(65,94),(53,96),(68,71)],GOLD,3)
        a.box(55,95,102,119,9,RED,4)
        a.line([(62,101),(90,101)],PINK,4)
    elif key == "deed":
        plinth(a,46,79,PURPLE)
        a.p([(62,52),(130,52),(141,44),(141,80),(61,80)],SHADE,4)
        a.box(78,56,136,67,4,GOLD,3)
        a.line([(87,60),(118,60)],SNOW,2)
        a.p([(89,80),(128,80),(122,92),(93,92)],PURPLE,3)
        for x in (97,110,123):
            a.line([(x,72),(x+6,72)],LIGHT,2.5)
        a.p([(13,38),(25,36),(42,53),(20,68)],GOLD,4)
        a.box(11,53,65,88,7,VIOLET,3)
        a.o(60,69,30,GOLD,4)
        a.o(60,69,23,VIOLET,3)
        for x,y in circle(60,69,17,6,0):
            a.o(x,y,5,DARK,2)
            a.o(x-1,y-1,2.7,GOLD,0)
        a.star(60,69,13,SNOW,2)
        a.spark(77,42,11)
        a.o(27,107,8,GOLD,3)
    elif key == "nova":
        plinth(a,49,79,ORANGE)
        a.p([(15,48),(61,56),(127,31),(128,110),(64,91),(15,96)],RED,4)
        a.p([(43,64),(110,44),(89,63),(123,57),(122,80),(103,75),(112,92),(67,82)],GOLD,3)
        a.star(83,68,18,SNOW,2.8)
        a.box(108,27,134,115,7,GOLD,4)
        a.e((118,27,145,115),BROWN,4)
        for y in (46,71,96):
            a.e((124,y-11,140,y+11),INK,2)
            a.e((127,y-7,137,y+7),ORANGE,0)
        a.box(18,41,41,104,7,SHADE,4)
        for y in (49,64,79):
            a.line([(26,y),(32,y+9)],ORANGE,4)
        a.rod((21,69),(10,53),6,BRASS)
        a.spark(12,42,13,GOLD,2)
    return a


def goods(key):
    a = Ink()
    if key == "flywheel":
        a.p(curve((75,52),(31,6),(16,59))+curve((16,59),(14,91),(74,133))
            +curve((74,133),(137,89),(134,56))+curve((134,56),(121,7),(75,52)),RED,5)
        a.line(curve((26,64),(27,33),(52,44)),PEACH,6)
        a.rod((59,53),(49,18),13,BLUE,border=4)
        a.rod((81,45),(94,19),13,CYAN,border=4)
        for j in range(8):
            a.rod(polar(82,76,31,j*45),polar(82,76,43,j*45),15,STEEL,border=3.5)
        a.o(82,76,40,LIGHT,4)
        a.o(82,76,30,BLUE,3)
        a.o(82,76,22,CYAN,2.5)
        a.bolt(82,76,1.6,SNOW,3)
        a.spark(127,38,11)
    elif key == "oath":
        a.p([(20,42),(52,68),(75,22),(99,68),(132,42),(116,112),(77,126),(34,112)],"#ffdd9b",5)
        a.p([(24,50),(56,82),(74,42),(87,77),(99,71),(117,66),(82,102),(35,102)],BRASS,2.7)
        a.p([(35,88),(71,104),(120,81),(116,112),(74,127),(34,112)],GOLD,4)
        a.line([(84,103),(76,111),(85,114),(78,123)],INK,3.2)
        for x,y in [(17,37),(74,18),(134,36)]:
            a.o(x,y,10,RED,4)
            a.o(x-2,y-3,3.5,SNOW,0)
        a.p([(68,79),(85,98),(68,117),(51,98)],RED,4)
        a.spark(66,94,10)
        a.line([(47,60),(70,79),(41,74)],SNOW,3.5)
    elif key == "rings":
        a.rod((79,53),(92,17),12,BROWN,border=3.5)
        a.leaf((82,42),(39,11),.48,GREEN,4)
        a.leaf((83,42),(135,19),.42,MINT,4)
        a.e((23,45,141,137),BROWN,5)
        a.p([(15,73),(34,113),(60,130),(103,130),(123,116),(130,64)],BROWN,4)
        for x in (54,81,109):
            a.line([(x,109),(x+5,125)],INK,4)
        for r,c in [(60,BROWN),(53,"#ffd690"),(41,BRASS),(32,"#ffd690"),(21,BRASS)]:
            a.e((70-r,75-r*.76,70+r,75+r*.76),c,4 if r==60 else 2.8)
        a.p([(72,66),(60,59),(50,64),(49,74),(71,94),(92,74),(90,64),(80,59)],RED,3.5)
        a.spark(58,67,7)
    elif key == "twin":
        for x,c,hi in [(18,BLUE,CYAN),(71,BRASS,GOLD)]:
            a.box(x+13,19,x+41,37,5,STEEL,4)
            a.box(x,31,x+59,122,10,DARK,4)
            a.box(x+6,44,x+53,106,5,c,3)
            a.box(x+13,49,x+25,99,5,hi,0)
            a.line([(x+12,114),(x+47,114)],STEEL,3)
        a.rod((38,132),(110,132),6,INK)
        a.line([(38,120),(38,132),(111,132),(111,120)],INK,7)
        a.o(75,74,28,SNOW,4)
        a.bolt(75,74,2.0,GOLD,3)
    elif key == "mirror":
        for side in [-1,1]:
            x=75+36*side
            a.rod((x,107),(x-16*side,132),14,GOLD,border=4)
            a.e((x-33,15,x+33,112),GOLD,4.5)
            a.e((x-24,25,x+24,101),CYAN if side==1 else PINK,3)
            a.line([(x-12,64),(x+12,41)],SNOW,7)
            a.line([(x-7,74),(x+13,54)],SNOW,3)
        a.p([(76,26),(67,61),(82,71),(62,121),(93,74),(82,58)],SNOW,3.5)
    elif key == "ticket":
        a.p([(10,59),(105,14),(132,65),(37,114)],PURPLE,4)
        a.box(12,43,138,120,10,GOLD,5)
        a.box(19,50,131,111,6,"#fff1ad",2.8)
        for x in (39,75,111):
            a.box(x-16,56,x+16,103,5,SNOW,2.2)
            a.p([(x-10,64),(x+11,64),(x+11,71),(x,95),(x-8,95),(x+4,72),(x-10,72)],RED,2.2)
        a.spark(118,30,14,SNOW,3)
        a.spark(27,117,12,SNOW,2)
    elif key == "anchor":
        a.o(75,30,21,STEEL,5)
        a.o(75,30,10,LIGHT,3)
        a.rod((75,47),(75,118),19,STEEL,border=4)
        a.rod((40,58),(110,58),14,GOLD,border=4)
        a.p([(8,76),(49,92),(33,97)]+curve((33,97),(75,123),(117,97))
            +[(99,92),(140,76)]+curve((140,76),(129,121),(75,138))+curve((75,138),(18,121),(8,76)),STEEL,4)
        a.line([(75,49),(75,111)],LIGHT,5)
        a.o(75,80,14,GOLD,4)
        a.p(circle(75,80,7,6),BRASS,2)
    elif key == "axle":
        for x,y in [(12,46),(18,75),(12,103)]:
            a.rod((x,y),(x+81,y),9,CYAN,border=3.5)
        a.o(90,75,51,SHADE,5)
        a.o(90,75,42,BLUE,3)
        for x,y in circle(90,75,32,8):
            a.o(x,y,11,CYAN,3)
            a.o(x-2,y-4,4,SNOW,0)
        a.o(90,75,23,LIGHT,3)
        a.o(90,75,15,DARK,3)
        for dx in (0,21):
            a.line([(17+dx,53),(32+dx,75),(17+dx,97)],INK,16)
            a.line([(17+dx,53),(32+dx,75),(17+dx,97)],SNOW,8)
    elif key == "fold":
        a.p([(12,44),(55,15),(94,29),(138,8),(133,105),(90,134),(55,118),(15,139)],LIGHT,4)
        a.p([(55,15),(95,29),(90,134),(55,118)],VIOLET,3)
        for y in (52,108):
            a.line([(25,y),(46,y-12),(91,y+3),(125,y-15)],BLUE,3)
        a.e((27,49,125,99),PURPLE,4)
        a.e((38,59,114,89),DARK,3)
        a.line([(54,74),(96,74)],CYAN,4)
        a.p([(50,74),(65,64),(65,84)],CYAN,2.5)
        a.p([(100,74),(85,64),(85,84)],CYAN,2.5)
        a.spark(107,35,13,SNOW,2)
    elif key == "idle":
        for side in [-1,1]:
            for y in (50,77,104):
                x=75+side*37
                a.rod((x,y),(x+22*side,y-11),16,STEEL,border=3.5)
        a.box(28,21,122,129,14,SHADE,5)
        a.o(75,74,46,ORANGE,4)
        a.o(75,74,38,DARK,4)
        a.line([polar(75,74,30,t) for t in range(144,406,5)],RED,5)
        a.line([(75,74),(48,90)],SNOW,6)
        a.o(75,74,9,GOLD,3)
        a.bolt(82,107,1.5,GOLD,3)
    elif key == "tape":
        a.box(10,33,140,122,12,SHADE,5)
        a.box(17,39,133,110,10,MINT,3.5)
        a.box(26,52,124,90,14,FOREST,3)
        for x in [47,103]:
            a.o(x,71,17,SNOW,3)
            a.p(circle(x,71,10,7),DARK,2)
        a.p([(36,118),(43,96),(107,96),(116,118)],STEEL,3)
        for x in [57,93]:
            a.o(x,107,5,INK,0)
        for x in (42,72):
            a.p([(x,32),(x+31,12),(x+31,52)],GOLD,4)
        a.spark(22,91,8)
    elif key == "glass":
        a.p(curve((74,9),(60,33),(28,67))+curve((28,67),(5,123),(74,138))
            +curve((74,138),(143,124),(122,67))+curve((122,67),(89,33),(74,9)),LIGHT,5)
        a.p(curve((30,81),(76,108),(120,76))+curve((120,76),(131,125),(74,132))
            +curve((74,132),(21,119),(30,81)),RED,3.5)
        a.p([(83,31),(63,58),(77,61),(53,98),(93,56),(79,55)],INK,2)
        a.line(curve((34,72),(38,61),(55,45)),SNOW,7)
        a.line(curve((38,101),(41,116),(59,120)),PEACH,6)
        for x,y,r in [(30,27,14),(121,35,12),(105,65,9)]:
            a.spark(x,y,r,GOLD,2)
    else:
        raise KeyError(key)
    return a


def main():
    arms = ["rail","hive","sickle","ram","deed","nova"]
    items = ["flywheel","oath","rings","twin","mirror","ticket","anchor","axle","fold","idle","tape","glass"]
    board=Image.new("RGB",(6*156,3*156),"#1a2238")
    for i,key in enumerate(arms+items):
        if key in arms:
            drawing=weapon(key)
            drawing.finish().save(OUT/"radio"/(key+"_hand.png"))
            drawing.img=drawing.img.rotate(27 if key!="sickle" else 9,resample=Image.Resampling.BICUBIC)
        else:
            drawing=goods(key)
        icon=drawing.finish()
        assert icon.getbbox() is not None
        icon.save(OUT/"radio"/(key+".png"))
        board.paste(icon,((i%6)*156+14,(i//6)*156+14),icon)
    board.save(OUT/"drive_preview.png")


if __name__=="__main__":
    main()
