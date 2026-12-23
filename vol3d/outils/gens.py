# Les gens de Kinshasa : corps réalistes MakeHuman (CC0, fournis avec MPFB), habillés, allégés, puis mis en pose.
# Blender -b --python gens.py -- <sortie>
import sys,os,json,gzip,numpy as np,bpy
from collections import defaultdict
SOR=sys.argv[sys.argv.index("--")+1]; ICI=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,ICI)
_a=sys.argv; sys.argv=["x",SOR]; import vers_c3d as V; sys.argv=_a; V.SOR=SOR
D=os.path.expanduser("~/Library/Application Support/Blender/5.3/extensions/user_default/mpfb/data")
v=[]; G=defaultdict(list); cur=None
for l in open(D+"/3dobjs/base.obj"):
    if l.startswith("v "): v.append([float(x) for x in l.split()[1:4]])
    elif l.startswith("g "): cur=l.split()[1]
    elif l.startswith("f "): G[cur].append([int(x.split("/")[0])-1 for x in l.split()[1:]])
B=np.array(v); NV=len(B); cube={g:np.unique(np.concatenate(f)) for g,f in G.items() if g.startswith("joint-")}
RIG=json.load(open(D+"/rigs/standard/rig.game_engine.json")); RIG=RIG.get("bones",RIG); W0=json.load(open(D+"/rigs/standard/weights.game_engine.json"))["weights"]
OS=list(RIG); IX={b:i for i,b in enumerate(OS)}; W=np.zeros((NV,len(OS)))
for b,l in W0.items():
    for i,w in l:
        if i<NV: W[i,IX[b]]=w
W/=np.maximum(W.sum(1,keepdims=True),1e-9)
def cible(f):
    o=np.zeros((NV,3))
    for l in gzip.open(D+"/targets/macrodetails/"+f+".target.gz","rt"):
        p=l.split()
        if len(p)==4 and p[0]!="#": o[int(p[0])]=[float(x) for x in p[1:]]
    return o
MINE=(('mouth-corner-puller',.75),('eyebrows-left-inner-up',.55),('eyebrows-right-inner-up',.55),('eyebrows-left-up',.30),('eyebrows-right-up',.30),('eye-left-opened-up',.25),('eye-right-opened-up',.25))  # un visage ouvert, qui sourit un peu
def corps(sexe,age,poids="averageweight",k=1.):
    mine=sum(k_*cible('../expression/units/african/'+f) for f,k_ in MINE)
    return mine+B+cible(f"african-{sexe}-{age}")+cible(f"universal-{sexe}-{age}-averagemuscle-averageweight")*(1-k if poids!="averageweight" else 1)+(cible(f"universal-{sexe}-{age}-averagemuscle-{poids}")*k if poids!="averageweight" else 0)
def joint(P,b):
    h=RIG[b]["head"]
    if h["strategy"]=="CUBE": return P[cube[h["cube_name"]]].mean(0)
    if "vertex_indices" in h: return P[h["vertex_indices"]].mean(0)
    if "vertex_index" in h: return P[h["vertex_index"]]
    raise Exception(h)
def groupe(*noms): return W[:,[IX[b] for b in OS if any(b.startswith(n) for n in noms)]].sum(1)
def normales(P,F):
    N=np.zeros_like(P); F=np.array(F); n=np.cross(P[F[:,2]]-P[F[:,0]],P[F[:,3%F.shape[1]]]-P[F[:,1]])
    for k in range(F.shape[1]): np.add.at(N,F[:,k],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
def lisse(P,F,n,masque):
    F=np.array(F); E=np.concatenate([F[:,[k,(k+1)%F.shape[1]]] for k in range(F.shape[1])]); E=np.concatenate([E,E[:,::-1]]); d=np.bincount(E[:,0],minlength=len(P)); Q=P.copy()
    for _ in range(n):
        S=np.zeros_like(Q); np.add.at(S,E[:,0],Q[E[:,1]]); m=masque&(d>0); Q[m]=.45*Q[m]+.55*(S[m]/d[m,None])
    return Q
CO=[f for f in G["body"]]; FA=np.array([f if len(f)==4 else f+[f[-1]] for f in CO])
JAMBES=groupe("thigh","calf","pelvis"); PIEDS=groupe("foot","ball"); TETE=groupe("head"); COU=groupe("neck"); MAIN=groupe("hand","thumb","index","middle","ring","pinky"); AVANT=groupe("lowerarm"); BRAS=groupe("upperarm"); TORSE=groupe("spine","clavicle")
class Perso:
    def __init__(s,P): s.P=P; s.J={b:joint(P,b) for b in OS}; s.p=[]; s.N=normales(P,FA)
    def piece(s,P,F,coul,mat=0.,garde=0):
        F=np.asarray(F); u,i=np.unique(F,return_inverse=True); c=np.asarray(coul,float); c=np.tile(c,(len(u),1)) if c.ndim==1 else c[u]; s.p.append((P[u],W[u],c,i.reshape(F.shape),mat,garde))
    def zone(s,m,coul,ep=0.,liss=0,mat=0.,garde=0):  # une partie du corps ; ep : l'épaisseur du tissu (dm)
        F=FA[m[FA].all(1)] if m.dtype==bool else m; P=s.P
        if liss: P=lisse(P,F,liss,np.ones(NV,bool))
        s.piece(P+s.N*ep,F,coul,mat,garde)
    def forme(s,P,F,os_,coul,mat=0.): w=np.zeros((len(P),len(OS))); w[:,IX[os_]]=1; s.p.append((np.array(P),w,np.tile(np.array(coul,float),(len(P),1)),np.array(F),mat,1))
    def boule(s,o,r,os_,coul,mat=0.,n=14,k=9,bas=np.pi):
        t=np.linspace(0,bas,k); h=np.linspace(0,2*np.pi,n,endpoint=False); P=np.stack([np.outer(np.sin(t),np.cos(h)),np.repeat(np.cos(t)[:,None],n,1),np.outer(np.sin(t),np.sin(h))],-1).reshape(-1,3)*np.array(r)+np.array(o)
        s.forme(P,[[a*n+b,a*n+(b+1)%n,(a+1)*n+(b+1)%n,(a+1)*n+b] for a in range(k-1) for b in range(n)],os_,coul,mat)
PEAU=[(.36,.225,.155),(.29,.18,.125),(.43,.28,.195),(.33,.20,.135)]; CHEV=(.055,.048,.045)
def fais(P,peau,haut,bas,chauss=(.12,.11,.12),manche=.5,court=False,coiffe="court",foulard=None,jupe=None,gilet=None,casque=None,casquette=None,cravate=None,motif=None):
    s=Perso(P); y=P[:,1]; J=s.J; sol=P[FA].reshape(-1,3)[:,1].min(); kn=(J["calf_l"][1]); an=J["foot_l"][1]; wa=J["spine_01"][1]+.35; H=np.array([1.,1.,1.])
    dom=W.argmax(1); nom=np.array(OS)[dom]; bras=(BRAS+AVANT+MAIN)>.5
    # la longueur le long du bras : 0 à l'épaule, 1 au coude, 2 au poignet
    lb=np.zeros(NV)
    for c in "lr":
        a,b,d=J["upperarm_"+c],J["lowerarm_"+c],J["hand_"+c]; m=(P[:,0]>0)==(a[0]>0); q=P[m]; t1=((q-a)@(b-a))/((b-a)@(b-a)); t2=((q-b)@(d-b))/((d-b)@(d-b)); lb[m]=np.where(t1<1,t1,1+np.clip(t2,0,9))
    cu=y>J["neck_01"][1]+.12*(1); hautm=(~cu|(TETE+COU<.45))&(y>wa-1.05)&(TETE<.3)&(~bras|(lb<manche*2)); col=(COU<.80)
    haut_=hautm&col; c=np.tile(np.array(haut,float),(NV,1))
    if motif is not None: r=np.sin(P[:,0]*7.3)*np.sin(y*6.1+1)*np.sin(P[:,2]*5+2); c[r>.18]=motif
    if gilet is not None:
        g=~bras&(y>wa-.5); c[g]=gilet; hb=J["spine_03"][1]; 
        bandes=[g&(abs(y-q)<.42)&~bras for q in(hb-1.0,hb+.45)]
    if cravate is not None: a=[y0 for y0 in(J["neck_01"][1]-.35,wa-.3)]; k=np.where((abs(P[:,0])<.35)&(s.N[:,2]>.35)&(y<a[0]+.1)&(y>a[1]-.1)&~bras)[0]; k=k[np.argsort(-y[k])]; q=np.array([[P[k][abs(y[k]-t)<.35][:,2].max()] for t in np.linspace(a[0],a[1],6)])[:,0]+.30; l=[.09,.12,.15,.17,.19,.03]; Z=np.array([[sx*l[i],np.linspace(a[0],a[1],6)[i],q[i]] for i in range(6) for sx in(-1,1)]); s.forme(Z,[[2*i,2*i+2,2*i+3,2*i+1] for i in range(5)],"spine_03",cravate)
    s.zone(haut_,c,.21,4)
    if gilet is not None:
        for b_ in bandes: s.zone(b_,(.80,.82,.84),.27,4,0.,1)
    if jupe is not None:   # le pagne : la jupe évasée de MakeHuman, raccourcie sous le genou
        F=np.array(G["helper-skirt"]); bj=an+.9 if not court else kn-.2; m=(P[F][:,:,1].mean(1)>bj); cj=np.tile(np.array(jupe[0],float),(NV,1)); r=np.sin(P[:,0]*6.1+1)*np.sin(y*5.3)*np.cos(P[:,2]*5.7); cj[r>.2]=jupe[1]; cj[r<-.35]=jupe[2]; Pj=P.copy(); c0=J["pelvis"]*[0,1,1]; t=np.clip((J["pelvis"][1]-y)/(J["pelvis"][1]-an),0,1)[:,None]; Pj[:,[0,2]]=(Pj[:,[0,2]]-c0[[0,2]])*(1.02-.22*t)+c0[[0,2]]; s.piece(Pj,F[m],cj)
        s.zone((y<bj+.45)&(JAMBES+PIEDS>.5)&(y>an-.1),peau)
    else:
        bp=kn+.15 if court else an-.12; s.zone((y<wa)&(y>bp)&(JAMBES+PIEDS+TORSE>.5)&~bras,bas,.13 if not court else .18,3)
        if court: s.zone((y<bp+.6)&(y>an-.1)&(JAMBES+PIEDS>.5),peau)
        pass
    # les chaussures : le pied, arrondi, et sa semelle
    s.zone((y<an+.42)&(PIEDS+groupe("calf")>.4),chauss,.06,3,.1)
    s.zone((TETE+COU>.35)|((y>J["neck_01"][1]-.55)&~bras&(COU+TORSE>.5)&(y<J["neck_01"][1]+.3)),peau,0,0,.06)
    s.zone(bras&(lb>manche*2-.35),peau,0,0,.04)
    ye=[P[G["helper-%s-eye"%c]].reshape(-1,3) for c in "lr"]
    for e in ye:
        o=e.mean(0); r=(e.max(0)-e.min(0))/2*.98; s.boule(o,r,"head",(.86,.84,.80),.25,10,7); s.boule(o+[0,0,r[2]*.72],r*.50,"head",(.07,.04,.03),.25,8,5)
    hd=P[TETE>.9]; hy=hd[:,1].max(); eo=(ye[0].mean(0)+ye[1].mean(0))/2; hb=(eo[1]+hy)/2
    # sourcils et lèvres : la couleur de la peau, plus sombre
    crane=(TETE>.6)&((y>eo[1]+.50)|((P[:,2]<eo[2]-.98)&(y>eo[1]-.75))|((P[:,2]<eo[2]-.62)&(y>eo[1]+.10)))
    oreille=(abs(P[:,0])>abs(P[TETE>.9][:,0]).max()*.93); crane&=~oreille
    if foulard is not None: s.zone(crane,foulard[0],.17,4); s.boule([0,hy-.15,eo[2]-1.45],[.72,.55,.62],"head",foulard[1])
    elif coiffe=="court": s.zone(crane,CHEV,.10,1,0.,0)
    elif coiffe=="afro": s.zone(crane,CHEV,.42,5)
    elif coiffe=="chignon": s.zone(crane,CHEV,.10,2); s.boule([0,hy+.12,eo[2]-1.15],[.46,.42,.46],"head",CHEV)
    elif coiffe=="tresses":
        s.zone(crane,CHEV,.12,2)
        for a in np.linspace(-1,1,7): s.boule([.62*a,eo[1]-.75+.25*abs(a),eo[2]-1.55+.28*a*a],[.13,.95,.13],"head",CHEV,0.,6,7)
    if casque is not None: s.boule([0,eo[1]+.55,eo[2]-.86],[1.02,1.10,1.24],"head",casque,.25,16,8,np.pi*.56)
    if casquette is not None: s.boule([0,eo[1]+.48,eo[2]-.88],[.92,.86,1.10],"head",casquette,0,16,7,np.pi*.5); s.boule([0,eo[1]+.50,eo[2]+.22],[.62,.07,.62],"head",casquette,0,12,5)
    s.sol=sol; return s
def allege(s,cible_tri):  # Blender retire les triangles inutiles, chaque vêtement garde son bord net
    tot=sum(len(F)*(2 if F.shape[1]==4 else 1) for _,_,_,F,_,g in s.p if not g); r=(cible_tri-sum(len(F)*2 for _,_,_,F,_,g in s.p if g))/tot; out=[]
    for P,w,c,F,mat,garde in s.p:
        n0=len(F)*2; ri=1 if garde else min(1,max(r*(2.0 if n0<500 else 1),60/n0)); me=bpy.data.meshes.new("m"); me.from_pydata(P.tolist(),[],[list(dict.fromkeys(f)) for f in F.tolist()]); a=me.attributes.new("c","FLOAT_COLOR","POINT"); a.data.foreach_set("color",np.concatenate([c,np.ones((len(c),1))],1).ravel()); ob=bpy.data.objects.new("m",me); bpy.context.scene.collection.objects.link(ob)
        ut=np.where(w.max(0)>.02)[0]
        for k in ut:
            g=ob.vertex_groups.new(name=str(k))
            for i in np.where(w[:,k]>.01)[0]: g.add([int(i)],float(w[i,k]),"REPLACE")
        if ri<1: m=ob.modifiers.new("d","DECIMATE"); m.ratio=ri; m.use_collapse_triangulate=True
        else: ob.modifiers.new("t","TRIANGULATE")
        e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); q=e.to_mesh(); q.calc_loop_triangles(); n=len(q.vertices); P2=np.zeros(n*3); q.vertices.foreach_get("co",P2); c2=np.zeros(n*4); q.attributes["c"].data.foreach_get("color",c2); T=np.zeros(len(q.loop_triangles)*3,int); q.loop_triangles.foreach_get("vertices",T); w2=np.zeros((n,len(OS)))
        for i,x in enumerate(q.vertices):
            for g in x.groups: w2[i,ut[g.group]]=g.weight
        w2/=np.maximum(w2.sum(1,keepdims=True),1e-9); out.append((P2.reshape(-1,3),w2,c2.reshape(-1,4)[:,:3],T.reshape(-1,3),mat)); e.to_mesh_clear(); bpy.data.objects.remove(ob)
    s.p=out; return s
def Rx(a): c,s=np.cos(a),np.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def Rz(a): c,s=np.cos(a),np.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def Ry(a): c,s=np.cos(a),np.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def tourne_(a,t): a=a/np.linalg.norm(a); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
def doigt(s,b,t):  # la phalange se plie vers la paume
    n,c=b.rsplit("_",2)[0],b[-1]; f=s.J[f"{n}_02_{c}"]-s.J[f"{n}_01_{c}"]; f=f/np.linalg.norm(f)
    lu=s.J["pinky_01_"+c]-s.J["index_01_"+c]; m_=s.J["middle_01_"+c]-s.J["hand_"+c]; pa=np.cross(m_,lu); pa=pa*(1 if pa[1]<0 else -1); pa/=np.linalg.norm(pa)
    if n=="thumb": v=s.J["middle_01_"+c]-s.J["thumb_01_"+c]; pa=pa+v/np.linalg.norm(v); t*=.45
    return tourne_(np.cross(f,pa),t)
def pose(s,rot,pied=True):  # rot : os -> rotation dans le monde ; un os sans rotation suit son parent
    M={}; T={}
    def f(b):
        if b in M: return
        p=RIG[b].get("parent")
        if p: f(p); M[b]=rot.get(b,M[p]@doigt(s,b,rot.get("poing",.28)) if b[:-5] in("index","middle","ring","pinky","thumb") else M[p]); T[b]=T[p]+M[p]@(s.J[b]-s.J[p])
        else: M[b]=rot.get(b,np.eye(3)); T[b]=s.J[b].copy()
    for b in OS: f(b)
    A=np.array([M[b] for b in OS]); t=np.array([T[b]-M[b]@s.J[b] for b in OS]); Pp=[];Nn=[];C=[];F=[];o=0
    for P,w,c,f_,mat in s.p:
        q=np.einsum("vb,bij,vj->vi",w,A,P)+w@t; n=normales(q,np.concatenate([f_,f_[:,2:]],1)); Pp.append(q); Nn.append(n); C.append(np.concatenate([c,np.full((len(c),1),mat)],1)); F.append(f_+o); o+=len(P)
    P=np.concatenate(Pp); P=P-[0,P[:,1].min() if pied else s.J["pelvis"][1]*0+T["pelvis"][1],T["pelvis"][2]]; N=np.concatenate(Nn); tr=lambda q: np.stack([q[:,2],q[:,1],-q[:,0]],1)
    return tr(P)*.1,tr(N),np.concatenate(C),np.zeros((len(P),2)),np.concatenate(F)
def bras(s,c,av,ec=.12,coude=.25,tourne=0.):  # av : vers l'avant ; ec : écarté du corps ; coude : plié
    a,b=s.J["upperarm_"+c],s.J["lowerarm_"+c]; d=b-a; g=1 if d[0]>0 else -1; ang=np.arctan2(abs(d[0]),-d[1]); z=Rz(-g*(ang-ec)); y=Ry(-g*tourne); return {"upperarm_"+c:Rx(-av)@z,"lowerarm_"+c:y@Rx(-av-coude)@z}
def jambe(c,av,genou,pied=None,ec=0.): g=1 if c=="l" else -1; z=Rz(g*ec); return {"thigh_"+c:z@Rx(-av),"calf_"+c:z@Rx(-av+genou),"foot_"+c:z@Rx(0 if pied is None else pied)}
def marche(s,f,ampl=1.,porte=None):
    r={}; 
    for c,ph in(("l",0),("r",.5)):
        x=(f+ph)%1; a=.44*ampl*np.cos(2*np.pi*x)+.03; k=.10+.95*ampl*max(0,np.sin(2*np.pi*(x-.52)))**1.5*(x>.5)+.18*max(0,np.sin(4*np.pi*x))*(x<.25); r.update(jambe(c,a,k,(.55*max(0,-np.cos(2*np.pi*x))-.22*max(0,np.cos(2*np.pi*x))*(x>.8 or x<.1))*ampl))
        r.update(bras(s,c,-.42*ampl*np.cos(2*np.pi*x),.13,.32) if porte!=c else bras(s,c,-.12,.14,.08))
    r["pelvis"]=Ry(.07*np.cos(2*np.pi*f)); r["spine_03"]=Ry(-.09*np.cos(2*np.pi*f))@Rx(.04); r["head"]=np.eye(3); return r
def debout(s,k=0.): return {**bras(s,"l",.05+.05*k,.12,.22),**bras(s,"r",.02,.12,.18),**jambe("l",.04,.05,0,.03),**jambe("r",-.03,.03,0,.03)}
def assis(s,av=.9,coude=.5,genou=1.35,cuisse=1.30,ec=.10,dos=.0,tb=.1): return {"pelvis":Rx(dos*.5),"spine_01":Rx(dos),"head":np.eye(3),**bras(s,"l",av,.10,coude,tb),**bras(s,"r",av,.10,coude,tb),**jambe("l",cuisse,genou,.0,ec),**jambe("r",cuisse,genou,.0,ec)}
def tete(s): r=bras(s,"l",2.5,.45,1.15,.9); r.update(bras(s,"r",2.5,.45,1.15,.9)); return {**r,**jambe("l",.03,.04,0,.05),**jambe("r",.03,.04,0,.05)}
def sors(nom,s,poses):
    parts={k:pose(s,r,p) for k,(r,p) in poses.items()}; print("GENS",nom,sum(len(p[3]) for p in s.p),"triangles",V.ecrit(nom,parts,dict(images={})),"Ko",flush=True)
NB=8
def marcheur(nom,s,porte=None,plus={}): sors(nom,s,{**{f"m{k}":(marche(s,k/NB,porte=porte),True) for k in range(NB)},"d":(debout(s),True),"siege":(assis(s,.22,.72,1.45,1.5,.05,-.08,.30),False),"crie":({**assis(s,.35,1.0,1.45,1.5,.05,-.08),**bras(s,"l",2.55,.45,1.0,.7),**bras(s,"r",2.45,.40,1.1,.7)},False),**plus})
if __name__=="__main__":
    choix=sys.argv[sys.argv.index("--")+2:]; T=2100
    def va(n): return not choix or n in choix
    hj=lambda k=0,p="averageweight": corps("male","young",p,k); fj=lambda k=0,p="averageweight": corps("female","young",p,k)
    if va("homme0"): marcheur("homme0",allege(fais(hj(),PEAU[0],(.90,.91,.93),(.16,.19,.28),manche=1.02),T),"r")
    if va("homme1"): marcheur("homme1",allege(fais(hj(.5,"maxweight"),PEAU[1],(.16,.46,.78),(.24,.22,.21),motif=(.95,.80,.25),chauss=(.30,.19,.12)),T))
    if va("homme2"): marcheur("homme2",allege(fais(hj(.4,"minweight"),PEAU[2],(.83,.18,.16),(.25,.34,.50),coiffe="afro",chauss=(.92,.92,.92)),T),"l")
    if va("vieux"): marcheur("vieux",allege(fais(corps("male","old"),PEAU[3],(.62,.60,.52),(.30,.28,.26),manche=1.02,casquette=(.35,.30,.25)),T))
    if va("femme0"): marcheur("femme0",allege(fais(fj(),PEAU[2],(.95,.72,.12),None,jupe=((.95,.72,.12),(.10,.40,.62),(.75,.12,.16)),motif=(.10,.40,.62),foulard=((.95,.72,.12),(.10,.40,.62)),chauss=(.45,.22,.14)),T),"r")
    if va("femme1"): marcheur("femme1",allege(fais(fj(.6,"maxweight"),PEAU[0],(.16,.58,.40),None,jupe=((.16,.58,.40),(.96,.90,.72),(.88,.36,.10)),motif=(.96,.90,.72),coiffe="tresses",chauss=(.2,.15,.12)),T))
    if va("femme2"): marcheur("femme2",allege(fais(fj(.3,"minweight"),PEAU[3],(.94,.94,.96),(.20,.26,.42),coiffe="chignon",chauss=(.75,.15,.25)),T),"l")
    if va("fille"): marcheur("fille",allege(fais(corps("female","child"),PEAU[0],(.96,.96,.97),None,jupe=((.12,.20,.45),(.12,.20,.45),(.12,.20,.45)),court=True,coiffe="chignon"),1700))
    if va("garcon"): marcheur("garcon",allege(fais(corps("male","child"),PEAU[1],(.96,.96,.97),(.12,.20,.45),court=True),1700))
    if va("hotesse"):
        s=allege(fais(fj(.2,"minweight"),PEAU[2],(.08,.20,.52),None,jupe=((.08,.20,.52),)*3,court=True,coiffe="chignon",cravate=(.96,.80,.12),chauss=(.08,.08,.10)),2700); marcheur("hotesse",s,plus={"sert":({**marche(s,.25,.2),**bras(s,"l",.42,.10,.88,.1),**bras(s,"r",.42,.10,.88,.1),"poing":.8},True)})
    if va("agent"):
        s=allege(fais(hj(),PEAU[0],(.16,.20,.30),(.16,.20,.30),manche=1.02,gilet=(.98,.45,.05),casque=(.97,.80,.10)),T); marcheur("agent",s,plus={"signe":({**debout(s),**bras(s,"l",2.3,.35,.45)},True)})
    if va("roulage"):
        s=allege(fais(hj(),PEAU[1],(.09,.12,.26),(.09,.12,.26),manche=1.02,gilet=(.98,.45,.05),casque=(.42,.72,.93),chauss=(.05,.05,.05)),2700); sors("roulage",s,{"stop":({**debout(s),**bras(s,"l",1.55,.1,.04)},True),"passe":({**debout(s),**bras(s,"l",1.55,.1,.04),**bras(s,"r",1.2,.45,1.3,.6)},True),"passe2":({**debout(s),**bras(s,"l",1.55,.1,.04),**bras(s,"r",1.2,.65,.7,.2)},True),"tete":(tete(s),True)})
    if va("motard"):
        for n,p,h,b_,k in(("motard",PEAU[1],(.95,.40,.08),(.18,.22,.34),dict(casquette=(.10,.12,.16))),("motard_f",PEAU[0],(.18,.53,.87),(.90,.90,.92),dict(motif=(.96,.97,.99)))):
            s=allege(fais(hj(.2,"minweight"),p,h,b_,manche=.5,**k),2300); sors(n,s,{"roule":({**assis(s,.92,.30,1.55,1.05,.22,.16),"poing":1.1},False),"bras":({**assis(s,.92,.30,1.55,1.05,.22,.05),"poing":.8,**bras(s,"r",2.75,.35,.15),"head":Ry(.7)},False)})
    if va("clients"):
        for n,p,s in(("client_f",0,fais(fj(.7,"maxweight"),PEAU[2],(.86,.20,.42),None,jupe=((.86,.20,.42),(.98,.86,.30),(.25,.12,.45)),motif=(.98,.86,.30),foulard=((.86,.20,.42),(.98,.86,.30)))),("client_h",1,fais(hj(),PEAU[3],(.93,.93,.95),(.20,.24,.35),manche=1.02,cravate=(.70,.10,.12)))):
            s=allege(s,2000); r=assis(s,.62,.75,1.50,1.02,.26,.05); sors(n,s,{"assis":(r,False),"crie":({**r,**bras(s,"l",2.55,.45,1.2,.9)},False),"siege":(assis(s,.35,1.0,1.45,1.5,.05,-.08),False)})
    if va("pilote"):
        s=allege(fais(hj(),PEAU[1],(.95,.95,.97),(.09,.11,.18),manche=.5,cravate=(.07,.09,.16),casquette=(.08,.10,.18)),4200); sors("pilote",s,{"vole":({**assis(s,.72,.62,1.35,1.42,.06,-.05,.18),"poing":1.15},False)})
