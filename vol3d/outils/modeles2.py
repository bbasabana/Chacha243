# Arbres, bateaux, aéroport, objets à attraper
import sys; from extrait import *; import numpy as np, re, math
from PIL import Image,ImageDraw,ImageFilter
import forme as Fm; from forme import T,Rx,Ry,Rz,Sc,cat,grid,M,quad,smin,smax,cap,ell,Gr,nets,nrm
import kinshasa as K; from kinshasa import txt,FN,FB,dz,dx,tour4
box=Fm.box; cyl=Fm.cyl; tube=Fm.tube; rev=Fm.rev; ball=Fm.ball; rng=np.random.default_rng(11); QUOI=set(sys.argv[2:]); veut=lambda n:not QUOI or n in QUOI
class It(Sc_):
    def mat(s,*a,**k): return super().mat(*a,**k)
def out(nom,parts,sc): sc.parts.append(parts); ecrire(sc,len(sc.parts)-1,nom)
# ---- feuillages ----
def feuilles(kind):
    im=Image.new("RGBA",(512,512),(40,70,22,0)); d=ImageDraw.Draw(im); r=np.random.default_rng(5)
    if kind=="bouquet":
        for k in range(620):
            a=r.uniform(0,2*np.pi); q=230*math.sqrt(r.random()); x,y=256+q*math.cos(a),256+q*math.sin(a)*.9; l=r.uniform(26,46); w=l*.34; b=r.uniform(0,2*np.pi); t=r.uniform(.55,1.25)*(1.15-.35*(y/512)); c=(int(62*t),int(104*t),int(30*t),255); u=np.array([math.cos(b),math.sin(b)]); v=np.array([-u[1],u[0]]); P=[(x-u[0]*l/2,y-u[1]*l/2),(x-u[0]*l*.1+v[0]*w/2,y-u[1]*l*.1+v[1]*w/2),(x+u[0]*l/2,y+u[1]*l/2),(x-u[0]*l*.1-v[0]*w/2,y-u[1]*l*.1-v[1]*w/2)]; d.polygon([tuple(p) for p in P],fill=c); d.line((P[0],P[2]),fill=(int(92*t),int(136*t),int(52*t),255),width=2)
    else:
        for k in range(74):
            x=20+k*6.4; q=k/74; L=170*math.sin(math.pi*min(1,.18+q*.86))**.7
            for s in(1,-1): t=r.uniform(.75,1.2); d.polygon([(x,256-s*3),(x+9,256-s*3),(x+62+L*.32,256+s*L),(x+56+L*.32,256+s*L)],fill=(int(64*t),int(106*t),int(34*t),255))
        d.line((0,256,500,256),fill=(120,130,60,255),width=7)
    return im
def carte(c,u,v,n): c,u,v=map(np.asarray,(c,u,v)); return M([c-u-v,c+u-v,c+u+v,c-u+v],[[0,1,2],[0,2,3]],np.tile(n,(4,1)),[(0,1),(1,1),(1,0),(0,0)])
if veut("arbres"):
    for nom,h,R,nb,sd in(("arbre1",9.,3.6,40,1),("arbre2",12.,4.6,52,2),("manguier",7.5,4.4,54,3)):
        sc=Sc_(); r=np.random.default_rng(sd); tr=sc.mat((.17,.125,.085),.95); fe=sc.mat((1,1,1),.8,tex=sc.texture(feuilles("bouquet")),kind=9); c0=np.array([0,h*.66,0]); P=[(tube([(0,0,0),(.1,h*.25,.05),(-.05,h*.5,0),(0,h*.72,0)],[.26,.2,.16,.08],6),tr)]+[(tube([(0,h*.38,0),(R*.45*math.cos(a),h*.6,R*.45*math.sin(a))],[.12,.05],4),tr) for a in(.4,2.4,4.5)]; q=[]
        for k in range(nb):
            y=1-2*(k+.5)/nb; a=k*2.39996; s=math.sqrt(1-y*y); n=np.array([s*math.cos(a),y,s*math.sin(a)]); c=c0+n*np.array([R,h*.30,R])*r.uniform(.62,.95); u=nrm(np.cross(n+r.normal(0,.35,3),[0,1,.01])).astype(float); v=nrm(np.cross(u,n+r.normal(0,.3,3))).astype(float); g=r.uniform(1.0,1.5)*R/3.6; q.append(carte(c,u*g,v*g*.9,nrm(n*np.array([1,1,1])+np.array([0,.35,0]))))
        out(nom,P+[(cat(*q),fe)],sc)
    sc=Sc_(); tr=sc.mat((.24,.20,.15),.95); fe=sc.mat((1,1,1),.7,tex=sc.texture(feuilles("palme")),kind=9); h=9.5; q=[]
    for k in range(15):
        a=k*2.39996; e=.75-.085*k; L=3.6; pts=[np.array([math.cos(a)*L*t*math.cos(e*(1-t)),h+L*t*math.sin(e)-2.6*t*t,math.sin(a)*L*t*math.cos(e*(1-t))]) for t in np.linspace(0,1,5)]; w=np.array([-math.sin(a),0,math.cos(a)])*.95; G=np.array([[p-w+[0,-.25,0],p,p+w+[0,-.25,0]] for p in pts]); uv=np.stack(np.meshgrid(np.linspace(0,1,5),[0,.5,1],indexing="ij"),-1); q.append(grid(G,uv))
    out("palmier",[(tube([(0,0,0),(.35,h*.4,0),(.15,h*.8,0),(0,h,0)],[.22,.16,.14,.12],7),tr),(cat(*q),fe)],sc)
# ---- fleuve ----
def coque(L,l,h,tirant=.3,relev=.9,n=22,m=9,plat=.55): # coque ouverte, proue et poupe relevées
    X=np.linspace(-1,1,n); G=[]
    for x in X: w=l/2*(1-abs(x)**3.2)**.75+.02; y=relev*abs(x)**4; s=np.linspace(-1,1,m); G.append(np.stack([np.full(m,x*L/2),y-tirant+(h+tirant)*np.abs(s)**(1/plat*1.6),w*np.sign(s)*np.abs(s)**.6],1))
    return grid(np.array(G))
def deux(m): return cat(m,M(m.p-m.n*.03,m.f[:,::-1],-m.n,m.uv))
if veut("bateaux"):
    sc=Sc_(); bo=sc.mat((.20,.115,.06),.8); pe=sc.mat((.10,.055,.035),.6); ch=sc.mat((.62,.10,.06),.9); ja=sc.mat((.75,.52,.06),.9); fil=sc.mat((.10,.32,.40),.95)
    def pagayeur(x,c): return [(cat(ball(.12,10).mv(x,1.62,0),tube([(x+.05,1.35,.2),(x+.35,1.12,.3),(x+.5,1.35,.35)],.045,5),tube([(x+.05,1.35,-.2),(x+.35,.95,.25),(x+.5,.9,.35)],.045,5)),pe),(cat(rev([(0,.10),(.25,.19),(.5,.21),(.62,.09)],10).t(T(x,.88,0)@Rz(90))),c),(tube([(x+.55,1.75,.35),(x+.5,-.1,.5)],.022,4),bo)]
    out("pirogue",[(deux(coque(7.2,1.0,.45)),bo),(box(.7,.04,.7,0,1.5,.32,0),bo),(box(.7,.04,.7,0,-1.6,.32,0),bo),(cat(*[ell_ for ell_ in(ball(.42,8).mv(.2,.35,0),ball(.36,8).mv(-.4,.32,.1))]),fil)]+pagayeur(-2.1,ch)+pagayeur(2.0,ja),sc)
    sc=Sc_(); c1=sc.mat((.045,.24,.42),.6); c2=sc.mat((.80,.78,.70),.7); bo=sc.mat((.26,.16,.09),.85); ba=sc.mat((.05,.22,.50),.9); sa=[sc.mat(c,.95) for c in((.62,.56,.44),(.70,.66,.58),(.45,.12,.08),(.72,.55,.10))]; pe=sc.mat((.10,.055,.035),.6); hab=[sc.mat(c,.9) for c in((.70,.16,.05),(.06,.30,.42),(.75,.60,.12),(.55,.10,.32),(.82,.80,.76))]; P=[(deux(coque(17,3.6,1.5,.5,.8)),c1),(box(13,.08,2.9,0,0,.55,0),bo),(cat(*[tube([(x,.5,s*1.45),(x,3.1,s*1.45)],.05,4) for x in np.linspace(-5.5,3.5,5) for s in(1,-1)]),c2)]
    a=np.linspace(-1,1,9); P.append((deux(grid(np.array([np.stack([np.full(9,x),3.1+.45*(1-a*a),a*1.65],1) for x in np.linspace(-6,4,9)]))),ba))
    for k in range(34): P.append((ball(.34,7).t(T(rng.uniform(-5.4,4.6),.85+.42*rng.integers(0,3),rng.uniform(-1.1,1.1))@Sc(1.25,.62,.85)),sa[k%4]))
    for k in range(12): x,z=rng.uniform(-6,6.2),rng.uniform(-1.2,1.2); y=1.3 if x<4.2 else .55; P+=[(ball(.115,9).mv(x,y+.92,z),pe),(rev([(0,.17),(.3,.20),(.6,.21),(.78,.08)],9).t(T(x,y,z)@Rz(90)),hab[k%5])]
    P.append((dz(1,-.2,1.0,1.86,3.2,.55),sc.mat((1,1,1),.6,tex=sc.texture((lambda i:(txt(ImageDraw.Draw(i),(256,44),"MAMAN MOBOKOLI",60,(250,214,30),FN,larg=490),i)[1])(Image.new("RGB",(512,88),(11,62,107))))))); out("baleiniere",P,sc)
    sc=Sc_(); ac=sc.mat((.30,.085,.045),.75); bl=sc.mat((.72,.72,.69),.6); cab=sc.mat((.035,.25,.50),.6); vi=sc.mat((.015,.018,.02),.05); con=[sc.mat(c,.7) for c in((.50,.10,.05),(.05,.22,.42),(.55,.38,.05),(.12,.32,.16))]; P=[(cat(box(30,2.0,8.4,0,-3,.4,0),box(4,1.5,8,0,13.6,.75,0)),ac),(box(29,.12,8,0,-3,1.45,0),bl)]+[(box(6,2.5,2.4,0,-14+6.4*i,2.75+2.55*k,-2.6+2.6*j),con[(i+j*2+k)%4]) for i in range(4) for j in range(3) for k in range(2) if rng.random()<.8]
    P+=[(cat(box(6,3,6,0,-21.5,1.4,0),box(5,2.6,5.2,0,-21.6,4.2,0),box(3.4,2.3,4.4,0,-21,6.7,0),box(5.6,.18,6,0,-21.4,5.6,0)),bl),(box(6.2,1.0,6.2,0,-21.5,.3,0),cab),(cat(box(3.46,1.0,3.9,0,-21,7.0,0),box(2.8,1.0,4.46,0,-21,7.0,0),box(5.06,.8,4.4,0,-21.6,4.5,0)),vi),(cyl(.35,2.6,10).mv(-23,6,0),cab)]; out("barge",P,sc)
    sc=Sc_(); v=sc.mat((.10,.21,.045),.8); f=sc.mat((.42,.30,.55),.8); out("jacinthe",[(cat(*[ball(rng.uniform(.5,1.3),7).t(T(rng.normal(0,2.6),.02,rng.normal(0,1.6))@Sc(1,.22,1)) for _ in range(26)]),v),(cat(*[ball(.12,5).mv(rng.normal(0,2),.3,rng.normal(0,1.3)) for _ in range(14)]),f)],sc)
# ---- aéroport ----
if veut("aeroport"):
    sc=Sc_(); B=K.Bat(sc); W=sc.mat((.72,.72,.70),.6); im=Image.new("RGB",(2048,128),(0,96,205)); txt(ImageDraw.Draw(im),(1024,66),"KINSHASA  ·  AÉROPORT INTERNATIONAL DE N'DJILI",92,(255,255,255),FN,larg=1980); en=sc.mat((1,1,1),.5,tex=sc.texture(im)); L=150; ver=sc.mat((.02,.09,.16),.06,coat=1)
    vit=[]; 
    for x in np.arange(-L/2,L/2+.1,5): vit.append(box(.28,12,.4,0,x,7,17.1))
    for y in(4.4,8.2,12.6): vit.append(box(L,.22,.4,0,0,y,17.1))
    out("aerogare",[(cat(*tour4(L,34,0,14)),ver),(cat(box(L+14,1.5,50,0,0,15,4),*[box(1.0,14,1.0,0,x,7,23) for x in np.arange(-L/2,L/2+1,15)]),W),(cat(*vit),B.alu),(dz(1,0,18.2,23,86,5.4),en),(box(88,.6,.6,0,0,15.9,22.9),B.acier)],sc)
    sc=Sc_(); W=sc.mat((.74,.74,.72),.6); Bv=sc.mat((.02,.09,.16),.06,coat=1); R=sc.mat((.60,.03,.03),.6); out("tour",[(cat(cyl(3.6,30,14,2.9),cyl(6.4,1.6,16).mv(0,30,0),cyl(6.4,.9,16).mv(0,35.6,0),cyl(.14,8,6).mv(0,36.5,0)),W),(cyl(5.0,4.0,16,5.9).mv(0,31.6,0),Bv),(cyl(3.05,1.6,14,3.0).mv(0,26.5,0),R)],sc)
    # escalier d'embarquement sur camion
    sc=Sc_(); W=sc.mat((.78,.79,.80),.4,coat=.6); G=sc.mat((.30,.31,.33),.7); Pn=sc.mat((.017,.017,.017),.85); Bl=sc.mat((.02,.20,.62),.35,coat=.8); Vi=sc.mat((.010,.012,.014),.05); n=14; H=3.15; P=[]; Lz=4.6
    for i in range(n): P.append((box(.36,.05,1.5,0,-Lz+(i+.5)*Lz/n,(i+1)*H/n-.03,0),G)); P.append((box(.04,H/n,1.5,0,-Lz+i*Lz/n+.0,(i+.5)*H/n,0),W))
    P.append((box(1.5,.08,1.7,0,.72,H-.02,0),G))
    for s in(1,-1): P+=[(tube([(-Lz,1.0,s*.80),(0,H+1.0,s*.80),(1.4,H+1.0,s*.80)],.035,5),W),(tube([(-Lz,.55,s*.80),(0,H+.55,s*.80),(1.4,H+.55,s*.80)],.02,4),W),(cat(*[tube([(-Lz+k*Lz/6,k*H/6,s*.80),(-Lz+k*Lz/6,k*H/6+1.0,s*.80)],.02,4) for k in range(7)],*[tube([(x,H,s*.80),(x,H+1.,s*.80)],.02,4) for x in(.7,1.4)]),W),(M([[-Lz,-.02,s*.78],[0,H-.02,s*.78],[0,H-.4,s*.78],[-Lz+.4,-.02,s*.78]],[[0,1,2],[0,2,3]]),Bl),(M([[-Lz,-.02,s*.779],[0,H-.02,s*.779],[0,H-.4,s*.779],[-Lz+.4,-.02,s*.779]],[[0,2,1],[0,3,2]]),Bl)]
    P+=[(box(4.6,.35,1.9,0,-1.2,.62,0),Bl),(box(1.5,1.3,.62,0,.6,1.3,-1.25),W),(box(1.1,.5,.64,0,.75,1.62,-1.26),Vi),(cat(tube([(.2,.8,.6),(.3,H-.2,.6)],.07,5),tube([(.2,.8,-.6),(.3,H-.2,-.6)],.07,5)),G)]+[(cyl(.38,.26,12).t(T(x,.38,s*.95-.13)@Rx(90)),Pn) for x in(-2.7,.6) for s in(1,-1)]; out("escalier",P,sc)
    sc=Sc_(); J=sc.mat((.86,.55,.02),.35,coat=.8); G=sc.mat((.25,.26,.28),.7); Pn=sc.mat((.017,.017,.017),.85); N=sc.mat((.03,.03,.035),.7); r_=lambda x,z,y=.27,R=.27:cyl(R,.18,10).t(T(x,y,z-.09)@Rx(90)); P=[(cat(box(2.2,.55,1.2,0,0,.62,0),box(.8,.35,1.2,0,.7,1.0,0)),J),(box(.5,.5,.9,0,-.3,1.05,0),N)]+[(r_(x,z,.32,.32),Pn) for x in(-.75,.75) for z in(-.6,.6)]
    co=[sc.mat(c,.6) for c in((.05,.07,.20),(.32,.03,.05),(.03,.03,.035),(.10,.28,.30),(.42,.26,.10),(.20,.21,.23))]; al=sc.mat((.6,.61,.63),.4,metal=.8)
    for k in range(3):
        x0=-3.4-3.3*k; P+=[(box(2.7,.10,1.5,0,x0,.55,0),G),(tube([(x0+1.35,.5,0),(x0+2.2,.45,0)],.04,4),G),(cat(*[tube([(x0+a,.55,b),(x0+a,1.75,b)],.03,4) for a in(-1.3,1.3) for b in(-.72,.72)]),G),(box(2.75,.05,1.55,0,x0,1.78,0),J)]+[(r_(x0+a,b),Pn) for a in(-.9,.9) for b in(-.65,.65)]
        for i in range(4):
            for j in range(2):
                for q in range(2):
                    if rng.random()<.86: w,h,l=rng.uniform(.38,.5),rng.uniform(.42,.5),rng.uniform(.55,.66); X,Y,Z=x0-.95+.62*i,.60+h/2+.52*q,-.34+.68*j; m=co[int(rng.integers(6))]; P+=[(box(w,h,l,0,X,Y,Z),m),(box(w+.01,.02,l*.8,0,X,Y+h*.18,Z),al),(box(w+.01,.02,l*.8,0,X,Y-h*.18,Z),al)]
    out("bagages",P,sc)
    sc=Sc_(); im=Image.new("RGB",(600,400),(0,122,255)); d=ImageDraw.Draw(im); d.polygon([(0,400),(0,300),(450,0),(600,0),(600,100),(150,400)],fill=(247,214,24)); d.polygon([(0,400),(0,330),(495,0),(600,0),(600,70),(105,400)],fill=(206,16,33)); a=np.radians(-90+36*np.arange(10)); r=np.where(np.arange(10)%2==0,72,29); d.polygon([(110+r[i]*np.cos(a[i]),100+r[i]*np.sin(a[i])) for i in range(10)],fill=(247,214,24)); Dt=sc.mat((1,1,1),.8,tex=sc.texture(im)); al=sc.mat((.7,.7,.72),.4,metal=.7); U,Vv=np.meshgrid(np.linspace(0,1,14),np.linspace(0,1,5),indexing="ij"); m=grid(np.stack([U*4.5,3*(1-Vv)-.25*U**2,.38*U*np.sin(U*8.5)],-1),np.stack([U,Vv],-1)); out("drapeau",[(cat(m,M(m.p,m.f[:,::-1],-m.n,m.uv)).mv(0,7.2,0),Dt),(cyl(.08,10.4,8,.05),al)],sc)
# ---- à attraper, à éviter ----
if veut("objets"):
    src=open(F3+"/bande.py").read(); src=src[src.index("def extr("):src.index("AV=lambda")]; from scipy.interpolate import PchipInterpolator as PI
    ns={}; exec("from forme import *; from kinshasa import *; from PIL import Image,ImageDraw; import numpy as np",ns); ns["box"]=Fm.box; ns["flat"]=Fm.flat; exec(src,ns)
    for nom,f in(("chasseur","chasseur"),("etoile","etoile_"),("bidon","bidon")):
        sc=Sc_(); ns["sc"]=sc; r=ns[f]()
        if nom=="etoile": out(nom,[(r,sc.mat((.98,.70,.05),.2,coat=1))],sc)
        else: ecrire(sc,r,nom)
