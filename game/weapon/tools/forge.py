"""BREAKWATER viewmodel forge. Offline millimetre-scale mesh authoring toolkit."""
import os, sys, random, struct
from pathlib import Path
from math import *
root = Path(__file__).resolve().parent.parent
work = root / ".work"
work.mkdir(exist_ok=True)
sys.path.insert(0, str(work / "packages"))
import numpy as np
from PIL import Image, ImageFont, ImageDraw
random.seed(92)
np.random.seed(92)

X,Y,Z = (1,0,0),(0,1,0),(0,0,1)
def mul(a,s):return(a[0]*s,a[1]*s,a[2]*s)
def add(a,b):return(a[0]+b[0],a[1]+b[1],a[2]+b[2])
def sub(a,b):return(a[0]-b[0],a[1]-b[1],a[2]-b[2])
def cross(a,b):return(a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
def dot(a,b):return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def length(a):return sqrt(dot(a,a))
def unit(a):return mul(a,1/max(length(a),1e-9))
def flip(a):return mul(a,-1)
def mat(a,p):return add(add(mul(a[0],p[0]),mul(a[1],p[1])),mul(a[2],p[2]))
def compose(a,b):return tuple(mat(a,v) for v in b)
R=(flip(Z),Y,X)
L=(Z,Y,flip(X))
T=(X,flip(Z),Y)
D=(X,Z,flip(Y))
B=(X,Y,Z)
F=(flip(X),Y,flip(Z))
def rx(t):return X,(0,cos(t),sin(t)),(0,-sin(t),cos(t))
def ry(t):return (cos(t),0,-sin(t)),Y,(sin(t),0,cos(t))
def rz(t):return (cos(t),sin(t),0),(-sin(t),cos(t),0),Z
def toward(z,up=Y):
    z=unit(z); x=unit(cross(up,z) if abs(dot(z,up))<.999 else cross(X,z))
    return x,cross(z,x),z

# Class encoded in vertex alpha. All swatches in display sRGB.
def c(rgb,k=0):return (*bytes.fromhex(rgb),k)
iron=c("41474b")
steel=c("69727a",1)
stainless=c("bfc2b9",1)
carbon=c("34383b")
oxide=c("292c30")
bolt=c("444a50",1)
bronze=c("857562",1)
coyote=c("786c57")
green=c("5e604d")
black=c("16181a",2)
poly=c("383b3a",2)
rubber=c("242726",2)
orange=c("fe8034",3)
white=c("d0d1c6",3)
paint=c("959a96",3)
cloth=c("535041",4)
leather=c("393b35",5)
khaki=c("827b64",4)
threads=c("9b9079",4)
sleeve=c("777261",6)
label=c("ffffff",7)
brass=c("d5a358",1)

def bake_occlusion(verts,triangles):
    """Trace a cosine-weighted hemisphere into the part's voxelized surface.

    Tiny contact shadows remain visible on WebGL, where SSAO is unavailable.
    """
    # One cell per 1.1 mm, with an empty 24 mm gutter for local rays.
    xyz=verts[:,:3]/1.1
    xyz=xyz-xyz.min(axis=0)+24
    shape=tuple(np.ceil(xyz.max(axis=0)+25).astype('int32'))
    field=np.zeros(shape,dtype=np.uint8)
    a,b,c=xyz[triangles.ravel()].reshape(-1,3,3).transpose(1,0,2)
    ab=b-a; ac=c-a
    lengths=np.maximum(np.linalg.norm(ab,axis=1),np.linalg.norm(ac,axis=1))
    # Group triangles by diameter to bound temporary allocations.
    steps=np.clip(np.ceil(np.log2(np.maximum(2,lengths*1.45))),1,10)
    for n in range(1,int(np.max(steps))+1):
        inds=np.nonzero(steps==n)[0]
        if not len(inds):continue
        div=2**n
        y,x=np.triu_indices(div+1)
        u=(y/div).astype('float32')
        v=(1-x/div).astype('float32')
        batch=max(1,400000//len(x))
        for start in range(0,len(inds),batch):
            s=inds[start:start+batch]
            p=a[s,None]+ab[s,None]*u[None,:,None]+ac[s,None]*v[None,:,None]
            field[tuple(p.astype('int32').reshape(-1,3).T)]=1
    n=verts[:,3:6]
    u=np.cross(n, np.where((np.abs(n[:,1])>.91)[:,None],np.asarray([X],dtype='float32'),np.asarray([Y],dtype='float32')))
    u/=np.maximum(np.linalg.norm(u,axis=1,keepdims=True),1e-8)
    v=np.cross(n,u)
    origin=xyz+n*1.32
    ao=np.zeros(len(xyz),dtype='float32')
    count=26
    for j in range(count):
        t=j*pi*(3-sqrt(5))
        elevation=(j+.5)/count
        ray=n*sqrt(elevation)+(cos(t)*u+sin(t)*v)*sqrt(1-elevation)
        shade=np.zeros_like(ao)
        for step in (1,2,3,4,5.6,7.4,9.5,12,15.5,19):
            q=(origin+ray*step).astype('int32')
            hit=field[q[:,0],q[:,1],q[:,2]]
            shade=np.maximum(shade,hit*(1-step/21.0))
        ao+=shade/count
    verts[:,11]*=np.clip(1-ao*1.04,.29,1)

class Mesh:
    def __init__(self):
        self.v=[];self.i=[]
    def point(self,p,n,col,wear=0,ao=1,uv=(0,0)):
        i=len(self.v)
        self.v.append((*p,*n,*col,wear,ao,*uv))
        return i
    def quad(self,a,b,c,d):
        # Godot fronts wind clockwise.
        self.i.extend((a,c,b,c,a,d))
    def connect(self,a,b,reverse=False):
        if reverse:a,b=b,a
        for i in range(len(a)):self.quad(a[i-1],a[i],b[i],b[i-1])
    def cap(self,arr,reverse=False):
        if reverse:arr=arr[::-1]
        for i in range(2,len(arr)):self.i.extend((arr[0],arr[i],arr[i-1]))
    def save(self,name):
        arr=np.asarray(self.v,dtype=np.float32)
        idx=np.asarray(self.i,dtype=np.int32).reshape(-1,3)
        if name in ('vx4','glove','trigger','sleeve','off_sleeve','mag'):
            bake_occlusion(arr,idx)
        # Camera stays behind the weapon. Cull faces that are back-facing
        # from every point in the expanded envelope of the animated eye.
        if name=='vx4':
            a,b,d=arr[idx.ravel(),:3].reshape(-1,3,3).transpose(1,0,2)
            normal=np.cross(d-a,b-a)
            outer=np.where(normal>0,[48,214,533],[-398,-163,110])
            facing=np.sum(normal*(outer-a),axis=1)
            idx=idx[facing>0]
        else:
            a,b,d=arr[idx.ravel(),:3].reshape(-1,3,3).transpose(1,0,2)
            idx=idx[np.linalg.norm(np.cross(d-a,b-a),axis=1)>0.000001]
        used,idx=np.unique(idx.ravel(),return_inverse=True)
        arr=arr[used]
        self.i=idx
        arr[:,:3]*=.001
        arr[:,6:9]/=255
        arr[:,9]/=10
        arr[:,3:6]/=np.maximum(np.linalg.norm(arr[:,3:6],axis=1,keepdims=True),1e-7)
        with (work/(name+'.mesh')).open('wb') as out:
            out.write(struct.pack('II',len(arr),len(self.i)))
            for a,b in ((0,3),(3,6),(6,10),(10,12),(12,14)):
                out.write(arr[:,a:b].tobytes())
            out.write(np.asarray(self.i,dtype=np.int32).tobytes())
        print(f'{name:<14} {len(arr):6d} verts {len(self.i)//3:6d} tris')

    def profile(self,p,m,col,outline,rings,reverse=False):
        prev=None
        for z,off,lean,wear,ao in rings:
            row=[]
            for x,y,nx,ny in outline:
                v=add(p,mat(m,(x+off*nx,y+off*ny,z)))
                n=mat(m,(nx*cos(lean),ny*cos(lean),sin(lean)))
                row.append(self.point(v,flip(n) if reverse else n,col,wear,ao))
            if prev is not None:self.connect(prev,row,reverse)
            prev=row
    def extrusion(self,p,m,col,outline,depth,b,inner=None,wear=1,ao=1):
        h=depth*.5;b=min(b,h*.97)
        if b<.16:b=0
        def fill(outline,z,sign,offset):
            return [self.point(add(p,mat(m,(x+nx*offset,y+ny*offset,z))),mul(m[2],sign),col,0,ao) for x,y,nx,ny in outline]
        for s in (-1,1):
            ring=fill(outline,h*s,s,-b)
            if inner is not None:
                inside=fill(inner,h*s,s,b)
                self.connect(ring,inside,s<0)
            else:self.cap(ring,s<0)
        rings=[(-h,-b,-pi/2,.08*wear,ao),(-h+b*.29,-b*.29,-pi/4,wear,ao),(-h+b,0,0,.12*wear,ao),
               (h-b,0,0,.12*wear,ao),(h-b*.29,-b*.29,pi/4,wear,ao),(h,-b,pi/2,.08*wear,ao)]
        if b<.16:
            rings=[(-h,0,0,.15*wear,ao),(h,0,0,.15*wear,ao)]
        elif b<.5:
            rings=[(-h,-b,-pi*.30,.35*wear,ao),(-h+b,0,0,.15*wear,ao),
                   (h-b,0,0,.15*wear,ao),(h,-b,pi*.30,.35*wear,ao)]
        self.profile(p,m,col,outline,rings)
        if inner is not None:self.profile(p,m,col,inner,[(z,-off,-lean,w,a*.8) for z,off,lean,w,a in rings],True)
    def box(self,p,size,col,r=.7,b=.38,m=B,wear=1,ao=1,n=3):
        a,h,d=size
        r=min(r,min(a,h)*.49)
        if r<.84:n=1
        self.extrusion(p,m,col,rounded(a,h,r,n),d,min(b,r),wear=wear,ao=ao)
    def hole(self,p,size,inner,col,r=3,b=.6,m=B,wear=1,ao=1,n=5):
        self.extrusion(p,m,col,rounded(*size[:2],r,n),size[2],b,rounded(*inner[:2],inner[2],n),wear=wear,ao=ao)
    def cyl(self,p,r,d,col,m=B,n=24,b=.32,wear=1,ao=1,inner=0):
        if r<4.5:n=min(n,13)
        self.extrusion(p,m,col,circle(r,n),d,min(b,r*.25),circle(inner,n) if inner else None,wear,ao)
    def tube(self,pts,radii,col,n=16,u=X,wear=0,ao=1,caps=True):
        # Swept elliptical sections, parallel-transported tangent frame.
        if type(radii) in (int,float):radii=[radii]*len(pts)
        rows=[]
        for i,p in enumerate(pts):
            front=unit(sub(pts[min(len(pts)-1,i+1)],pts[max(0,i-1)]))
            if abs(dot(u,front))>.999:u=Y if abs(dot(front,Y))<.9 else Z
            v=unit(cross(front,u))
            u=cross(v,front)
            r=radii[i]
            a,b=r if type(r)==tuple else (r,r)
            row=[]
            for q in range(n):
                t=q*tau/n; normal=add(mul(u,cos(t)),mul(v,sin(t)))
                vertex=add(p,add(mul(u,a*cos(t)),mul(v,b*sin(t))))
                row.append((vertex,normal))
            rows.append(row)
        prev=None
        for i,row in enumerate(rows):
            ring=[]
            for j,(p,normal) in enumerate(row):
                along=sub(rows[min(len(rows)-1,i+1)][j][0],rows[max(0,i-1)][j][0])
                around=sub(row[(j+1)%n][0],row[j-1][0])
                nrm=unit(cross(around,along))
                if dot(nrm,normal)<0:nrm=flip(nrm)
                ring.append(self.point(p,nrm,col,wear,ao))
            if prev:self.connect(prev,ring)
            elif caps:self.cap(ring,True)
            prev=ring
        if caps:self.cap(prev)
    def decal(self,p,m,size,code,col=None):
        rect=labels[code]
        pts=[]
        for x,y in ((-1,-1),(1,-1),(1,1),(-1,1)):
            v=add(p,mat(m,(x*size[0]/2,y*size[1]/2,0)))
            uv=(rect[(x+1)//2*2],rect[(1-y)//2*2+1])
            pts.append(self.point(v,m[2],col or label,0,1,uv))
        self.quad(*pts)
def circle(r,n):return [(r*cos(i*tau/n),r*sin(i*tau/n),cos(i*tau/n),sin(i*tau/n)) for i in range(n)]
def rounded(w,h,r,n=4):
    return [(w*.5*sx+r*(cos(t)-sx),h*.5*sy+r*(sin(t)-sy),cos(t),sin(t))
            for j,(sx,sy) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1)))
            for i in range(n+1) for t in ((j+i/n)*pi/2,)]

def screw(mesh,p,r=2.5,m=L,slot=False,witness=False):
    def P(z):return add(p,mul(m[2],z))
    mesh.cyl(P(.03),r*1.19,.19,black,m,n=20,b=.08)
    mesh.cyl(P(.45),r,.84,bolt,m,n=20,b=.24)
    if slot:mesh.box(P(.9),(r*1.59,r*.28,.18),black,.12,.03,compose(m,rz(.41)),n=1)
    else:mesh.cyl(P(.88),r*.55,.08,black,m,n=6,b=.03)
    if witness:mesh.box(add(P(1),mul(m[0],.92*r)),(r*.9,r*.23,.12),orange,.08,.04,m,n=1)
def teeth(mesh,p,m,r,h,color,count,w=.55):
    for i in range(count):
        matx=compose(m,rz(i*tau/count))
        pos=add(p,mul(matx[1],r))
        mesh.box(pos,(w,.73,h),color,.1,.04,matx,n=1)

labels={}
def engravings():
    atlas=Image.new('RGBA',(2048,1024),(255,255,255,0))
    draw=ImageDraw.Draw(atlas)
    def tag(code,xy,text,sz=52,ink='#c7c7bd',typ='arialbd.ttf'):
        font=ImageFont.truetype('C:/Windows/Fonts/'+typ,sz)
        x,y=xy
        l,t,r,b=draw.textbbox((x,y),text,font=font)
        draw.text((x,y),text,font=font,fill=ink)
        labels[code]=((l-1)/2048,(t-1)/1024,(r+1)/2048,(b+1)/1024)
    tag('scope',(16,4),'APEX   //   H1',72)
    tag('nv',(620,4),'N V',86)
    tag('up',(900,4),'U P',70)
    tag('zero',(1160,4),'1 CLICK   /   0.5 MOA',60)
    tag('cage',(16,133),'110-94   •   0427A',74,typ='consolab.ttf')
    tag('scopeid',(855,132),'A P E X    D Y N A M I C S',70)
    tag('vantage',(12,241),'VX-4',110)
    tag('caliber',(431,274),'5.56 × 45   /   NATO',72)
    tag('safe',(1250,260),'SAFE',86)
    tag('auto',(1576,260),'AUTO',86,ink='#fa854e')
    tag('receiver',(10,390),'HARBOR   DEFENSE',80)
    tag('series',(954,390),'C-17    /    3579  2112',72,typ='consola.ttf')
    tag('arrow',(12,497),'➤',85,typ='seguisym.ttf')
    tag('rail',(180,497),'T 14',84)
    tag('fire',(470,497),'FIRE',84)
    tag('watch',(800,497),'18:42',83,typ='consolab.ttf')
    tag('sync',(1100,497),'SYNC',78)
    tag('slide',(1390,497),'CHARGE',80)
    tag('arm',(16,646),'S M U   /   0 7',85)
    tag('cuff',(750,646),'FIELDWORKS',75)
    tag('mag',(1430,645),'30   /   P',80)
    x,y=14,799
    for i in range(52):
        w=random.randrange(1,5)*3
        draw.rectangle((x,y,x+w,y+87),fill='#c5bfb3'); x+=w+random.randrange(1,4)*3
    labels['bar']=(14/2048,y/1024,x/2048,(y+87)/1024)
    for i in range(18):
        for j in range(18):
            if random.random()<.47 or i==0 or j==17:
                draw.rectangle((1100+10*i,780+10*j,1109+10*i,789+10*j),fill='#d9d6c7')
    labels['qr']=(1100/2048,780/1024,1280/2048,960/1024)
    atlas.save(work/'stamps.png')
engravings()

def surface_map():
    N=1024
    def grain(n):
        src=np.random.normal(127.5,45,(n,n)).clip(0,255).astype('uint8')
        return (np.asarray(Image.fromarray(np.tile(src,(3,3))).resize((N*3,N*3),Image.Resampling.BICUBIC))[N:N*2,N:N*2].astype('float32')/255.-.5)*5.6
    uneven=grain(4)*.26+grain(9)*.3+grain(28)*.21+grain(74)*.15+grain(186)*.13+grain(507)*.16+grain(1024)*.12
    pores=grain(1012)*.43+grain(608)*.16+grain(167)*.09
    scuff=Image.new('L',(N,N))
    draw=ImageDraw.Draw(scuff)
    for i in range(1050):
        x,y=[random.random()*N for _ in range(2)]
        t=random.random()*tau
        for j in range(random.choice([1,1,1,2,4,5])):
            d=random.expovariate(1/16)+2
            x+=random.uniform(-6,6);y+=random.uniform(-6,6)
            draw.line((x,y,x+d*cos(t),y+d*sin(t)),random.randrange(45,230),random.choice([1,1,1,2]))
    scratches=np.asarray(scuff).astype('float32')/255
    Y0,X0=np.mgrid[0:N,0:N]
    weave=.5+.22*np.sin(X0*tau/8+np.sin(Y0*tau/8)*.52)+.15*np.sin(Y0*tau/8+np.cos(X0*tau/8)*.56)+.09*np.sin((X0+Y0)*tau/16)
    packed=np.stack([.5+pores*.42,.5+uneven*.43,scratches*(.77+pores*.42),weave+pores*.18],axis=2)
    # Each channel is independent data, so never premultiply the weave alpha.
    channels=[Image.fromarray((packed[:,:,i].clip(0,1)*255).astype('uint8')).resize((512,512),Image.Resampling.LANCZOS) for i in range(4)]
    Image.merge('RGBA',channels).save(work/'workshop.png')

