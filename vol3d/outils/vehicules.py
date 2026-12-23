# Les véhicules de Kinshasa d'après les photos : taxi Toyota ist, Hiace jaune, Mercedes 207 bleu et jaune, berlines, 4x4, moto des wewas, robot roulage.
# Carrosserie d'un seul tenant, peinte en haute définition (vitres, portes, plaques, traces d'usage) ; les roues sont à part et tournent. Nez vers +x, en mètres.
# python3 vehicules.py <sortie> [noms…]
import sys,os,numpy as np; ICI=os.path.dirname(os.path.abspath(__file__)); _a=list(sys.argv); s_=open(ICI+"/objets.py").read(); sys.argv=sys.argv[:2]; __file__=ICI+"/objets.py"; exec(s_[:s_.index("def missile(")])
from PIL import Image,ImageDraw,ImageFont,ImageFilter
SOR=_a[1]; NOMS=_a[2:]; AW,AH=1024,1024; Q=2; POL="/System/Library/Fonts/Supplemental/Arial Bold.ttf"
h_=lambda c: tuple(int(max(0,min(1,x))*255) for x in c)
def voiture(nom,L,Wd,yt,roues,r,sill,belt,c,c2=None,limite=None,vitres=(),portes=(),feux=None,feuar=None,plaque=None,taxi=None,bombe=.10,coin=.16,th=.10,bande=None,galerie=False,ouverte=None,cal="toyota",usure=.5,g=0,parechocs=None,toit=None,pilier=(.05,.05,.055)):
    X0,X1=-L/2,L/2; nx=np.array([a for a,_ in yt]); ny=np.array([b for _,b in yt]); f=lambda x: np.interp(x,nx,ny)
    xs=np.unique(np.concatenate([np.linspace(X0,X1,40),nx]+[np.linspace(q-r*1.2,q+r*1.2,13) for q in roues])); xs=xs[(xs>=X0)&(xs<=X1)]
    Y=f(xs); Y=np.convolve(np.pad(Y,1,mode="edge"),[.15,.7,.15],"valid"); H=max(ny)
    yb=np.full(len(xs),sill); 
    for q in roues: d=(r*1.17)**2-(xs-q)**2; yb=np.where(d>0,np.maximum(yb,r+np.sqrt(np.maximum(d,0))),yb)
    # la forme vue de dessus : les bouts arrondis ; vue de face : les flancs bombés, le pavillon plus étroit
    w=Wd/2*(1-.16*np.clip((np.abs(xs)-(L/2-.42))/.42,0,1)**2.2); rc=np.minimum(coin,(Y-sill)*.45); P=[]; ns,nc,nt=7,5,4
    for x,y,b,w_,k in zip(xs,Y,yb,w,rc):
        l=[]; z=lambda q: w_*(1-.045*np.clip((belt-.25-q)/.5,0,1)**1.5-th*np.clip((q-belt)/(H-belt),0,1)**1.1)
        for q in np.linspace(b,max(y-k,b+.01),ns): l.append((q,z(q)))
        zc=l[-1][1]; q0=l[-1][0]
        for a in np.linspace(0,np.pi/2,nc+1)[1:]: l.append((q0+(y-q0)*np.sin(a),zc-k*(1-np.cos(a))))
        for a in np.linspace(1,0,nt+1)[1:]: l.append((y+.02*(1-a*a),(zc-k)*a))
        P.append([(x-np.sign(x)*bombe*(zz/(Wd/2))**2*np.clip((abs(x)-(L/2-.9))/.9,0,1),q,zz) for q,zz in l])
    P=np.array(P); n,m_=P.shape[:2]; du=np.gradient(P,axis=0); dv=np.gradient(P,axis=1); N=np.cross(dv,du); N/=np.maximum(np.linalg.norm(N,axis=2,keepdims=True),1e-9); N*=np.sign((N[:,ns-2:ns-1,2:3]).mean()) or 1
    # l'image : flanc droit, flanc gauche, puis avant, arrière, dessus
    sx,sy=AW/L,(AH*.27)/H; UVs=lambda x,y,o: ((x-X0)/L*.998+.001,(o+(H-y)/H*.265)); FW=.24
    def dessine_flanc(txt=True,sens=1):
        K=Q; im=Image.new("RGB",(AW*K,int(AH*.27)*K),h_(c)); d=ImageDraw.Draw(im); ex=lambda x: (x-X0)/L*AW*K if sens>0 else (X1-x)/L*AW*K; ey=lambda y: (H-y)/H*AH*.265*K; px=AW*K/L
        def poly(pts,co,**k): d.polygon([(ex(a),ey(b)) for a,b in pts],fill=h_(co),**k)
        def ligne(pts,co,e=.012): d.line([(ex(a),ey(b)) for a,b in pts],fill=h_(co),width=max(1,int(e*px)),joint="curve")
        def rect(a,b,a2,b2,co): x0,x1=sorted((ex(a),ex(a2))); y0,y1=sorted((ey(b),ey(b2))); d.rectangle([x0,y0,x1,y1],fill=h_(co))
        if c2 is not None: poly([(X0,limite),(X1,limite if not isinstance(limite,tuple) else limite),(X1,0),(X0,0)],c2)
        if toit is not None: rect(X0,H,X1,toit[0],toit[1])
        so=np.array(c2 if c2 is not None else c)
        if bande: 
            for y0,e,co in bande: rect(X0,y0-e/2,X1,y0+e/2,co)
        # le bas noirci par la poussière, le reflet le long de la ceinture
        for x_,(pts,qui) in enumerate(vitres):
            poly(pts,(.055,.06,.065)); cx=np.mean([a for a,_ in pts]); cy=np.mean([b for _,b in pts]); ins=[(cx+(a-cx)*(1-.05/max(abs(a-cx),.05)*.55),cy+(b-cy)*(1-.05/max(abs(b-cy),.05)*.55)) for a,b in pts]; poly(ins,(.13,.17,.20)); poly([(a,b) for a,b in ins if b>cy]+[(cx+(a-cx),cy+.02) for a,b in ins if b<=cy],(.20,.26,.31))
            for q,(dx,t) in enumerate(qui): rx,ry=.105,.135; bb=min(b for _,b in ins); bx=cx+dx; co=[(.62,.12,.12),(.10,.30,.52),(.85,.85,.86),(.80,.62,.10),(.15,.42,.25)][(q+x_+g)%5]; rect(bx-.17,bb,bx+.17,bb+.10*t+.04,co); x0,x1=sorted((ex(bx-rx),ex(bx+rx))); d.ellipse([x0,ey(bb+.10*t+.30),x1,ey(bb+.10*t+.03)],fill=h_((.20,.13,.10))); d.pieslice([x0,ey(bb+.10*t+.315),x1,ey(bb+.10*t+.07)],180,360,fill=h_((.05,.04,.04)))
        if ouverte:
            a,b=ouverte; rect(a,sill+.10,b,H-.17,(.045,.04,.04)); 
            for q,(dx,yy,co) in enumerate(((.18,.95,(.75,.15,.12)),(.50,1.0,(.85,.82,.78)),(.80,.92,(.12,.32,.55)))):
                bx=a+dx*(b-a); rect(bx-.15,yy-.42,bx+.15,yy,co); x0,x1=sorted((ex(bx-.10),ex(bx+.10))); d.ellipse([x0,ey(yy+.28),x1,ey(yy)],fill=h_((.20,.13,.10)))
        for l_ in portes: ligne(l_,so*.42 if False else np.array(c)*.40,.013)
        for a,b in POIGNEES.get(cal,()): rect(a,b,a+.13,b+.035,(.10,.10,.11) if cal!="toyota" else np.array(c)*.82)
        rect(X0,sill+.045,X1,sill,(.10,.10,.105))
        for q in roues: R=r*1.24; x0,x1=sorted((ex(q-R),ex(q+R))); d.arc([x0,ey(r+R),x1,ey(r-R)],180,360,fill=h_(so*.62),width=int(.022*px))
        if parechocs: 
            for a,b in((X0,X0+.28),(X1-.34,X1)): rect(a,sill,b,parechocs[0],parechocs[1])
        if feux: rect(X1-feux[0],feux[2],X1,feux[1],(.93,.94,.90)); 
        if feuar: rect(X0,feuar[2],X0+feuar[0],feuar[1],(.72,.06,.06))
        if taxi:
            a,b=TAXI[cal]; rect(a,b,a+.56,b+.34,(.95,.96,.98)); q=ImageFont.truetype(POL,int(.115*px)); d.text((min(ex(a),ex(a+.56))+.15*px,ey(b+.335)),"TAXI",font=q,fill=(30,50,140)); q=ImageFont.truetype(POL,int(.155*px)); d.text((min(ex(a),ex(a+.56))+.035*px,ey(b+.205)),taxi,font=q,fill=(30,50,140))
        a=np.asarray(im.filter(ImageFilter.GaussianBlur(.8))).astype(float)/255; rg=np.random.default_rng(g+7); h2,w2=a.shape[:2]; b=np.asarray(Image.fromarray((rg.random((24,64))*255).astype(np.uint8)).resize((w2,h2),Image.BICUBIC)).astype(float)/255; yy=np.linspace(H,0,h2)[:,None]
        sal=np.clip((sill+.42-yy)/.42,0,1)**1.4*usure*(.35+.6*b); a=a*(1-sal[...,None])+np.array([.44,.35,.25])*sal[...,None]; a*=(1+.05*(b-.5))[...,None]
        tache=(np.asarray(Image.fromarray((rg.random((60,190))*255).astype(np.uint8)).resize((w2,h2),Image.BICUBIC))>252-7*usure)&(yy<belt); a[tache]=a[tache]*.55+np.array([.30,.17,.10])*.45
        return Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).resize((AW,int(AH*.27)),Image.LANCZOS)
    A=Image.new("RGB",(AW,AH),h_(c)); A.paste(dessine_flanc(True,1),(0,0)); A.paste(dessine_flanc(True,-1),(0,int(AH*.27)))
    def bout(avant):
        K=2; w0=h0=int(.24*AW)*K; im=Image.new("RGB",(w0,h0),h_(c)); d=ImageDraw.Draw(im); ex=lambda z: (z/(Wd/2)*.5+.5)*w0; ey=lambda y: (H-y)/H*h0; R=lambda a,b,a2,b2,co: d.rectangle([ex(a),ey(b2),ex(a2),ey(b)],fill=h_(co))
        yh=float(f(X1 if avant else X0)); so=c2 if c2 is not None else c
        if c2 is not None: R(-Wd/2,0,Wd/2,limite,c2)
        if avant:
            R(-Wd*.30,yh-.30,Wd*.30,yh-.14,(.07,.07,.075)); 
            for k in range(3): R(-Wd*.29,yh-.28+k*.045,Wd*.29,yh-.268+k*.045,(.42,.43,.45))
            for s in(-1,1): a,b=sorted((s*Wd*.31,s*Wd*.47)); R(a,yh-.32,b,yh-.13,(.95,.96,.93)); R(a+.03,yh-.29,b-.03,yh-.16,(.78,.82,.84)); R(a,yh-.40,b,yh-.35,(.95,.50,.08))
        elif vitres:
            yv=belt+.06; R(-Wd*.38,yv,Wd*.38,min(yh-.05,H-.14),(.06,.065,.07)) if yh>belt+.25 else None
            for s in(-1,1): a,b=sorted((s*Wd*.37,s*Wd*.47)); R(a,belt-.30,b,belt-.02,(.78,.06,.07)); R(a,belt-.17,b,belt-.11,(.95,.55,.12))
        pc=parechocs[1] if parechocs else np.array(c)*.92; R(-Wd/2,sill,Wd/2,sill+.24,pc); R(-Wd*.30,sill+.03,Wd*.30,sill+.10,(.08,.08,.085))
        if plaque: 
            y0=sill+.24 if not avant else sill+.13; R(-.26,y0,.26,y0+.12,(.94,.95,.97)); R(-.26,y0,-.20,y0+.12,(.05,.45,.85)); q=ImageFont.truetype(POL,int(.10/H*h0)); d.text((ex(-.18),ey(y0+.115)),plaque,font=q,fill=(20,25,60))
        return im.filter(ImageFilter.GaussianBlur(.7)).resize((w0//K,h0//K),Image.LANCZOS)
    A.paste(bout(True),(0,int(.56*AH))); A.paste(bout(False),(int(.25*AW),int(.56*AH)))
    # le dessus : capot, pare-brise, pavillon, lunette
    hT=int(.18*AH); T_=Image.new("RGB",(AW,hT),h_(c if toit is None else toit[1])); d=ImageDraw.Draw(T_); ex=lambda x: (x-X0)/L*AW; ez=lambda z: (z/(Wd/2)*.5+.5)*hT; pb=PARE.get(cal) or []
    if toit is not None: d.rectangle([ex(PARE_CAPOT.get(cal,X1)),0,AW,hT],fill=h_(c))
    for (a,b,za,zb) in pb: d.polygon([(ex(a),ez(-za)),(ex(b),ez(-zb)),(ex(b),ez(zb)),(ex(a),ez(za))],fill=h_((.05,.055,.06))); m1,m2=a+(b-a)*.10,b-(b-a)*.10; d.polygon([(ex(m1),ez(-za*.93)),(ex(m2),ez(-zb*.93)),(ex(m2),ez(zb*.93)),(ex(m1),ez(za*.93))],fill=h_((.17,.22,.26)))
    A.paste(T_.filter(ImageFilter.GaussianBlur(.8)),(0,int(.81*AH)))
    M_=[[],[],[],[],[]]; o=0
    def ajoute(P,N,U,mat=.25):
        nonlocal o; a,b=P.shape[:2]; i=np.arange(a*b).reshape(a,b); F=np.concatenate([np.stack([i[:-1,:-1],i[1:,:-1],i[1:,1:]],-1).reshape(-1,3),np.stack([i[:-1,:-1],i[1:,1:],i[:-1,1:]],-1).reshape(-1,3)]); M_[0].append(P.reshape(-1,3)); M_[1].append(N.reshape(-1,3)); M_[2].append(np.tile([1,1,1,mat],(a*b,1))); M_[3].append(U.reshape(-1,2)); M_[4].append(F+o); o+=a*b
    js=ns+nc//2+1
    for s in(1,-1):
        p=P*[1,1,s]; n_=N*[1,1,s]; a=p[:,:js]; x=np.broadcast_to(xs[:,None],a.shape[:2]); u,v=UVs(x if s>0 else -x,a[...,1],0 if s>0 else .27); ajoute(a,n_[:,:js],np.stack([u,v],-1)); b=p[:,js-1:]; x=np.broadcast_to(xs[:,None],b.shape[:2]); ajoute(b,n_[:,js-1:],np.stack([(x-X0)/L*.998+.001,.812+(b[...,2]/(Wd/2)*.5+.5)*.174],-1))
    for e,ou,s in((-1,0.,1),(0,.25,-1)):   # l'avant et l'arrière ferment la caisse
        q=np.concatenate([P[e],(P[e]*[1,1,-1])[::-1][1:]]); ce=np.array([[q[:,0].mean(),np.clip(y,yb[e],None),0] for y in q[:,1]]); R=np.stack([ce*[1,1,0]+[0,0,0]+q*[0,0,k]+(q-ce)*[k,0,0]*0+np.array([.03*s*(1-k*k),0,0]) for k in np.linspace(0,1,4)],0); n0=np.tile([float(s),.05,0],R.shape[:2]+(1,)); n0[...,2]=R[...,2]/(Wd/2)*.45; n0/=np.linalg.norm(n0,axis=2,keepdims=True); R[-1]=q; ajoute(R,n0,np.stack([ou+(R[...,2]*s*-1/(Wd/2)*.5+.5)*.238+.001,.561+(H-R[...,1])/H*.238],-1))
    k=M(); k.boite((0,sill+.10,0),(L-.5,.24,Wd-.42),O,"mat",(.04,.04,.045)); no=(.045,.045,.05)
    for q in roues: k.boite((q,r+.10,0),(r*2.25,r*2.0,Wd-.44),O,"mat",no)
    xr=PARE_RETRO.get(cal,.9); 
    for s in(-1,1): z=s*(Wd/2+.09); k.boite((xr,belt+.10,z),(.09,.15 if cal not in("207","hiace","bus") else .30,.17),O,"verni",h_f(c) if cal in("toyota","berline","suv") else no); tube(k,(xr,belt+.05,s*(Wd/2-.06)),(xr,belt+.08,z),.02,"mat",no,6)
    if cal in("toyota",): k.boite((X0+.24,H-.035,0),(.26,.03,Wd*.62),O,"verni",h_f(c))
    if galerie:
        for z in np.linspace(-.55,.55,2): tube(k,(-1.7,H+.09,z*1.1),(.9,H+.09,z*1.1),.018,"metal",(.35,.36,.38),6)
        for x in np.linspace(-1.7,.9,5): tube(k,(x,H+.09,-.62),(x,H+.09,.62),.016,"metal",(.35,.36,.38),6); [tube(k,(x,H-.02,z),(x,H+.09,z),.016,"metal",(.35,.36,.38),5) for z in(-.6,.6)]
    if ouverte: a,b=ouverte; w1=b-a; z=Wd/2+.055; k.boite((a-w1/2+.02,(sill+.12+H-.2)/2,z),(w1,H-.36-sill,.045),O,"verni",h_f(c)); k.boite((a-w1/2+.02,(sill+.12+limite)/2 if limite else belt-.35,z+.004),(w1,(limite-sill-.12) if limite else .05,.045),O,"verni",h_f(c2 if c2 is not None else (.08,.08,.08))); k.boite((a-w1/2+.02,(belt+H-.24)/2,z+.006),(w1*.80,H-.36-belt,.045),O,"verni",(.13,.17,.20)); k.boite(((a+b)/2,sill+.06,Wd/2+.02),(w1,.05,.16),O,"metal",(.35,.35,.36))
    A.save(f"{SOR}/{nom}.jpg",quality=88); parts=dict(corps=k.fini(),caisse=[np.concatenate(x) for x in M_[:4]]+[np.concatenate(M_[4])]); tx=Wd/2-.12
    print(nom,V.ecrit(nom,parts,dict(images=dict(caisse=nom+".jpg"),roues=[[q,r,s*tx] for q in roues for s in(1,-1)],porte=[(ouverte[0]+ouverte[1])/2+.12,sill+.08,Wd/2+.06] if ouverte else None)),"Ko",flush=True)
def h_f(c): return tuple(float(x) for x in c)
POIGNEES=dict(toyota=((-.98,.80),(.10,.80)),berline=((-.78,.78),(.32,.78)),suv=((-.95,.95),(.20,.95)),hiace=((.72,1.02),),ford=((.80,1.05),)); POIGNEES["207"]=((1.10,1.12),); POIGNEES["bus"]=()
TAXI=dict(toyota=(.02,.44)); PARE_RETRO=dict(toyota=.80,berline=.75,suv=.72,hiace=1.62,ford=1.62); PARE_RETRO["207"]=1.52; PARE_RETRO["bus"]=5.45; PARE_CAPOT={"207":1.42}
PARE=dict(toyota=[(.42,1.18,.60,.72),(-1.90,-1.62,.62,.58)],berline=[(.38,1.12,.58,.72),(-1.62,-.98,.68,.58)],suv=[(.44,1.06,.66,.78),(-2.33,-2.14,.70,.66)],hiace=[(1.33,2.02,.68,.76)],ford=[(1.30,1.98,.78,.88)]); PARE["207"]=[(1.42,1.86,.78,.86)]; PARE["bus"]=[(5.42,5.67,1.10,1.16)]
def roue(nom,r,l,jante,rayons=0,moto=False):  # rayon 1, axe z ; le jeu la met à l'échelle et la fait tourner
    m=M(); e=l/2; no=(.055,.055,.06)
    if not moto:
        m.tour((0,0,0),[(-e,.0),(-e,.60),(-e*1.02,.78),(-e*.92,.93),(-e*.62,1.),(e*.62,1.),(e*.92,.93),(e*1.02,.78),(e,.62),(e*.80,.60)],O,"mat",no,30,axe=(0,0,1))
        for k in range(30): a=k/30*2*pi; m.boite((np.cos(a)*.995,np.sin(a)*.995,0),(.03,.03,l*.9),O,"mat",(.02,.02,.025))
        m.tour((0,0,0),[(e*.70,.62),(e*1.0,.61),(e*.95,.56),(e*.62,.50),(e*.55,.001)],O,"metal",jante,30,axe=(0,0,1)); m.tour((0,0,0),[(-e*1.0,.61),(-e*.9,.001)][::-1],O,"mat",(.2,.2,.21),20,axe=(0,0,1))
        for k in range(rayons or 7): a=k/(rayons or 7)*2*pi; d=np.array([np.cos(a),np.sin(a),0]); t=np.array([-np.sin(a),np.cos(a),0]); plaque(m,[d*.14-t*.07+[0,0,e*.82],d*.55-t*.10+[0,0,e*.92],d*.55+t*.10+[0,0,e*.92],d*.14+t*.07+[0,0,e*.82]],.03,"metal",tuple(np.array(jante)*1.12)); a+=pi/(rayons or 7); m.tour((np.cos(a)*.38,np.sin(a)*.38,0),[(e*.60,.075),(e*.602,.001)],O,"mat",(.06,.06,.065),8,axe=(0,0,1))
        m.tour((0,0,0),[(e*.80,.17),(e*1.0,.14),(e*1.02,.001)],O,"metal",(.55,.56,.58),14,axe=(0,0,1))
    else:
        t=np.linspace(0,2*pi,41); p=np.linspace(0,2*pi,11); R0,rr=.90,.10
        N=np.stack([np.outer(np.cos(t),np.cos(p)),np.outer(np.sin(t),np.cos(p)),np.outer(np.ones(41),np.sin(p))],-1); m.grille(np.stack([np.outer(np.cos(t),R0+rr*np.cos(p)),np.outer(np.sin(t),R0+rr*np.cos(p)),np.outer(np.ones(41),rr*1.15*np.sin(p))],-1),O,"mat",no,ferme=True,N=N)
        m.tour((0,0,0),[(-.07,.80),(-.07,.74),(.07,.74),(.07,.80)],O,"metal",jante,36,axe=(0,0,1)); m.tour((0,0,0),[(-.16,.001),(-.16,.15),(.16,.15),(.16,.001)],O,"metal",(.62,.63,.65),14,axe=(0,0,1)); m.tour((0,0,0),[(.17,.30),(.172,.12)],O,"metal",(.70,.71,.73),18,axe=(0,0,1))
        for k in range(16): a=k/16*2*pi; b=a+(.35 if k%2 else -.35); tube(m,(.13*np.cos(b),.13*np.sin(b),.12*(1 if k%4<2 else -1)),(.75*np.cos(a),.75*np.sin(a),0),.009,"metal",(.80,.81,.83),4)
    sort(nom,corps=m)
BPI=dict(L=11.4,Wd=2.7,yt=[(-5.7,2.86),(-5.62,3.0),(-5.3,3.08),(5.2,3.08),(5.5,2.98),(5.66,1.5),(5.7,1.0)],roues=(-3.3,3.6),r=.46,sill=.30,belt=1.45,cal="bus",bombe=.10,coin=.16,th=.05,c=(.95,.96,.97),bande=[(.98,.20,(.05,.32,.68)),(.80,.07,(.97,.78,.10)),(.70,.07,(.80,.10,.14))],
 vitres=[([(a,1.40),(b,1.40),(b,2.62),(a,2.62)],[(-.35,.9),(.35,.6)]) for a,b in((-5.4,-3.75),(-3.65,-2.0),(-1.9,-.85),(.95,2.6),(2.7,4.2))]+[([(4.3,1.40),(5.35,1.40),(5.30,2.62),(4.3,2.62)],[(.2,.6)])],portes=[[(-.80,2.75),(-.80,.32)],[(.86,2.75),(.86,.32)],[(4.25,2.75),(4.25,.40)]],feux=(.20,1.05,.80),feuar=(.12,1.3,.85),parechocs=(.62,(.14,.14,.15)),usure=.12)
def moto():   # la 125 des wewas : réservoir rouge, selle bleue aux couleurs du pays, porte-bagages, pare-jambes, franges
    m=M(); al=(.70,.71,.73); no=(.06,.06,.065); ro=(.74,.07,.09)
    r=.30; xa,xb=.64,-.62
    for s in(-1,1):
        z=s*.095; tube(m,(xa,r,z),(.40,.92,z*.8),.026,"metal",al,8); tube(m,(xa-.03,r+.06,z),(xa-.11,.62,z),.034,"metal",(.55,.56,.58),8); tube(m,(xb,r,z*1.1),(-.05,.40,z*1.1),.026,"mat",no,6); tube(m,(xb+.10,r+.05,z*1.4),(xb+.20,.72,z*1.2),.034,"metal",(.80,.10,.10),8)
        for q in range(6): x=xb+.115+q*.014; y=.40+q*.05; m.tour((x,y,z*1.4),[(-.008,.046),(.008,.046)],O,"metal",al,10,axe=(.27,.96,0))
        tube(m,(.38,.93,s*.05),(.30,1.03,s*.30),.014,"metal",al,6); tube(m,(.30,1.03,s*.30),(.20,1.02,s*.40),.021,"mat",no,8); tube(m,(.30,1.04,s*.24),(.33,1.24,s*.33),.008,"metal",al,5); sphere(m,(.34,1.27,s*.35),.062,"verni",(.10,.10,.11),12,8,(.35,.72,1.1)); sphere(m,(.42,.88,s*.17),.032,"emis",(1.,.55,.08),8,6); sphere(m,(-.80,.72,s*.15),.030,"emis",(1.,.50,.08),8,6)
        tube(m,(.30,.62,s*.06),(.34,.52,s*.30),.015,"metal",al,6); tube(m,(.34,.52,s*.30),(.24,.30,s*.28),.015,"metal",al,6); tube(m,(.24,.30,s*.28),(.05,.30,s*.08),.015,"metal",al,6); tube(m,(-.02,.33,s*.06),(-.02,.33,s*.27),.018,"mat",no,6); tube(m,(-.38,.36,s*.10),(-.42,.40,s*.26),.016,"mat",no,6)
        for x0,x1,y0,y1 in((-.40,-.96,.80,.84),): tube(m,(x0,y0,s*.15),(x1,y1,s*.15),.013,"metal",(.20,.20,.22),6)
        for q in range(3): tube(m,(.20-.01*q,1.0,s*.41),(.10-.05*q,.80-.03*q,s*(.43+.02*q)),.007,"mat",[(.95,.80,.10),(.05,.45,.85),(.85,.10,.12)][q],4)
    for x in(-.62,-.74,-.86,-.96): tube(m,(x,.82+(-x-.6)*.07,-.15),(x,.82+(-x-.6)*.07,.15),.011,"metal",(.20,.20,.22),5)
    tube(m,(.40,.90,0),(-.02,.66,0),.032,"mat",no,8); tube(m,(.38,.84,0),(.16,.34,0),.028,"mat",no,8); tube(m,(-.02,.68,0),(-.62,.74,0),.028,"mat",no,8); tube(m,(-.05,.66,0),(-.06,.32,0),.03,"mat",no,8)
    capsule(m,(.17,.83,0),(1,-.10,0),.26,.125,"verni",ro,20,7,1.0)
    for s in(-1,1): m.boite((.20,.845,s*.118),(.26,.055,.016),O,"verni",(.95,.95,.94)); m.boite((.20,.80,s*.120),(.18,.03,.014),O,"verni",(.95,.78,.12))
    m.tour((.22,.945,0),[(0,.036),(.018,.034),(.02,.001)],O,"metal",al,12,axe=(0,1,0)); P=[]; xs=np.linspace(-.78,.04,12); 
    top=lambda x: .815+.045*np.clip((-x-.28)/.3,0,1)-.02*np.clip((x+.1)/.14,0,1)
    for x in xs: P.append([(x,top(x)-.085,-.125),(x,top(x)-.02,-.145),(x,top(x),-.10),(x,top(x)+.012,0),(x,top(x),.10),(x,top(x)-.02,.145),(x,top(x)-.085,.125)])
    P=np.array(P); 
    for i in range(11): cx=(xs[i]+xs[i+1])/2; co=(.05,.36,.78) if not -.50<cx<-.32 else ((.95,.80,.10) if cx<-.46 or cx>-.36 else (.82,.08,.12)); m.grille(P[i:i+2],O,"mat",co)
    m.boite((-.785,.80,0),(.01,.08,.25),O,"mat",(.05,.30,.66)); m.boite((-.30,.62,0),(.26,.17,.20),O,"verni",ro); m.boite((-.72,.72,0),(.24,.04,.20),O,"verni",ro); m.boite((-.86,.73,0),(.05,.08,.13),O,"emis",(.85,.06,.06)); m.boite((-.90,.58,0),(.012,.15,.22),O,"mat",(.95,.95,.96)); m.boite((-.91,.60,0),(.006,.04,.16),O,"mat",(.10,.15,.45))
    m.boite((.07,.42,0),(.28,.20,.17),O,"metal",(.34,.35,.37)); m.tour((.10,.40,0),[(-.13,.001),(-.13,.085),(.13,.085),(.13,.001)],O,"metal",(.60,.61,.63),14,axe=(0,0,1))
    for q in range(6): m.boite((.12+q*.008,.54+q*.025,0),(.17,.010,.19),O,"metal",(.62,.63,.65))
    tube(m,(.22,.54,.05),(.27,.30,.12),.022,"metal",(.86,.87,.89),8); tube(m,(.27,.30,.12),(-.18,.25,.15),.022,"metal",(.86,.87,.89),8); tube(m,(-.18,.25,.15),(-.82,.36,.17),.042,"metal",(.86,.87,.89),12,.048)
    sphere(m,(.47,.90,0),.095,"metal",al,16,10,(.8,1,1)); m.tour((.525,.90,0),[(0,.088),(.018,.060),(.022,.001)],O,"emis",(1.,.98,.88),16,axe=(1,0,0)); m.boite((.40,1.02,0),(.04,.08,.18),O,"mat",(.08,.08,.09))
    t=np.linspace(.25,2.5,9)
    for x0,co,a0,a1 in((xa,ro,.55,2.35),(xb,no,.7,2.4)):
        t=np.linspace(a0,a1,9); R=r*1.17; P=np.array([[(x0+R*np.cos(a),r+R*np.sin(a),z) for z in(-.065,0,.065)] for a in t]); N=np.array([[(np.cos(a),np.sin(a),z*4) for z in(-.065,0,.065)] for a in t]); m.grille(P,O,"verni",co,N=N)
    sort("moto",dict(roues=[[xa,r,0],[xb,r,0]],moto=True),corps=m)
def robot():  # le robot roulage : la grande silhouette d'aluminium, son panneau solaire, le socle rayé « Planète J »
    m=M(); al=(.62,.65,.70); so=(.44,.47,.52); A2=(.70,.73,.78)
    def tronc(o,b,t,h,co,mat="metal"):  # un volume de tôle pliée : large en bas b, en haut t
        x,y,z=o; q=[[(sx*b[0]/2+x,y,sz*b[1]/2+z),(sx*t[0]/2+x,y+h,sz*t[1]/2+z)] for sx,sz in((-1,1),(1,1),(1,-1),(-1,-1))]
        for i in range(4): a,b_=q[i],q[(i+1)%4]; P=np.array([[a[0],a[1]],[b_[0],b_[1]]],float); n=np.cross(P[1,0]-P[0,0],P[0,1]-P[0,0]); n/=np.linalg.norm(n); m.grille(P,O,mat,co,N=np.tile(n,(2,2,1)))
        P=np.array([[q[0][1],q[3][1]],[q[1][1],q[2][1]]],float); m.grille(P,O,mat,co,N=np.tile([0,1.,0],(2,2,1)))
    for s in(-1,1): tronc((s*.16,0,.02),(.27,.38),(.24,.30),.72,al); tronc((s*.16,.74,.0),(.26,.32),(.30,.36),.70,A2); m.boite((s*.16,.73,.17),(.24,.03,.05),O,"mat",(.15,.16,.18))
    tronc((0,1.46,0),(.60,.38),(.50,.34),.34,al); tronc((0,1.82,0),(.52,.36),(.78,.44),.44,A2); tronc((0,2.27,0),(.80,.44),(.74,.40),.24,al)
    m.boite((0,2.38,.215),(.46,.15,.02),O,"mat",(.12,.05,.05)); 
    for k in range(5): sphere(m,(-.16+k*.08,2.38,.228),.027,"emis",(1.,.16,.10),8,6)
    m.boite((0,2.10,.235),(.30,.11,.02),O,"mat",(.10,.08,.04)); m.boite((0,2.10,.247),(.24,.06,.01),O,"emis",(1.,.66,.10)); m.boite((0,1.95,.21),(.56,.012,.03),O,"mat",(.2,.21,.23)); m.boite((0,1.62,.185),(.40,.012,.03),O,"mat",(.2,.21,.23))
    tube(m,(0,2.50,0),(0,2.62,0),.075,"metal",so,10); tronc((0,2.60,0),(.28,.28),(.34,.32),.30,A2); m.boite((0,2.76,.155),(.25,.10,.03),O,"verni",(.04,.05,.06)); 
    for s in(-1,1): sphere(m,(s*.065,2.76,.172),.030,"emis",(.45,.95,1.),10,7); m.boite((s*.47,2.45,0),(.26,.10,.34),O,"metal",so); m.boite((s*.36,2.53,0),(.34,.03,.40),O,"mat",(.08,.11,.17))
    tube(m,(.42,0,-.34),(.42,4.35,-.34),.055,"metal",(.80,.81,.83),10); P=np.array([[(-.55,4.26,-1.0),(-.55,4.44,.42)],[(1.05,4.26,-1.0),(1.05,4.44,.42)]]); n=np.array([0,.99,-.12]); m.grille(P,O,"verni",(.05,.08,.17),N=np.tile(n,(2,2,1))); m.grille(P-[0,.03,0],O,"metal",(.86,.87,.89),N=np.tile(-n,(2,2,1)))
    for k in range(1,6): x=-.55+k*1.6/6; plaque(m,[(x-.008,4.262,-1),(x+.008,4.262,-1),(x+.008,4.445,.42),(x-.008,4.445,.42)],.006,"metal",(.75,.77,.80))
    b=M()   # un bras : de l'épaule vers le bas, la main est un panneau (feu rouge devant, vert derrière)
    b.boite((0,-.30,0),(.15,.52,.18),O,"metal",al); b.boite((0,-.60,0),(.11,.08,.12),O,"mat",(.15,.16,.18)); b.boite((0,-.88,0),(.13,.50,.15),O,"metal",A2); b.boite((0,-1.20,0),(.20,.20,.06),O,"metal",so); sphere(b,(0,-1.20,.035),.07,"emis",(1.,.14,.10),12,7,(1,1,.4)); sphere(b,(0,-1.20,-.035),.07,"emis",(.15,1.,.35),12,7,(1,1,.4))
    sort("robot",dict(epaules=[[-.50,2.42,0],[.50,2.42,0]]),corps=m); sort("robot_bras",corps=b)
    im=Image.new("RGB",(512,384),(245,244,240)); d=ImageDraw.Draw(im); R=(205,36,40)
    for y0 in(0,284):
        for k in range(-3,16):
            s=1 if k*44>256-44 else -1; d.polygon([(k*44,y0),(k*44+22,y0),(k*44+22-40*s*-1*1,y0+100),(k*44-40*s*-1,y0+100)],fill=R)
    d.rectangle([0,100,512,284],fill=(245,244,240)); q=ImageFont.truetype(POL,38); t="Propriété de L.Y.B./W. Tech"; q=ImageFont.truetype(POL,34); d.text((256-d.textlength(t,font=q)/2,112),t,font=q,fill=R); q=ImageFont.truetype(POL,66); d.text((256-d.textlength("Planète J",font=q)/2,150),"Planète J",font=q,fill=R); d.ellipse([70,146,442,236],outline=R,width=5); q=ImageFont.truetype(POL,24); d.text((256-d.textlength("Made in R.D.C",font=q)/2,244),"Made in R.D.C",font=q,fill=R); im.save(f"{SOR}/robot_socle.jpg",quality=90)
    s0=M(); h=1.15; bb,tt=1.45,1.10; pr=[]
    for i in range(4): a=i*pi/2; R_=lambda x,z: (x*np.cos(a)+z*np.sin(a),0,-x*np.sin(a)+z*np.cos(a)); q=[np.array(R_(sx*w/2,w/2))+[0,y,0] for sx,w,y in((-1,bb,0),(1,bb,0),(1,tt,h),(-1,tt,h))]; pr.append(q)
    P=[];N_=[];U=[];F=[]
    for i,q in enumerate(pr): n=np.cross(q[1]-q[0],q[3]-q[0]); n/=np.linalg.norm(n); P+=q; N_+=[n]*4; U+=[(0,1),(1,1),(1,0),(0,0)]; F+=[[4*i,4*i+1,4*i+2],[4*i,4*i+2,4*i+3]]
    s0.boite((0,h,0),(tt,.04,tt),O,"mat",(.92,.91,.88)); s0.boite((0,.04,0),(1.75,.08,1.75),O,"mat",(.62,.61,.58))
    for x,z in((-1.5,1.2),(1.5,1.2),(-1.5,-1.2),(1.5,-1.2)): s0.tour((x,0,z),[(0,.001),(0,.24),(.14,.22),(.15,.12)],O,"mat",(.75,.74,.71),14,axe=(0,1,0)); [s0.tour((x,0,z),[(.15+k*.16,.115-.008*k),(.31+k*.16,.107-.008*k)],O,"mat",(.80,.12,.13) if k%2==0 else (.95,.95,.93),14,axe=(0,1,0)) for k in range(4)]; s0.tour((x,0,z),[(.79,.085),(.80,.001)],O,"mat",(.8,.12,.13),12,axe=(0,1,0))
    print("ilot",V.ecrit("ilot",dict(corps=s0.fini(),socle=(np.array(P),np.array(N_),np.tile([1,1,1,0.],(16,1)),np.array(U,float),np.array(F))),dict(images=dict(socle="robot_socle.jpg"))),"Ko")
IST=dict(L=3.86,Wd=1.70,yt=[(-1.93,1.02),(-1.80,1.32),(-1.62,1.46),(-.7,1.53),(.20,1.51),(.44,1.43),(1.16,.98),(1.75,.83),(1.93,.66)],roues=(-1.22,1.28),r=.30,sill=.19,belt=.94,cal="toyota",bombe=.16,coin=.17,
 vitres=[([(.42,.93),(.98,.93),(.36,1.36),(.42-.02,1.38)][:0] or [(-.52,.93),(.97,.92),(.40,1.36),(-.44,1.42)],[(-.02,.6)]),([(-1.34,.95),(-.60,.93),(-.52,1.42),(-1.28,1.40)],[(.05,.4)]),([(-1.76,1.02),(-1.44,.97),(-1.38,1.38),(-1.62,1.33)],[])],portes=[[(-.56,1.44),(-.56,.26)],[(1.0,.92),(1.02,.55),(.95,.26)],[(-1.40,1.40),(-1.42,.75),(-.98,.52),(-.92,.26)],[(-1.42,.55),(1.0,.55)]],feux=(.34,.80,.62),feuar=(.24,1.0,.66))
BUS=dict(L=5.0,Wd=1.98,yt=[(-2.5,2.16),(-2.44,2.30),(-2.2,2.38),(0,2.42),(1.15,2.39),(1.38,2.28),(1.84,1.46),(2.34,1.22),(2.5,1.02)],roues=(-1.42,1.70),r=.35,sill=.36,belt=1.34,cal="207",bombe=.10,coin=.17,th=.09,c=(.07,.52,.86),c2=(.97,.63,.05),limite=1.26,
 vitres=[([(1.10,1.38),(1.72,1.38),(1.36,2.08),(1.10,2.10)],[(.05,.5)]),([(-2.34,1.42),(-1.42,1.42),(-1.42,2.06),(-2.34,2.06)],[(-.22,.5),(.2,.7)]),([(-1.30,1.42),(-.10,1.42),(-.10,2.06),(-1.30,2.06)],[(-.35,.6),(.05,.4),(.4,.7)]),([(0.02,1.42),(.92,1.42),(.92,2.06),(.02,2.06)],[(-.2,.5),(.2,.6)])],portes=[[(1.02,2.22),(1.02,.44)],[(1.80,1.40),(1.86,.75)],[(-.04,2.22),(-.04,.44)],[(-2.5,1.26),(2.4,1.26)]],feux=(.16,1.05,.86),feuar=(.10,1.15,.80),parechocs=(.52,(.16,.16,.17)))
HIA=dict(L=4.70,Wd=1.72,yt=[(-2.35,1.72),(-2.29,1.86),(-2.1,1.94),(0,1.98),(1.05,1.96),(1.30,1.87),(2.02,1.14),(2.24,1.02),(2.35,.82)],roues=(-1.30,1.42),r=.32,sill=.28,belt=1.10,cal="hiace",bombe=.12,coin=.15,th=.11,c=(.96,.80,.06),bande=[(.78,.035,(.07,.07,.075)),(.56,.05,(.07,.07,.075))],
 vitres=[([(.92,1.12),(1.92,1.10),(1.28,1.76),(.92,1.80)],[(.05,.5)]),([(-2.22,1.14),(-1.72,1.14),(-1.72,1.78),(-2.18,1.76)],[]),([(-1.60,1.14),(-.32,1.14),(-.32,1.80),(-1.60,1.80)],[(-.3,.5),(.15,.7)]),([(-.18,1.14),(.80,1.14),(.80,1.80),(-.18,1.80)],[(0,.5)])],portes=[[(.86,1.86),(.86,.34)],[(1.98,1.1),(1.90,.40)],[(-.25,1.86),(-.25,.34)]],feux=(.16,.90,.70),feuar=(.10,1.1,.72),parechocs=(.46,(.12,.12,.13)))
SUV=dict(L=4.70,Wd=1.88,yt=[(-2.35,1.16),(-2.28,1.55),(-2.12,1.74),(-1.3,1.84),(.10,1.84),(.42,1.76),(1.04,1.20),(2.10,1.08),(2.35,.86)],roues=(-1.42,1.44),r=.38,sill=.36,belt=1.14,cal="suv",bombe=.14,coin=.15,vitres=[([(-.42,1.14),(.86,1.13),(.34,1.66),(-.38,1.70)],[(0,.5)]),([(-1.42,1.15),(-.50,1.14),(-.46,1.70),(-1.38,1.70)],[(0,.4)]),([(-2.16,1.18),(-1.52,1.15),(-1.48,1.69),(-2.02,1.62)],[])],portes=[[(-.46,1.74),(-.46,.42)],[(.92,1.14),(.94,.70),(.86,.42)],[(-1.48,1.72),(-1.50,.95),(-1.05,.70),(-1.0,.42)]],feux=(.30,1.02,.82),feuar=(.20,1.16,.80),parechocs=(.58,(.13,.13,.14)),usure=.25)
BER=dict(L=4.55,Wd=1.76,yt=[(-2.27,.92),(-1.72,1.00),(-1.55,1.05),(-.98,1.36),(-.3,1.43),(.30,1.40),(1.12,.95),(2.05,.79),(2.27,.62)],roues=(-1.34,1.38),r=.31,sill=.20,belt=.92,cal="berline",bombe=.18,coin=.15,vitres=[([(-.40,.93),(.95,.92),(.27,1.31),(-.36,1.34)],[(0,.4)]),([(-1.38,.95),(-.48,.93),(-.44,1.34),(-.92,1.28)],[])],portes=[[(-.44,1.36),(-.44,.26)],[(.98,.93),(1.0,.55),(.92,.26)],[(-1.36,.96),(-1.34,.72),(-.98,.52),(-.92,.26)]],feux=(.34,.76,.60),feuar=(.30,.93,.70),usure=.2)
FOR=dict(HIA,L=5.2,Wd=1.98,yt=[(-2.6,1.98),(-2.54,2.14),(-2.3,2.22),(0,2.28),(1.0,2.24),(1.28,2.12),(1.98,1.22),(2.45,1.02),(2.6,.82)],roues=(-1.55,1.62),r=.34,cal="ford",bande=None,belt=1.18,vitres=[([(.92,1.20),(1.86,1.18),(1.22,1.98),(.92,2.02)],[(.05,.5)]),([(-2.42,1.24),(-1.0,1.24),(-1.0,1.96),(-2.42,1.96)],[(-.3,.6),(.3,.5)]),([(-.86,1.24),(.78,1.24),(.78,1.96),(-.86,1.96)],[(-.4,.6),(.1,.4),(.5,.6)])],portes=[[(.86,2.1),(.86,.34)],[(-.92,2.1),(-.92,.34)]],feux=(.18,.95,.72))
J=[(.96,.70,.10),(.97,.82,.08),(.93,.62,.05)]
T=dict(v_taxi0=lambda: voiture("v_taxi0",c=J[0],plaque="2430CH01",taxi="B 2430",g=1,**IST),v_taxi1=lambda: voiture("v_taxi1",c=J[1],plaque="1586BG01",taxi="B 1586",g=2,**IST),v_taxi2=lambda: voiture("v_taxi2",c=J[2],plaque="0630AK01",taxi="B 0630",g=3,**IST),
 v_b207=lambda: voiture("v_b207",plaque="1960RD01",galerie=True,ouverte=(.04,.96),g=4,usure=.8,**BUS),v_b207j=lambda: voiture("v_b207j",plaque="4471BC01",g=5,usure=.8,**dict(BUS,c=(.12,.60,.90),limite=1.40)),v_b207g=lambda: voiture("v_b207g",plaque="7718AD01",g=6,usure=.7,**dict(BUS,c=(.93,.93,.90),c2=(.05,.36,.70))),
 v_hiace=lambda: voiture("v_hiace",plaque="3352BJ01",ouverte=(-.16,.80),g=7,usure=.8,**HIA),v_ford=lambda: voiture("v_ford",plaque="9041CG01",g=8,usure=.6,**dict(FOR,c=(.93,.93,.92))),
 v_suvn=lambda: voiture("v_suvn",plaque="0243CD01",g=9,**dict(SUV,c=(.07,.075,.085))),v_suvb=lambda: voiture("v_suvb",plaque="5120AA01",g=10,**dict(SUV,c=(.92,.93,.94))),v_suvg=lambda: voiture("v_suvg",plaque="6633BE01",g=11,**dict(SUV,c=(.48,.50,.53))),v_suvr=lambda: voiture("v_suvr",plaque="2077AF01",g=12,**dict(SUV,c=(.55,.07,.09))),
 v_berb=lambda: voiture("v_berb",plaque="8812BA01",g=13,**dict(BER,c=(.10,.22,.46))),v_berg=lambda: voiture("v_berg",plaque="4409AH01",g=14,**dict(BER,c=(.66,.68,.71))),v_bern=lambda: voiture("v_bern",plaque="1191CC01",g=15,**dict(BER,c=(.08,.08,.09))),
 bus_piste=lambda: voiture("bus_piste",plaque="TARMAC 1",ouverte=(-.72,.78),g=20,**BPI),roue_v=lambda: roue("roue_v",1,.62,(.74,.75,.78)),roue_m=lambda: roue("roue_m",1,.2,(.93,.74,.10),moto=True),moto=moto,robot=robot)
for n in NOMS or T: T[n]()
