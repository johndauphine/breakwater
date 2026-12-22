"""VX-4 carbine and APEX H1 reflex sight. Components in millimetres.
Eye axis = origin, +X ejection, -Z downrange.
"""
from forge import *

def optics(m):
    # Hood, laminate, light baffles and locking plate. All four sections are open.
    m.hole((0,0,0),(62,53,57),(54,45,9.5),iron,12,1.25,n=11)
    m.hole((0,0,1.3),(53.95,44.95,50.1),(50,41,8),oxide,9.5,.45,n=10,ao=.75)
    m.hole((0,0,1.9),(50.05,41.05,45.7),(47,38.2,7),bolt,8,.5,n=10,ao=.65)
    m.hole((0,0,2),(47,38.2,41),(44.5,35.9,6.8),black,7,.3,n=10,ao=.7)
    for z in [-15,14,18]:
        m.hole((0,0,z),(44.55,35.95,1.25),(43.9,35.24,6.6),black,6.8,.1,n=10,ao=.4)
    m.box((0,-29,2),(59,20,51),oxide,6,1.5,n=6)
    m.box((0,-36.6,0),(62,6,55),bolt,1.2,.66,n=3)
    m.box((0,-40.1,0),(51,7,58),carbon,2,1.1)
    for s,side in ((-1,L),(1,R)):
        m.box((s*22,-30.5,-37),(17,21,58),carbon,4,1.1,n=5)
        m.box((s*22,-38,-27),(17,11,69),iron,2,1.1)
        m.box((s*28,-30,-9),(20,18,4),oxide,3,.74,side)
        for z in (-18,8):screw(m,(s*30.9,-17.2,z),3.3,side,witness=z<0)
        for z in (-49,-28):screw(m,(s*30.8,-33,z),2.2,side)
        m.decal((s*31.13,3,-3),side,(33.7,6.55),'scope')
        m.decal((s*31.14,-4.4,-3),side,(32.1,3.54),'cage')
        m.box((s*21,-42.6,1),(12,11,52),iron,2.4,.7)
    # Battery tube
    m.cyl((0,-32,-49),11.2,49,carbon,n=36,b=1.1)
    m.cyl((0,-32,-73),10.6,8,bolt,n=36,b=.78)
    teeth(m,(0,-32,-73),B,10.6,7,iron,26,.95)
    # Rubber rear control pod
    m.box((0,-28.6,29.1),(49.5,17.7,6.2),black,5,.91,n=7)
    m.box((0,-28.6,32.1),(46.8,15.5,1.7),carbon,4.6,.7,n=7)
    m.box((0,-28.6,33.1),(44.7,13.6,.67),black,4,.21,n=7)
    for j in (-1,0,1):
        x=14*j
        m.box((x,-28.6,34.1),(12.7,11.3,2.9),poly,3.3,.89,n=5)
        if j==0:
            m.decal((0,-28.7,35.65),B,(8.8,3.6),'nv')
        else:
            for k in range(1+(j==1)):
                m.box((x,-28.45,35.75+k*.06),(6.1,1.2,.48),paint,.41,.2,rz(k*pi/2))
    m.decal((0,-39.5,29.14),B,(26.8,2.33),'scopeid')
    for s in (-1,1):
        screw(m,(s*25,-20.7,28.5),2.5,B)
        screw(m,(s*18,-39.5,29.1),1.55,B,True)
    # Elevation turret, captive thumbwheel and brass witness mark
    m.cyl((-31.8,-25.3,-.5),10.3,3,oxide,L,n=32,b=.76)
    m.cyl((-34,-25.3,-.5),9,4,bolt,L,n=36,b=.86)
    teeth(m,(-34,-25.3,-.5),L,8.96,2.6,iron,28,.86)
    m.cyl((-36,-25.3,-.5),7.2,.66,oxide,L,n=36,b=.27)
    m.cyl((-36.46,-25.3,-.5),5.85,.61,bronze,L,n=32,b=.18)
    m.box((-36.83,-25.3,-.5),(8.8,1.5,.26),black,.52,.12,compose(L,rz(.4)))
    m.box((-36.92,-20.25,-.7),(.94,2.1,.2),orange,.22,.08,L)
    m.decal((-30.96,-25.2,-44),L,(23,2.63),'zero')
    m.decal((-31.5,-20.2,-45.1),L,(7.8,3.68),'up')
    for z in (-28,13):
        m.cyl((-28.5,-40.5,z),4.7,5.2,bolt,L,n=24)
        screw(m,(-31.21,-40.5,z),3.8,L)
    m.box((-29.82,-41.1,-7),(35.2,6.55,4.1),bronze,2,.47,L)
    for i in range(7):m.box((-32,-41.1,-19+i*4),(1.41,4,.6),oxide,.54,.22,compose(L,rz(.18)),n=2)

def body(m):
    # Forged upper. Broken edges form longitudinal highlights.
    m.box((0,-71,-4),(45,49,217),carbon,10,2.1,n=8)
    m.box((0,-58,-4),(41,24,219),iron,7,1.8,n=6)
    m.box((0,-77,38),(41,42,140),oxide,8,2,n=5)
    m.cyl((0,-69,111),18,19,bolt,b=1.5,n=36)
    m.cyl((0,-69,131),15,45,oxide,b=1.2,n=36)
    for z in [119,123,126]:
        m.cyl((0,-69,z),16.2,2,bolt,n=28)
    m.box((0,-78,233),(50,74,190),poly,15,3,n=7)
    m.box((0,-70,226),(55,57,162),rubber,16,4,n=7)
    m.box((0,-94,-3),(40,37,175),iron,6,1.6,n=6)
    m.box((0,-100,-66),(40.6,62.5,84),carbon,4,2,rx(-.078))
    m.box((0,-129,-67.7),(45,10.1,89),iron,3,1.2,rx(-.054))
    m.box((0,-136,-67.7),(38,5,83),black,1,.6)
    m.box((0,-100,-112),(36.5,17,12),bolt,4,1)
    m.box((0,-102,54),(35,28,47),carbon,4,.9)
    # Trigger bow and undercut
    m.box((0,-137,4),(14,7,65),carbon,2,.7)
    m.box((0,-125,29),(16,33,9),carbon,2,.7)
    m.tube([(0,-109,2),(0,-118,6),(0,-125,3),(0,-130,-3)],[(4,4),(4,3.5),(4,2.6),(3,2)],steel,10)
    for s,side in [(-1,L),(1,R)]:
        m.box((21.7*s,-69,7),(161,13.4,4.4),oxide,3,.87,side)
        m.box((23.1*s,-70,4),(154,8.3,2.8),black,3,.59,side)
        m.box((22.3*s,-82,4),(165,8,3),iron,2,.64,side)
        for z,y,r in [(66,-94,3.78),(36,-87,2.2),(-95,-108,2.7),(-16,-104,2.33),(-5,-91,2.01),(-103,-80,3.23)]:
            screw(m,(s*(23 if y>-92 else 20.4),y,z),r,side,witness=z==66)
        m.box((20.3*s,-105,-64),(77,38,2.5),iron,3,.5,side)
        for z in (-87,-81):
            m.box((s*21.9,-105,z),(3.6,35,1.5),carbon,.73,.32,side)
        m.box((s*22,-106,-40),(17,28,4),carbon,3,.73,side)
        m.box((s*21,-110,-12),(16,8,4),black,3,.5,side)
        m.box((s*23,-109,-12),(13,7,3),bolt,2,.67,side)
        for i in range(6):m.box((s*24.61,-109,-17+i*2),(.72,5,.7),iron,.25,.1,side,n=1)
    # Nonreciprocating charging handle
    m.box((0,-55,102),(86,14,20),oxide,5,1.6,n=5)
    for s in [-1,1]:
        p=(s*33,-55,103)
        m.box(p,(25,15.3,21),iron,3.5,1.22,ry(-s*.16))
        for i in range(6):
            m.box((s*(23.8+i*3.21),-55,113+(i-2)*.46),(1.8,11.7,2.8),carbon,.54,.32,ry(-s*.16),n=2)
        m.cyl((s*33,-47.22,103),3,.88,black,T,n=16)
        screw(m,(s*33,-46.8,103),2.55,T)
    m.decal((0,-54,112.3),B,(29,4.8),'slide')
    m.box((-42,-55,104),(8.5,3.4,20.3),bronze,1,.4)
    # Hatch and controls
    m.box((-24.3,-68,0),(105,14,3),carbon,4,.77,L)
    m.decal((-25.93,-67.1,-6),L,(53.6,5.3),'receiver')
    m.decal((-25.95,-71.69,-6),L,(47.6,2.8),'series')
    m.box((-26.07,-68,33.6),(11,11,.56),black,1,.2,L)
    m.decal((-26.46,-68,33.6),L,(9,9),'qr')
    m.decal((-21.73,-101.1,-65),L,(24,6.8),'vantage')
    m.decal((-21.78,-108,-65),L,(27.6,2.8),'caliber')
    m.decal((-21.78,-116,-65),L,(24,6),'bar')
    m.box((-24,-83,-25),(12,25,5),carbon,3.53,.79,L)
    for i in range(7):m.box((-26.45,-77.1-2.1*i,-25),(10,1.45,2),bolt,.55,.42,L,n=2)
    m.cyl((-22.6,-99,33),9,6.3,oxide,L,n=26,b=.84)
    m.cyl((-25.8,-99,33),7.4,3.8,bolt,L,n=24,b=.6)
    m.box((-28,-103,43),(24,8.6,4.8),iron,3,.75,compose(L,rz(-.38)))
    m.box((-30.45,-100,35),(5,2.22,.4),orange,.45,.1,compose(L,rz(-.38)))
    m.decal((-20.27,-94.4,14),L,(12.1,4.1),'fire')
    m.decal((-20.4,-101,60),L,(13,3.5),'safe')
    m.decal((-20.33,-91.7,47),L,(12,3.4),'auto')
    # Ejection port
    m.box((24.1,-67,-24),(76,21,4.8),black,5,.9,R)
    m.cyl((25,-79,-24),2.4,73,bolt)
    m.box((26,-84,-24),(69,13,3),carbon,3,.5,R)
    m.box((29,-66,21),(15,18,14),iron,4,1.2,compose(R,ry(-.4)))
    m.box((0,-157,60),(35,113,45),poly,7,2,rx(-.32))
    for i in range(12):
        m.box((0,-125-i*6.6,51+i*2.12),(36,3.32,46),rubber,1.2,.53,rx(-.32),n=2)

def front(m):
    m.box((0,-68,-214),(48,56,216),green,12,2,n=8)
    m.box((0,-68,-113),(50,58,15),bolt,12,.88,n=8)
    m.box((0,-68,-318),(50,57,12),carbon,12,.96,n=7)
    m.box((0,-45,-112),(27,8,411),carbon,2,.52)
    # Slotted accessory rail, interrupted where covered by the optic.
    for i in range(39):
        z=90-i*10.22
        if -65<z<30:continue
        m.box((0,-40,z),(31,6.8,6.32),iron,1.8,.56,n=2)
        if i%4==1:m.decal((0,-36.51,z),T,(8,3.4),'rail')
    # Folded rear iron sight
    m.box((0,-38,64),(37,8,42),oxide,2.53,.6)
    m.box((0,-34,61),(29,7,33),carbon,3,.9)
    m.box((0,-32,61),(17,4.6,29),bolt,2,.52)
    m.cyl((0,-34,81),6.1,38,iron,R,n=24,b=.83)
    m.box((0,-34,86.95),(22.8,5,1.17),oxide,1.3,.34)
    m.decal((0,-34,87.62),B,(12.55,3.2),'rail')
    for s,side in [(1,R),(-1,L)]:
        screw(m,(s*19.3,-34,81),4.1,side,True)
        m.box((s*12,-32,56),(6,6,27),iron,2,.58)
        for y in (-54,-79):
            for i in range(5):
                z=-141-i*37
                m.box((s*23.9,y,z),(27,9,1.3),oxide,3.3,.55,side,n=3)
                m.box((s*24.5,y,z),(25,6.7,.53),black,3,.25,side,n=3)
        for i in range(7):
            z=-133-i*26
            m.box((s*24.2,-66,z),(18,8,1.2),black,3,.32,side,n=3)
        for z in (-113,-318):screw(m,(s*25,-70,z),4,side,witness=True)
        m.box((s*26.5,-67,-200),(98,22,6),oxide,6,.8,side)
        for i in range(10):
            m.box((s*29.8,-67,-159-9.1*i),(4.3,20,4.3),iron,1.33,.48,side,n=2)
    # Front post, cable and pressure pad
    m.box((0,-38,-301),(29,9,55),oxide,3,1)
    m.cyl((0,-33,-317),6.4,36,bolt,R)
    m.box((0,-32,-294),(23,11,37),carbon,3,1)
    m.box((0,-31,-287),(7,14,21),oxide,3,.93)
    m.box((0,-36,-189),(29,8,87),oxide,2.5,1)
    m.box((0,-32,-189),(23,4,74),rubber,1.9,.72)
    for i in range(14):
        m.box((0,-29.75,-160-i*4.38),(18,1,1.6),poly,.28,.2,n=1)
    m.tube([(9,-34,-216),(17,-35,-224),(24,-43,-234),(31,-52,-244),(35,-56,-263)],2.3,rubber,12)
    m.cyl((35,-56,-287),11,73,carbon,n=28,b=.91)
    m.cyl((35,-56,-323),13,21,iron,n=28,b=.95)
    for i in range(7):
        m.cyl((35,-56,-309+4*i),11.7,2.23,bolt,n=22,b=.37)
    m.cyl((35,-56,-255),9,7,oxide)
    m.cyl((0,-68,-354),10.5,73,bolt,n=28)
    m.cyl((0,-68,-343),14,26,oxide,n=28,b=1)
    for z in [-337,-342,-347]:m.cyl((0,-68,z),14.6,2.6,iron,n=20)
    m.cyl((0,-68,-395),15.3,50,carbon,n=32,b=1.15,inner=7)
    m.cyl((0,-68,-378),17,12,bolt,n=12,b=.83)
    for i in range(3):
        z=-390-i*9
        m.cyl((0,-68,z),15.7,3.2,oxide,n=24)
        m.box((0,-52.9,z),(10,1,4),black,.36,.16,n=2)
    m.box((0,-96,-172),(34,13,50),oxide,3,1)
    m.box((0,-109,-157),(29,33,16),poly,6,2,rx(-.29))
    for i in range(3):
        m.box((0,-108-i*6,-159+i*1.8),(30,3,17),rubber,1,.46,rx(-.29),n=2)

def magazine(m):
    # Curved follower housing.
    m.box((0,-22,0),(33,64,72),poly,3,1.2)
    m.box((0,-73,-5),(33,78,72),poly,3,1.2,rx(.14))
    m.box((0,-106,-10),(39,13,80),rubber,4,1.1,rx(.14))
    for s,side in ((1,R),(-1,L)):
        for i in range(3):
            z=-22*i+22
            m.box((s*16.7,-23,z),(14,36,2.6),rubber,3,.66,side)
            m.box((s*16.7,-70,z-5),(14,51,2.6),rubber,3,.66,compose(rx(.14),side))
        m.box((s*18.3,-30,0),(61,10,2.3),coyote,3,.72,side)
        m.decal((s*19.6,-30,0),side,(16,5.7),'mag')
    m.cyl((0,9,-1),5.5,58,brass)
    m.cyl((0,9,-28),3.8,12,bronze)

def extract(m):
    m.cyl((0,0,0),4.53,33,brass,n=16)
    m.cyl((0,0,16.2),4.85,1.7,brass,n=16)
    m.cyl((0,0,17.05),2.4,.28,bronze,n=12)
    m.cyl((0,0,-19.5),3.5,8,brass,n=14,inner=2.5)

def generate():
    m=Mesh();optics(m);body(m);front(m);m.save('vx4')
    m=Mesh();magazine(m);m.save('mag')
    m=Mesh();extract(m);m.save('casing')
    m=Mesh();m.box((0,0,0),(65,14,3),bolt,3.3,.92,R);m.save('bolt')

if __name__=='__main__':
    generate()
    surface_map()

