import math
from PIL import Image, ImageDraw, ImageFont
rows=[l.split(',') for l in open('topdown.txt').read().split(';') if l]
parts=[]
for r in rows:
    x0,z0,x1,z1,yt,yb=map(float,r[:6]); parts.append((x0,z0,x1,z1,yt,yb,tuple(int(r[6][i:i+2],16) for i in (0,2,4)),r[7]=='N'))
f=ImageFont.load_default()
# ---------------- top-down
S=4.0; Z0,Z1,X0,X1=1400,1780,60,352
W=int((Z1-Z0)*S); H=int((X1-X0)*S)+60
im=Image.new('RGB',(W,H),(200,205,210)); d=ImageDraw.Draw(im)
def px(z,x): return ((z-Z0)*S,(x-X0)*S+50)
for x0,z0,x1,z1,yt,yb,c,n in sorted(parts,key=lambda p:p[4]):
    if z1<Z0 or z0>Z1 or x1<X0 or x0>X1: continue
    a=px(z0,x0); b=px(z1,x1)
    k=min(1.0,0.8+yt/200.0); cc=tuple(min(255,int(v*k)) for v in c)
    d.rectangle([a[0],a[1],max(a[0],b[0]-1),max(a[1],b[1]-1)],fill=cc)
d.rectangle([0,0,W,44],fill=(30,100,210))
d.text((10,6),"ZONE 7 (flag ON): top-down drawn from the built part list, 4 px/stud. Z runs right (left = zone 6, right = behind the end wall), X down (top = low X = the bay side).",fill=(255,255,255),font=f)
d.text((10,24),"Marks: gate 7 Z 1436 | room start 1466 | new end wall 1634..1636 | Big Bag plinth 1656..1696 (moved +200). Hero A (ribcage arch) in the left/top bay, hero B (skull cliff) behind the right/bottom wall.",fill=(255,255,255),font=f)
for z,label in [(1436,'gate 7 Z 1436'),(1466,'room 1466'),(1636,'end wall 1636'),(1656,'plinth 1656')]:
    x,_=px(z,X0); d.line([x,46,x,H-14],fill=(255,255,255),width=1); d.text((x+3,48),label,fill=(255,255,255),font=f)
d.rectangle([10,H-14,90,H-8],fill=(0,0,0)); d.text((100,H-16),"20 studs (an avatar is 5)",fill=(0,0,0),font=f)
im.save('topdown_zone7.png')
# ---------------- gate view: a crude painter's-algorithm perspective from gate 7 (eye 7.5 up at X 206, Z g+3, looking +Z), faces flat shaded
W2,H2=1280,720
im2=Image.new('RGB',(W2,H2),(135,190,245)); d2=ImageDraw.Draw(im2)
ex,ey,ez=206.0,7.5,1442.0
fov=math.radians(72); fl=(W2/2)/math.tan(fov/2)
def proj(x,y,z):
    dz=z-ez
    if dz<=0.5: return None
    return (W2/2+(x-ex)/dz*fl, H2/2-(y-ey)/dz*fl)
def draw_box(x0,z0,x1,z1,yt,yb,c):
    # faces facing the camera: -Z face (z0), +/-X faces, top (if above eye)
    faces=[]
    # near face z0
    faces.append(([(x0,yb,z0),(x1,yb,z0),(x1,yt,z0),(x0,yt,z0)],0.9))
    if ex<x0: faces.append(([(x0,yb,z0),(x0,yb,z1),(x0,yt,z1),(x0,yt,z0)],0.7))
    if ex>x1: faces.append(([(x1,yb,z0),(x1,yb,z1),(x1,yt,z1),(x1,yt,z0)],0.7))
    if ey>yt: faces.append(([(x0,yt,z0),(x1,yt,z0),(x1,yt,z1),(x0,yt,z1)],1.0))
    for pts,k in faces:
        # clip z
        pp=[]
        for (x,y,z) in pts:
            z=max(z,ez+0.6); p=proj(x,y,z)
            if p is None: break
            pp.append(p)
        else:
            cc=tuple(min(255,int(v*k)) for v in c)
            d2.polygon(pp,fill=cc)
items=[p for p in parts if p[3]>ez+0.6]
items.sort(key=lambda p:(0 if p[4]<=1.0 else 1, p[4] if p[4]<=1.0 else 0, -(( (p[0]+p[2])/2-ex)**2*0.25+((p[1]+p[3])/2-ez)**2)))
for x0,z0,x1,z1,yt,yb,c,n in items:
    draw_box(x0,max(z0,ez+0.6),x1,z1,yt,yb,c)
d2.rectangle([0,0,W2,22],fill=(30,100,210))
d2.text((8,5),"ZONE 7 from gate 7 (eye X 206, Y 7.5, Z 1442, looking +Z): crude box render of the built part list (no lighting, no kit mesh shapes) - for layout and sight lines only; the real look is UNVERIFIED",fill=(255,255,255),font=f)
im2.save('gateview_zone7.png')
print(im.size,im2.size)
