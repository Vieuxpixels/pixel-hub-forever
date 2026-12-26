#!/usr/bin/env python3
"""Dessine les images du module Balises (img/nodes, img/pins, img/*.tga) et fabrique Modules/BeaconData.lua.
Dessins faits pour Pixel-Hub Forever, tout en code. Prérequis : pip install cairocffi opencv-python numpy scipy pillow"""
import cairocffi as c, math, random, os, re, cv2
import numpy as np
from PIL import Image
S=256; R=math.radians
def col(h,k=1.0):
    h=h.lstrip('#'); v=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(min(1,x*k) if k<=1 else x+(1-x)*(k-1) for x in v)
class P:
    def __init__(s): s.s=c.ImageSurface(c.FORMAT_ARGB32,S*2,S*2); s.x=c.Context(s.s); s.x.scale(2,2); s.x.set_line_join(c.LINE_JOIN_ROUND); s.x.set_line_cap(c.LINE_CAP_ROUND)
    def fill(s,g,line=None,w=3):
        if isinstance(g,str): s.x.set_source_rgb(*col(g))
        elif isinstance(g,tuple): s.x.set_source_rgba(*g)
        else: s.x.set_source(g)
        if line: s.x.fill_preserve(); s.x.set_line_width(max(1.1,w*.36)); s.x.set_source_rgba(*col(line),1); s.x.stroke()
        else: s.x.fill()
    def lin(s,a,b,*st):
        g=c.LinearGradient(*a,*b); [g.add_color_stop_rgb(o,*(col(h) if isinstance(h,str) else h)) for o,h in st]; return g
    def rad(s,cx,cy,r,*st,fx=None,fy=None):
        g=c.RadialGradient(cx if fx is None else fx,cy if fy is None else fy,0,cx,cy,r); [g.add_color_stop_rgb(o,*(col(h) if isinstance(h,str) else h)) for o,h in st]; return g
    def poly(s,p): s.x.move_to(*p[0]); [s.x.line_to(*q) for q in p[1:]]; s.x.close_path()
    # feuille : base, angle (0 = haut), longueur, largeur, couleurs
    def leaf(s,bx,by,a,L,W,c1,c2,vein=True,wave=0,tip=1.0,line=None,petal=False):
        x=s.x; x.save(); x.translate(bx,by); x.rotate(R(a)); d=line or c2
        def shape():
            x.move_to(0,0)
            if petal: x.curve_to(-W*.30,-L*.14,-W*.72,-L*.58,-W*.30,-L*.86); x.curve_to(-W*.16,-L*.96,-W*.05,-L*.95,wave,-L*tip); x.curve_to(W*.05,-L*.95,W*.16,-L*.96,W*.30,-L*.86); x.curve_to(W*.72,-L*.58,W*.30,-L*.14,0,0)
            else: x.curve_to(-W*.50,-L*.16,-W*.64,-L*.58,wave,-L*tip); x.curve_to(W*.64,-L*.58,W*.50,-L*.16,0,0)
            x.close_path()
        shape(); s.fill(s.lin((0,-L),(0,0),(0,col(c1,1.32)),(.35,c1),(.8,c2),(1,col(c2,.75))),None)
        x.save(); shape(); x.clip()
        # moitie dans l'ombre, moitie eclairee
        x.move_to(0,4); x.curve_to(W*.10,-L*.3,W*.02,-L*.7,wave,-L*tip-3); x.line_to(W,-L*tip); x.line_to(W,4); x.close_path(); x.set_source_rgba(*col(c2,.45),.34); x.fill()
        g=c.RadialGradient(-W*.16,-L*.62,0,-W*.16,-L*.62,W*.62); g.add_color_stop_rgba(0,1,1,1,.50); g.add_color_stop_rgba(1,1,1,1,0); x.set_source(g); x.paint()
        g=c.RadialGradient(0,0,0,0,0,L*.42); g.add_color_stop_rgba(0,*col(c2,.35),.75); g.add_color_stop_rgba(1,*col(c2,.35),0); x.set_source(g); x.paint()
        if petal:
            x.set_line_width(.75)
            for i in range(-4,5):
                x.move_to(i*.5,-L*.06); x.curve_to(i*W*.055,-L*.3,i*W*.105,-L*.6,i*W*.075+wave,-L*(.90-abs(i)*.03)); x.set_source_rgba(*(col(c1,1.7) if i%2 else col(c2,.8)),.55); x.stroke()
        elif vein or L>60:
            n=6 if L>60 else 4
            for j in range(n):
                t=.14+j*.72/n; r=W*.52*math.sin(math.pi*min(1,t+.12))
                for q in (-1,1):
                    x.move_to(wave*t*.6,-L*t); x.curve_to(q*r*.35,-L*(t+.05),q*r*.75,-L*(t+.12),q*r,-L*(t+.22)); x.set_line_width(.9); x.set_source_rgba(*(col(c1,1.55) if q<0 else col(c1,1.2)),.62); x.stroke()
                    x.move_to(wave*t*.6,-L*t+1.6); x.curve_to(q*r*.35,-L*(t+.05)+1.6,q*r*.75,-L*(t+.12)+1.6,q*r,-L*(t+.22)+1.6); x.set_line_width(.8); x.set_source_rgba(*col(c2,.4),.38); x.stroke()
            x.move_to(0,0); x.curve_to(0,-L*.3,wave*.4,-L*.7,wave,-L*.97); x.set_line_width(1.7); x.set_source_rgba(*col(c1,1.65),.9); x.stroke()
        x.restore()
        shape(); x.set_line_width(1.25); x.set_source_rgba(*col(d,.38),.95); x.stroke()
        # lisere de lumiere sur le bord gauche
        x.move_to(-W*.30,-L*.30); x.curve_to(-W*.42,-L*.5,-W*.34,-L*.74,-W*.10+wave,-L*.92); x.set_line_width(1.1); x.set_source_rgba(1,1,1,.60); x.stroke()
        x.restore()
    def stem(s,pts,w=9,c1='#6fae3c',c2='#2f5a1c'):
        x=s.x
        w=w*.74
        for ww,cc,al in ((w+2.2,col(c2,.42),1),(w,col(c2,1.1),1),(w*.66,col(c1),1),(w*.22,col(c1,1.65),.85)):
            x.set_line_width(ww); x.set_source_rgba(*cc,al); x.move_to(*pts[0])
            if len(pts)==4: x.curve_to(*pts[1],*pts[2],*pts[3])
            else: [x.line_to(*p) for p in pts[1:]]
            x.stroke()
    # fleur : n petales, r longueur, w largeur
    def flower(s,cx,cy,r,n,w,c1,c2,core='#ffd84a',sq=1.0,rot=0,layers=1,point=1.0,cr=.24,vein=False):
        x=s.x; x.save(); x.translate(cx,cy); x.scale(1,sq)
        for l in range(layers):
            k=1-.30*l
            for i in range(n):
                s.leaf(0,0,rot+(i+.5*l)*360/n,r*k,w*k,c1 if l==0 else '#%02x%02x%02x'%tuple(int(v*255) for v in col(c1,1.25)),c2,tip=point,petal=True)
        x.arc(0,0,r*cr,0,7); s.fill(s.rad(0,0,r*cr,(0,col(core,1.5)),(.6,core),(1,col(core,.6)),fx=-r*.06,fy=-r*.08),None)
        x.arc(0,0,r*cr,0,7); x.set_line_width(1.1); x.set_source_rgba(*col(core,.3),1); x.stroke()
        for i in range(26):
            a=i*2.39996; q=r*cr*.17*math.sqrt(i); x.arc(math.cos(a)*q,math.sin(a)*q,r*cr*.095,0,7); x.set_source_rgba(*(col(core,.5) if i%3==0 else col(core,1.75)),.95); x.fill()
        for i in range(n*2):
            a=R(rot)+i*math.pi/n+.2; q=r*cr*(1.42 if i%2 else 1.22); x.move_to(math.cos(a)*r*cr*.8,math.sin(a)*r*cr*.8); x.line_to(math.cos(a)*q,math.sin(a)*q); x.set_line_width(.9); x.set_source_rgba(*col(core,1.3),.9); x.stroke(); x.arc(math.cos(a)*q,math.sin(a)*q,r*.021+.5,0,7); x.set_source_rgb(*col(core,1.6)); x.fill()
        x.restore()
    def thorn(s,x0,y0,a,l,cc='#e8d9a0'):
        x=s.x; x.save(); x.translate(x0,y0); x.rotate(R(a)); s.poly([(-5,0),(0,-l),(5,0)]); s.fill(cc,'#3a2a12',2); x.restore()
    def glow(s,cx,cy,r,h,a=.6):
        g=c.RadialGradient(cx,cy,0,cx,cy,r); g.add_color_stop_rgba(0,*col(h),a); g.add_color_stop_rgba(1,*col(h),0); s.x.set_source(g); s.x.arc(cx,cy,r,0,7); s.x.fill()
    def spark(s,cx,cy,r,h='#fff0d0'):
        x=s.x; r*=.62; x.move_to(cx,cy-r)
        for a,b in (((cx,cy),(cx+r,cy)),((cx,cy),(cx,cy+r)),((cx,cy),(cx-r,cy)),((cx,cy),(cx,cy-r))): x.curve_to(*a,*a,*b)
        x.set_source_rgba(*col(h),.97); x.fill()
    def drop(s,cx,cy,r,c1,c2):
        x=s.x; x.move_to(cx,cy-r*2); x.curve_to(cx+r*.4,cy-r,cx+r,cy-r*.4,cx+r,cy+r*.1); x.arc(cx,cy+r*.1,r,0,math.pi); x.curve_to(cx-r,cy-r*.4,cx-r*.4,cy-r,cx,cy-r*2); x.close_path()
        s.fill(s.rad(cx,cy,r*1.8,(0,col(c1,1.6)),(.5,c1),(1,c2),fx=cx-r*.3,fy=cy-r*.3),None); x.arc(cx-r*.35,cy-r*.15,r*.22,0,7); x.set_source_rgba(1,1,1,.9); x.fill()
    # roche a facettes
    def rock(s,c1='#8a7a6a',seed=1,k=1.0):
        random.seed(seed); x=s.x; o=[(30,196),(20,160),(38,122),(58,92),(88,78),(118,56),(154,62),(186,84),(208,116),(230,146),(238,184),(212,214),(168,226),(120,230),(66,220)]
        o=[(128+(a-128)*k+random.uniform(-5,5),150+(b-150)*k+random.uniform(-5,5)) for a,b in o]
        s.poly(o); s.fill(c1); x.save(); s.poly(o); x.clip()
        from scipy.spatial import Delaunay
        pts=o+[(random.uniform(40,220),random.uniform(74,218)) for _ in range(46)]; T=Delaunay(np.array(pts)).simplices
        for t in T:
            q=[pts[i] for i in t]; cx=sum(a for a,_ in q)/3; cy=sum(b for _,b in q)/3
            l=1.38-(cy-60)/170*.95-(cx-90)/170*.30+random.uniform(-.17,.17); s.poly(q); x.set_source_rgb(*col(c1,max(.22,min(1.62,l)))); x.fill_preserve(); x.set_line_width(.6); x.stroke()
        for _ in range(260): x.arc(random.uniform(24,236),random.uniform(58,228),random.uniform(.4,1.2),0,7); x.set_source_rgba(*((1,1,1,.20) if random.random()<.5 else (0,0,0,.25))); x.fill()
        for _ in range(5):
            X,Y=random.uniform(60,200),random.uniform(90,190); x.move_to(X,Y)
            for _ in range(4): X+=random.uniform(-13,13); Y+=random.uniform(3,13); x.line_to(X,Y)
            x.set_line_width(1); x.set_source_rgba(0,0,0,.45); x.stroke()
        x.restore(); s.poly(o); x.set_line_width(1.4); x.set_source_rgba(*col(c1,.2),1); x.stroke(); x.set_line_width(1.2); x.set_source_rgba(1,1,1,.55); x.move_to(*o[2]); [x.line_to(*q) for q in o[3:8]]; x.stroke()
    def nugget(s,cx,cy,r,c1,seed=0):
        random.seed(seed*7+3); x=s.x; n=11; O=[(cx+math.cos(i*2*math.pi/n+.3)*r*random.uniform(.84,1.12),cy+math.sin(i*2*math.pi/n+.3)*r*random.uniform(.76,1.0)) for i in range(n)]
        I=[(cx-r*.10+math.cos(i*2*math.pi/n+.6)*r*.55*random.uniform(.8,1.15),cy-r*.12+math.sin(i*2*math.pi/n+.6)*r*.48*random.uniform(.8,1.15)) for i in range(n)]
        s.glow(cx,cy+r*.25,r*1.45,'#000000',.55); s.poly(O); s.fill(c1)
        def sh(q,b=0):
            mx=sum(a for a,_ in q)/len(q)-cx; my=sum(a for _,a in q)/len(q)-cy; l=1.08-(mx*.45+my*.95)/r*.72+b; s.poly(q); x.set_source_rgb(*col(c1,max(.30,min(1.85,l)))); x.fill_preserve(); x.set_line_width(.5); x.stroke()
        for i in range(n): j=(i+1)%n; sh([O[i],O[j],I[i]],random.uniform(-.1,.1)); sh([O[j],I[j],I[i]],random.uniform(-.1,.1))
        s.poly(I); s.fill(s.lin((cx-r*.5,cy-r*.6),(cx+r*.4,cy+r*.4),(0,col(c1,1.8)),(.5,col(c1,1.3)),(1,col(c1,.9))))
        s.poly(O); x.set_line_width(1.3); x.set_source_rgba(*col(c1,.2),1); x.stroke(); x.set_line_width(1.1); x.set_source_rgba(1,1,1,.8); x.move_to(*I[n//2]); [x.line_to(*I[k%n]) for k in range(n//2+1,n)]; x.stroke()
        s.spark(cx-r*.34,cy-r*.38,r*.40)
    def crystal(s,bx,by,a,L,W,c1):
        x=s.x; x.save(); x.translate(bx,by); x.rotate(R(a)); w=W/2; T=[(-w,0),(-w,-L*.74),(-w*.1,-L),(w,-L*.68),(w,0)]
        F=[([(-w,0),(-w,-L*.74),(-w*.55,-L*.66),(-w*.5,0)],1.15,.75),([(-w*.5,0),(-w*.55,-L*.66),(w*.25,-L*.60),(w*.25,0)],1.65,.95),([(w*.25,0),(w*.25,-L*.60),(w,-L*.68),(w,0)],.85,.38),
           ([(-w,-L*.74),(-w*.1,-L),(-w*.55,-L*.66)],1.45,1.2),([(-w*.55,-L*.66),(-w*.1,-L),(w*.25,-L*.60)],1.9,1.5),([(w*.25,-L*.60),(-w*.1,-L),(w,-L*.68)],1.05,.7)]
        for q,u,v in F: s.poly(q); s.fill(s.lin((0,-L),(0,0),(0,col(c1,u)),(1,col(c1,v)))); s.poly(q); x.set_line_width(.7); x.set_source_rgba(1,1,1,.55); x.stroke()
        random.seed(int(L*W)); 
        for _ in range(5): y=-L*random.uniform(.1,.55); x.move_to(-w*.4,y); x.line_to(w*.15,y-random.uniform(4,12)); x.set_line_width(.7); x.set_source_rgba(1,1,1,.5); x.stroke()
        g=c.LinearGradient(0,0,0,-L*.35); g.add_color_stop_rgba(0,*col(c1,.2),.65); g.add_color_stop_rgba(1,*col(c1,.2),0); s.poly(T); x.set_source(g); x.fill()
        s.poly(T); x.set_line_width(1.3); x.set_source_rgba(*col(c1,.2),1); x.stroke(); x.set_line_width(1.5); x.set_source_rgba(1,1,1,.95); x.move_to(-w*.78,-L*.12); x.line_to(-w*.80,-L*.68); x.stroke(); x.restore()
    def fine(s,pts,w=1,h='#ffffff',a=.6): x=s.x; x.set_line_width(w); x.set_source_rgba(*col(h),a); x.move_to(*pts[0]); [x.line_to(*q) for q in pts[1:]]; x.stroke()
    def out(s,outline=3,path=None,size=128,halo=True):
        N=S*2; a=np.ndarray((N,N,4),np.uint8,bytes(s.s.get_data())).astype(np.float32); al=a[...,3]/255; rgb=a[...,:3]
        G=lambda m,k: cv2.GaussianBlur(m,(0,0),k)
        solid=(al>.6).astype(np.float32); dist=np.minimum(cv2.distanceTransform((solid*255).astype(np.uint8),cv2.DIST_L2,5),46)/46
        lum=G(rgb.mean(2)/255,2.2); h=G(np.sqrt(dist),5)*1.25+lum*.35
        gy,gx=np.gradient(h); L=np.clip(-(gx*.75+gy*1.0)*26,-1,1)*solid
        rgb=rgb*(1+.34*L[...,None]); rgb=rgb+(255*al[...,None]-rgb)*np.clip(L-.2,0,1)[...,None]*.30
        # chaleur en haut, ombre froide en bas
        y=np.linspace(0,1,N,dtype=np.float32)[:,None,None]; rgb=rgb*(1.10-.24*y); rgb[...,0:1]+=al[...,None]*10*y
        # etalonnage : fantasy mature. Matiere peinte, clair-obscur, tons profonds, contre-jour froid.
        rng=np.random.default_rng(11); tex=np.zeros((N,N),np.float32)
        for k,w in ((8,.34),(20,.30),(56,.22),(150,.14)): tex+=cv2.resize(rng.standard_normal((k,k)).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC)*w
        strokes=G(rng.standard_normal((N,N)).astype(np.float32),1.0); strokes=cv2.filter2D(strokes,-1,np.eye(13,dtype=np.float32)[::-1]/13)*5
        A1=np.maximum(al,.004)[...,None]; v=np.clip(rgb/A1/255,0,1); l=v.mean(2,keepdims=True)
        v=l+(v-l)*1.16; key=np.clip(1.16-.58*y-.20*np.linspace(0,1,N,dtype=np.float32)[None,:,None],0,2)
        edge=1-np.exp(-dist*7)[...,None]*.42
        v=np.clip(v,0,1)**1.42*key*edge*(1+.17*tex[...,None]+.10*strokes[...,None])*1.10
        lo=np.clip(1-l*2.0,0,1); v=v*(1-.22*lo)+np.array([.085,.040,.050],np.float32)*lo*.42            # ombres violacees (BVR)
        hi=np.clip((l-.52)*2.1,0,1); v=v*(1+hi*np.array([-.13,.015,.11],np.float32))                      # lumieres chaudes
        rimc=np.clip(np.roll(np.roll(solid,-7,0),-6,1)*-1+solid,0,1); rimc=G(rimc,2.2)[...,None]*solid[...,None]; v=v+rimc*np.array([.52,.36,.20],np.float32)*.55
        rgb=np.clip(v,0,1)*255*al[...,None]
        hot=np.clip(rgb/A1-190,0,65)/65*al[...,None]*255; bloom=np.dstack([G(hot[...,i],8) for i in range(3)]); rgb=np.clip(rgb+bloom*.40*al[...,None],0,255*al[...,None])
        k=outline; d=cv2.dilate(solid,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(k*2+1,)*2)); d=np.clip(G(d,1.3),0,1)
        sh=np.clip(G(d,9)*.85,0,.62) if halo else d*0                       # ombre douce qui detache le dessin
        back=np.clip(np.maximum(d*.96,sh),0,1); A=al+back*(1-al); ink=np.array([22,12,16],np.float32)
        pm=np.clip(rgb,0,255)+ink*(back*(1-al))[...,None]; q=cv2.resize(np.dstack([pm,A*255]),(size,size),interpolation=cv2.INTER_AREA); A=q[...,3:]
        o=np.dstack([np.clip(q[...,:3]*255/np.maximum(A,1),0,255)[...,::-1],A]).round().astype(np.uint8); im=Image.fromarray(o,'RGBA')
        if path: im.save(path)
        return im
G1,G2='#7fbf45','#2f6426'
D={}
def node(f): D[f.__name__]=f; return f
def base(p,n=2,c1=G1,c2=G2,y=232,L=86,W=48):
    for a in ([-58,58],[-70,-34,34,70])[n>2]: p.leaf(128,y,a,L,W,c1,c2)
@node
def peacebloom(p,c1='#ffffff',c2='#e9dcae',g=(G1,G2)):
    base(p,2,*g); p.stem([(128,236),(124,200),(130,170),(126,120)],9,*g); p.stem([(128,220),(150,200),(180,190),(192,168)],7,*g)
    p.flower(190,158,46,8,30,c1,c2,'#ffc832'); p.flower(116,92,74,9,42,c1,c2,'#ffc832')
@node
def wilted_peacebloom(p):
    g=('#a39a52','#4f4a22'); base(p,2,*g,L=70); p.stem([(120,236),(112,180),(120,110),(150,92)],9,*g); p.flower(168,128,70,8,36,'#d9cba0','#8c7748','#a8742a',rot=12,sq=.92); p.leaf(78,214,-100,34,18,'#d9cba0','#8c7748',False)
@node
def silverleaf(p,k=1,c1='#dfe9f2',c2='#6f8aa6'):
    p.stem([(128,238),(126,190),(130,130),(128,80)],8,'#a9bccd','#4a6078')
    for a,y,L in ((-66,206,92),(66,206,92),(-52,166,88),(52,166,88),(-36,128,80),(36,128,80),(0,108,88)): p.leaf(128,y,a,L*k,44*k,c1,c2)
@node
def stunted_silverleaf(p):
    p.stem([(128,238),(122,200),(134,160),(128,130)],8,'#9aa58c','#4c5648')
    for a,y,L in ((-70,214,74),(64,210,70),(-40,176,74),(38,172,66),(0,152,78)): p.leaf(128,y,a,L,40,'#bcc4b4','#5e6c62')
@node
def earthroot(p):
    random.seed(3)
    p.leaf(120,82,-38,66,34,'#8fd04a',G2); p.leaf(136,82,36,70,34,'#8fd04a',G2); p.leaf(128,80,0,78,32,'#b4e66a',G2)
    x=p.x; W1,W2='#c98d50','#5a3518'
    for pts,w in (([(100,150),(70,176),(44,170),(30,216)],15),([(154,150),(190,170),(210,186),(230,206)],15),([(128,180),(122,212),(142,226),(130,248)],14),([(92,130),(70,136),(56,128),(44,136)],7),([(164,126),(186,130),(196,120),(212,126)],7),([(110,190),(94,214),(98,226),(84,242)],7),([(150,186),(166,206),(164,222),(180,238)],7)): p.stem(pts,w,W1,W2)
    def body(): x.move_to(128,72); x.curve_to(172,74,194,112,178,146); x.curve_to(168,176,152,200,128,202); x.curve_to(104,200,88,176,78,146); x.curve_to(62,112,84,74,128,72); x.close_path()
    body(); p.fill(p.rad(128,140,86,(0,'#ecc088'),(.5,'#bd8147'),(1,'#5e3517'),fx=104,fy=104),'#2e180a',4); x.save(); body(); x.clip()
    for i in range(22):
        y=80+i*6+random.uniform(-2,2); a=random.uniform(10,44); X=128+random.uniform(-26,26); x.move_to(X-a,y+random.uniform(-3,3)); x.curve_to(X-a*.3,y+7,X+a*.3,y+6,X+a,y+random.uniform(-3,3)); x.set_line_width(random.uniform(.6,1.5)); x.set_source_rgba(*(col('#4a280f') if i%3 else col('#ffe0b0')),.6); x.stroke()
    x.restore()
@node
def mageroyal(p):
    base(p,4); p.stem([(128,236),(120,190),(132,150),(128,120)],9); p.flower(128,104,86,6,56,'#d06ae6','#5c1f8f','#ffe27a',layers=2,vein=True)
@node
def briarthorn(p):
    v=('#8d6a3c','#3f2a14'); p.stem([(48,226),(60,120),(180,210),(196,60)],14,*v); p.stem([(204,230),(190,150),(90,150),(84,46)],13,*v)
    for x,y,a in ((62,176,-80),(94,166,20),(150,168,160),(186,120,80),(192,86,-90),(196,190,80),(140,146,-10),(96,110,-100),(84,72,80)): p.thorn(x,y,a,24)
    for x,y,a in ((84,50,-20),(196,64,24),(118,176,40),(204,140,70)): p.leaf(x,y,a,54,34,'#93b53e','#3f5a1c')
    p.flower(128,128,34,5,28,'#fff0f3','#e58aa8','#ffd84a')
@node
def stranglekelp(p):
    random.seed(8); x=p.x
    for x0,sg,top,c1 in ((84,-1,74,'#2f9f74'),(172,1,66,'#2c9670'),(110,1,48,'#3fbf88'),(146,-1,40,'#46cc92'),(128,1,22,'#63e0a4')):
        L=[];N=26
        for i in range(N+1):
            t=i/N; y=240-(240-top)*t; X=x0+math.sin(t*5.2+x0)*14*sg*t+(x0-128)*.25*t; w=(13*math.sin(math.pi*min(1,t*.86+.14))+1.2)*(1+.22*math.sin(t*34+x0)); L.append((X,y,w))
        def sh(): x.move_to(L[0][0]-L[0][2],L[0][1]); [x.line_to(a-w,b) for a,b,w in L[1:]]; [x.line_to(a+w,b) for a,b,w in L[::-1]]; x.close_path()
        sh(); p.fill(p.lin((0,top),(0,240),(0,col(c1,1.5)),(.45,c1),(1,'#0f4438')),'#07251f',3); x.save(); sh(); x.clip()
        for i in range(1,N): a,b,w=L[i]; p.fine([(a,b+3),(a-w,b-4)],.7,'#c8ffe2',.45); p.fine([(a,b+3),(a+w,b-4)],.7,'#06382c',.5)
        x.restore(); p.fine([(a,b) for a,b,_ in L],1.6,'#d8ffe8',.75)
    for X,Y,r in ((100,120,6),(160,96,6),(128,150,5),(90,172,5),(170,160,6),(140,64,5)): x.arc(X,Y,r,0,7); p.fill(p.rad(X,Y,r,(0,'#f2ffe0'),(1,'#8fae2a'),fx=X-2,fy=Y-2),'#33420c',3)
@node
def bruiseweed(p):
    base(p,2,'#5f9a5a','#234a2e'); p.stem([(128,238),(110,160),(120,90),(170,62)],9,'#6f9f68','#294b2e'); p.stem([(122,190),(90,150),(84,120),(66,108)],7,'#6f9f68','#294b2e')
    for x,y,k in ((170,72,1.05),(134,96,.95),(112,146,.8),(64,116,.85)):
        for a in (150,180,210): p.leaf(x,y,a,62*k,30*k,'#7d7bf0','#2f2a86',True)
@node
def wild_steelbloom(p):
    base(p,4,'#7c9aa8','#2f4654'); p.stem([(128,236),(130,190),(124,160),(128,120)],9,'#7c9aa8','#2f4654'); p.flower(128,104,88,7,40,'#c3d2f2','#4a5fa8','#ff9a4a',layers=2,vein=True)
@node
def grave_moss(p):
    x=p.x; x.move_to(66,236); x.line_to(66,110); x.curve_to(66,30,190,30,190,110); x.line_to(190,236); x.close_path(); p.fill(p.lin((60,40),(200,230),(0,'#c2c6cc'),(.5,'#8a9099'),(1,'#4b5059')),'#20242a',4)
    x.set_line_width(9); x.set_source_rgba(*col('#3c4048'),1); x.move_to(128,78); x.line_to(128,150); x.move_to(104,100); x.line_to(152,100); x.stroke()
    random.seed(4)
    for i in range(46):
        t=random.random(); X=52+152*t; Y=232-random.random()*(70 if .3<t<.7 else 110); r=random.uniform(9,18); x.arc(X,Y,r,0,7); k=random.uniform(.7,1.25); p.fill(p.rad(X,Y,r,(0,col('#9fc24a',k*1.1)),(1,col('#4f7326',k)),fx=X-r*.3,fy=Y-r*.4))
@node
def kingsblood(p):
    base(p,4); p.stem([(128,236),(134,190),(120,160),(128,130)],9)
    for a in (-62,62,-34,34,0): p.leaf(128,150,a,112 if abs(a)<50 else 92,52,'#ff4a3a','#7d0c14')
    p.leaf(128,152,0,58,30,'#ffb04a','#c83a18',False)
    for x,y in ((108,92),(150,88),(128,70)): p.x.arc(x,y,6,0,7); p.fill('#ffe27a','#7d0c14',2)
@node
def liferoot(p):
    for pts,w in (([(128,150),(100,190),(70,190),(42,232)],14),([(128,150),(156,190),(190,190),(216,230)],14),([(128,150),(120,190),(136,210),(128,244)],14)): p.stem(pts,w,'#d8b27a','#6b4522')
    for a in (-78,78,-44,44,0): p.leaf(128,162,a,104,46,'#6fe06a','#1c7a3a')
    p.flower(128,150,34,6,26,'#f3ffe0','#a7e07a','#ffe27a')
@node
def fadeleaf(p):
    for a in (-72,72,-40,40): p.leaf(128,226,a,120,60,'#58cfc0','#1a5f72')
    p.leaf(128,232,0,196,86,'#9af0df','#1f7f86')
    p.glow(128,90,60,'#e9fffb',.4)
@node
def goldthorn(p):
    v=('#c9992e','#5e3f0e'); p.stem([(128,240),(110,180),(150,130),(128,40)],15,*v); p.stem([(126,190),(90,170),(70,140),(60,86)],11,*v); p.stem([(134,140),(170,140),(192,120),(200,72)],11,*v)
    for x,y,a in ((120,206,-90),(124,176,70),(136,128,-80),(136,90,80),(130,62,-80),(84,160,-150),(64,118,-90),(66,104,80),(178,134,170),(198,96,90),(196,100,-80)): p.thorn(x,y,a,30,'#fff0b0')
    for x,y,a in ((128,44,0),(60,90,-14),(200,76,14),(104,184,-60),(152,146,30)): p.leaf(x,y,a,54,32,'#ffd84a','#a8691a')
@node
def khadgars_whisker(p):
    base(p,4,'#8fae3c','#435a1c')
    for i,a in enumerate((-64,-46,-28,-10,10,28,46,64)):
        X,Y=128+math.sin(R(a))*150,214-math.cos(R(a))*150; p.stem([(128,226),(128+math.sin(R(a*.4))*60,170),(X-math.sin(R(a))*20,Y+40),(X,Y)],7,'#ffb347','#8f3f12'); p.x.arc(X,Y,11,0,7); p.fill(p.rad(X,Y,11,(0,'#fff3b8'),(1,'#ff9320'),fx=X-3,fy=Y-3),'#6e2c0a',3)
@node
def wintersbite(p):
    base(p,4,'#a8d8ee','#2f6a92'); p.stem([(128,238),(122,200),(132,160),(128,120)],9,'#bfe6f6','#3a7298'); p.flower(128,106,86,6,38,'#f4fdff','#5fb4e6','#c8f2ff',layers=2); 
    for x,y,r in ((60,56,14),(204,62,12),(196,176,11)): p.spark(x,y,r,'#e9fbff')
@node
def firebloom(p):
    base(p,2,'#8a5a2a','#3c200e'); p.glow(128,120,120,'#ff7a1a',.55); p.stem([(128,238),(130,210),(126,190),(128,170)],10,'#a86a30','#3c200e')
    for a,L in ((-70,92),(70,92),(-38,120),(38,120),(0,146)): p.leaf(128,182,a,L,56,'#ff8a1e','#c21a0a',False,wave=a*.3)
    for a,L in ((-34,72),(34,72),(0,96)): p.leaf(128,182,a,L,36,'#ffe85a','#ff8a1e',False)
def lotus(p,c1,c2,core,glow):
    x=p.x; x.save(); x.translate(128,206); x.scale(1,.34); x.arc(0,0,108,0,7); x.restore(); p.fill(p.rad(128,206,108,(0,'#6fae5a'),(1,'#1f4f34')),'#0f2a1c',4); p.glow(128,130,110,glow,.5)
    for a,L in ((-84,96),(84,96),(-60,112),(60,112),(-34,124),(34,124),(0,132)): p.leaf(128,198,a,L,54,c1,c2,False)
    for a,L in ((-52,78),(52,78),(-26,90),(26,90),(0,96)): p.leaf(128,202,a,L,42,'#%02x%02x%02x'%tuple(int(v*255) for v in col(c1,1.3)),c2,False)
    x.arc(128,178,17,0,7); p.fill(p.rad(128,178,17,(0,col(core,1.6)),(1,core),fx=122,fy=172),c2,3)
@node
def purple_lotus(p): lotus(p,'#b45cf0','#4a1486','#ffd24a','#c060ff')
@node
def black_lotus(p): lotus(p,'#5a4a78','#0e0818','#ff4ad2','#a040ff'); p.spark(60,70,16,'#ff9af0'); p.spark(200,58,13,'#ff9af0'); p.spark(210,150,10,'#ffffff')
@node
def arthas_tears(p):
    base(p,2,'#5f8a90','#1f3f4a'); p.stem([(128,238),(120,150),(100,70),(170,50)],9,'#7fa7ae','#28444c'); p.stem([(120,170),(90,140),(76,110),(64,92)],7,'#7fa7ae','#28444c')
    for X,Y,r in ((172,96,26),(118,106,24),(66,134,22),(150,166,19)): p.drop(X,Y,r,'#59b4ff','#123a9a')
@node
def sungrass(p):
    p.glow(128,90,110,'#ffd84a',.4); random.seed(2)
    for a,L in ((-58,120),(58,120),(-44,150),(44,150),(-30,170),(30,170),(-15,190),(15,190),(0,204)): p.leaf(128+a*.3,240,a*.8,L,24,'#ffe65a','#a88a1a',False,wave=a*.25)
    for a,L in ((-34,150),(0,176),(34,150)):
        X,Y=128+math.sin(R(a*.8))*L,240-math.cos(R(a*.8))*L
        for i in range(5): p.x.arc(X-math.sin(R(a*.8))*i*11+(5 if i%2 else -5),Y+math.cos(R(a*.8))*i*11,7,0,7); p.fill('#fff2a8','#8f6a12',2)
@node
def blindweed(p):
    base(p,4,'#a9b87a','#4b5a34'); p.stem([(128,238),(140,190),(110,150),(128,110)],10,'#b6c48a','#4b5a34'); p.flower(128,104,84,7,48,'#efe9d6','#94845e','#c9453a',layers=1,vein=True); p.x.arc(128,104,9,0,7); p.fill('#1a0a0a')
    p.x.arc(124,100,3.4,0,7); p.fill('#ffffff')
@node
def ghost_mushroom(p):
    p.glow(128,120,126,'#58f0ff',.5); x=p.x
    for X,Y,k in ((186,150,.62),(74,160,.56),(126,96,1.0)):
        x.move_to(X-15*k,Y); x.curve_to(X-10*k,Y+60*k,X-24*k,240-10,X-24*k,238); x.line_to(X+24*k,238); x.curve_to(X+24*k,230,X+10*k,Y+60*k,X+15*k,Y); x.close_path(); p.fill(p.lin((X-20*k,0),(X+20*k,0),(0,'#f2ffff'),(1,'#7fb8d0')),'#1a4358',4)
        x.move_to(X-74*k,Y+8*k); x.curve_to(X-70*k,Y-88*k,X+70*k,Y-88*k,X+74*k,Y+8*k); x.curve_to(X+40*k,Y+26*k,X-40*k,Y+26*k,X-74*k,Y+8*k); x.close_path(); p.fill(p.rad(X,Y-18*k,82*k,(0,'#e2ffff'),(.45,'#5fe0f5'),(1,'#1a6fa8'),fx=X-22*k,fy=Y-46*k),'#0c3350',4)
        for i in range(-9,10): p.fine([(X+i*7.6*k,Y+(13-abs(i)*.9)*k),(X+i*2.4*k,Y+(24-abs(i)*.4)*k)],.8,'#0c3350',.6); p.fine([(X+i*1.3*k,Y+30*k),(X+i*2.2*k,232)],.6,'#1a4358',.35)
        for dx,dy,r in ((-30,-24,10),(8,-42,12),(36,-14,9),(-6,-10,7),(-52,-6,5),(22,-30,4),(54,-4,5),(-18,-46,5)): x.arc(X+dx*k,Y+dy*k,r*k,0,7); x.set_source_rgba(1,1,1,.85); x.fill()
@node
def gromsblood(p):
    p.stem([(128,240),(134,190),(120,150),(128,110)],11,'#7a2a26','#2c0a0c')
    for a,y,L in ((-74,218,96),(74,218,96),(-54,176,100),(54,176,100),(-30,136,96),(30,136,96),(0,120,100)): p.leaf(128,y,a,L,40,'#c22a2e','#3a060c',wave=a*.12)
    for x,y in ((94,150),(162,150),(128,100)): p.drop(x,y,9,'#a6ff4a','#2f7a12')
@node
def golden_sansam(p):
    base(p,4,'#9cc24a','#3d5f1c'); p.stem([(128,238),(120,190),(136,150),(128,110)],9)
    for r,n,off in ((80,12,0),(52,8,15)):
        for i in range(n): X,Y=128+math.cos(R(i*360/n+off))*r,108+math.sin(R(i*360/n+off))*r*.92; p.stem([(128,108),(X,Y)],3,'#caa23a','#5e3f0e'); p.x.arc(X,Y,15,0,7); p.fill(p.rad(X,Y,15,(0,'#fff6bd'),(.6,'#ffc22e'),(1,'#b06a10'),fx=X-5,fy=Y-5),'#5e3508',3)
    p.x.arc(128,108,24,0,7); p.fill(p.rad(128,108,24,(0,'#fffbe0'),(.6,'#ffd84a'),(1,'#c07a10'),fx=120,fy=100),'#5e3508',3)
@node
def dreamfoil(p):
    base(p,2,'#7ab08a','#2a4f48')
    for a,L in ((-60,150),(60,150),(-36,176),(36,176),(-13,196),(13,196)): p.leaf(128,238,a*.85,L,46,'#f0a2dc','#6a3a9c',wave=a*.35)
    p.flower(128,150,38,5,30,'#fff2ff','#d98af0','#8af0ff'); p.spark(70,60,13,'#ffe2ff'); p.spark(190,74,11,'#ffe2ff')
@node
def mountain_silversage(p):
    for X,a in ((88,-16),(168,16),(128,0)):
        p.stem([(128,240),(X,60 if X==128 else 86)],8,'#8fa8b8','#3a5060')
        for i in range(6):
            t=i/6; bx,by=128+(X-128)*(1-t*.8),(60 if X==128 else 86)+t*(120)+8
            for s in (-1,1): p.leaf(bx,by,a+s*56,46+t*18,24,'#e6f2f6','#6a95a8',False)
        p.leaf(X,(66 if X==128 else 92),a,44,24,'#ffffff','#7fb0c4',False)
@node
def plaguebloom(p):
    p.glow(128,110,116,'#b8ff3a',.3); base(p,4,'#8a8a3a','#3a3a16'); p.stem([(128,238),(112,190),(142,150),(128,110)],11,'#9a9a4a','#3c3c18'); p.flower(128,106,86,6,58,'#b4a83a','#4c3a14','#b8ff3a',layers=2,vein=True)
    for x,y,r in ((84,84,8),(170,92,9),(128,56,7),(100,146,7),(160,142,7)): p.x.arc(x,y,r,0,7); p.fill(p.rad(x,y,r,(0,'#f4ffb0'),(1,'#7fc21a'),fx=x-2,fy=y-2),'#33400e',2)
@node
def icecap(p):
    p.glow(128,120,120,'#8ae0ff',.45)
    for a,L,W in ((-62,104,30),(62,104,30),(-36,140,36),(36,140,36),(0,182,44)): p.crystal(128+a*.5,232,a,L,W,'#62bff2')
    p.flower(128,176,44,6,26,'#ffffff','#9fdcf8','#e2fbff'); p.spark(76,58,14); p.spark(196,76,12)
@node
def demonsage(p):
    p.glow(128,120,120,'#7aff3a',.35); p.stem([(128,240),(120,190),(134,140),(128,90)],10,'#5a3a6a','#1e0e2a')
    for a,y,L in ((-72,214,92),(72,214,92),(-54,172,92),(54,172,92),(-34,132,86),(34,132,86),(0,112,96)): p.leaf(128,y,a,L,42,'#8a4ab8','#260a3c',wave=a*.16)
    for x,y in ((96,190),(160,190),(100,146),(156,146),(128,86)): p.x.arc(x,y,8,0,7); p.fill(p.rad(x,y,8,(0,'#f0ffc0'),(1,'#5fe01a'),fx=x-2,fy=y-2),'#14300a',2)
@node
def marefoil(p):
    p.stem([(128,240),(140,200),(120,170),(128,140)],10); p.stem([(130,216),(90,206),(74,196),(60,186)],7)
    def tre(cx,cy,k):
        for a in (-90,0,90): 
            x=p.x; x.save(); x.translate(cx,cy); x.rotate(R(a)); x.scale(k,k); x.move_to(0,0); x.curve_to(-60,-20,-58,-84,-22,-86); x.curve_to(-8,-86,0,-76,0,-68); x.curve_to(0,-76,8,-86,22,-86); x.curve_to(58,-84,60,-20,0,0); x.close_path(); p.fill(p.lin((0,-86),(0,0),(0,'#9af070'),(.6,'#3fae4a'),(1,'#1a5f30')),'#0d3318',4); x.set_line_width(2.2); x.set_source_rgba(1,1,1,.7); x.move_to(-26,-42); x.curve_to(-16,-56,16,-56,26,-42); x.stroke(); x.restore()
    tre(56,184,.42); tre(130,132,1.0)
# minerais
def ore(p,rc,f,seed=1): p.rock(rc,seed); f()
def nug(p,cc,big=1):
    for i,(x,y,r) in enumerate(((94,124,30),(162,104,25),(186,166,24),(128,186,28),(66,176,18))[:5 if big else 3]): p.nugget(x,y,r,cc,i)
@node
def copper(p): ore(p,'#8a6f60',lambda: nug(p,'#f0803a')); p.spark(104,104,13,'#fff0dc')
@node
def poor_copper(p): ore(p,'#857a70',lambda:[p.nugget(104,140,21,'#c27a50',1),p.nugget(168,122,16,'#c27a50',2),p.nugget(150,184,14,'#c27a50',3)],5)
@node
def tin(p): ore(p,'#6e7078',lambda: nug(p,'#d8d2bd'),2); p.spark(104,104,13)
@node
def silver(p): ore(p,'#5a5f70',lambda:[nug(p,'#dfeaf8')],3); p.spark(100,102,18); p.spark(172,92,13)
@node
def iron(p): ore(p,'#6b5a52',lambda: nug(p,'#a85a3c'),4); [p.nugget(x,y,11,'#8f98a4',i) for i,(x,y) in enumerate(((126,146),(200,130),(94,164)))]
@node
def gold(p): ore(p,'#7a6248',lambda: nug(p,'#ffc524'),1); p.spark(100,102,18,'#fffbe0'); p.spark(172,92,13,'#fffbe0')
@node
def mithril(p): p.rock('#566470',2,.95); [p.crystal(*a,'#5fb8d8') for a in ((74,170,-38,92,32),(186,168,36,96,32),(100,176,-14,124,36),(154,178,14,112,34),(128,196,0,92,34))]; p.spark(92,72,15)
@node
def truesilver(p): p.rock('#5c5870',3,.95); p.glow(128,110,110,'#c8d2ff',.35); [p.crystal(*a,'#c4ccff') for a in ((78,172,-34,100,30),(182,170,34,100,30),(106,178,-11,138,36),(152,178,13,120,32),(130,198,2,88,34))]; p.spark(96,60,17); p.spark(186,84,13)
def thor(p,big):
    p.rock('#4c5a4e',4,1 if big else .92); p.glow(128,110,110,'#3affa8',.3)
    for a in (((62,172,-46,96,32),(198,170,46,96,32)) if big else ())+((90,176,-24,112,34),(168,176,22,112,34),(128,186,0,150 if big else 128,42)): p.crystal(*a,'#2fc48a')
    p.nugget(96,196,20,'#5fe8b0',2); p.nugget(164,198,18,'#5fe8b0',3); p.spark(118,64,16)
    if big: p.spark(200,84,16); p.spark(58,92,14)
@node
def thorium(p): thor(p,False)
@node
def rich_thorium(p): thor(p,True)
@node
def dark_iron(p):
    p.rock('#3a3038',1); x=p.x
    for w,cc in ((15,'#7a1208'),(9,'#ff5a14'),(4,'#ffe27a')):
        x.set_line_width(w); x.set_source_rgb(*col(cc))
        for q in (((52,170),(84,146),(98,166),(134,132),(150,96)),((134,132),(168,150),(204,138)),((98,166),(112,204)),((168,150),(172,196))): x.move_to(*q[0]); [x.line_to(*k) for k in q[1:]]; x.stroke()
    p.nugget(92,108,20,'#5a5262',1); p.nugget(196,182,20,'#5a5262',2)
def ooze(p):
    x=p.x; x.move_to(24,120); x.curve_to(44,40,212,40,232,122); 
    for a,b in ((206,190),(178,140),(150,214),(118,146),(88,200),(60,150),(30,186)): x.curve_to(a+16,b-40,a+12,b,a,b); x.curve_to(a-12,b,a-10,b-36,a-15,b-46)
    x.close_path(); g=c.LinearGradient(0,50,0,214); g.add_color_stop_rgba(0,*col('#d8ff6a'),.86); g.add_color_stop_rgba(1,*col('#4fae1e'),.86); x.set_source(g); x.fill_preserve(); x.set_line_width(4); x.set_source_rgba(*col('#1f4a0c'),.9); x.stroke()
    for X,Y,r in ((90,96,10),(120,82,6),(166,100,8),(190,124,6)): x.arc(X,Y,r,0,7); x.set_source_rgba(1,1,1,.7); x.fill()
for k in ('silver','gold','mithril','truesilver','thorium','rich_thorium'):
    D['ooze_'+k]=(lambda k: lambda p:(D[k](p),ooze(p)))(k)
# autres
def wood(p,X,Y,w,h,seed,k=60,al=.35):
    random.seed(seed)
    for i in range(k): y=Y+random.random()*h; a=X+random.random()*w*.8; p.fine([(a,y),(a+random.uniform(12,50),y+random.uniform(-1.4,1.4))],random.uniform(.5,1.2),'#1a0a02' if i%3 else '#ffe0b4',al)
def band(p,q,m1):
    p.poly(q); xs=[a for a,_ in q]; ys=[b for _,b in q]; wide=max(xs)-min(xs)>max(ys)-min(ys)
    p.fill(p.lin((min(xs),min(ys)),((min(xs),max(ys)) if wide else (max(xs),min(ys))),(0,col(m1,.7)),(.25,col(m1,1.65)),(.6,m1),(1,col(m1,.5))),'#1c0e06',3)
    n=9 if wide else 6
    for i in range(n):
        t=(i+.5)/n; X,Y=(min(xs)+(max(xs)-min(xs))*t,(min(ys)+max(ys))/2) if wide else ((min(xs)+max(xs))/2,min(ys)+(max(ys)-min(ys))*t); p.x.arc(X,Y,2.6,0,7); p.fill(p.rad(X,Y,2.6,(0,col(m1,1.9)),(1,col(m1,.45)),fx=X-1,fy=Y-1))
def box(p,w1,w2,m1,lock=True):
    x=p.x; x.rectangle(36,126,184,98); p.fill(p.lin((0,124),(0,224),(0,w1),(1,w2)),'#1c0e06',4); 
    x.save(); x.rectangle(36,126,184,98); x.clip(); wood(p,30,128,180,94,2)
    for y in (149,173,197): p.fine([(36,y),(220,y)],1.8,'#120602',.8); p.fine([(36,y+1.6),(220,y+1.6)],.8,'#ffe0b4',.4)
    x.restore()
    def lid(): x.move_to(32,126); x.curve_to(32,44,224,44,224,126); x.close_path()
    lid(); p.fill(p.lin((0,60),(0,126),(0,col(w1,1.4)),(.6,w1),(1,col(w2,1.1))),'#1c0e06',4); x.save(); lid(); x.clip(); wood(p,30,64,180,62,5)
    for k in (.36,.64,.86): x.move_to(32,126); x.curve_to(32,126-82*k,224,126-82*k,224,126); x.set_line_width(1.5); x.set_source_rgba(.06,.02,0,.7); x.stroke()
    x.restore()
    for X in (60,172): band(p,[(X,72 if X==60 else 72),(X+24,65 if X==60 else 79),(X+24,224),(X,224)] if X==60 else [(X,65),(X+24,72),(X+24,224),(X,224)],m1)
    band(p,[(28,118),(228,118),(228,136),(28,136)],m1); 
    for X,Y in ((36,212),(220,212)): x.arc(X,Y,10,0,7); p.fill(p.rad(X,Y,10,(0,col(m1,1.7)),(1,col(m1,.5)),fx=X-3,fy=Y-3),'#1c0e06',3)
    if lock:
        for r,l in ((26,.75),(22,1.25),(16,.95)): x.arc(128,142,r,0,7); p.fill(p.rad(128,142,r,(0,col(m1,l*1.5 if l*1.5<1.9 else 1.9)),(1,col(m1,l*.8 if l<1 else 1.0)),fx=120,fy=133),'#1c0e06',3)
        for a in range(12): x.arc(128+19*math.cos(a*.5236),142+19*math.sin(a*.5236),1.4,0,7); p.fill('#fff4c8')
        x.arc(128,138,4.6,0,7); p.fill('#120804'); p.poly([(126,140),(130,140),(132,152),(124,152)]); p.fill('#120804')
@node
def chest(p): p.glow(128,130,126,'#ffd24a',.3); box(p,'#a8662e','#5a2f12','#e8b03a'); p.spark(200,60,18,'#fffbe0'); p.spark(64,52,12,'#fffbe0')
@node
def lockbox(p): box(p,'#5f7088','#2a3446','#b8c4d4')
@node
def crate(p):
    x=p.x; x.rectangle(40,52,176,176); p.fill(p.lin((40,52),(216,228),(0,'#c08a4a'),(1,'#6a3e1a')),'#24120a',4); wood(p,44,56,150,168,4,130); [p.fine([(40,y),(216,y)],2,'#120602',.8) for y in (98,140,182)]
    for q in ([(44,74),(66,54),(212,204),(192,226)],): p.poly(q); p.fill(p.lin((44,74),(212,204),(0,'#e8b474'),(1,'#96602c')),'#24120a',3)
    for r in ((40,52,176,24),(40,204,176,24),(40,52,24,176),(192,52,24,176)): x.rectangle(*r); p.fill(p.lin((r[0],r[1]),(r[0]+r[2],r[1]+r[3]),(0,'#e8b878'),(1,'#96602c')),'#3a1e0c',4)
    wood(p,44,54,150,20,8,20); wood(p,44,206,150,20,9,20)
    for X,Y in ((52,64),(204,64),(52,216),(204,216)):
        x.arc(X,Y,7,0,7); p.fill(p.rad(X,Y,7,(0,'#f0f4fa'),(1,'#4a5260'),fx=X-2,fy=Y-2),'#14181f',3)
@node
def book(p):
    x=p.x; p.poly([(46,70),(184,44),(212,186),(74,216)]); p.fill(p.lin((46,50),(212,210),(0,'#4a7ae0'),(1,'#1a2f7a')),'#0a1230',6)
    p.poly([(74,216),(212,186),(216,204),(82,234)]); p.fill('#f4ead0','#3a2c14',4); p.poly([(46,70),(74,216),(82,234),(50,96)]); p.fill('#142560','#0a1230',3)
    x.save(); x.translate(130,126); x.rotate(R(-11)); x.rectangle(-54,-60,108,118); x.set_line_width(3); x.set_source_rgb(*col('#ffcf4a')); x.stroke(); x.arc(0,-2,28,0,7); x.stroke(); p.spark(0,-2,26,'#fff0b0'); x.rectangle(-48,-54,96,106); x.set_line_width(1.2); x.set_source_rgba(*col('#ffe9a0'),.9); x.stroke(); [ (x.arc(X,Y,7,0,7),p.fill(p.rad(X,Y,7,(0,'#fff6d0'),(1,'#c08a2a')),'#3a240a',2)) for X in (-54,54) for Y in (-60,58)]; x.restore(); [p.fine([(76+i*.6,219+i*2.6),(213+i*.4,189+i*2.6)],.7,'#8a7040',.7) for i in range(1,6)]
def rings(p):
    x=p.x
    for r,al,w in ((114,.35,2),(98,.5,2.6),(78,.6,3),(56,.7,3),(34,.6,2.4)): x.save(); x.translate(128,196); x.scale(1,.30); x.arc(0,0,r,0,7); x.restore(); x.set_line_width(w); x.set_source_rgba(*col('#a8e8ff'),al); x.stroke()
def fishy(p,X,Y,k,c1,c2,a=0):
    x=p.x; x.save(); x.translate(X,Y); x.rotate(R(a)); x.scale(k,k)
    def fin(q,n,o,tip):
        q(); p.fill(p.lin(o,tip,(0,col(c2,1.1)),(1,col(c1,1.35))),'#0a1a2c',3); x.save(); q(); x.clip()
        for i in range(n): t=i/(n-1)*2-1; p.fine([o,(tip[0]+(t*40 if abs(tip[1]-o[1])>abs(tip[0]-o[0]) else 0),tip[1]+(t*46 if abs(tip[1]-o[1])<=abs(tip[0]-o[0]) else 0))],.8,'#ffffff',.5)
        x.restore()
    fin(lambda:(x.move_to(-58,0),x.curve_to(-82,-20,-100,-46,-116,-46),x.curve_to(-104,-22,-98,-8,-98,0),x.curve_to(-98,10,-104,24,-114,44),x.curve_to(-98,42,-82,20,-58,0),x.close_path()),13,(-56,0),(-114,0))
    fin(lambda:(x.move_to(-26,-32),x.curve_to(-16,-62,20,-72,34,-62),x.curve_to(30,-50,36,-40,42,-28),x.close_path()),11,(6,-24),(10,-72))
    fin(lambda:(x.move_to(-6,30),x.curve_to(-20,44,-24,56,-22,62),x.curve_to(0,60,20,46,24,30),x.close_path()),8,(8,26),(-12,64))
    def body(): x.move_to(-66,0); x.curve_to(-34,-46,40,-56,84,-6); x.curve_to(90,0,88,6,80,10); x.curve_to(40,46,-34,40,-66,0); x.close_path()
    body(); p.fill(p.lin((0,-46),(0,40),(0,col(c2,1.2)),(.35,c1),(.62,col(c1,1.45)),(1,'#fff8e6')),'#0a1a2c',4); x.save(); body(); x.clip()
    for j in range(9):
        for i in range(14):
            u,v=-60+i*8.4+(j%2)*4.2,-38+j*8.4
            if u<40: x.arc(u,v,5,-1.2,1.2); x.set_line_width(.9); x.set_source_rgba(1,1,1,.42); x.stroke(); x.arc(u+.9,v+.6,5,-1.2,1.2); x.set_source_rgba(*col(c2,.6),.4); x.stroke()
    x.restore(); x.arc(28,-2,27,-1.05,1.05); x.set_line_width(1.8); x.set_source_rgba(*col(c2,.7),.85); x.stroke()
    q=lambda:(x.move_to(22,6),x.curve_to(6,8,-8,20,-10,30),x.curve_to(8,32,24,22,30,12),x.close_path()); fin(q,7,(24,8),(-10,26))
    x.arc(60,-10,8,0,7); p.fill(p.rad(60,-10,8,(0,'#ffffff'),(1,'#ffe08a')),'#0a1a2c',3); x.arc(61.5,-10,4.4,0,7); p.fill('#0a1020'); x.arc(59.6,-12,1.6,0,7); p.fill('#ffffff'); x.move_to(86,2); x.curve_to(80,6,76,7,72,6); x.set_line_width(1.5); x.set_source_rgba(*col('#0a1a2c'),.9); x.stroke(); x.restore()
def pond(p,c1,c2):
    rings(p); fishy(p,134,112,1.05,c1,c2,-26)
    for X,Y,r in ((52,120,6),(64,92,4),(206,40,6),(222,62,4),(82,150,4)): p.drop(X,Y,r,'#d4f4ff','#4aa8e0')
@node
def fish(p): pond(p,'#4aa6f0','#174a8f')
@node
def fish_fire(p): pond(p,'#ff7a3a','#a01c12')
@node
def fish_dark(p): pond(p,'#5a5f86','#16162c')
@node
def fish_sage(p): pond(p,'#7cc86a','#1f6a4a')
@node
def fish_deviate(p): pond(p,'#c07af0','#3f9a4a')
@node
def eel(p):
    rings(p); x=p.x; L=[]
    for i in range(61): t=i/60; L.append((38+t*180,150-math.sin(t*6.6)*40-t*26,15*math.sin(math.pi*min(1,t*.72+.12))+2))
    def sh(): x.move_to(L[0][0],L[0][1]-L[0][2]); [x.line_to(a,b-w) for a,b,w in L[1:]]; x.arc(L[-1][0],L[-1][1],L[-1][2],-math.pi/2,math.pi/2); [x.line_to(a,b+w) for a,b,w in L[::-1]]; x.close_path()
    sh(); p.fill(p.lin((0,70),(0,200),(0,'#b8c4a0'),(.5,'#6f7f68'),(1,'#2f3a34')),'#101a16',4); x.save(); sh(); x.clip()
    for i,(a,b,w) in enumerate(L): x.arc(a,b-w*.4,2.2+i%3,0,7); x.set_source_rgba(*col('#f0e2a0' if i%2 else '#22302a'),.6); x.fill()
    x.restore(); a,b,w=L[-1]; x.arc(a+2,b-5,4,0,7); p.fill('#ffe27a','#101a16',2); x.arc(a+3,b-5,1.8,0,7); p.fill('#000000')
@node
def wreck(p):
    x=p.x; p.stem([(150,196),(132,44)],13,'#b07a42','#4a2c12'); x.move_to(130,52); x.curve_to(70,70,62,120,66,146); x.curve_to(92,136,120,140,142,150); x.close_path(); p.fill(p.lin((60,50),(140,150),(0,'#fff6e2'),(1,'#c0ab86')),'#3a2a16',5)
    x.move_to(38,168); x.line_to(214,150); x.curve_to(212,204,170,222,122,222); x.curve_to(80,222,48,206,38,168); x.close_path(); p.fill(p.lin((0,150),(0,222),(0,'#c98a4a'),(1,'#5c3416')),'#24120a',6)
    x.set_line_width(4); x.set_source_rgba(0,0,0,.4); x.move_to(50,186); x.line_to(206,172); x.move_to(66,204); x.line_to(192,192); x.stroke()
    for i in range(5): x.arc(40+i*44,228,24,math.pi,2*math.pi); x.set_line_width(8); x.set_source_rgb(*col('#6fd0ff')); x.stroke()
@node
def oil(p):
    x=p.x; x.save(); x.translate(128,196); x.scale(1,.36); x.arc(0,0,108,0,7); x.restore(); p.fill(p.rad(128,196,108,(0,'#5a4a78'),(.6,'#241a34'),(1,'#0e0a16')),'#050308',5); p.drop(128,130,46,'#5a4a86','#120c20'); p.drop(196,160,16,'#5a4a86','#120c20'); p.drop(62,164,14,'#5a4a86','#120c20')
@node
def thing(p):
    x=p.x; p.glow(128,128,124,'#ffd24a',.4)
    for r in range(8): x.save(); x.translate(128,128); x.rotate(R(r*45)); x.rectangle(-17,-102,34,40); p.fill(p.lin((0,-102),(0,-60),(0,'#ffe9a0'),(1,'#c08a2a')),'#3a240a',5); x.restore()
    x.arc(128,128,74,0,7); p.fill(p.rad(128,128,74,(0,'#fff0b8'),(.6,'#e8b03a'),(1,'#9a6418'),fx=104,fy=100),'#3a240a',5); x.arc(128,128,32,0,7); p.fill('#2a1a10','#3a240a',5)
@node
def scroll(p):
    x=p.x; p.glow(128,128,124,'#7ac4ff',.4); x.save(); x.translate(128,128); x.rotate(R(-10)); x.translate(-128,-128)
    p.poly([(62,58),(194,58),(188,120),(196,200),(60,200),(68,130)]); p.fill(p.lin((60,50),(196,210),(0,'#fff4d2'),(1,'#d2ad6a')),'#3a260e',5)
    x.set_line_width(6); x.set_source_rgba(*col('#7a5a30'),.75)
    for y,w in ((92,88),(112,100),(132,78)): x.move_to(84,y); x.line_to(84+w,y); x.stroke()
    for y in (52,204): x.rectangle(56,y-14,144,28); p.fill(p.lin((0,y-14),(0,y+14),(0,'#fff0c4'),(1,'#a87f42')),'#3a260e',5); [ (x.arc(X,y,13,0,7),p.fill(p.rad(X,y,13,(0,'#ffd98a'),(1,'#a8641e')),'#3a1e08',4)) for X in (50,206)]
    for a in range(10): x.arc(158+22*math.cos(a*.628),168+22*math.sin(a*.628),8,0,7); p.fill('#1f5fc0')
    x.arc(158,168,24,0,7); p.fill(p.rad(158,168,24,(0,'#8fd0ff'),(1,'#1f5fc0'),fx=150,fy=158),'#0d2c66',4); p.spark(158,168,15); x.restore()
@node
def clam(p):
    x=p.x; p.glow(128,140,120,'#ffd0f0',.3)
    x.move_to(24,150); x.curve_to(40,30,216,30,232,150); x.line_to(128,176); x.close_path(); p.fill(p.lin((0,40),(0,170),(0,'#f2a0c0'),(1,'#7a3a6a')),'#2a0e28',6)
    x.set_line_width(5); x.set_source_rgba(1,1,1,.4)
    for X in (62,94,128,162,194): x.move_to(128,170); x.line_to(X,74+abs(X-128)*.35); x.stroke()
    x.move_to(24,158); x.curve_to(60,240,196,240,232,158); x.line_to(128,178); x.close_path(); p.fill(p.lin((0,160),(0,226),(0,'#d880a8'),(1,'#5a2850')),'#2a0e28',6); x.arc(128,164,25,0,7); p.fill(p.rad(128,164,25,(0,'#ffffff'),(.6,'#e8ecff'),(1,'#a0a8d8'),fx=119,fy=154),'#3a3a5a',4)
def hide(p,c1,c2,seed,spots=0):
    x=p.x; random.seed(seed)
    def sh():
        x.move_to(128,26); x.curve_to(146,24,150,40,158,52); x.curve_to(178,46,196,36,216,40); x.curve_to(220,58,204,72,190,86); x.curve_to(182,110,184,134,190,156); x.curve_to(206,170,224,186,222,206); x.curve_to(204,212,186,202,172,196); x.curve_to(158,206,146,212,138,236); x.curve_to(132,244,124,244,118,236)
        x.curve_to(110,212,98,206,84,196); x.curve_to(70,202,52,212,34,206); x.curve_to(32,186,50,170,66,156); x.curve_to(72,134,74,110,66,86); x.curve_to(52,72,36,58,40,40); x.curve_to(60,36,78,46,98,52); x.curve_to(106,40,110,24,128,26); x.close_path()
    sh(); p.fill(p.rad(128,126,124,(0,col(c1,1.35)),(.55,c1),(1,c2),fx=108,fy=92),'#1c0d05',4); x.save(); sh(); x.clip()
    for _ in range(420): X,Y=random.uniform(34,222),random.uniform(26,240); a=math.atan2(Y-120,X-128); l=random.uniform(4,10); p.fine([(X,Y),(X+math.cos(a)*l,Y+math.sin(a)*l)],.7,'#ffe9c4' if random.random()<.45 else '#160802',.34)
    g=c.LinearGradient(100,0,156,0); [g.add_color_stop_rgba(o,*col(c2,.5),v) for o,v in ((0,0),(.5,.5),(1,0))]; x.set_source(g); x.paint()
    for _ in range(spots): X,Y=random.uniform(70,186),random.uniform(56,206); x.arc(X,Y,random.uniform(4,9),0,7); x.set_source_rgba(*col(c2,.6),.6); x.fill()
    x.restore(); x.save(); x.translate(128,130); x.scale(.90,.90); x.translate(-128,-130); sh(); x.restore(); x.set_dash([5,4]); x.set_line_width(1.6); x.set_source_rgba(*col('#fff0cc'),.85); x.stroke(); x.set_dash([])
@node
def leather_light(p): hide(p,'#d9a86a','#8a5a2c',1)
@node
def leather_medium(p): hide(p,'#b87840','#5f3414',2,6)
@node
def leather_heavy(p): hide(p,'#96643f','#3f2210',3,10)
@node
def leather_thick(p): hide(p,'#7d8a5c','#333d22',4,14)
@node
def leather_rugged(p): hide(p,'#7a5a74','#2c1a30',5,18)
@node
def purse(p):
    x=p.x; p.glow(128,140,120,'#ffd24a',.35); random.seed(1)
    def b(): x.move_to(104,92); x.curve_to(40,120,30,206,72,222); x.line_to(184,222); x.curve_to(226,206,216,120,152,92); x.close_path()
    b(); p.fill(p.rad(128,160,96,(0,'#e0a464'),(.55,'#a86a34'),(1,'#4a2610'),fx=100,fy=130),'#1c0d05',4); x.save(); b(); x.clip()
    for i in range(-7,8): x.move_to(128+i*3.4,92); x.curve_to(128+i*8,130,128+i*13,170,128+i*12,226); x.set_line_width(1.1); x.set_source_rgba(*col('#2a1204' if i%2 else '#ffe0ac'),.4); x.stroke()
    x.restore()
    x.move_to(104,88); x.curve_to(78,56,88,34,104,42); x.curve_to(114,30,124,46,130,36); x.curve_to(140,28,150,46,160,38); x.curve_to(174,42,172,64,152,88); x.close_path(); p.fill(p.lin((0,34),(0,90),(0,'#f0bc7c'),(1,'#7a4420')),'#1c0d05',4)
    band(p,[(96,84),(160,84),(160,97),(96,97)],'#e8b03a')
    for X,Y,r in ((196,214,17),(172,226,16),(218,226,15),(60,228,14)): coin(p,X,Y,r)
    p.spark(204,196,15,'#fffbe0'); p.spark(70,60,11,'#fffbe0')
def coin(p,X,Y,r):
    x=p.x
    for k,cc in ((1,'#c07a14'),(.8,'#ffd84a')): x.save(); x.translate(X,Y); x.scale(1,.72); x.arc(0,0,r*k,0,7); x.restore(); p.fill(p.rad(X,Y,r,(0,col(cc,1.6)),(1,cc),fx=X-r*.4,fy=Y-r*.4),'#5a3006',3)
    p.spark(X,Y,r*.5,'#8a5208')
@node
def mailbox(p):
    x=p.x; p.glow(128,110,116,'#ffd24a',.3); x.rectangle(114,150,28,92); p.fill(p.lin((114,0),(142,0),(0,'#b87c44'),(1,'#4a2610')),'#1c0d05',4); [p.fine([(X,152),(X+2,238)],.9,'#1a0a02' if X%2 else '#ffe0b4',.4) for X in (118,123,128,133,137)]
    def b(): x.move_to(46,154); x.line_to(46,96); x.curve_to(46,44,146,40,146,96); x.line_to(146,154); x.close_path()
    x.move_to(96,56); x.line_to(172,52); x.curve_to(214,52,218,84,218,100); x.line_to(218,148); x.line_to(140,156); x.close_path(); p.fill(p.lin((0,50),(0,156),(0,'#5f86c8'),(1,'#1f3568')),'#0a1430',4)
    b(); p.fill(p.lin((0,54),(0,156),(0,'#86aef0'),(.5,'#4a74c0'),(1,'#22407c')),'#0a1430',4); x.save(); b(); x.set_line_width(9); x.set_source_rgb(*col('#e8b03a')); x.clip_preserve(); x.stroke(); x.restore()
    p.poly([(66,96),(126,96),(126,136),(66,136)]); p.fill(p.lin((0,96),(0,136),(0,'#fffaf0'),(1,'#d8c8a4')),'#3a2a14',3); p.fine([(66,96),(96,120),(126,96)],1.6,'#7a5a30',1); x.arc(96,119,6.5,0,7); p.fill(p.rad(96,119,6.5,(0,'#ff8a7a'),(1,'#a81a1a')),'#4a0808',2)
    x.rectangle(192,40,7,52); p.fill('#d8dce4','#2a2e38',3); p.poly([(199,40),(232,48),(199,62)]); p.fill('#e8402e','#4a0a06',3)
@node
def barrel(p):
    x=p.x
    def b(): x.move_to(70,38); x.curve_to(32,96,32,170,70,226); x.line_to(186,226); x.curve_to(224,170,224,96,186,38); x.close_path()
    b(); p.fill(p.lin((40,0),(216,0),(0,'#6a3c18'),(.35,'#d49a5a'),(.65,'#a86a34'),(1,'#4a2610')),'#1c0d05',4); x.save(); b(); x.clip()
    for i in range(-4,5): x.move_to(128+i*13.5,34); x.curve_to(128+i*21,100,128+i*21,164,128+i*13.5,230); x.set_line_width(1.8); x.set_source_rgba(.07,.02,0,.75); x.stroke()
    random.seed(6)
    for _ in range(90): X,Y=random.uniform(44,212),random.uniform(40,210); p.fine([(X,Y),(X,Y+random.uniform(8,26))],.8,'#1a0a02' if random.random()<.6 else '#ffe0b4',.35)
    for y,h in ((56,13),(96,13),(156,13),(196,13)): x.move_to(28,y); x.curve_to(80,y+14,176,y+14,228,y); x.line_to(228,y+h); x.curve_to(176,y+h+14,80,y+h+14,28,y+h); x.close_path(); p.fill(p.lin((40,0),(216,0),(0,'#4a5260'),(.35,'#dfe6f0'),(.7,'#7f8a9a'),(1,'#2f3642')),'#14181f',3)
    x.restore(); x.save(); x.translate(128,40); x.scale(1,.24); x.arc(0,0,59,0,7); x.restore(); p.fill(p.lin((70,0),(186,0),(0,'#8a5426'),(1,'#d49a5a')),'#1c0d05',3)
def power(p,c1):
    p.glow(128,130,124,c1,.5); x=p.x; p.rock('#4a4450',7,.62) if False else None
    for a in ((92,214,-20,104,30),(166,214,20,98,30),(112,220,-7,156,36),(146,220,8,186,42),(70,220,-36,64,22),(188,220,36,62,22)): p.crystal(*a,c1)
    p.spark(160,52,20); p.spark(74,96,12); p.spark(200,110,10)
@node
def power_blue(p): power(p,'#3f8cff')
@node
def power_green(p): power(p,'#3fd85a')
@node
def power_red(p): power(p,'#ff4a4a')
@node
def power_yellow(p): power(p,'#ffd23a')
@node
def bloodstone(p): p.rock('#5a4644',6,.95); p.glow(128,120,110,'#ff3a4a',.3); [p.crystal(*a,'#e0283c') for a in ((78,170,-34,84,28),(180,170,32,88,30),(110,178,-10,112,34),(148,180,12,98,30))]; p.nugget(128,194,18,'#ff5a5a',2)
@node
def incendicite(p): p.rock('#5c4438',8); p.glow(128,140,110,'#ff6a1a',.45); nug(p,'#ff6a24'); p.spark(100,104,15,'#ffe8a0'); [p.leaf(X,Y,0,34,16,'#ffd24a','#ff5a14',False) for X,Y in ((92,104),(164,86),(190,150))]
@node
def indurium(p): p.rock('#5c6a72',9); nug(p,'#9fd0dc'); p.spark(100,104,15); p.spark(168,92,12)
def obs(p,k):
    p.rock('#2c2836',10,k); [p.crystal(*a,'#4a3a68') for a in ((80,176,-32,92*k,34),(180,174,30,98*k,36),(112,184,-9,140*k,42),(152,186,12,122*k,38))]; p.glow(128,120,90,'#a06aff',.22); p.spark(104,70 if k>.9 else 96,16,'#e8d8ff'); p.spark(170,100,12,'#e8d8ff')
@node
def obsidian(p): obs(p,.82)
@node
def big_obsidian(p): obs(p,1.05)
@node
def ooze_iron(p): D['iron'](p); ooze(p)
GOLD=((0,'#ead9a8'),(.22,'#b98f48'),(.5,'#7a5524'),(.72,'#a67c3a'),(1,'#33200e'))
def pin():
    p=P(); x=p.x; g=c.RadialGradient(128,108,78,128,108,106); g.add_color_stop_rgba(0,0,0,0,.55); g.add_color_stop_rgba(1,0,0,0,0); x.set_source(g); x.arc(128,108,106,0,7); x.fill()
    for q in (-1,1): # rinceaux fins
        for k,(rx,ry) in enumerate(((0,0),)):
            x.move_to(128+q*70,166); x.curve_to(128+q*66,196,128+q*34,190,128+q*16,206); x.curve_to(128+q*8,216,128+q*4,234,128,250); x.curve_to(128+q*2,222,128+q*10,204,128+q*30,196); x.curve_to(128+q*46,190,128+q*56,184,128+q*58,172); x.close_path(); p.fill(p.lin((128+q*70,166),(128,250),*GOLD),'#2a1206',2.6)
            x.move_to(128+q*82,84); x.curve_to(128+q*104,78,128+q*110,54,128+q*96,38); x.curve_to(128+q*98,54,128+q*92,66,128+q*76,70); x.close_path(); p.fill(p.lin((128+q*70,90),(128+q*108,40),*GOLD),'#2a1206',2.6)
    x.arc(128,108,84,0,7); x.arc_negative(128,108,70,7,0); 
    x.new_path(); x.arc(128,108,77,0,7); x.set_line_width(15); x.set_source_rgba(*col('#2a1206'),1); x.stroke(); x.arc(128,108,77,0,7); x.set_line_width(12.5); x.set_source(p.lin((60,40),(196,180),*GOLD)); x.stroke(); x.arc(128,108,77,0,7); x.set_line_width(3); x.set_source(p.lin((190,180),(66,40),*GOLD)); x.stroke()
    x.arc(128,108,70,0,7); p.fill(p.rad(128,108,72,(0,'#33485c'),(.7,'#16222e'),(1,'#070c12'),fx=112,fy=84),'#1a0c06',2)
    for a in range(0,360,10): X,Y=128+77*math.cos(R(a)),108+77*math.sin(R(a)); x.arc(X,Y,2.6 if a%30==0 else 1.3,0,7); p.fill('#fff6d8' if a%30==0 else '#7a4a14')
    return p
def tint():
    p=P(); x=p.x; gemme(p,128,184,232,17); gemme(p,128,8,38,11); x.arc(128,108,67,0,7); x.set_line_width(1.6); x.set_source_rgba(1,1,1,.95); x.stroke(); g=c.RadialGradient(128,108,34,128,108,67); g.add_color_stop_rgba(0,1,1,1,0); g.add_color_stop_rgba(1,1,1,1,.5); x.set_source(g); x.arc(128,108,67,0,7); x.fill(); return p
def gemme(p,X,y0,y1,w):
    m=y0+(y1-y0)*.36; T,B=(X,y0),(X,y1); L,Rr=(X-w,m),(X+w,m); a,b=(X-w*.34,m+(y1-y0)*.05),(X+w*.40,m+(y1-y0)*.03)
    for q,l in (([T,L,a],.92),([T,a,b],1.0),([T,b,Rr],.70),([L,B,a],.74),([a,B,b],.90),([b,B,Rr],.46)): p.poly(q); p.x.set_source_rgb(l,l,l); p.x.fill_preserve(); p.x.set_line_width(.6); p.x.stroke()
    for q in ([L,a,b,Rr],[T,a,B],[T,b,B]): p.fine(q,.9,'#ffffff',.9)
    p.poly([T,L,B,Rr]); p.x.set_line_width(1.6); p.x.set_source_rgba(.12,.08,.10,.95); p.x.stroke()
def tip_crystal(): # une aiguille de cristal, deux eclats
    p=P(); g=p.x; gemme(p,128,20,250,30); gemme(p,82,34,128,11); gemme(p,174,34,128,11); return p,None
def tip_arrow():
    t,gd=P(),P(); x=gd.x
    for k,y in enumerate((0,58)):
        w=70-k*20; q=[(128-w,60+y),(128-w*.45,74+y),(128,112+y),(128+w*.45,74+y),(128+w,60+y),(128+w*.55,102+y),(128,158+y+k*24),(128-w*.55,102+y)]
        x.move_to(*q[0]); x.curve_to(128-w*.7,74+y,128-w*.3,86+y,128,112+y); x.curve_to(128+w*.3,86+y,128+w*.7,74+y,*q[4]); x.curve_to(128+w*.72,104+y,128+w*.3,122+y,128,158+y+k*30); x.curve_to(128-w*.3,122+y,128-w*.72,104+y,*q[0]); x.close_path(); gd.fill(gd.lin((60,60+y),(190,150+y),*GOLD),'#2a1206',2.6)
        gd.fine([(128-w*.8,70+y),(128-w*.35,96+y),(128,134+y),(128+w*.35,96+y),(128+w*.8,70+y)],1.1,'#fff6d8',.9)
    gemme(t,128,14,92,17); gemme(t,128,128,176,9); return t,gd
def tip_beam():
    N=256; yy,xx=np.mgrid[0:N,0:N].astype(np.float32); y=yy/N; w=.03+.30*(1-y)**1.25; u=np.abs(xx/N-.5)/w; v=np.exp(-(u*1.7)**2)*(.22+.55*y)+np.exp(-(u*7)**2)*.75; v*=np.clip(y*7,0,1)*np.clip((1-y)*16,0,1); return Image.fromarray(np.dstack([np.full((N,N,3),255,np.uint8),np.clip(v*255,0,255).astype(np.uint8)]),'RGBA').resize((128,128),Image.LANCZOS)
def tip_ribbon(): # vrille de feuillage
    t,gd=P(),P(); 
    gd.stem([(128,10),(196,80),(60,140),(128,246)],9,'#f0c05a','#5e3410'); gd.stem([(128,10),(60,80),(196,140),(128,246)],9,'#f0c05a','#5e3410')
    for X,Y,a in ((166,52,60),(90,52,-60),(88,130,-70),(168,130,70),(140,188,48),(116,188,-48)): t.leaf(X,Y,a,40,20,'#ffffff','#9a9a9a')
    gemme(t,128,74,118,11); return t,gd
def halo():
    N=512; yy,xx=np.mgrid[0:N,0:N]-(N-1)/2; r=np.hypot(xx,yy)/(N/2); a=np.arctan2(yy,xx); rng=np.random.default_rng(5); f=np.zeros_like(r)
    for n in range(34): t=rng.uniform(-np.pi,np.pi); w=rng.uniform(.008,.030); ln=rng.uniform(.5,1); d=np.abs(np.angle(np.exp(1j*(a-t)))); f+=np.exp(-(d/w)**2)*np.clip(1-r/ln,0,1)**1.2*rng.uniform(.2,.55)
    smoke=cv2.resize(rng.standard_normal((9,9)).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC)+cv2.resize(rng.standard_normal((22,22)).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC)*.5
    v=np.exp(-(r/.36)**2)*.58*(1+.30*smoke)+f*np.clip(r*3,0,1)*.5+np.exp(-((r-.62)/.10)**2)*.07*(1+smoke)
    # cercle grave : deux filets et une ronde de runes inventees
    z=c.ImageSurface(c.FORMAT_ARGB32,N,N); x=c.Context(z); x.translate(N/2,N/2); x.set_source_rgba(1,1,1,1); random.seed(12)
    for rr,w in ((.555,1.5),(.665,1.5),(.685,.8)): x.arc(0,0,rr*N/2,0,7); x.set_line_width(w); x.stroke()
    for i in range(28):
        x.save(); x.rotate(i*2*math.pi/28); x.translate(0,-.61*N/2); x.set_line_width(1.7)
        if i%7==0: x.move_to(0,-10); x.line_to(6,0); x.line_to(0,10); x.line_to(-6,0); x.close_path(); x.fill()
        else:
            x.move_to(0,-9); x.line_to(0,9)
            for _ in range(random.randint(1,3)): q=random.choice((-1,1)); y0=random.choice((-9,-4,0,4)); x.move_to(0,y0); x.line_to(q*6,y0+random.choice((-5,5))); 
            if random.random()<.3: x.move_to(-6,-9); x.line_to(6,-9)
            x.stroke()
        x.restore()
    e=np.ndarray((N,N,4),np.uint8,bytes(z.get_data()))[...,3].astype(np.float32)/255; v=v+e*.62+cv2.GaussianBlur(e,(0,0),5)*.8; v*=np.clip((1-r)*5,0,1)
    return Image.fromarray(np.dstack([np.full((N,N,3),255,np.uint8),np.clip(v*255,0,255).astype(np.uint8)]),'RGBA').resize((256,256),Image.LANCZOS)
def star():
    N=256; yy,xx=(np.mgrid[0:N,0:N]-(N-1)/2)/(N/2); r=np.hypot(xx,yy); X,Y=np.abs(xx),np.abs(yy); D1,D2=np.abs(xx+yy)/1.414,np.abs(xx-yy)/1.414
    v=np.exp(-(X/.028)**1.3)*np.clip(1-Y,0,1)**2.2+np.exp(-(Y/.028)**1.3)*np.clip(1-X,0,1)**2.2+(np.exp(-(D1/.02)**1.3)*np.clip(1-D2*2.4,0,1)**2+np.exp(-(D2/.02)**1.3)*np.clip(1-D1*2.4,0,1)**2)*.7+np.exp(-(r/.12)**2)+np.exp(-(r/.30)**2)*.25; return Image.fromarray(np.dstack([np.full((N,N,3),255,np.uint8),np.clip(v*255,0,255).astype(np.uint8)]),'RGBA').resize((64,64),Image.LANCZOS)
def mote(N=32):
    yy,xx=np.mgrid[0:N,0:N]-(N-1)/2; r=np.hypot(xx,yy)/((N-1)/2); v=np.clip(1-r,0,1)**2; return Image.fromarray(np.dstack([np.full((N,N,3),255,np.uint8),np.clip(v*330,0,255).astype(np.uint8)]),'RGBA')
def plain(p,size=128):
    a=np.ndarray((S*2,S*2,4),np.uint8,bytes(p.s.get_data())).astype(np.float32); a=cv2.resize(a,(size,size),interpolation=cv2.INTER_AREA); A=a[...,3:]; return Image.fromarray(np.dstack([np.clip(a[...,:3]*255/np.maximum(A,1),0,255)[...,::-1],A]).round().astype(np.uint8),'RGBA')
def draw(n,size=128,outline=3,halo=True):
    p=P(); p.x.translate(128,128); p.x.scale(.90,.90); p.x.translate(-128,-128); D[n](p); return p.out(outline,None,size,halo)

def sword():
    p=P(); x=p.x; x.translate(128,128); x.rotate(R(45)); x.scale(1.05,1.05)
    for q,l0,l1 in (([(0,-116),(-15,-92),(-13,32),(0,32)],'#ffffff','#a8bdd4'),([(0,-116),(15,-92),(13,32),(0,32)],'#b4c6da','#5f7590')): p.poly(q); p.fill(p.lin((0,-116),(0,32),(0,l0),(1,l1)))
    p.poly([(0,-116),(15,-92),(13,32),(-13,32),(-15,-92)]); x.set_line_width(1.6); x.set_source_rgba(.10,.12,.2,1); x.stroke(); p.fine([(0,-104),(0,28)],2.4,'#33455c',.55); p.fine([(-1.6,-104),(-1.6,28)],1,'#ffffff',.9); p.fine([(-12,-90),(-10.5,28)],1.4,'#ffffff',.95)
    x.move_to(-54,24); x.curve_to(-48,44,-24,34,0,36); x.curve_to(24,34,48,44,54,24); x.curve_to(58,48,30,56,0,52); x.curve_to(-30,56,-58,48,-54,24); x.close_path(); p.fill(p.lin((0,24),(0,54),*GOLD),'#2a1206',3)
    x.rectangle(-7,52,14,34); p.fill(p.lin((-7,0),(7,0),(0,'#9a5a34'),(1,'#3a1a10')),'#1a0a06',3); [p.fine([(-7,y),(7,y+4)],1.6,'#f0c05a',.9) for y in (56,63,70,77)]
    x.arc(0,96,12,0,7); p.fill(p.rad(0,96,12,(0,'#fff2c0'),(1,'#a8661e'),fx=-4,fy=92),'#2a1206',3); x.arc(0,96,5,0,7); p.fill('#46c8ff'); x.arc(0,43,6,0,7); p.fill(p.rad(0,43,6,(0,'#d8f6ff'),(1,'#1f8ad8'),fx=-2,fy=41),'#0a2a4a',2); return p
def gem_gold():
    p=P(); gemme(p,128,16,240,64); return p
HERE=os.path.dirname(os.path.abspath(__file__)); IMG=os.path.join(HERE,'..','img')
ART={"Arthas' Tears":'arthas_tears',"Khadgar's Whisker":'khadgars_whisker','Copper Vein':'copper','Poor Copper Vein':'poor_copper','Tin Vein':'tin','Silver Vein':'silver','Iron Deposit':'iron','Gold Vein':'gold','Mithril Deposit':'mithril','Truesilver Deposit':'truesilver','Small Thorium Vein':'thorium','Heavy Thorium Vein':'rich_thorium','Rich Thorium Vein':'rich_thorium','Dark Iron Deposit':'dark_iron',
'Floating Debris':'wreck','Floating Wreckage':'wreck','Oil Spill':'oil','Firefin Snapper School':'fish_fire','Oily Blackmouth School':'fish_dark','Sagefish School':'fish_sage','Greater Sagefish School':'fish_sage','School of Deviate Fish':'fish_deviate','Stonescale Eel Swarm':'eel',
'Blue Power Crystal':'power_blue','Green Power Crystal':'power_green','Red Power Crystal':'power_red','Yellow Power Crystal':'power_yellow'}
# Objets absents des emplacements de ForeverDB : (genre, dessin, compétence, numéros)
MORE=[('m','incendicite',65,(1610,1667)),('m','bloodstone',75,(2653,)),('m','ooze_iron',125,(73939,)),('m','indurium',150,(19903,)),('m','rich_thorium',275,(180215,)),('m','obsidian',305,(181068,)),('m','big_obsidian',305,(181069,))]
def art(n,g):
    if n in ART: return ART[n]
    l=n.lower()
    if g=='h' or l.startswith('ooze'): return re.sub('_(vein|deposit)$','',l.replace("'",'').replace(' ','_')).replace('ooze_covered_','ooze_')
    if g=='f': return 'fish'
    for k,v in (('clam','clam'),('footlocker|strongbox','lockbox'),('chest|booty|equipment','chest'),('book|tome|digest|secrets|scroll|manual|primer','book'),('barrel','barrel'),('crate|box|bottle','crate')):
        if re.search(k,l): return v
def table():
    base=os.path.join(HERE,'..','..','PixelHub_Resources')
    b=open(os.path.join(base,'Data.lua'),encoding='utf8').read(); b=b[b.index('t = PixelHubResources.objects'):]; d={}; spots={}; names={}
    fr=open(os.path.join(base,'Names_frFR.lua'),encoding='utf8').read(); fr=dict(re.findall(r'^t\[(\d+)\]="([^"]*)"',fr[fr.index('names.objects = t'):],re.M))
    for i,n,g,k,rest in re.findall(r'^t\[(\d+)\]="([^;"]*);(\w);(\d+)([^"]*)"',b,re.M):
        a=art(n,g); k=int(k)
        if not a: continue
        assert a in D,(n,a)
        if a=='rich_thorium' and k==0: k=275
        d.setdefault((g,k,a),[]).append(int(i))
        if g!='c':
            names.setdefault((g,k,a),(n,fr.get(i,n)))
            for m,l in re.findall(r'\|(\d+):([^|]*)',rest): v=list(map(int,l.split(','))); spots.setdefault(int(m),{}).setdefault((g,k,a),set()).update(zip(v[::2],v[1::2]))
    for g,a,k,ids in MORE: d.setdefault((g,k,a),[]).extend(ids)
    rows=sorted(d,key=lambda x:('hmfc'.index(x[0]),)+x[1:]); at={r:i+1 for i,r in enumerate(rows)}
    o=["-- Fabriqué par PixelHub/dev/make_beacons.py. Emplacements : ForeverDB (GPL-3.0), voir CREDITS.txt.","-- BEACONS : { genre (h plante, m filon, f pêche, c coffre), dessin, compétence demandée, numéros des objets }","local _, ns = ...","ns.BEACONS = {"]
    o+=['\t{ "%s", "%s", %d, %s },'%(g,a,k,', '.join(map(str,sorted(d[g,k,a])))) for g,k,a in rows]+['}','-- Nom de chaque ligne qui a des emplacements.','ns.BEACON_NAMES = ns.french and {']
    o+=['\t[%d] = "%s",'%(at[r],names[r][1]) for r in rows if r in names]+['} or {']+['\t[%d] = "%s",'%(at[r],names[r][0]) for r in rows if r in names]+['}','-- Par carte : « ligne:x,y,x,y » en millièmes, séparées par des « | ».','ns.BEACON_SPOTS = {']
    n=0
    for m,l in sorted(spots.items()):
        t=[]
        for r in sorted(l,key=at.get):
            keep=[]                                         # un seul point par endroit (1,2 % de la carte)
            for x,y in sorted(l[r]):
                if all((x-u)**2+(y-w)**2>144 for u,w in keep): keep.append((x,y))
            n+=len(keep); t.append('%d:%s'%(at[r],','.join('%d,%d'%q for q in keep)))
        o.append('\t[%d] = "%s",'%(m,'|'.join(t)))
    o+=['}','']; open(os.path.join(HERE,'..','Modules','BeaconData.lua'),'w',encoding='utf8').write('\n'.join(o)); print(n,'emplacements')
def blp(im,name):
    """BLP2 en DXT5 avec ses réductions : quatre fois plus léger qu'un TGA, et net en petit."""
    import io, struct
    im=im.convert('RGBA'); w,h=im.size; a=np.asarray(im).astype(np.float32); a=np.dstack([a[...,:3]*a[...,3:]/255,a[...,3]]); levels=[]; k=w
    while k>=1:
        q=cv2.resize(a,(k,k),interpolation=cv2.INTER_AREA).reshape(k,k,4); m=Image.fromarray(np.dstack([np.clip(q[...,:3]*255/np.maximum(q[...,3:],1),0,255),q[...,3]]).round().astype(np.uint8),'RGBA')
        if k<4: m=m.resize((4,4),Image.NEAREST)
        b=io.BytesIO(); m.save(b,'DDS',pixel_format='DXT5'); levels.append(b.getvalue()[128:]); k//=2
    off,pos=[],20+128+1024
    for l in levels: off.append(pos); pos+=len(l)
    pad=lambda v: v+[0]*(16-len(v)); f=os.path.join(IMG,name+'.blp'); os.makedirs(os.path.dirname(f),exist_ok=True)
    open(f,'wb').write(b'BLP2'+struct.pack('<I4B2I',1,2,8,7,1,w,h)+struct.pack('<16I',*pad(off))+struct.pack('<16I',*pad([len(l) for l in levels]))+bytes(1024)+b''.join(levels))
if __name__=='__main__':
    import sys
    if 'table' in sys.argv: table(); sys.exit()
    os.makedirs(os.path.join(IMG,'pins'),exist_ok=True)
    for n in D: draw(n,32,15,False).save(os.path.join(IMG,'pins',n+'.tga'))
    def keep(n,im): im.save(os.path.join(IMG,n+'.tga'))
    keep('medal',plain(pin())); keep('medal_tint',plain(tint())); keep('halo',halo()); keep('star',star().resize((32,32),Image.LANCZOS)); keep('mote',mote()); keep('glow',mote(128)); keep('beam',tip_beam().resize((64,64),Image.LANCZOS))
    for n,f in (('tip_crystal',tip_crystal),('tip_arrow',tip_arrow),('tip_ribbon',tip_ribbon)):
        t,g=f(); blp(plain(t),n+'_tint')
        if g: blp(plain(g),n)
    sys.path.insert(0,HERE); import beacon_styles; beacon_styles.make(keep)
    # signes du module Cibles de quête
    ring=plain(pin(),256).crop((28,8,228,208)).resize((256,256),Image.LANCZOS); glass=plain(tint(),256).crop((28,8,228,208)).resize((256,256),Image.LANCZOS)
    red=np.asarray(glass).astype(np.float32).copy(); red[...,:3]*=np.array([1,.30,.22]); red=Image.fromarray(red.astype(np.uint8),'RGBA')
    def signe(im,k): m=Image.alpha_composite(ring,red); i=im.resize((k,k),Image.LANCZOS); o=Image.new('RGBA',(256,256)); o.paste(i,((256-k)//2,(256-k)//2-2)); return Image.alpha_composite(m,o)
    kill,loot=sword().out(4,None,256),draw('purse',256,4)
    small=lambda im: im.resize((64,64),Image.LANCZOS)
    keep('medal_kill',small(signe(kill,206))); keep('medal_loot',small(signe(loot,212))); keep('bare_kill',small(kill)); keep('bare_loot',small(loot))
    g=np.asarray(gem_gold().out(4,None,256)).astype(np.float32).copy(); g[...,:3]*=np.array([1,.74,.26]); keep('gem',small(Image.fromarray(g.astype(np.uint8),'RGBA')))
    table(); print(len(D),'dessins')
