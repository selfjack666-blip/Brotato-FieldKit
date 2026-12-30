"""Parametric cutout animation for six original companions.

Coordinates are local to a pet, looking right. Limbs, jaws, shells and
tails articulate around local joints. No stock sprites or game images.
One 4x6 atlas per species. Idle, 12 action poses and 8 gait poses.
"""
from pathlib import Path
from math import cos, sin, pi, radians
from PIL import Image
from ink import Ink, curve, polar, circle

HERE = Path(__file__).resolve().parent
KEYS = ("volt","aegis","tuber","maw","magnet","blister")
SIZE = 160
OUTLINE="#110f19"
BONE="#ffedc1"
HOT="#fffce6"
EYE="#fff0ba"
ICE="#60e8fd"
GOLD="#ffc84c"
ROSE="#d15470"
LEAF="#9ce878"
# anticipation, extension, return, jaw angle. Frame 7 is full extension.
POSES=[(0,0,0,0)]*4+[
    (.5,0,0,.12),(1,0,0,.28),(.8,.05,0,.64),(.0,1,0,1),
    (0,.94,0,1),(0,.78,0,.80),(0,.62,.1,.47),(0,.18,.44,.18),
    (0,0,1,.04),(0,0,.75,.0),(0,0,.3,.06),(0,0,.08,.02)]


class Plate(Ink):
    def __init__(self,frame):
        super().__init__(SIZE,4)
        self.frame=frame
        self.wind,self.hit,self.kick,self.jaw=POSES[frame] if frame<16 else POSES[0]
        self.moving=frame>=16
        self.cycle=(frame-16)*pi/4 if self.moving else 0
        self.stride=sin(self.cycle) if self.moving else 0
        self.fold=cos(self.cycle) if self.moving else 0
        self.breath=sin(frame*pi/2) if frame<4 else 0
        self.dx=-7*self.wind+10*self.hit-4*self.kick
        self.dy=4*self.wind-4*self.hit+4*self.kick+2*self.breath
        if self.moving:
            self.dy=2.4*cos(2*self.cycle)
            self.dx=2.8*self.stride

    def step(self,offset,span=10,lift=10):
        # Opposing limbs plant during alternate half-cycles. The return
        # stroke clears the ground, so the feet never drag on reset.
        if not self.moving:
            return 0,0
        phase=self.cycle+offset
        return span*cos(phase),-lift*max(0,-sin(phase))

    def blob(self,x,y,rx,ry,tint,width=4.25):
        self.e((x-rx,y-ry,x+rx,y+ry),tint,width,OUTLINE)

    def edge(self,pts,tint,width=4.25):
        self.p(pts,tint,width,OUTLINE)

    def cord(self,pts,c,w,border=3.7):
        self.line(pts,OUTLINE,w+2*border)
        self.line(pts,c,w)

    def eye(self,x,y,r,glare=False,light=ICE):
        self.blob(x,y,r,r,EYE,3.6)
        if r>10:
            self.line([(x-r*.78,y-r*.23),(x-r*.42,y-r*.02),(x-r*.68,y+r*.27)],"#d55344",1.6)
        self.o(x+r*.24,y,r*.42,OUTLINE,0)
        self.o(x+r*.39,y-r*.17,r*.15,HOT,0)
        if glare:
            self.line([(x-r,y-r*.86),(x+r,y-r*.30)],OUTLINE,3.6)
        if self.hit>.5:
            self.o(x+r*.24,y,r*.23,light,0)
            self.line([(x+r*.25,y),(x+r*1.36,y)],light,1.9)

    def fang(self,x,y,h,w=6,lean=0):
        self.edge([(x-w*.52,y),(x+w*.52,y),(x+lean,y+h)],BONE,1.8)

    def tongue(self,p,q,r,wide=4.5):
        self.cord(curve(p,q,r,13),ROSE,wide,2.3)

    def volt(self):
        f,h,k,j=self.wind,self.hit,self.kick,self.jaw
        x,y=71+self.dx,86+self.dy
        # The two membrane wings fold on a different beat from the jaw.
        sweep=16*f-23*h+8*k-18*self.breath+31*self.stride-4*self.fold
        for back in [True,False]:
            root=(x+8,y-9)
            elbow=(104+3*f,46-sweep*.68) if back else (49,39-sweep)
            end=(129+6*f,41-sweep*.58) if back else (13+5*f,48-sweep)
            points=[root,elbow,end]
            a=elbow[0]
            b=elbow[1]
            if back:
                points+= [(117,b+9),(134,b+21),(115,b+20),(114,b+34),(97,b+30),(90,y+1)]
            else:
                points+=[(29,b+17),(11,b+38),(33,b+33),(27,b+50),(49,b+44),(50,b+55)]
            self.edge(points,"#565371" if not back else "#373d59")
            if not back:
                self.edge([(44,b+8),(24,b+11),(35,b+17),(22,b+30),(44,b+24),(39,b+40),(55,b+36)],"#96769d",2)
                self.line([root,(a,b),(25,b+7)],"#a6a0cc",2.6)
                self.o(39,b+20,2.8,OUTLINE,0)
        self.edge([(x-15,y-9),(x-53,y+1),(x-29,y+5),(x-55,y+25),(x-28,y+17),
                   (x-37,y+33),(x-6,y+20),(x+19,y+11)],"#555978")
        for n in range(2):
            px,py=x-9+n*18,y+14
            ankle=(px-9-9*h-5*self.fold,py+14+4*self.breath+5*self.stride)
            self.cord([(px,py),ankle,(ankle[0]+6,ankle[1]+4)],"#b78b70",3.7,2.4)
            self.fang(ankle[0]+8,ankle[1]+3,6,5,2)
        self.blob(x,y,29,23,"#404963")
        self.blob(x+4,y+6,21,12,"#716183",0)
        self.line([(x-17,y-12),(x-10,y-16),(x-3,y-17)],"#7887a9",3)
        for i in range(3):
            u,v=x-4-i*7,y+2+i*3
            self.edge([(u,v),(u-16,v+11),(u-5,v+10),(u-12,v+17),(u+7,v+7)],"#75759b",1.8)
        xx,yy=x+22,y-8
        self.blob(xx,yy,21,19,"#474b6d")
        self.edge([(xx-9,yy-10),(xx+4,yy-36-4*f),(xx-3,yy-34),(xx+14,yy-61-4*f),
                   (xx+10,yy-43),(xx+18,yy-44),(xx+6,yy-20),(xx+12,yy-21),(xx+4,yy-10)],HOT if h>.4 else "#aed5ef",3)
        self.edge([(xx+9,yy+1),(xx+28,yy-7),(xx+39,yy-1),(xx+44,yy+13),(xx+34,yy+7),(xx+18,yy+11)],"#947171")
        self.edge([(xx+11,yy+4),(xx+35,yy+6),(xx+31,yy+18+17*j),(xx+19,yy+15+9*j),(xx+9,yy+8)],"#291926")
        for i in range(3): self.fang(xx+19+7*i,yy+5,7+i%2*2,6)
        self.edge([(xx+12,yy+9),(xx+31,yy+17+16*j),(xx+40,yy+12+17*j),(xx+32,yy+24+15*j)],"#a58175",2.5)
        self.tongue((xx+21,yy+12),(xx+37,yy+10+18*j),(xx+42,yy+22+7*j),3.8)
        self.eye(xx,yy,15,True)
        if h>.4:
            self.bolt(xx+37,yy+10,1.0,HOT,2)

    def aegis(self):
        f,h,k,j=self.wind,self.hit,self.kick,self.jaw
        x,y=70+self.dx*.68,90+self.dy
        rust="#8e6151"
        for n in range(5):
            u=x+13*n-30
            sx,sy=self.step(pi*n+.24*n,8,12)
            foot=u-12+(12*h if n>2 else -7*h)+sx
            v=111+2*(n%2)-6*f+sy
            self.cord([(u,y),(u-15,v-7),(foot,v+9)],rust,8)
            self.edge([(foot-6,v+2),(foot+3,v+7),(foot-7,v+16)],"#574247",2.5)
        self.blob(x,y-3,45,23,"#634550")
        # Spiny plates rotate up to expose the counterattack.
        for i in range(3):
            base=x+10+17*i-28,y-10-i*4
            angle=((-11-j*16+6*f) if i!=2 else 8+9*j)+self.stride*(3-i)
            def pt(u,v):return (base[0]+u*cos(radians(angle))-v*sin(radians(angle)),base[1]+v*cos(radians(angle))+u*sin(radians(angle)))
            shape=[(-31,14),(-19,-5),(-32,-12),(-16,-15),(-13,-34),(-1,-31),(5,-50),(17,-32),
                   (31,-22),(38,1),(18,-4),(8,6),(-1,1),(-20,15)]
            self.edge([pt(*p) for p in shape],["#af622b","#d18a24","#efb338"][i])
            self.line([pt(-7,-24),pt(4,-18),pt(0,-9),pt(9,-2)],"#614530",2.8)
            self.line([pt(7,-35),pt(12,-27),pt(18,-25)],"#ffe081",3.5)
            self.o(*pt(17,-16),2.2,"#804d1c",0)
        u,v=x+27,y-2
        self.blob(u,v,20,17,"#60424a")
        self.eye(u+4,v-2,11,True,GOLD)
        for sign in [-1,1]:
            z=sign*(8+10*j)
            self.edge([(u+11,v+6*sign),(u+22,v+z),(u+25,v+z+9*sign),(u+37,v+z+7*sign),
                       (u+45,v+z+2*sign),(u+41,v+z+12*sign),(u+26,v+z+18*sign),(u+13,v+z+11*sign)],
                      "#f5d99f" if sign>0 else "#cfab7e",3.1)
            self.fang(u+30,v+z+7*sign,-8*sign,7,3)
        if h>.5:self.spark(u+38,v,13,HOT,2)

    def tuber(self):
        f,h,k,j=self.wind,self.hit,self.kick,self.jaw
        x,y=58+self.dx,86+self.dy
        body="#9ca348"
        # Leg roots brace while the neck snakes forward.
        for n in range(3):
            base=(x-18+n*19,y+9)
            sx,sy=self.step(2*pi*n/3,11,14)
            ankle=(30+n*27+sx,123+3*(n%2)+sy)
            pts=curve(base,(base[0]-12+6*n,y+27-10*h),ankle,6)
            self.cord(pts+[(ankle[0]-9+8*n,ankle[1]+6)],body,7)
            self.line([ankle,(ankle[0]+6,ankle[1]+2)],"#cbc265",2.6)
        stem=(x-11,y-7)
        top=(27+3*self.breath+5*self.fold,37+11*h-6*f+9*self.stride)
        self.cord(curve(stem,(x+3-8*h,17+8*h),top),"#767532",5,2.8)
        xx,yy=top
        self.edge([top,(xx-11,yy+2),(xx-17,yy+17),(xx-14,yy+36),(xx-7,yy+19),
                   (xx-5,yy+25),(xx+8,yy-2),(xx+20,yy-4)],"#677839")
        self.line([(xx-11,yy+22),(xx-6,yy+9),(xx+7,yy+1)],"#b2ae54",2.5)
        self.blob(x,y,33,26,body)
        self.blob(x+2,y+5,27,15,"#7b8635",0)
        self.line([(x-23,y-12),(x-15,y-17),(x-5,y-19)],"#d1cf7b",3.7)
        u,v=x+32+h*8,y-9
        self.cord([(x,y),(u,v)],body,29,0)
        # Lower jaw turns downward on the stalk.
        self.edge([(u-23,v-8),(u+17,v-15),(u+38,v-4),(u+35,v+9+21*j),
                   (u+19,v+20+19*j),(u-9,v+13),(u-20,v+19)],"#461c33")
        self.tongue((u-5,v+9),(u+34,v+1+9*j),(u+34,v+35+8*j),6.3)
        for i in range(4):
            self.fang(u+7+i*8,v+14+15*j-(i%2)*3,-9-i%2*4,7,2)
        self.edge([(u-22,v+3),(u-4,v+11),(u+18,v+13+15*j),(u+34,v+6+14*j),
                   (u+40,v+13+14*j),(u+22,v+23+14*j),(u-5,v+20),(u-21,v+26)],body)
        self.edge([(u-25,v-17),(u-2,v-27),(u+21,v-23),(u+39,v-13),(u+44,v+6),
                   (u+31,v-1),(u+19,v-7),(u+4,v-4),(u-13,v+3),(u-23,v+13),(u-37,v+8)],body)
        for i in range(5):
            self.fang(u+1+i*8,v-4+abs(i-2)*2,8+(i%2)*4,7,-2)
        for i in range(2):
            stalk=(u-13+i*23,v-17)
            tip=(u-8+i*23-10*f+6*h-7*self.stride,v-51+12*i-4*self.breath+7*h+5*self.fold)
            self.cord(curve(stalk,(tip[0]-18,tip[1]+7),tip,9),body,4,2.3)
            self.eye(*tip,11-i,True,LEAF)
        for a,b,r in [(-19,1,6),(-9,-12,4),(3,7,3),(12,-14,4),(-19,15,3),(6,-4,4)]:
            self.blob(x+a,y+b,r,r,"#b98458",2)
        if h>.3:
            self.o(u+29,v+13,4,LEAF,2)

    def maw(self):
        f,h,k,j=self.wind,self.hit,self.kick,self.jaw
        x,y=66+self.dx*.7,87+self.dy*1.8
        color="#a94e5d"
        # Spine bows upward, rear feet kick back and forepaws reach.
        self.cord(curve((x-24,y+3),(19,y+24),(18+5*self.breath+4*self.stride,y-10-18*h+11*self.fold)),color,10)
        for i in range(4):
            cx=x+16-i*13
            self.edge([(cx-9,y-24),(cx-17,y-38+3*i+8*f),(cx,y-34+3*i+6*f),(cx+6,y-19)],"#7e354c")
        for i in range(4):
            s=-1 if i<2 else 1
            u=x+s*24+(i%2)*11-7
            v=y+10
            sx,sy=self.step((i%2+int(s>0))*pi,11,14)
            px=u+s*(8+14*h)+sx
            py=120+5*(i%2)-h*(20 if i%2 else 9)+sy
            self.cord([(u,v),(u+4*s,v+15-5*h),(px,py)],"#813949" if i%2 else color,10,3)
            self.blob(px,py,10,7,color,2.6)
            for l in range(2):
                self.fang(px+l*7-3,py,8,6,4)
        self.blob(x-4,y+3,39,29,color)
        self.blob(x+22,y-5,37,34,color)
        self.blob(x+4,y+6,19,17,color,0)
        # One foreleg on the near side anchors the lunge.
        sx,sy=self.step(pi,11,14)
        self.cord([(x-15,y+6),(x-20+sx*.45,y+24-7*h+sy*.5),(x-30-10*h+sx,122-22*h+sy)],"#903847",10,2.8)
        self.blob(x-30-10*h+sx,122-22*h+sy,10,6,color,2.5)
        for i in range(2):
            self.fang(x-33+i*7-10*h+sx,124-22*h+sy,7,6,1)
        u,v=x+24+4*h,y-2
        self.edge([(u-21,v-2),(u-9,v-11),(u+20,v-14),(u+43,v-1),(u+37,v+18+14*j),
                   (u+3,v+23+17*j),(u-20,v+13),(u-27,v+3)],"#311b27")
        for i in range(5):
            self.fang(u-3+9*i,v-9+abs(i-2)*3,10+3*(i%2),8,-1)
        self.edge([(u-27,v+4),(u-10,v+10+10*j),(u+18,v+11+14*j),(u+41,v+4+17*j),
                   (u+45,v+17+16*j),(u+24,v+26+16*j),(u-8,v+26+12*j),(u-24,v+17)],"#dfa88d")
        for i in range(4):
            self.fang(u-2+10*i,v+15+14*j,-9-(i%2)*3,8,2)
        for dx,d in [(-16,0),(38,4)]:
            xx,yy=u+dx,v+9+13*j
            self.edge([(xx-8,yy+5),(xx-6,yy-10),(xx+1,yy-20-d),(xx+4,yy-9),(xx+11,yy+2),(xx+3,yy+8)],BONE,2.7)
        for i in range(3):
            self.eye(u-9+15*i,v-23+i*3-6*h,10-i,True,"#ff413a")
        self.line([(u-29,v-30-8*h),(u-15,v-37-7*h),(u+28,v-23-6*h)],OUTLINE,4.4)
        for dx,dy in [(-20,2),(-29,12),(-7,-9),(-7,11)]:
            self.o(x+dx,y+dy,2.3,"#75283e",0)
        for i in range(4):
            self.o(u-10+i*10,v+20+14*j-i%2*5,1.7,"#98595b",0)

    def magnet(self):
        w,h,k,j=self.wind,self.hit,self.kick,self.jaw
        x,y=62+self.dx*.48,93+self.dy*.73
        ink="#9e5c92"
        # Anchored tail sweeps the two poles toward the loot while the
        # lower tendrils push backwards.
        tip=(66+38*h-17*w+10*self.fold,36+11*w+1*h+3*self.breath+4*self.stride+(7 if self.moving else 0))
        pts=curve((x-20,y+3),(1+8*w,33-17*h),tip,23)
        self.cord(pts,ink,16)
        for p in pts[4:21:5]:
            self.o(*p,3.2,"#dca7c8",1.8,OUTLINE)
        angle=radians(-12-29*w+28*h+6*self.breath+12*self.stride)
        def pole(a,b):return (tip[0]+a*cos(angle)-b*sin(angle),tip[1]+a*sin(angle)+b*cos(angle))
        pts=[pole(22,12),pole(0,12),pole(-8,9),pole(-12,0),pole(-8,-9),pole(0,-12),pole(22,-12)]
        self.cord(pts,"#df393f",13)
        for side in (-1,1):
            self.cord([pole(19,12*side),pole(28,12*side)],"#9eb6ce",13,2.5)
            if h>.2:self.spark(*pole(33,12*side),7,GOLD,2)
        self.blob(x-6,y+8,34,19,ink)
        for i in range(4):
            pos=(x-29+16*i,y+11)
            b=(18+24*i-5*h,y+27+3*(i%2))
            sx,sy=self.step(1.67*i,12,11)
            end=(b[0]+5+8*i+sx,124+i%2*6-7*h+sy)
            self.cord(curve(pos,b,end),ink,7,2.7)
        u,v=x+28+10*h,y-2
        self.blob(u-1,v,34,27,"#bc78a2")
        self.blob(u+8,v+2,23+8*j,16+7*j,"#321a28",3)
        for i in range(6):
            ang=-142+i*52
            tx,ty=polar(u+9,v+1,19+6*j,ang)
            self.fang(tx,ty*.79+(v+1)*.21,-7*sin(radians(ang)),7,-6*cos(radians(ang)))
        self.tongue((u+4,v+1),(u+22,v-15),(u+42,v+7),4)
        self.eye(u-8,v-23,12,True,GOLD)
        self.eye(u+15,v-25,7,False,GOLD)
        for dx,dy in [(-23,6),(-8,1),(2,12),(6,-7)]:
            self.o(x+dx,y+dy,4,"#763c6b",1.8)

    def blister(self):
        w,h,k,j=self.wind,self.hit,self.kick,self.jaw
        x,y=77+self.dx*.65,88+self.dy
        body="#e48044"
        # The belly fills before the shot, the fuse keeps burning on recoil.
        rx=41+8*w-5*h+2*self.breath
        ry=35+10*w-6*h+1.7*self.breath
        tx,ty=x-rx+7,y+9*self.stride
        self.edge([(tx+3,ty),(tx-27,ty-24-8*h),(tx-19,ty-5),(tx-27,ty+2),
                   (tx-17,ty+5),(tx-23,ty+24+5*h),(tx+7,ty+8)],"#e8b436")
        for ang in (-14,9):
            self.line([(tx,ty),polar(tx-11,ty,-8,ang)],"#9e5329",2.6)
        for i in range(10):
            t=radians(54+i*27)
            def spine(a,l=1):
                return (x+rx*l*cos(t+a),y+ry*l*sin(t+a))
            self.edge([spine(-.17,.93),spine(.04,1.27+.09*w),spine(.17,.93)],"#99514b",2.8)
        self.blob(x,y,rx,ry,body)
        self.blob(x+6,y+10,rx*.73,ry*.60,"#fcaf6c",0)
        for a,b,r in [(-.51,-.59,4),(-.25,-.64,2),(-.77,-.22,2.8),(-.56,.41,3),(-.18,.63,3),(.26,.54,3)]:
            self.o(x+rx*a,y+ry*b,r,"#ad4737",1.6)
        root=(x+2,y-ry+2)
        tip=(x+28-14*w+10*h-10*self.fold,25+3*self.breath+5*k+5*self.stride)
        self.cord(curve(root,(x+22,56),tip,14),"#b78551",4.7,2.3)
        self.star(*tip,10+3*cos(self.frame*2.5),GOLD,2.4)
        self.spark(*tip,6,HOT,0)
        u,v=x+rx*.58+6*h,y
        self.blob(u+3,v+7,16+9*j,11+11*j,"#451f2d")
        self.edge([(u-15,v+2),(u+3,v-5),(u+19+10*j,v-5-5*j),(u+22+8*j,v+4),
                   (u+6,v+2),(u-8,v+8)],body,2.8)
        for a in range(3):
            self.fang(u+3+8*a,v+2-2*j,8+2*j,7)
        self.edge([(u-9,v+8),(u+2,v+10+8*j),(u+23+5*j,v+8+8*j),(u+20+4*j,v+18+6*j),
                   (u+3,v+22+4*j),(u-11,v+19)],"#fac699",2.8)
        self.eye(u-5,v-11,13,True,GOLD)
        self.line([(u-18,v-22),(u+6,v-15)],OUTLINE,4.5)
        p=(x-14,y+2)
        fin=[p,(x-34-9*h,y-8-10*w-11*self.fold),(x-32,y+4-6*self.fold),(x-38-8*h,y+11),
             (x-30,y+14),(x-22,y+24+5*w-10*self.fold),(x-10,y+10)]
        self.edge(fin,"#f6b54d",3)
        self.line([(x-16,y+7),(x-27,y+5)],"#965537",2.6)
        if h>.25:self.o(u+24,v+10,7,HOT,2)


def draw_book():
    folder=HERE/"motions"
    folder.mkdir(exist_ok=True)
    contact=Image.new("RGB",(SIZE*8,6*SIZE),"#272432")
    for i,key in enumerate(KEYS):
        atlas=Image.new("RGBA",(4*SIZE,6*SIZE))
        frames=set()
        for frame in range(24):
            pose=Plate(frame)
            getattr(pose,key)()
            raw=pose.img.getbbox()
            assert min(raw)>0 and max(raw)<pose.s*SIZE, ("touches edge",key,frame,raw)
            art=pose.finish(SIZE)
            atlas.paste(art,(SIZE*(frame%4),SIZE*(frame//4)))
            frames.add(art.tobytes())
            picks=[0,16,18,20,22,5,7,12]
            if frame in picks:
                contact.paste(art,(picks.index(frame)*SIZE,i*SIZE),art)
        assert len(frames)>=20
        atlas.save(folder/(key+".png"))
    contact.save(HERE/"motion_preview.png")


if __name__=="__main__":
    draw_book()
