"""Articulated soft goods, sewn pads, cuff and field watch."""
from forge import *

def stitch(m,pts,col=threads,r=.39):
    for a,b in zip(pts,pts[1:]):
        d=sub(b,a);n=max(1,round(length(d)/3.8))
        for i in range(n):
            m.tube([add(a,mul(d,(i+.1)/n)),add(a,mul(d,(i+.84)/n))],r,col,4)
def hand(m,trigger=False):
    # Coordinates around the leading grip. Palm to wrist, articulated index and thumb.
    m.tube([(-24,15,-18),(-27,12,-13),(-31,7,0),(-32,1,16),(-33,-3,32),(-34,-8,47),(-36,-10,61),(-36,-11,67)],
        [(11,28),(15,34),(19,43),(20,46),(19,43),(22,36),(24,30),(21,24)],cloth,26)
    m.tube([(-30,13,-16),(-37,11,-10),(-41,5,0),(-43,0,14),(-45,-4,29),(-45,-10,52)],
        [(8,25),(12,34),(12,39),(13,39),(12,35),(9,27)],khaki,24)
    m.tube([(-49,-10,40),(-49,-8,46),(-48,-9,55),(-44,-9,62)],[(5,24),(5,26),(5,23),(2,18)],leather,17)
    for j in range(4):
        y=29-20.3*j
        z=abs(j-1.2)*3
        pts=[(-37,y+2,z+2),(-32,y+2,-13+z),(-23,y+2,-22.3+z*.6),(-12,y+2,-29+z*.5)]
        pts.extend([(4,y+2,-31+z*.4),(17,y+2,-29+z*.2),(23,y+3,-22),(25,y+4,-13),(25,y+5,-5),(24,y+5,1)])
        if trigger and j==0:
            pts=[(-35,28,-2),(-35,29,-15),(-35,30,-29),(-29,30,-40),(-19,30,-48),(-5,30,-51),(4,30,-51),(8,29,-49),(10,29,-46),(10,29,-44)]
        r=(10.9 if j<3 else 9.6)
        m.tube(pts,[r,r*.99,r,r*.96,r*.96,r*.96,r*.98,r*.96,r*.8,r*.2],leather,16,Y)
        # Impact protection and textured knuckle bands
        m.tube([(-48,y+2,9+z),(-46,y+3,1+z),(-42,y+3,-13+z),(-31,y+3,-24+z)],
            [(8,5),(11,7),(10,7),(7,5)],rubber,14,Y)
        for k in range(3):
            p=(-49+2*k,y+3,-2+z-5*k)
            m.box(p,(3.3,14,4),poly,1.4,.6,compose(ry(-.31-.14*k),L),n=2)
        m.tube([(-27,y+2,-30+z),(-17,y+2,-36+z),(-7,y+2,-39+z*.5),(4,y+2,-40+z*.45)],[(6,4),(8,4),(8,4),(5,3)],cloth,12,Y)
        stitch(m,[(-33,y+9,-22+z),(-21,y+10,-31+z),(-2,y+11,-37+z)])
    # Thumb curves up along the rail, resting on the pressure switch.
    pts=[(-30,10,34),(-34,32,26),(-37,47,16),(-40,61,3),(-42,69,-10),(-42,73,-27),(-40,74,-38),(-38,74,-43)]
    if trigger:
        pts=[(-29,10,33),(-22,21,34),(-6,27,37),(11,29,33),(23,33,28),(28,36,13),(29,38,3),(29,37,-4)]
    m.tube(pts,[(17,18),(19,18),(16.5,16),(14,14),(13.2,13),(12.6,12.6),(10,11),(4,4)],leather,22)
    if not trigger:
        m.tube([(-43,18,36),(-48,26,28),(-50,37,20),(-51,49,12),(-51,60,1),(-52,66,-13),(-53,70,-17)],
           [(6,10),(7,12.6),(6,12.7),(5,12),(5,10.6),(3,10),(1,7)],khaki,14)
        m.tube([(-30,17,45),(-34,29,43),(-36,43,36),(-39,54,27),(-39,65,16),(-40,73,6),(-41,79,-6)],
           [(13,5),(15,7),(14,6),(13,6),(12,5.5),(11,4),(9,4)],cloth,18)
        m.tube([(-42,74,-10),(-42,74,-17),(-42,75,-30),(-40,75,-38),(-39,74,-44)],
           [(12,11),(13.8,14),(13.3,13.2),(11.8,11),(5,5)],rubber,18)
        stitch(m,[(-47,27,44),(-49,45,36),(-49,59,24),(-49,72,9),(-49,79,-8)],threads,.61)
        stitch(m,[(-25,27,47),(-26,41,40),(-29,54,28),(-29,65,16),(-30,77,-2)],threads,.61)
        for i in range(5):
            m.tube([(-52,42+6*i,28-6*i),(-48,47+6*i,36-6*i),(-40,49+6*i,38-6*i),(-34,49+6*i,37-6*i),(-29,46+6*i,33-6*i)],1.63,rubber,9)
        for i in range(3):
            m.tube([(-50,79,-14-4*i),(-46,86,-14-4*i),(-39,88,-14-4*i),(-34,84,-14-4*i)],1.3,cloth,7)
    # Embossed logo, seam between dorsal panels
    m.box((-56,1,21),(30,22,4.2),leather,5,.9,compose(L,rz(-.22)))
    for i in range(3):
        m.box((-58.21,0,16+i*5),(2.8,12.1,1.35),khaki,1,.4,compose(L,rz(-.53)),n=2)
    stitch(m,[(-54,26,3),(-56,23,19),(-54,14,35),(-52,10,48)])
    stitch(m,[(-54,-17,3),(-56,-20,18),(-54,-27,34),(-51,-31,45)])
    if not trigger:
        # The thumb compresses as it presses into the leading rail pad.
        def profile(v):
            x,y,z,*attrib=v
            if y>24:
                y=24+(y-24)*.75
                x-=max(0,y-41)*.18
            return (x,y,z,*attrib)
        m.v=[profile(v) for v in m.v]

def support(m):
    # Forward grip around the handguard. Four fingers hook under the rail
    # and the opposing thumb crosses the pressure pad on top.
    m.tube([(-35,-8,-40),(-38,-9,-31),(-40,-10,-14),(-42,-13,3),(-44,-17,23),(-47,-23,37),(-50,-30,51),(-51,-34,61)],
        [(7,12),(11,20),(13,25),(15,28),(17,29),(19,28),(22,25),(20,21)],leather,24)
    m.tube([(-41,-11,-32),(-46,-10,-23),(-50,-11,-8),(-53,-13,9),(-56,-18,25),(-58,-23,41),(-58,-28,53)],
        [(6,16),(8,20),(9,23),(9,25),(9,24),(11,20),(9,15)],khaki,20)
    for j in range(4):
        z=-32+j*20.8
        w=[10.1,11,10.6,9.3][j]
        dy=[.5,-1,-1.6,-.1][j]
        points=[(-41,-12,z),(-40,-21,z),(-36,-29,z),(-28,-34,z),(-16,-38,z),(-3,-39,z),(10,-39,z),(22,-37,z),(29,-30,z),(33,-21,z),(33,-13,z),(33,-10,z)]
        points=[(x,y+dy,z) for x,y,z in points]
        m.tube(points,[w*j for j in (1.08,1.03,1,.99,.98,.96,1,.98,.96,.9,.67,.19)],leather,14,Z)
        # Alternating knit and impact strips follow the curvature of each joint.
        m.tube([(-50,-6,z),(-51,-16,z),(-47,-26,z),(-38,-36,z),(-27,-42,z),(-16,-45,z)],
            [(8,3),(10,5),(10,5),(8,5),(8,5),(6,3)],rubber,12,Z)
        for i in range(3):
            m.box((-54+i*1.5,-15-5*i,z),(13.7,3.6,4.3),poly,1.5,.6,compose(rz(.27+.12*i),L),n=2)
        stitch(m,[(-49,-21,z+8),(-38,-35,z+8),(-24,-42,z+8),(-5,-48,z+8)],threads,.47)
    # Curled thumb, pinch web and leather fingertip
    m.tube([(-48,-14,34),(-46,-1,30),(-44,11,22),(-41,22,15),(-35,31,8),(-28,38,2),(-18,43,-5),(-5,45,-10),(5,45,-13),(12,44,-14),(16,43,-14)],
        [(19,18),(20,19),(19,18),(17,17),(16,16),(14,15),(13,14),(12,13),(11,12),(8,10),(2,4)],leather,24)
    m.tube([(-53,-23,47),(-57,-13,39),(-57,2,28),(-53,15,21),(-48,24,12),(-40,34,7),(-29,43,0)],
        [(11,6),(11,8),(13,9),(14,7),(13,7),(11,6),(7,4)],khaki,18,Z)
    m.tube([(-46,-13,50),(-46,0,47),(-43,13,38),(-39,25,29),(-34,34,21),(-27,42,15),(-18,47,8)],
        [(12,6),(13,7),(14,7),(13,6),(12,5),(9,5),(7,3)],cloth,18,X)
    m.tube([(-20,43,-5),(-14,44,-7),(-6,45,-9),(3,45,-13),(11,44,-15),(16,43,-15),(18,42,-15)],
        [(12,13),(13,14),(12.8,13.9),(12,13),(10,11),(7,7),(1,2)],rubber,20,Y)
    # Worn ribbing, palm seams and stitched reinforcement above the thumb.
    for i in range(3):
        p=(-18+6*i,55.4,-5-3*i)
        m.box(p,(3.9,19.5,3.5),poly,1.6,.7,compose(ry(.44),T),n=2)
    for i in range(4):
        m.tube([(-62+i*3.4,3+6*i,12-4*i),(-61+i*3.6,8+6*i,27-4*i),(-54+i*3.4,13+6*i,36-4*i),(-44+i*3.4,15+6*i,40-4*i),(-35+i*3.4,12+6*i,37-4*i)],2.03,rubber,8)
    stitch(m,[(-59,-11,49),(-60,2,41),(-56,14,34),(-47,27,26),(-38,37,18),(-28,46,12),(-17,49,8)],threads,.68)
    stitch(m,[(-34,1,49),(-31,13,38),(-29,25,29),(-25,34,20),(-15,42,11)],threads,.59)
    stitch(m,[(-54,-1,-27),(-59,4,-11),(-62,3,8),(-65,-5,26),(-65,-17,42)],threads,.6)
    for i in range(3):
        m.box((-62,.4-6*i,2+i*3.6),(18,3.8,3.3),leather,1.6,.76,compose(L,rz(-.18)),n=2)
    # The pinch web broadens into the dorsal padding, with a short reinforced
    # seam across the flexion joint rather than a straight tube to the cuff.
    m.tube([(-47,-17,44),(-47,-4,44),(-44,6,42),(-40,15,37),(-35,25,29),(-28,32,20)],
           [(18,7),(19,10),(19,10),(18,8),(15,7),(11,5)],khaki,18,X)
    for j in range(3):
        pts=[(-62+4*j,-2+8*j,43-5*j),(-56+4*j,-1+8*j,50-4*j),(-47+4*j,2+8*j,54-4*j),(-36+4*j,3+8*j,52-4*j),(-29+4*j,3+8*j,45-4*j)]
        m.tube(pts,2.21,leather,9)
    stitch(m,[(-62,-7,43),(-54,-3,51),(-45,-2,55),(-34,-2,52),(-28,-2,46)],threads,.66)
    def close_grip(v):
        x,y,z,*attrib=v
        upper=min(1,max(0,(y+4)/42))
        wrist=min(1,max(0,(z-4)/44))
        return (x-3.2*wrist,y-2.4*upper+6.8*wrist,z+5*upper,*attrib)
    m.v=[close_grip(v) for v in m.v]

def arm(m,watch=True):
    # +Z points up the forearm. Smooth creases with irregular, spiraling fabric gathers.
    m.tube([(0,0,-28),(0,0,-20),(0,0,-12),(0,0,8),(0,0,26),(0,0,104)],
        [(20,21),(28,31),(32,34),(34,34),(35,35),(38,38)],cloth,28)
    # A gathered knit cuff, stitched hem and overlapping fastening tab.
    m.tube([(0,0,-16),(0,0,-13),(0,0,-11),(0,0,-8),(0,0,-3),(-1,0,4),(-1,0,10),(0,0,15),(0,0,20),(0,0,24)],
        [(28,30),(30,32),(32,34),(32.5,34.5),(32,34),(33,34),(35,36),(35,36.5),(34,35),(32,33)],cloth,36)
    for z,r,col in ((-11,32.2,leather),(-6,32.6,khaki),(3,33.2,leather),(16,35,leather),(20,34.5,khaki)):
        pts=[(r*cos(t),(r+1.9)*sin(t),z+sin(4*t)) for i in range(41) for t in (tau*i/40,)]
        m.tube(pts,1.24,col,5,Z)
    if watch:
        for z,r in ((-4,33.2),(17,35.6)):
            pts=[(r*cos(t),(r+1.8)*sin(t),z+sin(4*t)) for i in range(21) for t in (pi*i/20,)]
            stitch(m,pts,threads,.48)
        for j in range(6):
            t=pi*.39+.102*j
            p=(34*cos(t),36.6*sin(t),7)
            m.box(p,(2.9,14,2.7),rubber,1,.61,compose(rz(t-pi/2),T),n=2)
    m.box((-33,0,8),(19.5,43,9),cloth,4,1.5,L,n=5)
    m.box((-38,0,8),(16.5,34,2.6),rubber,3,1,L,n=4)
    for i in range(3):m.box((-39.4,0,3+i*5),(2.3,23,1.4),khaki,.7,.4,compose(L,rz(.24)),n=2)
    if watch:
        m.cyl((0,0,42),37.7,33,leather,n=40,b=2.3)
        for z in [29,33,51,55]:
            m.cyl((0,0,z),38.3,2.4,rubber,n=36,b=.63)
        for j in range(22):
            t=pi*j/21
            p=(37.7*cos(t),37.7*sin(t),42)
            m.box(p,(4.3,13.4,1.45),poly,1,.41,compose(rz(t-pi/2),T),n=2)
        dial=compose(rx(.13),compose(rz(.018),T))
        def place(x,y,z):return add((0,0,34),mat(dial,(x,y,z)))
        m.cyl(place(0,0,37),26,13,oxide,dial,n=36,b=2)
        m.cyl(place(0,0,42),24,5.4,bolt,dial,n=36,b=1.3)
        for j in range(16):
            t=j*tau/16
            m.box(place(-25.8*sin(t),25.8*cos(t),38),(6,1.73,6),poly,.73,.58,compose(dial,rz(t)),n=2)
        m.cyl(place(0,0,44.45),21.5,.8,bronze,dial,n=44,b=.35)
        m.cyl(place(0,0,44),21,3,black,dial,n=48,b=.9)
        m.cyl(place(0,0,45),19,1.2,c("142226",2),dial,n=48,b=.34)
        for i in range(12):
            t=i*pi/6
            m.box(place(-17*sin(t),17*cos(t),45.8),(1.3,2.8,.4),orange if not i%3 else paint,.3,.12,compose(dial,rz(t)),n=1)
        m.decal(place(0,0,45.95),dial,(28,9.5),'watch')
        m.decal(place(0,-8,45.95),dial,(9,3),'sync')
        for s in [-1,1]:
            for t in [-1,1]:
                screw(m,place(s*15.6,t*15.6,44.8),1.78,dial)
    # Ripstop jacket with sculpted bunching
    rows=[]; count=48 if watch else 24
    for z,base in [(45,26),(51,33),(55,40),(60,45),(64,46),(68,45),(71,44),(73,45),(76,48),(81,49),(85,46),(87,42),(90,44),(94,51),(99,55),(104,55),(108,51),(112,45),(115,44),(119,50),(124,58),(128,60),(134,58),(138,52),(140,50),(144,52),(149,59),(154,61),(158,59),(162,54),(165,51),(169,54),(172,59),(179,60),(186,55),(192,53),(202,61),(212,63),(219,58),(227,55),(234,59),(245,62),(261,59),(275,63),(290,61),(310,56),(340,59),(400,60)]:
        row=[]
        for j in range(count):
            t=j*tau/count
            k=min(1,max(0,(z-51)/37))
            v=sin(4*t+z*.040)+.63*sin(7*t-z*.051)+.27*sin(13*t+.056*z)
            fold=sin(2*t+z*.035)+.47*cos(5*t+.032*z)+.25*sin(10*t-z*.025)
            r=base+(1.3+2.05*k)*v+.98*k*fold
            r+=k*2.86*sin(t*3-z*.135)*sin(2*t+.93)
            row.append((r*cos(t),r*sin(t)*1.06,z+(1.3+8.1*k)*fold))
        rows.append(row)
    prev=None
    for i,row in enumerate(rows):
        ring=[]
        for j,p in enumerate(row):
            tangent=sub(row[(j+1)%count],row[j-1])
            fwd=sub(rows[min(len(rows)-1,i+1)][j],rows[max(i-1,0)][j])
            n=unit(cross(tangent,fwd))
            ring.append(m.point(p,n,cloth if i<6 else sleeve,0,1 if i>3 else .7))
        if prev:m.connect(prev,ring)
        prev=ring
    for j in ([0,18,33] if watch else [10]):
        pts=[]
        for row in rows[5:]:
            x,y,z=row[j]
            pts.append((x*.997,y*.997,z))
        m.tube(pts,1.14,cloth,7)
        if j==18:stitch(m,[(x*1.019,y*1.019,z) for x,y,z in pts],threads,.41)

def generate():
    m=Mesh();support(m);m.save('support')
    m=Mesh();hand(m);m.save('glove')
    m=Mesh();hand(m,True);m.save('trigger')
    m=Mesh();arm(m);m.save('sleeve')
    m=Mesh();arm(m,False);m.save('off_sleeve')

if __name__=='__main__':generate()

