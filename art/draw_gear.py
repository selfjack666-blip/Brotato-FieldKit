"""Hand-authored equipment tokens for creature training and skill items."""
from pathlib import Path
from math import sin, cos, radians
from PIL import Image
from ink import Ink, INK, GOLD, RED, STEEL, LIGHT, CYAN, SHADE, WHITE, SNOW, ORANGE, GREEN, VIOLET, circle, curve, polar

OUT = Path(__file__).resolve().parent
KEYS = ("marrow bunker giantstar insurance reverse disco "
        "thunderbill ratchet rootpot chewtoy inductor torpedo "
        "rollers backtrack sundial doublecore firecracker seedpouch").split()
MAGENTA="#ec5e98"
LIME="#a5ee67"
BRASS="#bc7029"
CREAM="#ffe0ac"
RUBY="#a42743"
SLATE="#4c4965"


def token(k):
    a=Ink(150,5)
    if k=="marrow":
        for x,y in [(26,90),(51,116),(98,32),(122,58)]:a.o(x,y,20,CREAM,6)
        a.rod((42,101),(108,46),31,CREAM,border=0)
        a.rod((46,98),(102,53),23,RUBY,border=5)
        a.rod((47,98),(99,55),10,RED,border=0)
        a.o(54,92,5,SNOW,0)
        a.p([(100,70),(124,98),(128,114),(115,132),(95,133),(79,119),(83,101)],RED,6)
        a.line([(90,112),(95,120),(103,121)],SNOW,4)
    elif k=="bunker":
        a.box(14,50,136,130,12,STEEL,7)
        a.box(20,56,129,78,2,SHADE,0)
        for x in (12,58,104):
            a.box(x,25,x+34,63,5,STEEL,6)
            a.line([(x+6,35),(x+19,35)],LIGHT,5)
        a.line([(25,104),(124,104)],INK,5)
        for x in (37,109):a.line([(x,118),(x,105)],INK,4)
        a.o(75,84,34,INK,0)
        a.o(62,78,15,RED,0)
        a.o(88,78,15,RED,0)
        a.p([(50,87),(75,110),(101,87),(75,76)],RED,0)
        a.line([(54,78),(59,72),(63,71)],SNOW,4)
    elif k=="giantstar":
        a.p([polar(74,76,66 if i%2==0 else 44,i*22.5+12) for i in range(16)],ORANGE,6)
        a.o(74,75,49,RUBY,6)
        a.o(71,70,41,RED,0)
        a.star(72,70,34,CREAM,5)
        a.line([(18,106),(32,113),(83,106),(123,84),(139,64)],INK,16)
        a.line([(18,106),(32,113),(83,106),(123,84),(139,64)],GOLD,7)
        a.spark(116,28,18,SNOW,3)
    elif k=="insurance":
        a.p([(24,13),(120,13),(120,64),(103,87),(120,96),(120,135),(20,135),(20,89),(38,67),(24,55)],LIGHT,6)
        a.line([(40,28),(96,28)],STEEL,6)
        a.p([(72,38),(42,52),(44,83),(74,113),(102,76),(105,47)],"#50a9df",6)
        a.p([(73,38),(57,64),(77,71),(65,110),(94,64),(74,58),(87,38)],INK,2)
        a.o(111,108,26,RED,6)
        a.line([(101,99),(122,118)],SNOW,7)
        a.line([(101,118),(121,97)],SNOW,7)
    elif k=="reverse":
        a.rod((112,117),(73,30),13,STEEL,border=5)
        a.o(66,30,22,RED,6)
        a.line([(55,25),(62,20)],CREAM,5)
        a.box(55,106,134,134,9,SHADE,6)
        for x in (53,15):
            a.p([(x,84),(x+25,51),(x+49,51),(x+27,84),(x+49,117),(x+24,117)],CYAN,6)
    elif k=="disco":
        a.rod((75,13),(75,45),8,STEEL,border=5)
        a.o(75,83,54,INK,0)
        colors=[CYAN,"#aa6deb",MAGENTA,RED,ORANGE,GOLD,LIME,"#42c6a2"]
        for i in range(8):
            a.p([polar(75,83,r,t) for r,t in [(9,45*i+2),(44,45*i+3),(45,45*i+24),(44,45*i+42),(9,45*i+43)]],colors[i],1.5)
        a.o(75,83,30,INK,0)
        for i in range(8):
            a.p([(75,83),polar(75,83,27,i*45),polar(75,83,27,i*45+45)],colors[(i+1)%8],2)
        a.o(75,83,12,SNOW,4)
        a.spark(115,35,24,WHITE,4)
        a.spark(22,105,15,WHITE,3)
    elif k=="thunderbill":
        a.o(50,104,26,STEEL,6)
        a.o(50,104,14,INK,0)
        a.p([(19,61),(96,36),(129,28),(136,55),(106,70),(86,108),(52,111),(29,99)],CYAN,6)
        a.p([(98,37),(110,66),(131,54),(123,29)],LIGHT,4)
        a.o(58,77,24,"#354860",5)
        a.bolt(58,76,1.5,GOLD,3)
        a.p([(31,49),(11,23),(35,31),(46,11),(56,40)],GOLD,4)
    elif k=="ratchet":
        a.rod((35,116),(95,58),28,STEEL,border=6)
        a.o(35,116,19,STEEL,5)
        a.o(35,116,8,INK,0)
        a.p([polar(94,55,45 if i%2==0 else 34,18*i) for i in range(20)],GOLD,5)
        a.o(94,55,23,SHADE,4)
        a.p(circle(94,55,14,6),LIGHT,3)
        a.p([(27,21),(56,42),(31,66),(37,46),(13,42)],ORANGE,4)
    elif k=="rootpot":
        a.p([(39,80),(112,80),(104,133),(51,133)],BRASS,6)
        a.box(23,71,125,94,6,ORANGE,5)
        a.rod((75,77),(67,45),9,GREEN,border=4)
        a.leaf((64,59),(16,39),.6,LIME,5)
        a.leaf((77,69),(132,49),.56,GREEN,5)
        a.o(78,38,31,RED,5)
        a.e((50,27,106,55),INK,0)
        for x in (60,75,90):
            a.p([(x-6,32),(x+5,31),(x,45)],SNOW,1)
        a.line([(64,110),(89,110)],CREAM,7)
        a.line([(77,101),(77,121)],CREAM,7)
    elif k=="chewtoy":
        a.o(74,75,58,SHADE,8)
        for i in range(12):
            a.line([polar(74,75,43,i*30),polar(74,75,54,i*30+9)],INK,7)
        a.o(74,75,33,ORANGE,5)
        a.o(74,75,21,INK,4)
        for u,v in [(28,38),(51,31),(98,112),(121,91)]:
            a.o(u,v,13,CREAM,5)
        a.rod((40,35),(110,100),14,CREAM,border=4)
        a.line([(63,57),(69,65)],BRASS,3)
    elif k=="inductor":
        a.rod((48,44),(106,103),53,SHADE,border=5)
        for z in (0,54):
            a.rod((27+z,63+z),(66+z,24+z),23,STEEL,border=5)
        for z in (13,22,31,40):
            a.rod((33+z,60+z),(60+z,33+z),8,ORANGE,border=3)
        a.bolt(75,74,2.25,MAGENTA,4)
        a.spark(25,111,13,CYAN,3)
        a.spark(114,30,17,CYAN,3)
    elif k=="torpedo":
        a.box(27,35,119,120,13,STEEL,7)
        a.e((26,99,120,140),STEEL,6)
        a.box(29,71,116,113,3,ORANGE,0)
        a.e((26,22,120,61),SLATE,6)
        a.rod((77,40),(106,12),9,STEEL,border=4)
        a.rod((93,15),(128,31),15,RED,border=4)
        a.p([(45,92),(71,69),(96,73),(108,88),(95,98),(73,104)],GOLD,5)
        a.p([(55,90),(38,71),(38,108)],RED,4)
        a.o(88,84,6,INK,0)
        a.line([(66,87),(77,83)],INK,4)
    elif k=="rollers":
        for x in (47,101):
            a.o(x,113,21,SHADE,6)
            a.o(x,113,11,CYAN,4)
        a.p([(19,29),(78,19),(84,57),(129,66),(137,94),(118,102),(35,100)],"#4282c1",6)
        a.rod((22,29),(78,20),16,LIGHT,border=5)
        a.rod((34,96),(130,92),9,LIGHT,border=4)
        a.bolt(59,64,2,CYAN,4)
        for x in (88,103):a.line([(x,66),(x-7,80)],WHITE,5)
    elif k=="backtrack":
        a.p([(14,54),(116,13),(138,54),(126,71),(139,86),(40,131),(19,96),(25,76)],"#88dbc9",7)
        a.line([(96,31),(116,83)],INK,4)
        for y in [44,56,68]:
            a.o(106+(y-44)*.4,y,3,INK,0)
        a.p([(37,78),(62,48),(66,60),(87,58),(97,69),(93,87),(75,97),(66,88),
             (78,80),(82,72),(68,76),(73,90)],SNOW,4)
    elif k=="sundial":
        a.p([(33,28),(116,28),(109,54),(85,75),(108,95),(118,123),(34,123),
             (42,98),(65,75),(37,54)],LIGHT,6)
        for y in (23,123):
            a.rod((26,y),(124,y),14,BRASS,border=5)
        a.p([(48,48),(104,48),(74,73)],GOLD,2)
        a.p([(40,116),(76,92),(110,116)],GOLD,2)
        a.line([(75,71),(75,102)],ORANGE,5)
        a.o(111,85,28,CYAN,5)
        for x in (104,119):a.line([(x,72),(x,99)],INK,7)
    elif k=="doublecore":
        shape=curve((12,86),(14,48),(53,46))+curve((53,46),(110,-7),(127,49))+curve((127,49),(157,100),(100,108))+curve((100,108),(38,149),(12,86))
        a.p(shape,SNOW,6)
        for x,y in [(53,83),(97,61)]:
            a.o(x,y,24,ORANGE,5)
            a.p(circle(x,y,17,4),GOLD,3)
            a.line([(x-5,y-5),(x,y-9)],SNOW,4)
    elif k=="firecracker":
        a.p([(21,131),(24,47),(108,103)],"#da434c",7)
        a.p([(27,82),(73,109),(50,118),(28,104)],GOLD,4)
        a.rod((24,45),(110,101),14,ORANGE,border=5)
        for x,y,r,c in [(69,33,17,GOLD),(108,46,20,MAGENTA),(127,74,11,CYAN)]:
            a.star(x,y,r,c,3.3)
        a.line([(65,71),(83,52)],CREAM,6)
    elif k=="seedpouch":
        a.p(curve((22,84),(15,52),(48,20))+curve((48,20),(70,70),(128,43))+
            curve((128,43),(144,111),(63,124))+curve((63,124),(20,132),(22,84)),GREEN,6)
        a.p(curve((20,94),(90,74),(123,54))+curve((123,54),(98,123),(46,118)),LIME,4)
        for x,y in [(47,78),(80,66),(111,49)]:
            a.o(x,y,19,SHADE,5)
            a.line([(x-8,y-4),(x,y-10)],LIGHT,4)
            a.line([(x+6,y-16),(x+5,y-25)],INK,5)
            a.spark(x+5,y-27,10,GOLD,2)
    else:
        raise ValueError(k)
    return a.finish(bbox=(-3,-3,153,153))


if __name__=="__main__":
    board=Image.new("RGB",(900,450),"#192034")
    for i,key in enumerate(KEYS):
        img=token(key)
        assert img.getbbox() and min(img.getbbox())>0 and max(img.getbbox())<128,key
        img.save(OUT/"radio"/(key+".png"))
        board.paste(img,(11+i%6*150,11+i//6*150),img)
    board.save(OUT/"gear_preview.png")
