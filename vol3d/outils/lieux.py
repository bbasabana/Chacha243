# Les grands lieux d'après les photos : le stade des Martyrs et l'Arena de Kinshasa en chantier.
# python3 lieux.py <sortie> [noms…]
import sys,os,numpy as np; ICI=os.path.dirname(os.path.abspath(__file__)); _a=list(sys.argv); s_=open(ICI+"/cite.py").read().split("if __name__")[0]; sys.argv=sys.argv[:2]; __file__=ICI+"/cite.py"; exec(s_)
from PIL import Image,ImageDraw,ImageFont,ImageFilter
SOR=_a[1]; NOMS=_a[2:]; POL="/System/Library/Fonts/Supplemental/Arial Bold.ttf"; BET=(.80,.77,.69); CRE=(.90,.86,.72)
def ovale(a,b,t,e=2.35): c,s=np.cos(t),np.sin(t); return np.sign(c)*np.abs(c)**(2/e)*a,np.sign(s)*np.abs(s)**(2/e)*b
class T:  # une surface peinte
    def __init__(s): s.p=[];s.n=[];s.u=[];s.f=[];s.k=0
    def bande(s,a0,b0,y0,a1,b1,y1,u0,u1,v0,v1,vers=1,n=96,t0=0,t1=2*pi,e=2.35):
        t=np.linspace(t0,t1,n+1); x0,z0=ovale(a0,b0,t,e); x1,z1=ovale(a1,b1,t,e); P=np.stack([np.stack([x0,0*t+y0,z0],1),np.stack([x1,0*t+y1,z1],1)],1); N=np.cross(P[:,1]-P[:,0],np.gradient(P[:,0],axis=0)); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9); R=np.stack([np.cos(t),0*t+(.6 if vers>0 else -.9)*-1 if vers<0 else 0*t+.6,np.sin(t)],1); N*=vers*np.sign((N*np.stack([np.cos(t),0*t,np.sin(t)],1)).sum(1).mean() or 1)
        U=np.stack([np.stack([u0+(u1-u0)*np.linspace(0,1,n+1),0*t+v0],1),np.stack([u0+(u1-u0)*np.linspace(0,1,n+1),0*t+v1],1)],1); i=np.arange((n+1)*2).reshape(n+1,2)+s.k; q=np.stack([i[:-1,0],i[1:,0],i[1:,1],i[:-1,1]],1); F=np.concatenate([q[:,[0,1,2]],q[:,[0,2,3]]])
        s.p.append(P.reshape(-1,3)); s.n.append(np.repeat(N,2,0)); s.u.append(U.reshape(-1,2)); s.f.append(F); s.k+=(n+1)*2
    def fini(s): p=np.concatenate(s.p); return p,np.concatenate(s.n),np.tile([1,1,1,0.],(len(p),1)),np.concatenate(s.u),np.concatenate(s.f)
def ecris(nom,m,peints,images):
    parts=dict(corps=m.fini()); parts.update({k:t.fini() for k,t in peints.items()}); print(nom,V.ecrit(nom,parts,dict(images=images)),"Ko")
def plein(m,a,b,y,co,mat="mat",e=2.35,n=72,a0=0,b0=0): t=np.linspace(0,2*pi,n+1); x,z=ovale(a,b,t,e); x0,z0=ovale(a0,b0,t,e) if a0 else (0*t,0*t); m.grille(np.stack([np.stack([x0,0*t+y,z0],1),np.stack([x,0*t+y,z],1)],0),O,mat,co,N=np.tile([0,1.,0],(2,n+1,1)))
def stade():
    m=M(); plein(m,168,136,.05,(.62,.60,.57)); A0,B0=92,62
    # le terrain rayé, la piste d'athlétisme, les lignes
    plein(m,A0,B0,.25,(.64,.27,.20)); plein(m,84,54,.3,(.70,.32,.24)); plein(m,74,45,.36,(.26,.50,.22))
    for i in range(7): sol(m,-52.5+i*15,-52.5+i*15+7.5,-34,34,.48,(.31,.58,.25))
    L=(.94,.95,.92)
    for x0,x1,z0,z1 in((-52,52,-34.3,-33.8),(-52,52,33.8,34.3),(-52.3,-51.8,-34,34),(51.8,52.3,-34,34),(-.25,.25,-34,34),(-52,-36,-20,-19.6),(-52,-36,19.6,20),(-36.3,-35.9,-20,20),(36,52,-20,-19.6),(36,52,19.6,20),(35.9,36.3,-20,20)): sol(m,x0,x1,z0,z1,.6,L)
    t=np.linspace(0,2*pi,33); m.grille(np.stack([np.stack([r*np.cos(t),0*t+.6,r*np.sin(t)],1) for r in(8.9,9.4)],0),O,"mat",L,N=np.tile([0,1.,0],(2,33,1)))
    # l'intérieur : deux étages de gradins peints (sièges rouges, bleus et jaunes), le mur entre les deux
    g=T(); g.bande(A0+1,B0+1,2.0,114,82,12.5,0,1,.49,.02,-1); g.bande(118,86,16.5,138,106,31,0,1,.98,.52,-1)
    anneau2(m,A0+.5,B0+.5,0,A0+1,B0+1,2.1,BET); anneau2(m,114,82,12.5,118,86,16.5,(.38,.38,.40)); 
    # le toit crème, son bord et ses découpes au-dessus de la tribune
    for k in range(32):
        a,b=k/32*2*pi,(k+1)/32*2*pi; r=9 if k in(5,6,7,8,9,10) else 0; quart(m,121-r,89-r,33.2,150,118,36.0,CRE if k%2 else tuple(np.array(CRE)*.965),a,b); quart(m,121-r,89-r,32.4,121-r,89-r,33.2,(.74,.71,.60),a,b); quart(m,121-r,89-r,32.4,150,118,34.6,(.45,.43,.38),a,b,-1)
    # la façade : le bandeau des panneaux, les étages en retrait, la grande jupe de poteaux penchés qui s'évasent
    pan=T(); pan.bande(151,119,26.5,152.5,120.5,36.4,0,1,.98,.02,1)
    anneau2(m,139,107,20,150,118,27,(.70,.62,.44)); anneau2(m,128,96,0,130,98,20,(.36,.36,.37)); anneau2(m,133,101,9.3,133,101,11.4,BET); plein(m,133,101,9.4,(.55,.54,.5),a0=128,b0=96); anneau2(m,136,104,17.6,137,105,20.2,BET); plein(m,136,104,17.7,(.55,.54,.5),a0=128,b0=96)
    n=72
    for k in range(n):
        a=(k+.5)/n*2*pi; x0,z0=ovale(131,99,a); x1,z1=ovale(134,102,a); x2,z2=ovale(142,110,a); x3,z3=ovale(151,119,a); d=np.array([np.cos(a),0,np.sin(a)]); c=np.array([-np.sin(a),0,np.cos(a)])
        for (p0,p1,w,h0,h1) in(((x0,0,z0),(x1,13,z1),.95,1.5,1.7),((x1,13,z1),(x2,21.5,z2),.95,1.7,1.9),((x2,21.5,z2),(x3,28,z3),.9,1.9,1.1)):
            p0=np.array(p0,float); p1=np.array(p1,float)
            for s in(1,-1): m.grille([[p0+c*w/2*s-d*h0,p0+c*w/2*s+d*h0*.2],[p1+c*w/2*s-d*h1,p1+c*w/2*s+d*h1*.2]],O,"mat",BET,N=np.tile(c*s,(2,2,1)))
            m.grille([[p0+c*w/2+d*h0*.2,p0-c*w/2+d*h0*.2],[p1+c*w/2+d*h1*.2,p1-c*w/2+d*h1*.2]],O,"mat",tuple(np.array(BET)*1.06),N=np.tile(d*.8+[0,-.4,0],(2,2,1)))
    for k in range(20):  # les escaliers qui montent vers les portes, et les carrés d'herbe
        a=k/20*2*pi; x,z=ovale(146,114,a); u=np.array([np.cos(a),0,np.sin(a)]); c=np.array([-u[2],0,u[0]]); p=np.array([x,0,z]); q=np.array([ovale(130,98,a)[0],9.4,ovale(130,98,a)[1]])
        m.grille([[p-c*3,p+c*3],[q-c*3,q+c*3]],O,"mat",(.72,.70,.64),N=np.tile([0,1.,0],(2,2,1))); [m.grille([[p+c*3*s,p+c*3*s+[0,-.1,0]],[q+c*3*s,q+c*3*s-[0,9.3,0]]],O,"mat",(.58,.56,.51),N=np.tile(c*s,(2,2,1))) for s in(1,-1)]
        b=a+pi/20; x,z=ovale(153,121,b); m.tour((x,.0,z),[(.12,7),(.14,.01)],O,"mat",(.36,.55,.24),10,axe=(0,1,0))
    for sx in(-1,1):
        for sz in(-1,1): tube(m,(sx*132,0,sz*104),(sx*132,52,sz*104),.8,"metal",(.72,.73,.75),6,.55); m.boite((sx*131,54,sz*103),(8,5.5,1.),O,"emis",(.96,.96,.90))
    # les images : les sièges et les panneaux
    I=Image.new("RGB",(2048,512)); d=ImageDraw.Draw(I); rg=np.random.default_rng(3); C=[(176,34,42),(28,66,160),(28,66,160),(214,170,60),(176,34,42),(60,140,200)]
    for et,(y0,y1,rang) in enumerate(((8,250,14),(266,504,18))):
        for k in range(48):
            for r in range(rang):
                c=np.array(C[(k//2+(r//5)*2+et)%6]); c=c*(.86+.14*((r)%2))*rg.uniform(.93,1.05); x=k*2048/48; y=y0+r*(y1-y0)/rang; d.rectangle([x,y,x+2048/48,y+(y1-y0)/rang],fill=tuple(int(v) for v in np.clip(c,0,255)))
            for q in range(26): x=k*2048/48+rg.uniform(3,40); y=rg.uniform(y0,y1); c=[(240,240,235),(60,40,30),(250,210,60),(30,30,35),(220,60,60)][rg.integers(5)]; d.rectangle([x,y,x+2,y+3],fill=c)
            d.rectangle([k*2048/48-2,y0,k*2048/48+2,y1],fill=(168,162,150))
        for r in range(rang): y=y0+r*(y1-y0)/rang; d.line([0,y,2048,y],fill=(70,62,60),width=1)
    I.save(f"{SOR}/stade_sieges.jpg",quality=86)
    I=Image.new("RGB",(4096,128),(214,40,44)); d=ImageDraw.Draw(I); q=ImageFont.truetype(POL,62); TX=["STADE DES MARTYRS","ALLEZ LES LÉOPARDS","KINSHASA","RD CONGO"]; CO=[(206,30,38),(18,58,150),(206,30,38),(18,58,150)]
    for k in range(12):
        x=k*4096/12; d.rectangle([x,0,x+4096/12,128],fill=(222,214,186)); d.rectangle([x+6,14,x+4096/12-6,112],fill=CO[k%4]); t=TX[k%4]; f=q
        while d.textlength(t,font=f)>300: f=ImageFont.truetype(POL,f.size-2)
        d.text((x+4096/24-d.textlength(t,font=f)/2,62-f.size*.6),t,font=f,fill=(255,255,255))
    I.transpose(Image.FLIP_LEFT_RIGHT).save(f"{SOR}/stade_bande.jpg",quality=88)
    ecris("stade",m,dict(sieges=g,bande=pan),dict(sieges="stade_sieges.jpg",bande="stade_bande.jpg"))
def quart(m,a0,b0,y0,a1,b1,y1,co,t0,t1,vers=1,n=3,mat="mat"):
    t=np.linspace(t0,t1,n+1); x0,z0=ovale(a0,b0,t); x1,z1=ovale(a1,b1,t); P=np.stack([np.stack([x0,0*t+y0,z0],1),np.stack([x1,0*t+y1,z1],1)],1); N=np.cross(P[:,1]-P[:,0],np.gradient(P[:,0],axis=0)); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9); r=np.stack([np.cos(t)*.2,0*t+1,np.sin(t)*.2],1) if abs(y1-y0)<6 and a0!=a1 else np.stack([np.cos(t),0*t,np.sin(t)],1)*(-1 if a0<125 else 1); N*=np.sign((N*r).sum(1).mean() or 1)*vers; m.grille(P,O,mat,co,N=np.stack([N,N],1))
def anneau2(m,a0,b0,y0,a1,b1,y1,co,vers=1,n=96):
    t=np.linspace(0,2*pi,n+1); x0,z0=ovale(a0,b0,t); x1,z1=ovale(a1,b1,t); P=np.stack([np.stack([x0,0*t+y0,z0],1),np.stack([x1,0*t+y1,z1],1)],1); N=np.cross(P[:,1]-P[:,0],np.gradient(P[:,0],axis=0)); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9); N*=vers*np.sign((N*np.stack([np.cos(t),0*t,np.sin(t)],1)).sum(1).mean() or 1); m.grille(P,O,"mat",co,N=np.stack([N,N],1))
def arena():
    m=M(); plein(m,100,92,.05,(.66,.47,.38)); plein(m,82,72,.10,(.70,.52,.42)); a,b=62,52; BE_=(.70,.69,.66)
    f=T(); f.bande(a,b,3.5,a,b,24,0,1,.98,.02,1)                    # la façade : la bâche noire et ses échafaudages blancs
    anneau2(m,a+1.2,b+1.2,24,a+1.6,b+1.6,31.5,BE_); anneau2(m,a+.2,b+.2,0,a+.2,b+.2,3.6,(.60,.58,.55)); plein(m,a+3.5,b+3.5,3.4,(.66,.65,.62),a0=a,b0=b)
    for k in range(64):  # les têtes de poteaux au-dessus du bandeau
        t=k/64*2*pi; x,z=ovale(a+1.7,b+1.7,t); m.boite((x,28.6,z),(1.0,8.6,1.0),O,"mat",(.75,.74,.71))
        if k%2==0: x,z=ovale(a+6,b+6,t); tube(m,(x,0,z),(x,3.4,z),.5,"mat",(.55,.54,.52),6)
    for r in range(13):  # les gradins de béton, nus, avec quelques sièges bleus
        q0=30.6-r*1.75; A0,B0=a+.5-r*2.6,b+.5-r*2.6; plein(m,A0,B0,q0,tuple(np.array((.76,.75,.72))*(1-.012*r)),a0=A0-2.6,b0=B0-2.6); anneau2(m,A0-2.6,B0-2.6,q0-1.75,A0-2.6,B0-2.6,q0,(.55,.54,.52),-1)
        if 3<r<7:
            for t0 in(3.5,3.9,4.3,4.7): quart(m,A0-2.3,B0-2.3,q0+.35,A0-.7,B0-.7,q0+.8,(.12,.34,.66),t0,t0+.28)
    plein(m,a-33.5,b-33.5,7.6,(.62,.60,.56)); tube(m,(6,7.6,4),(6,12,4),.4,"metal",(.8,.65,.15),5)
    for k in range(10):  # le début de la charpente du toit
        t=pi*1.05+k/10*pi*.8; x,z=ovale(a,b,t); tube(m,(x,32,z),(x*.45,41,z*.45),.45,"metal",(.82,.83,.85),5); t2=pi*1.05+(k+1)/10*pi*.8; x2,z2=ovale(a,b,t2); tube(m,(x*.45,41,z*.45),(x2*.45,41,z2*.45),.4,"metal",(.82,.83,.85),5) if k<9 else None
    # les blocs d'accès en béton, au pied
    for t,w in((.9,17),(2.1,20),(-.7,16),(3.7,18)):
        x,z=ovale(a+11,b+11,t); u=np.array([np.cos(t),0,np.sin(t)]); c=np.array([-u[2],0,u[0]]); p=np.array([x,0,z]); q=[p-c*w/2-u*8,p+c*w/2-u*8,p+c*w/2+u*7,p-c*w/2+u*7]; h=[9.,9.,1.2,1.2]; H_=[q[i]+[0,h[i],0] for i in range(4)]
        m.grille([[H_[0],H_[3]],[H_[1],H_[2]]],O,"mat",(.73,.72,.69),N=np.tile([0,1.,0]+u*.5,(2,2,1)))
        for i in range(4): j=(i+1)%4; nn=np.cross(q[j]-q[i],[0,1,0]); nn=nn/np.linalg.norm(nn); nn*=np.sign(np.dot(nn,(q[i]+q[j])/2-p) or 1); m.grille([[q[i],H_[i]],[q[j],H_[j]]],O,"mat",(.57,.56,.54),N=np.tile(nn,(2,2,1)))
    CT=[(.10,.30,.58),(.62,.24,.16),(.05,.45,.40),(.86,.86,.84),(.12,.36,.66),(.70,.30,.18)]
    for i in range(14): x=-52+(i%7)*13.2; z=76+(i//7)*5.5; m.boite((x,1.4+(2.7 if i in(2,3,9) else 0),z),(12.2,2.6,2.5),O,"mat",CT[i%6]); [m.boite((x+q,1.4+(2.7 if i in(2,3,9) else 0),z+1.26),(.25,2.3,.05),O,"mat",tuple(np.array(CT[i%6])*.8)) for q in np.arange(-5.4,5.5,1.2)] if i<7 else None
    m.boite((50,1,74),(6,1.6,3.6),O,"mat",(.15,.15,.15)); m.boite((50,3.2,74),(5,2.6,3.2),O,"verni",(.96,.72,.08)); tube(m,(52,4,74),(57,8,74),.45,"verni",(.96,.72,.08),6); tube(m,(57,8,74),(61,2.6,74),.38,"verni",(.96,.72,.08),6)
    for i in range(26): t=i*2.4; r=78+9*np.sin(i*7.); m.boite((r*np.cos(t),.35,r*.9*np.sin(t)),(3+2*np.sin(i),.6,1.6),O,"mat",[(.55,.40,.26),(.62,.61,.58),(.70,.62,.45)][i%3])
    I=Image.new("RGB",(2048,256),(34,34,37)); d=ImageDraw.Draw(I); rg=np.random.default_rng(9); 
    for k in range(48):
        x=k*2048/48; W=2048/48; d.rectangle([x,0,x+W,256],fill=(int(32+rg.uniform(-7,9)),)*3); w=(196,198,200)
        if k%8!=5:
            for r in range(4): y=r*64; d.line([x,y,x+W,y],fill=w,width=3); d.line([x,y,x+W,y+64],fill=(170,172,175),width=2); d.line([x+W,y,x,y+64],fill=(170,172,175),width=2)
        else: d.rectangle([x+6,70,x+W-6,190],fill=(205,214,220))
        d.line([x,0,x,256],fill=(214,215,216),width=4)
    I.save(f"{SOR}/arena_facade.jpg",quality=86); ecris("arena",m,dict(facade=f),dict(facade="arena_facade.jpg"))
# --- la campagne vue d'avion : des carrés d'environ 200 m
def boule(m,x,y,z,r,co,n=7,k=4): sphere(m,(x,y,z),r,"mat",co,n,k,(1,.8,1))
def foret():
    m=M(); g=np.random.default_rng(4)
    for i in range(150):
        a=g.uniform(0,2*pi); q=100*np.sqrt(g.uniform(0,1)); r=g.uniform(6,12)*(1.1-.004*q); c=np.array([(.10,.27,.10),(.14,.34,.12),(.19,.40,.13),(.08,.23,.11)][i%4])*g.uniform(.85,1.2); boule(m,q*np.cos(a),r*.75,q*np.sin(a),r,tuple(c))
    sort("foret",corps=m)
def village():
    m=M(); g=np.random.default_rng(6); plein(m,62,40,.3,(.68,.42,.27),e=2.,n=24); 
    for i in range(16):
        a=i/16*2*pi+g.uniform(-.1,.1); q=g.uniform(.45,.92); x,z=62*q*np.cos(a),40*q*np.sin(a)
        if i%3: m.tour((x,0,z),[(0,3.6),(3.2,3.6)],O,"mat",(.72,.50,.33),9,axe=(0,1,0)); m.tour((x,3.0,z),[(0,5.2),(4.6,.1)],O,"mat",(.62,.52,.30),9,axe=(0,1,0))
        else: m.boite((x,1.7,z),(9,3.4,6),O,"mat",(.80,.66,.48)); quad(m,(x-5,3.3,z+3.8),(x+5,3.3,z+3.8),(x+5,5.6,z),(x-5,5.6,z),"mat",(.66,.68,.70)); quad(m,(x-5,3.3,z-3.8),(x+5,3.3,z-3.8),(x+5,5.6,z),(x-5,5.6,z),"mat",(.60,.62,.64))
    for i in range(14): a=g.uniform(0,2*pi); q=g.uniform(1.,1.5); boule(m,62*q*np.cos(a),5,42*q*np.sin(a),g.uniform(5,8),(.17,.38,.13))
    sort("village",corps=m)
def champs():
    m=M(); g=np.random.default_rng(8); C=[(.42,.56,.20),(.62,.62,.26),(.30,.46,.18),(.60,.40,.25),(.72,.66,.34)]
    for i in range(6):
        for j in range(4):
            c=C[g.integers(5)]; x,z=-90+i*30,-60+j*30; sol(m,x+1,x+28,z+1,z+28,.35,c); [sol(m,x+1,x+28,z+3+q*5,z+5+q*5,.6,tuple(np.array(c)*.86)) for q in range(5)]
    for i in range(10): boule(m,g.uniform(-90,90),4,g.uniform(-60,60),g.uniform(4,6),(.18,.38,.13))
    sort("champs",corps=m)
def mine():
    m=M(); C=[(.70,.38,.24),(.62,.32,.20),(.76,.46,.30),(.55,.28,.19)]
    for k in range(6):   # la carrière en gradins : du bord vers le fond, dessinée comme une cuvette
        a0,b0=95-k*14,66-k*10; plein(m,a0,b0,9.-k*1.5,C[k%4],a0=a0-11,b0=b0-8,e=2.2,n=40); anneau2(m,a0-11,b0-8,9-(k+1)*1.5,a0-11,b0-8,9-k*1.5,tuple(np.array(C[k%4])*.7),-1,40)
    anneau2(m,104,75,0,95,66,9.,C[0],1,40); plein(m,14,8,.3,(.18,.50,.48),"verni",2.,24)
    m.tour((78,0,72),[(0,17),(12,4),(12.1,.1)],O,"mat",(.58,.54,.50),14,axe=(0,1,0)); [m.boite((-60+i*9,10.6,60-i*2),(5,2.6,3),O,"verni",(.96,.76,.10)) for i in range(3)]; m.boite((-85,8,70),(26,14,16),O,"mat",(.62,.64,.66)); tube(m,(-70,0,82),(-70,34,82),2.2,"mat",(.72,.68,.64),8,1.6); tube(m,(-85,14,70),(-30,2,86),1.4,"metal",(.5,.5,.52),5)
    sort("mine",corps=m)
def lac():
    m=M(); g=np.random.default_rng(12); t=np.linspace(0,2*pi,61); r=1+.16*np.sin(2*t+.6)+.11*np.sin(3*t+2)+.06*np.sin(7*t)
    for q,y,c,mt in((1.12,.15,(.30,.44,.20),"mat"),(1.05,.3,(.76,.68,.48),"mat"),(1.,.45,(.20,.47,.60),"verni"),(.80,.5,(.13,.38,.55),"verni"),(.5,.55,(.09,.31,.50),"verni")): P=np.stack([np.zeros((61,3))+[0,y,0],np.stack([96*r*q*np.cos(t),0*t+y,60*r*q*np.sin(t)],1)],0); m.grille(P,O,mt,c,N=np.tile([0,1.,0],(2,61,1)))
    for i in range(5): x,z=g.uniform(-60,60),g.uniform(-30,30); m.boite((x,1,z),(7,1,1.4),O,"mat",(.35,.22,.14))
    for i in range(26): a=g.uniform(0,2*pi); rr=1.2+.16*np.sin(2*a+.6)+.11*np.sin(3*a+2); boule(m,96*rr*np.cos(a),5,60*rr*np.sin(a),g.uniform(5,9),(.14,.34,.12))
    sort("lac",corps=m)
def usine():
    m=M(); sol(m,-70,70,-40,40,.3,(.60,.57,.52))
    for i in range(3): x=-45+i*34; m.boite((x,6,0),(28,12,34),O,"mat",(.70,.72,.74)); [quad(m,(x-14+q*7,12,17),(x-14+q*7,12,-17),(x-7.5+q*7,16,-17),(x-7.5+q*7,16,17),"mat",(.45,.50,.56)) for q in range(4)]
    for x in(38,50): tube(m,(x+8,0,-22),(x+8,44,-22),3,"mat",(.80,.74,.68),10,2.); tube(m,(x+8,36,-22),(x+8,40,-22),2.4,"mat",(.80,.14,.14),10,2.2)
    for i in range(4): m.tour((-55+i*16,0,30),[(0,6),(9,6),(10,.1)],O,"verni",(.90,.91,.92),14,axe=(0,1,0))
    sort("usine",corps=m)
def luano():
    # L'aéroport de Luano, à Lubumbashi : long bâtiment clair à arcades, brique du Katanga, terrasse des visiteurs, terre rouge.
    m=M(); BR=(.66,.33,.22); CL=(.93,.90,.83); VR=(.20,.34,.42); sol(m,-62,62,-22,30,.05,(.70,.42,.30)); sol(m,-50,50,10,28,.1,(.58,.57,.55))
    m.boite((0,4,0),(96,8,22),O,"mat",CL); m.boite((0,8.5,0),(99,1,25),O,"mat",(.80,.78,.72)); m.boite((0,11.6,-3),(60,5.4,14),O,"mat",CL); m.boite((0,14.8,-3),(63,1,17),O,"mat",BR); m.boite((0,11.8,4.1),(56,3,.3),O,"verre",VR)
    for x in np.arange(-44,45,8.): m.boite((x,3.7,12.2),(1.3,7.4,1.3),O,"mat",BR); m.boite((x+4,3.,11.1),(5.6,4.6,.25),O,"verre",VR) if x<44 else None
    m.boite((0,7.9,12.2),(92,1.2,2.4),O,"mat",BR); m.boite((-40,7.5,-1),(12,15,18),O,"mat",BR); m.boite((-40,15.4,-1),(14,.9,20),O,"mat",CL); [m.boite((-40,y,8.2),(8,1.6,.3),O,"verre",VR) for y in(4,8,12)]
    for x in np.arange(-26,27,3.): tube(m,(x,9,11.6),(x,10.3,11.6),.09,"metal",(.8,.8,.8),4)
    tube(m,(-28,10.3,11.6),(28,10.3,11.6),.12,"metal",(.8,.8,.8),4)
    sort("luano",corps=m)
for n in NOMS or("luano","stade","arena","foret","village","champs","mine","lac","usine"): globals()[n]()
