# La liste des personnes : leur visage, leur peau, leurs habits, leur coiffure, leurs gestes. (lu par persos.py)
exec(open(os.path.dirname(os.path.abspath(__file__))+"/vers_c3d.py").read().split("def lis")[0].replace("SOR=sys.argv[1]","SOR='.'")); _src=open(os.path.dirname(os.path.abspath(__file__))+"/vers_c3d.py").read(); exec(_src[_src.index("def ecrit("):_src.index("if __name__")])
def V(**k): return [(a.replace("__","/").replace("_","-"),b) for a,b in k.items()]
F1=[("head/head-round",.6),("nose/nose-width2-incr",.4),("mouth/mouth-lowerlip-volume-incr",.4)]; F2=[("head/head-oval",.8),("nose/nose-width2-decr",.3),("chin/chin-width-decr",.4)]; F3=[("head/head-square",.6),("chin/chin-width-incr",.5),("nose/nose-flaring-incr",.5)]; F4=[("head/head-rectangular",.7),("nose/nose-hump-incr",.4),("cheek/?-cheek-bones-incr",.5)]; F5=[("head/head-diamond",.6),("cheek/?-cheek-bones-incr",.7),("eyes/?-eye-scale-incr",.4)]; F6=[("head/head-triangular",.5),("cheek/?-cheek-volume-incr",.7),("nose/nose-scale-horiz-incr",.4)]
H=lambda v=(),p="averageweight",k=1.,mine=MINE,age="young": corps("male",age,p,k,v,mine); Fm=lambda v=(),p="averageweight",k=1.,mine=MINE,age="young": corps("female",age,p,k,v,mine)
GENS={}
def gens(f): GENS[f.__name__]=f; return f
WAX=dict(jaune=dict(c=(.93,.68,.10),motif=((.10,.32,.55),(.97,.93,.80),(.72,.12,.14),"ronds",1.9)),vert=dict(c=(.08,.45,.33),motif=((.95,.88,.62),(.90,.42,.08),(.05,.16,.14),"fleurs",1.8)),rouge=dict(c=(.72,.10,.16),motif=((.98,.80,.22),(.08,.12,.30),(.97,.94,.88),"losanges",1.7)),bleu=dict(c=(.09,.24,.55),motif=((.94,.93,.88),(.93,.60,.10),(.05,.10,.25),"fleurs",1.7)))
@gens
def homme0(): return fais("homme0",H(F2),FONCE,dict(c=(.93,.94,.96),genre="chemise",manche=1.93,ourlet=.0,ceinture=None),dict(c=(.17,.20,.29)),barbe=.25,g=1)
@gens
def homme1(): return fais("homme1",H(F1,"maxweight",.5),EBENE,dict(genre="chemise",manche=.80,ourlet=1.05,**WAX["bleu"]),dict(c=(.24,.22,.21)),chauss=(.28,.18,.12),barbe=.45,g=2)
@gens
def homme2(): return fais("homme2",H(F5,"minweight",.35),BRUN,dict(c=(.80,.13,.13),genre="tshirt",manche=.72,ourlet=.95),dict(c=(.22,.32,.50),jean=True),coiffe="afro",chauss=(.93,.93,.93),plus=[ecouteurs(),telephone],g=3)
@gens
def vieux(): return fais("vieux",H(F4,age="old"),FONCE,dict(c=(.47,.49,.46),genre="abacost",manche=.95,ourlet=1.15),dict(c=(.47,.49,.46)),coiffe="ras",vieux=.8,barbe=.35,plus=[lunettes()],g=4)
@gens
def femme0(): return fais("femme0",Fm(F1,"maxweight",.25),FONCE,dict(genre="robe",manche=.70,ourlet=.35,col=.0,decollete=.35,tombe=.80,ample=.5,**WAX["jaune"]),jupe=dict(long=2,**WAX["jaune"]),foulard=WAX["jaune"],chauss=(.16,.10,.08),levres=(.50,.22,.20),g=5)
@gens
def femme1(): return fais("femme1",Fm(F6,"maxweight",.6),EBENE,dict(genre="robe",manche=.70,ourlet=.35,col=.0,decollete=.35,tombe=.80,ample=.5,**WAX["vert"]),jupe=dict(long=2,**WAX["vert"]),coiffe="tresses",chauss=(.20,.15,.12),levres=(.46,.17,.17),g=6)
@gens
def femme2(): return fais("femme2",Fm(F2,"minweight",.3),CLAIR,dict(c=(.95,.94,.95),genre="chemise",manche=1.90,ourlet=.75,col=.0,decollete=.25,tombe=.82),dict(c=(.14,.17,.27)),coiffe="chignon",chauss=(.68,.12,.20),levres=(.66,.26,.26),plus=[telephone],g=7)
@gens
def fille(): return fais("fille",corps("female","child",visage=F1),FONCE,dict(c=(.95,.95,.97),genre="chemise",manche=.7,ourlet=.35,tombe=.9),jupe=dict(c=(.12,.20,.45),long=1,evase=1.22),coiffe="nattes",g=8)
@gens
def garcon(): return fais("garcon",corps("male","child",visage=F5),EBENE,dict(c=(.95,.95,.97),genre="chemise",manche=.7,ourlet=.2),dict(c=(.12,.20,.45),long=.9),g=9)
@gens
def dormeur(): return fais("dormeur",H(F3,"maxweight",.4,DORT),FONCE,dict(c=(.88,.80,.62),genre="polo",manche=.75,ourlet=.95),dict(c=(.30,.27,.24)),barbe=.5,g=10)
@gens
def dormeuse(): return fais("dormeuse",Fm(F5,mine=DORT),BRUN,dict(genre="robe",manche=.70,ourlet=.35,col=.0,decollete=.3,tombe=.80,ample=.5,**WAX["rouge"]),jupe=dict(long=2,**WAX["rouge"]),foulard=WAX["rouge"],levres=(.55,.16,.18),g=11)
@gens
def cadre_(): return fais("cadre_",H(F4),EBENE,dict(c=(.13,.16,.26),genre="costume",manche=1.95,ourlet=1.0,cravate=(.62,.10,.13)),dict(c=(.13,.16,.26)),plus=[lunettes((.45,.36,.20))],barbe=.2,g=12)
def _hot(c,F):
    x,y,n=F["x"],F["y"],F["n"]; k=(F["n"][:,2]>.05)&~F["br"]; a=F["yn"]-.02-y; f=(~F["br"])&(F["te"]<.3)&(np.abs(a+.06)<.20)&(np.hypot(x,F["z"]-F["zn"])<1.5); c=np.where(f[:,None],np.array([.96,.76,.10])*(1+.1*np.sin(x*20))[:,None],c); q=k&(np.abs(x-.35)<.20)&(a>.05)&(a<.75); c=np.where(q[:,None],np.array([.93,.70,.08]),c); b=k&(np.hypot((x-.80)*.6,y-F["chest"]-.4)<.10); return np.where(b[:,None],np.array([.93,.74,.26]),c)
@gens
def hotesse(): return fais("hotesse",Fm(F2,"minweight",.25),BRUN,dict(c=(.08,.18,.48),genre="uniforme",manche=1.5,ourlet=1.35,tombe=.84,ample=.4),jupe=dict(c=(.08,.18,.48),long=1,evase=.92),coiffe="chignon",chauss=(.07,.07,.09),levres=(.64,.18,.20),peins=_hot,g=13)
def _pil(k,n): return dict(c=(.95,.95,.97),genre="pilote",manche=.78,ourlet=.0,cravate=(.05,.06,.10),epaulettes=n,ailes=True)
@gens
def pilote(): return fais("pilote",H(F4),EBENE,_pil(0,4),dict(c=(.06,.07,.12)),plus=[casquette((1,1,1),pilote=True)],taille=768,barbe=.15,g=14)
@gens
def copilote(): return fais("copilote",H(F6),CLAIR,_pil(0,3),dict(c=(.06,.07,.12)),plus=[ecouteurs(micro=True,bord=(.2,.2,.22))],taille=768,g=15)
def _bandes(c,F,ys,l=.13,col=(.84,.86,.86),bord=None):
    for y0 in ys: b=~F["br"]&(np.abs(F["y"]-y0)<l)&(F["te"]<.2)&(F["y"]>F["wa"]-.6); c=np.where(b[:,None],np.array(col),c)
    return c
def _gilet(c,F,col,haut=.05,larg=1.05):
    g=~F["br"]&(F["y"]>F["wa"]-.45)&(F["te"]<.2)&~F["estj"]; d=F["yn"]-F["y"]; v_=(F["n"][:,2]>0)&(F["xx"]<.55*st(-d,-1.5,.1)); em=(F["xx"]>F["J"]["upperarm_l"][0]*.80); g&=~v_&~em&~((np.hypot(F["x"],F["z"]-F["zn"])<.95)&(d<.35)); return np.where(g[:,None],np.array(col,float)*(1+.05*b3(F["p"],3,3))[:,None],c),g
def _roul(c,F,num="0230"):
    c,g=_gilet(c,F,(.98,.40,.05)); h=F["chest"]; c0=c.copy()
    for y0 in(h-.05,h-1.05): b=g&(np.abs(F["y"]-y0)<.15); c=np.where(b[:,None],np.array([.86,.88,.88]),c); b=g&(np.abs(np.abs(F["y"]-y0)-.17)<.03); c=np.where(b[:,None],np.array([.80,.85,.20]),c)
    d=g&(np.abs(F["x"])<.05)&(F["n"][:,2]>0); c[d]*=.5; im=texte([num],120,(.12,.12,.14)); 
    for sg in(1,-1): m=g&(F["n"][:,2]*sg>.2); pose_image(c,m,(F["x"]*sg+(1.5 if sg<0 else .0))/(1.5 if sg>0 else 3.0),(h+.95-F["y"])/.75,im)
    a=F["br"]&(F["x"]>0)&(np.abs(F["lb"]-.55)<.17); c=np.where(a[:,None],np.array([.82,.08,.10]),c); return c
@gens
def roulage(): return fais("roulage",H(F3),EBENE,dict(c=(.10,.12,.25),genre="uniforme",manche=1.95,ourlet=.55,ceinture=(.05,.05,.06)),dict(c=(.10,.12,.25),poches=True,ample=1.6),chauss=(.06,.06,.06),plus=[casque((.34,.66,.90),((.95,.95,.95),(.88,.15,.12)))],peins=_roul,g=16)
@gens
def roulage2(): return fais("roulage2",H(F1,"maxweight",.4),FONCE,dict(c=(.10,.12,.25),genre="uniforme",manche=1.95,ourlet=.55,ceinture=(.05,.05,.06)),dict(c=(.10,.12,.25),poches=True,ample=1.6),chauss=(.06,.06,.06),plus=[beret(),lunettes()],barbe=.3,peins=lambda c,F:_roul(c,F,"0114"),g=17)
def _bonga(c,F):
    c,g=_gilet(c,F,(.12,.12,.13)); h=F["chest"]; x,y=F["x"],F["y"]
    im=texte(["KINSHASA","EZO BONGA"],86,(.96,.96,.96),w=512,h=230)
    for sg in(1,-1): pose_image(c,g&(F["n"][:,2]*sg>.15),(x*sg+1.05)/2.1,(h+.70-y)/.85,im)
    b=g&(np.abs(y-(h-.38))<.13); c=np.where(b[:,None],np.array([.86,.92,.15]),c); b=g&(np.abs(y-(h-.38))<.045); c=np.where(b[:,None],np.array([.86,.88,.88]),c)
    for x0 in(-.72,-.05,.62): d=np.maximum(np.abs(x-x0)/.27,np.abs(y-(h-1.10))/.42); po=g&(F["n"][:,2]>.1)&(d<1); c=np.where(po[:,None],np.array([.20,.20,.21])*np.where(d>.86,.45,1)[:,None],c)
    a=F["br"]&(np.abs(F["lb"]-.55)<.16)&(np.abs(F["z"]-F["J"]["upperarm_l"][2])<.35); c=np.where(a[:,None],np.where((np.abs(F["lb"]-.55+.25*(F["z"]-F["J"]["upperarm_l"][2]))<.045)[:,None],np.array([.85,.10,.12]),np.array([.0,.42,.82])),c)
    for k in(F["kn"]+1.2,F["kn"]-1.5): b=(F["sb"]>0)&(np.abs(y-k)<.12); c=np.where(b[:,None],np.array([.86,.92,.15]),c)
    return c
@gens
def agent_kin(): return fais("agent_kin",H(F5),EBENE,dict(c=(.97,.70,.03),genre="uniforme",manche=1.95,ourlet=.10,ceinture=(.06,.06,.07)),dict(c=(.17,.17,.18),poches=True,ample=1.6),chauss=(.07,.07,.07),gants=(.08,.08,.09),plus=[casquette((.18,.18,.20))],peins=_bonga,g=18)
def _piste(c,F):
    c,g=_gilet(c,F,(.80,.92,.10)); h=F["chest"]
    for y0 in(h-.05,h-1.05): b=g&(np.abs(F["y"]-y0)<.15); c=np.where(b[:,None],np.array([.86,.88,.88]),c)
    return c
@gens
def agent(): return fais("agent",H(F2),FONCE,dict(c=(.16,.22,.36),genre="uniforme",manche=1.95,ourlet=.55),dict(c=(.16,.22,.36),poches=True,ample=1.5),chauss=(.08,.08,.08),plus=[casquette((.93,.55,.06)),ecouteurs((.95,.75,.08),bord=(.1,.1,.1))],peins=_piste,g=19)
def _dossard(c,F): c,g=_gilet(c,F,(.98,.42,.05)); im=texte(["WEWA"],140,(1,1,1)); pose_image(c,g&(F["n"][:,2]<-.1),(-F["x"]+1.3)/2.6,(F["chest"]+.75-F["y"])/1.2,im); return c
@gens
def motard(): return fais("motard",H(F1,"minweight",.2),EBENE,dict(c=(.26,.30,.36),genre="tshirt",manche=.75,ourlet=.9),dict(c=(.20,.28,.44),jean=True),chauss=(.20,.17,.15),plus=[casquette((.62,.10,.10))],peins=_dossard,barbe=.3,g=20)
def _leop(c,F): im=texte(["RDC"],150,(.98,.82,.10)); d=~F["br"]&(F["sh"]>0); pose_image(c,d&(F["n"][:,2]>.1),(F["x"]+1.0)/2.0,(F["chest"]+.55-F["y"])/1.0,im); b=d&(np.abs(F["y"]+.55*F["x"]-F["chest"]+1.1)<.16); c=np.where(b[:,None],np.array([.85,.12,.12]),c); return c
@gens
def motard_f(): return fais("motard_f",H(F5,"minweight",.2),FONCE,dict(c=(.05,.42,.84),genre="tshirt",manche=.75,ourlet=.9),dict(c=(.90,.90,.92)),chauss=(.93,.93,.93),peins=_leop,g=21)
@gens
def client_f(): return fais("client_f",Fm(F6,"maxweight",.7),FONCE,dict(genre="robe",manche=.70,ourlet=.35,col=.0,decollete=.3,tombe=.80,ample=.5,**WAX["rouge"]),jupe=dict(long=2,**WAX["rouge"]),foulard=WAX["rouge"],levres=(.6,.18,.2),g=22)
@gens
def client_h(): return fais("client_h",H(F4),BRUN,dict(c=(.74,.82,.92),genre="chemise",manche=1.93,ourlet=.0,cravate=(.12,.16,.35)),dict(c=(.20,.22,.30)),g=23)
@gens
def receveur(): return fais("receveur",H(F2,"minweight",.5),EBENE,dict(c=(.98,.80,.12),genre="tshirt",manche=.7,ourlet=.95),dict(c=(.24,.32,.46),jean=True),chauss=(.85,.85,.85),plus=[casquette((.10,.20,.50))],g=24)
FINS=dict(pilote=9000,copilote=9000,hotesse=6500); FIN=5200; GROS=dict(roulage=3600,roulage2=3600,agent_kin=3600,pilote=0,copilote=0)
if quoi=="fait":
    for n in sys.argv[3:] or list(GENS): s=GENS[n](); np.savez(f"{ATELIER}/{n}_brut.npz",P=s.P,F=s.F,U=s.U,W=s.W,prot=s.prot,fin=FINS.get(n,FIN),gros=GROS.get(n,2600)); s.im.save(f"{ATELIER}/{n}.png"); import pickle; pickle.dump(dict(J=s.J,rig=s.rig,H=s.H,nom=n),open(f"{ATELIER}/{n}.pkl","wb")); print("FAIT",n,flush=True)
NB=8
ASSIS=dict(homme0="jointes",homme1="accoudoir",homme2="telephone",vieux="croises",femme0="cuisses",femme1="jointes",femme2="telephone",fille="cuisses",garcon="accoudoir",dormeur="croises",dormeuse="jointes",cadre_="accoudoir",client_f="jointes",client_h="cuisses",hotesse="jointes"); PORTE=dict(homme0="r",homme2="l",femme0="r",femme2="l",cadre_="r")
def poses_de(s,n):
    r={}; e=s.H["e"]; pas=lambda p=None: {f"m{k}":(marche(s,k/NB,porte=p),True,False) for k in range(NB)}
    if n in ASSIS and n not in("dormeur","dormeuse"):
        r={**pas(PORTE.get(n)),"d":(debout(s),True,False)}
    if n in ASSIS: r["siege"]=(siege(s,ASSIS[n],*((.42,.30) if n=="dormeur" else (.30,-.42) if n=="dormeuse" else (.05,.0))),False,True); r["siege2"]=(r["siege"][0],False,False); r["crie"]=(siege(s,"crie"),False,True)
    if n=="hotesse":
        q=dict(marche(s,.25,.2)); q["spine_02"]=Rx(.10)
        for c in "lr": q=main(s,q,c,(np.array([1.45,2.6,3.0])*e)*[1 if c=="l" else -1,1,1],(-.1,.05,1),(0,-1,0),(.8,-.8,-.4))
        q["poing"]=.8; r["sert"]=(q,True,True)
    if n=="agent": r={**pas(),"d":(debout(s),True,False),"signe":({**debout(s),**bras(s,"l",2.3,.35,.45)},True,False)}
    if n in("roulage","roulage2","agent_kin"):
        b=debout(s); st_={**b,**bras(s,"l",1.52,.10,.05)}; w=lambda k: main(s,{**b,"spine_03":Ry(.10)},"l",(3.2*e,4.4*e,3.6*e),(.35,.75,.5),(.2,.3,1),(1,-.4,0)) if k else main(s,b,"l",(5.8*e,4.7*e,.5*e),(1,.1,.1),(0,-.2,1),(0,-1,0))
        a=main(s,w(1),"r",(-5.7*e,4.6*e,.6*e),(1,.1,.1),(0,-.1,1),(0,-1,0)); c=main(s,w(0),"r",(-5.7*e,4.6*e,.6*e),(1,.1,.1),(0,-.1,1),(0,-1,0)); h=main(s,b,"r",(-2.4*e,8.4*e,.9*e),(-.05,1,.05),(0,.1,1),(1,0,.2)); r=dict(d=(b,True,False),passe=(a,True,False),passe2=(c,True,False),stop=(h,True,False),tete=(tete_mains(s),True,False))
        for q in(a,c,h): q["poing"]=.08
    if n=="receveur": q=main(s,{**debout(s),**jambe("r",.05,.25,0,.12)},"r",(-2.6*e,6.4*e,.6*e),(0,1,.1),(1,0,0),(.8,-.6,-.3)); q["poing_r"]=1.2; q=main(s,q,"l",(3.9*e,5.6*e,1.5*e),(.55,.75,.2),(0,.1,1),(1,-.5,0)); r=dict(porte=(q,True,False),d=(debout(s),True,False))
    if n in("motard","motard_f"):
        q=assis(s,1.05,1.55,.22,.10,-.05); 
        for c in "lr": q=main(s,q,c,(np.array([2.9,2.15,5.35])*e)*[1 if c=="l" else -1,1,1],(-.15,-.25,1),(0,-1,-.2),(1,-.35,-.2))
        q["poing"]=1.1; w=main(s,q,"r",(-3.0*e,8.2*e,1.0*e),(-.2,1,0),(0,.1,1),(1,-.2,0)); w["poing_r"]=.1; w["head"]=Ry(-.7); r=dict(roule=(q,False,False),bras=(w,False,False))
    if n in("client_f","client_h"):
        q=assis(s,1.02,1.50,.26,.04,0)
        for c in "lr": q=main(s,q,c,(np.array([1.45,1.6,2.6])*e)*[1 if c=="l" else -1,1,1],(-.3,-.2,1),(0,-1,0),(1,-.5,-.4))
        w=main(s,q,"l",(2.4*e,7.9*e,1.*e),(.1,1,0),(0,.1,1),(1,-.2,0)); w["poing_l"]=.1; r.update(assis=(q,False,False),crie=(w,False,False),siege=(siege(s,ASSIS[n]),False,True),siege2=(siege(s,ASSIS[n]),False,False))
    if n in("pilote","copilote"):
        q=assis(s,1.42,1.35,.10,-.04,.04); q["head"]=Ry(-.06 if n=="pilote" else .10)@Rx(.04)
        for c in "lr": q=main(s,q,c,(np.array([1.55,3.15,4.75])*e)*[1 if c=="l" else -1,1,1],(-.25,.62,.62),(-.75,-.3,.25),(1,-.8,-.2))
        q["poing"]=1.05; w=main(s,q,"l",(.95*e,5.5*e,3.0*e),(-.3,.95,-.1),(-.5,0,-.9),(1,-.6,.2)); r=dict(vole=(q,False,True))
    return r
if quoi=="pose":
    import pickle; SOR=sys.argv[3]
    for n in sys.argv[4:] or list(GENS):
        s=Perso(); s.__dict__.update(pickle.load(open(f"{ATELIER}/{n}.pkl","rb")))
        for q in("fin","gros"): f=f"{ATELIER}/{n}_{q}.npz"; setattr(s,q,dict(np.load(f)) if os.path.exists(f) else None)
        r=ecrit_poses(s,poses_de(s,n)); im=Image.open(f"{ATELIER}/{n}.png").convert("RGB"); im.save(f"{SOR}/p_{n}.jpg",quality=88); print("POSE",n,{k:len(a[4]) for k,a in r.items() if k in("siege","d","vole","sert","roule")},ecrit(n,r,dict(images={k:f"p_{n}.jpg" for k in r})),"Ko",flush=True)
