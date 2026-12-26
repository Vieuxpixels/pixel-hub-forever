"""Styles, décors, pointes et fêtes du module Balises. Utilisé par make_beacons.py."""
import cairocffi as c, math, random, cv2
import numpy as np
from PIL import Image
from make_beacons import *
from make_beacons import D
def raw(n,size=512):
    p=P(); p.x.translate(128,128); p.x.scale(.90,.90); p.x.translate(-128,-128); D[n](p); a=np.ndarray((512,512,4),np.uint8,bytes(p.s.get_data())).astype(np.float32); al=a[...,3]/255; v=np.clip(a[...,:3]/np.maximum(al,.004)[...,None]/255,0,1)[...,::-1]; return v,al
G=lambda m,k: cv2.GaussianBlur(m.astype(np.float32),(0,0),k)
rng=np.random.default_rng(4)
def noise(k): return cv2.resize(rng.standard_normal((k,k)).astype(np.float32),(512,512),interpolation=cv2.INTER_CUBIC)
def pack(rgb,A,size): q=cv2.resize(np.dstack([np.clip(rgb,0,1)*np.clip(A,0,1)[...,None],np.clip(A,0,1)]).astype(np.float32),(size,size),interpolation=cv2.INTER_AREA); al=q[...,3:]; return Image.fromarray((np.dstack([np.clip(q[...,:3]/np.maximum(al,.004),0,1),al])*255).round().astype(np.uint8),'RGBA')
def back(solid,k=3,soft=9,op=.62): d=cv2.dilate(solid,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(k*2+1,)*2)); d=np.clip(G(d,1.3),0,1); return np.maximum(d*.97,np.clip(G(d,soft)*.85,0,op))
def styleB(n,size): # orfevrerie : bas-relief d'or patine, email profond
    v,al=raw(n); solid=(al>.6).astype(np.float32); lum=v.mean(2); dist=np.minimum(cv2.distanceTransform((solid*255).astype(np.uint8),cv2.DIST_L2,5),40)/40
    h=G(np.sqrt(dist),3)*1.0+G(lum,1.0)*.55+noise(180)*.006; gy,gx=np.gradient(h); L=-(gx*.7+gy*1.0)*20; nz=1/np.sqrt(1+(gx*22)**2+(gy*22)**2); spec=np.clip(L*1.1,0,1)**2
    t=np.clip(.40+L*.52+(nz-.7)*.25+noise(12)*.035,0,1)[...,None]; ramp=[(0,(.07,.035,.02)),(.28,(.30,.17,.07)),(.52,(.62,.42,.18)),(.75,(.88,.70,.38)),(1,(1,.95,.78))]; o=np.zeros_like(v)
    for (p0,c0),(p1,c1) in zip(ramp,ramp[1:]): m=((t>=p0)&(t<=p1)); k=(t-p0)/(p1-p0); o=np.where(m,np.array(c0)*(1-k)+np.array(c1)*k,o)
    l=lum[...,None]; sat=np.clip((v.max(2)-v.min(2))*1.5,0,1)[...,None]; em=np.clip(l+(v-l)*1.7,0,1)**1.7*(.40+t*.95); k=G(sat[...,0],2)[...,None]*.80; o=o*(1-k)+em*k; o=o+spec[...,None]*np.array([1,.86,.6])*.55
    A=np.maximum(al,back(solid)); o=o*al[...,None]+np.array([.05,.03,.03])*(1-al[...,None]); return pack(o,A,size)
def styleC(n,size): # arcane : apparition lumineuse
    v,al=raw(n); solid=(al>.6).astype(np.float32); lum=v.mean(2); l=lum[...,None]; hue=np.clip(l+(v-l)*2.0,0,1); hue=hue/np.maximum(hue.max(2,keepdims=True),.15)
    e=np.zeros_like(lum); 
    for ch in range(3): e+=np.abs(cv2.Laplacian(G(v[...,ch]*al,1.1),cv2.CV_32F,ksize=3))
    e=np.clip(e*1.25-.05,0,1); rim=np.clip(solid-G(solid,3),0,1)*1.25; hot=np.clip(G(e,.8)*1.0+rim,0,1.4)[...,None]; mist=(.16+.26*lum+.10*np.clip(noise(9)+noise(24)*.6,-1,2))[...,None]*al[...,None]
    hue=hue*np.array([.80,.86,1.0]); hue=hue*.80+hue.mean(2,keepdims=True)*.20; o=hue*mist*.95+hue*hot*.80+np.clip(hot-.75,0,1)*.55; gl=np.dstack([G(o[...,i]*al,12) for i in range(3)]); full=o*al[...,None]+gl*.50; A=np.clip(al*.80+G(solid,14)*.55+gl.max(2)*.3,0,1); return pack(np.clip(full/np.maximum(A,.05)[...,None],0,1),A,size)
def styleD(n,size): # grimoire : encre et gravure, lavis sourd
    v,al=raw(n); solid=(al>.6).astype(np.float32); lum=G(v.mean(2),1.4); dist=np.minimum(cv2.distanceTransform((solid*255).astype(np.uint8),cv2.DIST_L2,5),46)/46; hh=G(np.sqrt(dist),6); gy,gx=np.gradient(hh); tone=np.clip(lum*.80+.12-(gx*.8+gy)*16,0,1)
    yy,xx=np.mgrid[0:512,0:512].astype(np.float32); wob=noise(14)*3
    def hatch(a,per,lim): u=(xx*math.cos(a)+yy*math.sin(a)+wob+hh*26); s_=np.abs((u/per)%1-.5)*2; w=np.clip((lim-tone)/lim,0,1)*.95; return np.clip((w-s_)*per*.42,0,1)
    ink=np.maximum.reduce([hatch(.8,8.5,.80),hatch(-.75,8.5,.50),hatch(1.55,7.5,.27)]); ed=np.clip(sum(np.abs(cv2.Laplacian(G(v[...,c_]*al,1.3),cv2.CV_32F,ksize=3)) for c_ in range(3))*2.2-.10,0,1); ed=np.maximum(ed,np.clip((solid-cv2.erode(solid,np.ones((5,5))))*1.0,0,1)); ink=np.clip(np.maximum(ink*.88,ed),0,1)[...,None]
    l=v.mean(2,keepdims=True); wash=np.clip(l+(v-l)*1.05,0,1)*.62+np.array([.93,.83,.63])*.40; wash=wash*(1+noise(10)[...,None]*.05+noise(60)[...,None]*.03)*(.70+.42*tone[...,None]); o=np.clip(wash,0,1)*(1-ink)+np.array([.09,.05,.045])*ink
    A=np.maximum(al,back(solid,4,10,.7)); o=o*al[...,None]+np.array([.07,.04,.035])*(1-al[...,None]); return pack(o,A,size)
IRON=((0,'#b9b3ae'),(.18,'#5c565a'),(.5,'#2a262b'),(.8,'#454048'),(1,'#0c0a0d'))
def thorns(): # couronne de ronces en fer noir
    p=P(); x=p.x; random.seed(21)
    for w0,ph,k in ((5.6,0,7),(4.4,math.pi,7),(3,1.3,9)):
        pts=[]; 
        for i in range(181):
            a=i*2*math.pi/180; r=101+4.6*math.sin(a*k+ph); pts.append((128+math.cos(a)*r,128+math.sin(a)*r))
        for ww,cc,al in ((w0+2.4,(.02,.015,.02),1),(w0,(.15,.13,.15),1),(w0*.55,(.31,.28,.30),1)): x.move_to(*pts[0]); [x.line_to(*q) for q in pts[1:]]; x.set_line_width(ww); x.set_source_rgba(*cc,al); x.stroke()
        x.move_to(pts[90][0]-1,pts[90][1]-1.4); [x.line_to(u-1,v-1.4) for u,v in pts[91:140]]; x.set_line_width(.9); x.set_source_rgba(.85,.80,.76,.75); x.stroke()
        for i in range(0,180,13 if w0>4 else 19):
            a=i*2*math.pi/180+random.uniform(-.05,.05); r=101+4.6*math.sin(a*k+ph); q=random.choice((1,1,-1)); L=random.uniform(9,19)*(1 if q>0 else .62); b=a+random.uniform(-.09,.09)
            P0=(128+math.cos(a-.030)*r,128+math.sin(a-.030)*r); P1=(128+math.cos(a+.030)*r,128+math.sin(a+.030)*r); T=(128+math.cos(b)*(r+q*L),128+math.sin(b)*(r+q*L)); p.poly([P0,T,P1]); p.fill(p.lin(P0,T,(0,'#2e2a2f'),(1,'#a89f98')),'#060406',2.4)
    return p
def dagger(): # lame gravee
    p,t=P(),P(); x=p.x
    for q,a,b in (([(128,250),(110,70),(108,44),(128,44)],'#8d8a92','#2c2930'),([(128,250),(146,70),(148,44),(128,44)],'#4a464e','#131115')): p.poly(q); p.fill(p.lin((0,44),(0,250),(0,b),(.6,a),(1,'#d6d2d0')))
    p.poly([(128,250),(146,70),(148,44),(108,44),(110,70)]); x.set_line_width(2); x.set_source_rgba(.03,.02,.03,1); x.stroke(); p.fine([(112,72),(126,236)],1.6,'#e8e2de',.8)
    for q in (-1,1): x.move_to(128,30); x.curve_to(128+q*26,30,128+q*46,36,128+q*62,12); x.curve_to(128+q*62,46,128+q*34,58,128,54); x.close_path(); p.fill(p.lin((128,20),(128+q*60,50),*IRON),'#050305',3)
    x.arc(128,42,12,0,7); p.fill(p.rad(128,42,12,(0,'#6a646a'),(1,'#141015'),fx=124,fy=37),'#050305',3)
    t.x.arc(128,42,7,0,7); t.fill('#ffffff'); 
    for i,y in enumerate((78,100,122,144,166,186)): w=8*(1-i*.11); t.fine([(128,y-8),(128,y+8)],2.6,'#ffffff',1); t.fine([(128,y+(-6 if i%2 else 1)),(128+(w if i%3 else -w),y+(1 if i%2 else -6))],2.4,'#ffffff',1)
    return t,p
def talon(): # trois serres
    p,t=P(),P(); x=p.x
    for X,y0,y1,b,w in ((70,30,176,34,17),(186,30,176,-34,17),(128,14,248,0,21)):
        x.move_to(X-w,y0); x.curve_to(X-w*1.3,y0+(y1-y0)*.45,X+b*.2-w*.5,y0+(y1-y0)*.8,X+b,y1); x.curve_to(X+b*.5+w*.6,y0+(y1-y0)*.7,X+w*1.3,y0+(y1-y0)*.4,X+w,y0); x.curve_to(X+w*.4,y0-12,X-w*.4,y0-12,X-w,y0); x.close_path(); p.fill(p.lin((X-w,0),(X+w,0),(0,'#8c8580'),(.35,'#4a4446'),(1,'#0e0b0e')),'#040204',3)
        p.fine([(X-w*.55,y0+6),(X-w*.6+b*.12,y0+(y1-y0)*.5)],1.6,'#e8dfd4',.7); t.x.move_to(X-w,y0+10); t.x.curve_to(X-w*.4,y0+20,X+w*.4,y0+20,X+w,y0+10); t.x.set_line_width(5); t.x.set_source_rgba(1,1,1,1); t.x.stroke()
    return t,p
def ember(): # lueur de braise et fumee, sans cercle neon
    N=512; yy,xx=np.mgrid[0:N,0:N]-(N-1)/2; r=np.hypot(xx,yy)/(N/2); a=np.arctan2(yy,xx); r_=np.random.default_rng(9)
    n=sum(cv2.resize(r_.standard_normal((k,k)).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC)*w for k,w in ((7,.6),(16,.4),(40,.22))); v=np.exp(-(r/.40)**2)*.75*(1+.55*n)+np.exp(-((r-.50)/.09)**2)*.16*(1+n); v=np.clip(v,0,1)*np.clip((1-r)*4,0,1)
    return Image.fromarray(np.dstack([np.full((N,N,3),255,np.uint8),np.clip(v*255,0,255).astype(np.uint8)]),'RGBA').resize((256,256),Image.LANCZOS)
def common(n):
    v,al=raw(n); solid=(al>.6).astype(np.float32); lum=v.mean(2); dist=np.minimum(cv2.distanceTransform((solid*255).astype(np.uint8),cv2.DIST_L2,5),44)/44; h=G(np.sqrt(dist),4)+G(lum,1.1)*.5; gy,gx=np.gradient(h)
    e=np.clip(sum(np.abs(cv2.Laplacian(G(v[...,i]*al,1.2),cv2.CV_32F,ksize=3)) for i in range(3))*1.5-.08,0,1); y=np.linspace(0,1,512,dtype=np.float32)[:,None]; return v,al,solid,lum,dist,gx,gy,e,y
def end(o,al,solid,size,k=4): A=np.maximum(al,back(solid,k,12,.78)); return pack(np.clip(o,0,1)*al[...,None]+np.array([.03,.018,.025])*(1-al[...,None]),A,size)
def dusk(n,size): # crepuscule : peinture tres sombre, lune froide en haut, braise en dessous
    v,al,solid,lum,dist,gx,gy,e,y=common(n); l=lum[...,None]; o=np.clip(l+(v-l)*1.02,0,1)**1.75*(.98-.50*y[...,None])*(1+.15*(noise(14)+noise(50)*.7)[...,None])
    top=np.clip(-(gx*.5+gy)*17,0,1)[...,None]; low=np.clip((gx*.35+gy)*17,0,1)[...,None]*(y[...,None]**1.1); o=o+top*np.array([.34,.40,.50])*(.35+l*.8)+low*np.array([.95,.34,.08])*.62; hot=np.clip(o-.8,0,1); o=o+np.dstack([G(hot[...,i],8) for i in range(3)])*.9
    return end(o*(.72+.42*np.sqrt(dist))[...,None],al,solid,size)
def abyss(n,size): # tenebres : silhouettes noires, veines incandescentes
    v,al,solid,lum,dist,gx,gy,e,y=common(n); l=lum[...,None]; hue=np.clip(l+(v-l)*2.2,0,1); hue=hue/np.maximum(hue.max(2,keepdims=True),.2); sat=np.clip((v.max(2)-v.min(2))*2,0,1)[...,None]; hue=hue*sat+np.array([.62,.66,.74])*(1-sat)
    body=np.array([.060,.050,.062])*(1+.7*l)+v*l*.24; sh_=np.clip(-(gx*.7+gy)*15,0,1)[...,None]; o=body+sh_*np.array([.30,.28,.31])*.75*(1-.5*y[...,None]); glow=np.clip(G(e,.7)*1.35,0,1)[...,None]*(.45+.75*y[...,None]); core=np.clip(l-.62,0,1)*1.2
    o=o*(1+.25*noise(40)[...,None])+hue*glow*.78+hue*core*.55; g=hue*glow; o=o+np.dstack([G(g[...,i],7) for i in range(3)])*.55
    return end(o,al,solid,size)
def ringpts(r,n=180): return [(128+math.cos(i*2*math.pi/n)*r,128+math.sin(i*2*math.pi/n)*r) for i in range(n+1)]
def loop(p,r,w,c1,c2,wob=0,k=7,ph=0):
    x=p.x; pts=[(128+math.cos(a)*(r+wob*math.sin(a*k+ph)),128+math.sin(a)*(r+wob*math.sin(a*k+ph))) for a in [i*2*math.pi/180 for i in range(181)]]
    for ww,cc in ((w+2.4,'#060406'),(w,c2),(w*.6,c1)): x.move_to(*pts[0]); [x.line_to(*q) for q in pts[1:]]; x.set_line_width(ww); x.set_source_rgb(*col(cc)); x.stroke()
    x.move_to(pts[92][0]-1,pts[92][1]-w*.3); [x.line_to(u-1,v-w*.3) for u,v in pts[93:138]]; x.set_line_width(1); x.set_source_rgba(1,.95,.85,.55); x.stroke()
def at(deg,r): return 128+math.cos(R(deg))*r,128+math.sin(R(deg))*r
def skull(p,X,Y,k,c1='#e6dcc6',c2='#6e6250'):
    x=p.x; x.save(); x.translate(X,Y); x.scale(k,k); x.move_to(-17,4); x.curve_to(-24,-26,24,-26,17,4); x.curve_to(16,10,11,10,10,14); x.line_to(9,24); x.line_to(-9,24); x.line_to(-10,14); x.curve_to(-11,10,-16,10,-17,4); x.close_path(); p.fill(p.rad(0,0,30,(0,c1),(1,c2),fx=-6,fy=-10),'#0c0806',4)
    for q in (-1,1): x.arc(q*7.5,2,5,0,7); p.fill('#120806')
    p.poly([(0,6),(-3,13),(3,13)]); p.fill('#120806'); [p.fine([(i*4,16),(i*4,23)],1.3,'#120806',.9) for i in (-1,0,1)]; x.restore()
def xmas():
    p=P(); random.seed(3); loop(p,101,7,'#5a3d24','#22140a',2)
    for ring,(n,L,cs) in enumerate(((92,25,('#1f4a34','#16382a')),(92,20,('#2f6a48','#235440')),(70,14,('#4f8a64','#3a7052')))):
        for i in range(n):
            a=i*360/n+random.uniform(-2,2); X,Y=at(a,101+random.uniform(-4,4)); d=R(a+90+random.choice((-1,1))*random.uniform(24,58)); p.fine([(X,Y),(X+math.cos(d)*L,Y+math.sin(d)*L)],2.0-ring*.4,'#071a12',.9); p.fine([(X,Y),(X+math.cos(d)*L*.95,Y+math.sin(d)*L*.95)],1.2,cs[i%2],1)
    for a in (35,90,145,205,250,290,335):
        for d in (-26,26): X,Y=at(a,101); p.leaf(X,Y,a+90+d*2.6,25,17,'#2f7a4c','#0e3320')
        for u,v in ((-4,2),(5,3),(0,-5)): X,Y=at(a,101); p.x.arc(X+u,Y+v,5,0,7); p.fill(p.rad(X+u,Y+v,5,(0,'#ff8a6a'),(.4,'#c4181c'),(1,'#4a0408'),fx=X+u-2,fy=Y+v-2),'#1a0204',2)
    for i in range(130):
        a=random.uniform(188,352); X,Y=at(a,101+random.uniform(3,13)); p.x.arc(X,Y,random.uniform(1.2,3.6),0,7); p.x.set_source_rgba(.90,.95,1,.85); p.x.fill()
    X,Y=at(270,104); gemme(p,X,Y-26,Y+22,13); 
    for q in (-1,1): p.poly([(X,Y-3),(X+q*22,Y-9),(X,Y+4)]); p.fill('#e8d9a8','#3a240a',2)
    return p
def xmas_tip():
    p,t=P(),P()
    for X,y0,y1,w in ((84,20,120,12),(172,20,138,12),(108,16,170,14),(150,16,186,14),(128,12,250,20)):
        q=[(X-w,y0),(X+w,y0),(X+w*.5,y0+(y1-y0)*.45),(X,y1),(X-w*.5,y0+(y1-y0)*.45)]; p.poly(q); p.fill(p.lin((X-w,0),(X+w,0),(0,'#dff2ff'),(.4,'#8fc4e8'),(1,'#2c5578')),'#0a1a2a',3); p.fine([(X-w*.45,y0+6),(X-w*.15,y0+(y1-y0)*.72)],2,'#ffffff',.9)
    for X,w in ((92,30),(128,40),(164,30)): p.x.arc(X,20,w*.5,0,7); p.fill(p.rad(X,20,w*.5,(0,'#ffffff'),(1,'#b8d0e4'),fx=X-4,fy=12))
    t.x.arc(128,60,6,0,7); t.fill('#ffffff'); t.fine([(128,40),(128,210)],3,'#ffffff',.8); return t,p
def flake():
    p=P(); x=p.x
    for i in range(6):
        x.save(); x.translate(128,128); x.rotate(i*math.pi/3); p.fine([(0,0),(0,-112)],12,'#ffffff',1); [p.fine([(0,-y),(q*26,-y-26)],9,'#ffffff',1) for y in (40,72) for q in (-1,1)]; x.restore()
    return p
def pumpkin(p,X,Y,k):
    x=p.x; x.save(); x.translate(X,Y); x.scale(k,k); p.stem([(0,-18),(4,-30),(12,-34)],7,'#5a6a34','#1f2a10')
    for u,w,s in ((-17,13,.75),(17,13,.7),(-8,14,.95),(9,14,.9),(0,13,1.05)): x.save(); x.translate(u,0); x.scale(w,21); x.arc(0,0,1,0,7); x.restore(); p.fill(p.lin((0,-21),(0,21),(0,col('#e0802a',s)),(1,col('#6a2a0c',s))),'#1a0803',3)
    for q in (-1,1): p.poly([(q*4,-3),(q*15,-9),(q*13,1)]); p.fill('#ffd84a','#3a1204',2)
    p.poly([(-17,5),(-11,9),(-7,6),(-3,11),(2,6),(7,11),(11,6),(17,5),(9,16),(-9,16)]); p.fill('#ffc02a','#3a1204',2); x.restore()
def bat(p,X,Y,k,h='#17121a'):
    x=p.x; x.save(); x.translate(X,Y); x.scale(k,k); x.move_to(0,-6); 
    for q in (1,): x.curve_to(8,-10,12,-22,34,-20); x.curve_to(28,-12,30,-4,32,4); x.curve_to(24,0,18,2,16,8); x.curve_to(10,4,4,6,0,14); x.curve_to(-4,6,-10,4,-16,8); x.curve_to(-18,2,-24,0,-32,4); x.curve_to(-30,-4,-28,-12,-34,-20); x.curve_to(-12,-22,-8,-10,0,-6)
    x.close_path(); p.fill(h,'#6a5a72' if h[1]!='f' else None,2); x.restore()
def hallow():
    p=P(); random.seed(8)
    for w,ph,k in ((8,0,5),(6,2,8)): loop(p,101,w,'#4a3c40','#171116',5,k,ph)
    for i in range(16):
        a=i*22.5+random.uniform(-8,8); X,Y=at(a,103); d=R(a+random.uniform(-50,50)); L=random.uniform(12,24); X2,Y2=X+math.cos(d)*L,Y+math.sin(d)*L; p.stem([(X,Y),(X2,Y2)],4,'#4a3c40','#171116'); d+=random.choice((-.7,.7)); p.stem([(X2,Y2),(X2+math.cos(d)*9,Y2+math.sin(d)*9)],2.6,'#4a3c40','#171116')
    for a,k in ((128,.92),(52,.92),(90,1.15)): X,Y=at(a,100); p.glow(X,Y,34,'#ff7a1a',.45); pumpkin(p,X,Y,k)
    for a,r,k in ((232,112,.72),(318,114,.62),(276,117,.85)): bat(p,*at(a,r),k)
    return p
def bone_tip():
    p,t=P(),P(); skull(p,128,38,1.45); x=p.x
    for i in range(6):
        y=84+i*21; w=22-i*2.7
        for q in (-1,1): x.move_to(128,y); x.curve_to(128+q*w*.7,y-9,128+q*w*1.4,y-4,128+q*w*1.35,y+11); x.curve_to(128+q*w,y+3,128+q*w*.5,y+4,128,y+8); x.close_path(); p.fill('#cfc2a8','#0c0806',2.4)
        x.rectangle(128-6+i*.5,y-7,12-i,15); p.fill(p.lin((122,0),(134,0),(0,'#efe6d2'),(1,'#7a6c56')),'#0c0806',2.4)
    p.poly([(121,206),(135,206),(128,252)]); p.fill('#cfc2a8','#0c0806',2.4)
    for q in (-1,1): t.x.arc(128+q*10.9,41,5.4,0,7); t.fill('#ffffff')
    return t,p
def batp(): p=P(); bat(p,128,136,3.2,'#ffffff'); return p
def rose(p,X,Y,r,c1='#c01c2c',c2='#3a040c'):
    x=p.x; random.seed(int(X))
    for k,n in ((1,6),(.76,5),(.52,4)):
        for i in range(n): a=i*2*math.pi/n+k*3; u,v=X+math.cos(a)*r*k*.45,Y+math.sin(a)*r*k*.45; x.arc(u,v,r*k*.58,0,7); p.fill(p.rad(u,v,r*k*.62,(0,col(c1,1.35-.3*k)),(1,c2),fx=u-r*.2,fy=v-r*.25),'#1a0206',2)
    x.arc(X,Y,r*.24,0,7); p.fill(col(c1,.8)+(1,),'#1a0206',2)
def love():
    p=P(); [loop(p,101,w,'#4a5a34','#141c0e',4,k,ph) for w,k,ph in ((5,7,0),(4,9,2))]; random.seed(5)
    for i in range(26): a=i*13.8; X,Y=at(a,101); d=a+90+random.choice((-1,1))*random.uniform(20,70); (p.leaf(X,Y,d,20,13,'#3f6a34','#142a10') if i%2 else p.thorn(X,Y,d,12,'#8f7f68'))
    for a,r in ((270,19),(236,14),(304,14),(118,15),(62,15),(90,20),(0,12),(180,12)): rose(p,*at(a,101),r)
    return p
def heart_tip():
    p,t=P(),P(); x=p.x; p.stem([(128,20),(128,170)],8,'#7a5a3a','#22140a')
    for y in (22,36,50): 
        for q in (-1,1): p.poly([(128,y+12),(128+q*30,y-10),(128+q*30,y+6),(128,y+28)]); p.fill('#8a1c2a' if y!=36 else '#c8b89a','#120406',2.4)
    x.move_to(128,250); x.curve_to(100,214,84,190,92,168); x.curve_to(98,152,122,152,128,172); x.curve_to(134,152,158,152,164,168); x.curve_to(172,190,156,214,128,250); x.close_path(); p.fill(p.lin((90,150),(166,240),*IRON),'#050305',3)
    y=t.x; y.move_to(128,232); y.curve_to(108,204,98,188,103,174); y.curve_to(108,164,124,166,128,182); y.curve_to(132,166,148,164,153,174); y.curve_to(158,188,148,204,128,232); y.close_path(); t.fill('#ffffff'); return t,p
def petal(): p=P(); p.leaf(128,220,20,190,120,'#ffffff','#c8c8c8',False); return p
def lunar():
    p=P(); loop(p,101,15,'#a01c1c','#3a0606'); x=p.x
    for r in (93.5,108.5): x.arc(128,128,r,0,7); x.set_line_width(2.6); x.set_source(p.lin((60,40),(196,220),*GOLD)); x.stroke()
    for i in range(24):
        x.save(); x.translate(128,128); x.rotate(i*math.pi/12); x.translate(0,-101); x.move_to(-8,4); x.line_to(-8,-4); x.line_to(5,-4); x.line_to(5,2); x.line_to(-3,2); x.line_to(-3,0); x.set_line_width(1.5); x.set_source_rgb(*col('#e8c06a')); x.stroke(); x.restore()
    for a,k in ((20,1),(160,1),(90,1.25)):
        X,Y=at(a,103); Y+=10; p.glow(X,Y,36*k,'#ff8a2a',.55); p.fine([(X,Y-26*k),(X,Y+34*k)],1.6,'#e8c06a',1); x.save(); x.translate(X,Y); x.scale(17*k,14*k); x.arc(0,0,1,0,7); x.restore(); p.fill(p.rad(X,Y,17*k,(0,'#ffd27a'),(.45,'#e0381c'),(1,'#5a0808')),'#1a0404',3)
        for q in (-.5,0,.5): x.save(); x.translate(X,Y); x.scale(max(.1,abs(q))*17*k,14*k); x.arc(0,0,1,0,7); x.restore(); x.set_line_width(.8); x.set_source_rgba(.25,.02,.02,.6); x.stroke()
        for v in (-14,12): x.rectangle(X-8*k,Y+v*k,16*k,4*k); p.fill('#d8a848','#2a1206',2)
        [p.fine([(X+u,Y+20*k),(X+u*1.5,Y+33*k)],1.2,'#d02a1c',1) for u in (-3,-1,1,3)]
    return p
def tassel_tip():
    p,t=P(),P(); x=p.x; p.fine([(128,4),(128,40)],3,'#e8c06a',1); x.arc(128,52,17,0,7); p.fill(p.rad(128,52,17,(0,'#9ad8b0'),(1,'#1c5a40'),fx=122,fy=46),'#04140c',3); x.arc(128,52,6,0,7); p.fill('#04140c'); x.rectangle(116,72,24,15); p.fill(p.lin((116,0),(140,0),*GOLD),'#1a0a04',3)
    for i in range(-9,10): p.fine([(128+i*1.2,88),(128+i*2.3,150),(128+i*1.0,216+(9-abs(i))*3.6)],2,'#c02020' if i%2 else '#7a0c10',1)
    x.arc(128,52,6,0,7); t.x.arc(128,52,11,0,7); t.x.set_line_width(5); t.x.set_source_rgba(1,1,1,1); t.x.stroke(); t.fine([(128,92),(128,240)],2.4,'#ffffff',.8); return t,p
def noble():
    p=P(); random.seed(6); [loop(p,101,w,'#8a6a44','#2c1c0e',5,k,ph) for w,k,ph in ((5,6,0),(4,8,2),(3.4,10,1))]
    for i in range(30): a=i*12+random.uniform(-3,3); X,Y=at(a,101); p.leaf(X,Y,a+90+random.choice((-1,1))*random.uniform(20,60),22,11,'#7f9a4a','#2c3f18')
    for a in (205,235,305,335,15,165): p.flower(*at(a,101),15,6,10,'#e8e0f0','#8a74b0','#d8b04a')
    for a,c1,c2 in ((90,'#5a86a8','#1a3048'),(66,'#a85a6a','#3f1420'),(114,'#8a9a4a','#2c3614')):
        X,Y=at(a,101); x=p.x; x.save(); x.translate(X,Y); x.rotate(R(a-90)); x.move_to(0,-20); x.curve_to(13,-18,17,12,0,17); x.curve_to(-17,12,-13,-18,0,-20); x.close_path(); p.fill(p.rad(0,0,22,(0,col(c1,1.4)),(1,c2),fx=-5,fy=-8),'#0c0808',3); p.fine([(-12,0),(-6,-5),(0,0),(6,-5),(12,0)],1.6,'#e8c878',.95); p.fine([(-12,6),(12,6)],1.2,'#e8c878',.9); x.restore()
    return p
def feather_tip():
    p,t=P(),P()
    for i in range(34):
        u=i/33; y=20+u*170; w=30*math.sin(math.pi*min(1,u*.8+.12)); 
        for q in (-1,1): p.fine([(128,y+16),(128+q*w*.6,y+4),(128+q*w,y-8)],3.2,'#3a3440',1); p.fine([(128,y+15),(128+q*w*.6,y+3),(128+q*w,y-9)],1.6,'#b8a8c8' if i%4 else '#6a5a7a',1)
    p.stem([(128,14),(130,120),(128,250)],5,'#e8dcc4','#5a4a38'); t.fine([(128,40),(130,130),(128,236)],2.6,'#ffffff',.9); t.x.arc(128,30,6,0,7); t.fill('#ffffff'); return t,p
def fire():
    p=P(); random.seed(10); p.x.save(); loop(p,99,8,'#4a3028','#120a08',2)
    for i in range(46):
        a=i*360/46+random.uniform(-3,3); X,Y=at(a,97); L=random.uniform(20,36)*(1.15 if 200<a<340 else .85); d=a+90+random.uniform(-22,34); p.leaf(X,Y,d,L,15,'#e0501a','#5a0c06',False,wave=random.uniform(-7,7)); 
    for i in range(40): a=i*9+random.uniform(-3,3); X,Y=at(a,98); p.leaf(X,Y,a+90+random.uniform(-20,30),random.uniform(11,19),9,'#ffd24a','#e0601a',False,wave=random.uniform(-4,4))
    loop(p,97,5,'#6a4a3a','#1a0e0a'); return p
def fire_tip():
    p,t=P(),P()
    for a,L,W,c1,c2 in ((180,226,62,'#d8401a','#4a0806'),(168,150,34,'#d8401a','#4a0806'),(192,150,34,'#d8401a','#4a0806'),(180,170,40,'#ff9a2a','#c0300e'),(180,112,22,'#ffe27a','#ff8a1e')): p.leaf(128,22,a,L,W,c1,c2,False,wave=0)
    t.fine([(128,40),(128,220)],3,'#ffffff',.9); return t,p
def brew():
    p=P(); random.seed(7); loop(p,101,11,'#8a5a30','#2a160a')
    for a in range(0,360,30): X,Y=at(a,101); p.x.arc(X,Y,2.4,0,7); p.fill('#c8b08a','#120804',2)
    for a in list(range(195,346,10)): X,Y=at(a,103); p.leaf(X,Y,a+90+(40 if a%20 else -40),24,17,'#6f8a34','#22330e')
    for a in (205,232,308,335,58,122):
        X,Y=at(a,101)
        for j in range(4):
            for q in (-1,0,1): p.leaf(X+q*5*(1-j*.15),Y-9+j*6,180+q*24,15,12,'#b8c85a','#4a5a1c',False)
    for q in (-1,1):
        for i in range(7): a=90+q*(6+i*5); X,Y=at(a,101); [p.leaf(X,Y,a+90*q+s*26+90*0,16,8,'#e0b04a','#6a420e',False) for s in (-1,1)]
    return p
def wheat_tip():
    p,t=P(),P(); p.stem([(128,8),(128,110)],6,'#d8a848','#5a380e')
    for i in range(9):
        y=70+i*17; k=1-i*.055
        for q in (-1,1): p.leaf(128+q*3,y,180-q*26,34*k,17*k,'#f0c45a','#6a420e',False); p.fine([(128+q*14*k,y+28*k),(128+q*26*k,y+50*k)],1.2,'#e8c878',.9)
    p.leaf(128,206,180,46,18,'#f0c45a','#6a420e',False); t.fine([(128,20),(128,230)],2.6,'#ffffff',.85); t.x.arc(128,14,7,0,7); t.fill('#ffffff'); return t,p
def bubble(): p=P(); p.x.arc(128,128,90,0,7); p.x.set_line_width(14); p.x.set_source_rgba(1,1,1,.9); p.x.stroke(); p.x.arc(98,96,20,0,7); p.x.set_source_rgba(1,1,1,1); p.x.fill(); return p
def dead():
    p=P(); random.seed(12); loop(p,101,7,'#4a4034','#14100c',3)
    for i in range(30): a=i*12; X,Y=at(a,101); p.leaf(X,Y,a+90+(-1)**i*48,20,11,'#4f6a3a','#16240f')
    for i,a in enumerate(range(0,360,24)):
        if a in (264,): continue
        X,Y=at(a,101); r=15 if i%2 else 12
        for k,cc in ((1,'#c8500e'),(.72,'#e8801a'),(.44,'#ffb83a')): p.flower(X,Y,r*k,11,r*k*.62,cc,'#5a1c06','#ffcf5a',rot=k*40,cr=.2)
    X,Y=at(270,101); skull(p,X,Y,1.0); 
    for u,v in ((-8,-14),(0,-17),(8,-14)): p.x.arc(X+u,Y+v,2,0,7); p.fill('#c02a4a')
    return p

STEEL=((0,'#f2f5f8'),(.25,'#9aa6b4'),(.5,'#4c5663'),(.75,'#8b97a6'),(1,'#20262e')); BRONZE=((0,'#f0cf98'),(.25,'#b07a3c'),(.55,'#5e3a18'),(.8,'#96622c'),(1,'#241206'))
def ringband(p,r,w,st,edge='#080608'):
    x=p.x; x.arc(128,128,r,0,7); x.set_line_width(w+2.6); x.set_source_rgb(*col(edge)); x.stroke(); x.arc(128,128,r,0,7); x.set_line_width(w); x.set_source(p.lin((50,36),(206,220),*st)); x.stroke()
def place(p,deg,r,f,turn=True,k=1):
    x=p.x; X,Y=at(deg,r); x.save(); x.translate(X,Y); x.rotate(R(deg+90) if turn else 0); x.scale(k,k); f(); x.restore()
def human():
    p=P(); x=p.x; ringband(p,101,18,((0,'#4a78c0'),(.5,'#1c3a78'),(1,'#0a1636'))); [ringband(p,r,3.6,GOLD) for r in (92,110)]
    for a in range(0,360,15):
        if a%90: place(p,a,101,lambda: (p.poly([(0,-5),(3.4,0),(0,5),(-3.4,0)]),p.fill('#e8cf90','#1a1006',2)))
    def fleuron():
        for q in (-1,1): x.move_to(0,6); x.curve_to(q*14,4,q*19,-8,q*11,-16); x.curve_to(q*13,-6,q*6,-4,0,-2); x.close_path(); p.fill(p.lin((0,-18),(0,8),*GOLD),'#1a1006',2.4)
        p.poly([(0,-26),(6,-8),(0,8),(-6,-8)]); p.fill(p.lin((0,-26),(0,8),*GOLD),'#1a1006',2.4)
    for a in (0,180): place(p,a,108,fleuron,True,.8)
    place(p,270,106,fleuron,True,1.1)
    def shield():
        for k,st in ((1,GOLD),(.80,((0,'#6a98e0'),(1,'#16306a')))): x.move_to(-20*k,-20*k); x.curve_to(-8*k,-17*k,-4*k,-22*k,0,-25*k); x.curve_to(4*k,-22*k,8*k,-17*k,20*k,-20*k); x.curve_to(22*k,6*k,12*k,20*k,0,28*k); x.curve_to(-12*k,20*k,-22*k,6*k,-20*k,-20*k); x.close_path(); p.fill(p.lin((-18,-22),(16,24),*st),'#0c0806',3)
        p.poly([(-2.4,-16),(2.4,-16),(2.4,18),(-2.4,18)]); p.fill('#ecd9a4'); p.poly([(-13,-5),(13,-5),(13,0),(-13,0)]); p.fill('#ecd9a4')
    place(p,90,103,shield,False,1); return p
def human_tip():
    p,t=P(),P(); x=p.x
    for q,l in (([(128,252),(113,78),(113,60),(128,60)],((0,'#d8e0ea'),(1,'#f8fbff'))),([(128,252),(143,78),(143,60),(128,60)],((0,'#6a7686'),(1,'#a8b4c2')))): p.poly(q); p.fill(p.lin((0,60),(0,250),*l))
    p.poly([(128,252),(143,78),(143,60),(113,60),(113,78)]); x.set_line_width(1.8); x.set_source_rgba(.05,.06,.1,1); x.stroke(); x.move_to(82,44); x.curve_to(96,62,160,62,174,44); x.curve_to(178,66,150,72,128,70); x.curve_to(106,72,78,66,82,44); x.close_path(); p.fill(p.lin((82,44),(174,70),*GOLD),'#1a1006',3)
    x.rectangle(121,18,14,38); p.fill(p.lin((121,0),(135,0),(0,'#3f66a8'),(1,'#101f44')),'#080a14',3); [p.fine([(121,y),(135,y+4)],1.5,'#e8cf90',.95) for y in (24,32,40,48)]; x.arc(128,12,10,0,7); p.fill(p.rad(128,12,10,(0,'#fff0c0'),(1,'#8a5a1e'),fx=125,fy=9),'#1a1006',3); t.x.arc(128,60,6,0,7); t.fill('#ffffff'); t.fine([(128,84),(128,206)],3,'#ffffff',.95); return t,p
def dwarf():
    p=P(); x=p.x; random.seed(4); ringband(p,101,24,((0,'#a8a29a'),(.45,'#615c58'),(1,'#24211f')))
    for _ in range(300): a=random.uniform(0,6.28); r=random.uniform(90,112); x.arc(128+math.cos(a)*r,128+math.sin(a)*r,random.uniform(.5,1.6),0,7); x.set_source_rgba(*((1,1,1,.22) if random.random()<.5 else (0,0,0,.35))); x.fill()
    for i in range(10): a=i*36+random.uniform(-6,6); X,Y=at(a,90); X2,Y2=at(a+random.uniform(-4,4),103); p.fine([(X,Y),((X+X2)/2+3,(Y+Y2)/2),(X2,Y2)],1.2,'#0a0808',.8)
    for ph in (0,math.pi): # entrelacs
        L=[(128+math.cos(a)*(101+5.4*math.sin(a*14+ph)),128+math.sin(a)*(101+5.4*math.sin(a*14+ph))) for a in [i*2*math.pi/360 for i in range(361)]]
        for w,h in ((5,'#120e0c'),(3,'#c08a48'),(1,'#f8dca8')): p.fine(L,w,h,.95)
    def brace(): x.rectangle(-13,-15,26,30); p.fill(p.lin((-13,-15),(13,15),*BRONZE),'#0c0604',3); [ (x.arc(u,v,2.6,0,7),p.fill('#f8dca8','#241206',2)) for u in (-8,8) for v in (-10,10)]; p.poly([(0,-8),(6,0),(0,8),(-6,0)]); p.fill('#7ad0f0','#0c2a3a',2)
    for a in (0,90,180): place(p,a,101,brace)
    def anvil(): p.poly([(-26,-12),(20,-12),(30,-8),(18,0),(8,2),(6,10),(14,18),(-14,18),(-6,10),(-8,2),(-20,0)]); p.fill(p.lin((0,-12),(0,18),*STEEL),'#080808',3); p.poly([(-4,-34),(4,-34),(4,-12),(-4,-12)]); p.fill('#7a4a24','#1a0c04',2); x.rectangle(-15,-42,30,14); p.fill(p.lin((0,-42),(0,-28),*BRONZE),'#0c0604',3)
    place(p,270,100,anvil,False,.9); return p
def dwarf_tip():
    p,t=P(),P(); x=p.x
    p.poly([(94,20),(162,20),(168,40),(158,84),(98,84),(88,40)]); p.fill(p.lin((88,20),(168,84),*BRONZE),'#0c0604',3); 
    for q,l in (([(98,84),(128,84),(128,252)],((0,'#8d969e'),(1,'#dfe6ec'))),([(158,84),(128,84),(128,252)],((0,'#3a4148'),(1,'#7a848e')))): p.poly(q); p.fill(p.lin((0,84),(0,250),*l))
    p.poly([(98,84),(158,84),(128,252)]); x.set_line_width(1.8); x.set_source_rgba(.03,.03,.03,1); x.stroke()
    for u in (104,152): x.arc(u,34,4,0,7); p.fill('#f8dca8','#241206',2)
    p.poly([(98,76),(158,76),(158,92),(98,92)]); p.fill(p.lin((0,76),(0,92),*BRONZE),'#0c0604',3); [t.fine(q,4.4,'#ffffff',1) for q in ([(128,30),(128,70)],[(128,34),(142,44),(128,54)],[(128,104),(128,190)],[(119,112),(128,122),(137,112)],[(121,136),(128,144),(135,136)])]; return t,p
def nelf():
    p=P(); x=p.x; random.seed(9)
    for w,k,ph,a_ in ((6,5,0,7),(5,5,math.pi,7),(3.4,9,1,5)): loop(p,101,w,'#9a90c0','#2a2248',a_,k,ph)
    for i in range(22): a=i*16.4+random.uniform(-3,3); X,Y=at(a,102); p.leaf(X,Y,a+90+random.choice((-1,1))*random.uniform(24,58),26,12,'#8a6ad8' if i%3 else '#5ac0b8','#231448' if i%3 else '#10363a')
    def moon(): x.arc(0,0,27,R(-32),R(212)); x.curve_to(-14,4,14,4,22.9,-14.3); x.close_path(); p.fill(p.lin((-27,-16),(20,27),(0,'#ffffff'),(.4,'#c0d0ee'),(1,'#56689c')),'#0c1024',3); gemme(p,0,-22,4,8)
    X,Y=at(270,101); p.glow(X,Y,46,'#a8c8ff',.4); place(p,270,103,moon,False,1); 
    for a in (0,180): X,Y=at(a,101); p.glow(X,Y,22,'#8ad8ff',.5); gemme(p,X,Y-15,Y+17,7)
    return p
def nelf_tip():
    p,t=P(),P(); x=p.x
    for q in (-1,1): x.move_to(128+q*6,30); x.curve_to(128+q*66,30,128+q*72,96,128+q*36,134); x.curve_to(128+q*50,92,128+q*34,62,128+q*6,58); x.close_path(); p.fill(p.lin((128-q*10,30),(128+q*66,130),(0,'#f4f8ff'),(.4,'#a8b8dc'),(1,'#3a4470')),'#0c1024',3)
    x.move_to(128,24); x.curve_to(152,70,146,170,128,252); x.curve_to(110,170,104,70,128,24); x.close_path(); p.fill(p.lin((104,0),(152,0),(0,'#f4f8ff'),(.5,'#8a98c4'),(1,'#333c68')),'#0c1024',3); gemme(t,128,42,96,10); t.fine([(128,104),(128,226)],2.8,'#ffffff',.95); return t,p
def cog(p,r,n,st,hole=.42):
    x=p.x; q=[]
    for i in range(n):
        for d,rr in ((-.30,.80),(-.20,1),(.20,1),(.30,.80)): a=(i+d)*2*math.pi/n; q.append((math.cos(a)*r*rr,math.sin(a)*r*rr))
    p.poly(q); p.fill(p.lin((-r,-r),(r,r),*st),'#0c0604',3); x.arc(0,0,r*.60,0,7); x.set_line_width(1.4); x.set_source_rgba(1,.95,.8,.6); x.stroke(); x.arc(0,0,r*hole,0,7); p.fill('#120c0a','#0c0604',2); x.arc(0,0,r*.18,0,7); p.fill(p.lin((-r*.2,-r*.2),(r*.2,r*.2),*STEEL),'#080808',2)
def gnome():
    p=P(); x=p.x; ringband(p,101,13,BRONZE); 
    for a in range(0,360,10): place(p,a,109,lambda: (x.rectangle(-4,-4,8,9),p.fill(p.lin((-4,-4),(4,5),*BRONZE),'#0c0604',2)))
    x.arc(128,128,95,0,7); x.set_line_width(2.4); x.set_source(p.lin((60,40),(200,220),*STEEL)); x.stroke()
    for a in range(5,360,20): X,Y=at(a,101); x.arc(X,Y,2,0,7); p.fill('#fbe6b4','#241206',2)
    for a,r,n,st in ((222,22,11,BRONZE),(248,14,9,STEEL),(318,24,12,BRONZE),(290,13,8,STEEL),(168,15,9,STEEL),(12,15,9,STEEL)): place(p,a,103,lambda r=r,n=n,st=st: cog(p,r,n,st),False)
    def gauge(): x.arc(0,0,23,0,7); p.fill(p.lin((-20,-20),(20,20),*BRONZE),'#0c0604',3); x.arc(0,0,17.5,0,7); p.fill(p.rad(0,0,18,(0,'#f8f0d8'),(1,'#b8a47c')),'#241206',2); [p.fine([(math.cos(R(a))*12,math.sin(R(a))*12),(math.cos(R(a))*16,math.sin(R(a))*16)],1.5,'#241206' if a<330 else '#c01c14',1) for a in range(180,361,22)]; p.fine([(0,3),(9,-10)],2.4,'#c01c14',1); x.arc(0,3,3,0,7); p.fill('#241206')
    place(p,90,103,gauge,False,1); return p
def gnome_tip():
    p,t=P(),P(); x=p.x; x.save(); x.translate(128,36); cog(p,34,12,BRONZE,.5); x.restore(); x.rectangle(106,62,44,22); p.fill(p.lin((106,0),(150,0),*STEEL),'#080808',3); p.poly([(106,84),(150,84),(128,252)]); p.fill(p.lin((104,0),(152,0),*STEEL),'#080808',3)
    for i in range(7): y=92+i*21; w=21*(1-(y-84)/168); x.move_to(128-w-5,y); x.curve_to(128-w*.3,y+12,128+w*.3,y+14,128+w+4,y+6); x.set_line_width(5.4*(1-i*.08)); x.set_source_rgb(*col('#0c0c10')); x.stroke(); x.move_to(128-w-4,y-1); x.curve_to(128-w*.3,y+10,128+w*.3,y+12,128+w+3,y+4); x.set_line_width(2.6); x.set_source_rgb(*col('#e0e8f0')); x.stroke()
    t.x.arc(128,36,11,0,7); t.fill('#ffffff'); t.x.rectangle(110,70,36,5); t.fill('#ffffff'); return t,p
IR=((0,'#a8a0a0'),(.25,'#5a5254'),(.55,'#221e20'),(.8,'#484042'),(1,'#080608'))
def tusk(p,L,w,c1='#efe2c4',c2='#6a5636',bend=14):
    x=p.x; x.move_to(-w/2,0); x.curve_to(-w*.6,-L*.45,bend*.2-w*.3,-L*.8,bend,-L); x.curve_to(bend*.6+w*.5,-L*.7,w*.7,-L*.4,w/2,0); x.close_path(); p.fill(p.lin((-w/2,0),(w/2,0),(0,c1),(1,c2)),'#0c0806',2.6); [p.fine([(-w*.4,-4-i*4),(w*.4,-5-i*4)],1,'#5a4426',.6) for i in range(3)]
def orc():
    p=P(); x=p.x; random.seed(14); ringband(p,101,17,IR)
    for a in range(8,360,24): place(p,a,108,lambda: (p.poly([(-7,2),(random.uniform(-3,3),-random.uniform(15,23)),(7,2)]),p.fill(p.lin((-6,0),(6,0),*IR),'#040304',2.6)))
    for a in range(20,380,40): place(p,a,101,lambda: [(p.poly([(-9+i*5,-11),(-5+i*5,-11),(-3+i*5,11),(-7+i*5,11)]),p.fill(p.lin((0,-11),(0,11),(0,'#a02c1c'),(.5,'#6a140e'),(1,'#2a0604')),'#0c0404',2)) for i in range(4)])
    for a,b in ((236,1),(304,-1)):
        X,Y=at(a,104); x.save(); x.translate(X,Y); x.scale(b,1); x.rotate(R(-34)); tusk(p,48,17,bend=20); x.restore()
    def boss(): p.poly([(math.cos(R(i*22.5))*(26 if i%2 else 17),math.sin(R(i*22.5))*(26 if i%2 else 17)) for i in range(16)]); p.fill(p.lin((-20,-20),(20,20),*IR),'#040304',3); x.arc(0,0,11,0,7); p.fill(p.rad(0,0,11,(0,'#ff6a3a'),(.5,'#a01c10'),(1,'#2a0404'),fx=-3,fy=-4),'#040304',3)
    place(p,90,102,boss,False,1); place(p,270,103,boss,False,.8); return p
def orc_tip():
    p,t=P(),P(); x=p.x; q=[(128,252),(150,196),(144,190),(166,142),(158,138),(172,72),(150,58),(106,58),(84,72),(98,138),(90,142),(112,190),(106,196)]; p.poly(q); p.fill(p.lin((84,60),(172,200),*IR),'#040304',3.4); p.poly([(128,252),(106,196),(112,190),(90,142),(98,138),(84,72),(106,58),(128,58)]); x.set_source_rgba(1,.95,.9,.14); x.fill(); p.fine([(86,76),(100,136),(93,143),(114,190),(108,197),(126,240)],1.8,'#e8dcd8',.85)
    x.rectangle(92,40,72,22); p.fill(p.lin((0,40),(0,62),(0,'#a02c1c'),(1,'#2a0604')),'#0c0404',3); [p.fine([(u,40),(u+7,62)],2,'#e8b87a',.8) for u in range(96,160,11)]
    for b in (-1,1): x.save(); x.translate(128+b*34,46); x.scale(b,1); x.rotate(R(30)); tusk(p,42,15,bend=12); x.restore()
    for q in ([(128,78),(128,206)],[(112,92),(128,112),(144,92)],[(114,126),(128,144),(142,126)],[(118,160),(128,174),(138,160)]): t.fine(q,4.2,'#ffffff',1)
    return t,p
def bonep(p,L,w):
    x=p.x; x.rectangle(-L/2,-w/2,L,w); p.fill(p.lin((0,-w/2),(0,w/2),(0,'#f0e6d0'),(1,'#6e6048')),'#0c0806',2.4)
    for s in (-1,1):
        for v in (-1,1): x.arc(s*L/2,v*w*.48,w*.62,0,7); p.fill(p.rad(s*L/2,v*w*.48,w*.62,(0,'#f0e6d0'),(1,'#8a7a5c'),fx=s*L/2-1,fy=v*w*.48-2),'#0c0806',2)
    x.rectangle(-L/2,-w*.42,L,w*.84); p.fill(p.lin((0,-w/2),(0,w/2),(0,'#efe5ce'),(1,'#75674e')))
def undead():
    p=P(); x=p.x; random.seed(16); loop(p,101,5,'#4a4440','#12100e',3)
    for i in range(12): a=i*30+15; place(p,a,101+random.uniform(-2,2),lambda: (x.rotate(random.uniform(-.16,.16)),bonep(p,43,8.5)))
    for a in range(0,360,30):
        if a in (90,270): continue
        place(p,a,101,lambda: [p.fine([(-9+i*3.6,-10),(-6+i*3.6,10)],2.4,'#6a7050' if i%2 else '#3a4030',1) for i in range(6)])
    for a in (28,64,150,205,338): X,Y=at(a,106); L=random.uniform(14,30); x.move_to(X-6,Y); x.curve_to(X-4,Y+L*.5,X-4,Y+L,X,Y+L); x.curve_to(X+4,Y+L,X+4,Y+L*.5,X+6,Y); x.close_path(); p.fill(p.lin((0,Y),(0,Y+L),(0,'#d8ff5a'),(1,'#3f8a14')),'#0c1c04',2.2)
    X,Y=at(270,104); p.glow(X,Y,40,'#9aff3a',.35); skull(p,X,Y,1.35); 
    for q in (-1,1): x.arc(X+q*10,Y+3,3.4,0,7); p.fill('#c8ff4a')
    X,Y=at(90,103); x.save(); x.translate(X,Y); x.rotate(R(32)); bonep(p,50,9); x.rotate(R(-64)); bonep(p,50,9); x.restore(); skull(p,X,Y,1.0); return p
def tauren():
    p=P(); x=p.x; random.seed(18); ringband(p,101,12,((0,'#b8845a'),(.5,'#6e4526'),(1,'#25130a')))
    for a in range(0,360,6): place(p,a,101,lambda: p.fine([(-1,-6),(1.5,6)],1.1,'#1a0c06' if a%12 else '#f0d0a0',.5))
    for a in range(30,390,60): place(p,a,101,lambda: [p.fine([(-13+i*3.4,-9),(-10+i*3.4,9)],3,('#d8c09a','#8a5a34')[i%2],1) for i in range(8)])
    for i in range(12): X,Y=at(i*30,94); X2,Y2=at(i*30+60,94); p.fine([(X,Y),(X2,Y2)],1.1,'#e8dcc0',.40)
    for a,cc in ((0,'#3ab8b0'),(180,'#3ab8b0'),(60,'#c8402a'),(120,'#c8402a')): place(p,a,101,lambda cc=cc: (x.arc(0,0,8,0,7),p.fill(p.rad(0,0,8,(0,col(cc,1.6)),(1,col(cc,.5)),fx=-2,fy=-3),'#0c0806',3)))
    for a,L in ((90,46),(72,38),(108,38)):
        X,Y=at(a,103); p.fine([(X,Y),(X,Y+7)],2,'#d8c09a',1); p.leaf(X,Y+6,180+(90-a)*.7,L,17,'#f2e8d4','#7a6448'); p.leaf(X+(90-a)*-.12*0,Y+6+L*.55,180+(90-a)*.7,L*.45,13,'#5a3a28','#1c0e08',False)
    for b in (-1,1):
        X,Y=at(270,103); x.save(); x.translate(X+b*13,Y-2); x.scale(b,1); x.move_to(0,-8); x.curve_to(30,-6,42,-20,38,-38); x.curve_to(54,-16,42,14,0,10); x.close_path(); p.fill(p.lin((0,0),(44,-24),(0,'#5a4636'),(.55,'#d8c4a0'),(1,'#fff6e2')),'#0c0806',3); x.restore()
    place(p,270,103,lambda: (x.arc(0,0,16,0,7),p.fill(p.lin((-14,-14),(14,14),(0,'#b8845a'),(1,'#3a2010')),'#0c0806',3),p.poly([(0,-9),(8,0),(0,9),(-8,0)]),p.fill('#3ab8b0','#0a2a2a',2)),False); return p
def tauren_tip():
    p,t=P(),P(); x=p.x
    for a,L,X in ((168,120,142),(192,120,114)): p.leaf(X,70,a,L,34,'#c89a6a','#4a2c18'); p.leaf(X+(9 if a<180 else -9)*1.2,70+L*.52,a,L*.5,28,'#3a2418','#120a06',False)
    p.leaf(128,64,180,186,44,'#fbf4e4','#8a7456'); p.leaf(128,160,180,92,36,'#4a2c1c','#160a06',False); p.fine([(128,64),(128,240)],2.4,'#fff6e2',.9)
    for y,cc,r in ((18,'#c8402a',11),(38,'#3ab8b0',13),(60,'#d8a04a',12)): x.arc(128,y,r,0,7); p.fill(p.rad(128,y,r,(0,col(cc,1.6)),(1,col(cc,.45)),fx=124,fy=y-4),'#0c0806',3)
    t.x.arc(128,38,7,0,7); t.fill('#ffffff'); t.fine([(128,80),(128,232)],2.6,'#ffffff',.85); return t,p
def mask(p):
    x=p.x; x.move_to(-20,-24); x.curve_to(-26,2,-15,24,0,32); x.curve_to(15,24,26,2,20,-24); x.curve_to(8,-31,-8,-31,-20,-24); x.close_path(); p.fill(p.lin((-20,-26),(18,30),(0,'#c88a4a'),(.5,'#8a5024'),(1,'#2e160a')),'#0c0604',3)
    for q in (-1,1): p.poly([(q*4,-6),(q*15,-12),(q*13,-2)]); p.fill('#ffd84a','#120604',2.4); p.fine([(q*18,2),(q*8,8)],2.6,'#3ab8a8',1); p.fine([(q*16,8),(q*8,13)],2.6,'#e8dcc0',1)
    p.poly([(0,-10),(5,6),(-5,6)]); p.fill('#5a3014','#120604',2); p.poly([(-10,16),(10,16),(6,23),(-6,23)]); p.fill('#120604'); [p.fine([(u,16),(u,20)],2,'#f0e2c4',1) for u in (-6,-2,2,6)]; [p.fine([(u,-27),(u*1.5,-40)],4,cc,1) for u,cc in ((-14,'#d8502a'),(-5,'#e8a03a'),(5,'#3ab8a8'),(14,'#d8502a'))]
def troll():
    p=P(); x=p.x; random.seed(20); ringband(p,101,13,((0,'#c8a868'),(.5,'#7a5a2c'),(1,'#2a1a0a')))
    for a in range(0,360,20): place(p,a,101,lambda: (x.rectangle(-2.6,-8.5,5.2,17),p.fill(p.lin((0,-8),(0,8),(0,'#e8cc8c'),(1,'#5a3e1a')),'#120a04',2)))
    for a in range(10,370,40): place(p,a,101,lambda: [p.fine([(-10+i*4,-10),(-6+i*4,10)],2.8,('#3ab8a8','#d8602a','#e8dcc0')[i%3],1) for i in range(6)])
    for a in range(30,390,40):
        if a in (90,270): continue
        place(p,a,107,lambda: (x.rotate(R(random.uniform(-14,14))),tusk(p,random.uniform(18,25),10,bend=random.choice((-7,7)))))
    X,Y=at(90,96); 
    for b in (-1,1): x.save(); x.translate(X+b*18,Y+12); x.scale(b,1); x.rotate(R(38)); tusk(p,50,15,bend=-22); x.restore()
    place(p,90,99,lambda: mask(p),False,1.0); place(p,270,101,lambda: mask(p),False,.86); return p
def troll_tip():
    p,t=P(),P(); x=p.x; x.rectangle(121,6,14,60); p.fill(p.lin((121,0),(135,0),(0,'#c8a868'),(1,'#3a240e')),'#120a04',3)
    q=[(128,252),(152,176),(144,168),(160,112),(142,72),(114,72),(96,112),(112,168),(104,176)]; p.poly(q); p.fill(p.lin((96,72),(160,220),(0,'#f4e8ca'),(.5,'#b89a68'),(1,'#5a4424')),'#0c0806',3.2); random.seed(3); [p.fine([(random.uniform(108,148),y),(random.uniform(112,144),y+14)],1,'#5a4424',.6) for y in range(84,200,8)]
    for i,cc in enumerate(('#3ab8a8','#d8602a','#e8dcc0','#3ab8a8')): p.fine([(108,58+i*6),(148,63+i*6)],5,cc,1)
    for b,cc in ((-1,'#d8502a'),(1,'#3ab8a8')): p.leaf(128+b*16,66,180-b*38,62,17,cc,'#1c0e08')
    for q in ([(128,96),(128,214)],[(114,110),(128,126),(142,110)],[(116,146),(128,160),(140,146)]): t.fine(q,3.8,'#ffffff',1)
    return t,p
RACES=dict(human=(human,human_tip,'Humain','paint'),dwarf=(dwarf,dwarf_tip,'Nain','gold'),nelf=(nelf,nelf_tip,'Elfe de la nuit','arcane'),gnome=(gnome,gnome_tip,'Gnome','gold'),orc=(orc,orc_tip,'Orc','dusk'),undead=(undead,bone_tip,'Mort-vivant','abyss'),tauren=(tauren,tauren_tip,'Tauren','ink'),troll=(troll,troll_tip,'Troll','dusk'))
def small(f):
    P0=P.__init__
    def i(self): P0(self); self.x.translate(128,128); self.x.scale(.84,.84); self.x.translate(-128,-128)
    P.__init__=i
    try: return f()
    finally: P.__init__=P0

STYLES=dict(paint=lambda n: draw(n),gold=lambda n: styleB(n,128),arcane=lambda n: styleC(n,128),ink=lambda n: styleD(n,128),dusk=lambda n: dusk(n,128),abyss=lambda n: abyss(n,128))
FESTS=dict(xmas=xmas,hallow=hallow,dead=dead,brew=brew,fire=fire,noble=noble,love=love,lunar=lunar)
TIPS=dict(dagger=dagger,talon=talon,xmas=xmas_tip,bone=bone_tip,wheat=wheat_tip,fire=fire_tip,feather=feather_tip,heart=heart_tip,tassel=tassel_tip)
MOTES=dict(flake=flake,bat=batp,petal=petal,bubble=bubble)
def tex(im): return im if isinstance(im,Image.Image) else plain(im,128)
def make(keep):
    for s,f in STYLES.items():
        for n in D: blp(f(n),'nodes/%s/%s'%(s,n))
    keep('thorns',plain(thorns())); keep('ember',ember().resize((128,128),Image.LANCZOS))
    for n,f in FESTS.items(): blp(plain(small(f),256),'deco_'+n)
    for n,v in RACES.items(): blp(plain(small(v[0]),256),'deco_'+n); (v[1] is not bone_tip) and TIPS.setdefault(n,v[1])
    for n,f in TIPS.items(): t,g=f(); blp(plain(g),'tip_'+n); blp(plain(t),'tip_'+n+'_tint')
    for n,f in MOTES.items(): keep('mote_'+n,plain(f(),32))
